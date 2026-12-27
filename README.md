# CamCard · 离线名片扫描与管理

移动应用开发课程项目，版本 **1.1（构建 2）**。从相册导入或拍摄一张名片，校正边界、识别文字，再由用户核对字段并保存。名片可按姓名、公司、拼音和电话号码检索，也可导出为 vCard 或写入系统通讯录。

[期末报告 PDF](Reports/Final/CamCard%20期末修订与回归验证报告.pdf) · [可编辑 Word](Reports/Final/CamCard%20期末修订与回归验证报告.docx) · [验收矩阵](Reports/Verification/Acceptance.md) · [复测指南](Reports/Verification/README.md)

[提示词 TXT](Reports/AI-Collaboration/Prompt.txt) · [AI 协作过程](Reports/AI-Collaboration/README.md) · [测试执行摘要](Reports/Final/Tests/Execution.md) · [原版对照表](Reports/Verification/Reference.md) · [测试范围与限制](Reports/Verification/Pending.md)

## 期末界面

| 手动重裁 | 重新识别后保留手改值 | 搜索第二个手机号 |
| --- | --- | --- |
| ![拖动名片左上角](Assets/Screenshots/Final/01-crop.webp) | ![重新识别后保留改名和清空的邮箱](Assets/Screenshots/Final/02-review.webp) | ![按第二个号码命中名片](Assets/Screenshots/Final/03-search.webp) |

[查看传真、图片方向和通讯录分享等截图](Assets/Screenshots/Final/README.md) · [期末演示视频（约 1 分钟）](Assets/Demo/AppCardFlowTest.mp4)

视频在 iOS 18 模拟器上录制。用 [TC08](Fixtures/Images/TC08.png) 演示相册导入、识别与校对、重裁后保留手动修改、保存、用第二个手机号搜索，以及打开 vCard 分享面板。

## 运行与体验

1. 在 Mac 上用 Xcode 打开 [CamCardApp.xcodeproj](CamCardApp.xcodeproj/)，选择 `CamCardApp` 和 iOS 17.4 或更新的 iPhone 模拟器，按 ⌘R。模拟器没有摄像头时可直接从相册导入。
2. 将 [TC01](Fixtures/Images/TC01.png) 拖进模拟器照片库。进入扫描页，选择「从相册导入」和「使用照片」。这条路径会运行 Vision OCR。「使用示例名片」使用预置文字，适合体验校对和保存。
3. 修改姓名、清空邮箱，调整名片边角后重新识别。确认两处手动编辑仍在，保存后从名片夹打开新卡，对照识别记录与最终字段。
4. 导入 [TC08](Fixtures/Images/TC08.png) 并保存。搜索第二个号码 `13800001313` 应命中，跨越两个号码的 `121213800` 应无结果。

## 验证结果

第六轮于 2026 年 12 月 23 日完成，环境为 macOS 15.5、Xcode 16.0、iPhone 16 Pro 模拟器和 iOS 18.0。

| 范围 | 结果 | 仍需关注 |
| --- | --- | --- |
| 自动化 | 104/104 通过 | 按测试方法去重，含 67 项逻辑、8 项 Vision、24 项常规界面和 5 项相册测试 |
| 课程场景 | 18 项通过，2 项部分验证 | 相机权限与拍摄缺真机证据 |
| 修订规格 | 12 项通过，3 项部分验证 | 真机拍摄、连续双卡删除及大图加载中取消 |
| 固定集 | 30 张合成名片的 240 个主字段全部匹配 | 含 21 个应为空的字段。传真另计 30/30。未评估陌生名片的总体准确率 |

12 月 26–27 日完成[名片全能王 8.66.0 黑盒对照](Reports/Verification/Reference.md)。30 张合成卡的 240 项主字段中，两端 134 项同值或仅格式不同、69 项内容或分栏不同、37 项未见或为空栏。[逐卡截图与读数](Reports/Verification/Comparison/Fields.md)单列。

[查看评测数据](Reports/Final/README.md)和[六轮复测摘要](Reports/Verification/Rounds.md)。

## 项目导航

- [应用源码](Source/)使用 SwiftUI、SwiftData 和 Vision。图像处理见[识别流水线](Source/Services/CardScanPipeline.swift)，字段解析见[解析器](Source/CamCardCore/BusinessCardFieldParser.swift)，图片与数据库写入见[存储服务](Source/Services/CardStore.swift)。
- [评测脚本](Scripts/README.md)使用[测试图片](Fixtures/Images/)和[字段标注](ground_truth.json)。[逻辑与识别测试](Source/Tests/)和[界面测试](Source/CamCardAppUITests/)分别运行。
- [课程与修订规格](Reports/Requirements/README.md) · [评审反馈](Reports/Verification/PeerFeedback.md) · [初交材料](Reports/Initial/README.md)
