# 首批五个教学章节与当前试玩状态（2026-09-30 UTC，持续开发）

正式工程 D:\ss-v076-generation9-platform-qualification-7a2e10c7-001，正式入口 scenes/main.tscn。启动器 Launch Local Playtest.cmd；已验证桌面快捷方式“太空辛迪加·试玩”指向此启动器。主菜单“教学章节”逐章解锁；“开始新局”保留标准自由模式。没有创建替代 demo、发布、push、merge 或改写冻结规则历史。所有本轮代码通过实际 MCP 写入及完整字节读回；验证输出与进度在 E 盘，容量门禁未降低。

## 前三章与教学能力样板

第一章零资源 Starter 建造、第二章普通设施真实买入弃牌→DBG 抽回→支付→完整批次均已通过，两种尺寸及独立进程回读已保存证据。前两章定义指纹未改。

第三章：4 人、12 区 STANDARD/BALANCED；match seed900626425、map seed900626424。开局本地供牌段有镜像猎兵（科技）、流星哨兵（航运）、棱刃重甲（生命）、蓝锋骑士（工业）L1可选。采用现有注册牌池，没有运行中注入资源或手牌。暂定角色“孪星兽栏”只给本地怪兽控制容量2，AI仍1；倒地仍占容量，目标要求两个不同家族、本人控制且HP>0的active来源。同族替换不算第二只。此为可回改教学设计，不宣称历史已批准。

本章显式 chapter_goal_only，正常批次与大轮仍推进，防标准经济终局提前截断战斗学习。标准自由模式容量、经济终局没有改变。已经保存的章节定义绑定指纹，不能仅为更新验收状态改定义字符串。

018-1600：60/60，176.665秒；019-1280：60/60，175.215秒；均0诊断。正式Main真实购买→弃牌→DBG抽回→支付主色2资产→DEPLOY_NEW→原生来源→整批边界→保存→重试fresh Main→实际主菜单New Run→标准隔离。

实际时间链：第1批买镜像猎兵和棱刃重甲，第3/4批maintenance抽回，第4/5批submission出手，分别消费科技2/生命2，整批后两只L1各HP45。部署原生回执各匹配一次，重复effect为0。候选色系与现有Starter经济搭配是实际替代选择，自动策略成功不能证明玩家已觉得有趣。

024独立进程存档回读15/15，0诊断，不重跑对局、不写进度。rev3真实保存SHA前后相同：da2f6101cf46ff984114af94be794959cab80f9412b6bba42aec3ed417223789。已完成第三章可重玩，标准新局入口仍可见。

证据根：E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-animation-20260930。对应目录 natural-third-chapter-018-1600、natural-third-chapter-019-1280、third-saved-only-024。

## 本轮必要可用性修复

详情实际阅读、滚动到底、正常关闭、重开和Esc：028-1280及029-1600各118/118，0诊断，关闭GUI各1/1/1，手牌/资产/队列/进度不变。范围为正式首章当前Starter详情，不代表所有卡牌及所有战斗窗口已完成视觉验收。旧验证滚轮缺release已修，生产关闭链不绕过。

普通牌显示真实CashParticipant报价现金1、余款与弃牌→抽回路径；个人报价sidecar不添加到签名canonical投影，不改变购买价或打出资产费。商品卡面缩为“免费·商品库存”，完整去向留在提示。037-1280实际88/88、16.897秒、0诊断：真实悬停和点击，现金24→23、弃牌一次、轨位留空；现成商品领取现金23不变，canonical seals仍有效。034原截断失败保留。

章节反馈由嵌入模态Window呈现，不隐藏或结算战斗窗口。修复自动换行把窗口撑到3346像素的问题；640×420正文与三动作均在1280屏内。重试/返回延迟换场并防重复请求，避免当前Window事件离树。039-1280实际53/53、23.748秒、0诊断；继续、退出取消和重试各GUI1/1/1，保持存档及兄弟Window。兄弟Window是明确UI排序探针，不替代真实战斗视觉证据；此前033/036/038失败均保留。

## 军队性能未通过；第四章正式链路通过

