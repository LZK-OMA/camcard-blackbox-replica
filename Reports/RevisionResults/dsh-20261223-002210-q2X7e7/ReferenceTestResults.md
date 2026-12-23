# ReferenceTestResults — 课程 T01–T20 与修订规格 R1–R15（第五轮）

> 归档节选。实测结论保留当轮口径。详细日志、模拟器数据与未公开附件仅在本地保留。

- 测试环境为 CamCard 1.1（构建 2）、macOS 15.5、Xcode 16.0，iPhone 16 Pro 模拟器运行 iOS 18.0。
- 本轮 99 个不同 XCTest 全部通过；macOS 三轮 + iOS 全量 240/240；人工相册 23 张；证据见 `Evidence/logs/`、`Evidence/ui/`、`Evidence/upgrade/`。
- 状态：✅ 通过；⚠️ 部分通过；❌ 失败；➖ 设计保留；❓ 未验证；真机统一暂缓。

## 一、课程 T01–T20

### T01 — First Launch 首次启动
- 输入/前置：新建主模拟器，安装本轮独立构建，普通 launch（无测试参数）。
- 步骤：`simctl install` → `simctl launch` → 截图；另跑 `test_T01_firstLaunch_showsEmptyState`。
- 预期：首屏空态“还没有名片”，有搜索、扫描/相册入口。
- 实际：空态正常（00-cold-launch.png）；UI 通过。
- 方式/证据：XCUITest + 普通冷启动；`simulator.log`。**状态：✅**

### T02 — Enter Scanner 进入扫描页面
- 输入/前置：空态/非空列表。
- 步骤：空态“扫描第一张名片”/列表悬浮“扫描名片”；关闭/再进入。
- 预期：进入扫描页；无相机降级，可从相册/示例。
- 实际：`test_T02_homeToScanner`、`test_T03_cameraUnavailable_degradedPageWithFallbacks` 通过；人工多次从悬浮入口进入，看到降级页与“从相册导入/使用示例名片”（manual-camera-unavailable-degrade.webp）。
- 方式/证据：XCUITest + 人工；`simulator.log`。**状态：✅**

### T03 — Permission 相机权限
- 输入/前置：模拟器无摄像头；`CAMCARD_TEST_CAMERA=denied/failOnce/photo`。
- 步骤：普通启动看降级；分别以三个环境变量启动并操作。
- 预期：无相机降级；denied 有去设置/相册/示例；failOnce 可重试。
- 实际：`testSimulatedPermissionDenialOffersFallbacks`、`testSimulatedCaptureFailureRetryRetakeAndConfirm`（10/10）、`testSimulatedSessionResumesAfterBackground` 通过；未在系统设置实际切换真实相机权限。
- 方式/证据：XCUITest（Debug 注入）；`simulator.log`、camera-stress.log。**状态：⚠️ 部分（真实相机/系统权限暂缓）**

### T04 — Capture 拍摄
- 输入/前置：`CAMCARD_TEST_CAMERA=photo` / `failOnce`；模拟器。
- 步骤：拍摄/失败重试/重拍/使用照片→Vision OCR→校对页。
- 预期：进入识别，失败可重试，确认后校对。
- 实际：`test_T04_capture_entersRecognitionFlow`、`testSimulatedCaptureFailureRetryRetakeAndConfirm` 通过；同一用例 10 次迭代 **10/10**（138s）；`testSimulatedSessionResumesAfterBackground` 通过。
- 方式/证据：XCUITest（模拟器）；camera-stress.log、camera-stress.xcresult。**状态：⚠️ 部分（真实 AVFoundation/闪光灯/硬件暂缓）**

