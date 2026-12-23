//
//  ReferenceSuiteHeadlessTests.swift
//  CamCardClone
//
//  T01–T20 Reference Test Suite 的无头部分（macOS / SwiftPM，不依赖模拟器 UI）。
//
//  覆盖：
//  - T04 拍摄进入识别流程（无相机时的等价路径：CameraSource == .camera）
//  - T05 相册导入进入识别流程（CameraSource == .photoLibrary）
//  - T06 名片边界检测（检测成功 / 降级 / 手动四角兜底）
//  - T07 OCR 产生原始文本
//  - T08 结构化字段抽取（与 Ground Truth 对照）
//  - T09 缺失字段不得虚构
//  - T10 多电话（Mobile / Office / Fax）字段处理
//  - T11 人工校正后保存修改结果
//  - T19 vCard 导出字段映射
//
//  说明：T01/T02/T03/T12/T13/T14/T15/T16/T17/T18/T20 的 UI 部分见
//  CamCardAppUITests/ReferenceSuiteUITests.swift。
//

import XCTest
import SwiftData
import Contacts
import UIKit

@testable import CamCardAppCore
@testable import CamCardCore

/// 默认 OCR 夹具（T04/T05/T07 共用）。
private let defaultOCRLines: [OCRTextLine] = [
    OCRTextLine(text: "星澜科技（深圳）有限公司", confidence: 0.96, boundingBox: .init(x: 0.1, y: 0.82, width: 0.8, height: 0.06)),
    OCRTextLine(text: "产品总监  陈亦舟", confidence: 0.94, boundingBox: .init(x: 0.1, y: 0.7, width: 0.8, height: 0.06)),
    OCRTextLine(text: "Mobile 138 0000 1234", confidence: 0.95, boundingBox: .init(x: 0.1, y: 0.56, width: 0.8, height: 0.06)),
    OCRTextLine(text: "E-mail: Chen.Yizhou@Example.com", confidence: 0.93, boundingBox: .init(x: 0.1, y: 0.44, width: 0.8, height: 0.06))
]

@MainActor
final class ReferenceSuiteHeadlessTests: XCTestCase {

    // MARK: - 夹具

    private var tempRoot: URL!
    private var container: ModelContainer!
    private var imageManager: CardImageFileManager!
    private var store: CardStore!

    override func setUp() async throws {
        tempRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("ReferenceSuiteHeadlessTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)

        container = try CardRepository.makeInMemoryContainer()
        imageManager = CardImageFileManager(baseDirectory: tempRoot)
        let repository = CardRepository(
            context: container.mainContext,
            imageFileManager: imageManager
        )
        store = CardStore(repository: repository, imageFileManager: imageManager)
    }

    override func tearDown() async throws {
        if let tempRoot {
            try? FileManager.default.removeItem(at: tempRoot)
        }
        container = nil
        store = nil
    }

    // MARK: - 工具

    private func makeMockPipeline(
        detected: Bool,
        ocrLines: [OCRTextLine] = defaultOCRLines,
        failingOCR: Bool = false
    ) -> CardScanPipeline {
        CardScanPipeline(
            recognizer: MockTextRecognizer(lines: ocrLines, failing: failingOCR),
            corrector: MockRectangleCorrector(detected: detected)
        )
    }

    private func waitUntil(
        timeout: TimeInterval = 5,
        _ condition: @escaping @MainActor () -> Bool
    ) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return condition()
    }

    private func loadGroundTruth() throws -> [GroundTruthSample] {
        let url = try XCTUnwrap(
            Bundle.module.url(
                forResource: "ground_truth",
                withExtension: "json",
                subdirectory: "Fixtures"
            ),
            "缺少 ground_truth.json 夹具"
        )
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode([GroundTruthSample].self, from: data)
    }

    private func sample(_ id: String, in samples: [GroundTruthSample]) throws -> GroundTruthSample {
        try XCTUnwrap(samples.first { $0.id == id }, "缺少测试样例 \(id)")
    }

    // MARK: - T04 拍摄 → 识别流程

    func test_T04_captureImage_entersRecognitionFlow() async throws {
        let viewModel = CardScannerViewModel(pipeline: makeMockPipeline(detected: true))
        let image = makePackageTestImage()

        viewModel.process(image: image, source: .camera)

        let entered = await waitUntil { viewModel.reviewPresented }
        XCTAssertTrue(entered, "❌ T04：拍摄图片后没有进入校对/识别流程")
        XCTAssertFalse(viewModel.isProcessing)
        XCTAssertEqual(viewModel.draft?.source, .camera)
        XCTAssertEqual(viewModel.stage, .ready)
    }

    // MARK: - T05 相册导入 → 识别流程

    func test_T05_photoLibraryImage_entersRecognitionFlow() async throws {
        let viewModel = CardScannerViewModel(pipeline: makeMockPipeline(detected: true))
        let image = makePackageTestImage()

        viewModel.process(image: image, source: .photoLibrary)

        let entered = await waitUntil { viewModel.reviewPresented }
        XCTAssertTrue(entered, "❌ T05：相册导入后没有进入识别流程")
        XCTAssertEqual(viewModel.draft?.source, .photoLibrary)
        XCTAssertFalse((viewModel.draft?.rawText ?? "").isEmpty, "导入后应产生 OCR 原始文本")
    }

    // MARK: - T06 名片边界检测 / 降级 / 手动四角

    func test_T06_boundaryDetection_success_fallback_and_manualQuad() async throws {
        let image = makePackageTestImage()

        // 1) 检测成功：产出校正图且 draft 标记为已检测。
        let detectedPipeline = makeMockPipeline(detected: true)
        let detectedOutcome = await detectedPipeline.correct(image)
        XCTAssertTrue(detectedOutcome.didDetectCardBoundary)
        XCTAssertFalse(detectedOutcome.processedImage === image, "检测成功时应产出独立的校正图")
        XCTAssertNotNil(detectedOutcome.detectedQuad)

        // 2) 检测失败：降级为原图，且不产生「已校正」标记。
        let failedPipeline = makeMockPipeline(detected: false)
        let failedOutcome = await failedPipeline.correct(image)
        XCTAssertFalse(failedOutcome.didDetectCardBoundary)
        XCTAssertTrue(failedOutcome.processedImage === image, "检测失败应降级使用原图")

        // 3) 手动四角兜底：用有效四角重新做透视校正。
        let manualOutcome = await detectedPipeline.correctWithManualQuad(
            image,
            quad: ManualCardQuad(
                topLeft: CGPoint(x: 0.10, y: 0.12),
                topRight: CGPoint(x: 0.90, y: 0.10),
                bottomRight: CGPoint(x: 0.92, y: 0.88),
                bottomLeft: CGPoint(x: 0.08, y: 0.90)
            )
        )
        XCTAssertTrue(manualOutcome.didDetectCardBoundary, "手动四角应生成校正结果")
        XCTAssertNotNil(manualOutcome.processedImage.cgImage)
        let topLeftX = try XCTUnwrap(manualOutcome.detectedQuad?.topLeft.x)
        XCTAssertEqual(topLeftX, 0.10, accuracy: 0.0001)
    }

