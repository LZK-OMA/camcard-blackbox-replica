# 30 张合成名片的逐字段对照

[对照结论与操作截图](../Reference.md) · [原始标注](../../../ground_truth.json) · [复刻版逐卡输出](Replica/ocr_results.json) · [机器可读对照](fields.json)

每张核对八个主字段，传真另列。比较对象是原版编辑页的可见字段和复刻版自动字段。未出现的原版控件记为“未见”，明确空白的姓名框记为“空栏”，两类都不计入一致或差异。“—”表示标注或复刻版无值。原版仅取正常识别，未启用保存后提交的高精度识别。

原版同类多栏按显示顺序以全角斜杠隔开。工作电话对应办公电话，首页对应网址，部门另记。相同文本记同值。号码按每个值的数字集合比较，网址忽略协议、大小写及末尾斜杠，邮箱忽略大小写，其他字段仅忽略空白，归一化后相同记格式。未合并职位翻译、国家前缀和额外公司。差异可能由增补、排序、分栏或误读造成，不等于识别错误。首屏无法证明屏外字段缺失。TC04 补采了下半页。TC16 二次重放未重复计数。

| 样本截图 | 原版姓名栏 | 复刻版姓名 | 同值 | 格式 | 有差异 | 未见或空栏 | 有差异的主字段 |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| [TC01](Original/TC01.jpg) | 陈亦舟 | 陈亦舟 | 5 | 1 | 2 | 0 | 公司、公司地址 |
| [TC02](Original/TC02.jpg) | 林知微 | 林知微 | 3 | 0 | 3 | 2 | 公司、职位、公司地址 |
| [TC03](Original/TC03.jpg) | 沈亦白 | 沈亦白 | 5 | 0 | 2 | 1 | 公司、公司地址 |
| [TC04](Original/TC04.jpg) | 周慕青 | 周慕青 Zhou Muqing | 2 | 1 | 5 | 0 | 姓名、公司、职位、手机、公司地址 |
| [TC05](Original/TC05.jpg) | Daniel Whitfield | Daniel Whitfield | 4 | 1 | 3 | 0 | 公司、职位、公司地址 |
| [TC06](Original/TC06.jpg) | Emily Carr | Emily Carr | 5 | 1 | 1 | 1 | 公司地址 |
| [TC07](Original/TC07.jpg) | 明顾执 | 顾清和 | 0 | 0 | 4 | 4 | 姓名、公司、职位、公司地址 |
| [TC08](Original/TC08.jpg) | 苏晚 | 苏晚 | 5 | 1 | 2 | 0 | 手机、公司地址 |
| [TC09](Original/TC09.jpg) | Marcus Reed | Marcus Reed | 5 | 1 | 2 | 0 | 公司、公司地址 |
| [TC10](Original/TC10.jpg) | 高维桢 | 高维桢 | 6 | 1 | 1 | 0 | 公司地址 |
| [TC11](Original/TC11.jpg) | 江砚 | 江砚 Jiang Yan | 3 | 1 | 4 | 0 | 姓名、公司、职位、公司地址 |
| [TC12](Original/TC12.jpg) | 何一鸣 | 何一鸣 | 4 | 1 | 1 | 2 | 公司地址 |
| [TC13](Original/TC13.jpg) | Olivia Bennett | Olivia Bennett | 3 | 1 | 2 | 2 | 工作电话、公司地址 |
| [TC14](Original/TC14.jpg) | 罗建国 | 罗建国 | 4 | 0 | 2 | 2 | 工作邮箱、公司地址 |
| [TC15](Original/TC15.jpg) | 温以宁 | 温以宁 Wen Yining | 3 | 1 | 4 | 0 | 姓名、公司、职位、公司地址 |
| [TC16](Original/TC16.jpg) | 空栏 | Alex Turner | 0 | 0 | 0 | 8 | — |
| [TC17](Original/TC17.jpg) | 赵小满 | 赵小满 | 5 | 0 | 1 | 2 | 公司地址 |
| [TC18](Original/TC18.jpg) | 韩沐 | 韩沐 | 4 | 1 | 2 | 1 | 公司、公司地址 |
| [TC19](Original/TC19.jpg) | Charlotte Hughes | Charlotte Hughes | 5 | 1 | 2 | 0 | 公司、公司地址 |
| [TC20](Original/TC20.jpg) | 邵怀瑾 | 邵怀瑾 | 5 | 0 | 2 | 1 | 职位、公司地址 |
| [TC21](Original/TC21.jpg) | 黎岸工作室 | 方黎 Fang Li | 1 | 1 | 2 | 4 | 姓名、职位 |
| [TC22](Original/TC22.jpg) | Jonathan Pike Jr | Jonathan Pike Jr. | 3 | 1 | 3 | 1 | 姓名、工作电话、公司地址 |
| [TC23](Original/TC23.jpg) | 欧阳澜 | 欧阳澜 | 6 | 1 | 1 | 0 | 公司地址 |
| [TC24](Original/TC24.jpg) | 白露 | 白露 Bai Lu | 4 | 1 | 3 | 0 | 姓名、职位、公司地址 |
| [TC25](Original/TC25.jpg) | Grace O ' Donnell | Grace O'Donnell | 2 | 2 | 2 | 2 | 手机、公司地址 |
| [TC26](Original/TC26.jpg) | 郑执 | 郑执 | 4 | 1 | 2 | 1 | 公司、公司地址 |
| [TC27](Original/TC27.jpg) | 许星野 | 许星野 Xu Xingye | 3 | 1 | 4 | 0 | 姓名、公司、职位、公司地址 |
| [TC28](Original/TC28.jpg) | Noah Feldman | Noah Feldman | 3 | 2 | 1 | 2 | 工作电话 |
| [TC29](Original/TC29.jpg) | 傅明远 | 傅明远 | 5 | 1 | 2 | 0 | 公司、公司地址 |
| [TC30](Original/TC30.jpg) | Ethan Cole | Ethan Cole | 2 | 1 | 4 | 1 | 公司、手机、工作电话、公司地址 |

