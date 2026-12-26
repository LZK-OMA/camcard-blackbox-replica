# 单独复现 14 条额外输入

在项目根目录运行，先设置好已启动的专用 iOS 18 模拟器的 `SIMULATOR_UDID`。[extra.swift](extra.swift) 读取 10 张回归图与 4 张侧向样本，不操作系统相册。下面的命令使用项目中的扫描逻辑。对照冻结版时请使用[第六轮结果](../Final/OCR/extra-round6.json)，[第五轮结果](../Final/OCR/extra-round5.json)保留当时的姓名误读。

```bash
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
mkdir -p .build
out="$(mktemp -d "$PWD/.build/extra-XXXXXX")"
xcrun --sdk iphonesimulator swiftc -target "$(uname -m)-apple-ios17.4-simulator" \
  -sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
  Source/Models/{BusinessCard,CardFormValues,ScanDraft}.swift \
  Source/Services/{CardScanPipeline,SampleCardFactory}.swift Source/Common/ManualCardQuad.swift \
  Source/CamCardCore/BusinessCardFieldParser.swift Reports/Verification/extra.swift -o "$out/extra"
xcrun simctl spawn "$SIMULATOR_UDID" "$out/extra" "$PWD" "$out"
echo "$out/extra.json"
```

## 对照方法

按 `id` 对齐记录，再比较 `fields`、`rotationDegrees`、`textBeforeLocalReview` 和 `ocrRawText`。前十条来自 [Regression](../../Fixtures/Regression/)，其余四条为 TC14、TC04、TC20 和 TC01 的侧向图。校正角为顺时针 270°。TC14 使用保留的失败样本，另外三张在内存中旋转。

第五轮和第六轮之间，14 条记录中仅 TC01 侧向姓名字段由“陈亦丹”变为“陈亦舟”。2026 年 12 月 26 日在独立的 iOS 18.0 模拟器上再次运行，输出与第六轮存档逐字节一致。不同系统版本的 OCR 细节可能不同。

可在同一终端执行 `cmp "$out/extra.json" Reports/Final/OCR/extra-round6.json` 核对字节。若存在差异，先定位具体卡号和字段，保留原始输出。