    // MARK: - T07 OCR 原始文本

    func test_T07_ocr_producesRawText() async throws {
        let viewModel = CardScannerViewModel(pipeline: makeMockPipeline(detected: true))
        viewModel.process(image: makePackageTestImage(), source: .camera)

        _ = await waitUntil { viewModel.draft != nil }
        let draft = try XCTUnwrap(viewModel.draft)

        XCTAssertTrue(draft.rawText.contains("星澜科技（深圳）有限公司"))
        XCTAssertTrue(draft.rawText.contains("Mobile 138 0000 1234"))
        XCTAssertGreaterThan(draft.confidence, 0.9)
    }

    // MARK: - T08 结构化字段抽取

    func test_T08_structuredExtraction_matchesGroundTruth() throws {
        let samples = try loadGroundTruth()

        for id in ["TC01", "TC04", "TC05"] {
            let sample = try sample(id, in: samples)
            let parsed = CardFieldParserBridge.parse(sample.raw_text)
            let expected = sample.ground_truth

            XCTAssertEqual(parsed.name, expected.name, "\(id) name")
            XCTAssertEqual(parsed.company, expected.company, "\(id) company")
            XCTAssertEqual(parsed.jobTitle, expected.jobTitle, "\(id) jobTitle")
            XCTAssertEqual(parsed.mobile, expected.mobile, "\(id) mobile")
            XCTAssertEqual(parsed.phone, expected.phone, "\(id) phone")
            XCTAssertEqual(parsed.email, expected.email, "\(id) email")
            XCTAssertEqual(parsed.website, expected.website, "\(id) website")
            XCTAssertEqual(parsed.address, expected.address, "\(id) address")
        }
    }

    // MARK: - T09 缺失字段不得虚构

    func test_T09_missingFields_areNil_notFabricated() throws {
        let samples = try loadGroundTruth()

        let tc02 = try sample("TC02", in: samples)
        let parsed02 = CardFieldParserBridge.parse(tc02.raw_text)
        XCTAssertNil(parsed02.email, "❌ T09：名片没有邮箱时不得虚构 Email")
        XCTAssertNil(parsed02.website, "❌ T09：名片没有网址时不得虚构 Website")

        let tc03 = try sample("TC03", in: samples)
        let parsed03 = CardFieldParserBridge.parse(tc03.raw_text)
        XCTAssertNil(parsed03.website, "❌ T09：名片没有网址时不得虚构 Website")
        XCTAssertNotNil(parsed03.email)
    }

    // MARK: - T10 多电话（手机 / 座机 / 传真）

    func test_T10_multiplePhones_areClassifiedCorrectly() throws {
        let samples = try loadGroundTruth()
        let tc04 = try sample("TC04", in: samples)
        let parsed = CardFieldParserBridge.parse(tc04.raw_text)

        XCTAssertEqual(parsed.mobile, tc04.ground_truth.mobile, "手机号应归入 mobile")
        XCTAssertEqual(parsed.phone, tc04.ground_truth.phone, "座机应归入 phone")

        // 传真单独保留，且不得混入手机 / 座机。
        let fax = try XCTUnwrap(tc04.ground_truth.fax)
        XCTAssertEqual(parsed.fax, fax)
        let faxDigits = fax.filter(\.isNumber)
        XCTAssertFalse((parsed.phone ?? "").contains(faxDigits), "❌ T10：传真混入了办公电话")
        XCTAssertFalse((parsed.mobile ?? "").contains(faxDigits), "❌ T10：传真混入了手机")

        // 手机号也不得混入座机。
        XCTAssertNotEqual(parsed.mobile, parsed.phone)
    }

    // MARK: - T11 人工校正后保存

    func test_T11_manualCorrection_savesEditedValues() async throws {
        let samples = try loadGroundTruth()
        let tc01 = try sample("TC01", in: samples)
        let parsed = CardFieldParserBridge.parse(tc01.raw_text)

        let draft = ScanDraft(
            originalImage: makePackageTestImage(),
            processedImage: makePackageTestImage(width: 900, height: 560),
            rawText: tc01.raw_text,
            confidence: 0.94,
            didDetectCardBoundary: true,
            source: .camera,
            parsed: parsed,
            warnings: []
        )

        let viewModel = CardCorrectionViewModel(mode: .create(draft), store: store)
        viewModel.values.name = "手动修改姓名"
        viewModel.values.company = "手动修改公司"
        viewModel.values.mobile = "13900001111"

        let card = await viewModel.save()
        let saved = try XCTUnwrap(card, "❌ T11：人工校正后的保存失败")

        XCTAssertEqual(saved.name, "手动修改姓名")
        XCTAssertEqual(saved.company, "手动修改公司")
        XCTAssertEqual(saved.mobile, "13900001111")
        XCTAssertEqual(store.cards.count, 1)

        // 图片已落盘，且数据库保存的是相对路径。
        XCTAssertFalse(saved.originalImageFilename.isEmpty)
        let imageURL = try XCTUnwrap(store.imageFileManager.imageURL(for: saved.originalImageFilename))
        XCTAssertTrue(FileManager.default.fileExists(atPath: imageURL.path), "保存后原图应已落盘")
    }

    func testT20EmptyOCRAllowsManualCorrectionOnlyAfterValidation() async throws {
        let scanner = CardScannerViewModel(pipeline: makeMockPipeline(detected: false, ocrLines: []))
        scanner.process(image: makePackageTestImage(), source: .photoLibrary)
        await scanner.activeTask?.value
        let empty = try XCTUnwrap(scanner.draft)
        XCTAssertTrue(scanner.reviewPresented)
        XCTAssertFalse(scanner.isProcessing)
        XCTAssertEqual(empty.parsed, ParsedCardFields())
        XCTAssertTrue(empty.warnings.contains { $0.contains("未识别到文字") })
        let editor = CardCorrectionViewModel(mode: .create(empty), store: store)
        let invalid = await editor.save()
        XCTAssertNil(invalid)
        XCTAssertEqual(store.count(), 0)
        editor.values.name = "人工录入"
        let saved = await editor.save()
        XCTAssertEqual(saved?.name, "人工录入")
        XCTAssertEqual(store.count(), 1)
    }