### T05 — Import 相册导入
- 输入/前置：系统照片库预置 TC04/TC07/TC14/TC20；额外 6 张；手工加 TC16/TC19/TC28/TC26/TC22/TC08、synthetic-02/03/04/06、TC14-rot270、TC14-rot90、竖版/超宽、示例卡等。
- 步骤：从相册导入→选缩略图→使用照片→真实 OCR。
- 预期：进入识别，选对图片，真实 OCR。
- 实际：**默认 `testImportedPhotos` 连续 2 次通过**（软件键盘展开，四张全执行；TC04 传真流程通过）；`testImportedRegressionPhotos`、`test_T05_photoImport_opensScannerWithPickerPath`、R9、270 专项通过；人工通过系统相册导入并保存 23 张（人工库 23 行），均选对图并进入校对页。
- 方式/证据：XCUITest 相册专项 + 人工；run1、run2、regression、manual-final DB。**状态：✅**

### T06 — Card Boundary Detection 名片边界检测和裁剪
- 输入/前置：30 张真实 Fixtures；手动四角/边中点；Mock rectangle。
- 步骤：检测成功→透视校正；失败→原图；手动四角→校正；UI 拖角→完成→保存。
- 预期：校正图有效；手动四角/边中点可调；非法四边形被拒；完成可继续 OCR/保存。
- 实际：`test_T06_boundaryDetection_success_fallback_and_manualQuad` 通过；`ManualCardQuadTests` 7/7；OCR 30/30 `didDetectCardBoundary=true`；`CardFlowUITests`、`testRecropPreservesClearedEmailAndEditedName` 真实拖动并重新识别通过。本轮未人工逐个拖 8 个手柄（逻辑 + 自动拖角覆盖）。
- 方式/证据：SwiftPM 无头 + XCUITest；`logic.log`、`simulator.log`。**状态：✅（边中点/非法四边形为逻辑级）**

### T07 — OCR 原文识别
- 输入/前置：30 张固定图（macOS 三轮）；iOS 模拟器全量 30；相册抽测/人工；额外 10 + 270。
- 步骤：三轮评测；iOS 全量；相册导入看原文。
- 预期：原文/置信度/耗时；行序正确、无碎片。
- 实际：macOS 三轮 30/30、iOS 30/30；字符相似度 99.9794%、行召回 99.5833%、置信度 macOS 0.6093 / iOS 0.6055；TC07 `usedColumnLayout=true`；四张 90/180 旋转副本行序正确；270° TC14/TC04/TC20 正确；**TC01-rot270 姓名 NEW-05**（不计标准集）。
- 方式/证据：macOS Vision + iOS 全量 + 人工；`Evidence/ocr/round1..3/`、`ios-round1/`、`extra-ios/extra.json`。**状态：✅（标准/固定 10 张；270 另见 NEW-05）**

### T08 — Structured Extraction 结构化字段提取
- 输入/前置：30 标准 + 10 额外；GT 文本→解析器；图片→Vision→解析。
- 步骤：评测 + 逐字段对照 + 人工导入。
- 预期：八字段正确，传真单列。
- 实际：抽取层与端到端 macOS 三轮、iOS 全量均 100%、宏 F1 100%、空值 21/21、非空 219/219、传真 30/30；额外 10 张两端正确；人工导入 TC07/14/20/16/08/19/28/26/22、synthetic-02/03/04/06 同值。
- 方式/证据：`metrics.json`、`ocr_results.json`、manual-final DB。**状态：✅**

### T09 — Missing Field 缺失字段处理
- 输入/前置：GT 空值（传真 21、邮箱 3、网址 8、手机/电话各 3、公司/职位各 1、地址 2）。
- 步骤：评测空值；核对 synthetic-04、TC26、TC14/TC20 等。
- 预期：缺失为 nil，不虚构。
- 实际：空值正确率 100%（含传真 21/21）；synthetic-04 人工导入 email/website 空；TC26 人工 email 空、website 正确；TC14 人工 mobile 空；TC19 fax 空；`testMissingWebsite_isNil_evenWhenEmailExists`、`testMissingEmailAndWebsite_areBothNil`、`testSparseCard_doesNotFabricateFields` 等通过。
- 方式/证据：`metrics.json`、manual-final DB、`logic.log`。**状态：✅**

