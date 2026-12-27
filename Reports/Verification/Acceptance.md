# 第六轮验收矩阵

2026 年 12 月 23 日，在 macOS 15.5、Xcode 16.0 与 iOS 18.0 模拟器上复测。课程场景 **18 项通过、2 项部分验证**。修订规格 **12 项通过、3 项部分验证**。下表列出有代表性的自动化方法，实际人工操作、硬件限制和覆盖缺口见对应说明。

[完整的 104 项测试清单](../Final/Tests/current-104-test-names.txt) · [修订规格](../Requirements/Revision-SDD.md) · [评审反馈](PeerFeedback.md) · [复测步骤](README.md)

12 月 26–27 日新增[原版对照](Reference.md)，用于描述操作和字段差异，不改变第六轮 T03、T04 的部分验证判定。

## 课程场景

| 编号 | 项目 | 判定 | 第六轮结果 | 测试方法示例 |
| --- | --- | --- | --- | --- |
| T01 | 首次启动 | 通过 | 新模拟器安装后普通启动，进入空名片夹。 | `test_T01_firstLaunch_showsEmptyState` |
| T02 | 进入扫描 | 通过 | 空态与列表入口可用，无相机时显示替代路径。 | `test_T02_homeToScanner` |
| T03 | 相机权限 | 部分 | 拒绝注入、设置与相册入口通过，真机允许与拒绝暂缓。 | `testSimulatedPermissionDenialOffersFallbacks` |
| T04 | 拍摄 | 部分 | 模拟失败、重试、重拍、确认和识别通过，未实拍。 | `testSimulatedCaptureFailureRetryRetakeAndConfirm` |
| T05 | 相册导入 | 通过 | 系统选图五组通过，人工导入 28 张进入校对。 | `testImportedPhotos` |
| T06 | 边界与裁剪 | 通过 | 30 张图检测通过，拖角重裁可完成，非法区域被拦截。 | `test_T06_boundaryDetection_success_fallback_and_manualQuad` |
| T07 | OCR 原文 | 通过 | 可查原文与置信度，保留复读前内容，竖排按列还原。 | `test_T07_ocr_producesRawText` |
| T08 | 字段抽取 | 通过 | 复刻版在 macOS 和 iOS 模拟器上，主字段归一化后均匹配 240/240，传真均匹配 30/30。 | `test_T08_structuredExtraction_matchesGroundTruth` |
| T09 | 缺失字段 | 通过 | 21 个应空字段全部正确，缺失网址不补写。 | `test_T09_missingFields_areNil_notFabricated` |
| T10 | 多个电话 | 通过 | TC08 双手机分别处理，TC22 手机、办公与传真有区分。 | `test_T10_multiplePhones_areClassifiedCorrectly` |
| T11 | 人工校正 | 通过 | 重裁后重新识别，保留手动改名和主动清空的邮箱。 | `test_T11_manualCorrection_savesEditedValues` |
| T12 | 保存 | 通过 | 返回名片夹能看到新卡，筛选、重复提醒与空值校验通过。 | `test_T12_save_returnsToListWithNewCard` |
| T13 | 详情 | 通过 | 核对字段、图片、来源与识别记录，重启后仍可查。 | `test_T13_detail_showsSavedFields` |
| T14 | 编辑 | 通过 | TC04 传真从 01000007777 改为 01000007778，重启后保留。清空后重启仍为空。菜单改名通过。 | `test_T14_editName_updatesDetail` |
| T15 | 搜索 | 通过 | 14 次人工查询含拼音、公司、号码和零结果，清空可恢复。 | `test_T15_search_byNameOrCompany` |
| T16 | 标签 | 通过 | 界面验证添加与筛选，数据库重开另验标签。 | `test_T16_addTag_andFilterByTag` |
| T17 | 删除 | 通过 | 自动验证底栏及菜单的取消、确认与重启，人工轮次未补齐。 | `test_T17_delete_removesCardFromList` |
| T18 | 持久化 | 通过 | 重启核对姓名与传真，数据库重开另查备注和两张图。 | `test_T18_persistence_survivesRelaunch` |
| T19 | 联系人导出 | 通过 | 系统完整和有限授权实际写入，拒绝后仍能分享 VCF。 | `testTC04VCardFileRoundTripAndCleanup` |
| T20 | 异常处理 | 通过 | 逻辑、空白图与 UI 取消路径通过，未逐项人工重复。 | `test_T20_exceptionPaths_cancelAndValidation` |

## 修订规格

