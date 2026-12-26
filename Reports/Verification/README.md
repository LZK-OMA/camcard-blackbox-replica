# 在 Mac 上复测 CamCard 1.1

[第六轮验收矩阵](Acceptance.md) · [评审反馈表](PeerFeedback.md) · [六轮复测摘要](Rounds.md) · [第六轮识别数据](../Final/README.md)

第六轮使用 macOS 15.5、Xcode 16.0 和运行 iOS 18.0 的 iPhone 16 Pro 模拟器。应用最低支持 iOS 17.4。复核有限通讯录权限需要 iOS 18 SDK 及对应系统。

## 准备独立环境

在 Mac 上安装完整 Xcode 和 Python 3，启动专用 iOS 18 模拟器。从项目根目录执行以下命令，替换设备编号。自动化测试使用隔离库。相册专项会添加照片并重置隔离测试数据，每组结束先保存所需截图和结果包，再运行下一组。

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcrun simctl list devices available
export SIMULATOR_UDID="替换为已启动的专用模拟器编号"
```

普通体验使用 Xcode 的 CamCardApp 方案，不加测试参数。从相册导入会调用 Vision。「使用示例名片」使用预置文字。模拟拍摄仅限 Debug 模拟器，在运行方案中临时设置环境变量 `CAMCARD_TEST_CAMERA`，取值 `photo`、`failOnce` 或 `denied`，结束后移除。

## 自动化与评分

```bash
bash Scripts/verify_mac.sh
bash Scripts/run_evaluation.sh --strict --strict-e2e
bash Scripts/run_simulator_evaluation.sh
bash Scripts/verify_contact_permissions.sh
```

| 步骤 | 覆盖范围 | 如何核对 |
| --- | --- | --- |
| 常规回归 | SwiftPM 逻辑、macOS Vision、常规 UI | 在 `Reports/RevisionResults/run-*/` 核对日志与 Simulator.xcresult。此脚本仅启用解析层评分门槛 |
| 双层评分 | 从标注原文抽取字段、从图片识别字段 | 两层分别检查。查看 `Reports/RevisionResults/` 顶层结果的生成时间，避免误读上一轮输出 |
| iOS 全量 | 模拟器直接读取 30 张标准图 | 检查 `Reports/RevisionResults/ios-*/` 内的 OCR 原文、自动字段、传真与指标 |
| 联系人授权判断 | 完整、有限、拒绝、受限和未决定 | 只检查授权判断函数。系统弹窗、写入、拒绝后分享及文件回读需要另外验证 |

## 系统相册

保持默认排序，运行期间不要另行添加图片。下列命令逐条执行。

```bash
bash Scripts/verify_photos.sh --name
bash Scripts/verify_photos.sh --exceptions
bash Scripts/verify_photos.sh --orientation
bash Scripts/verify_photos.sh
bash Scripts/verify_photos.sh --regression
```

| 选项 | 验证重点 |
| --- | --- |
| `--name` | 侧向 TC01 姓名为陈亦舟，重启后字段保持 |
| `--exceptions` | 取消、后台或解码失败后重新选择 TC04，旧任务不会回写 |
| `--orientation` | TC14 校正后职位、传真、邮箱和地址均正确 |
| 默认组 | TC04、TC07、TC14、TC20 全部执行。检查键盘展开时传真按钮可用、传真修改与清空均能在重启后保留 |
| `--regression` | 合成图的国际号码及网址，TC14、TC20 的 90° 和 180° 副本，缩略图、正向预览与原图 |

第六轮按类与方法名去重后为 67 项逻辑、8 项 Vision、24 项常规界面及 5 项相册测试。[额外 14 条输入](Extra.md)和重复运行的用例单独记录。

## 人工核对

| 操作 | 检查结果 |
| --- | --- |
| 导入 TC01、TC07，改名并清空邮箱，再重裁和重新识别 | 显示旧结果过期，手改值和空邮箱不被覆盖。恢复自动字段需要确认 |
| TC04 传真改为 01000007778，重启，清空再重启 | 传真按操作保留或清空，手机和办公号码不变 |
| 保存 TC08，搜索第二手机号与跨号片段，再用第二号新建 | 分别命中一条、零条，保存前出现重复提醒 |
| 搜索或筛选后新建，分别保存与取消 | 保存后清除筛选并定位新卡，取消后保留原筛选 |
| 在专用模拟器使用合成名片测试完整、有限与拒绝授权 | 核对联系人姓名、昵称、号码和传真。拒绝后仍可生成 VCF，回读后清理测试数据 |
| 浅色和深色模式中搜索、打开预览、返回列表 | 核对命中高亮、缩略图方向、文字可读性和外观一致性 |

## 仍需补测

[测试范围与限制](Pending.md)列出模拟器覆盖情况和可选扩展检查。[原版实测对照](Reference.md)列出 12 组操作。对照原始字段、截图和标注见[30 张明细](Comparison/Fields.md)。复跑前可先查看[第六轮执行摘要](../Final/Tests/Execution.md)，新结果按日期单列。
