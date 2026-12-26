# 1.1 模拟器验证指南

[期末报告](Final/CamCard%20期末修订与回归验证报告.pdf) · [第六轮验收矩阵](RevisionResults/dsh-20261223-105229-NOlpO3/ReferenceTestResults.md) · [冻结清单与评测数据](Final/README.md)

第六轮在 Xcode 16.0 和 iOS 18.0 的 iPhone 16 Pro 模拟器环境下完成，104 项自动化通过。下文的人工清单供新一轮复测使用。T03、T04 仍缺真机验证。

## 在 Mac 上开始

1. 解压后进入包含 Package.swift 和 CamCardApp.xcodeproj 的项目根目录。需要完整 Xcode、macOS 14 以上、Python 3 和 iOS 17.4 以上的 iPhone 模拟器。此轮不需要 iPhone 真机。
2. 先用 Xcode 打开 CamCardApp.xcodeproj，选择 CamCardApp 和一个已安装的 iPhone 模拟器，按 ⌘R。不要把 SwiftPM 的 UIKit 替身加入 App。
3. 在终端进入项目根目录，运行以下命令。脚本优先选已启动的合适模拟器，默认 Xcode 路径为 /Applications/Xcode.app，可用 DEVELOPER_DIR 覆盖。

```bash
bash Scripts/verify_mac.sh
```

若要指定设备，先用 `xcrun simctl list devices available` 查看 UDID，再执行 `SIMULATOR_UDID="实际 UDID" bash Scripts/verify_mac.sh`。

脚本分开执行 SwiftPM 逻辑测试、30 张固定图片的 macOS Vision 评测、Xcode Debug 模拟器 UI 测试。任一环节失败仍尝试其余环节，最终返回非零。成功只代表脚本内的检查通过，不能代替人工验收。常规脚本只传入 `--strict`，仅检查原文抽取门槛。复现第六轮评分时，另执行下方同时带 `--strict` 和 `--strict-e2e` 的命令。端到端指标、传真差异与真机限制应单独说明。

- 每次运行的日志和 Simulator.xcresult 保存在 Reports/RevisionResults/run-*。结果包可用 Xcode 打开。复核失败时优先看日志中首个 error 和失败用例。
- Reports/RevisionResults/AccuracyReport.md、metrics.json、parser_results.json、ocr_results.json 是最近一次成功生成的文件。采证失败时检查时间，避免引用旧数据。原有 Fixtures/Results 不会被覆盖。
- 仅跑 UI 可在 Xcode 选择 CamCardAppUITests 后按 ⌘U。仅跑评测用 `bash Scripts/run_evaluation.sh --strict`。不要为对照评测重新生成图片。
- UI 自动化使用独立临时测试库。首次启动参数 -uiTestResetData 只清理 CamCardUITestData，重启参数 -uiTestResumeData 复用该库。手工测试不要加这两个参数。

## 反馈专项检查

在已启动的专用 iOS 18 模拟器上运行以下命令。五组相册测试按最新加入的照片顺序选择。每组会重置隔离测试库，先保存该组结果和图片证据再继续。请保持默认排序，执行期间不要再导入其他图片。联系人测试只检查权限判断分支，不读写通讯录。

```bash
export SIMULATOR_UDID="专用模拟器的实际 UDID"
bash Scripts/verify_photos.sh --name
bash Scripts/verify_photos.sh --exceptions
bash Scripts/verify_photos.sh --orientation
bash Scripts/verify_photos.sh
bash Scripts/verify_photos.sh --regression
bash Scripts/run_simulator_evaluation.sh
bash Scripts/verify_contact_permissions.sh
bash Scripts/run_evaluation.sh --strict --strict-e2e
```