    func testT20ThrownOCRRetainsPhotoForManualEntry() async throws {
        let scanner = CardScannerViewModel(pipeline: makeMockPipeline(detected: true, failingOCR: true))
        let image = makePackageTestImage()
        scanner.process(image: image, source: .photoLibrary)
        await scanner.activeTask?.value
        XCTAssertFalse(scanner.isProcessing)
        XCTAssertFalse(scanner.reviewPresented)
        XCTAssertNil(scanner.draft)
        let failure = try XCTUnwrap(scanner.failure)
        XCTAssertTrue(failure.image === image)
        scanner.startManualEntry(from: failure)
        XCTAssertNil(scanner.failure)
        XCTAssertTrue(scanner.reviewPresented)
        XCTAssertTrue(scanner.draft?.originalImage === image)
        XCTAssertEqual(scanner.draft?.parsed, ParsedCardFields())
        XCTAssertEqual(store.count(), 0)
    }

    func testT20CancelledOCRCannotReplaceReselectedPhoto() async throws {
        let delayed = DelayedRecognition()
        let scanner = CardScannerViewModel(pipeline: CardScanPipeline(
            recognizer: delayed, corrector: MockRectangleCorrector(detected: true)))
        scanner.process(image: makePackageTestImage(), source: .camera)
        let old = try XCTUnwrap(scanner.activeTask)
        await delayed.waitForStart()
        scanner.cancelCurrentTask()
        XCTAssertFalse(scanner.isProcessing)
        XCTAssertNil(scanner.detectedQuad)
        XCTAssertFalse(scanner.reviewPresented)
        let next = makePackageTestImage()
        scanner.process(image: next, source: .photoLibrary)
        await scanner.activeTask?.value
        let id = try XCTUnwrap(scanner.draft?.id)
        await delayed.finish()
        await old.value
        XCTAssertEqual(scanner.draft?.id, id)
        XCTAssertTrue(scanner.draft?.originalImage === next)
        XCTAssertTrue(scanner.reviewPresented)
        XCTAssertNil(scanner.failure)
        XCTAssertFalse(scanner.isProcessing)
    }

    func testT20ConcurrentSavesAndRepeatedEditsKeepOneRecord() async throws {
        let create = CardCorrectionViewModel(mode: .create(draft("张三")), store: store)
        create.values.name = "张三"
        create.values.company = "测试公司"
        let first = Task { await create.save() }
        let second = Task { await create.save() }
        let results = await [first.value, second.value].compactMap { $0 }
        XCTAssertEqual(results.count, 1)
        let card = try XCTUnwrap(results.first)
        for index in 1...3 {
            let edit = CardCorrectionViewModel(mode: .edit(card), store: store)
            edit.values.name = "连续编辑\(index)"
            let updated = await edit.save()
            XCTAssertEqual(updated?.id, card.id)
            store.reload()
            XCTAssertEqual(store.cards.map(\.name), [edit.values.name])
        }
    }

    // MARK: - 期末反馈回归

    private func draft(_ raw: String) -> ScanDraft {
        ScanDraft(originalImage: makePackageTestImage(),
                  processedImage: makePackageTestImage(width: 900, height: 560),
                  rawText: raw, confidence: 0.9, didDetectCardBoundary: true,
                  source: .photoLibrary, parsed: CardFieldParserBridge.parse(raw))
    }

    func testContactBoundariesAndVCardRoundTrip() async throws {
        let tc08 = try sample("TC08", in: loadGroundTruth())
        let scan = draft(tc08.raw_text)
        var values = scan.fields
        XCTAssertNil(scan.parsed.fax)
        values.mobile = "13300001212/13800001313"
        values.email = "one@example.com / two@example.com"
        let card = try await store.createCard(from: scan, values: values)
        let repo = CardRepository(context: container.mainContext, imageFileManager: imageManager)
        for token in ["13300001212", "13800001313", "138-0000-1313", "two@example.com"] {
            XCTAssertEqual(try repo.search(token).map(\.id), [card.id])
        }
        XCTAssertTrue(try repo.search("121213800").isEmpty)
        XCTAssertTrue(try repo.search("苏晚 121213800").isEmpty)
        XCTAssertFalse(card.searchIndex.contains("121213800"))
        XCTAssertTrue(store.hasPotentialDuplicate(for: CardFormValues(mobile: "13800001313")))
        for separator in ["/", " / ", "，", ";"] {
            card.mobile = "13300001212" + separator + "13800001313"
            let vcf = ContactExporter().vCard(for: card)
            XCTAssertEqual(vcf.components(separatedBy: "TEL;TYPE=CELL:").count - 1, 2)
            let contacts = try CNContactVCardSerialization.contacts(with: Data(vcf.utf8))
            let contact = try XCTUnwrap(contacts.first)
            let phones = contact.phoneNumbers.map { BusinessCard.digitsOnly($0.value.stringValue) }
            XCTAssertEqual(Set(phones), Set(["13300001212", "13800001313", "01000001414"]))
            XCTAssertEqual(contact.emailAddresses.count, 2)
        }
    }

    func testRecropProtectsManualEditsAndKeepsEvidence() async throws {
        let scan = draft("Original Studio\nMobile 13800000000\nold@example.com")
        let model = CardCorrectionViewModel(mode: .create(scan), store: store)
        model.edit(.name, text: "用户姓名")
        model.clear(.email)
        model.applyManualCorrection(makePackageTestImage())
        XCTAssertTrue(model.needsRecognition)
        await model.recognizeAgain(using: makeMockPipeline(detected: true, failingOCR: true))
        XCTAssertEqual(model.rawText, scan.rawText)
        XCTAssertTrue(model.needsRecognition)
        XCTAssertNotNil(model.errorMessage)
        await model.recognizeAgain(using: makeMockPipeline(detected: true))
        XCTAssertFalse(model.needsRecognition)
        XCTAssertEqual(model.values.name, "用户姓名")
        XCTAssertTrue(model.values.email.isEmpty)
        XCTAssertEqual(model.values.mobile, "13800001234")
        let result = await model.save()
        let saved = try XCTUnwrap(result)
        XCTAssertNil(saved.email)
        let evidence = try XCTUnwrap(saved.scanEvidence)
        XCTAssertEqual(evidence.initial.rawText, scan.rawText)
        XCTAssertEqual(evidence.latest.fields.email, "chen.yizhou@example.com")
        XCTAssertFalse(evidence.cropChanged)
    }

    func testFragmentWarningEvenWithHighMeanConfidence() {
        let lines = ["明", "顾执", "W", "道", "清"].map {
            OCRTextLine(text: $0, confidence: 0.88, boundingBox: .zero)
        }
        let ocr = OCRResult(lines: lines, meanConfidence: 0.88)
        let pipeline = makeMockPipeline(detected: true)
        let warnings = pipeline.reviewWarnings(ocr: ocr, fields: pipeline.extract(ocr.rawText), detected: true)
        XCTAssertTrue(warnings.contains { $0.contains("零散") })
    }