### T10 — Multiple Phones 多电话号码
- 输入/前置：TC08 双手机；TC22 三号码；F3 三国际号；全角/断行。
- 步骤：评测 + 解析器 + 人工 TC08/TC22。
- 预期：分类独立，不拼接，不丢国码。
- 实际：TC08 人工 `13300001212 / 13800001313`、office `01000001414`；TC22 人工 `+12125550188` / `+12125550199` / `+12125550200`；`testInternationalNumbersWithMixedWidthPunctuation`、`testSeparatedCountryCodeAndReflowedLabels`、`testContactBoundariesAndVCardRoundTrip` 通过；NEW-01 回归通过。
- 方式/证据：manual TC08 AX、manual TC22 AX、extra.json、`logic.log`。**状态：✅**

### T11 — Manual Correction 人工校正
- 输入/前置：TC04 相册；人工导入；自动化重裁；示例卡。
- 步骤：编辑姓名/公司/电话/传真/邮箱；清空；重裁→重新识别；保存。
- 预期：人工值保留；重裁生效；清空受保护；新图方向正确。
- 实际：人工 TC04 传真 7777→778→重启→清空→重启通过；`testRecropPreservesClearedEmailAndEditedName`、`testRestoreRequiresConfirmationAndReturnsFields`、`testClearAllAndExplicitRestoreOfLatestRecognition`、`testRecropProtectsManualEditsAndKeepsEvidence` 通过。本轮未人工重裁 TC07/TC01（自动化真实拖动覆盖）。
- 方式/证据：人工 + XCUITest + 逻辑；TC04 传真 AX、`simulator.log`、`logic.log`。**状态：✅（人工重裁缺口见 ManualChecklist）**

### T12 — Save 保存名片
- 输入/前置：新卡（示例/相册/人工导入 23 张）。
- 步骤：确认保存→列表；重复保存→确认/取消；空字段校验。
- 预期：保存后回列表、新卡可见、落盘；重复/校验有提示。
- 实际：`test_T12_save_returnsToListWithNewCard`、`testSaveWhileFilteringTaggedCardsRevealsUntaggedCard` 通过；人工保存 23 张，重复提示“可能重复添加→仍然保存”多次实际出现并处理；空字段校验由 T20 通过；无内存降级提示。
- 方式/证据：XCUITest + 人工；`simulator.log`、manual-final DB、`manual-*-after-save.webp`。**状态：✅**

### T13 — Detail 名片详情
- 输入/前置：已保存 TC04/TC07/TC16/TC19/TC28/旋转/旧卡等。
- 步骤：打开详情，核对字段/来源/时间/识别记录；重启后再开；默认校正图/原图切换。
- 预期：字段/图片/记录正确。
- 实际：`test_T13_detail_showsSavedFields` 通过；人工 TC04 传真/手机/办公正确；TC07 全字段；TC16/TC19/TC28/TC22/TC26 等人工导入详情正确；新卡/旧卡详情默认校正图正向、原图保留方向；重启后 TC04/旧卡数据仍在；`textBeforeLocalReview` 可在详情识别记录查看（证据保存于 DB）。
- 方式/证据：manual-tc07 AX、upgrade/after-detail、manual-new-detail、`simulator.log`。**状态：✅**

### T14 — Edit 编辑名片
- 输入/前置：已保存 TC04/示例卡。
- 步骤：编辑→改传真→保存→重启；清空→保存→重启；更多菜单→编辑字段。
- 预期：编辑生效/重启保留/清空生效/菜单入口可用。
- 实际：人工 TC04 传真改 778→重启详情/编辑均 778→清空→重启均无；默认相册同；`test_T14_editName_updatesDetail` 通过（更多操作→编辑字段→改名）；`testFaxEditClearAndRelaunch` 通过；本轮未观察到菜单偶发失效。
- 方式/证据：XCUITest + 人工；manual TC04 AX、default run1 日志、`simulator.log`。**状态：✅**