- `--name` 只在临时目录生成侧放 TC01，检查校对页的“陈亦舟”、公司、职位、号码、邮箱和重启后详情。`--orientation` 使用第四轮 TC14 失败样本，检查职位、传真、邮箱、地址和方向。两者分开取证。
- `--exceptions` 对首次读取注入延迟或坏数据，分别验证取消、切后台和解码失败后重选。另做真实大图测试。
- 默认相册专项核对 TC04、TC07、TC14、TC20 的自动姓名与邮箱，检查 TC14 和 TC20 没有旧误读的备选按钮。TC04 还要修改传真、重启、清空、再重启。在结果包中核对 FaxBeforeScroll、FaxVisible 截图，检查滚动时键盘是否展开、传真按钮是否位于固定保存栏上方。确认后续三张图片也都完成了断言。传真复验走详情底栏的“编辑”，T14 另测“更多操作 → 编辑字段”。
- 外观检查可在专用模拟器的浅色和深色模式分别运行 T15 及 testPreviewReturnsToSameAppearance。打开 xcresult 的 ListSearchHighlight 和 ListAfterPreview，核对姓名、公司、职位、号码和搜索命中的文字可读，预览返回后外观保持一致。完成后恢复模拟器原始外观。
- 加 `--regression` 的相册专项检查 synthetic-01 和 synthetic-05 的完整国际号码、网址大小写，以及 TC14 和 TC20 的 90°、180° 副本的公司与邮箱。测试还会把四张旋转副本保存到隔离库，比较相邻卡片间隙两处的背景亮度。打开结果包中的 MixedCardThumbnails 截图，确认每张缩略图完整、文字朝上且位于各自的圆角框内。详情默认显示校正图，分别检查 UprightPreview 和 OriginalPreview 截图。前者应朝上，后者保留导入方向。两项仅在相册专项脚本中启用。
- `run_simulator_evaluation.sh` 在 iOS 模拟器用 UIKit 和 Vision 逐张处理 30 张标准图，直接调用扫描流程，不经过相册。每次写入独立的 `Reports/RevisionResults/ios-*/`，与 macOS 使用同一标注和评分规则。
- macOS Vision 还会单独验证 `Fixtures/Regression` 下 10 张额外图片。它们不计入标准 30 张或 240 个字段。
- 常规 UI 套件包含预览关闭后的外观、传真修改与清空后重启、拖动左上角重裁并重新识别，以及清空全部字段后取消和确认恢复。旧库测试使用构造的旧字段结构，真实 1.0 安装升级仍需单独验证。
- [方向校正实测](RevisionResults/orientation/README.md)记录了用修改前构建保存的旧图片直接升级后的显示效果。旧记录无方向时用 testLegacyCardImagesAreUprightWithoutRewritingFiles 检查，原图与校正图分开读取，文件校验值应不变。

