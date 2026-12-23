//
//  CardImageLoader.swift
//  CamCardClone
//
//  沙盒图片的异步加载与降采样。
//
//  列表 / 详情只保存相对路径，加载时：
//  1. 由 CardImageFileManager 解析为当前沙盒下的绝对 URL；
//  2. 用 ImageIO 直接生成缩略图，避免把 12MP 原图整张解码进内存；
//  3. 以「绝对路径 + 目标像素 + 校正方式」为键做 NSCache，滚动列表时不重复解码。
//
//  线程模型（与主线程死锁相关，禁止回退）：
//  - 本类的 `image(...)` 可能从主线程（SwiftUI .task）调用，
//    因此**路径解析、文件存在性检查、NSCache 访问、ImageIO 解码全部**
//    放在专用后台队列执行，主线程只 `await` 结果；
//  - 主线程绝不触碰 NSCache / ImageIO / FileManager 的内部锁，
//    避免与后台解码线程在 pthread mutex 上互相等待（表现为整屏点不动、CPU 0%）。
//

import Foundation
import ImageIO
import UIKit

// MARK: - 线程安全缓存

private final class CardImageCache: @unchecked Sendable {

    private let cache = NSCache<NSString, UIImage>()

    init() {
        cache.countLimit = 160
        cache.totalCostLimit = 64 * 1024 * 1024
    }

    func image(forKey key: String) -> UIImage? {
        cache.object(forKey: key as NSString)
    }

    func insert(_ image: UIImage, forKey key: String, cost: Int) {
        cache.setObject(image, forKey: key as NSString, cost: cost)
    }

    func removeAll() {
        cache.removeAllObjects()
    }
}

/// 原图始终使用 unchanged。只用值类型把校正方式传给后台加载器。
enum CardImageAdjustment: Hashable, Sendable {
    case unchanged
    case rotate(ReadingRotation)
    case detect(perspective: Bool)
}

extension BusinessCard {
    var correctedImageAdjustment: CardImageAdjustment {
        // 最早的名片可能只保存了原图。只为展示生成校正副本。
        guard processedImageFilename != nil else { return .detect(perspective: true) }
        guard let record = scanEvidence, !record.cropChanged else { return .detect(perspective: false) }
        if record.processedImageIsUpright == true || record.latest.usedColumnLayout == true {
            return .unchanged
        }
        guard let angle = record.latest.rotationDegrees, let turn = ReadingRotation(rawValue: angle)
        else { return .detect(perspective: false) }
        return turn == .up ? .unchanged : .rotate(turn)
    }
}

// MARK: - Loader

final class CardImageLoader: @unchecked Sendable {

    static let shared = CardImageLoader()

    private let cache = CardImageCache()
    private let queue = DispatchQueue(
        label: "com.camcard.image-loader",
        qos: .userInitiated,
        attributes: .concurrent
    )

    // 旧卡只在首次需要展示时分析。串行执行避免快速滚动时并发启动大量 Vision 请求。
    private let analysisQueue = DispatchQueue(label: "com.camcard.legacy-orientation", qos: .userInitiated)
    private final class AdjustmentPlan {
        let corners: ManualCardQuad?
        let rotation: ReadingRotation

        init(corners: ManualCardQuad?, rotation: ReadingRotation) {
            self.corners = corners
            self.rotation = rotation
        }
    }
    private let plans = NSCache<NSString, AdjustmentPlan>()

    private init() {
        plans.countLimit = 1024
    }

    /// 异步读取图片，并按 `maxPixelSize` 生成缩略图。
    ///
    /// 整个实现只做一件事：把全部工作（含缓存查询与文件检查）派发到后台队列，
    /// 通过 continuation 把结果带回调用方；主线程不执行任何可能触碰系统锁的同步操作。
    func image(
        relativePath: String?,
        using fileManager: CardImageFileManager,
        maxPixelSize: CGFloat = 900,
        adjustment: CardImageAdjustment = .unchanged
    ) async -> UIImage? {
        let targetSize = max(64, Int(maxPixelSize))

        return await withCheckedContinuation { (continuation: CheckedContinuation<UIImage?, Never>) in
            let worker: DispatchQueue
            if case .detect = adjustment { worker = analysisQueue } else { worker = queue }
            worker.async { [self] in
                // —— 以下全部在后台队列执行 ——
                guard let relativePath,
                      !relativePath.isEmpty,
                      let url = fileManager.imageURL(for: relativePath),
                      FileManager.default.fileExists(atPath: url.path) else {
                    continuation.resume(returning: nil)
                    return
                }

                let key = "\(url.path)#\(targetSize)#\(adjustment)"

                if let cached = cache.image(forKey: key) {
                    continuation.resume(returning: cached)
                    return
                }

                guard let source = Self.downsample(url: url, maxPixelSize: targetSize) else {
                    continuation.resume(returning: nil)
                    return
                }

                let image: UIImage
                switch adjustment {
                case .unchanged:
                    image = source
                case .rotate(let turn):
                    image = CardPerspectiveCorrector.rotated(source, by: turn) ?? source
                case .detect(let perspective):
                    image = correctedLegacyImage(source, url: url, perspective: perspective)
                }

                let cost = Int(
                    image.size.width * image.scale
                        * image.size.height * image.scale * 4
                )
                cache.insert(image, forKey: key, cost: cost)
                continuation.resume(returning: image)
            }
        }
    }

    /// 不同显示尺寸共用同一份方向和归一化四角，避免缩略图和大图各自猜测。
    private func correctedLegacyImage(_ source: UIImage, url: URL, perspective: Bool) -> UIImage {
        let key = "\(url.path)#\(perspective)" as NSString
        let plan: AdjustmentPlan
        if let cached = plans.object(forKey: key) {
            plan = cached
        } else {
            guard let probe = Self.downsample(url: url, maxPixelSize: 1400),
                  let pixels = probe.cgImage else { return source }
            let quad = perspective ? VisionCardRectangleCorrector.detectedCorners(in: pixels) : nil
            let crop = quad.flatMap { CardPerspectiveCorrector.correctPerspective(cgImage: pixels, quad: $0) }
            plan = AdjustmentPlan(corners: crop == nil ? nil : quad,
                                  rotation: ReadingRotation.detect(in: crop?.cgImage ?? pixels))
            plans.setObject(plan, forKey: key)
        }
        let crop = plan.corners.flatMap { CardPerspectiveCorrector.correctPerspective(image: source, quad: $0) }
        let image = crop ?? source
        return CardPerspectiveCorrector.rotated(image, by: plan.rotation) ?? image
    }

    func clearCache() {
        analysisQueue.async { [self] in plans.removeAllObjects() }
        queue.async { [cache] in
            cache.removeAll()
        }
    }

    // MARK: - ImageIO

    private static func downsample(url: URL, maxPixelSize: Int) -> UIImage? {
        let sourceOptions: [CFString: Any] = [
            kCGImageSourceShouldCache: false
        ]

        guard let source = CGImageSourceCreateWithURL(
            url as CFURL,
            sourceOptions as CFDictionary
        ) else {
            return nil
        }

        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]

        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            thumbnailOptions as CFDictionary
        ) else {
            return UIImage(contentsOfFile: url.path)
        }

        return UIImage(cgImage: cgImage)
    }
}