    func testDiskReopenAfterFaxEditAndDeleteByID() async throws {
        let url = tempRoot.appendingPathComponent("isolated.store")
        @MainActor func diskStore() throws -> (CardStore, ModelContainer) {
            let database = try CardRepository.makePersistentContainer(storeURL: url)
            let repo = CardRepository(context: database.mainContext, imageFileManager: imageManager)
            return (CardStore(repository: repo, imageFileManager: imageManager), database)
        }
        let id: UUID
        do {
            let (db, database) = try diskStore()
            defer { withExtendedLifetime(database) {} }
            let scan = draft(try sample("TC04", in: loadGroundTruth()).raw_text)
            let card = try await db.createCard(from: scan, values: scan.fields)
            id = card.id
            var edited = CardFormValues(card: card)
            XCTAssertEqual(edited.fax, "01000007777")
            edited.fax = "01000007778"
            edited.name = "校对后"
            try db.updateCard(card, with: edited)
            try db.addTag("供应商", to: card)
            try db.updateNotes("已确认", for: card)
        }
        let (reopened, database) = try diskStore()
        defer { withExtendedLifetime(database) {} }
        let card = try XCTUnwrap(reopened.cards.first)
        XCTAssertEqual(card.id, id)
        XCTAssertEqual(card.name, "校对后")
        XCTAssertEqual(card.tags, ["供应商"])
        XCTAssertEqual(card.notes, "已确认")
        XCTAssertEqual(card.scanEvidence?.initial.fields.fax, "01000007777")
        XCTAssertEqual(card.fax, "01000007778")
        XCTAssertEqual(card.mobile, "13600005555")
        XCTAssertEqual(card.phone, "01000006666")
        XCTAssertTrue(ContactExporter().vCard(for: card).contains("TEL;TYPE=WORK,FAX:01000007778"))
        let original = card.originalImageFilename
        let processed = try XCTUnwrap(card.processedImageFilename)
        XCTAssertNotNil(imageManager.loadImage(named: original))
        XCTAssertNotNil(imageManager.loadImage(named: processed))
        let list = CardListViewModel(store: reopened)
        XCTAssertTrue(list.openDetail(cardID: id))
        list.route.removeAll()
        list.deleteAfterDismissal(id: id)
        XCTAssertNil(list.deletionError)
        XCTAssertTrue(list.rows.isEmpty)
        XCTAssertFalse(imageManager.fileExists(named: original))
        XCTAssertFalse(imageManager.fileExists(named: processed))
        let (finalStore, finalDatabase) = try diskStore()
        withExtendedLifetime(finalDatabase) { XCTAssertTrue(finalStore.cards.isEmpty) }
    }

    // MARK: - R9–R15 二轮回归

    func testPhotoAndSessionRejectOldCallbacksIndependently() {
        var picker = ScanRequestGate()
        var camera = ScanRequestGate()
        let first = picker.current
        let started = camera.current
        let second = picker.advance()
        XCTAssertFalse(picker.accepts(first))
        XCTAssertTrue(camera.accepts(started))
        let resumed = camera.advance()
        XCTAssertTrue(picker.accepts(second))
        XCTAssertFalse(camera.accepts(started))
        XCTAssertTrue(camera.accepts(resumed))
        picker.advance()
        XCTAssertFalse(picker.accepts(second))
    }

    func testRetryOnlyCleansRegisteredUnreferencedImages() async throws {
        let failing = CardImageFileManager(baseDirectory: tempRoot) { _ in
            throw CocoaError(.fileWriteNoPermission)
        }
        let repo = CardRepository(context: container.mainContext, imageFileManager: failing)
        let db = CardStore(repository: repo, imageFileManager: failing)
        let scan = draft("Original Studio\nMobile 13800000000")
        let first = try await db.createCard(from: scan, values: CardFormValues(name: "待删除"))
        let second = try await db.createCard(from: scan, values: CardFormValues(name: "保留"))
        let id = first.id
        let path = first.originalImageFilename
        let keep = second.originalImageFilename
        let untracked = try imageManager.saveOriginal(makePackageTestImage(), cardID: UUID())
        try db.delete(id: id)
        XCTAssertNotNil(db.cleanupWarning)
        XCTAssertNil(try repo.fetch(id: id))
        XCTAssertTrue(imageManager.fileExists(named: path))
        XCTAssertTrue(try imageManager.pendingCleanupIDs().contains(id))
        // 模拟写完标记后进程退出、数据库仍有名片的情况。
        try imageManager.markForCleanup(second.id)
        let recovered = CardRepository(context: container.mainContext, imageFileManager: imageManager)
        let fallback = CardStore(repository: recovered, imageFileManager: imageManager, canRetryCleanup: false)
        fallback.retryImageCleanup()
        XCTAssertTrue(imageManager.fileExists(named: path))
        try recovered.retryImageCleanup()
        XCTAssertFalse(imageManager.fileExists(named: path))
        XCTAssertTrue(imageManager.fileExists(named: keep))
        XCTAssertTrue(imageManager.fileExists(named: untracked))
        XCTAssertTrue(try imageManager.pendingCleanupIDs().isEmpty)
        try recovered.retryImageCleanup()
    }

    func testFilteredSaveRevealsNewCardAndCancelPreservesFilters() async throws {
        let scan = draft("Original Studio")
        let existing = try await store.createCard(from: scan, values: CardFormValues(name: "张三"))
        try store.addTag("客户", to: existing)
        let list = CardListViewModel(store: store)
        list.query = "张三"
        list.toggleTag("客户")
        list.selectSort(.nameAsc)
        list.presentScanner(startsWithPhotoPicker: false)
        list.dismissScanner()
        list.scannerDidDismiss()
        XCTAssertEqual(list.query, "张三")
        XCTAssertTrue(list.isTagSelected("客户"))
        let saved = try await store.createCard(from: scan, values: CardFormValues(name: "李四"))
        list.revealSavedCard(id: saved.id)
        XCTAssertFalse(list.isFiltering)
        XCTAssertEqual(list.sort, .nameAsc)
        XCTAssertTrue(list.rows.contains { $0.id == saved.id })
        XCTAssertEqual(list.savedCardID, saved.id)
        list.didRevealCard(saved.id)
        XCTAssertNil(list.savedCardID)
    }

