# PeerFeedbackVerification — 三位同学 15 项（第六轮）

> 归档节选。实测结论保留当轮口径。详细日志、模拟器数据与未公开附件仅在本地保留。

- ✅ 已解决 / ⚠️ 部分（真机暂缓、设计保留或人工轮次缺口）/ ➖ 设计保留 / ❓ 未验证。真机统一暂缓。
- 本轮 104/104 自动化、macOS 三轮 + iOS 全量 240/240、人工库 28 张；R12 系统通讯录与 VCF 已实际验证。

## 一、李佳雨（5 项）

| # | 反馈 | 判定 | 本轮实测/证据 |
| ---: | --- | --- | --- |
| 1 | TC04 传真字段丢失 | **✅ 已解决** | 默认相册自动 2/2；**本轮人工** TC04 编辑 7777→778→保存→重启详情 778→清空→重启无传真，手机 13600005555/办公 01000006666 不变；OCR 原文含 Fax、自动字段含传真、独立传真输入框；TC08 传真空；VCF `TEL;TYPE=WORK,FAX:01000007777` 由本轮真实分享文件回读确认（`CNContactVCardSerialization`），并已实际系统通讯录写入 WorkFAX。证据：人工 AX、清空重启、VCF、回读 |
| 2 | 手动裁剪后仍用旧 OCR | **✅ 已解决（本轮人工 TC01/TC07）** | 人工 TC01：改姓名“重裁姓名”、清空邮箱→拖动左上角 24×14pt→完成→stale 提示→重新识别→人工姓名/邮箱保留→保存；人工 TC07：改“重裁顾”、清空邮箱→拖角→完成→stale→重新识别（新 OCR 字段明显变差）→人工姓名/邮箱保留→保存；`testRecropPreservesClearedEmailAndEditedName` 通过；TC01/TC07 各一次，未连续多次。证据：TC01 stale、TC01 重识别、TC07 stale、TC07 重识别 |
| 3 | TC07 竖排姓名错误/字段缺失 | **✅ 已解决** | 人工导入 TC07：顾清和/明道律师事务所/执业律师 / Attorney at Law/13500008888/02500009999/02500001010/gu.qinghe@example.com/网址空/南京市鼓楼区中山路0000号 国际大厦 26 层；`usedColumnLayout=true`；`textBeforeLocalReview` 有（初始邮箱 `9u .qinghe@examPle .con`→自动修正）；无顾执/错国码/漏位。证据：校对页、DB（48491D7F 等） |
| 4 | 无空格斜杠两个手机号导出错误 | **✅ 已解决** | 人工 TC08 手机 `13300001212 / 13800001313`；`testContactBoundariesAndVCardRoundTrip`（四种分隔符、两条 TEL;TYPE=CELL 回读）通过；`test_T19_vCard_mapsAllFields`、`testInternationalOCRNumberSurvivesSaveSearchAndExport` 通过；本轮真实 VCF 回读确认 WorkFAX 等标签；未用 TC08 实机导出 VCF（框架覆盖） |
| 5 | 搜索跨号码片段错误命中 | **✅ 已解决（模拟器）** | 人工 14 查询：相关姓名/公司/职位/两个手机/格式化/办公/邮箱/拼音均 1 条；`121213800`=0、`99999999`=0；高亮可见；清空恢复。**仅填第二手机号** 13800001313 新建→保存→“可能重复添加”→取消/放弃未新增。证据：结果 JSON、重复提示 |

## 二、刘礼嘉（A01–A05）

