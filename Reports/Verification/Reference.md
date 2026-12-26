# 名片全能王 8.66.0 与 CamCard 1.1 黑盒对照

**两端都能从相册识别、校对并保存名片。** TC01 重裁后均保留改名与空邮箱，TC08 用相同的正确号码检索时均能找回记录。启动入口、保存落点、识别字段和导出路径存在差异，未证明完整行为等价。

[30 张逐卡字段、截图与标注](Comparison/Fields.md) · [270 条字段记录](Comparison/fields.json) · [复刻版 iOS 输出](Comparison/Replica/ocr_results.json) · [评测指标](Comparison/Replica/metrics.json) · [证据摘要校验](Comparison/SHA256SUMS.txt)

## 环境和取证范围

2026 年 12 月 26–27 日，北京时间。主机 macOS 15.5，Xcode 16.0。

- **原版**　名片全能王 8.66.0，构建 8.66.0.2611131912，应用标识 com.intsig.camcard.lite。Mac 上运行 iOS 版，中文界面、未登录，识别语言显示英语、简体中文、繁体中文。使用普通识别，未开启保存后高精度识别。逐张选择 Mac 图库内的合成 PNG，在编辑前记录界面字段。遇到公司匹配弹窗时取消，不选候选项。未访问原版内部存储。
- **复刻版**　冻结代码的临时副本构建成功。iPhone 16 Pro 模拟器，iOS 18.0。新机实测空态、选图、取消、TC08 保存与查询。另在该模拟器用项目[原有脚本](../../Scripts/run_simulator_evaluation.sh)批量运行扫描核心。其余明确标为“第六轮”的界面证据来自 12 月 23 日，未重跑整套 XCTest。
- **可比性**　使用[同一批 30 张合成名片](../dataset_contact_sheet.png)，不是两端逐像素比较。原版开始时已有两条记录，未清库。复刻版使用隔离空库。设备、窗体、原版相册处理和复刻版批量输入有差别。截图均为应用窗口，未附既有名片列表。

## 12 组操作证据

