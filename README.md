# 名片全能王（CamCard Clone）· 1.1（构建 2）

移动应用开发课程作业。用 SwiftUI、SwiftData 和 Vision 在 iPhone 上离线扫描名片，校对识别结果，按姓名、号码或标签找回联系人，并导出到通讯录或分享 vCard。最低支持 iOS 17.4。

[期末修订与回归验证报告](Reports/Final/CamCard%20期末修订与回归验证报告.pdf) · [六轮记录与冻结清单](Reports/Final/README.md) · [第六轮验收矩阵](Reports/RevisionResults/dsh-20261223-105229-NOlpO3/ReferenceTestResults.md) · [初交报告](Reports/名片全能王复刻报告.pdf)

## 期末结果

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

重复运行不增加样本数，[14 条补充输入](Reports/Final/OCR/extra-round6.json)另列。固定集结果无法推算陌生名片或真机拍照的识别率。课程指定样本和锁定版本的原版 App 逐卡输出尚缺，完整行为等价性仍待验证。

## 运行与体验

1. 在 Mac 上用 Xcode 打开 `CamCardApp.xcodeproj`，选择 `CamCardApp` 和 iOS 17.4 或更新的 iPhone 模拟器，按 ⌘R。
2. 将 [TC01.png](Fixtures/Images/TC01.png) 拖入模拟器照片库。从名片夹进入扫描页，选择「从相册导入」→「使用照片」，即可运行图像校正和 Vision OCR。无摄像头时也可选「使用示例名片」，这条路径使用预置文字。
3. 在校对页修改姓名并清空邮箱，点「手动调整名片边角」，拖动一个角点后完成，再点「重新识别」。检查姓名和空邮箱是否保留。
4. 保存后回到名片夹，打开新卡，展开「识别原文与校对记录」，对照自动字段与保存结果。重启应用后可再次核对图片和字段。

| 可继续试用的样本 | 操作与预期结果 |
| --- | --- |
| [TC04 · 传真](Fixtures/Images/TC04.png) | 修改传真并保存，重启后再清空。手机和办公电话保持不变 |
| [TC07 · 竖排](Fixtures/Images/TC07.png) | 查看按列重排后的识别记录，核对姓名「顾清和」和公司「明道律师事务所」 |
| [TC08 · 双手机号](Fixtures/Images/TC08.png) | 保存后搜索第二个号码 `13800001313` 可找到名片，跨号码拼接的 `121213800` 应无结果 |

## 1.1 的主要功能

- **采集与校正**　支持相机拍摄、重拍、失败重试和相册导入。自动检测边界并校正透视，检测失败时沿用原图。新建时可拖动四角或四条边的中点，过小或自交的选区无法提交。
- **识别与复核**　支持中英文、方向校正、竖排按列重排及局部复读。对侧向、低置信度的中文姓名，只有两次局部读数一致、邮箱用户名与候选全拼匹配且其他字段不变等条件都满足时才自动更正。证据不足时保留初读，交由用户校对。
- **人工校对**　八个主字段和传真均可编辑或清空。重裁后会提示旧结果已过期，重新识别只更新未经人工编辑的字段。识别失败仍可手填，恢复最近一次识别结果需确认。
- **保存与查找**　姓名和公司至少填一项。任一手机号重复，或姓名与公司同时重复时，保存前会提醒。保存后清除筛选并定位新卡，取消扫描时保留原筛选。支持拼音、多关键词、格式化号码搜索、命中高亮、标签筛选和排序。
- **详情与管理**　默认显示正向校正图，可切换原图并放大。新卡保留首次和最近一次识别记录、置信度及最终字段。可编辑字段、标签和备注，也可确认删除。图片清理失败时只重试已登记且无引用的文件。
- **系统联动**　支持拨号、邮件和网页跳转。多个电话和邮箱分别导出。iOS 18 模拟器已验证完整和有限授权下写入通讯录，拒绝授权后仍可分享 `.vcf` 文件。

本次作业聚焦单张名片的采集和管理。保存后返回名片夹，详情页可编辑字段，暂不支持重拍覆盖已有名片。批量扫描、云同步、会员及企业 CRM 不在本次范围内。升级测试使用较早的 1.1 构建，尚未验证从实际 1.0 安装包升级。

## 在 Mac 上复测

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

## 项目文件

| 目录 | 内容 |
| --- | --- |
| [Source](Source/) | SwiftUI 界面与 MVVM、[扫描与识别](Source/Services/CardScanPipeline.swift)、[字段解析](Source/CamCardCore/BusinessCardFieldParser.swift)、[人工校对](Source/ViewModels/CardCorrectionViewModel.swift)、SwiftData 存储及导出 |
| [Source/Tests](Source/Tests/) · [Source/CamCardAppUITests](Source/CamCardAppUITests/) | 逻辑、图像评测及界面自动化测试 |
| [Fixtures](Fixtures/) · [Scripts](Scripts/) | 标准图、旋转及合成回归样本、初交指标、[评分脚本](Scripts/evaluate.py)和复测工具 |
| [Reports/Final](Reports/Final/) | 期末报告、冻结校验清单、测试名称和 OCR 数据。公开清单核验 140 个项目文件，另行更新的首页 README 未计入 |
| [Reports/RevisionResults](Reports/RevisionResults/) | 各轮开发和独立复测记录节选，另见[开发记录](Reports/Revision-Log.md) |
| [Assets](Assets/) | 演示视频与历史截图。下方截图来自初交版本，期末界面对照见报告第 12 页 |

## 第一次作业截图

| 名片夹空态 | 名片夹列表 |
| --- | --- |
| ![空态](Assets/Screenshots/01-empty-state.png) | ![列表](Assets/Screenshots/02-card-list.png) |

| 人工校对 | 名片详情 |
| --- | --- |
| ![校对](Assets/Screenshots/04-correction.png) | ![详情](Assets/Screenshots/05-detail.png) |

> 相机取景需要真机。模拟器无摄像头时会提供相册和示例名片入口。
