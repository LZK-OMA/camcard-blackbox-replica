//
//  CardScanPipeline.swift
//  CamCardClone
//
//  本地图像流水线：区域检测 → 透视校正 → Vision OCR → 规则字段抽取。
//
//  设计要点：
//  - 所有重型工作（UIImage 方向归一化、Vision 请求、CIContext 渲染）都在
//    `Task.detached` 中执行，主线程只负责状态推进；
//  - 检测不到四边形时降级为原图，不阻断 OCR 与人工校对；
//  - OCR 结果按「从上到下、从左到右」排序后交给 BusinessCardFieldParser；
//  - 不发起任何网络请求。
//

@preconcurrency import CoreImage
import Foundation
import CoreGraphics
import ImageIO
import UIKit
import Vision

#if canImport(CamCardCore)
import CamCardCore
#endif

// MARK: - 值类型

struct OCRTextLine: Equatable, Sendable {
    let text: String
    /// 0...1
    let confidence: Float
    /// 归一化坐标，原点左下。
    let boundingBox: CGRect
}

struct OCRResult: Equatable, Sendable {
    let lines: [OCRTextLine]
    let meanConfidence: Float
    var emailAlternatives: [String] = []
    var usedColumnLayout = false
    var textBeforeLocalReview: String?
    /// 相对送入识别器的正向像素，按顺时针校正的总角度。
    var rotationDegrees = 0

    func snapshot(fields: ParsedCardFields) -> RecognitionSnapshot {
        RecognitionSnapshot(rawText: rawText, confidence: meanConfidence, fields: fields,
                            textBeforeLocalReview: textBeforeLocalReview,
                            usedColumnLayout: usedColumnLayout, rotationDegrees: rotationDegrees)
    }

    var rawText: String {
        lines.map(\.text).joined(separator: "\n")
    }

    static let empty = OCRResult(lines: [], meanConfidence: 0)
}

struct CardCorrectionOutcome {
    let originalImage: UIImage
    let processedImage: UIImage
    let didDetectCardBoundary: Bool
    let detectionConfidence: Float
    /// 本次使用的四角（自动检测或手动指定），供「手动调整边角」初始化用。
    var detectedQuad: ManualCardQuad? = nil
}

// MARK: - 错误

enum CardScanError: LocalizedError {
    case invalidImage
    case recognitionFailed(Error)
    case correctionFailed(Error)

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "图片内容无效，请重新选择"
        case .recognitionFailed:
            return "文字识别失败，请重试或手动填写"
        case .correctionFailed:
            return "名片校正失败，请重试"
        }
    }

    var underlyingError: Error? {
        switch self {
        case .recognitionFailed(let error), .correctionFailed(let error):
            return error
        case .invalidImage:
            return nil
        }
    }
}

// MARK: - 协议

protocol CardTextRecognizing: Sendable {
    func recognizeText(in image: UIImage) async throws -> OCRResult
}

protocol CardRectangleCorrecting: Sendable {
    func correct(_ image: UIImage) async -> CardCorrectionOutcome
}

// MARK: - Vision OCR

/// Vision 的文字框有方向。按多数行的上边向量判断阅读方向，避免仅按图片宽高猜测。
enum ReadingRotation: Int, CaseIterable {
    case up = 0, right = 90, down = 180, left = 270

    var orientation: CGImagePropertyOrientation {
        switch self {
        case .up: return .up
        case .right: return .right
        case .down: return .down
        case .left: return .left
        }
    }

    static func dominant(in observations: [VNRecognizedTextObservation], size: CGSize) -> Self {
        var votes: [Self: Int] = [:]
        for observation in observations {
            let dx = (observation.topRight.x - observation.topLeft.x) * size.width
            let dy = (observation.topRight.y - observation.topLeft.y) * size.height
            let turn: Self
            if abs(dx) > 2 * abs(dy) {
                turn = dx > 0 ? .up : .down
            } else if abs(dy) > 2 * abs(dx) {
                turn = dy > 0 ? .right : .left
            } else {
                continue
            }
            votes[turn, default: 0] += 1
        }
        return allCases.first { votes[$0, default: 0] > observations.count / 2 } ?? .up
    }

    /// 仅供缺少方向记录的图片使用。不抽取或写回联系人字段。
    static func detect(in image: CGImage) -> Self {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        request.usesLanguageCorrection = false
        request.minimumTextHeight = 0.008
        let handler = VNImageRequestHandler(cgImage: image, orientation: .up, options: [:])
        guard (try? handler.perform([request])) != nil, let lines = request.results,
              lines.count >= 2 else { return .up }
        return dominant(in: lines, size: CGSize(width: image.width, height: image.height))
    }

    /// Vision 归一化坐标原点在左下角。框与后续局部复读用同一旋转。
    func rotate(_ box: CGRect) -> CGRect {
        switch self {
        case .up: return box
        case .right: return CGRect(x: box.minY, y: 1 - box.maxX, width: box.height, height: box.width)
        case .down: return CGRect(x: 1 - box.maxX, y: 1 - box.maxY, width: box.width, height: box.height)
        case .left: return CGRect(x: 1 - box.maxY, y: box.minX, width: box.height, height: box.width)
        }
    }
}

struct VisionCardTextRecognizer: CardTextRecognizing {
    private static let context = CIContext()