    func testContactPermissionsAndBilingualExport() throws {
        XCTAssertTrue(ContactExporter.canCreateContact(.authorized))
        XCTAssertFalse(ContactExporter.canCreateContact(.denied))
        XCTAssertFalse(ContactExporter.canCreateContact(.restricted))
        XCTAssertFalse(ContactExporter.canCreateContact(.notDetermined))
        #if compiler(>=6.0) && os(iOS)
        if #available(iOS 18.0, *) {
            XCTAssertTrue(ContactExporter.canCreateContact(.limited))
        }
        #endif
        let card = BusinessCard(name: "周慕青 Zhou Muqing", originalImageFilename: "test.heic")
        let exporter = ContactExporter()
        let contact = exporter.makeContact(for: card)
        XCTAssertEqual(contact.familyName, "周")
        XCTAssertEqual(contact.givenName, "慕青")
        XCTAssertEqual(contact.nickname, "Zhou Muqing")
        let vcf = exporter.vCard(for: card)
        XCTAssertTrue(vcf.contains("FN:周慕青 Zhou Muqing"))
        XCTAssertTrue(vcf.contains("NICKNAME:Zhou Muqing"))
        card.name = "Daniel Okafor"
        XCTAssertTrue(exporter.makeContact(for: card).nickname.isEmpty)
        XCTAssertFalse(exporter.vCard(for: card).contains("NICKNAME:"))
    }

    func testClearAllAndExplicitRestoreOfLatestRecognition() async throws {
        let model = CardCorrectionViewModel(mode: .create(draft("Old Studio\nold@example.com")), store: store)
        for field in CardFormField.allCases { model.clear(field) }
        model.applyManualCorrection(makePackageTestImage())
        model.restoreRecognition()
        XCTAssertTrue(model.values.isEmpty)
        await model.recognizeAgain(using: makeMockPipeline(detected: true))
        XCTAssertTrue(model.values.isEmpty)
        XCTAssertTrue(model.canRestoreRecognition)
        model.restoreRecognition()
        XCTAssertEqual(model.values.email, "chen.yizhou@example.com")
        XCTAssertFalse(model.canRestoreRecognition)
        model.clear(.email)
        await model.recognizeAgain(using: makeMockPipeline(detected: true))
        XCTAssertTrue(model.values.email.isEmpty)
    }

    func testLateOCRDoesNotOverwriteSecondCrop() async {
        let scan = draft("Old Studio")
        let model = CardCorrectionViewModel(mode: .create(scan), store: store)
        let slow = DelayedRecognition()
        let task = Task { @MainActor in
            await model.recognizeAgain(using: CardScanPipeline(recognizer: slow))
        }
        await slow.waitForStart()
        model.applyManualCorrection(makePackageTestImage())
        await model.recognizeAgain(using: makeMockPipeline(detected: true))
        let currentText = model.rawText
        await slow.finish()
        await task.value
        XCTAssertEqual(model.rawText, currentText)
        XCTAssertEqual(model.values.mobile, "13800001234")
        XCTAssertFalse(model.needsRecognition)
        XCTAssertFalse(model.isRecognizing)
    }

    func testAlternateEmailRequiresExplicitChoiceAndProtectsManualInput() {
        let raw = "Old Studio\nIuojianguo@example.cn"
        let candidate = "luo.jianguo@example.cn"
        let scan = ScanDraft(originalImage: makePackageTestImage(), processedImage: nil,
                             rawText: raw, confidence: 0.94, didDetectCardBoundary: false,
                             source: .photoLibrary, parsed: CardFieldParserBridge.parse(raw),
                             emailAlternatives: [candidate])
        let model = CardCorrectionViewModel(mode: .create(scan), store: store)
        XCTAssertEqual(model.suggestedEmail, candidate)
        XCTAssertEqual(model.values.email, "iuojianguo@example.cn")
        model.acceptSuggestedEmail(candidate)
        XCTAssertEqual(model.values.email, candidate)
        XCTAssertEqual(model.rawText, raw)
        model.clear(.email)
        model.acceptSuggestedEmail(candidate)
        XCTAssertTrue(model.values.email.isEmpty)
        model.restoreRecognition()
        model.applyManualCorrection(makePackageTestImage())
        XCTAssertNil(model.suggestedEmail)
    }

    func testSidewaysNameRequiresTwoMatchingReadsAndFullPinyin() {
        func input(_ email: String, confidence: Float = 0.5) -> [OCRTextLine] {
            ["星澜科技（深圳）有限公司", "产品总监 陈亦丹", "Mobile 138 0000 1234", email].map {
                OCRTextLine(text: $0, confidence: confidence, boundingBox: .zero)
            }
        }
        let lines = input("chen.yizhou@example.com")
        let correct = "产品总监 陈亦舟"
        var sizes = [Bool]()
        let revised = OCRSelection.reviewSidewaysName(lines) { _, enlarge in
            sizes.append(enlarge)
            return correct
        }
        XCTAssertEqual(sizes, [false, true])
        var expected = lines
        expected[1] = OCRTextLine(text: correct, confidence: 0.5, boundingBox: .zero)
        XCTAssertEqual(revised, expected)
        XCTAssertEqual(OCRSelection.reviewSidewaysName(lines) { _, large in large ? nil : correct }, lines)
        XCTAssertEqual(OCRSelection.reviewSidewaysName(lines) { _, large in large ? "产品总监 陈亦周" : correct }, lines)
        XCTAssertEqual(OCRSelection.reviewSidewaysName(lines) { _, _ in "技术总监 陈亦舟" }, lines)
        for sample in [input(""), input("cyz@example.com"), input("chen.yizhou2@example.com"),
                       input("chen.yidan@example.com"), input("chen.yizhou@example.com", confidence: 0.95),
                       input("chen.yizhou@example.com / another@example.com")] {
            XCTAssertEqual(OCRSelection.reviewSidewaysName(sample) { _, _ in correct }, sample)
        }
    }

    func testSidewaysNameDoesNotChangeHomophonesOrSurname() {
        for (original, revised, email) in [
            ("李明", "李鸣", "li.ming@example.org"),
            ("张欣", "王欣", "wang.xin@example.org"),
            ("陈宇欣", "陈雨晴", "chen.yuqing@example.org")
        ] {
            let lines = ["示例科技有限公司", "产品总监 " + original, email].map {
                OCRTextLine(text: $0, confidence: 0.5, boundingBox: .zero)
            }
            XCTAssertEqual(CardFieldParserBridge.parse(lines.map(\.text).joined(separator: "\n")).name, original)
            XCTAssertEqual(OCRSelection.reviewSidewaysName(lines) { _, _ in "产品总监 " + revised }, lines)
        }
    }

    func testTC04VCardFileRoundTripAndCleanup() throws {
        let card = BusinessCard(name: "周慕青 Zhou Muqing", company: "澜庭国际酒店集团",
                                jobTitle: "市场总监", mobile: "13600005555", phone: "01000006666",
                                email: "muqing.zhou@example.com", website: "https://www.example.com/lanting",
                                address: "北京市朝阳区建国路", originalImageFilename: "test.heic")
        card.fax = "01000007777"
        let exporter = ContactExporter(exportsDirectory: tempRoot)
        let url = try exporter.makeVCardFile(for: card)
        XCTAssertEqual(url.pathExtension, "vcf")
        let data = try Data(contentsOf: url)
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("FN:周慕青 Zhou Muqing"))
        let contacts = try CNContactVCardSerialization.contacts(with: data)
        XCTAssertEqual(contacts.count, 1)
        let result = try XCTUnwrap(contacts.first)
        XCTAssertEqual(result.familyName, "周")
        XCTAssertEqual(result.givenName, "慕青")
        XCTAssertEqual(result.nickname, "Zhou Muqing")
        XCTAssertEqual(result.organizationName, card.company)
        XCTAssertEqual(result.jobTitle, card.jobTitle)
        XCTAssertEqual(result.phoneNumbers.map { BusinessCard.digitsOnly($0.value.stringValue) }.sorted(),
                       ["01000006666", "01000007777", "13600005555"])
        XCTAssertTrue(result.phoneNumbers.contains { $0.label == CNLabelPhoneNumberWorkFax &&
            BusinessCard.digitsOnly($0.value.stringValue) == card.fax })
        XCTAssertEqual(result.emailAddresses.first?.value as String?, card.email)
        XCTAssertEqual(result.urlAddresses.first?.value as String?, card.website)
        let address = try XCTUnwrap(result.postalAddresses.first?.value)
        XCTAssertEqual(address.state, "北京市")
        XCTAssertEqual(address.city, "北京市")
        XCTAssertEqual(address.street, "朝阳区 建国路")
        XCTAssertEqual(address.city + address.street.filter { !$0.isWhitespace }, card.address)
        exporter.cleanupTemporaryFiles()
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }

    func testSidewaysReviewProtectsContactValuesAndRequiresEvidence() {
        func read(_ lines: [String], confidence: Float) -> OCRResult {
            OCRResult(lines: lines.map { OCRTextLine(text: $0, confidence: confidence, boundingBox: .zero) },
                      meanConfidence: confidence)
        }
        let lines = ["明道律师事务所", "顾清和", "M 13500008888", "F 010-0000 1234",
                     "alice@example.com", "orders@example.com"]
        let original = read(lines, confidence: 0.5)
        XCTAssertTrue(OCRSelection.prefersUpright(read(lines, confidence: 0.8), over: original))
        for index in [3, 5] {
            var fewer = lines
            fewer.remove(at: index)
            fewer.append("高级工程师")
            XCTAssertFalse(OCRSelection.prefersUpright(read(fewer, confidence: 1), over: original))
        }
        XCTAssertFalse(OCRSelection.prefersUpright(read(lines + ["高级工程师"], confidence: 0.4), over: original))
        let local = "lee.lin@example.org"
        for alternative in [nil, "leelin@example.net", "leelina@example.org", "lee.lin@example.org / b@example.org"] {
            XCTAssertFalse(OCRSelection.supportsMissingDot(original: "iee.iin@example.org",
                                                          upright: alternative, local: local))
        }
        XCTAssertTrue(OCRSelection.supportsMissingDot(original: "iee.iin@example.org",
                                                     upright: "leelin@example.org", local: local))
        XCTAssertFalse(OCRSelection.supportsMissingDot(original: "iee.iin@example.net",
                                                      upright: "leelin@example.org", local: local))
    }

    func testOCRRankingAndEmailDisagreement() {
        func result(_ texts: [String], _ confidence: Float) -> OCRResult {
            let lines = texts.map { OCRTextLine(text: $0, confidence: confidence, boundingBox: .zero) }
            return OCRResult(lines: lines, meanConfidence: confidence)
        }
        let broken = result(["明", "顾执", "W", "道", "清"], 0.95)
        let full = result(["明道律师事务所", "顾清和", "M 13500008888"], 0.83)
        XCTAssertTrue(OCRSelection.needsRetry(broken))
        XCTAssertGreaterThan(OCRSelection.score(full), OCRSelection.score(broken))
        XCTAssertFalse(OCRSelection.needsRetry(full))
        for (raw, other) in [("Iuojianguo@example.cn", "luo.jianguo@example.cn"),
                             ("shao.huajjin@example.com", "shao.huaijin@example.com")] {
            var read = result([raw], 0.92)
            read.emailAlternatives = OCRSelection.alternateEmails(original: raw, reread: other)
            let pipeline = CardScanPipeline()
            let fields = pipeline.extract(read.rawText)
            XCTAssertEqual(fields.email, raw.lowercased())
            XCTAssertEqual(read.emailAlternatives, [other])
            let warnings = pipeline.reviewWarnings(ocr: read, fields: fields, detected: true)
            XCTAssertTrue(warnings.contains { $0.contains(other) })
            XCTAssertTrue(OCRSelection.alternateEmails(original: raw, reread: raw).isEmpty)
        }
    }

    // MARK: - T19 vCard 导出字段映射

    func test_T19_vCard_mapsAllFields() throws {
        let card = BusinessCard(
            name: "陈亦舟",
            company: "星澜科技（深圳）有限公司",
            jobTitle: "产品总监",
            mobile: "13800001234",
            phone: "075500005678",
            fax: "075500009999",
            email: "Chen.Yizhou@Example.com",
            website: "www.example.com",
            address: "深圳市南山区科苑南路 0000 号 8 栋 1201",
            tags: ["客户", "展会"],
            notes: "2026 移动计算大会",
            originalImageFilename: "fixture/original.heic"
        )
        card.sanitize()

        let vcard = ContactExporter().vCard(for: card)

        XCTAssertTrue(vcard.hasPrefix("BEGIN:VCARD\r\n"))
        XCTAssertTrue(vcard.contains("VERSION:3.0"))
        XCTAssertTrue(vcard.contains("FN:陈亦舟"), "vCard 缺少姓名映射")
        XCTAssertTrue(vcard.contains("ORG:星澜科技（深圳）有限公司"), "vCard 缺少公司映射")
        XCTAssertTrue(vcard.contains("TITLE:产品总监"), "vCard 缺少职位映射")
        XCTAssertTrue(vcard.contains("TEL;TYPE=CELL:13800001234"), "vCard 缺少手机映射")
        XCTAssertTrue(vcard.contains("TEL;TYPE=WORK,VOICE:075500005678"), "vCard 缺少办公电话映射")
        XCTAssertTrue(vcard.contains("TEL;TYPE=WORK,FAX:075500009999"), "vCard 缺少传真映射")
        XCTAssertTrue(vcard.contains("EMAIL;TYPE=INTERNET:chen.yizhou@example.com"), "vCard 缺少邮箱映射")
        XCTAssertTrue(vcard.contains("URL:https://www.example.com"), "vCard 缺少网址映射")
        XCTAssertTrue(vcard.contains("ADR;TYPE=WORK:"), "vCard 缺少地址映射")
        XCTAssertTrue(vcard.contains("NOTE:2026 移动计算大会"), "vCard 缺少备注映射")
        XCTAssertTrue(vcard.contains("CATEGORIES:客户,展会"), "vCard 缺少标签映射")
        XCTAssertTrue(vcard.contains("UID:\(card.id.uuidString)"))
        XCTAssertTrue(vcard.hasSuffix("END:VCARD\r\n"))
    }
}

