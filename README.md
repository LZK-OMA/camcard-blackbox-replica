# 名片全能王（CamCard Clone）

> GitHub 仓库　[LZK-OMA/camcard-blackbox-replica](https://github.com/LZK-OMA/camcard-blackbox-replica)
>
> 项目报告　[期末修订与回归验证报告](Reports/Final/CamCard%20期末修订与回归验证报告.pdf) · [初交报告](Reports/名片全能王复刻报告.pdf)
>
> 期末版本　**1.1（构建 2）** · [六轮记录与冻结清单](Reports/Final/README.md) · [第六轮验收矩阵](Reports/RevisionResults/dsh-20261223-105229-NOlpO3/ReferenceTestResults.md)

移动应用开发课程作业。使用 SwiftUI、SwiftData 和 Vision 实现离线名片扫描与管理，最低支持 **iOS 17.4**。名片识别、校对、存储和搜索均在本机完成，无第三方依赖，无需联网。

## 端到端闭环

```
名片夹（搜索 / 标签 / 排序 / 空态）
  → AVFoundation 相机拍摄 / PhotosPicker 相册选图
  → 确认照片 → 名片区域检测 + 透视校正 + Vision OCR
  → BusinessCardFieldParser 字段抽取
  → 人工校对页 Human-in-the-Loop（8 个主字段 + 传真）
      ↳ 可选：手动调整边角 → 重新识别 → 保留手改及主动清空的字段
  → 必填校验 + 重复提醒 → 图片写入沙盒 + SwiftData 持久化
  → 返回名片夹，自动刷新并定位新卡
  → 详情页（原图 / 校正图 / 识别记录 / 编辑 / 标签 / 备注 / 删除）
      ↳ 拨号 / 邮件 / 网页 / vCard 分享 / 导出到通讯录
```

## 目录结构

| 路径 | 作用 |
| --- | --- |
| [`Source/Views/CardListView.swift`](Source/Views/CardListView.swift) | 名片夹首页、空态、卡片列表、扫描入口、搜索高亮、标签筛选、排序与新卡定位 |
| [`Source/Views/CameraCaptureView.swift`](Source/Views/CameraCaptureView.swift) | 实时取景、权限引导、闪光灯、拍摄、重拍与相册切换 |
| [`Source/Views/CardScannerView.swift`](Source/Views/CardScannerView.swift) | 协调相机和相册输入，显示识别进度并进入校对页 |
| [`Source/Views/CardCorrectionView.swift`](Source/Views/CardCorrectionView.swift) | 人工校对、置信度提示、手动重裁、重新识别、恢复、查重与保存 |
| [`Source/Views/CardDetailView.swift`](Source/Views/CardDetailView.swift) | 原图与校正图、识别记录、字段编辑、标签与备注、系统联动、导出和删除 |
| [`Source/Views/Components/`](Source/Views/Components/) | 四角编辑器、异步缩略图、流式标签、全屏缩放、分享面板、Toast 与字段行 |
| [`Source/ViewModels/`](Source/ViewModels/) | 名片夹、相机、扫描、[校对](Source/ViewModels/CardCorrectionViewModel.swift)、详情五个页面的 MVVM 状态与交互逻辑 |
| [`Source/Common/`](Source/Common/) | 主题样式与 `ManualCardQuad` 裁剪选区的几何约束 |
| [`Source/Services/CameraCaptureService.swift`](Source/Services/CameraCaptureService.swift) | `AVCaptureSession` 配置与启停、单张拍照、闪光灯能力检测 |
| [`Source/Services/CardScanPipeline.swift`](Source/Services/CardScanPipeline.swift) | 矩形检测、透视校正、方向判断、竖排重排、Vision OCR、局部复读与解析器调用 |
| [`Source/Services/SampleCardFactory.swift`](Source/Services/SampleCardFactory.swift) | 生成 TC01 示例图并提供预置识别原文 |
| [`Source/Services/CardStore.swift`](Source/Services/CardStore.swift) | 协调图片与数据库写入，管理重复检测、标签、备注、删除与刷新 |
| [`Source/Services/ContactExporter.swift`](Source/Services/ContactExporter.swift) | vCard 3.0 编码、临时文件管理与系统通讯录写入 |
| [`Source/Services/CardRepository.swift`](Source/Services/CardRepository.swift) | SwiftData 持久化、搜索、筛选、排序与删除后的图片清理 |
| [`Source/Services/CardImageFileManager.swift`](Source/Services/CardImageFileManager.swift) | 按名片 ID 管理图片目录，向数据库返回相对路径 |
| [`Source/Services/CardImageLoader.swift`](Source/Services/CardImageLoader.swift) | 图片降采样、缓存与历史图片方向校正 |
| [`Source/Models/BusinessCard.swift`](Source/Models/BusinessCard.swift) | SwiftData 名片实体、字段清洗、搜索索引与识别记录 |
| [`Source/Models/ScanDraft.swift`](Source/Models/ScanDraft.swift) · [`CardFormValues.swift`](Source/Models/CardFormValues.swift) | 扫描草稿、识别快照与表单校验 |
| [`Source/CamCardCore/`](Source/CamCardCore/) | 纯本地字段解析器 [`BusinessCardFieldParser`](Source/CamCardCore/BusinessCardFieldParser.swift) |
| [`Source/App/`](Source/App/) | `@main` 入口、依赖容器、根视图与 `Info.plist` 权限说明 |
| [`Source/Preview/`](Source/Preview/) | 模拟数据与 Xcode Preview 入口 |

## 关键设计

### Human-in-the-Loop

- 「扫描新建」与「详情编辑」共用校对页。姓名、公司、职位、手机、办公电话、邮箱、网址和地址均可修改或清空，传真单独保存。
- 新建时可拖动四角或四条边的中点重裁。选区过小、凹陷或自交时无法提交。完成重裁后，页面会提示文字与置信度仍来自上一次识别。
- 「重新识别」只更新未经人工编辑的字段，手改值和主动清空的字段都会保留。旧任务晚到时会丢弃结果。识别失败可继续手填，选择「恢复最近一次识别结果」需再次确认。
- 姓名和公司至少填一项。点击保存时若校验失败，页面提示错误并保留输入。新建时任一手机号重复，或姓名与公司同时重复，需确认后才保存。
- 空字段写为 `nil`，由 `BusinessCard.sanitize()` 统一清洗。详情页的「识别原文与校对记录」可对比首次识别、最近一次识别与最终保存的字段。

### 相机拍摄（功能二）

- `CameraCaptureView` 通过 `AVCaptureVideoPreviewLayer` 实时取景，优先使用后置广角相机和 `.photo` 预设。`CameraCaptureService` 在串行队列中管理会话，拍摄质量按设备输出上限设置。
- `CameraCaptureViewModel` 按设备和权限状态选择入口。
  - 首次使用 → 请求系统相机权限。
  - 已授权 → 启动预览，支持闪光灯自动、开启和关闭。
  - 已拒绝 → 提供「去设置」「从相册导入」和「使用示例名片」。
  - 无可用摄像头 → 直接提供相册与示例名片入口。
- 拍摄失败可重试，拍摄后可选「重拍」或「使用照片」。切换相册后，取消、重选或进入后台会使旧的读取任务失效。
- 确认照片后，`CardScannerView` 调用 `CardScanPipeline`，完成识别后进入 `CardCorrectionView`。

### OCR 与区域校正

- `VNDetectRectanglesRequest` 检测名片边界，`CIPerspectiveCorrection` 校正透视。未检测到有效边界时，继续用原图识别。
- `VNRecognizeTextRequest` 主识别使用 `.accurate` 和 `zh-Hans` / `en-US`。Vision 请求和主要图像处理在 `Task.detached` 中执行。
- 对旋转图比较不同方向的识别结果，对竖排名片尝试按列重排。邮箱等局部文字可再次识别，自动更正时保留复读前原文。
- 对侧向名片上低置信度的中文姓名，要求原尺寸和放大后的局部读数一致、同姓且仅差一字、候选全拼与邮箱用户名匹配，其他字段也须保持不变。邮箱只用于核对，证据不足时保留初读供人工校对。
- 「使用示例名片」用 TC01 的预置文字调用同一个解析器，可体验校对与保存。要验证 Vision OCR，请从相册导入图片。

### 数据与刷新

- `CardStore` 先将原图和有差异的校正图写入 `Documents/Cards/<uuid>/`，再用 SwiftData 保存相对路径、识别记录与最终字段。保存失败时尝试清理本次写入的图片。
- 写入后递增 `revision`，名片夹监听变化。扫描页关闭后统一刷新，保存成功时清除搜索与标签筛选并定位新卡，取消扫描时保留原筛选。
- 支持拼音、多关键词、格式化号码搜索及命中高亮。多个号码逐个匹配，跨号码拼接的数字不会命中。可按标签筛选，也可按添加时间、修改时间、姓名或公司排序。
- 列表与详情通过 `ImageIO` 降采样并用 `NSCache` 缓存。详情默认显示正向校正图，可切换到保留输入方向的原图并放大。历史图片在显示时校正方向，保留原文件。
- 删除时先退出详情，再按记录 ID 删除。图片清理失败时只重试已登记且无引用的文件。

### 系统联动

- 电话 → `tel://`，邮件 → `mailto:`，网址 → `openURL` 交给系统浏览器。
- 分享 → 生成 vCard 3.0，转义特殊字符并按 75 字节折行。多个电话和邮箱分条写入，传真使用独立标签。临时 `.vcf` 文件存放在 `tmp/Exports/`，通过 `UIActivityViewController` 分享。
- 导出联系人 → 使用 `CNContactStore`。iOS 18 模拟器已验证完整和有限授权下的写入，拒绝授权后仍可分享 `.vcf` 文件。

## 目录总览

| 目录 | 内容 |
| --- | --- |
| [Source/](Source/) | 应用源码、公共组件、预览和 [Diagnostics/](Source/Diagnostics/) 下的 macOS 测试支持代码 |
| [Source/Tests/](Source/Tests/) · [Source/CamCardAppUITests/](Source/CamCardAppUITests/) | SwiftPM 逻辑测试、Vision 评测与 Xcode 界面自动化测试 |
| [Fixtures/](Fixtures/) | 30 张标准图、OCR 夹具、旋转与合成回归样本、初交评测结果。标注见 [ground_truth.json](ground_truth.json) |
| [Scripts/](Scripts/) | 图片生成、[字段评分](Scripts/evaluate.py)、图表、报告转换及模拟器复测脚本，详见[脚本说明](Scripts/README.md) |
| [Reports/](Reports/) | 初交报告、准确率报告、图表、[初始规格](Reports/spec.md)、[提示词](Reports/prompt.txt)、[修订规格](Reports/Revision-SDD.md)与[开发记录](Reports/Revision-Log.md) |
| [Reports/RevisionResults/](Reports/RevisionResults/) | 各轮开发和独立复测记录节选 |
| [Reports/Final/](Reports/Final/) | 期末报告、测试清单、OCR 数据与冻结校验清单。[校验说明](Reports/Final/README.md#版本核对)区分原冻结清单与整理后的补充清单 |
| [Assets/](Assets/) | [界面截图](Assets/Screenshots/)与[初交演示视频](Assets/Demo/AppCardFlowTest.mp4) |

## 集成说明

1. 在 Mac 上用 Xcode 打开 [CamCardApp.xcodeproj](CamCardApp.xcodeproj/)，选择 `CamCardApp` 和 iOS 17.4 或更新的 iPhone 模拟器，按 ⌘R。应用标识为 `com.assignment.camcard`。
2. 现有工程已配置好 App Target。若移植到其他工程，将 `Source/` 下的 `App`、`Common`、`Models`、`Services`、`Views`、`ViewModels` 和 `Preview` 中的 Swift 文件加入应用目标。
3. 现有工程直接编译 `Source/CamCardCore/`。独立集成时也可通过 [Package.swift](Package.swift) 链接本地 `CamCardCore` 库，两种方式选其一。`Diagnostics` 下的 UIKit 替身仅用于 macOS 测试，请勿加入 iOS App Target。
4. 工程已指定 [Source/App/Info.plist](Source/App/Info.plist)。移植时保留下列权限说明，核心流程无需定位权限或网络服务。
   - `NSCameraUsageDescription` 用于相机预览与拍摄。
   - `NSContactsUsageDescription` 用于导出到系统通讯录。
   - `NSPhotoLibraryUsageDescription` 为相册用途说明。当前使用 `PhotosPicker` 选择单张图片，无需申请完整照片库访问权限。

### 在模拟器上体验

1. 将 [TC01.png](Fixtures/Images/TC01.png) 拖入模拟器照片库。从名片夹进入扫描页，选择「从相册导入」→「使用照片」，即可运行图像校正和 Vision OCR。无摄像头时也可选「使用示例名片」，这条路径使用预置文字。
2. 在校对页修改姓名并清空邮箱，点「手动调整名片边角」，拖动一个角点后完成，再点「重新识别」。检查姓名和空邮箱是否保留。
3. 保存后回到名片夹，打开新卡，展开「识别原文与校对记录」，对照自动字段与保存结果。重启应用后可再次核对图片和字段。

| 可继续试用的样本 | 操作与预期结果 |
| --- | --- |
| [TC04 · 传真](Fixtures/Images/TC04.png) | 修改传真并保存，重启后再清空。手机和办公电话保持不变 |
| [TC07 · 竖排](Fixtures/Images/TC07.png) | 查看按列重排后的识别记录，核对姓名「顾清和」和公司「明道律师事务所」 |
| [TC08 · 双手机号](Fixtures/Images/TC08.png) | 保存后搜索第二个号码 `13800001313` 可找到名片，跨号码拼接的 `121213800` 应无结果 |

## 验证

### 期末复测

业务代码于 2026 年 12 月 23 日冻结。以下结果来自期末报告第 8–11 页及第六轮独立复测记录。测试环境为 macOS 15.5、Xcode 16.0 和运行 iOS 18.0 的 iPhone 16 Pro 模拟器。

| 验证范围 | 第六轮结果 | 说明 |
| --- | --- | --- |
| [自动化测试](Reports/Final/Tests/current-104-test-names.txt) | **104/104 通过** | SwiftPM 逻辑 67 项、macOS Vision 8 项、常规界面 24 项、系统相册 5 项。保留上轮 99 项，[新增 5 项](Reports/Final/Tests/new-5-test-names.txt) |
| [课程场景 T01–T20](Reports/RevisionResults/dsh-20261223-105229-NOlpO3/ReferenceTestResults.md) | **18 项通过，2 项部分验证** | T03 相机权限、T04 拍摄均已验证模拟流程，真机权限、取景、闪光灯及硬件中断待测 |
| [修订规格 R1–R15](Reports/Revision-SDD.md) | **12 项通过，3 项部分验证** | R1 缺真机相机验证，R2 缺双卡连续删除三轮人工验证及真机复测，R9 缺真实大图加载中取消的人工验证 |
| [同学反馈](Reports/RevisionResults/dsh-20261223-105229-NOlpO3/PeerFeedbackVerification.md) | **10 项已解决，3 项部分解决，2 项设计保留** | 搜索历史未实现，拍摄和删除闪退仍需真机复现。保留完整姓名输入和名片夹入口 |

### 识别结果如何计算

[固定集](Fixtures/Images/)有 30 张合成名片，每张按[标注](ground_truth.json)核对姓名、公司、职位、手机、办公电话、邮箱、网址和地址。**240/240** 表示归一化后 219 个有值字段和 21 个应为空的字段全部匹配。传真另计 **30/30**，其中 9 个有值、21 个为空。

| 从图片到字段（不含人工校对） | 初交 | 首轮复测 | 第六轮复测 |
| --- | ---: | ---: | ---: |
| 匹配字段数 | [229/240](Fixtures/Results/metrics.json) | [235/240](Reports/Final/OCR/first-review.json) | [240/240](Reports/Final/OCR/round1/metrics.json) |
| 八字段宏平均 F1 | 96.24% | 97.81% | 100% |

第六轮在 [macOS](Reports/Final/OCR/round1/AccuracyReport.md) 上运行三次，在 [iOS 模拟器](Reports/Final/OCR/ios-round1/AccuracyReport.md) 上运行一次，四次字段分数相同。直接输入标注原文的解析测试单独计分。两端的 OCR 原文仍有标点、空白和换行等差异。

重复运行不增加样本数。[14 条补充输入](Reports/Final/OCR/extra-round6.json)单列，可使用 [extra.swift](Reports/RevisionResults/round5/extra.swift) 按[复现步骤](Reports/RevisionResults/round5/README.md#单独复现-14-条额外输入)单独检查。固定集结果无法推算陌生名片或真机拍照的识别率。课程指定样本和锁定版本的原版 App 逐卡输出尚缺，完整行为等价性仍待验证。

### 功能与验证范围

本次作业聚焦单张名片的采集和管理。保留完整姓名输入，保存后返回名片夹，详情页支持字段编辑，暂不支持重拍覆盖已有名片。批量扫描、云同步、会员及企业 CRM 不在本次范围内。升级测试使用较早的 1.1 构建，尚未验证从实际 1.0 安装包升级。

### 在 Mac 上复测

在安装完整 Xcode 和 Python 3 的 Mac 上，从项目根目录执行以下命令。建议使用已启动的专用 iOS 18 模拟器。

```bash
xcrun simctl list devices available
export SIMULATOR_UDID="替换为专用模拟器的 UDID"
bash Scripts/verify_mac.sh
```

常规脚本运行逻辑测试、macOS Vision 评测和常规 UI 测试，默认仅对解析层启用严格检查。要复核期末结果，还需分开执行以下检查，具体操作见[模拟器验证指南](Reports/Mac-Verification.md)。

- **双层评分**　运行 `bash Scripts/run_evaluation.sh --strict --strict-e2e`，同时检查解析和端到端指标。
- **iOS 图片评测**　运行 `bash Scripts/run_simulator_evaluation.sh`，直接处理固定集图片，跳过系统相册选择器。
- **系统相册**　先运行 `bash Scripts/verify_photos.sh`，再分别加上 `--regression`、`--exceptions`、`--orientation`、`--name` 运行其余四组。各组会重置隔离测试库，测试期间请勿另行导入照片。

### 初交验证记录

初版 README 记录的解析器测试为 12/12（`swift test --disable-sandbox`）。当时用 `swiftc -typecheck -strict-concurrency=complete` 完成类型检查，未运行 `xcodebuild`。数据流程自检通过，覆盖示例图、图片落盘、SwiftData 保存、搜索、标签、备注、vCard、编辑与删除。期末结果以第六轮记录为准。

## 截图

以下四张截图保留初交界面。期末版的重裁、人工校对、通讯录权限与图片方向对照见[期末报告](Reports/Final/CamCard%20期末修订与回归验证报告.pdf)第 4、5、7、12 页。

| 名片夹空态 | 名片夹列表 |
| --- | --- |
| ![空态](Assets/Screenshots/01-empty-state.png) | ![列表](Assets/Screenshots/02-card-list.png) |

| 人工校对 | 名片详情 |
| --- | --- |
| ![校对](Assets/Screenshots/04-correction.png) | ![详情](Assets/Screenshots/05-detail.png) |

> 相机取景需要真机。模拟器无摄像头时会提供相册和示例名片入口。
