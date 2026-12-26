# 第六轮自动化执行摘要

2026 年 12 月 23 日 10:52–13:10（北京时间），在 macOS 15.5、Xcode 16.0 和 iPhone 16 Pro 模拟器（iOS 18.0）上复测 CamCard 1.1（构建 2）。下表从当日归档日志提取。结束时间取各测试套件的最后一条通过记录，整个复测时段还包括人工核对和专项评测。

**104 个不同方法全部通过，0 失败、0 跳过。** 九份日志共 105 条通过记录，默认相册组重复一次。逻辑 67 项、Vision 8 项、常规界面 24 项、系统相册 5 项。相机压力迭代、深色模式定向复跑、固定集批处理和 14 条额外输入单列。

| 组别 | 原日志（相对 Evidence/logs） | 结束时间 | 通过次数 | 首次计入的方法数 |
| --- | --- | ---: | ---: | ---: |
| 逻辑与存储 | `run1/logic.log` | 10:56:37.405 | 67 | 67 |
| macOS Vision | `run1/vision.log` | 10:56:54.492 | 8 | 8 |
| 常规界面 | `run1/simulator.log` | 11:03:45.739 | 24 | 24 |
| 相册侧向姓名 | `photos-name.log` | 11:05:30.345 | 1 | 1 |
| 相册异常 | `photos-exceptions.log` | 11:06:53.434 | 1 | 1 |
| 相册方向 | `photos-orientation.log` | 11:07:26.884 | 1 | 1 |
| 相册默认 | `photos-default-run1.log` | 11:09:01.135 | 1 | 1 |
| 相册默认复跑 | `photos-default-run2.log` | 11:10:29.723 | 1 | 0 |
| 相册回归 | `photos-regression.log` | 11:13:09.055 | 1 | 1 |
| 合计 | | | 105 | 104 |

## 如何复核

[逐条通过记录](PassedCases.txt)按各组结束时间收录原日志的通过行。以测试类和方法名去重，界面测试统一去掉模块前缀 `CamCardAppUITests.`。结果与[本轮清单](current-104-test-names.txt)相同，包含全部[上轮 99 项](prev-round-99-test-names.txt)和[新增 5 项](new-5-test-names.txt)。新增项覆盖同音与换姓保护、两次读数和拼音约束、VCF 文件回读、侧向姓名识别与重启。

## 日志摘录

以下按上表组别摘录各日志最后一条执行汇总。带 # 的行标明来源。原始日志和环境记录随第六轮 TestReport.md 独立归档。

```text
# run1/logic.log
Executed 67 tests, with 0 failures (0 unexpected) in 2.109 (2.113) seconds
# run1/vision.log
Executed 8 tests, with 0 failures (0 unexpected) in 15.558 (15.560) seconds
# run1/simulator.log
Executed 24 tests, with 0 failures (0 unexpected) in 402.030 (402.044) seconds
# photos-name.log
Executed 1 test, with 0 failures (0 unexpected) in 21.333 (21.337) seconds
# photos-exceptions.log
Executed 1 test, with 0 failures (0 unexpected) in 51.158 (51.160) seconds
# photos-orientation.log
Executed 1 test, with 0 failures (0 unexpected) in 19.577 (19.580) seconds
# photos-default-run1.log
Executed 1 test, with 0 failures (0 unexpected) in 81.419 (81.422) seconds
# photos-default-run2.log
Executed 1 test, with 0 failures (0 unexpected) in 81.259 (81.264) seconds
# photos-regression.log
Executed 1 test, with 0 failures (0 unexpected) in 89.748 (89.751) seconds
```

测试方法与课程场景分别计数。[课程验收](../../Verification/Acceptance.md)仍有 T03、T04 两项缺真机证据。[返回期末报告](../README.md)
