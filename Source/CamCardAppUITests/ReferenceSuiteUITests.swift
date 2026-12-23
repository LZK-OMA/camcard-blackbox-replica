//
//  ReferenceSuiteUITests.swift
//  CamCardClone
//
//  T01–T20 Reference Test Suite 的 UI 部分（XCUITest，iPhone 15 模拟器）。
//
//  覆盖：T01, T02, T03, T12, T13, T14, T15, T16, T17, T18, T20
//  无头部分（T04–T11、T19）见 Tests/ReferenceSuiteHeadlessTests/。
//
//  每个用例通过启动参数 `-uiTestResetData` 清空本地数据，保证从确定状态开始；
//  T18 是例外：第一次启动清空，重启时不再带该参数，用于验证持久化。
//

import XCTest
import UIKit

final class ReferenceSuiteUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - 启动 / 通用操作

    private func launchApp(reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = reset ? ["-uiTestResetData"] : ["-uiTestResumeData"]
        app.launch()
        return app
    }

    #if targetEnvironment(simulator)
    func testSimulatedSessionResumesAfterBackground() {
        let app = XCUIApplication()
        app.launchEnvironment["CAMCARD_TEST_CAMERA"] = "photo"
        app.launchArguments = ["-uiTestResetData"]
        app.launch()
        enterScanner(app)
        let shutter = app.buttons["拍摄"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15))
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10)
            || app.state == .runningBackgroundSuspended)
        app.activate()
        let enabled = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND enabled == true"), object: shutter)
        wait(for: [enabled], timeout: 15)
        shutter.tap()
        XCTAssertTrue(app.buttons["使用照片"].waitForExistence(timeout: 10))
    }

    func testSimulatedPermissionDenialOffersFallbacks() {
        let app = XCUIApplication()
        app.launchEnvironment["CAMCARD_TEST_CAMERA"] = "denied"
        app.launchArguments = ["-uiTestResetData"]
        app.launch()
        enterScanner(app)
        XCTAssertTrue(app.staticTexts["无法访问相机"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["去设置"].exists)
        XCTAssertTrue(app.buttons["从相册导入"].exists)
    }

    // 只替代硬件输入。照片确认后仍走实际 Vision 流水线。
    func testSimulatedCaptureFailureRetryRetakeAndConfirm() {
        let app = XCUIApplication()
        app.launchEnvironment["CAMCARD_TEST_CAMERA"] = "failOnce"
        app.launchArguments = ["-uiTestResetData"]
        app.launch()
        enterScanner(app)
        let shutter = app.buttons["拍摄"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15))
        shutter.tap()
        let alert = app.alerts["相机提示"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        alert.buttons["好"].tap()
        shutter.tap()
        XCTAssertTrue(app.buttons["重拍"].waitForExistence(timeout: 10))
        app.buttons["重拍"].tap()
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        XCTAssertTrue(app.buttons["使用照片"].waitForExistence(timeout: 10))
        app.buttons["使用照片"].tap()
        XCTAssertTrue(app.buttons["确认保存"].waitForExistence(timeout: 45))
    }
    #endif

    private func enterScanner(_ app: XCUIApplication) {
        let scanFirst = app.buttons["扫描第一张名片"]
        if scanFirst.waitForExistence(timeout: 15) {
            scanFirst.tap()
            return
        }
        let floating = app.buttons["扫描名片"]
        XCTAssertTrue(floating.waitForExistence(timeout: 15), "❌ 列表页找不到扫描入口")
        floating.tap()
    }

    /// 扫描页 → 使用示例名片 → 校对页（模拟器无相机时的等价全链路）。
    private func sampleFlowToCorrection(_ app: XCUIApplication) {
        enterScanner(app)
        let sample = app.buttons["使用示例名片"]
        XCTAssertTrue(sample.waitForExistence(timeout: 20), "❌ 扫描页未出现「使用示例名片」")
        sample.tap()
        XCTAssertTrue(
            app.buttons["确认保存"].waitForExistence(timeout: 30),
            "❌ 示例名片没有进入校对页"
        )
    }

    private func cardRow(_ app: XCUIApplication, containing text: String = "陈亦舟") -> XCUIElement {
        app.buttons
            .matching(NSPredicate(format: "label CONTAINS %@", text))
            .firstMatch
    }

    private func saveAndRequireCard(
        _ app: XCUIApplication,
        containing text: String = "陈亦舟"
    ) {
        app.buttons["确认保存"].tap()
        XCTAssertTrue(
            cardRow(app, containing: text).waitForExistence(timeout: 30),
            "❌ 保存后列表没有出现名片"
        )
    }

    private func openDetail(_ app: XCUIApplication, containing text: String = "陈亦舟") {
        let row = cardRow(app, containing: text)
        XCTAssertTrue(row.waitForExistence(timeout: 20), "❌ 列表中没有目标名片")
        row.tap()
        XCTAssertTrue(
            app.navigationBars["名片详情"].waitForExistence(timeout: 20),
            "❌ 没有进入名片详情页"
        )
    }

    private func backFromDetail(_ app: XCUIApplication) {
        app.navigationBars["名片详情"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(
            app.navigationBars["名片夹"].waitForExistence(timeout: 15),
            "❌ 返回名片夹失败"
        )
    }

    private func openMoreMenu(_ app: XCUIApplication) {
        let menuButton = app.buttons["更多操作"].firstMatch
        XCTAssertTrue(menuButton.waitForExistence(timeout: 10), "❌ 找不到更多操作菜单")
        // 导航栏的 SwiftUI Menu 在部分 iOS 版本上无法通过 AX 滚动/点击，使用坐标点击兜底。
        menuButton.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    // MARK: - T01 首次启动与空态

    func test_T01_firstLaunch_showsEmptyState() {
        let app = launchApp()

        XCTAssertTrue(
            app.staticTexts["还没有名片"].waitForExistence(timeout: 20),
            "❌ T01：首次启动没有展示空名片夹状态"
        )
        XCTAssertTrue(app.buttons["扫描第一张名片"].exists, "❌ T01：缺少「扫描第一张名片」入口")
        XCTAssertTrue(app.buttons["从相册导入"].exists, "❌ T01：缺少「从相册导入」入口")
        XCTAssertTrue(app.textFields["搜索名片"].exists, "❌ T01：缺少搜索框")
    }

    // MARK: - T02 进入扫描页

    func test_T02_homeToScanner() {
        let app = launchApp()
        enterScanner(app)

        XCTAssertTrue(
            app.buttons["使用示例名片"].waitForExistence(timeout: 20),
            "❌ T02：没有进入扫描/拍摄页面"
        )
        XCTAssertTrue(app.buttons["关闭相机"].exists, "❌ T02：扫描页缺少关闭入口")
    }

    // MARK: - T03 相机权限/硬件不可用时的降级行为

    func test_T03_cameraUnavailable_degradedPageWithFallbacks() {
        let app = launchApp()
        enterScanner(app)

        // 模拟器没有摄像头：App 应进入「无可用相机」降级页，并提供相册/示例名片兜底。
        // 真机权限允许/拒绝的系统弹窗属于手工验证项，见课程报告。
        XCTAssertTrue(
            app.staticTexts["当前设备没有可用相机"].waitForExistence(timeout: 20),
            "❌ T03：无相机设备时没有展示降级页"
        )
        XCTAssertTrue(app.buttons["从相册导入"].exists, "❌ T03：降级页缺少相册入口")
        XCTAssertTrue(app.buttons["使用示例名片"].exists, "❌ T03：降级页缺少示例名片入口")
    }

    // MARK: - T04 拍摄 → 识别流程

    func test_T04_capture_entersRecognitionFlow() {
        let app = launchApp()
        enterScanner(app)

        // 模拟器无相机：使用示例名片走同一条识别/校对流水线；真机走拍摄按钮。
        if app.buttons["使用示例名片"].waitForExistence(timeout: 15) {
            app.buttons["使用示例名片"].tap()
        } else {
            app.buttons["拍摄"].tap()
            let usePhoto = app.buttons["使用照片"]
            XCTAssertTrue(usePhoto.waitForExistence(timeout: 15))
            usePhoto.tap()
        }

        XCTAssertTrue(
            app.buttons["确认保存"].waitForExistence(timeout: 30),
            "❌ T04：拍摄后没有进入识别/校对流程"
        )
    }

    // MARK: - T05 相册导入入口

    func test_T05_photoImport_opensScannerWithPickerPath() {
        let app = launchApp()

        let importButton = app.buttons["从相册导入"]
        XCTAssertTrue(importButton.waitForExistence(timeout: 15), "❌ T05：空态缺少相册入口")
        importButton.tap()

        // 相册选择器是系统组件；这里验证 App 正确进入了「以相册为首屏」的扫描流程。
        // 导入后的识别链路（.photoLibrary 来源）由 T04 + 无头 T05 覆盖。
        XCTAssertTrue(
            app.buttons["关闭相机"].waitForExistence(timeout: 20),
            "❌ T05：从相册导入没有打开扫描页"
        )
    }

    // MARK: - T12 保存后回到列表并出现新名片

    func testRestoreRequiresConfirmationAndReturnsFields() {
        let app = launchApp()
        sampleFlowToCorrection(app)
        openMoreMenu(app)
        app.buttons["清空全部字段"].tap()
        let restore = app.buttons["恢复最近一次识别结果"]
        XCTAssertTrue(restore.waitForExistence(timeout: 10))
        restore.tap()
        let alert = app.alerts["恢复最近一次识别结果？"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        alert.buttons["取消"].tap()
        XCTAssertTrue(restore.waitForExistence(timeout: 10))
        restore.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        alert.buttons["恢复"].tap()
        saveAndRequireCard(app)
    }

    func testSaveWhileFilteringTaggedCardsRevealsUntaggedCard() {
        let app = launchApp()
        let filter = app.buttons["已打标签"]
        XCTAssertTrue(filter.waitForExistence(timeout: 15))
        filter.tap()
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)
        XCTAssertFalse(filter.isSelected)
        XCTAssertTrue(app.buttons["全部"].isSelected)
    }

    func test_T12_save_returnsToListWithNewCard() {
        let app = launchApp()
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)

        XCTAssertTrue(
            app.navigationBars["名片夹"].waitForExistence(timeout: 15),
            "❌ T12：保存后没有回到名片夹"
        )
    }

    // MARK: - T13 详情页展示全部字段

    func test_T13_detail_showsSavedFields() {
        let app = launchApp()
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)
        openDetail(app)

        XCTAssertTrue(app.staticTexts["陈亦舟"].waitForExistence(timeout: 10), "❌ T13：缺少姓名")
        XCTAssertTrue(app.staticTexts["星澜科技（深圳）有限公司"].waitForExistence(timeout: 5), "❌ T13：缺少公司")
        XCTAssertTrue(app.staticTexts["产品总监"].waitForExistence(timeout: 5), "❌ T13：缺少职位")

        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "13800001234")).firstMatch
                .waitForExistence(timeout: 5),
            "❌ T13：缺少手机号"
        )
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "chen.yizhou@example.com")).firstMatch
                .waitForExistence(timeout: 5),
            "❌ T13：缺少邮箱"
        )
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "example.com")).firstMatch
                .exists,
            "❌ T13：缺少网址"
        )
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "科苑南路")).firstMatch
                .waitForExistence(timeout: 5),
            "❌ T13：缺少地址"
        )
    }

    // 在结果包中保留实际页面，便于核对列表对比度和键盘遮挡。
    private func attachScreenshot(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testPreviewReturnsToSameAppearance() throws {
        let app = launchApp()
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)
        openDetail(app)
        app.buttons["原图"].tap()

        // 取导航栏区域平均亮度。允许状态栏和过渡动画的小幅变化，捕获整页明暗翻转。
        func brightness() throws -> Int {
            let image = try XCTUnwrap(app.navigationBars["名片详情"].screenshot().image.cgImage)
            let context = try XCTUnwrap(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8,
                bytesPerRow: 1, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return Int(try XCTUnwrap(context.data).load(as: UInt8.self))
        }
        let before = try brightness()
        app.buttons["查看名片大图"].tap()
        XCTAssertTrue(app.navigationBars["名片原图"].waitForExistence(timeout: 10))
        app.buttons["关闭"].tap()
        XCTAssertTrue(app.navigationBars["名片详情"].waitForExistence(timeout: 10))
        XCTAssertLessThan(abs(try brightness() - before), 50)
        backFromDetail(app)
        XCTAssertTrue(cardRow(app).waitForExistence(timeout: 10))
        attachScreenshot(app, name: "ListAfterPreview")
    }

    func testRecropPreservesClearedEmailAndEditedName() {
        let app = launchApp()
        sampleFlowToCorrection(app)
        app.buttons["清空姓名"].tap()
        let name = app.textFields["请输入姓名"]
        name.tap()
        name.typeText("校对姓名")
        app.buttons["清空邮箱"].tap()
        app.buttons["手动调整名片边角"].tap()
        let reset = app.buttons["重置四角"]
        XCTAssertTrue(reset.waitForExistence(timeout: 10))
        reset.tap()
        let corner = app.descendants(matching: .any)["左上角"].firstMatch
        XCTAssertTrue(corner.waitForExistence(timeout: 5))
        let initialX = corner.frame.midX
        let start = corner.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.3, thenDragTo: start.withOffset(CGVector(dx: 24, dy: 14)))
        XCTAssertGreaterThan(corner.frame.midX, initialX + 10, "左上角未随拖拽移动")
        app.buttons["完成调整边角"].tap()
        let stale = app.staticTexts["校正图已更新，当前文字和置信度仍来自上一次识别。"]
        XCTAssertTrue(stale.waitForExistence(timeout: 10))
        app.buttons["重新识别"].tap()
        let refreshed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: stale)
        wait(for: [refreshed], timeout: 45)
        XCTAssertEqual(name.value as? String, "校对姓名")
        XCTAssertFalse(app.buttons["清空邮箱"].exists)
        saveAndRequireCard(app, containing: "校对姓名")
    }

    func testFaxEditClearAndRelaunch() {
        let app = launchApp()
        sampleFlowToCorrection(app)
        verifyFaxEditClearAndRelaunch(app, name: "陈亦舟", mobile: "13800001234")
    }

    private func clearFax(in app: XCUIApplication, saveTitle: String) {
        let clear = app.buttons["清空传真"]
        let save = app.buttons[saveTitle]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertTrue(clear.waitForExistence(timeout: 5))

        attachScreenshot(app, name: "FaxBeforeScroll")
        // 键盘会改变固定保存栏的位置。从表单左侧图标区拖动，避开正在编辑的输入框。
        for _ in 0..<5 {
            if clear.isHittable { break }
            let top = app.navigationBars.firstMatch.frame.maxY + 16
            let bottom = save.frame.minY - 36
            let distance = min(bottom - top, max(80, clear.frame.midY - (top + bottom) / 2))
            let start = app.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: 40, dy: bottom))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -distance)),
                        withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTAssertTrue(clear.isHittable, "清空传真按钮未露出，按钮 \(clear.frame)，保存栏 \(save.frame)")
        attachScreenshot(app, name: "FaxVisible")
        clear.tap()
        XCTAssertFalse(clear.exists)
    }

    private func verifyFaxEditClearAndRelaunch(_ app: XCUIApplication, name: String, mobile: String) {
        let fax = app.textFields["请输入传真"]
        // 传真持久化直接走详情底栏的编辑入口。T14 单独验证更多菜单中的“编辑字段”。
        func openFaxEditor() {
            let edit = app.buttons["编辑"].firstMatch
            XCTAssertTrue(edit.waitForExistence(timeout: 10))
            edit.tap()
            XCTAssertTrue(app.buttons["保存修改"].waitForExistence(timeout: 10))
        }
        fax.tap()
        fax.typeText("01000007778")
        saveAndRequireCard(app, containing: name)
        app.terminate()
        app.launchArguments = ["-uiTestResumeData"]
        app.launch()
        openDetail(app, containing: name)
        XCTAssertTrue(app.buttons["传真，01000007778"].waitForExistence(timeout: 10))
        openFaxEditor()
        XCTAssertTrue(fax.waitForExistence(timeout: 10))
        XCTAssertEqual(fax.value as? String, "01000007778")
        clearFax(in: app, saveTitle: "保存修改")
        app.buttons["保存修改"].tap()
        XCTAssertTrue(app.navigationBars["名片详情"].waitForExistence(timeout: 15))
        app.terminate()
        app.launch()
        openDetail(app, containing: name)
        XCTAssertFalse(app.buttons["传真，01000007778"].exists)
        openFaxEditor()
        XCTAssertTrue(fax.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["清空传真"].exists)
        XCTAssertEqual(app.textFields["请输入手机号码"].value as? String, mobile)
    }

    // MARK: - T14 编辑姓名并保存

    func test_T14_editName_updatesDetail() {
        let app = launchApp()
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)
        openDetail(app)

        openMoreMenu(app)
        let editEntry = app.buttons["编辑字段"]
        XCTAssertTrue(editEntry.waitForExistence(timeout: 10), "❌ T14：详情页缺少编辑入口")
        editEntry.tap()

        XCTAssertTrue(
            app.buttons["保存修改"].waitForExistence(timeout: 20),
            "❌ T14：没有进入编辑页"
        )

        let clearName = app.buttons["清空姓名"]
        if clearName.waitForExistence(timeout: 5) {
            clearName.tap()
        }
        let nameField = app.textFields["请输入姓名"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 10), "❌ T14：找不到姓名输入框")
        nameField.tap()
        nameField.typeText("测试改名")

        app.buttons["保存修改"].tap()

        XCTAssertTrue(
            app.staticTexts["测试改名"].waitForExistence(timeout: 20),
            "❌ T14：保存后详情页没有更新姓名"
        )
    }

    // MARK: - T15 搜索

    func test_T15_search_byNameOrCompany() {
        let app = launchApp()
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)

        let searchField = app.textFields["搜索名片"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 10), "❌ T15：缺少搜索框")

        searchField.tap()
        searchField.typeText("星澜")
        XCTAssertTrue(
            cardRow(app).waitForExistence(timeout: 15),
            "❌ T15：按公司关键字搜索不到名片"
        )

        attachScreenshot(app, name: "ListSearchHighlight")
        let clearSearch = app.buttons["清除搜索"]
        if clearSearch.waitForExistence(timeout: 5) {
            clearSearch.tap()
        }

        searchField.tap()
        searchField.typeText("不存在的人")
        XCTAssertTrue(
            app.staticTexts["未找到相关名片"].waitForExistence(timeout: 15),
            "❌ T15：搜索无结果时没有展示空结果状态"
        )
    }

    // MARK: - T16 标签

    func test_T16_addTag_andFilterByTag() {
        let app = launchApp()
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)
        openDetail(app)

        let addTagButton = app.buttons["添加标签"]
        XCTAssertTrue(addTagButton.waitForExistence(timeout: 10), "❌ T16：详情页缺少添加标签入口")
        addTagButton.tap()

        let tagNav = app.navigationBars["新增标签"]
        XCTAssertTrue(tagNav.waitForExistence(timeout: 15), "❌ T16：没有打开新增标签面板")

        let tagField = app.textFields["例如：客户 / 展会 / 合作伙伴"]
        XCTAssertTrue(tagField.waitForExistence(timeout: 10), "❌ T16：找不到标签输入框")
        tagField.tap()
        tagField.typeText("回归测试")

        tagNav.buttons["添加"].firstMatch.tap()
        XCTAssertTrue(
            app.staticTexts["回归测试"].waitForExistence(timeout: 15),
            "❌ T16：标签添加后详情页没有展示"
        )

        backFromDetail(app)

        let tagChip = app.buttons["回归测试"]
        XCTAssertTrue(tagChip.waitForExistence(timeout: 15), "❌ T16：列表筛选栏没有出现新标签")
        tagChip.tap()
        XCTAssertTrue(
            cardRow(app).waitForExistence(timeout: 15),
            "❌ T16：按标签筛选后名片消失"
        )
    }

    // MARK: - T17 删除名片

    func test_T17_delete_removesCardFromList() {
        let app = launchApp()
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)
        openDetail(app)

        openMoreMenu(app)
        let deleteEntry = app.buttons["删除名片"]
        XCTAssertTrue(deleteEntry.waitForExistence(timeout: 10), "❌ T17：详情页缺少删除入口")
        deleteEntry.tap()

        // 删除确认弹窗是一个以标题为 label 的 overlay，内部才有真正的「删除」按钮；
        // 页面底栏也有一个同名「删除」按钮（被弹窗盖住），不能直接用 app.buttons["删除"]。
        let deleteDialog = app.descendants(matching: .any)["删除这张名片？"].firstMatch
        XCTAssertTrue(
            deleteDialog.waitForExistence(timeout: 10),
            "❌ T17：没有出现删除确认弹窗"
        )
        let dialogDeleteButton = deleteDialog.buttons["删除"].firstMatch
        XCTAssertTrue(
            dialogDeleteButton.waitForExistence(timeout: 5),
            "❌ T17：确认弹窗里找不到「删除」按钮"
        )
        dialogDeleteButton.tap()

        XCTAssertTrue(
            app.staticTexts["还没有名片"].waitForExistence(timeout: 20),
            "❌ T17：删除后列表没有回到空态"
        )
    }

    func testBottomDeleteCancelThenConfirmAndRelaunch() {
        let app = launchApp()
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)
        openDetail(app)

        let bottomDelete = app.buttons["删除"].firstMatch
        XCTAssertTrue(bottomDelete.waitForExistence(timeout: 10))
        bottomDelete.tap()
        let cancel = app.buttons["取消"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertTrue(app.navigationBars["名片详情"].exists)
        bottomDelete.tap()
        let confirm = app.descendants(matching: .any)["删除这张名片？"].firstMatch.buttons["删除"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 10))
        confirm.tap()
        XCTAssertTrue(app.staticTexts["还没有名片"].waitForExistence(timeout: 20))
        XCTAssertEqual(app.state, .runningForeground)
        app.terminate()
        app.launchArguments = ["-uiTestResumeData"]
        app.launch()
        XCTAssertTrue(app.staticTexts["还没有名片"].waitForExistence(timeout: 20))
    }

    // MARK: - T18 冷启动持久化

    func test_T18_persistence_survivesRelaunch() {
        let app = launchApp(reset: true)
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)

        app.terminate()
        app.launchArguments = ["-uiTestResumeData"]   // 重启同一份隔离测试库
        app.launch()

        XCTAssertTrue(
            cardRow(app).waitForExistence(timeout: 30),
            "❌ T18：Kill 后重启，名片丢失"
        )
        openDetail(app)
        XCTAssertTrue(
            app.staticTexts["陈亦舟"].waitForExistence(timeout: 10),
            "❌ T18：重启后详情页数据不完整"
        )
    }

    // MARK: - T20 异常路径

    func testT20RepeatedExitDiscardAndCancelDuplicate() {
        let app = launchApp()
        for _ in 0..<3 {
            enterScanner(app)
            let close = app.buttons["关闭相机"]
            XCTAssertTrue(close.waitForExistence(timeout: 10))
            close.tap()
            XCTAssertTrue(app.staticTexts["还没有名片"].waitForExistence(timeout: 10))
        }
        sampleFlowToCorrection(app)
        saveAndRequireCard(app)
        openDetail(app)
        app.buttons["编辑"].firstMatch.tap()
        let clear = app.buttons["清空姓名"]
        XCTAssertTrue(clear.waitForExistence(timeout: 10))
        clear.tap()
        app.buttons["取消校对"].tap()
        let discard = app.alerts["放弃修改？"].buttons["放弃"]
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()
        XCTAssertTrue(app.staticTexts["陈亦舟"].waitForExistence(timeout: 10))
        backFromDetail(app)

        app.buttons["扫描名片"].tap()
        let sample = app.buttons["使用示例名片"]
        XCTAssertTrue(sample.waitForExistence(timeout: 10))
        sample.tap()
        let save = app.buttons["确认保存"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        save.tap()
        let cancel = app.alerts["可能重复添加"].buttons["取消"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertTrue(save.isEnabled)
        app.terminate()
        let resumed = launchApp(reset: false)
        XCTAssertTrue(cardRow(resumed).waitForExistence(timeout: 10))
        XCTAssertEqual(resumed.buttons.matching(NSPredicate(format: "label CONTAINS %@", "陈亦舟")).count, 1)
    }

    func test_T20_exceptionPaths_cancelAndValidation() {
        let app = launchApp()

        // 1) 进入扫描页后直接关闭 → 回到空态。
        enterScanner(app)
        XCTAssertTrue(
            app.buttons["关闭相机"].waitForExistence(timeout: 20),
            "❌ T20：扫描页缺少关闭入口"
        )
        app.buttons["关闭相机"].tap()
        XCTAssertTrue(
            app.staticTexts["还没有名片"].waitForExistence(timeout: 20),
            "❌ T20：取消扫描后没有回到名片夹"
        )

        // 2) 清空必填字段后保存 → 展示校验错误，不得写库。
        sampleFlowToCorrection(app)
        openMoreMenu(app)
        let clearAll = app.buttons["清空全部字段"]
        XCTAssertTrue(clearAll.waitForExistence(timeout: 10), "❌ T20：缺少清空字段入口")
        clearAll.tap()

        // 清空菜单收起时固定底栏短暂不可点，等待实际可操作再点保存。
        let submit = app.buttons["确认保存"]
        let ready = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND hittable == true"), object: submit)
        wait(for: [ready], timeout: 5)
        submit.tap()
        XCTAssertTrue(
            app.staticTexts["请至少填写姓名或公司"].waitForExistence(timeout: 15),
            "❌ T20：空字段提交没有展示校验错误"
        )
        XCTAssertTrue(
            app.buttons["确认保存"].exists,
            "❌ T20：校验失败后不应离开校对页"
        )
    }
}

#if CAMCARD_PHOTO_TESTS
// Scripts/verify_photos.sh 按用例在专用模拟器的系统相册中预置图片。
extension ReferenceSuiteUITests {
    private func importPhoto(at index: Int, keepingCards: Bool = false) -> XCUIApplication {
        let app = launchApp(reset: !keepingCards)
        if keepingCards {
            let scan = app.buttons["扫描名片"]
            XCTAssertTrue(scan.waitForExistence(timeout: 10))
            scan.tap()
        }
        let album = app.buttons["从相册导入"]
        XCTAssertTrue(album.waitForExistence(timeout: 10))
        album.tap()
        let photos = app.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo' OR label BEGINSWITH '照片'"))
        let photo = photos.element(boundBy: index)
        XCTAssertTrue(photo.waitForExistence(timeout: 12), "相册中未找到测试照片")
        photo.tap()
        let confirm = app.buttons["使用照片"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 10))
        confirm.tap()
        XCTAssertTrue(app.buttons["确认保存"].waitForExistence(timeout: 45))
        return app
    }

    // 真实系统相册与 Vision；只给第一次读取注入延迟或无法解码的数据。
    func testR9PhotoReadCancellationBackgroundAndDecodeRetry() {
        for scenario in ["cancel", "background", "corrupt"] {
            print("R9 首次读取场景 \(scenario)")
            let app = XCUIApplication()
            app.launchArguments = ["-uiTestResetData"]
            app.launchEnvironment["CAMCARD_FIRST_READ"] = scenario == "corrupt" ? "corrupt" : "slow"
            app.launch()
            defer { app.terminate() }
            func select(_ index: Int) {
                let album = app.buttons["从相册导入"].firstMatch
                XCTAssertTrue(album.waitForExistence(timeout: 12))
                album.tap()
                let photo = app.images.matching(NSPredicate(
                    format: "label BEGINSWITH 'Photo' OR label BEGINSWITH '照片'")).element(boundBy: index)
                XCTAssertTrue(photo.waitForExistence(timeout: 12))
                photo.tap()
            }
            select(0)
            let cancel = app.buttons["取消读取"]
            if scenario == "corrupt" {
                let alert = app.alerts["相机提示"]
                XCTAssertTrue(alert.waitForExistence(timeout: 10))
                XCTAssertTrue(alert.staticTexts["所选图片无法解码，请换一张试试"].exists)
                alert.buttons["好"].tap()
            } else {
                XCTAssertTrue(cancel.waitForExistence(timeout: 10))
                if scenario == "background" {
                    XCUIDevice.shared.press(.home)
                    XCTAssertTrue(app.wait(for: .runningBackground, timeout: 8)
                        || app.state == .runningBackgroundSuspended)
                    app.activate()
                } else {
                    cancel.tap()
                }
                XCTAssertTrue(cancel.waitForNonExistence(timeout: 3))
            }
            XCTAssertFalse(app.buttons["使用照片"].exists)
            select(1)
            let confirm = app.buttons["使用照片"]
            XCTAssertTrue(confirm.waitForExistence(timeout: 10))
            confirm.tap()
            XCTAssertTrue(app.buttons["确认保存"].waitForExistence(timeout: 45))
            XCTAssertEqual(app.textFields["请输入姓名"].value as? String, "周慕青 Zhou Muqing")
            XCTAssertFalse(app.alerts.firstMatch.exists)
        }
    }

    func testImportedSidewaysChineseNameSurvivesRelaunch() {
        let app = importPhoto(at: 0)
        for (placeholder, expected) in [("请输入姓名", "陈亦舟"), ("请输入公司名称", "星澜科技（深圳）有限公司"),
                                        ("请输入职位", "产品总监"), ("请输入手机号码", "13800001234"),
                                        ("请输入办公电话", "075500005678"), ("name@example.com", "chen.yizhou@example.com")] {
            XCTAssertEqual(app.textFields[placeholder].value as? String, expected, placeholder)
        }
        attachScreenshot(app, name: "TC01Rot270Automatic")
        saveAndRequireCard(app)
        app.terminate()
        let reopened = launchApp(reset: false)
        openDetail(reopened)
        XCTAssertTrue(reopened.staticTexts["陈亦舟"].waitForExistence(timeout: 5))
        XCTAssertTrue(reopened.buttons["校正图"].isSelected)
        attachScreenshot(reopened, name: "TC01Rot270AfterRelaunch")
    }

    func testImported270AutomaticallyCorrectsFields() {
        let app = importPhoto(at: 0)
        for (placeholder, expected) in [("请输入姓名", "罗建国"), ("请输入公司名称", "市城市规划研究院"),
                                         ("请输入职位", "高级工程师"), ("请输入办公电话", "073100002727"),
                                         ("请输入传真", "073100002828"), ("name@example.com", "luo.jianguo@example.cn")] {
            XCTAssertEqual(app.textFields[placeholder].value as? String, expected, placeholder)
        }
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "采用备选邮箱")).firstMatch.exists)
        saveAndRequireCard(app, containing: "罗建国")
        app.terminate()
        let reopened = launchApp(reset: false)
        openDetail(reopened, containing: "罗建国")
        XCTAssertTrue(reopened.buttons["校正图"].isSelected)
        let address = reopened.staticTexts.matching(NSPredicate(
            format: "label CONTAINS %@", "长沙市岳麓区岳麓大道")).firstMatch
        XCTAssertTrue(address.waitForExistence(timeout: 5))
        XCTAssertTrue(address.label.filter { !$0.isWhitespace }.contains("长沙市岳麓区岳麓大道0000号规划大厦9层"))
        attachScreenshot(reopened, name: "TC14Rot270AfterRelaunch")
    }

    func testImportedPhotos() {
        let expected = [
            ("周慕青 Zhou Muqing", "muqing.zhou@example.com"),
            ("顾清和", "gu.qinghe@example.com"),
            ("罗建国", "luo.jianguo@example.cn"),
            ("邵怀瑾", "shao.huaijin@example.com")
        ]
        for (index, pair) in expected.enumerated() {
            print("相册校对 \(pair.0) · \(pair.1)")
            let app = importPhoto(at: index)
            defer { app.terminate() }
            XCTAssertEqual(app.textFields["请输入姓名"].value as? String, pair.0)
            XCTAssertEqual(app.textFields["name@example.com"].value as? String, pair.1)
            let alternate = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "采用备选邮箱")).firstMatch
            if index == 2 || index == 3 {
                XCTAssertFalse(alternate.exists, "自动修正后的旧读数不可再作为可点击的备选")
            }
            if index == 0 {
                XCTAssertEqual(app.textFields["请输入传真"].value as? String, "01000007777")
                clearFax(in: app, saveTitle: "确认保存")
                verifyFaxEditClearAndRelaunch(app, name: pair.0, mobile: "13600005555")
            }
        }
    }

    func testImportedRegressionPhotos() throws {
        for index in 0..<6 {
            let app = importPhoto(at: index, keepingCards: index > 2)
            defer { app.terminate() }
            if index < 2 {
                XCTAssertEqual(app.textFields["请输入手机号码"].value as? String, "+14155550123")
                XCTAssertEqual(app.textFields["请输入姓名"].value as? String, "Alice Johnson")
                XCTAssertEqual(app.textFields["https://example.com"].value as? String,
                               index == 0 ? "https://www.example.com/alice" : "https://www.example.com/ALICE")
            } else {
                let planning = index < 4
                XCTAssertEqual(app.textFields["请输入公司名称"].value as? String,
                               planning ? "市城市规划研究院" : "仁和医院")
                XCTAssertEqual(app.textFields["name@example.com"].value as? String,
                               planning ? "luo.jianguo@example.cn" : "shao.huaijin@example.com")

                // 保留两组横竖副本，验证图片加载后没有越过卡片行间距。
                app.buttons["确认保存"].tap()
                if index == 3 || index == 5 {
                    let keep = app.alerts["可能重复添加"].buttons["仍然保存"]
                    XCTAssertTrue(keep.waitForExistence(timeout: 10))
                    keep.tap()
                }
                XCTAssertTrue(app.buttons["扫描名片"].waitForExistence(timeout: 15))
                if index == 5 {
                    try checkThumbnailGaps(in: app)
                    openDetail(app, containing: "邵怀瑾")
                    XCTAssertTrue(app.buttons["校正图"].isSelected)
                    for (tab, title, capture) in [("校正图", "名片校正图", "UprightPreview"),
                                                   ("原图", "名片原图", "OriginalPreview")] {
                        app.buttons[tab].tap()
                        app.buttons["查看名片大图"].tap()
                        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 10))
                        attachScreenshot(app, name: capture)
                        app.buttons["关闭"].tap()
                        XCTAssertTrue(app.navigationBars["名片详情"].waitForExistence(timeout: 10))
                    }
                }
            }
        }
    }

    private func checkThumbnailGaps(in app: XCUIApplication) throws {
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@",
                                                    "罗建国", "邵怀瑾"))
        XCTAssertTrue(rows.element(boundBy: 3).waitForExistence(timeout: 10))
        let frames = rows.allElementsBoundByIndex.map(\.frame).sorted { $0.minY < $1.minY }
        XCTAssertEqual(frames.count, 4)
        let shot = app.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = "MixedCardThumbnails"
        attachment.lifetime = .keepAlways
        add(attachment)

        // 在同一间隙比较缩略图下方和文字下方的背景，避免依赖系统外观的绝对颜色。
        let image = try XCTUnwrap(shot.image.cgImage)
        let scale = CGFloat(image.width) / app.frame.width
        func brightness(_ x: CGFloat, _ y: CGFloat) throws -> Int {
            let rect = CGRect(x: (x - 10) * scale, y: (y - 1) * scale, width: 20 * scale, height: 2 * scale)
            let strip = try XCTUnwrap(image.cropping(to: rect))
            let context = try XCTUnwrap(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8,
                bytesPerRow: 1, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
            context.interpolationQuality = .high
            context.draw(strip, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return Int(try XCTUnwrap(context.data).load(as: UInt8.self))
        }
        for (upper, lower) in zip(frames, frames.dropFirst()) {
            let y = (upper.maxY + lower.minY) / 2
            let left = try brightness(upper.minX + 58, y)
            let middle = try brightness(upper.midX, y)
            XCTAssertLessThanOrEqual(abs(left - middle), 4, "缩略图越过卡片边界 y=\(y)，灰度 \(left)/\(middle)")
        }
    }
}
#endif
