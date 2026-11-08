# 第3–5章自然通关与重试闭环（2026-10-03 UTC）

本轮只关闭既有教学连续游玩缺口；没有新增关卡、玩法、数值、美术或性能优化。产品/规则/启动器沿用已冻结版本，可读性553/554各109项通过成果保留。

## 六次正式入口实际运行

| 章节 | 1600×960 | 1280×800 | 两次目标与战后行动 |
|---|---|---|---|
| 第3章 孪星兽栏 | 557，90/90，runner185.734s | 558，90/90，185.257s | 各7+7批，均完整部署两个不同怪兽家族 |
| 第4章 初次军队进攻 | 563，104/104，138.160s | 564，104/104，138.389s | 各5+5成长批，另Continue公共批1；两次私军队结清 |
| 第5章 群岛经济与兽栏 | 565，96/96，209.756s | 566，96/96，210.217s | 各6+6批，另Continue公共批1；两次综合目标 |

合计580/580。所有运行均为res://scenes/main.tscn真实界面，Hidden独立Godot4.7窗口、native OpenGL3、正常Input.parse_input_event按钮/拖牌/目标/确认，不是headless规则fixture。六次wrapper ScriptError与diagnostic均为0，无超时。每次完整路径：首次自然目标→即时保存→真实重试/fresh Main→第二次完整自然目标→回读章节完成/不重复增长→正常菜单与自由NewRun恢复。第4/5章还在首次目标后继续同一世界的一批普通公共行动。自动化证明规则和可操作链，不证明玩家觉得好玩。

每次共享wall600秒、phase90秒保持；每次目标保留原12个非空批次上限。两目标总预算为第3章24、其他25（含既有Continue1批）。旧QA误把单目标12上限用到两个目标的合计，导致555第3章第二次被提前截断；这是测试预算作用域修复，未提高目标阈值/修改游戏规则或增加总时限。

## 真实卡牌与结算路径

第3章：第1批正常购入棱刃重甲、镜渊猎手→弃牌→第5/6批实际DBG抽回→第6/7批手牌部署，各付2主色资产→第7完整公共批两个家族同时活跃。两局角色容量2，退出章后标准容量1。source/play/draw/native联接限于各自实际实例和事件切片，未借第一次事件通过第二次。

第4章：能量I潜舰正常购入弃牌→第5批抽回→第6批真实私DirectAction攻区→能量2实际消耗→4座敌设施伤害2+1+1+1→execution/withdrawal各一次、同卡撤回弃牌。教学目标在既有private_direct_action_withdrawn边界完成；不是修改整局公共批次终局规则。Continue普通Starter→正常公共结算通过，无重复战斗作用。563/564两次native完整文档与所有pointer保留；cash价格在compact购买证据known=false，未臆造现金扣额。

第5章：正常购买镜渊猎手→第5批抽回→第6批付费部署，两个不同区域本人建造的设施仍在且含同色设施，怪兽活跃→完整公共批目标达标。实际总建造多于最低目标，不以运行中资源/手牌注入完成。

第5章565战后：选中真实零费Starter生命工厂、region.001合法空槽；点击目标后publication_pending=true，已有held_target准确保留目标，Confirm暂禁用并显示“已记录目标，正在同步已结算行动”。等待1726ms后publication=false、held清空、target lease有效、按钮启用，再通过正常Confirm接受唯一queue1。此前561只记录确认前取消，不能倒推其确切原因；565实证支持等待现成FIFO目标同步的窄修。重选仍为明确取消后新UI选择，最多原每卡两次，未强设target/pending或绕过确认。该取消重选分支本次未运行，不冒充覆盖。
费用诊断记录现成lineage_fingerprint、revision与本方六色资产；565资产34→34，revision0→3，lineage相同只证明同一谱系，不是完整权威状态不变。原字段空值比较已修，怪兽原生state_fingerprint保持。

## 冻结与证据绑定

HEAD c74093a01092a991562cca0d5ee89c12e364e9cf；branch codex/v076-generation9-platform-qualification-7a2e10c7-001；保留全部未提交工作，无commit/push/merge/release。
每次source-before/after各96项完全一致。跨六次共有93个非本轮章节QA文件完全一致，集合SHA：
CC40171E75817FF78B42F43E02549716E714C4E21725A740118FEB81672EA42E
它是选定文件集合，不是全工程历史来源或发布认证。第四/第五QA窄修导致其他三个测试文件的跨轮哈希不同，因此不宣称96文件跨六轮全同版。
实际默认19开关统一，五项async1、所有新未验收性能候选0；launcher SHA：
6D7B851AE5523F8AEC96828F08102DC4DC851D02037D0B921D10EB052FA05479
没有SynchronousFallback。Fifth additionally records actual_process_environment_flags and actual_user_arguments.