    func recognizeText(in image: UIImage) async throws -> OCRResult {
        try await Task.detached(priority: .userInitiated) {
            let normalized = image.normalizedUpImage()
            guard let cgImage = normalized.cgImage else {
                throw CardScanError.invalidImage
            }

            func read(_ source: CGImage, _ orientation: ReadingRotation,
                      languageCorrection: Bool, englishOnly: Bool = false, fast: Bool = false) throws -> OCRResult {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = fast ? .fast : .accurate
                request.recognitionLanguages = englishOnly ? ["en-US"] : ["zh-Hans", "en-US"]
                request.usesLanguageCorrection = languageCorrection
                request.minimumTextHeight = 0.008

                let handler = VNImageRequestHandler(
                    cgImage: source,
                    orientation: orientation.orientation,
                    options: [:]
                )

                do {
                    try handler.perform([request])
                } catch {
                    throw CardScanError.recognitionFailed(error)
                }

                let results = request.results ?? []
                let sideways = orientation == .right || orientation == .left
                let size = CGSize(width: sideways ? source.height : source.width,
                                  height: sideways ? source.width : source.height)
                let turn = ReadingRotation.dominant(in: results, size: size)
                let observations = results.compactMap { observation -> OCRTextLine? in
                    guard let candidate = observation.topCandidates(1).first else { return nil }
                    let text = candidate.string.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !text.isEmpty else { return nil }
                    return OCRTextLine(
                        text: text,
                        confidence: candidate.confidence,
                        boundingBox: turn.rotate(observation.boundingBox)
                    )
                }

                let ordered = observations.sorted { $0.boundingBox.maxY > $1.boundingBox.maxY }
                var rows: [[OCRTextLine]] = []
                for line in ordered {
                    // 用固定行首作锚点，避免带容差的排序比较不具传递性。
                    if let anchor = rows.last?.first,
                       anchor.boundingBox.maxY - line.boundingBox.maxY <= 0.02 {
                        let index = rows.count - 1
                        rows[index].append(line)
                    } else {
                        rows.append([line])
                    }
                }
                let sorted = rows.flatMap { row in
                    row.sorted { $0.boundingBox.minX < $1.boundingBox.minX }
                }

                let mean = sorted.isEmpty
                    ? 0
                    : sorted.reduce(Float(0)) { $0 + $1.confidence } / Float(sorted.count)

                return OCRResult(lines: sorted, meanConfidence: mean,
                                 rotationDegrees: (orientation.rawValue + turn.rawValue) % 360)
            }

            let first = try read(cgImage, .up, languageCorrection: true)
            var best = first
            var bestImage = cgImage
            if OCRSelection.needsRetry(first) {
                var bestScore = OCRSelection.score(first)
                func consider(_ source: CGImage, _ orientation: ReadingRotation,
                              columns: Bool = false) {
                    guard var candidate = try? read(source, orientation, languageCorrection: false) else { return }
                    candidate.usedColumnLayout = columns
                    let score = OCRSelection.score(candidate)
                    // 旋转会改变阅读顺序，只有明显补全字段时才接受。
                    guard score > bestScore + (orientation == .up ? 0 : 1) else { return }
                    best = candidate
                    bestScore = score
                    bestImage = source
                }
                if let reflowed = VerticalCardLayout.reflow(cgImage) {
                    consider(reflowed, .up, columns: true)
                }
                if OCRSelection.needsRetry(best) {
                    for orientation in [ReadingRotation.up, .right, .left, .down] {
                        consider(cgImage, orientation)
                        if !OCRSelection.needsRetry(best) { break }
                    }
                }
            }

            var uprightEmail: String?
            // Vision 给出的框相对已定向图像。只为最终候选渲染一次。
            if let rotation = ReadingRotation(rawValue: best.rotationDegrees), rotation != .up {
                let oriented = CIImage(cgImage: bestImage).oriented(rotation.orientation)
                guard let rendered = Self.context.createCGImage(oriented, from: oriented.extent) else { return best }
                bestImage = rendered
                // 侧向框排序正确时 Vision 仍可能误读。用摆正后的像素再读一次，
                // 保留输入图的总校正角度，后续行框均相对 rendered，不能再旋转。
                if !best.usedColumnLayout, rotation == .left || rotation == .right,
                   var upright = try? read(rendered, .up, languageCorrection: true),
                   upright.rotationDegrees == 0 {
                    if OCRSelection.prefersUpright(upright, over: best) {
                        upright.rotationDegrees = best.rotationDegrees
                        if upright.rawText != best.rawText { upright.textBeforeLocalReview = best.rawText }
                        best = upright
                    } else if upright.meanConfidence >= best.meanConfidence {
                        uprightEmail = CardFieldParserBridge.parse(upright.rawText).email
                    }
                }
            }

            var lines = best.lines
            lazy var fields = CardFieldParserBridge.parse(best.rawText)
            var remaining = 6
            for (index, line) in best.lines.enumerated() where remaining > 0 {
                let text = line.text
                let isEmail = text.contains("@")
                let isURL = text.lowercased().hasPrefix("www.") || text.lowercased().hasPrefix("http")
                let latinName = OCRSelection.latinSuffix(text).flatMap { fields.name == text ? $0 : nil }
                // 英文公司与姓名挤在同一行时，单独核对公司前缀。
                let companyHeader = index == 0 && !isEmail && !isURL && text.contains("•")
                    && text.first?.isASCII == true && text.contains("l")
                    && OCRSelection.headerCompany(text) == fields.company
                guard isEmail || isURL || latinName != nil || companyHeader,
                      let crop = OCRSelection.lineCrop(in: bestImage, box: line.boundingBox) else { continue }
                remaining -= 1
                func localRead(_ image: CGImage, fast: Bool = false, english: Bool = true) -> String? {
                    try? read(image, .up, languageCorrection: false, englishOnly: english, fast: fast).rawText
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                }
                let fast = localRead(crop, fast: true)
                if fast?.lowercased() == text.lowercased() { continue }
                guard let accurate = localRead(crop) else { continue }
                var replacement: String?
                if companyHeader, let company = fields.company, let fast,
                   let bilingual = localRead(crop, english: false) {
                    replacement = OCRSelection.reviewCompanyHeader(text, company: company,
                        accurate: accurate, bilingual: bilingual, fast: fast)
                } else if let latinName {
                    // 只对原有中英姓名的拉丁字母部分复核，保留汉字和顺序。
                    if accurate != latinName, accurate.allSatisfy({ $0.isLetter || $0 == " " }),
                       OCRSelection.matchesTransliteration(accurate, in: text),
                       OCRSelection.isClose(latinName, accurate) {
                        replacement = String(text.dropLast(latinName.count)) + accurate
                    }
                } else if isEmail {
                    let candidates = OCRSelection.alternateEmails(original: text, reread: accurate)
                    if best.usedColumnLayout, text.contains(" "), text.filter({ $0 == "@" }).count == 1,
                       CardFieldParserBridge.parse(text).email == nil, let fast,
                       let bilingual = localRead(crop, english: false),
                       let enlarged = OCRSelection.lineCrop(in: bestImage, box: line.boundingBox, enlarge: true),
                       let zoom = localRead(enlarged) {
                        replacement = OCRSelection.verticalEmail(fast: fast, bilingual: bilingual,
                                                                 accurate: accurate, enlarged: zoom)
                    }
                    if replacement == nil, let only = candidates.first, candidates.count == 1,
                       accurate.lowercased() == only, fast?.lowercased() == only,
                       OCRSelection.isClose(text, only) || OCRSelection.supportsMissingDot(
                           original: text, upright: uprightEmail, local: only),
                       !text.contains(" "),
                       CardFieldParserBridge.parse(text).email == text.lowercased() {
                        replacement = accurate
                    }
                    // 自动复核已达成一致时，旧读数仅保留在识别记录中。
                    if replacement == nil {
                        for value in candidates where !best.emailAlternatives.contains(value) {
                            best.emailAlternatives.append(value)
                        }
                    }
                } else if isURL, !text.contains(" "), !accurate.contains(where: \.isWhitespace),
                          OCRSelection.isClose(text, accurate),
                          CardFieldParserBridge.parse(accurate).website != nil {
                    // 快速模式可能漏掉行首字符；放大后仍需与精确模式完全一致。
                    if fast == accurate {
                        replacement = accurate
                    } else if let zoom = OCRSelection.lineCrop(in: bestImage, box: line.boundingBox, enlarge: true),
                              localRead(zoom, fast: true) == accurate {
                        replacement = accurate
                    }
                }
                if let replacement, replacement != text {
                    lines[index] = OCRTextLine(text: replacement, confidence: line.confidence,
                                               boundingBox: line.boundingBox)
                }
            }
            // 姓名复核使用最终邮箱；不占用上面已有的局部复读次数。
            if !best.usedColumnLayout, best.emailAlternatives.isEmpty,
               best.rotationDegrees == 90 || best.rotationDegrees == 270 {
                var baseWidth: Int?
                lines = OCRSelection.reviewSidewaysName(lines) { line, enlarge in
                    guard let crop = OCRSelection.lineCrop(in: bestImage, box: line.boundingBox,
                                                           enlarge: enlarge) else { return nil }
                    // 大图达到缩放上限时 lineCrop 可能原样返回，不能算作第二种尺寸。
                    if enlarge {
                        guard let baseWidth, crop.width > baseWidth else { return nil }
                    } else {
                        baseWidth = crop.width
                    }
                    guard let result = try? read(crop, .up, languageCorrection: false),
                          result.rotationDegrees == 0, result.lines.count == 1,
                          let single = result.lines.first, single.confidence >= line.confidence
                    else { return nil }
                    return single.text
                }
            }
            if lines != best.lines {
                return OCRResult(lines: lines, meanConfidence: best.meanConfidence,
                                 emailAlternatives: best.emailAlternatives, usedColumnLayout: best.usedColumnLayout,
                                 textBeforeLocalReview: best.textBeforeLocalReview ?? best.rawText,
                                 rotationDegrees: best.rotationDegrees)
            }
            return best
        }.value
    }
}

