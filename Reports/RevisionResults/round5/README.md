# CamCard 1.1 第五轮开发与回归

> 归档节选。实测结论保留当轮口径。详细日志、模拟器数据与未公开附件仅在本地保留。

2026-12-22 至 23，构建 2。macOS 15.5、Xcode 16.0、两台独立的 iPhone 16 Pro 模拟器（iOS 18.0）。本记录保留开发者自测结果。随后完成的[第五轮独立复测](../dsh-20261223-002210-q2X7e7/ReferenceTestResults.md)为 99/99。真机仍暂缓。

## 验收结果

按测试类与方法名去重，共 [99 个 XCTest](tests.txt) 通过。对照第四轮原始日志，原有 89 项全部保留通过，新增 10 项。常规 UI 按原有 23 项与新增 1 项分开执行。计数不含开发中失败的旧实现、重复迭代、模拟器批测和临时诊断。

| 范围 | 结果 | 证据 |
| --- | --- | --- |
| SwiftPM 逻辑 | 64/64 | 逻辑测试 |
| macOS Vision | 7/7 | Vision 采证及双门槛 |
| 常规模拟器 UI | 23/23 加 1/1 | 原套件、新 T20、等待可点击后两次复跑 |
| 系统相册 UI | 4/4 | 默认、原回归、R9、270° |
| Release 模拟器构建 | 通过 | 编译日志 |
| 联系人权限策略 | 五状态通过，仅函数级 | 权限日志 |

macOS 标准集 与 iOS 模拟器标准集 各 240/240，含 219 个非空值与 21 个正确空值。传真单独 30/30。两端分别对照第四轮相同平台的首轮 JSON，30 张逐条剔除耗时后其余结果均相同。平均耗时分别为 239.62 和 868.64 ms。测量期间另有 UI 测试运行，未做独占性能对比。见 iOS 批测、逐组对照 与 项目输入清单。

## T20 和 R9

- 扫描取消后清除边角、阶段与失败状态。用可控制返回时刻的识别器验证前一轮晚到的结果不会替换重选后的新草稿。另测空白图、识别抛错、手动补录、并发保存及连续编辑。
- 应用进入后台即取消正在读取的照片并使旧回调失效。短暂 inactive 不取消读取。系统相册专项验证首次选 TC14 后手动取消、回桌面、解码失败三条分支，每次都重新导入 TC04 并核对姓名。仅在模拟器 Debug 相册测试和隔离启动参数下，首次读取可注入 12 秒等待或无效字节。Release 未包含注入开关。真实大图传输中断仍需另验。
- UI 覆盖连续进出三次、放弃改名、取消重复保存及重启后仅留一条原卡。原 T20 校验用例初跑时菜单刚关闭，框架自动重试点击后通过。增加等待按钮可点击后连续复跑两次通过。

## NEW-04

使用第四轮失败文件的[逐字节副本](../../../Fixtures/Orientation/TC14-rot270.png)。修复前 iOS 对照实验显示，方向正确时仍可能误读。将侧向名片的校正像素摆正，再执行一次整图识别。仅在置信度不下降、评分提高、已有字段和号码邮箱数量受保护时使用新结果。保留总校正角和自动替换前原文。若整图候选没有胜出，局部快读和精读都一致时，可用独立的整图复读核对邮箱中丢失的点号。业务代码不读取样本 ID 或标准答案。

- macOS 原实现和仅加整图复读的中间版本仍误读主邮箱。复读诊断后加入有限的交叉核对，最终主邮箱正确，无需点备选。
- 首次 iOS UI 检查通过职位、传真、邮箱等断言后，未能通过占位符定位多行地址。改为未经手改直接保存、重启后断言详情中的完整地址，最终通过。另由 iOS 自动字段核实识别阶段的地址。
- TC14 的职位、传真、邮箱、地址均已恢复。额外 TC04、TC20 的 270° 副本在模拟器批测中也与各自正向图一致。原有额外 10 张在 iOS 诊断中与第四轮 macOS 记录的字段一致（忽略姓名、公司、职位、地址空白）。诊断程序不进入应用或标准集。
- **已知边界**　另行旋转的 TC01 在 iOS 修复前后均读为“陈亦丹”，正向标准图为“陈亦舟”。两次识别都给出错误姓名，未按样本内容猜改。该结果只属于额外探测。尚无全方向泛化结论。

## 复跑

在项目根目录指定专用 iOS 18 模拟器的 SIMULATOR_UDID。以下 UI 命令会重置隔离测试库并添加测试照片。每组完成后先取证。期末版完整操作见[模拟器验证指南](../../Mac-Verification.md)。

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
bash Scripts/verify_mac.sh
bash Scripts/run_evaluation.sh --strict --strict-e2e
bash Scripts/verify_photos.sh --exceptions
bash Scripts/verify_photos.sh --orientation
bash Scripts/verify_photos.sh
bash Scripts/verify_photos.sh --regression
bash Scripts/run_simulator_evaluation.sh
bash Scripts/verify_contact_permissions.sh
```

### 单独复现 14 条额外输入

在项目根目录运行，先设置好已启动的专用 iOS 18 模拟器的 `SIMULATOR_UDID`。[extra.swift](extra.swift) 读取 10 张回归图与 4 张侧向样本，不操作系统相册。下面的命令使用当前检出的扫描逻辑。对照冻结版时请使用[第六轮结果](../../Final/OCR/extra-round6.json)，[第五轮结果](../../Final/OCR/extra-round5.json)保留当时的姓名误读。

```bash
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
mkdir -p .build
out="$(mktemp -d "$PWD/.build/extra-XXXXXX")"
xcrun --sdk iphonesimulator swiftc -target "$(uname -m)-apple-ios17.4-simulator" \
  -sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
  Source/Models/{BusinessCard,CardFormValues,ScanDraft}.swift \
  Source/Services/{CardScanPipeline,SampleCardFactory}.swift Source/Common/ManualCardQuad.swift \
  Source/CamCardCore/BusinessCardFieldParser.swift Reports/RevisionResults/round5/extra.swift -o "$out/extra"
xcrun simctl spawn "$SIMULATOR_UDID" "$out/extra" "$PWD" "$out"
echo "$out/extra.json"
```