| # | 反馈 | 判定 | 本轮实测/证据 |
| --- | --- | --- | --- |
| A01 | 裁剪控制点不足 | **✅ 已解决（逻辑 + 自动拖角 + 人工）** | `ManualCardQuadTests` 7/7（四角/四边中点/整边/重置/自交/极小/凹陷/完成）；`testRecrop...` 真实拖动；人工 TC01/TC07 编辑器实际见 4 角+4 边中点（TC01 编辑器），拖动左上角后其他角保持，完成可继续 OCR/保存 |
| A02 | 姓和名分开编辑 | **➖ 设计保留** | 完整姓名字段；中文/英文/中英混合（周慕青 Zhou Muqing、Jonathan Pike Jr.、Li Ming、陈亦舟）编辑保存导出通过；`testContactPermissionsAndBilingualExport` 通过；未实现独立姓/名页面 |
| A03 | 保存后没有直接进入详情 | **✅ 已解决（设计保留：返回列表）** | `test_T12_save_returnsToListWithNewCard`、`testFilteredSaveRevealsNewCardAndCancelPreservesFilters`、`testSaveWhileFilteringTaggedCardsRevealsUntaggedCard` 通过；人工 28 次保存均回列表、新卡可见可进详情；保存后直接进详情为设计保留 |
| A04 | 搜索历史与搜索高亮 | **⚠️ 部分（搜索/高亮通过；历史设计保留）** | 人工 14 查询（姓名/公司/职位/手机/办公/邮箱/拼音/多关键词/格式化/无结果/清空）；高亮青色，浅/深可见；`test_T15...` 浅/深通过；搜索历史未实现（设计保留） |
| A05 | 原图查看入口与重新拍摄 | **✅ 已解决（重拍覆盖设计保留）** | 人工新卡 180°/90°：默认正向校正图→切原图保留方向/背景→切回→放大→关闭→编辑页→重启后再看；TC14-rot90 哈希样本同样通过；重拍覆盖未实现，设计保留 |

## 三、英文评审（F1–F5）

| # | 反馈 | 判定 | 本轮实测/证据 |
| --- | --- | --- | --- |
| F1 | 相机闪退 | **⚠️ 部分（模拟器通过；真机暂缓）** | 普通启动无相机降级页；`testSimulatedPermissionDenialOffersFallbacks`、`testSimulatedCaptureFailureRetryRetakeAndConfirm` **10 次迭代 10/10**（146s）、`testSimulatedSessionResumesAfterBackground`、`test_T04_capture_entersRecognitionFlow` 通过；重拍/使用照片→Vision→校对页、相册取消 R9；真机拍照/闪光灯/硬件中断暂缓 |
| F2 | 删除名片闪退 | **⚠️ 部分（自动化通过；人工 3 轮未重复；真机暂缓）** | `test_T17_delete_removesCardFromList`、`testBottomDeleteCancelThenConfirmAndRelaunch` 通过；`testDiskReopenAfterFaxEditAndDeleteByID`、`testRetryOnlyCleansRegisteredUnreferencedImages` 等通过；本轮未人工双卡 3 轮；真机暂缓 |
| F3 | 国际电话号码丢失 | **✅ 已解决** | TC22 人工 `+12125550188/+12125550199/+12125550200`；synthetic 01/02/04/05/06 与 TC16/19/28 `+` 保留；全角/混合括号/断行逻辑通过；VCF 回读 + 保留 |
| F4 | 英文公司/职位/第二邮箱/网址 | **✅ 已解决（项目英文样本 + 人工文本；评审原图不可得）** | synthetic-03 人工/诊断双邮箱+裸域名；`testEnglishTradeWithoutWebsite` 人工文本含 Daniel Okafor / dan.okafor@mailbox.example 通过；项目 synthetic-04 为 no-email 样本，人工导入邮箱/网址空；TC16/19/28 正确；评审原 card-02/03 不可得 |
| F5 | 缺少 Home/Tab | **➖ 设计保留** | 名片夹入口、空态/列表/扫描/搜索/标签/详情正常；完整 Home/Tools/Settings/批量扫描/二维码不在范围 |

## 汇总

| 判定 | 数量 | 项目 |
| --- | ---: | --- |
| ✅ 已解决 | 10 | 李佳雨 1–5；刘礼嘉 A01、A03、A05；英文 F3、F4 |
| ⚠️ 部分 | 3 | A04（历史设计保留）；F1（真机暂缓）；F2（真机暂缓 + 人工 3 轮未重复） |
| ➖ 设计保留 | 2 | A02（姓/名分开）；F5（Home/Tab） |

- 本轮新增：李佳雨 1 人工传真全流程、问题 2 人工 TC01/TC07 重裁、问题 5 第二手机号重复提醒；R12 系统通讯录真实完整/有限/拒绝/分享/VCF 回读/清理已覆盖（见 BugVerification `3）。
- 设计保留不判课程失败；真机风险继续保留。