### T15 — Search 搜索
- 输入/前置：人工库 23 张（含 TC08、示例卡、TC04、竖版/超宽）。
- 步骤：搜姓名/公司/职位/手机/办公/邮箱/拼音/格式化/多关键词/无结果/清空；浅/深色。
- 预期：命中/零命中正确、高亮清楚。
- 实际：人工 14 查询（见 manual-search-results.json）命中/零命中正确；`test_T15_search_byNameOrCompany` 浅色全套 + 深色定向通过；OBS-04 浅/深高亮可读；搜索历史未实现（设计保留）。
- 方式/证据：人工 + XCUITest；manual-search-13800001313.webp、obs04 深浅。**状态：✅（历史未实现另列）**

### T16 — Tag 标签
- 输入/前置：已保存名片。
- 步骤：添加/删除标签、按标签过滤、已打标签过滤、保存后清筛选。
- 预期：标签可增删/过滤正确/保存后清影响新卡显示的筛选。
- 实际：`test_T16_addTag_andFilterByTag`、`testSaveWhileFilteringTaggedCardsRevealsUntaggedCard` 通过；标签/备注落盘由 `testDiskReopenAfterFaxEditAndDeleteByID` 覆盖；本轮人工未给生产卡加标签（自动化覆盖）。
- 方式/证据：`simulator.log`、`logic.log`。**状态：✅（自动化）**

### T17 — Delete 删除名片
- 输入/前置：隔离测试库两卡。
- 步骤：底栏删除→取消→确认；菜单删除剩余；空态；重启；文件清理。
- 预期：取消保留、确认后列表正确、重启不复活、图片清理、无闪退。
- 实际：`test_T17_delete_removesCardFromList`、`testBottomDeleteCancelThenConfirmAndRelaunch` 通过；清理失败/待清理/引用保护/降级禁清由逻辑通过；本轮未重复人工双卡 3 轮（上轮 1 轮）；真机暂缓。
- 方式/证据：XCUITest + 逻辑；`simulator.log`、`logic.log`。**状态：✅ 模拟器自动化（人工 3 轮未重复；真机暂缓）**

### T18 — Persistence 数据持久化
- 输入/前置：人工库 23 张；旧库 4 张升级；重裁卡。
- 步骤：杀进程重启，查字段/图片/标签/备注；旧库覆盖安装；检查内存降级提示。
- 预期：数据/图片保留；旧数据可读/可编辑。
- 实际：TC04 重启传真 778 保留、清空后重启为空；人工库 23 行对应 23 个图片目录（每卡 2 文件）；旧库 4 张覆盖安装后字段/证据/UUID/时间戳不变；`test_T18_persistence_survivesRelaunch`、`testDiskReopenAfterFaxEditAndDeleteByID` 通过；无内存降级提示。真实 1.0 旧安装未验证；1.1 方向修复前真实覆盖安装通过。
- 方式/证据：人工 + XCUITest + 逻辑；upgrade、manual-final DB、`logic.log`。**状态：✅（真实 1.0 未验证）**

### T19 — Export 导出联系人或 VCF
- 输入/前置：TC04/TC22 等；本轮未人工 VCF 回读。
- 步骤：vCard 字段映射；多号码/多邮箱；`CNContactVCardSerialization` 回读；打开分享面板不发送。
- 预期：vCard 3.0 完整、WORK FAX、中文姓/名/昵称、多号码独立。
- 实际：`test_T19_vCard_mapsAllFields`、`testInternationalOCRNumberSurvivesSaveSearchAndExport`、`testContactBoundariesAndVCardRoundTrip` 通过（四种分隔符、双邮箱、双 CELL、WORK FAX）；`verify_contact_permissions.sh` 五状态通过；本轮未实际写入系统通讯录/未重做人工分享面板；上轮人工 VCF 回读有效（历史，不作本轮）。
- 方式/证据：逻辑/框架回读；`logic.log`、contact-permissions.log。**状态：✅（系统通讯录实际写入未验证；本轮人工 UI 导出未重做）**