026真实8人16区seed900626424军队：12.346秒仅5帧，帧间隔1.921–2.821秒；无像素采集，完成一次。consume13次累计11.248秒，Flow同步观察者4.382秒，其中Owner debug2.454秒；Player snapshot21次累计5.250秒；继承UI13次0.998秒、供牌轨0.010秒。包含关系不能相加。旧011 consume均值1000.567→865.244ms；次数14→13，整体17.15%缩短不能归给单个补丁。仍严重卡顿，未达到流畅度验收。

单次Native getter局部复用已接入，逐次投影不合并、不跳过；default checkpoint仍深复制。040原版/候选65项等价、隐私、源顺序、污染拒绝、复制隔离检查通过，0诊断。两己方来源的单次fixture投影25.677→19.065ms，debug7.238→4.072ms，仅局部实验，不是自然军队改善幅度。035非法同族fixture失败保留并改用两个现有不同家族，没有降低容量/来源要求。

第四章现已正式接入并通过：seed20260930，4人12区，零资源Starter，无角色额外加成；工业战斗机/能源潜艇可选。目标真实购买→DBG抽回→支付主色2→对手设施损伤→撤退弃牌。NativeInputOwner任务/损伤sink/资产消费/DBG凭证共同证明，私有ACK只表示受理/派遣/撤退，不能当成命中。

051-1600：70/70，157.848秒；058-1280：70/70，157.408秒；均0诊断。第1批购入能源潜艇、第3批抽回、第4批私下出手，region.000真实三设施损伤增加2+2+1，总计5，原生执行与撤退各一次。目标完成后同一Main/同一match继续真实Starter非空公共批次，完整结算、保存不重复、重试新局零资源、自由模式恢复默认胜利规则和容量1。默认重试检查新局而非再次完整过关，不声称两次完整目标重放。

本轮修正了V06原生MissionLock定义ID与V075注册卡catalog_card_id的连接；保留两边原生签名与家族匹配，不改军队规则。046对应35项通过。旧绑定释放检验043为7项通过；旧041、045、048、049失败均保留。055-1280虽然真实目标已写盘并留下PNG，但没有完整manifest/result，不记总体PASS；058是独立完整补验，不覆盖055。第四章051/058默认自然链路是攻击撤退后再锁公共批次，因此不作为私pending重叠证明。随后Core+Owner军队-only配套修复已实际写入，组件066/067通过；原生军队与公共锁定重叠的自然覆盖单列，不能继承组件PASS。

窗口初始位置避开Header速度/暂停；延迟战斗窗口抢焦点时让可见exclusive结果/确认窗口回到前景，保留所有战斗视图及Tween，不碰规则结算。050生命周期172项通过（演出fixture）；056-1280正式第一章结果/退出/重试加UI兄弟窗口晚到焦点组件为56项、28.076秒、0诊断。058实际军队结果PNG正文与三操作完整可读，仍不把静态图当动画验收。派遣/撤退ACK缺原因字段已按真实sink语义映射中文，unknown accepted仍仅称受理。054真实publisher组件118项、0.426秒、0诊断；058自然ACK现为military_dispatch_ordered、military_withdrawal_completed。

第五章实际接入：4人18区COMPLEX/ARCHIPELAGO，seed900626425/map900626424，零资源/零设施/Starter12抽5/现金24，容量1/no_role_bonus。目标不同区域至少两座当前本人亲手BUILD_NEW设施，至少一座与本人真实购买、抽回、支付科技/其它主色2、DEPLOY_NEW的L1 active HP>0怪兽同色。保留完整批末边界，教学chapter_goal_only避免经济提前结束；标准自由模式不改变。使用原注册完整牌池，未注入卡/资产，也未加地形禁建或额外GDP。

057真实失败150.288秒保留：新观察器错要求DBG complete_batch原生changed_instance_ids包含抽回卡，而既有Core该字段为[]；真实Owner以hand前后差生成本人签名CARD_DRAW。修正连接，不修改/重签原生回执；目标仍验证source native ID/fingerprint/refill/本人受签投影与唯一目标卡。059修正schema语义99项通过；060真实DBG initialize/purchase/play/complete API回归60项、1.674秒、0诊断，presentation为实际DTO差集组件fixture，明确非Main；053完整原生设施/资产/怪兽边界41项、2.011秒通过，同样非自然。