## TC01

[输入图片](../../../Fixtures/Images/TC01.png) · [原版表单](Original/TC01.jpg) · [界面文字](Original/TC01.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 陈亦舟 | 陈亦舟 | 陈亦舟 | 同值 |
| 公司 | 星澜科技（深圳）有限公司 | 星澜科技(深圳)有限公司 　／　 SHENZHEN XINGLAN TECHNOLOGY CO., LTD. | 星澜科技（深圳）有限公司 | 有差异 |
| 职位 | 产品总监 | 产品总监 | 产品总监 | 同值 |
| 手机 | 13800001234 | 13800001234 | 13800001234 | 同值 |
| 工作电话 | 075500005678 | 075500005678 | 075500005678 | 同值 |
| 工作邮箱 | chen.yizhou@example.com | chen.yizhou@example.com | chen.yizhou@example.com | 同值 |
| 首页 | https://www.example.com | www.example.com | https://www.example.com | 格式 |
| 公司地址 | 深圳市南山区科苑南路 0000 号 8 栋 1201 | 中国 深圳市 南山区科苑南路 0000 号 8 栋 1201 　／　 让数据流动 | 深圳市南山区科苑南路 0000号 8栋 1201 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC02

[输入图片](../../../Fixtures/Images/TC02.png) · [原版表单](Original/TC02.jpg) · [界面文字](Original/TC02.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 林知微 | 林知微 | 林知微 | 同值 |
| 公司 | 衡远咨询（上海）有限公司 | (上海)有限公司 | 衡远咨询（上海）有限公司 | 有差异 |
| 职位 | 高级合伙人 | 衡远 　／　 咨询 　／　 高级合伙人 | 高级合伙人 | 有差异 |
| 手机 | 13900001111 | 13900001111 | 13900001111 | 同值 |
| 工作电话 | 02100002222 | 02100002222 | 02100002222 | 同值 |
| 工作邮箱 | — | 未见 | — | 未见 |
| 首页 | — | 未见 | — | 未见 |
| 公司地址 | 上海市静安区南京西路 0000 号 恒隆广场 2 座 3301 | 中国 上海市 静安区南京西路 0000 号恒隆广场 2 座 3301 | 上海市静安区南京西路0000号 恒隆广场 2座 3301 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC03

[输入图片](../../../Fixtures/Images/TC03.png) · [原版表单](Original/TC03.jpg) · [界面文字](Original/TC03.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 沈亦白 | 沈亦白 | 沈亦白 | 同值 |
| 公司 | 云栖数据科技有限公司 | 23栖数据科技有限公司 | 云栖数据科技有限公司 | 有差异 |
| 职位 | 数据架构师 | 数据架构师 | 数据架构师 | 同值 |
| 手机 | 13700003333 | 13700003333 | 13700003333 | 同值 |
| 工作电话 | 057100004444 | 057100004444 | 057100004444 | 同值 |
| 工作邮箱 | shen.yibai@example.cn | shen.yibai@example.cn | shen.yibai@example.cn | 同值 |
| 首页 | — | 未见 | — | 未见 |
| 公司地址 | 杭州市余杭区文一西路 0000 号 5 号楼 602 | 中国 杭州市 余杭区文一西路 0000 号 5 号楼 602 | 杭州市余杭区文一西路 0000号 5号楼 602 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC04

[输入图片](../../../Fixtures/Images/TC04.png) · [原版表单](Original/TC04.jpg) · [界面文字](Original/TC04.txt) · [下半页](Original/TC04-lower.jpg) · [下半页文字](Original/TC04-lower.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 周慕青 Zhou Muqing | 周慕青 | 周慕青 Zhou Muqing | 有差异 |
| 公司 | 澜庭国际酒店集团 | 澜庭国际酒店集团 　／　 Lanting nternational Hotels Group | 澜庭国际酒店集团 | 有差异 |
| 职位 | 市场总监 / Marketing Director | Marketing Director 　／　 市场总监 | 市场总监 / Marketing Director | 有差异 |
| 手机 | 13600005555 | +8613600005555 | 13600005555 | 有差异 |
| 工作电话 | 01000006666 | 01000006666 | 01000006666 | 同值 |
| 工作邮箱 | muqing.zhou@example.com | muqing.zhou@example.com | muqing.zhou@example.com | 同值 |
| 首页 | https://www.example.com/lanting | www.example.com/lanting | https://www.example.com/lanting | 格式 |
| 公司地址 | 北京市朝阳区建国路 0000 号 澜庭大厦 18 层 | 中国 北京市 朝阳区建国路 0000 号澜庭大厦 18 层 | 北京市朝阳区建国路0000号 澜庭大厦 18层 | 有差异 |
| 工作传真 | 01000007777 | 01000007777 | 01000007777 | 同值 |

## TC05

[输入图片](../../../Fixtures/Images/TC05.png) · [原版表单](Original/TC05.jpg) · [界面文字](Original/TC05.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | Daniel Whitfield | Daniel Whitfield | Daniel Whitfield | 同值 |
| 公司 | Northbridge Analytics Ltd. | Northbridge Analwics Ltd. | Northbridge Analytics Ltd. | 有差异 |
| 职位 | Head of Research | Head Of Research | Head of Research | 有差异 |
| 手机 | +12025550143 | +12025550143 | +12025550143 | 同值 |
| 工作电话 | 2025550177 | 2025550177 | 2025550177 | 同值 |
| 工作邮箱 | daniel.whitfield@example.com | daniel.whitfield@example.com | daniel.whitfield@example.com | 同值 |
| 首页 | https://www.example.com | www.example.com | https://www.example.com | 格式 |
| 公司地址 | 1200 K Street NW, Suite 400, Washington, DC 20005 | USA Washington, DC 1200 K Street NW, Suite 400  20005 | 1200 K Street NW, Suite 400, Washington, DC 20005 | 有差异 |
| 工作传真 | 2025550188 | 2025550188 | 2025550188 | 同值 |

## TC06

[输入图片](../../../Fixtures/Images/TC06.png) · [原版表单](Original/TC06.jpg) · [界面文字](Original/TC06.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | Emily Carr | Emily Carr | Emily Carr | 同值 |
| 公司 | Halcyon Design Studio | Halcyon Design Studio | Halcyon Design Studio | 同值 |
| 职位 | Creative Director | Creative Director | Creative Director | 同值 |
| 手机 | — | 未见 | — | 未见 |
| 工作电话 | 02055500182 | 02055500182 | 02055500182 | 同值 |
| 工作邮箱 | emily.carr@example.co.uk | emily.carr@example.co.uk | emily.carr@example.co.uk | 同值 |
| 首页 | https://www.example.co.uk | www.example.co.uk | https://www.example.co.uk | 格式 |
| 公司地址 | 14 Camden Passage, London N1 8EA | United Kingdom London 14 Camden Passage  N1 8EA | 14 Camden Passage, London N1 8EA | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC07

[输入图片](../../../Fixtures/Images/TC07.png) · [原版表单](Original/TC07.jpg) · [界面文字](Original/TC07.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 顾清和 | 明顾执 | 顾清和 | 有差异 |
| 公司 | 明道律师事务所 | 事务所 | 明道律师事务所 | 有差异 |
| 职位 | 执业律师 / Attorney at Law | 师师 | 执业律师 / Attorney at Law | 有差异 |
| 手机 | 13500008888 | 未见 | 13500008888 | 未见 |
| 工作电话 | 02500009999 | 未见 | 02500009999 | 未见 |
| 工作邮箱 | gu.qinghe@example.com | 未见 | gu.qinghe@example.com | 未见 |
| 首页 | — | 未见 | — | 未见 |
| 公司地址 | 南京市鼓楼区中山路 0000 号 国际大厦 26 层 | 3 2 2 q 鼓国 律和律 楼际 000g阳中厦 000h山 0 0 0 e 路 2 　／　 5 5 5 i C | 南京市鼓楼区中山路0000号 国际大厦 26 层 | 有差异 |
| 工作传真 | 02500001010 | 未见 | 02500001010 | 未见 |

另有部门栏填写了「U 1 京号」「道清业」「A W M 8 T 9 F O g P 南」「00 e 市」。

## TC08

[输入图片](../../../Fixtures/Images/TC08.png) · [原版表单](Original/TC08.jpg) · [界面文字](Original/TC08.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 苏晚 | 苏晚 | 苏晚 | 同值 |
| 公司 | 星野文化传媒 | 星野文化传媒 | 星野文化传媒 | 同值 |
| 职位 | 内容运营经理 | 内容运营经理 | 内容运营经理 | 同值 |
| 手机 | 13300001212 / 13800001313 | 113300001212 　／　 213800001313 | 13300001212 / 13800001313 | 有差异 |
| 工作电话 | 01000001414 | 01000001414 | 01000001414 | 同值 |
| 工作邮箱 | su.wan@example.com | su.wan@example.com | su.wan@example.com | 同值 |
| 首页 | https://www.example.com/xingye | www.example.com/xingye | https://www.example.com/xingye | 格式 |
| 公司地址 | 北京市朝阳区酒仙桥路 0000 号 751 园区 A 座 | 中国 北京市 朝阳区酒仙桥路 0000 号 751 园区 A 座 | 北京市朝阳区酒仙桥路 0000号751园区A座 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC09

[输入图片](../../../Fixtures/Images/TC09.png) · [原版表单](Original/TC09.jpg) · [界面文字](Original/TC09.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | Marcus Reed | Marcus Reed | Marcus Reed | 同值 |
| 公司 | Verdant Supply Co. | Verdant Supply Co | Verdant Supply Co. | 有差异 |
| 职位 | Operations Manager | Operations Manager | Operations Manager | 同值 |
| 手机 | +16175550199 | +16175550199 | +16175550199 | 同值 |
| 工作电话 | +16175550200 | +16175550200 | +16175550200 | 同值 |
| 工作邮箱 | marcus.reed@example.com | marcus.reed@example.com | marcus.reed@example.com | 同值 |
| 首页 | https://www.example.com/verdant | www.example.com/verdant | https://www.example.com/verdant | 格式 |
| 公司地址 | 88 Harbor Street, Building C, Floor 3, Boston, MA 02110 | 88 Harbor Street 　／　 USA Massachusetts Boston Building C, Floor 3  02110 | 88 Harbor Street, Building C, Floor 3, Boston, MA 02110 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC10

[输入图片](../../../Fixtures/Images/TC10.png) · [原版表单](Original/TC10.jpg) · [界面文字](Original/TC10.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 高维桢 | 高维桢 | 高维桢 | 同值 |
| 公司 | 中衡资本 | 中衡资本 | 中衡资本 | 同值 |
| 职位 | 投资总监 | 投资总监 | 投资总监 | 同值 |
| 手机 | 13800002020 | 13800002020 | 13800002020 | 同值 |
| 工作电话 | 02100002121 | 02100002121 | 02100002121 | 同值 |
| 工作邮箱 | gaoweizhen@example.com | gaoweizhen@example.com | gaoweizhen@example.com | 同值 |
| 首页 | https://www.example.com/zhongheng | www.example.com/zhongheng | https://www.example.com/zhongheng | 格式 |
| 公司地址 | 上海市浦东新区陆家嘴环路 0000 号 国金中心 2 期 45 层 | 中国 上海市 浦东新区陆家嘴环路 0000 号国金中心 2 期 45 层 | 上海市浦东新区陆家嘴环路0000号 国金中心2期45 层 | 有差异 |
| 工作传真 | 02100002222 | 02100002222 | 02100002222 | 同值 |

## TC11

[输入图片](../../../Fixtures/Images/TC11.png) · [原版表单](Original/TC11.jpg) · [界面文字](Original/TC11.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 江砚 Jiang Yan | 江砚 | 江砚 Jiang Yan | 有差异 |
| 公司 | 澄观建筑设计事务所 | 澄观建筑设计事务所 　／　 Chengguan Architecture | 澄观建筑设计事务所 | 有差异 |
| 职位 | 主持建筑师 / Principal Architect | 主持建筑师 | 主持建筑师 / Principal Architect | 有差异 |
| 手机 | 13900002323 | 13900002323 | 13900002323 | 同值 |
| 工作电话 | 02800002424 | 02800002424 | 02800002424 | 同值 |
| 工作邮箱 | jiang.yan@example.com | jiang.yan@example.com | jiang.yan@example.com | 同值 |
| 首页 | https://www.example.com/chengguan | www.example.com/chengguan | https://www.example.com/chengguan | 格式 |
| 公司地址 | 成都市锦江区红星路 0000 号 创意产业园 B 座 5 层 | 中国 成都市 锦江区红星路 0000 号创意产业园 B 座 5 层 | 成都市锦江区红星路 0000号 创意产业园 B座5层 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

另有部门栏填写了「Principal Architect」。

## TC12

[输入图片](../../../Fixtures/Images/TC12.png) · [原版表单](Original/TC12.jpg) · [界面文字](Original/TC12.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 何一鸣 | 何一鸣 | 何一鸣 | 同值 |
| 公司 | — | 未见 | — | 未见 |
| 职位 | 独立摄影师 | 独立摄影师 | 独立摄影师 | 同值 |
| 手机 | 13600002525 | 13600002525 | 13600002525 | 同值 |
| 工作电话 | — | 未见 | — | 未见 |
| 工作邮箱 | heyiming@example.com | heyiming@example.com | heyiming@example.com | 同值 |
| 首页 | https://www.example.com/heyiming | www.example.com/heyiming | https://www.example.com/heyiming | 格式 |
| 公司地址 | 广州市海珠区新港中路 0000 号 302 室 | 中国 广州市 海珠区新港中路 0000 号 302 室 | 广州市海珠区新港中路0000号302室 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC13

[输入图片](../../../Fixtures/Images/TC13.png) · [原版表单](Original/TC13.jpg) · [界面文字](Original/TC13.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | Olivia Bennett | Olivia Bennett | Olivia Bennett | 同值 |
| 公司 | Kestrel Software | Kestrel Software | Kestrel Software | 同值 |
| 职位 | — | 未见 | — | 未见 |
| 手机 | +14085550166 | 未见 | +14085550166 | 未见 |
| 工作电话 | +14085550167 | +14085550166 　／　 +14085550167 | +14085550167 | 有差异 |
| 工作邮箱 | olivia.bennett@example.com | olivia.bennett@example.com | olivia.bennett@example.com | 同值 |
| 首页 | https://www.example.com/kestrel | www.example.com/kestrel | https://www.example.com/kestrel | 格式 |
| 公司地址 | 500 Union Avenue, San Jose, CA 95126 | USA California San Jose 500 Union Avenue  95126 | 500 Union Avenue, San Jose, CA 95126 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC14

[输入图片](../../../Fixtures/Images/TC14.png) · [原版表单](Original/TC14.jpg) · [界面文字](Original/TC14.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 罗建国 | 罗建国 | 罗建国 | 同值 |
| 公司 | 市城市规划研究院 | 市城市规划研究院 | 市城市规划研究院 | 同值 |
| 职位 | 高级工程师 | 高级工程师 | 高级工程师 | 同值 |
| 手机 | — | 未见 | — | 未见 |
| 工作电话 | 073100002727 | 073100002727 | 073100002727 | 同值 |
| 工作邮箱 | luo.jianguo@example.cn | iuojianguo@example.cn | luo.jianguo@example.cn | 有差异 |
| 首页 | — | 未见 | — | 未见 |
| 公司地址 | 长沙市岳麓区岳麓大道 0000 号 规划大厦 9 层 | 中国 长沙市 岳麓区岳麓大道 0000 号规划大厦 9 层 | 长沙市岳麓区岳麓大道 0000号 规划大厦9层 | 有差异 |
| 工作传真 | 073100002828 | 073100002828 | 073100002828 | 同值 |

## TC15

[输入图片](../../../Fixtures/Images/TC15.png) · [原版表单](Original/TC15.jpg) · [界面文字](Original/TC15.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 温以宁 Wen Yining | 温以宁 | 温以宁 Wen Yining | 有差异 |
| 公司 | 白鹭教育科技 | 白鹭教育科技 　／　 Egret Education Technology | 白鹭教育科技 | 有差异 |
| 职位 | 教研负责人 / Head of Curriculum | 教研负责人 　／　 Head Of Curriculum | 教研负责人 / Head of Curriculum | 有差异 |
| 手机 | 13500002929 | 13500002929 | 13500002929 | 同值 |
| 工作电话 | 02000003030 | 02000003030 | 02000003030 | 同值 |
| 工作邮箱 | yining.wen@example.com | yining.wen@example.com | yining.wen@example.com | 同值 |
| 首页 | https://www.example.com/egret | www.example.com/egret | https://www.example.com/egret | 格式 |
| 公司地址 | 广州市天河区珠江新城华夏路 0000 号 1601 | 中国 广州市 天河区珠江新城华夏路 0000 号 1601 | 广州市天河区珠江新城华夏路 0000号 1601 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC16

[输入图片](../../../Fixtures/Images/TC16.png) · [原版表单](Original/TC16.jpg) · [界面文字](Original/TC16.txt) · [第二次导入](Original/TC16-repeat.jpg) · [复验文字](Original/TC16-repeat.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | Alex Turner | 空栏 | Alex Turner | 空栏 |
| 公司 | Fold & Field | 未见 | Fold & Field | 未见 |
| 职位 | Founder | 未见 | Founder | 未见 |
| 手机 | +447700900123 | 未见 | +447700900123 | 未见 |
| 工作电话 | — | 未见 | — | 未见 |
| 工作邮箱 | alex@example.com | 未见 | alex@example.com | 未见 |
| 首页 | — | 未见 | — | 未见 |
| 公司地址 | Unit 7, Tileyard Road, London N7 9AH | 未见 | Unit 7, Tileyard Road, London N7 9AH | 未见 |
| 工作传真 | — | 未见 | — | 未见 |

## TC17

[输入图片](../../../Fixtures/Images/TC17.png) · [原版表单](Original/TC17.jpg) · [界面文字](Original/TC17.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 赵小满 | 赵小满 | 赵小满 | 同值 |
| 公司 | 满福楼餐饮管理有限公司 | 满福楼餐饮管理有限公司 | 满福楼餐饮管理有限公司 | 同值 |
| 职位 | 门店经理 | 门店经理 | 门店经理 | 同值 |
| 手机 | 13700003131 | 13700003131 | 13700003131 | 同值 |
| 工作电话 | 01000003232 | 01000003232 | 01000003232 | 同值 |
| 工作邮箱 | — | 未见 | — | 未见 |
| 首页 | — | 未见 | — | 未见 |
| 公司地址 | 北京市西城区前门大街 0000 号 满福楼 2 层 | 中国 北京市 西城区前门大街 0000 号满福楼 2 层 | 北京市西城区前门大街 0000号 满福楼2层 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC18

[输入图片](../../../Fixtures/Images/TC18.png) · [原版表单](Original/TC18.jpg) · [界面文字](Original/TC18.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 韩沐 | 韩沐 | 韩沐 | 同值 |
| 公司 | 恒锐精密制造（东莞）有限公司 | 恒锐精密制造(东莞)有限公司 | 恒锐精密制造（东莞）有限公司 | 有差异 |
| 职位 | 采购主管 | 采购主管 | 采购主管 | 同值 |
| 手机 | 13800003333 | 13800003333 | 13800003333 | 同值 |
| 工作电话 | 076900003434 / 076900003636 | 076900003434 　／　 076900003636 | 076900003434 / 076900003636 | 格式 |
| 工作邮箱 | han.mu@example.com | han.mu@example.com | han.mu@example.com | 同值 |
| 首页 | — | 未见 | — | 未见 |
| 公司地址 | 东莞市长安镇振安路 0000 号 恒锐工业园 A 栋 | 中国 东莞市 长安镇振安路 0000 号恒锐工业园 A 栋 | 东莞市长安镇振安路0000号 恒锐工业园 A 栋 | 有差异 |
| 工作传真 | 076900003535 | 076900003535 | 076900003535 | 同值 |

## TC19

[输入图片](../../../Fixtures/Images/TC19.png) · [原版表单](Original/TC19.jpg) · [界面文字](Original/TC19.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | Charlotte Hughes | Charlotte Hughes | Charlotte Hughes | 同值 |
| 公司 | Meridian Freight Ltd. | Meridian Freight Ltd | Meridian Freight Ltd. | 有差异 |
| 职位 | Logistics Coordinator | Logistics Coordinator | Logistics Coordinator | 同值 |
| 手机 | +447700900456 | +447700900456 | +447700900456 | 同值 |
| 工作电话 | 02000000789 | 02000000789 | 02000000789 | 同值 |
| 工作邮箱 | charlotte.hughes@example.co.uk | charlotte.hughes@example.co.uk | charlotte.hughes@example.co.uk | 同值 |
| 首页 | https://www.example.co.uk/meridian | www.example.co.uk/meridian | https://www.example.co.uk/meridian | 格式 |
| 公司地址 | 3 Trinity Buoy Wharf, London E14 0JY | United Kingdom London 3 Trinity Buoy Wharf  E14 0JY | 3 Trinity Buoy Wharf, London E14 0JY | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC20

[输入图片](../../../Fixtures/Images/TC20.png) · [原版表单](Original/TC20.jpg) · [界面文字](Original/TC20.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 邵怀瑾 | 邵怀瑾 | 邵怀瑾 | 同值 |
| 公司 | 仁和医院 | 仁和医院 | 仁和医院 | 同值 |
| 职位 | 主任医师 / 教授 | 主任医师 教授 | 主任医师 / 教授 | 有差异 |
| 手机 | 13900003737 | 13900003737 | 13900003737 | 同值 |
| 工作电话 | 02700003838 | 02700003838 | 02700003838 | 同值 |
| 工作邮箱 | shao.huaijin@example.com | shao.huaijin@example.com | shao.huaijin@example.com | 同值 |
| 首页 | — | 未见 | — | 未见 |
| 公司地址 | 武汉市武昌区解放路 0000 号 仁和医院 门诊楼 12 层 | 中国 武汉市 武昌区解放路 0000 号仁和医院门诊楼 12 层 | 武汉市武昌区解放路 0000号 仁和医院 门诊楼 12层 | 有差异 |
| 工作传真 | 02700003939 | 02700003939 | 02700003939 | 同值 |

## TC21

[输入图片](../../../Fixtures/Images/TC21.png) · [原版表单](Original/TC21.jpg) · [界面文字](Original/TC21.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 方黎 Fang Li | 黎岸工作室 | 方黎 Fang Li | 有差异 |
| 公司 | 黎岸工作室 | 未见 | 黎岸工作室 | 未见 |
| 职位 | 独立插画师 / Illustrator | 方黎 　／　 独立插画师 | 独立插画师 / Illustrator | 有差异 |
| 手机 | — | 未见 | — | 未见 |
| 工作电话 | — | 未见 | — | 未见 |
| 工作邮箱 | fangli@example.com | fangli@example.com | fangli@example.com | 同值 |
| 首页 | https://www.example.com/lian | www.example.com/lian | https://www.example.com/lian | 格式 |
| 公司地址 | — | 未见 | — | 未见 |
| 工作传真 | — | 未见 | — | 未见 |

另有部门栏填写了「Fang Li」「Illustrator」。

## TC22

[输入图片](../../../Fixtures/Images/TC22.png) · [原版表单](Original/TC22.jpg) · [界面文字](Original/TC22.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | Jonathan Pike Jr. | Jonathan Pike Jr | Jonathan Pike Jr. | 有差异 |
| 公司 | Pike & Rowe LLP | Pike & Rowe LLP | Pike & Rowe LLP | 同值 |
| 职位 | Partner | Partner | Partner | 同值 |
| 手机 | +12125550188 | 未见 | +12125550188 | 未见 |
| 工作电话 | +12125550199 | +12125550188 　／　 +12125550199 | +12125550199 | 有差异 |
| 工作邮箱 | jonathan.pike@example.com | jonathan.pike@example.com | jonathan.pike@example.com | 同值 |
| 首页 | https://www.example.com/pikerowe | www.example.com/pikerowe | https://www.example.com/pikerowe | 格式 |
| 公司地址 | 250 Park Avenue, 17th Floor, New York, NY 10177 | USA New York New York 250 Park Avenue, 17th Floor  10177 | 250 Park Avenue, 17th Floor, New York, NY 10177 | 有差异 |
| 工作传真 | +12125550200 | +12125550200 | +12125550200 | 同值 |

## TC23

[输入图片](../../../Fixtures/Images/TC23.png) · [原版表单](Original/TC23.jpg) · [界面文字](Original/TC23.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 欧阳澜 | 欧阳澜 | 欧阳澜 | 同值 |
| 公司 | 澜图地理信息科技有限公司 | 澜图地理信息科技有限公司 | 澜图地理信息科技有限公司 | 同值 |
| 职位 | 项目经理 | 项目经理 | 项目经理 | 同值 |
| 手机 | 13500004040 | 13500004040 | 13500004040 | 同值 |
| 工作电话 | 02300004141 | 02300004141 | 02300004141 | 同值 |
| 工作邮箱 | ouyang.lan@example.com | ouyang.lan@example.com | ouyang.lan@example.com | 同值 |
| 首页 | https://www.example.com/lantu | www.example.com/lantu | https://www.example.com/lantu | 格式 |
| 公司地址 | 重庆市渝北区龙兴大道 0000 号 3 栋 8 层 | 中国 重庆市 渝北区龙兴大道 0000 号 3 栋 8 层 | 重庆市渝北区龙兴大道0000号3栋8层 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC24

[输入图片](../../../Fixtures/Images/TC24.png) · [原版表单](Original/TC24.jpg) · [界面文字](Original/TC24.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 白露 Bai Lu | 白露 | 白露 Bai Lu | 有差异 |
| 公司 | 森屿生活 | 森屿生活 | 森屿生活 | 同值 |
| 职位 | 品牌主理人 / Brand Director | 品牌主理人 　／　 Brand Director | 品牌主理人 / Brand Director | 有差异 |
| 手机 | 13600004242 | 13600004242 | 13600004242 | 同值 |
| 工作电话 | 057100004343 | 057100004343 | 057100004343 | 同值 |
| 工作邮箱 | bai.lu@example.com | bai.lu@example.com | bai.lu@example.com | 同值 |
| 首页 | https://www.example.com/senyu | www.example.com/senyu | https://www.example.com/senyu | 格式 |
| 公司地址 | 浙江省杭州市西湖区文三路 0000 号创意大厦 A 座 12 楼 1208 室 | 中国 浙江省 杭州市 西湖区文三路 0000 号 创意大厦 A 座 12 楼 1208 室 | 浙江省杭州市西湖区文三路0000号创意大厦 A座12楼1208室 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC25

[输入图片](../../../Fixtures/Images/TC25.png) · [原版表单](Original/TC25.jpg) · [界面文字](Original/TC25.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | Grace O'Donnell | Grace O ' Donnell | Grace O'Donnell | 格式 |
| 公司 | Brightline Ventures LLC | Brightline Ventures LLC | Brightline Ventures LLC | 同值 |
| 职位 | Principal | 未见 | Principal | 未见 |
| 手机 | +13105550155 | +13105550155 　／　 +13105550166 | +13105550155 | 有差异 |
| 工作电话 | +13105550166 | 未见 | +13105550166 | 未见 |
| 工作邮箱 | grace.odonnell@example.com | grace.odonnell@example.com | grace.odonnell@example.com | 同值 |
| 首页 | https://www.example.com/brightline | www.example.com/brightline | https://www.example.com/brightline | 格式 |
| 公司地址 | 1 Market Street, Suite 3600, San Francisco, CA 94105 | USA California San Francisco Market Street, Suite 3600  94105 | 1 Market Street, Suite 3600, San Francisco, CA 94105 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC26

[输入图片](../../../Fixtures/Images/TC26.png) · [原版表单](Original/TC26.jpg) · [界面文字](Original/TC26.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 郑执 | 郑执 | 郑执 | 同值 |
| 公司 | 无界互动（北京）科技有限公司 | 无界互动(北京)科技有限公司 | 无界互动（北京）科技有限公司 | 有差异 |
| 职位 | 技术负责人 | 技术负责人 | 技术负责人 | 同值 |
| 手机 | 13700004444 | 13700004444 | 13700004444 | 同值 |
| 工作电话 | 01000004545 | 01000004545 | 01000004545 | 同值 |
| 工作邮箱 | — | 未见 | — | 未见 |
| 首页 | https://www.example.com/wujie | www.example.com/wujie | https://www.example.com/wujie | 格式 |
| 公司地址 | 北京市海淀区中关村大街 0000 号 1 号楼 15 层 | 中国 北京市 海淀区中关村大街 0000 号 1 号楼 15 层 | 北京市海淀区中关村大街 0000号1号楼15层 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC27

[输入图片](../../../Fixtures/Images/TC27.png) · [原版表单](Original/TC27.jpg) · [界面文字](Original/TC27.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 许星野 Xu Xingye | 许星野 | 许星野 Xu Xingye | 有差异 |
| 公司 | 潮汐音乐 | 潮汐音乐 　／　 Tidal Music | 潮汐音乐 | 有差异 |
| 职位 | 艺人经纪 / Artist Manager | 艺人经纪 　／　 Artist Manager | 艺人经纪 / Artist Manager | 有差异 |
| 手机 | 13800004646 | 13800004646 | 13800004646 | 同值 |
| 工作电话 | 02100004747 | 02100004747 | 02100004747 | 同值 |
| 工作邮箱 | xingye_xu2024@example.com | xingye_xu2024@example.com | xingye_xu2024@example.com | 同值 |
| 首页 | https://www.example.com/tidal | www.example.com/tidal | https://www.example.com/tidal | 格式 |
| 公司地址 | 上海市徐汇区衡山路 0000 号 4 楼 | 中国 上海市 徐汇区衡山路 0000 号 4 楼 | 上海市徐汇区衡山路0000号4楼 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

## TC28

[输入图片](../../../Fixtures/Images/TC28.png) · [原版表单](Original/TC28.jpg) · [界面文字](Original/TC28.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | Noah Feldman | Noah Feldman | Noah Feldman | 同值 |
| 公司 | Larkin & Co. | Larkin&Co. | Larkin & Co. | 格式 |
| 职位 | Sales Director | Sales Director | Sales Director | 同值 |
| 手机 | +14155550177 | 未见 | +14155550177 | 未见 |
| 工作电话 | +14155550188 | +14155550177 　／　 +14155550188 | +14155550188 | 有差异 |
| 工作邮箱 | noah.feldman@example.com | noah.feldman@example.com | noah.feldman@example.com | 同值 |
| 首页 | https://www.example.com/larkin | www.example.com/larkin | https://www.example.com/larkin | 格式 |
| 公司地址 | — | 未见 | — | 未见 |
| 工作传真 | — | 未见 | — | 未见 |

## TC29

[输入图片](../../../Fixtures/Images/TC29.png) · [原版表单](Original/TC29.jpg) · [界面文字](Original/TC29.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | 傅明远 | 傅明远 | 傅明远 | 同值 |
| 公司 | 天工智造（苏州）有限公司 | 天工智造(苏州)有限公司 | 天工智造（苏州）有限公司 | 有差异 |
| 职位 | 总经理 | 总经理 | 总经理 | 同值 |
| 手机 | 13900004848 | 13900004848 | 13900004848 | 同值 |
| 工作电话 | 051200004949 | 051200004949 | 051200004949 | 同值 |
| 工作邮箱 | fu.mingyuan@example.com | fu.mingyuan@example.com | fu.mingyuan@example.com | 同值 |
| 首页 | https://www.example.com/tiangong | www.example.com/tiangong | https://www.example.com/tiangong | 格式 |
| 公司地址 | 苏州市工业园区星湖街 0000 号 天工大厦 6 层 | 中国 苏州市 工业园区星湖街 0000 号天工大厦 6 层 | 苏州市工业园区星湖街 0000号 天工大厦6层 | 有差异 |
| 工作传真 | 051200005050 | 051200005050 | 051200005050 | 同值 |

## TC30

[输入图片](../../../Fixtures/Images/TC30.png) · [原版表单](Original/TC30.jpg) · [界面文字](Original/TC30.txt)

| 字段 | 项目标注 | 原版可见值 | 复刻版自动值 | 两端比较 |
| --- | --- | --- | --- | --- |
| 姓名 | Ethan Cole | Ethan Cole | Ethan Cole | 同值 |
| 公司 | Cobalt Ridge Inc. | Cobalt Ridge Inc.I Building the future 　／　 Cobalt Ridge nc.Denver, CO | Cobalt Ridge Inc. | 有差异 |
| 职位 | VP Engineering | 未见 | VP Engineering | 未见 |
| 手机 | +13035550121 | +13035550121 　／　 +13035550122 | +13035550121 | 有差异 |
| 工作电话 | +13035550122 | 202411,02 | +13035550122 | 有差异 |
| 工作邮箱 | ethan.cole@example.com | ethan.cole@example.com | ethan.cole@example.com | 同值 |
| 首页 | https://www.example.com/cobaltridge | www.example.com/cobaltridge | https://www.example.com/cobaltridge | 格式 |
| 公司地址 | 4100 E 2nd Avenue, Denver, CO 80220 | USA Colorado Denver 4100 E 2nd Avenue  80220 | 4100 E 2nd Avenue, Denver, CO 80220 | 有差异 |
| 工作传真 | — | 未见 | — | 未见 |

另有部门栏填写了「VP Engineering」。