当前三个QA驱动：
- Third A662FC01E21BA1B3F8609D660A98FE71B4BE638AB99D6434B542DD3FFFE7164F
- Fourth 4ACA2CAC4DFD603DABB9926ED2EB324BBC658478785DB700B62D7A7FF1D01D12
- Fifth 74773C4FE1F76465A885BF3CB1E4228D3A9442FE96D7BDE9CCBD74E0B73F0B71

前置解锁只复制实际自然通关的不可变.save，并核物理SHA；没有生成假进度或注入世界状态。测试仅用独立E profile，不改正式试玩档案。第3章用历史已真实完成1/2的v2存档；第4用557真实v3；第5用563真实v4。第一次完成revision+1，重播保存原完成result/revision，不重复增长；每次不同Main/Coordinator/Runtime实例和各自事件slice明示，不要求同种子重局的文本match/card/intent字符串全局不同。

证据根：
E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-animation-20260930
六个chapter-replay-*目录各保留manifest、source-before/after、root-execution、独立E档案路径及wrapper原始日志。summary用chapter-replay-557-566-final-summary-v2.json（60827B、SHA08895CB71997C911F842D41E5961CCB2F4E19A2725FFAB819D58DB86AFAFB723）；原v1汇总因PowerShell字典Measure-Object得到null总计保留，v2逐行独立相加580，并用SHA引用原始报告。

每个原生主报告和辅助文件≤192KiB，full native completions2与所有pointer留主报告，完整辅助数组可按引用/offset/count读取。源值canonical与实际存储JSON.parse数字域canonical分别记录；Godot把JSON整数解析为float，不能混用两个域。独立审阅已核第三/第四stored/source口径和第五stored doc/rows口径、文件SHA/全行数。报告大小错误与原失败保留：555组合批次预算、556245368B报告超界、561Continue确认前失败；559/560功能链虽通过，旧canonical域口径澄清后以563/564重验结果为当前报告。

## 试玩与未通过

启动：D:\ss-v076-generation9-platform-qualification-7a2e10c7-001\Launch Local Playtest.cmd。
桌面现有“太空辛迪加·试玩”快捷方式保持。菜单进入教学，首次玩家按1→2→3→4→5完成并解锁；已完成的章节行可重新挑战。买入普通/怪兽/军队牌先入弃牌，维护抽回后才能使用；阅读本方资产、选合法目标、等确认可用再确认，普通行动锁定并完成整批。结果可“继续练习”、返回章节、重新挑战；不要求给自己的试玩档案复制测试存档。

五章覆盖层级：第1历史004/005各69项、第2历史010/011各40项，两尺寸已有首次通关；没有本轮统一最新源码的第1/2双目标重播矩阵。第3–5本轮六次双目标已闭合。553/554代表性阅读109×2成果保留，未全卡人工读完。

军队流畅度仍FAIL。第4章私任务等待区间不采像素，564两次最大实际帧159.949/157.484ms、各有2帧>100ms；不同章节/分辨率不能与旧8p基准作改善百分比。没有新增性能对照、补帧或视频。本轮目标完成PNG只采首次，另有正式入口/重开章节选择的真实Hidden viewport静态图，已看两尺寸结果正文/重试返回继续按钮可读且未越界，不是第二次动态证据、FPS或全窗口视觉验收。
其他未完：完整隐藏战斗/焦点/固定最小化关闭重开链；军队撤回后“等待公开结果”文案欠账；全牌全文人工阅读；人类策略/乐趣反馈；完整工程历史来源/发布验收。本轮不上传、不重试取消的Figma，不称商品化完成。


最终独立复核：566同类target publication等待1690ms（565为1726ms），两次均同原目标正常确认queue1、未实际走取消路径；565/566四个辅助件各5/4/2/39行的物理SHA与stored JSON doc/rows canonical独立重算通过。每尺寸六个已有E保存文件实际get_var/restore全部成功，v4→v5、重播保持v5。两尺寸首次完成与回读章节选择静态图已逐张查看，结果全文与三个操作可读/不越界；不宣称第二次目标有动态画面。
