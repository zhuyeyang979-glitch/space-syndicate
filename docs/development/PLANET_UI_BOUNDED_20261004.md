# Space Syndicate · 大小地图与战斗窗阶段交付 · 2026-10-04

本轮实装修复自动完成军队窗的空白占位及城市标记共享数据污染，保留五关教学和正式 Main。行星投影拆分与隐藏大图延迟构建已经实现和验证，但候选开关仍默认关闭；军队流畅度仍未通过。本文补充并更新同日较早 COMBAT_EXPERIENCE_20261004.md 的当前状态，不改写旧计时、失败或来源证明。

## 可立即试玩

工程与启动器：D:\ss-v076-generation9-platform-qualification-7a2e10c7-001\Launch Local Playtest.cmd
现有快捷方式：C:\Users\Administrator\OneDrive\Desktop\太空辛迪加·试玩.lnk
正式入口：res://scenes/main.tscn；V076候选运行V075 Composition，规则标签v0.7.5并沿用较新V076修订。分支codex/v076-generation9-platform-qualification-7a2e10c7-001，HEAD c74093a01092a991562cca0d5ee89c12e364e9cf。

双击快捷方式 → 菜单 → 教学章节 → 第一关。选择免费Starter、阅读费用/条件、选择合法目标、提交并等完整结算；完成目标后可重试或返回章节继续解锁。普通牌现金购买后进入弃牌，需DBG抽回再支付使用；商品区独立。自己的牌可右键打开全文并滚动到底。战斗窗可收起、固定、关闭和重新打开。自由模式仍保留。

快捷方式未重建，二进制目标和工作目录已核对。WScript COM读空的差异仍单列，未在用户桌面启动游戏核查。未操作系统鼠标键盘、关闭其他应用或改变用户进度。测试都从隔离E档案以Hidden正式Main运行。

## 实装修复与候选边界

- scripts/ui/v075/v075_combat_player_surface.gd：只有未被用户选中/固定/手动操作的自动战斗窗，在原演出真实完成后收成实际55px客户端摘要，移至供牌轨下；恢复同一原stage，不重播/再结算。被固定或用户展开的窗继续保留原展开状态。两种尺寸实际视觉外框与标题/缩放输入区均未挡供牌轨。此项不代表全部中央排列、详情卡与其他窗口遮挡已解决。
- scripts/ui/map/planet_city_marker.gd：原update_projection在视觉签名变化时把screen_position写入共享公共设施DTO，导致小图几何污染大图。现在只在该分支复制节点视觉数据再configure，正常每帧快路径不多复制，原DTO保持原字节。未更改设施HP、费用、归属、合法目标或规则。
- scripts/ui/planet_map_view.gd / planet_board.gd：候选只延迟已严格识别且隐藏的全图节点/布局构建；每事件授权公共数据、身份、太阳与原setter仍更新。真实打开全图前同步完成最新状态构建，已经活跃的设施回执演出保留原路径。
- scripts/ui/v074/v074_sample_game_screen.gd / v075_sample_game_screen.gd：候选把原行星段拆为payload准备、原setter/flush、战斗地图同步三个FIFO子步；原发布lease、输入锁、取消、跨事件顺序和提交资格保持。8ms是软预算，必要原子段仍可超出，未宣称硬帧上限。
- tools/launch_local_playtest.ps1：原23个开关值不变；新V076_PLANET_BOUNDED_UI_REFRESH在正常和回退启动都显式0，避免继承环境误开。24项与PowerShell解析已核验。未实际启动修改后的脚本生成新launch.json，实际证据为正式Main加同组执行值。三个此前已验证core正常1/同步回退0，StaticReuse和ExpandedLayout仍0。

正常试玩现已使用Surface/City修复；本轮完整UI两尺寸测试显式候选1，因此不冒称正常候选0也已完成同一套全图矩阵。候选性能未达标，不自动推广为默认。

## 最新正式游戏验证

