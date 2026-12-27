# CamCard 1.1 · 期末报告与复核资料

[期末修订与回归验证报告 PDF](CamCard%20期末修订与回归验证报告.pdf) · [可编辑 Word](CamCard%20期末修订与回归验证报告.docx)

业务版本于 2026 年 12 月 23 日冻结。12 月 26 日整理报告与附件，并在 iOS 18.0 模拟器上核对额外 14 条输入，输出与第六轮存档逐字节一致。第六轮自动化和固定集原始数据保留。12 月 26–27 日另做原版对照，复刻版 iOS 固定集重跑后每张自动字段均与第六轮一致。

[AI 协作过程与提示词](../AI-Collaboration/README.md) · [原版对照表](../Verification/Reference.md) · [测试范围与限制](../Verification/Pending.md)

## 按报告页码查阅

| 页码 | 内容 | 对照材料 |
| --- | --- | --- |
| 1–2 | 项目范围、方法与限制 | [课程要求](../Requirements/README.md) · [AI 协作](../AI-Collaboration/README.md) |
| 3–5 | 15 条评审反馈 | [复测判定与建议采纳](../Verification/PeerFeedback.md) · [截图](../../Assets/Screenshots/Final/README.md) |
| 6–8 | 六轮修订、旋转图与识别指标 | [各轮结果](../Verification/Rounds.md) · [额外输入](../Verification/Extra.md) |
| 9–10 | 课程与修订验收 | [逐项判定及测试方法](../Verification/Acceptance.md) · [修订规格](../Requirements/Revision-SDD.md) |
| 11–13 | 回归、图片升级与复核 | [复测步骤](../Verification/README.md) · [应用与测试文件清单](Implementation.sha256) |
| 14–15 | 原版操作与字段对照 | [12 组场景](../Verification/Reference.md) · [逐卡差异及截图](../Verification/Comparison/Fields.md) · [iOS 复跑](../Verification/Comparison/Replica/metrics.json) |

## 自动化测试

[执行摘要](Tests/Execution.md)对照第六轮九份日志和[逐条通过记录](Tests/PassedCases.txt)。105 条通过记录中有一次重复执行，去重后共 104 项，0 失败、0 跳过。

[上一轮 99 项](Tests/prev-round-99-test-names.txt)全部保留，[新增 5 项](Tests/new-5-test-names.txt)，共 [104 项](Tests/current-104-test-names.txt)。课程场景与修订规格按各自的验收条件单独判定。

## 识别指标

| 结果 | 初交 | 首轮复测 | 第六轮复测 |
| --- | ---: | ---: | ---: |
| 端到端匹配数 | [229/240](../../Fixtures/Results/metrics.json) | [235/240](OCR/first-review.json) | [240/240](OCR/round1/metrics.json) |
| 八字段宏平均 F1 | 96.24% | 97.81% | 100% |

[30 张合成名片](../dataset_contact_sheet.png)每张核对 8 个主字段，共 219 个有值项与 21 个空值项。传真单独统计，9 个有值、21 个为空。macOS 和 iOS 模拟器的识别文本在标点、空白和换行上可能不同。字段匹配按[评分脚本](../../Scripts/evaluate.py)归一化后计算。

| 第六轮环境 | 指标 | 识别与解析 |
| --- | --- | --- |
| macOS | [第 1 次](OCR/round1/metrics.json) · [第 2 次](OCR/round2/metrics.json) · [第 3 次](OCR/round3/metrics.json) | [评测表](OCR/round1/AccuracyReport.md) · [OCR 输出](OCR/round1/ocr_results.json) · [标注原文解析](OCR/round1/parser_results.json) |
| iOS 模拟器 | [第 1 次](OCR/ios-round1/metrics.json) | [评测表](OCR/ios-round1/AccuracyReport.md) · [OCR 输出](OCR/ios-round1/ocr_results.json) · [标注原文解析](OCR/ios-round1/parser_results.json) |

[第五轮](OCR/extra-round5.json)与[第六轮](OCR/extra-round6.json)的额外输入单列。重复运行只检验稳定性，无法据此估计真实拍摄或陌生名片的准确率。

第六轮 OCR 字符相似度为 99.9794%，行召回率为 99.5833%。240/240 统计归一化后的主字段匹配，原文仍有字符、标点和行序差异。

## 核对应用文件

在项目根目录运行 `shasum -a 256 -c Reports/Final/Implementation.sha256`，核对提交版的 136 个文件，包括应用与测试源码、工程配置、测试图片、标注、包定义和评测工具。

与 12 月 23 日冻结版相比，清单内仅 `EvaluationEvidenceTests.swift` 的两行注释有变化，测试逻辑和业务代码均未改动。清单使用提交版的文件摘要。两份 README、忽略规则、两份更新了使用说明的辅助脚本及独立的 [extra.swift](../Verification/extra.swift) 不在校验范围内。