// MARK: - 测试替身

private struct MockTextRecognizer: CardTextRecognizing {

    let lines: [OCRTextLine]
    let failing: Bool

    func recognizeText(in image: UIImage) async throws -> OCRResult {
        if failing {
            throw CardScanError.invalidImage
        }
        let mean = lines.isEmpty
            ? 0
            : lines.reduce(Float(0)) { $0 + $1.confidence } / Float(lines.count)
        return OCRResult(lines: lines, meanConfidence: mean)
    }
}

private struct MockRectangleCorrector: CardRectangleCorrecting {

    let detected: Bool

    func correct(_ image: UIImage) async -> CardCorrectionOutcome {
        if detected {
            return CardCorrectionOutcome(
                originalImage: image,
                processedImage: makePackageTestImage(width: 900, height: 560),
                didDetectCardBoundary: true,
                detectionConfidence: 0.9,
                detectedQuad: .cardDefault
            )
        }
        return CardCorrectionOutcome(
            originalImage: image,
            processedImage: image,
            didDetectCardBoundary: false,
            detectionConfidence: 0
        )
    }
}

// MARK: - Ground Truth 夹具模型

private struct GroundTruthSample: Decodable {
    let id: String
    let scenario: String
    let raw_text: String
    let ground_truth: GroundTruthFields
}