| 操作 | 原版观察 | 复刻版证据及判断 |
| --- | --- | --- |
| 01 启动与空态 | [首页](Comparison/UI/01-home.jpg)有首页、名片夹、拍摄、企业等入口。已有数据，未观察首次空态 | [空库启动](Comparison/UI/R01-start.jpg)直接进入名片夹，导航不同 |
| 02 相机不可用 | [手动输入](Comparison/UI/06-empty.jpg)点添加名片图像，提示[无法访问相机](Comparison/UI/07-camera.jpg)，关闭后仍可手填 | [拍摄页](Comparison/UI/R02-camera.jpg)显示相册和示例路径。触发入口不同，两端均不能据此判断真机授权与实拍 |
| 03 选择图片 | [添加名片](Comparison/UI/02-add.jpg)进入[相册](Comparison/UI/13-four.jpg)，[单选 TC01](Comparison/UI/14-pick01.jpg)点完成进入识别 | [系统选图器](Comparison/UI/R03-picker.jpg)单选 TC08 后还需[使用照片](Comparison/UI/R05-confirm.jpg)，确认步骤不同 |
| 04 拖角重裁 | TC01 的[初始框](Comparison/UI/17-crop.jpg)有角和边中点。[移动左上角](Comparison/UI/20-moved.jpg)点完成后出现[处理画面](Comparison/UI/21-recognition.jpg)，未见单独询问 | 第六轮[手动重裁](../../Assets/Screenshots/Final/01-crop.webp)后可自行决定是否重识别。触发方式不同 |
| 05 竖排文字 | [TC07](Comparison/Original/TC07.jpg)的[姓名栏](Comparison/Original/TC07.txt)为明顾执，事务所进入公司栏，多个部门栏混有数字 | 本轮扫描核心输出顾清和、明道律师事务所。原版界面高亮不作为完整 OCR 原文 |
| 06 人工编辑保护 | TC01 改为“测试改名”并清空邮箱。[重裁前](Comparison/UI/19-before.jpg)和[重裁后](Comparison/UI/22-after.jpg)均保留这两项，[界面读数](Comparison/UI/22-after.txt)可查 | 第六轮[复刻版重识别](../../Assets/Screenshots/Final/02-review.webp)保留手动值。该操作结果一致 |
| 07 保存与详情 | 相册 TC04 保存后进入[名片详情](Comparison/UI/29-detail.jpg)，[展开](Comparison/UI/30-expand.jpg)查看传真。手工苏晚卡保存则回到[添加名片](Comparison/UI/09-saved.jpg) | TC08 从[校对](Comparison/UI/R06-review.jpg)确认后回到[名片夹](Comparison/UI/R07-list.jpg)，符合课程 T12。两端保存落点不同 |
| 08 搜索与管理 | [手工双号](Comparison/UI/08-dual.jpg)保存后，查 13800001313 [命中一条](Comparison/UI/10-match.jpg)。换词后曾[仍见旧结果](Comparison/UI/11-cross.jpg)，清空后粘贴 121213800 再查[无结果](Comparison/UI/12-cross-fresh.jpg)。原版支持[分组](Comparison/UI/34-select.jpg) | 图片识别后查[第二号](Comparison/UI/R08-match.jpg)与[跨号片段](Comparison/UI/R09-cross.jpg)分别为 1、0。比较输入为相同正确号码，原版自动字段另列。复刻版按标签筛选，未验证两套分类规则等价 |
| 09 修改与重启 | TC04 工作传真从 01000007777 [改为 01000007778](Comparison/UI/28-fax.jpg)，加入[分组](Comparison/UI/35-grouped.jpg)并写[备注](Comparison/UI/36-note.jpg)。[退出前](Comparison/UI/37-prior.jpg)与[重启后](Comparison/UI/38-restart.jpg)可见修改值。从列表[重开详情](Comparison/UI/39-reopened.jpg)仍见组名和备注 | 第六轮[编辑传真](../../Assets/Screenshots/Final/05-fax.webp)与[清空重启](../../Assets/Screenshots/Final/08-clear.webp)通过。原版未做传真清空重启，复刻版同卡全字段界面核对仍可补充 |
| 10 联系人导出 | 详情提供存入通讯录和[分享名片](Comparison/UI/31-share.jpg)。点更多后系统分享项标题为 CamCard cc.co，退出面板。未选接收人、未写系统通讯录，未取得可回读的原版 VCF | 第六轮[VCF 分享](../../Assets/Screenshots/Final/06-contact.webp)及文件回读有证据。原版导出字段映射未判定 |
| 11 删除 | [更多菜单](Comparison/UI/32-menu.jpg)点击删除，[未同步警告](Comparison/UI/40-delete.jpg)后取消，[原卡仍在](Comparison/UI/41-kept.jpg)。随后仅删除两张测试卡，测试组[归零](Comparison/UI/43-zero.jpg)，移除该组后[原两张仍在](Comparison/UI/45-final.jpg) | 第六轮 T17 覆盖取消、确认与重启。单次操作符合预期，不能证明连续删除或真机稳定性 |
| 12 退出与识别异常 | [取消选图](Comparison/UI/05-cancel.jpg)返回添加页，退出编辑需[确认放弃](Comparison/UI/23-discard.jpg)。TC16 [初读](Comparison/Original/TC16.jpg)及[复验](Comparison/Original/TC16-repeat.jpg)均见空姓名栏，可手填 | [取消选图](Comparison/UI/R04-cancel.jpg)返回前一拍摄页。TC16 读出 Alex Turner。第六轮另测空白图，未在原版输入空白图 |

## 读数与解释

主字段 240 项中，109 项同值、25 项归一化后相同、69 项内容或分栏有差异、36 项未见对应控件、1 项显示空栏。传真另计，8 项有可见读数且相同，22 项未见对应控件。未见不等于空值。详见[字段比较规则和各卡明细](Comparison/Fields.md)。

- **额外内容**　TC01 把宣传语“让数据流动”另列为公司地址。TC04 姓名栏只显示中文，保存后的更多资料中仍有英文。两例说明分栏不同不一定丢失信息。
- **号码和邮箱**　TC08 图片原版两手机栏实际为 113300001212、213800001313，分别多出前导 1、2。TC14 原版邮箱为 iuojianguo@example.cn，复刻版为 luo.jianguo@example.cn。搜索结果不能替代对自动字段的检查。
- **字段归类**　TC21 原版把黎岸工作室放进姓名栏，Fang Li 和方黎分别进入部门和职位。复刻版姓名为方黎 Fang Li。
- **复刻版复跑**　12 月 27 日在新模拟器重新执行固定集，30 张字段对象与[第六轮存档](../Final/OCR/ios-round1/ocr_results.json)逐卡相同。主字段与项目标注匹配 240/240，传真 30/30。这组数字不表示原版等价率。

[课程验收矩阵](Acceptance.md) · [测试范围与限制](Pending.md) · [期末报告](../Final/README.md)
