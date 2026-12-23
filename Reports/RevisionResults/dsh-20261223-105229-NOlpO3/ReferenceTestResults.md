# ReferenceTestResults — 课程 T01–T20 与修订规格 R1–R15（第六轮）

> 归档节选。实测结论保留当轮口径。详细日志、模拟器数据与未公开附件仅在本地保留。

- 测试环境为 CamCard 1.1（构建 2）、macOS 15.5、Xcode 16.0，iPhone 16 Pro 模拟器运行 iOS 18.0。
- 104/104 XCTest；macOS 三轮 + iOS 全量 240/240；人工 28 张、R12 系统级。状态：✅ 通过 / ⚠️ 部分 / ❌ 失败 / ➖ 设计保留 / ❓ 未验证；真机暂缓。

## 一、课程 T01–T20

| 编号 | 场景 | 输入/步骤/预期 | 实际结果与证据 | 状态 |
| --- | --- | --- | --- | --- |
| T01 | 首次启动 | 新模拟器安装本轮构建，普通 launch；首屏空态 | 空态正常（截图）；`test_T01_firstLaunch_showsEmptyState` 通过 | ✅ |
| T02 | 进入扫描页 | 空态/列表入口；关闭再进；无相机降级 | `test_T02_homeToScanner`、`test_T03_cameraUnavailable_degradedPageWithFallbacks` 通过；人工多次进入 | ✅ |
| T03 | 相机权限 | denied/failOnce/photo 注入；无相机降级 | `testSimulatedPermissionDenialOffersFallbacks`、`testSimulatedCaptureFailureRetryRetakeAndConfirm`、`testSimulatedSessionResumesAfterBackground` 通过；真实相机/系统权限暂缓 | ⚠️ 部分（真机暂缓） |
| T04 | 拍摄 | 失败重试/重拍/使用照片→Vision→校对 | `test_T04_capture_entersRecognitionFlow`、压力 10/10 通过；真实 AVFoundation/闪光灯/硬件暂缓 | ⚠️ 部分（真机暂缓） |
| T05 | 相册导入 | 系统相册五组（默认/regression/exceptions/orientation/name）+人工 28 张 | 五组均通过；默认连续 2 次、软键盘展开；人工 28 张选对并进校对 | ✅ |
| T06 | 边界检测与裁剪 | 30 张检测/透视；手动四角/边中点/非法拒绝；人工重裁 | `test_T06...`、`ManualCardQuadTests` 7/7、`testRecrop...` 通过；人工 TC01/TC07 编辑器 4 角+4 边中点、拖左上角 24×14pt、完成/重新识别/保存 | ✅ |
| T07 | OCR 原文 | 30 张 macOS 三轮/iOS 全量；额外 10；270；原文/置信度/耗时 | 240/240 两端；字符相似度 99.9794%、行召回 99.5833%；TC07 列重排；TC01-rot270 修正；TC02/03/08 侧向姓名不变 | ✅ |
| T08 | 结构化字段 | GT 文本→解析器；图片→Vision→字段；人工对照 | 两端两层 100%、宏 F1 100%、空值 21/21、传真 30/30；额外 10 正确；人工同值 | ✅ |
| T09 | 缺失字段 | 空值（传真 21、邮箱 3、网址 8 等）；synthetic-04、TC26、TC14/TC20 | 空值正确率 100%；synthetic-04 邮箱/网址空；TC26 邮箱空；TC14 mobile 空；TC19 fax 空 | ✅ |
| T10 | 多电话号码 | TC08 双手机、TC22 三号码、全角/断行/括号 | TC08 人工 `13300001212 / 13800001313`；TC22 `+12125550188/99/00`；逻辑全角/断行/分隔符通过 | ✅ |
| T11 | 人工校正 | 改/清/重裁/恢复；保存重启 | 人工 TC04 传真全流程；人工 TC01/TC07 重裁+改名+清空+重新识别+保存；人工 6.2 清空/取消/恢复/重识别保护；自动 `testClearAll...`、`testRestore...` 通过 | ✅ |
| T12 | 保存名片 | 保存回列表/新卡可见/重复/空字段 | `test_T12...`、`testFilteredSave...`、`testSaveWhileFiltering...` 通过；人工 28 次保存/重复提示/校验；无内存降级 | ✅ |
| T13 | 名片详情 | 字段/图片/来源/识别记录；重启 | `test_T13...` 通过；人工详情默认校正图正向、原图方向保持、字段全对；重启保持 | ✅ |
| T14 | 编辑名片 | 底栏编辑/更多菜单编辑；改传真/清空/重启 | 人工 TC04 传真 778→重启 778→清空→重启无；`test_T14_editName_updatesDetail`（更多操作→编辑字段）通过 | ✅ |
| T15 | 搜索 | 姓名/公司/职位/手机/办公/邮箱/拼音/格式化/无结果/清空；浅/深 | 人工 14 查询命中/零命中正确、高亮；`test_T15...` 浅/深通过；历史未实现（设计保留） | ✅（历史另列） |
| T16 | 标签 | 添加/删除/过滤/已打标签/保存后清筛选 | `test_T16_addTag_andFilterByTag`、`testSaveWhileFilteringTaggedCardsRevealsUntaggedCard` 通过；标签/备注落盘 `testDiskReopen...`；本轮人工未加标签（自动覆盖） | ✅（自动化） |
| T17 | 删除 | 底栏/菜单删除、取消/确认/最后一张/重启/清理 | `test_T17...`、`testBottomDeleteCancelThenConfirmAndRelaunch` 通过；逻辑清理保护通过；**人工双卡 3 轮未重复**；真机暂缓 | ✅（自动化；人工缺口） |
| T18 | 持久化 | 28 张人工库；重启；旧库 4 张升级；无内存降级 | 人工重启字段/图片保留；旧库升级 4 张/8 文件/DB 逐列不变；`test_T18...`、`testDiskReopen...` 通过；真实 1.0 未验证 | ✅（真实 1.0 未验证） |
| T19 | 导出联系人或 VCF | VCF 字段映射、分享面板、系统通讯录完整/有限/拒绝、回读 | 本轮系统弹窗完整→写入 ROWID 7；有限→ROWID 8；拒绝→Alert/设置/仍可分享；VCF 507 字节回读字段全对；清理；逻辑 `testTC04VCardFileRoundTripAndCleanup` 等通过 | ✅ |
| T20 | 异常处理 | 6.6 逐项；逻辑/Vision/UI/人工 | 4 个 `testT20*`、空白 Vision、两个 T20 UI、R9、人工重复/取消/只填第二手机号/清空恢复/搜索 0 条/连续编辑通过；未逐项人工全部异常；真机暂缓 | ✅（模拟器/逻辑） |