private struct GroundTruthFields: Decodable {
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

private actor DelayedRecognition: CardTextRecognizing {
    private var pending: CheckedContinuation<OCRResult, Never>?
    private var started: CheckedContinuation<Void, Never>?

    func recognizeText(in image: UIImage) async throws -> OCRResult {
        // 仅阻塞首个请求，使重选的结果能先返回。
        if pending != nil { return OCRResult(lines: defaultOCRLines, meanConfidence: 0.95) }
        return await withCheckedContinuation { continuation in
            pending = continuation
            started?.resume()
            started = nil
        }
    }

    func waitForStart() async {
        if pending != nil { return }
        await withCheckedContinuation { started = $0 }
    }

    func finish() {
        pending?.resume(returning: OCRResult(lines: [
            OCRTextLine(text: "Late Studio", confidence: 1, boundingBox: .zero)
        ], meanConfidence: 1))
        pending = nil
    }
}

// 用缺少 fax 和 scanEvidenceData 的旧结构创建真实磁盘库，验证新增可选列的轻量迁移。
private enum LegacySchema {
    @Model final class BusinessCard {
        @Attribute(.unique) var id: UUID
        var name: String?
        var company: String?
        var jobTitle: String?
        var mobile: String?
        var phone: String?
        var email: String?
        var website: String?
        var address: String?
        var tags: [String]
        var notes: String?
        var originalImageFilename: String
        var processedImageFilename: String?
        var createdAt: Date
        var updatedAt: Date
        var sourceRaw: String
        var searchIndex: String

        init(id: UUID) {
            self.id = id
            name = "旧联系人"
            phone = "01012345678"
            tags = ["合作方"]
            notes = "升级前"
            originalImageFilename = "legacy/original.jpg"
            createdAt = Date()
            updatedAt = Date()
            sourceRaw = "manual"
            searchIndex = "旧联系人"
        }
    }
}

extension ReferenceSuiteHeadlessTests {
    func testUpgradeStoreWithoutFaxOrEvidence() throws {
        let url = tempRoot.appendingPathComponent("legacy.store")
        let id = UUID()
        try autoreleasepool {
            let schema = Schema([LegacySchema.BusinessCard.self])
            let config = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            let legacy = try ModelContainer(for: schema, configurations: [config])
            legacy.mainContext.insert(LegacySchema.BusinessCard(id: id))
            try legacy.mainContext.save()
        }
        let current = try CardRepository.makePersistentContainer(storeURL: url)
        try withExtendedLifetime(current) {
            let cards = try current.mainContext.fetch(FetchDescriptor<BusinessCard>())
            XCTAssertEqual(cards.count, 1)
            let card = try XCTUnwrap(cards.first)
            XCTAssertEqual(card.id, id)
            XCTAssertEqual(card.name, "旧联系人")
            XCTAssertEqual(card.phone, "01012345678")
            XCTAssertEqual(card.tags, ["合作方"])
            XCTAssertEqual(card.notes, "升级前")
            XCTAssertEqual(card.originalImageFilename, "legacy/original.jpg")
            XCTAssertNil(card.fax)
            XCTAssertNil(card.scanEvidence)
            card.fax = "01012345679"
            try current.mainContext.save()
        }
    }

    func testSearchHighlightsUseQueryTokensAndIndividualNumbers() {
        func matches(_ query: String, _ value: String, phone: Bool = false) -> [String] {
            CardRepository.ParsedQuery(query: query).highlights(in: value, phone: phone, pinyin: !phone)
                .map { String(value[$0]) }
        }
        XCTAssertEqual(matches("138-0000-1313", "138 0000 1313", phone: true), ["138 0000 1313"])
        XCTAssertEqual(matches("138-0000-1313", "13300001212", phone: true), [])
        XCTAssertEqual(matches("xingye", "星野"), ["星野"])
        XCTAssertEqual(matches("xy", "星野"), ["星野"])
        XCTAssertEqual(matches("星野 传媒", "星野文化传媒"), ["星野", "传媒"])
        XCTAssertEqual(matches("li Ming", "LI Ming"), ["LI", "Ming"])
    }

    func testCompanyReviewNeedsAgreementAndPreservesOtherFields() {
        func review(_ accurate: String, _ bilingual: String, _ fast: String) -> String? {
            OCRSelection.reviewCompanyHeader("Rlver Labs• Sam • CEO", company: "Rlver Labs",
                accurate: accurate + " • Sara", bilingual: bilingual + "• Sam", fast: fast)
        }
        XCTAssertEqual(review("River Labs", "River Labs", "River Labs Sam"), "River Labs• Sam • CEO")
        XCTAssertNil(review("River Labs", "Rlver Labs", "River Labs"))
        XCTAssertNil(review("River Labs", "River Labs", "River LabsX"))
        XCTAssertNil(review("Rover Labs", "Rover Labs", "Rover Labs"))
    }

    func testOCRRetryAndLocalReviewSafeguards() {
        let lines = ["周慕青 Zhou Muging", "M 13600005555"].map {
            OCRTextLine(text: $0, confidence: 0.45, boundingBox: .zero)
        }
        let read = OCRResult(lines: lines, meanConfidence: 0.45)
        XCTAssertFalse(OCRSelection.needsRetry(read))
        let pipeline = CardScanPipeline()
        let warnings = pipeline.reviewWarnings(ocr: read, fields: pipeline.extract(read.rawText), detected: true)
        XCTAssertTrue(warnings.contains { $0.contains("姓名") && $0.contains("Muging") })
        XCTAssertFalse(OCRSelection.isClose("alice@one.org", "bob@two.org"))
        XCTAssertNil(OCRSelection.verticalEmail(fast: "alice@one.org", bilingual: "bob@one.org",
                                                accurate: "alice@one.org", enlarged: "alice@one.org"))
        XCTAssertNil(OCRSelection.verticalEmail(fast: "alice@one.org", bilingual: "alice@one.org",
                                                accurate: "alice@two.org", enlarged: "alice@two.org"))
    }