061-1600第五正式自然入口69/69、243.019秒、0诊断：第1批买镜像猎兵tech入弃牌；第4批实际抽回；第5批科技2实际消耗、DEPLOY_NEW在region.002，native来源HP45/capacity1；当前两座本人设施region.000能源市场与region.006科技市场满足跨区/同色组合。在完整第5批边界保存rev5；继续同一world真实Starter公共第6批，之后重试新Main/回读及自由NewRun标准隔离通过。自动策略结束时已有21设施/17区域，不能据此声称群岛难度或怪兽经济机会成本已平衡。062-1280第五正式自然入口同为69/69、243.774秒、0诊断，目标后继续第6批、存档/重试/标准隔离同样通过。两尺寸实际章节目标正文及三操作完整可读；静态PNG不证明流畅度。

24角色与整套卡效尚未扩充；当前能力样板为第三章本地孪星兽栏容量2，倒地占位、不同家族双部署以及第五恢复容量1形成取舍。普通牌购买/抽回、Starter组合、现有私军队攻击采用旧数值，未系统重平衡。普通L1直接新建/同阶修复与同型Starter即时效果重叠，但可作为混合合成普通L2材料；仓库/怪兽/军队没有免费Starter对应。正式GDP桥仍按槽生成代理GDP，rank对耐久有作用但目录生产/消费/效率文案不等于已接线。待真正经济/成长/战斗对照修复，不能以教学奖励掩盖标准经济終局比战斗抽回早的节奏问题。

## 使用边界

军队严重长帧、部分卡面正文截断与窗口遮挡仍未全部解决。用户可依次试玩已实际验证章节，并反馈选择与节奏是否有趣；当前不是商品化或Human Green完成。素材新增为零，复用现有资产与自制中文/代码，没有付费或商业游戏素材复制。

本阶段实际PNG仅为静态运行证据；旧战斗附件为明确VFR采样，不将拼接帧称实时录屏。当前聊天工具列出了Library能力，但本机prepared助手曾报Library prepare_uploads is not available，失败原样保留。按用户后续明确授权使用当前技能支持的本机create文件路线，三个实际PNG成功保存：第三章libfile_e3bd77a546dc8191b8ced154ccd82caf、第四章1280 libfile_619f64c93dcc8191a91ae9fc316fee43、第五章1280 libfile_f33ac8915f348191a43f39f57ccdc3fe；文件身份记录在E。Windows os.setxattr不支持使本地扩展属性助手失败，未改助手或重复创建，Library文件本身已成功。旧两段VFR采样视频仍有效，均非实时帧耗时证据。
## 独立五章进度回读与重复DBG/军队边界窄修复

064独立进程读取正式自然完成的rev5：14项、9.638秒、零诊断/脚本错误，没有重跑目标或改写进度。真实文件chapter-progress-00000005-1790810788871000-191859211.save，SHA前后均AF51590AE25FFD5A7CA1AB019EE1746C573EDC700BC624172703F7F90923AB50。实际桌面快捷方式读取以原lnk复制到E盘ASCII名再用COM解决Unicode读取差异；原lnk未重建/启动，目标、工作目录均为已验证D工程，SHA7350DD32F9A9A315AC6C9A487A60654B5F3D61BD02EBA39CB2F929B98B393F9C。

Owner同一次player_snapshot复用已签canonical DBG DTO，去掉私有军队facts的第二次原生DBG读取。逐次投影保留，跨请求无新缓存；校验viewer、ruleset、native私有schema/facts/hand失败时整快照拒绝，不回退再读或暴露其他玩家。063首次组件测试91断言但20 SCRIPT_ERROR，明确FAILED：测试Bench把asset_cost整数传给要求Dictionary的现行canonical candidate validator。065 test-only经现行builder建立规范DTO，不放宽生产validator；114项、7.038秒、零诊断/脚本错误。六组原生DBG组件对照每次2→1，facts片段一致；真实Owner/CombatOwner genesis完整player_snapshot clean/三种poison/restore和未注册viewer也通过。未用此组件实验宣称完整快照或真实军队帧耗时达标。