### T20 — Exception 异常处理
- 输入/前置：示例卡/相册卡。
- 步骤：空字段保存、取消编辑、重复保存取消/确认、OCR 无文字、图片无法解码、重复点保存、识别中取消、快速进出扫描、删除最后一张、搜索不存在、连续编辑保存。
- 预期：不崩溃/不永久加载/不丢已保存数据。
- 实际：4 个 `testT20*` 逻辑通过；`testBlankVisionProducesManualEntryWarning`（真实 Vision 空白）通过；`test_T20_exceptionPaths_cancelAndValidation`、`testT20RepeatedExitDiscardAndCancelDuplicate` 通过；R9 三路径通过；人工重复提示多次、搜索不存在 0 条、TC04 连续编辑保存/重启通过；删除最后一张由 `test_T17_delete_removesCardFromList` 自动化覆盖，本轮未人工重复。
- 方式/证据：逻辑 + Vision + UI + 人工；`logic.log`、`vision.log`、`simulator.log`、photos-exceptions.log。**状态：✅（模拟器/逻辑；真机暂缓）**

## 二、修订规格 R1–R15

| 编号 | 要点 | 本轮实测 | 状态 | 证据 |
| --- | --- | --- | --- | --- |
| R1 | 相机稳定性/连续实拍/取消/重拍/使用照片/退后台；真机崩溃日志 | 模拟器 denied/failOnce/photo、退后台、重拍、使用照片→OCR 通过；失败-重试-重拍-确认 10 次迭代 10/10；真机暂缓 | ⚠️ 部分 | camera-stress.log、`simulator.log` |
| R2 | 删除后退出：UUID 删除、取消/确认/最后一张/重启/失败提示/清理 | 两个删除 UI 通过；按 ID 删除/清理失败重试逻辑通过；本轮未重复人工 3 轮（上轮 1 轮）；真机暂缓 | ⚠️ 部分 | `simulator.log`、`logic.log` |
| R3 | 国际号码与英文卡：+1/区号/换行、双邮箱、英文职业、明确网址、不虚构 | NEW-01 回归通过；synthetic-01~06 两端正确；TC22 人工三号码完整；评审原图不可得 | ✅ | extra.json、manual-final DB、`logic.log` |
| R4 | 传真可改/清空；TC08 两种斜杠两条号码；121213800 零命中；单号查重 | 默认相册 TC04 传真全流程 2/2；人工 TC04 传真全流程；TC08 人工双号码/搜索零命中；四种分隔符 VCF 回读；第二号码查重逻辑通过 | ✅ | default run1、TC04 传真 AX、search JSON、`logic.log` |
| R5 | 重裁后重新识别；过期结果不覆盖；人工修改/清空保留；碎片/短号提示；失败保留手工 | `testRecropPreserves...` 真实拖动并重新识别通过；`testT20CancelledOCRCannotReplaceReselectedPhoto`、`testClearAll...`、`testFragmentWarning...`、`testOCRRetryAndLocalReviewSafeguards` 通过；人工 TC07/TC01 两路径本轮未重复 | ✅ | `simulator.log`、`logic.log` |
| R6 | 保存原图/校正图/OCR 原文/置信度/自动字段/最终字段；可对比；旧记录可读；重启保留 | 新卡 `processedImageIsUpright`、`rotationDegrees`、`textBeforeLocalReview`、`usedColumnLayout` 保存；人工 TC07/TC14-rot270/TC14-rot90 DB 有 initial/latest；旧卡缺新字段仍读取且不写回；真实 1.0 未验证 | ✅（真实 1.0 未验证） | manual-final DB、new-before DB、`testOlder...` |
| R7 | 四角/四边中点可拖动；拒绝自交/凹陷/过小；详情原图切换/放大 | `ManualCardQuadTests` 7/7；UI 重裁真实拖角；详情原图/校正图切换、预览、重启通过；重新拍摄未实现（设计保留） | ✅ | `logic.log`、`manual-new-*`、upgrade after-detail |
| R8 | 列表突出显示直接命中文字，保留拼音/号码匹配 | 人工 14 查询命中/零命中正确；高亮完整（拼音/首字母、格式化号码、多关键词逐词）；浅/深可读 | ✅ | manual-search-results.json、`obs04-*` |
| R9 | 退后台/取消导入/重选旧回调失效；加载中可取消；失败再选；回前台重试 | `testPhotoAndSessionRejectOldCallbacksIndependently` 通过；R9 三路径 UI 通过；**大图加载中取消未人工覆盖**（加载太快） | ⚠️ 部分 | `logic.log`、photos-exceptions.log |
| R10 | 删库失败保留原图；清理失败提示/重试；待清理标记；引用保护；降级禁清；重复清理安全 | `testRetryOnlyCleansRegisteredUnreferencedImages` 通过；新卡/旧卡/手工样本原图哈希保护通过；注入失败仅逻辑 | ✅（注入失败仅逻辑） | `logic.log`、ImageVerification |
| R11 | 搜索/标签筛选下新建：保存后清筛选并定位；取消保留筛选和排序 | `testFilteredSaveRevealsNewCardAndCancelPreservesFilters`、`testSaveWhileFilteringTaggedCardsRevealsUntaggedCard` 通过 | ✅ | `logic.log`、`simulator.log` |
| R12 | 兼容通讯录有限授权；拒绝仍可分享 VCF；中英文姓名导出保留两种写法 | 权限脚本五状态通过；`testContactPermissionsAndBilingualExport` 通过；逻辑 VCF 回读；真实系统弹窗/实际写入未验证 | ⚠️ 部分 | contact-permissions.log、`logic.log` |
| R13 | 竖排按列重排；综合评分；邮箱局部复读/分歧提示；不按答案补字 | TC07 `usedColumnLayout=true`、全字段正确；TC14/20 邮箱两端正确、无旧备选；90/180 四张旋转副本正确；270° TC14/TC04/TC20 已修复；**TC01-rot270 姓名 NEW-05** | ⚠️ 部分（TC01 泛化） | `ocr/*`、extra.json、manual270 DB |
| R14 | 重识别保留人工字段/清空；恢复需确认；过期识别不覆盖新裁剪 | `testClearAllAndExplicitRestore...`、`testT20Cancelled...`、`testRecrop...`、`testRestoreRequiresConfirmationAndReturnsFields` 通过 | ✅ | `logic.log`、`simulator.log` |
| R15 | 新增自动化并运行；列明模拟/真实/人工范围；保留旧评测数据 | 99 个不同 XCTest 全部通过；新增 10 个实际运行；旧 `Fixtures/Results`、历史报告未动；真实 1.0/系统通讯录仍列未验证 | ✅（范围限制已列） | TestReport、README |

## 三、结论

- **课程 T01–T20**：**18 项通过、2 项部分通过**（T03/T04 真实相机/系统权限/闪光灯真机暂缓）。T17 本轮未重复人工 3 轮（上轮 1 轮，自动化通过）；T18 真实 1.0 未验证；T19 实际系统通讯录写入未验证、UI 导出未重做。
- **修订规格 R1–R15**：**10 项通过、5 项部分通过**（R1/R2 真机/人工轮次缺口；R9 大图加载取消未覆盖；R12 真实系统授权/写入未验证；R13 因 TC01-rot270 NEW-05）。R15 通过。
- **设计保留**：保存后返回列表、完整姓名字段、搜索历史、详情重拍、完整 Home/Tab 栏（不判失败）。
- **新缺陷**：NEW-05（270° TC01 姓名，P2，非标准集）；其余上轮 NEW-03、OBS-04、NEW-04 已解决；NEW-01/02、OBS-01~03、TC16、BUG-01~09/11 回归通过，BUG-10 部分。