    func testUKPostcodeOnlyCorrectsDigitPosition() {
        let raw = "15 High Street, London SW1A OAA"
        XCTAssertEqual(CardFieldParserBridge.parse(raw).address, "15 High Street, London SW1A 0AA")
        XCTAssertEqual(CardFieldParserBridge.parse("15 High Street, London SW1A 1OO").address,
                       "15 High Street, London SW1A 1OO")
    }
}

extension ReferenceSuiteHeadlessTests {
    func testInternationalOCRNumberSurvivesSaveSearchAndExport() async throws {
        let scan = draft("Alice Johnson\nMobile +1 （415） 555-0123\nFax ＋1（312）555-0187")
        let card = try await store.createCard(from: scan, values: scan.fields)
        XCTAssertEqual(card.mobile, "+14155550123")
        XCTAssertEqual(card.fax, "+13125550187")
        XCTAssertEqual(card.scanEvidence?.initial.rawText, scan.rawText)
        let repo = CardRepository(context: container.mainContext, imageFileManager: imageManager)
        XCTAssertEqual(try repo.search("+1 (415) 555-0123").map(\.id), [card.id])
        let vcf = ContactExporter().vCard(for: card)
        XCTAssertTrue(vcf.contains("TEL;TYPE=CELL:+14155550123"))
        XCTAssertTrue(vcf.contains("TEL;TYPE=WORK,FAX:+13125550187"))
        let contacts = try CNContactVCardSerialization.contacts(with: Data(vcf.utf8))
        let numbers = try XCTUnwrap(contacts.first).phoneNumbers.map { $0.value.stringValue }
        XCTAssertEqual(Set(numbers), Set(["+14155550123", "+13125550187"]))
    }

    func testReviewEvidenceSurvivesManualEditsAndRescan() async throws {
        let image = makePackageTestImage()
        let pipeline = makeMockPipeline(detected: true)
        let outcome = await pipeline.correct(image)
        let first = OCRResult(lines: defaultOCRLines, meanConfidence: 0.9, usedColumnLayout: true,
                              textBeforeLocalReview: "initial reading", rotationDegrees: 90)
        let scan = await pipeline.makeDraft(originalImage: image, outcome: outcome, ocr: first,
                                      fields: pipeline.extract(first.rawText), source: .photoLibrary)
        let model = CardCorrectionViewModel(mode: .create(scan), store: store)
        XCTAssertNil(model.suggestedEmail)
        model.clear(.email)
        model.applyManualCorrection(image)
        let second = OCRResult(lines: defaultOCRLines, meanConfidence: 0.92,
                               textBeforeLocalReview: "second reading", rotationDegrees: 180)
        await model.recognizeAgain(using: CardScanPipeline(recognizer: FixedOCR(result: second)))
        let saved = await model.save()
        let evidence = try XCTUnwrap(saved?.scanEvidence)
        XCTAssertEqual(evidence.initial.textBeforeLocalReview, "initial reading")
        XCTAssertEqual(evidence.initial.usedColumnLayout, true)
        XCTAssertEqual(evidence.initial.rotationDegrees, 90)
        XCTAssertEqual(evidence.latest.textBeforeLocalReview, "second reading")
        XCTAssertEqual(evidence.latest.usedColumnLayout, false)
        XCTAssertEqual(evidence.latest.rotationDegrees, 180)
        XCTAssertEqual(evidence.latest.fields.email, "chen.yizhou@example.com")
        XCTAssertNil(saved?.email)
    }

    func testSavedOrientationUsesCurrentCropAndNeverRotatesTwice() async throws {
        let image = makePackageTestImage(width: 500, height: 800)
        let pipeline = makeMockPipeline(detected: false)
        let outcome = await pipeline.correct(image)
        let ocr = OCRResult(lines: defaultOCRLines, meanConfidence: 0.95, rotationDegrees: 90)
        let scan = await pipeline.makeDraft(originalImage: image, outcome: outcome, ocr: ocr,
                                            fields: pipeline.extract(ocr.rawText), source: .photoLibrary)
        XCTAssertTrue(scan.originalImage === image)
        XCTAssertEqual(scan.displayImage.size, CGSize(width: 800, height: 500))
        let card = try await store.createCard(from: scan, values: scan.fields)
        let path = try XCTUnwrap(card.processedImageFilename)
        XCTAssertEqual(card.correctedImageAdjustment, .unchanged)
        XCTAssertEqual(card.scanEvidence?.latest.rotationDegrees, 90)
        let edit = CardCorrectionViewModel(mode: .edit(card), store: store)
        await edit.loadImagesIfNeeded()
        XCTAssertEqual(edit.originalImage?.size, image.size)
        XCTAssertEqual(edit.displayImage?.size, scan.displayImage.size)

        // 旧版图片本身未旋转，角度只存在于记录中。原图与校正图缓存不能混用。
        var record = try XCTUnwrap(card.scanEvidence)
        record.processedImageIsUpright = nil
        card.scanEvidenceData = try JSONEncoder().encode(record)
        XCTAssertEqual(card.correctedImageAdjustment, .rotate(.right))
        let legacy = await CardImageLoader.shared.image(relativePath: path, using: imageManager,
                                                       adjustment: card.correctedImageAdjustment)
        let untouched = await CardImageLoader.shared.image(relativePath: path, using: imageManager)
        XCTAssertEqual(legacy?.size, image.size)
        XCTAssertEqual(untouched?.size, scan.displayImage.size)
        record.cropChanged = true
        card.scanEvidenceData = try JSONEncoder().encode(record)
        XCTAssertEqual(card.correctedImageAdjustment, .detect(perspective: false))
        card.scanEvidenceData = nil
        XCTAssertEqual(card.correctedImageAdjustment, .detect(perspective: false))
        card.processedImageFilename = nil
        XCTAssertEqual(card.correctedImageAdjustment, .detect(perspective: true))
    }

    func testOlderRecognitionSnapshotDecodesWithoutReviewFields() throws {
        let data = Data(#"{"rawText":"old","confidence":0.8,"fields":{"name":"Lee"}}"#.utf8)
        let snapshot = try JSONDecoder().decode(RecognitionSnapshot.self, from: data)
        XCTAssertEqual(snapshot.fields.name, "Lee")
        XCTAssertNil(snapshot.textBeforeLocalReview)
        XCTAssertNil(snapshot.usedColumnLayout)
        XCTAssertNil(snapshot.rotationDegrees)
    }
}

private struct FixedOCR: CardTextRecognizing {
    let result: OCRResult
    func recognizeText(in image: UIImage) async throws -> OCRResult { result }
}