// MARK: - OCR 候选与局部复核

enum OCRSelection {
    static func needsRetry(_ result: OCRResult) -> Bool {
        if result.lines.isEmpty { return true }
        let fragments = result.lines.filter { $0.text.count <= 2 }.count
        if fragments * 2 >= result.lines.count { return true }
        let fields = CardFieldParserBridge.parse(result.rawText)
        let identity = fields.name != nil || fields.company != nil
        let contact = fields.mobile != nil || fields.phone != nil || fields.email != nil
        if identity && contact { return false }
        return result.meanConfidence < 0.55 || (!identity && !contact)
    }

    static func prefersUpright(_ candidate: OCRResult, over original: OCRResult) -> Bool {
        guard candidate.rotationDegrees == 0, !candidate.lines.isEmpty,
              candidate.meanConfidence >= original.meanConfidence,
              score(candidate) > score(original) else { return false }
        // 高分也不能用来换掉已有字段、第二个号码或邮箱。
        let old = CardFieldParserBridge.parse(original.rawText)
        let new = CardFieldParserBridge.parse(candidate.rawText)
        let scalar: [KeyPath<ParsedCardFields, String?>] = [\.name, \.company, \.jobTitle, \.website, \.address]
        guard scalar.allSatisfy({ old[keyPath: $0] == nil || new[keyPath: $0] != nil }) else { return false }
        let numbers: [KeyPath<ParsedCardFields, String?>] = [\.mobile, \.phone, \.fax]
        return numbers.allSatisfy {
            ContactValues.phones(new[keyPath: $0]).count >= ContactValues.phones(old[keyPath: $0]).count
        } && ContactValues.emails(new.email).count >= ContactValues.emails(old.email).count
    }