## 二、修订规格 R1–R15

| 编号 | 要点 | 本轮实测 | 状态 | 证据 |
| --- | --- | --- | --- | --- |
| R1 | 相机稳定性/重试/重拍/退后台/真机崩溃 | 模拟器注入与压力 10/10 通过；真机暂缓 | ⚠️ 部分 | camera-stress.log |
| R2 | 删除后退出：取消/确认/最后一张/重启/失败提示/清理 | 自动化删除与清理逻辑通过；人工双卡 3 轮未重复；真机暂缓 | ⚠️ 部分 | `simulator.log`、`logic.log` |
| R3 | 国际号码与英文卡：+1/括号/换行/双邮箱/网址/不虚构 | NEW-01 回归通过；synthetic 01–06 正确；TC22/TC16/19/28 人工正确；评审原图不可得 | ✅ | extra.json、manual DB |
| R4 | 传真改/清；TC08 两种斜杠；121213800 零命中；单号查重 | 默认相册 2/2；人工 TC04 传真；人工 TC08 双号码/搜索 0；四种分隔符 VCF 回读；只填第二手机号触发重复提醒 | ✅ | TC04 AX、search JSON |
| R5 | 重裁后重新识别；过期不覆盖；人工修改/清空保留；失败手填 | 人工 TC01/TC07 重裁+重识别+人工保留；`testRecrop...`、`testT20Cancelled...`、`testClearAll...`、`testFragmentWarning...` 通过 | ✅ | TC01 重识别、TC07 重识别 |
| R6 | 保存原图/校正图/OCR 原文/置信度/自动字段/最终字段/对比 | 新卡/人工 DB 有 initial/latest、`textBeforeLocalReview`、confidence、usedColumnLayout、rotationDegrees；旧库不写回；真实 1.0 未验证 | ✅（真实 1.0 未验证） | manual DB |
| R7 | 四角/边中点可拖动；拒绝非法；原图切换/放大 | 逻辑 7/7；人工 TC01/TC07 拖角；新/旧卡原图/校正/预览/编辑通过；重拍覆盖设计保留 | ✅ | ImageVerification `8 |
| R8 | 列表高亮直接命中；拼音/号码 | 人工 14 查询高亮正确；浅/深可读；`test_T15...` 通过 | ✅ | search JSON |
| R9 | 退后台/取消/重选旧回调；加载取消；失败再选 | R9 三路径 UI 通过；`testPhotoAndSession...` 通过；**6.1 大图加载中取消未人工覆盖** | ⚠️ 部分 | photos-exceptions.log |
| R10 | 删除失败清理/重试/待清理/引用/降级禁清/重复清理 | `testRetryOnlyCleansRegisteredUnreferencedImages` 通过；原图保护通过；注入仅逻辑 | ✅ | `logic.log`、ImageVerification |
| R11 | 搜索/标签下新建清筛选/定位；取消保留 | `testFilteredSave...`、`testSaveWhileFiltering...` 通过 | ✅ | `logic.log`、`simulator.log` |
| R12 | 通讯录有限授权/拒绝仍分享/中英文姓名 | 系统弹窗完整/有限/拒绝全部实测；完整/有限实际写入；拒绝 Alert/设置/分享；VCF 回读 + 清理；权限函数五状态 | ✅ | BugVerification `3、`Evidence/vcf/` |
| R13 | 竖排列重排/候选/邮箱复读/不按答案 | TC07 列重排、邮箱正确；TC14/20 无旧备选；90/180 正确；270 TC14/04/20 正确；**TC01 姓名已修正**；侧向 TC02/03/08 姓名不变 | ✅（条件性修复边界已说明） | extra.json、sideways-names.json |
| R14 | 重识别保留人工字段/清空；恢复确认；旧任务不覆盖 | `testClearAll...`、`testT20Cancelled...`、`testRecrop...`、`testRestoreRequires...` 通过；人工 6.2 | ✅ | `logic.log`、`simulator.log` |
| R15 | 新增自动化并运行；列明范围；保留旧数据 | 104 个不同 XCTest 全部通过；新增 5 个实际运行；旧 Fixtures/Results、历史报告未动；真机/1.0 等未验证已列 | ✅ | TestReport |

## 三、结论

- **T01–T20**：**18 通过、2 部分**（T03/T04 真机相机/权限/闪光灯暂缓）；T17 人工 3 轮、T20 部分人工逐项仍有缺口。
- **R1–R15**：**12 通过、3 部分**（R1/R2 真机或人工轮次；R9 大图取消未覆盖；R12 已通过）。R13 通过但修复为条件性，边界在 NEW-05 说明。
- **设计保留**：保存后返回列表、完整姓名字段、搜索历史、详情重拍、完整 Home/Tab（不判失败）。
- **新缺陷**：本轮无新缺陷；NEW-05 已解决；BUG-10 部分保留。