私军队预留/公共批末边界实际配套窄修复：AssetCore锁定时保留原private DirectAction hold，不把它误清为重建公共预留。Owner只在现有phase=resolving且public status=resolved等待仍未结清的军事hold；后续真实Kernel tick继续推进任务，native settlement移除hold后原Asset refresh→供牌轨batch boundary→DBG refill→maintenance链走一次。完成后的reentry被现有phase拒绝；无新等待状态/任意tick上限，无提前恢复资产/刷新GDP/重取商品快照/改终局时点。legacy私怪兽技能的hold留在原CombatOwner maintenance安全边界结清，不能在该路径前等待而造成死锁。曾拟等待怪兽的ACFF候选已标obsolete保留，未安装D。

066 AssetCore组件25项、0.473秒、0诊断；067真实Kernel→Owner结束链组件103项、2.708秒、0诊断。覆盖manual/deadline/public锁、私军队与怪兽hold保留、提前refresh拒绝、private commit/release/replay、原公行动一次、pending tick阶段/authority保持与真实Track/DBG结束一次、无軍队首可结束tick。067军事commit/release由fixture真实Core API触发，明确未覆盖native军事物理行程和CombatOwner技能队列，不称自然战斗验收。合法空公共批次的状态由PublicActionBatchCore.lock_batch与AssetCore._finalize_submission_if_ready原逻辑置resolved，等待分支不再重复resolve空queue。真实Flow原有顺序是native withdrawal settlement→Runtime consume→Kernel ACK，因此同tick可观察真实hold消失，没有更改该先后顺序。
068同配置正式Main（8人16区seed900626424、同driver/renderer、NO_FRAME_READBACK）：306.229秒、0诊断/脚本错误，怪兽及军队真实攻击各完成一次；窗口只调用production view方法做固定/切换/收起/关闭重开，正常卡牌tab真实点击与时钟继续。军队episode12.045秒仍仅5帧，原始帧间隔2904/1763/2737/2766/1875ms；比02612.346秒缩2.438%仅单次总体对比，不能归因单一补丁，更不达流畅度标准。consume13=11.146800s、Flow同步observer13=4.346934s（其中runtime debug13=2.416878s）、snapshot21=5.189980s、canonical13=1.572433s，包含关系不相加。真实逐次计时原始文件和compact对照actual-army-026-068-comparison.json保留。仅去DBG第二读的实际改善不足，继续移出正常事件路径的完整诊断快照构造。

真实Native时钟核对纠正067的覆盖边界：Kernel resolving冻结world_tick并保留所有pending domain命令，若一直不关该Worldphase等军队withdraw会死锁。067手工nativeCore settle无法发现此风险，不能叫Native军队通过。实际Owner850927...窄修复先在公共status=resolved且仍有military hold时关闭现有resolving Worldphase，Owner仍resolving，不恢复资产、不进maintenance、不开放下一submission；原生World命令可继续，真实hold移除后原结束链一次。原无军队路径顺序保留，已关闭的Worldphase不再重复close，无新flag/Kernel改动/终局改动。069组件106项、2.660秒、0诊断，证明pending期间world_tick推进、既有phase只关一次、资产/Track/DBG/publicauthority保持，仍明确Native军事实际行程未由组件测试覆盖；新增Main自然重叠驱动正待实际结果。
070显式presentation acceptance observer回归：242项、15.524秒、零诊断/脚本错误。真实8p16 Owner/Combat genesis、原生空锁进入maintenance、合法拒绝及实际_fail之后，正常界面实际消费的17字段与default full debug一致；observer无full遍历、fresh counters、不改authority/native签名/不返回可污染缓存，三个projection事件仍逐次回调。六类缺失/类型错误/多余schema契约走完整debug；settled路由用discriminator fixture证明仍走default full，明确不当作实际终局证明。生产三处窄接入：Owner原生17字段getter，Flow显式20键契约，Screen同次audit scope调用；default debug和严格settled审计全文未改，未知/失效契约不靠默认零假绿。此为已实装组件等价，不把它当自然长帧通过；071 Main私军队与非空公共批次重叠、随后同026/068 no-pixel帧耗时另行记录。