    static func score(_ result: OCRResult) -> Double {
        guard !result.lines.isEmpty else { return 0 }
        let fields = CardFieldParserBridge.parse(result.rawText)
        let numbers = [fields.mobile, fields.phone, fields.fax].flatMap(ContactValues.phones)
        let complete = Set(numbers.map(BusinessCard.digitsOnly).filter { (8...15).contains($0.count) })
        let identity = (fields.name == nil ? 0 : 4) + (fields.company == nil ? 0 : 3)
            + (fields.jobTitle == nil ? 0 : 1)
        let contacts = min(complete.count, 3) * 3 + (fields.email == nil ? 0 : 3)
        let meaningful = result.lines.filter { $0.text.count >= 3 }.count
        return Double(identity + contacts) + Double(result.meanConfidence)
            + Double(meaningful) / Double(result.lines.count)
    }

    // 局部快读与精读已经完全一致。整图复读若仅漏了本地部分的一个点，
    // 且域名与初读相同，可用这条独立证据核对初读中的形近字。
    static func supportsMissingDot(original: String, upright: String?, local: String) -> Bool {
        guard let upright, !upright.contains(" "), original.count <= 320, local.count <= 320,
              let at = local.firstIndex(of: "@"), original.lowercased().hasSuffix(local[at...]),
              original.lowercased().difference(from: local).count <= 4 else { return false }
        return local[..<at].indices.contains { index in
            guard local[index] == "." else { return false }
            var withoutDot = local
            withoutDot.remove(at: index)
            return withoutDot == upright
        }
    }

    static func alternateEmails(original: String, reread: String) -> [String] {
        let existing = Set(ContactValues.emails(CardFieldParserBridge.parse(original).email))
        return ContactValues.emails(CardFieldParserBridge.parse(reread).email)
            .filter { !existing.contains($0) }
    }

    // 仅允许局部复读对短距离的形近字、点号差异达成一致。
    static func isClose(_ original: String, _ candidate: String) -> Bool {
        guard original.count <= 320, candidate.count <= 320 else { return false }
        let difference = candidate.lowercased().difference(from: original.lowercased())
        return !difference.isEmpty && difference.count <= 3 && candidate.count >= 5
    }

    static func headerCompany(_ text: String) -> String? {
        guard let separator = text.firstIndex(of: "•") else { return nil }
        return String(text[..<separator]).trimmingCharacters(in: .whitespaces)
    }

    // 仅改公司中的一个 l → i。快速复读可能省略分隔符，不能据此改写姓名和职位。
    static func reviewCompanyHeader(_ text: String, company: String, accurate: String,
                                    bilingual: String, fast: String) -> String? {
        guard company.count >= 5, text.hasPrefix(company), headerCompany(text) == company,
              let candidate = headerCompany(accurate), candidate == headerCompany(bilingual),
              candidate.count == company.count, fast == candidate || fast.hasPrefix(candidate + " ")
        else { return nil }
        let changes = zip(company, candidate).filter { $0 != $1 }
        guard changes.count == 1, changes[0].0 == "l", changes[0].1 == "i" else { return nil }
        return candidate + text.dropFirst(company.count)
    }