| 编号 | 项目 | 判定 | 第六轮结果 | 测试方法示例 |
| --- | --- | --- | --- | --- |
| R1 | 相机恢复 | 部分 | 失败重试压力测试 10/10，真机和硬件中断暂缓。 | `testSimulatedCaptureFailureRetryRetakeAndConfirm` |
| R2 | 删除稳定性 | 部分 | 按 ID 删除、确认和重启通过，缺人工双卡三轮与真机。 | `testBottomDeleteCancelThenConfirmAndRelaunch` |
| R3 | 国际与英文 | 通过 | 区号、混合括号、双邮箱和裸域名均有回归样本。 | `testInternationalOCRNumberSurvivesSaveSearchAndExport` |
| R4 | 号码边界 | 通过 | 传真修改与清空、双号码导出和第二号码查重通过。 | `testFaxEditClearAndRelaunch` |
| R5 | 重新裁剪 | 通过 | TC01、TC07 实际拖角，提示原结果过期，保留人工值。 | `testRecropPreservesClearedEmailAndEditedName` |
| R6 | 识别留痕 | 通过 | 保存原图、有效校正图、识别原文、自动字段与最终字段。 | `testReviewEvidenceSurvivesManualEditsAndRescan` |
| R7 | 图片交互 | 通过 | 几何逻辑 7/7，角点、边中点、放大和原图切换可用。 | `testEdgeMovesTogetherAndRejectsInversion` |
| R8 | 命中高亮 | 通过 | 拼音、格式化号码和多关键词命中可见，浅色与深色均可读。 | `testSearchHighlightsUseQueryTokensAndIndividualNumbers` |
| R9 | 取消和重选 | 部分 | 三条系统选图路径通过，未人工取消真实大图传输。 | `testR9PhotoReadCancellationBackgroundAndDecodeRetry` |
| R10 | 文件清理 | 通过 | 清理失败后只重试已登记且无引用的文件，逻辑注入通过。 | `testRetryOnlyCleansRegisteredUnreferencedImages` |
| R11 | 筛选中保存 | 通过 | 保存后新卡可见，放弃保存时保留原筛选条件。 | `testSaveWhileFilteringTaggedCardsRevealsUntaggedCard` |
| R12 | 通讯录权限 | 通过 | 完整、有限、拒绝均实测，拒绝后生成的 VCF 回读正确。 | `testContactPermissionsAndBilingualExport` |
| R13 | 复杂版式 | 通过 | TC07 竖排与 TC14、TC01 旋转回归通过，姓名复核有条件。 | `testTC01RotatedNameAndOriginalEvidence` |
| R14 | 保护人工值 | 通过 | 改名、清空、恢复确认和旧任务晚到均有验证。 | `testRestoreRequiresConfirmationAndReturnsFields` |
| R15 | 回归与归档 | 通过 | 保留前轮 99 项并新增 5 项。初交指标与修订前记录均可追溯。 | [新增方法](../Final/Tests/new-5-test-names.txt)之一 `testTC01RotatedNameAndOriginalEvidence` |

## 如何解释结果

T17 核验删除操作，R2 还要求连续双卡删除与真机复现。T05 核验相册导入，R9 还要求真实大图读取中取消。相同功能可以出现不同判定。测试方法、场景、规格与评审反馈的数量分别统计。

[六轮复测摘要](Rounds.md)记录了早期构建失败、识别误读与修正过程。测试清单仅证明方法的组成，执行结论来自当轮复测记录。

## 附表一　同一场景的不同证据

| 场景 | 界面测试证明的内容 | 其他证据及限制 |
| --- | --- | --- |
| T04 | `test_T04_capture_entersRecognitionFlow` 可走示例入口，只检查进入校对 | `testSimulatedCaptureFailureRetryRetakeAndConfirm` 通过模拟拍摄走失败、重试、重拍、确认和 Vision 识别。仍缺真实硬件拍摄 |
| T16 | `test_T16_addTag_andFilterByTag` 检查加标签后可筛出目标卡 | `testDiskReopenAfterFaxEditAndDeleteByID` 重开数据库另验标签。两卡互斥筛选及删除标签待补 |
| T18 | `test_T18_persistence_survivesRelaunch` 重启后检查示例卡和姓名。`testFaxEditClearAndRelaunch` 另验传真 | 同一数据库重开用例验证姓名、传真、标签、备注、原图和校正图。尚缺一条界面流程在同卡重启后同时核对全部内容 |

## 附表二　T20 异常路径

| 条件 | 已有证据 | 证据层级 |
| --- | --- | --- |
| 退出扫描、清空字段、放弃和取消重复保存 | `test_T20_exceptionPaths_cancelAndValidation`、`testT20RepeatedExitDiscardAndCancelDuplicate` | 模拟器界面 |
| 识别空白图、空字段校验后手填 | `testBlankVisionProducesManualEntryWarning`、`testT20EmptyOCRAllowsManualCorrectionOnlyAfterValidation` | Vision 与逻辑 |
| 识别抛错后保留图片、取消后旧回调返回 | `testT20ThrownOCRRetainsPhotoForManualEntry`、`testT20CancelledOCRCannotReplaceReselectedPhoto` | 逻辑注入 |
| 并发保存与重复编辑 | `testT20ConcurrentSavesAndRepeatedEditsKeepOneRecord` | 存储与逻辑 |
| 相机拒绝、选图中断和解码失败 | `testSimulatedPermissionDenialOffersFallbacks`、`testR9PhotoReadCancellationBackgroundAndDecodeRetry` | 模拟拒绝与系统选图器配合注入。相册权限拒绝未独立实测 |
| 拒绝通讯录权限 | R12 系统拒绝后仍能导出，另用 `testTC04VCardFileRoundTripAndCleanup` 核对文件 | 模拟器系统授权及文件回读 |

[界面测试源码](../../Source/CamCardAppUITests/ReferenceSuiteUITests.swift) · [存储与逻辑测试](../../Source/Tests/ReferenceSuiteHeadlessTests/ReferenceSuiteHeadlessTests.swift) · [Vision 测试](../../Source/Tests/ReferenceSuiteEvaluationTests/EvaluationEvidenceTests.swift) · [第六轮执行摘要](../Final/Tests/Execution.md) · [测试范围与限制](Pending.md)