五章双尺寸自然结果机读汇总five-chapter-natural-run-summary.json：第一69/69，39.630/39.824秒；第二40/40，100.455/100.253秒；第三60/60，176.665/175.215秒；第四70/70，157.848/157.408秒；第五69/69，243.019/243.774秒，十次均0诊断/脚本错误。上述原有双尺寸结果保留，不因后续private boundary与diagnostic getter修改伪称已经全量重跑十局；后续affected-path单列自然验证。
071真实Main重叠首次失败103.595秒、2诊断/0脚本错误原样保留：驱动把第4批submission阶段仍存的第3批public.status=resolved当当前尾部，于accepted_military_before_public_gui提前建立anchor，随后正常status=resolution_ready误判越界。实际证据G338/W170、能源2保留、mil hold1、commit0、refresh0，非产品已重复刷新/扣费。仅test补owner_phase=resolving条件（F10935...），不放宽实际hold、public尾部、G/W、Native witness或exact-once要求，072重跑。
072实际Native private/public重叠已完整物理结束，但整体test为FAILED107.438秒/1诊断/0脚本错误：Native执行、撤退、hold消费各一次、G/W继续、原batch maintenance/refresh一次均为true；本地Starter owner-private discard一次，错误是测试在刻意省略源action_id的匿名public signal查源计数得0。Test-only修为读取现有原生public batch.resolution_receipts与本人prebound action_id连接（38AE9...），不添加身份到公开投影，不修改/重签回执。073完整自然Main1280重叠PASS80/80、147.521秒、0诊断/脚本错误：私hold仍在时合法GUI队列Starter并锁非空publicbatch，真实public.tail与hold重叠；Worldclock解除结算freeze后原生INTAKE→ARRIVED→EXECUTED_ONCE→WITHDRAWAL_READY、军队消费/撤退1、Starter source1/discard1、publicbatch只在hold消失后maintenance/refresh1。继续同Main下一非空公共批、存档/重试/自由隔离均通过。071/072所有失败原始结果保留；没有以手工Core settle或脚本断言代替真实军事行程。
### 2026-10-01 00:38 UTC：真实074无像素采集对照
- 同一未改动的正式Main驱动、8人16区seed900626424、Hidden OpenGL3/ANGLE；零像素读取。074 passed 276.481秒，0 diagnostics/0 script errors，真实怪兽/军队演出各完成一次，正常操作恢复。
- 军队10.569秒仍仅5帧（2374/2167/1516/2259/2253ms），对068的12.045秒改善约12.25%，对026的12.346秒改善约14.39%。流畅度仍严重不合格。
- 动画区间完整diagnostic snapshot从13次/2.426055秒降为0次；窄计数投影14次共345微秒。必要player_snapshot仍23次共5.609045秒，projection_observers14次2.078061秒；这些是嵌套计时不可相加。
- 不把状态/去重测试passed当流畅度passed，不以补帧/高倍速解决。已继续同次调用Asset/Batch与Combat/Skill重复权威校验，严格保留原DTO字节、隐私校验、逐事件次序；无跨事件revision缓存。
### 2026-10-01：已接入的生产投影减重与真实组件证据
- AssetCore同次asset+batch读取完整验权一次，仍各自生成并seal原DTO；076 822项PASS、1.084秒、0 diagnostics/script errors，包含真实公共/私军队预留与结清、same-revision poison、valid-reseal异常、返回DTO相互隔离。075早版776项1.091秒保留为较弱先行证据，未冒充最终822项。
- SkillCore同次terminal/public/private读取完整验权一次，局部闭包生成原三份DTO，独立公开getter仍验证；078 1477项PASS/4.587秒/0 diagnostics/script errors，报告落盘前计数1476、console计数1477；真实保留/原子/安全边界/结清/终局，以及最终CombatProjectionAdapter隐私检查。077既有公开/私有投影测试PASS/5.073秒；081原请求复用回归PASS/1.371秒。
- MapOwner只复制adapter实际使用的10个Genesis字段+当前solar；原full getter默认不变，Genesis完整验证与finalMapAdapter隐私/hash仍保留。079 6/12/16/18区1185项PASS/49.892秒。首次64402测试源parser6处类型推断失败已保留，修正为显式Dictionary的1B682测试才PASS。
- 同次Map合法目标复用super snapshot已有Array，缺失/非Array退回原生产getter；080 68项PASS/37.826秒。组件中2次查询降1次，但16区整体快照只改善1.21%，地图receipt+adapt仅改善2.14%；不能称已解决卡顿。
- 七个player_snapshot分段+命中/未命中诊断计时已接入；去掉新增28行后功能源字节等于FC146基线。082相同正式Main无像素采集正在验证，尚不宣称结果。
### 2026-10-01 01:12 UTC：082正式对局与剩余热点
- 同配置/同驱动/同seed/NO_FRAME_READBACK，082 passed272.938秒，0 diagnostics/script errors，真实怪兽与军队各完成一次并恢复操作。
- 军队9.381秒仍5帧（2270/1348/2126/2168/1469ms）；对068改善22.117%，对074改善11.24%，仍严重卡顿、流畅度FAIL。不能把数次aggregate比较宣称单一补丁独立因果。
- 新分段证据：13个未命中 player_snapshot父级平均208.186ms（其中canonical108.543ms，facility62.0395ms）；post-super before combat平均133.956ms；combat authority平均3.033ms、adapter0.344ms；历史copy/privacy平均29.930ms。缓存命中8次只刷新字段，不少投影事件。
- 已据此转向MapAdapter和PublicActionBatchCore重复全量验证：计划仅允许完整新鲜typed内容key相同的前次全验证成功，任何修改/对象类型/返回数据污染/仓库catalog变化均重新验证，不按revision跨事件猜测。待真实自然对局计时后才报告改善。082证据不等同缓存新案验收。
### 2026-10-01 03:05 UTC：性能改进、真实验收边界与空间阻塞