| 实际运行 | 检查 | 入口总耗时 | 脚本错误/诊断 |
|---|---|---|---|
| city-marker-shared-dto-focused-115 | 10/10，真实生产城市scene的DTO不可变组件检查 | 0.748秒 | 0/0 |
| natural-planet-bounded-army-city-alias-final-1280-116 | 155/155 | 70.501秒 | 0/0 |
| natural-planet-bounded-army-city-alias-final-1600-117 | 136/136 | 69.679秒 | 0/0 |

116/117各130绑定文件before/after及跨两次完全一致，source-before.json SHA256 E126CC91DA9F5BD15B09C0793855DA5F4D50DD331C9BD1E885F4AA64C41E67B2；检查数随实际可见节点而不同，合计291/291。真实购买→弃牌→抽回→合法支付→区域军队攻击→损伤5→执行1/撤回1→原演出完成1；固定/关闭/键盘重开、同世界Starter完整公开批、自己的代表牌全文和章节目标阅读通过。费用和伤害由原规则回执结算，动画不写权威状态。

全图首次打开及关闭重开严格比较全部原公共地图字段及可选路线字段，逐个实际可见设施节点检查损伤/名称/合法状态；没有跳过city_markers字段或让测试调用applier刷新来凑一致。比较基准来自暂停时原Flow的只读授权查询，查询前后权威、章节进度、发布状态不变。小图局部focus/战斗overlay不是大图共同状态，已分清。

每尺寸有01–10共10张真实本机PNG；Root实际查看两尺寸08大图、10收起窗，以及1600的07全文底部。它们是静态截图，不能替代实时录屏、人类视觉或FPS验收；军队计时期间像素采集为0。116/117自身4秒军队窗口最大post_draw间隔分别74.670/79.261ms，完成各1次，>100ms各0；这是较小章节配置，不能与8人对照直接算提升。

## 最终源码性能对照

最终118/119使用同74绑定文件，before/after及两次之间哈希完全一致，source-before.json SHA256 49B31D11943F6D722401796C93442F71AD94E29E8577F0138850AC7849C27B97。正式新局8人16区seed900626424、gl_compatibility/opengl3、MapProfile0，24个实际启动执行值只差候选0/1。沿用合法自然操作及第一场真实公共军队后四秒窗口，不读像素/每帧诊断快照，不注入手牌/资源；首场可来自AI，不冒称完整本方策略局。

| 最终运行 | 入口总耗时 | 最大post_draw间隔 | 四秒绘制 | >33.334ms / >100ms | 完成 |
|---|---|---|---|---|---|
| 118 OFF | 113.566秒 | 89.630ms | 418 | 17 / 0 | 1 |
| 119 ON | 115.420秒 | 70.559ms | 427 | 18 / 0 | 1 |

两run脚本错误/诊断0。观察到峰值下降21.28%、绘制增加2.15%，但仍有70ms长帧，>33.334ms没有下降；性能/默认推广FAIL，候选继续0。单次同源配置不等于AI轨迹、规则指纹和OS负载完全相同，也不代表整段长期稳定改善。不把不同版本/配置的原12秒5帧算作本次提升比例。

实际子步完成帧12504/12505/12506分别19.532/18.110/5.348ms；原37.642ms是前两个子步跨帧累计CPU，不能说同一帧37.642ms。隐藏大图期间延迟177次、构建0次、保留最新dirty公共数据。MapProfile0的地图计时0表示关闭该计时器，不能说地图CPU为0。完整原证据和新汇总planet-bounded-final-city-off-on-118-119-summary.json保留。

106/107先前同74文件对照保留：OFF最大87.225ms/426draw，ON72.865ms/387draw；峰值下降16.46%但绘制次数下降9.15%，当时已判性能/推广FAIL。旧Screen planet37.130ms是跨三个子步累计CPU，不是同一帧耗时。旧106/107之后启动器显式补0、City实修，故未把旧74哈希声称当前完整源码。最终pair单独绑定当前源。

## 五关覆盖与未完项

此前2026-10-03有限矩阵仍保留，详见CHAPTER_REPLAY_1_TO_5_20261003.md和E盘chapter-replay-01-to-05-final-summary-v2-567-572.json：

