//
//  EvaluationEvidenceTests.swift
//  CamCardClone
//
//  30 张测试名片的证据采集（无头 / macOS）：
//  图片 → CardScanPipeline（Vision 区域检测 + 透视校正 + Vision OCR）→ 字段抽取
//  → 写出 Reports/RevisionResults/ocr_results.json，供 Scripts/evaluate.py 计算准确率。
//
//  运行：
//    swift test --disable-sandbox --filter EvaluationEvidenceTests
//  （需要完整磁盘访问权限以允许 Vision 框架工作）
//

import XCTest
import Foundation
import UIKit

@testable import CamCardAppCore
@testable import CamCardCore

final class EvaluationEvidenceTests: XCTestCase {

    // MARK: - 数据模型

    private struct GroundTruthSample: Decodable {
        let id: String
        let scenario: String
        let raw_text: String
    }

    private struct ResultsFile: Encodable {
        let generatedAt: String
        let environment: String
        let imageCount: Int
        let results: [CaseResult]
    }

    private struct BaselineFile: Encodable {
        let generatedAt: String
        let source: String
        let caseCount: Int
        let results: [BaselineResult]
    }

    private struct BaselineResult: Encodable {
        let id: String
        let scenario: String
        let fields: ParsedFields
    }

    private struct CaseResult: Encodable {
        let id: String
        let scenario: String
        let imagePath: String
        let ocrRawText: String
        let textBeforeLocalReview: String?
        let rotationDegrees: Int
        let usedColumnLayout: Bool
        let emailAlternatives: [String]
        let ocrLines: [OCRLine]
        let meanConfidence: Float
        let didDetectCardBoundary: Bool
        let detectionConfidence: Float
        let fields: ParsedFields
        let durationMilliseconds: Double
    }

    private struct OCRLine: Encodable {
        let text: String
        let confidence: Float
    }

    private struct ParsedFields: Encodable {
        let name: String?
        let company: String?
        let jobTitle: String?
        let mobile: String?
        let phone: String?
        let fax: String?
        let email: String?
        let website: String?
        let address: String?
    }

    // MARK: - 测试