保留同一dirty工程、分支和c74093a HEAD，没有reset/stash/clean、push、PR或发布。五关1600×960与1280×800各已有一场正式Main自然入口完整通过（004/005、010/011、018/019、051/058、061/062）；它们证明技术流程、实际购买/抽回/付费/部署、目标、保存/重读/重试与标准隔离，不证明经济设计和人类乐趣。最新性能补丁后的十场并未重新全部运行，第四关pending私军队与公共批末重叠的073自然80项仍是保留的最后证据，须在空间恢复后做受影响自然回归。

093实际NO_FRAME_READBACK同8人16区seed900626424，passed285.500秒、0诊断/脚本错误；军队12.664秒/6帧，1809/2198/2332/1579/2366/2380ms。严格标为流畅度FAIL；on-demand Screen acceptance使动画期间完整诊断0次，但本轮PublicAction/NativeFacility整状态memo反而退化。只撤回这两处新增memo，恢复F584D128/34FBD397基线，不回退其他已有工作。094实际规模诊断表明初始215668/214388bytes输入是eligible，gate各约22ms且存在命中；不是“288槽必然超预算”。跨事件状态变化下memo净收益未获证明，因此不继续堆缓存。

096独立旧/新原生canonical对照461项6.827秒，0诊断/脚本错误；完整原入口验证后JSON.stringify排序输出与旧String/UTF8/hash/seal完全一致。原生Facility候选D9ECD9A6与WireCB039实际MCP写入读回。097同一正式Main军队receipt f7e8be7c…、0像素读取，passed238.347秒、0诊断/脚本错误；军队7.428秒/5帧，1385/1566/1665/1120/1691ms，比082的9.381秒少20.82%，比093少41.35%，仍严重不合格。runtime_consume13次6.446934秒；必要player_snapshot21次3.902339秒；canonical_facility13次均42.370ms，post-super均102.633ms。计时组嵌套，不能相加。没有补帧、改演出速度或改规则时钟。