| 关卡 | 1600×960 | 1280×800 | 实际核心 |
|---|---|---|---|
| 1 | 567，107/107 | 568，107/107 | 零资产Starter正常建造 |
| 2 | 571，186/186 | 572，186/186 | 商品产销、DBG付费仓库 |
| 3 | 557，90/90 | 558，90/90 | 两个不同家族怪兽 |
| 4 | 563，104/104 | 564，104/104 | 付费私军队破坏/撤回 |
| 5 | 565，96/96 | 566，96/96 | 跨区设施与同色付费怪兽 |

10次运行共1166/1166，含每次真实目标→正常重试→第二次完整目标→E保存/恢复→标准新局恢复，共20个教学目标。它们不是20个标准胜负局，也不是本轮改动后的最新五关全矩阵。本轮更新的是第4关代表性军队/恢复/全图/阅读两尺寸，没有追加第6关/更多角色或系统性重平衡。C2–5的chapter_goal_only是明确教学设定，避免经济终局早于战斗抽回，标准胜负不变。

仍未完：军队流畅度；其他多战斗/详情/公开排列的遮挡、缩放及全部阅读；匿名异常DTO自然预览回归；标准整局不同策略的关键牌获取→抽回→支付→胜负时间链；付费普通L1相对Starter的长期升级/位置/色系/循环/胜利贡献；人类乐趣与卡牌平衡；全部素材/历史来源链、可分发候选构建。原怪兽/军队动态证据保留，本轮没有新视频或把静态帧称实时录屏。未购入/引入外部素材，免费/自制约束不变。

## 当前热点与剩余最小路径

正常事件的V075 _update_acceptance_state只是mark dirty。完整audit只由显式debug_snapshot→ensure→observer刷新，不能据函数存在宣称每事件诊断面板同步阻塞。Track handoff另需两个fresh scalar完成witness及原fallback，不能删除或改为旧值；上游DTO构造本轮无独立耗时，未归因给峰帧。

最终OFF峰帧12813=89.630ms，screen.planet41.155ms，其中payload19.400ms、apply6.943ms、fanout8.332ms和flush5.351ms是嵌套段。最终ON峰帧12512=70.559ms，tick_callback36.095ms（含withdrawal35.413ms）与kernel_excluding_tick_callback28.581ms独立；pending_witness4.666ms嵌套在withdrawal内。另12657帧57.296ms含withdrawal51.864ms/witness4.996ms。峰帧的必要同步准备仍很大，不能归因成可删的调试面板。private_plan_latest_unbound是end-only未绑定数据，未拿它解释任一峰帧。旧107的player_snapshot31.037ms另属实际结清投影线索，保留原证据，未作为最终同一帧分段。

剩余最小结构方案是对现有InputOwner/RuntimeOwner/WorkerJob加窄同步计时，分清资格/typed验证与冻结数据封包/Thread.start；保持第一帧权威冻结和witness，随后在同一原私行动cursor/lease中把只读冻结包准备/启动延续到下一帧。必须重新资格验证、保持取消/start失败/重入/teardown fail-closed，不能假定lease冻结所有外部可变对象。此路径本轮未实现，无收益宣称；先前约14/12ms仅未绑定线索。不会减费用、删隐私/一致性验证或重排规则来换帧数。

## 证据与来源

E证据根：E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-experience-20261004。
每个运行保留原manifest、source-before/after、日志、guard、实际PNG和有界完整输入/回执侧车。108/110/111/112/114失败不改写：110/111旧窗口外框算法误加contentMargin，R2按实际Godot绘制及输入区修正；112旧大图vs小图局部状态比较不适用，R3用原授权共同源；114再检出真实City共享数据污染并实修。没有删除原失败字段或放宽共同地图字段。

当前限定阶段的生产7文件（Surface、City、Map、Board、V074、V075、launcher）及测试/源码向量详见current-planet-bounded-final-120-inventory-v2.json。包含最后两尺寸130源码以及最终性能74源码的实际当前核对；现有工作树其他改动不归为本轮独自编写。

本轮D代码/测试/启动器/本报告/日志变更均actual MCP write_file加完整字节read_file；E保存原write/read响应和每个候选before/diff。保留其他已有脏改动，无reset/stash/clean/commit/push/PR/merge/deploy/公开发布。当前限定阶段无新增上传、Figma、付费服务或新素材。