如需核对额外 14 条输入，按[独立诊断步骤](RevisionResults/round5/README.md#单独复现-14-条额外输入)运行。此项单独计数，不加入固定集或 104 项自动化。

## 三条输入路径要分别记录

|输入|可验证范围|限制|
|---|---|---|
|普通启动 → 扫描 → 使用示例名片|页面、预置原文解析、校对、保存、管理|预置文字不能证明 Vision 识别成功|
|拖入 Fixtures/Images 中的图片到模拟器照片库 → 从相册导入 → 使用照片|系统选择器、确认、真实图像校正、Vision OCR、人工校对|拍摄图为合成数据|
|Debug 模拟器注入测试图 → 拍摄 → 重拍或使用照片|模拟授权、拍摄异常、重试和实际 OCR|没有调用相机硬件|

第三条路径由新增 UI 用例自动执行。手动演示时，可在 Xcode 的 Edit Scheme → Run → Arguments → Environment Variables 临时加入 CAMCARD_TEST_CAMERA。值 photo 表示模拟取景，failOnce 表示首次快门失败后重试，denied 表示权限拒绝页面。完成后取消勾选。参数只在 Debug 模拟器下生效。正常模拟器出现「当前设备没有可用相机」符合预期。

## 人工验收清单

记录每项的设备、系统、日期、截图或日志、实测结果和结论。初始状态均为待测。

|编号|操作|通过条件|
|---|---|---|
|R1|普通启动检查降级，分别测试 denied、failOnce、photo，切换相册、重拍及取消|拒绝有替代入口，失败后可重试，确认后进入校对，取消可再次扫描|
|R2|导入两张不同名片，详情底栏删除先取消再确认，另一张从菜单删除，重启|两种删除入口均留在应用内，取消不丢数据，确认后列表正确，重启无残留|
|R3|核对两条英文解析器测试。若获得原始 card-02、card-03 照片，再经相册导入|区号与国码完整，双邮箱独立，第二张无网站的样例不得虚构网站。区分手工文本与真实 OCR|
|R4|TC04 修改传真为 01000007778，TC08 试有无空格的斜杠、两个邮箱，分享 vCard|传真改动保留，手机与办公电话不变。两个完整手机均可搜，121213800 不命中。VCF 两行 CELL，两行 EMAIL，网址斜杠不被拆开|
|R5|TC07 手改姓名、清空邮箱，调整边角后点击重新识别，再次调整，核对原文和字段|人工修改保留，识别失败能继续录入，旧结果有提示。记录实际错误，不能因为提示出现就记为识别正确|
|R6|TC01 加标签、备注，编辑姓名后结束进程再启动，打开详情的识别记录|原图、校正图、最终姓名、标签、备注和自动字段均可核实。无旧安装时把升级兼容性标为未测|
|R7、R8|拖动四角、边中点，检查重置和极小选区。保存后搜索公司关键字并点开图片|边整体平移，非法范围无法提交，直接命中高亮，原图可放大|
|回归|TC02、TC14、TC20、TC22 和剩余固定样本|检查缺失值、邮箱形近字、国际号码，按八字段和传真分别记录差异|

若模拟器内已有第一次作业数据，建议在另一台模拟器保留原样本。原模拟器直接覆盖安装验证升级，勿卸载旧版。旧卡没有 OCR 记录是预期行为。出现「本次数据仅保存在内存中」时不能判为持久化通过。

## 第二轮代码审查后的复测

仍用上面的 verify_mac.sh。下表为验收条件，最新开发范围见[第六轮记录](RevisionResults/round6/README.md)。建议用同一组样本各做两次，出现异常时保留系统版本、操作顺序和日志。

|场景|自动检查范围|仍需在模拟器里操作|
|---|---|---|
|R9 选图与前后台|任务标识失效、模拟取景退后台再恢复、重拍和失败重试|在相册选择大图 A，加载时取消，再选 B。检查确认图和 OCR 都属于 B。加载太快无法取消时记录未覆盖。相册取消后应仍能继续操作。|
|R10 图片清理|模拟删除文件失败、已提交记录、待清理标记、保护仍有引用和未登记图片、禁止降级库重试|从相册导入两张卡，逐张删除、重启。需要检查文件时，在 Xcode 容器 Documents/Cards 下按 UUID 查看。数据库提交失败的回滚和进程中断恢复另验。|
|R11 保存定位|逻辑测试覆盖搜索、指定标签、排序与取消，UI 测试从“已打标签”下保存无标签名片|列表装入多张名片，用姓名排序，搜索后新增不匹配的卡。确认自动滚动到新卡，取消扫描时原条件保留。|
|R12 导出|检查中文姓、名、英文昵称、VCF 完整姓名和基础权限分支|用 iOS 18 或更新的模拟器，分别授予有限、完整、拒绝权限。检查系统联系人实际字段，拒绝后分享 VCF。有限授权分支需使用支持 iOS 18 的 SDK 编译。|
|R13 识别|TC07 分列候选生成、评分、邮箱候选保护及 30 图 Vision 采证|相册导入 TC07，逐项核对顾清和、单位、手机、座机、传真和邮箱。TC14、TC20 放大原图看字母与点号。候选不一致时核对后再采用。手填或清空后不能被候选覆盖。|
|R14 恢复与重裁|延迟回调、人工清空保护、恢复确认与取消|清空所有字段再重新识别，确认字段仍为空。点恢复先取消再确认。改动裁剪后先成功识别，再恢复新图对应字段。|

在本次运行的 ocr_results.json 查看 rotationDegrees、usedColumnLayout、textBeforeLocalReview、ocrRawText、emailAlternatives 与 fields。rotationDegrees 为顺时针校正角度。只有自动复读改变了内容才会保存复读前原文。usedColumnLayout 为真表示最终采用了按列重排的结果。邮箱备选不会替换自动抽取指标。人工选择的结果从保存后详情的识别记录核对，单独记入复测报告。UI 自动化的测试图、SwiftPM 模拟返回和相册选图分别记录。真实摄像头的启停、拍照闪退和设备中断仍无法由模拟器确认。

## 提交前

收集本轮测试结果、失败与复验记录、更新后的源码、规格差异、原始 TRAE 聊天导出和真实协作说明。截图与日志先检查个人信息。真机硬件拍摄和评审设备闪退均应写为未在真机复测。不要将第一次作业的 20/20 或识别百分比直接沿用到本轮。