    // 只接受两种尺寸均读到的完整姓名。邮箱仅用于核对全拼，绝不从邮箱生成汉字。
    static func reviewSidewaysName(_ lines: [OCRTextLine],
                                   reread: (OCRTextLine, Bool) -> String?) -> [OCRTextLine] {
        let fields = CardFieldParserBridge.parse(lines.map(\.text).joined(separator: "\n"))
        guard let name = fields.name, name.range(of: #"^\p{Han}{2,4}$"#, options: .regularExpression) != nil,
              let email = fields.email, email.range(of: #"^[A-Za-z]+(?:[._-][A-Za-z]+)*@[^\s@/]+$"#,
                                                     options: .regularExpression) != nil,
              let account = email.components(separatedBy: "@").first,
              !matchesTransliteration(account, in: name) else { return lines }

        let matches = lines.indices.filter { lines[$0].text.contains(name) }
        guard matches.count == 1, let index = matches.first else { return lines }
        let line = lines[index]
        guard line.confidence < 0.6,
              line.text.split(whereSeparator: \.isWhitespace).contains(Substring(name)),
              let range = line.text.range(of: name),
              let local = reread(line, false), local != line.text, local.count == line.text.count,
              local == reread(line, true) else { return lines }

        let prefix = line.text[..<range.lowerBound]
        let suffix = line.text[range.upperBound...]
        guard local.hasPrefix(prefix), local.hasSuffix(suffix) else { return lines }
        let candidate = String(local.dropFirst(prefix.count).dropLast(suffix.count))
        guard candidate.first == name.first,
              candidate.range(of: #"^\p{Han}{2,4}$"#, options: .regularExpression) != nil,
              zip(name, candidate).filter({ $0 != $1 }).count == 1,
              matchesTransliteration(account, in: candidate) else { return lines }

        var revised = lines
        revised[index] = OCRTextLine(text: local, confidence: line.confidence, boundingBox: line.boundingBox)
        var expected = fields
        expected.name = candidate
        // 同行职位、公司等非姓名字段也必须保持不变。
        return CardFieldParserBridge.parse(revised.map(\.text).joined(separator: "\n")) == expected
            ? revised : lines
    }

    static func latinSuffix(_ name: String) -> String? {
        guard let range = name.range(of: #"(?<=\s)[A-Za-z]+(?: [A-Za-z]+)*$"#, options: .regularExpression),
              name.prefix(upTo: range.lowerBound).range(of: #"^\p{Han}+\s+$"#, options: .regularExpression) != nil
        else { return nil }
        return String(name[range])
    }

    static func matchesTransliteration(_ latin: String, in name: String) -> Bool {
        guard let chinese = name.split(separator: " ").first,
              let pinyin = String(chinese).applyingTransform(.toLatin, reverse: false) else { return false }
        return BusinessCard.foldedSearchText(pinyin).filter(\.isLetter) == latin.lowercased().filter(\.isLetter)
    }

    // 竖排重排后点号周围易出现空格。同一行 @ 两侧分别要求两次独立复读一致。
    static func verticalEmail(fast: String, bilingual: String, accurate: String, enlarged: String) -> String? {
        func parts(_ text: String) -> [String] {
            text.lowercased().replacingOccurrences(of: #"\s*\.\s*"#, with: ".", options: .regularExpression)
                .components(separatedBy: "@")
        }
        let reads = [fast, bilingual, accurate, enlarged].map(parts)
        guard reads.allSatisfy({ $0.count == 2 }),
              reads[0][0] == reads[1][0], reads[2][1] == reads[3][1],
              reads.allSatisfy({ $0[1].split(separator: ".").dropLast() == reads[2][1].split(separator: ".").dropLast() }),
              reads[0][0].count == reads[2][0].count, reads[0][0].count == reads[3][0].count
        else { return nil }
        let email = reads[0][0] + "@" + reads[2][1]
        return CardFieldParserBridge.parse(email).email == email ? email : nil
    }

    static func lineCrop(in image: CGImage, box: CGRect, enlarge: Bool = false) -> CGImage? {
        let w = CGFloat(image.width), h = CGFloat(image.height)
        let rect = CGRect(x: box.minX * w, y: (1 - box.maxY) * h,
                          width: box.width * w, height: box.height * h)
            .insetBy(dx: -6, dy: -4).integral
            .intersection(CGRect(x: 0, y: 0, width: w, height: h))
        guard !rect.isEmpty, let crop = image.cropping(to: rect) else { return nil }
        let scale = enlarge ? min(3.0, 2400.0 / Double(crop.width), 180.0 / Double(crop.height)) : 1
        guard scale >= 1, let context = CGContext(data: nil,
            width: Int(Double(crop.width) * scale), height: Int(Double(crop.height) * scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return crop }
        context.interpolationQuality = .high
        context.draw(crop, in: CGRect(x: 0, y: 0, width: context.width, height: context.height))
        return context.makeImage()
    }
}

/// 浅底深字、字形正立的竖排版式。仅生成 OCR 候选，不改变用户保存的图片。
enum VerticalCardLayout {
    private static func runs(_ counts: [Int], gap: Int) -> [Range<Int>] {
        var out: [Range<Int>] = []
        for i in counts.indices where counts[i] >= 2 {
            if let last = out.last, i - last.upperBound <= gap {
                out[out.count - 1] = last.lowerBound..<(i + 1)
            } else {
                out.append(i..<(i + 1))
            }
        }
        return out
    }

    private static func gray(_ w: Int, _ h: Int) -> CGContext? {
        CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
    }

    static func reflow(_ image: CGImage) -> CGImage? {
        let scale = min(1.0, 1800.0 / Double(max(image.width, image.height)))
        let w = Int(Double(image.width) * scale), h = Int(Double(image.height) * scale)
        guard min(w, h) >= 160, let input = gray(w, h), let data = input.data else { return nil }
        input.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        let pixels = data.assumingMemoryBound(to: UInt8.self)
        let stride = input.bytesPerRow
        var horizontal = [Int](repeating: 0, count: w)
        for y in 0..<h {
            for x in 0..<w where pixels[y * stride + x] < 120 { horizontal[x] += 1 }
        }
        let gap = min(6, max(2, min(w, h) / 125))
        let columns = runs(horizontal.map { $0 >= 5 ? $0 : 0 }, gap: gap).filter { $0.count > 2 && $0.count < w / 7 }
        guard (3...36).contains(columns.count) else { return nil }
        var groups: [[CGRect]] = []
        for column in columns {
            var vertical = [Int](repeating: 0, count: h)
            for y in 0..<h {
                for x in column where pixels[y * stride + x] < 120 { vertical[y] += 1 }
            }
            let letters = runs(vertical, gap: gap).filter { $0.count > 1 }
            guard !letters.isEmpty, letters.count <= 48 else { continue }
            var boxes: [CGRect] = []
            for letter in letters {
                var left = column.upperBound, right = column.lowerBound
                for y in letter {
                    for x in column where pixels[y * stride + x] < 120 {
                        left = min(left, x)
                        right = max(right, x)
                    }
                }
                guard right > left else { continue }
                boxes.append(CGRect(x: left, y: letter.lowerBound,
                                    width: right - left + 1, height: letter.count))
            }
            if !boxes.isEmpty { groups.append(boxes) }
        }
        guard groups.filter({ $0.count >= 3 }).count >= 3 else { return nil }
        let glyphs = groups.flatMap { $0 }
        guard !glyphs.isEmpty else { return nil }
        let heights = glyphs.map(\.height).sorted()
        let unit = heights[heights.count / 2]
        guard unit >= 6, unit <= CGFloat(h) / 6,
              let bottom = glyphs.map(\.maxY).max() else { return nil }

        // 前列写到底而后一列明显较短时，把换列的尾部接回同一行。
        var rows: [[CGRect]] = []
        for group in groups {
            if let end = rows.last?.last, let tail = group.last,
               end.maxY >= bottom - unit, tail.maxY < bottom - 2 * unit {
                rows[rows.count - 1].append(contentsOf: group)
            } else {
                rows.append(group)
            }
        }
        let pitch = Int(ceil(unit * 2.3))
        let maxWidth = rows.map { row in
            row.reduce(32) { $0 + Int($1.width) + Int(unit) }
        }.max() ?? 0
        let height = pitch * rows.count
        guard maxWidth > 0, maxWidth <= 4096, height <= 4096,
              let output = gray(maxWidth, height), let source = input.makeImage() else { return nil }
        output.setFillColor(gray: 1, alpha: 1)
        output.fill(CGRect(x: 0, y: 0, width: maxWidth, height: height))
        for (index, row) in rows.enumerated() {
            var x: CGFloat = 12
            let baseline = CGFloat(height - (index + 1) * pitch) + unit * 0.5
            var previous: CGRect?
            for box in row {
                guard box.height <= unit * 1.65, let character = source.cropping(to: box) else { return nil }
                let gapAbove = box.minY - (previous?.maxY ?? box.minY)
                if gapAbove > unit, row.count >= 9 { x += unit * 0.55 }
                let rise = box.width > box.height * 2 ? unit * 0.4 : 0
                let target = CGRect(x: x.rounded(), y: (baseline + rise).rounded(),
                                    width: box.width, height: box.height)
                output.draw(character, in: target)
                x += box.width + max(2, unit * 0.12)
                previous = box
            }
        }
        return output.makeImage()
    }
}

// MARK: - 透视校正

/// 透视校正器：把「归一化、左上角原点」的四角映射到 Core Image 坐标并执行
/// `CIPerspectiveCorrection`。自动检测与手动调整共用这一份实现。
enum CardPerspectiveCorrector {

    private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    /// 校正图和文字复读使用相同的顺时针角度。只渲染新像素，不改原图。
    static func rotated(_ image: UIImage, by rotation: ReadingRotation) -> UIImage? {
        guard rotation != .up else { return image }
        guard let pixels = image.normalizedUpImage().cgImage else { return nil }
        let output = CIImage(cgImage: pixels).oriented(rotation.orientation)
        guard let upright = ciContext.createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: upright, scale: image.scale, orientation: .up)
    }

    /// 分列重排后的坐标只属于 OCR 排版，不能拿它旋转名片。
    static func uprightImage(_ image: UIImage, for ocr: OCRResult) async -> UIImage? {
        guard !ocr.usedColumnLayout, let turn = ReadingRotation(rawValue: ocr.rotationDegrees)
        else { return image }
        guard turn != .up else { return image }
        return await Task.detached(priority: .userInitiated) { rotated(image, by: turn) }.value
    }

    /// - Parameters:
    ///   - image: 已做方向归一化（orientation == .up）的图片
    ///   - quad: 归一化四角，原点左上（与 UI 一致）
    static func correctPerspective(image: UIImage, quad: ManualCardQuad) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        return correctPerspective(cgImage: cgImage, quad: quad)
    }

    static func correctPerspective(cgImage: CGImage, quad: ManualCardQuad) -> UIImage? {
        let input = CIImage(cgImage: cgImage)
        let extent = input.extent
        guard extent.width > 0, extent.height > 0 else { return nil }

        // UI 坐标（左上原点）→ Core Image 坐标（左下原点）
        func point(_ normalized: CGPoint) -> CGPoint {
            CGPoint(
                x: normalized.x * extent.width + extent.origin.x,
                y: (1 - normalized.y) * extent.height + extent.origin.y
            )
        }

        guard let filter = CIFilter(name: "CIPerspectiveCorrection") else {
            return nil
        }
        filter.setValue(input, forKey: kCIInputImageKey)
        filter.setValue(CIVector(cgPoint: point(quad.topLeft)), forKey: "inputTopLeft")
        filter.setValue(CIVector(cgPoint: point(quad.topRight)), forKey: "inputTopRight")
        filter.setValue(CIVector(cgPoint: point(quad.bottomRight)), forKey: "inputBottomRight")
        filter.setValue(CIVector(cgPoint: point(quad.bottomLeft)), forKey: "inputBottomLeft")

        guard let output = filter.outputImage else { return nil }
        let outputExtent = output.extent.integral
        guard outputExtent.width >= 200,
              outputExtent.height >= 120,
              outputExtent.isInfinite == false else {
            return nil
        }

        guard let corrected = ciContext.createCGImage(output, from: outputExtent) else {
            return nil
        }
        return UIImage(cgImage: corrected)
    }
}

// MARK: - 区域检测 + 透视校正

struct VisionCardRectangleCorrector: CardRectangleCorrecting {

    func correct(_ image: UIImage) async -> CardCorrectionOutcome {
        await Task.detached(priority: .userInitiated) {
            let normalized = image.normalizedUpImage()

            guard let cgImage = normalized.cgImage else {
                return CardCorrectionOutcome(
                    originalImage: image,
                    processedImage: image,
                    didDetectCardBoundary: false,
                    detectionConfidence: 0
                )
            }

            guard let quad = Self.detectLargestRectangle(in: cgImage) else {
                return CardCorrectionOutcome(
                    originalImage: image,
                    processedImage: normalized,
                    didDetectCardBoundary: false,
                    detectionConfidence: 0
                )
            }

            // Vision 四角（归一化、左下原点）→ ManualCardQuad（归一化、左上原点）
            let manualQuad = Self.manualQuad(from: quad)

            guard let corrected = CardPerspectiveCorrector.correctPerspective(
                image: normalized,
                quad: manualQuad
            ) else {
                return CardCorrectionOutcome(
                    originalImage: image,
                    processedImage: normalized,
                    didDetectCardBoundary: true,
                    detectionConfidence: quad.confidence,
                    detectedQuad: manualQuad
                )
            }

            return CardCorrectionOutcome(
                originalImage: image,
                processedImage: corrected,
                didDetectCardBoundary: true,
                detectionConfidence: quad.confidence,
                detectedQuad: manualQuad
            )
        }.value
    }

    // MARK: 检测

    private struct Quad {
        let topLeft: CGPoint
        let topRight: CGPoint
        let bottomRight: CGPoint
        let bottomLeft: CGPoint
        let confidence: Float
    }

    static func detectedCorners(in image: CGImage) -> ManualCardQuad? {
        detectLargestRectangle(in: image).map(manualQuad)
    }

    private static func detectLargestRectangle(in cgImage: CGImage) -> Quad? {
        let request = VNDetectRectanglesRequest()
        request.maximumObservations = 1
        request.minimumConfidence = 0.55
        request.minimumAspectRatio = 0.15
        request.maximumAspectRatio = 1.0
        request.quadratureTolerance = 30
        request.minimumSize = 0.2

        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }

        guard let observation = request.results?.first else { return nil }

        // 面积过小的矩形通常是桌面纹理或卡片局部，直接放弃。
        let area = observation.boundingBox.width * observation.boundingBox.height
        guard area >= 0.12 else { return nil }

        return Quad(
            topLeft: observation.topLeft,
            topRight: observation.topRight,
            bottomRight: observation.bottomRight,
            bottomLeft: observation.bottomLeft,
            confidence: observation.confidence
        )
    }

    /// Vision 的归一化坐标原点在左下，这里翻转成 UI 的左上原点。
    private static func manualQuad(from quad: Quad) -> ManualCardQuad {
        ManualCardQuad(
            topLeft: CGPoint(x: quad.topLeft.x, y: 1 - quad.topLeft.y),
            topRight: CGPoint(x: quad.topRight.x, y: 1 - quad.topRight.y),
            bottomRight: CGPoint(x: quad.bottomRight.x, y: 1 - quad.bottomRight.y),
            bottomLeft: CGPoint(x: quad.bottomLeft.x, y: 1 - quad.bottomLeft.y)
        )
    }
}

// MARK: - 解析器桥接

enum CardFieldParserBridge {
    static func parse(_ rawText: String) -> ParsedCardFields {
        let result = BusinessCardFieldParser.parse(rawText: rawText)
        return ParsedCardFields(
            name: result.name,
            company: result.company,
            jobTitle: result.jobTitle,
            mobile: result.mobile,
            phone: result.phone,
            fax: result.fax,
            email: result.email,
            website: result.website,
            address: result.address
        )
    }
}

// MARK: - 流水线

struct CardScanPipeline {

    private let recognizer: any CardTextRecognizing
    private let corrector: any CardRectangleCorrecting

    init(
        recognizer: any CardTextRecognizing = VisionCardTextRecognizer(),
        corrector: any CardRectangleCorrecting = VisionCardRectangleCorrector()
    ) {
        self.recognizer = recognizer
        self.corrector = corrector
    }

    // MARK: 分步 API（便于取景页展示阶段进度）

    func correct(_ image: UIImage) async -> CardCorrectionOutcome {
        await corrector.correct(image)
    }

    /// 用用户手动指定的四角重新做透视校正。
    ///
    /// - 只生成校正图，由校对页提供可选的重新识别操作；
    /// - 编辑模式（mode == .edit）不支持手动校正，调用方会隐藏入口；
    /// - `quad` 为归一化坐标、原点左上（ManualCardQuad）。
    func correctWithManualQuad(
        _ image: UIImage,
        quad: ManualCardQuad
    ) async -> CardCorrectionOutcome {
        let validatedQuad = quad.clamped()

        return await Task.detached(priority: .userInitiated) {
            let normalized = image.normalizedUpImage()

            guard validatedQuad.isValid,
                  let corrected = CardPerspectiveCorrector.correctPerspective(
                      image: normalized,
                      quad: validatedQuad
                  ) else {
                return CardCorrectionOutcome(
                    originalImage: image,
                    processedImage: normalized,
                    didDetectCardBoundary: false,
                    detectionConfidence: 0,
                    detectedQuad: validatedQuad
                )
            }

            // 手动四角来自原图。按新裁剪内容判断方向，不能沿用上一张图的识别角度。
            let turn = corrected.cgImage.map { ReadingRotation.detect(in: $0) } ?? .up
            return CardCorrectionOutcome(
                originalImage: image,
                processedImage: CardPerspectiveCorrector.rotated(corrected, by: turn) ?? corrected,
                didDetectCardBoundary: true,
                detectionConfidence: 1,
                detectedQuad: validatedQuad
            )
        }.value
    }

    func recognize(_ image: UIImage) async throws -> OCRResult {
        try await recognizer.recognizeText(in: image)
    }

    func extract(_ rawText: String) -> ParsedCardFields {
        CardFieldParserBridge.parse(rawText)
    }

    func reviewWarnings(ocr: OCRResult, fields: ParsedCardFields, detected: Bool) -> [String] {
        var warnings: [String] = []

        if !detected {
            warnings.append("未检测到清晰的名片边缘，已使用原图识别")
        }
        if ocr.rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            warnings.append("未识别到文字，请手动填写字段")
        } else if ocr.meanConfidence > 0, ocr.meanConfidence < 0.6 {
            warnings.append("整体识别置信度较低，请逐项核对")
        }

        let numbers = [fields.mobile, fields.phone, fields.fax].flatMap(ContactValues.phones)
        if numbers.contains(where: { BusinessCard.digitsOnly($0).count < 8 }) {
            warnings.append("号码较短，请核对国家码、区号和完整号码")
        }
        if let name = fields.name {
            let uncertain = ocr.lines.contains { $0.text.contains(name) && $0.confidence < 0.6 }
            if let latin = OCRSelection.latinSuffix(name),
               uncertain || !OCRSelection.matchesTransliteration(latin, in: name) {
                warnings.append("请对照原图核对姓名中的英文拼写：\(latin)")
            } else if uncertain {
                warnings.append("姓名识别置信度较低，请核对“\(name)”。")
            }
        }
        if ocr.usedColumnLayout {
            warnings.append("已按竖排列重排识别，请对照原图检查姓名和断行。")
        }
        if !ocr.emailAlternatives.isEmpty {
            warnings.append("邮箱多次识别不一致，请核对。另一次读到 " + ocr.emailAlternatives.joined(separator: " / "))
        } else if ocr.lines.contains(where: { $0.text.contains("@") }) {
            warnings.append("请对照原图核对邮箱中的点号及容易混淆的字母。")
        }
        let fragments = ocr.lines.filter { $0.text.count <= 2 }.count
        if !ocr.lines.isEmpty && (fragments * 2 > ocr.lines.count ||
            (numbers.isEmpty && fields.email == nil && fields.website == nil)) {
            warnings.append("文字零散或未找到联系方式。请对照原图，必要时调整边角后重新识别。")
        }
        return warnings
    }

    func makeDraft(
        originalImage: UIImage,
        outcome: CardCorrectionOutcome,
        ocr: OCRResult,
        fields: ParsedCardFields,
        source: CardSource
    ) async -> ScanDraft {
        let upright = await CardPerspectiveCorrector.uprightImage(outcome.processedImage, for: ocr)
        let warnings = reviewWarnings(ocr: ocr, fields: fields, detected: outcome.didDetectCardBoundary)
        let snapshot = ocr.snapshot(fields: fields)
        return ScanDraft(
            originalImage: originalImage,
            processedImage: upright ?? outcome.processedImage,
            rawText: ocr.rawText,
            confidence: ocr.meanConfidence,
            didDetectCardBoundary: outcome.didDetectCardBoundary,
            source: source,
            parsed: fields,
            warnings: warnings,
            evidence: ScanEvidence(initial: snapshot, latest: snapshot, cropChanged: false,
                                   processedImageIsUpright: upright != nil),
            emailAlternatives: ocr.emailAlternatives
        )
    }

    /// 无文字 / OCR 失败时的兜底草稿：保留原图，字段全空，交给人工录入。
    func makeManualDraft(
        originalImage: UIImage,
        source: CardSource,
        reason: String?
    ) -> ScanDraft {
        var warnings = ["未能自动识别，请手动填写名片信息"]
        if let reason, !reason.isEmpty {
            warnings.append(reason)
        }
        return ScanDraft(
            originalImage: originalImage,
            processedImage: originalImage,
            rawText: "",
            confidence: 0,
            didDetectCardBoundary: false,
            source: source,
            parsed: ParsedCardFields(),
            warnings: warnings
        )
    }

    // MARK: 模拟拍摄

    /// 使用示例名片（TC01）走同一套规则解析器，保证演示结果与真实链路一致。
    func makeSimulatedDraft() -> ScanDraft {
        let capture = SampleCardFactory.makeCapture()
        let ocr = OCRResult(
            lines: capture.ocrLines,
            meanConfidence: 0.94
        )
        let fields = extract(capture.rawText)
        return ScanDraft(
            originalImage: capture.photo,
            processedImage: capture.croppedCard,
            rawText: capture.rawText,
            confidence: ocr.meanConfidence,
            didDetectCardBoundary: true,
            source: .camera,
            parsed: fields,
            warnings: []
        )
    }
}

// MARK: - UIImage 方向归一化

extension UIImage {
    /// 把 EXIF 方向烘焙进像素，确保 Vision / Core Image 使用同一套坐标系。
    /// 已经在 `.up` 的图片直接返回，避免无意义的重新渲染。
    func normalizedUpImage() -> UIImage {
        guard imageOrientation != .up else { return self }

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = max(scale, 1)
        format.opaque = false

        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