Wire原生JSON有1024深度边界，旧Wire未设同限：使用完整闭合检查同时记录深度，浅图<=512走native，深图保留原递归体，并以one-based marker拒绝VM默认0失败。099独立E合同项目深度90项3.225秒、0诊断；100真实8p16 DTO重新461项6.476秒、0诊断；生产选B767FB1A。它不是发布demo或自然对局证明。另一个入口内局部独立快照方案把fingerprint/封印重复闭合检查分别3/4次降至1次，无跨事件缓存；103独立旧/新569项8.275秒、0诊断。64B9D680尚未部署，深合同105被存储门禁阻止，不能报通过。102较早test-only空seal断言错误568/569失败已保留；103修正仅测试前提，不放宽生产拒绝。

Map显示readmodel在完整原seal/privacy/type/budget验证后存独立主字节包和见证包；fresh输入key相同才复用，原生byte比较先于objects=false解码，外部API/兼容读取是新副本，任何根替换/包破坏强制原完整重建。超预算合法输出仍按原cache-bypass接受，不新增拒绝。MapB99AB74C与testB2142B58实际MCP读回；101 2213项33.974秒、0诊断，包含输入/输出毒化、Dict/Array.assign修改副本、独立见证、深复制、隐私/合法目标、预算回退。16区热组件38.3→15.864ms、18区42.1→17.545ms；冷构造仍121.039/136.259ms。尚未有新自然军队帧耗时；不能将热组件收益视为实际流畅。

同次Owner快照已有完整验证的匿名队列却再生成288槽public设施DTO只取queue：E候选350A6D56只在局部scope复用，恢复原native seal字段验证、viewer/phase/batch/revision/cursor/queue bytes资格，未知源fallback原函数；原独立helper不接受外部DTO/Callable。104 fixtures旧新所有输出/authority/费用/顺序等价及outer少1/native少2检查通过，但387项有三项“rival card identity absent”失败（脚本0），原因正在诊断；候选未部署，不能作为PASS。全部support实际MCP写读，原失败保留。

真实经济缺口由授权追溯稿与代码再次核对：V073Owner._completed_gdp_milli仍自有occupied槽色系×日照，不读type/rank、商品真实产销或库存。商品可领取/合成，但正式点击只能查看，安装/消费动作尚未接；仓库容量/吞吐已接，库存/物流未接。目录说明不是功能。首个可回改方案为领取→合法工厂/生产或需求选择→批次安装→生产/消费回执→己方色GDP→锁时冻结/批后一次恢复；区域基础消费细项来源旧v06，不能冒称最新用户批准，不迁旧数值/旧胜负。E-only报告economy-real-chain-gap明确四个接线缺口；卡顿修复后优先真实经济链，再少量角色/严格关卡卡池，不要求一次24角色。

03:00 UTC，105 guard拒绝新Godot启动：C空闲8.38GiB <本次ExpectedWriteGiB0.25所需11GiB；D175.79/E106.52。立即暂停新运行测试/解析/构建/录制，不降低阈值、不绕过；继续E小文件准备，没有删除/移动目录。只读Win32_PageFileUsage allocated6155MiB/current147MiB，空间变化尚未因果定位，不擅改pagefile或用户应用。现在Launch Local Playtest.cmd同样受容量门禁约束，旧可玩成果保留但当前启动受阻，需要先安全恢复足够C空间。没有权限/连接故障；Godot仅原editor3560。

Library试玩指南已在同libfile_a18c7c5af138819188312bd9c7de032d替换为version1（5436bytes、5898D4C9…），三张实际静态PNG已有e3bd77a5/619f64c9/f33ac891；它们不是实时视频或流畅度证据。当前Library直接本机路径路线上传成功；Windows helper因os.setxattr缺失不能落文件扩展属性，完整身份另保存E，不猜URL或重复创建附件。全范围仍仅免费/自制、无公开发布。