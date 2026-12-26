# 30 张名片数据集评测

[第六轮记录](../Reports/Final/README.md)中，macOS 与 iOS 模拟器对固定的 30 张合成图均匹配 240/240 个主字段，传真单列 30/30。需要检查端到端识别时，请使用下方双层评分命令。完整回归步骤见[模拟器验证指南](../Reports/Verification/README.md)。

[额外 14 条输入的复现步骤](../Reports/Verification/Extra.md)使用 10 张回归图和 4 张侧向样本，单独与[第六轮输出](../Reports/Final/OCR/extra-round6.json)对照。

## 目录结构

```
ground_truth.json                     30 条 Ground Truth（raw_text + 8 字段 + fax）
Fixtures/Images/TC01.png … TC30.png   30 张合成名片图（含桌面背景/旋转/噪声/竖排版式）
Fixtures/Images/layout.json           生成参数（角度、行数），便于复现
Fixtures/OCR/TC01.json … TC30.json    OCR 夹具（text / confidence / bbox，mock 识别器可直接读取）
Reports/RevisionResults/ocr_results.json     端到端采证（图片 → OCR → 字段 + 原文 + 耗时）
Reports/RevisionResults/parser_results.json  抽取基线（Ground Truth 原文 → 字段）
Reports/RevisionResults/metrics.json         完整指标 + 错误明细（JSON）
Reports/RevisionResults/AccuracyReport.md                准确率报告（Markdown）
Reports/dataset_contact_sheet.png        30 张图片总览图
```

## 评测流程

1. **生成数据**：`Scripts/generate_fixtures.py` 从 `ground_truth.json` 渲染 30 张名片图片，
   同时生成 OCR 夹具。版式包含标准横版、双语、多行地址、竖排（TC07）、
   扫描噪声（TC30）、轻微旋转（TC09/TC16/TC19/TC24/TC25）等变体。
2. **采证**：`EvaluationEvidenceTests` 用 App 同一条流水线
   （Vision 区域检测 → 透视校正 → Vision OCR → BusinessCardFieldParser）逐张识别，
   写出端到端结果与抽取基线。
3. **评测**：`Scripts/evaluate.py` 做字段级归一化、Precision/Recall/F1 计算、
   空值正确率与错误归因，输出 Markdown 报告与 JSON 指标。

## 复现命令

在装有 Xcode 和 Python 3 的 Mac 上进入项目根目录。直接使用已有图片，运行以下命令。

```bash
bash Scripts/run_evaluation.sh --strict --strict-e2e
```

脚本先运行 `EvaluationEvidenceTests`，再调用 `Scripts/evaluate.py`。结果写入 `Reports/RevisionResults/` 顶层，下次评测会更新同名文件。保留证据时请另存本轮输出。初交数据在 `Fixtures/Results/`，第六轮数据在 `Reports/Final/OCR/`。

仅在需要制作新数据集时，在独立副本中安装 Pillow 并运行 `python3 Scripts/generate_fixtures.py`。该命令会覆盖标准图、布局和 OCR 夹具，影响版本校验。

## 评分选项

| 参数 | 输入与判定 |
| --- | --- |
| `--strict` | 用标注原文检查字段抽取。常规 `verify_mac.sh` 默认启用此项 |
| `--strict-e2e` | 从图片经 Vision OCR 到字段，检查端到端参考门槛 |

两项可同时启用，任一启用的检查不通过，脚本就会返回非零状态。评分只计自动结果。发生自动局部更正时，`textBeforeLocalReview` 保留复读前的原文，`ocrRawText` 保存最终识别文本。

## 指标定义

- **字段级准确率**：30 条样例中，该字段与 Ground Truth 归一化后完全一致的比例。
  空值 == 空值 也计为正确。
- **Precision / Recall / F1**：以「Ground Truth 非空」为正例。
  TP 要求预测非空且与期望一致。
- **空值正确率**：Ground Truth 为空时，预测也必须为空（不得虚构）。
- **归一化**：姓名/公司/职位/地址忽略空白。邮箱小写。网址去 scheme 与尾斜杠。
  电话只保留数字并按 ` / ` 拆分多值比较。
- **评分门槛**　两层各自计算姓名、公司、手机和邮箱的字段准确率（各 ≥95%）、八字段宏平均 F1（≥90%）与空值正确率（100%）。初交规格 §4.2 以抽取层为准，第六轮另检查端到端结果。

## 已知限制

- 图片为合成渲染，光照/运动模糊/复杂背景与真实拍摄仍有差距。
- 第六轮的竖排样本 TC07 经按列重排后字段全部匹配。其他竖排版式仍需逐张核对。
- `fax` 单列不匹配样例，不纳入 8 字段平均。T10 检查传真值及不串号。
- 未与闭源参考 App（CamCard）做逐样例自动对比。

## 其他工具

`plot_metrics.py` 读取最新的本地评分数据并在 `Reports/RevisionResults/charts/` 生成图表。[初交报告阅读版](../Reports/Initial/CamCard_Replication_Report.md)是历史 Markdown 转换工具 `md_to_docx.py` 的当前输入路径。期末报告的 Word 原稿和 PDF 见[期末目录](../Reports/Final/README.md)。
