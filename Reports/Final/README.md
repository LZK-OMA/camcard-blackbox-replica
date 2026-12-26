# CamCard 1.1（构建 2）冻结说明与证据索引

[阅读期末报告](CamCard%20期末修订与回归验证报告.pdf) · [初交 PDF](../名片全能王复刻报告.pdf) · [初交 Markdown](../CamCard_Replication_Report.md)

本目录保留第六轮回归的可公开材料。报告中的 ZIP 摘要对应本地冻结包。GitHub 直接提供项目文件、报告和选取的评测数据。可编辑文档、压缩包、设备日志、通讯录与应用数据库均保留在本地。

## 版本核对

原始快照含 141 项。公开仓库的[冻结清单](Freeze/project.sha256)保留其中 140 项的原始摘要，首页 README 随版本更新，单独排除。[补充清单](supplement.sha256)记录本次整理的三处变化及一个新增文件。

| 文件 | 整理内容 |
| --- | --- |
| `.gitignore` | 排除复测生成的临时目录和输出文件 |
| [脚本说明](../../Scripts/README.md) | 说明评分选项及竖排样本的验证结果 |
| [夹具生成工具](../../Scripts/generate_fixtures.py) | 仅更新开头的使用说明，移除个人环境路径 |
| [extra.swift](../RevisionResults/round5/extra.swift) | 补入第五轮原始诊断工具，独立于应用和标准测试 |

在仓库根目录执行以下命令。第一条按文件路径优先采用补充清单，核对 137 项未变文件、3 项更新和 1 项新增。第二条核对两份初交原件。

```sh
awk '!seen[substr($0, 67)]++' Reports/Final/supplement.sha256 Reports/Final/Freeze/project.sha256 | shasum -a 256 -c -
shasum -a 256 -c Reports/Final/Freeze/original.sha256
```

如需复核公开仓库的原始版本，请在提交 `8026315` 的独立副本中运行 `shasum -a 256 -c Reports/Final/Freeze/project.sha256`。本地冻结 ZIP 自带完整的 `files.sha256`，解压后可直接运行 `shasum -a 256 -c files.sha256`。

## 六轮记录

| 轮次 | 当轮独立复测 | 对应修订 |
| --- | --- | --- |
| 1 | 49 通过、1 崩溃、20 未执行，App 构建受阻 | [构建与测试修复](../RevisionResults/FeedbackRecheck.md) |
| 2 | 78/78，额外样本发现国际区号和方向问题 | [解析与方向](../RevisionResults/Followup.md) |
| 3 | 86/87，相册测试的滚动手势失败 | [相册与深色显示](../RevisionResults/third-fixes-20261222/README.md) |
| 4 | 89/89，TC14 旋转副本出现四项误读 | [方向与历史图片](../RevisionResults/orientation/README.md) |
| 5 | 99/99，TC14 恢复，TC01 侧向姓名误读 | [开发记录](../RevisionResults/round5/README.md) · [验收矩阵](../RevisionResults/dsh-20261223-002210-q2X7e7/ReferenceTestResults.md) |
| 6 | 104/104，TC01 回归通过 | [开发记录](../RevisionResults/round6/README.md) · [验收矩阵](../RevisionResults/dsh-20261223-105229-NOlpO3/ReferenceTestResults.md) · [同学反馈](../RevisionResults/dsh-20261223-105229-NOlpO3/PeerFeedbackVerification.md) |

[上轮 99 项](Tests/prev-round-99-test-names.txt) · [新增 5 项](Tests/new-5-test-names.txt) · [本轮 104 项](Tests/current-104-test-names.txt)

## OCR 数据

[标注](../../ground_truth.json) · [初交 229/240](../../Fixtures/Results/metrics.json) · [首轮复测 235/240](OCR/first-review.json) · [评分脚本](../../Scripts/evaluate.py)

| 第六轮评测 | 指标 | 识别与解析 |
| --- | --- | --- |
| macOS | [第 1 次](OCR/round1/metrics.json) · [第 2 次](OCR/round2/metrics.json) · [第 3 次](OCR/round3/metrics.json) | [报告](OCR/round1/AccuracyReport.md) · [OCR](OCR/round1/ocr_results.json) · [字段](OCR/round1/parser_results.json) |
| iOS 模拟器 | [指标](OCR/ios-round1/metrics.json) | [报告](OCR/ios-round1/AccuracyReport.md) · [OCR](OCR/ios-round1/ocr_results.json) · [字段](OCR/ios-round1/parser_results.json) |

同一组 30 张合成图按归一化后的八字段计分，重复运行不扩大样本数。[14 条额外输入的复现步骤](../RevisionResults/round5/README.md#单独复现-14-条额外输入)单列，[第五轮](OCR/extra-round5.json)与[第六轮](OCR/extra-round6.json)之间只有 TC01-rot270 的姓名字段变化。结果不代表任意真机图片的识别率。