    func testVerticalFixtureProducesHorizontalCandidate() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let card = try XCTUnwrap(UIImage(contentsOfFile: root.appendingPathComponent("Fixtures/Images/TC07.png").path))
        let original = try XCTUnwrap(card.cgImage)
        let candidate = try XCTUnwrap(VerticalCardLayout.reflow(original))
        XCTAssertGreaterThan(candidate.width, 100)
        XCTAssertGreaterThan(candidate.height, 100)
    }

    func testGenerateEvaluationResultsForAll30Cards() async throws {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()   // ReferenceSuiteEvaluationTests
            .deletingLastPathComponent()   // Tests
            .deletingLastPathComponent()   // Source
            .deletingLastPathComponent()   // 仓库根目录

        let groundTruthURL = repoRoot.appendingPathComponent("ground_truth.json")
        let imagesDirectory = repoRoot.appendingPathComponent("Fixtures/Images", isDirectory: true)
        let resultsDirectory = repoRoot.appendingPathComponent("Reports/RevisionResults", isDirectory: true)
        try FileManager.default.createDirectory(at: resultsDirectory, withIntermediateDirectories: true)

        let decoder = JSONDecoder()
        let samples = try decoder.decode(
            [GroundTruthSample].self,
            from: Data(contentsOf: groundTruthURL)
        )
        XCTAssertEqual(samples.count, 30, "Ground Truth 应包含 30 条样例")

        let pipeline = CardScanPipeline()
        var results: [CaseResult] = []
        var baselineResults: [BaselineResult] = []

        for sample in samples {
            let imageURL = imagesDirectory.appendingPathComponent("\(sample.id).png")
            guard let image = UIImage(contentsOfFile: imageURL.path) else {
                XCTFail("无法读取测试图片：\(imageURL.path)")
                continue
            }

            let start = Date()
            let outcome = await pipeline.correct(image)
            let ocr: OCRResult
            do {
                ocr = try await pipeline.recognize(outcome.processedImage)
            } catch {
                XCTFail("\(sample.id) OCR 失败：\(error)")
                continue
            }
            let fields = pipeline.extract(ocr.rawText)
            let duration = Date().timeIntervalSince(start) * 1000

            // 原文倒序不一定影响字段得分，单独核对这三张的首行。
            if ["TC19", "TC20", "TC28"].contains(sample.id) {
                XCTAssertEqual(ocr.lines.first?.text, sample.raw_text.components(separatedBy: "\n").first,
                               "\(sample.id) 原文应按阅读顺序排列")
            }

            // 基线：直接用 Ground Truth 原文走同一套字段抽取（排除 OCR 影响）。
            let baselineFields = pipeline.extract(sample.raw_text)
            baselineResults.append(
                BaselineResult(
                    id: sample.id,
                    scenario: sample.scenario,
                    fields: ParsedFields(
                        name: baselineFields.name,
                        company: baselineFields.company,
                        jobTitle: baselineFields.jobTitle,
                        mobile: baselineFields.mobile,
                        phone: baselineFields.phone,
                        fax: baselineFields.fax,
                        email: baselineFields.email,
                        website: baselineFields.website,
                        address: baselineFields.address
                    )
                )
            )

            results.append(
                CaseResult(
                    id: sample.id,
                    scenario: sample.scenario,
                    imagePath: "Fixtures/Images/\(sample.id).png",
                    ocrRawText: ocr.rawText,
                    textBeforeLocalReview: ocr.textBeforeLocalReview,
                    rotationDegrees: ocr.rotationDegrees,
                    usedColumnLayout: ocr.usedColumnLayout,
                    emailAlternatives: ocr.emailAlternatives,
                    ocrLines: ocr.lines.map { OCRLine(text: $0.text, confidence: $0.confidence) },
                    meanConfidence: ocr.meanConfidence,
                    didDetectCardBoundary: outcome.didDetectCardBoundary,
                    detectionConfidence: outcome.detectionConfidence,
                    fields: ParsedFields(
                        name: fields.name,
                        company: fields.company,
                        jobTitle: fields.jobTitle,
                        mobile: fields.mobile,
                        phone: fields.phone,
                        fax: fields.fax,
                        email: fields.email,
                        website: fields.website,
                        address: fields.address
                    ),
                    durationMilliseconds: (duration * 10).rounded() / 10
                )
            )
            print("✅ \(sample.id) \(sample.scenario) • \(Int(duration))ms • fields=\(fields.summaryForLog)")
        }

        XCTAssertEqual(results.count, 30, "应采集到 30 条评测结果")

        guard results.count == samples.count else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let file = ResultsFile(
            generatedAt: ISO8601DateFormatter().string(from: Date()),
            environment: "macOS \(ProcessInfo.processInfo.operatingSystemVersionString)",
            imageCount: results.count,
            results: results
        )
        let data = try encoder.encode(file)
        let outputURL = resultsDirectory.appendingPathComponent("ocr_results.json")
        try data.write(to: outputURL, options: .atomic)
        print("📄 评测结果已写入 \(outputURL.path)")

        let baselineFile = BaselineFile(
            generatedAt: ISO8601DateFormatter().string(from: Date()),
            source: "ground_truth.raw_text → CardFieldParserBridge",
            caseCount: baselineResults.count,
            results: baselineResults
        )
        let baselineData = try encoder.encode(baselineFile)
        let baselineURL = resultsDirectory.appendingPathComponent("parser_results.json")
        try baselineData.write(to: baselineURL, options: .atomic)
        print("📄 抽取基线已写入 \(baselineURL.path)")
    }
}

// MARK: - 日志辅助

