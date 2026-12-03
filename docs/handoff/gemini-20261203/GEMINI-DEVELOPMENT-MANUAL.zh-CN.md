# 《太空辛迪加》Gemini 开发手册

**从标准局的市场订单反馈开始。** 用户在第二轮下单后，第三轮手牌已经能操作，底栏却仍显示上一轮“排队中”。修复必须既能撤掉过期提示，又能保留新订单，并正确处理对手抢先建成。解决这项后，下一目标是在一局普通四人游戏里卖出从 Region 08 工厂运往 Region 11 市场的第一批货。

本手册适用于 2026 年 12 月 3 日的开发候选，说明以中文编写，玩家体验先验英文，再以简中复验。本文在公开旧版的文档分支上。接收方可先阅读和设计测试，实际写代码需要下文的匹配工程。[已核对的现状与开发要求](https://github.com/zhuyeyang979-glitch/space-syndicate/blob/d0e7bebf0bcd022501044f412c0cc5f144b51525/docs/handoff/gemini-20261203/STATUS-AND-REQUIREMENTS.zh-CN.md)

## 可直接交给 Gemini 的启动指令

> 继续开发 Space Syndicate。先报告你实际拿到的源码版本、跟踪树或经核验的文件清单、工作树差异和标准启动入口。只在项目方分配的独立副本中工作。阅读 AGENTS、当前 Registry、运行场景和本手册。先复现八席市场旧排队，确认非发布登记精确覆盖两个文件，再做最小修复和英／简中正反例。之后做四席 08→11 第一笔真实贸易。每次交付写明玩家操作、实际结果、证据种类和下一项未过条件。遇到缺源码、缺合法报价、任务未选或胜利规则冲突，写出具体缺口。保留已通过项和失败样本。

## 1. 取得与核准工程

| 用途 | 版本 |
|---|---|
| 此文档的公开基线 | main `bd0af5c99c5267cdbe7d66c01034f80db4d704fd`，V0.7.4 的 8 月合并。 |
| 可用于减小私有交付的公开恢复点 | `88056af09a8a22311a8c769ca73d9813647e9c0b`，2026-11-05 源码检查点，HOLD。 |
| 匹配 12 月候选 | HEAD `b5c3d1efcc7daea4164682c96f4a2009a67c1973`，Git tree `7678ca084883aff7351668699230c7df8a2b0120`。以完整 SHA 在公开仓库查询无此提交。 |
| 当前工作副本差异 | 跟踪文件无改动。另有 `tests/v076_natural_purchase_retained_hand_cancel_test.gd` 和其 `.gd.uid`，属于未跟踪的购买、保留手牌和取消测试。它们独立于下文两个 P0 文件。 |

**供项目方决定的两种私有交付方式。** 一是授权接收方访问匹配候选的隔离副本，原开发工作树和玩家档案继续由原项目持有。二是从公开恢复点建立独立副本，项目方在私有渠道逐项审查并提供该恢复点至候选的净差异。净差异含 218 份跟踪文件，55 新增、163 修改、零删除。按目录是 scripts 71、scenes 16、tests 116、tools 8、localization 2、docs 2、data 1，另有 `project.godot` 与 `Launch Current Economic Save.cmd` 各 1。此为从该检查点**精确还原整棵跟踪树**所需的文件集，不代表每个文件都属于首个修复。已核对 assets、art_sources、addons、resources、shaders、themes 的净差异为零。[公开恢复点](https://github.com/zhuyeyang979-glitch/space-syndicate/commit/88056af09a8a22311a8c769ca73d9813647e9c0b)

项目方可在持有两个对象的原副本中只读列清单；接收方在自己的副本逐项核验目标 Git blob、文件模式与相对路径，重建后比较 Git tree。树相同证明跟踪内容相同；只交净差异不会带来原提交历史。两个未跟踪文件仅在需要该项回归且另获批准时，作为单独补件核验。出现需要脱敏或无法提供的文件，就记录差异，把该副本标为不完全匹配。

```powershell
$base = '88056af09a8a22311a8c769ca73d9813647e9c0b'
$candidate = 'b5c3d1efcc7daea4164682c96f4a2009a67c1973'
git diff --no-renames --name-status $base $candidate
git rev-parse "$candidate^{tree}"
git --no-optional-locks status --short --branch --untracked-files=all
```

交付物按白名单取目标版本文件，保留 Godot 的 `.gd.uid`、场景和动态资源引用、autoload、翻译、渲染和启动工具依赖。账号凭据、机器配置、原始日志和录像、个人存档、缓存、备份、私有 Git 历史及未审查资产留在原环境。新环境配置自己的引擎和 MCP 连接。资产审查入口为 `THIRD_PARTY_NOTICES.md` 与 `docs/third_party/selected_commercial_asset_manifest.json`。

## 2. 按实际入口启动

- 匹配环境为 Windows、PowerShell 7.4+、Godot 4.7 Win64 GUI。标准复现用正常窗口，1280×800，Compatibility/OpenGL3。另测 1600×960。项目配置中列有 Forward+；性能须在相应渲染器另行测量。
- 从工程根目录运行下列命令，为本次验证生成隔离 profile。先完成英文新游戏；验证语言持久化时，从游戏设置切为简中，正常退出，使用同一个隔离 profile 再启动。独立回归用新的 profile。取证前记录真正的游戏子窗口。

```powershell
$layout = pwsh -NoProfile -File tools/invoke_local_development.ps1 -Action Check | ConvertFrom-Json
$runKey = [guid]::NewGuid().ToString('N').Substring(0,8)
$profileRoot = Join-Path $layout.Profile ('validation/' + $runKey)
pwsh -NoProfile -File tools/launch_unified_playtest.ps1 -Route standard -WindowMode Normal -WindowSize 1280x800 -ValidationProfilesRoot $profileRoot -WaitForExit
```

菜单进入 **New Game**。普通标准直达另有 `Launch Original Standard Playtest.cmd`；`Launch Local Playtest.cmd` 打开选择器，应选 Standard。经济存档、仓库练习、战斗展示和旧章节回放各有用途，须在结论中标明入口。工程以 `project.godot` 指向 `scenes/main.tscn`，组合 V075RuntimeComposition、V075SampleGameScreen 与 V076ChapterCoordinator，运行规则标识 v0.7.5。

### 先读哪些文件

| 要回答的问题 | 匹配工程中的入口 |
|---|---|
| 谁能修改什么，哪些验收仍挂起？ | `AGENTS.md` 首部的当前候选修订；`docs/product/SPACE_SYNDICATE_PRODUCT_CONTINUITY_REGISTRY.json`、`docs/product/SPACE_SYNDICATE_CURRENT_DEVELOPMENT_STATUS.md`；受保护入口 `tools/invoke_local_development.ps1`。 |
| 普通局、轨道与战斗规则从哪里来？ | `docs/rules/v074_game_constitution.md` 的星球、设施与共享轨；`docs/rules/v075_game_constitution.json` 及同名 Markdown 的战斗修订；最新用户裁决优先。README 与历史 v0.6 段落均须按版本阅读。 |
| UI、时钟与动作归属 | `scripts/ui/v075/v075_sample_game_screen.gd`、`scripts/v075_runtime/v075_application_flow.gd`；定向测试 `tests/v076_player_action_feedback_ui_test.gd`、`tests/v076_flow_retained_frame_budget_test.gd`。 |
| 商品、收据、两种地图 | `scripts/v076/economy/v076_commodity_native_source_adapter.gd` 的标准安装条款，`scripts/runtime/commodity_flow_world_bridge.gd`、`commodity_flow_runtime_controller.gd`、`route_network_runtime_controller.gd` 的经济与运输职责；后两份也在 scripts/runtime。公开投影 `scripts/viewmodels/optional_route_public_snapshot.gd`，显示 `scripts/ui/planet_board.gd`、`scripts/ui/planet_map_view.gd`、`scripts/ui/map/planet_route_marker.gd`。先追踪标准 Main 实际接到哪个模块。 |
| 章节、终局与美术 | `scripts/v076/chapter/v076_chapter_catalog.gd`、`scripts/v073_runtime/v073_sample_runtime_owner.gd` 的 `_build_final_settlement`、`docs/victory_control_runtime_contract.md`、`data/art/alpha04_commodity_art_manifest.json`。 |

### 工程约束

按项目约定用独立工作区和角色编辑器，核对 MCP 报出的项目身份。游戏代码、测试、工具、CI 和行为配置须经实际 Godot MCP 写入、完整逐字节读回，保留成功与失败记录；单独读文件不能补历史写入来源。流程使用受保护的存储入口与独立证据目录。调试运行实际场景或可编辑 Bench，检查输出、截图并正常结束。复用已有的规则模块、收据和数据契约，UI 只提交意图、显示授权投影；新增职责应有可编辑场景，避免继续把规则塞进大型屏幕脚本。保护确定性随机源、回放/存档兼容、匿名行动、私有手牌、仓库库存与 AI 决策。

```powershell
pwsh -NoProfile -File tools/invoke_local_development.ps1 -Action Python -Gate Resume
pwsh -NoProfile -File tools/invoke_local_development.ps1 -Action Test -TestScript res://tests/v076_player_action_feedback_ui_test.gd
```

第一条查询当前可执行范围。第二条用于相应非发布范围确认后的定向测试。正式链目前 HOLD，非发布工程授权已存在，当前还缺为这项任务登记的工作区、分支、基线、文件及验收范围。项目方须在当前工程的非发布继任记录中绑定；沿用原 Required、资产、全码来源及正式验收记录。保留未跟踪测试和玩家存档，避免清理、reset、stash、merge 或切换现有工作树。

## 3. 第一项修改：市场底栏

**限定这两个已跟踪文件**，登记时在目标工作区复核 SHA-256。

| 文件 | 核对字节的 SHA-256 |
|---|---|
| `scripts/ui/v075/v075_sample_game_screen.gd` | `ab9fcdfa89f50cae900dcb6d5d1b066e15765b9304c7c343be9cd2eb3cb08334` |
| `tests/v076_player_action_feedback_ui_test.gd` | `874f70fdc78eadcf94d2c14733c153b052057308f2b4b5877115d4d05f5901ae` |

从 `_remember_opening_play()` 和 `_opening_submission_open()` 开始。前者只收标准局第一轮的本地绑定，后者只认第二轮且依赖锁定按钮状态。现有 `_test_opening_resolution_feedback()` 以 R1→R2 为主。扩展到“本地被接纳的订单 → 对应结算 → 下一次可行动窗口”，保留新文案的优先权。依据同进程、同一局、同一轮、当前查看者、私有弃牌与精确匿名收据关联结果；地点、设施类别、相同 seed 或另一局中的同名 ID 均不足以确认归属。

| 必测案例 | 操作与验收 |
|---|---|
| 旧排队 | 普通八席，seed 900626424，R1 工厂、R2 海运市场，均通过正常输入提交，自然到 R3，无新订单。拍下第一张手牌能操作时的订单、底栏和市场槽。上轮 queued 消失；已证实的属于本人时才显示具体结果。 |
| 新排队 | R3 再合法下单。新 queued 保持到该单权威结算；刷新视图、打开详情、关闭详情均不得提前清除或回显旧单。 |
| 同槽争位 | 一笔匿名市场建成，本地同槽订单落空，另一个地区可有本地成功。按每张本地卡及精确收据区分，显示正确失败/成功；来源不全则保持中性。检查退款与卡去向遵守既有规则，不在 UI 重算。 |
| 重开与多单 | 多笔本地订单、跨轮同槽、同收据重复读取、切页、撤销选牌、重开或语言切换。上一局不串到下一局，更新一次，调用顺序不会遮掉新的合法反馈。 |

19:13 的对账只确认了简中 R1 Region 09 本地工厂；18:58–19:06 两局 R2 市场的私有弃牌均未配齐。20:14 的不同四席旧回放有五个本地绑定，能证明同槽争位反例。复测要在自己的新对局留下对应的正例和反例。

## 4. 第二项修改：普通四人首笔跨区贸易

1. **搭局。** 一人加三名 AI，seed 900626427。Region 08（`region.007`，陆地）建工厂，Region 11（`region.010`，相邻海洋）建市场。经合法购买和安装，在两处各放一张 `commodity.dream_fragrance.rank_1`。用轮次、tick、设施/商品实例区分“拿到卡”“装好卡”和“产生经济工作量”。
2. **找到断点。** 普通局已见工厂生产、该市场同款需求及直达路线。同批三个时点供需为 9/17、8/17、8/17 毫单位。记录本局商品报价的提供模块、商品 ID、价格修订、数量单位、计价单位和卖方。候选路线、买卡价格、六色资产点都不能据以推导这笔销售的单价。
3. **逐笔走账。** 从权威已提交供需开始，观察分配数量、扣出工厂库存、在途、到货、售量；并排记录前后库存、待满足需求、卖方现金与可归属的商品 GDP。每个变化都要回到本局同一批货或其明细收据。到货不足时保留余量；缺价、断路、缺货时输出具体原因。
4. **两张地图，一笔交易。** 将允许公开的货流 ID、商品、起点、终点、方向、数量及必要时序投影到局内图及完整地图。两者关联同一笔已提交收据，正确显示 08→11；切换视图/语言/筛选或重放事件不会再次成交或绘出重复货流。装运、到货、销售可有各自事件，现金只由成交结算一次。检查反向端点、同区成交、遮挡/背面、错误商品过滤、重复输入、缺报价及意外私有字段。
5. **逆序建造。** 市场先建、持续缺货时记录积压需求和零成交；补工厂并接通运输后观察消化积压、销量暂升，再回到基础节奏。隔离回归参考 `tests/market_before_factory_integration_v06_test.gd`、`tests/commodity_flow_postcommit_exact_once_test.gd`，随后在标准局重做。

历史组件中先运 8、再运 992 毫单位，首段零现金，合计一整单位形成一张 14,900 分的成交收据。第二章有同区成交，渲染场景有合法收据的可见路线；它们分别可用于单位/去重、教学经济和地图回归。标准四人局必须独立跑出自己的第一笔。若现版无合适的商品报价或经济模块所有者，先提出具体接线范围和货币单位待确认，不制造假报价、测试库存、现金变更或装饰航线。

## 5. 玩家体验与待裁决规则

**桌面与节奏。** 实时 PVE 桌游，一名玩家对 2–7 名 AI。中央星球、公开竖轨、底部手牌；规则支持 6–30 个地区，工厂、市场、仓库按地区与行业分槽。玩家看到共享轨上属于自己的十个公开位置，买走指定实例后空格留在原位，其余牌不前移，也不消耗下一张供给。自然轮转才带动牌和空格一起移动，队首进牌。倒计时从手牌可用开始检验，固定 1×；维护、结算动画与界面重建不能偷走玩家的决策时间。不要在玩家界面添加倍速按钮。

**商品识别。** 用商品轮廓辨种类，用 I–IV 辨等级，用行业符号和颜色辅助。十二族的基础图已在清单内；标准安装代码还只接收 I–III。逐项对照公开轨、持有手牌、图鉴、地图上的同品图形和本地化名称。地图已有文字标记/色框和单品过滤入口，下一步把可辨识的同款图标带入地图。在滚轮缩放到底的完整地图及局部图中，切换“全部／指定商品／关闭”，再返回原目标。建议新局默认关闭；先实测实际默认值。用同一商品的各级逐格核对，补上 IV 级合法获得、安装、生产、交易和存读档用例，再确认四级玩法。

| 行业 | 两种商品 |
|---|---|
| 生命 / Life | 深海菌毯、光合凝胶 |
| 能源 / Energy | 环晶电池、太阳鳞片 |
| 工业 / Industry | 重力陶瓷、钛壳贝 |
| 科技 / Technology | 活体芯片、轨迹墨水 |
| 商业 / Commerce | 梦境香氛、风暴珍珠 |
| 海运 / Shipping | 蓝潮藻、星鲸罐头 |

**怪物和章节。** 地面怪物沿球面真实路径移动；按每段经过地区和距离观察敌方设施受损。飞行与传送不造成沿途践踏，到站攻击另有收据。战斗动画应让玩家看懂起手、命中、受损及结果；可跳过、同场只结算一次、并发窗口各归其战斗，背面、窄屏和开地图时仍能读清。按起始设施、付费设施、双怪兽家族、军事突袭、经济与怪兽边境顺序检验五章。共用牌桌、反馈、键鼠输入、返回与选区习惯；教学目标和普通局判胜分别验证。本地化玩家能读懂的动作和结果优先，内部 ID、AI 意图和匿名来源留在内部。

**地区控制胜利。** 普通样例在公共设施行动达到 `max(6, 2 × 席数)` 且过结算边界后，可按设施数、资产、公开顺序产生单一胜者。用户要求以控制地区判胜。历史规则按最近 30 秒真实商品成交 GDP 算地区贡献，唯一第一并占 ≥30% 控制该区；同分或零 GDP 无人控制。存活地区数 A（含零 GDP 的存活地区），K = ceil(0.4 × A)。本人控制至少 K 区且前 K 受控区 GDP ≥ K×36 GDP/分，持续 10 秒后进入 120 秒公开审计；历史终局比较前 K GDP、控区数、精确现金，完全同分共胜。例：6 个存活区取 K=3，门槛 108 GDP/分。**需项目方定案**：以控区数判胜的方向已明确。请分别确认控区数的最终顺位，GDP 是仅用来确定地区归属、也作入围门槛，还是在地区数相同后破同分；同时确认审计时长与完全同分处理。验证时在同一局明确合格名单，让设施领先者、控区领先者与 GDP 领先者产生可区分结果；检查完整平局、一次性结算、存读档后结果稳定及隐私。

## 6. 自动化 Harness 与人工验收

| 层次 | 固定做法和交付证据 |
|---|---|
| 快速定位与组件回归 | 记录基线、真实运行模块、测试脚本和输入。用现有轨道、经济、战斗与反馈定向测试。拦截旧版本确实会失败的案例，再用相同输入复验修复。保留失败种子与首个差异。 |
| 普通 Windows 场景 | 标准 Main、New Game、新隔离档、Normal 窗口、合法系统键鼠。记录语言、席数、种子、分辨率、渲染器、进程/局的本地代号；另记输入是系统指针还是 Godot 内部自动输入。只读观测可对账，设置状态、注入卡牌或快进属于独立夹具。 |
| 时间与画面 | 用单调墙钟记手牌首次可点、倒计时、真实输入、锁定和自然结算的时刻；每轮留操作前、受理、结算、下一轮首个可操作画面。未主动锁定时，扣除不能操作手牌的时间后，确认至少有完整 30 秒可决策；主动提前锁定另计。显式核对游戏速度、锁定按钮与手牌状态。 |
| 双语与可复现性 | 两种语言各跑市场三例和首笔贸易。每份本地证据含预期、实际、截图/帧序列、私有对账索引与脱敏公开快照；禁止跨进程拼收据。记录初始条件、重放步骤、证据属于组件/普通局/真人、复现比例；失败保留现场，新 profile 再试。 |
| 五分钟无指导 | 在已核对构建上让新手自行开始、辨认牌轨和手牌、选区、下单，口述动作结果和商品方向。观察者计时，记录首次成功、误点、停顿和原话；卡住就如实记录，不代点。英文先跑，简中复核可理解性。 |
| 导出包与正式关卡 | 先记录 Windows 导出包版本、校验值和导出配置。在独立环境从包内可执行文件启动；检验资源、输入、字体双语、窗口缩放、存档/重进、五章目标与解锁、标准局完整终局。正式 Golden STEP13 胜利资格、STEP14 只结算一次、STEP15 反馈及正常退出分别交证。Forward+ 性能、资产来源、Required／复用检查、真人签认按正式流程验证。 |

提交每个小改动时写清“修复前如何重现、改了哪个权威模块或显示层、指定入口复测结果、缺哪一级证明”。保留原发布基线；此手册的完成表示交接资料可用，开发候选仍待上述验收。