private extension ParsedCardFields {
    var summaryForLog: String {
        var parts: [String] = []
        if let name { parts.append("name=\(name)") }
        if let company { parts.append("company=\(company)") }
        if let jobTitle { parts.append("title=\(jobTitle)") }
        if let mobile { parts.append("mobile=\(mobile)") }
        if let phone { parts.append("phone=\(phone)") }
        if let email { parts.append("email=\(email)") }
        if let website { parts.append("website=\(website)") }
        if let address { parts.append("address=\(address)") }
        return parts.joined(separator: ",")
    }
}

// dsh 的额外输入单独校验，不进入固定 30 张的分母。
extension EvaluationEvidenceTests {
    private func regressionScan(_ file: String) async throws -> (OCRResult, ParsedCardFields) {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let image = try XCTUnwrap(UIImage(contentsOfFile: root.appendingPathComponent("Fixtures/Regression/\(file).png").path))
        let pipeline = CardScanPipeline()
        let corrected = await pipeline.correct(image)
        let ocr = try await pipeline.recognize(corrected.processedImage)
        let fields = pipeline.extract(ocr.rawText)
        print("\(file) rotationDegrees=\(ocr.rotationDegrees) fields=\(fields.summaryForLog)")
        return (ocr, fields)
    }

    func testRotatedCardsKeepReadingOrderAndEmail() async throws {
        for id in ["TC14", "TC20"] {
            let expected = id == "TC14"
                ? ["市城市规划研究院", "罗建国", "高级工程师", "T", "F", "luo.jianguo@example.cn", "长沙市"]
                : ["仁和医院", "邵怀瑾", "主任医师", "M", "T", "F", "shao.huaijin@example.com", "武汉市"]
            for degrees in [90, 180] {
                let file = "\(id)-rot\(degrees)"
                let (ocr, fields) = try await regressionScan(file)
                XCTAssertEqual(ocr.rotationDegrees, degrees, file)
                XCTAssertEqual(ocr.lines.count, expected.count, file)
                for (line, prefix) in zip(ocr.lines, expected) {
                    XCTAssertTrue(line.text.lowercased().hasPrefix(prefix.lowercased()), "\(file) \(line.text) ≠ \(prefix)")
                }
                XCTAssertEqual(fields.company, expected[0], file)
                XCTAssertEqual(fields.name, expected[1], file)
                XCTAssertEqual(fields.email, expected[expected.count - 2], file)
                XCTAssertTrue(ocr.emailAlternatives.isEmpty, file)
                if id == "TC14" {
                    XCTAssertFalse(try XCTUnwrap(fields.address).contains(expected[0]), file)
                }
            }
        }
    }

    func testTC01RotatedNameAndOriginalEvidence() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let original = try XCTUnwrap(UIImage(contentsOfFile: root.appendingPathComponent("Fixtures/Images/TC01.png").path))
        let input = try XCTUnwrap(CardPerspectiveCorrector.rotated(original, by: .right))
        let pipeline = CardScanPipeline()
        let crop = await pipeline.correct(input)
        let ocr = try await pipeline.recognize(crop.processedImage)
        let fields = pipeline.extract(ocr.rawText)
        print("TC01-rot270", ocr.rotationDegrees, ocr.textBeforeLocalReview ?? "首读", ocr.rawText)
        XCTAssertEqual(ocr.rotationDegrees, 270)
        XCTAssertTrue(ocr.rawText.contains("陈亦舟"))
        XCTAssertEqual(fields.name, "陈亦舟")
        XCTAssertEqual(fields.company, "星澜科技（深圳）有限公司")
        XCTAssertEqual(fields.jobTitle, "产品总监")
        XCTAssertEqual(fields.mobile, "13800001234")
        XCTAssertEqual(fields.phone, "075500005678")
        XCTAssertEqual(fields.email, "chen.yizhou@example.com")
        XCTAssertEqual(fields.website, "https://www.example.com")
        XCTAssertEqual(fields.address?.filter { !$0.isWhitespace }, "深圳市南山区科苑南路0000号8栋1201")
        XCTAssertNil(fields.fax)
        let draft = await pipeline.makeDraft(originalImage: input, outcome: crop, ocr: ocr,
                                             fields: fields, source: .photoLibrary)
        XCTAssertTrue(draft.originalImage === input)
        XCTAssertEqual(draft.evidence.initial.textBeforeLocalReview, ocr.textBeforeLocalReview)
        XCTAssertEqual(draft.evidence.latest.fields, fields)
        XCTAssertEqual(draft.evidence.processedImageIsUpright, true)
    }

    func testSideways270FieldsAndUprightDraft() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let pipeline = CardScanPipeline()
        for id in ["TC14", "TC20", "TC04"] {
            let input: UIImage
            if id == "TC14" {
                // 直接使用 dsh 当时保存的失败图片，防止重新编码影响复现。
                input = try XCTUnwrap(UIImage(contentsOfFile: root.appendingPathComponent(
                    "Fixtures/Orientation/TC14-rot270.png").path))
            } else {
                let card = try XCTUnwrap(UIImage(contentsOfFile: root.appendingPathComponent(
                    "Fixtures/Images/\(id).png").path))
                input = try XCTUnwrap(CardPerspectiveCorrector.rotated(card, by: .right))
            }
            let outcome = await pipeline.correct(input)
            let ocr = try await pipeline.recognize(outcome.processedImage)
            let fields = pipeline.extract(ocr.rawText)
            print("\(id)-rot270 \(ocr.rotationDegrees)° confidence=\(ocr.meanConfidence) \(fields)")
            XCTAssertEqual(ocr.rotationDegrees, 270, id)
            XCTAssertFalse(ocr.usedColumnLayout)
            let draft = await pipeline.makeDraft(originalImage: input, outcome: outcome, ocr: ocr,
                                                 fields: fields, source: .photoLibrary)
            XCTAssertTrue(draft.originalImage === input)
            XCTAssertEqual(draft.evidence.processedImageIsUpright, true)
            let upright = try XCTUnwrap(draft.processedImage?.cgImage)
            XCTAssertGreaterThan(upright.width, upright.height)
            XCTAssertEqual(ReadingRotation.detect(in: upright), .up)
            if id == "TC14" {
                XCTAssertEqual(fields.name, "罗建国")
                XCTAssertEqual(fields.company, "市城市规划研究院")
                XCTAssertEqual(fields.jobTitle, "高级工程师")
                XCTAssertNil(fields.mobile)
                XCTAssertEqual(fields.phone, "073100002727")
                XCTAssertEqual(fields.fax, "073100002828")
                XCTAssertEqual(fields.email, "luo.jianguo@example.cn")
                XCTAssertEqual(fields.address?.filter { !$0.isWhitespace }, "长沙市岳麓区岳麓大道0000号规划大厦9层")
                XCTAssertNil(fields.website)
                XCTAssertTrue(ocr.emailAlternatives.isEmpty)
            } else {
                XCTAssertEqual(fields.email, id == "TC20" ? "shao.huaijin@example.com" : "muqing.zhou@example.com")
                XCTAssertEqual(fields.fax, id == "TC20" ? "02700003939" : "01000007777")
            }
        }
    }

    func testBlankVisionProducesManualEntryWarning() async throws {
        let scanner = CardScanPipeline()
        let blank = makePackageTestImage()
        let outcome = await scanner.correct(blank)
        let result = try await scanner.recognize(outcome.processedImage)
        XCTAssertTrue(result.rawText.isEmpty)
        let draft = await scanner.makeDraft(originalImage: blank, outcome: outcome, ocr: result,
                                            fields: scanner.extract(result.rawText), source: .photoLibrary)
        XCTAssertEqual(draft.parsed, ParsedCardFields())
        XCTAssertTrue(draft.warnings.contains { $0.contains("未识别到文字") })
    }

    func testLegacyCardImagesAreUprightWithoutRewritingFiles() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: temp) }
        let manager = CardImageFileManager(baseDirectory: temp)
        let pipeline = CardScanPipeline()
        for (file, turn) in [("TC14-rot90", ReadingRotation.right), ("TC20-rot180", .down)] {
            let url = root.appendingPathComponent("Fixtures/Regression/\(file).png")
            let original = try XCTUnwrap(UIImage(contentsOfFile: url.path))
            let outcome = await pipeline.correct(original)
            let crop = outcome.processedImage
            XCTAssertEqual(ReadingRotation.detect(in: try XCTUnwrap(crop.cgImage)), turn)
            if turn == .right {
                // 同一张竖向副本再翻转 180°，确认另一个横转方向及正向不重复旋转。
                let other = try XCTUnwrap(CardPerspectiveCorrector.rotated(crop, by: .down))
                XCTAssertEqual(ReadingRotation.detect(in: try XCTUnwrap(other.cgImage)), .left)
                let upright = try XCTUnwrap(CardPerspectiveCorrector.rotated(other, by: .left))
                XCTAssertEqual(ReadingRotation.detect(in: try XCTUnwrap(upright.cgImage)), .up)
                XCTAssertTrue(CardPerspectiveCorrector.rotated(upright, by: .up) === upright)
            }
            let id = UUID()
            let path = try manager.saveProcessed(crop, cardID: id)
            let raw = try manager.saveOriginal(original, cardID: id)
            for (key, perspective) in [(path, false), (raw, true)] {
                let bytes = try XCTUnwrap(manager.imageData(named: key))
                for size in [420, 1800] {
                    let corrected = await CardImageLoader.shared.image(
                        relativePath: key, using: manager, maxPixelSize: CGFloat(size),
                        adjustment: .detect(perspective: perspective))
                    let pixels = try XCTUnwrap(corrected?.cgImage)
                    XCTAssertGreaterThan(pixels.width, pixels.height, file)
                    if size == 1800 {
                        let read = try await pipeline.recognize(try XCTUnwrap(corrected))
                        XCTAssertEqual(read.rotationDegrees, 0, file)
                        XCTAssertEqual(pipeline.extract(read.rawText).name, turn == .right ? "罗建国" : "邵怀瑾")
                    }
                }
                let unchanged = await CardImageLoader.shared.image(relativePath: key, using: manager, maxPixelSize: 1800)
                XCTAssertEqual(ReadingRotation.detect(in: try XCTUnwrap(unchanged?.cgImage)), turn)
                XCTAssertEqual(manager.imageData(named: key), bytes)
            }
        }
    }

    func testSyntheticContactLines() async throws {
        for (file, mobile, website) in [
            ("synthetic-01-basic", "+14155550123", "https://www.example.com/alice"),
            ("synthetic-02-tricky", "+14155550198", "https://www.example.com/illume"),
            ("synthetic-03-two-emails", "+14155550123", "https://alpinefreight.example"),
            ("synthetic-04-no-email", "+13125550187", nil),
            ("synthetic-05-uppercase", "+14155550123", "https://www.example.com/ALICE"),
            ("synthetic-06-legit-english-name", "+14155550198", nil)
        ] {
            let (_, fields) = try await regressionScan(file)
            XCTAssertEqual(fields.mobile, mobile, file)
            XCTAssertEqual(fields.website, website, file)
            if file == "synthetic-03-two-emails" {
                XCTAssertEqual(fields.email, "s.marchetti@alpinefreight.example / orders@alpinefreight.example")
            }
            if file == "synthetic-04-no-email" { XCTAssertNil(fields.email) }
            if file == "synthetic-06-legit-english-name" { XCTAssertEqual(fields.name, "Li Ming") }
        }
    }
}
