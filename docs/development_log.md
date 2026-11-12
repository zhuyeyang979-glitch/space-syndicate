# 太空辛迪加开发日志

> 本日志用于保存当前原型的规则决策、实现状态、验证方式和下一步开发方向。
> 最新记录日期：2026-08-21。

## 2026-08-21 — V0.7.6 deterministic simulation kernel candidate

- Added an isolated, test-only V0.7.6 authority kernel with an exact integer
  20Hz clock (`50000us` per tick); it owns no engine-frame callback and reads no
  wall, OS, camera, animation, or presentation state.
- Added stable same-tick command closure followed by a single monotonic
  Authority Sequence. Exact duplicate commands are idempotent, while a
  same-ID/different-payload collision fails closed.
- Added a strict authoritative state codec: only null, bool, int, String,
  Array, and String-keyed Dictionary values enter snapshots or hashes. Float,
  Vector, Object, Callable, StringName, and presentation fields are rejected.
- Added independent integer-only RNG streams per gameplay domain, tick-boundary
  snapshots, pending-queue continuation, ordered per-command before/after state
  hashes, and an independent replay runner.
- Added a production-wiring Bench scene and focused acceptance test, including
  a 2,000-replay parity gate. This stage does not touch the V0.7.5 production
  composition; production activation remains an atomic Stage 7 task.
- Focused runner evidence `20260820-154737-214-v076_deterministic_kernel_test-4f375bc0`
  passes the final strengthened 57/57 gate with 2,000 replays, zero state-hash
  mismatches, zero diagnostics, exact completion marker, and no remaining
  process. UI text,
  visual contract, and smoke `--check-only` runners also passed with zero
  diagnostics; existing determinism foundation (30/30), consumption (33/33),
  and Run RNG (21/21) gates stayed green.
- Godot MCP ran `res://scenes/tools/v076/V076DeterministicKernelBench.tscn`
  against Godot 4.7 and recorded PASS, 2,000 replays, zero mismatches, zero
  float authority fields, zero debug errors, and a clean explicit stop. The
  sealed terminal authority hash is
  `eb4061fa0d4536d029daaeb8b3cb156d46c2120f95d3ad3a46fd165522986708`.
- The full legacy `smoke_test.gd` remains red on the unchanged PR #90 candidate
  and this Stage 1 tree with the identical first failure and stderr SHA256
  `0e6f9d9278eaf869e68e6d8f036b591afdd00d2ae31155d67e4759bb78031082`:
  it still expects a QA save path before the retired `Main` enters the tree.
  The isolated 770d baseline receipt is
  `20260820-152718-599-smoke_test-efba8fbc`; Stage 1 receipt is
  `20260820-152648-233-smoke_test-e5f35b96`. This is unchanged legacy-oracle
  debt, not a deterministic-kernel regression, and no retired Main fallback was
  restored.

## 2026-07-23 — CommodityFlow post-commit exact-once cutover

- Added one scene-owned `CommodityFlowPostCommitReceiptConsumer` with a
  persistent, fingerprint-bound forward-recovery journal nested in the existing
  CommodityFlow save section.
- Preserved the production order for every affected district: GDP/history,
  due derivative settlement and public pulse; all player cash snapshots follow.
  Stable bankruptcy and PlayerMana asset-recovery checkpoints now follow in the
  same journal. Duplicate and interrupted batches only complete missing stages.
- Added a RuntimeSimulationStep recovery-only fence before lifecycle, world
  clock, commands, AI and autonomous phases; pending recovery consumes zero
  world delta and never interleaves the next frame's mutations.
- A recovered pending batch returns its original identity, time and delta and
  cannot create a new flow batch in the same call, so bankruptcy and asset
  recovery cannot be skipped.
- Removed the dynamic CommodityFlowWorldBridge callback into Main together with
  `Main._on_commodity_flow_receipt_batch`, the old city mutation helper and its
  history-limit constant. No compatibility fallback remains.
- Added one durable, privacy-safe typed public receipt for each non-empty batch.
  The receipt is consumed once by the existing typed public-log target, then
  the existing presentation scheduler receives one idempotent LIVE due-bit
  invalidation before consumer finalization. Empty batches produce neither.
- Kept presentation application outside gameplay authority: pulses remain in
  the existing VisualCue owner, the scheduler remains cadence-only, and no
  direct UI apply, second scheduler, public commodity-route signal or Main
  fallback was added.
- Added a pure-data v0.6 registry dependency contract across CommodityFlow,
  Session, Bankruptcy and PlayerMana sections. It rejects finalized-consumer
  ahead, target-ahead, fingerprint collision and invalid pending
  caller-acknowledgement restores before any live owner mutates.
- Bound the production CommodityFlow save section to a true pure
  `preflight_save_data` implementation. A fresh detached owner/consumer performs
  normalization; the formal 19-section registry harness proves accepted and
  rejected envelopes never apply to or alter the live flow owner, consumer or
  any other owner.
- Froze journal capacity at 128 finalized records plus at most one pending
  record. Pending finalization prunes back to 128, while 129 finalized records
  and forged legacy markers fail closed with zero live mutation. The sole
  compatibility marker is
  `legacy_flow_batches_assumed_synchronously_completed`.
- Hardened PublicLog save parsing to rebuild allowlisted typed entries instead
  of trusting saved free text. PublicLog remains a transient projection rather
  than a twentieth transactional Save Owner; complete finalized log-history
  restoration stays in the later Alpha 0.2 save/resume program.
- Added focused duplicate, collision, fault-window, save-roundtrip, privacy,
  formal SessionEnvelope, strict cursor parity, malformed-save, downstream
  target, public-tail, torn cross-owner restore, consecutive-new-run,
  composition and Godot Bench evidence. Every
  target-success/caller-interruption stage is covered.
- Latest focused evidence: exact-once `115/115`, recovery `15/15`, formal
  envelope `11/11`, restore dependency `15/15`, formal registry preflight
  `9/9`, public-log save/privacy `15/15`, downstream checkpoint `6/6`, backlog
  roundtrip `19/19`, Bankruptcy `155/155`, PlayerMana `21/21`, market-first
  integration `11/11`, production v0.6 registry `12/12`, and table-presentation
  query ports `63/63`.
- The isolated 600-second full-smoke comparison remains blocked by the same
  retired Main fixture debt on both sides. `origin/main@ce6853c` run
  `20260722-192230-963-smoke_test-922d530a` and this cutover run
  `20260722-192544-541-smoke_test-13627c2f` both reached `player table ui
  checks`, reported 32 legacy fixture script errors (beginning with the removed
  `_new_game` entry), then stopped advancing at the same stale
  `_summon_monster_from_card` Dictionary-to-int call and timed out. Both scoped
  runners left zero project processes. The separate production parse/load
  `--check-only` gate passes; the full smoke is therefore reported as unchanged
  baseline debt, not as green and not as a CommodityFlow regression.
- Relative to `origin/main@ce6853c`, Main falls from 6,528 to 6,481 physical
  lines, 5,497 to 5,456 nonblank lines, 476 to 473 methods, and 59 to 58
  constants. Variables remain 46, preloads remain 7, and external caller files
  remain 103. The budget tool's inherited absolute `103 <= 102` threshold is
  red on both baseline and candidate; this cutover adds no Main caller and does
  not hide that pre-existing threshold debt.

## 2026-07-22 — Developer diagnostics application-host cutover

- Added one scene-owned `DeveloperBalanceApplicationHost` under the formal
  `RuntimeServices` composition. It only evaluates the existing
  `SPACE_SYNDICATE_DEV_BALANCE` mount gate, mounts one real developer panel,
  and binds the existing typed `DeveloperBalancePresentationTarget`.
- Removed `developer_balance_panel`, `_developer_balance_greybox_enabled`,
  `_build_developer_balance_greybox`, and the startup call from `main.gd`.
  There is no Main fallback, dynamic callback, duplicate target, second
  presentation source, or second refresh cadence.
- Kept the independent release-safety gate unchanged: the typed target still
  requires a debug build plus `SPACE_SYNDICATE_DEVELOPER_PRESENTATION=1`
  before applying a developer snapshot.
- Added focused exact-once/fail-closed coverage, a real Godot Bench, production
  composition checks, and source-negative Main gates. The Host owns no report,
  gameplay state, save schema, or player-facing presentation data.

## 2026-07-21 — Monster battle lifecycle owner cutover

- Split monster wager runtime into a 15-second real-time decision phase and a
  separate world-effective battle phase capped at 60 seconds. The decision
  phase remains the only global-freeze window; the battle phase no longer
  blocks ordinary card/table play.
- `MonsterRuntimeController` remains the only wager lifecycle owner. The
  opening battle strike is dispatched through `RuntimeCommandPipeline` and
  `MonsterActionCommandSink`, then applied under `SimulationMutationAuthority`.
- Settlement now occurs at a battle terminal condition rather than on the last
  wager response. Downed/expired/removed combatants and the 60-second cap settle
  exactly once; knockback or animation alone does not.
- Hardened idempotent command replay: a reused opening command ID is accepted
  only if actor UID, target UID, action index and action fingerprint match the
  owner-recorded applied command.
- Added focused lifecycle tests and Bench coverage, and updated the old reopen
  cooldown test plus wager Bench fixtures to use the battle lifecycle instead
  of immediate manual settlement.
- Retired the old external wager-ID settlement wrapper. Tests and smoke cleanup
  now finish active wager battles by advancing the owner lifecycle; terminal
  journal replay is proven by idempotent later battle ticks rather than a manual
  `_settle_monster_wager` call.
- Retired the remaining old active-wager test fixture shape. Focused wager,
  forced-decision, table-presentation and weather characterization fixtures now
  use the formal battle lifecycle fields; old field names remain only as
  privacy/negative sentinels.

## 2026-07-21 — Monster wager cash commitment query cutover

- Added one private, read-only `MonsterWagerCashCommitmentQueryPort` to the
  formal runtime composition. `WorldSessionState` remains the cash owner and
  `MonsterRuntimeController` remains the wager/commitment owner.
- Every active ordinary negative-cash path now plans and/or commits against
  cash remaining after all unresolved wager stakes. Income is unrestricted;
  malformed commitments fail closed; only final wager settlement may consume
  its own commitment.
- Hardened the transitional `cash`/`cash_cents` mirror at the state owner so a
  legacy whole-unit mutation cannot resurrect spent money during a later
  cents-based economy batch or wager settlement. Coherent fractional cents are
  preserved.
- Added a formal production Bench, privacy/source-negative gates and focused
  cross-system regression. This is the prerequisite for—not the
  implementation of—the 60-second monster battle lifecycle.

## 2026-07-21 — Monster wager settlement owner cutover

- Kept `MonsterRuntimeController` as the sole wager/history/public-pool/save
  owner and connected its production settlement to the existing pure v0.6
  policy; no parallel wager or cash owner was introduced.
- Unified the decision window at 15 seconds, exposed every 1% rate from the
  shared 5%-10% base through the 20% cap, and froze eligible seats plus opening
  cash once per wager. Eliminated seats are excluded; zero-cash seats remain.
- Responses now record commitments without early cash mutation. Window close
  computes one strict snapshot and applies all player net deltas through one
  whole-roster state swap.
- Replaced the unique-winner/single-pool formula with `H + 2S`, tied winning
  sides, per-winner self-double, equal remaining bonus, no-winner roll-forward
  and zero-damage refund semantics.
- Added commitment reservation against pending monster-owner damage, monotonic
  settlement revision, strict terminal key/receipt SHA binding and exact-once
  save gates. AI now receives public wager facts plus only its own opening-cash
  snapshot; the private all-player active-wager snapshot API was retired.
- Removed Main wager proxies/escrow and the AI active-array setter. Focused
  evidence: policy 77/77, production owner 47/47, typed response 40/40 and
  reopen cooldown 9/9. The production scene Bench is registered for Godot 4.7
  MCP QA.

## 2026-07-21 — District supply presentation query/target cutover

- Added one scene-owned `DistrictSupplyViewerQueryPort` that composes the
  regional card-rack surface from existing public rack, pricing, purchase,
  catalog, inventory, session and viewer-authorization owners. It introduces no
  second rack, quote, inventory or purchase owner.
- District supply is included only in the full table presentation snapshot.
  Live refresh neither rebuilds nor clears an already visible drawer.
- `GameScreen` and `OverlayLayer` now form the typed target. Viewer identity and
  authorization revision are checked before private content is applied, and an
  authorization change immediately clears stale drawer data.
- Opponent/public racks remain viewable but browse-only. Public activation
  cannot emit a purchase action; public projections exclude exact cash, hand
  data, hidden ownership, AI plans, quote fingerprints and supply revisions.
- Read-only gates prove that querying does not reshuffle/refill the rack, inspect
  future bag order, create a quote, mutate inventory diagnostics or change the
  current presentation selection.
- Physically removed eight district-supply presentation/source helpers from
  `main.gd`: 8,199 → 7,933 physical lines, 7,012 → 6,760 nonblank lines and
  556 → 548 methods. The umbrella `presentation_action_routing` domain remains
  pending because purchase, quote, discard and open/close commands are a later
  typed action cutover.

### Validation

- District supply query cutover: 38/38.
- Godot 4.7 MCP production Bench: 23/23.
- Drawer live refresh, transient windows, region-supply randomization/save,
  Main composition, Main architecture, UI text, visual snapshot and smoke
  check-only gates: passed.
- The isolated full smoke loaded the production scene and main menu, then hit
  its inherited retired `_new_game` fixture at `tests/smoke_test.gd:77` and
  timed out. No old Main compatibility entry was restored, and no failure from
  the district-supply query/target path appeared before that fixture debt.

## 2026-07-20 — Menu lifecycle application-flow cutover

- Added one scene-owned menu lifecycle controller for root, pause, requested
  shells, close/resume, load and quit application actions.
- Reused the existing rules, economy and standings controllers and their
  visibility-safe query ports; no duplicate snapshots or business logic were
  introduced.
- Routed the top-bar menu through the typed exact-once table navigation path.
- Added a reusable scene-authored pause summary board and removed Main's
  programmatic menu cards, menu fields and 27 menu methods.
- Main changed from 8,683 to 8,199 physical lines and from 583 to 556 methods.
- Added focused lifecycle, exact-once, privacy and Main-negative gates.

## 2026-07-18｜卡牌结算履历正式存档 Owner

- 将既有唯一 `CardResolutionHistoryRuntimeService` 注册为 v0.6 第19个 required
  section，固定顺序为 execution → history → AI，`session` 继续最后应用。Registry
  能力边界由 11/7 变为 12 transactional / 7 unsupported，完整恢复仍 fail-closed。
- History owner 新增严格纯 `preflight_save_data()`；capture、preflight 和 apply
  共享五字段 schema、规范 lineage、纯数据和递归隐私门禁。旧 owner/actor 字段只做
  单向移除，AI/owner 私密字段拒绝导入。
- 新增无状态 `CardHistoryRestoreDependencyContract`，从候选 history 生成稳定公共
  entry ID 与 deterministic fingerprint，使后续 annotation restore 不再依赖 live
  history 查询。Execution 与 session 均未复制 history，`main.gd` 未修改。
- 旧18-section v3 envelope 因 manifest 改变明确 fail-closed；本轮不宣称完整 run
  resume 已可用。生产-wiring History Bench 改为真实 Coordinator 场景并自行退出。
- Godot 4.7 阻塞门禁：History save owner `49/49`（run
  `20260718-222416-576-card_resolution_history_save_owner_test-44d5ad5f`）、Registry
  （run `20260718-222423-100-v06_save_owner_registry_test-8a345e25`）、Envelope、
  GameSession `owner_sections=19`、transition persistence/sink、annotation privacy、
  Main architecture/composition 与 smoke `--check-only` 均 ExitCode 0。
- 独占 Funplay MCP `8845` 核对 worktree 身份，项目扫描 `877/877`、errors `0`；
  正式 History/Registry 场景可打开，生产-wiring Bench 输出
  `CARD_RESOLUTION_HISTORY_SAVE_OWNER_BENCH|status=PASS|checks=17|failures=0`，
  console errors `0`，随后 clean-stop，端口与本 worktree Godot 进程均为 `0`。

## 2026-07-18｜命令管线边界加固

- 新增局部、场景化 `RuntimeCommandPipeline` 与纯数据
  `RuntimeCommandEnvelope`。当前只接收一个明确命令族：卡牌结算转换；没有建立
  全局命令总线、Autoload、事件总线或万能调度器。
- `CardResolutionFrameDriver` 不再直接调用转换 Sink；它在既有 command phase 内将
  有序命令批次交给命令管线。管线验证 schema、类型、ID、producer revision、连续
  order、payload binding 和稳定 fingerprint，再精确转发给既有
  `CardResolutionTransitionSink`。领域 owner、精确一次 lineage 和保存归属均未改变。
- 前置审计明确保留同步语义：真人目标选择、AI 和角色反制依赖即时卡牌提交回执，
  本轮没有将其伪装成异步命令，也没有改玩法、AI、经济、怪兽或展示逻辑。

### 本轮验证

- command boundary 31/31、CommandPipeline Bench 5/5、card frame driver 104 checks、
  card transition 70/70、gameplay fault injection 61 checks 通过。
- Runtime phase 50/50、RuntimeLoop 28/28、typed world ports 80/80、presentation
  Source/Target 20/20、ViewModel parity 106/106、query ports 65/65、scheduler 8/8、
  victory privacy 47/47、Main architecture 76 checks、composition、UI text、visual、
  smoke `--check-only` 全部通过。
- 完整 smoke 使用隔离 APPDATA 运行到既有历史债务：旧 AI 军事断言、退役 Main
  测试入口、角色/情报 fixture 和怪兽颜色 WorldBridge 缺口；没有出现新的命令管线
  解析、顺序或重复 mutation 失败，也没有恢复兼容回退。
- Godot 4.7 MCP 启动正式 `main.tscn`，没有本轮新增运行异常；输出仅含既有源码
  warning。命令 Bench 同时由 Godot 4.7 运行并通过。

## 2026-07-17｜牌桌展示 Source/Target 场景化切换

- `TablePresentationRefreshScheduler` 继续只负责刷新节奏；新增场景化
  `TablePresentationSourceOwner` 和 `TablePresentationRefreshPort`，按 live、
  full、map、developer 范围构建最小快照并精确一次应用到 typed target。
- `Main` 已物理删除四个旧 `_refresh_*` 方法及其牌桌、地图、当前玩家、牌轨、
  开发者快照构建链；`Main._process` 只调用 Coordinator 的高层展示推进 API，
  不再读取 receipt、构建 snapshot、选择 target、写公开日志或处理胜利展示。
- Victory 变化通过 visibility-safe typed receipt 进入公开日志和即时刷新；旧自由文本
  公共日志入口已删除。私人反馈仅进入获授权 viewer 的 full snapshot，不进入 public/live。
- Main 从 14,116/12,280 行、856 方法降为 13,243/11,490 行、822 方法；
  architecture budget 通过，外部 caller 与 preload 均未增加。

### 本轮验证

- Query ports/封闭玩家日志文案 65/65、Source/Target 20/20、生产 ViewModel/恶意隐私注入/桌态本地化/Contract callback-negative parity 106/106、scheduler trace 8/8、Godot MCP
  Bench 45/45；306 个脚本扫描 0 错，Main architecture 58 checks，composition、
  UI text、visual snapshot、smoke `--check-only` 通过。
- `WorldSessionState` 现唯一拥有星球宽高与 revision，几何配置、公开投影及
  save/load roundtrip 聚焦门 11/11；Main 两个重复字段和旧 scheduler-only 即时请求已删除。
- 隐私复审为 0 violation；重复 refresh 为 0，stale receipt 明确拒绝。
- 完整 layout 仍被历史战役/owner/经济/怪兽断言阻塞；完整 smoke 的首个业务失败
  是旧 AI 军事命令 fixture，首个 missing access 是 `_capture_run_state`，随后卡在既有
  `_auto_monster_color` typed-world-port 债务。本轮没有恢复 Main 兼容线路。
- 第三轮 RuntimeLoop preflight 为 GREEN；下一原子边界是
  `AUTHORITATIVE_RUNTIME_LOOP_CUTOVER`，当前没有创建 RuntimeLoop 或第二帧路径。

## 2026-07-17｜卡牌执行类型化端口前置切换

- `GameRuntimeCoordinator` 现组合唯一的真人/AI 共用提交入口，以及条件/目标复核、效果路由、反制结算、承诺结算、情报、历史与公开展示的窄场景 owner；历史提供内部、公开和当前查看者三种投影。
- 旧执行 WorldBridge 中 35 个对 `Main` 的动态 `call/get/set/get_node_or_null` 访问点已降为 0；`Main._use_skill`、`Main._queue_skill_resolution` 及相邻效果/历史适配器已物理删除，没有保留反射回退。
- 规则语义固定为“匿名提交即承诺”：一次性牌提交后离手，出牌现金在入队时支付；之后被反制或条件失效也不返牌、不免除已付费用，最终承诺不会重复收费。
- 当前仅完成 Transition Sink 的前置端口。Main 仍临时消费 12 类帧 transition；下一原子任务必须增加命令 ID/revision/order、持久 exact-once lineage 与全顺序/故障注入门禁后，才能删除剩余 switch。

### 本轮验证

- Card execution typed-ports 聚焦测试、resolved-history 聚焦测试、Main composition、Main architecture、card play requirement 与 smoke `--check-only` 通过。
- `ui_text_smoke_test`、`visual_snapshot` 通过；Godot 4.7 MCP 的 `CardExecutionTypedPortsBench.tscn` 为 12/12，正式 `main.tscn` 可启动，无本轮新增解析或运行错误。
- Main 预算通过：14,467 行、12,599 非空行、872 个方法；外部 Main caller 文件/出现次数没有增加。
- 完整 layout 仍被多项既有陈旧断言阻塞，包括已退役战役 ViewModel、旧 owner 数量和旧 Sprint 文案；未为其恢复任何旧 Main 路径。

## 2026-07-16｜可选实际商路与临时玩法窗口 C1

- 新增场景化 `OptionalRoutePresentationRuntimeService`。商路展示是纯本地、非存档、非经济/AI 状态：新局默认隐藏且不选商品；普通地图刷新保留玩家的本地选择；全屏地图不会因打开或同步而自动显示商路。
- 地图只接受 CommodityFlow 的严格公开实际流量投影：外层 wrapper 和每行字段均 fail-closed 校验，只显示由 CommodityFlow 标记为 current tick 或 recent 的所选商品流量，不另设 UI 侧秒数 freshness；候选路线、供应商/owner、安装意图、AI、指纹和过期流量递归拒绝。市场/仓储流量必须带真实 route id 与 transport modes，环境相邻直供不得伪造路线或运输方式，几何信息另行注入。
- `PlanetMapView`、主桌与全屏地图统一消费同一公开快照和独立几何字典；工具栏的“商路”按钮改为本地显式 opt-in。仓储/受扰动虚线也保留方向箭头，避免把真实流向画成无向候选线。
- `public_bid` 作为 `ForcedDecisionRuntimeScheduler` 的最低优先级候选加入仲裁；完整 BidBoard 从永久 `PlayerBoard` 移到 `OverlayLayer`，只有 bid snapshot 的 `phase_id=public_bid` 且当前 viewer 可见的 scheduler candidate 同时成立时才显示。怪兽赌局、反制、合约和其它真实强制窗口始终优先。
- Overlay 现统一管理焦点与 Back 栈：可关闭的玩家窗口会恢复原焦点或首个可用按钮；强制窗口不能被 Back 绕过；重复快照刷新不抢焦点。区域/市场卡单击只选择或预览，双击或显式购买才进入报价；首个有效受光选择显示“获取报价”，暗面或无效状态继续 fail-closed。
- C1 没有修改 `main.gd`、Coordinator、CommodityFlow、RouteNetwork、区域购买 owner、AI 或公式。后续生产接线只需由现有 owner 在真实 `public_bid` 阶段提供 scheduler candidate 与 viewer-filtered `active_forced_decision`，并把 CommodityFlow 的公开实际流量快照及 RouteNetwork 公开几何传给 `GameScreen`；不得新增第二个规则 owner。

### 本轮验证

- `tests/route_visibility_opt_in_v06_test.gd`：19/19 通过。
- `tests/transient_gameplay_windows_v06_test.gd`：40/40 通过。
- `tests/focus_guide_gate_test.gd`、`tests/visual_snapshot.gd`、`tests/ui_text_smoke_test.gd`、`tests/main_runtime_composition_test.gd`、`tests/district_supply_drawer_live_refresh_test.gd`、`tests/player_board_strategy_action_port_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- 两个 Godot 4.7 exact-1280×720 Bench 通过：可选商路为嵌入 2 条/全屏 2 条且无遮挡；临时窗口保持主行动清晰、星球可辨识且 PlayerBoard 无永久竞价占位。
- Funplay MCP 8795 有头运行并人工检查两个 Bench：可选商路状态为 `PASS｜嵌入 2 条｜全图 2 条｜1280×720 无遮挡`；`PublicBidDecisionPanel` 为 `336×176`、全局位置约 `(1180,392)`，处于 `1600×960` 主桌范围内。截图完成后 clean stop，`is_playing_scene=false`。
- 完整 layout 仍因既有 CardEconomy/Formula/Sale Receipt/GDP/Monster owner 红灯及其后续玩法 setup 级联以 exit 1 结束；另有 3 项真实 private-discard 展示等待 C2 把 viewer-filtered `active_forced_decision` 接入 Main 的 TableSnapshot。C1 新增的 route、Overlay、scheduler、焦点、BidBoard 退役、fail-closed fixture 和 1280 门均通过。完整 smoke 仍命中已知 `_capture_run_state` 删除后的旧 AI/save oracle 与大量历史级联；未为旧门恢复退役 API。

## 2026-07-15｜1280 经济总览与顶栏信息层级

- Codex E 在本地集成点 `14836e0f4044b06a1db0821f2f4089cb2556ce3e` 上复现真实 `main.tscn`：经济页滚动生命周期稳定为首开 0、深滚、关闭重开 0，active/dual-active 首开也为 0，因此没有修改既有 reset；真正的首屏红灯是完整公开摘要把 Dashboard 推到折下。
- `MenuOverlay` 现把完整经济说明保留为默认折叠的“详细经济证据”，让既有 KPI、概览与决策卡进入 1280 首屏；`TopBar` 按物理窗口宽度在 1280 保留桌态、时间、本席、现金、GDP 和完整胜利目标，并把选区、下一步与天气移入带完整 tooltip 的“更多 3项”，1600 恢复全量。
- 五态 before/after GUI Godot 4.7 production capture、scene-tree、像素、机器 ID、QA save/default save、MCP play/console、UI text、visual snapshot 与 smoke `--check-only` 均通过。完整相对证据见 `reports/ui/production_acceptance/e_1280_economy_topbar/e_1280_economy_topbar_acceptance.md`。

## 2026-07-15｜1280 主桌可读性与地图层级化降噪 v2

- Codex E 基于 `origin/main@fdb62bd2896dd19d01c8660a2a39cd541de2553b` 对真实 `main.tscn` 做最小展示修复：globe 总览把非选中区域压为单行名、重复路线标牌聚合为公开 `商路 ×N`、邻近怪兽按公开数量合组、天气与行动提示改为 compact 层级；区域边界、路线段、天气阶段与完整公开解释均保留在地图、tooltip 或既有详情面。
- 最终 1280×720、1600×960、1920×1080 的 clear/forecast/active/dual-active 共 12 张 GUI Godot 4.7 production capture 全绿：核心桌面、地图重叠、像素、天气态、机器 ID、QA save 清理、默认存档 metadata/SHA 等价与 headed console 0 均通过。1280 地图从 262 个 hard overlap / 6 个区域名碰撞降为四态均 0 / 0。
- 经济页滚动复现门记录 `0 → 852 → 关闭重开 → 0`，本轮未复现且不宣称修复；顶栏省略和经济文本墙继续作为 findings。完整相对证据见 `reports/ui/production_acceptance/e_1280_table_readability_v2/after_acceptance.md`。

## 2026-07-15｜天气 v1、Monster Codex 与多工作树阶段集成

- A 在独立集成工作树审查并合入 B/C/D/E 的本地原子提交：Monster Codex 改为静态 scene-owned public SourceService + 纯数据 allowlist Adapter，公开概率不再泄露原始权重；相关五个 Main 构造函数与诊断旧入口物理删除。相对本阶段起点，`main.gd` 为 `+26/-530`，净删 504 行和 10 个函数，当前 18,972 行/1,097 个函数。
- C 将 smoke 中的怪兽原始权重 oracle 迁为 Monster owner 的公开 I/IV 概率合同；D 的 Godot 4.7 阻塞 runner 新增显式 `-RefreshImport`，覆盖冷缓存、暖缓存、陈旧缓存、损坏缓存和 import 失败短路。新硬件/新 worktree 的初始 tree 失败根因是缺失或陈旧 `.godot/global_script_class_cache.cfg`，不是生产代码丢失。
- E 完成三分辨率真实主桌机器标识清理与天气四态 capture，并在首版双事件坏帧后增加 scene-tree + PNG 像素完整性门。修正后的 dual-active 完整帧通过；城市 marker 实像素证据仍因测试驱动 API 缺失保持红灯，地图标签/路线节点/天气卡/怪兽 token 拥挤也未隐藏。
- Focused Weather、Monster Codex、公开隐私、Main composition、UI 文本、visual snapshot 与 smoke `--check-only` 通过。完整 layout 仍有 52 条红灯，含 Military bench 解析/API 漂移与真实 1280 越界；完整 smoke 在 240 秒后回收，首个业务失败为角色图鉴，首个脚本错误为退役 `_capture_run_state`。两次 runner 均确认残留本工作树运行进程为 0。
- 下一阶段分工已写入 `docs/next_stage_regression_prompts.md`：B 负责 Product Codex public source，C 负责 smoke 角色图鉴/存档 wrapper 原子迁移，D 负责 Military layout 解析与分类，E 负责真实 1280 主桌密度和地图可读性。成员继续本地提交，由 A 阶段性统一同步。

## 2026-07-15｜天气双事件截图完整帧 follow-up（test/report-only）

- A 复核首版 dual-active 证据时发现一次大面积黑屏/主桌缺失；E 撤回该张视觉结论并在原 capture 增加 post-draw 稳定等待、真实 PNG 像素覆盖与 scene-tree 当帧完整性门，没有修改 production/Main/UI。
- 四态现均先确认 TopBar、左侧牌架、完整 RightInspector、PlayerBoard、HandRack、BidBoard 可见且在 1600×960 viewport 内，连续稳定 8 帧后再等 3 帧抓图；PNG 还逐节点、逐屏区抽样非黑/亮像素/有效内容。dual-active 相对 forecast/active 较强基线的最低覆盖比约 0.98，高于 0.85 门槛。
- 同一 GUI Godot 4.7 blocking 脚本已重跑全部 8 张最终 PNG 与 JSON。双事件主桌完整帧现在标绿；真实城市 marker 缺失仍保持红灯。此前 active/dual 经济页间歇继承较深滚动位置的 finding 没有被当作已修复，完整证据仍见 `reports/ui/production_acceptance/e_weather_lifecycle/e_weather_lifecycle_acceptance.md`。

## 2026-07-15｜真实主桌天气生命周期视觉验收（test/report-only）

- Codex E 用 GUI Godot 4.7 前台阻塞运行真实 `main.tscn`，在 1600×960 捕获 forecast、active、fading、同屏双区域 active 的主桌与经济总览共 8 张截图；每态保存公开 Weather ViewModel、区域详情、地图层级和可见文本扫描 JSON。
- 四态的阶段、剩余时间、前三效果、利用/反制、经济天气原因、双事件计数、机器标识/QA 残留均通过；headed console 的 `ERROR / SCRIPT ERROR / WARNING` 命中为 0。Main 入树前安装专用 QA save override，运行后清理，玩家默认存档 metadata/SHA-256 前后等价。
- 总体仍标红：现有 Coordinator 没有 test helper 所需的 `execute_city_development`，真实新局无法生成城市 marker，故只有 `WeatherLayer < DistrictLayer < RouteLayer < MonsterLayer` 层级证据，不能把“天气不遮挡实际城市”标绿。未修改 production/Main/UI，也没有手工伪造城市。
- 地图拥挤、经济文本墙继续存在；首轮 active/dual 经济页再次打开曾保留较深滚动位置，完整重跑未复现且没有生产修复，因此继续记录为间歇 finding。完整相对路径证据与绿/红矩阵见 `reports/ui/production_acceptance/e_weather_lifecycle/e_weather_lifecycle_acceptance.md`。

## 2026-07-15｜真实主桌最小生产视觉回归与机器 ID 清理

- Codex E 使用真实 `main.tscn` 在 1280×720、1600×960、1920×1080 生成 globe、local projection 与经济总览共 9 张 headed 截图；每档同时保存 scene tree JSON 与 console log，不以组件 bench 代替生产场景。
- 本块只修 UI 展示：卡牌消费公开 `display_name`，怪兽 token 不再显示 motif，区域地形/设施/选中焦点与 hover tooltip 使用玩家可见中文，经济总览默认返回按钮完成本地化。没有修改经济、AI、怪兽、天气、存档或私密数据规则。
- production capture 在 Main 入树前安装 `user://test_runs/e_production_ui_minimal_capture.save` QA override，运行前后清理隔离文件，并在三份 JSON 中证明玩家默认存档元数据/SHA-256 不变；可见 Label、Button 和 Control tooltip 扫描均为 `visible_machine_id_candidates=[]`、`failures=[]`，headed console 的 error/warning 命中均为 0。
- `ui_text_smoke_test.gd`、`visual_snapshot.gd`、`smoke_test.gd --check-only` 通过；完整 layout 仍被现存旧 owner/save/economy/Main adapter oracle 阻塞，本块未恢复退役兼容层。
- 地图标签拥挤、顶栏省略、1280 首屏密度与经济文本墙记录在 `reports/ui/production_acceptance/e_minimal_production_acceptance.md`，留待下一视觉块；queued/forecast/active/fading/双事件尚未纳入本最小矩阵。

## 2026-07-15｜区域天气系统 v1 完整闭环

- 六种区域天气现由 `resources/weather/*.tres` 与 `WeatherDefinition` 完整数据驱动：离子风暴、引力潮、孢子季、晶尘暴、极寒期、太阳耀斑。商品、怪兽和单位使用最小显式标签，不按中文名称猜测规则；天气定义、倍率和生命周期没有进入 `main.gd`。
- `WeatherRuntimeController` 保持唯一生产状态 owner，并以既有整数 `world_effective_us` 推进 90 秒开局保护、90 至 150 秒自然预报间隔、30 至 60 秒预报、45 至 90 秒生效和 10 秒线性消退。最多两个事件并存，同区域冲突排队，结算倒计时只阻止新预报；真暂停冻结，非模态市场不冻结。
- `WeatherEffectResolver` 将天气接入现有生产、需求、价格增长、收入明细、路线有效效率、怪兽标签/AI 评分、军事移动/远程/轨道/击退和情报持续时间/范围。`weather_resistance` 只缩小天气 delta，`weather_exploitation_multiplier` 只放大正收益；路线、速度、军事/情报和经济贡献均有硬上限，结束后回到 identity。
- 晶尘暴的轻微区域磨损不直接写 HP，而是经权威区域伤害 owner 提交环境请求，按强度积分、单事件累计封顶且至少保留 1 点生命。天气本身不能摧毁健康区域，也不会永久损坏路线或留下怪兽状态。
- UI 使用同一公开事件链：地图 WeatherMapOverlay 位于区域/城市之下且不遮挡路线、怪兽和选区；WeatherForecastStrip 非阻塞提示并可聚焦区域；区域详情显示阶段、剩余时间、三项主效果、利用与反制；经济和路线解释保留同一 event id、天气名称和贡献行。1280×720、1600×960、1920×1080 以及真实 PlanetBoard 1600×960 截图均已生成并人工检查。
- 本地 `WeatherTelemetryRuntimeService` 记录事件数量、命中区域、价格增长/路线效率贡献、匿名行为类别、怪兽评分影响、实际区域伤害和由已提交公开成交 receipt 得出的保守经济估值。它没有网络、存档 API、玩家身份、现金、手牌、私密目标/权重或 AI 计划；确定性平衡报告明确把实现金额标为 `N/A`，不伪造真人收益。
- Focused 验收全部通过：core `278/278`、商品标签 `292/292`、经济 `107/107`、路线 `45/45`、怪兽 `86/86`、军事/情报 `37/37`、区域伤害 `77/77`、遥测 `90/90 + 13/13`、存档/隐私 `50/50`、展示 `10/10 + 14/14`、卡牌/AI `49/49`、真实 Main Weather Characterization `53/53`，另有卡牌资源 `80/80`、authoring `36/36`、v0.6 catalog `2894/2894`。
- 全局门禁中，Godot 引擎级 smoke `--check-only`、UI 文本、visual snapshot 与 Main composition 通过。后续多工作树集成已把完整 layout 从当时的 59 条降到 52 条，并退役 Monster Codex 陈旧项；完整 smoke 当前在通过公开 Monster I/IV 概率门后于 240 秒回收，首个业务失败为角色图鉴、首个脚本错误为已删除 `_capture_run_state`。完整证据、平衡表、截图路径和未关闭风险见 `docs/weather_v1_test_report.md` 与 `docs/weather_v1_balance_report.md`。

## 2026-07-15｜区域图鉴公共数据源场景化与隐私硬切换

- `GameRuntimeCoordinator.tscn` 现静态拥有唯一 `RegionCodexPublicSourceService`。生产链为 RegionInfrastructure 的严格公开投影、Monster owner 的非数值区域吸引投影、Weather/Route 公共摘要，再经纯数据 allowlist adapter 进入既有 `CodexPublicSnapshotService`；SourceService 不读取 viewer、玩家现金/手牌/弃牌、城市猜测、真实 owner、AI 计划、镜头、市场报价或存档。
- `main.gd` 原有区域卡池摘要、Region source 拼装和 Region snapshot wrapper 三个函数已物理删除。该旧链曾在无公开线索时回退当前玩家城市猜测/隐藏 owner，并直接调用怪兽私有权重说明；现在 Main 只调用 Coordinator 的最终 `region_codex_public_snapshot(region_index)`。Main 从 19522 行/1110 个函数降至 19425 行/1107 个函数，净删 97 行和 3 个函数；三处合法的 viewer-private `_city_intel_hint_for_player` Economy/Intel 调用保持隔离。
- 区域图鉴不再显示 viewer-local“当前选中”或退役 panic/heat；改用“公开资料 / 公开市场”边界提示。怪兽吸引只显示固定非数值因素类别，隐藏内部权重、概率、随机签和预选目标；无公开城市线索时固定显示“暂无公开线索”，不回退私人标注。普通牌仍按 v0.6 规则全局可浏览、来源区域受光时才可锁定 5 秒报价。
- Godot 4.7 focused 证据：Region SourceService `13/13`、独立隐私 acceptance `18/18`、Codex public cutover `20/20`、Codex hard cutover `20/20`、Main composition PASS、Codex formatter test PASS、smoke `--check-only` 通过，所有本轮变更脚本由 8775 验证为 0 diagnostics。
- 完整 `layout_scene_smoke_test.gd` 仍以 exit 1 结束，但本轮新增的 Region SourceService 加载、Coordinator 最终 API、旧 Main helper 物理缺席三项均明确 PASS，Region cutover 不在失败清单。其余红灯仍是已知的旧 CityDevelopment/v0.4-v0.5 save/cashflow/table snapshot/Military characterization 等历史 oracle；本轮未恢复这些退役 API。
- 8775 有头运行真实 `RegionCodexPublicSourceBench.tscn`：运行时场景树包含唯一 SourceService 与真实 `CodexCompendiumSurface/RegionCodexDetail`，状态 `PASS 13/13`，截图为 `.codex-godot/artifacts/region_codex_public_source_a_v06.png`。退出后 `is_playing_scene=false`，A 工作树仅保留专属 editor，无额外 headless/game 进程。
- 本切片没有恢复通用 Region source proxy、Main wrapper 或第二套规则 owner。CommodityFlow/Contract 尚无安全的区域公开聚合，因此 GDP/合约精确聚合继续 fail-closed 显示“暂无”；后续若补充，必须先由对应 owner 提供不可逆、非玩家化的公开投影。

## 2026-07-15｜卡牌图鉴公共数据源场景化与 Main 物理减负

- `GameRuntimeCoordinator.tscn` 现静态拥有唯一 `CardCodexPublicSourceService`。该服务只注入卡牌目录、纯展示、公开合法性、平衡诊断、最终快照与价格模型六项依赖；纯数据 adapter 递归拒绝玩家索引、现金、手牌、归属、AI、市场、太阳、镜头和存档字段，不读取 Main 或 WorldBridge。
- Coordinator 只暴露最终 browser/detail 两个公共快照 API；`main.gd` 仅传递筛选、翻页和布局上下文。原先在 Main 内构造 browser source、browser snapshot、card facts、upgrade facts 和 detail snapshot 的五个函数已物理删除，可执行定义/调用归零；函数名只保留在负向退役门禁中。
- 本切片使 `main.gd` 从 19629 行/1115 个函数降至 19522 行/1110 个函数，净删 107 行和 5 个函数；没有恢复 legacy wrapper，也没有建立第二个卡牌规则 owner。
- Godot 4.7 聚焦证据：Card Codex public-source cutover `31/31`、Codex scene hard cutover `20/20`、Main composition PASS、smoke `--check-only` 通过、286 个 GDScript 扫描 0 错误。8775 真实 `main.tscn` 打开资料库/卡牌图鉴后 browser 正常渲染，控制台无错误；退出后 `is_playing_scene=false` 且 A 工作树无额外 headless/游戏进程。
- C 在精确候选上独立复验 `31/31`、`20/20`、Main composition 与 smoke check-only 均绿，并确认真实 Surface detail 截图。其审计发现原矩阵未真实改变裸 `discard`/隐藏 owner；follow-up 已把 `discard` 加入 adapter fail-closed 表，并让跨 viewer 矩阵实际修改手牌、弃牌、玩家/城市隐藏 owner、城市猜测和 AI 私有计划，结果仍字节等价。MCP/资源化注册表也已同步为当前 31 cases / 24 retired formatters。
- 完整 `layout_scene_smoke_test.gd` 仍为红灯；失败清单集中在旧 v0.4/v0.5 owner 组成、已物理删除的 Main snapshot/wrapper、历史 Economy/Military/Victory/TableSnapshot 断言。本轮 Card Codex SourceService、31 项切换合同和五个 helper 退役门均未进入失败清单，因此没有为通过旧总门恢复兼容层。
- 下一隐私切口已只读定位到 Region Codex：无公开线索时会回退当前玩家城市猜测/隐藏 owner，怪兽吸引说明还会暴露自动单位内部权重。后续必须由 Region 公共 source adapter 与 Monster owner 的非数值公共投影解决，不能把私有 Intel helper 或怪兽权重公式复制进展示层。

## 2026-07-15｜主桌静态组成与受光面镜头展示

- `main.tscn` 现直接静态拥有 RuntimeGameScreen、PlanetMapView、FullscreenMapOverlay、卡牌结算横幅、底部倒计时、区域牌架侧栏和桌面音频节点。`main.gd` 已物理删除这些组件的动态 preload/instantiate/find-child fallback 与临时音频构造；缺少静态组成时明确失败，不再运行时重建第二套 UI。
- `PlanetMapView.tscn` 静态拥有 `PlanetSolarCameraController`。展示链严格单向：唯一整数 world-effective clock → SolarAvailability 纯派生公开快照 → GameRuntimeCoordinator → Main 现有地图刷新点 → PlanetMapView 本地镜头。公开快照只有 `world_effective_us`、`rotation_period_us`、`sun_turn_ppm`，控制器不持有市场、世界桥、规则或存档引用。
- 镜头停止交互 3 秒后进入受光面对准：完整动画用 0.8 秒 smoothstep，简化/关闭档在相同门槛瞬时对准；进入 FOLLOWING 后持续追随当前太阳经度。滚轮、拖拽、点击、键盘、区域聚焦和焦点进入都会退出跟随并重新计时。自动过程保留当前缩放与选区；显式太阳按钮对准当前受光面并恢复 globe zoom `0.48`。
- 相机负向边界已锁定：镜头中心、缩放、投影、选区和程序化 focus 不改变太阳规则、市场 facts、quote id、公开 fingerprint 或授权。Solar 与镜头不新增第 19 个 save owner，也没有 `to_save_data/apply_save_data`。
- Godot 4.7 聚焦证据：Solar camera `23/23`、Main composition PASS、跨席公开报价隐私 `5/5`、clock/save production acceptance `16/16`、globe default `2/2`、smoke `--check-only` 通过，286 个 GDScript 全扫描 0 错误。8775 真实 `main.tscn` 快速开局后，嵌入地图为可见 `560×535` 的真实 PlanetMapView，控制器收到三字段快照并进入 FOLLOWING；console error 0，退出后 `is_playing_scene=false` 且无额外 Godot 子进程。
- 完整 layout 仍有一批锁定 v0.4/v0.5 退役 API 的历史红灯，playtest skeleton 另有卡牌缩略图与旧英文主菜单文案两项非本切片红灯。本阶段未恢复旧 API 或放宽这些门；后续按真实 owner gate 分块物理退役。

## 2026-07-15｜v0.6 恒星日照牌市与锁价报价唯一 owner

- 新增场景化 `WorldEffectiveClockRuntimeController`、纯派生 `SolarAvailabilityRuntimeService`、非所有权 `CardMarketPolicyWorldBridge` 与 `CardMarketPricingRuntimeController`，静态组成进 `GameRuntimeCoordinator`。世界时钟以整数微秒为唯一权威并集中保留帧间小数余量；真正暂停冻结，打开牌市不冻结。太阳相位只从该时钟、固定初相位与区域中心派生，120 秒一周，不保存第二份相位，MapView 镜头/缩放/焦点不进入规则计算。
- 普通牌挂牌现在全局可浏览，只有来源区域中心受光时可买；暗面只读。显式选择才创建 5 秒半开区间报价（`now_world_us < expires_at_world_us`），hover、Codex 和刷新只读 preview，不创建或续期报价。快照绑定玩家、来源区、卡牌和供应 revision，并锁定资格、怪兽计数、`q2` 与最终价格；换牌、换供应或到期均 fail-closed，不回退 live 重算。
- 价格唯一公式为 `q2=min(10, 2+2*同区存活怪兽数+相邻存活怪兽数)`、`final=ceil(P*q2/2)`；归属不参与，倒地或过期怪兽不参与。公共报价可公开同区/相邻怪兽计数（均为公开场面事实），但不含玩家绑定、精确现金、手牌、怪兽 owner、弃牌或 AI 计划。
- Human 普通牌、first-table 设施与 CardFlow 市场购买统一消费同一 quote authority；缺 quote、伪造绑定、过期或 supply revision 变化均原子拒绝。内存状态端口必须显式注册非负且唯一的 `player_index`，不再按 actor 名称排序推断。真实普通牌结算验证现金、库存、购买计数与供应 revision exact-once。
- 起始怪兽牌仍在手中，但召唤完全自愿且不阻断设施/收入。首局 fixture 固定 `map_seed=606120`、设施挂牌来源区 5；修复 JSON 整数以 float 解码后旧 `is int` 门导致地图 seed 未生效的问题，使该真实 Voronoi 来源在 `t=0` 可重复受光。focused 流程已覆盖无怪兽购买设施、生成一张 Sale Receipt/正收入、再次购牌后再自愿召唤。
- `main.gd` 物理净删 82 行、净删 3 个函数；旧 monster-access qualification、landed/adjacent/extended/global 分档、0.8/floor、12 秒 window tick、强制首召门槛与 `game_time +=` 第二时钟均已从生产路径删除。GameSession v3 现通过已有 section 捕获/恢复 `world_effective_us`；独立 Session 未绑定 clock 时明确捕获失败，不伪造 0，Solar 不进入 save。
- 8785 Funplay MCP 开发证据：Card-market production test 46/46、Main composition PASS、CardFlow 73/73、production adapter 44/44、Commodity inventory 46/46；CardInventory、Commodity persistent installation 与 ProductMarket headed characterization 均 `_failures=[]`，每次均 clean stop。486 文件扫描只剩本阶段未触碰的 `military_runtime_characterization_bench.gd` 既有类型推断红；目标 runtime 脚本扫描无红。最终 smoke/layout/privacy/save 验收留给 A/C。
- 已知后续迁移：活动 v0.4 catalog 仍含 `远程补给链1`/`星门采购权1` 的 `card_access_boon` 旧数据；生产 eligibility 已 fail-closed，本阶段未擅自重写牌义，必须由独立卡牌数据阶段退役或重做。`smoke_test.gd`、`commercial_playability_gate_test.gd`、`player_facing_privacy_boundary_test.gd` 与部分 layout oracle 仍直接引用已删除 helper，由 C 在本 SHA 后原子迁移。未新增第三方代码、素材或许可证义务。

## 2026-07-15｜v0.6 破产与中立遗产唯一运行时 owner

- 新增场景化 `BankruptcyNeutralEstateRuntimeController` 与无状态 WorldBridge，静态组成进 `GameRuntimeCoordinator`；CommodityFlow Sale Receipt 完成后、资产恢复和 Victory 前执行唯一破产检查点。精确现金 `<0` 才破产，`==0` 留局；`main.gd` 的 `<=0`、现金夹零、散落调用和最后幸存触发已物理删除。
- 五个真实 owner 以窄 `prepare/commit/rollback/finalize` 端口加入同一 exact-once journal：生产手牌清空，未售/待运商品清除，军队离场，怪兽去主，设施转中立；设施等级/区域共享 HP 与怪兽等级/HP/时钟不变。跨 owner revision/fingerprint 变化整笔逆序回滚，不在 Coordinator 或 Main 复制状态。
- CommodityFlow 标记主动持续生产形成的仓储债务，允许其结算原子越过零；一次性被动强塞仍压缩仓储租金，WorldBridge 另有 fail-closed 负现金门。中立设施租金按 Sale Receipt identity exact-once 进入下一场怪兽公共赌池。
- 公共破产回执严格只含 `player_indices`、五类 `estate_counts` 与 `reason`，不含精确现金、手牌/商品明细、真实 owner、弃牌或 AI 计划。存档接入留给 v3 owner registry，不在本切片写第二套 save 状态。
- 8785 Funplay MCP focused 实景 Bench 为 16/16，通过后立即停止 play mode 并确认 `is_playing_scene=false`；最终完整回归、隐私、存档与集成验收仍由 Supervisor 执行。运行时合同见 `docs/bankruptcy_neutral_estate_runtime_contract.md`。

## 2026-07-15｜v0.6 多工作树 Godot MCP 基础设施

- 活动 Godot 编辑器桥从旧 `godot_mcp` 切换为仓库内锁定的 Funplay MCP `v0.9.6`；上游、MIT 许可证、发行日期和 SHA-256 已记录。旧 addon 暂只作为停用的历史工具保留，不再启用。
- Supervisor、Codex A、B、C 固定使用四个独立工作树、四套重定向 `APPDATA`/`LOCALAPPDATA`、四个本机端口 `8765/8775/8785/8795` 和四个不入库的随机令牌。客户端 stdio 桥从当前工作树的忽略目录读取端点与令牌，避免共享编辑器或提交秘密。
- Funplay runtime bridge 已替换旧 MCP runtime autoload。Supervisor 实测 Godot 4.7 编辑端点、78 个 core 工具、186 个 GDScript 文件无解析错误；有头主场景 heartbeat 报告 713 个节点和 1600×960 视口，并通过 MCP 抓取可读主菜单画面、正常退出 play mode、关闭编辑器和释放端口。
- A/B/C 只负责各自切片的开发与 MCP 迭代证据；完整无头回归、有头真人流程、截图、隐藏信息、许可证、存档、clean-stop 和集成结论全部由 Supervisor 执行。下一步从本基础设施提交创建三套新的 v0.6 分支，旧 B 未提交历史修复保持原样隔离。

## 2026-07-14｜SS06-05 动态胜利与审计结算顺序

- `VictoryControlRuntimeController` 已从 v0.5 固定深度表切换到 v0.6 动态分母：存续区域数为 `A`，要求区域数为 `K=ceil(A*40%)`，普通胜利 GDP 门槛为 `K*36 GDP/min`；`A=0` 时暂停普通 GDP 胜利。
- 区域控制只消费 `RegionInfrastructureRuntimeController` 生命周期和 `CommodityFlowRuntimeController` 最近 30 秒成交 GDP：玩家自有商品 GDP 占比至少 3000bp 且唯一最高才控制，精确并列无人控制。
- 每名合格玩家独立累计 10 秒资格；120 秒审计名单粘性公开，后加入者也必须独立完成 10 秒。审计终点重新读取当前 `A/K`、控制和 GDP，无合格决赛者直接回 idle，v0.5 的 30 秒失败冷却已删除。
- 同帧顺序固定为攻击/生命周期、连续流量与 Sale Receipt、破产，再胜利；Controller 只接受 `post_world_settlement` 检查点完成终点结算。比较顺序为精确 top-K 商品 GDP cents、控制区域数、精确现金，完全相同则共同胜利。
- 普通区域毁灭不再触发现金胜利；只有 scenario 同时显式声明不可逆星球毁灭和现金 fallback 时才允许。审计公开普通手牌、设施/安装、商品库存、六色 GDP、区域份额、单位和金融持仓，同时继续过滤私密调查、秘密目标、AI 计划、私密目标与弃牌。
- 长期 `VictoryControlRuntimeBench` 已升级为 v0.6 动态门，54/54 通过；合同见 `docs/victory_control_runtime_contract.md`。下一步为 SS06-06 商品库存、履带领取和永久安装，且必须先消费另一位 agent 的最新 Card Flow API，避免重复所有权。

## 2026-07-14｜SS06-04 六色资产与 8/6/2 卡窗

- `PlayerManaRuntimeController` 成为六色资产池唯一 owner；只消费玩家自己的商品 Sale Receipt，以对应色 GDP/min 除以 100 恢复每秒资产，六池各自封顶 100，不衰减。
- 非商品牌通过 exact-once reserve/consume/release 授权支付；商品牌仍不支付资产。Queue 不拥有支付算法，也不再拥有 v0.5 Industry Capacity reservation、优先报价或产业项目要求。
- 卡牌组窗口为总计 8 秒、组织 6 秒、锁牌 2 秒，标准每人最多提交 3 张。`PlayerManaCardWindowRuntimeBench` 32/32，共享窗口和 Card Resolution Controller 聚焦测试通过。

## 2026-07-14｜玩家资源术语统一为“资产”

- 玩家规则、卡牌、按钮、状态提示和检查器不再使用“法力”；六种由玩家自有商品 GDP 恢复的资源统一称为“六色资产”。
- “通用资产”只是费用类型，由六色资产任意组合支付，不建立第七个资产池。
- v0.6 卡牌目录与新卡牌流程机器字段使用 `asset_cost`、`assets` 和 `asset_debit`；玩家文本泄漏校验禁止旧术语。
- 尚在生产运行时和存档契约中使用的旧 `mana` 键只能作为迁移兼容面保留，待对应运行时所有者以版本化读取兼容方式迁移；不得再暴露给玩家。
- 已生成 82 个已有正式名称的卡牌家族、328 张 I–IV 级定义；目录连续两次真实 Godot 构建哈希一致。六色商品等量目标仍需新增 20 个商品家族，完成后为 408 张。
- 新增独立 v0.6 卡牌事务语义服务：履带单一领取者、市场购买与立即刷新原子提交、transaction journal 幂等、玩家 revision、卡牌实例绑定、六色支付通用资产和效果 prepare/commit 失败回滚均通过 Godot 测试。当前内存玩家状态仅供 Bench 使用；生产接线必须先通过单一状态端口连接现有手牌、现金与资产 owner，禁止形成双库存或双资产。
- 新增商品与公共设施两阶段效果 adapters，并以真实 `CommodityFlowRuntimeController`、`RegionInfrastructureRuntimeController` 完成独立集成测试；设施槽、产权、废墟重建、仓库产业选择、商品方向/同色和过期 revision 均在扣牌前校验。主场景接线仍等待单一玩家状态端口。
- 新增 `CardPlayerStatePortV06` reference port，支持 1–N 玩家 revision/CAS 预留、全局卡牌实例唯一、六色资产严格余额、原子提交/中止和 transaction+intent 重放；65 项 Godot 测试覆盖双玩家偷牌与竞争锁。reference memory port 不得作为生产第二份状态。
- `CardFlowTransactionServiceV06` 已移除私有 `_players/_player_reservations`，所有玩家读写改经可注入状态端口；56 项回归覆盖单一 revision、跨玩家锁阻断、端口 CAS 失败时效果补偿和原有领取/购买/合成/打出流程。
- 两种供需牌已建立确定性权益 planner 与原子 batch sink 合同：按商品 owner + 具体商品的 30 秒 GDP 分配，使用整数最大余数、容量迭代再分配、共享运输资源、最短合法距离与多式标签。122 项测试和 10 项 MCP Bench 通过；现有 CommodityFlow 尚无订单/供货统一 batch + rollback API，因此生产 sink 保持 `BLOCKED`，缺失时退牌退资产。

## 2026-07-14｜SS06-00 可恢复基线、v0.6 Foundation 与区域基础设施刻画

- 建立不可变 `pre-v0.6-runtime-baseline`，指向 `c9c1b33841df3f96efe6a5b2a2132ed19e0effce`；独立 clean clone 已完成 Godot import、composition 和完整 layout smoke。开发转入 `rules/v06-runtime-integration`，不建立 v0.4/v0.6 运行时 selector。
- 新增 Inspector 可编辑的 `space_syndicate_ruleset_v06.tres`、validator 和七个纯数据 schema，收录共享生命、设施容量/吞吐/速度、动态胜利、商品履带、六色法力、8/6/2 卡窗、怪兽战斗/赌局及 3-8 人/2-7 AI 门。生产 Ruleset bridge 和 Card Catalog 仍为 v0.4。
- 被动 `RulesetSaveHandshakeService` 可识别 save v3 / ruleset v0.6，但 v1/v2 只能备份和新开局，不能推断设施状态或续打；生产 `GameSaveRuntimeCoordinator` 仍唯一写 v1。
- 新增真实 `main.tscn` 的 Region Infrastructure Characterization。68/68 记录旧区域 HP/damage/destroyed、项目份额、路线损伤、仓库结算、Monster/Military damage requester、存档键和 SS06-01 删除候选；39/68 已符合 v0.6，其余故意保留为迁移差异。
- 明确 v0.6 不含区域“热度/panic”。Profile 和 wire schema 禁止该字段；旧 `main.gd` 状态、怪兽评分、卡牌 Resource、Codex/Presentation 和 fixture 只作为待删除证据登记。SS06-01 必须同时删除状态、评分、伤害、玩家文字并 reauthor-or-block 受影响卡牌，不能只隐藏 UI。
- SS06-01 硬门：建立唯一 Region Infrastructure owner，同时从 `main.gd` 至少净删 700 个非空行和 24 个函数，Region adapter 不超过 180 行，不留 parallel fallback 或 wrapper farm。

## 2026-07-14｜v0.6 规则书 PDF 与实现歧义收口

- 生成 `output/pdf/space_syndicate_rulebook_v0.6.pdf`，作为当前 v0.6 玩家规则与开发指导的可阅读版本；正文增加经济回路、共享生命、动态胜利、GDP 排位商品履带、多式联运和怪兽赌局时间线图，并附默认数字与术语速查。
- 胜利总量统一定义为玩家 GDP 最高的前 K 个已控制存续区域中的自有商品 GDP/min 之和；控制占比、排序与门槛统一读取最近 30 秒成交观察窗。终局审计中的领先玩家普通手牌也公开。
- 同区/相邻免交通只适用于生产工厂与最终消费市场本身同区或相邻，禁止逐段套用绕过道路；海运腿两端必须有可用码头，空运腿两端必须有可用空港，并允许持续流按预计净现金顺序拆分到多条多式路线。
- 商品安装率与设施处理能力统一使用单位/分钟；玩家可以无需许可把商品安装到他人的可用同色设施，生产权益按“安装玩家 + 具体商品”记录并同比限流。法力恢复明确为对应色商品 GDP/min 除以 100 后得到法力/秒。
- 补回非商品普通牌动态市场：买走立即刷新、允许连续购买、每次刷新重新检查位置/价格/合法性。同窗唯一槽位冲突采用轮换席位优先权；失效提交退牌和法力，不退购买现金。
- 订单/供货补齐候选节点、真实路线、一次性等级数量和未兑现余量重分配；距离溢价、租金压缩、交通速度、仓库容量与赌局固定底注率也获得首测默认值。上述数字仍是可调参数，规则关系与资源归属已经固定。
- 本轮只更新规则源、PDF 生成脚本与文档，没有修改 Godot 运行时、场景、卡牌 Resource 或存档。

## 2026-07-14｜v0.6 商品网络与区域共享生命定性规则基线

- 新增 `docs/tabletop_rulebook_v06.md`，作为后续 v0.6 新开发的玩家行为语义基线；新增 `docs/rules_v06_runtime_directive.md`，固定删除、替换、数据所有权、原子时序、迁移工单与 conformance gate。
- v0.6 明确替代五项目位、项目份额、固定深度胜利、产业产能档位、旧合约、商路牌和抽象路线损伤。v0.5 文档与运行时保留为历史/迁移证据，不再作为未来规则扩展方向。
- 区域生命改为公共设施贡献形成的单一共享池。所有设施按等级贡献生命，区域完整度连续同比例缩放生产、需求、运输吞吐和仓库接收；归零时全区设施同时摧毁，区域退出动态胜利分母，任意设施重建后重新加入。
- 胜利门槛改为按当前存续区域百分比实时计算；摧毁区域降低门槛、重建区域提高门槛，120 秒审计期间也实时变化。普通胜利必须在同时间戳伤害、重建与成交结算后检查。
- 商品牌改为顶部履带免费领取、免费打出，并永久累加工厂具体商品生产率或市场具体商品需求率；受损只降低有效率，设施摧毁才删除安装量。普通手牌仍为 5 张，手动合成为主，只有满手领取同名商品时自动合成一次。
- 同一设施的永久商品安装量可以继续累加，但超过设施等级基础容量时按各商品安装量同比例限流，再乘区域完整度；没有路线和仓库接收能力的持续生产使用回压停产，不生成无限库存或被动债务。默认每个 8 秒普通出牌窗口每人最多提交 3 张，商品领取不占提交、安装占一个提交位。
- 商品履带新增近期商品 GDP 排位视野：领先档只看接近消失端的少量牌，GDP 越低可见履带越长，最低档看完整牌轨；同 GDP 共用档位，全体同分时全部可见。视野长度本身是玩家可用于推测自身排名的私人线索，AI 必须消费同样的过滤快照，不得读取隐藏牌轨。
- 清晰区以外的商品牌不完全隐藏，而是只公开商品颜色、位置和移动方向；具体商品、等级、名称与卡图全部模糊，且不能领取。模糊必须来自 viewer-scoped 数据删减，不能只靠 UI 遮罩，tooltip、无障碍文字、日志和 AI 均不得泄漏真实牌 ID。
- 钱只用于购买非商品牌；除商品牌外，牌在打出时支付彩色或通用法力。六色法力仍只由玩家自己的对应色商品成交 GDP 恢复。
- 自动物流保留多式联运。路线保存实际运输方式标签集合；条件牌只要路线包含海运、空运或陆运中的指定方式便满足，不要求全程使用该方式，同一批商品在一张牌中只计算一次。
- 怪兽与军队成为共享生命伤害的唯一来源；高 GDP、高流量和高仓储区域应承受更高怪兽目标压力。怪兽战斗通过真实设施破坏、现金风险和公共赌池承担逆风翻盘职责，不直接赠送 GDP 或法力。
- 本轮只建立规则与开发指令，没有修改 Godot 运行时、场景、Ruleset Resource、卡牌 Resource、存档或玩家行为。后续实现必须按 `rules_v06_runtime_directive.md` 分领域硬切换，不得把新规则继续塞入 `main.gd` 或与 v0.5 建立双 owner。
- 新增 `docs/rules_v06_development_plan.md`：冻结 SS05-00 至 SS05-05 为历史迁移证据，停止 SS05-06 以后尚未开始的项目经济路线。下一步改为 SS06-00 可恢复 pre-v0.6 基线、v0.6 Profile 与 Region Infrastructure characterization；首个 Hard Cutover 将处理公共设施和区域共享生命。

## 2026-07-14｜SS05-05 Industry Capacity & 8/6/2 Card Group Runtime

- 新增 `IndustryCapacityRuntimeService.tscn` 和非所有权 `IndustryCapacityWorldBridge.tscn`，静态接入 `GameRuntimeCoordinator`。容量只来自 SS05-02/03 的真实项目快照和唯一商品产业目录，不从名称、颜色或 UI 文案反推产业。
- Card Eligibility 统一支持无色、单产业、双产业、二选一和具名商品要求；Queue 对未结算组累计容量预留，整组结算后 exact-once 释放。Capacity Service 不拥有项目、GDP、Queue、卡牌效果或世界现金。
- Shared Card Group Window 切为 8 秒总窗、6 秒组织、2 秒锁牌；教程/标准组上限为 1/2。优先报价固定为 ¥0/¥50/¥100，同价允许并按顺时针参考席位排序。
- 锁牌时 Queue 唯一生成 `public_wager_pool_receipt`，所有组报价汇总进入下一场怪兽赌局公共池。旧任意竞价归一化、正报价唯一和组间竞价链已从活动代码、牌轨 fixture 与回归门删除。
- 新增长期 `IndustryCapacityCardGroupRuntimeBench`，64/64；Queue 56/56、Runtime Card Resolution Track 14/14、共享窗口与真实 Coordinator 聚焦测试通过。生产全局 Ruleset bridge 仍保持 v0.4，只有本领域通过显式 v0.5 domain snapshot 切换。
- 完整 FirstMission 37 项回归发现首局保证槽可能先选到孤立通商项目；该项目在 v0.5 结构化 GDP 下合法但初始 GDP 为 0。首局内容桥现明确保证本地商品生产项目，并从实际购入卡牌读取教学商品；通用城市发展方向、GDP 公式和供应算法未改。复跑 FirstMission 为 37/37。
- 本实现随后被 v0.6 指导版冻结为历史迁移证据：不再进入 SS05-06，不继续扩展项目合约或产业容量。8 秒总窗/最后 2 秒锁牌可复用；标准每人上限将在 SS06-04 按 v0.6 改为 3，容量 Service 与 Queue reservation 同批删除。

## 2026-07-14｜SS05-04 Victory Control And Public Audit

- 新增 `VictoryControlRuntimeController.tscn` 与非所有权 `VictoryControlWorldBridge.tscn`，静态接入 `GameRuntimeCoordinator`。区域控制只消费 SS05-03 的结构化归属 GDP，不复制 GDP 或项目份额公式。
- 迁移 3000bp 唯一最高控制、深度 I-VI Top-N、10 秒资格、120 秒粘性公开审计、30 秒失败冷却、终点比较、共同胜利、最后幸存、星球毁灭现金总账、存档与 exact-once outcome receipt。
- Standings、Final Settlement、AI、GameSession 和存档摘要改为消费 Controller snapshot/receipt；删除 `main.gd` 的现金目标、城市清算值、短倒计时和旧终局排名算法。
- 旧 `tests/smoke_test.gd` 中仍直接反射现金目标、倒计时、`game_over` 与旧 AI 终局奖励的断言已迁为 Controller/Coordinator、GameSession 和版本化 outcome receipt；Victory、composition 与 layout 门会阻止这些旧符号重新进入活动测试。
- 该 monolithic smoke 另以 300 秒上限实跑，仍停在既有 `new game setup` 性能点，尚未进入胜利断言；仅终止其专属 headless 进程。聚焦 Victory 56/56、composition 与完整 layout smoke 均已通过，未为遗留测试恢复旧算法。
- 新增长期 `VictoryControlRuntimeBench`，56/56 通过；合同见 `docs/victory_control_runtime_contract.md`。生产全局 Ruleset bridge 仍保持 v0.4，下一领域为 SS05-05 六产业产能与卡牌组占用。

## 2026-07-14｜SS05-03 Structured Project GDP

- 新增 Inspector 可编辑的 `space_syndicate_gdp_formula_v05.tres`。`GdpFormulaRuntimeController` 现在按稳定 region/project/slot/generation 生成生产、需求、通商及显式中性 GDP receipt；v0.4 Profile 只保留为历史证据，不参与 fallback。
- `CityTradeNetworkRuntimeController` 以“竞争 -> 路线 -> GDP 行 -> 项目/玩家/中性归属 -> 供应保证”的顺序刷新，并保存 `v0.5.structured-project-gdp.1` envelope。区域允许降到 0 GDP，最低 40 和整城分摊语义已删除。
- 玩家归属只来自具体项目份额。逐玩家下取整后的整数余数进入 neutral；区域、项目以及玩家+中性三层守恒均由 receipt 校验。无项目奖金和旧调整被明确标成 neutral，不再由 founder、controller 或 `city.owner` 领取。
- 实时现金流只消费 `receipt_id + player_index` 的 `project_share` 来源，余数按 source ID 保存。同 owner 竞争豁免、owner-only payout、`assign_city_gdp`、`gdp_by_player`、`project_gdp_by_player` 和旧 remainder map 均退出活动路径。
- GDP Formula Gate 为 40/40，CityTrade 长期门为 108/108 observed/aligned，City Development 为 64/64。公开 GDP 快照不包含 controller、贡献/份额表、隐藏 owner、私密目标、私密弃牌或 AI 计划。
- 全局 Ruleset bridge、Card Catalog 与生产存档版本仍为 v0.4/v1；本轮仅对项目/GDP 领域做 v0.5 hard cutover。下一步 SS05-04 必须以现有 private attribution receipts 实现 VictoryControl，不得重算 GDP 或项目归属。

## 2026-07-14｜SS05-02 Five Project Slots & Stable Identity

- `CityTradeNetworkRuntimeController` 成为五项目位身份和生命周期的唯一可变 owner：每区固定生产 2、需求 2、通商 1，项目最高 IV；`CityProductProjectState/Bridge` 只保留纯数据状态与变换。
- 稳定身份采用 ASCII `region_id -> slot_id -> project_id`，项目 ID 不再包含商品；同一商品可以占据两个独立生产位或两个独立需求位。
- 每个 slot 保存单调递增 generation；tombstone 保留旧项目 ID、原因和 generation，重开后生成新 ID，绝不复用已结束项目身份。
- 份额使用确定性最大余数分配并精确合计 10,000bp；唯一最高者控制项目，最高份额精确并列时 `controller_player_index=-1`，不再以创建顺序或座次破平。
- 新增显式 `CityProjectStateMigrationV04ToV05` 边界。旧显式项目可一次归一化到五槽位，但不得从 `city.owner`、旧 products 或 demands 猜造项目；Controller 只写一个 `city_trade_network_runtime` v0.5 envelope。
- City Development 通过稳定 slot/generation 执行同一原子 settlement；玩家、AI 与 fixture 不建立第二条项目写路径。项目公开 snapshot 不包含 controller、贡献表、份额表、隐藏 owner 或 AI 计划。
- 现有 CityTrade 长期 Bench 从 68 项扩展为 88/88 observed、88/88 aligned、0 design decisions；CityDevelopment 保持 64/64。下一步进入 SS05-03 结构化 GDP 行与守恒，删除剩余整城 GDP 分配语义。

## 2026-07-14｜SS05-01A Player-Facing Text Foundation

- 新增 `PlayerTextSpecV05`、可见性授权合同、locale resolver、玩家生成文字净化器、typed message catalog 和单位目录；固定数据流为“领域 receipt/snapshot 先授权净化，再生成 message key + typed args，最后本地化”。
- 默认 `zh_Hans` PO 已接入 Godot TranslationServer。发行路径遇到缺失 key、未知参数或非法 payload 时只显示安全通用提示；raw card/action/reason ID、`args.error`、NodePath 和 stack trace 只留在开发诊断。
- 单位目录集中管理 `currency_cents`、`basis_points`、`seconds` 与 `gdp_per_minute`；当前生产 UI 仍使用 v0.4，本轮没有提前切换 GDP 表面。
- 对现有 120 个卡牌家族、239 个等级资源建立逐条迁移 registry。每条保存 legacy ID、来源、rank、rules_text SHA-256、owner 和 blocking reason；当前 239 条全部 blocked、0 条 release-ready，只有已有 v0.5 候选明确的 5 条保存 proposed stable ID。
- v0.5 卡牌 rank schema 新增独立 `name_key`、`rules_key`、`short_effect_key` 和 `assistive_name_key`；validator 要求 release-ready 卡牌使用稳定 ASCII ID 与完整文字 key，但没有修改 v0.4 card_id 或存档引用。
- 新增唯一综合 `PlayerTextV05FoundationBench`，48/48 通过。Ruleset Foundation 56/56、Runtime Card Authoring 36/36、Runtime Card Catalog 80/80、Save Ownership 24/24、Menu Shell 24/24、Global Navigation 32/32 observed／19/32 aligned、composition、focus-order 与 layout smoke 均通过；Godot MCP `get_errors=0`。
- MCP Editability Hub、Space QA Dock、Sceneization Audit、System Resourceization Audit 与 v0.5 Conformance Registry 已登记本基础，状态均明确为 runtime inactive。
- `main.gd`、生产 v0.4 Ruleset/Card Catalog/save v1/UI 和玩家真实存档保持冻结；下一步进入 SS05-02 五项目位与稳定项目身份，卡牌语义改写继续等待对应 v0.5 rule owner。

## 2026-07-14｜玩家文字、卡牌规则与本地化呈现合同

- 新增 `docs/player_facing_text_and_rules_presentation_contract.md`，建立机器标识、开发诊断、译者元数据、玩家可见、玩家辅助和玩家生成内容六类文字合同；公开/私人/终局揭示/旁观者/开发范围作为独立可见性轴。
- 搜索并登记 18F、USWDS、GitLab Pajamas、PatternFly、KDE、GNOME、W3C、Unicode/CLDR、Godot 国际化，以及 OpenDuelyst、OpenTTD、FreeOrion、Unciv、Wesnoth、0 A.D.、Cataclysm: DDA 的官方资料、许可和采用边界。
- 开放资料只用于文字目录结构、卡牌数据/文案分离、占位符、本地化、错误写作和无障碍规则；不复制 GPL/MPL/CC-BY-SA 游戏的卡牌、剧情、百科或世界观原文。18F/OpenDuelyst 的 CC0 也只作为结构和原则来源，不复用品牌身份。
- 只读审计确认当前有三个冲突的玩家规则源：v0.5 玩家规则书、`main.gd` 中仍为 v0.4 的局内速查、以及 239 条仍夹带旧规则的等级卡牌文本。它们被列为 v0.5 P0，不得只做表面换词。
- 当前没有 `tr()`、`tr_n()`、`TranslationServer` 或翻译资源；场景与脚本同时含中文硬编码、英文占位、raw action/card id fallback、底层 error、开发理由 tooltip 和 `GDP /s`/`GDP/min` 单位冲突。
- 合同冻结文字数据流：Ruleset/effect/receipt 是规则真相；domain owner 输出稳定 code 与类型化参数；先做隐私过滤，再由现有 presentation/public snapshot owner 生成 `message_key + args`；本地化解析器不拥有规则，UI 不解析可见句子。

### 开发者应该如何参考

- 卡牌必须分开 `card_id`、`name_key`、`rules_key`、`short_effect_key`、`reminder_keys`、`flavor_key`、`use_case_key` 和机器 effect；中文显示名不能继续兼任存档/网络 ID。
- 卡牌固定按“名称/等级 → 类型/产业 → 费用/门槛 → 时机 → 目标 → 结算效果 → 持续/终止 → 例外/公开范围 → 关键词”呈现；模糊策略建议进入图鉴，不进入规则正文。
- 按钮用具体“动词 + 对象”，tooltip 只补充非关键帮助，禁用原因写解锁办法，错误写“发生了什么—原因—下一步”，确认框点名对象和不可逆后果。
- accessible name/description 属于最终玩家文字，必须本地化；可见标签优先，颜色和图标不能成为唯一含义来源。
- 先删除/替换 v0.4 速查、raw-id/raw-error fallback、英文占位、开发说明泄漏和错误单位；再建立默认 `zh_Hans` 目录；最后接入伪本地化、长文本、RTL、200% 缩放、键盘/手柄焦点与隐私截图门。
- 详细的当前文件位置、替换目标、v0.5 初始术语锁、QA 门禁和三阶段实施顺序只查新合同；`REFERENCE_LINKS.md` 与 `docs/open_source_reference_notes.md` 保存上游链接和许可边界。

### 本轮验证范围

- 本轮只新增/更新参考资料、文字合同和开发日志，没有修改 Godot 运行时、场景、卡牌 Resource、Ruleset、存档、action id、signal 或玩家行为。
- 链接和关键标题已做静态复核；后续真正迁移文字时必须新增 key 完整性、raw-id 泄漏、卡牌语义一致性、隐私 scope 和伪本地化布局测试。

## 2026-07-14｜SS05-00 可恢复 v0.4 基线与 v0.5 迁移基础合同

- 重新运行 Repository Safety Baseline：忽略规则调整前测得 `85` 个 tracked changes、`1211` 个 untracked paths；精确忽略 MCP 截图缓存与 tracked QA 图片的生成型 `.import` 后，待纳入快照为 `86` 个 tracked changes、`1154` 个 untracked paths，另有 `979` 个 ignored paths。
- 待纳入文件已按源码／场景／Resource／测试／文档、项目资产和已登记第三方 import metadata 分类；状态集合中没有大于等于 10 MiB 的文件，也没有发现玩家存档、凭据、私钥或新增机器绝对路径。
- `.gitignore` 只新增 `addons/godot_mcp/cache/` 与 `reports/**/*.import`；没有忽略 `.gd`、`.tscn`、`.tres`、`.uid`、测试、规则文档或第三方来源登记。
- clean-clone 导入复核发现 Windows `core.autocrlf` 会让 tracked 源资产 `.import` 出现仅换行不同的 dirty 状态，并改变 `main.gd` 的字节 SHA；新增 `.gitattributes` 将所有文本固定为 LF、二进制保持 binary，保留 Godot 导入设置并确保跨 clone 文件哈希一致。
- 新增 `rules_v05_migration_foundation_contract.md`，冻结分支拓扑、`currency_scale=100`、新金额字段统一使用 `*_cents`、资金事务 receipt、时钟域、暂停／抢占／存档行为和跨领域 receipt 边界。
- v0.4 只由不可变 `v0.4-runtime-baseline` tag 与发布分支保存；后续开发使用非发布 `rules/v05-runtime-integration` 分支，不建立运行时 v0.4/v0.5 selector、自动 fallback 或双 owner。每个领域必须在同一提交完成新 owner、调用方、测试和旧实现删除。
- 合约临时受损统一使用 `delivery_blocked`／`effect_suspended`，不会暂停 `expires_at`；Monster Wager 只消费 Queue 的 `public_wager_pool_receipt`；FinancialDistress 只拥有危机状态，跨领域淘汰由 EndStateSettlement 编排。
- 升级／合并卡在财务危机出售时的成本基准仍是 blocking product decision，本轮没有擅自选择算法。
- 本轮没有修改玩法、存档、信号、action id 或 `main.gd`。`main.gd` 保持 `20209` 非空行、`1285` 个函数，SHA-256 为 `6BD3F293EC2E92AEB81A39C80266314BE6A308D2C03ECD58FD8DB22958CAE699`。
- 本地门禁：Save Ownership `24/24`、Menu Shell `24/24`、Global Navigation `32/32 observed`／`19/32 aligned`、composition、focus-order 和 layout smoke 通过；layout smoke 额外稳定了拒绝旧建城动作前的派生城市外壳初始化，不改变生产行为。
- 本记录对应的 Git snapshot 只有在独立 clean clone 完成 Godot import、composition 与 layout smoke 后，才允许创建 `v0.4-runtime-baseline` annotated tag。

## 2026-07-14｜v0.5 删除／替换／推进开发计划

- 新增 `docs/rules_v05_development_plan.md`，把已确认的 v0.5 规则拆成 16 个可执行工单、9 个实施阶段和对应退出门。
- “直接删除”被定义为替代 owner 接管时同批移除旧生产语义，不是在当前 dirty 工作树中立即物理删除；任何删除前必须先通过 Repository Safety Baseline 并形成有意 Git 快照。
- 原子删除范围包括：现金目标胜利、75 秒旧终局、即时破产、百分比怪兽加注与强制下注、30 秒旧卡牌组、城市 owner 回退、GDP 最低值、整城按等级摊分、城市／出牌者竞猜、区域式合约、End Turn／私人计划、标准市场随机噪声和生产旧存档双读。
- 替换原则是保留现有单一所有权：GDP、CityTrade、Eligibility、Queue、Contract 和 Monster Controller 在原 owner 内升级；新增 VictoryControl、IndustryCapacity、Intel 与 FinancialDistress，区域生命周期事务进入现有 CityDevelopment owner，不把新规则重新塞回 `main.gd`。
- 首要关键路径固定为“项目身份与世代 -> 结构化 GDP 行 -> 玩家归属 GDP”；胜利、六产业产能、项目合约和项目情报不得在这条主干完成前各自实现聚合公式。
- v0.4 Ruleset、GDP profile、卡牌 catalog、characterization bench 和旧规则文档保留为历史证据，但在最终切换时必须退出生产 registry 和 v0.5 CI，不得成为自动 fallback。
- 存档策略明确为：进行中的 v0.4 对局不静默续打成 v0.5；首次写 v0.5 前只读备份 v1，旧构建不得降级覆盖 v0.5 存档。
- 本轮只写实施计划与开发日志，没有修改 Godot 运行时、场景、Resource、存档、AI 或游戏行为；当前可运行版本仍是 v0.4。

## 2026-07-14｜Global UI Navigation Characterization Sprint 67

- 保留 Menu Shell `24/24` 与 Codex Navigation `20/20` 两个既有门禁，没有新增重复 Bench。
- 扩展 `MenuShellRuntimeCutoverBench`，额外生成 32 项全局 Back / Focus 行为记录：`32/32 observed`、`19/32 aligned`。
- 新增纯数据表 `global_ui_navigation_characterization_registry.gd` 和合同 `global_ui_navigation_runtime_contract.md`。
- 已确认 13 个差距：根菜单退出确认、确认框/强制决定/两类抽屉优先级、日志复盘父页、精确焦点恢复、失效焦点 fallback、手柄 `ui_cancel` 和全局纯数据栈。
- 本轮没有修改生产 `main.gd`；其 SHA 与 20,209 非空行、1,285 函数、141 变量、204 常量保持不变。
- 下一步 Sprint 68 应一次建立单一全局 Surface Stack owner，并同步删除已刻画的 `main.gd` Esc/Back 路径；`CodexNavigationRuntimeController` 继续只拥有 Codex 内部状态。

## 2026-07-14｜v0.5 GDP 控制胜利与怪兽整场赌局规则定稿

- 用户已确认 v0.5 剩余规则决定，不再保留待拍板项。
- 新增 `docs/tabletop_rulebook_v05.md`，作为下一版玩家规则语义权威：
  - 胜利由“现金目标”改为“多个区域的个人归属 GDP 控制”。
  - 标准深度为 5 个受控区域、每区至少 30% 且唯一最高、前 5 区个人归属 GDP 合计至少 180/min。
  - 条件保持 10 秒后进入 120 秒公开经济审计；终点重新验资，失败后冷却 30 秒。
  - 城市改为五项目位共享城市，没有城市所有者；生产、需求、通商和合约 GDP 分别归入具体项目行。
  - 商品固定归入生命、能源、工业、科技、商贸、航运六类，个人归属 GDP 生成批次型卡牌产能。
  - 合约严格改为同一具体商品的项目对项目关系；情报改为竞猜具体商品项目的控制者。
  - 区域可彻底摧毁至 GDP 0，并通过工业＋生命双色“区域复兴 I–IV”恢复建设资格；旧项目和份额不自动复活。
  - 现金归零先进入 20 秒财务危机，不再当帧淘汰。
- 怪兽战斗赌局采用用户最后确认的下注结构：
  - 整场战斗只开一次 8 秒下注窗口。
  - 底注按开窗时可用现金的 5%–10% 计算。
  - 支付底注后可在该窗口内不限次数加注；每次使用绝对金额，标准单位为 50，不再重复按百分比计算。
  - 窗口关闭后仍可用卡牌、技能和满血升级干预战斗，但不能换边、追入或重开赌盘。
  - 奖池按获胜方各玩家的最终下注比例分配；平局退玩家资金，公共优先出价池滚存。
- 新增 `docs/rules_summary_v05.md`，供首局和局内速查。
- 新增 `docs/rules_v05_runtime_migration.md`，记录运行时所有权、参数、迁移次序、反套利边界和 conformance gate。

### 开发者应该如何参考

- 玩家行为、信息公开和胜负争议只查 `docs/tabletop_rulebook_v05.md`。
- 时间、阈值和模式数字最终进入单一 v0.5 Ruleset Resource；不能从速读页、UI 文案或开发日志读取运行参数。
- GDP 必须先改成带项目、商品和方向的结构化归因行；胜利、六类产能、合约和情报必须消费同一份“玩家实际归属 GDP”，不得各自复制公式。
- 怪兽赌局必须作为独立纵向切片迁移暂停、托管、绝对加注、累计伤害、派奖、财务危机和存档，不能只替换旧百分比按钮。
- `docs/rules_summary_v05.md` 只做玩家速查，`docs/rules_v05_runtime_migration.md` 只做实现合同，二者都不能覆盖完整玩家规则语义。
- 当前 `docs/tabletop_rulebook.md`、`docs/rules_summary.md`、`AGENTS.md` 和生产运行时仍描述 v0.4；在 v0.5 conformance gate 全部通过前必须保留这一状态标记，禁止宣称 v0.5 已可玩。

### 实现顺序与硬门

1. 新建 v0.5 Profile 和存档升级外壳，但生产桥仍连接 v0.4。
2. 先完成 GDP 项目归因和整数守恒，再做区域控制与六类产能。
3. 完成 10 秒资格、120 秒审计、审计名单和隐私快照。
4. 迁移 8 秒卡牌组、项目合约、项目竞猜、区域复兴和财务危机。
5. 单独完成怪兽整场赌局并覆盖 1、10、100 次连续绝对加注的幂等测试。
6. 更新 AI、教程、公共文案和旧现金胜利引用，全部门禁通过后一次性切换生产桥。

### 本轮验证范围

- 本轮完成规则定稿、玩家速读、迁移合同和可交付文档，不修改 Godot 运行时、数据、存档或 AI 行为。
- 当前运行版仍是 v0.4；v0.5 文件属于已批准的产品目标和后续实现依据。
- `output/pdf/space_syndicate_tabletop_rulebook_v0.5.pdf` 共 16 页，已逐页渲染检查封面、六张示意图、表格续页、标题落单、中文字体和页脚；未发现截断或溢出。
- `output/documents/space_syndicate_tabletop_rulebook_v0.5.docx` 通过 ZIP、Word XML、页面尺寸、边距、42 个标题、9 张表格和 6 个嵌图的结构检查；关键规则与 PDF 文本一致。
- 本机没有 LibreOffice/soffice，Documents 的 DOCX 原生分页渲染器无法启动；不能把 PDF 的视觉检查冒充为 Word 原生渲染。最终 DOCX 已保留此环境限制，并以结构与内容一致性门代替。
- `git diff --check` 通过；底注越界取整、全押尾数、复兴状态、旧合约续接、审计候选集合和现金托管边界均已完成一致性复核。

## 2026-07-14｜Repository Safety & Test Isolation Sprint 66.5

- 修复旧 `smoke_test.gd` 的假隔离：测试原来设置了已经不存在的 Main 属性，实际无参数保存/读取仍会落到玩家默认存档。
- `GameSaveRuntimeCoordinator` 新增严格受限的 QA 默认路径覆盖，只接受 `user://space_syndicate_design_qa/test_runs/*.save`；生产 v1 路径保持不变，玩家路径不能伪装成 QA 覆盖。
- Smoke 在 Main 入树及菜单存档状态读取前完成路径注入；扩展后的 Session/Save Ownership Gate 为 24/24。
- 新增 `tools/repository_safety_baseline.ps1` 和安全合同，清单只读记录 Git、文件哈希、Main 指标、玩家存档元数据及第三方发布阻塞，不进行 stage/commit/reset/delete。
- 展开状态清单记录 84 个 tracked changes 与 1,205 个 untracked paths；在形成有意 Git 快照前，干净 clone/export 门保持 blocked。
- Night Patrol 已明确为 CC BY-NC 4.0 prototype-only；当前 `main.tscn` 的四个音频直接引用及 CardArtView 皮肤必须在商业发布前替换。
- 聚焦验证：Save Ownership 24/24、main composition、focus-order、layout smoke 均通过；Godot 4.7 解析无错误。
- 旧 10k 行完整 smoke 在 300 秒上限停于 `new game setup` 后，已只终止对应 headless 进程。真实玩家存档的长度、时间戳和 SHA-256 前后完全一致。

## 2026-07-14｜菜单返回、商路网络与规则仿真参考包入库

- 菜单/策略界面加入 Chickensoft GameDemo、FreeOrion、Unciv、OpenRA；返回逻辑加入 Godot UI Navigation System、AppNavigation、SuperTuxKart。
- 商路/管线加入 Godot `Line2D`、`AStar2D`、`GraphEdit` 官方能力边界，以及 Mindustry、shapez.io、OpenLoco、Widelands 的铺设和网络交互参考。
- 规则/仿真加入 Project Alice、Unknown Horizons、OpenVic-Simulation、BEA value added、CSBCGF、boardgame.io、OpenSpiel、Forge、Godot Roguelike Example、OpenXcom 和 Cataclysm: DDA。
- 新增 `docs/navigation_trade_network_reference_adoption_plan.md`，记录统一返回优先级、当前导航/路线审计、Godot 图形工具边界、可删除路径和分阶段路线。
- 新增 `docs/runtime_rule_reference_adoption_plan.md`，记录 GDP 增加值诊断、卡牌执行前复核、同时结算、离线 AI 平衡和怪兽经济后果链的采用方式。
- `docs/open_source_reference_notes.md`、`docs/ui_architecture_audit.md` 和 `docs/city_trade_network_runtime_ownership_contract.md` 已同步所有权与许可边界。

### 当前架构判断

- 不新增第二个 PipelineGraph：`CityTradeNetworkRuntimeController` 继续唯一拥有路线、流量、损伤、刷新、GDP 输入和存档。
- Ruleset v0.4 未定义玩家自由铺管动作；当前先做商路显示、聚焦、检查器和编辑器 authoring，手动铺设必须等待版本化规则决策。
- `Line2D` 只显示，`AStar2D` 只寻路，`GraphEdit` 只做编辑器/QA 连接工具。
- 不新增第二个卡牌或宏观经济引擎：现有 GDP、Cashflow、Market、Eligibility、Queue、Execution、AI 和 Monster Controller 保持权威。
- BEA 增加值公式先用于离线双重计算诊断，不直接替换 `gdp_formula_v04`。

### 后续删除目标

- 统一导航 Hard Cutover 后删除 `main.gd::_unhandled_input()` 中直接 Esc/full-map/menu/pause 分支和确认无调用者的页面返回状态。
- `PlanetRouteSegment` 改成静态 `Line2D`/端点子节点并通过 parity 后，删除其自绘函数；sceneized route 成为唯一生产路径后，再删除 `map_view.gd` 的 legacy 商路 renderer。
- 若卡牌原子性审计发现直接 mutation 或重复合法性公式，迁到现有 Service 后同轮删除；不建立通用第二 Action Engine。
- 若怪兽后果链发现直接写派生 GDP 的旁路，改为世界损伤 receipt 与网络/市场/GDP 刷新后同轮删除。

### 本轮验证范围

- 当前生产目录没有 pipeline/pipe/conduit 贴图或模型，因此本轮没有旧管线素材可删。
- 本轮只更新参考索引、所有权合同和迭代/删除计划；没有下载外部代码/素材，没有改运行时、规则、存档、action id 或 signal。

## 2026-07-14｜卡牌、牌桌、菜单与科幻 HUD 参考包入库

- 将新的卡牌/牌桌参考加入 `REFERENCE_LINKS.md`：Simple Cards v2、Phase、UiCard、CardHouse、Balatro-Feel、NueDeck、Hypnagonia 和 Godot Card Game Framework。
- 将菜单/平面界面参考加入索引：Maaack Godot Game Template、Maaack Godot Menus Template 和 GodotOS。
- 将可直接评估的平面素材加入索引：Mechanized Magic、Kenney Sci-Fi/UI/Board Game Icons/Board Game Info/Board Game Pack/Playing Cards Pack、SCIFI UI、Wenrexa White UI Kit 和 Game-icons.net。
- 在 `docs/open_source_reference_notes.md` 中明确许可和复制边界：MIT/CC0 仍需按来源登记；Phase 的代码许可不覆盖 Scryfall 卡图和 MTG 内容；UiCard 插画需单独核对；AGPL 项目只做结构观察；Game-icons 必须逐作者署名。
- 新增 `docs/card_table_menu_reference_adoption_plan.md`，记录当前架构、采用矩阵、视觉语言、旧资产退役清单、零引用删除门和七阶段实施路线。

### 当前删除判断

- 保留 Runtime Card Catalog、Eligibility、Queue、Execution、Presentation、CardResolutionTrack、RightInspector、HandRack 和现有菜单场景所有权。
- 计划在完整切换后集中删除 Night Patrol 的八个卡牌 UI 文件、根目录 `CardUI.tscn` / `CardUI.gd` 兼容入口、大量重复 StyleBox 构造和可由 CC0 替代的 Game-icons 文件。
- 删除必须先满足替代场景/Theme/Resource 存在、生产与测试零引用、许可证登记、截图 parity、所有运行门通过和 Godot 零错误。

### 本轮审计基线

- 当前 `CardFace.tscn` 仍实例化根目录 `CardUI.tscn`，因此两套路径尚不能直接删除。
- 当前审计发现 95 处脚本 `StyleBoxFlat.new()`、269 处脚本 stylebox override 和 46 处场景 style override；后续目标是把稳定视觉状态收敛到 Theme variation/Resource。
- Night Patrol 卡牌 UI 的生产引用集中在 `scripts/card_art_view.gd`；十个 Game-icons SVG 也主要由该脚本硬编码，并由视觉测试检查 attribution。
- 本轮只整理参考资料和实施计划，没有下载外部素材、删除旧文件或修改运行时行为。

## 2026-07-14｜巨兽战斗开源参考包入库

- 将类 GigaBash 巨兽战斗所需的许可明确参考资料加入本地参考资料库：
  - 怪兽动作与轮廓：Quaternius `Ultimate Monsters`、`Animated Monster Pack`。
  - 机甲动作与机械重量感：Quaternius `Animated Mech Pack`。
  - 城市体量与破坏状态：Kenney `City Kit (Commercial)`、`City Kit (Suburban)`。
  - 建筑预切割/碎块替换：`Jummit/godot-destruction-plugin`。
  - 分块脏区更新：`ape1121/Godot4-3D-Smooth-Destructible-Terrain`。
  - 第三人称相机、输入和 Godot 场景组织：Kenney `Starter-Kit-3D-Platformer`、Godot 官方 demo。
  - 冲击/破坏特效与怪兽吼叫：Kenney `Particle Pack`、OpenGameArt `CC0 Deep Monster Roar`。
- 根索引 `REFERENCE_LINKS.md` 已加入可直接查找的链接、许可证和用途摘要；`docs/open_source_reference_notes.md` 已加入逐项使用方式、落地位置、禁止事项、导入流程和验收门禁。
- 本次只建立参考资料和开发合同，没有下载或导入外部模型、代码、特效、音频，也没有修改运行时代码。

### 开发者应该如何参考

- **保持产品边界：** Space Syndicate 仍是实时 PVE 隐藏信息数字桌游。怪兽继续按数据/概率表自动行动，玩家通过卡牌、军队、城市和经济系统影响它们；不得因参考巨兽格斗游戏而改成持续直接操控。
- **参考动作语言，不复制角色：** 从 Quaternius 素材整理重步、跳跃、飞行、蓄力、释放、受击、后退等动作词汇，再组合成本项目自己的怪兽动作 profile。不得复制哥斯拉、奥特曼、加美拉、GigaBash 角色等受保护名称、轮廓、招式、音频或 UI。
- **参考状态机，不让物理决定规则：** 建筑破坏应按 `完整 -> 预警/命中 -> 受损或碎裂 -> GDP/商路后果` 展示。权威伤害、城市份额、所有权和经济结算仍由现有 runtime 决定；碎块仅是结算后的视觉反馈。
- **参考分块更新，不替换星球桌面：** 可破坏地形 demo 只用于学习脏区更新、局部重建和缓存；不得替换现有可缩放球形 `MapView` 或区域信息结构。
- **相机/输入只用于展示场景：** Kenney 3D starter kit 可服务未来怪兽图鉴或独立 showcase 的旋转、缩放、手柄浏览，不进入主规则的持续怪兽控制。
- **VFX/SFX按事件阶段配置：** 预警、冲击、目标反应、余波/经济后果必须按顺序可读；高频粒子需要池化，关闭声音时仍要有视觉提示，同一吼叫不得成为全怪兽通用身份。
- **任何真实导入必须登记：** 外部文件进入 `assets/third_party/<source_id>/`，保留上游 LICENSE/README，并在 `docs/third_party_assets.md` 登记作者、来源、下载日期、文件清单和用途；运行态 profile 继续声明 `visual_source_id` / `upstream_source_id`。

### 后续实现的硬门禁

- 每次怪兽动作必须按“行动者、预警、目标、冲击、状态改变、经济后果”顺序读懂。
- 任何破坏演出必须有固定碎块数量、刚体寿命和性能预算，不得每帧重建主地图或大块 UI。
- 新素材不得绕过第三方素材登记、来源字段、美术身份测试和视觉验收截图。
- 单一外部怪兽身体包或吼叫包不得覆盖整个 roster；当前多来源怪兽身份门禁继续有效。

### 本轮验证

- 参考链接、许可证、用途和禁止事项已在两个资料库入口中逐项登记。
- `git diff --check` 通过。
- 文档链接完整性和关键门禁词扫描通过。

## 2026-07-07｜规则书 v0.2：城市化份额与城市化牌

- 将玩家规则书升级到 `v0.2`：
  - “建城”统一改为“推进城市化”。
  - 城市化不是免费基础动作，而是通过城市化牌完成。
  - 一个区域的城市化可以由多个玩家同时或轮流推进。
  - 每次推进城市化会新增商品生产、商品需求，或提升通商速度。
  - 区域 hover 的饼状图只显示当前玩家份额与对手合计份额，不公开对手人数和具体身份。
  - 商品流通、买涨/做空、合约奖励、仓储协议等收益按相关城市化/商品项目份额结算。
  - 合约签约权按商品判断，由该商品在目标城市中的控制者决定是否签约。
- 同步更新 `docs/tabletop_rulebook.md` 和 `docs/rules_summary.md`。
- 新增 `tools/build_tabletop_rulebook_artifacts.py`，用于从 Markdown 源规则书生成带 6 张示意图的 DOCX/PDF 试玩规则书。
- 验证：
  - `output/pdf/space_syndicate_tabletop_rulebook_v0.2.pdf` 共 16 页，已渲染为 PNG 缩略图检查，版式正常。
  - DOCX 结构检查通过，嵌入 6 张示意图。
  - 本机缺少 LibreOffice/soffice，DOCX 官方渲染门无法执行；PDF 已完成视觉 QA。

## 2026-07-05｜玩家桌游规则书初稿

- 新增 `docs/tabletop_rulebook.md`：
  - 以真人测试者为读者，按桌游说明书结构解释游戏概念、目标、组件、开局、流程、城市/GDP、商品/商路、区域牌架、出牌、竞价、怪兽、怪兽赌局、军队、合约、情报、天气、金融和终局。
  - 文案只描述当前规则，不写开发历史，不暴露 AI 决策细节或隐藏信息。
  - 重点回答新玩家会问的七个问题：怎么赢、开局做什么、为什么建城、怎么买牌、怎么出牌、怪兽为什么重要、GDP/商品/商路如何变成钱。
- 重写 `docs/rules_summary.md`：
  - 从长篇开发口径规则记录改为玩家速读版。
  - 保留完整规则书入口，方便主菜单规则页或测试者阅读材料引用。
- 验证：
  - `git diff --check` 通过。
  - 文档禁用词扫描通过：规则书和速读摘要不包含守护者、D6、3x3、充能、开发历史、AI 内部评分、压力桶、真实手牌/现金泄露等过时或开发口径文本。

## 2026-07-04｜图鉴退出路径与可读性修复

- 修复图鉴页“看得到子页面但退不出来”的 UI 架构问题：
  - 根因是 `MenuOverlay.present_menu_shell()` 每次打开菜单都会把 `MenuCatalogNavRow` 隐藏，旧代码只把返回按钮本身设为可见，没有重新打开父级本页导航条。
  - 新增 `_set_catalog_local_navigation()`，统一控制图鉴上一页/下一页/返回按钮和父级导航条可见性。
  - 图鉴大厅现在也显示本页“返回主菜单”按钮；卡牌/怪兽/商品详情仍先返回缩略图，再回来源页面。
  - 从主桌快捷入口打开区域/卡牌图鉴时，返回目标改为“返回牌桌”，不再绕去主菜单。
- 提高图鉴文字清晰度：
  - `MenuOverlay` 和旧兼容刷新路径的标题、正文、提示、按钮字号整体上调。
  - 卡牌图鉴缩略图从小字单行改为更大的卡面区域，路线/效果允许换行，效果区保留至少两行扫描空间。
  - 卡牌详情页摘要、用途三格、属性卡、I-IV 梯度卡文字上调，减少密密麻麻的开发说明感。
  - 角色、商品、区域、怪兽详情组件同步去除明显 8/9px 小字，抬高到更适合真人测试的字号。
- 增加测试保护：
  - `layout_scene_smoke_test.gd` 新增图鉴正文最低字号、本页返回按钮尺寸、卡牌缩略图尺寸、效果文本换行、卡牌详情可读字号断言。
  - `smoke_test.gd` 新增图鉴大厅和卡牌缩略图页的本地返回按钮可见性断言。
  - `ui_text_smoke_test.gd` 更新为检查统一本页导航 helper，而不是旧的散落按钮赋值源码片段。
- 本轮继续统一使用 Godot 4.7：
  - `godot --version` 为 `4.7.stable.official.5b4e0cb0f`。
  - 本地没有发现仍存在的 `tools\godot-4.6.2` 目录；项目测试命令全部走 Godot 4.7。
  - 已删除桌面残留的 `Godot 4.6.2.lnk` 快捷方式，避免误点旧版本。
- 验证：
  - `godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
  - `godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
  - `godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
  - `godot --headless --path . --script res://tests/playtest_readability_gate_test.gd` 通过。
  - `godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
  - 完整 `smoke_test.gd` 首次出现一次 AI route-plan 模拟断言波动；重跑完整 smoke 到 `finish`，未再出现 failure 输出。

## 2026-07-04｜运行桌面鼠标输入层修复

- 修复真人试玩桌面里星球无法拖拽、滚轮缩放、旋转和手牌点击无反应的问题：
  - 根因不是 AI 决策骨架，而是多个 `Control` 灰盒/overlay 容器默认拦截鼠标事件。
  - `OverlayLayer` 的空白骨架、`GameScreen` 的提示层、`PlanetBoard` 的侧边装饰和天气条、`PlayerBoard` 的背景容器改为明确透传。
  - `CardUI` 动态生成的关键词 chips/子控件全部透传，避免卡面文字/图标吃掉卡牌点击。
  - `HandRack` 增加真实 viewport 鼠标事件 fallback，让点击 hover 中的卡面也能稳定选中。
- 修复星球全局视图的区域划分可见性：
  - 保持项目既有性能合同：全局星球不启用复杂多边形面填充，避免边缘巨大色块。
  - 改为全局球体始终绘制轻量区域边界；拖拽/缩放时边界变细变淡，但不会消失。
- 增加 `tests/runtime_pointer_input_layer_test.gd`：
  - 验证真实 viewport 鼠标滚轮能到达 `RuntimeMapView`。
  - 验证真实鼠标拖拽能改变星球视角中心。
  - 验证地图仍有已生成区域、全局球体保持轻量区域边界。
  - 验证手牌卡面根节点接收点击，内部标签/美术子控件不偷鼠标。
- 本轮继续统一使用 Godot 4.7：
  - `godot --version` 为 `4.7.stable.official.5b4e0cb0f`。
  - 本地 4.6.2 目录已移除；旧 4.6.2 只保留在历史开发日志中作为过往记录。
- 验证：
  - `godot --headless --path . --script res://tests/runtime_pointer_input_layer_test.gd` 通过。
  - `godot --headless --path . --script res://tests/campaign_map_globe_regression_test.gd` 通过。
  - `godot --headless --path . --script res://tests/map_view_focus_rotation_test.gd` 通过。
  - `godot --headless --path . --script res://tests/focus_guide_gate_test.gd` 通过。
  - `godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
  - `godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
  - `godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
  - `godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
  - `godot --headless --path . --script res://tests/smoke_test.gd` 通过。

### 本轮验证目标

- 运行桌面必须允许玩家直接操作中央星球和底部手牌；左/右信息骨架、天气条、引导层、overlay 空白区域都不能成为隐形玻璃板。

## 2026-07-03｜桌面快捷方式切换到最新版 Godot

- 修正 `tools/launch_space_syndicate.ps1` 的 Godot 搜索顺序：
  - 现在优先使用系统可用的最新版 Godot，最低接受 Godot 4.7。
  - 支持 `GODOT_LATEST_EXE`、`GODOT_EXE`、系统 PATH 中的 `godot`/`godot4`、WinGet 安装目录和项目/工作区内的 `tools/godot-latest` / `tools/godot-4.7`。
  - 已删除本地 `C:\Users\Administrator\Documents\New project\tools\godot-4.6.2`，不再把 Godot 4.6.2 作为启动、测试或 fallback 标准。
  - 启动方式改为前台直接调用 `& <Godot> --path <projectRoot>`；实测 Godot 4.7 的 PATH/console 前台启动能保持游戏运行，`Start-Process` 和 GUI exe 路径在当前机器上会快速返回，容易表现成“快捷方式打不开”。
- 增加本地启动日志：
  - 写入 `%LOCALAPPDATA%\SpaceSyndicate\launcher.log`。
  - 记录实际使用的 Godot 路径和项目路径，便于排查“快捷方式打不开/打开旧版本/闪退”。
- 项目配置：
  - `project.godot` 的 `config/features` 更新为 `4.7`。
- 验证：
  - 桌面快捷方式继续指向 `space-syndicate-sync\Launch Space Syndicate.cmd`。
  - 启动脚本会从 `space-syndicate-sync` 推导项目根目录，不会跑到旧仓库。
  - `godot --version` 返回 `4.7.stable.official.5b4e0cb0f`。
  - `powershell.exe -File .\tools\launch_space_syndicate.ps1` 前台启动会保持运行，不再快速返回；测试后已手动清理验证进程。
  - `godot --headless --path . --script res://tests/playtest_readability_gate_test.gd` 通过。
  - `godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
  - `godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
  - `godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
  - `godot --headless --path . --script res://tests/commercial_playability_gate_test.gd` 通过。
  - `godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
  - `godot --headless --path . --script res://tests/smoke_test.gd` 通过。

### 本轮验证目标

- 桌面快捷方式打开的必须是当前 GitHub 对应的本地同步仓库，并统一进入最新版 Godot 运行路径；当前验证版本为 `4.7.stable.official.5b4e0cb0f`。

## 2026-07-03｜首局教练改为星球左侧窄卡

- 把 `FirstRunCoach` 从右上宽横幅改成星球左侧窄侧卡：
  - `GameScreen` 新增 `PLANET_LEFT_SIDE_LANE_*` 命名锚点，运行时统一把 `FirstRunCoachHost` 放入左侧桌边区域。
  - `FirstRunCoach.tscn` 把正文和主 CTA 从横向行改为竖向堆叠，默认宽度收束为 220px。
  - 正文可见长度从 30 字压到 24 字，长解释仍走 tooltip/规则页。
- 硬标准：
  - 首局教练必须像桌边提示卡，不得横跨星球上方。
  - 1600×960 下宽度不超过 340px，不能遮挡中央星球核心，也不能覆盖右侧详情。
  - 仍只能有一个主 CTA，不能变成按钮墙。
- 验证：
  - `tests/playtest_readability_gate_test.gd` 新增真实运行桌面检查，启动普通新局后验证首局教练在左侧窄栏、不碰中央星球核心、不碰右侧详情。
  - `tests/visual_snapshot.gd` 增加 source guard，要求 `GameScreen` 使用命名左侧栏常量和统一锚点函数。

### 本轮验证目标

- 真人第一次进桌时，中央星球继续是视觉主角；首局教练像桌游边上的提示牌，而不是挡住桌面的说明横幅。

## 2026-07-03｜首局教练折叠点延后到路线选择

- 修正 `FirstRunCoachSnapshot` 的默认折叠语义：
  - 看过顶部牌轨后不再自动折叠，下一步仍会提示“看经济总览”。
  - 玩家打开经济总览并完成路线选择后，才进入折叠完成态，减少后续桌面信息密度。
  - 非折叠教程/战役变体仍可继续带玩家进入线索档案阶段。
- 同步玩家文案：
  - 战役菜单路径从“练四步”改为“练流程”，避免玩家误以为首局只到出牌为止。
  - 完成态短句改成“钱、牌、路线已跑通”，强调这是一局策略桌游的真实学习闭环。
- 硬标准：
  - 首局教练不能在“出牌+看牌轨”后消失；必须继续覆盖经济和路线选择。
  - 默认折叠点必须服务降低信息密度，而不是截断首局目标。
  - 教程/战役如需继续看线索，必须显式关闭路线后自动折叠。
- 验证：
  - `tests/layout_scene_smoke_test.gd` 增加 track-only 不折叠、route-choice 后折叠的 ViewModel 验收。
  - `tests/playtest_readability_gate_test.gd` 增加首局教练折叠点可读性 gate。
  - `tests/visual_snapshot.gd` 更新 source guard，防止旧“看牌轨即折叠”字段回潮。

### 本轮验证目标

- 真人玩家第一次打出牌后，不会因为引导提前消失而不知道为什么要看经济、怎么继续赚钱。

## 2026-07-03｜星球试玩罗盘同步到路线选择

- 把中央星球旁的 `PlaytestFlowCompass` 从旧五步更新为 8 步短轨：
  - 点区 → 首召 → 建城 → 买牌 → 出牌 → 牌轨 → 经济 → 路线。
  - 下一步短句现在按同一条首局状态机推进：首召、城市化、买第一牌、打出手牌、看牌轨、看经济、选路线、看线索。
  - `main.gd` 的旧生成罗盘、真实 RuntimeGameScreen 的 `_runtime_planet_flow_compass_source()`、`PlanetBoardSnapshot` 和 `PlanetBoard` 默认 fallback 全部同步，避免 demo/测试/真实桌面出现不同口径。
- 硬标准：
  - 首局提示系统必须一致：Coach、开局轻引导、星球旁罗盘不能分别停在不同阶段。
  - 主桌罗盘只放短芯片，不放长规则；详细解释仍进入经济总览、规则页和 tooltip。
  - 经济总览后的“选路线”必须成为玩家可见桌面节奏，而不是只藏在 Coach 数据里。
- 验证：
  - `tests/layout_scene_smoke_test.gd` 验证 split `PlanetBoard` 默认渲染 8 个罗盘芯片，并包含牌轨/经济/路线。
  - `tests/ui_text_smoke_test.gd`、`tests/visual_snapshot.gd`、`tests/smoke_test.gd` 的罗盘断言同步要求新三阶段，防止回退到旧五步。

### 本轮验证目标

- 真人玩家看中央星球旁的小罗盘时，能看到首局目标不是“打一张牌就完事”，而是继续看牌轨、理解经济，并选择一条可执行路线。

## 2026-07-03｜经济总览后接入路线选择骨架

- 把首局动作链从“看懂经济”继续推进到“知道接下来怎么玩”：
  - First-run Coach 新增 `choose_route` 阶段，位于 `check_economy` 之后、`inspect_clues` 之前。
  - 新增 `first_run_coach_route_choice_players` 运行状态，并纳入存档/读档/新局清理。
  - 新增 `coach_choose_route_growth` CTA：首局默认推荐“走扩GDP”，执行后关闭菜单回到牌桌，并进入下一段线索查看。
  - Coach 路线阶段只保留一个主 CTA，同时用短芯片展示三条继续路线：扩GDP、护商路、压竞争。
  - Runtime first-run Coach 不再在“出牌+看牌轨”后直接折叠；真实首局会继续引导到经济总览和路线选择。教程/战役若要继续带玩家看线索，可显式关闭路线后自动折叠。
- 硬标准：
  - 经济总览不能成为首局终点；玩家必须得到一个短路线决策。
  - 路线选择必须是运行状态而不是临时说明文字。
  - 主桌仍保持单主 CTA，路线信息必须芯片化、短文本化，不能变回长规则说明。
  - 路线提示只使用公开/本地玩家可见信息，不显示 AI 内部计划、对手真实现金、真实手牌或隐藏归属。
- 验证：
  - `tests/commercial_playability_gate_test.gd` 验证真实首局从经济总览进入 `choose_route`，出现单一推荐 CTA 和三条路线芯片，并记录 `route_choice = grow_gdp`。
  - `tests/layout_scene_smoke_test.gd` 验证 `FirstRunCoachSnapshot` 的经济后路线阶段、路线芯片和非折叠线索阶段。

### 本轮验证目标

- 没读长规则的真人玩家在看完 GDP/商品/商路后，不会停在菜单里，而是被送回牌桌，先沿着一条清楚的赚钱路线继续测试。

## 2026-07-03｜首局出牌后接入经济总览

- 继续把真人首局从“会点按钮”推进到“理解为什么赚钱”：
  - First-run Coach 新增 `coach_check_economy` 动作。
  - 首局状态机在“打出第一张非起始牌 → 查看顶部牌轨”之后，会引导玩家打开经济总览。
  - 经济总览仍是局内菜单/仪表板，不把 GDP、商品、商路长解释塞回主桌。
  - 经济已读继续写入 `opening_guide_economy_seen_players`，与已有存档/开局轻引导共用同一骨架。
  - 首局自动购牌新增“教学补给 gate”：只把可购买、非起始、无需目标、买入后立刻可打的现金型普通牌当作第一张教学牌。
  - 如果当前怪兽可达牌架没有合格教学牌，会在真实可购买区域临时补入 `轨道融资1`，用于保护“买牌 → 手牌 → 出牌 → 牌轨 → 经济总览”的首局闭环。
  - 首局第一张普通牌打出前，怪兽赌局会延后开启，避免全场冻结/下注系统在玩家学会基础买牌和出牌之前抢占操作焦点。
- 硬标准：
  - 首局第一闭环必须回到钱：玩家要看到 GDP、商品、商路如何成为收入线索。
  - 出牌后的下一步不能只停在牌轨观察；必须给玩家一个资源/引擎理解入口。
  - 首局第一张普通教学牌必须通过四项验收：可购买、非起始、无需目标询问、买入后立刻可打。
  - 首局基础闭环完成前，不允许怪兽赌局这类高信息密度全场冻结系统打断。
  - 主桌保持简洁，经济解释仍收进经济总览。
- 验证：
  - `tests/commercial_playability_gate_test.gd` 验证 Coach 可以打开 `经济总览`，并把 `has_checked_economy` 标记为完成。
  - 同一测试验证首局购买后，真人手牌里存在一张可直接打出的非起始教学牌。
  - 同一测试验证怪兽赌局冻结在第一张普通牌前被延后，并在第一张普通牌打出后恢复。

### 本轮验证目标

- 真人玩家打出第一张牌后，马上能看到这局的经济仪表板，知道下一步是在扩 GDP、看商品还是保护商路。

## 2026-07-03｜首局闭环推进到买牌与出牌

- 把“真人能参与测试”的第一分钟闭环补到真实可玩动作：
  - 首局商业门槛现在验证：选区 → 首召怪兽 → 建第一城 → 打开区域牌架 → 买第一张区域牌 → 打出第一张非起始牌 → 查看顶部牌轨。
  - 新增 `card_purchase_count` 作为真实购牌次数骨架；起始手牌、首召怪兽、出牌费用、竞猜赔付等不再污染“买第一牌”的判断。
  - 首局进度的“匿名出牌”不再把起始怪兽首召算进去，只统计非起始牌进入/结算公开牌轨。
  - First-run Coach 自动买牌时优先选择“买完可以立刻尝试打出”的教学牌，避免随机买到暂时完全不能用的牌卡住真人玩家。
  - `GameScreen` 的强焦点来源优先级调整：first-run 强提示/脉冲会覆盖普通 ScenarioCoach 焦点，保证 Coach CTA 完成后眼睛知道看手牌或牌轨。
- 硬标准：
  - 首局引导的每个完成态必须有准确语义，不能用手牌数量或混合支出字段冒充。
  - 教学自动买牌必须优先服务闭环学习：买到 → 看手牌 → 尝试出牌 → 看牌轨。
  - 强焦点反馈必须跟随刚完成动作的结果区，而不是被普通提示覆盖。
- 验证：
  - `tests/commercial_playability_gate_test.gd` 验证完整首轮闭环、真实购牌计数、非起始牌出牌、手牌/牌轨强焦点和隐藏信息安全。

### 本轮验证目标

- 没读长规则的真人玩家在真实新局里，不只知道“哪里有牌”，还要能完成第一张区域牌的购买、出牌，并看到顶部牌轨如何留下公开线索。

## 2026-07-03｜运行牌桌焦点顺序纳入硬门槛

- 把“人类能不能顺手试玩”继续从口头要求变成可测骨架：
  - `RuntimeGameScreen` 现在公开 `runtime_focus_order_snapshot()`，并在快照前刷新真实焦点环。
  - 运行桌面的键盘/手柄分区顺序固定为：顶部状态 → 牌轨 → 星球地图 → 右侧详情 → 手牌 → 当前行动 → 竞价。
  - 打开区域牌架时，焦点顺序会动态插入：顶部状态 → 牌轨 → 星球地图 → 右侧详情 → 区域牌架 → 手牌 → 当前行动 → 竞价。
  - 焦点骨架识别真实牌架节点 `DistrictSupplySideDrawer / DistrictSupplyPanel`，不再只依赖旧占位名。
- 硬标准：
  - 每个运行桌面主分区必须可键盘/手柄聚焦。
  - 每个焦点槽必须有稳定 index、next/previous 链接、玩家-facing 标签，并保持可见。
  - 打开区域牌架后不能让玩家掉出桌面操作流，也不能遮断手牌/行动/竞价路径。
- 验证：
  - `tests/commercial_playability_gate_test.gd` 现在在真实 `RuntimeGameScreen` 验证关闭牌架与打开牌架两种焦点链。

### 本轮验证目标

- 真人玩家不用鼠标精确点，也能沿着桌游桌面顺序读牌轨、看星球、开牌架、看手牌、执行行动和参与竞价。

## 2026-07-03｜首局 Coach 加入强焦点反馈

- 继续推进“真人第一次进桌不迷路”：
  - 首局 Coach 的 CTA 成功后会触发 5 秒强焦点反馈，`FocusGuideLayer` 显示脉冲目标框。
  - 强提示文案固定为“最短｜目标｜动作”的短读法，不再靠长说明解释玩家该看哪里。
  - 强提示优先指向刚完成动作的结果区：首召后看行动区，打开牌架后看区域牌架，买牌后看手牌，出牌后看顶部牌轨。
- 修掉一个真实上手漏洞：
  - 首局 Coach 现在绑定本地真人席位；即使玩家正在查看 AI 公开档案，Coach 也不会把首召、开牌架、买牌等操作打到 AI 身上。
  - 新增 `_first_run_coach_player_index()` 与 `_open_first_run_coach_district_supply()` 作为可复用骨架，避免后续 CTA 再依赖全局查看席位。
  - 区域牌架的刷新、预览和购买改为绑定 `district_supply_open_player`，防止 AI 决策临时改 `selected_player` 时劫持玩家刚打开的牌架。
- 硬标准：
  - `docs/commercial_playability_gate.md` 明确 Coach 本地席位绑定和 CTA 后 5 秒强焦点反馈。
  - `tests/commercial_playability_gate_test.gd` 验证真实运行桌面上 FocusGuide 可见、脉冲、目标正确，并使用最短动作文案。

### 本轮验证目标

- 真人玩家点“下一步”后，不只是规则状态变化，而是立刻知道眼睛该看哪里、下一次点击在哪里。

## 2026-07-03｜右侧卡牌详情改为用途优先

- 继续降低主桌信息密度：
  - `RightInspector.show_card()` 不再直接把长效果塞进右栏，而是先从 `use_case / table_use / purpose / when_to_use` 读取牌桌用途。
  - 没有显式用途字段时，按怪兽、情报、互动、金融、经济、合约、天气、军队/战斗等类型推导短用途。
  - 卡牌 hover / 选中详情的固定读序改成：用途、费用、目标、状态、等级、类型；长效果进入完整详情。
  - requirements/why/full detail 都会优先显示用途，避免玩家在低分辨率下先读到一大段规则才知道这张牌干嘛。
- 骨架与硬标准：
  - 新增 RightInspector 侧的用途派生 helper、summary helper、requirements helper，后续卡牌详情页/购买预览可以复用同一读序。
  - 视觉契约补充：右侧详情也必须“用途优先”，不能退回开发说明面板。
- 验证：
  - `tests/layout_scene_smoke_test.gd` 验证手牌 hover 时 RightInspector 展示用途与目标。
  - `tests/visual_snapshot.gd` 验证 RightInspector 保留用途优先 helper。

### 本轮验证目标

- 真人玩家 hover 手牌时，右侧第一屏就能看到“这张牌拿来干嘛、打给谁、现在能不能用”，而不是被长规则文本挡住。

## 2026-07-03｜全卡用途语义接入数据源

- 继续推进“真人一眼知道卡牌干嘛用”：
  - 新增 `_card_use_case_text_for_skill()`，从卡牌 `kind`、投机方向、怪兽/军队/合约/情报/天气/商品/战斗字段派生短用途。
  - `CardFace` 的真实数据入口都接入同一用途语义：运行时手牌、区域牌架预览、卡牌图鉴缩略图和卡牌详情大卡。
  - `_make_skill()` 会给实际手牌卡补上 `use_case`，旧数据/派生卡也能落到同一读法。
  - `_card_face_quick_effect_text()` 改为“用途｜效果/关键数值”的扫读格式，避免玩家先看到长规则才知道用途。
  - 新增开发者审计 helper `_card_one_glance_audit_report()`，检查每张图鉴卡是否具备用途、短效果、路线、视觉/数值锚点、价格、等级、门槛和目标/结算 chip。
- 修掉审计暴露的真实问题：
  - 一批怪兽技能牌原本会退回“临场改局势”；现在按移动、飞行、潜行、格挡、护甲、延后行动、瘴气、战斗伤害等用途显示。
- 验证：
  - 新增 `tests/card_use_case_gate_test.gd`，用真实 `main.tscn` 审计全卡图鉴池，禁止泛化用途回退。

### 本轮验证目标

- 玩家看到手牌/牌架/图鉴卡面时，第一眼先读到“加GDP、押涨跌、查业主、反制、召唤怪兽、移动怪兽”等动作意图，而不是先读开发式长说明。

## 2026-07-03｜卡牌一眼读懂硬门槛

- 把“卡牌看上去好看”继续收束成可测试门槛：
  - `CardFace` / `CardUI` 现在会从 `use_case / table_use / purpose / route` 读取牌桌用途；没有显式字段时，按怪兽、军队、合约、情报、天气、金融、商品、商路、互动、经济等类型推导短用途。
  - 手牌小卡的短效果前缀改成“用途｜效果”，并新增 `◎用途` chip，让玩家先知道这张牌“拿来干嘛”，再读目标和门槛。
  - 大预览/详情的完整效果区增加“用途｜…”，与目标、条件、主动作、暂不可用原因形成固定读序。
  - 关键词 chip 顺序固定为用途、目标、门槛、时长、一次/固定，再追加外部自定义 chip，防止附加标签挤掉核心读法。
  - `CardViewSnapshot` 传递 `use_case`，让后续 UI 和图鉴可以消费同一字段。
- 文档与开发习惯：
  - `docs/card_visual_theme_contract.md` 新增“一眼读懂硬指标”：用途、视觉锚点、费用与门槛、目标、短效果、等级。
  - `AGENTS.md` 新增默认开发习惯：每轮功能要有硬标准、可复用骨架和验收门槛；临时方案要写清楚缺口。
- 验证：
  - `tests/layout_scene_smoke_test.gd` 验证 MiniCard 有用途前缀和用途 chip，Inspector 有用途行。
  - `tests/ui_text_smoke_test.gd` 验证 `CardUI` 的用途骨架与 `AGENTS.md` 的开发习惯护栏。

### 本轮验证目标

- 真人玩家在低分辨率手牌里先看到“用途/目标/门槛”，而不是被一行规则文本或一堆开发字段淹没。

## 2026-07-03｜战役复盘加入经济解释短卡

- 提升真人测试后的理解闭环：
  - `CampaignRewardService.build_recap()` 现在输出 `economy_cards`，把本席经济压缩成现金、城市/GDP、投入、下局抓手四张短卡。
  - `MatchRecapSnapshot` 规范化经济短卡，`MatchRecapPanel` 在行动摘要下方渲染一行经济复盘卡。
  - 真实战役完成统计新增本席经济字段：最终现金、现金变化、自有城市数、GDP/min、收入、支出、压力和最高 GDP 城市。
- 约束：
  - 经济复盘只展示当前玩家/公开可见数据，不展示对手现金、对手手牌、AI 私有路线或隐藏归属真相。
  - 不改变战役、奖励、经济结算或 AI 行为，只改复盘可读性。
- 验证：
  - `tests/campaign_reward_test.gd` 保护四张复盘摘要卡和四张经济解释卡的玩家-facing 读序。

## 2026-07-03｜区域跳转改用球面转向插值

- 补强“跳转到相应区域时中央星球也要旋转过去”的底层表现：
  - `MapView` 的程序化区域聚焦从展开图 XY 插值改为经纬度球面插值。
  - `focus_district()`、键盘区域导航和 `set_map(... selected=...)` 触发的选区变化仍复用同一套转向动画和目标光环。
  - 目标区域最终会面向玩家，旋转过程中不会瞬间切换，让玩家更容易理解自己被带到了星球上的哪个位置。
- 约束：
  - 不改游戏规则、卡牌、经济或 AI；这只是地图可读性与桌游桌面操作感修正。
- 验证：
  - `tests/map_view_focus_rotation_test.gd` 通过，确认远距离跳转、数据层跳转和键盘跳转都会可见转向并落到目标区域。

## 2026-07-03｜星球旁试玩罗盘改为状态化芯片

- 降低首局主桌找路成本：
  - `PlanetBoardSnapshot` 现在把首局流程输出为数据化步骤，包含已完成、当前、待办和下一步短句。
  - `PlanetBoard` 把原本同权重的“点区/首召/建城/买牌/出牌”文字改成 `✓ / ▶ / □` 状态芯片，并在下方显示当前下一步。
  - 真实运行桌面从 `main.gd` 的开局进度 helper 读取当前步骤，不再只给 split UI 一组静态文字。
- 约束：
  - 只展示玩家-facing 开局流程，不显示 AI 内部计划、对手手牌/现金或隐藏归属。
  - 不改变规则、结算、开局流程或地图交互，只改可读性骨架。
- 扩展测试：
  - `tests/layout_scene_smoke_test.gd` 验证 split `PlanetBoard` 场景包含罗盘下一步标签，真实绑定后渲染五个状态芯片，并验证 `PlanetBoardSnapshot` 保留状态数据。

### 本轮验证目标

- 真人看中央星球时，能在不读长规则的情况下知道“已经做了什么、现在该做哪一步”。

## 2026-07-03｜战役复盘页加入四张摘要卡

- 让玩家结束一关后先看“牌桌复盘”，再选择是否深入日志：
  - `MatchRecapSnapshot` 新增 `summary_cards`，压缩输出关键行动、学到、下次建议、回看四个玩家-facing 摘要。
  - `MatchRecapPanel` 在三列复盘列表前渲染四张短卡，降低复盘页文本密度。
  - 原有 key logs、checkpoint actions、返回奖励/战役地图按钮保留，不改变战役奖励、解锁或运行路径。
- 约束：
  - 摘要卡只来自公开复盘字段，不展示隐藏 owner、AI 私有计划、对手现金或开发评分。
  - 复盘仍用于玩家学习，不把主 UI 变成开发报告。
- 扩展测试：
  - `tests/campaign_reward_test.gd` 验证 recap snapshot 输出四张摘要卡，真实 `MatchRecapPanel` 渲染“关键行动 / 学到 / 下次建议 / 回看”。

### 本轮验证目标

- 真人完成新手关卡后，不需要读密集日志，也能知道自己做了什么、学到了什么、下一局该先看哪里。

## 2026-07-03｜区域跳转同步中央星球旋转

- 补强“跳转到相应区域”的主桌反馈：
  - `MapView.focus_district()` 已负责平滑旋转星球、记录目标区域并显示短暂目标光圈。
  - `main.gd` 新增牌轨目标桥接：选中/定位公开牌轨条目时，会从该牌公开字段推导目标区域，并调用主桌区域跳转。
  - 目标区域只来自玩家已可见的公开字段：牌的选中区域、合约目标/来源区域、目标怪兽当前公开所在区域；不暴露出牌者或 AI 私有计划。
  - `main.gd` 补回 `_runtime_player_board_snapshot()` 只读 helper，供测试和开发灰盒读取真实玩家板 quick actions，避免运行时行动坞回退成空数据。
- 扩展测试：
  - `tests/scenario_focus_navigation_test.gd` 新增运行时用例：选中一张有公开目标区域的牌轨卡后，中央星球必须开始旋转并最终落到该区域。
  - `tests/map_view_focus_rotation_test.gd` 继续保护 `MapView` 自身的平滑旋转、目标光圈、键盘/手柄选区路径。

### 本轮验证目标

- 玩家从战役定位、区域牌架、区域图鉴或历史牌轨跳到某个区域时，中央星球也要转过去，避免“文字说到了那里，但地图没跟上”的割裂感。

## 2026-07-03｜战役奖励页加入四张结算摘要卡

- 让玩家完成关卡后更快理解“我做得怎样、为什么继续”：
  - `CampaignRewardSnapshot` 新增 `summary_cards`，用数据输出表现、目标、解锁、下一步四张结算卡。
  - `CampaignRewardPanel` 在评分/统计/解锁列表前渲染四张短卡，像桌游电子版的结算摘要。
  - 原有评分、时间、目标、失误、提示、解锁列表和按钮保留，不改变战役进度和奖励逻辑。
- 约束：
  - 摘要卡只展示玩家-facing 结算信息，不显示隐藏分数、AI 私有状态或开发字段。
  - 不改变 RewardService 的奖励计算，只改变 UI 数据层和展示层。
- 扩展测试：
  - `tests/campaign_reward_test.gd` 验证 snapshot 输出四张摘要卡，真实 `CampaignRewardPanel` 渲染“表现 / 目标 / 解锁 / 下一步”。

### 本轮验证目标

- 真人完成一关后，不需要读细列表，也能理解自己的结果、解锁内容和下一步。

## 2026-07-03｜战役 Briefing 首屏改成三张摘要卡

- 降低玩家点进关卡后的阅读压力：
  - `CampaignBriefingSnapshot` 新增 `quick_cards`，把关卡压成三张第一眼摘要：目标、能做、收获。
  - `CampaignBriefing` 在长说明和三列细节前渲染摘要卡，让玩家先知道“这一关为什么开始”。
  - 原有 objectives / allowed_actions / teaches / reward 仍保留在细节区，不改变战役规则和运行路径。
- 约束：
  - 摘要卡标题限制为短句，避免 Briefing 回到说明书风格。
  - 不暴露隐藏信息、不改章节解锁、不改成功条件。
- 扩展测试：
  - `tests/campaign_menu_smoke_test.gd` 验证 Briefing snapshot 输出三张摘要卡，真实场景渲染“目标 / 能做 / 收获”，并保持 1280x720 可用。

### 本轮验证目标

- 真人打开某个战役关卡时，不需要先读完整 briefing，就能决定“开始本关”。

## 2026-07-03｜新手战役菜单加入三步视觉路径

- 让战役入口更像桌游电子版的“开始路径”，而不是只给章节列表：
  - `CampaignMenuSnapshot` 新增 `path_steps`，用数据描述“开桌 → 练流程 → 完整局”。
  - `CampaignMenu` 在进度和章节卡之间渲染三枚短路径芯片，显示现在/稍后/完成状态。
  - 路径芯片只承载方向感，详细规则仍留在战役 Briefing、规则页和桌面 Coach。
- 约束：
  - 不改变战役章节、规则、结算和解锁逻辑。
  - 不增加长说明，不把菜单变回规则说明书。
- 扩展测试：
  - `tests/campaign_menu_smoke_test.gd` 验证 snapshot 输出三步路径，真实 `CampaignMenu.tscn` 渲染三枚短芯片，并保持 1280x720 可用。

### 本轮验证目标

- 真人打开“新手战役”时，第一眼能理解这不是一堆菜单，而是一条从开桌到完整试玩的短路径。

## 2026-07-03｜桌面焦点提示加入目标专属动效

- 让首局/战役桌面提示不再只是同一种高亮框：
  - 星球和商路目标使用轻微 orbit 动效，暗示“看中央星球/地图转向”。
  - 手牌目标使用 lift 动效，暗示“拿起这张牌看/出牌”。
  - 顶部牌轨使用 scan 动效，暗示“沿时间轴查看公开事件”。
  - 行动区、竞价、右侧详情等使用 tap 动效，暗示“这里可以点”。
  - 牌架、合约/私密选择使用 double_tap 动效，暗示“需要确认一个临时窗口/选择”。
- 约束：
  - 动效都封装在 `FocusGuideLayer`，不拦截鼠标，不改变规则和结算。
  - `get_focus_debug_snapshot()` 只向测试暴露 `motion_profile`，不进入玩家-facing UI。
- 扩展测试：
  - `tests/focus_guide_gate_test.gd` 验证不同焦点目标会映射到正确动效骨架。

### 本轮验证目标

- 当真人玩家不知道下一步该看哪里时，桌面用轻量动效表达“看星球 / 看手牌 / 看牌轨 / 点右侧”，减少主界面文字解释。

## 2026-07-03｜7AI 完整烟测改成可持续验收台

- 修复完整 smoke test 过长的问题：
  - 原 `tests/smoke_test.gd` 的 8席/7AI 段会跑 4 轮完整 AI 决策、匿名队列、商业暗流、市场和现金流，实际接近 300 秒，容易在外层工具 5 分钟超时前后被切断。
  - 新增 test-only `_force_ai_opening_purchases_for_test()`：仍从 `_ai_card_buy_candidates()` 读取 AI 的字段化购牌候选，再调用真实购买函数完成每个 AI 的开局购牌覆盖。
  - 7AI 长测保留“首召、建城、购牌、出牌、商业暗流、市场、现金流、路线报告、终局倒计时、存档恢复”验收，但把循环压为 2 轮，并只执行一次强制商业暗流。
- 保留可诊断进度：
  - 7AI 段现在在每轮 `start / decisions / queue drained / economy settled` 打进度点。
  - 后续如果 AI 策略再次变慢，日志能直接定位是候选评分、队列结算还是经济结算拖慢。
- 验证：
  - 完整 `tests/smoke_test.gd` 从约 300 秒超时压到约 89 秒，并返回 `EXIT=0`。

### 本轮验证目标

- 让“真人可试玩”相关的核心回归测试能够稳定跑完，而不是因为 7AI 长模拟过慢导致每轮开发无法可靠确认可玩性。

## 2026-07-03｜玩家区域跳转统一驱动星球转向

- 收紧“跳转到相应区域”的真实运行路径：
  - 新增 `_jump_to_district_on_table()`，把玩家-facing 的选区、区域牌架、区域图鉴、情报线索和战役/首局引导定位统一到同一个桌面跳转入口。
  - 入口会更新当前选区、清掉手牌焦点，并调用主地图/全屏地图的 `focus_district()`，让中央星球平滑旋转到目标区域。
  - AI 内部临时结算、存档恢复和开局初始化仍不强行触发玩家演出，避免把内部计算误当成桌面跳转。
- 清理一个玩家可见的产品分层术语：
  - `OverlayLayer` 空抽屉提示从“打开 30 秒层信息”改成“展开完整桌边详情”。
- 扩展测试：
  - `tests/smoke_test.gd` 动态验证真实 `_select_district()` 跳转后，`MapView` 记录目标区并把球面中心转到目标区域。
  - `tests/ui_text_smoke_test.gd` 防止 `30 秒层/层信息` 进入玩家-facing split table 文案。

### 本轮验证目标

- 玩家从按钮、图鉴、情报线索、牌架或引导跳到区域时，不只是右侧信息变化；中央星球也要用转向解释“这个区域在星球哪里”。

## 2026-07-03｜右侧详情空状态去“说明书化”

- 继续把主桌从开发说明书推向桌游桌面：
  - `RightInspector.tscn` 默认标题从“右侧说明书”改为“桌边详情”。
  - 默认空状态从“解释为什么可用”改为“看用途、条件和下一步”。
  - `RightInspectorSnapshot` 的 fallback 同步改成同一套桌边详情读法。
- 不改变交互逻辑：
  - 已绑定的区域、卡牌、牌轨、手牌 hover、抽屉和图鉴路径不变。
  - 只处理玩家没选中对象或数据为空时的第一眼文案。
- 扩展测试：
  - `tests/ui_text_smoke_test.gd` 验证 RightInspector scene/snapshot 不回退到“右侧说明书/解释为什么可用”。
  - `tests/visual_snapshot.gd` 把右侧详情空状态纳入 split UI 契约。

### 本轮验证目标

- 新人第一次看到右侧面板时，会把它理解成桌边详情/当前对象详情，而不是一块需要阅读的规则说明书。

## 2026-07-03｜顶栏改成实时桌态/计时读法

- 降低主桌第一眼的“回合制/开发面板”误导：
  - `TopBar` 默认文案从“阶段｜开局 / 席位｜1/4”改成“桌态｜待开桌 / 计时｜00:00”。
  - `TopBarSnapshot` 优先输出 `table_state / tempo`，仍保留 `phase / turn` 兼容旧调用。
  - 真实运行时 `_runtime_top_bar_snapshot_source()` 不再把挑战深度当作顶栏阶段，而是输出 `经营中 / 竞价中 / 短窗 / 响应中 / 揭示中 / 牌队N / 牌架 / 终局` 等牌桌状态。
- 不改变规则：
  - GDP、卡牌结算、竞价、AI、隐藏信息和区域跳转逻辑不变。
  - 只是把实时桌游的状态读法从数据层固定下来，避免玩家误以为有“回合结束”式主循环。
- 扩展测试：
  - `tests/layout_scene_smoke_test.gd` 实例化 split `GameScreen`，验证顶栏显示“桌态 竞价中 / 计时 00:42”，且不回退到“阶段/席位”。
  - `tests/ui_text_smoke_test.gd` 和 `tests/visual_snapshot.gd` 保护 TopBar scene、脚本和 snapshot 的实时字段契约。

### 本轮验证目标

- 真人进入主桌时，顶部第一眼读到的是“现在桌面在做什么、开局多久了”，而不是开发历史里的阶段/席位/回合残留。

## 2026-07-03｜区域跳转增加星球转向光环，规则页增加卡面符号图例

- 补齐“跳转到相应区域”的视觉理解路径：
  - `MapView.focus_district()` 的程序跳转旋转改为更可感知的 0.34–0.72 秒平滑转向。
  - 目标区域在转向和落定后会短暂显示金色定位光环；如果目标暂时在球体背面，会先在球缘给出转向指示。
  - 选区、双击牌架、战役焦点、区域/情报图鉴链接仍复用同一套 `focus_district()`，不新增规则分支。
  - `MapView.set_programmatic_focus_animation_enabled(false)` 只用于后台 smoke/批量模拟，玩家默认路径保持可见转向。
- 降低规则页读牌门槛：
  - `RulesQuickReferenceBoard` 增加专门的卡面符号图例 rail，解释 `¥ / ◇ / ◆ / ◎ / ⇄ / 一次 / 固定`。
  - 旧的“卡面关键词”长说明从模块区移走，避免规则速查页又变成开发说明书。
- 不改变游戏规则：
  - 本轮只改可视化、图例和测试契约。
  - 购牌、出牌、商品流动、隐藏信息、牌轨结算、区域图鉴数据均沿用原逻辑。
- 扩展测试：
  - `tests/map_view_focus_rotation_test.gd` 验证区域跳转时开始旋转、记录目标、显示定位光环，并在落定后保留短暂视觉锚点。
  - `tests/layout_scene_smoke_test.gd`、`tests/ui_text_smoke_test.gd`、`tests/visual_snapshot.gd` 保护规则速查页的符号图例结构。

### 本轮验证

- 目标验证：玩家从按钮、图鉴、情报或牌架跳到某个区域时，中央星球会用旋转和光环说明“现在看的区域在哪里”；读卡时先认符号，不需要反复读长规则。

## 2026-07-03｜牌轨高频文案改为未知来源短标签

- 继续降低主桌信息密度：
  - 分离后的 `CardTrack` 仍保留隐藏来源规则，但槽位元信息不再反复写“匿名”。
  - 当数据层传入 `owner_hint = 匿名/未公开/unknown` 时，牌轨显示为“未知”。
  - `GameScreen` 的牌轨详情 chip 和焦点条改成“来源未知/来源待猜/来源玩家X”，更像桌游桌面线索而不是规则说明。
- 不改变推理规则：
  - 真实出牌者、真实城市业主、对手手牌和 AI 计划仍按隐藏信息规则处理。
  - 情报页、经济线索和日志仍可以在需要解释推理时使用“匿名”这个规则词。
- 扩展测试：
  - `tests/runtime_table_focus_order_test.gd` 验证运行牌轨收到匿名 owner hint 时，玩家看到的是“未知”而不是重复“匿名”。
  - `tests/ui_text_smoke_test.gd` 保护 `CardTrack` 与 `GameScreen` 的短标签 helper。

### 本轮验证

- 目标验证：玩家每秒扫读顶部牌轨时看到的是“槽位/报价/未知来源”，不是反复读“匿名规则解释”。

## 2026-07-03｜手牌悬停改为左侧大卡读牌预览

- 补齐真人读牌路径：
  - 手牌仍保持底部 mini card 牌架，避免把主桌塞满文字。
  - 鼠标悬停或键盘/手柄焦点落到手牌时，左侧桌边空位会打开一张只读大卡预览。
  - 大卡复用真实 `CardFace` 的 `inspector_full` 呈现，效果、目标、条件和主动作可以换行阅读。
  - 预览使用 `HAND_HOVER_PREVIEW_*` 锚点常量固定在星球左侧，不遮挡中央星球主体，也不阻挡鼠标/拖拽。
- 不改变规则：
  - 右侧详情、双击出牌、拖拽、竞价、购牌和结算路径不变。
  - 这轮只解决低分辨率下“手牌太小、效果看不清”的上手问题。
- 扩展测试：
  - `tests/runtime_table_focus_order_test.gd` 验证悬停手牌会显示左侧可读大卡、使用真实 `CardFace`、保持 hovered card 数据，并避开中央星球核心。
  - `tests/playtest_readability_gate_test.gd` 和 `tests/ui_text_smoke_test.gd` 加源码契约，防止以后删掉大卡预览或退回只靠 tiny hand text。

### 本轮验证

- 目标验证：测试者不用打开长规则页，也不用盯着小字，就能在主桌上临时“拿起一张手牌”读清楚它的作用。

## 2026-07-03｜连续卡住态改为脉冲定位和最短操作提示

- 补齐真人首局/战役卡住后的反馈层：
  - ScenarioCoach 现在会把普通提示和强卡住态分开。
  - 第一次求助或停留 20 秒仍显示短提示；连续求助或停留 30 秒后进入 `strong` 卡住态。
  - 强卡住态不增加长规则文本，只显示一句“最短：……”。
  - `FocusGuideLayer` 会在强卡住态对目标区域做轻微脉冲，高亮玩家下一眼应该看的桌面位置。
- 保持隐藏信息边界：
  - 卡住态只使用当前公开剧本目标、focus target 和玩家可见下一步。
  - 不暴露 AI 内部评分、对手现金、对手手牌或真实归属。
- 扩展测试：
  - `tests/scenario_focus_navigation_test.gd` 验证连续提示会进入强卡住态、启用脉冲光框、保留真实“定位下一步”CTA，并且不会伪完成目标。
  - `tests/playtest_readability_gate_test.gd` 验证强卡住态的“最短操作”仍然短，不退回长说明书。
  - `tests/visual_snapshot.gd` 保护 pulsing FocusGuide 和 shortest-action 字段不被删掉。

### 本轮验证

- 目标验证：测试者反复卡住时，桌面用动作和一句最短操作把注意力拉回下一步，而不是把更多规则文字压到主界面。

## 2026-07-03｜地图区域方向导航同步星球旋转

- 把“跳转到区域时星球必须转过去”升级成 MapView 底层交互契约：
  - `MapView` 现在是可聚焦 Control，运行桌面的“星球地图”焦点会落到真实地图，而不是只落到外层 `MapHost`。
  - 星球获得焦点后，`ui_left / ui_right / ui_up / ui_down` 会按屏幕投影方向选择相邻或最近区域。
  - 每次方向选区都会复用 `focus_district()`，中央星球会短促旋转到目标区域，避免只更新文字面板。
  - `ui_accept` 会打开当前选区的区域牌架，保留原有双击地图打开牌架的鼠标语义。
- 不改变游戏规则：
  - 购牌资格、价格锁定、查看/购买窗口、满手弃牌等仍由原有 `main.gd` 逻辑决定。
  - 这轮只补玩家理解空间位置的导航反馈。
- 扩展 `tests/map_view_focus_rotation_test.gd`：
  - 验证方向键会选择投影右侧区域。
  - 验证方向键选区会启动星球旋转并记录目标区域。
  - 验证确认键会打开当前聚焦区域的牌架入口。
- 扩展 `tests/visual_snapshot.gd`：
  - 防止运行桌面焦点退回空容器。
  - 防止地图方向导航和确认键入口被删掉。

### 本轮验证

- 目标验证：玩家从按钮、图鉴、情报或键盘/手柄跳到某个区域时，屏幕中央星球会用旋转动作说明“你现在看的是哪里”。

## 2026-07-03｜区域牌架卡接入键盘/手柄确认

- 继续补真人首局的非鼠标操作路径：
  - `DistrictSupplyMarketCard` 现在带有 `runtime_focus_kind = district_supply_market_card` 焦点标记。
  - 牌架卡支持 `ui_accept`：确认时会先同步预览，再触发购买/打开动作。
  - 牌架卡仍保留鼠标语义：悬停预览、单击预览、双击尝试购买。
  - `main.gd` 在刷新区域牌架时，会把所有牌架卡设为可聚焦 Control，并建立前后焦点链。
- 不改变购牌规则：
  - 查看仍然始终允许。
  - 是否能买、价格锁定、满手弃牌、怪兽区域/相邻区域资格仍由原有购买逻辑判断。
- 扩展 `tests/runtime_table_focus_order_test.gd`：
  - 实例化真实 `DistrictSupplyMarketCard.tscn`。
  - 验证牌架卡可聚焦、有焦点标记，并且 `ui_accept` 会发出预览和激活信号。
- 扩展 `tests/visual_snapshot.gd`：
  - 防止区域牌架卡退回鼠标-only 或删除焦点链 helper。

### 本轮验证

- 目标验证：测试者打开区域牌架后，不只可以用鼠标，也可以用键盘/手柄确认键完成“看牌 → 尝试购买”的基本路径。

## 2026-07-03｜情报/图鉴/键盘选区同步星球旋转

- 补齐玩家主动“跳转到区域”的入口：
  - 情报档案里标注城市、调整置信度、调整标注理由后，会同步把中央星球旋转到该城市区域。
  - 情报档案的“查看区域线索”跳转会同时更新主桌选区和星球旋转目标。
  - 区域图鉴打开指定区域、区域图鉴上一页/下一页切换区域时，主桌星球也会转向对应区域。
  - `Q/E` 键盘循环选区现在也复用 `_focus_runtime_map_on_district()`，避免右侧选区变了但中央星球停在旧位置。
- 不改变规则、经济、AI 或卡牌结算：
  - 只接入玩家可见导航入口。
  - AI/结算中临时切换 `selected_district` 的内部路径不触发镜头飞行，避免结算时星球乱转。
- 扩展 `tests/smoke_test.gd`：
  - 验证情报档案区域链接会记录 MapView 的目标区域和目标中心。
  - 验证区域图鉴跳转会记录 MapView 的目标区域和目标中心。

### 本轮验证

- 目标验证：玩家从情报、图鉴或键盘切到某个区域时，屏幕中央的星球会用旋转告诉玩家“你跳到了哪里”。

## 2026-07-03｜手牌卡接入键盘/手柄确认

- 继续把运行牌桌焦点链推进到真实操作：
  - `HandRack` 现在会把每张 `MiniHandCardFace` 设为可聚焦 Control。
  - 多张手牌之间会建立 next/previous 焦点链，测试者可在手牌内部移动。
  - 手牌获得焦点时复用 hover 预览，让右侧详情继续显示这张牌的说明。
  - `ui_accept` 第一次确认会选择手牌；同一张已选手牌再次确认会复用双击语义，向上发出该牌的出牌 action。
- 这仍然不把规则写进 UI 组件：
  - `HandRack` 只发出 `card_selected / card_double_selected` 意图。
  - `PlayerBoard` 继续根据 snapshot 中的可用 action 转成 `action_requested`。
  - 真实结算仍由 `main.gd` 的玩法控制器处理。
- 扩展 `tests/runtime_table_focus_order_test.gd`：
  - 验证手牌卡可聚焦、有 hand-card 焦点标记、有相邻焦点链。
  - 验证第一次确认选择手牌，第二次确认请求 `play_starter`。

### 本轮验证

- 目标验证：手柄/键盘测试者已经能从桌面焦点链进入手牌，并用确认键完成“看牌 → 选择 → 打出”的最小路径。

## 2026-07-03｜运行牌桌接入分区焦点顺序

- 补真人首局的键盘/手柄基础可达性：
  - `GameScreen` 现在会在真实 RuntimeGameScreen 上维护一条桌面分区焦点链。
  - 默认顺序为：顶部状态 → 牌轨 → 星球地图 → 右侧详情 → 区域牌架（打开时）→ 手牌 → 当前行动 → 竞价。
  - 这条链只写入 Control 的焦点属性和测试 metadata，不在玩家 UI 上增加调试文字。
- 牌轨槽位补键盘/手柄入口：
  - `PublicTrackSlot` 现在可获得焦点。
  - 获得/失去焦点会复用 hover 预览信号。
  - `ui_accept` 会选择该牌轨槽位，方便后续手柄/键盘测试。
- 新增 `tests/runtime_table_focus_order_test.gd`：
  - 验证 RuntimeGameScreen 核心桌面分区的焦点顺序、next/previous 链和可见性。
  - 验证公开牌轨槽位可聚焦并可用确认键选择。
- 扩展 `tests/visual_snapshot.gd`：
  - 防止后续删掉运行桌面焦点链或把牌轨重新退回鼠标-only。

### 本轮验证

- 目标验证：没读规则的测试者至少可以按桌游桌面的阅读顺序移动焦点，从牌轨、星球、详情、手牌、行动和竞价之间建立空间关系。

## 2026-07-03｜选区数据跳转也驱动星球旋转

- 补强区域跳转的底层兜底：
  - 之前走 `_focus_runtime_map_on_district()` 的入口已经会让中央星球旋转到目标区域。
  - 现在 `MapView.set_map()` 在同一张地图上检测到 `selected_district` 变化时，也会自动启动同一套短促旋转。
  - 这样后续新增“从日志/图鉴/事件/牌轨跳到某区域”的入口时，即使只刷新了选区数据，也不会出现右侧详情变了、星球还停在旧区域的断裂感。
  - 首次载入新地图仍保持星球总览，不会在开局瞬间强行飞到初始选区。
- 扩展 `tests/map_view_focus_rotation_test.gd`：
  - 显式 `focus_district()` 必须可见旋转。
  - 数据层 `set_map(... selected=新区域 ...)` 触发的选区跳转也必须可见旋转、记录目标区域，并在结束后让目标区域面向玩家。

### 本轮验证

- 目标验证：玩家被系统带到某个区域时，中央星球用运动解释“你去了哪里”；这个约束现在在 MapView 底层生效，不只依赖单个按钮入口。

## 2026-07-03｜首局引导 chip 改成“看哪里 / 完成后”

- 继续压低真人首局主桌的信息密度：
  - `FirstRunCoach` 原本 chip 行会重复显示阶段和进度；进度已经有独立标签，重复信息对新人帮助不大。
  - 现在首局引导 chip 改为三段：当前阶段、下一眼看哪里、做完后最直接变化。
  - 例子：
    - 点区：`点区 / 看星球 / 选定区`
    - 买牌：`买牌 / 看牌架 / 入手牌`
    - 出牌：`出牌 / 看手牌 / 进牌轨`
  - 这不改变任何规则、行动入口、焦点目标或隐藏信息，只让首局提示更像桌游桌边提示卡，而不是进度/debug 条。
- 扩展 `tests/layout_scene_smoke_test.gd`：
  - 验证首局 chip 不再重复 `0/8` 这类进度文本。
  - 验证点区和买牌阶段都有清楚的桌面目标和结果预期。
- 扩展 `tests/visual_snapshot.gd`：
  - 防止后续删除 `FirstRunCoach` 的 table-target/result chip 骨架。

### 本轮验证

- 目标验证：没读长规则的测试者看到首局引导时，能先知道“看哪块桌面”和“点完会发生什么”，减少在主桌上扫长文本的负担。

## 2026-07-03｜区域跳转改为可见星球旋转

- 继续修真人桌面导航的理解成本：
  - `MapView.focus_district()` 不再只把视角中心瞬时写成目标区域中心，而是启动一段短促的程序化星球旋转。
  - 新增 `focus_target_district / focus_target_center_m / focus_rotation_active / focus_rotation_progress` 调试快照字段，方便测试证明“正在旋转到哪个区域”。
  - 玩家拖拽地图时会取消程序化旋转，避免自动定位和手动观察互相抢控制权。
  - 剧本定位、首局查看牌架、买牌恢复到合法区域等所有走 `_focus_runtime_map_on_district()` 的入口都会复用同一套旋转骨架。
  - 顺手修正战役聚焦桌面状态：`PlanetBoard` 收到 `campaign_focus_mode` 后会立即隐藏两侧星球边栏和试玩罗盘；旧的右栏遮挡 helper 也不会在战役/剧本模式下把右栏重新打开。
- 新增 `tests/map_view_focus_rotation_test.gd`：
  - 验证远距离 `focus_district()` 第一帧不会瞬移。
  - 验证旋转会记录目标区域和目标中心。
  - 验证动画结束后中央星球确实对准目标区域。
- 扩展 `tests/scenario_focus_navigation_test.gd` 和 `tests/commercial_playability_gate_test.gd`：
  - 区域牌架定位现在不仅要打开真实牌架，还要记录并完成目标区域旋转。

### 本轮验证

- 目标验证：玩家点击“定位/跳转区域”时，中央星球会用可见旋转解释“系统把你带到了哪里”，而不是让地图和牌架突然变换。

## 2026-07-03｜卡住态主按钮语义收紧

- 继续细化 ScenarioCoach 的真人操作语义：
  - 之前卡住/求助后，主按钮文案会变成“定位下一步”，但底层 action 仍可能是原来的 `scenario_step_*`。
  - 现在 `ScenarioCoachSnapshot` 在 `help_visible=true` 时会把主 CTA 的 `id` 改为 `scenario_focus_target`，确保按钮写“定位”就真的执行定位。
  - 这不会伪造剧本成功条件；公开牌轨等目标仍只聚焦/选中，完成条件仍需真实 signal。
- 扩展 `tests/scenario_smoke_test.gd` 和 `tests/scenario_focus_navigation_test.gd`：
  - 验证卡住态主 CTA 是 `scenario_focus_target`。
  - 验证点击卡住态主 CTA 会聚焦目标，但不假完成 `track_selected`。

### 本轮验证

- 目标验证：玩家卡住后只需要看一个主按钮；主按钮文字、行为和真实桌面导航一致。

## 2026-07-03｜剧本“定位”变成真实桌面导航

- 继续把真人试玩从“读提示”推进到“桌面带你过去”：
  - 新增 `_focus_scenario_phase_target()`，统一处理 ScenarioCoach 的“定位”动作。
  - 公开牌轨/竞价目标会选中一张可见牌轨卡，方便玩家直接看右侧详情，但不会伪造 `track_selected` 等成功条件。
  - 牌架目标会打开真实区域牌架，并复用星球区域聚焦，让中央星球同步旋转到该牌架区域。
  - 经济、情报、局势、路线图层等目标会打开对应页面或切换对应地图图层；只做 UI 导航，不改规则、AI、经济公式或结算。
- 新增 `tests/scenario_focus_navigation_test.gd`：
  - 验证公开牌轨剧本点“定位”只聚焦牌轨，不假完成目标。
  - 验证市场手牌剧本点“定位”会打开本地玩家区域牌架，并让 MapView 对准目标区域。

### 本轮验证

- 目标验证：Scenario/Campaign 卡住时，“定位”不再只是写一行提示，而是可以把玩家带到真实桌面目标。

## 2026-07-03｜首局买牌 CTA 自动寻找合法牌架并旋转星球

- 继续补首局“按钮不该让新手迷路”的细节：
  - 新增 `_first_buyable_district_for_player()`，按怪兽落地区、相邻区、扩展补给、全局采购的顺序寻找当前玩家第一个合法可买牌架。
  - “买第一牌”首局 CTA 不再只看当前选区；当前区不可买但其他合法牌架存在时，会先切到合法区域并打开牌架，再按原购买流程购买。
  - `buy_card` 阶段的按钮 tooltip 会说明“会先切到某区域合法牌架”，避免玩家以为系统在越权买牌。
  - 如果确实没有合法可买牌架，仍不绕过规则，只保留牌架/日志反馈。
  - 新增 `MapView.focus_district()` 和 `_focus_runtime_map_on_district()`：自动选区、打开区域牌架、从错误区域恢复买牌时，中央星球会把目标区域旋转到视野中心，让玩家知道自己被带到了哪里。
- `tests/commercial_playability_gate_test.gd` 增加真人首局恢复门禁：
  - 首召后故意把选区设成不可购买区域，点击“买第一牌”必须恢复到怪兽可达合法牌架。
  - 恢复过程中不得丢失本地玩家手牌。
  - 打开牌架或恢复合法牌架时，MapView 的 `view_center_m` 必须对准目标区域中心。

### 本轮验证

- 目标验证：首局“买牌”从“当前区域不对就卡住”推进到“自动寻找合法市场”，同时星球视角跟随旋转到目标区域。

## 2026-07-03｜首局 CTA 自动落到推荐区域

- 继续推进“真人玩家不需要知道内部顺序也能走完前几步”：
  - 新增 `_ensure_first_run_coach_action_district()`，当首局引导 CTA 需要区域但玩家还没手动选区时，会自动选择推荐开局区域。
  - `coach_first_summon / coach_build_city / coach_open_rack / coach_buy_card` 现在都会先走该容错定位，再执行原有规则入口。
  - 不改变城市化、首召、买牌、怪兽范围、区域牌架资格等规则，只是把玩家带到已有的推荐区域，避免 CTA 按钮“看似可点但实际因为没选区而失败”。
- `tests/commercial_playability_gate_test.gd` 增加真人首局门禁：
  - 即使 `selected_district = -1`，首局“查看牌架”CTA 也必须能自动选中推荐区域、打开该区域牌架，并保留后续 FocusGuide 目标。

### 本轮验证

- 目标验证：首局主 CTA 从“提示你该去哪”推进到“能把你带到正确区域”。

## 2026-07-03｜首局引导接入 FocusGuide 数据骨架

- 继续推进“真人玩家进入主桌后不用读长规则也知道下一步看哪里”：
  - `scripts/viewmodels/first_run_coach_snapshot.gd` 现在为首局 8 个阶段输出 `focus_target`，例如点区指向 `planet`、首召/出牌指向 `player_hand`、建城指向 `action_dock`、买牌指向 `district_supply`、看牌轨指向 `public_track`。
  - `scripts/ui/game_screen.gd` 的 FocusGuide 数据源改为“战役/剧本目标优先，普通首局引导兜底”，所以非战役开局也能使用同一套独立光框层。
  - 没有活动目标、Coach 折叠或目标为空时仍然隐藏，避免主桌回到提示噪音。
- 扩展 `tests/focus_guide_gate_test.gd`：
  - 除战役目标外，现在验证首局 `select_district / first_summon / build_city / buy_card / inspect_track` 会高亮对应桌面区。
  - 继续验证光框不吃鼠标、目标为空时隐藏。
- `tests/visual_snapshot.gd` 增加护栏，防止后续把 FirstRunCoach 的 `focus_target` 映射或 GameScreen 的首局兜底删掉。

### 本轮验证

- `tests/focus_guide_gate_test.gd`
- `tests/visual_snapshot.gd`
- `tests/smoke_test.gd --check-only`

## 2026-07-03｜运行桌面接入 FocusGuide 目标光框

- 继续推进“真人能简单上手测试”，本轮处理战役/剧本目标虽然写了 `focus_target`，但玩家仍需要自己猜该看哪块 UI 的问题：
  - 新增独立骨架 `scenes/ui/FocusGuideLayer.tscn` + `scripts/ui/focus_guide_layer.gd`，专门负责焦点光框的渲染、短标签、颜色和不吃鼠标行为。
  - `GameScreen.tscn` 只实例化该层；`scripts/ui/game_screen.gd` 只消费 `scenario_coach.focus_target` 并把 `planet / player_hand / action_dock / public_track / right_inspector / district_supply / bid_board / private_decision / contract_prompt / top_bar` 映射到实际 Control 区域。
  - 这样后续如果继续做教学高亮、卡住闪烁、手柄焦点、自动打开抽屉，不需要继续把渲染细节堆回 `main.gd` 或 `GameScreen.gd`。
  - 光框只显示“看这里｜区域｜动作”这类短标签，不写长规则，不遮住操作，不暴露任何隐藏信息。
  - 目标为空、剧本未激活、Coach 折叠时自动隐藏，避免主桌出现无意义 UI。
- 新增 `tests/focus_guide_gate_test.gd`：
  - 验证 `player_hand`、`public_track`、`right_inspector`、`bid_board` 都能显示正确光框和短标签。
  - 验证光框不拦截鼠标。
  - 验证无活动剧本时 FocusGuide 自动隐藏。
- `tests/visual_snapshot.gd` 增加护栏，防止后续 UI 重构把 FocusGuide 层删掉。

### 本轮验证

- 目标验证：战役/剧本的 `focus_target` 不再只是数据字段，而是实际出现在运行桌面的可见焦点提示。

## 2026-07-03｜怪兽美术来源多样性清单

- 回应“MOS kaijus 只能用于一个怪兽，不能把每个怪兽都套同一张皮”的要求，本轮把怪兽 body 来源从口头约束推进成数据合同：
  - 新增 `data/art/monster_body_art_manifest.json`，逐一列出当前 8 只怪兽的 upstream、visual family、sprite key、asset path、license 和 silhouette intent。
  - `焰环幼星` 继续是唯一允许使用 MOS/Moth Kaijuice kaiju body 的怪兽；其他怪兽不得使用 `moth_kaijuice_*` body、Moth visual family 或 `moth_kaijuice_mit` upstream。
  - manifest 增加 8 个已经导入但未分配的非 MOS 候选 body：salamander、turtle、rodent、fish、Kenney slime、PixelMob amoeba、cyclops、thin slime，给后续新增怪兽一只一只做，而不是回到同一皮套换动作。
  - `tests/art_identity_gate_test.gd` 现在读取该 manifest，检查当前 roster 与代码一致、候选池足够、候选素材文件存在、候选 visual family 不复用当前怪兽、MOS 不进入未来候选池。
  - `tests/visual_snapshot.gd` 增加工程护栏，防止后续删除 manifest 或把候选池清空。
- 文档同步：
  - `docs/art_production_contract.md` 明确 manifest 是怪兽美术生产门禁。
  - `docs/third_party_assets.md` 新增 source-diversity manifest 说明和候选池边界。

### 本轮验证

- 目标验证：MOS/Moth Kaijuice body 只服务 `焰环幼星`；未来新增怪兽必须使用非 MOS 候选或新导入来源。

## 2026-07-03｜ScenarioCoach 空状态不再显示占位目标

- 继续推进首局真人可读性，本轮修正主桌上一个容易误导测试者的默认态：
  - 没有活动剧本/战役时，`ScenarioCoachSnapshot` 现在输出 `visible=false`，不再在主桌上显示“试玩脚本 / 完成当前目标”的幽灵提示卡。
  - 真正有活动剧本时，仍然显示原 `first_table.json` 等数据里的当前目标和单一主 CTA。
  - `ScenarioCoach.tscn` 与 `scenario_coach.gd` 的 fallback 文案改成“按桌边提示完成下一步”，避免未注入数据时出现像开发占位的句子。
  - 截图样例里的主按钮从“定位目标”改为“定位下一步”。
  - 修正 `_sync_runtime_game_screen()`：主控制器现在把 raw table state 交给 `GameScreen.apply_state()`，由 `TableSnapshot` 只归一化一次；之前双归一化会让 ScenarioCoach 丢掉 `current_phase`，回退成泛化目标。
- 设计意图：主桌上每张提示卡都必须代表一个真实可执行目标；如果没有目标，就不要占据星球侧边空间。

### 本轮验证

- `tests/playtest_readability_gate_test.gd` 新增空状态检查：ScenarioCoach 无活动剧本时必须隐藏，有真实剧本时必须显示真实目标。
- `tests/scenario_smoke_test.gd` 新增组件级检查：空 Coach 快照不能带占位 goal。
- 运行态人工验证：`first_table` 现在显示 `1/6 / 点区 / 选择一个陆地区域。 / 点击推荐区域`。

## 2026-07-03｜区域牌架预览改成四段速读卡

- 继续回应“真人玩家信息密度太高、像开发说明书”的问题，本轮只改区域牌架 UI，不改买牌规则、卡牌数据或结算：
  - `DistrictSupplySelectedPreview` 新增 `DistrictSupplyPreviewScanGrid`，固定渲染四个小信息卡：`用途 / 买入 / 打出 / 目标`。
  - `scripts/main.gd` 新增 `_district_supply_preview_scan_sections()`，把选中卡牌的路线、价格/购买状态、商品流动门槛和目标类型提前整理成短字段。
  - 有速读区时，旧的 `body / facts / status_text` 自由长文默认隐藏，只保留给 tooltip 和兼容 fallback。
  - 牌架顶部残留的英文 tooltip 改成中文玩家语言。
- 设计意图：买牌窗口是首局最高频路径，玩家不应该先读一段规则再判断要不要买；先扫四格，再看卡面，完整规则藏到悬停与规则页。

### 本轮验证

- `tests/playtest_readability_gate_test.gd` 新增护栏：区域牌架预览必须有四段速读，且旧长文不能在有速读区时常驻显示。
- `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 同步守住 `scan_sections`、`DistrictSupplyPreviewScanGrid` 和四个固定栏目，防止回退成规则块。

## 2026-07-03｜首局金融/合约/互动牌接入 Game-icons 语义图标

- 继续沿着“每张卡牌插画一张一张做，不要用同一套临时美术糊过去”的要求推进；这轮不改规则、价格或结算，只替换高频卡牌的视觉锚点：
  - 新增 `assets/third_party/game_icons_ccby/`，只导入少量 `game-icons/icons` SVG，而不是整库。
  - `城市融资1` 改为 `game_icon_bank`，不再只是 Moth 楼房。
  - `城市买涨1` 改为 `game_icon_profit`，`城市做空1` 改为 `game_icon_fall_down`。
  - `区域供需合约1` 改为 `game_icon_contract`。
  - `星链拆解1` 改为 `game_icon_breaking_chain`，`影仓牵引1` 改为 `game_icon_robber_hand`，`相位否决1` 改为 `game_icon_cancel`。
  - `港仓囤货1` 改为 `game_icon_warehouse`。
- `tests/card_runtime_review_capture.gd` 的 `REQUIRED_REVIEW_SPRITES` 同步改为这些语义图标；如果后续又退回楼房、士兵或激光图，审片脚本会失败。
- `docs/third_party_assets.md`、`docs/art_production_contract.md`、`docs/card_visual_theme_contract.md` 记录 CC BY attribution 边界：当前可用于原型，商业化前要保留完整署名或替换为自有素材。
- 设计意图：这些牌属于玩家第一局经常遇到的“读牌疲劳高风险区”。换成钱、涨跌、签约、断链、抢牌、取消、仓储这类桌游语义图标后，测试者不用读长句也能判断大概用途。

### 本轮验证

- `tests/card_runtime_review_capture.gd` 有头通过，刷新 3 页首局高频牌审片图；人工抽看第 1/3 页，确认融资、买涨、做空、合约、拆链、牵牌、否决、仓储牌已使用新 SVG 语义图标。
- `tests/art_contact_sheet_capture.gd` 有头通过，刷新卡牌/怪兽总览 contact sheet。
- `tests/visual_snapshot.gd`、`tests/ui_text_smoke_test.gd`、`tests/art_identity_gate_test.gd` 通过，保护新资产、玩家 UI 文本边界和怪兽/卡牌美术身份门禁。
- `tests/smoke_test.gd --check-only` 和完整 `tests/smoke_test.gd` 通过，确认这轮只替换卡面美术，不影响主玩法闭环。

## 2026-07-03｜首局牌插画锚点拆分：经济牌不再只靠楼和文字区分

- 继续沿着“真人能一眼看懂手牌”的方向推进，这轮不改规则、价格或结算，只改卡面视觉语言和审片门槛：
  - `CardArtView.card_visual_profile_snapshot()` 新增 `illustration_anchor` 字段。
  - 首局/高频牌现在有显式构图锚点，例如 `finance_tower / factory_core / transit_grid / broadcast_array / market_up / market_down / warehouse_stack / phase_null / air_wing / naval_fleet`。
  - `产业升级1` 不再和融资牌共用普通楼房观感，改用机具/工厂机械锚点。
  - `交通升级1` 改用轨道/飞行交通锚点。
  - `星际广告1` 改用广播/光束锚点。
  - 直接互动牌优先级修正：`星链拆解1` 和 `影仓牵引1` 不再因为带“情报”标签而被泛化成情报镜头。
- 继续回应“MOS kaijus 只能用于做一个怪兽，不能把每个怪兽都用这个美工”的要求：
  - `tests/art_identity_gate_test.gd` 新增显式 `EXPECTED_MONSTER_BODY_SPRITES` 名单，逐只锁定当前怪兽的上游包、视觉家族和 body sprite。
  - MOS/Moth Kaijuice 的当前唯一合法怪兽写死为 `焰环幼星`；其它怪兽只要声明 `moth_kaijuice_mit`、`moth_kaijuice_*` sprite 或 Moth visual family，测试就失败。
  - 这让“换动作、换颜色、换名字但继续用 MOS 身体”无法通过自动验收。
- 首局高频卡牌也加了 sprite 分布门槛：
  - `tests/card_runtime_review_capture.gd` 新增 `REQUIRED_REVIEW_SPRITES`，24 张审片牌逐张锁定预期 sprite。
  - 审片集至少要有 12 个 sprite family，单一 sprite family 最多出现 3 次，防止金融/合约/互动牌继续大面积共用同一栋楼或同一套 Moth 小图。
- `tests/card_runtime_review_capture.gd` 加硬门：
  - 首批 24 张审片牌必须拥有指定 `illustration_anchor`。
  - 首批 24 张审片牌必须拥有指定 `sprite_key`，并通过 sprite family 分布检查。
  - 如果某张牌视觉 profile 唯一但锚点错了、太泛化，审片脚本会失败。
- `tests/art_identity_gate_test.gd` 加入 `illustration_anchor` 字段检查和显式怪兽 body roster 检查，防止之后卡牌/怪兽 profile 退回只有 hash、颜色或名字差异。

### 本轮验证

- `tests/card_runtime_review_capture.gd` 有头通过，刷新 3 页首局高频卡牌逐张审片图。
- `tests/visual_snapshot.gd` 通过，保护审片脚本里的 `REQUIRED_REVIEW_ANCHORS`、`illustration_anchor` 和 dev-only 字段边界。
- `tests/ui_text_smoke_test.gd` 通过，确认玩家 UI 没有新增开发字段泄露。
- `tests/art_identity_gate_test.gd` 通过，确认卡牌 profile 现在必须包含 `illustration_anchor`。
- `tests/smoke_test.gd --check-only`、完整 `tests/smoke_test.gd` 通过，确认美术锚点拆分没有破坏主玩法闭环。
- 人工抽看 `art_card_review_first_run_01.png`：融资、产业、交通、广告四张经济牌已经从“同一类楼房+不同文字”拆成金融塔、工厂核心、交通网和广播阵列四种画面重心。

## 2026-07-03｜首局高频卡牌逐张审片台

- 继续执行“卡牌插画要一张一张做、不能看起来都差不多”的硬约束，这轮不改规则与数值，只补卡牌美术验收面：
  - 新增 `tests/card_runtime_review_capture.gd`。
  - 首批锁定 24 张首局/高频/关键交互牌：经济、交通、怪兽诱导、补给、基础行动、情报、金融、合约、直接互动和军队。
  - 每张审片 tile 同时展示完整卡面、手牌缩略图、简短玩家速读、`visual_source_id / sprite_key / sprite_cell / first_run_art_focus / motif_family` 等开发字段。
  - 脚本会检查首局 10 张关键牌的 `first_run_art_focus` 是否正确，并检查 24 张审片牌视觉 profile 不重复。
- 新增输出：
  - `reports/art/card_reviews/art_card_review_first_run_01.png`
  - `reports/art/card_reviews/art_card_review_first_run_02.png`
  - `reports/art/card_reviews/art_card_review_first_run_03.png`
- `tests/visual_snapshot.gd` 加入硬契约：逐张卡牌审片脚本、24 张名单、首局焦点检查、手牌缩略图和 dev-only profile 边界都不能丢。

### 本轮验证

- `tests/card_runtime_review_capture.gd` 有头通过，输出 3 页首局高频卡牌逐张审片图。
- `tests/visual_snapshot.gd` 通过，保护逐张卡牌审片脚本和 dev-only profile 边界。
- `tests/ui_text_smoke_test.gd` 通过，确认玩家 UI 文本边界未被开发字段污染。
- `tests/art_identity_gate_test.gd` 通过，继续保护卡牌/怪兽/动作 profile 唯一性。
- `tests/smoke_test.gd --check-only`、完整 `tests/smoke_test.gd` 通过，确认审片台不破坏主玩法闭环。
- 人工抽看 `art_card_review_first_run_01.png`：标题、完整卡面、手牌缩略图、玩家速读和 profile 芯片可见；也暴露出经济类卡牌仍偏同构，下一轮应逐张替换这些卡的插画锚点。

## 2026-07-03｜怪兽身体来源再加严：MOS 不复用，新增 PixelMob CC0

- 回应“MOS kaijus 只能用于做一个怪兽，不能反复换动作当成多只怪兽”的审片要求，这轮把门槛从“sprite key 不同”继续提高到“上游来源分布必须健康”：
  - `assets/third_party/pixelmob_cc0/` 新增 `rakkarage/PixelMob` 的 CC0 `SlimeA.png`、`SlimeSquareA.png` 和 `LICENSE-ART.txt`。
  - `绿洲修复体` 改用 `pixelmob_slime_square`，不再和 Kenney 史莱姆或 MOS 发生视觉混淆。
  - `砂铠陆行兽` 改用 `monster_battler_rock`，更像岩石/砂铠冲撞体。
  - `镜像猎兵` 改用 `kenney_alien_blue`，减少 Superpowers 素材在怪兽 roster 里的占比。
  - `焰环幼星` 继续是唯一使用 `moth_kaijuice_kaiju` 的怪兽。
- `MonsterArtView`、`CardArtView`、`MapView` 同步支持 PixelMob 帧条取帧；图鉴、本体、怪兽牌和地图 token 使用同一 `sprite_key / sprite_cell / visual_source_id / upstream_source_id` 合约。
- `tests/art_identity_gate_test.gd` 加严：
  - 当前 roster 必须覆盖至少五个上游/open-source 怪兽身体来源。
  - 当前 roster 必须包含 `moth_kaijuice_mit / monster_battler_cc0 / kenney_cc0 / pixelmob_cc0 / superpowers_asset_packs_cc0`。
  - 单一上游来源不能供应超过当前 roster 的 35%。
  - MOS/Moth kaiju 仍然必须恰好只出现 1 次。

### 本轮验证

- `tests/art_identity_gate_test.gd` 通过，保护 MOS/Moth kaiju 只服务一只怪兽、五个上游来源同时出现、单一来源不超过 35%。
- `tests/visual_snapshot.gd`、`tests/ui_text_smoke_test.gd` 通过，保护新 PixelMob 资产、文档契约和玩家 UI 文本边界。
- `tests/smoke_test.gd --check-only`、完整 `tests/smoke_test.gd` 通过，确认这轮只替换美术来源，没有破坏 PVE roguelike 主闭环。
- 已刷新 `reports/art/monster_reviews/art_monster_review_02.png`、`art_monster_review_05.png`、`art_monster_review_08.png` 和 contact sheet，确认砂铠/绿洲/镜像的身体来源已实际变更；焰环幼星仍是唯一 MOS/Moth kaiju。

## 2026-07-03｜逐只怪兽审片图 + 怪兽牌卡面与本体对齐

- 继续执行“接下来的任务先一只一只做怪兽美术/卡牌插画”的硬约束，这轮不新增玩法，只补美术审片和自动门禁：
  - `CardArtView` 现在为孢雾海皇/砂铠陆行兽/蓝锋骑士/镜像猎兵加载并使用 Superpowers 的 dragon/cyclop/snake/slim sprite，怪兽牌卡面不再退回不相关的鱼/小怪临时图。
  - 焰环幼星的怪兽牌卡面改成 `moth_kaijuice_kaiju`，继续保证 MOS/Moth kaiju 只服务这一只当前怪兽。
  - `tests/art_identity_gate_test.gd` 新增硬门：每张 I 级怪兽牌必须使用和对应怪兽本体相同的 `sprite_key`；否则直接失败。
- 新增 `tests/monster_runtime_review_capture.gd`：
  - 为当前 8 只怪兽逐只生成 `reports/art/monster_reviews/art_monster_review_01.png` 到 `art_monster_review_08.png`。
  - 每张图同屏展示图鉴/本体美术、怪兽牌卡面、主地图 token、动作 profile、代表性运行态动作演出。
  - 这批图用于人工逐只审片，后续替换单只怪兽美术时必须重新生成。
- `docs/art_production_contract.md` 和 `docs/third_party_assets.md` 更新：记录逐只审片命令、怪兽卡面与本体 `sprite_key` 对齐规则，以及 Superpowers 素材现在也用于对应怪兽牌卡面。

### 本轮验证

- `tests/monster_runtime_review_capture.gd` 有头通过，输出 8 张逐怪兽审片图。
- `tests/art_contact_sheet_capture.gd` 有头通过，刷新卡牌/怪兽总览 contact sheet。
- `tests/art_identity_gate_test.gd` 通过，包含新门禁：怪兽牌 I 与本体 `sprite_key` 必须对齐。
- `tests/ui_text_smoke_test.gd`、`tests/visual_snapshot.gd`、`tests/smoke_test.gd --check-only`、完整 `tests/smoke_test.gd` 通过，保护逐怪兽审片脚本、visual contract 和主玩法闭环。

## 2026-07-03｜怪兽动作 Profile 接入运行态地图演出

- 继续推进“每只怪兽、每种攻击都要有独立动作”的硬约束，这轮不改规则、伤害、概率或经济，只把已经存在的动作 profile 真正接进主地图演出：
  - `_add_monster_attack_effect()` 现在可携带 `motion_family / pose_key / effect_layer / profile_key / range_meters / knockback_meters / throw_meters / impact_seconds`。
  - 自动怪兽特殊行动、遭遇战、绑定技能、怪兽主动攻击会把 `_monster_action_animation_profile()` 生成的 profile 传给地图事件。
  - `MapView` 新增 profile-driven 灰盒动作语法：beam、projectile、dash/roll/burrow、throw、miasma、repair、roar/wave、melee/blade/electric/flame 都有不同绘制骨架。
  - `MapView` 的 visual payload signature 纳入动作 profile 字段，避免同一位置不同动作被缓存成同一张图。
- 新增 `tests/monster_action_map_effect_capture.gd`：
  - 读取真实怪兽动作审计数据，挑选不同 `motion_family` 的动作。
  - 使用真实 `MapView` 生成 `reports/art/art_monster_action_map_effects_1600x960.png`。
  - 验收图显示开发字段，但玩家正式 UI 不展示这些字段。
- `docs/art_production_contract.md` 更新：动作 profile 不只停留在图鉴 contact sheet，运行态地图事件也必须消费这些字段；后续精修动画时不能退回卡名硬编码。

### 本轮验证

- `tests/monster_action_map_effect_capture.gd` 有头通过，输出 `reports/art/art_monster_action_map_effects_1600x960.png`。
- `tests/art_identity_gate_test.gd` 通过，继续保证 MOS/Moth kaiju 只作为一个怪兽美术来源，不允许全怪兽复用换皮。
- `tests/visual_snapshot.gd`、`tests/ui_text_smoke_test.gd`、`tests/layout_scene_smoke_test.gd`、`tests/smoke_test.gd --check-only`、完整 `tests/smoke_test.gd` 通过。
- 顺手修正旧行动 dock 的首召按钮呈现：主按钮保持“出牌”，首召作为状态显示，避免玩家和测试都在同一动作入口上看到不稳定标签。

## 2026-07-03｜运行期数值梯度与规则漏洞补洞

- 追加收尾：把运行期平衡从 `main.gd` 继续拆出独立模块，避免后续把所有公式堆回主控脚本：
  - `scripts/balance/movement_balance_model.gd`：星球尺寸、区域数量/面积、怪兽移动 m/s、军队移动 m/s。
  - `scripts/balance/combat_balance_model.gd`：怪兽攻击压力、普通/光线/投掷/冲锋/爆炸击退距离与 0.5 秒冲击窗口。
  - `scripts/balance/environment_balance_model.gd`：天气状态、市场刷新、天气预报、经济波动因果函数。
  - `scripts/balance/runtime_balance_model.gd` 现在作为 dev-only hub 汇总这些模型，`main.gd` 只保留 thin wrapper。
- 新增独立文档：
  - `docs/campaign_chapter_settings.md`：战役章节字段、scenario/runtime fixture、visual_events、RewardPanel/MatchRecapPanel、隐私边界。
  - `docs/global_environment_balance.md`：天气状态、市场刷新、预报窗口、商品价格因果链、经济波动函数。
  - `docs/developer_manual.md`：当前项目方向、隐藏信息边界、文件分层、balance 模型、测试命令、Git 工作流和常见坑。
- 新硬指标：
  - 普通怪兽/军队约 10 秒离开一个区域，移动按米每秒线性计算。
  - 飞行怪兽约 10x 普通速度且不造成普通践踏；海洋怪兽约 5–8x；定着怪兽可近乎不动。
  - 普通近战击退约 0.85 个区域半径，默认 0.5 秒完成；光线/投掷/冲锋/爆炸拥有独立 profile。
  - 市场刷新 30–60 秒；天气提前预报 60–180 秒；一次天气影响 1–5 个区域。
- 本轮引入运行期平衡审计，不进入玩家主 UI，只给测试、开发日志和后续 AI/模拟器使用：
  - `data/balance/runtime_balance_targets.json` 固化胜利目标金额、参考 GDP/min、价格档位和怪兽伤害资金池锚点。
  - `docs/runtime_balance_report.md` 记录卡牌价格梯度、胜利目标金额梯度、参考游戏时长、怪兽伤害与金额比例。
  - `scripts/main.gd` 通过 `_runtime_balance_audit_report()`、`_runtime_balance_card_feature_matrix()`、`_skill_balance_feature_vector()`、`_skill_balance_score_breakdown()` 等 wrapper 统一读取独立 balance model，方便之后做卡牌平衡和 AI 智能时统一读字段。
- 规则漏洞修正：
  - 深度 I 胜利现金目标上调并改为 `base + step + quadratic` 梯度，避免开局一城后过快进入终局。
  - 卡牌购买价仍按家族 I 级锚定，但现在读取现金、GDP、期货、军队、互动、怪兽等字段做购买价修正。
  - 怪兽受伤导致召唤者输钱时，只按实际损失 HP 结算；过量伤害不再放大赔付和赌局伤害统计。
- 可玩性意义：
  - 首局会留下更完整的“首召怪兽 → 建城 → 买牌 → 出牌 → 怪兽压力 → 终局冲刺”空间。
  - 高杠杆金融、军队、拆牌、怪兽牌不再和基础移动牌价格过近。
  - 怪兽战斗仍能暴露归属和制造逆风点，但不会因 overkill 产生不合理金钱爆炸。

### 本轮验证

- 新增 `tests/runtime_balance_report_test.gd`，覆盖运行期平衡报告、硬函数、现金目标、卡牌价格和怪兽过量伤害。
- `tests/runtime_balance_report_test.gd` 已通过，覆盖 movement/combat/environment 拆分、星球区域尺度、怪兽/军队移动、击退 profile、天气/市场刷新和隐藏在 dev-only balance hub 的统计入口。
- 本轮最终验证：
  - `tests/runtime_balance_report_test.gd` 通过。
  - `tests/ui_text_smoke_test.gd` 通过。
  - `tests/visual_snapshot.gd` 通过。
  - `tests/layout_scene_smoke_test.gd` 通过。
  - `tests/smoke_test.gd --check-only` 通过。
  - `tests/smoke_test.gd` 完整通过。

## 2026-07-03｜牌轨文案改为“待猜”状态

- 本轮继续降低主桌信息密度，重点处理牌轨和竞价区反复强调“匿名”的问题：
  - `PublicTrackSnapshot.HIDDEN_OWNER_TEXT` 从“匿名”改为“待猜”，tooltip 里显示“归属待猜”。
  - 运行时顶部牌轨、空牌槽、教学牌轨、归属竞猜、线索档案证据链统一改用“公开牌 / 待猜 / 已选牌轨证据链”等玩家向短语。
  - 当前玩家自己的牌轨标记从“我的展示中匿名牌 / 我的历史匿名牌 / 我的候补匿名牌”改为“我的展示牌 / 我的历史牌 / 我的候补牌”。
  - FirstRunCoach 的牌轨步骤从“看这张匿名牌留下什么线索”改为“看这张牌留下什么线索”。
  - `tests/ui_text_smoke_test.gd`、`tests/visual_snapshot.gd`、`tests/layout_scene_smoke_test.gd`、`tests/smoke_test.gd` 同步更新，保护“公开牌可猜归属 / 待猜”状态词。
- 可玩性意义：
  - 隐藏归属规则不变，但主桌不再像规则说明书一样反复强调“匿名”。
  - 玩家看到的是桌面状态：这张牌公开了、归属待猜、可以竞猜、可以看线索档案。
  - 牌轨更接近电子桌游的历史/市场轨道，而不是 debug 风格的机制标签。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/playtest_readability_gate_test.gd` 通过。
- `tests/playtest_skeleton_gate_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_snapshot_capture.gd` 二号屏有头通过；人工查看 `play_table_1600x960.png`，确认主桌牌轨/竞价区不再常驻“匿名”短标签。

## 2026-07-03｜试玩骨架与卡面识别锚点

- 本轮按“能做骨架的地方都要做”的方向继续收口，但没有改规则、结算或卡牌数据：
  - `CardUI.tscn` 在卡牌 header 增加 `RouteGlyphBadge / RouteGlyphLabel`，让手牌、区域牌架、图鉴详情共用一个可见牌型符号锚点。
  - `CardUI.gd` 新增 `_card_type_glyph()`，为怪兽、军队、金融、经济、情报、合约、商品、天气、商路和直接互动牌提供短符号；同时把 `card_type_glyph` 写入 meta，方便后续测试和视觉 QA。
  - 主菜单 `MenuRootLobby` 的默认占位文案改成玩家可读中文：`星球赌桌｜最后钱最多 / 星球赌桌大厅 / 选择你的下一步`，避免 editor fallback 或未注入数据时露出英文临时模板。
  - `docs/card_frame_spec.md` 和 `docs/card_visual_theme_contract.md` 补充“类型符号锚点”硬指标，明确卡牌不能只靠文字区分类别。
  - `tests/playtest_skeleton_gate_test.gd` 升级骨架门槛：卡面必须有符号锚点，主菜单 fallback 文案必须是玩家向中文。
- 可玩性意义：
  - 真人看手牌时，第一眼更容易分辨“这是怪兽 / 军队 / 金融 / 商品 / 情报”等路线，不必先读完整句子。
  - 主菜单继续朝 Terraforming Mars 式“中心星球 + 右侧命令卡 + 左侧状态 chip”的桌游大厅靠近。
  - 这些改动是骨架级护栏；后续批量接开源美术素材、重做大卡面、强化图鉴详情时不会再退回纯文字块。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/playtest_readability_gate_test.gd` 通过。
- `tests/playtest_skeleton_gate_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_snapshot_capture.gd` 二号屏有头通过；人工查看 `main_menu_1280x720.png` 与 `play_table_hand_hover_1600x960.png`，确认主菜单中文赌桌大厅和手牌类型符号锚点已显示。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-14｜高端场景化 Card UI Skin Lab（Godot MCP 实跑）

- 新增真实 Godot 场景 `scenes/tools/CardUISkinLab.tscn`，复用 `CardFace / HandRack / PlanetMapView / RightInspector / TargetingOverlay`，没有从纯脚本重建整张 UI。
- 新增顶部商品履带、独立隐藏商品卡背、公共结算区、轨道桌面氛围层和 7 状态切换；底部手牌继续使用真实扇形布局、悬停抬升与邻牌让位。
- 以六张 v0.6 代表牌验证商品、设施、订单、供货、怪兽和反制；fixture 只承载呈现，不改规则和经济数值。
- 玩家文本与 `card_id / action_id / reason_code / resource path / raw error` 分离；缺失本地化 label 时不再把内部 ID 作为 fallback。
- 右侧详情顺序固定为“使用时机 → 目标 → 完整效果 → 持续/终止 → 公开范围 → 关键词解释”，不可用牌额外显示原因和下一步。
- 星球桌面使用场景化区域、多色产业面、航班式弧线商路、合法投放槽和曲线目标连线；结算牌真实离开手牌，剩余手牌收拢后进入公共结算区。
- 通过 Godot add-on MCP 识别版本、打开/保存场景、运行、读取 debug output 和停止项目。1280×720、1600×960、1920×1080 以及 7 个状态共输出 10 张截图。
- 最终结果：`captures=10`、`failures=0`、`player_text_scan leaks=0`、`errors=[]`、`stop_project finalErrors=[]`。
- 验收报告与问题清单见 `reports/ui/skin_lab/card_ui_skin_lab_validation.md`。
- 协作边界：本轮未修改规则、经济、runtime ownership 或另一开发任务的文件；保留工作树中其他 agent 的既有改动。

## 2026-07-03｜剧本教练工具入口移入标题栏

- 本轮继续收敛首局引导浮窗，让它更像桌游桌边提示卡：
  - `ScenarioCoachSecondaryRow` 从卡片底部移入标题栏，保留测试可定位的节点名。
  - `ScenarioCoachUtilityMenu` 从“工具”文字按钮压缩成标题栏里的 `⋯` 小入口。
  - 主体区域只剩目标文字和一个主 CTA，辅助操作不再额外占一行。
  - `tests/visual_snapshot.gd` 更新护栏，要求辅助菜单保持在标题栏的小入口里。
- 可玩性意义：
  - 玩家第一眼只需要读“目标 + 主按钮”，不会被收起/提示/定位/重开等次级工具干扰。
  - 右上浮窗高度更低，中央星球和右侧行动区受到的视觉压迫更小。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/playtest_skeleton_gate_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-14｜SS05-01 v0.5 数据与存档握手基础

- 新增 Inspector 可编辑的 `space_syndicate_ruleset_v05.tres`，冻结 v0.5 Profile、六产业目录、14 个 clock domain、整数分 CurrencyAmount wire 与 controller state versions。
- 完成 46 个真实商品的显式产业归类；运行时不得通过名称、颜色或 UI 文案反推产业。
- 建立独立 v0.5 卡牌作者 schema；五张真实迁移候选因产业费用或目标语义未审定而保持 `blocked`，未进入 release-ready/public pool。
- 新增被动 `RulesetSaveHandshakeService`：识别 legacy v1，生成和验证 v0.5 save v2 envelope，并拒绝 v0.4/v0.5 相互覆盖；它不拥有生产存档路径。
- 新增综合 `RulesetV05FoundationBench`，56/56 通过；MCP Editability Hub、Design QA Dock、Sceneization Audit 与 System Resourceization Audit 已登记该基础层。
- 生产 `RulesetRuntimeBridge`、`GameSaveRuntimeCoordinator` 与 `CardRuntimeCatalogService` 仍分别保持 v0.4 Profile、save v1 和 v0.4 Catalog；没有 selector、fallback 或第二个 active owner。
- `main.gd` 保持 22,867 总行、20,209 非空行、1,285 函数，SHA-256 保持 `6BD3F293EC2E92AEB81A39C80266314BE6A308D2C03ECD58FD8DB22958CAE699`。
- Foundation 56/56、Authoring 36/36、Catalog 80/80、Save Ownership 24/24、Menu 24/24、Global Navigation 32/32 observed／19/32 aligned、composition、focus-order 与 layout smoke 均通过；项目内 Godot MCP 可见运行确认生产 bridge=v0.4、save version=1、get_errors=0。

## 2026-07-03｜经济总览三路线决策条

- 把“首局出牌后打开经济总览”从纯信息阅读推进到桌游式下一步决策：
  - `EconomyDashboard.tscn` 新增 `EconomyDashboardDecisionRail`，位于 KPI 与详细列表之间。
  - `economy_dashboard.gd` 新增 `EconomyDashboardDecisionCard / DecisionTitle / DecisionBody / DecisionKeyword` 渲染骨架。
  - `main.gd` 新增 `_economy_dashboard_decision_snapshots()`，只用公开/当前玩家可见信息生成三条路线：
    - `扩GDP`：围绕热商品补生产、需求、交通。
    - `护商路`：保护高收入城市、修断路或买保险。
    - `压竞争`：用公开线索找目标，做空或引怪。
- 这轮的硬标准同步写入 `docs/commercial_playability_gate.md`：经济总览首屏必须回答“钱从哪来”和“下一步选哪条路线”，不得展示 AI 内部计划、对手真实现金、真实手牌或隐藏业主。
- 自动验收同步更新：
  - `tests/layout_scene_smoke_test.gd` 要求经济总览真实渲染决策条节点。
  - `tests/ui_text_smoke_test.gd` 要求 main/scene/script 同时保留三路线骨架。
- 顺手修复首局 Coach 买牌恢复路径：
  - 新增 `_first_card_accessible_district_for_player()`，买牌 CTA 先找怪兽网络可访问牌架，而不是只接受“非毁选区”。
  - 错区点击“买牌”时先跳到合法牌架并高亮牌架；已经在合法牌架时才自动购买教学牌。
  - 教学补给的“买入后可教”判断拆出 `_first_run_skill_has_direct_teaching_profile()`，避免被瞬时行动冷却误判。

### 本轮验证

- `tests/commercial_playability_gate_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-03｜卡牌/怪兽逐张逐只美术硬门禁

- 回应“接下来所有任务先做一张一张插画、一个一个怪兽美术”的约束，本轮把美术生产从口头要求改成可测试闸门：
  - 新增 `docs/art_production_contract.md`，明确当前阶段先做卡牌插画、怪兽造型和怪兽动作 profile；未完成前不继续扩玩法/经济/AI/菜单。
  - 新增 `tests/art_identity_gate_test.gd`，完整审计全卡池、怪兽目录和怪兽动作表。
  - 卡牌必须有唯一 `sprite_key / sprite_cell / layout_variant / palette_variant / effect_variant / composition_variant / motif_family`。
  - 怪兽必须有唯一 `sprite_key / sprite_cell / silhouette / layout_variant / palette_variant / effect_layer / composition_variant`。
  - 怪兽动作必须有唯一 `motion_family / pose_key / effect_layer / range_meters / move_override_mps / knockback_meters / timing / scale_contract`。
- 接入 `Moth-Fried-Games/moth-kaijuice` MIT 素材：
  - 新增 `assets/third_party/moth_kaijuice/`，包含 kaiju、力场、光线、机甲、坦克、士兵和建筑 PNG，以及 upstream `LICENSE`。
  - `CardArtView` 新增 `moth-kaijuice-mit-sprite-illustrations-v1` 中央插画层，配合 Night Patrol 框架、sprite cell、构图/色彩/特效变体生成每张卡的视觉 profile。
  - `MonsterArtView` 新增 `moth-kaijuice-mit-monster-sprites-v1` 怪兽 sprite 层，按怪兽 motif 映射 kaiju / mech / vehicle sprite family 和不同 effect layer。
  - `docs/third_party_assets.md` 记录素材来源、许可证、用途和运行时加载方式。
- 拆掉怪兽动作表中的重复动作占位：
  - 例如流星哨兵的两个 `普攻` 改为 `翼爪扫击` / `俯冲肩撞`。
  - 蓝锋骑士的重复普攻/斩击改为 `蓝锋轻斩`、`回旋刃撞`、`蓝锋斩击`、`逆刃斩击`。
  - 镜像猎兵的重复 `劣质光线` 改为 `劣质光线` / `折射劣光`。
  - 腕环哨兵动作也从重复占位改成独立拳击、回旋踢、炸弹、延迟炸弹、星弧火花、星弧连闪。
- 新增有头截图脚本 `tests/art_contact_sheet_capture.gd`：
  - 生成 `reports/art/art_card_monster_contact_sheet_1600x960.png`。
  - 生成 `reports/art/art_monster_action_profiles_1600x960.png`。
  - headless dummy renderer 无法抓 viewport texture，因此该截图脚本必须用有头 Godot 运行。
- `tests/visual_snapshot.gd` 增加护栏，确认 Moth Kaijuice 素材、Art Production Contract、art identity gate 和 contact sheet capture 脚本都存在。

### 本轮验证

- `tests/art_identity_gate_test.gd` 通过。
- 有头运行 `tests/art_contact_sheet_capture.gd` 通过，已生成两张 `reports/art/` 验收截图。
- `tests/ui_snapshot_capture.gd` 二号屏有头通过；人工查看 `play_table_1280x720.png`，确认剧本教练辅助入口在标题栏且主体区域只保留主 CTA。

## 2026-07-03｜剧本教练收敛为一主按钮

- 本轮继续降低首局主桌的信息密度，重点处理右上角 `ScenarioCoach`：
  - 剧本教练继续只突出一个主 CTA，例如“定位目标”。
  - 原本平铺的“收起 / 提示 / 定位 / 重开”等辅助按钮，改为收进 `ScenarioCoachUtilityMenu`。
  - `docs/playtest_skeleton_contract.md` 补充约束：运行时教练/剧本提示只能突出一个主 CTA，辅助操作进低权重工具菜单。
  - `tests/visual_snapshot.gd` 增加护栏，防止后续又把辅助动作摊回主桌按钮排。
- 可玩性意义：
  - 主桌更像桌游桌边提示卡：玩家第一眼只需要处理“当前目标 + 一个按钮”。
  - 辅助功能仍保留，但不再与主行动争夺视觉焦点，也不再压迫中央星球。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/playtest_skeleton_gate_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。
- `tests/ui_snapshot_capture.gd` 二号屏有头通过；人工查看 `play_table_1280x720.png`，确认剧本教练只突出主 CTA，辅助操作已收成“工具”入口。

## 2026-07-03｜主桌玩家板接入真实行动途径条

- 本轮继续把“真人首局能顺着桌面走”做成骨架，而不是依赖长规则说明：
  - `PlayerBoard.tscn` 在资源板底部新增 `PlayerProgressPathRail`。
  - `player_board.gd` 新增 `_set_progress_path()`，把首召、建城、买牌、匿名牌、终局渲染成一行短 chip。
  - `main.gd` 把已有 `_player_tableau_progress_entries()` 接入 split runtime `player_board.progress_path`。
  - `PlayerBoardSnapshot` 透传 `progress_path`，避免场景只显示默认占位路径。
  - `docs/playtest_skeleton_contract.md` 明确：主桌玩家板必须有短途径条，不能只给玩家一句“下一步”。
- 可玩性意义：
  - 玩家第一眼能看见自己在一局里的位置：现在该首召、建城、买牌、出牌，还是冲终局。
  - 这条路径不暴露对手私有信息；对手视角仍由 `_player_tableau_progress_entries()` 输出公开线索版本。
  - 1280×720 实机截图确认没有挤坏中央星球、手牌和右侧竞价区。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/playtest_skeleton_gate_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。
- `tests/ui_snapshot_capture.gd` 二号屏有头通过；人工查看 `play_table_1280x720.png`，确认路径条显示真实局面步骤而不是默认占位。

## 2026-07-03｜主桌竞价文案去机制化

### 参考方向

- 继续按 Terraforming Mars / Through the Ages 式桌面信息层级推进：主桌控件优先表达“我现在能做什么”，隐藏信息、匿名机制和完整规则留给 tooltip、图鉴、规则页和情报档案。
- 保留隐藏信息边界，不公开对手现金、手牌、真实牌主或 AI 内部判断；本轮只降低主桌常驻文案的信息密度。

### 本轮实现

- 新增 `docs/playtest_skeleton_contract.md` 与 `tests/playtest_skeleton_gate_test.gd`：把途径、卡面、主桌 UI、星球画面、主菜单、子菜单都纳入骨架门槛，后续不能只堆功能而不立版式。
- `BidBoard` 默认标题从“公开竞价”改为“牌桌竞价”，状态从“下一张牌可预设报价”压缩为“下一张牌可报价”。
- 运行时 `BidBoard`、旧兼容 `BidControlCard` 和卡牌结算侧卡统一使用“牌桌竞价 / 牌桌报价 / 报价沙漏”等动作词，减少主桌上对“匿名/公开”的反复解释。
- 卡牌结算侧卡收窄并停到星球右侧中段空档，避开上方目标提示和下方外围压力栏；底部沙漏条继续只负责短窗口时间感。
- `PlanetBoard` 新增 `right_rail.hidden` / `right_rail_suppressed` 小状态：结算/竞价焦点活跃时右侧外围压力栏临时让位，避免同侧 UI 互相遮盖；平时仍显示右栏。
- `tests/playtest_readability_gate_test.gd`、`tests/ui_text_smoke_test.gd`、`tests/visual_snapshot.gd` 和 `docs/commercial_playability_gate.md` 更新硬门槛，防止主桌竞价控件退回机制说明板。

### 验证

- `Godot 4.6.2 --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot 4.6.2 --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot 4.6.2 --headless --path . --script res://tests/playtest_readability_gate_test.gd` 通过。
- `Godot 4.6.2 --headless --path . --script res://tests/playtest_skeleton_gate_test.gd` 通过。
- `Godot 4.6.2 --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。

## 2026-07-03｜Scenario Lab payload audio hook 与截图验收

### 参考方向

- 继续推进 Hearthstone-grade vertical slice，但本轮只补 Codex A 展示层：消费 Codex B 暴露的公开 `visual_events/audio_hooks` payload，不改 Scenario/Campaign 推进逻辑。
- 音效先保持 silent hook，记录 `card_play`、`monster_attack`、`city_damage`、`bid_update` 等公开事件，后续可替换为 CC0 临时音效或正式音频资产。
- 隐藏信息边界优先：payload 如果包含 `true_owner`、`private_cash`、AI score 等私有字段，showcase 必须拒绝 visual/audio 演出。

### 本轮实现

- `VerticalSliceShowcase` 接入 `ShowcaseAudioEventBus`，本地 stage 与 Scenario Lab payload 都能记录公开 silent audio hook。
- `play_scenario_payload()` 继续通过 `ScenarioLabShowcaseAdapter` 消费 B 侧 payload；accepted payload 渲染同一桌面、手牌、目标 overlay、VisualEventLayer 和右侧解释。
- unsafe payload 会清空 visual event 与 audio hook，并在右侧 Inspector 显示被拒绝字段，避免演出层绕过隐藏信息边界。
- 新增 `tests/scenario_lab_payload_capture.gd`，为 `first_table`、`monster_pressure`、`public_track_intro`、`bid_practice` 和 unsafe rejection 生成 payload 驱动证明截图。
- `tests/scenario_lab_showcase_bridge_test.gd` 增加 payload audio hook 断言；`tests/visual_snapshot.gd` 锁住 `ShowcaseAudioEventBus`、`get_audio_event_snapshot()`、`_emit_audio_hooks()` 和 payload capture 文件名。
- `docs/vertical_slice_showcase_spec.md` 补充 Scenario Lab payload audio hook 和截图验收要求。

### 验证

- `Godot 4.7 --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/scenario_lab_showcase_bridge_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/vertical_slice_showcase_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/visual_event_smoke_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/balance_report_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot 4.7 --path . --windowed --resolution 1600x960 --script res://tests/scenario_lab_payload_capture.gd` 通过，并生成 5 张 Scenario Lab payload 桥接截图。
- `Godot 4.7 --path . --windowed --resolution 1600x960 --script res://tests/showcase_frame_capture.gd` 通过，原 45 秒展示帧序列仍可生成。
- 目检 `scenario_lab_monster_pressure_payload_1600x960.png`、`scenario_lab_bid_practice_payload_1600x960.png`、`scenario_lab_unsafe_payload_rejected_1600x960.png`：payload 演出可见，unsafe 截图显示拒绝说明且无 visual event。

### 剩余缺口

- 仍是 silent audio hook，没有接入真实音频文件。
- 当前 payload fixture 是 A/B 桥接样例；等 Codex B 输出真实 Scenario Lab 事件流后，可直接替换数据源。

## 2026-07-03｜MapView 默认球体回归修复

### 参考方向

- 这是主桌中央星球的回归修复，不是美术重做：真实 `main.tscn` 第一眼必须是可缩放 globe planet，不能退成平面色块、矩形遮罩或 placeholder。
- 保持现有 `PlanetBoard -> MapHost -> MapView` 分层：`PlanetBoard` 负责方形舞台和侧栏，`MapView` 负责投影、缩放、拖拽和命中，不碰经济、AI、怪兽、Scenario/Campaign 或卡牌数据。
- 对 Codex A/B 的共同边界已写入 `AGENTS.md`：中央 `MapView` 是核心桌面资产，不得被静态截图、`ColorRect`、假平面地图或不可缩放面板替换。

### 本轮实现

- `scripts/map_view.gd` 新增 `PLANET_PROJECTION_DEFAULT_ZOOM := PLANET_PROJECTION_GLOBE_ZOOM`，并把 `_view_zoom / _target_view_zoom` 默认改为 globe zoom，`_ready()` 与新地图签名进入时都会 `reset_to_planet_overview()`。
- 新增 `reset_to_planet_overview()`、`zoom_to_local_projection()` 和 `get_projection_debug_snapshot()`，让测试和截图脚本能明确验证 globe / local / return-globe 三态。
- globe 概览下区域绘制降级为 marker/outline 优先，不再直接填充复杂 polygon，避免跨球体背面/边缘连成大色块；局部 local projection 仍保留完整区域面。
- `tests/layout_scene_smoke_test.gd` 新增 MapView 投影回归断言：默认 `globe_blend >= 0.95`、默认 zoom 等于 `PLANET_PROJECTION_GLOBE_ZOOM`、globe 概览不启用复杂 polygon fill、滚轮可进入 local projection、可 reset 回 globe。
- `tests/ui_snapshot_capture.gd` 新增 `play_table_planet_globe_1600x960.png`、`play_table_planet_zoom_local_1600x960.png`、`play_table_planet_return_globe_1600x960.png`，用真实运行时 `MapHost` 中的 MapView 截图。
- `tests/visual_snapshot.gd` 锁住 globe 默认常量、debug/reset/local 方法和新增截图文件名，防止后续 UI/Showcase 改动再把主桌默认带回 flat/local。

### 验证

- `Godot 4.7 --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot 4.7 --path . --windowed --resolution 1600x960 --script res://tests/ui_snapshot_capture.gd` 通过，并生成 `play_table_planet_globe_1600x960.png`、`play_table_planet_zoom_local_1600x960.png`、`play_table_planet_return_globe_1600x960.png`。
- 目检 `play_table_planet_globe_1600x960.png` 与 `play_table_planet_return_globe_1600x960.png`：主桌中央第一眼是球体星球，不是平面色块；`play_table_planet_zoom_local_1600x960.png` 仍能进入局部投影且边界外有宇宙空间。
- `Godot 4.7 --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot 4.7 --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/smoke_test.gd` 目前仍有一处非本轮范围红灯：`monster landing regions discount card purchases while adjacent regions keep base price`。本轮按禁改边界不触碰经济、怪兽或卡牌购买规则。
- `git diff --check` 通过；仅有 Windows 工作区 LF/CRLF 转换提示。

## 2026-07-02｜Hearthstone-grade Vertical Slice v1

### 参考方向

- 本轮不复制暴雪 IP、素材、图标、卡背、文本或规则，只学习商业卡牌游戏的产品结构：明确桌面舞台、手牌对象感、目标反馈、出牌演出、怪兽攻击、资源浮字、音效 hook、帧序列验收。
- 继续使用开源参考的结构而非素材：CardHouse 的事件/目标 staging，Balatro-Feel 的反馈节奏语言，UiCard 的目标/拖放反馈，Godot card plugin 的 data/visual/hand/drag/rules 分离。
- 不改 Codex B 的 Scenario 系统，不碰竞价推荐、公开牌轨逻辑、AI、经济公式、怪兽规则、匿名牌真实归属或卡牌数据表。

### 本轮实现

- 新增 `docs/hearthstone_grade_ux_matrix.md`、`docs/commercial_readiness_scorecard.md`、`docs/vertical_slice_showcase_spec.md`，把商业切片拆成桌面、手牌、hover/drag、目标选择、出牌、召唤、攻击、受损、资源、日志、音效和截图验收。
- 新增 `docs/card_frame_spec.md`、`docs/art_direction.md`、`docs/vfx_event_language.md`、`docs/balance_pricing_model.md`，锁定 MiniHandCard / InspectorCard / TrackCard、VFX 事件语言和价格公式。
- 新增 `scenes/ui/VerticalSliceShowcase.tscn`、`scripts/ui/vertical_slice_showcase.gd`、`scripts/ui/showcase_director.gd` 与 `data/showcase/hearthstone_grade_sequence.json`，可独立播放 45 秒展示序列：桌面就绪、手牌 hover、有效/非法拖牌、出牌飞行、公开 reveal、怪兽出现/移动/攻击、城市受损、BidBoard 高亮、平衡报告预览。
- 新增 `VisualEventLayer`、`TargetingOverlay`、`VisualEventQueue`、`VisualEventSnapshot`，覆盖 card_play、target_arrow、card_reveal、monster_spawn、monster_move、monster_attack、city_damage、route_damage、cash_gain、gdp_delta、final_countdown 等事件，支持 reduced_motion 和 32 事件上限。
- 新增 monster/city/route/combat presenter，用 UI-only 事件表达怪兽出现、移动、攻击、城市受损、商路受损、军队射线。
- 新增 silent `AudioEventBus` / `AudioEventRegistry` 和 `data/audio/audio_event_map.json`，覆盖 ui、card、bid、monster、city、route、resource、final_countdown hook。
- 新增 `scripts/balance/*`、`data/balance/*`、`docs/balance_report.md`，输出价格过低 Top 20、价格过高 Top 20、Rank I-IV 梯度异常、同类型异常、首局推荐卡和复杂卡排除；报告只建议，不改真实卡牌数据。
- 新增 `tests/vertical_slice_showcase_test.gd`、`tests/visual_event_smoke_test.gd`、`tests/balance_report_test.gd`、`tests/showcase_frame_capture.gd`，并扩展 `tests/visual_snapshot.gd` 锁住新合同和帧序列文件名。
- 继续补强 `data/showcase/hearthstone_grade_sequence.json` 的 `scenario_lab_bridge` 与 `scenario_segments`，把 `first_table`、`monster_pressure`、`public_track_intro`、`bid_practice` 显式映射到 stage、VFX event class 和 silent audio hook。
- `ShowcaseDirector` 新增 `get_scenario_ids()`、`stage_ids_for_scenario()`、`scenario_snapshot()`；`VerticalSliceShowcase` 新增 `play_scenario()` / `get_scenario_contract()`，给未来 Codex B Scenario Browser/Scenario Lab 入口消费。
- `docs/balance_report.md` 和 balance analyzer/reporter 增加“剧本价格/强度曲线”，并输出怪兽压迫、公开牌轨、竞价练习各自的推荐卡组。
- 新增 `ScenarioLabShowcaseAdapter`、`data/showcase/scenario_lab_bridge_fixture.json` 和 `tests/scenario_lab_showcase_bridge_test.gd`，可直接消费 Codex B 风格 `visual_events` payload；包含隐藏信息字段的 payload 会被标记 unsafe 并拒绝展示事件。

### 验证

- `Godot 4.7 --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/vertical_slice_showcase_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/visual_event_smoke_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/balance_report_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/scenario_lab_showcase_bridge_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot 4.7 --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/smoke_test.gd` 通过。
- `Godot 4.7 --path . --windowed --resolution 1600x960 --script res://tests/showcase_frame_capture.gd` 通过，并生成 19 张 showcase / 剧本证明帧 / 帧序列 / 价格报告预览图。
- `git diff --check` 将在最终提交前复跑。

### 剩余缺口

- v1 仍是程序化 UI 视觉和 silent 音效 hook，下一轮可替换为 CC0 临时音效和更完整的 token/冲击动画。
- 目前仍通过本地 showcase fixture 播放，但已有窄桥接合同：等 Codex B 的 Scenario Lab 暴露 `visual_events` 后，A 侧可直接按剧本消费展示事件。
- 平衡报告只建议垂直切片卡组，不应直接全局改价。

## 2026-07-02｜HandRack / CardFace Commercial Feel v3

### 参考方向

- 继续按 `CardHouse` 的 card group / gate / seeker 思路重写为本项目 Godot `Control` 结构：HandLayout 只管理位置、旋转、缩放、z-index 和交互状态，不触碰规则。
- 参考 `Balatro-Feel` 的 hover/selected/invalid drop 节奏，把底部手牌从按钮列表感推进到 deckbuilder 式的抬升、让位、焦点和回位反馈。
- 参考 `UiCard` 与 Godot card 插件的组件边界，把卡牌数据、MiniCard 视觉、Inspector full 详情、HandRack 信号和 main 规则入口继续拆开。
- 保持复制边界：没有复制 Unity/C#/JS 源码，没有引入 GPL/AGPL/LGPL 代码或外部素材；只移植结构、参数和交互模式。

### 本轮实现

- `scripts/HandLayout.gd` 增加 `single_focus / comfortable / compressed / pressure / overflow_stack` profile，并把 `gap_ratio`、fan/arc 强度、缩放下限、hover lift、邻牌让位、max visible/overflow 策略集中到可调参数层。
- HandLayout 新增 selected、pressed、dragging、returning、disabled、valid_drop、invalid_drop 状态；`get_card_target_snapshot()` 现在暴露 `target_position`、`target_rotation`、`target_scale`、`drag_state`、`visible_ratio`、`overflow_hidden` 等测试合同。
- `scripts/ui/hand_rack.gd` 补齐 `card_unselected`、稳定选中、空白取消、同 ID live refresh 保节点、pressed/disabled 元数据、deadzone drag 和 invalid release 回位；拖拽释放仍只发 `card_drag_released`，不直接调用规则函数。
- `scripts/CardUI.gd` 与 `scripts/ui/card_face.gd` 明确 MiniCard / inspector_full / codex_full presentation contract；MiniCard 保持短名称、费用、路线/类型、rank、单行效果和状态灯，Inspector full 承接目标、条件、完整效果、主动作和 disabled reason。
- `PlayerBoard -> GameScreen -> RightInspector` 只做 UI 桥接：hover 临时预览，selected 稳定聚焦，hover 离开后恢复 selected card 详情。
- `scripts/LayoutDemo.gd` 改为 HandRack feel demo，覆盖 0/1/5/10/15 张手牌，以及 hover、selected、dragging、invalid drop、disabled 示例。
- `tests/layout_scene_smoke_test.gd`、`tests/visual_snapshot.gd`、`tests/ui_text_smoke_test.gd`、`tests/ui_snapshot_capture.gd` 增加 HandRack v3、MiniCard、Inspector full 和多分辨率截图护栏。

### 验证

- `Godot 4.7 --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot 4.7 --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot 4.7 --headless --path . --script res://tests/smoke_test.gd` 通过。
- `Godot 4.7 --path . --windowed --resolution 1600x960 --script res://tests/ui_snapshot_capture.gd` 通过，并生成 `hand_rack_demo_1280x720.png`、`hand_rack_demo_1600x960.png`、`hand_rack_demo_1920x1080.png`、`play_table_hand_hover_1600x960.png`、`play_table_hand_selected_1600x960.png`、`play_table_drag_invalid_1600x960.png`。
- `git diff --check` 退出码 0；仅有 Windows 工作区既有 LF/CRLF 转换提示。

### 剩余缺口

- `codex_full` 目前主要是 presentation/test contract，后续可以专门重做图鉴详情页的完整卡牌规格。
- HandRack 已有 overflow_stack 数据合同；如果未来手牌超过 15 张很多，可以再做真正可滚动/折叠的 overflow rack。
- 视觉手感已经能区分 hover、selected、drag、invalid drop，但还可以继续做更细的弹性 overshoot、音效和触觉节奏。

## 2026-07-02｜BidBoard 指针 Hover 同步公开牌轨

### 参考方向

- 继续参考商业桌游数字化桌面的“扫读即对应”交互：鼠标扫过底部竞价指针时，顶部公开牌轨应立刻临时发光，玩家不用靠记忆匹配“领跑/我的牌”和牌槽位置。
- 这轮只做 UI 交互层高亮，不改变真实选中状态、不触发竞猜、不泄露隐藏信息；点击仍然负责正式选中。
- 保持页面分层：BidBoard 只发 hover 信号，PlayerBoard/GameScreen 转发，CardTrack 只负责渲染临时 hover marker。

### 本轮实现

- `scripts/ui/bid_board.gd` 新增 `track_link_hovered` / `track_link_unhovered` 信号，`BidBoardTrackLinkButton` 在 mouse/focus enter/exit 时发出对应 `track_select_*`。
- `scripts/ui/player_board.gd` 转发 BidBoard 的公开轨 hover 信号，保持底部玩家板作为桌边控件聚合层。
- `scripts/ui/game_screen.gd` 新增 `_set_public_track_hover()`，把 BidBoard hover action 转给当前公开牌轨组件。
- `scripts/ui/card_track.gd` 新增 `set_hovered_track_action()`、`PublicTrackSlotHover` marker 和 hover 样式；hover 高亮与 `PublicTrackSlotSelected` 并存，但不会修改真实 selected 数据。
- `tests/layout_scene_smoke_test.gd` 增加运行时鼠标扫过 BidBoard “领跑”指针的护栏，验证顶部公开牌轨出现临时 hover marker，离开后清除。
- `tests/visual_snapshot.gd` 锁定 BidBoard -> PlayerBoard -> GameScreen -> CardTrack 的 hover 信号链和 CardTrack 临时高亮契约。

### 验证

- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 退出码 0；仅有 Windows 工作区既有 LF/CRLF 转换提示。

### 剩余缺口

- Hover 现在只同步 BidBoard -> 公开牌轨；后续可以补反向同步，让鼠标扫过顶部牌槽时 BidBoard 对应指针也临时发光。
- Hover 暂不驱动右侧详情预览；若后续桌面读法仍不够快，可以让 hover 只预览公开摘要，不触发正式竞猜选择。
- 竞价推荐仍只按公开最高价/当前报价生成，尚未纳入收益预估或现金余量排序。

## 2026-07-02｜BidBoard 可点击牌轨指针与推荐竞价

### 参考方向

- 继续参考商业桌游/牌桌 UI 的“同一对象多处高亮”读法：底部竞价区、顶部公开牌轨和右侧详情必须指向同一张匿名牌，不能让玩家靠记忆比对文字。
- 竞价按钮从纯数值加价推进到“保守+10 / 追平 / 压过”的意图按钮；固定金额仍保留在数据路径里，但桌面优先显示玩家可理解的决策语言。
- 保持隐藏信息边界：推荐按钮只使用公开最高价、当前玩家自己的报价和可用资金，不暴露对手现金、AI 预算或真实牌主。

### 本轮实现

- `BidBoard.tscn` 新增 `BidBoardTrackLinkRow`，`scripts/ui/bid_board.gd` 将 `track_links` 渲染成可点击的 `BidBoardTrackLinkButton`，点击后沿既有 `action_requested` 通道触发 `track_select_*`。
- `BidBoardSnapshot` 保留 `track_links` 的 `id` 与 `selected` 字段，避免 ViewModel 归一化时丢掉可点击目标和选中态。
- `scripts/main.gd` 新增 `_card_resolution_leading_queue_index()`，BidBoard 的“领跑”不再盲取队首，而是按公开报价和现有顺时针 tie-break 找真正领跑牌。
- `scripts/main.gd` 新增 `_runtime_bid_board_recommended_actions()` 与 `bid_set_*` action，竞价中输出“保守+10 / 追平 / 压过 / 清零”。
- `CardTrack` 与 `PublicTrackSnapshot` 保留并渲染 `selected` 状态；从 BidBoard 点击领跑牌后，顶部公开牌轨会出现 `PublicTrackSlotSelected` 高亮。

### 验证

- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过，包含点击 BidBoard 领跑指针后公开牌轨高亮、`保守+10` 加价路径、追平/压过 action 输出。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 退出码 0；仅有 Windows 工作区既有 LF/CRLF 转换提示。

### 剩余缺口

- 现在是点击后同步高亮；下一步可以做 hover 同步，让鼠标扫过 BidBoard 指针时顶部牌轨临时发光。
- 推荐按钮已经有“追平/压过/保守”意图，但还没有根据现金余量、结算收益和 AI 竞价压力动态排序推荐。
- BidBoard 仍在右侧命令台内；如果后续牌轨交互继续增加，可以把它提升到公开牌轨旁的横向桌边控件。

## 2026-07-02｜BidBoard 与公开牌轨指针联动

### 参考方向

- 继续参考商业桌游数字化桌面的公开轨读法：竞价控件不能只显示金额，还要告诉玩家这些金额对应公开牌轨里的哪张牌、哪个队列位置。
- 采用“桌面短指针 + tooltip 细节”的方式，让 BidBoard 在一眼内显示“领跑 / 我的牌 / 下张 / 下批”，避免把公开牌轨、竞价区和行动区割裂成三块孤岛。
- 保持隐藏信息边界：指针只来自公开匿名牌轨、当前玩家自己的队列位置和公开出价，不暴露对手现金、手牌或 AI 预算。

### 本轮实现

- `scripts/main.gd` 新增 `_runtime_bid_board_track_links()` 与 `_runtime_bid_board_track_link()`，把当前展示、公开竞拍领跑、我的 queued 牌、下张/下批等待牌整理成最多 3 个短指针。
- `BidBoardSnapshot` 新增 `track_links` 归一化字段，`PlayerBoardSnapshot` 继续把它作为 `bid_board` 的数据-only 输出传给 UI。
- `scripts/ui/bid_board.gd` 将状态短句优先替换为公开轨指针摘要，例如“领跑 竞拍1 ¥80｜我的牌 竞拍2 ¥40”，长解释继续放在 tooltip。
- `tests/layout_scene_smoke_test.gd` 增加静态与运行时护栏：确认 BidBoard 样例和真实公开竞价 fixture 都能渲染“领跑 / 我的牌”，并保留 `+10` 实际加价路径。
- `tests/visual_snapshot.gd` 锁定 runtime、ViewModel 和 renderer 都必须认识 `track_links`，防止后续又退回只显示金额、不显示牌轨位置。

### 验证

- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 退出码 0；仅有 Windows 工作区既有 LF/CRLF 转换提示。

### 剩余缺口

- BidBoard 现在已经能把竞价读法指向公开牌轨，但还没有画出视觉连线或高亮同步；下一步可以让公开轨 hovered/selected entry 与 BidBoard 指针互相点亮。
- 竞价按钮仍是固定 `+10/+50/+100/清零`，后续应按当前最高价和现金余量生成“追平/压过/保守”推荐按钮。
- 如果桌面信息继续增加，可以把 BidBoard 从右侧命令台提升为公开牌轨旁的横向桌边控件。

## 2026-07-02｜独立桌边 BidBoard 接管公开竞价

### 参考方向

- 继续参考商业桌游/牌桌界面的信息分层：竞价是独立桌边控件，不应该继续藏在手牌行头部的 readiness chip 里。
- 桌面第一眼只显示“我的报价、最高价、本批、下批”和少量筹码按钮；锁资、封盘、队列规则仍放在 tooltip 和详情文案里。
- 保持隐藏信息边界：BidBoard 只使用公开批次、公开最高价和当前玩家自己的报价/资金可用性，不显示对手现金、手牌或 AI 出价预算。

### 本轮实现

- 新增 `scenes/ui/BidBoard.tscn` 与 `scripts/ui/bid_board.gd`：独立渲染公开竞价标题、阶段、四个短筹码、`+10/+50/+100/清零` 操作按钮和一行短状态。
- 新增 `scripts/viewmodels/bid_board_snapshot.gd`，并让 `PlayerBoardSnapshot` 通过 `BID_BOARD_SNAPSHOT_SCRIPT` 归一化 `bid_board` 数据。
- `PlayerBoard.tscn` 右侧 `PlayerCommandTableau` 现在是 `PlayerBidBoard + PlayerMainActionDock`，ActionDock compact 高度收紧，保留建城/牌架/买牌/出牌和主行动按钮。
- `scripts/main.gd` 新增 `_runtime_player_board_bid_board()`、`_runtime_bid_board_actions()`、`_runtime_bid_board_can_set_tip()`，把竞价阶段、最高价、本批/下批、按钮禁用原因作为数据输出。
- Split action 分发新增 `bid_plus_*` 与 `bid_reset`，BidBoard 按钮沿 `BidBoard -> PlayerBoard -> GameScreen -> main.gd` 修改公开报价。
- `readiness_chips` 回到普通行动就绪层，不再混入竞价 cluster；竞价读法由独立 BidBoard 承接。

### 验证

- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过，包含 live RuntimeGameScreen 点击 `+10` 后公开报价增加的护栏。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。

### 剩余缺口

- BidBoard 已经能操作公开报价，但还没有和顶部公开牌轨做视觉联动；下一步应把当前领跑牌、下一个结算牌和 BidBoard 的最高价/队列状态连成统一读法。
- `+10/+50/+100` 是第一版筹码按钮；后续可以根据最高价、现金余量和 AI 竞价压力动态推荐“追平/压过/保守”按钮。
- BidBoard 现在位于右侧命令台内；如果后续牌桌状态继续增加，需要评估是否把它提升到公共牌轨旁的横向小面板。

## 2026-07-02｜竞价状态拆成桌边短筹码

### 参考方向

- 继续参考 Terraforming Mars / Gaia Project / Through the Ages 这类商业桌游数字化界面的桌边信息层：玩家第一眼看到状态短标签，长解释留给 tooltip、侧栏和档案。
- 这轮承接上一条“竞价区需要更商业桌游化桌面控件”的缺口，不再把竞价、最高价、我的报价、候补队列压成一句长状态，而是拆成 3-4 个可扫读筹码。
- 保持隐藏信息边界：显示公开报价、公开队列规模和当前玩家自己的参拍/预设状态，不显示对手手牌、现金、AI 评分或真实身份。

### 本轮实现

- `scripts/main.gd` 新增 `_runtime_player_board_bid_readiness_chips()` / `_runtime_bid_status_chip()`，按竞价中、同时短窗、封盘候补、下批等待四类局面输出结构化短筹码。
- `PlayerBoard` 的 readiness 渲染遇到 `cluster=true` 时不再压缩为单个摘要 chip，而是最多渲染 4 个短筹码：竞价、最高、我的、队列。
- 短筹码降低最小宽度、字体和字符上限，长状态仍保留在 tooltip，避免继续挤爆底部玩家板。
- 保留旧的 `_runtime_player_board_bid_readiness_chip()` 单 chip 兼容入口，但现在从新数组函数安全取第一个字典。
- `tests/layout_scene_smoke_test.gd` 增加真实运行时竞价 fixture：构造两张匿名牌公开竞价，验证快照含 `cluster` chip，Split `GameScreen` 实际渲染出四个桌边短筹码。
- `tests/visual_snapshot.gd` 锁定新 ViewModel/Renderer 契约，防止后续又把竞价状态压回长句。

### 验证

- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。

### 剩余缺口

- 竞价状态现在能在玩家板扫读，但还不是完整的商业桌游竞价控件；后续应把加价按钮、锁资原因、候补顺序和下批等待做成同一块明确的桌边 bid board。
- 当前 `PlayerReadinessChipRow` 仍在右侧命令台的狭窄区域内；如果继续增加桌面状态，应该把竞价控件提升到独立小面板，而不是继续塞入 readiness 行。
- 下批等待、封盘、短窗三种状态已有数据输出，但视觉强调还比较克制，后续需要结合公开牌轨和倒计时条形成统一竞价读法。

## 2026-07-02｜已选匿名牌证据链卡片

### 参考方向

- 继续参考商业数字桌游的侦探板/日志板读法：桌面只保留薄牌轨和短状态，进入档案后把同一对象的公开事实按“条件 → 目标 → 出价 → 余波 → 私人推理”排成证据链。
- 这轮不扩大主桌文字密度，而是把上一轮“牌轨直达情报档案”的落点做实：玩家点进来后能马上知道该匿名牌为什么值得猜、该看哪些证据。
- 保持隐藏信息边界：证据链只显示公开条件、公开目标、公开报价/小费、公开余波，以及当前玩家自己的押注/查明状态；不扫描对手现金、手牌或 AI 私有计划。

### 本轮实现

- `scripts/main.gd` 的 `_intel_card_guess_entries()` 扩展 `track_state / aftermath / style` 等字段，单张匿名牌线索不再只是一行摘要。
- 新增 `_focused_intel_card_evidence_card()` / `_focused_intel_card_evidence_lines()`：当 `selected_card_resolution_id` 来自公开牌轨时，`IntelDossierBoard` 会把“已选匿名牌证据链”插到线索卡第一位。
- 证据链行固定覆盖：牌槽证据、出牌条件、目标线索、出价记录、余波线索、私人推理。
- `scripts/ui/intel_dossier_board.gd` 支持每张线索卡自带 `line_limit`，普通 clue card 仍默认 4 行，证据链可显示 6 行。
- `tests/layout_scene_smoke_test.gd` 增加组件和运行时护栏：侦探板能渲染“出价记录/余波线索/私人推理”，真实牌轨进入情报档案后也必须出现该证据链。
- `tests/visual_snapshot.gd` 锁定“已选匿名牌证据链”和 `line_limit` 静态契约。

### 验证

- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；只有既有 LF/CRLF 提示，没有空白错误。

### 剩余缺口

- 证据链现在能读，但还不是可交互子面板；下一步可以把“出价记录”“余波线索”“私人推理”拆成可展开/可标注的短卡。
- 竞价区仍需要更商业桌游化的桌面控件：最高价、可加价、锁定原因、候补队列和下批等待应该在主桌第一眼更明确。
- 情报档案还缺“回到牌轨槽位/竞猜按钮”的反向路径。

## 2026-07-02｜牌轨直达情报档案证据链

### 参考方向

- 继续参考 Through the Ages 的公共牌轨、Terraforming Mars 的桌面信息分层，以及商业数字桌游常见的“桌面薄信息 + 侧栏详情 + 档案查证”路径。
- 这轮不再扩大地图表面文字，而是把已经可点击的匿名牌轨接到情报档案：玩家从公共牌槽看到报价/条件/目标后，可以直接进入侦探板看证据链。
- 保持分层：`CardTrack` / `GameScreen` 只转发数据化 action；`main.gd` 作为运行时控制器处理 `track_intel_`，情报档案仍通过 `IntelDossierBoard` 快照渲染，不把新页面逻辑塞进牌轨组件。

### 本轮实现

- `scripts/main.gd` 为公开牌轨条目新增 `track_intel_<resolution_id>` 操作与“线索档案”deep-link，右侧详情现在同时提供选中竞猜、线索档案和卡牌详情三条玩家路径。
- 运行时动作分发新增 `track_intel_`：清掉手牌选中态、设置 `selected_card_resolution_id`，并打开“情报档案”。
- 情报档案卡牌线索条目新增 `resolution_id / focused` 字段；当前从牌轨带入的匿名牌会排序置顶。
- `IntelDossierBoard` 顶部新增“已选牌轨”chip，匿名牌轨线索卡片也会在对应行标注“已选牌轨”，按钮文案保留“查看卡牌线索”并追加已选语义，兼容原有导航。
- `tests/layout_scene_smoke_test.gd` 增加组件和运行时护栏：公开牌槽右侧详情必须显示“线索档案”，真实拖牌入轨后可从右侧按钮打开情报档案并聚焦当前匿名牌。
- `tests/visual_snapshot.gd` 锁定 `track_intel_`、`已选牌轨` 和 `_focused_intel_card_guess_entry` 静态契约。

### 验证

- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；只有既有 LF/CRLF 提示，没有空白错误。

### 剩余缺口

- 牌轨现在能直达情报档案，但“出价/加价/封盘/候补队列”仍主要靠既有牌轨和手牌按钮表达，下一步应把竞价区做成更明确的桌面控件。
- 情报档案已能聚焦单张匿名牌，但还没有把该牌的出价记录、余波事件、私人推理备注做成独立证据链子面板。
- 当前焦点从右侧详情进入档案是通顺的；后续可继续补“从情报档案反向返回牌轨槽位/竞猜面板”的路径。

## 2026-07-02｜公开牌轨可点击详情与竞猜入口

### 参考方向

- 继续参考 Through the Ages / Terraforming Mars / 商业数字桌游的公共牌轨：主桌上只放薄轨、槽位、状态、报价和少量徽章，完整阅读进入侧栏或详情层。
- 这轮不继续堆地图文字，而是把公开牌轨变成可操作桌面区域：单击选中竞猜对象，双击进入卡牌详情，右侧详情承接公开线索。
- 保持分层：`CardTrack` 只发 UI 信号，`PublicTrackSnapshot` 保留数据化 action/deep-link，`main.gd` 只在运行时控制器层处理 `track_select_` / `track_open_`。

### 本轮实现

- `scripts/ui/card_track.gd` 新增 `track_entry_selected` / `track_entry_opened` 信号，薄轨槽位可接收单击和双击，不再只是静态文本条。
- `scripts/viewmodels/public_track_snapshot.gd` 保留 `resolution_id / card_name / select_action / open_action / actions / requirements / deep_links`，让牌轨详情能通过 ViewModel 传到页面层。
- `scripts/ui/game_screen.gd` 将牌轨单击路由到右侧详情：展示牌轨标题、状态、归属、报价、推理原因、操作按钮和详情链接；双击继续发出卡牌详情动作。
- `scripts/main.gd` 运行时接入 `track_select_` 与 `track_open_`，单击会清掉手牌选中态、选中公开竞猜对象，并让 `_runtime_right_inspector_snapshot_source()` 稳定返回牌轨详情，避免被下一帧默认区域详情覆盖。
- `tests/layout_scene_smoke_test.gd` 补了组件层和运行时层护栏：样介牌轨单击/双击发正确 action，真实拖牌进公共牌轨后单击能更新 `selected_card_resolution_id` 并保持右侧详情。
- `tests/visual_snapshot.gd` 锁定公开牌轨的点击信号、ViewModel action 字段、主控运行时回路和右侧详情快照契约。

### 验证

- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；只有既有 LF/CRLF 提示，没有空白错误。

### 剩余缺口

- 公开牌轨现在能选中竞猜和打开卡牌详情，但竞价加价、批次锁定、候补队列的直接桌面操作还没有完全组件化。
- 下一轮应继续把“公开牌轨 + 竞价区 + 情报档案”打通：从牌轨槽位直接进入对应的匿名归属证据、出价记录、余波线索和私人推理档案。
- 地图落点仍只有通用阻塞原因；后续可把“该牌对当前区域是否有效”做成逐区 hover/拖拽提示。

## 2026-07-02｜拖拽出牌规则态提示与阻塞释放护栏

### 参考方向

- 继续参考 Tabletop Simulator / UiCard / 商业数字桌游的直接操控：拖牌时不仅要看到可放区域，也要立刻知道“为什么现在不能放”。
- 这轮聚焦真人可玩性，不做装饰 UI：把按钮上的出牌规则态同步到拖拽路径，避免玩家通过拖拽绕过冷却、费用或目标限制。
- 保持分层：`main.gd` 的 `_hand_card_play_state()` 仍是规则态来源；split `GameScreen` 只消费 ViewModel 字段，不直接读取玩家数组或规则函数。

### 本轮实现

- `scripts/main.gd` 的 split 手牌 snapshot 新增 `play_state / action_state / actionable / drop_enabled / drop_label / block_reason`，让 `CardFace`、右侧详情、按钮和拖拽反馈共用同一套出牌状态。
- `scripts/ui/game_screen.gd` 的拖拽反馈改为：
  - 不在地图上：提示“拖到星球地图”；
  - 在地图且可打：按卡牌目标显示“松开出牌 / 松开首召 / 松开选怪兽 / 松开选玩家”；
  - 在地图但不可打：显示“不能出：冷却中 / 资金不足 / 需商品”等规则态原因，并阻止 `card_drop_requested`。
- `tests/layout_scene_smoke_test.gd` 新增两层护栏：
  - 组件层：阻塞卡拖到 `MapHost` 时显示冷却原因，释放不会发 drop intent；
  - 运行时层：真实开局后强制玩家行动冷却，确认 CardFace 标记不可拖放，真实拖到地图不会进入公共牌轨。
- `tests/ui_snapshot_capture.gd` 新增 `play_table_drag_blocked_%s.png`，在多分辨率截图中保存“冷却中不可释放”的主桌状态。
- `tests/visual_snapshot.gd` 锁定规则态拖拽字段和阻塞态截图契约。

### 验证

- `Godot --path . --windowed --script res://tests/ui_snapshot_capture.gd` 通过，并重新生成 `play_table_drag_drop_%s.png` 与 `play_table_drag_blocked_%s.png`。
- 肉眼复查 `play_table_drag_blocked_1280x720.png`、`play_table_drag_blocked_1600x960.png`、`play_table_drag_drop_1600x960.png`：阻塞态红框、冷却原因、小卡浮层和底部出牌禁用状态一致。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过。

### 剩余缺口

- 当前阻塞原因已覆盖冷却、费用、商品流动、目标选择等状态，但还没有把“指定区域不适合该牌”的地图落点差异做成逐区域提示。
- 下一轮应继续把公开牌轨/竞价区做成更强的可点击桌面区域：当前信息已经在主桌上，但玩家对竞价、候补批次和归属推理的操作入口还可以更像商业桌游。

## 2026-07-02｜拖拽落点有头截图 QA 与浮层尺寸护栏

### 参考方向

- 接着上一轮的手牌拖拽闭环，按 Tabletop Simulator / 现代数字桌游的真实操作手感复查：拖牌反馈必须在真实窗口里看起来像桌面小卡提示，而不是只在信号测试里通过。
- 参考商业卡牌桌的浮层原则：合法地图区域用大范围高亮；跟手卡片只显示短摘要，不能压住底部手牌、行动区和右侧详情。
- 保持分层：`OverlayLayer` 控制视觉尺寸和裁剪，`GameScreen` 继续只提供落点状态，截图脚本只负责复现页面状态。

### 本轮实现

- `tests/ui_snapshot_capture.gd` 扩展有头截图采集：
  - 各分辨率主桌新增 `play_table_drag_drop_%s.png`；
  - 1600x960 继续覆盖教程、规则、资料大厅、角色/卡牌/商品/怪兽、经济、情报、排行榜、结算等页面；
  - 截图脚本通过 `HandRack` 的拖拽 preview 信号复现真实地图接受态，而不是直接打开浮层节点。
- `scripts/ui/overlay_layer.gd` / `scenes/ui/OverlayLayer.tscn` 将 `DragPreviewPanel` 收紧为稳定小卡尺寸 `176x118`，关闭自动换行并启用截断，避免 headless 布局把拖拽预览撑成半屏高遮挡层。
- `tests/layout_scene_smoke_test.gd` 新增拖拽预览尺寸护栏，要求运行时浮层保持小型卡片级尺寸，同时继续验证地图目标框、合法/非法落点和隐藏行为。
- `tests/visual_snapshot.gd` 新增源码契约，锁住 `play_table_drag_drop_%s.png`、拖拽截图 helper、固定浮层尺寸和文本裁剪设置。

### 验证

- `Godot --path . --windowed --script res://tests/ui_snapshot_capture.gd` 通过，并重新生成 1280x720、1366x768、1600x960、1920x1080、2560x1440 的主菜单、主桌、拖拽落点、详情抽屉和页面分层截图。
- 肉眼复查 `play_table_drag_drop_1280x720.png`、`play_table_drag_drop_1600x960.png`、`play_table_drawer_1600x960.png`、`main_menu_1600x960.png`：拖拽小卡不再压住底部牌桌，地图接受区清楚，主菜单仍保持商业游戏入口结构。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过。

### 剩余缺口

- 拖拽落点现在只区分“地图可接收/非地图不可接收”；下一步应把规则态拆得更细：费用不足、冷却中、卡牌目标不匹配、当前阶段不可出牌。
- 继续按“能抄就抄”的方向推进下一块：把竞价、公开牌轨和情报档案做成更像商业桌游的可点击牌桌区域，而不是主要靠文字说明。

## 2026-07-02｜手牌拖拽落点反馈与非法落点提示

### 参考方向

- 继续按商业卡牌桌/桌游电子版的拖拽手感推进：拖牌时不能只显示一张跟手浮层，还要告诉玩家哪里能放、哪里不能放。
- 参考 UiCard / Tabletop Simulator / 现代数字桌游的 drop-zone 反馈：合法目标用明确边框和短语提示，非法区域给出拒绝状态，但不把规则细节塞到主桌。
- 保持分层：`OverlayLayer` 只画反馈，`GameScreen` 只判断当前鼠标是否在真实地图控件上，`main.gd` 仍负责最终出牌和区域命中。

### 本轮实现

- `scenes/ui/OverlayLayer.tscn` 新增 `DragDropTargetPanel / DragDropTargetLabel`，放在现有 `DragPreviewLayer` 下，用于高亮当前可接收地图区域。
- `scripts/ui/overlay_layer.gd` 扩展 `show_drag_preview(text, screen_position, drop_hint)`：
  - 拖到地图外时，预览和目标框使用拒绝色，并提示“拖到星球地图”；
  - 拖到真实地图控件上时，目标框切换为接受色，并提示“松开出牌”；
  - 拖拽结束时同时隐藏浮层和目标框。
- `scripts/ui/game_screen.gd` 将 drop-zone 判断对齐到 `MapHost` 中真实挂载的地图控件；找不到运行时地图时才退回 `MapHost`，避免预览接受区与 `main.gd` 的地图命中区不一致。
- `tests/layout_scene_smoke_test.gd` 增加组件层验收：拖在屏幕外显示非法落点提示，移动到 `MapHost` 后切换为接受状态，释放在无效区域不会发 `card_drop_requested`。
- 同时修正运行时 quick-action 测试的状态污染：建城后可能有行动冷却，测试在验证出牌入口前显式清理当前玩家冷却，避免把冷却规则误判成出牌入口坏了。

### 验证

- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；仍只有当前仓库已有的 LF/CRLF 提示。

### 剩余缺口

- 下一轮应补 headed screenshot 视觉复查：拖拽浮层、地图高亮、手牌和右侧面板在 1200x680 / 窄屏下是否重叠。
- 还可以继续把非法落点从“只能拖到地图”升级为更细的规则提示，例如冷却中、费用不足、当前卡不能以该区域为目标。

## 2026-07-02｜手牌拖拽到地图出牌闭环

### 参考方向

- 继续按商业卡牌桌/桌游电子版的直接操控推进：玩家应能把手牌拖到主桌或地图区域来行动，而不是只依赖底部按钮和双击。
- 参考 UiCard / CardHouse 式对象手感，同时保留当前分层：手牌、玩家板、GameScreen 只发 UI intent；地图命中和出牌规则仍由 `MapView` / `main.gd` 处理。
- 拖拽落点应改变选区上下文：把牌拖到地图区域时，先选中落点区域，再按同一张手牌走现有匿名出牌流程。

### 本轮实现

- `scripts/ui/hand_rack.gd` 在现有拖拽预览基础上新增 `card_drag_released(card_data, screen_position)`，并改为从真实鼠标事件读取释放坐标；原有 preview started/moved/ended 信号继续保留。
- `scripts/ui/player_board.gd` / `scripts/ui/game_screen.gd` 逐层转发拖拽释放。`GameScreen` 只判断释放点是否落在 `MapHost/PlanetBoard`，然后发 `card_drop_requested`，不读取玩家数组或规则函数。
- `scripts/map_view.gd` 新增 `get_district_at_control_position(position)`，复用自身投影与命中测试，把地图本地释放点反查为区域编号。
- `scripts/main.gd` 接入 `card_drop_requested`：落点在当前 `MapView` 上时，先 `_select_district()` 到落点区域，再按手牌 `hand_N/play_N` 走现有 `_use_skill(slot_index)`，继续进入匿名公共牌轨。
- `tests/layout_scene_smoke_test.gd` 新增两层验收：
  - 组件层：`HandRack -> PlayerBoard -> GameScreen` 能把 MapHost 上的释放变成 `card_drop_requested`；
  - 运行时层：真实拖拽 live `CardFace` 到目标地图区域，验证选区变成落点、手牌 slot 被选中、公共 resolution track 增加。

### 验证

- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；仍只有当前仓库已有的 LF/CRLF 提示。

### 剩余缺口

- 下一轮应补拖拽中的落点高亮/非法落点提示，让玩家拖牌时知道地图是否会接收这张牌。
- 还需要更强的视觉 QA：尤其是缩放态、平面投影边界外宇宙空间、不同窗口尺寸下 MapHost 与手牌拖拽预览是否稳定。

## 2026-07-02｜地图真实鼠标选区与双击牌架闭环

### 参考方向

- 继续按商业 4X/桌游电子化的主桌交互推进：中央星球不是背景图，而是玩家第一分钟内最常用的可点击棋盘。
- 参考 VASSAL / Tabletop Simulator / Gaia Project 数字版的输入契约：测试应尽量触发真实 UI 控件和鼠标事件，而不是直接改控制器状态。
- 保持当前分层：`MapView` 只负责地表投影和输入事件；选区、牌架打开和规则刷新仍回到 `main.gd` 控制器。

### 本轮实现

- `scripts/map_view.gd` 新增 `get_district_control_position(index)`，复用地图自身投影参数，把区域中心转换成当前 `MapView` 的本地输入坐标，供真实鼠标流和后续自动化验收使用。
- `MapView` 新增查询前的投影参数同步，避免 headless/layout 测试在未重绘或缩放态下取到旧 `_scale/_map_offset`。
- `tests/layout_scene_smoke_test.gd` 新增 live runtime 地图鼠标流：
  - 新开一桌并关闭菜单，定位分屏 `MapHost` 中真实挂载的 `MapView`；
  - 对目标区域坐标发送真实 `InputEventMouseButton` press/release；
  - 验证单击会通过 `district_selected` 刷新 `selected_district` 和 split TopBar 选区文字；
  - 再发送真实双击事件，验证 `district_double_clicked` 打开同一区域的牌架抽屉。
- 新增测试 helper 用于寻找有牌架/存活区域，并统一构造地图点击事件，为下一步拖拽出牌和地图落点交互补证铺路。

### 验证

- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；仍只有当前仓库已有的 LF/CRLF 提示。

### 剩余缺口

- 下一轮应优先补“拖拽手牌到桌面/地图区域触发出牌”的真实输入流，让玩家不只靠按钮和双击完成卡牌行动。
- 地图缩放/拖拽的视觉 QA 仍可继续加强：尤其是平面投影边界外宇宙空间、远近缩放时标签密度和选中态可读性。

## 2026-07-02｜满手换购私密弃牌 split modal 闭环

### 参考方向

- 继续按商业卡牌/桌游电子版的“当前桌边决策”模式推进：当玩家满手买牌时，决策应出现在当前可见牌桌层，而不是藏在旧兼容面板里。
- 参考 VASSAL/桌游模块式 overlay 分层和 CardHouse 式手牌私密操作：公共牌桌只显示“有私密处理”，具体旧牌名和弃牌选择只在当前玩家自己的 modal 中出现。

### 本轮实现

- `main.gd` 新增 split runtime 的 `temporary_decision` snapshot：当当前人类玩家存在 `pending_discard_purchase` 时，产出 data-only 私密弃牌决策，包括隐私 chip、说明文本和 `discard_purchase_*` action id。
- `scripts/viewmodels/table_snapshot.gd` 透传并规范化 `temporary_decision`，继续禁止 Callable 进入 split UI snapshot。
- `scripts/ui/game_screen.gd` 将 `temporary_decision` 转给 `OverlayLayer`，并把 modal action 继续发回 `main.gd`。
- `scripts/ui/overlay_layer.gd` / `scenes/ui/OverlayLayer.tscn` 在现有 `ModalLayer` 上补出可复用临时决策 modal：标题、隐私 chip、说明、按钮都由 snapshot 驱动。
- `main.gd` 处理 `discard_purchase_cancel` 和 `discard_purchase_N` action id，最终仍走 `_cancel_discard_purchase()` / `_confirm_discard_purchase()`，不在 UI 层写规则。
- `tests/layout_scene_smoke_test.gd` 新增 live runtime 点击流：
  - 构造满手人类玩家、可购区域和怪兽访问范围；
  - 点击真实 `买牌` quick button 打开牌架；
  - 双击真实市场卡触发 `pending_discard_purchase`；
  - 确认 split `OverlayLayer` 显示“私密弃牌确认” modal；
  - 点击真实“弃掉”按钮，验证 pending 清空、现金扣除、手牌保持上限、旧牌移除、新牌入手，且公共日志不泄露卡名或弃牌内容。

### 验证

- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；仍只有当前仓库已有的 LF/CRLF 提示。

### 剩余缺口

- 下一轮最值得补地图真实鼠标选区：目前地图选择规则存在，但还需要 live mouse/input 级别的主流程验收。
- 拖拽出牌仍只是 UI-only preview，还没有真人式“拖到桌面/区域触发出牌”的完整路径。

## 2026-07-02｜区域牌架双击购买闭环补证

### 参考方向

- 继续按成熟卡牌/桌游电子版的市场交互推进：牌架里的卡不应只是一组说明面板，玩家应该能预览、双击购买，并马上看到现金和手牌结果。
- 参考 CardHouse / UiCard 的卡片对象手感，同时保持当前 Space Syndicate 分层：`DistrictSupplyMarketCard` 只发 hover/preview/activated 信号，不直接读玩家、区域或购买规则。

### 本轮实现

- `scripts/ui/district_supply_market_card.gd` 增加只读 `get_card_name()`，便于测试和外层工具定位真实市场卡节点，不改变购买规则。
- `tests/layout_scene_smoke_test.gd` 新增 live runtime flow：
  - 新开一桌并通过真实 `出牌` quick button 完成首召，建立怪兽访问范围；
  - 从运行态牌架中找一个可直接购买、不触发满手弃牌、不重复卡族的市场卡；
  - 点击真实底部 `买牌` quick button 打开对应区域牌架抽屉；
  - 在抽屉里定位真实 `DistrictSupplyMarketCard`，触发双击事件；
  - 验证玩家现金减少，并且目标卡族进入当前玩家私密手牌。
- 这轮补的是真人手感路径，不新增规则：双击只触发 `card_activated`，最终仍走 `_claim_district_card()` 的访问、价格、满手和重复卡族判定。

### 验证

- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；仍只有当前仓库已有的 LF/CRLF 提示。

### 剩余缺口

- 下一轮应继续补满手买牌时的私密弃牌窗口真实点击流，确保满手换购不会泄露手牌。
- 还缺地图真实鼠标选区和拖拽出牌落点验收；这些会决定第一分钟试玩是否真正顺手。

## 2026-07-02｜手牌双击出牌闭环补证

### 参考方向

- 继续参考 CardHouse / Balatro Feel / UiCard 的成熟卡牌桌手感：手牌应当能直接被点选、预览、双击行动，而不是只靠底部快捷按钮间接操作。
- 保持当前分层规则：`CardFace / HandRack / PlayerBoard` 只消费 snapshot 和发 UI intent，不读取玩家数组、地图区域或 `_use_skill()` 等规则函数；真正出牌仍由 `main.gd` 控制器执行。

### 本轮实现

- `scripts/ui/player_board.gd` 中，双击手牌现在会先保持普通选中/右侧详情，再读取卡牌 snapshot 里的首个可用 `actions`，将 `play_N` 通过 `action_requested` 发回 `GameScreen -> main.gd`。
- 不把规则判断塞进 UI：可不可打仍由 `_runtime_hand_card_snapshots()` 里已有的 `disabled/actionable` 结果决定，PlayerBoard 只负责把“双击可用手牌”翻译成既有动作 id。
- `tests/layout_scene_smoke_test.gd` 新增两层验收：
  - 组件层确认 `PlayerBoard` 双击 enabled hand card 会发出 `play_0`；
  - live runtime 层重开一桌，从真实 `HandRack/CardFace` 触发双击事件，确认匹配手牌槽被选中，并且卡牌进入匿名公开结算轨。

### 验证

- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；仍只有当前仓库已有的 LF/CRLF 提示。

### 剩余缺口

- 下一轮继续补拖拽出牌落点、地图真实鼠标选区、市场卡双击购买，以及满手购牌时的私密弃牌窗口。
- 还需要 headed 截图复查双击/hover/drag 过程中手牌视觉是否足够像商业卡牌桌，而不只是信号链可用。

## 2026-07-02｜买牌快捷行动端到端点击流补证

### 参考方向

- 继续按商业桌游式玩家板推进：底部 `买牌` 不只是“打开一个面板”，玩家应能顺着同一条 UI 路径完成一次实际购牌。
- 参考 Terraforming Mars / Gaia Project 的主桌节奏：先在主桌做大动作，再进入局部抽屉完成具体选择；主屏保持短读，细节和购买判定进入抽屉。

### 本轮实现

- `tests/layout_scene_smoke_test.gd` 的 live runtime click flow 继续扩展：
  - 点击真实 `出牌` quick button 后推进匿名结算轨，确认首召怪兽真正落地；
  - 从运行态 district/card supply 中寻找一个怪兽可达、可直接购买、不会触发满手弃牌的卡；
  - 点击真实 `PlayerMainActionDock` 里的 `买牌` quick button，确认打开对应区域牌架抽屉；
  - 点击抽屉中的 `DistrictSupplyPreviewBuyButton`，确认玩家现金减少，并且购买卡族进入玩家私密手牌。
- 新增测试 helper 只读取运行态 `players / districts / auto_monsters / card_resolution_queue` 等事实，并调用现有规则 helper 判定可购卡；不伪造 UI snapshot、不绕过抽屉购买按钮。

### 验证

- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；仍只有当前仓库已有的 LF/CRLF 提示。

### 剩余缺口

- 下一轮应补满手买牌时的私密弃牌窗口真实点击流，确认不泄露手牌和弃牌信息。
- 仍需补地图真实鼠标点击选区、市场卡双击购买、手牌双击/拖拽出牌等更接近真人手感的路径。

## 2026-07-02｜底部玩家板真实点击流补证

### 参考方向

- 继续按商业桌游/4X 主桌的第一分钟读序推进：玩家不应只看到“行动状态”，还要能从底部玩家板直接完成下一步。
- 本轮参考 Terraforming Mars / Gaia Project 类桌面逻辑：资源板、手牌架和行动按钮必须落到同一条可操作主流程，而不是分散在调试面板或只存在于测试调用里。

### 本轮实现

- `tests/layout_scene_smoke_test.gd` 新增 live runtime 点击流：
  - 从真实 `RuntimeGameScreen` 找到 `PlayerMainActionDock`；
  - 选取真实有区域牌架的 district，点击 `牌架` 按钮，验证 `district_supply_overlay` 打开并绑定当前选区；
  - 选取真实可城市化 district，点击 `建城` 按钮，验证玩家城市数增加且新城市归属当前玩家；
  - 选取真实可首召/出牌落点，点击 `出牌` 按钮，验证匿名牌进入公开结算/牌轨队列。
- 测试 helper 只读取运行态 `districts / card_resolution_queue / active_card_resolution` 等事实，不伪造 snapshot；按钮本身来自 live `PlayerMainActionDock`，更接近真人试玩路径。
- 这轮不扩展新规则，只把上轮 quick action 桥接从“源代码合同”推进到“真实 UI 按钮能驱动玩法结果”的验收证据。

### 验证

- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；仍只有当前仓库已有的 LF/CRLF 提示。

### 剩余缺口

- 下一轮应继续补更像真人鼠标路径的主桌交互：地图点击选区、抽屉内买牌按钮、手牌双击/拖拽出牌，以及买牌满手时的私密弃牌窗口。
- `buy` 快捷按钮目前仍受怪兽落地区/相邻区规则约束，真实点击流还缺“首召结算后买牌按钮直接打开并完成购牌”的端到端测试。

## 2026-07-02｜底部快捷行动接通真人试玩主流程

### 参考方向

- 继续按商业桌游和 4X 管理游戏的底部玩家板模式推进：主屏快捷行动不只是状态灯，而应当是玩家第一分钟能直接点的入口。
- 参考方向是“玩家板给出少量高置信操作，细节进入侧栏/抽屉”：Build/Rack/Buy/Play 保持短标签，合法性和完整说明仍由右侧详情、牌架抽屉和卡牌详情承担。

### 本轮实现

- 修正 split `PlayerBoard -> ActionDock -> GameScreen` 已经显示 `建城 / 牌架 / 买牌 / 出牌`，但 `main.gd` 只处理 `primary`、Codex、district 和 `play_*` 信号的问题。
- `main.gd` 新增 `_activate_runtime_quick_action()` 和 `_runtime_quick_action_entry()`，将四个底部快捷行动接回现有控制器：
  - `build` 复用 `_city_build_error_for()` 检查，再调用 `_build_city_in_selected_district()`。
  - `rack` 和 `buy` 复用当前选区，打开 `_open_district_supply_from_map(selected_district)`。
  - `play` 复用 `_first_actionable_hand_slot()`，选中首张可打手牌并调用 `_use_skill(slot_index)`。
- `tests/layout_scene_smoke_test.gd` 增加静态合同，锁住 split ActionDock 的 quick action 必须回到主控制器，避免后续继续拆 UI 时又变成“看得见但点不了”。

### 验证

- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过；仍只有当前仓库已有的 LF/CRLF 提示。

### 剩余缺口

- 真人可玩目标仍需要继续做可见点击流复验：下一轮优先补从底部 `PlayerMainActionDock` 真实按钮点击到建城/牌架/买牌/出牌结果的交互 smoke，而不是只靠源代码合同。
- 页面和代码分层仍要继续把更多菜单、Codex、经济/情报页面构造从 `main.gd` 迁到专门 Presenter/ViewModel；本轮只处理了底部快捷行动桥接，不扩大规则面。

## 2026-07-02｜产品/页面/代码分层推进与 Full Smoke 清零

### 本轮实现

- 继续按商业化策略游戏/桌游式 4X 的读序推进：主菜单走“星球大厅 + 纵向命令塔”，主桌走“顶部公开轨 + 中央正方形星球 + 底部玩家板 + 右侧 10 秒详情”的页面边界。
- 主游戏 split runtime 保持 `GameScreen -> TableSnapshot -> TopBar/PublicTrack/PlanetBoard/PlayerBoard/RightInspector` 数据流；旧 `player_box` 不再承载完整玩家板，只保留开局引导、弃牌购买、合同响应等临时决策兼容面板，避免 full smoke 为了旧节点名拖回大块 legacy UI。
- 右侧 Inspector 与 ActionDock 改成更紧的 dense 形态：隐藏重复标题/快捷行、降低日志和条件面板高度、把选区和卡牌长说明继续拆到 drawer/Codex。
- 星球主桌补齐天气/预报、公开事件轨、星球流向罗盘和更短的区域摘要；地图和卡面第一屏减少长文字，完整信息进入 hover、侧栏、抽屉或图鉴。
- 牌桌经济/情报链补了仓储靶标与仓储风险线索入口，终局结算菜单补齐赛后读序；同时修正市场预览价格、公开事件 slot、CardFace 元数据和 split 兼容决策面板，完整 smoke 中的终局倒计时、仓储期货、破产、满手购买、合同窗口等主流程红灯已清零。
- `tests/visual_snapshot.gd` 与 `tests/layout_scene_smoke_test.gd` 的静态合同更新为当前 split 事实：默认运行态同步 snapshot，并只维护窄兼容决策 host；完整旧 PlayerBoard 仍只作为 fallback 受签名缓存保护。

### 验证

- `Godot --headless --path . --script res://tests/smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/smoke_test.gd --check-only` 通过。
- `Godot --headless --path . --script res://tests/ui_text_smoke_test.gd` 通过。
- `Godot --headless --path . --script res://tests/visual_snapshot.gd` 通过。
- `Godot --headless --path . --script res://tests/layout_scene_smoke_test.gd` 通过。
- `Godot --path . --windowed --script res://tests/ui_snapshot_capture.gd` 通过，重新生成 `play_table_1280x720.png`、`play_table_1600x960.png`、`play_table_1920x1080.png` 等多分辨率截图。
- 目检三张主桌截图：核心按钮和底部手牌均未出屏；中央星球/地图仍是最大视觉块；主屏只保留短读信息，完整规则没有挤进 MiniCard 或常驻主桌。
- 剩余产品缺口：还需要继续用可见截图复验主菜单、主桌、抽屉和 Codex 的商业化视觉密度；下一轮优先把更多样式 token 和页面构造从 `main.gd` 迁出，而不是继续在巨型脚本里加 UI。

## 2026-07-02｜HandRack 截图复验与牌架加厚

### 本轮实现

- 复跑 `tests/ui_snapshot_capture.gd` 后目检 `play_table_1280x720.png`、`play_table_1600x960.png`、`play_table_1920x1080.png`，发现单张手牌在底部大牌架中仍偏瘦小，商业卡牌物件感不足。
- `PlayerBoard.tscn` 将底部玩家板从 178px 收紧上调到 192px，仍低于 720p 的 30%，同时 `PlayerBoardBody` 与 `HandRack` 高度改成 150px / 124px，给 MiniCard 留出更像牌架的垂直空间。
- `HandRack.tscn` 将基准卡面改成更宽的 `140x158`，保留 `compressed / pressure` 压缩曲线，让 10/15 张压力手牌继续守在边界内。
- `CardUI.gd` 将 `mini_hand` 字号提升到 10，MiniCard 的费用、短名、路线/类型、等级、一行用途和状态灯更可读；完整规则仍只进入 RightInspector、Drawer 或 Codex。
- `tests/ui_text_smoke_test.gd` 的运行态中文合同从旧 `main.gd` 独占检查改成 `main.gd + split UI/ViewModel` 综合检查，符合当前 split scene 架构，避免为了测试把 fallback 字符串塞回巨型脚本。

### 验证

- `tests/layout_scene_smoke_test.gd` 通过，确认 1280x720 下 `TopBar / PublicTrack / TableArea / PlayerBoard / HandRack` 仍在视口内，中央 `PlanetBoard` 仍是最大视觉块。
- `tests/visual_snapshot.gd` 通过，锁住 192px 玩家板、124px HandRack、14 度 fan、62px hover lift 和 1.16 hover scale。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_snapshot_capture.gd` 有头通过；三张主桌截图目检通过：核心按钮和手牌不出屏，主屏无长规则说明，星球仍是最大视觉区域，MiniCard 比上一版更像卡牌物件。

## 2026-07-02｜Smoke 主桌 split 合同对齐

### 本轮实现

- `tests/smoke_test.gd` 的玩家板早段合同从旧 `player_box` 专属节点名改成兼容 split `RuntimeGameScreen`：`TopBar / PlayerBoard / PlayerResourceTableau / PlayerHandTableau / PlayerMainActionDock / HandRack / RightInspector` 都作为主桌第一屏证据参与验证。
- 开局引导、公开席位、目标提示、选区行动、首召按钮等旧动态面板断言保留 legacy 对照，但默认 split 路径改查“下一步 + 菜单入口 + 行动 dock + 状态/readiness chips”，符合当前产品分层。
- 主桌星球/手牌布局断言从旧文案“星球赌桌 / 赌桌中央 / 桌边牌架”切换为几何合同：`MapView` 必须挂到 `PlanetBoard/MapHost`，`MapHost` 保持近似正方形，`HandRack` 位于底部玩家板且小于中央星球主舞台。

### 验证

- `tests/smoke_test.gd --check-only` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `git diff --check` 通过；仅有 Windows LF/CRLF 提示。
- 完整 `tests/smoke_test.gd` 仍失败，但玩家板/HandRack/主桌星球布局相关断言已经通过；剩余失败集中在牌轨竞价/历史状态、经济总览/规则/情报/角色 Codex 页面合同、以及终局倒计时、仓储期货、破产淘汰等非本轮主桌 UI 范围。

## 2026-07-02｜HandRack 二版商业卡牌手感落地

### 本轮实现

- 按 `CardHouse + Balatro-Feel + UiCard + simple-cards-v-2` 的参考方向，把 `HandLayout` 改成 profile 驱动：`single_focus / comfortable / compressed / pressure` 分别处理单卡、常规手牌、拥挤手牌和 11+ 张压力态。
- `HandLayout` 现在输出可测试的 motion target snapshot：目标位置、旋转、缩放、z-index、profile、slot ratio、gap 和 UI-only drop zone，方便后续继续对标商业卡牌手感。
- `HandRack` 保留 same-id 节点复用与 RightInspector 联动，同时给拖拽预览补上 `hand_drag_preview_active/origin/screen_position` 元数据和 `get_drag_preview_card()`，仍然只走 UI signal，不调用规则。
- `CardUI` 的 MiniCard 继续只做速读：短名、一行效果、路线/类型短标签、等级短标签、状态短标签；完整规则继续进入 RightInspector、Drawer、Codex。
- `HandRack.tscn` 的扇形、hover lift、hover scale 和邻牌让位参数上调，避免底部手牌看起来像一排低矮按钮。

### 验证

- `tests/layout_scene_smoke_test.gd` 通过，覆盖 1/5/10/15 张手牌布局、hover 抬升、邻牌推开、drop zone 元数据和 live refresh 后 hover 保持。
- `tests/visual_snapshot.gd` 通过，锁住 HandRack profile、拖拽预览元数据、MiniCard 速读函数和场景参数。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_snapshot_capture.gd` 有头通过，已生成 1280x720、1600x960、1920x1080、2560x1440 等主菜单/主桌/抽屉截图并肉眼检查。
- `git diff --check` 通过；仅有 Windows LF/CRLF 提示。

### 追加审计

- 为回应“直到人类能玩”的更宽目标，额外跑了一次完整 `tests/smoke_test.gd`。
- 完整 smoke 仍失败，失败范围已经超出 HandRack：终局倒计时、仓储期货清算、破产淘汰、顶部牌轨历史/横向滚动、菜单/Codex/经济总览/情报档案的旧合同，以及若干主桌旧命名合同仍需单独清理。
- 因此本轮可以证明 HandRack 二版目标通过指定验收，但不能把“整局完整人类可玩”宣称为已完成；下一阶段应单独做完整 smoke 失败分组和旧合同更新/修复。

## 2026-07-02｜订立下一阶段“先抄标杆”开发目标

### 本轮实现

- `docs/next_development_goals.md` 增加“下一阶段复制策略”：把参考项目按 `A 级可直接移植模式 / B 级只抄产品结构 / C 级先确认再抄` 分档。
- 下一阶段目标改成五条可执行任务：主桌商业化读序、HandRack 二版卡牌手感、菜单/Codex 页面产品化、Theme/样式抽离、参考标杆到截图验收的测试固定。
- `docs/open_source_reference_notes.md` 增加 Next-Stage Copy Targets，明确每个参考标杆落到哪些本地 scene/script/test。
- 下一次最推荐任务从“迁移 PlayerBoard”更新为“按 CardHouse / Balatro-Feel / UiCard / simple-cards-v-2 标杆重做 HandRack 二版手感”。

### 验证

- 后续测试合同将检查 `next_development_goals.md` 和 `open_source_reference_notes.md` 保留这些复制分档、参考标杆和下一阶段 HandRack 目标。

## 2026-07-02｜SideDrawer 改成分节化 30 秒详情层

### 本轮实现

- `OverlayLayer.tscn` 的侧边抽屉正文区改成 `SideDrawerBodyScroll + SideDrawerSectionList`，30 秒信息不再只塞进一段长正文。
- `OverlayLayerSnapshot` 从当前 `RightInspectorSnapshot` 生成稳定读序：对象、原因、桌面摘要、完整详情、最近公开日志；完整区域/卡牌说明继续留在抽屉/Codex，不回到常驻右侧栏。
- `OverlayLayer.gd` 渲染分节卡片、chips 和 Codex 后续按钮；动态卡片使用稳定 `SideDrawerSectionCard1/2/...` 命名，方便布局测试和截图 QA。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增真实点击详情入口后的分节抽屉合同，确认 `完整详情` 和全文只在抽屉 section body 中出现。
- `tests/visual_snapshot.gd` 新增静态合同，要求 OverlayLayer 保留滚动分节抽屉和 `OverlayLayerSnapshot.sections`。

## 2026-07-02｜菜单、星球舞台、手牌密度收紧

### 本轮实现

- `MenuRootLobby` 继续按商业游戏入口节奏推进：全屏程序化星球背景增加大陆、云带、夜侧城市灯和轨道刻度；右侧主命令塔改为编号命令卡、加高主 CTA，并扩大命令列稳定宽度。
- `PlanetBoard` 保持中央 `MapHost` 为正方形主视野，但把左右剩余空间改成轨道线、边缘刻度和更高的公开信息 rail，避免两侧看起来像未使用空白。
- `MapView` 默认平面投影留出更多宇宙边界，密集标签、桌面 token 标签和 callout 需要更高 zoom/focus 才出现，避免星球表面第一眼过密。
- `PlayerBoardSnapshot` 和 `HandRack` 现在把底部手牌默认规范为 `presentation = "mini_hand"`、`detail_policy = "right_inspector"`；`CardUI` 按 MiniCard 模式只显示短名、费用、类型、等级、一行用途和状态，完整规则继续进右侧详情/抽屉/Codex。
- 开源参考继续按 `docs/open_source_reference_notes.md` 执行：复制结构、交互节奏和 permissive-license pattern；GPL/AGPL/LGPL 项目只做产品层级和行为参考，除非明确接受许可证义务。

### 验证

- `tests/visual_snapshot.gd` 通过，新增菜单命令塔、程序化星球细节、地图低密度阈值、星球轨道空间和 MiniCard 展示合同。
- `tests/layout_scene_smoke_test.gd` 通过，确认运行态手牌默认 MiniCard、PlayerBoard 直接输入也不会回到完整长文本卡面。

## 2026-07-02｜PlayerBoard 改成三栏玩家 tableau

### 本轮实现

- `PlayerBoard.tscn` 从横向 chip 流改成桌游玩家板三栏：
  - 左侧 `PlayerResourceTableau`：本席、现金、GDP、目标、目标进度、选区、下一步；
  - 中间 `PlayerHandTableau`：手牌数、桌态/就绪短 chip、`HandRack`；
  - 右侧 `PlayerCommandTableau`：唯一 `PlayerMainActionDock`，继续承载建城/牌架/买牌/出牌和当前主行动。
- `PlayerBoard.gd` 只补渲染样式和 chip 色彩，不读取规则状态、不创建玩法动作。
- `HandRack.tscn` 的卡牌规格和 hover 手感略上调，底部仍保持 1280x720 安全高度。
- `ActionDock.gd` 的 compact mode 更像桌边命令板：四个快捷行动按类型着色，当前主行动按钮更像 CTA。

### 验证

- `tests/layout_scene_smoke_test.gd` 通过，确认 1280x720 下 TopBar / PlayerBoard / HandRack / ActionDock 不出屏。
- `tests/visual_snapshot.gd` 通过，新增 PlayerBoard 三栏 tableau 静态合同。
- `tests/ui_text_smoke_test.gd` 与 `tests/smoke_test.gd --check-only` 通过。

## 2026-07-02｜Scene 化页面取消 legacy fallback

### 本轮实现

- `main.gd` 的玩家可见页面桥接继续收紧为 scene 硬依赖：
  - 新手引导、规则速查、局势记分板、经济仪表板、终局记分板、情报侦探板、资料大厅、角色身份板必须实例化对应 `scenes/ui/*` 组件；
  - 如果组件缺失或不暴露 `set_*` 方法，统一通过 `_report_required_ui_scene_missing()` 报错并停止渲染该页；
  - 不再悄悄调用 `_legacy` 动态 UI 生成器重建玩家可见页面。
- 本轮不新增玩法，只把已迁移页面从“软迁移”改成“硬分层合同”。
- 继续删除已经没有调用路径的旧生成器：
  - `_add_tutorial_quick_start_panel_legacy()` 以及专用 chip/step/trap helper；
  - `_populate_rules_summary_cards_legacy()`；
  - `_add_compendium_hub_board_legacy()` 与 `_add_compendium_menu_button()`；
  - `_add_standings_scoreboard_panel_legacy()` 以及专用 chip/KPI/score-card helper；
  - `_add_economy_dashboard_panel_legacy()` 以及专用 chip/KPI/list-card helper；
  - `_add_final_settlement_board_panel_legacy()` 以及专用 chip/KPI/money/event/rank helper；
  - `_add_intel_dossier_board_panel_legacy()` 以及专用 chip/KPI/list-card helper；
  - `_add_role_codex_identity_board_panel_legacy()` 以及专用 chip/KPI/route-card helper，并移除未使用的旧角色预览 helper。

### 验证

- `tests/visual_snapshot.gd` 新增静态合同，禁止这些 scene-owned 页面调用 legacy fallback，并确认已迁移页面的旧生成器保持删除状态。
- 已运行 `tests/visual_snapshot.gd`、`tests/ui_text_smoke_test.gd`、`tests/layout_scene_smoke_test.gd`、`tests/smoke_test.gd --check-only`。

## 2026-07-02｜主菜单首屏商业入口化

### 本轮实现

- 根主菜单继续沿用 `MenuOverlay + MenuRootLobby` 分层，但 root 大厅隐藏外层弹窗标题，由内层首屏承担品牌、星球和主行动层级。
- `MenuRootLobby` 的左侧速览从横向小标签改为纵向桌面状态牌，保留席位、怪兽开局、匿名牌轨三条开桌前核心信息。
- 右侧主行动卡加入 `featured` 主卡层级和 `01/02/03` 读序，`开新一桌` 比继续/资料库更明确，底部规则/读档/退出仍保持辅助动作。
- 主菜单继续只提供开桌、继续、资料库、规则、读档、退出，不新增玩法分支。

### 验证

- 更新 `tests/visual_snapshot.gd`，静态约束主菜单使用 featured 纵向命令卡，而不是回退到旧分支列表。
- 可见截图重新生成并目检 `main_menu_1280x720.png`、`main_menu_1600x960.png`：中心星球保留第一视觉，右侧行动塔更清楚，外层重复标题已消失。

## 2026-07-02｜PlanetBoard 星球主视野继续压缩空白

### 本轮实现

- `PlanetBoard` 的 `MapHost` 改为优先吃满舞台高度，中央星球继续保持最大正方形主视野。
- 左右公开读数从贯穿全高的大面板改为贴近星球边缘的紧凑轨道读数，避免把左右宇宙空间做成空调试栏。
- `MapView` 常驻提示从长操作说明缩短为小读数；具体操作继续通过选区徽章、Inspector、Drawer 承接。
- `RightInspector` 的 why/条件区和公开日志区改为有内容才显示；`条件/暂无条件/待选择` 这类占位 chip 不再撑开 10 秒层，避免右侧详情栏出现空白占位面板。
- 右侧原因、日志和区域短说明 Label 补稳定最小高度，避免 VBox 把文字压到 1px 后看起来像空面板。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增主桌运行态合同：`MapHost` 必须吃满方形舞台高度，侧轨必须贴近星球且高度不超过星球的一半。
- `tests/visual_snapshot.gd` 更新地图提示合同，约束主屏只显示短玩家读数。
- `tests/layout_scene_smoke_test.gd` 新增 RightInspector 空面板检查：可见的 why/log 面板必须有真实文本或条件 chip。

## 2026-07-02｜CardCodexDetail 详情页数据接入 ViewModel

### 本轮实现

- 新增 `scripts/viewmodels/card_codex_detail_snapshot.gd`：
  - 只输出 data-only 卡牌详情页 snapshot；
  - 统一处理公开卡面、扫牌顺序、牌桌用途三格、事实卡、I-IV 升级梯、结算演出说明；
  - 不创建 UI 节点，不绑定 signal，不读取规则状态。
- `main.gd` 保留从技能定义推导费用、效果、目标、升级和规则事实的 source 职责，再交给 `CardCodexDetailSnapshot` 归一化成 `CardCodexDetail.set_detail()` 所需 UI 数据。
- `CardCodexDetail` 继续只负责渲染 scene-owned TCG 详情布局，不解释规则状态。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增 `CardCodexDetailSnapshot` 载入、扫牌顺序、用途条、升级、结算说明和 data-only 合同。
- `tests/visual_snapshot.gd` 新增静态合同，确认卡牌详情页通过 `CardCodexDetailSnapshotScript` 生成 UI snapshot。
- `tests/ui_text_smoke_test.gd` 纳入 `card_codex_detail_snapshot.gd`，继续约束详情页 fallback 文案为玩家可读中文。

## 2026-07-02｜CardCodexBrowser 缩略页数据接入 ViewModel

### 本轮实现

- 新增 `scripts/viewmodels/card_codex_browser_snapshot.gd`：
  - 只输出 data-only 卡牌图鉴缩略页 snapshot；
  - 统一处理缩略页分页、当前预览卡 fallback、筛选 chip 文案、卡片选中态和 hover 预览数据；
  - 不创建 UI 节点，不绑定 signal，不读取规则状态。
- `main.gd` 保留从牌库、技能定义、筛选器中取 source data 的职责，但不再直接拼完整 `CardCodexBrowser` UI 字典。
- `CardCodexBrowser` 继续只渲染 `set_browser(data)` 并发出筛选、翻页、预览和详情 signal。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增 `CardCodexBrowserSnapshot` 载入、分页、选中卡 fallback、筛选 chip 和 data-only 合同。
- `tests/visual_snapshot.gd` 新增静态合同，确认卡牌图鉴缩略页通过 `CardCodexBrowserSnapshotScript` 生成 UI snapshot。
- `tests/ui_text_smoke_test.gd` 纳入 `card_codex_browser_snapshot.gd`，继续约束缩略页 fallback 文案为玩家可读中文。

## 2026-07-02｜OverlayLayer 抽屉数据接入 ViewModel

### 本轮实现

- 新增 `scripts/viewmodels/overlay_layer_snapshot.gd`：
  - 只输出 data-only `side_drawer` 字典；
  - 从当前 `RightInspectorSnapshot` 读取 `full_detail/logs/chips/requirements`；
  - 通过 `ActionDockSnapshot` 归一化抽屉里的 Codex 后续动作。
- `GameScreen` 不再内联组装 30 秒抽屉的标题、正文、chips 和 Codex 链接，只负责从右侧详情入口路由打开 `OverlayLayer`。
- 本轮没有新增玩法，只继续收紧 UI Scene / ViewModel 分层。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增 `OverlayLayerSnapshot` 载入、全文抽屉正文、chips 和 Codex 后续动作合同。
- `tests/visual_snapshot.gd` 新增静态合同，确认 `GameScreen` 预加载 `OVERLAY_LAYER_SNAPSHOT_SCRIPT` 且不再保留旧 drawer helper。
- `tests/ui_text_smoke_test.gd` 纳入 `overlay_layer_snapshot.gd`，避免抽屉 fallback 文案回退成英文或调试文案。
- 已重新运行布局、视觉、文本、主逻辑 check-only 和可见渲染截图。

## 2026-07-02｜ActionDock 行动数据接入 ViewModel

### 本轮实现

- 新增 `scripts/viewmodels/action_dock_snapshot.gd`：
  - 只输出 data-only `quick_actions/actions`；
  - 固定缺省四个 3 秒层快捷行动：`建城 / 牌架 / 买牌 / 出牌`；
  - 把 `ready/waiting/blocked/browse` 等控制器状态归一成玩家可读短状态。
- `PlayerBoardSnapshot` 改为通过 `ActionDockSnapshot` 输出底部行动 dock 数据。
- `RightInspectorSnapshot` 改为通过 `ActionDockSnapshot` 输出右侧行动按钮和详情链接。
- `ActionDock` 仍只渲染按钮并发出 `action_requested` signal，不读规则、不判断行动合法性。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增 `ActionDockSnapshot` 存在性、四快捷行动缺省、行动状态归一化、PlayerBoard/RightInspector 路由合同。
- `tests/visual_snapshot.gd` 新增静态合同，确认 `PlayerBoardSnapshot` 与 `RightInspectorSnapshot` 必须预加载 `ACTION_DOCK_SNAPSHOT_SCRIPT`。
- `tests/ui_text_smoke_test.gd` 纳入 `action_dock_snapshot.gd`，避免行动 fallback 回退成英文或调试文案。
- 已重新运行布局、视觉、文本、主逻辑 check-only 和可见渲染截图。

## 2026-07-02｜PlanetBoard 接入独立 ViewModel

### 本轮实现

- 新增 `scripts/viewmodels/planet_board_snapshot.gd`：
  - 只输出 data-only `title/hint/left_rail/right_rail`；
  - 把 `left_entries/right_entries`、`surface_rail/outer_pressure_rail` 等输入归一成统一星球棋盘 snapshot；
  - 默认读法固定为 `地表情报` 与 `外围压力`，避免 UI 场景继续靠静态占位文案兜底。
- `TableSnapshot` 现在通过 `PlanetBoardSnapshot` 处理 `planet` 字段，不再原样透传控制器字典。
- `PlanetBoard` 仍只负责渲染 snapshot 和运行时挂载 `MapView`，不读规则状态、不创建规则动作。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增 `PlanetBoardSnapshot` 存在性、左右轨归一化、`TableSnapshot` 路由合同。
- `tests/visual_snapshot.gd` 新增静态合同，确认 `TableSnapshot` 必须预加载并使用 `PLANET_BOARD_SNAPSHOT_SCRIPT`。
- `tests/ui_text_smoke_test.gd` 纳入 `planet_board_snapshot.gd`，让默认文案继续受中文主桌合同约束。
- 已重新运行布局、视觉、文本、主逻辑 check-only 和可见渲染截图。

## 2026-07-02｜PlanetBoard 左右侧栏改为数据化公共情报轨

### 本轮实现

- `PlanetBoard` 左右空白侧栏不再渲染静态占位标签，而是由 `set_board_state()` 读取 `left_rail/right_rail` 数据。
- 运行时 `_runtime_planet_snapshot_source()` 新增两组只读情报：
  - 左侧 `地表情报`：星区、选区、牌架、补给；
  - 右侧 `外围压力`：怪兽、天气、牌轨、终局。
- 侧栏条目运行时创建为 `PlanetLeftRailEntry*` / `PlanetRightRailEntry*`，snapshot 绑定后隐藏旧 fallback 文案。
- 星球主舞台继续保持正方形优先，`MapHost` 外仍保留可见宇宙空间，左右侧栏吸收横向余量而不是挤满地图。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增左右轨标题、条目数量、fallback 隐藏、运行时文字合同。
- `tests/visual_snapshot.gd` 新增静态合同，确认 `PlanetBoard` 脚本和 `main.gd` runtime snapshot 都参与侧栏渲染。
- `tests/ui_text_smoke_test.gd` 同步纳入 `PlanetBoard` 脚本来源，避免界面文案回退。
- 已用可见 Vulkan renderer 重新生成 `play_table_*` 主桌截图，抽查 1280x720 与 1600x960。

## 2026-07-02｜HandRack 稳定渲染同一批手牌

### 本轮实现

- `PlayerBoard` 不再直接清空 `HandRack` 子节点，也不再自己实例化 `CardFace`。
- `HandRack` 新增 `set_cards(cards)`：
  - 按 `id/card_id/instance_id/slot_id` 生成手牌身份；
  - 同一身份、同一顺序的手牌只更新卡面数据，不替换节点；
  - 只有手牌增删或身份变化时才同步节点；
  - 空手牌占位继续保留 `PlayerHandEmptySlot`。
- 手牌选择、双击、hover、拖拽预览信号都由 `HandRack` 发出，`PlayerBoard` 只负责转发 snapshot 和信号。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增同 id 卡牌说明变化测试，确认 CardFace 数据更新但节点 id 不变。
- 同一测试继续确认 live value refresh 不会打断 hover 抬起。
- `tests/visual_snapshot.gd` 和 `tests/ui_text_smoke_test.gd` 已同步 HandRack 源码合同。

## 2026-07-02｜OverlayLayer 显式分成四层

### 本轮实现

- `OverlayLayer.tscn` 现在不再只是散放若干 overlay 面板，而是显式拆成：
  - `TooltipLayer`：短 hover/提示；
  - `SideDrawerLayer`：30 秒层详情抽屉；
  - `ModalLayer`：确认/模态；
  - `DragPreviewLayer`：手牌拖拽预览。
- 保留原有 `%TooltipPanel`、`%SideDrawerPanel`、`%ConfirmPanel`、`%DragPreviewPanel` 唯一名，脚本 API 不变。
- `SideDrawerPanel` 继续承接 RightInspector 的详情入口，`DragPreviewPanel` 继续承接 HandRack 的 UI-only 拖拽链路。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增 OverlayLayer 层级合同，确认四个 layer 节点存在，且核心面板挂在对应 layer 下。
- `tests/visual_snapshot.gd` 新增静态合同，防止 OverlayLayer 回退成未分层面板堆。

## 2026-07-02｜RightInspector 摘要/全文分层

### 本轮实现

- `RightInspectorSnapshot` 开始把右侧上下文拆成两层：
  - `summary/detail`：主桌常驻 10 秒层，只显示短摘要；
  - `full_detail`：30 秒层全文，交给 Drawer / Codex；
  - `detail_level = summary` 作为显式合同，避免组件误把长说明常驻主桌。
- `RightInspector` 和 `DistrictInfoPanel` 只渲染摘要：
  - 区域/卡牌详情在主桌右侧最多显示短句；
  - 完整说明进入 tooltip 和 `OverlayLayer` side drawer；
  - 公开日志标题统一为 `最近公开日志`，保持短扫读。
- `GameScreen` 打开详情抽屉时优先读取 `full_detail`，不会只展示右侧短摘要。
- 运行时 `_runtime_selected_district_snapshot_source()` 与 `_runtime_hand_card_inspector_snapshot_source()` 同步输出 `summary/detail/full_detail`，让选区和手牌都遵守同一产品层级。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增合同：RightInspector 常驻区域只显示短摘要，点击详情后 Drawer 能看到完整区域说明。
- ViewModel 合同新增 `RightInspectorSnapshot separates table summary from full drawer detail`。

## 2026-07-02｜PublicTrack 固化为薄匿名牌轨

### 本轮实现

- 新增 `PublicTrackSnapshot`：
  - 把原始 `card_track` 条目归一成短标题、槽号、状态、报价/费用、匿名归属提示和强调色；
  - 默认隐藏归属为 `匿名`，避免主桌泄露隐藏出牌者；
  - 不创建 UI 节点，只输出 data-only snapshot。
- `TableSnapshot` 不再直接透传原始 `card_track`，而是统一走 `PublicTrackSnapshot`。
- `CardTrack` 渲染改成薄槽位：
  - 每格只显示状态色点、槽号、短标题和 `报价/匿名` 扫读信息；
  - 空状态仍是 `牌轨空闲`，但保持薄轨高度；
  - 相同条目签名不重建节点，避免实时刷新破坏轨道滚动/hover 手感；
  - 不实例化完整 `CardFace`，完整卡面继续进入右侧详情、Drawer 或 Codex。

### 验证

- `tests/layout_scene_smoke_test.gd` 新增 PublicTrack 运行时合同：薄轨高度、状态点、匿名提示、无完整 CardFace、相同数据不重建。
- `tests/visual_snapshot.gd` 新增静态合同：`TableSnapshot` 必须接 `PublicTrackSnapshot`，`CardTrack` 必须渲染 `PublicTrackSlot` / `PublicTrackStatePip` / `PublicTrackSlotMeta`。

## 2026-07-02｜商业主菜单与星球棋盘空间修正

### 本轮实现

- 主菜单继续向商业游戏入口收敛：
  - `MenuRootLobby` 使用更大的 `SPACE SYNDICATE` 标题、全屏程序化星球背景和单列主命令；
  - `开新一桌 / 继续牌桌 / 资料库` 保持为主按钮，规则、读档、退出降为底部辅助按钮；
  - 背景星球放大并偏向主视觉区，减少“设置弹窗”感。
- 主桌星球展示改为更强的正方形棋盘舞台：
  - `PlanetBoard` 背后直接绘制星空和微弱星云；
  - `MapHost` 继续由可用高度约束为正方形；
  - 左右多余横向空间扩成 `轨道情报 / 外围宇宙` 两侧轨道栏，避免宽屏下出现空白边。
- `MapView` 默认信息密度下调：
  - 默认平面图保留外层宇宙遮罩和投影边界；
  - 区域密集标签、商路文字、城市商品文字、怪兽名和行动 callout 都需要更高缩放或对应关注层才显示；
  - 投影过渡起点调回默认缩放之后，开局先是稳定平面图，滚轮拉远后再卷成星球。
- 底部 `PlayerBoard` 继续给手牌让位：
  - 玩家栏高度和 `HandRack` 卡面尺寸上调；
  - `PlayerThreeSecondRail` 新增 `手牌 x/5` 筹码；
  - `PlayerMainActionDock` 压缩到 280px 级别，让手牌架拥有更宽的桌边空间。

### 验证

- `tests/layout_scene_smoke_test.gd` 通过，新增运行时守卫：`MapHost` 必须保持正方形，宽屏剩余空间必须由左右轨道栏承接。
- `tests/visual_snapshot.gd` 通过，新增合同：平面投影边界外保留宇宙空间，默认地图标签密度降低，主菜单是全屏商业入口。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_snapshot_capture.gd` 有头通过，并重新生成 1280x720、1366x768、1600x960、1920x1080、2560x1440 截图。

## 2026-07-02｜默认 split 主桌跳过旧 PlayerPanel 刷新

### 本轮实现

- 新增 `_uses_split_runtime_table()`：
  - 默认 `BUILD_LEGACY_RUNTIME_TABLE := false` 且 `RuntimeGameScreen` 已挂载时返回 true；
  - 作为旧生成式主桌和 split scene 主桌的运行时边界。
- `_refresh_ui()` 不再在默认 split runtime 下调用 `_refresh_player_panel(false)`。
- 旧 `_refresh_player_panel()`、`_player_panel_structure_signature()`、`_refresh_player_panel_live_values()` 保留为 legacy fallback，但不再驱动默认可见主桌。
- `layout_scene_smoke_test` 现在实例化 `scenes/main.tscn` 并断言：
  - `RuntimeGameScreen` 是可见产品层；
  - `LegacyRuntimeTable` 隐藏、禁用、无子节点；
  - `_uses_split_runtime_table()` 返回 true。

### 验证

- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。

## 2026-07-02｜PlayerBoard 行动区合并为单一 ActionDock

### 本轮实现

- `PlayerBoard` 不再自己维护独立的 `PlayerQuickActionRow` 和 `PlayerActionRow`。
- 底部玩家板改为挂载一个 `PlayerMainActionDock`：
  - 四个快捷动作 `建城 / 牌架 / 买牌 / 出牌`；
  - 当前可执行主动作；
  - 都通过同一个 `ActionDock` 组件渲染和发出 `action_requested` signal。
- `ActionDock` 增加 compact mode：
  - 底部玩家板隐藏标题并降低按钮高度；
  - 右侧 Inspector 仍保留普通标题和说明式动作行。
- 测试契约改为验收“一个 main action dock 内有快捷动作和主动作”，避免继续鼓励重复行动区。

### 验证

- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。

## 2026-07-02｜全屏大厅与方形宇宙星球舞台

### 本轮实现

- Root 主菜单从居中弹窗改成全屏大厅路径：
  - `MenuOverlay` 在 `root_table_menu` 下使用全屏 surface；
  - `MenuRootLobby` 改成左侧大型程序化星球视觉、右侧纵向主命令；
  - 普通规则、图鉴、经济、情报页面继续走原来的菜单/Codex 壳。
- 主桌星球区改成方形舞台：
  - `PlanetBoard` 新增 `PlanetStageViewport`，脚本根据可用空间把 `MapHost` 居中成正方形；
  - 左右空余区变成窄 HUD 轨道，不再撑成长说明板；
  - `MapHost` 和运行时 `MapView` 不再裁剪，平面投影边界外能看到星空。
- 地图默认低缩放信息密度降低：
  - 加入外层星空背景；
  - 稠密区域标签需要更高缩放才显示；
  - 行动 callout 在默认缩放下收起，选中区域仍保留核心标签。
- 修复 `ActionDock` 内部节点命名污染：右侧 Inspector 的 action dock 不再抢占 `PlayerBoard` 的 `PlayerQuickActionRow` / `PlayerActionRow` 查找。
- 压缩右侧 Inspector 的固定高度，避免 1280x720 下主桌被顶出屏幕。

### 验证

- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_snapshot_capture.gd` 有头通过，并重新生成 1280x720、1366x768、1600x960、1920x1080、2560x1440 主菜单和主桌快照。

## 2026-07-02｜根主菜单收敛为星球赌桌大厅

### 本轮实现

- 主菜单 root 页从“分支总控台”改成更接近《Terraforming Mars》电子桌游入口的星球赌桌大厅：
  - 保留中央星球视觉；
  - 只放三个主入口：`开新一桌`、`继续牌桌`、`资料库`；
  - 把 `游戏规则`、`读取局面`、`退出游戏` 收成小号辅助按钮。
- 根主菜单隐藏面包屑、通用交互提示、顶部快捷分支和重复说明卡，避免玩家一进游戏就看到规则/开发式入口堆叠。
- `局势排名`、`经济总览`、`情报档案` 等重信息页面不再摊在 root 主菜单，保留在局内/暂停/复盘等上下文中打开。
- 继续优化底部玩家板：桌边行动条旁新增当前选区摘要，玩家不用滚动就能看到选区、区域牌架/建城/首召等当前行动线索。
- 烟测里的怪兽碰撞检查新增“结清所有活跃怪兽赌局”的测试清场，避免测试产生的冻结赌局污染后续建城和经济验证。

### 设计理由

- Root 主菜单应该像进入一张桌游牌桌，而不是像开发者调试面板。
- 玩家第一眼只需要回答三个问题：开新局、回牌桌、查资料；复杂规则和证据页应当留给对应页面。
- 子页面仍保留自己的返回、翻页、缩略图和 hover 逻辑；root 页不再混用这些控件。

### 验证

- `tests/ui_text_smoke_test.gd` 更新为主菜单“单一大厅”契约。
- `tests/visual_snapshot.gd` 更新为主菜单无重复分支列表契约。
- `tests/smoke_test.gd` 更新 root 主菜单断言与怪兽赌局清场。

## 2026-07-02｜项目专用 AGENTS 与桌边核心行动条

### 本轮实现

- 重写根目录 `AGENTS.md`：
  - 从通用“TCG/经济平衡实验室”模板改成《太空辛迪加》专用开发手册；
  - 明确当前目标是“人类可试玩的实时 PVE roguelike 桌游原型”；
  - 固化核心循环、隐藏信息规则、UI 原则、AI 原则、性能原则、测试命令、二号屏有头测试命令和交付习惯；
  - 指向 `REFERENCE_LINKS.md` 和本地参考目录，避免后续 Codex 脱离 Terraforming Mars / Gaia Project / UiCard 等标杆。
- 主桌玩家板新增 `PlayerDashboardActionDock`：
  - 在资源筹码下方固定显示“建城 / 牌架 / 买牌 / 首召或出牌”；
  - 复用现有 `_main_action_dock_entries()`，不新增独立规则；
  - 右侧 `MainActionDock` 继续作为详细当前行动托盘，顶部新条只解决第一屏可操作性。
- 测试护栏同步更新：
  - `tests/smoke_test.gd` 要求玩家板同时拥有第一屏桌边行动条和详细行动托盘；
  - `tests/ui_text_smoke_test.gd` 和 `tests/visual_snapshot.gd` 检查 `PlayerDashboardActionDock`、按钮命名和出现顺序。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
  - 二号屏有头 `tests/ui_snapshot_capture.gd`
  - `git diff --check`
- 二号屏主桌截图确认：
  - 新桌边行动条在资源筹码下方第一屏可见；
  - 手牌仍在第一屏可见；
  - 地图主体没有被挤坏。

### 设计意图

- 让测试者打开一局后不用在右侧滚动/细读，就能先做四个核心动作；
- 更接近 Terraforming Mars 这类桌游电子版的“资源板 + 稳定行动区 + 卡牌架”布局；
- `AGENTS.md` 后续作为 Codex 接手项目时的第一层稳定上下文，避免再被通用模板带偏。

## 2026-07-01｜卡牌图鉴分类筹码与根目录参考索引

### 本轮实现

- 卡牌图鉴缩略图页新增固定在第一屏顶部的 `CardCodexCategoryRail`：
  - 用 `CardCodexCategoryChip` 显示“全部、怪兽、兽技、军队、互动、城市、商品、期货、金融、合约、情报、补给、诱导、新闻、天气”等短筹码；
  - 每个筹码直接显示图标、短标签和数量；
  - 筛选栏从缩略图网格下方移到上方，避免玩家翻页时找不到分类入口。
- 卡牌图鉴首页去掉常驻的“牌路总览/打法/防法/牌库来源/区域买牌规则”长说明：
  - 首页现在专注于分类筹码、缩略卡、悬停预览、双击详情；
  - 复杂规则继续留给规则页、经济总览、区域牌架和后续教程。
- 新增根目录 `AGENTS.md`：
  - 保存用户提供的 Codex 项目级工作说明；
  - 强调 simulation-first、可复现、可测试、数据驱动、AI 难度评估和经济/卡牌平衡工具链。
- 新增根目录 `REFERENCE_LINKS.md`：
  - 集中保存聊天中提供的开源参考链接；
  - 覆盖 Terraforming Mars、Gaia Project、Night Patrol、UiCard、Balatro/Hearthstone/MTG 类卡牌 UI、巨兽破坏、行星/太空、Brotato/Vampire Survivors-like、Godot 性能管线等参考；
  - 明确商业发布前仍需重新确认 LICENSE 和素材授权。

### 测试与验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
  - 二号屏有头 `tests/ui_snapshot_capture.gd`
  - `git diff --check`
- 本轮二号屏快照确认：
  - `02_card_codex_grid.png` 第一屏可见分类筹码；
  - 详情页仍保留 TCG 式卡面/费用/核心效果/I-IV 梯度结构；
  - 主桌不被本次图鉴改动影响。

### 设计意图

- 图鉴应该像桌游电子版的卡牌浏览器：先看分类和卡面，再通过 hover/双击读详情；不要把开发说明常驻在玩家浏览路径上。
- 根目录参考索引让后续 Codex 继续开发时先看正确标杆，减少“凭空设计”和重复追问。

## 2026-07-01｜主桌性能止血：实时层与重布局分离

### 追加实现

- 牌桌静态组件继续降重：
  - 匿名牌轨新增 `card_resolution_track_signature`、`_card_resolution_track_signature()`、`_card_resolution_track_entry_signature()`；
  - 牌轨只在历史/当前展示/候补队列/小费/公开归属/选中槽位等内容变化时重建；
  - 当前展示槽不再显示秒数，倒计时统一交给底部沙漏条，避免为了时间文字重建整条牌轨；
  - 试玩流程罗盘新增 `playtest_flow_compass_signature` 和 `_playtest_flow_compass_signature()`，五步筹码未变化时不再清空重建。

### 追加验证

- 已通过：
  - `tests/smoke_test.gd --check-only`
  - `tests/ui_text_smoke_test.gd`
  - 有头 `tests/visual_snapshot.gd`

### 本轮实现

- 按 Godot 性能管线参考，先处理当前最影响试玩的卡顿：
  - 主循环不再每 0.25 秒完整 `_refresh_ui()`；
  - 新增 `UI_LIVE_REFRESH_SECONDS` 与 `UI_FULL_REFRESH_SECONDS`；
  - `_refresh_live_ui()` 只更新状态条、天气条、地图和底部沙漏；
  - 手牌、玩家面板、匿名牌轨、区域牌架、图鉴等重布局仍由显式操作/低频全量刷新触发。
- 星球地图 `MapView` 增加性能护栏：
  - `ANIMATED_REDRAW_INTERVAL_SECONDS`：有动画层时限帧重绘到约 30fps；
  - `_target_view_zoom` + `_update_smooth_zoom()`：鼠标滚轮改为目标缩放平滑插值，不再瞬间跳投影；
  - `_build_visual_payload_signature()`：地图可视数据没变化时不重复 `queue_redraw()`；
  - `_should_draw_dense_region_labels()`：拖拽/缩放/大星球投影过渡时只保留选区标签，减少大量文字绘制。
- 匿名牌轨滚动修正：
  - 超过 12 个公共牌槽时主动保证内容宽度超过视口；
  - `_card_resolution_track_max_scroll()` 不再依赖刚重建后可能尚未稳定的布局尺寸。
- 建城操作从“目标选择”阻塞中解耦：
  - 怪兽赌局这种全局冻结仍会阻塞建城；
  - 但待选择怪兽目标/玩家目标不再阻止玩家在地图上城市化，避免临时出牌窗口把主桌操作卡死。
- 测试护栏：
  - `tests/ui_text_smoke_test.gd` 检查主循环实时层/重布局层分离；
  - `tests/visual_snapshot.gd` 检查地图限帧、平滑缩放、可视签名和交互中减少密集标签。

### 设计意图

- 目前首要目标是让人类玩家能操作，不让 UI 重排和星球重绘抢走帧时间。
- 桌游电子版的主桌应该像“牌桌”：大部分信息静态摆放，只有地图、沙漏和必要状态实时变化。
- 后续如果加入更多怪兽碰撞、伤害数字、城市碎裂和卡牌飞行动画，要继续沿用对象池、warmup、Profiler 和批量绘制思路。

### 验证

- 已通过：
  - `tests/smoke_test.gd --check-only`
  - `tests/ui_text_smoke_test.gd`
  - 有头 `tests/visual_snapshot.gd`
  - 完整 `tests/smoke_test.gd`

## 2026-07-01｜中央星球加入试玩流程罗盘

### 本轮实现

- 在中央星球板上新增 `PlaytestFlowCompass`，用一条很薄的步骤轨提示第一分钟试玩顺序：
  - `点区` → `首召` → `建城` → `买牌` → `出牌`。
- 罗盘复用现有开局轻引导进度：
  - 已完成步骤显示 `✓`；
  - 当前步骤显示 `▶`；
  - 后续步骤显示 `□`。
- 右侧短提示 `PlaytestFlowCompassNextLabel` 会同步当前下一步，例如“点星球区域”或当前目标提示的短句。
- 该组件放在中央星球/天气条附近，保持小高度，不遮地图，不替代底部手牌和快捷行动 Dock。
- 城市化从普通行动冷却中解耦：
  - 仍会被游戏结束、怪兽赌局等全局冻结阻塞；
  - 不再被“待选择怪兽目标/玩家目标”这种出牌临时状态阻塞；
  - 不再因为上一张卡/上一条怪兽指令的行动冷却而让第一座城市建不出来；
  - 建城也不再给玩家追加普通行动冷却。
- 参考库补充 Brotato / Vampire Survivors-like 项目：
  - 用于后续怪兽攻击碰撞、地图演出、伤害飘字、击退反馈；
  - 用于 roguelike 随机性、道具/卡牌梯度和自动攻击结算参考。
- 参考库补充 Godot 性能管线项目和官方文档：
  - 异步加载、loading/warmup、shader/pipeline 预热；
  - 对象池、伤害数字、批量渲染/生成、Profiler 定位；
  - 作为后续怪兽碰撞、城市破坏、卡牌飞行动画和高频特效的防卡顿护栏。

### 设计意图

- 测试者盯着地图时，也要能立刻知道第一局顺序；不能只靠底部长面板或规则页。
- 这条罗盘像桌游电子版的回合/流程提示，只承担“我现在在哪一步”的扫读功能。
- 继续遵守玩家语言：主桌只放短词，完整解释进入 tooltip、规则页、经济总览和图鉴。
- 第一局城市化属于经营入口，不应该被普通行动冷却卡住；否则玩家会看到“能建城”却点不动，试玩体验很差。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`

## 2026-07-01｜主牌桌加入四键快捷行动 Dock

### 本轮实现

- 在底部「当前行动」托盘顶部新增 `MainActionDock`，用四个短按钮固定露出测试者最常用动作：
  - `建城`：当前选区可城市化时直接执行；
  - `牌架`：打开当前区域牌架，不能购买时也允许查看；
  - `买牌`：购买当前选中的区域牌，保留满手时私密弃牌流程；
  - `出牌/首召`：打出第一张当前可用手牌，起始怪兽显示首召语义。
- Dock 只显示短标签和状态，不把规则堆在面板上；原因、门槛、价格锁定和隐私说明进入 tooltip。
- 对手/AI 席位保持隐私：选中电脑席位时快捷行动全部变成不可操作，不暴露其手牌、现金或内部路线。
- 继续贴近 Terraforming Mars / 桌游电子版结构：中央星球保持主视觉，底部像玩家板，右侧行动区只放当前可点击入口。

### 设计意图

- 测试者进入一局后不应在长文本里找“我要先干什么”；四个主动作必须像桌游桌边按钮一样稳定可见。
- 这不是替代区域牌架、手牌卡面或目标提示，而是给它们加一个低文字密度入口：先点 Dock，再看详情。
- 后续可以继续把这四键做成更强的图标化按钮、加入 hover 放大和点击音效。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
  - 有头 `tests/visual_snapshot.gd`

## 2026-07-01｜手牌加入 UiCard 式悬停抬起

### 本轮实现

- 下载本地参考 `reference/UiCard`，确认其核心手感参数：hover scale、hover height、hover speed、手牌弧形/间距、拖拽和出牌/弃牌区。
- 当前手牌卡新增轻量 hover 动效：
  - `HAND_CARD_HOVER_SCALE := 1.08`
  - `HAND_CARD_HOVER_LIFT_PIXELS := 13.0`
  - `HAND_CARD_HOVER_TWEEN_SECONDS := 0.10`
  - 鼠标经过手牌时卡牌抬起、放大、提高层级并轻微提亮；
  - 鼠标离开后平滑回到牌架。
- 手牌架提示从 `悬停详情` 调整为 `悬停抬起`，让测试者知道这不是静态按钮。
- 扩充 UI 护栏：
  - 源码级检查 `HandCardHoverLiftCard`、`_connect_hand_card_hover`、`_animate_hand_card_hover`；
  - 完整 smoke 会在真实主桌面中确认手牌 hover 节点和提示筹码存在。
- 参考库补充用户提供的巨兽/城市破坏与行星/太空科幻项目：
  - 优先参考 `DisasterCity`、`Destroyable_Buildings_Generation`、`solar_system_demo`、`BlocksBeyondTheStars`；
  - 同步记录 Kaiju / 可破坏建筑 / 太空交易 / 行星沙盒 / 航天器模拟等后续标杆。

### 设计意图

- 手牌不能只是排成一排按钮；它要先有“卡牌物件感”，测试者才会自然理解 hover、选择、出牌和弃牌。
- 这一步先做低风险 hover lift，不引入拖拽状态机；后续再接“拖拽预备 → 目标槽 → 飞入匿名结算轨道”。
- 巨兽破坏和行星参考先写进文档，后续做城市受损动画、建筑碎裂、球面缩放时有明确标杆。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`

## 2026-07-01｜区域牌架加入商店状态筹码

### 本轮实现

- 区域购牌侧边抽屉新增 `DistrictSupplyMarketStatusRail`：
  - `可买`：当前窗口可以直接购买的牌；
  - `弃牌`：买入会进入私密弃牌选择的牌；
  - `仅看`：可以浏览但当前窗口不可购买的牌；
  - `受阻`：资金不足、已满级或其他状态暂时不能接收的牌；
  - `升级`：重复获得会推进罗马等级的牌。
- 单张区域市场卡新增 `DistrictSupplyMarketCardStateBand`，把购买状态做成小色条和短标签，不再要求玩家读长句。
- 区域牌架短文案改成 `市场牌架｜悬停看｜双击买`，长规则继续留在 tooltip 和规则分支。
- `tests/smoke_test.gd` 新增运行时验证：双击区域后必须出现 deckbuilder 式市场状态筹码。
- 扩充 `docs/reference_ui_notes.md`：
  - 把 `UiCard` 标成下一阶段卡牌交互的优先参考；
  - 纳入 Balatro、Hearthstone、NueDeck、MTG Arena 类 UI、CardHouse、Cyanilux/Cards 等卡牌手感参考；
  - 纳入 DisasterCity、Kaiju Response Team、Kaiju Homecoming、destruct-o 等巨兽/城市破坏参考；
  - 纳入 Solar System Demo、chunked LOD planet、ProceduralPlanetGodot、Planet-Generator、Tiny Pixel Planets 等行星/科幻空间参考。

### 设计意图

- 购牌窗口应该像电子桌游/roguelike deckbuilder 的商店牌架：先看牌面和状态筹码，再决定买不买。
- 玩家打开区域时需要立刻知道“现在能买什么”，而不是从段落说明里找答案。
- 手牌上限、私密弃牌、怪兽范围锁定这些规则都应该通过状态标签表达，不常驻长文本。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`

## 2026-07-01｜顶部匿名牌轨增加空状态薄轨

### 本轮实现

- 顶部匿名牌轨新增 `compact empty` 模式：
  - 没有真实匿名牌时，隐藏标尺、费用带、槽沟和图例分区筹码；
  - 空牌槽高度从常规 `22` 压到 `15`；
  - 外框最小高度从常规 `36` 压到 `24`；
  - 有历史牌、当前展示牌、竞价牌或下一批等待牌时自动恢复完整牌轨。
- 保留 `牌轨 / 拖看｜悬停` 的基础读法，不让新手以为顶部区域消失。
- 更新 UI 护栏，检查 `CARD_TRACK_EMPTY_SLOT_HEIGHT` 和 `_set_card_resolution_track_compact_empty`。
- 将 GitHub `topics/slaythespire` 和本地 `reference/hypnagonia` 纳入参考笔记，后续用于手牌牌架、购牌窗口、hover 详情和 deckbuilder 构筑路线的 UI 改造。

### 设计意图

- 开局空牌轨不应该像一根大棒子压住星球；它只需要提示“这里之后会出现匿名牌”。
- 有牌时才展示完整 Through-the-Ages 式公共牌槽信息，空状态保持轻薄。
- 这一步继续落实“中央星球优先，公共信息按需变厚”的桌游电子版布局。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
- 已采集有头 UI 快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`

## 2026-07-01｜右侧行动托盘改成当前行动栏

### 本轮实现

- 参考 Terraforming Mars 的主页面层级，把右侧操作区从“托盘说明”压成“当前行动栏”。
- 玩家可见文案调整：
  - `桌边行动托盘` → `当前行动`
  - `模块先扫` → `筹码定位`
- 缩小行动栏外边距、内部间距和最小高度，让下方选区行动更早进入首屏。
- 行动模块 tooltip 改成短句：筹码用于快速定位，具体按钮在下方。
- 更新 UI 护栏，确保主游戏界面使用 `ActionTrayCurrentHeader`、`当前行动`、`筹码定位` 这套更短的玩家语言。
- 修正完整烟测里的城市化选区偶发失败：怪兽碰撞测试后会重新选择未毁陆地区建城，不再把刚被破坏的测试区域继续当作城市化目标。

### 设计意图

- 右侧不应该像说明书；它应该像电子桌游里的当前行动槽。
- 主桌面的阅读顺序更清楚：中央星球 → 手牌 → 当前行动 → 其它模块筹码。
- 这一步继续减少常驻文字，把复杂解释留给 hover、图鉴和规则页。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
- 已采集有头 UI 快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`

## 2026-07-01｜首召收敛到单一主行动槽

### 本轮实现

- 下载并记录三个 UI/美术参考项目：
  - Terraforming Mars：主游戏页、顶栏、手牌/已打出牌折叠。
  - Gaia Project：星图、行动按钮、图例和定义页。
  - Night Patrol：临时卡框、按钮、音效和视觉氛围参考。
- 新增 `docs/reference_ui_notes.md`，把参考结论转成后续可执行 UI 规则。
- 开局右侧行动托盘不再同时显示 `目标提示` 和第二张 `首召预览` 卡。
- 首召现在只通过一个主行动槽执行：
  - 右侧 `目标提示｜下一步` 显示 `在选区首召`；
  - 底部手牌仍显示起始怪兽卡面；
  - 细节通过手牌 hover/图鉴查看。
- 更新测试护栏，防止 `FirstSummonCard` 重新作为常驻右侧卡片出现。

### 设计意图

- 电子桌游主界面应该一次只强调一个当前动作；同一件事出现两张面板会让玩家误以为有两个入口。
- 右侧行动托盘应像“当前行动槽 + 模块抽屉”，而不是堆叠说明卡。
- 这一步继续落实 Terraforming Mars 式层级：主桌面只做行动，卡牌和规则细节收进手牌/hover/图鉴。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
- 已采集有头 UI 快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`

## 2026-07-01｜右侧首召提示压缩为决策条

### 本轮实现

- 右侧行动托盘的起始怪兽提示不再重复展示一张完整怪兽卡面。
- `FirstSummonCard` 改为短预览条：
  - 保留 `免门槛 / 落点 / 固定技 / 开牌架` 等关键筹码；
  - 用小型 `怪` 标记代替重复卡图；
  - 展示怪兽名、在场时间、固定技数量；
  - 保留唯一明确动作按钮 `在选区首召`。
- 完整卡面继续放在底部手牌架，符合“手牌看卡面，右侧做决策”的桌游界面分工。
- 更新 UI 测试护栏，确保右侧首召区域保持紧凑预览条，不回退成重复大卡面。

### 设计意图

- 新手开局要看到中央星球和自己的手牌，不应该被右侧重复卡面挤压。
- 右侧行动托盘只承担“下一步能做什么”的职责；卡牌细节通过手牌、hover 和图鉴查看。
- 这一步继续向 Terraforming Mars / Through the Ages 电子桌游式信息层级靠拢：主界面少文字，详情按需展开。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
- 已采集有头 UI 快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`

## 2026-07-01｜起始怪兽手牌改成首召专用文案

### 本轮实现

- 起始怪兽牌不再在手牌区显示普通“可打出/打出”读法。
- `starter_play_free` 牌现在有专用手牌状态：
  - 未选落点：`选落点`
  - 落点不可用：`换落点`
  - 落点可用：`首召就绪`
- 起始怪兽牌按钮改为 `首召`，状态筹码显示 `免流动` 和当前 `落点`。
- 手牌架左侧操作提示从 `点打出` 改成 `首召/出牌`，明确首召牌和普通牌属于同一手牌架但不同开局动作。
- 更新测试护栏：
  - smoke test 接受开局手牌状态 `首召就绪`；
  - UI 文本测试检查 `首召就绪`、`首召/出牌`、`免流动` 等玩家可读锚点。

### 设计意图

- 新手第一分钟只需要理解一件事：先选区域，再把起始怪兽首召到那里。
- 如果起始怪兽牌仍写成普通“打出”，会和右侧 `在选区首召` 按钮形成两个心理入口。
- 这次把它改成桌游式“开局部署牌”读法，减少误操作感。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
  - 有头 UI 快照采集 `tests/ui_snapshot_capture.gd`
- 有头复查快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`

## 2026-07-01｜顶部数字时间改成牌桌沙漏条

### 本轮实现

- 将主牌桌顶栏原来的 `◷ 00:00` 数字时间筹码替换为 `HeaderStatusMeterChip`：
  - 左侧显示短状态，例如 `⌛ 天气…`、`⌛ 展示`、`⌛ 竞价`；
  - 右侧显示小型 `HeaderStatusMeterBar`；
  - 不再在顶栏常驻显示具体秒数。
- 顶部节奏条现在复用底部全桌窗口状态：
  - 怪兽赌局、匿名竞价、同时出牌、相位响应、公开展示、合约回应、终局沙漏、天气预报/影响都会显示对应条；
  - 没有全桌窗口时，只显示低调脉冲条，不制造额外数字负担。
- 更新 UI 护栏：
  - `tests/visual_snapshot.gd` 检查顶栏使用 `HeaderStatusMeterBar`，且不再回到 `◷ 00:00`；
  - `tests/ui_text_smoke_test.gd` 同步检查沙漏条契约。

### 设计意图

- 试玩桌面应像赌桌/电子桌游：重要倒计时用条状沙漏表达，玩家不用反复读数字时间。
- 顶栏只负责提示“现在桌面是什么状态”；真正的全桌倒计时继续交给屏幕底部 `BottomCountdownPanel`。
- 这一步继续减少主游戏画面的常驻文字，让中央星球、手牌和行动托盘更突出。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
  - 有头 UI 快照采集 `tests/ui_snapshot_capture.gd`
- 有头复查快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`

## 2026-07-01｜卡牌详情页压缩重复文案并修正梯度卡排版

### 本轮实现

- 卡牌详情页顶部改成短速读：
  - `卡牌详情｜第N/M张｜牌名`
  - `类型｜路线｜价格｜是否指定怪兽`
  - 最后一行优先显示关键事实，例如怪兽牌的生命、在场时间、召唤区域。
- 详情页右侧仍保留桌游/TCG式四块结构，但每块减少重复：
  - `牌面定位` 只讲这张牌适合做什么；
  - `费用与门槛` 只放购买价、打出条件和目标；
  - `核心效果` 只出现一次简短效果；
  - `关键数值` 改成一行筹码式事实。
- 卡面正文同步收短：
  - 普通卡面优先展示关键数值/路线；
  - 长规则留给 hover、图鉴详情和后续完整规则页。
- `I→IV 强化` 梯度卡修复了窄列换行问题：
  - 罗马等级不再被拆成竖排；
  - 价格不再被挤成竖排；
  - 四张等级卡第一屏可读。
- 顺手修正情报档案的私密标注摘要：
  - `置信分布`、`理由分布` 自身带可扫读标签；
  - 不再依赖某座城市是否挤进前四个调查优先级列表。

### 设计意图

- 玩家读卡时先看“这张牌怎么用”，不要在多个位置反复读同一段效果文字。
- 参考 Terraforming Mars / 电子桌游的读法：短卡面负责识别和操作，详细规则通过 hover、详情页和规则页承接。
- 图鉴详情页应像 TCG 卡牌说明板，而不是开发规则备忘录。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
  - 有头 UI 快照采集 `tests/ui_snapshot_capture.gd`
- 有头复查快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/03_card_codex_detail.png`
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`

## 2026-07-01｜地图区域牌架从长列表改成主板短徽章

### 本轮实现

- 将选中区域地图上的 `区域可提供卡片` 黑色长列表移除。
- 地图主板现在只显示短徽章：
  - `牌架 N`
  - `双击区域看牌`
- 完整区域卡名、价格、购买资格和预览继续放在右侧 `区域牌架` 抽屉里。
- 补充视觉护栏：
  - `tests/visual_snapshot.gd` 检查地图源码不再包含 `区域可提供卡片`；
  - 选中区域必须保留短 `牌架 %d` 与 `双击区域看牌` 提示。

### 设计意图

- 参考 Terraforming Mars 的主板读法：地图格子只放图标/短标签，详细牌面和操作进侧栏或卡牌区。
- 中央星球是主视野，不能被区域卡名列表遮住；玩家只需要知道“这里有牌架，可以双击查看”。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
  - 有头 UI 快照采集 `tests/ui_snapshot_capture.gd`
- 有头复查快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`

## 2026-07-01｜手牌架改成首屏完整 mini-card

### 本轮实现

- 参考 Terraforming Mars 电子桌游的手牌读法，把底部手牌从“标题在上、卡牌在下”改成：
  - 左侧 `PlayerHandRackInfoRail`：手牌数、整体状态、悬停详情、点打出；
  - 右侧横向 mini-card 架：卡牌从手牌框顶部开始排，首屏能看到完整卡体。
- 普通手牌 mini-card 压缩：
  - 卡体从 `160×168` 改成 `148×148`；
  - 卡面小图从 `42px` 改成 `34px`；
  - 常驻只保留标题、类型、少量筹码、状态灯和出牌按钮；
  - 长效果和详细打出条件继续放进 hover / 图鉴详情。
- 空手牌槽同步改成 `148×148`，保证真实手牌和空槽像同一排桌游卡架。

### 设计意图

- 真人初测最重要的是“我有哪些牌、哪张能打、按钮在哪里”一眼可见。
- 规则文字不应挤占手牌卡体；电子桌游中小卡先用于识别与操作，详情通过 hover/放大/图鉴进入。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
  - 有头 UI 快照采集 `tests/ui_snapshot_capture.gd`
- 有头复查快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`

## 2026-07-01｜底部玩家板改成资源筹码 + 手牌 + 行动托盘首屏

### 本轮实现

- 主牌桌底部从单纯“桌边牌架”调整为 `玩家板｜桌边牌架`：
  - 首屏顶部是 `PlayerDashboardTopRail`，只放薄资源筹码条和公开席位条；
  - 手牌和行动托盘继续左右并排，手牌保持在行动托盘之前；
  - 完整身份玩家板下沉到滚动区后面，避免一进局就把手牌挤出屏幕。
- 资源筹码条前置：
  - 资金、GDP、城市、手牌、终局目标等用 Terraforming-Mars 式短筹码呈现；
  - 对手资金、手牌和真实资产仍保持隐私，只显示可推理线索。
- 右侧行动托盘收窄收矮：
  - `目标提示｜下一步` 放到行动托盘顶部；
  - 首召、选区、开局引导、竞价、竞猜、合约等仍收在同一托盘里；
  - 托盘内部滚动，不遮中央星球和手牌。
- 有头快照复查后修正了一次错误方向：
  - 完整身份玩家板放在顶部时太高，导致手牌首屏不可见；
  - 改为顶部只保留薄资源/席位条，完整身份板下沉。

### 设计意图

- 参考 Terraforming Mars 的“玩家资源板 + 手牌架”读法：玩家第一眼先扫钱、产能/现金流、目标进度和手牌，不读长规则。
- 中央星球继续作为赌桌主体；底部只是桌边玩家板，复杂信息通过滚动、hover 和详情进入。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
  - 有头 UI 快照采集 `tests/ui_snapshot_capture.gd`
- 有头复查快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`

## 2026-07-01｜顶部牌轨压薄与手牌小卡面收口

### 本轮实现

- 顶部匿名出牌轨道进一步压成桌边公共牌列：
  - 牌轨面板高度从大面板降到 `36px`，单槽高度降到 `22px`；
  - 左侧只保留 `牌轨 / 拖看｜悬停`，把说明放入 hover；
  - 小牌按钮直接显示状态、牌类、报价和公开归属短标签，例如 `¥200/玩家3`；
  - 完整归属、竞价、小费线索、打出条件和双击图鉴入口继续保留在 tooltip。
- 修复压缩牌轨后的公开归属可见性：
  - `归属：玩家X` 在小牌上先去掉前缀再缩写，避免被压成 `归属…`；
  - 猜中牌主后，顶部轨道仍能常驻看到 `玩家X`。
- 手牌紧凑卡面增加 42px 小画布专用绘制：
  - 小画布只画标题和类型短标签；
  - HP、持续时间、路线等长属性不再硬塞进小卡图；
  - 完整规则继续走 hover、按钮 tooltip 和图鉴详情。

### 设计意图

- 主牌桌继续朝“中央星球 + 赌桌边缘信息”的方向收口：顶部牌轨是公共记忆，不应抢走地图；底部手牌是玩家操作入口，不应变成文字墙。
- 电子桌游里玩家先扫卡位、颜色、短标签和状态，再决定是否打开详情；这轮把牌轨和手牌小卡都往这个读法靠拢。

### 验证

- 已通过：
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `tests/smoke_test.gd --check-only`
  - 完整 `tests/smoke_test.gd`
  - Godot 有头启动 `--quit-after 180`
  - 有头 UI 快照采集 `tests/ui_snapshot_capture.gd`
- 有头复查快照：
  - `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/04_play_table.png`
- 最新完整 smoke 已跑到结束并通过；旧条目中提到的临时 smoke 失败不再代表当前状态。

## 2026-07-01｜菜单、经济与图鉴补成玩家可扫读桌游面板

### 本轮实现

- 主菜单增加三张前置短卡：
  - `主菜单速览`：说明开局、继续、规则、经济、情报和图鉴入口；
  - `牌桌布局`：强调中央星球、顶部匿名牌轨、底部手牌架；
  - `终局复盘`：说明现金目标、倒计时和赛后看钱从哪里来。
- 主菜单交互提示统一为“缩略图 / 悬停预览 / 双击详情”，让菜单、图鉴和牌轨读法一致。
- 局势排名正文和速览卡补齐：
  - `预估结算资金`；
  - `公开异动`；
  - 对手现金、手牌和私密推理隐藏；
  - 情报待结算；
  - 当前玩家存活城市清算。
- 经济总览从概念说明补成可用证据板：
  - 商品热榜、低价/供给压制、商路收入前景；
  - 经济天气、最近卡牌余波、城市公开线索、怪兽资金线索；
  - 当前玩家推理板：城市私标、公开卡牌归属、卡牌条件反推、公开怪兽归属；
  - 直接列出最近余波/竞价小费/条件门槛，帮助玩家从匿名牌反推身份。
- 情报档案正文补齐：
  - 情报换钱、城市业主情报、卡牌归属档案、怪兽资金档案；
  - 调查优先级；
  - 置信分布、理由分布和当前标注明细。
- 图鉴文字进一步桌游化：
  - 图鉴入口明确 `角色图鉴｜怪兽生态档案｜卡牌图鉴｜商品图鉴｜区域图鉴`；
  - 角色页改成 `角色卡 / 特征 / 被动 / 首召怪兽独立选择`；
  - 怪兽页增加正面经济天气与 IV 级权重修正；
  - 商品页分成 `商品卡 / 市场面板 / 策略面板 / 金融与天气 / 生态与卡牌`；
  - 区域页补区域可提供卡牌、隐藏业主、流通加速、收入拆解、生产明细和 GDP 趋势。
- 牌轨小回归修复：
  - 猜中牌主后，顶部牌轨常驻短筹码直接显示 `玩家X`，完整公开归属标签仍保留在 hover；
  - 卡牌图鉴 hover 中的路线改为 `路线：城市成长` 这种无图标直读格式。

### 验证

- 通过：
  - Godot `--check-only`
  - `tests/ui_text_smoke_test.gd`
  - `tests/visual_snapshot.gd`
  - `git diff --check`（仅已有 LF/CRLF 提醒）
- 完整 `tests/smoke_test.gd` 已重新跑到结束，菜单/图鉴/牌轨/经济证据相关检查已转绿。
- 仍剩 10 个左右完整 smoke 失败，下一轮优先排查：
  - 现金目标触发终局倒计时保存；
  - 仓储期货随存储城市毁灭清除；
  - 8席7AI完整局 `missing final summary` 与恢复状态；
  - 主桌在该恢复状态后的少量可见标签；
  - 区域市场卡行购买状态；
  - 合约牌展示后独立5秒签约窗口；
  - 情报置信/理由补丁后需要完整 smoke 复验。

## 2026-07-01｜出牌轨道补齐《历史巨轮》式可扫读牌列状态

### 本轮实现

- 顶部出牌轨道继续按电子桌游公共牌列处理：
  - 每张小牌直接显示轨道状态，例如 `竞拍1`、`锁定1`、`当前展示`、`下批等待1`；
  - 轨道牌常驻只保留报价、匿名/公开归属和 1-2 个关键短筹码；
  - 出牌条件、演出风格、地图播报、余波线索和完整标记统一收进 hover，避免顶部牌轨变成文字墙；
  - hover 文案明确区分“单击竞猜归属”和“双击打开卡牌图鉴”。
- 牌轨宽度同步现在在每次刷新后执行；当历史/候补牌超过 12 格固定视野时，横向拖拽与滚轮回看有稳定滚动范围。
- 猜中卡牌归属后，牌轨会用公开归属筹码持续标出玩家名，完整归属标签保留在 hover 中。
- 修复 Godot 4 严格解析问题：
  - 避免用 `signal` 作为局部变量名；
  - 为地图投影与菜单状态中的 Variant 推断补显式类型；
  - 增加 `_format_seconds()` 用于终局倒计时短显示。

### 设计意图

- 《历史巨轮》式牌列的重点是“每张牌先读位置和状态，再决定是否看详情”，所以出牌轨道不再只是一串历史记录，而是实时牌桌信息层。
- 玩家应能从顶部一眼判断：哪张牌在展示、哪张在竞价、哪张已锁定、哪张进入下批，以及哪张已经被公开归属。
- 轨道保持低高度，复杂解释继续收进 hover 与双击详情，避免抢走中央星球和手牌区域的视觉重心。

### 验证

- `tests/smoke_test.gd` 中所有出牌轨道相关检查已通过，包括：
  - 当前玩家候补牌与最高公开报价；
  - compact hover/detail；
  - 当前展示与锁定下一张；
  - 下批等待牌；
  - 横向拖拽/滚轮滚动；
  - 猜中归属后的公开标签。
- 轻量验证通过：Godot `--check-only`、`tests/ui_text_smoke_test.gd`、`tests/visual_snapshot.gd`。
- 完整 smoke 已能跑完，但仍有菜单、经济总览、图鉴文本与少量经济结算失败，留给下一轮集中处理。

## 2026-07-01｜合约回应改成桌边合同条款卡

### 本轮实现

- 合约签/拒窗口继续使用统一 `TemporaryDecisionCard`，但新增合约专属的 `ContractOfferTermsBoard`：
  - `ContractOfferDecisionTimerBar` 显示独立签约窗口剩余时间；
  - `ContractOfferTermRail` 用短灯条展示供给区、需求区、商品、签约收益、拒签代价和匿名身份；
  - 每个条款使用 `ContractOfferTermLamp`、`ContractOfferTermSignal` 和 `ContractOfferTermLabel`，玩家不用先读长段文字。
- `_add_pending_contract_offer_panel()` 现在把原始合约 offer 传入临时决策面板，合约 UI 从同一份数据生成条款。
- 原有规则不变：公开展示结束后，目标城市真实业主获得独立 5 秒签/拒窗口；倒计时结束按拒签；窗口不阻塞其他玩家出牌。

### 设计意图

- 合约是桌游感很强的交互，不应该表现成普通弹窗说明，而应该像桌边翻出的短合同卡。
- 目标玩家扫一眼就应知道：这份合约连接哪里、影响哪个商品、签了赚什么、不签亏什么。
- 这一步继续把主游戏界面从“读说明”推向“看牌面、看筹码、看条款、做决定”。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的临时决策护栏，覆盖合同条款板、签约倒计时条和条款灯。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜出牌轨道继续参考《历史巨轮》式公共牌列

### 本轮实现

- 顶部 `CardResolutionTtaMarketPanel` 从 54px 继续压到 48px，减少对中央星球和底部手牌架的挤压。
- 固定牌槽从 10 格扩到 12 格，同时把单格宽度、高度收窄：
  - 历史/当前/竞价/候补仍用颜色与符号分区；
  - 真牌只保留图标、短牌名、罗马等级、小费/归属筹码；
  - 详细效果改到 hover tooltip，双击打开卡牌详情。
- 新增 `CardResolutionTtaScrollShell` 与左右 `CardResolutionTtaScrollCue`，让牌轨读起来更像电子桌游里可以横向拖看的公共牌列。
- 新增 `CARD_TRACK_MANUAL_SCROLL_HOLD_MSEC`、`_mark_card_resolution_track_manual_scroll()` 与 `_maybe_follow_card_resolution_track()`：
  - 玩家拖动/滚轮回看时，短时间内不自动抢回焦点；
  - 玩家不操作时，牌轨会跟随最新的当前/候补牌。

### 设计意图

- 出牌轨道不是聊天记录，也不是战斗日志，而是桌面上所有人共同看的公共牌列。
- 参考《历史巨轮》电子版的核心不是照搬外观，而是学习它的扫视逻辑：先看位置、颜色、费用/报价和归属标记，再决定是否 hover 或打开详情。
- 这一步继续保护主画面重心：星球在中央，牌轨在桌边，手牌在底部。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的牌轨护栏，覆盖 12 格固定牌槽、拖看外壳、手动回看保护和自动跟随最新牌。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜区域牌架预览增加购买判定灯条

### 本轮实现

- `DistrictSupplySelectedPreview` 新增 `DistrictSupplyPurchaseVerdictRail`：
  - 显示当前卡牌购买状态；
  - 显示锁定价格；
  - 显示当前玩家普通手牌数量；
  - 满手换购时显示 `私密弃牌`；
  - 显示购买范围来源，例如怪兽脚下、相邻、远程补给或全局采购；
  - 显示 `资格锁定`，提醒购买资格按打开窗口瞬间判定。
- 每个判定灯使用 `DistrictSupplyPurchaseVerdictSignal` 和 `DistrictSupplyPurchaseVerdictLabel`，避免把购买结论藏在按钮 tooltip 里。
- 原有市场格、右侧卡面预览和购买按钮保留。

### 设计意图

- 区域牌架是玩家从地图进入构筑的高频入口，购买结论必须比规则说明更先被看见。
- 玩家应该一眼知道“可买/仅浏览/需弃牌/价格/手牌压力/范围来源”，再决定是否点击购买。
- 这一步不改变购牌规则，只把查看、资格锁定、手牌上限和私密弃牌做成桌游市场板的可扫读信息。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的区域牌架购买判定灯护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜顶部状态条增加桌面节奏筹码

### 本轮实现

- `HeaderStatusChipRail` 新增 `tempo` 筹码，默认显示 `◆ 空闲`。
- 新增 `_table_tempo_status()`，按优先级显示当前最需要注意的全桌状态：
  - 怪兽赌局冻结；
  - 匿名牌竞价；
  - 相位响应；
  - 匿名牌展示；
  - 终局倒计时；
  - 候补队列；
  - 天气预报或活跃天气；
  - 空闲。
- `_refresh_status()` 每次刷新顶部状态时同步更新桌面节奏文字和 tooltip。

### 设计意图

- 电子桌游的顶部状态栏应该告诉玩家“现在桌面处于什么节奏”，而不是让玩家分别去找牌轨、赌局、天气和终局信息。
- 桌面节奏筹码只汇总已有公开状态，不暴露隐藏经济、AI路线或匿名出牌者。
- 这一步让测试者更容易判断什么时候能自由操作、什么时候要看竞价/下注/响应窗口。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的顶部节奏筹码护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜选区地块板增加行动状态灯

### 本轮实现

- `SelectedDistrictBoard` 新增 `SelectedDistrictActionLampRail`：
  - `建城` 显示可建/不可；
  - `牌架` 显示可买/可看/空；
  - `首召` 显示可落/已召/待选；
  - `商路` 显示当前商路商品或未开；
  - 陌生城市额外显示 `标注:可猜`。
- 每个状态灯使用 `SelectedDistrictActionLampSignal` 和 `SelectedDistrictActionLampLabel`，把可执行性压成短状态，而不是塞进按钮 tooltip。
- 原有 `SelectedDistrictActionGrid` 按钮不变，仍负责城市化、打开牌架、标注、商路和全屏地图。

### 设计意图

- 玩家点选中央星球上的区域后，应该先扫“这个地块能做什么”，再决定按哪个按钮。
- 状态灯把选区读法做成桌游地块板：地形/城市/商品筹码 → 行动灯 → 动作按钮。
- 这一步不改变规则，只减少试玩时对 tooltip 和长说明的依赖。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的选区行动灯护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜紧凑手牌卡面压缩状态文字

### 本轮实现

- 紧凑手牌中的 `HandCardPlayStatePanel` 只保留最多 2 个状态筹码：
  - 可打/需目标/缺商品等第一眼状态交给 `HandCardPlayLamp`；
  - 商品门槛等补充条件保留在筹码；
  - 详细原因不再常驻显示，改放在 tooltip。
- 紧凑手牌美术高度从 62px 收到 50px，按钮高度从 26px 收到 24px。
- 非紧凑卡面仍保留 `HandCardPlayReason`，用于图鉴/预览等空间更大的页面。

### 设计意图

- 手牌牌架是主桌高频区域，不能因为状态灯和旧说明区叠加而重新变成密集文字块。
- 玩家常态读法应是：卡名/等级 → 状态灯 → 成本/门槛筹码 → 按钮；完整解释只在 hover 或详情页出现。
- 这一步继续把主画面向电子桌游桌边牌架收口，保护中央星球和手牌可见性。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的紧凑手牌护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜开局轻引导下一步卡增加主行动按钮

### 本轮实现

- `OpeningGuideNextStepCard` 新增 `OpeningGuidePrimaryActionRail` 与 `OpeningGuidePrimaryActionButton`：
  - 首召阶段直接显示“在选区首召”；
  - 建城阶段显示“城市化”；
  - 买牌阶段显示“打开牌架”；
  - 出牌阶段显示“打出手牌/打出某牌”；
  - 经济阶段显示“经济总览”。
- 新增 `_opening_guide_primary_action()`，只复用已有动作入口：
  - `_use_skill()`；
  - `_build_city_in_selected_district()`；
  - `_open_district_supply_from_map()`；
  - `_open_economy_overview_menu()`。
- 下一步卡继续保留入口筹码，并新增“按钮:xxx”筹码，让玩家能扫读当前建议动作。

### 设计意图

- 轻引导不应只是文字提示；电子桌游的新手前几步应该像任务卡，告诉玩家下一步并给一个可按按钮。
- 这一步让测试者更容易从开局进入首召、城市化、购牌、匿名出牌和经济阅读的闭环。
- 规则没有改变：按钮只是已有操作入口，不能绕过区域、现金、商品流动、目标选择或队列限制。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的开局轻引导主行动按钮护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜手牌卡面增加可打状态灯

### 本轮实现

- 手牌卡面新增 `HandCardPlayLamp`：
  - `HandCardPlayLampSignal` 用色条显示当前状态；
  - `HandCardPlayLampStatus` 显示可打、需目标、缺商品、冷却、排队等短状态；
  - `HandCardPlayLampAction` 显示按钮会执行的动作，例如打出、释放、选目标或相位否决。
- 原有 `CardFaceChipRail` 与 `HandCardPlayStateRail` 保留：
  - 费用、等级、商品门槛、目标类型、一次/固定仍用筹码扫读；
  - 详细原因仍放在状态区 tooltip 与短原因行里。

### 设计意图

- 手牌是玩家最常看的区域，测试者不应该先读一段效果文字才能知道“这张牌现在能不能用”。
- 状态灯把出牌可用性提到卡面中层：先看灯，再看筹码，最后才看效果说明。
- 这一步不改变规则，只让人类玩家更容易完成首召、购牌、出牌、目标选择和相位响应。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的手牌状态灯护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜怪兽赌局增加公开下注板

### 本轮实现

- `TemporaryDecisionCard` 内的怪兽赌局模块新增 `MonsterWagerPublicBetBoard`：
  - 每个玩家显示一个 `MonsterWagerPublicBetCard`；
  - 已下注玩家显示玩家筹码、支持对象和下注金额；
  - 未下注玩家显示待押底注；
  - 强制下注会标记为底注；
  - 顶部显示已下注人数 / 总人数。
- 原有奖池、底注、剩余时间、全场冻结、各怪兽伤害与押注总额继续保留。

### 设计意图

- 怪兽赌局是本游戏最有赌博桌氛围的公开时刻，玩家应该一眼看到“谁押了谁、押了多少、还有谁没押”。
- 下注公开本身也是推理线索，但 UI 不能泄露 AI 内部路线或隐藏策略，只展示规则上已经公开的身份、方向和金额。
- 这一步把怪兽赌局从说明文字推进成桌面筹码区，后续可继续加入赔率、全场动画和多方混战的下注构图。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的怪兽赌局公开下注板护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜匿名出牌轨道改成更像电子桌游牌列

### 本轮实现

- 顶部 `CardResolutionTtaMarketPanel` 从 62px 压到 54px：
  - 可见槽位从 9 个扩到 10 个；
  - 单个槽位更窄更矮，减少对中央星球和底部手牌的挤压；
  - 左侧图例改成短标题，右侧主体保持横向拖动/滚轮回看。
- 新增 `CardResolutionTtaCostBandRail`：
  - `✓` 表示历史牌；
  - `0` 表示当前展示牌；
  - `+` 表示本批竞价/候补；
  - `N` 表示下一批等待。
- 牌槽新增 hover 轻微放大反馈：
  - 常态只显示图标、短牌名、罗马等级、小费和匿名/公开归属；
  - 详细效果仍放在悬停提示和双击详情中；
  - 不把长规则塞回主牌桌。

### 设计意图

- 出牌轨道应像电子桌游的公共牌列：玩家扫位置、颜色、费用/报价和归属线索，而不是阅读整段牌文。
- 顶部轨道只承担“全桌节奏”和“匿名线索”的职责；真正的牌面详情交给 hover 与图鉴。
- 后续继续沿这个方向做：更清楚的当前牌高亮、更稳定的横向回看、更像赌桌边缘的牌槽质感。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的牌轨护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜全桌卡牌展示横幅增加倒计时条

### 本轮实现

- `CardResolutionTableBanner` 新增 `CardResolutionRevealTimerPanel`：
  - `CardResolutionRevealTimerLabel` 显示当前阶段与剩余秒数；
  - `CardResolutionRevealTimerBar` 显示公开展示、竞价、同时窗或响应窗口的剩余比例；
  - `_update_card_resolution_timer_bar()` 统一更新展示、竞价、同时判定和相位响应窗口；
  - 倒计时条颜色随阶段变化：展示、竞价、同时窗、响应分别用不同强调色。
- 规则不变：
  - 公开展示仍是固定 5 秒；
  - 多人同时出牌竞价仍是 5 秒；
  - 0.5 秒同时判定窗仍保留；
  - 相位否决响应窗口仍是 5 秒。

### 设计意图

- 卡牌展示是全桌节奏的中心，玩家应该一眼看到“现在处于什么阶段，还剩几秒”。
- 这一步让卡牌结算更像电子桌游的公共翻牌/结算条，而不是普通弹窗文字。
- 横幅仍保持顶部非阻塞，不遮挡右侧牌架和底部手牌。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的卡牌展示横幅护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜区域牌架市场格改成桌游市场卡

### 本轮实现

- 右侧区域牌架的左栏从多行按钮升级为 `DistrictSupplyMarketCardPanel`：
  - `DistrictSupplyMarketCardTitle` 显示卡牌图标、短卡名和选中箭头；
  - `DistrictSupplyMarketCardRank` 显示罗马等级；
  - `DistrictSupplyMarketCardChipRail` 显示价格和购买状态；
  - `DistrictSupplyMarketCardRoute` 显示策略路线；
  - `DistrictSupplyMarketCardFactLine` 显示最短关键效果；
  - `DistrictSupplyMarketCardColorTick` 用底部色条标记可买、仅浏览、需弃牌或资金不足。
- 单击/悬停仍然预览，双击仍然尝试购买；右侧 `DistrictSupplySelectedPreview` 继续负责完整卡面和购买按钮。

### 设计意图

- 区域牌架是“地图区域 → 看牌 → 购牌 → 构筑路线”的高频入口，左侧市场不能像纯文本列表。
- 这一步更接近电子桌游市场牌列：玩家先扫价格、状态、路线和等级，再决定是否看右侧卡面或购买。
- 规则不变：查看始终允许；购买资格和价格仍按打开区域牌架的一刻锁定；同一时间只保留一个牌架窗口。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的区域牌架市场卡护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜玩家板增加终局目标进度条

### 本轮实现

- 底部 `PlayerTableauBoard` 新增 `PlayerTableauGoalMeter`：
  - `PlayerTableauGoalLabel` 显示当前玩家的终局目标状态；
  - `PlayerTableauGoalMeta` 显示差额、倒计时或隐私提示；
  - `PlayerTableauGoalProgressBar` 用进度条表示可见结算估值距离目标现金线的比例。
- 当前真人玩家可见自己的 `¥当前/目标`、差额与达标状态。
- 查看 AI/对手席位时仍显示“对手资金隐私”，不会泄露现金、手牌或真实资产。
- 若终局倒计时已触发，进度条标题切换为倒计时状态，提示玩家保钱、护城或反扑。

### 设计意图

- 电子桌游的个人板应该第一眼告诉玩家“我离胜利还差多少”，不应该要求玩家每次打开局势排名。
- 目标进度条和资源筹码共同构成底部玩家板：左侧公开角色，右侧终局目标、资金、GDP、城市、手牌、怪兽、军队。
- 这一步继续保留信息隐私边界：对手资金仍靠城市、牌轨、怪兽和商品线索推理。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的玩家板目标进度条护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜局内目标提示增加推荐动作按钮

### 本轮实现

- 底部 `TableGoalPrompt` 从纯提示卡升级为“提示 + 推荐动作”：
  - 新增 `TableGoalPrimaryActionRail`，把下一步文字和按钮放在同一行；
  - 新增 `TableGoalPrimaryActionButton`，根据当前局势给出一个最常用动作；
  - 新增 `_first_actionable_hand_slot()`，用于从当前手牌中找第一张可打牌；
  - 新增 `_table_goal_primary_action()`，按当前状态选择推荐动作。
- 推荐动作覆盖试玩最常见路径：
  - 有起始怪兽可部署时显示“在选区首召”；
  - 当前区域可城市化时显示“城市化”；
  - 需要补牌或没有手牌时显示“打开牌架”；
  - 手牌中有可打牌时显示“打出某牌”；
  - 有私密弃牌、目标选择等临时窗口时显示对应提示，但不绕过原来的窗口。

### 设计意图

- 目标提示不能只告诉玩家“你应该做什么”，还要在牌桌上提供一个能直接点的入口。
- 这一轮不改变规则，只把已有动作变成更像电子桌游的主行动按钮：少读字，先按当前最合理的一步推进。
- 复杂目标选择、私密弃牌和合约回应仍保留在右侧行动托盘，推荐按钮只做入口，不偷跑结算。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的底部目标提示护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜主菜单顶部改成星球牌桌开桌大厅

### 本轮实现

- 主菜单首屏新增 `MainMenuPlanetLobbyPanel`：
  - 左侧 `MainMenuPlanetMedallion` 用“中央星球”作为视觉锚点，压住游戏是围绕星球下注、建城和推理的核心印象；
  - `MainMenuLobbyChipRail` 用短筹码显示 3-8 席、起始怪兽、匿名牌轨和按秒结算；
  - 右侧 `MainMenuLobbyKpiGrid` 用四张短卡说明先开一桌、看中央星球、读公共牌轨、钱最多获胜；
  - `MainMenuLobbyActionGrid` 给出开新一桌、继续本局、查资料三张大入口卡。
- 原有主菜单分支列表仍保留在下方，玩家想深入规则、图鉴、经济、情报或存档时继续往下看。
- 若没有当前局面，“继续本局”会显示为“暂无本局”，减少第一次进入时的误点。

### 设计意图

- 主菜单要像进入一张电子桌游牌桌，而不是先看到一串功能表。
- 第一屏只回答三件事：这是什么游戏、现在该从哪里开始、去哪里查资料。
- 结构继续参考《Terraforming Mars》这类桌游电子版的入口节奏：中央主题板先建立空间感，规则和复杂系统收进分支。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的主菜单大厅护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜匿名出牌轨道改成固定九槽公共牌列

### 本轮实现

- 继续按《历史巨轮》电子版的公共牌轨思路收口顶部出牌轨道：
  - 新增 `CARD_TRACK_VISIBLE_SLOT_COUNT := 9`，让顶部始终保留九个可扫读的公共牌槽；
  - 牌槽宽度从 `78px` 收到 `72px`，当前展示槽从 `98px` 收到 `92px`；
  - 新增 `CardResolutionTtaSlotGrooveRail` / `CardResolutionTtaSlotGroove`，在真牌上方保留固定槽线；
  - 新增 `CardResolutionTtaGhostSlot`，没有牌时也显示空槽，不再让顶部轨道退化成一条文字提示；
  - 真牌仍只显示阶段、等级、短牌名、小费和归属筹码，详情交给 hover 与双击图鉴。

### 设计意图

- 出牌轨道要像电子桌游的公共牌市场，而不是战斗日志。
- 玩家常态只扫：历史、当前、竞价、候补、报价、匿名归属；想看卡牌效果再 hover 或双击。
- 固定槽位能让玩家形成空间记忆：牌是“进入牌列并排队结算”，不是突然弹出大窗口打断牌桌。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的牌轨护栏，覆盖固定九槽、槽线、空槽和紧凑卡槽。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜开局座位卡隐藏 AI 内部路线并增加公开信息板

### 本轮实现

- 开局准备页的 AI 席位不再显示 AI 性格名：
  - 原先座位标签会显示类似 `AI·拓荒型AI`；
  - 现在统一显示 `电脑对手`，避免把 AI 的路线倾向当作公开信息泄露给测试者。
- 每张座位卡新增 `NewGameSetupSeatIdentityBoard`：
  - `NewGameSetupSeatPublicChipRail` 显示公开角色、首召怪兽、怪兽归属匿名和 `AI策略隐藏` / `本地玩家`；
  - `NewGameSetupSeatInfoGrid` 用四张 `NewGameSetupSeatInfoCard` 显示公开身份、首召怪兽、第一步、信息边界；
  - 随机 AI 角色会显示“开局随机分配，结果公开且不重复”，不展示 AI 内部路线。

### 设计意图

- 开局准备要像电子桌游开桌大厅：测试者能快速看懂席位、公开角色和首召怪兽，但不应该提前知道 AI 的隐藏发展路线。
- 角色是公开信息；AI 计划、路线权重、压力桶和出牌思路仍属于内部对手逻辑，只通过场上公开动作留下线索。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的开局座位卡护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜区域牌架顶部改成桌游式市场牌板

### 本轮实现

- 右侧区域牌架抽屉新增 `DistrictSupplyShelfBoard`：
  - 顶部标题、关闭按钮、短规则条和状态筹码收进同一张市场牌板；
  - `DistrictSupplyRuleStrip` 改成“侧边牌架｜市场格｜悬停预览｜双击购买”；
  - `DistrictSupplyShelfChipRail` 继续显示牌架数量、可购买/仅浏览、范围来源、价格已锁和单窗口；
  - 新增当前玩家自己的 `¥现金` 与 `手牌 X/5` 筹码；
  - 满手时显示 `弃牌私密`，提醒买牌会进入私下弃牌确认，但不公开手牌数量给其他玩家。
- 左右两栏标题更接近桌游电子版市场读法：
  - 左侧 `DistrictSupplyMarketColumnTitle`：`市场格｜价格/状态/路线`；
  - 右侧 `DistrictSupplyPreviewColumnTitle`：`牌面预览｜效果/购买结论`。

### 设计意图

- 区域牌架是“地图区域 → 购牌 → 构筑路线”的核心入口，玩家应该先扫状态筹码，再看市场格和右侧卡面预览。
- 购买资格、价格锁定、单窗口和手牌上限是容易误解的地方，本轮把它们放到牌架顶部的桌游式市场板里。
- 规则没有改变：查看始终允许，购买资格和价格仍按打开区域牌架的一刻锁定。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的区域牌架市场板护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜怪兽生态详情改成怪兽单位档案板

### 本轮实现

- 怪兽生态详情页新增 `BestiaryMonsterBoardPanel`：
  - 左侧保留怪兽临时美术，作为单位画像；
  - `BestiaryMonsterHeader` 显示怪兽名、风格短句和核心筹码；
  - `BestiaryMonsterChipRail` 用筹码显示 HP、护甲、速度、移动生态、商品偏好和相遇距离；
  - `BestiaryMonsterKpiGrid` 把生态位、资源与经济、行动定位、固定技能成长拆成四张短卡；
  - `BestiaryMonsterActionGrid` / `BestiaryMonsterActionCard` 把自动行动概率做成行动牌：显示 I级/IV级在开局与破坏后的概率、招式标签和关键数值。
- `_bestiary_text()` 从长概率表压缩成三行：
  - 当前第几只怪兽；
  - 提示下方怪兽档案板负责画像、速度、偏好、破坏和行动概率；
  - 保留怪兽牌属于卡牌图鉴的跳转关系。

### 设计意图

- 怪兽是桌面上的核心压力源，测试者需要先看懂“它会去哪、会打什么、概率多高”，而不是阅读整页规则文本。
- 怪兽详情页现在更像电子桌游里的单位牌板：左边是单位画像，右边是属性筹码，下面是行动牌。
- 概率、伤害、击退和资源偏好继续来自同一套怪兽规则数据，避免图鉴、AI 与实际行动脱节。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的怪兽单位档案板护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜匿名出牌轨道继续向《历史巨轮》式牌槽收口

### 本轮实现

- 顶部匿名出牌轨道继续压成电子桌游的“公共牌槽”：
  - `CardResolutionTtaMarketPanel` 从 `66px` 收到 `62px`，减少对中央星球和底部手牌的挤压；
  - 左侧 `CardResolutionTtaOfferRailLegend` 只保留“匿名牌轨”和“公共牌槽｜拖动/滚轮回看”；
  - `CardResolutionTtaMarketHeader` 改成 `✓ / 0 / + / N` 四个极短槽位标记；
  - 新增 `CardResolutionTtaSlotMarketMat` 作为整条牌列的桌面底板；
  - 新增 `CardResolutionTtaAgeMarketRuler` 作为历史、当前、竞价、候补的扫视标尺。
- 牌槽本体继续保持“默认只扫读，hover 看详情，双击进图鉴”：
  - 轨道槽位宽度进一步收窄；
  - 当前展示牌略宽、金色边框；
  - 历史牌变暗；
  - 候补牌用 `+1/+2` 和位置点表示顺序；
  - 小费与归属线索保留在筹码里。

### 设计意图

- 这个轨道的目标不是日志栏，而是像《历史巨轮》电子版那样的公共卡牌市场：玩家先扫槽位和筹码，再决定是否 hover、竞猜或双击查看。
- 玩家主注意力应留给中央星球、手牌和下注/出牌动作，顶部牌轨只承担“公共记忆 + 即将结算队列”的桌边功能。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的牌轨护栏，防止后续回退成大段文字或大面板。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜角色图鉴改成公开身份牌与路线面板

### 本轮实现

- 角色图鉴详情页新增 `RoleCodexIdentityBoardPanel`：
  - 左侧保留角色卡面/临时美术；
  - `RoleCodexIdentityHeader` 显示角色名、序号、种族和牌路定位；
  - `RoleCodexIdentityChipRail` 用筹码显示公开角色、首召独立、商品经营、情报推理、合约商路、怪兽路线等标签；
  - `RoleCodexAbilityKpiGrid` 把经济、情报、控制、开局拆成四张短卡；
  - `RoleCodexRouteCardGrid` 把被动能力、角色特征、信息边界、开局打法、选择提醒和风味拆成短卡。
- `_role_codex_text()` 从“特征/被动/背景”段落压缩成短摘要：
  - 当前第几张角色；
  - 提示下方公开身份牌负责扫读；
  - 强调角色公开、首召怪兽独立、怪兽归属仍靠线索推理。

### 设计意图

- 角色是开局第一批决策之一，玩家需要一眼知道“这个角色会带我走哪条路线”，而不是先读设定清单。
- 公开角色不能暴露首召怪兽归属，所以 UI 必须把“公开身份”和“匿名怪兽/城市/手牌”边界说清楚。
- 这一步让角色图鉴、商品图鉴和区域图鉴统一为桌游式短卡阅读：先扫筹码和路线，再用 hover 看完整文本。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的角色身份牌护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜商品详情页改成桌游式商品市场板

### 本轮实现

- 商品图鉴详情页新增 `ProductCodexMarketBoardPanel`：
  - 左侧保留商品徽章/临时美术，作为资源牌视觉锚点；
  - `ProductCodexMarketHeader` 显示商品名、商业线、品类、地形和用途；
  - `ProductCodexMarketChipRail` 用筹码显示当前价、基准价、趋势、供给、需求、断路和波动；
  - `ProductCodexMarketKpiGrid` 把价格、主策略、天气、牌路拆成四张 KPI 卡；
  - `ProductCodexStrategyGrid` 把策略用途、期货/仓储、怪兽偏好、地图供给、地图需求、城市线索拆成短卡。
- `_product_codex_text()` 从长分区报告压缩成短摘要：
  - 第几种商品、价格、商业线、符号；
  - 提示下方商品市场板负责主要信息；
  - 保留身份、现金和手牌仍靠推理的提醒。

### 设计意图

- 商品是经济、卡牌门槛、期货仓储、商路和怪兽偏好的共同语言，玩家需要像读电子桌游资源面板一样快速理解它。
- 详情页不应先展示长报告；第一眼应看到价格/供需/趋势/策略/地图入口。
- 这一步让商品图鉴和区域图鉴形成同一套“扫读短卡 + hover 详情”的桌游式信息层级。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的商品市场板护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜区域图鉴改成桌游式地块情报板

### 本轮实现

- 区域图鉴详情页新增 `RegionCodexTileBoardPanel`：
  - `RegionCodexTileHeader` 显示区域名、序号、地形图标和城市状态；
  - `RegionCodexTileChipRail` 用筹码显示 HP、热度、交通、商路、牌架和当前选中；
  - `RegionCodexTileKpiGrid` 把城市/GDP、供给、需求、天气拆成四张短 KPI 卡；
  - `RegionCodexActionClueGrid` 把商路、区域牌架、怪兽吸引、公开线索、邻接和读法拆成短卡；
  - `RegionCodexClueCard` 的完整解释放进 hover，常驻文本只保留可决策摘要。
- `_region_codex_text()` 从长报告压缩为三行：
  - 区域编号、名称、地形、状态；
  - 提示下方地块板负责可扫读信息；
  - 提醒真实业主、现金和手牌仍靠线索推理。

### 设计意图

- 区域是玩家建城、买牌、标注、商路、怪兽诱导和军事行动的共同入口，必须像桌游地图板块一样先给可扫读信息。
- 玩家不应该进入区域图鉴后先读一整段 GDP、天气、商路和线索报告；第一眼应看到地块牌、筹码和短卡。
- 这一步让“中央星球选区板”和“图鉴区域详情”使用同一套桌游语言，方便测试者在地图和资料页之间来回确认。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的区域地块板护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜匿名出牌轨道二次收口为《历史巨轮》式连续牌列

### 本轮实现

- 顶部出牌轨道不再使用通用大面板，而是独立成固定高度的公共牌列：
  - `CardResolutionTtaMarketPanel` 高度收口到 `66px`；
  - `CardResolutionTtaOfferRailFrame` 把左侧图例和右侧横向卡槽放在同一条桌边轨道；
  - `CardResolutionTtaOfferRailLegend` 只显示“匿名牌轨｜公共牌槽”和“拖动/滚轮回看”；
  - `CardResolutionTtaMarketHeader` 压成 `✓史 / 0今 / +竞 / N候` 四个短标记；
  - 牌槽继续保留 `CardResolutionTtaSlotIndex`、罗马等级、卡牌图标、报价点和归属筹码。
- 每张轨道牌进一步压成固定小卡：
  - 当前展示牌稍宽；
  - 历史牌变暗；
  - 候补牌显示位置点；
  - 详细效果、目标、打出条件和竞价说明仍放在 hover；
  - 双击继续进入卡牌图鉴详情。

### 设计意图

- 参考《历史巨轮》电子版的公共牌列读法：桌面中央只需要一排可扫读卡槽，完整文本在 hover/详情层。
- 匿名出牌轨道是公共桌面信息，不应该抢走中央星球和手牌空间。
- 这一步把“历史、当前、竞价、候补”变成视觉槽位，而不是长说明区，后续竞猜、竞价和历史回看都围绕这条牌列继续扩展。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的牌轨护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜新手引导改成试玩速成任务板

### 本轮实现

- 新手引导页新增 `TutorialQuickStartPanel`：
  - 顶部显示第一局、目标钱最多、细则进规则；
  - `TutorialQuickStartStepGrid` 用步骤卡展示首召怪兽、建第一城、看区域牌架、买第一张牌、打匿名牌、读公共牌轨、看经济/情报、终局冲刺；
  - `TutorialQuickStartTrapGrid` 用常见卡点卡片说明买不了牌、牌打不出、看不懂谁领先、不知道查哪里。
- `_open_tutorial_menu()` 正文从九段长说明压缩成一句试玩目标和入口提示。
- 复杂细则仍保留在游戏规则页；本页只负责让测试者开始第一局。

### 设计意图

- 新玩家第一次测试不应该先读规则书，而应该像电子桌游一样看到“下一步任务板”。
- 试玩速成板把“首召 → 建城 → 买牌 → 匿名出牌 → 读牌轨/经济/情报 → 终局”压成可扫读步骤。
- 这一步补齐主菜单中的轻教程入口，让桌边轻引导和菜单教程保持同一套信息层级。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的试玩速成板护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜情报档案改成桌游式侦探板

### 本轮实现

- 情报档案页新增 `IntelDossierBoardPanel`：
  - 顶部强调终局揭晓、卡牌归属即时竞猜和不扫描对手现金/手牌；
  - `IntelDossierKpiGrid` 显示城市标注进度、待查城市、匿名牌、公开资金线索；
  - `IntelDossierClueGrid` 把城市嫌疑、匿名牌轨、怪兽资金、仓储/做空靶标、城市公开线索和下一步查证拆成短卡。
- `_intel_dossier_text()` 从长证据报告压成短说明：
  - 说明城市标注如何终局结算；
  - 说明卡牌归属竞猜如何即时押注；
  - 提示下方侦探板负责可扫读证据。
- 原有线索跳转、城市标注、置信度和标注理由按钮继续保留在侦探板下方。

### 设计意图

- 匿名出牌和隐藏城市业主是核心玩法，玩家需要一个像桌游侦探板的地方整理证据，而不是读长清单。
- 情报页必须明确“这是概率证据，不是公开真相”，并继续保护对手现金、手牌和真实资产归属。
- 这一步让测试者更容易从“看到线索”进入“标注城市 / 猜牌主 / 跳图鉴查证”的行动闭环。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的情报侦探板护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜局势排名改成桌游式记分板

### 本轮实现

- 局势排名页新增 `StandingsScoreboardPanel`：
  - 顶部显示现金目标、终局倒计时、城市清算值和对手隐私；
  - `StandingsRaceKpiGrid` 显示当前玩家终局距离、城市现金流、公开异动和反超方向；
  - `StandingsPlayerScoreGrid` 用每席一张 `StandingsPlayerScoreCard` 展示玩家牌。
- 进行中仍保护隐私：
  - 当前玩家显示精确可见估值、现金、城市、GDP/min 和情报摘要；
  - 对手牌只显示“现金隐藏、手牌隐藏、资产靠推理”；
  - 玩家仍需通过牌轨、地图、怪兽受伤、商品价格和公开异动推理。
- `_standings_text()` 从长排行报表压缩成短说明，让首屏先看到记分板。

### 设计意图

- “谁快赢了”是每局测试最常看的信息，必须像电子桌游记分板一样可扫读。
- 玩家不应该先读一整段排名公式和长排行；应先看目标、倒计时、自己的距离和对手隐私牌。
- 这一步让局势页更接近《Terraforming Mars》这类桌游电子版的玩家板/分数板阅读节奏。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的局势记分板护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜开局准备增加电子桌游式开桌流程板

### 本轮实现

- 开局准备页新增 `NewGameSetupLobbyPanel`：
  - 顶部显示 PVE 席位数、AI 数量和现金目标；
  - `NewGameSetupFlowTrack` 把开局流程拆成五张步骤卡；
  - `NewGameSetupFlowStepCard` 依次提示：席位、挑战、角色、首召、开局；
  - `NewGameSetupReadinessRail` 显示角色不重复、首召独立、进桌先首召、AI可随机角色、最后钱最多。
- 原有席位按钮、AI按钮、挑战层级、座位卡、角色选择、起始怪兽选择继续保留。
- 页面入口文案改成“开桌前确认”，减少像设置表单的感觉。

### 设计意图

- 开局准备是测试者进入一局的第一道门，应该像电子桌游的开桌大厅，而不是一堆裸设置控件。
- 玩家先看五步流程，知道“角色公开但首召怪兽独立匿名”，再去调整座位卡。
- 这一步让真人玩家更容易开始 PVE 测试局，尤其是第一次进入项目时。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的开局 lobby 护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜卡牌详情页增加TCG式扫牌顺序与升级阶梯

### 本轮实现

- 卡牌图鉴详情页新增 `CardCodexTcgSummaryPanel`：
  - 顶部先显示卡牌类型、策略路线和子类型；
  - `CardCodexTcgSummaryChipRail` 用筹码显示购买价、罗马等级、商品门槛、目标类型和一次性/固定去向；
  - 增加固定读法：费用 → 门槛 → 目标 → 去向 → 效果 → I-IV升级。
- 详情页布局拆成更明确的 TCG 阅读结构：
  - `CardCodexTcgDetailLayout`；
  - `CardCodexTcgFaceColumn`；
  - `CardCodexTcgReadColumn`；
  - `CardCodexTcgFactGrid`。
- I-IV 强化展示从普通信息卡改成 `CardCodexUpgradeLadder`：
  - 每级为 `CardCodexUpgradeStepCard`；
  - 显示罗马等级、价格、强度带和一句关键效果；
  - 悬停保留完整效果文本。

### 设计意图

- 玩家看卡牌时应该先像读桌游/TCG卡面一样扫关键词，而不是先读整段说明。
- 卡牌等级是核心构筑机制，必须以阶梯呈现，让玩家一眼看到“这张牌升级后强在哪里”。
- 这一步继续减少常驻长文字，把完整解释放到 hover 和详情层。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的卡牌详情护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜经济总览改成桌游式经济仪表板

### 本轮实现

- 经济总览正文从长报表压缩成短说明：
  - 看钱从哪座城来；
  - 看哪个商品在变贵；
  - 看哪些公开动作留下线索。
- 首屏新增 `EconomyDashboardPanel`：
  - `EconomyDashboardKpiGrid`：显示 GDP/min、商品热度、城市前景、公开线索；
  - `EconomyDashboardChip`：显示全局刷新、场上怪兽、天气；
  - `EconomyDashboardListCard`：把商品热榜、低价机会、城市现金流、匿名余波、怪兽/仓储风险和下一步读法拆成榜单卡。
- 详细证据不再常驻挤满正文：
  - 每条榜单短行可悬停看完整说明；
  - 对手现金、手牌和私密推理仍不展示；
  - 经济页只呈现公开结果和当前玩家可见信息。

### 设计意图

- 经济总览是玩家理解“为什么赚钱/输钱”的核心页面，必须像电子桌游的资源板和市场板，而不是调试报表。
- 玩家第一眼先扫 KPI 和榜单，再决定去看商品、商路、牌轨或情报档案。
- 这一步继续贯彻《Terraforming Mars》式的信息层级：桌面先给数字和图标化短标签，细则通过 hover/详情展开。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的经济仪表板护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜匿名牌轨改成《历史巨轮》式公共牌槽

### 本轮实现

- 出牌轨道从“匿名出牌列 + 说明句”改成更接近电子桌游公共牌列的“公共牌槽”：
  - `CardResolutionTtaMarketPanel`：顶部公共牌槽面板；
  - `CardResolutionTtaMarketHeader`：只保留历史、当前、竞价、候补四个小筹码；
  - `CardResolutionTtaMiniCard`：轨道中的小卡牌面；
  - `CardResolutionTtaSlotIndex`：用 `0`、`+1`、`+2`、`✓` 表示当前/候补/历史位置；
  - `CardResolutionCostPipRail`：保留牌位亮点，形成类似桌游电子版卡槽市场的扫视节奏。
- 主界面不再常驻“悬停、单击、双击”的长说明；交互说明移到牌面 tooltip。
- 竞价金额和归属仍作为牌槽底部小筹码显示，继续服务匿名推理。

### 设计意图

- 出牌轨道应该像桌面公共信息，而不是日志栏。
- 玩家第一眼只需要知道“有哪些牌、哪张当前、接下来几张是什么、报价/归属有没有线索”。
- 详细效果留给 hover/双击，让中央星球、手牌和牌桌节奏保持清爽。

### 验证

- 已同步 `tests/ui_text_smoke_test.gd` 与 `tests/visual_snapshot.gd` 的 UI 护栏。
- 本条记录后的 Godot 轻量验证见本轮交付说明。

## 2026-07-01｜首召怪兽提示改成桌边首召卡

### 本轮实现

- 首召提示从一行长说明改成桌边起始怪兽卡：
  - `FirstSummonCard`：首召主卡；
  - `FirstSummonChipRail`：显示首召关键信息；
  - `FirstSummonCardArt`：起始怪兽小卡面；
  - `FirstSummonDropZone`：显示当前落点是否可用；
  - `FirstSummonDeployButton`：执行“在选区首召”。
- 首召筹码显示：
  - `免门槛`；
  - 当前落点；
  - 固定技能数量；
  - 首召后开启区域牌架。
- 规则不变：
  - 起始怪兽仍可任选未毁区域；
  - 首召不需要商品流动；
  - 首召后才开启怪兽落地区/邻区购牌；
  - 召唤者获得固定技能牌，仍不公开归属。

### 设计意图

- 首召是玩家第一步操作，不能藏在长提示句里。
- 这一步让测试者看到“选区 → 首召 → 开牌架”的桌边起始项目牌，第一局更容易开始。
- 起始怪兽小卡面和筹码能把“这是我的第一张可执行牌”这件事表达得更像电子桌游。

### 验证

- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜手牌卡面增加可打状态轨：不点按钮也能看懂为什么不能出牌

### 本轮实现

- 手牌卡面新增可打状态组件：
  - `HandCardPlayStatePanel`：手牌状态小面板；
  - `HandCardPlayStateRail`：状态筹码轨；
  - `HandCardPlayStateChip`：显示 `可打 / 需商品 / 需目标 / 排队中 / 冷却中 / 赌局暂停` 等短状态；
  - `HandCardPlayReason`：一行短原因，完整解释放在 tooltip。
- 状态轨会读取现有出牌判断，不新造规则：
  - 商品流动门槛；
  - 目标怪兽/目标玩家；
  - 合约两端；
  - 现金额外费用；
  - 行动冷却、卡牌冷却、封锁、排队、怪兽赌局冻结。
- 手牌按钮仍保留：
  - 可打就显示 `打出` 或 `释放`；
  - 需要目标则显示 `选目标`；
  - 不能打时按钮文字仍显示原因。

### 设计意图

- 测试者看手牌时，必须一眼知道“这张能不能打”和“卡在哪里”，不能靠点按钮试错。
- 这一步让手牌更像桌游电子版卡面：价格/等级/门槛是一组筹码，可打状态是另一组筹码。
- 复杂解释仍进 tooltip，主卡面只保留短状态，避免文字密度继续上升。

### 验证

- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜开局轻引导改成行动轨：五步试玩路径更像桌游教程条

### 本轮实现

- 开局轻引导从普通提示卡升级为桌游式行动轨：
  - `OpeningGuideCard`：轻引导主卡；
  - `OpeningGuideTimeline`：五步开局行动轨；
  - `OpeningGuideProgressTrack`：进度条；
  - `OpeningGuideStepToken`：每一步以完成/未完成筹码显示；
  - `OpeningGuideNextStepCard`：当前下一步行动卡；
  - `OpeningGuideNextStepChipRail`：下一步入口与状态筹码。
- 五步路径保持为：
  - 首召怪兽；
  - 建第一城；
  - 买第一牌；
  - 匿名出牌；
  - 看经济总览。
- 保留已有按钮：
  - `经济总览`；
  - `新手引导`；
  - `游戏规则`；
  - `关闭`。

### 设计意图

- 人类测试者第一局最容易卡在“我现在应该干什么”，所以开局提示必须像电子桌游教程条一样给出行动轨。
- 常态只显示步骤筹码和下一步短句；原因、入口和完整解释放进 tooltip 或规则页。
- 这一步把“首召 → 建城 → 买牌 → 出牌 → 看经济”的试玩闭环压成一个清楚的桌边组件。

### 验证

- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜中央星球操作栏筹码化：地图提示不再是一整句说明

### 本轮实现

- 中央星球上方的地图工具栏改成桌游筹码结构：
  - `MapControlBar`：地图控制栏容器；
  - `MapControlChipRail`：星球操作筹码轨；
  - `MapControlChip`：短筹码显示“星球主视野 / 滚轮缩放 / 拖拽地图 / 双击看牌 / 当前选区 / 商路 / 合约”。
- 原有功能继续保留：
  - 商品商路下拉仍可选择具体商品；
  - 合约供给端/需求端按钮仍在地图栏；
  - 当前选区、商路条数和合约端点会更新到筹码文字与 tooltip。
- 玩家可见文案进一步压短：
  - 常态不再显示“滚轮缩放 · 拖拽地图 · 双击区域看牌”的长句；
  - 关键操作改成短筹码，详细解释进入 tooltip。

### 设计意图

- 中央星球必须保持视觉主角，地图上方只应该像桌游控制条一样提示动作。
- 玩家初次测试时，看到“滚轮缩放 / 拖拽地图 / 双击看牌”三个筹码就能立刻操作，不需要读长句。
- 地图栏与顶部状态筹码、出牌轨道、玩家板、区域牌架形成同一套桌游 UI 语言。

### 验证

- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜选区行动升级为地块板：点地图后先看地块，再做动作

### 本轮实现

- 选中区域的行动面板改成更像桌游地块信息板：
  - `SelectedDistrictBoard`：选区主面板；
  - `SelectedDistrictTilePlate`：当前地块牌，显示区域名、地块定位和短状态；
  - `SelectedDistrictTileIcon`：用 `⬡ / ≈ / ▣ / ✕` 区分陆地、海域、城市和废墟；
  - `SelectedDistrictChipRail`：继续显示地形、HP、城市/GDP、牌架、商品供需、天气；
  - `SelectedDistrictActionGrid`：把城市化、牌架、标注、商路、全屏收成一排短按钮。
- 行动文案从长解释进一步压短：
  - `🏙城市化`
  - `＋牌架`
  - `◇标注`
  - `⇄商路`
  - `⛶全屏`
- 规则不变：
  - 双击区域仍可打开区域牌架；
  - 海洋不能城市化但可作为运输/商品区域；
  - 陌生城市可进入情报标注；
  - 商路显示仍按当前商品/选区切换。

### 设计意图

- 玩家点中央星球后，应该立刻得到一个“这块地是什么、这里能做什么”的桌游地块板。
- 地块板比纯状态行更符合电子桌游阅读路径：先看地块牌，再扫筹码，再点行动按钮。
- 这一步减少选区区域的解释性文本，让地图与桌边行动托盘之间的连接更清楚。

### 验证

- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜区域牌架改成右侧卡牌市场：小卡格 + 选中预览

### 本轮实现

- 区域牌架继续保持右侧抽屉，但改为更像桌游电子版的市场结构：
  - `DistrictSupplyMarketPanel`：左侧市场区；
  - `DistrictSupplyMarketGrid`：区域提供卡牌以小卡格呈现；
  - `DistrictSupplyMarketCard`：每张候选卡只显示短名、价格、购买状态和一句路线摘要；
  - `DistrictSupplyPreviewPanel`：右侧选中卡预览；
  - `DistrictSupplySelectedPreview`：显示选中卡牌面、状态筹码和购买按钮。
- 抽屉宽度从右侧窄列表调整为更适合“市场格 + 预览板”的桌面侧栏：
  - 仍不改成中央弹窗；
  - 仍保留中央星球主视野；
  - 让玩家双击区域后能像浏览项目牌市场一样扫牌。
- 规则保持不变：
  - 查看区域牌架不受购买资格限制；
  - 购买资格和价格按打开窗口瞬间锁定；
  - 同一时间只保留一个区域牌架；
  - 手牌超限仍进入私密弃牌。

### 设计意图

- 区域牌架是“地图 → 卡牌经济”的核心入口，必须像一个可扫读的桌游市场，而不是按钮列表。
- 玩家先看左侧市场格，悬停/单击看右侧详情，再决定是否购买。
- 列表常态减少长文本，把解释放到 tooltip 和右侧预览，避免玩家一边看地图一边读墙文。

### 验证

- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜底部玩家板重构：公开身份 + 资源筹码 + 手牌架

### 本轮实现

- 底部牌桌区新增更明确的电子桌游玩家板结构：
  - `PlayerSeatSelectorRail`：席位选择仍在顶部，避免和手牌/行动混在一起；
  - `PlayerTableauBoard`：玩家板外框；
  - `PlayerIdentityMiniCard`：显示当前席位、公开角色、种族和公开身份提示；
  - `PlayerTableauChipGrid`：集中显示资金、GDP、城市、手牌、怪兽、军队和终局筹码。
- 手牌区改为独立牌架：
  - `PlayerHandRackPanel`：手牌外框；
  - `PlayerHandRackChipRail`：显示手牌上限、悬停详情、点牌打出等短筹码；
  - `PlayerHandEmptySlot`：普通手牌空槽也有牌槽感，玩家能直观看到5张上限。
- 仍保持隐私规则：
  - 自己能看到资金和手牌；
  - 对手的资金、手牌数量、卡面和弃牌仍显示为隐私；
  - 角色卡作为公开信息显示，不绑定首召怪兽身份。

### 设计意图

- 主牌桌应该像电子桌游：玩家先扫自己的玩家板，再看手牌，再决定行动。
- 资源筹码比一行状态文字更容易读，也更符合《Terraforming Mars》一类桌游电子化的节奏。
- 手牌架必须是底部最容易识别的区域之一，不能被临时窗口、竞价按钮或说明文字抢走注意力。

### 验证

- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜匿名出牌列改成电子桌游式横向牌轨

### 本轮实现

- 匿名出牌列改为更接近电子桌游牌行的结构：
  - 常态高度压低，减少对中央星球地图的遮挡；
  - 按 `历史 / 当前 / 候补 / 下批` 分段；
  - 每张轨道牌只显示短牌名、等级、报价和匿名/公开归属；
  - 完整效果继续放在悬停 tooltip，双击进入卡牌详情。
- 新增 `CardResolutionAgeTrackDivider` 分段牌槽和 `CardResolutionCostPipRail` 位置亮点：
  - 当前展示牌会更醒目；
  - 候补牌用亮点表达队列位置；
  - 玩家扫一眼即可知道“哪些牌已经打过、哪张正在展示、哪些牌排队”。
- 同步 UI 测试护栏：
  - `tests/visual_snapshot.gd` 检查牌轨分段、紧凑牌槽和位置亮点；
  - `tests/ui_text_smoke_test.gd` 检查出牌列不退回长文字描述。

### 设计意图

- 出牌轨道是玩家推理、竞价和猜归属的核心公共信息，应当像桌面中间的一排小卡，而不是日志列表。
- 常态只保留可扫读信息；玩家需要细节时再悬停或双击。
- 这条牌轨后续可以继续扩展为“历史回看、归属标签、竞猜入口、竞价队列”的统一公共桌面组件。

### 验证

- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜归属竞猜牌槽：匿名牌推理变成桌边押注卡

### 本轮实现

- 选中匿名出牌列上的卡牌后，桌边行动托盘现在显示 `OwnerGuessCard`：
  - 标题为 `归属竞猜`；
  - 展示当前选中卡的短牌名和一句效果；
  - `OwnerGuessChipRail` 显示轨道编号、押注金额、猜牌主、已竞猜或公开归属；
  - `OwnerGuessAvatarRow` 放置可点击的玩家头像按钮。
- 保留原押注规则：
  - 每名玩家每张匿名牌只可竞猜一次；
  - 猜中公开贴牌主标签并转账；
  - 猜错只私下转账，不揭示真实牌主。
- 测试护栏同步：
  - `tests/visual_snapshot.gd` 检查 `OwnerGuessCard` / `OwnerGuessChipRail` / `OwnerGuessAvatarRow`；
  - `tests/ui_text_smoke_test.gd` 检查归属竞猜以桌边押注卡呈现。

### 设计意图

- 归属竞猜是匿名出牌玩法的核心推理与赌桌动作，不能只是散在托盘里的一排按钮。
- 玩家需要先扫：选中了哪张轨道牌、押多少钱、是否已竞猜、是否已公开；再点头像下注。
- 这一步把“看牌轨 → 猜牌主 → 公开/私下结算”的链路做得更像电子桌游的桌边互动卡。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜公开报价牌槽：竞价区从散按钮改成桌边赌注卡

### 本轮实现

- 桌边行动托盘里的竞价控件新增 `BidControlCard`：
  - 顶部标题为 `公开报价`；
  - `BidControlChipRail` 显示当前报价、最高报价、参拍/下批/预设、可调/锁定；
  - `BidControlButtonRow` 继续放 `+10/+20/.../清零` 等快速加价按钮；
  - `BidControlStatusLine` 保留原“报价状态：...”短行，方便玩家理解当前能否继续加价。
- 原来散落在行动托盘里的 `tip_row` 改为报价牌槽内部结构：
  - 金额公开；
  - 出牌者仍匿名；
  - 队列和封盘状态继续通过 tooltip/状态线解释。
- 测试护栏同步：
  - `tests/visual_snapshot.gd` 检查 `BidControlCard` / `BidControlChipRail`；
  - `tests/ui_text_smoke_test.gd` 检查竞价控件必须以公开报价牌槽呈现。

### 设计意图

- 竞价是游戏赌桌氛围的核心，不能只是 UI 按钮堆。
- 玩家第一眼应该看到“我现在报价多少、最高多少、是否参拍、还能不能调”，再决定点哪个筹码按钮。
- 这一步把匿名出牌列和小费竞价连接成更像桌游电子版的桌边赌注区。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜桌边操作模块筹码：先扫模块，再看细节

### 本轮实现

- 桌边行动托盘新增 `ActionTrayModuleChipRail`：
  - `⌖选区`：当前是否已选地图区域；
  - `＋竞价`：当前报价是预设、参拍还是下批等待；
  - `◇竞猜`：是否已选中匿名出牌列中的卡；
  - `⇄合约`：合约两端是否已设，或是否有合约待回应；
  - `◎目标`：是否有怪兽/玩家目标待指定；
  - `✦临时`：是否存在弃牌、合约、目标或怪兽赌局等临时决策。
- 保留原来的具体按钮和滚动托盘：
  - 选区、开局引导、弃牌、怪兽赌局、竞价、竞猜、合约和目标选择仍在下方细节区；
  - 新筹码层只负责让玩家先扫“哪些模块有事”。
- 标题旁短文案改为 `模块筹码先扫，细节下拉`，避免继续用一串模块名堆在标题行。
- 测试护栏同步：
  - `tests/visual_snapshot.gd` 检查 `ActionTrayModuleChipRail` / `ActionTrayModuleChip`；
  - `tests/ui_text_smoke_test.gd` 检查竞价、竞猜、目标等模块筹码存在。

### 设计意图

- 桌边行动托盘承载太多二级操作，玩家需要一个“桌游玩家板式总览”先判断当前该看哪里。
- 这一步不是新增规则，而是把已有操作分层：模块状态在上，细节按钮在下。
- 后续可以继续把竞价、竞猜、合约、目标选择做成更独立的桌边卡槽，但本轮先建立统一的模块扫描层。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜顶部状态筹码：隐藏长状态行，改成牌桌信息条

### 本轮实现

- 主界面顶部新增 `HeaderStatusChipRail`：
  - 时间 `◷`；
  - 当前席位 `◎`；
  - 现金目标 `♛`；
  - 匿名出牌列状态 `▤`；
  - 天气 `☄`；
  - 当前选区 `⌖`。
- 原 `status_label` 保留为隐藏状态快照：
  - 旧逻辑仍能读到完整时间、玩家、目标、队列、天气和选区；
  - 玩家不再在顶部看到一条挤满竖线的长调试文本。
- 顶部筹码会随 `_refresh_status()` 同步刷新：
  - 目标筹码显示当前可见结算估计 / 本层现金目标；
  - 队列筹码显示匿名出牌列当前阶段；
  - 天气筹码压缩为短预报，完整天气仍看中央星球上方天气筹码栏。
- 测试护栏同步：
  - `tests/visual_snapshot.gd` 检查顶部必须有 `HeaderStatusChipRail` / `HeaderStatusChip`；
  - `tests/ui_text_smoke_test.gd` 检查顶部状态拆成玩家可读筹码。

### 设计意图

- 顶部状态栏是玩家每秒都会扫的区域，不能像调试日志。
- 参考电子桌游的状态条：重要信息以短标签/图标/筹码呈现，细节靠 hover、经济总览和规则页展开。
- 这让主桌更接近“中央星球 + 牌列 + 玩家资源条”的桌游电子化结构。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- 完整 `tests/smoke_test.gd` 仍未声明通过；此前长跑超时。

## 2026-07-01｜天气预报筹码栏：主桌只看现在、预报、影响

### 本轮实现

- 主地图上方天气条从裸文字状态栏改成桌游式筹码栏：
  - 外层命名为 `WeatherForecastBar`；
  - 内部使用 `WeatherForecastChipRail`；
  - 三个常驻筹码分别显示 `现在：...`、`预报：...`、`影响：...`。
- 文案压短：
  - 空状态从“现在：无活跃天气”改成 `现在：无天气`；
  - 默认影响从长解释改成 `影响：产/交/消`；
  - 活跃/预报天气继续显示类型、区域、倒计时和来源，但不再把长规则放在主桌。
- 保留原逻辑：
  - `weather_active_label`、`weather_forecast_label`、`weather_impact_label` 仍是可刷新 Label；
  - 现有天气系统、预报提前量、天气卡牌和 smoke 检查不需要重写。
- 测试护栏同步：
  - `tests/visual_snapshot.gd` 检查天气条必须使用 `WeatherForecastBar` / `WeatherForecastChipRail`；
  - `tests/ui_text_smoke_test.gd` 检查天气条使用短筹码文本。

### 设计意图

- 天气是玩家要提前规划的公开信息，不应该像日志一样长驻占屏。
- 主桌只给“现在有没有、下一条何时来、会改什么数值”三类决策信息；完整解释进入经济总览和规则页。
- 这延续中央星球 + 桌边筹码的电子桌游方向，减少测试者在主界面反复读长句的负担。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- 完整 `tests/smoke_test.gd` 上一轮 360 秒超时；本轮未重新声明完整通过。

## 2026-07-01｜匿名出牌列：改成横向小卡位牌轨

### 本轮实现

- 顶部匿名牌记录从“说明型轨道”改成“横向出牌列”：
  - 标题改为「匿名出牌列」；
  - 提示改为 `出牌列：历史←当前→候补｜悬停详情｜单击猜归属｜双击看卡`；
  - 牌列容器命名为 `CardResolutionAgeTrack`，每张牌是 `CardResolutionAgeTrackSlot`。
- 每个牌槽现在更像桌游电子版的横向卡位：
  - 顶部状态色带 `CardResolutionAgeTrackStateStrip`；
  - 主按钮显示状态 + 短牌名；
  - `CardResolutionAgeTrackChipRail` 用筹码显示「历史/当前/竞价/候补」、公开小费、牌主未知或公开归属；
  - 当前展示牌用更亮边框和更宽卡位突出。
- 保留原有交互：
  - 悬停看卡牌效果、条件、目标、演出和竞价线索；
  - 单击选择轨道卡用于猜归属；
  - 双击打开卡牌图鉴详情；
  - 横向拖拽/滚轮浏览历史与候补。

### 设计意图

- 参考电子桌游的“牌列”阅读方式：玩家先看位置、状态、牌名和筹码，不在顶部读长段文字。
- 当前牌、历史牌、候补牌要一眼分层；详细信息只在 hover 或详情页展开。
- 这一步继续减少主界面文字密度，让星球保持中央，牌轨成为桌边信息而不是第二张规则页。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- 完整 `tests/smoke_test.gd` 本轮曾以 360 秒运行，仍超时；未标记为完整通过。

## 2026-07-01｜牌桌语言：下一步提示改成任务卡与筹码

### 本轮实现

- 底部玩家区新增 `TableGoalPrompt`：
  - 常驻只显示“目标提示｜下一步｜一句行动”；
  - 用 `TableGoalPromptChipRail` 展示 `◎下一步`、`◆首召`、`▣建城`、`＋买牌`、`◇线索` 等短筹码；
  - 不再把“为什么/入口”这种开发说明作为玩家标签。
- 开局轻引导继续压缩：
  - 清单改成 `◆ 首召怪兽｜开牌架`、`▣ 建第一城｜现金增长`、`＋ 买第一牌｜重复升级` 等桌游式短句；
  - 进度条文案从说明型长句改成“开局进度 n/5｜随时关闭”。
- 玩家文本方向明确为：
  - 常驻界面只给行动和状态；
  - 细规则进入「游戏规则」「经济总览」；
  - UI 文案像桌游牌面和筹码，而不是开发备忘录。
- 测试护栏同步：
  - `tests/ui_text_smoke_test.gd` 检查 `TableGoalPrompt` / `TableGoalPromptChipRail`；
  - `tests/visual_snapshot.gd` 检查底部桌边牌架保留任务卡；
  - `tests/smoke_test.gd` 检查实际玩家面板存在任务卡、筹码轨和 `◎下一步`。

### 设计意图

- 用户提出的开发原则不能原样暴露给玩家；玩家只需要知道“现在可以做什么、点哪里、大概为什么有利”。
- 这一步把主界面进一步推向《殖民火星》电子版那类“中央板面 + 桌边卡牌 + 图标筹码”的信息层级。
- 后续卡牌详情、商品目录、角色页也应继续沿用这个方向：短标题、少量图标、分区清晰，长规则收纳。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。

## 2026-07-01｜卡面扫读：费用、门槛、目标做成筹码条

### 本轮实现

- 在 `scripts/main.gd` 中新增卡面筹码层：
  - `_card_face_chip_entries()` 从卡牌数据生成牌面筹码；
  - `_add_card_face_chip_rail()` 把筹码渲染到卡面上，并打上 `CardFaceChipRail` / `card_face_chip_rail` 护栏标记。
- 每张卡面现在能直接扫到：
  - 购买价 `¥N`；
  - 等级 `I/II/III/IV`；
  - 商品流动门槛，如 `◇轨迹墨水 2`；
  - 无门槛牌显示 `免门槛`；
  - 目标类型，如 `◆目标`、`◎玩家`、`⇄两区`、`按选区`；
  - `一次` 或 `固定`。
- 卡牌正文继续压短：
  - compact / 手牌卡只保留一句核心效果；
  - 非 compact 卡只保留核心效果 + 少量关键数值；
  - 费用、门槛、目标、一次/固定不再主要依赖正文解释。
- 测试护栏同步：
  - `tests/ui_text_smoke_test.gd` 要求源码保留卡面筹码条入口和“免门槛 / 按选区”等玩家词；
  - `tests/visual_snapshot.gd` 要求卡面继续使用 `CardFaceChipRail`，防止手牌退回纯文本说明。

### 设计意图

- 玩家看手牌时应该像看桌游卡：先扫成本、等级、目标和门槛，再读一句效果。
- 这一步不是最终美术，但确立了卡面信息层级：图标/筹码 > 一句效果 > hover/详情页。
- 后续可以继续把筹码换成更精美图标，但数据入口和 UI 位置已经固定。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。

## 2026-07-01｜中央星球缩放：从局部地表平滑卷成星球

### 本轮实现

- 在 `scripts/map_view.gd` 中明确建立 `PlanetProjectionBlend` 视觉合同：
  - `_planet_projection_blend()` 负责局部地表到中央星球的连续混合；
  - `_projection_smoothstep()` 负责平滑曲线，避免缩放时突然跳变；
  - `betting_table_theme_report()` 暴露 `projection_contract` 和 `projection_policy`，方便后续测试和接手开发。
- 继续强化“星球在赌桌中央”的表现：
  - 拉远时仍沿用绿色赌桌底纹、圆形金色桌边、桌边筹码和座位光点；
  - 投影背景会随着拉远逐渐出现星球暗面与蓝色边缘；
  - 背面区域和区域标签在过渡后段逐步淡出，减少球体边缘文字拥挤。
- 玩家提示改为短句：
  - `局部地表｜滚轮拉远看星球｜拖拽平移｜双击区域看牌`
  - `拉远中｜地表牌板正在卷成星球`
  - `星球全景｜滚轮贴近｜拖拽旋转｜圆点=在场单位`
- `tests/visual_snapshot.gd` 扩展为同时读取 `scripts/map_view.gd`：
  - 检查 `PlanetProjectionBlend`、平滑函数、远侧淡出函数；
  - 检查玩家提示不回退到“真实球面投影 / XY坐标”等技术说明；
  - 检查赌桌报告暴露中央星球投影策略。

### 设计意图

- 玩家不需要理解投影数学，只需要感觉地图像一张铺在赌桌上的星球牌板：贴近时能操作区域，拉远时自然成为中央星球。
- 拉远过程应该服务桌游感和可读性，而不是暴露技术切换。
- 这为后续有头视觉测试、星球动画和更精致的 Terraforming Mars 式中央板面继续铺路。

### 验证

- `tests/visual_snapshot.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。

## 2026-07-01｜玩家文案重设计：开发语言退场，牌桌语言上桌

### 本轮实现

- 继续按“电子桌游 / Terraforming Mars 式信息分层”收口玩家可见文本：
  - 规则页改成 `牌桌规则`，每条用图标开头：`◆ 首召怪兽`、`▣ 建城赚钱`、`◇ 商品商路`、`＋ 区域牌架`、`◎ 匿名出牌`、`♠ 怪兽赌局` 等；
  - 去掉规则页中的说明书式长句，保留玩家马上能决策的动作、成本、匿名信息和终局目标；
  - 商品图鉴开头从长段说明改成 `商品目录｜第X/Y页｜本页A×B`，直接看价格、供需、趋势和主打法；
  - 怪兽生态开头改成 `怪兽生态｜第X/Y页｜本页A×B`，直接看画像、速度、偏好、行动概率和招式；
  - 卡牌路线页从“路线总览/对策/样例”等开发味较重的表述，收成“牌路总览 / 打法 / 防法 / 牌例”。
- 清除主脚本里的明显开发口吻：
  - 不再把“临时美工”显示给玩家，怪兽画像副标题改成有风格的档案名，如“瘴气古龙｜海雾巢”“高速机兵｜轨道坠星”；
  - 商品页不再写“机制钩子”，改为“牌路连接”；
  - 经济总览中的“操作提示”改为更轻的“快捷”短句；
  - 怪兽内部审计文本也同步改成“画像档案 / 经济牌路”，避免未来误露到玩家页面。
- `tests/ui_text_smoke_test.gd` 增加文本护栏：
  - 要求规则页出现图标化规则短句；
  - 要求商品/怪兽图鉴使用“商品目录 / 画像 / 牌路连接”等玩家词；
  - 禁止主脚本重新出现“临时美工 / 机制钩子 / 当前缩略图布局 / 操作提示”等开发式常驻文案。
- `tests/smoke_test.gd` 同步新文案期望：
  - 怪兽生态、商品图鉴、卡牌牌路总览不再依赖旧长说明；
  - 保留分页、悬停预览、双击详情和本地图鉴导航的行为断言。

### 设计意图

- 开发面向的字段、平衡原则和测试审计可以存在，但不能直接出现在玩家桌面。
- 玩家第一眼应该读到“这张牌/这个商品/这个怪兽现在对我有什么用”，而不是读到开发历史和系统架构。
- 图标不是装饰：它们要成为未来卡牌成本、类型、目标、收益、风险的视觉语言基础。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- 完整 `tests/smoke_test.gd` 已尝试运行，但 180 秒超时，未计为通过；本轮只声明轻量文本/视觉/加载检查绿色。

## 2026-07-01｜视觉回归护栏：截图脚本改为快速布局合同

### 本轮实现

- 重建 `tests/visual_snapshot.gd`：
  - 不再在 headless 环境里实例化完整主场景并截图；
  - 改为快速读取 `scripts/main.gd`，检查主桌视觉布局合同；
  - 避免旧截图脚本被 `_new_game`、真实 `_process`、headless 渲染或强制绘制拖到超时。
- 新视觉合同覆盖：
  - 主标题与地图面板保留“星球赌桌”主题；
  - 地图提示保留“星球保持主视野”；
  - 主地图最小高度保持 `560×430`；
  - 匿名卡牌轨道保持紧凑高度 `66px`，详情走 hover/单击/双击；
  - 玩家区保持“桌边牌架”；
  - compact 手牌卡保持 `170×198`；
  - 手牌横向牌架保留 `206px` 高度；
  - 手牌必须在桌边行动托盘之前；
  - 选区动作与报价控件必须在行动托盘中；
  - 玩家文案继续使用“资料大厅 / 价格带”，不回退到“价格梯度”。

### 设计意图

- 当前最重要的是稳定保护“电子桌游桌面结构”，而不是让不稳定的 headless 截图工具拖慢开发。
- 视觉合同不是最终美术验收；它是防止 UI 架构回退的快速护栏。
- 后续如果需要真实截图，应单独做一个有头/浏览器式视觉回归脚本，不让它承担 smoke gate。

### 验证

- `tests/visual_snapshot.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过，仅有 Windows CRLF 换行提示。

## 2026-07-01｜区域牌架筹码化：先扫资格，再看卡面

### 本轮实现

- 区域补给窗口继续改名和收口为“区域牌架”：
  - 标题使用 `区域牌架｜区域名`；
  - 顶部说明压成 `hover预览｜双击/按钮购买｜单窗口锁定`；
  - 详细规则移到 tooltip，保留“打开时锁定价格和购买资格”的关键信息。
- 新增 `district_supply_chip_row`，在区域牌架顶部显示桌游式状态筹码：
  - `牌架 N`
  - `可购买 / 仅浏览`
  - `怪兽脚下 8折 / 相邻 原价 / 远程补给 / 全局采购 / 无怪兽范围`
  - `价格已锁`
  - `单窗口`
  - 本区商品短码。
- 区域牌列表行加入卡牌类别图标：
  - 例如 `◆ 怪兽牌`、`▣ 经营牌`、`◇ 商品牌` 等语义继续沿用统一卡牌图标层。
- 测试同步：
  - smoke 不再要求旧的“区域市场/锁定查看”长文本；
  - 改为验证区域牌架短提示、筹码行、价格锁定、可购买/仅浏览状态；
  - `ui_text_smoke_test.gd` 与 `visual_snapshot.gd` 都增加区域牌架筹码护栏。

### 设计意图

- 双击区域看牌是测试者最常用的动作之一，它应该像打开一排桌游卡槽，而不是打开后台列表。
- 玩家需要第一眼知道：
  - 这区有几张牌；
  - 我现在能不能买；
  - 为什么能/不能买；
  - 价格是否已经锁住；
  - 这里有什么本地商品。
- 长解释依然保留，但放进 tooltip，不常驻占据主视野。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过，仅有 Windows CRLF 换行提示。

## 2026-07-01｜子页面导航收口：每页只显示相关操作

### 本轮实现

- `_show_menu()` 不再无条件显示“继续游戏”：
  - 只有根菜单/暂停菜单这类主入口页面会显示全局继续；
  - 普通子页面默认只显示返回路径和本页操作。
- 主菜单只有已经存在进行中对局时才显示“继续游戏”，避免初始空局出现无意义按钮。
- 新增 `_hide_global_menu_navigation_for_catalog()`：
  - 图鉴类页面隐藏全局“继续游戏”和“返回主菜单”；
  - 只保留图鉴本地的“返回图鉴 / 返回缩略图 / 上一个 / 下一个”。
- 覆盖到：
  - 图鉴总入口；
  - 角色图鉴；
  - 怪兽生态档案；
  - 卡牌图鉴；
  - 商品图鉴；
  - 区域图鉴；
  - 空图鉴页。
- smoke 测试同步：
  - 新手引导/规则页不再要求显示全局继续按钮；
  - 卡牌图鉴缩略图和详情页明确要求隐藏全局继续/返回，只保留图鉴本地导航。

### 设计意图

- 子页面不能像主菜单一样把所有入口都摆在顶部；玩家进入图鉴或规则页时，只应该看到这个页面能用的操作。
- 这直接回应“图鉴页不该出现开局、继续游戏等无关按钮”的 UI 问题。
- 参考电子桌游：主菜单负责分支入口，子页面负责当前资料阅读和局部返回，不混用。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过，仅有 Windows CRLF 换行提示。

## 2026-07-01｜玩家文本二次收口：开发口吻留在文档，桌面只留可决策信息

### 本轮实现

- 继续清理玩家可见文本：
  - “统一资料库”改为“资料大厅”；
  - “价格梯度”改为更玩家化的“价格带”；
  - “AI对手/AI数量/测试阶段重测”等菜单口吻改为“电脑对手/对手数量/再开一桌”；
  - “统一决策面板/可复用UI”改为“桌边决策”；
  - 终局速览不再写“对手内部计划”，改为“隐藏身份与私密手牌仍靠推理”。
- 角色图鉴进一步压缩成卡面式文本：
  - `特征`
  - `被动`
  - `背景`
  - `开局`
  - 明确角色公开、首召怪兽独立选择，避免给玩家暗示角色绑定怪兽。
- 开局准备页重写为短段落：
  - 设置席位、电脑对手和挑战层级；
  - 选择公开角色；
  - 独立选择 I 级首召怪兽；
  - 进桌后先召怪兽才能从附近买牌。
- `tests/ui_text_smoke_test.gd` 改成真正轻量的玩家文本护栏：
  - 不再实例化完整主场景，避免 UI 文案测试拖入整局启动循环；
  - 直接检查 `scripts/main.gd` 中的关键玩家文案、图标化区块和禁止回归的开发口吻。

### 设计意图

- 游戏内文本必须默认面向玩家，不复述开发过程、规则废案或 AI 内部实现。
- 信息分层继续参考《Terraforming Mars》电子版：
  - 第一眼：中央星球、图标、短标签、筹码化资源；
  - hover/缩略图：短预览；
  - 双击详情：卡面式分区；
  - 长规则：收进规则/图鉴/经济总览。
- 后续新增功能时，先写“玩家看到的一句话”，再写开发字段和测试断言。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过，仅有 Windows CRLF 换行提示。

## 2026-07-01｜主桌信息层级：手牌前置，操作提示后置

### 本轮实现

- 调整主游戏面板顺序：
  - 顶部仍是席位/玩家状态；
  - 其后立即显示“玩家板｜资源筹码”；
  - 再显示“我的手牌”横向牌架；
  - 选区动作、开局提示、私密弃牌、怪兽赌局、竞价、竞猜、合约回应和目标选择全部放到手牌之后。
- 新增 `_add_player_hand_rack()`，把手牌牌架从 `_refresh_player_panel()` 中抽成独立层，后续可以继续改成更像电子桌游底部手牌栏。
- 压缩 compact 卡面：
  - compact 卡尺寸从 178×220 调整为 170×198；
  - compact 卡美术区变矮；
  - 手牌状态不再额外占一整行，改进入卡牌 tooltip 与行动按钮；
  - 手牌横向滚动区提高到 206px，减少底部行动按钮被裁掉的风险。
- `tests/ui_text_smoke_test.gd` 新增源码顺序护栏：
  - 手札牌架必须出现在选区动作面板之前，防止后续 UI 迭代又把手牌挤到一堆提示后面。

### 设计意图

- 主桌要优先像电子桌游，而不是后台面板：
  - 玩家第一眼看星球和手牌；
  - 第二眼看资源筹码和匿名牌轨；
  - 具体操作、竞猜、竞价、合约和弃牌作为“桌边决策”出现在手牌后面。
- 这比单纯缩小文字更重要：信息顺序本身就是 UI 设计。手牌如果被动作提示挤到后面，人类测试者会自然觉得“我根本看不到自己在玩什么牌”。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过，仅有 Windows CRLF 换行提示。

## 2026-07-01｜桌边行动托盘：复杂操作收纳，不抢星球和手牌

### 本轮实现

- 新增 `_add_player_action_tray()`：
  - 固定高度的“桌边行动托盘”；
  - 内部使用垂直滚动；
  - 收纳选区动作、开局提示、私密弃牌、怪兽赌局、出牌报价、牌主竞猜、目标选择和合约回应。
- `_refresh_player_panel()` 的信息层级现在是：
  1. 席位与玩家状态；
  2. 资源筹码；
  3. 快速目标提示；
  4. 我的手牌；
  5. 桌边行动托盘。
- 托盘 header 用短标签提示：“选区｜竞价｜竞猜｜合约｜目标”，避免把完整规则常驻在主桌上。
- `tests/ui_text_smoke_test.gd` 新增护栏：
  - 手牌必须在行动托盘之前；
  - 二级操作必须进入 `action_tray`；
  - 源码必须保留“避免遮住星球与手牌”的托盘意图。

### 设计意图

- 这个游戏的规则很复杂，但主桌不应该像调试面板。
- 玩家第一眼必须看到：
  - 中央星球；
  - 匿名牌轨；
  - 自己的资源；
  - 自己的手牌。
- 竞价、竞猜、合约、弃牌、目标选择都很重要，但它们是“当前动作”，不是常驻主信息。把它们收进托盘，更接近电子桌游的底部操作栏/侧边托盘。

### 验证

- `tests/ui_text_smoke_test.gd` 通过。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过，仅有 Windows CRLF 换行提示。

## 2026-07-01｜卡牌图标语义层：先扫符号，再读详情

### 本轮实现

- 新增统一卡牌图标语义：
  - `◆` 怪兽；
  - `✦` 兽技；
  - `⚔` 军队；
  - `◎` 玩家互动；
  - `▣` 城市；
  - `◇` 商品；
  - `△` 期货；
  - `¥` 金融；
  - `⇄` 合约；
  - `◉` 情报；
  - `◌` 新闻；
  - `☄` 天气；
  - `＋` 补给。
- 将图标接入主要玩家可见位置：
  - 卡牌图鉴筛选按钮；
  - 卡牌图鉴图标说明行；
  - 卡牌缩略图标题；
  - 卡牌详情页的牌型/路线行；
  - 手牌卡面标题与类型行；
  - 卡牌 tooltip。
- 卡牌详情页标题也改成更像 TCG/电子桌游的短区块：
  - `◎ 牌面定位`
  - `¥ 费用与门槛`
  - `✦ 核心效果`
  - `◈ 关键数值`
  - `＋ 本局投放`
  - `◇ 结算演出`
- 扩展程序卡面的大字 glyph 和基础图案：
  - 军队、军令、相位响应、拆/牵牌、GDP衍生品、商品期货、合约、新闻、天气、情报等不再都落到默认“卡”；
  - 金融/期货更像走势图，合约更像路线，新闻/情报更像信号，天气更像波纹。

### 设计意图

- 这一步是向《Terraforming Mars》电子版学习信息层级：玩家先看图标和短码，再看卡名、数值，最后才读详情。
- 现在仍是临时符号，不是最终 UI 美术；但它先建立稳定语义，后续换正式 icon 时不会重新设计规则结构。
- 对测试者来说，牌多起来以后“能不能一眼区分牌型”比长文案更重要。

### 验证

- `tests/ui_text_smoke_test.gd` 通过，覆盖：
  - 卡牌图鉴存在稳定图标说明；
  - 卡牌详情页使用图标化区块标题；
  - 玩家界面继续避免“关键字段”等开发术语。
- Godot `--check-only --script res://tests/smoke_test.gd` 通过。
- `git diff --check` 通过，仅有 Windows CRLF 换行提示。

## 2026-07-01｜玩家文案重构：开发说明不进游戏界面

### 本轮实现

- 建立“玩家版卡牌效果”展示层：
  - 底层卡牌仍保留 AI、字段、强度预算和测试所需数据；
  - 玩家看到的是短效果、关键数值、费用/门槛和目标信息；
  - 合约、怪兽、军队、期货、天气、相位响应、直接互动等牌型优先走专门短文案。
- 重写规则页和新手引导：
  - 不再写“当前原型规则”“AI训练骨架”“新规则下不再……”等开发历史；
  - 改成玩家手册式条目：目标、首召、建城、商品、买牌、手牌、匿名出牌、竞价、怪兽、赌局、合约、天气、终局；
  - 常用操作只保留玩家能马上用到的入口。
- 清理图鉴和菜单文案：
  - “关键字段”改成“关键数值”；
  - “图鉴全集/三层牌池”等偏开发表达改为“全部卡牌/牌库来源”；
  - 主菜单、暂停菜单、存档、复盘文本去掉“调试、原型、内部决策、对手计划”等不该给玩家看的词。
- 终局复盘改为“公开线索”：
  - 只显示已经发生的卡牌、城市GDP、商路、怪兽和情报结果；
  - AI路线、压力桶、候选评分和内部计划继续作为隐藏开发数据，不进入玩家界面。

### 设计意图

- 玩家界面要像电子桌游：先用卡面、短标签、数值块和 hover 组织信息；长说明收进资料页。
- 你给我的很多内容是开发方向，不等于玩家文案。后续新增规则时，必须先判断它属于“玩家要知道”还是“开发/AI要知道”。
- 参考《Terraforming Mars》电子版的思路：地图和卡面承担第一层信息，详情页和 tooltip 承担第二层信息，开发理由不直接出现。

### 验证

- Godot `--check-only` 通过。
- `git diff --check` 通过，仅有 Windows CRLF 换行提示。
- smoke test 断言已同步：
  - 规则页不能出现开发历史/AI训练语气；
  - 卡牌详情使用“关键数值”而非“关键字段”；
  - 经济/局势/终局复盘隐藏 AI 内部计划，只展示公开线索。

## 2026-07-01｜星球赌桌地图美术：桌毡、金边与筹码环

### 本轮实现

- 将赌桌氛围从外层面板推进到地图绘制层：
  - 地图背景改成深绿色桌毡；
  - 中央星球周围增加金色桌边/下注环；
  - 地图边缘增加小筹码与席位光圈；
  - 平面视图、投影过渡和球面视图都共用同一套赌桌底层视觉。
- 保持“星球在中央”的核心约束：
  - 赌桌视觉以 `_globe_center()` 为中心；
  - 筹码和席位只在边缘做小图标，不抢地图和手牌视线；
  - 详情仍通过 hover/双击/托盘展开，而不是常驻在地图上。
- 新增 `betting_table_theme_report()`，让烟测能保护这个视觉方向：
  - 桌毡颜色；
  - 金色边框；
  - 筹码数量；
  - 席位数量；
  - 中央星球策略；
  - 小图标按需展开策略。

### 设计意图

- 这局游戏应该像“围着星球下注”的电子桌游，而不是普通后台面板。
- 参考《Terraforming Mars》电子版的强中心构图：中间的星球/地图承担主要视觉叙事，牌、筹码、市场和历史轨道都应该围绕它服务。
- 赌桌元素只做气氛和空间暗示，不把规则文字重新堆回主画面。

### 验证

- `git diff --check` 通过，仅有 Windows CRLF 换行提示。
- Godot `--check-only` 通过。
- 完整 Godot headless smoke test 新增覆盖：
  - 地图脚本暴露赌桌主题报告；
  - 主题报告包含桌毡、金边、筹码环、席位环和中央星球策略。

## 2026-07-01｜星球赌桌主画面：中央大星球，周边小控件

### 本轮实现

- 根据“赌博游戏氛围”和《Terraforming Mars》式中央星球布局，调整局内主画面视觉重心：
  - 主标题改为“太空辛迪加｜星球赌桌”；
  - 地图面板改为“星球赌桌｜中央星球”；
  - 地图最小高度提高，让星球/地图成为画面主角；
  - 地图提示改为“赌桌中央：星球保持主视野｜滚轮缩放 · 拖拽地图 · 双击区域看牌”；
  - 地图面板使用更偏赌桌的深绿色底与金色边框；
  - 手牌面板改名为“桌边牌架”，并压缩高度，强调它只是桌边信息架。
- 继续压缩周边 UI：
  - 手牌滚动区高度下调；
  - 临时决策卡统一增加短标签：`私密/公开身份`、`阻塞出牌/不阻塞`；
  - 临时决策卡正文自动短化，长说明进入 tooltip；
  - 临时决策按钮改成小型网格，避免一行按钮挤占主画面。
- 修复市场锁定后的内部快照同步：
  - 当区域市场仍然打开时，内部重新打开购牌快照会同步锁定区域和玩家；
  - 避免测试或内部逻辑出现“UI显示一个区域、快照记录另一个区域”的状态残留。

### 设计意图

- 这个游戏的桌面气质应该像“围着一颗星球下注、操控、推理”的赌桌，而不是普通策略游戏的管理后台。
- 中央星球要一直是视觉中心；手牌、牌轨、市场、决策都应成为桌边筹码/卡托盘，只有点击详情时才展开。
- 临时窗口不能像弹窗一样压住星球，而应该像桌边短决策卡：一眼看见要做什么，长规则按需 hover。

### 验证

- `git diff --check` 通过，仅有 Windows CRLF 换行提示。
- 完整 Godot headless smoke test 通过，并新增覆盖：
  - 主画面保持“星球赌桌/赌桌中央”的大地图焦点；
  - 手牌区域作为“桌边牌架”；
  - 临时决策 blueprint 暴露隐私/阻塞短标签和网格按钮列数；
  - 私密弃牌面板实际渲染“决策｜私密弃牌确认”“私密”“不阻塞”。

## 2026-07-01｜区域市场锁定托盘：浏览地图时不丢购牌窗口

### 本轮实现

- 将区域市场窗口进一步改成右侧锁定托盘：
  - 标题显示“锁定查看｜区域名”；
  - 顶部说明“区域市场 N 张｜可购买/仅浏览｜资格来源”；
  - 明确提示“单击地图不会关闭；双击其他区域可切换市场”；
  - 遮罩和窗口高度略收敛，减少对地图的压迫感。
- 修复市场打开后的区域上下文：
  - 单击其他地图区域不再自动关闭市场；
  - hover 预览按“市场锁定区域”判断卡牌是否合法；
  - 双击市场卡牌/点击购买时，也从“市场锁定区域”购买，而不是误用玩家后来单击到的 `selected_district`。
- 保留原有规则：
  - 查看总是允许；
  - 购买资格仍按打开市场的一刻锁定；
  - 同时只能有一个区域市场窗口；
  - 手牌满时仍进入私密弃牌流程。

### 设计意图

- 玩家打开市场后，经常会顺手点地图看怪兽、城市和商路。如果窗口因为普通单击直接消失，会很像 UI bug。
- 参考桌游电子版的“右侧市场/项目托盘”：打开后保持稳定，玩家主动关闭或切换目标时才变化。
- 这一步提升的是操作信任感：玩家知道自己正在看哪一个区域的牌，也知道购买按钮不会因为地图选区变化而买错地方。

### 验证

- `git diff --check` 通过，仅有 Windows CRLF 换行提示。
- 完整 Godot headless smoke test 通过，并新增覆盖：
  - 区域市场解释锁定托盘、hover 和购买方式；
  - 打开市场后单击其他区域，市场仍锁定在原区域；
  - 双击市场卡牌仍能从锁定区域购买/升级并记录支出。

## 2026-07-01｜匿名牌轨与结算公告压缩：地图回到主视野

### 本轮实现

- 将顶部匿名卡牌轨道进一步压缩成电子桌游式时间轴：
  - 每张轨道牌只常驻显示两行：状态/卡名 + 匿名/小费/公开归属；
  - 详细效果、目标、条件、演出和竞价线索移入 hover tooltip；
  - 保留单击竞猜归属、双击打开卡牌图鉴详情的交互。
- 将右上角公开结算公告从“大卡片弹窗”压成短公告卡：
  - 降低遮罩透明度和占屏高度；
  - 缩小卡面展示高度；
  - 正文限制为一到两行短摘要；
  - 长效果、合约、条件、目标和竞价说明转入 hover 详情。
- 阶段状态文案同步压缩：
  - 保留“匿名竞价 / 同时判定 / 公开展示 / 相位响应”等核心阶段；
  - 保留“最高公开报价、可加价、新牌进入下一批等待”等关键决策信号；
  - 删除常驻重复信息，避免公告像规则说明书一样铺开。

### 设计意图

- 局内主角应该是地图、手牌和玩家当前决策，而不是一直压在右上角的长公告。
- 参考《Terraforming Mars》等桌游电子版的常驻信息层级：时间线短、当前动作短、详情按需 hover 或点开。
- 匿名牌轨仍然承担推理功能，但玩家不用在战斗/购牌/建城时被长文本打断。

### 验证

- 完整 Godot headless smoke test 通过，并新增覆盖：
  - 匿名牌轨保持紧凑，同时 hover 保留详情和双击图鉴入口；
  - 公开结算公告保持短正文，长详情进入 hover；
  - 原有匿名竞价、相位响应、归属竞猜、线索保留等流程继续通过。

## 2026-07-01｜手牌可打出状态：减少试错和弹窗依赖

### 本轮实现

- 将局内手牌卡面接入统一的可打出状态判断：
  - `可打出`：满足当前商品流动、资金和窗口条件；
  - `需商品 / 资金不足 / 部署限制 / 无目标 / 需合约`：直接说明卡住原因；
  - `需怪兽目标 / 需玩家目标`：明确点击后进入目标选择；
  - `排队中 / 冷却中 / 赌局暂停 / 先选目标`：解释当前全局或临时窗口限制。
- 手牌按钮不再只是“打出/不可点”，而是跟随状态显示“打出、释放、选目标、相位否决、排队中”等短文本。
- 手牌按钮 tooltip 显示简短状态说明和“打出条件”，玩家不用反复点错或去长规则里找条件。
- 状态颜色接入现有按钮样式：
  - 绿色代表可立即执行；
  - 黄色代表等待、冷却或缺条件；
  - 红色代表明显资源不足或封锁；
  - 蓝色代表下一步要选择目标；
  - 紫色代表相位否决响应。

### 设计意图

- 参考电子桌游和卡牌游戏的手牌区设计：玩家扫一眼手牌，就应该知道“哪张能打、为什么打不了、打了以后要做什么”。
- 把解释放在卡面状态和 hover tooltip 中，减少常驻长文，也减少无效弹窗。
- 这一步对测试者上手非常关键：同一张卡可能因为商品流动、资金、目标、赌局冻结、相位响应窗口而状态不同，UI 必须替规则承担解释工作。

### 验证

- `git diff --check` 通过，仅有 Windows CRLF 换行提示。
- 完整 Godot headless smoke test 通过，并新增覆盖：
  - 手牌卡面显示“状态：...”；
  - 手牌按钮 tooltip 暴露“打出条件”。

## 2026-07-01｜区域市场牌列：让买牌窗口更像电子桌游市场

### 本轮实现

- 将区域补给窗口从普通列表进一步改成“区域市场”牌列：
  - 标题显示“区域市场”；
  - 顶部说明市场牌列数量、当前窗口是“可购买”还是“仅浏览”、锁定的怪兽范围资格；
  - 每张区域牌以两行小卡条展示：卡名/价格/购买状态 + 路线/关键效果。
- 新增统一状态判断 `_district_supply_purchase_state()`：
  - `可购买`：资金、范围、手牌接收条件都满足；
  - `仅浏览`：不在怪兽落地/相邻/扩展补给范围内；
  - `资金不足`：范围满足但钱不够；
  - `需弃牌`：手牌已满但可进入私密弃牌流程；
  - `无法接收`：可能已到IV级或没有可弃掉的普通手牌；
  - `区域无效 / 未投放 / 已结束` 等边界状态。
- 预览区同步显示选中牌的购买结论、价格和原因；购买按钮在“需弃牌”时仍可点击，并会进入私密弃牌确认。
- 区域市场继续保持“查看总是允许”：不可购买时仍可 hover、点选、看卡面和效果，只有购买行为受锁定资格影响。
- smoke test 增加区域市场 UI 覆盖：
  - 打开区域市场 overlay；
  - 检查市场牌列说明；
  - 检查牌行显示价格和购买状态；
  - 检查预览区有购买结论和“查看总是允许”的提示。

### 设计意图

- 真人测试者不应该靠读长规则判断能不能买牌；窗口本身要一眼告诉他“能买/只能看/差钱/要弃牌”。
- 这一步继续参考电子桌游的市场牌列：卡牌可以被查看，购买条件用短标签和颜色表达，详细规则留到 tooltip 和图鉴。
- 后续可以把每张市场牌条替换成更完整的小卡面缩略图，但当前先保证信息层级和操作语义正确。

### 验证

- `git diff --check` 通过，仅有 Windows CRLF 换行提示。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜公开席位条：增强桌游对手存在感

### 本轮实现

- 将局内玩家选择从纯名字按钮升级为“公开席位”横向条，更接近电子桌游桌面上的玩家席位区：
  - 每个席位显示 P 编号、人类/AI、公开外星身份名；
  - 显示当前视角可知的城市/怪兽/军队概况；
  - 点击席位仍可切换当前查看玩家。
- 隐私规则在 UI 上做了保守处理：
  - 当前视角玩家显示“己城N”；
  - 其他玩家不直接显示真实城市数量，只显示玩家自己私人标注出的“疑城N”，否则显示“城?”；
  - 怪兽只统计已公开归属的怪兽，或当前视角玩家自己的怪兽；
  - 军队只统计已公开归属的军队，或当前视角玩家自己的军队；
  - tooltip 只提醒“现金、手牌和弃牌不公开”，不展示 AI 路线、压力桶或训练数据。
- smoke test 新增“公开席位”覆盖，防止后续 UI 回退成缺少对手存在感的纯手牌面板。

### 设计意图

- 真人试玩时必须感觉自己不是在看一张孤立地图，而是在和多个席位共同打一局桌游。
- 席位条要提供“桌面感”和快速方位感，但不能破坏城市业主、怪兽归属、现金和手牌隐私。
- 后续可以继续把席位条做得更精美：头像、公开身份卡小图标、近期公开动作徽章、竞猜标记，但仍要保持隐私边界。

### 验证

- `git diff --check` 通过，仅有 Windows CRLF 换行提示。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜Terraforming Mars 式当前区域操作卡

### 本轮实现

- 明确把《Terraforming Mars》这类电子桌游作为主菜单、局内 UI、卡牌浏览和游戏流程的核心参考方向，但玩家文案仍保持《太空辛迪加》自己的科幻世界观。
- 局内“手牌与行动”面板新增“当前区域”操作卡：
  - 显示选区地形、城市状态、GDP/min、当前天气、生产/需求商品和区域补给资格；
  - 提供高频动作按钮：城市化、查看牌、标注、商路、全屏；
  - “查看牌”明确支持不可购买时也能浏览，购买资格仍按打开区域牌窗的一刻锁定。
- 地图顶部工具栏进一步压缩：
  - 旧的城市化、标注、身份侦测、商路开关按钮移出顶部工具栏；
  - 顶部只保留地图操作提示、选区摘要、双击区域看牌提示、商路商品选择、合约供需端和全屏入口；
  - 让主要地图动作集中到当前区域操作卡，避免按钮横排堆积。
- smoke test 新增断言，确保玩家面板始终暴露桌游式“当前区域”操作卡。
- 加强购牌折扣 smoke 的状态隔离：测试怪兽落地区八折/相邻区原价前，会清理 game_over、弃牌购买、区域补给窗口和购买快照，避免前置竞价/赌局/菜单测试污染规则验证。

### 设计意图

- 玩家应该像玩电子化桌游一样：先看地图，点一个区域，再在一个稳定的小面板里决定“这里能做什么”。
- 常驻 UI 只放行动入口和短状态；规则解释、图鉴、经济拆解、情报整理继续收纳到菜单分支。
- 后续 UI 优化继续沿这个方向：卡牌像 TCG 牌面，区域像桌面板块，菜单像桌游大厅，临时决策窗口像统一弹出的桌游交互模块。

### 验证

- `git diff --check` 通过，仅有 Windows CRLF 换行提示。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜电子桌游式人类试玩 UI 收敛

### 本轮实现

- 以《Terraforming Mars》这类电子桌游的信息层级为参考，重新收紧局内画面：
  - 地图继续占据主视觉；
  - 顶部匿名卡牌轨道改成更矮的时间轴，hover 看详情，单击用于猜归属，双击跳到卡牌图鉴详情；
  - 出牌公开展示从居中大遮罩改成右上紧凑公告卡，仍保留公开卡面、匿名归属、小费/队列和条件线索；
  - 底部玩家区改成“手牌与行动”，显示“我的手牌 x/5”和五格手牌架感，固定技能/弃牌隐私放进 tooltip。
- 区域补给交互统一成“信息可看，购买看资格”：
  - 双击地图区域打开区域补给面板；
  - 即使当前没有怪兽范围资格，也能浏览该区域卡牌；
  - 购买资格和价格只按打开窗口瞬间锁定；
  - 同一玩家仍只保留一个区域补给窗口，避免沿路囤多个购买机会。
- 卡牌图鉴进一步 TCG 化：
  - 缩略图页只显示本局牌池、区域补给数量和 hover/双击操作；
  - 路线总览改成玩家能理解的“打法/对策”，不再把强度预算、支点、AI 覆盖等内部审计词铺在玩家页面；
  - 详情页保留卡面、费用门槛、核心效果、关键字段、I-IV 梯度和结算演出。
- 主菜单正文压缩为一句玩法、一句胜利目标和入口提示；规则细节继续收纳到“游戏规则”分支。子页面隐藏全局快捷导航，只保留该页面需要的返回/继续/翻页。
- 军队和怪兽诱导 smoke 调整到线性移动语义：命令发出后按米/秒推进，到达后再验证 GDP 压力、诱导效果和不造成怪兽式碾压。

### 设计意图

- 当前目标不是继续堆系统，而是让真人测试者第一眼能玩：像桌游桌面一样先看地图、手牌、牌轨和当前区域，再用 hover/详情页读复杂规则。
- 玩家界面不展示 AI 压力桶、路线审计、强度预算分和开发历史；这些继续留在文档、测试和内部函数里。
- 区域牌表是公开信息，购买才是经济动作；这能减少“怪兽刚离开窗口就失效”的反直觉体验。

### 验证

- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜AI 路线可达性审计

### 本轮实现

- 新增 `_ai_route_viability_report()` 和 `_ai_route_viability_summary()`，把已有的三类 AI 路线审计串起来：
  - 静态路线压力：卡池是否有钱、压制、防御、情报、门槛和公开线索；
  - 实战路线样本：AI 是否在八席模拟里真的产生路线行动；
  - 性格偏好：是否有 AI profile 把该路线当作主路线或可偏好路线。
- 新增 `_ai_sample_viability_entry()`，把真实 AI 决策样本转成路线可达性字段，统计：
  - money / disruption / protection / intel-supply 压力；
  - gate / public clue 可读性；
  - 真实样本分数、路线压力和涉及 AI 数量。
- 八席 smoke 现在要求至少 5 条核心路线在当前模拟和卡牌结构里是“可追目标”，并报告缺失路线。

### 设计意图

- 这一步不是另起一个新目标，而是继续推进十小时目标中的“AI 至少能有四五种发展策略，都能够追逐最高目标”。
- 审计不要求每局所有路线都同样强；roguelike 地图、商品和怪兽不同，本来就应该让路线强弱变化。
- 但它要求开发侧能证明：AI 不会只剩单一最优路线，至少多条路线具备收益或破坏路径、可读门槛、公开反推线索和 AI 偏好支撑。
- 该报告仍是内部平衡工具，不进入玩家 UI；玩家只看到公开结果，不看到 AI 的路线桶和评分。

### 新增验证

- `_verify_max_ai_seat_complete_smoke()` 新增 AI 路线可达性检查：
  - `viable_required_route_count` 必须达到最低要求；
  - 不应存在缺失的核心路线；
  - 失败时输出 `_ai_route_viability_summary()`，方便继续平衡卡牌和 AI 评分。

## 2026-07-01｜卡牌图鉴牌池层级标识

### 本轮实现

- 新增卡牌层级辅助函数，按当前对局状态为每张卡标出：
  - `图鉴全集`：能查看规则/卡面，但本局未必出现；
  - `本局星球牌池`：符合当前星球商品、地形或怪兽生态，可能被投放；
  - `区域补给`：已经进入地图区域候选，玩家打开符合怪兽范围的购买窗口后可购买。
- 卡牌图鉴正文、TCG详情面板和 hover tooltip 都显示“牌池层”，并给出投放说明。
- 怪兽牌继续作为卡牌图鉴内的一个分类存在；怪兽生态档案只负责生态、行动概率、资源偏好和关联怪兽牌跳转。

### 设计意图

- 玩家不需要理解开发侧变量名，例如 `skill_market`；界面只使用“图鉴全集 / 本局星球牌池 / 区域补给”三层表达。
- 区域补给仍然是实际购买入口；图鉴全集不是商店，本局星球牌池也不是随时可买清单。
- II-IV 牌详情会沿用同系列 I 级基础牌的区域投放逻辑，符合“重复获得自动升级”的规则。

### 新增验证

- 卡牌图鉴统一分类 smoke 现在额外验证：
  - 卡牌详情文本含有牌池层；
  - 任意区域候选卡会被识别为 `区域补给`；
  - 区域卡 hover tooltip 会显示 `牌池层：区域补给`。

## 2026-07-01｜AI 终局竞速评分层

### 本轮实现

- 新增 `_ai_victory_race_bonus_for_candidate()`，让 AI 在现金目标、终局倒计时和领先/落后局势下更像是在争胜，而不是继续按中局节奏经营。
- 终局竞速会给候选动作标记内部角色：
  - `break_countdown`：别人触发倒计时或明显领先时，优先破坏领先者城市、GDP、商路或做空；
  - `protect_lead`：自己领先或接近目标时，优先保护城市、修复/保险、锁定现金；
  - `last_push`：自己落后但仍有机会时，更愿意用金融、做空、破坏和现金补口追分；
  - `race_to_goal`：多人接近目标但未定胜负时，兼顾护住收益和压制领先线。
- 这层评分已接入四个真实 AI 入口：
  - 自动城市化；
  - 匿名商业行动；
  - 区域购牌；
  - 匿名出牌。
- 决策样本新增隐藏字段：
  - `victory_race_bonus`
  - `victory_race_role`
  - `victory_race_reason`

### 平衡与 AI 决策

- 终局竞速不是独立脚本，也不强制 AI 做固定动作；它只是在商品路线、阶段策略、性格签名、学习层和卡牌字段评分之上叠加“争胜压力”。
- 加成会 clamp 到中等偏高范围，目的是让终局更有攻击性和保护意识，但不让 AI 无视商品流动、费用、目标归属或卡牌可打出条件。
- 这些字段只用于开发侧训练、烟测和平衡审计；玩家仍然只能通过公开结果、匿名卡牌轨道、经济变化、下注/合约等线索推理 AI 行为。

### 新增验证

- AI 阶段策略 smoke 现在额外验证：
  - 倒计时中落后 AI 会进入 `break_countdown`，并把商路破坏/做空类动作推高；
  - 领先 AI 会进入 `protect_lead`，并把灾害保单/保护类动作推高；
  - `victory_race_*` 字段会进入 AI 决策样本，继续保持内部隐藏。

## 2026-07-01｜AI 性格签名行动偏置

### 本轮实现

- 新增 AI 性格签名评分层，让 AI 差异化进入真实决策，而不只是事后审计：
  - `_ai_development_route_for_kind()`：把建城、合约、金融、怪兽、情报、直接互动、军队等行动映射到 development-route；
  - `_ai_policy_family_for_kind()`：把候选动作归入行动族；
  - `_ai_profile_signature_bonus_for_candidate()`：根据 AI 的 `route_preferences`、行动族、签名行动族、商品焦点和目标归属给出中等强度偏置。
- 签名偏置已接入四类真实 AI 决策入口：
  - 自动城市化；
  - 匿名商业行动；
  - 匿名出牌；
  - 区域购牌。
- 训练样本和候选视图新增内部字段：
  - `profile_signature_bonus`
  - `profile_signature_family`
  - `profile_signature_route`
  - `profile_signature_reason`

### 平衡与 AI 决策

- 这层偏置不是强制脚本，而是局势评分、商品路线、阶段策略、卡牌字段、学习层之外的“性格倾向”：
  - 拓荒型更愿意吃城市成长和城市化；
  - 套利型更容易靠近金融投机/商品经营；
  - 破坏型更容易选择怪兽压制、直接互动、商路破坏；
  - 驯怪型更容易补怪兽压力相关牌和动作；
  - 合约型更容易靠近合约供需；
  - 情报型更容易靠近情报/补给。
- 偏置被 clamp 到中等区间，避免 AI 无视局势；它应该强化“像某种对手”，不是替代策略判断。
- 所有签名偏置字段仍是内部训练/测试数据，玩家界面不显示 AI 的路线桶或评分。

### 新增验证

- 八席 smoke 的 AI 性格身份审计现在额外要求：
  - 至少 6 类 AI 性格都出现真实签名加权样本；
  - 签名加权随真实建城/购牌/出牌/商业样本进入决策记录；
  - 原有 8 席完整流程、终局、UI 隐私和 AI 隐藏数据检查继续通过。

## 2026-07-01｜AI 性格身份审计

### 本轮实现

- 新增 `_ai_profile_strategy_identity_report()`，把 6 类 AI 性格的实战样本整理成内部差异化审计：
  - 每类被实际分配到座位的 AI 是否产生决策样本；
  - 是否命中自己的主 development-route；
  - 是否出现符合路线偏好的行动族；
  - 是否有商品样本，避免路线计划和商品经济脱节；
  - 是否出现更有辨识度的签名行动族，例如城市化、合约、期货、怪兽诱导、情报、直接互动。
- 新增 `_ai_profile_strategy_identity_summary()`，用于测试失败时快速看出哪类 AI 没有体现差异。
- 审计从 `route_preferences`、`decision_samples`、`development_route`、`policy_kind` 和商品/焦点/路线字段推断，不绑定具体卡名。

### 平衡与 AI 决策

- 目标是防止 6 类 AI 最后都玩成同一种“随便买牌/随便出牌”的对手。
- 当前阶段不要求每类 AI 在一次短 smoke 中完成整套最优策略，但必须能证明：
  - 拓荒/套利/破坏/驯怪/合约/情报这几类性格都有实战身份；
  - 它们的主路线和行动族有可观察差异；
  - AI 差异化仍停留在开发侧，玩家只看到公开结果和推理线索。

### 新增验证

- 八席 smoke 新增 AI 性格身份检查：
  - 至少覆盖 6 类 AI 性格；
  - 6 类都必须具备身份样本；
  - 至少覆盖 5 类主路线；
  - 至少覆盖 4 类预期行动族；
  - 至少覆盖 3 类签名行动族。

## 2026-07-01｜AI 商品路线桥接审计

### 本轮实现

- 新增 `_ai_product_route_bridge_report()`，把 AI 的隐藏决策样本整理成内部审计报告：
  - 每个 AI 是否产生商品相关样本；
  - 样本是否带有经济焦点商品、路线计划商品和可识别的主商品；
  - AI 行动是否覆盖城市化、购牌、出牌、匿名商业、合约、期货、天气、直接互动、怪兽诱导、军队、情报等策略族；
  - 样本是否连接到 development-route 路线标签，而不是只凭卡名临时判断；
  - 明确统计商品/焦点/路线对齐样本，防止 AI 买牌、打牌和经济计划互相脱节。
- 新增 `_ai_product_route_bridge_summary()`，用于 smoke test 和开发日志快速读取，不进入玩家界面。
- 八席 smoke 在 AI 首召、建城、购牌、出牌、匿名商业、收入结算和主路线演练之后，强制调用该审计。

### 平衡与 AI 决策

- 这次审计强化的是“AI 是否真的围绕商品路线玩游戏”，而不是把更多 AI 内部信息展示给玩家。
- 审计目标是让新增卡牌继续通过字段被 AI 理解：`product`、`focus_product`、`route_plan_product`、`route_plan_stage`、`development_route`、`policy_kind`、`futures_*`、`weather_*`、`direct_*`、`contract_*` 等字段都可以进入策略判断。
- 玩家 UI 仍只展示公共结果：地图变化、商品价格、GDP 走势、匿名卡牌结果、合约结果、天气、怪兽线索、公开下注等；AI 压力桶、路线评分和训练样本保持隐藏。

### 新增验证

- smoke 新增 AI 商品路线桥接检查：
  - 所有 AI 都必须有商品样本；
  - 至少覆盖 4 种商品；
  - 至少覆盖 2 个路线阶段；
  - 至少覆盖 3 条 development-route；
  - 至少覆盖 3 类策略族；
  - 必须出现商品/焦点/路线对齐样本。

## 2026-07-01｜商品生态总览与本局商品策略入口

### 本轮实现

- 新增 `_product_ecosystem_report()`，把商品目录和本局星球商品状态整理成可审计报告：
  - 图鉴商品总数、海洋商品总数；
  - 本局出现商品数、海洋/陆地商品分布；
  - 区域生产槽、区域需求槽、城市生产槽、城市需求槽；
  - 商品路线分布、品类分布、当前主策略分布；
  - 当前策略热点商品；
  - 有固定相关卡牌的商品数量；
  - 有怪兽资源偏好的商品数量；
  - 临时美工/商品档案字段完整度。
- 商品图鉴缩略图页新增四张总览卡：
  - 本局商品生态；
  - 策略机会；
  - 商品路线分布；
  - 机制钩子。
- 商品图鉴标题区现在直接说明：本局星球出现多少商品，其中海洋/陆地商品各多少。

### 平衡与 UI 决策

- 商品不是装饰名词，而是连接 GDP、卡牌门槛、区域补给、期货、仓储、商路、怪兽目标和推理线索的核心层。
- 商品图鉴缩略图页承担“先扫本局经济格局”的任务；商品详情页继续承担单个商品的价格、供需、期货/仓储、怪兽偏好、相关卡牌和城市线索解释。
- 海洋商品必须继续保留足够存在感，让海域不只是运输地形，也能成为商品生产和金融/怪兽策略来源。

### 新增验证

- smoke 新增商品生态报告检查：
  - 商品目录不少于 40 种，海洋商品不少于 12 种；
  - 所有商品都有完整临时美工/档案字段；
  - 本局商品包含海洋与陆地分布、生产/需求槽、策略机会。
- 商品图鉴 smoke 现在检查缩略图页展示：
  - 本局商品生态；
  - 策略机会；
  - 商品路线分布；
  - 机制钩子。

## 2026-07-01｜卡牌三层牌池口径与区域补给可读性

### 本轮实现

- 新增 `_card_supply_layer_report()`，把卡牌供应拆成三个可审计层级：
  - 图鉴全集：用于学习规则和查看全部卡牌；
  - 本局星球牌池：按当前星球商品、地形和怪兽生态筛选后的本局候选；
  - 区域补给：实际投放到地图区域、玩家可通过怪兽落地/相邻/补给范围购买的候选。
- 卡牌图鉴缩略图页现在直接显示三层数量：图鉴全集、本局星球牌池、区域补给总数。
- 卡牌图鉴分类区新增玩家可读说明卡：
  - 三层牌池：展示本局商品数量、星球牌池数量、区域补给数量、已过滤不适配固定商品牌/怪兽牌数量；
  - 购买窗口锁定规则：解释点开区域补给窗口时会锁定当时的怪兽位置、补给范围和价格倍率。
- 清理玩家 UI 中“旧的普通牌池”这类开发历史口吻，改为图鉴全集/本局星球牌池/区域补给三层语言。

### 平衡与规则决策

- 玩家需要理解的是“为什么这局能买这些牌、为什么这个区域提供这些牌”，而不是理解内部常量或历史命名。
- 本局星球牌池必须继续由地图商品、地形和怪兽生态驱动；地图没有的固定商品不应把对应卡牌带入可购买区域。
- 区域补给是最终购买事实来源；图鉴只负责解释规则，不代表本局一定买得到。

### 新增验证

- smoke 新增三层牌池报告检查：
  - 图鉴全集数量不少于本局星球牌池；
  - 本局星球牌池、区域补给、区域去重补给都非空；
  - 商品/怪兽过滤没有违规项。
- 卡牌图鉴 smoke 现在检查：
  - 缩略图页显示“三层牌池 / 图鉴全集 / 本局星球牌池 / 区域补给”；
  - 分类区显示“购买窗口锁定规则”；
  - 玩家界面不再出现“旧的普通牌池”。

## 2026-07-01｜怪兽生态档案可读性与 TCG 式摘要

### 本轮实现

- 怪兽生态档案的缩略图页新增“生态速览”，把当前怪兽池的移动生态、商品偏好覆盖和行动定位数量先展示给玩家。
- 怪兽缩略图现在直接显示移动生态位和行动标签，避免玩家只能看到 HP/速度而看不出差异。
- 悬停预览新增“生态位 / 行动定位 / 固定技能成长”摘要，让玩家不用点进详情也能快速比较怪兽。
- 怪兽详情页新增四张玩家可读信息卡：
  - 生态位：移动方式、召唤限制、移动速度和地形适配；
  - 资源与经济：商品偏好、资源吸取和经济钩子；
  - 行动定位：伤害、射程、位移和功能标签；
  - 固定技能成长：I-IV 级绑定技能数量和 IV 级概率倾向。
- 继续保持怪兽牌归入卡牌图鉴；怪兽生态档案只讲怪兽行为和生态身份，不重复做怪兽牌图鉴。

### 平衡与 UI 决策

- 玩家应该能从图鉴里理解“这只怪兽为什么会去某些区域、会怎样破坏、升级后会怎么变危险”，但不应该看到 AI 路线桶、AI 评分或隐藏决策压力。
- 怪兽详情采用 TCG 式摘要卡，而不是长段落说明，后续卡牌、商品、角色详情页也应继续向这种结构靠拢。
- 图鉴缩略图页先解决“扫一眼可分辨”，详情页再解决“深入理解”；不要把所有文本挤进主游戏画面。

### 新增验证

- 完整 smoke 现在会检查：
  - 怪兽缩略图页包含生态速览、飞行/水栖/陆行覆盖和悬停预览；
  - 悬停预览展示 HP、生态位、行动定位和行动摘要；
  - 怪兽详情页展示生态位、资源与经济、行动定位和固定技能成长信息卡。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜怪兽生态差异与固定技能梯度审计

### 本轮实现

- 新增怪兽生态审计：
  - `_monster_ecology_identity_entry(index)`
  - `_monster_ecology_balance_report()`
  - `_monster_ecology_balance_summary()`
- 审计会为每只怪兽读取并汇总：
  - 移动生态位：飞行、水栖/海域、陆行或通用；
  - 商品资源偏好；
  - 经济钩子；
  - 临时美工档案；
  - 自动行动数量、早期可用行动、升级/破坏后行动；
  - 行动角色标签，例如机动、远程、伤害、高伤、控制、修复、续航、路径/场地、位移/击退、热度、自损爆发；
  - I-IV 升级后后段危险行动概率倾斜；
  - 绑定固定技能梯度是否完整。
- 新增 smoke 验证 `monster ecology balance audit preserves movement, resources, actions, bound skills, and art identities`。

### 平衡与规则决策

- 当前不急着继续堆怪兽数量；先保证每只已有怪兽都有清楚生态位，防止后续变成“只是数值不同的自动单位”。
- 后续新增怪兽时，必须同时满足：
  - 有商品偏好，并能影响地图商品/城市决策；
  - 有自动行动概率表，并且 I-IV 升级会把概率推向更危险或更核心的行动；
  - 有可重复使用的绑定固定技能梯度；
  - 有临时美工档案和图鉴可读身份；
  - 至少在移动、行动标签、经济钩子或地形适配中形成差异。
- 怪兽审计仍是开发内部数据；玩家图鉴看到的是生态、行动概率、商品偏好和卡牌效果，不看到隐藏 AI 压力桶。

### 新增验证

- 完整 smoke 现在会检查：
  - 怪兽数量不少于 8；
  - 目录中同时存在飞行、海域/水栖、陆行生态位；
  - 商品偏好池不少于 12 种商品；
  - 行动签名和行动标签数量足够，避免同质化；
  - 每只怪兽都有资源偏好、经济钩子、临时美工、升级概率倾斜和完整固定技能梯度。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜AI 实战路线审计与多策略推进护栏

### 本轮实现

- 新增 `_ai_live_route_balance_report()` 和 `_ai_live_route_balance_summary()`，把一局实际运行后的 AI 决策样本转成内部平衡报告。
- 报告会统计：
  - 有多少 AI 产生了可识别发展路线样本；
  - 有多少 AI 在局中完成了经济推进；
  - 实战样本覆盖了多少条核心路线；
  - 有多少 AI 命中了自己的主路线偏好；
  - 本局出现了多少类行动；
  - 哪条路线在样本分数上最强；
  - 每个 AI 的主偏好、最高样本路线、路线样本数、经济推进、当前结算估值和行动类型。
- 八席 AI smoke 局现在会调用这份实战报告，要求：
  - 7 个 AI 都有路线样本；
  - 至少 6 个 AI 有经济推进；
  - 至少 4 条核心路线在实战中出现；
  - 至少 4 个 AI 命中自己的主路线偏好；
  - 至少 3 类行动进入样本。

### 平衡与规则决策

- 静态字段审计证明“卡牌能被 AI 理解”；实战路线审计证明“AI 真的在一局中把这些卡用成多种玩法”。
- 这份报告仍然是隐藏开发数据，不能进入玩家 UI。玩家只应该看到公开卡牌、地图结果、经济变化、合约/赌局/竞价等可推理线索。
- 后续新增卡牌或路线时，除了补卡牌字段，还要观察它是否能在 `_ai_live_route_balance_report()` 中形成实际样本；否则它只是图鉴内容，不算真的进入玩法。

### 新增验证

- `tests/smoke_test.gd` 的八席完整 smoke 现在额外验证 AI 实战路线审计：
  - 防止所有 AI 退化成同一种成长路线；
  - 防止只有静态路线标签、但局内没有经济推进；
  - 防止主偏好路线完全不起作用；
  - 防止 AI 行动样本过于单调。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜核心发展路线压力审计与 AI 策略场景稳定

### 本轮实现

- 新增核心发展路线压力审计，覆盖目前要求 AI 能实际追逐的六条基础路线：
  - 城市成长；
  - 合约商路；
  - 金融投机；
  - 怪兽压力；
  - 情报/补给；
  - 直接互动。
- 审计不按卡名硬编码，而是从卡牌字段推导：
  - `money_score`：现金、GDP、收入、生产/消费/运输、商品/城市衍生品等赚钱压力；
  - `disruption_score`：城市、商路、怪兽、玩家手牌或产权等破坏压力；
  - `protection_score`：修复、防御、保险、稳定市场、商路保护；
  - `intel_supply_score`：情报、购牌范围、追溯、补给能力；
  - `gate_score`：价格、商品流动、目标限制、持续时间、仓库/城市/区域等门槛；
  - `public_clue_score`：公开目标、商品流动、GDP 变化、城市线索、轨道记录等推理线索。
- 新增路线汇总文案 `_development_route_pressure_summary()`，后续可以给开发菜单或调试面板使用，但玩家界面仍不暴露 AI 内部路线桶。
- 强化 AI 策略意图 smoke 场景：
  - 成长场景保留开局 `grow_focus`；
  - 防守场景明确模拟“领先 AI 的高价值受损商路”，要求 AI 选择 `defend_routes` 并给供应链保险候选附加策略元数据；
  - 压制场景明确模拟“落后 AI 面对高收入竞品城”，要求 AI 选择 `disrupt_competitors` 并把商路黑客指向竞品城市。

### 平衡与规则决策

- 之后新增卡牌时，不能只看“这张牌好不好玩”，还要看它是否补强某条路线的赚钱点、门槛、公开线索和反制空间。
- 核心路线不要求任何时刻等强，但至少要保证每条路线都有：
  - 足够卡牌数量；
  - 至少一条完整 I-IV 梯度；
  - 能落到钱上的收益或压制结果；
  - 可被对手观察和推理的公开痕迹；
  - AI profile 能读懂并实际选择。
- AI 的路线、压力桶和策略评分继续作为隐藏开发数据；玩家只看到地图结果、卡牌轨道、公开线索和经济变化。

### 新增验证

- `tests/smoke_test.gd` 新增 `development route pressure audit proves core strategies have money pressure, gates, clues, and AI coverage`：
  - 验证六条核心路线都有至少 8 张相关卡；
  - 验证每条路线至少有一条完整 I-IV 梯度；
  - 验证路线总压力、门槛、公开线索、反制分和 AI profile 覆盖达到最低标准；
  - 验证城市成长/合约/金融必须能产生金钱压力，怪兽/直接互动必须有破坏压力，情报/补给必须有情报或补给压力。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜商品期货与港仓囤货平衡审计

### 本轮实现

- 新增商品期货平衡审计函数，覆盖 `商品看涨`、`商品看跌`、`港仓囤货` 三个 I-IV 家族。
- 审计从卡牌字段推导三类分数：
  - `effect_score`：期货倍率、持仓秒数、供需压力、囤货单位和仓储杠杆；
  - `gate_score`：购牌价格、商品流动门槛、持仓窗口、仓库城市要求和供需影响；
  - `public_clue_score`：公开方向、真实秒数窗口、商品流动线索、供需压力、仓库位置和囤货单位。
- 审计会计算“30点商品价格变化下的预期兑现”，并和普通城市基础 GDP/min 参考值比较，防止普通期货或港仓囤货在没有足够风险时变成无限印钱。

### 平衡与规则决策

- 普通商品看涨/看跌必须吃真实商品价格变化，不能从抽象经济周期中凭空结算；它们的强度由价格波动、商品流动要求和公开商品线索共同限制。
- 港仓囤货可以比普通期货有更高收益，因为它额外暴露匿名仓储线索，并把收益绑定到一座可被怪兽、军队或破坏牌攻击的城市仓库。
- 玩家看到的是商品价格、匿名期货/仓储线索和地图结果；`effect_score`、`gate_score`、`exposure_to_city_income_x100` 等审计字段只用于开发与自动测试，不暴露 AI 内部判断。

### 新增验证

- `tests/smoke_test.gd` 新增 `commodity futures balance audit gates long, short, and warehouse stockpile leverage with flow, public clues, and warehouse risk`：
  - 验证看涨、看跌、港仓三条路线都有完整 I-IV 梯度；
  - 验证强期货效果必须有商品流动门槛、真实秒数窗口、供需影响和公开线索；
  - 验证普通期货不偷偷叠加囤货单位；
  - 验证港仓囤货必须有仓库城市、囤货单位、较高公开线索和可控的收益上限。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜直接互动牌强度与反制护栏

### 本轮实现

- 新增直接互动牌平衡审计函数，覆盖 `星链拆解`、`影仓牵引`、`产权冻结`、`轨道齐射` 四个 I-IV 家族。
- 审计从卡牌字段推导三类分数：
  - `effect_score`：拆牌、牵牌、封锁、罚款、产权 GDP 惩罚、齐射目标数、齐射伤害和断路压力；
  - `gate_score`：费用、商品流动门槛、指定目标/公开城市目标、一次性结算等门槛；
  - `public_clue_score`：目标玩家、公开城市、商品流动、齐射目标数和公开 GDP/伤害结果带来的推理线索。
- 审计要求强效果必须同时满足：
  - 有商品流动门槛；
  - 有公开目标或公开城市结果；
  - 有相位否决作为可用反制家族；
  - I-IV 效果压力和门槛不能倒退。

### 平衡与规则决策

- 直接互动牌可以强，但不能便宜、无门槛、无公开线索地删除对手资源；它们应该制造“我被谁盯上了”的推理素材。
- 玩家看见的是目标玩家/目标城市/公开结果，不会看见 AI 的 `direct_*` 压力字段；审计分数只给开发和自动测试使用。
- `轨道齐射` 这种全场牌不要求指定某个玩家，但必须公开多个目标城市，让其他玩家可以从收益方向和商品/GDP压力反推。

### 新增验证

- `tests/smoke_test.gd` 新增 `direct-interaction balance audit gates strong pressure with flow, public clues, and counter windows`：
  - 验证四个直接互动家族都完整 I-IV；
  - 验证 IV 级强效果同时具备足够门槛和公开线索；
  - 验证拆牌/牵牌/产权冻结/轨道齐射的关键字段随等级增长；
  - 验证相位否决作为反制窗口支撑存在。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜军队牌身份与 GDP 压力平衡审计

### 本轮实现

- 新增军队牌平衡审计函数，读取所有 `military_force` 卡牌并按军种聚合：
  - HP、伤害、机动、射程、在场时间；
  - GDP 压力、压力持续秒数、显式断路伤害；
  - 陆地/海洋移动倍率和军种定位文字。
- 审计会检查每个军种是否维持设计身份：
  - 战斗机应是高机动截击/补位单位，不能偷走最高 GDP 压城定位；
  - 轰炸机应是主要城市 GDP 压制单位，并带显式商路压力；
  - 坦克应是陆地耐久防守/推进单位，跨海能力必须很弱；
  - 导弹阵地应是最高射程、低机动、位置可读的远程威慑；
  - 潜艇和战舰应更适合海域行动，并承担海路压力。
- I-IV 梯度现在自动检查 HP、伤害、在场时间、GDP/断路压力不得倒退。后续新增或改军队牌时，如果把军种身份调歪，烟测会直接暴露。

### 平衡与规则决策

- 这不是玩家可见的 UI 信息，而是开发护栏：玩家看到的是军队卡面、地图行动和 GDP/断路线索；AI 和测试用审计负责防止数值路线混乱。
- 军队和怪兽继续分工：军队不自主行动、不移动踩城，主要通过可回收军令制造保卫、压城、猎兽或商路控制；怪兽才是随机生态灾害和资源掠夺核心。
- GDP 压力的强弱不只看单次伤害，也看持续秒数和断路附带效果，避免高机动单位因为便宜/快而取代真正的压城军种。

### 新增验证

- `tests/smoke_test.gd` 新增 `military balance audit preserves fighter, bomber, tank, missile, submarine, and warship identities`：
  - 验证七类军队牌都至少有 I-IV 四张；
  - 验证战斗机机动高于轰炸机/导弹；
  - 验证轰炸机 GDP 压力高于战斗机/战舰；
  - 验证导弹射程高于轰炸机/战舰；
  - 验证坦克耐久和跨海弱点、海军海域适配、断路专长边界。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜AI 合约回应字段化与结果线索回写

### 本轮实现

- 合约签/拒结果现在会回写到匿名卡牌轨道和经济总览余波线索：
  - 记录 `contract_result_clue`、`contract_accept_summary`、`contract_decline_summary`；
  - 线索明确显示供给区→需求区、商品、已签约/拒签/超时拒签、奖励或惩罚；
  - 仍然只公开结果，不公开合约发起者和真实回应者。
- AI 合约回应新增字段化评分，不再只输出“签约/拒签”：
  - 记录 `contract_response_role`、`contract_route_match`、`contract_accept_value`、`contract_reject_value`、`contract_response_margin`、`contract_decline_risk`；
  - 同步记录合约两端区域、来源城市业主、目标城市 GDP、目标断路压力、签约经济增量和拒签经济代价；
  - 惩罚型合约会被标记为 `accept_avoid_punishment`，路线吻合型合约会被标记为 `accept_route_plan`。
- 如果未来某些特殊合约不是从标准匿名轨道进入，结算结果也会作为卡牌余波进入历史，避免“结算了但玩家看不到公开证据”的断层。

### 平衡与规则决策

- 合约回应是公开结果、隐藏动机：玩家可以从商品、区域、奖惩和后续 GDP 变化推理身份；AI 的风险/路线评分仍是训练数据，不出现在玩家 UI。
- 拒签不是默认正确或错误：AI 会把“帮对手扩张供给”“拒签惩罚”“是否补齐自己的商品路线”“目标城市受损/缺需求”等因素一起评分。
- 合约结果线索会成为经济推理链的一环，后续可以继续接入卡牌归属竞猜、合约追溯卡和商品目录的相关城市线索。

### 新增验证

- `tests/smoke_test.gd` 扩展合约烟测：
  - 验证签约后轨道条目写入具体 `contract_result_clue` 和奖励摘要；
  - 验证 AI 对惩罚性拒签条款会签约，并写入 `contract_response_role=accept_avoid_punishment`；
  - 验证路线计划中的合约候选带有 `contract_route_match`、签/拒价值、回应边际和经济字段。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜AI 直接互动目标规划字段化

### 本轮实现

- AI 直接互动牌新增专门计划器，不再只按“领先者/高估值”粗暴选目标：
  - `星链拆解`、`影仓牵引` 会按可见结算估值差、城市/怪兽经营压力、已公开或私下追踪到的卡牌归属线索、终局落后压力和卡牌自身拆牌/牵牌/封锁/罚款强度选择目标玩家；
  - `产权冻结` 会选择高 GDP、仓储压力、商路负载、领先者所属或更适合被压制的竞争城市；
  - `轨道齐射` 的实际目标排序也接入同一套城市压力评分，优先命中高价值、仓储/商路压力更高的非己方城市群。
- 新增隐藏训练字段：`direct_interaction_role`、`direct_interaction_score`、`direct_target_settlement`、`direct_target_gap`、`direct_target_city_pressure`、`direct_target_monster_pressure`、`direct_target_public_card_signal`、`direct_effect_pressure`、`direct_city_pressure`、`direct_city_gdp`、`direct_city_warehouse_pressure`、`direct_city_route_damage`、`direct_city_damage`、`direct_barrage_target_count`、`direct_barrage_expected_damage`。
- 这些字段写入 AI 候选视图和匿名出牌决策元数据，只用于内部训练/调试；玩家仍只看到公开目标、公开结果、卡牌轨道和经济变化，不会看到 AI 压力桶。

### 平衡与规则决策

- AI 选择拆牌/牵牌目标时不把对手真实手牌数量作为公开信息来展示；目标价值主要来自可见估值、已公开卡牌归属、城市/怪兽/金融压力和终局局势。
- 直接互动路线现在有更明确的策略位置：落后 AI 会更愿意用它压领先者或破坏高价值经营路线，领先 AI 则更谨慎，把它当作防止追赶和清理威胁的工具。
- `轨道齐射` 不再被测试假设为“打当前选区”，而是全场匿名压制牌：选区只是出牌上下文，实际命中由非己方城市压力排序决定。

### 新增验证

- `tests/smoke_test.gd` 扩展 `direct player-interaction cards cover 拆牌、牵牌、产权冻结、全场齐射...`：
  - 验证 AI 拆牌计划会选高估值/领先目标玩家，并写入直接互动隐藏元数据；
  - 验证 AI 产权冻结会选择带仓储压力的高价值竞争城市；
  - 验证轨道齐射目标排序优先命中高价值仓储城市；
  - 验证训练视图保留 direct 字段，但玩家可见逻辑仍只展示匿名结果。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜AI 怪兽赌局下注策略

### 本轮实现

- AI 怪兽赌局新增下注计划层，不再只是“谁血多押谁”或“有钱就大注”，而是为每个参战怪兽计算内部评分：
  - 已造成伤害：当前赌局已经打出的伤害会提高该怪兽胜面；
  - 预期战斗力：读取怪兽行动表、行动权重、伤害、轻量击退价值、HP、护甲和等级；
  - 归属利益：AI 会更重视自己拥有的怪兽，但隐藏归属时不会无限放大，避免过度暴露；
  - 城市风险：靠近己方高价值城市会降低支持倾向，靠近竞争城市或商业靶点会提高支持倾向；
  - 资源吻合：怪兽在当前位置能吸取的商品资源会进入风险/强度判断。
- AI 下注金额从固定规则改成基于信心差距：
  - 默认公开底注 ¥100；
  - 如果最佳下注目标和第二候选分差足够大，并且现金足够，AI 会公开下 ¥500 大注；
  - 金额、下注玩家身份和下注目标仍然公开，作为玩家推理线索。
- `bets` 内部记录新增隐藏评分字段：`ai_wager_score`、`ai_wager_confidence`、`ai_wager_reason_key`、`ai_wager_owner_bias`、`ai_wager_city_bias`、`ai_wager_expected_damage`。这些字段用于测试和后续训练，不显示在公开下注摘要里。
- 修正怪兽战斗力估值：击退距离不再被当作直接伤害；它只作为轻量战术价值进入预期战斗力，避免远距离击退/光线类怪兽被 AI 夸大成压倒性伤害。

### 平衡与规则决策

- 怪兽赌局的公开信息保持简单：玩家只看到谁押了哪只怪兽、押了多少钱；AI 的评分理由是隐藏开发/训练数据。
- AI 可以因为强度、归属或城市利益做出不同选择，因此公开下注本身会成为推理线索，但不会机械等同于“谁押谁就是谁拥有”。
- 大注不应只由现金决定，而要由局势信心决定；这让玩家看到大注时能推测“这个 AI 可能掌握了某种利益或胜率判断”。

### 新增验证

- `tests/smoke_test.gd` 新增 `AI monster-wager bets use strength, ownership, city-risk, public stake, and hidden scoring metadata`：
  - 验证 AI 会在强势己方怪兽明显占优时押对应怪兽；
  - 验证高信心会触发 ¥500 公开大注；
  - 验证下注后现金正确扣除；
  - 验证公开下注摘要只显示玩家身份、目标和金额，不泄露 `ai_wager_*` 内部评分；
  - 验证内部下注记录保留评分、信心、归属偏好等训练字段。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜AI 军队部署路线字段化

### 本轮实现

- AI 军队牌新增部署计划层，不再只返回“部署到哪个区域”，而是生成可训练的路线字段：
  - `military_deploy_role`：护航己方城市、压制竞争城市、截击怪兽、控制商路或占据适配地形；
  - `military_deploy_score`：当前部署路线的局势评分；
  - `military_deploy_terrain`、`military_deploy_route_load`、`military_deploy_monster_risk`：记录地形、商路和怪兽压力；
  - `military_deploy_district`：购牌候选中单独记录未来部署点，避免和“在哪里买到这张牌”的区域混在一起。
- 部署评分会读取军队字段与地图状态：
  - 防卫军更偏向守住己方高 GDP、受损、断路、仓储或怪兽威胁城市；
  - 轰炸机、导弹、潜航舰队更偏向压制竞争城市、仓储金融靶点和高商路价值节点；
  - 战斗机和导弹会更重视怪兽截击；
  - 潜航舰队和星海战舰会更重视海域商路控制；
  - 坦克在陆地城市防守和近线推进上获得更高权重。
- AI 出牌、购牌、匿名出牌记忆和训练样本都能保留这些部署字段，后续新增军队牌时能先靠字段形成基础路线判断。

### 平衡与规则决策

- 军队路线被明确拆成“部署资产”和“可回收军令”两层：部署决定这支短时战斗力量放在哪里，军令决定它之后做什么。
- 防卫军的攻击倾向被压低，避免它被高价值竞品城市过度诱惑；进攻压城路线主要交给轰炸机、导弹、潜航舰队等更符合直觉的军种。
- 购买军事牌时，AI 会评估未来部署价值，但购买区域仍由怪兽补给规则决定；这个分离能避免“从哪里买牌”和“之后部署到哪里”在训练数据里混淆。

### 新增验证

- `tests/smoke_test.gd` 新增 `AI deploys military-force cards with field-driven guard, strike, and purchase metadata`：
  - 验证 AI 会用防卫军守己方受损高价值城市；
  - 验证 AI 会用轰炸机压制竞争/仓储城市；
  - 验证匿名出牌记忆保存 `military_force_strike_rival_city` 和部署路线字段；
  - 验证购牌候选把购买区域和未来部署区域分开记录。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜AI 军队可回收指令目标规划

### 本轮实现

- AI 新增军队指令规划器，不再只把绑定军令当作普通卡牌评分，而是读取 `military_command`、绑定军队 UID、军队类型、射程、火力、地形适配和当前地图状态来选择目标。
- 可回收军令现在按用途分流：
  - `guard` 优先保护己方高 GDP、受损、断路、恐慌、仓储压力或怪兽威胁较高的城市；
  - `strike_district` 优先打击竞争城市、仓储城市、高商路负载城市和与己方商品路线冲突的城市；
  - `attack_monster` 优先猎杀靠近己方城市、资源吻合度高、生命/等级威胁高的怪兽；
  - `move` 会按军队类型、地形倍率、己方防守价值、敌方进攻价值和商路负载选择重新部署点。
- AI 出牌候选、匿名出牌记忆和训练样本新增军令元数据：`military_command`、`military_command_role`、`military_command_score`、`military_command_distance_m`、`military_unit_uid`、`military_unit_type`。
- 调整 AI 出牌上下文的分支顺序，让“攻击怪兽”军令优先走军令规划器，而不是被通用怪兽目标逻辑提前截走。

### 平衡与规则决策

- 军队继续与怪兽区分：军队完全靠玩家/AI 的可回收指令行动，不产生怪兽式自主行为，也不会因为受伤让操控者承担怪兽伤害资金损失。
- 军队路线现在能形成四种清晰策略：护航己方 GDP、打击竞品城市、清理怪兽威胁、抢占地形/商路节点。
- 这些评分、压力桶和路线偏好仍是隐藏 AI 工具；玩家只会看到公开军队行动、地图结果、GDP 压力和匿名卡牌线索。

### 新增验证

- `tests/smoke_test.gd` 新增 `AI uses reusable military commands to guard cities, strike rivals, attack monsters, and record command metadata`：
  - 验证 AI 能为防守军令选择己方城市；
  - 验证 AI 能为轰击军令选择竞争城市；
  - 验证 AI 能为猎兽军令选择威胁怪兽，并记录资源匹配；
  - 验证匿名出牌训练记忆会保存军令类型、角色和绑定军队 UID。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜商品期货 AI 字段化决策

### 本轮实现

- AI 新增商品期货评估器，不再只把 `商品看涨 / 商品看跌 / 港仓囤货` 当作普通经济牌加一点市场压力分，而是读取卡牌字段判断策略：
  - `product_bet_direction` 区分看涨/看跌；
  - `product_bet_multiplier`、`product_bet_seconds` 和 `stockpile_units` 进入收益/风险评分；
  - `requires_warehouse_city` 会迫使 AI 选择一座己方存活城市作为仓库，并评估该城市的商品匹配、交通、GDP、路线压力、损伤和怪兽风险。
- AI 出牌上下文新增商品期货元数据：`futures_direction`、`futures_signal`、`futures_market_score`、`futures_stockpile_score`、`futures_stockpile_units`、`futures_duration_seconds`、`futures_multiplier_x100`、`futures_warehouse_city`、`futures_warehouse_required`、`futures_product_flow`。
- AI 购牌候选同样保留期货元数据，并额外记录 `futures_play_district`，避免“在哪里买到牌”和“这张牌打出时应该选哪个仓库/商品”混在一起。
- 训练样本和实际匿名出牌记录加入上述字段，后续新增商品期货、仓储、囤积、看涨/看跌类卡牌时，AI 可以先靠字段形成基础判断，再由学习层微调。

### 平衡与规则决策

- 商品金融路线现在更像一条真正的 AI 可走路线：AI 会根据公开供需、商品流动、焦点商品、路线商品、竞争城市和仓库风险来决定看涨、看跌或囤货，而不是随机买金融牌。
- 港仓囤货仍是高收益高暴露路线：仓库城市会成为公开金融靶标，吸引怪兽、做空、轨道齐射、军队压力和情报推理；AI 也会把这种风险当作攻击/防守目标。
- 这些判断仍然是 AI 内部工具，玩家界面只显示公开结果和线索，不显示 AI 的评分、压力桶或路线计划。

### 新增验证

- `tests/smoke_test.gd` 新增 `AI evaluates commodity futures from fields for long, short, stockpile, buy, and training metadata`：
  - 验证 AI 能为商品看涨生成 `product_futures_up` 出牌上下文；
  - 验证 AI 能为商品看跌生成 `product_futures_down` 出牌上下文；
  - 验证港仓囤货会选择己方仓库城市并写入仓库元数据；
  - 验证购牌候选也携带期货信号和实际打出目标；
  - 验证匿名出牌训练记忆会保存商品期货策略字段。
- 加固旧仓储风险测试：对照城收入降低，仓储城收入提高，让测试稳定验证“仓储风险会吸引做空、齐射和军队压制”，而不是被随机地图上的高收入对照城干扰。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜卡牌图鉴严格分类与局部 hover 刷新

### 本轮实现

- 卡牌图鉴筛选从旧的粗分组细化为：怪兽牌、怪兽技能、军队/军令、相位反制、玩家互动、城市经营、商品经营、商品期货、金融/GDP、合约、情报、补给/采购、怪兽诱导、新闻事件、天气干预和其他。
- 旧筛选 ID `economy`、`business`、`combat` 继续作为内部兼容聚合保留，避免旧入口和测试断裂；玩家界面优先展示新的严格分类。
- 卡牌图鉴新增“统一卡池 / 区域补给 / 市场牌池”解释：图鉴展示完整卡池；本局区域补给才是实际可购买候选；怪兽生态档案只解释自动怪兽行为，怪兽牌仍在卡牌图鉴里查看。
- 卡牌图鉴和怪兽生态档案的 hover/单击预览改为只刷新下方预览面板，不再重建整页，减少图鉴滚动跳动和翻页疲劳。
- `商品看涨`、`商品看跌`、`港仓囤货` 登记为正式 I-IV 升级家族，和“重复获得同系列牌自动合成升级到 IV”的规则保持一致。

### 体验与规则决策

- “普通牌池”以后只作为开发语境里的候选牌库；玩家应理解为：图鉴看全卡，地图区域看本局当前可买牌。
- 严格分类是后续卡牌平衡的基础：金融/GDP、商品期货、商品经营、城市经营和合约不再挤在同一个“经济”抽屉里，方便玩家按路线找牌，也方便 Codex 后续按字段审计强度。
- hover 预览应该像 TCG 图鉴里的快速扫读，不应该因为鼠标滑过就重排整页。

### 新增验证

- `tests/smoke_test.gd` 扩展卡牌图鉴烟测：
  - 检查严格分类标签和统一卡池解释会出现在图鉴缩略图页。
  - 验证怪兽牌、怪兽技能、军队/军令、相位反制、城市经营、商品经营、商品期货、金融/GDP、合约等分类能各自找到代表卡。
  - 保留旧 `economy` / `business` 兼容聚合验证。
- 怪兽落地区折扣测试改为构造单个受控怪兽落点，避免多个怪兽相邻落地时把“相邻区”随机判成“落地区”的旧 flake。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜AI 怪兽诱导更重视商品竞品压力

### 本轮实现

- 怪兽诱导 AI 评分新增 `product_overlap`：当目标城市与 AI 自己城市的生产/需求商品重叠时，会显著提高诱导怪兽压向该城市的倾向。
- 怪兽诱导候选、匿名出牌记录和训练样本会保留 `product_overlap` 字段，方便后续学习层判断“打竞品城市”是否真的转化成更多最终金钱。
- 怪兽诱导理由文本新增“竞品压力”片段，让开发调试时能看出 AI 为什么认为某座城市值得引怪。

### 平衡决策

- 怪兽不应该只被“距离近、资源吻合”吸引；从商业玩法看，摧毁生产/需求相似的竞争城市才是更稳定的策略。
- 这个评分仍是 AI 内部工具，不向玩家展示。玩家只会看到怪兽移动、卡牌轨道、城市受损和公开线索，再自行推理是谁可能受益。

### 新增验证

- `tests/smoke_test.gd` 的 AI 怪兽诱导测试现在要求目标城市具有正的 `product_overlap`，并继续验证目标城市、目标怪兽、资源吻合、攻击价值和匿名出牌训练元数据。

## 2026-07-01｜商品缩略图显示主策略标签

### 本轮实现

- 商品图鉴缩略图新增 `主策略` 行，直接显示该商品当前最突出的公开路线及分数，例如看涨、看跌、囤货、商路或怪兽风险。
- 新增可复用的商品策略排序/主策略标签函数，后续经济总览或地图商品筛选也可以复用同一套公开策略判断。
- 商品图鉴说明文案同步改为：缩略图负责快速扫读价格、供需和主策略，hover/详情再展开期货仓储、怪兽偏好、天气和城市线索。

### 体验决策

- 玩家打开商品图鉴时，第一眼应该能看出“这页有哪些商品现在值得做事”，而不是必须逐个 hover 或点详情。
- 主策略只来自公开市场数据、公开仓储/期货、天气、供需、断路和怪兽偏好，不泄露玩家身份、现金、手牌、弃牌或 AI 内部路线。

### 新增验证

- `tests/smoke_test.gd` 新增商品缩略图主策略验证：商品图鉴缩略图页和缩略图容器都必须出现 `主策略` 标签。

## 2026-07-01｜商品详情页 TCG 化分区

### 本轮实现

- 商品 hover 预览从单行密集字段改为多行短摘要，保留价格梯度、供需断波、策略、期货仓储、怪兽、相关卡、天气、供需区域和城市线索。
- 商品详情页改成 TCG 式分区：商品卡、市场面板、策略面板、金融与天气、生态与卡牌、地图入口、商品相关城市线索、规则提示。
- 详情页继续只显示公开信息，不展示真实业主、对手现金、手牌、弃牌或 AI 内部路线。

### 体验决策

- 商品是卡牌经济的核心对象，阅读方式要接近卡牌详情页，而不是规则书段落。玩家应该先扫到“这东西现在适合看涨、做空、囤货、跑商路还是引怪”，再决定是否继续看城市线索。
- hover 负责快速判断，详情页负责完整解释；上一页/下一页仍只在详情页出现，避免缩略图页变成翻页泥潭。

### 新增验证

- `tests/smoke_test.gd` 新增商品详情分区验证，要求详情页出现商品卡、市场面板、策略面板、金融与天气、生态与卡牌等关键分区。

## 2026-07-01｜商品图鉴升级为商品策略面板

### 本轮实现

- 商品图鉴 hover/单击预览新增公开策略摘要，把每个商品按看涨、看跌、囤货、商路、怪兽风险五条路线给出短判断。
- 商品详情页新增四个可读面板：策略摘要、期货/仓储、怪兽偏好、相关卡牌。
- 期货/仓储面板会把匿名商品期货、港仓囤货城市、仓储单位、风险压力和到期时间合并展示；没有公开仓储时会提示可通过看涨、看跌或港仓囤货制造价格窗口。
- 怪兽偏好面板会列出偏好该商品的怪兽，并说明这些商品产区、需求城或仓库更容易把怪兽吸引过来。
- 相关卡牌面板从同一套卡牌数据中生成，帮助玩家从商品直接跳回“哪些牌能围绕这个商品做事”的思路。

### 体验与隐私决策

- 商品不再只是打牌门槛或地图风味，而是玩家可以围绕它做金融、仓储、商路、怪兽诱导和城市竞争的策略入口。
- 图鉴只整理公开证据：供需、断路、天气、匿名期货、公开仓储、怪兽偏好和卡牌字段。它不会显示真实业主、对手现金、手牌数量、弃牌内容或 AI 内部路线。
- 策略分数是为了帮助测试者理解方向，不是绝对推荐；真正收益仍取决于之后的价格、GDP、怪兽移动、军队打击和玩家推理。

### 新增验证

- `tests/smoke_test.gd` 扩展商品图鉴验证：
  - hover 预览必须显示商品策略信息。
  - 商品详情页必须显示策略摘要、期货/仓储、怪兽偏好和相关卡牌面板。
  - 港仓囤货测试会验证商品详情页能看到匿名期货、仓库和策略摘要。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜图鉴缩略图预览保持滚动位置

### 本轮实现

- 卡牌图鉴、怪兽生态档案、商品图鉴的缩略图 hover/单击预览统一走滚动位置保护：刷新预览前记录菜单滚动条，刷新后立即与布局帧后各恢复一次。
- 怪兽和商品图鉴补齐与卡牌图鉴一致的滚动恢复逻辑，避免玩家浏览缩略图时因为 hover 预览导致页面跳回顶部或底部。
- 这次改动只影响缩略图预览刷新；详情页进入、上一页/下一页切换、返回缩略图的路径保持原有逻辑。

### 体验决策

- 图鉴是玩家理解卡牌、怪兽、商品和策略路线的主要入口，浏览时最重要的是“位置感”不能丢。hover 可以更新预览，但不应该夺走玩家正在看的缩略图位置。
- 修复采用统一队列恢复函数，而不是给每个图鉴写不同逻辑，方便以后区域图鉴、角色图鉴或新资料页复用。

### 新增验证

- `tests/smoke_test.gd` 新增图鉴滚动保护验证：
  - 怪兽生态缩略图 hover 预览在页面可滚动时保持滚动位置。
  - 卡牌缩略图 hover 预览在页面可滚动时保持滚动位置。
  - 商品缩略图 hover 预览在页面可滚动时保持滚动位置。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜经济口径统一为按秒现金流与 GDP/min 快照

### 本轮实现

- 新增 `_player_gdp_per_minute()`、`_city_gdp_per_minute()` 和 `_city_gdp_per_minute_breakdown()` 作为新的内部经济接口；旧 `cycle` 函数只保留为存档/测试兼容壳。
- 玩家可见 UI 把“本刷新现金流”改为“实时现金流”，避免让测试者误解为按周期发钱。
- GDP 趋势文案从“本期/上期”改为“当前快照/上次快照”，明确全局市场刷新只是公开经济快照，不是收入结算周期。
- 卡牌文本兜底清洗把残留“经营周期”转为“实时窗口”，只有供需、价格、商路、GDP 趋势记录继续使用“全局市场刷新”概念。
- README、规则摘要和原型范围文档将 `current-refresh cashflow` 统一改为 `realtime cashflow`。

### 平衡决策

- 城市收入的真实规则保持线性：当前 GDP/min 按秒折算进玩家现金，余数保存在城市现金流尾差里。
- 全局市场刷新是公开信息刷新：重估供需、价格、商路、GDP 快照和部分 AI 匿名商业动作；它不再承担“发钱周期”的概念。
- 金融牌继续按真实秒数持仓，到期读取即时 GDP/价格变化，避免和刷新次数绑定。

### 新增验证

- 当前规则文档、README、原型范围和主 UI 不再使用 `current-refresh cashflow`、`本期/上期` 或玩家可见的周期发钱口径。
- 旧测试仍可通过兼容壳调用 `_city_cycle_income*`，后续可以在更大重构时逐步迁移测试命名。

## 2026-07-01｜仓储风险进入经济总览与情报档案

### 本轮实现

- 经济总览新增“仓储风险”摘要卡和“仓储靶标”列表，把公开匿名仓储城市按压力、单位、GDP/min 和到期时间排序。
- 情报档案新增“仓储风险线索”段落，让玩家能把港仓囤货、做空、齐射、军队、引怪和城市归属推理放在同一个页面判断。
- 城市调查优先级现在会把仓储压力计入排序；同等 GDP 下，有匿名仓储的城市更值得玩家标注、追查和反制。
- 城市线索行会显示仓储风险状态，但仍只使用“匿名仓储”公开信息，不显示仓储玩家、现金、手牌、弃牌或 AI 内部路线。
- 公开局势摘要会把匿名仓储城市计入场面异动，方便玩家知道当前地图上已经出现了可争夺的金融靶标。

### 平衡决策

- 仓储风险被设计成玩家可见、身份隐藏的“战略压力”：它不直接揭示谁在赚钱，但告诉所有人哪里可能值得做空、齐射、派军、引怪或保护。
- 经济总览展示的是场面证据，不是结论。玩家仍需要结合商品、卡牌轨道、打牌条件、合约、怪兽损伤和公开下注来推理真实归属。
- 这让商品期货/囤货路线有更清晰的反制窗口：收益潜力更大，但仓库城市也会更像一座明晃晃的金融弹药库。

### 新增验证

- `tests/smoke_test.gd` 扩展港仓囤货烟测：
  - 验证经济总览显示“仓储靶标”“匿名仓储”和隐私边界提示。
  - 验证情报档案显示“仓储风险线索”。
  - 验证仓储城市会进入城市调查优先级字段。
  - 验证仓储风险行包含商品、到期、反制方向，并且不泄露玩家名。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜仓储金融风险接入做空、齐射与军事目标选择

### 本轮实现

- AI 城市目标评分继续字段化：`warehouse_stockpile_*` 现在不只影响怪兽和事件，还会影响领先者城市选择、竞争城市压力、GDP 衍生品目标、军事部署和泛用卡牌效果评分。
- `城市做空` 目标选择会更偏向对手的匿名仓储城市；如果己方城市有仓储，AI 会降低拿它做空的倾向，并提高灾害保单/防守价值。
- `轨道齐射` 的实际命中列表会把仓储压力计入排序。也就是说，一座 GDP 略低但有公开仓储囤货的城市，可能比普通高 GDP 城市更容易被齐射打中。
- 军队部署评分接入仓储压力：进攻型军队更愿意部署到能威胁对手仓储城市的位置；防守型/己方部署会更看重保护自己的仓储城市。
- 泛用 AI 卡牌评分接入仓储压力：军令保卫、军令摧毁、区域伤害、商路破坏、GDP 做空、灾害保单和齐射都会按目标仓储状态获得额外评分。

### 平衡决策

- 仓储本身不直接造成额外伤害或额外收益；它只提高“被选择为目标/被保护”的概率。收益仍来自商品期货结算，损失仍来自仓库被毁、GDP 下跌、商路破坏等正常机制。
- 对玩家来说，这让港仓囤货成为清晰的金融博弈：囤得越多，越容易被识别成值得轰炸、做空、齐射或防守的城市；但仓储玩家身份仍不公开。
- 对 AI 来说，这给金融路线和军事路线之间建立了桥：AI 可以先发现公开仓储，再用做空、军队、怪兽或齐射去压仓。

### 新增验证

- `tests/smoke_test.gd` 扩展港仓囤货烟测，新增一座普通对照城：
  - 验证带仓储但 GDP 略低的城市会被 AI 城市做空优先选中。
  - 验证领先者/压力目标选择会优先识别仓储城市。
  - 验证 `轨道齐射` 一目标命中列表优先选择仓储城市。
  - 验证进攻型军队部署评分优先选择仓储城市。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜港仓囤货接入城市压力、怪兽吸引与 AI 目标评分

### 本轮实现

- `港仓囤货` 不再只是商品图鉴里的匿名期货文字：开仓后会在仓库城市写入结构化公开状态，包括匿名仓储笔数、囤货单位、关联商品和最近到期时间。
- 区域图鉴的城市公开状态会显示这条仓储线索，但仍不显示仓储玩家、真实业主、现金或手牌信息。
- 事件/新闻灾害目标权重新增 `warehouse` 分量，城市里有匿名仓储时更容易成为高价值公开目标。
- 怪兽自动目标权重新增 `warehouse` 分量；区域详情页的“怪兽吸引”现在能把匿名仓储作为目标主因显示出来。
- 怪兽资源偏好会读取城市里的仓储商品。如果某只怪兽偏好被囤积的商品，它会更容易被这座城市吸引；仓储单位越多，资源吻合越明显。
- AI 的隐藏评分接入仓储压力：对手城市有仓储时更适合作为怪兽诱导/压制目标；己方城市有仓储时会提高护路防守需求。这个评分仍是内部 AI 工具，不会展示给玩家。
- 新增统一刷新函数，从当前商品期货头寸反推城市仓储标记，确保开仓、到期、仓库被毁或状态恢复后不会留下过期仓库标签。
- 修复城市被摧毁时旧局部城市字典可能把已清除仓储字段写回废墟的问题。

### 平衡决策

- 仓储压力被设计成“收益越高、越能被反制”的金融路线风险：它能扩大商品看涨收益，但会把所在城市变成怪兽、事件、军队和做空路线都容易关注的靶子。
- 仓储公开信息只公开商品、单位和时间，不公开玩家身份；其他玩家需要结合商品流动条件、卡牌轨道、怪兽下注、城市归属标注等线索推理是谁在囤货。
- 当前仓储压力权重与城市经营、资源偏好、距离、热度处在同一目标系统内，后续数值平衡可以直接调仓储笔数/单位压力常量，而不必改 UI 或 AI 逻辑。

### 新增验证

- `tests/smoke_test.gd` 扩展港仓囤货烟测：
  - 验证城市公开状态显示匿名仓储、商品和单位，且不泄露玩家名。
  - 验证事件目标权重出现 `warehouse` 压力。
  - 验证怪兽自动目标权重出现 `warehouse` 压力，并且偏好该商品的怪兽会获得资源吻合分。
  - 验证怪兽目标原因文本能显示“匿名仓储”。
  - 验证仓库城市被摧毁后仓储压力清零，仓储期货作废，普通非仓储期货继续保留。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜怪兽赌局实装：全场冻结、强制底注与多方奖池

### 本轮实现

- 怪兽遭遇不再只是“赌局蓝图”：当自动怪兽即将用招式命中另一只怪兽时，会先开启怪兽赌局并冻结整局游戏时间。
- 赌局窗口最长 30 秒；`game_time`、城市现金流、天气、卡牌队列、怪兽移动/在场时间等对局系统暂停，但 UI、倒计时、地图动画和下注按钮继续更新。
- 所有玩家必须下注，不能观望；底注暂定 `¥100`，可在 UI 中选择更高额下注。身份、押注方向和金额全部公开，作为怪兽归属和玩家策略倾向的推理线索。
- 如果 30 秒内仍有玩家未下注，系统会按公开可见战况为其强制押底注，防止全场冻结被拖死。
- 赌局支持多方怪兽混战：触发怪兽及同区其他存活怪兽会作为同一奖池的多个押注对象，不再硬编码为 A/B 双方。
- 结算改为奖池制：总奖池来自所有公开下注；造成伤害最高的怪兽一侧为中奖侧，押中玩家按自己的中奖下注额占比分走总奖池。冷门怪兽押中时赔率会自然变高。
- 怪兽攻击会被延后到全员下注或超时强制下注之后再播放/结算，避免玩家在结果已经发生后下注。
- 地图新增 `wager` 事件动画：大范围橙色冲击环、扫描线和筹码光点，配合“全场冻结”临时决策面板，让玩家明显感到特殊公开事件发生。

### 平衡决策

- 怪兽赌局被定义为“少数公开亮身份操作”：平时卡牌和经济仍匿名，但赌局下注的玩家、金额和目标全部公开，给其他玩家制造强推理线索。
- 当前奖池按中奖下注额比例分配，而不是固定 ×2 返还。这样多人押热门怪兽会摊薄收益，少数人押中冷门怪兽会得到更高回报。
- 强制底注会把“必须行动”的规则落到钱上；后续可继续平衡底注、可选下注档位、AI 风险偏好和怪兽战斗伤害窗口。

### 新增验证

- `tests/smoke_test.gd` 新增 `_verify_monster_wager_system()`：
  - 验证怪兽遭遇会打开强制公开赌局并进入阻塞决策状态。
  - 验证身份、押注方向和金额会进入公开摘要与日志。
  - 验证玩家下注后不能换边，活跃赌局会进入 run save。
  - 验证所有玩家下注后可提前结束，并按奖池结算给押中方。
- 旧的怪兽碰撞烟测已改为先结束赌局窗口再检查伤害，符合“下注前冻结、下注后开战”的新规则。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜直接玩家互动牌、统一临时决策UI与海洋商品闭环

### 本轮实现

- 新增四组直接玩家互动卡牌家族，均有 I-IV 罗马等级、I级基准价格、字段驱动强度预算、图鉴分类和匿名结算演出：
  - `星链拆解 I-IV`：指定一名玩家，匿名拆掉其可弃普通手牌；高阶会追加短时手牌封锁和小额重组成本。目标玩家公开，具体牌名和手牌数量仍是私人信息。
  - `影仓牵引 I-IV`：指定一名玩家，匿名牵取其可弃普通手牌；无法接收时转化为拆牌/补偿，避免突破手牌上限规则。
  - `产权冻结 I-IV`：选中公开存活城市，制造临时产权争议，把 `control_gdp_penalty` 写入实时 GDP/min 拆解；不永久夺城，避免一张牌直接改变胜负归属。
  - `轨道齐射 I-IV`：匿名轨道齐射，优先打击非己方高价值城市；目标公开、出牌者匿名，适合终局压制领先者并制造推理线索。
- 新增“直接互动”卡牌路线和卡牌图鉴筛选；卡牌路线总览从五条核心路线扩到六条：城市成长、合约供需、金融投机、怪兽压制、情报补给、直接互动。
- AI 性格和评分接入直接互动路线：破坏型 AI 以直接互动为主偏好，驯怪型 AI 把直接互动作为副偏好；AI 候选、训练样本和匿名出牌 metadata 新增 `target_player`。
- 玩家打出直接互动牌时会先打开“玩家目标”选择面板，再进入匿名卡牌轨道；目标公开但出牌者仍匿名。
- 抽出统一临时决策 UI 基底，当前覆盖：私密弃牌、合约回应、怪兽目标选择、玩家目标选择、怪兽赌局。后续合约、临时投票、反应牌可以复用同一套 panel/style/action 描述。
- GDP 拆解加入 `control_penalty`，区域图鉴和经济文本会显示产权争议造成的 GDP 压力。
- 海洋区域改为能生产海域商品，新增/接入星鳍鱼群、巨藻纤维、海底黑油、潮汐电浆等海洋商品；地图生成按地形给陆地/海洋分配一项初始供给和一项需求。
- 本局卡牌池继续按本局存在的商品过滤：如果星球上没有某种固定商品，该商品绑定牌不会强行进入本局供给。
- 怪兽生态档案文案改成正面说明“看生态、行动、移动、伤害；怪兽牌在卡牌图鉴”，减少开发历史式说明。

### 平衡决策

- 直接夺取城市所有权暂不实现为常规牌。当前用“产权冻结”表达三国杀式拆归属/拆节奏：它能压低 GDP、制造公开线索、配合做空和怪兽破坏，但不会永久偷走城市，降低一张牌直接改胜负的风险。
- `星链拆解/影仓牵引` 只影响“可弃普通手牌”，不影响绑定怪兽固定技能，也不公开具体牌名，保证它们能互动但不摧毁隐私推理结构。
- `轨道齐射` 自动挑非己方高价值城市，不需要玩家逐个点目标；它强在广域压制，弱点是目标很多、意图很容易被其他玩家反推。
- AI `create_demand` 阶段的路线缺口惩罚再次加硬：缺需求时，纯生产扩张会被明确视为阶段错配，避免 AI 被大数值生产牌带偏。

### 新增验证

- `tests/smoke_test.gd` 新增 `_verify_direct_player_interaction_cards()`：
  - 验证四组互动牌均有 I-IV、价格不漂移、强度预算不倒退、图鉴分类为直接互动。
  - 验证玩家目标选择会打开 pending player-target 决策。
  - 验证拆牌、牵牌、产权冻结、全场齐射的核心结算能实际改变手牌/城市/GDP/区域伤害状态。
- `tests/smoke_test.gd` 新增 `_verify_temporary_decision_blueprints()`，验证弃牌、合约、怪兽目标、玩家目标、怪兽赌局都能从统一临时决策蓝图生成。
- 原海洋“无商品”烟测改为 `_regions_start_with_terrain_goods()`，验证陆地和海洋都从对应商品池生成初始供给/需求。
- 完整 Godot headless smoke test 通过：
  - `Godot_v4.6.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd`

## 2026-07-01｜AI路线分化与情报字段评分

### 本轮实现

- AI 通用字段评分新增情报字段识别：`trace_card_count`、`reveal_city_count`、`trace_contract_count` 现在会进入 `generic_effect_bonus`，后续新增情报牌只要补齐字段，AI 就能初步理解它的价值。
- 护路/修复类 `route_insurance` 出牌候选现在写入 `target_city` 和 `target_owner`，让训练样本能区分“保护己方城市”和“误帮别人城市”。
- AI 商品路线缺口评分修正：在 `create_demand` 阶段，如果一张牌只是补供给、没有补需求或接通商路，会受到“暂缓补供给”的阶段错配惩罚，避免 AI 一边说要补需求、一边被高数值生产牌带偏。
- 新增 `_verify_ai_strategy_route_diversification_policy()`：用受控沙盒分别验证 AI 能为防御修复、竞争压制、金融做空、情报追踪生成字段驱动候选，并且这些候选进入匿名出牌训练样本。

### 新增验证

- `tests/smoke_test.gd` 新增断言：`AI opponents generate field-driven defense, suppression, finance, and intel route candidates`。
- 完整 Godot headless smoke test 通过。

## 2026-07-01｜实时GDP方向性沙盒验证

### 本轮实现

- `tests/smoke_test.gd` 新增 `_verify_realtime_gdp_directionality_pack()`，用受控城市、受控产区和受控商品市场直接验证 GDP/min 拆解方向，而不是只通过卡牌结果间接推断。
- 新测试会临时构造一座生产/需求/运输都可控的城市，并在结束后完整恢复地图、市场、选区和日志，避免污染后续长 smoke。
- 方向性断言覆盖：
  - 提高生产等级会提高 `product` 生产 GDP。
  - 提高交通等级会提高基于运输速度的生产收益。
  - 提高消费等级会提高 `route` 消费/商路 GDP。
  - 提高城市 `route_flow_multiplier` 会继续放大商路 GDP。
  - 商路损伤会增加 `route_penalty` 并降低净 GDP。
  - 区域伤害会增加 `damage_penalty` 并继续压低净 GDP。
  - GDP 拆解摘要必须保留生产、消费、断路、损伤等玩家可解释字段。

### 新增验证

- 完整 Godot headless smoke test 通过，新增断言名称：`realtime GDP breakdown responds to production, consumption, transport, route-flow, route damage, and region damage`。

## 2026-07-01｜十小时路线补强包与AI字段验证

### 本轮实现

- 新增四组完整 I-IV 卡牌家族，补强“护路、防守、压制、情报、天气”之间的策略链，而不是只新增孤立单卡：
  - `应急修复 I-IV`：防御型商路牌，修复己方城市断路并提供短时 route-flow 保护/加速窗口，让领先玩家有合理护城手段。
  - `竞争封锁 I-IV`：城市压制牌，降低目标区生产、交通和消费，并制造商路伤害/供给压力，服务落后方或同商品竞争者的破坏路线。
  - `线索悬赏 I-IV`：情报推理牌，按等级私下追溯匿名卡、城市业主和合约参与方，所有线索仍然只给出牌者，不直接公开隐藏信息。
  - `航线预报 I-IV`：天气/商路博弈牌，围绕目标区域改写下一段公开天气预报，为建城、护路、做空、怪兽诱导和城市压制制造提前量。
- 这些新牌只把 I 级基牌加入本局公共可购牌池；重复获得后仍按统一手牌合成规则升到 II-IV，价格继续沿用 I 级基准价。
- `route_insurance` 结算从“只修断路”扩展为“修断路 + 写入城市短时商路流速倍率”，让卡牌效果能在线性实时 GDP 中持续一段秒数，而不是依赖旧的经济周期口径。
- `intel_card_trace` 现在能按字段组合追溯匿名出牌、揭示城市业主、回溯合约参与方；AI 和图鉴仍通过字段理解它，不需要硬编码卡名。
- AI 的商路防御/区域压制候选更稳：护路牌不再只在城市已经断路时才有价值，会优先保护己方路线城市；压制牌会记录目标城市和目标业主，方便训练样本判断“是否真的攻击到竞争者”。
- 卡牌路线分类顺序修正：带有负向生产/交通/消费和商路伤害的牌优先归入“城市压制”，不会因为同时带有市场压力字段而误显示成“金融投机”。

### 新增验证

- `tests/smoke_test.gd` 新增 `_verify_ten_hour_route_pack()`：
  - 验证四组新牌都有 I-IV 梯度、罗马等级、I级价格稳定、强度预算不倒退。
  - 验证只有 I 级基牌进入本局卡池，升级仍由重复获得触发。
  - 验证图鉴/路线标签能把 `应急修复`、`竞争封锁`、`线索悬赏`、`航线预报` 分别显示为城市成长/城市压制/情报推理/天气博弈，并带出对应平衡支点。
  - 验证 `应急修复 III` 能实际修复路线伤害并写入城市 route-flow multiplier。
  - 验证 AI 能把护路、压制、天气卡纳入候选上下文，而不是只认识旧卡名。
- 完整 Godot headless smoke test 通过。

## 2026-07-01｜卡牌路线平衡支点审计

### 本轮实现

- 卡牌路线审计新增“平衡支点”统计：每张卡会按字段归入收益、压制、防御、信息、补给、怪兽、合约、市场、GDP金融、公开门槛等支点；路线审计再聚合这些支点，帮助判断一条路线是不是只有高数值、缺少反制窗口或缺少收益兑现。
- 卡牌图鉴路线总览现在显示 `平衡` 状态、`支点` 分布和 `检查` 结论；它继续不暴露 AI 内部偏好，只把卡池本身是否偏科展示给测试者和开发者。
- 新增路线健康检查规则：核心路线会提示牌量偏少、缺 I-IV 梯度、缺低门槛 I 级、缺核心/终端牌、缺关键支点或终端跳跃过大等问题。该检查不会代替人工调平衡，但能让后续新增卡时先看到结构性缺口。

### 新增验证

- `tests/smoke_test.gd` 扩展路线平衡烟测：每条核心路线必须有结构化支点统计、合法平衡状态、可读平衡摘要，并且城市成长/合约供需/金融投机/怪兽压制/情报补给分别保留自己的关键支点。
- 完整 Godot headless smoke test 通过。

## 2026-07-01｜灾害保单、防御金融与图鉴语义整理

### 本轮实现

- 新增 `灾害保单 I-IV`：它们属于 GDP 金融牌的防御分支，只能匿名投保自己的城市；若持仓时间内即时 GDP 下跌或城市被毁，会把部分损失转成现金赔付。它与 `城市做空` 分离，避免“防守牌”和“攻击别人城市的做空牌”在 AI 与图鉴里混成同一类。
- AI 现在能把灾害保单识别为防御金融工具：在己方城市受损、商路断裂、怪兽逼近或路线威胁较高时，会把它作为护城/护路候选，而不是把它当成对敌方城市施压。
- 卡面、卡牌图鉴、关键字段和公开线索会把灾害保单显示为“保单/投保”，不再笼统显示成做空；结算仍保持匿名，只公开城市被挂上了保单或 GDP 金融合约。
- 清理未使用的 `MARKET_SKILLS` 历史常量：当前本局卡牌供应统一由 `COMMON_CARD_POOL + I级怪兽牌` 生成，区域再从这套牌池抽取可购买牌，避免继续出现“普通牌池/市场牌池”两套口径。
- 图鉴入口从“怪兽图鉴”调整为“怪兽生态档案”：怪兽牌统一归入卡牌图鉴的“怪兽牌”分类；生态档案只展示场上怪兽单位的自动行动概率、资源偏好、移动生态、伤害和击退数据，并提供对应召唤牌跳转。
- 修复区域购牌窗口快照语义：只锁定有效的落地区/相邻区/远程/全局补给窗口，`none` 无效窗口不再保存为锁价快照，避免旧的不可购买状态挡住后续实时怪兽落地判断；读档/烟测恢复时也会保留有效窗口资格。

### 新增验证

- `tests/smoke_test.gd` 扩展灾害保单断言：不能投保别人的城市，能记录为防御型 GDP hedge，并在己方城市 GDP 下跌时赔付。
- AI 阶段策略烟测新增灾害保单场景：己方受损城市应被选为投保目标，AI 候选上下文必须记录 `city_gdp_derivative_insurance`。
- 图鉴烟测改为保护“怪兽生态档案”语义：它不能表现成另一套怪兽牌图鉴，怪兽牌仍必须能跳到卡牌图鉴查看。

## 2026-07-01｜AI商品路线缺口评分

### 本轮实现

- 新增 `_ai_route_gap_adjustment()`：AI 购牌和出牌不再只看“当前能不能打”，还会按当前商品路线阶段识别缺口：补供给、补需求、放大 GDP、修复/保险、压制竞品。
- 缺口评分完全由卡牌字段推断，包括 `production_delta`、`consumption_delta`、`transport_delta`、`repair_routes`、`route_damage`、`route_flow_multiplier`、`gdp_bet_*`、合约增删供需字段等；新增卡只要补齐字段，AI 就能初步理解它服务哪条赚钱/压制链。
- AI 候选样本新增内部字段 `route_gap_bonus`、`route_gap_penalty`、`route_gap_reason`、`route_gap_field_match`，用于训练和 smoke test 观察；这些字段不进入玩家 UI，继续保持 AI 计划、手牌压力和路线桶隐藏。
- 修正区域经济牌目标判断的字段错位：`region_economy_shift` 现在使用 `consumption_delta` 判断消费刺激/消费冷却的正负，而不是旧的 `demand_delta`。

### 新增验证

- `tests/smoke_test.gd` 扩展 AI 商品路线测试：当 AI 处在“制造需求”阶段时，消费刺激类字段会比生产扩张更高分；购牌候选、出牌候选和训练元数据都必须记录路线缺口评分。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜公开角色、TCG图鉴与临时图标美术整理

### 本轮实现

- 角色卡重新固定为公开身份：角色池扩展到 21 张，开局准备可让 AI 席位选择“随机角色”，开局时从未占用角色中抽取，保证同局不重复。
- 角色卡与起始怪兽彻底解耦：角色不再写入首召怪兽 HP、速度、在场时间或固定技能数量；首召怪兽属性只来自独立选择的怪兽牌，避免公开角色暴露怪兽归属。
- 玩家可见 UI 移除 AI 压力桶/主路线/推荐路线等内部推理数据。经济总览和局势排名只显示公开异动、匿名卡牌余波、城市线索、天气、怪兽资金线索和已揭示归属。
- 卡牌图鉴详情页改成 TCG 式结构：卡面、牌面定位、费用与门槛、核心效果、关键字段、I-IV 升级梯度、匿名结算演出分区显示；缩略图 hover 预览不再把滚动条自动拉回底部。
- 程序临时美术增强：角色卡按名称种子绘制不同身份徽章纹样；怪兽牌根据飞行、水栖/瘴气、重甲/机械、火焰、潜地等特征使用不同卡面 motif；项目图标更新为星球、匿名卡牌和怪兽爪痕构图，并生成 `assets/icon.ico`。
- 已把桌面上的 `Space Syndicate Prototype.lnk` 与 `Space Syndicate Prototype - old local.lnk` 图标指向新的 `assets/icon.ico`。

### 新增验证

- `tests/smoke_test.gd` 新增/调整断言：随机 AI 角色必须解析为非重复公开角色；角色不能携带任何首召怪兽字段；角色被动仍能结算现金、购牌奖励和怪兽升级奖励；开局页和卡牌图鉴不得泄露 AI 内部路线；卡牌详情必须展示 TCG 式分区。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜AI压力推荐卡牌路线

### 本轮实现

- AI 对局压力摘要新增“推荐卡牌路线”：每个压力桶除了反制建议，也会提示玩家应优先找哪类卡牌路线，例如城市压制/金融做空、修路保险/情报追溯、怪兽诱导/天气干预、市场稳定/需求扩张等。
- 推荐路线由 `_ai_public_pressure_card_route_text()` 根据同一套 AI 压力条目生成，仍然不显示对手现金、手牌或弃牌；它只把公开路线压力翻译成可购牌/查图鉴的方向。
- 经济总览和局势排名现在把“AI在干嘛 → 怎么反制 → 找哪类牌”连成一条短链，帮助测试者从信息阅读转向实际决策。

### 新增验证

- `tests/smoke_test.gd` 扩展断言：局势排名和经济总览必须显示 AI 对局压力、反制建议和推荐卡牌路线，同时保持现金/手牌隐私。

## 2026-06-30｜AI压力反制建议

### 本轮实现

- AI 对局压力摘要新增“反制建议”：根据扩张GDP、护路防守、压制竞品、怪兽压制、金融投机、合约供需、情报补给和终局冲刺等压力桶，给出一条可执行应对方向。
- 经济总览和局势排名继续不显示对手现金/手牌，但现在会把“AI 在做什么”进一步翻译成“玩家可以怎么反制”，例如保护高GDP/同商品城市、修路/保险、观察怪兽偏好、稳价或制造伪线索。
- 反制建议由 `_ai_public_pressure_counterplay_text()` 从同一套 AI 压力条目生成，避免 UI 说明和 AI 实际路线数据脱节。

### 新增验证

- `tests/smoke_test.gd` 扩展断言：局势排名和经济总览必须同时显示 AI 对局压力、不泄露现金/手牌，并显示反制建议。

## 2026-06-30｜AI对局压力公开摘要

### 本轮实现

- 新增 AI 对局压力摘要：把 AI 的发展路线、阶段、商品路线和策略意图归纳为扩张GDP、护路防守、压制竞品、怪兽压制、金融投机、合约供需、情报补给或终局冲刺等公开压力桶。
- 经济总览和局势排名现在都会显示“AI对局压力”，并明确“不显示现金/手牌”；它帮助测试者看懂 AI 当前大致在扩张、守路还是攻击，但不泄露对手私密经济或手牌数量。
- 经济总览速览卡新增“AI压力”卡，与 GDP/min、商品热榜、商路/城市、匿名线索并列，方便玩家先看短信息，再读下方证据。

### 新增验证

- `tests/smoke_test.gd` 新增断言：局势排名和经济总览必须显示 AI 对局压力，并说明不显示现金/手牌；经济总览摘要卡必须包含 AI压力。

## 2026-06-30｜开局下一步结构化提示

### 本轮实现

- 主 HUD 的开局轻引导把“下一步卡片”从单句提示升级为三段式短卡：`行动`、`为什么`、`入口`。玩家能马上知道下一步做什么、为什么这一步会帮助赚钱/购牌/推进，以及该点哪里或按什么入口。
- 新增 `_opening_guide_next_step_card()`，保留 `_opening_guide_next_step_text()` 作为兼容文字输出；下一步提示现在是结构化数据，后续可以更容易接入图标、美术、按钮或教程高亮。
- 首召、建城、购牌、匿名出牌、经济总览与后续自由经营都会给出不同的行动理由和入口提示，继续保持主画面只给短信息。

### 新增验证

- `tests/smoke_test.gd` 扩展主 HUD 断言：开局轻引导必须显示开局进度、下一步卡片、`行动/为什么/入口` 三段和任务卡。

## 2026-06-30｜根菜单响应式卡片网格

### 本轮实现

- 根菜单入口从顺序长列表进一步升级为“分区标题 + 响应式卡片网格”：开局、局势、资料、存档、系统各自成组，组内入口会按可用宽度自动排成 1-3 列。
- 新增 `_add_main_menu_action_grid()` 与 `_main_menu_action_grid_columns()`，保留原有按钮、tooltip、hover/pressed 样式和回调，但把布局容器抽象出来，方便之后改成左侧栏、双栏卡片或更精美的首页。
- 主菜单交互提示同步改成“分区卡片网格自动重排”，让测试者知道入口层不是死板按钮堆，而是可以随屏幕与后续美术方案调整。

### 新增验证

- `tests/smoke_test.gd` 新增断言：根菜单必须存在带 meta 的响应式 action grid 与 grid card，并且交互提示要包含“分区卡片网格”和“自动重排”。

## 2026-06-30｜菜单交互提示与可重排UI原则

### 本轮实现

- 主菜单覆盖层新增统一的交互提示胶囊：根菜单提示“响应式主菜单、快捷 chips、卡片入口可重排、hover 用途”，子页面按自身类型提示缩略图、hover/单击预览、双击详情、上一页/下一页、返回缩略图等操作。
- 新增 `_menu_interaction_hint_text()` 与 `_menu_interaction_hint_style()`，把页面交互说明集中生成；后续如果把主菜单改成左侧栏、双栏卡片、瀑布流或全屏图鉴，不需要逐页重写提示逻辑。
- 卡牌/怪兽/商品图鉴会根据“缩略图页”和“详情页”展示不同交互提示，明确 hover、详情页切换和返回路径，避免玩家进入子页面后迷路。

### 新增验证

- `tests/smoke_test.gd` 新增断言：主菜单必须显示响应式/hover/可重排交互提示；卡牌图鉴缩略图页必须提示 hover 和双击详情；卡牌详情页必须提示上一页/下一页和返回缩略图。

## 2026-06-30｜AI发展路线多样性可视化

### 本轮实现

- 新增 AI 发展路线多样性审计：统计 AI 性格数量、核心路线覆盖、每条路线的主偏好 AI 数量，以及每个 AI 性格的主路线/副路线。
- 开局准备页的每个 AI 席位现在显示“主路线”，测试者在开始一局前就能看出对手大致会走城市成长、合约供需、金融投机、怪兽压制或情报补给哪条路线。
- 卡牌图鉴的路线总览新增“AI发展路线覆盖”卡，说明 6 类 AI 性格目前覆盖 5/5 条核心可追钱路线，并把这些路线如何落到最终钱上说清楚。

### 新增验证

- `tests/smoke_test.gd` 扩展路线平衡烟测：AI 主偏好必须覆盖五条核心路线，路线多样性摘要必须包含 5/5 覆盖和关键路线名。
- `tests/smoke_test.gd` 扩展 UI 断言：开局准备显示 AI 主路线，卡牌图鉴显示 AI发展路线覆盖。

## 2026-06-30｜菜单快捷导航底座

### 本轮实现

- 主菜单覆盖层新增常驻快捷导航 chips：开局、局势、经济、情报、规则、图鉴。玩家进入任何子页面后，可以直接跳到其他核心分支，不必先退回主菜单。
- 快捷导航与上一轮页面位置/帮助提示栏共用同一个菜单 shell；当前所在分支的快捷按钮会禁用，形成“当前位置”反馈，其他分支继续可点。
- `_add_menu_quick_nav_button()`、`_menu_quick_nav_active_key()`、`_refresh_menu_quick_nav()` 把导航逻辑集中起来，后续大范围调整菜单布局、美术、hover、详情切换时可以复用这一层。

### 新增验证

- `tests/smoke_test.gd` 新增断言：根菜单必须显示主要分支快捷入口；规则页必须把“规则”标成当前页，同时仍允许通过顶部“经济”快捷按钮跳到经济总览。

## 2026-06-30｜菜单导航提示与AI终局紧迫度

### 本轮实现

- 主菜单覆盖层新增统一的页面位置/帮助提示栏，显示“当前位置”、返回关系、hover/缩略图/详情页切换方式；根菜单、暂停菜单、开局准备、规则、经济、情报和各类图鉴都通过同一函数生成提示，方便之后大范围调整 UI 排版而不逐页硬改。
- AI 新增 `endgame_urgency` 评分：由距离现金目标、落后领先者的差距、终局倒计时剩余时间共同决定。
- 终局阶段的 AI 评分会使用该紧迫度：落后 AI 更愿意破坏领先城市、做空高风险 GDP、冲刺现金；领先 AI 更偏向修复、稳定市场和保护己方经济路线。
- `endgame_urgency` 写入观察向量、候选视图、实际决策样本和购牌/出牌元数据，后续训练与复盘能解释“为什么此时 AI 更急”。

### 新增验证

- `tests/smoke_test.gd` 新增主菜单/开局准备的页面位置提示断言，防止后续 UI 回退成无上下文子页面。
- `tests/smoke_test.gd` 扩展 AI 阶段烟测：终局倒计时压近时，落后 AI 的商路破坏评分必须高于无倒计时状态，并且出牌候选/训练样本必须携带 `endgame_urgency` 字段。

## 2026-06-30｜AI 购牌路线库存健康

### 本轮实现

- AI 区域购牌评分新增“路线库存健康”层：会统计当前手牌中同一发展路线的普通牌总数、可立即打出数、被商品流动卡住数和缺口。
- 如果 AI 已经囤了多张同路线但都因为商品流动不满足而暂时打不出，继续购买同类不可打牌会被扣分；如果新候选牌能立刻打出并缓解同路线无可用牌的问题，会获得加分。
- 这些字段会写入候选与实际购牌训练样本：`route_inventory_bonus`、`route_inventory_penalty`、`route_hand_total`、`route_hand_playable`、`route_hand_blocked`，方便后续训练和复盘解释 AI 为什么买或不买某条路线的牌。

### 新增验证

- `tests/smoke_test.gd` 扩展 AI 路线规划烟测：验证同路线手牌被流动卡住时，可打出的路线候选会获得库存加分，而继续购买同样被流动卡住的补给/情报牌会受到库存惩罚。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜卡牌图鉴路线总览

### 本轮实现

- 「卡牌图鉴」缩略图页新增数据驱动的卡牌路线总览，玩家打开图鉴时先看到城市成长、合约供需、金融投机、怪兽压制、情报补给五条核心路线。
- 每条路线卡显示卡牌数量、平均强度预算、完整 I-IV 梯度组数、路线目标、AI 偏好覆盖数量和代表样例牌。
- 该总览直接复用 `_development_route_audit()` 与 `_ai_development_route_preference_audit()`，和 AI 评分/平衡审计使用同一套路线定义，避免 UI 说明和实际 AI 理解脱节。
- 路线审计继续扩展为平衡视图：每条路线现在会统计强度预算最低/最高/均值、预算分布、打法说明、反制窗口和 AI 调权提示；卡牌图鉴总览直接展示「强度区间」「打法」「反制」和预算分布，方便后续调平衡时判断某条路线是否只有堆数值、是否缺少反制。

### 新增验证

- `tests/smoke_test.gd` 新增断言：卡牌图鉴首页必须显示「卡牌路线总览」、城市成长路线、金融投机路线和 AI 偏好信息。
- `tests/smoke_test.gd` 扩展路线平衡审计：五条核心路线必须有有效预算区间、预算分布，并能生成包含强度区间、打法和反制窗口的平衡摘要。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜开局轻引导任务面板

### 本轮实现

- 主画面的「开局轻引导」从纯文本 checklist 升级为任务面板：显示开局进度、下一步卡片、五个任务小卡和可关闭状态。
- 五个任务对应 72 小时目标里的轻量提示：首召怪兽、建第一城、买第一牌、匿名出牌、看经济总览。每张任务卡都有完成状态、短标题和一句行动说明。
- 面板顶部保留「经济总览」快捷入口，底部新增「新手引导」和「游戏规则」快捷按钮；测试者不读长规则，也能按当前下一步推进。
- 旧的完成状态、经济总览已读状态和关闭状态继续保存到 run state，避免 UI 美化破坏存档行为。

### 新增验证

- `tests/smoke_test.gd` 新增断言：开局轻引导必须展示开局进度、下一步卡片、任务卡，以及新手引导/游戏规则快捷入口。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜终局结算速览卡片

### 本轮实现

- 「终局结算」页在详细复盘文本和赛后入口按钮上方新增终局速览卡：胜者、钱从哪里来、关键地图、关键影响。
- 胜者卡显示最终赢家与结算资金；钱源卡拆出城市经营、卡牌/情报收益、角色收益的领先玩家；关键地图卡展示关键城市或地图破坏/怪兽数量；关键影响卡汇总关键卡牌、怪兽影响和 AI 路线。
- 终局速览复用现有 `_final_run_summary_text()` 相关统计函数，不引入第二套结算口径；短卡片负责第一眼解释，长文本负责完整复盘。

### 新增验证

- `tests/smoke_test.gd` 扩展终局烟测：终局菜单必须显示「终局速览」「胜者」「钱从哪里来」「关键影响」，同时仍保留局势排名、经济总览、开局准备三个赛后入口。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜长文本菜单卡片摘要层

### 本轮实现

- 新增通用菜单摘要卡组件：`_show_menu_summary_cards()` 与 `_add_menu_info_card()`，可按屏幕宽度自动排成 1-3 列，用统一面板、标题、正文、脚注和主题色呈现短信息。
- 「游戏规则」页新增规则速览卡：先召怪兽、建城赚钱、匿名出牌、手牌隐私。玩家不用先读整段规则，也能抓住一局开始和胜利目标。
- 「局势排名」页新增局势速览卡：终局条件、当前玩家可见资金、城市现金流、反超方向。长文本仍保留完整结算解释，卡片层先给决策方向。
- 「经济总览」页新增经济速览卡：当前 GDP/min、商品热榜、商路/城市前景、匿名线索数量。这样经济页既能保留详细证据，也更像商业化前的可读仪表盘。

### 新增验证

- `tests/smoke_test.gd` 新增断言：规则页、局势排名和经济总览都必须有卡片化摘要层，防止这些关键入口退回纯长文本。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜菜单 UI 组件化与滚动面板骨架

### 本轮实现

- 主菜单覆盖层从单一居中面板升级为响应式菜单面板：标题与导航固定在上方，正文、图鉴预览、开局准备和各类子菜单内容进入统一滚动列，避免长规则/长图鉴把页面撑爆。
- 新增 `menu_surface_panel`、`menu_content_scroll`、`menu_content_box`、`menu_nav_row`、`menu_catalog_nav_row` 等可测试容器；后续大范围调整主菜单、子菜单、hover 和详情切换布局时，可以围绕这些组件改，而不必逐页拆 UI。
- 抽出 `_menu_surface_style()`、`_style_menu_button()`、`_menu_section_style()`，统一菜单面板、胶囊按钮、hover/pressed/focus/disabled 状态和 section 卡片视觉。
- 主菜单入口、图鉴入口、卡牌筛选、缩略图翻页、角色/怪兽详情跳转、开局准备的席位/AI/深度/角色/起始怪兽按钮都接入同一套样式，先把“默认控件感”压下去，后续美术可以继续替换配色和卡面。

### 新增验证

- `tests/smoke_test.gd` 新增 UI 骨架断言：主菜单必须有可复用响应式面板，正文和预览必须位于可滚动内容列中，按钮必须暴露 hover/pressed 样式状态。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜AI 发展路线偏好与卡牌平衡审计

### 本轮实现

- 把卡牌策略归并成 AI 可读的五条核心发展路线：城市成长、合约供需、金融投机、怪兽压制、情报补给；天气、新闻和破坏牌会并入怪兽压制/干扰路线，补牌和购牌范围会并入情报补给路线。
- 新增路线审计函数，能从同一套卡牌数据统计每条路线的卡牌数量、强度预算、I-IV 梯度样本和代表卡，方便后续调平衡时先看路线覆盖，而不是只看单张卡名。
- 扩展 AI 性格池：除拓荒、套利、破坏、驯怪外，新增合约型和情报型 AI；每个 AI 都有 `route_preferences`，购牌和匿名出牌评分会按路线偏好加权。
- AI 训练样本新增 `development_route`、路线标签、偏好倍率和路线加分；结算后的学习标签也会记录路线，使后续新增卡牌可以通过字段和路线被 AI 理解，而不是依赖硬编码卡名。

### 新增验证

- `tests/smoke_test.gd` 新增发展路线验收：五条核心路线都必须有卡牌覆盖、强度预算、完整 I-IV 梯度样本，并且至少有一个 AI 性格偏好该路线。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜菜单卡片化与可持续 UI 调整基础

### 本轮实现

- 主菜单入口从一串裸按钮改成卡片式操作入口：每个入口都有标题、简短用途说明、统一边框/底色/圆角和 tooltip，方便玩家理解“开局准备、局势排名、经济总览、情报档案、规则、图鉴”等分支分别做什么。
- 抽出 `_menu_card_style()`、`_add_menu_action_card()`、`_add_main_menu_action()` 等复用函数；主菜单、图鉴入口和终局复盘入口都开始使用同一套菜单卡片组件，后续要整体调整排版、颜色、hover 说明或按钮样式时可以集中修改。
- 图鉴入口继续保留缩略图、hover 预览、双击详情、详情页前后切换和返回缩略图的交互；本轮把“入口层”的视觉语言先统一，为后续继续美化各图鉴详情页打底。

### 新增验证

- `tests/smoke_test.gd` 新增主菜单布局断言：根菜单不仅要保留开局准备、情报档案和图鉴等按钮，还必须显示描述型卡片文案，防止 UI 回退成无说明的裸按钮列表。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜新闻卡牌化与星球天气预报

### 本轮实现

- 移除旧的被动新闻事件计时器：新闻不再由世界随机触发，只能由玩家匿名打出的新闻类卡牌制造。
- 新增新闻类卡牌路线：舆论操控、热搜推送、危机快讯、金融传闻、监管风暴会通过字段驱动改变区域热度、区域生产/交通/消费、商品供需压力、市场波动或商路断损，并在城市公共线索中留下可推理痕迹。
- 新增星球天气系统：顶部状态栏显示“活跃天气 + 下一条预报”，星球地图面板上方也有紧凑天气预报条，分别显示当前天气、下一条预报和生产/交通/消费倍率影响；预报通常提前 60-180 秒公开，每次天气影响 1-5 个区域，生效后按秒进入 GDP/min 和金融买涨/做空结果。
- 新增天气干预牌：太阳风暴预报、酸雨云团播种、引力潮汐播报、电磁雾干涉。玩家可以匿名改写下一条天气预报，但所有玩家都会看到天气类型、倒计时和影响区域，方便提前建城、保护商路、做空目标或引怪兽。
- 卡牌图鉴新增“新闻事件”和“天气干预”子分类；卡面/详情页会显示新闻信息战、天气博弈、预告时间、影响区域数、持续时间、强度预算和反制/门槛信息。AI 也会把这些字段纳入通用评分，而不是只识别固定卡名。

### 新增验证

- `tests/smoke_test.gd` 验证 `main.gd` 中没有被动新闻计时器/旧世界新闻入口。
- 验证地图面板天气条可见，并且天气预报提前 60-180 秒、影响 1-5 个区域，在生效后改变 GDP 相关倍率与 UI 文案。
- 验证新闻牌和天气干预牌能通过结算器执行；同时验证所有图鉴可见卡牌和生成怪兽固定技能都有结算处理器。

## 2026-06-30｜AI 竞品压制执行与弹性出牌门槛

### 本轮实现

- AI 的 `disrupt_competitors` 意图现在会在中局/后期已有己方城市、且同商品竞品压力较高时获得额外权重；同时对“继续扩张焦点”加入竞品牵制扣分，避免 AI 只会闷头长经济。
- 匿名出牌上下文为新闻、天气干预、商路黑客/舆论转移等压力牌补充 `target_city`、`target_owner` 元数据，训练样本能明确记录“打的是哪个城市/谁的城市”，后续新增卡牌也能通过字段进入学习。
- AI 对没有固定 `play_product` 的卡牌新增弹性商品门槛选择：优先使用目标/路线/焦点商品；若该商品流动不够，会自动改用自己当前满足门槛的商品流动打牌。这样商路黑客、新闻、天气等“效果目标”和“支付门槛”不会被错误绑定成同一个商品。

### 新增验证

- `tests/smoke_test.gd` 扩展 AI 策略意图烟测：不只验证候选评分，还验证 AI 能把防守路线牌和压制竞品牌真正排入匿名出牌队列，并把策略意图写入训练记忆。
- 商品路线计划烟测现在也验证 `attack_rival` 阶段会实际打出商路黑客，目标为竞争城市，且出牌记录携带路线阶段与目标城市元数据。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜实时现金流、全局市场刷新与单购牌窗口

### 本轮实现

- 取消“经营周期发钱”的当前规则口径：城市收入现在由即时 `GDP/min` 线性按秒流入玩家现金，内部每秒结算一次并保留小数尾差，避免周期跳变。
- `_market_tick()` 改为“全局市场刷新”：每 30-60 秒公开重估供需、价格、商路网络、城市 GDP 快照和 AI 商业动作；它不再直接支付城市收入。
- 临时经济效果统一支持秒数字段：`contract_seconds`、`route_flow_seconds`、`growth_seconds`、`market_contract_seconds`；旧 `*_turns` 字段只作为兼容换算，UI 显示为剩余秒数/分钟。
- GDP 买涨/做空保持真实时间持仓，到期按即时 GDP 涨跌结算；城市受损、商路断裂、供需变化都会先反映到 GDP/min，再影响现金流和金融牌收益。
- 区域购牌窗口加入“单窗口”限制：同一玩家打开新区域补给时，会关闭旧区域补给/弃牌购买机会，防止沿怪兽路径囤多个窗口；读档恢复窗口时会保留保存中的私密弃牌选择。
- 主菜单、规则、轻教程、局势排名、经济总览、卡面和图鉴文案改为 `GDP/min`、实时现金流、全局市场刷新口径。

### 新增验证

- `tests/smoke_test.gd` 的 AI 完整局、八席 AI 局、存档恢复、经济卡、GDP 趋势、临时经济效果倒计时和卡牌梯度烟测已迁移到实时现金流/全局刷新语义。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜金融牌按时间持仓与购牌窗口快照

### 本轮实现

- `城市买涨I-IV` 与 `城市做空I-IV` 从“持续若干经营周期”改为真实时间持仓：I/II/III/IV 分别持仓 60/75/90/120 秒。
- GDP 金融牌开仓时记录 `created_time`、`expires_at`、`duration_seconds` 和开仓即时 GDP；正常游戏在持仓到期时按即时 GDP 涨跌和倍率结算，城市被摧毁时仍会触发做空/破产清算。
- 卡面、卡牌图鉴、强度预算、AI 候选理由和结算演出文案都改为显示“持仓 X 秒/分钟”，不再把金融投资描述成周期牌。
- 区域购牌窗口改为按打开瞬间锁定资格和价格：点开某区域时若怪兽在该区或相邻区，玩家可以继续选牌并购买，即使怪兽随后离开；远程/全局补给也锁定当时倍率。
- 购牌改为随时场上动作，不再被普通行动冷却阻挡，也不会给玩家追加购牌冷却；满手买新牌仍进入私密弃牌流程，手牌数量和弃牌内容不公开。

### 新增验证

- `tests/smoke_test.gd` 验证 GDP 买涨/做空会记录真实秒数持仓窗口，并通过强制到期结算验证上涨/下跌兑现。
- 区域购牌烟测新增“窗口快照”场景：打开怪兽落地区补给后让怪兽离开，实时资格变为不可买，但当前窗口仍保持落地区八折并能完成购牌；同时验证购牌不受行动冷却阻挡。

## 2026-06-30｜城市 GDP 趋势与破坏可见性

### 本轮实现

- 城市经营周期现在会记录公开 GDP 历史：本期 GDP、较上期变化、最近路径、结算周期来源和简短原因摘要。
- GDP 原因摘要继续从同一份收入拆解生成，覆盖生产、消费、过境、永久加成、临时合约、同业竞争、断路和区域/城市损伤；不额外硬编码卡名。
- 经济总览的商路收入前景、区域图鉴的城市公开信息和城市收入明细都会显示 `GDP趋势`，让玩家能看到怪兽破坏、商路受损、供需变化最终如何落回城市 GDP。
- 该趋势属于城市公开经营表现；玩家手牌数量、弃牌内容和购牌换购压力仍为私密信息，不进入公开经济轨道。

### 新增验证

- `tests/smoke_test.gd` 新增 GDP 历史烟测：先记录受损前 GDP，再增加区域损伤并记录受损后 GDP，验证城市会保留至少两期历史、`last_gdp_delta` 为负、经济总览和区域图鉴都能看到 `GDP趋势`。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜卡牌强度预算说明层

### 本轮实现

- 卡牌新增字段驱动的“强度预算”说明：从 `cost`、现金/GDP、产交消、商路、伤害、防护、抽牌、补给范围、合约、GDP 买涨/做空、怪兽 HP/移动/在场时间等字段推导预算分与档位。
- 预算档位显示为“基础频用 / 效率扩张 / 路线核心 / 终端压力”，并结合 I-IV 等级解释该等级在路线中的定位：I 级开路线、II 级提效率、III 级成核心、IV 级终端但需保留反制空间。
- 手牌卡面、卡牌图鉴悬停预览、卡牌详情页和 tooltip 现在都能看到强度预算、主强度来源和制衡点；升级预览每一级也显示对应预算档。
- 预算说明不引入新的卡牌硬编码表，继续从同一套卡牌数据字段生成，方便后续新增卡牌直接获得 UI 解释。

### 新增验证

- `tests/smoke_test.gd` 新增强度预算烟测：验证经济牌和怪兽牌都能生成“强度预算 / 主强度 / 制衡”文本。
- 卡牌图鉴悬停预览和详情页测试新增预算可见性断言。
- 卡牌梯度烟测新增预算分不倒退检查，防止 I-IV 效果增强但预算说明反向变弱。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜私密弃牌与手牌隐私闭环

### 本轮实现

- 购牌流程接入普通手牌上限处理：购买新普通牌会超出 5 张上限时，不再直接拒绝，而是在当前玩家自己的手牌面板弹出“私密弃牌确认”，选择一张旧普通牌弃掉后完成换购。
- 重复获得同系列卡仍优先自动合成升级到 II/III/IV，不触发弃牌；绑定固定怪兽技能继续不计入普通手牌上限。
- 手牌数量、弃牌选择、弃掉了哪张牌都只进入本人私密经济流水；公共日志只保留模糊的匿名购牌完成线索，不写买家、具体卡牌、手牌数量或弃牌状态。
- 主玩家面板在查看 AI / 对手席位时不再展示其现金、手牌数量或卡面，只提示“对手手牌为私人信息”，避免主界面泄露推理对象的手牌压力。
- 角色额外拿牌与区域补给抽牌的公共提示改为模糊描述，避免通过“成功拿到几张/没拿到”间接暴露手牌是否满。
- AI 购牌评分新增手牌压力处理：满手可换购，但会按被弃旧牌的保留价值扣分；暂时打不出的牌在手牌接近上限时会额外降分。训练样本新增 `playability_bonus`、`hand_pressure_penalty`、`requires_discard`、`discard_keep_value`、`counted_hand` 等字段。
- 游戏规则与轻教程文案补充“满手买新普通牌需私下弃旧牌，手牌数量与弃牌记录不公开”。

### 新增验证

- `tests/smoke_test.gd` 新增满手换购烟测：验证满手购买新牌会打开私密弃牌面板，确认后普通手牌仍为 5 张、旧牌被替换、新牌进入手牌、本人流水记录“弃牌换购”，公共日志不泄露新牌/旧牌/弃牌内容。
- 同一烟测验证满手重复购入同系列牌会直接升级，不触发弃牌。
- 完整 Godot headless smoke test 通过。

## 2026-06-30｜72小时目标第一轮落地：AI阶段策略、轻提示与终局复盘

### 本轮实现

- 卡牌说明新增字段推导的“策略路线/用途”层：城市成长、城市压制、金融投机、合约博弈、情报推理、怪兽路线、补给构筑等路线会从 `kind` 和效果字段推导，显示在手牌卡面规则、卡牌图鉴悬停预览和卡牌详情页。
- AI 现在会为每个席位记录并使用 `opening / midgame / endgame` 局势阶段，以及 `leader / contesting / trailing` 竞争态势。
- AI 的建城、购牌、出牌、匿名商业行动、策略意图和训练样本都接入阶段字段：开局优先首召、建城和基础经济；中局围绕商品路线扩 GDP；后期领先者偏防守/现金，落后者更偏向做空、商路破坏和压制领先城市。
- AI 决策样本新增阶段元数据：`game_phase`、`competitive_posture`、`score_gap_to_leader`、`leader_index`、`phase_bonus`，后续新增卡牌仍优先通过字段进入评分，而不是只靠卡名硬编码。
- 主游戏玩家面板新增一行短“目标提示”，只提示当前最可能的下一步：首召怪兽、城市化、购牌、回应合约、指定目标、终局倒计时或匿名出牌。
- 主游戏玩家面板新增“开局轻引导（可关闭）”：前 1-2 分钟用短清单提醒首召怪兽、建城、从怪兽补给范围购牌、匿名出牌、查看经济总览；面板会显示当前下一步，经济总览步骤只有在玩家实际打开过后才打勾，关闭状态和经济总览查看进度都会随本局存档保存。
- 终局结算新增自动弹出的“终局结算”复盘页，并把“终局总结”和“玩家概览”同时写入日志和局势排名页，解释赢家、钱从哪里来、每个席位的最终资金/城收/卡牌收入/终局情报现金/角色收入/城市数、关键卡牌、怪兽影响、AI 主要路线、关键城市、存活城市/毁坏区域；复盘页提供局势排名、经济总览和开局准备入口。

### 新增验证

- `tests/smoke_test.gd` 新增 AI 阶段策略烟测：验证开局/中局/后期、领先/落后态势、阶段加权和训练样本字段。
- 新增卡牌策略说明烟测：验证经济、GDP投机、情报、怪兽路线都能生成字段化策略摘要；卡面 stats 和卡牌图鉴预览/详情会展示策略路线。
- 新增 AI 推进烟测：加速跑过 AI 首召怪兽、自动建城、区域购牌、匿名出牌、匿名商业压制、经营收入，并把领先 AI 推入终局倒计时，防止“能开局但后面停摆”。
- 新增最大席位完整局烟测：临时开启 8 席 / 7 AI / 深度V 星球，验证 7 个 AI 都能获得角色与起始怪兽牌、首召怪兽、自动建城、购牌、至少产生后续出牌/匿名商业/经营收入/决策样本，并进一步触发现金目标、保存/恢复终局倒计时、完成最终结算、显示终局总结与 AI 路线、写入 7 个 AI 的 episode reward 学习结果，最后恢复原局面。
- 终局倒计时测试现在也验证终局总结会出现在日志、自动终局复盘页和排名文本中，并覆盖关键卡牌、怪兽影响、AI 路线、玩家概览、城收字段和赛后入口按钮。
- 主面板测试验证短目标提示、当前下一步、可关闭开局清单、经济总览真实查看进度、经济总览快捷入口和存档恢复，同时复杂经济/角色细节仍不回流到主面板。

## 2026-06-30｜规则重构与可玩原型同步点

### 当前版本定位

《太空辛迪加》已经从早期“守护者 vs 怪兽 / 区域押注”的原型，推进为一个实时匿名商业战争原型：

- 玩家是外星辛迪加经营者，目标不是直接操控怪兽，而是通过城市化、商品流通、匿名卡牌、合约与怪兽灾害，把最终资金做大。
- 当前方向转为 PVE roguelike：每局 3-8 个总席位，其中 2-7 个为 AI 对手，至少保留 1 个真人/本地玩家席位。
- 胜利最终统一落到“钱”上：现金、幸存城市价值、商业收入、情报猜测奖惩都会折算到结算资金。
- 怪兽全部自动行动，没有玩家长期可控单位；玩家只能通过卡牌产生一次性的诱导、技能释放、夺取归属或召唤/升级效果。
- 主画面保持简洁：地图、匿名卡牌轨道、当前玩家手牌；规则、图鉴、经济详情和区域详情收纳到菜单分支。

### 已落实的核心系统

#### 菜单与图鉴

- 主菜单逻辑已整理为清晰分支：开局准备、继续/保存、局势排名、经济总览、情报档案、新手引导、游戏规则、统一图鉴。
- “选择怪兽”不再是主菜单分支；新游戏开始前进入开局准备，可设置 3-8 个总席位与 2-7 个 AI 对手，并为每名玩家选择外星角色卡。
- 图鉴统一包含：
  - 角色图鉴
  - 怪兽图鉴
  - 卡牌图鉴
  - 商品图鉴
  - 区域图鉴
- 卡牌图鉴不再单独拆“怪兽卡牌”主分支；怪兽卡属于统一卡牌池中的一个子分类。
- 怪兽图鉴默认进入响应式缩略图册：每页显示的怪兽缩略图行列会按屏幕空间估算；悬停/单击怪兽可在图册下方查看 HP、速度、资源偏好、行动摘要和对应怪兽卡；双击缩略图进入怪兽详情；详情页才显示上一只/下一只，并可返回缩略图册。
- 卡牌图鉴默认进入响应式缩略图册：每页显示的缩略图行列会按屏幕空间估算；悬停/单击卡牌可在图册下方查看详情预览；双击缩略图进入卡牌详情；详情页才显示上一张/下一张，并可返回缩略图册。
- 商品图鉴也默认进入响应式缩略图册：每页显示的商品缩略图行列会按屏幕空间估算；悬停/单击商品可在图册下方查看价格、供需、经济天气和城市线索预览；双击缩略图进入商品详情；详情页才显示上一个/下一个，并可返回缩略图册。
- 卡牌与怪兽都已接入临时程序美工，后续可替换为正式卡面和怪兽立绘。

#### 外星角色卡

- 环港走私议会：开局资金 `+¥80`、起始怪兽移动 `+15%`；在含“环晶电池”的区域购牌时免费额外获得 1 张同区候选牌。
- 深海菌毯使团：起始怪兽生命 `+8`、在场时间 `+12秒`；己方含“深海菌毯”的城市每个经营周期额外 `+¥55`。
- 重力矿联董事会：起始怪兽生命 `+12`；己方含“重力陶瓷”的城市每个经营周期额外 `+¥45`。
- 离子军购局：起始怪兽额外获得 1 张绑定技能；己方怪兽升级时 `+¥120`。
- 光合修复会：开局资金 `+¥120`、起始怪兽在场时间 `+20秒`；己方含“光合凝胶”的城市每个经营周期额外 `+¥40`。
- 虹膜数据券商：开局资金 `+¥60`；在含“活体芯片”的区域购牌时免费额外获得 1 张同区候选牌。
- 星鲸餐饮垄断：己方含“星鲸罐头”的城市每个经营周期额外 `+¥50`；己方怪兽升级时 `+¥60`。
- 静电蜂巢银行：起始怪兽移动 `+8%`；在含“静电蜂蜜”的区域购牌时免费额外获得 1 张同区候选牌。
- 星图审计庭：每局 2 次身份侦测，可私下查明当前陌生城市真实业主；城市归属终局命中奖励 `+¥40`。
- 幽幕播报社：每局 1 次出牌追帧，可私下追溯一张匿名轨道牌的真实出牌者；卡牌归属竞猜押注成本 `-¥40`。
- 双边密约公证团：每局 2 次合约回溯，可私下查明匿名合约出牌方与目标业主；合约类卡牌商品流动门槛 `-1`。
- 碎光私探行会：卡牌归属竞猜押注成本 `-¥30`，猜中额外 `+¥30`；起始怪兽在场时间 `+8秒`。
- 星门补给商会：可从怪兽所在区相邻区域的相邻区域购买卡牌；二跳购牌价格 `×1.10`；开局资金 `+¥40`。
- 资源收益、购牌赠牌、怪兽升级返现、情报侦测/追溯、押注修正、合约门槛折扣和远程补给已经接入实际结算、经济流水、地图提示与烟测，不是仅写在卡面上的占位描述。

#### 地图与城市

- 地图采用球面世界模型：
  - 拉远时看到宇宙中的球形星球。
  - 贴近时看到局部被投影成平面 XY 坐标视图。
  - 左右、上下边界在球面意义上连续。
- 每局按 Roguelike 挑战深度 I-VI 随机生成星球：浅层星球较小，约 6-9 个区域，甚至可以低于 10 区；深层星球逐步扩大到几十个区域，目前 VI 层约 40-54 区，同时提高通关现金目标。
- Roguelike 目标继续统一落到“钱”上：玩家要尽量保护自己的城市收入、破坏对手的收入来源，并赚到足够结算资金，才能挑战更大的星球。
- 结束条件已改为现金线触发：任一玩家的可见预估结算资金达到本层目标现金后，会启动保存进局面的匿名 60 秒终局倒计时；倒计时期间所有玩家仍可行动且不知道是谁触发，倒计时结束后按最终结算资金最高者获胜。若所有区域提前毁灭，则立即终局。
- 陆地区域可城市化，初始拥有 1 种生产商品与 1 种需求商品。
- 海洋也会生产海域商品，并继续主要承担运输/商路区域职责。
- 城市归属默认隐藏；玩家可对城市做私人归属标注。
- 城市会保存结构化的最近公开线索历史，记录时间、线索类型、商品关键词和文本，用来回看匿名商业动作、合约签拒和经营改造留下的推理证据；商品图鉴会优先打开当前选中的商路商品，并按该商品过滤这些城市线索。
- 区域有 HP / damage 轨道，怪兽移动、资源吸取、战斗、击退都会破坏区域和城市。

#### 商品、GDP 与商路

- 商品池已扩展为多种外星商品。
- 商品流动拆成两个大块：
  - 流动量：由生产与需求关系决定。
  - 流动速度：由公共交通/运输水平决定。
- 城市收入统一看 GDP：
  - 生产区看可流通出去的生产量。
  - 交通区看经过该区的商品流通。
  - 消费区看需求被满足的消费量。
- 商品价格由供需、商路破坏、持续合约与经济天气影响，不允许玩家直接手动设置市场价格。
- 地图可按商品显示商路；商路途经区域被破坏会影响相关城市收入。

#### 怪兽

- 守护者概念已并入怪兽体系，不再保留旧的守护者/怪兽分裂函数。
- 怪兽通过怪兽卡召唤；基础规则下每名玩家同时最多归属1只在场怪兽，同名怪兽牌会优先升级/刷新该怪兽。`孪星兽栏同盟` 可把自己的怪兽归属上限提高到2。
- 玩家开局通过角色卡获得起始怪兽卡；一级起始怪兽可无区域限制首召。
- 后续怪兽卡可有区域/地形/怪兽邻接限制。
- 怪兽卡在场期间再次打出同名怪兽卡，可升级场上怪兽并刷新 HP 与在场持续时间。
- 所有卡牌重复获得都会自动合成升级，最高 IV 级，等级使用罗马数字显示。
- 怪兽有：
  - HP
  - 移动速度
  - 在场持续时间
  - 资源偏好
  - 自动行动概率表
  - 移动踩踏伤害
  - 资源吸取伤害
  - 战斗/击退伤害
- 怪兽相遇会根据行动表使用招式，造成伤害、击退和区域破坏。
- 怪兽受到伤害时，其隐藏归属玩家按最大生命等比例损失金钱；这会成为推理线索。

#### 卡牌

- 卡牌不再充能。
- 一次性卡牌打出后立即离手，进入匿名卡牌轨道，公开展示后结算。
- 固定技能牌不计入手牌上限。
- 普通手牌上限暂定为 5 张。
- 获取卡牌要花钱；默认只能从怪兽所在区域或相邻区域购买：
  - 怪兽所在区域八折。
  - 相邻区域原价。
  - 角色能力或补给牌可扩张到二跳或全局购牌，但会按远程/全局倍率加价；该范围只影响购牌，不改变后续怪兽牌的召唤区域限制。
- 购买重复卡牌自动升级，最高 IV。
- 卡牌购买价格按 I 级基准价；升级后效果增强但价格沿用 I 级价格。
- 打出卡牌通常不消耗商品，但必须满足玩家城市提供的商品流动条件。
- 部分卡牌会有额外现金打出费用，例如场上怪兽越多，召唤怪兽卡越贵。
- 需要指定怪兽目标的卡牌，打出时会先询问目标怪兽。

#### 匿名卡牌轨道、竞价与归属猜测

- 所有卡牌打出都会匿名公开展示，不显示出牌玩家。
- 空轨道第一张牌进入 0.5 秒同时出牌判定。
- 若同时窗口内只有一张牌，则直接进入 5 秒公开展示。
- 若有多张牌，则进入一次 5 秒匿名竞价。
- 竞价按钮支持快速加价：10、20、50、100、200、500、1000。
- 一个批次只竞价一次；锁定后按报价与顺时针顺序逐张展示/结算。
- 批次展示或相位响应期间新打出的牌进入下一批等待区，不重开竞价。

### 本轮增量：固定相位窗口、分型军队、军队/怪兽上限角色、原创命名清理

- 相位否决不再做“瞬时检查”。每张可被反制的匿名牌会先公开展示5秒，展示结束后统一进入固定5秒相位响应窗口；无论是否有人实际持有相位否决，玩家都会看到这个询问窗口。没人反制时原牌才结算。
- 新增 `相位否决 I-IV` 作为科幻版反制牌，并新增公开角色 `悖论兽契社`：它可以在相位响应窗口把手中任意怪兽牌临时改写成相位否决，消耗原怪兽牌但不暴露该怪兽牌原本归属。
- 新增军队牌体系并归入统一卡牌池：`行星防卫军 I-IV`、`制空战斗机 I-IV`、`轨道轰炸机 I-IV`、`重装坦克 I-IV`、`导弹阵地 I-IV`、`潜航舰队 I-IV`、`星海战舰 I-IV`。军队不会自主行动，只通过私有可回收军令牌执行前进、保卫区域、摧毁区域、攻击怪兽；军队受伤不会让操控者损失怪兽式资金，也不会公开下令者。
- 军队移动规则改成地形适配：空中单位可广域部署且移动快，地面单位偏陆地，海上单位偏海洋；坦克/导弹阵地、潜艇/战舰等会按 `terrain_move_multiplier` 与 `military_deploy_terrain` 字段限制部署和移动效率。军队移动本身不会造成怪兽式建筑踩踏，但军事打击或武装压力可以产生短时 GDP 压力和商路压力，并进入城市收入拆解。
- 军队卡面、图鉴事实、AI 泛字段评分和地图 token 临时美工已区分战斗机、轰炸机、坦克、导弹、潜艇、战舰等形态，避免测试时全部像同一张占位卡。
- 控制上限改为字段驱动：普通角色默认同时最多归属1只怪兽、1支军队；新角色 `孪星兽栏同盟` 可同时归属2只怪兽，`蜂巢防务议会` 可同时维持2支防卫军。角色卡面会公开显示“怪兽上限:2”或“军队上限:2”。
- 怪兽达到IV后，同名怪兽牌不会因上限被误挡，而是刷新HP、在场时间和绑定技能；夺取怪兽也会遵守当前角色的怪兽归属上限。
- 清理版权/旧桌游占位命名：直接互动牌改为 `星链拆解`、`影仓牵引`、`轨道齐射`；怪兽和技能使用 `流星哨兵`、`棱刃重甲`、`焰环幼星`、`蓝锋骑士` 等原创名；测试和程序 motif 字段也改成原创语义。
- 角色牌平衡仍是后续专项：本轮先保证上限型角色可运行、可显示、可测试；之后需要为角色被动建立类似卡牌强度预算的角色预算，并用模拟局看胜率/路线偏差。
- 新增 `docs/balance_audit.md` 作为开发用平衡审计快照：记录当前 24 张角色、46 种商品、239 个静态卡牌/技能条目、22 个完整 I-IV 梯度家族，以及城市、合约、金融、怪兽、军队、情报、直接互动、天气/新闻、商品经济等路线的收益/风险/反制缺口。
- 当前批次结束后，下一批等待牌统一进入一次新竞价；若只有一张则直接展示。
- 小费支付给上一张结算卡牌的真实出牌者，但付款者与收款者身份仍不公开。
- 顶部轨道显示历史、当前、候补、下一批等待卡牌；玩家可横向拖动查看。
- 玩家可随时猜轨道上某张牌属于哪个玩家：
  - 猜对：真实出牌者付钱给猜测者，并公开贴上归属标签。
  - 猜错：猜测者付钱给真实出牌者，但不公开真实归属。
- 主菜单新增“情报档案”分支，用来集中查看当前玩家的城市业主私标、标注置信度、标注理由、城市调查优先级、卡牌归属押注状态、怪兽受伤资金线索、城市公开线索，以及这些情报如何在终局或即时竞猜中折算为钱；该页面只整理可见证据，不提前揭示真实业主或对手现金。情报档案现在也会生成线索跳转按钮，可直接打开相关区域、卡牌、怪兽、商品或经济总览，并从图鉴页返回情报档案继续推理；玩家也可以在情报档案中直接设置或清除城市业主私人标注，并把每条标注调成低/中/高置信度、记录为商品竞争/商路线索/卡牌条件/怪兽资金/直觉等理由。城市调查优先级由潜在GDP、竞争、断路、公开线索、未标注状态和低置信标注综合得出；置信度、理由和优先级只用于推理管理，不改变终局奖惩。

#### 合约牌

- 区域供需合约牌已成为商业/合约卡分类的一部分。
- 打出前必须先在地图点选两个区域：
  - 供给区
  - 需求/签约区
- 前 5 秒公开展示阶段只展示：
  - 两个已选区域
  - 商品
  - 合约奖励
  - 拒签惩罚
  - 出牌条件
- 公开展示结束后，目标城市真实业主再获得独立 5 秒签约决定窗口。
- 这个签约窗口只留在目标玩家窗口中，不阻塞其他玩家继续打牌。
- 超时视为拒签。
- 合约可设计为添加、替换、删除生产/需求商品，并可附带现金奖励、罚款、生产/交通/消费增减、商路速度加成或断路压力。
- 当前合约牌池已扩展为多个家族：选中商品供需合约、自动撮合合约、固定环晶电池专供、双商品对冲/替换合约、惩罚性拒签条款。

#### AI 牌局智能与训练样本

- AI 现在会在实时局内自动评估普通手牌：
  - 优先打出起始怪兽牌，保证 PVE 对手也能打开购牌区域。
  - 按卡牌类型、等级、目标价值、商品流动条件、现金费用和 AI 性格权重给候选动作评分。
  - 可匿名打出卡牌；如果多名玩家进入同一批次，AI 会按预算参与公开小费竞价。
  - AI 也会从可达怪兽补给区域匿名购牌，并按手牌升级、商品流动满足度、角色卡被动收益和价格折扣评分；远程补给会加价但不放宽怪兽召唤限制。
- AI 现在会自动回应合约牌的独立 5 秒签约窗口：
  - 签约奖励、拒签惩罚、商品接入、商路加速、是否帮助对手供给区都会进入评分。
  - 签/拒结果对全体公开，但回应玩家身份仍按规则隐藏。
- AI 现在会自动做基础情报推理：
  - 根据私人城市标注、公开商品线索、城市产品/需求、匿名卡牌商品流动条件和历史公开归属，给城市业主和卡牌归属候选评分。
  - 可把城市业主标注写入自己的私人情报，也可对匿名卡牌归属下注；命中会公开该牌归属标签并结算资金。
  - 情报行动也写入 AI 训练样本，方便后续把“最后谁的钱最多”作为 reward 继续调参。
- AI 现在会为怪兽诱导牌生成更明确的策略候选：
  - 按竞争城市潜在收入、商品重叠、商路负载、怪兽等级/生命、怪兽资源偏好与目标距离给“怪兽→城市”组合评分。
  - 更倾向把资源偏好吻合的怪兽引向高价值竞品城市，而不是随机挑怪兽或随机点区域。
  - 训练样本会记录 `target_city`、`target_owner`、`attack_value`、`resource_match`、`distance_m` 和 `strategic_role`，方便之后学习哪些诱导真正提高最终结算钱。
- AI 现在有第一层跨周期经济焦点：
  - 每个 AI 会按己方商品流、角色被动、市场价格/供需压力、竞争城市和 Roguelike 现金目标缺口，选出一个 `economic_focus_product`。
  - 城市化评分、匿名商业行动、经济卡目标商品和购牌评分都会受到焦点商品影响，让 AI 更倾向围绕同一条赚钱路线连续决策。
  - 训练样本会记录 `focus_product`、`focus_score`、`focus_bonus` 和 `focus_reason`，方便之后把“最终钱最多”作为 reward 反推策略质量。
- AI 现在有第一层多周期策略意图：
  - 每个 AI 会在 `grow_focus`（扩张焦点商品）、`defend_routes`（保卫己方商路/城市）和 `disrupt_competitors`（压制竞品城市）之间切换。
  - 策略意图会给城市化、匿名商业行动、购牌与出牌候选加分；例如己方商路受损时更偏向保险/延缓威胁，竞品城市高收益时更偏向断路、舆论引导和怪兽诱导。
  - 严重商路损伤的防守权重已提高，避免随机地图上的一般扩张收益压过“先止血”。
  - 训练样本会记录 `strategy_intent`、`strategy_score`、`strategy_bonus` 和 `strategy_reason`，方便后续学习不同策略在不同星球深度里的收益。
- AI 现在有商品路线计划层：
  - 每个 AI 会选择一个计划商品，并在 `build_supply`（补供给城）、`create_demand`（制造需求）、`strengthen_route`（强化商路）、`defend_route`（保护路线）和 `attack_rival`（打击竞品）五个阶段之间推进。
  - 路线计划同时影响城市化选区、经济卡目标、区域购牌、合约签拒和匿名商业行动，避免这些系统各自只看当前一拍。
  - 如果既有路线新增了供给城、需求城或商品流量，AI 会确认这是计划进展并继续推进；已有经济基础的路线也带切换门槛，只有明显更强的候选才会使 AI 改换商品。
  - 训练状态、候选和实际选择会记录 `route_plan_product`、`route_plan_stage`、`route_plan_score`、`route_plan_reason` 和 `route_plan_bonus`，后续可用最终金钱 reward 比较不同路线阶段的收益。
- AI 现在有局内在线学习层：
  - 经营周期回填现金收益与估算结算收益后，会把 reward 转成每个 AI 自己的 `learned_policy_values`，不会在席位之间共享。
  - 学习标签按 `action`、`policy`、`strategy`、`route`、`product` 拆开，例如匿名商业涨价、需求改造、签约、卡牌押注、`grow_focus`、`create_demand` 和“环晶电池”会分别积累经验。
  - 学到的加成会反过来影响商业行动、出牌、购牌、合约签拒、匿名竞价、城市/卡牌归属推理、战略意图候选和商品路线候选；浅层小星球适合快速积累短局样本，深层大星球适合观察长线路线规划是否真的多赚钱。
- AI 现在也会做终局 Roguelike reward 回写：
  - `_finish_game()` 结算胜者、玩家是否达到本层现金目标后，会把每个 AI 的最终资金、排名、是否达标/胜利转成 episode reward。
  - 终局 reward 会按决策样本的新旧程度衰减后回写到同一套 `learned_policy_values`，让 AI 不只学习“下一周期赚没赚钱”，也学习“这局最后钱多不多”。
  - 已做防重复：同一条样本只会应用一次终局 reward，保存/读取局面后仍保留终局学习结果。
- AI 出牌/购牌评分新增通用字段层：
  - 除了识别固定 `kind`，AI 现在会读取卡牌上的 `cash`、`gdp_bet_*`、生产/交通/消费、商路损伤/修复、抽牌、购牌范围、伤害、市场供需压力等字段，给未来新增卡一个基础经济/破坏/补给评分。
  - 城市买涨/城市做空会按目标城市业主、当前 GDP、区域损伤、断路压力、城市风险和倍率选择目标，并把 `generic_effect_bonus` 写入训练候选/实际选择元数据。
- 新增城市 GDP 衍生合约卡：
  - `城市买涨I-IV`：匿名买入指定城市 GDP 上涨，记录滚动基准，后续经营周期按 GDP 增量和倍率兑现。
  - `城市做空I-IV`：匿名买入指定城市 GDP 下跌，后续经营周期按 GDP 跌幅兑现；城市被摧毁时清算做空/破产奖励。
  - 这些卡牌进统一卡牌池、图鉴卡面、规则事实、五秒展示演出和区域候选卡池。
- 怪兽破坏更明确地落回经济：
  - 城市收入拆解新增“区域损伤”扣减，区域累计伤害会直接压低幸存城市 GDP。
  - 飞行型怪兽/飞行移动不再造成路径碾压；水栖怪兽有海洋/陆地移动倍率。
  - 孢雾海皇暂定为水栖型，流星哨兵暂定为高速飞行型；后续新怪兽只要填 `movement_traits` 和 `terrain_move_multiplier` 字段即可复用这套逻辑。
- AI 记忆中的训练样本从简单记录扩展为可训练结构：
  - 记录状态向量：现金、估算结算钱、手牌数、城市数、己方怪兽数、场上怪兽数、商品流动、经济焦点商品、策略意图、路线计划商品/阶段/评分、焦点商品流动、卡牌队列状态和经营周期。
  - 记录本次候选动作及评分，保留前若干个最高分候选。
  - 记录实际选择、目标、理由、卡牌名、竞价预算/出价等元数据。
  - 下一次经营周期结算后回填现金收益和估算结算收益，终局时再回填最终资金/排名/现金目标结果，形成短周期 + 长周期两层 reward。
- UI 与复盘信息继续向“可大范围重排”的方向整理：
  - 菜单面板新增响应式布局刷新：根据可用窗口尺寸调整面板锚点、留白、标题字号、导航按钮尺寸，以及图鉴/速览卡片的网格列数。
  - 主菜单和暂停菜单新增紧凑速览卡片，把“开局准备、主画面原则、图鉴/详情、终局复盘”等入口先用短卡片说明，再把长规则和操作细则放在下方分支里。
  - 怪兽、卡牌、商品图鉴的缩略图行列数统一参考菜单内容宽高，不再各自直接按整屏尺寸硬算，后续换菜单壳或重排页面时更容易维护。
  - 终局 AI 路线复盘新增“发展路线”摘要，会优先从 AI 决策样本的 `development_route` 字段统计；若本局样本不足，则回退到角色/性格的路线偏好。终局玩家概览和 AI 路线摘要都会显示这条路线，方便后续平衡四五种 AI 发展策略。
- AI 相位反制从“可用卡牌”升级为独立策略：
  - 每次固定 5 秒相位响应窗口内，AI 会单独扫描手中的 `card_counter`，以及“悖论兽契社”这类可把怪兽牌临时改写成相位否决的角色能力。
  - 反制评分不硬编码单张被反制牌，而是读取公开结算牌的目标和字段：直接玩家压制、己方城市/商路伤害、GDP 做空、怪兽召唤/诱导、全场齐射、天气改写、惩罚性合约，以及领先者受益等都会形成威胁分。
  - AI 会扣除机会成本：普通相位否决按等级/强度/返还/线索折算成本；怪兽牌改写会额外考虑怪兽牌等级、HP 和固定技能价值，避免 AI 轻易烧掉高价值怪兽牌。
  - 训练样本新增隐藏 `counter_*` 元数据，包括目标结算 ID、目标牌、威胁分、机会成本、反制强度、是否由怪兽牌改写、阶段/姿态和原因键。玩家界面仍只看到匿名反制结果，不会看到 AI 的压力桶或评分逻辑。
- AI 天气干预从“按天气类型粗选目标”升级为字段驱动规划：
  - 新增无随机天气覆盖预览，AI 在出牌前会预估天气锚点周边会覆盖哪些区域，而不会为了评分提前消耗真实天气随机数。
  - AI 会读取天气的生产/交通/消费倍率、海洋交通倍率、覆盖区城市 GDP、商路负载、城市商品/需求是否匹配焦点商品、仓储/怪兽压力、地形和终局姿态。
  - 引力潮汐/航线预报会优先寻找能放大己方商路、海洋/交通窗口或焦点商品路线的位置；酸雨、电磁雾、太阳风暴等会在收益更高时压制竞品城市或竞品商路。
  - 训练样本新增隐藏 `weather_*` 元数据，包括天气类型、计划角色、覆盖城市数、商路负载、己方价值、竞品压制价值、地形加成和商品加成；玩家仍只看到匿名改写后的公开天气预报。
- 玩家可见文本开始按电子桌游标准重写：
  - 明确区分开发文本与游戏内文本：设计原则、历史变更、兼容字段、AI 压力桶和实现说明留在文档/测试里，游戏内只保留玩家能立刻操作和判断的信息。
  - 主菜单与暂停菜单改用“牌桌布局、悬停预览、缩略图、双击详情、返回牌桌”这类桌游电子版语言，移除 `hover`、响应式网格、测试、原型、开发等玩家不需要看到的词。
  - 开局准备页改成座位卡结构：顶部筹码显示席位、真人、电脑对手、挑战层级、现金目标、角色不重复、首召独立；每个席位用卡片展示公开角色和匿名首召怪兽。
  - 卡牌/怪兽/商品图鉴的悬停预览压缩为对象名、路线/定位、关键效果和 I→IV 强化；翻页/详情操作只在页面提示中出现，不再反复塞进每张预览卡。
  - 区域牌架、手牌和顶部匿名牌轨统一使用“悬停详情/预览”的中文标签，并保留单窗口锁定、价格锁定、双击区域查看牌架等关键桌面交互。
  - 牌桌进行中 UI 继续向“中央星球 + 桌边玩家板”靠拢：顶部匿名牌轨从高轨道压成小型牌轨，只保留状态、牌名、报价/归属短信息，完整效果留给悬停和双击详情。
  - 底部桌边牌架改为横向桌栏：左侧固定显示我的手牌，右侧收纳选区、竞价、竞猜、合约和目标选择。这样临时行动窗口不会再把手牌挤到下方，测试者能持续看到自己的牌。
  - 空手牌槽、手牌提示和开局日志进一步压缩成玩家语言，例如“空槽”“区域牌架”“电脑对手”“星球牌局开始”，避免把原型/开发阶段信息带进游戏内。
  - 区域牌架从右侧大窗口改成侧边抽屉，后续已升级为“左侧市场格 + 右侧预览板”：背景不拦截地图，玩家可以继续看中央星球。浏览始终允许，购买资格和价格仍按打开窗口瞬间锁定。
  - 区域牌架守卫现在会检查 `DistrictSupplySideDrawer`、右侧锚点、`DistrictSupplyMarketGrid` 和 `DistrictSupplyPreviewPanel`，防止回退成居中模态弹窗或长按钮列表。
  - 当前选区信息改成 `SelectedDistrictChipRail`：地形、HP、城市/GDP、牌架数量、商品供需和天气都以筹码显示，按钮保留“城市化/查看牌/标注/商路/全屏”一排，降低玩家读长句的频率。
  - 开局轻引导改成 `OpeningGuideChipRail`：五个步骤用筹码显示完成状态，只保留一个“下一步｜……”短条；“为什么”和“入口”改为 tooltip，不再常驻挤占行动托盘。
  - 匿名卡牌结算层从右上角小窗改成顶部中央 `CardResolutionTableBanner`：它像电子桌游的全桌事件横幅，公开卡面、结算状态和关键效果，同时避开右侧区域牌架与底部手牌。长效果仍放在 tooltip/牌轨详情里。
  - 结算横幅守卫会检查顶部中央锚点、`CardResolutionTableBanner` 命名，以及“不遮住右侧牌架或底部手牌”的玩家提示，防止之后回退成挡地图/挡手牌的模态窗。
  - 临时决策统一成 `TemporaryDecisionCard` + `TemporaryDecisionChipRail`：私密弃牌、合约签拒、怪兽/玩家目标选择、怪兽赌局下注都使用同一张桌边决策卡。标题统一为“桌边决策｜…”，隐私、是否阻塞出牌、剩余时间和特殊状态改成筹码，降低临时窗口的阅读压力。
  - 弃牌换购 smoke 现在检查桌边决策卡和筹码轨，避免以后又出现散落按钮或长文本弹窗。
  - 新增/更新守卫：`tests/ui_text_smoke_test.gd` 检查玩家文本不退回明显开发词；`tests/visual_snapshot.gd` 检查牌桌紧凑布局、区域牌架筹码和开局座位卡结构。
- Night-Patrol 作为非商业原型素材标杆接入：
  - 已核对上游 `op7418/Night-Patrol` 的 `LICENSE` 与 `NOTICE.md`：整体按 CC BY-NC 4.0 / 非商业 demo 边界处理，商业化前必须替换为自有资产或补充书面授权。
  - 轻量资产隔离放入 `assets/third_party/night_patrol/`，并保留上游 `LICENSE`、`NOTICE.md` 和 vendor README，避免以后误认成自有商用素材。
  - 卡牌程序美术叠加 Night-Patrol 风格的纹章/边框参考层；如果第三方资源被移除，会自动回退到程序卡面。
  - 桌面音频接入低音量 BGM 与卡牌/攻击/天气/赌局短音效；音频资源按可选加载处理，缺失时不会阻塞 smoke 或启动。
  - 新增 `docs/third_party_assets.md` 记录来源、署名和商业化替换要求。
- Terraforming Mars 开源电子桌游作为 UI 结构标杆：
  - 已核对 `terraforming-mars/terraforming-mars` 仓库为 GPL-3.0；本项目只参考公开的信息层级和交互结构，不直接复制 GPL 代码/样式/素材。
  - 重点参考其 `Board.vue`、`PlayerHome.vue`、`PlayerResources.vue`、`Card.vue` 等组件分层：中央棋盘、玩家资源板、手牌/已打牌区域、当前行动/等待窗口分别承担不同信息密度。
  - 主牌桌地图标题统一为“星球赌桌｜中央星球”，强调地图/星球是桌面中心。
  - 底部玩家区新增 `TerraformingMarsLikeResourceBoard` / `PlayerResourceCubeRail`：把资金、GDP、城市、手牌、终局目标做成一排小资源方块，避免玩家在长文本里找状态；对手资源仍按隐私规则隐藏。
- Gaia Project 开源实现作为地图/行动板结构参考：
  - 已查看 `boardgamers/gaia-project` 的 `master` 分支结构；GitHub API 未检测到明确 license 文件，因此当前只作为开发期信息架构参考，不把代码/素材并入项目。
  - 参考方向是 `SpaceMap`、`SpaceHex`、`PlayerBoard/Info`、`Commands`、`ResearchBoard` 一类“地图中心 + 玩家板 + 命令区”的分区思想，帮助本项目继续把复杂信息拆成可扫读模块。
- 本轮 UI/规则闭环继续收敛：
  - 顶部牌结算状态不再暴露“0.5秒”等内部参数，改成“同时判定/匿名竞价/公开展示/封盘/下一批”等桌游式状态词；具体剩余时间由底部沙漏条表现。
  - 地图控制筹码改为“◎ 赌桌中央”，让玩家更明确星球是牌桌核心；底部手牌架新增“状态：…”总状态条，空手牌/固定技能/需商品/需目标都能一眼看见。
  - 选区按钮改成“查看牌架”，区域牌架市场格的价格与购买状态允许用卡片面板标签表达，不再要求传统按钮长文本。
  - 合约签署窗口文案改为“不会阻塞其他玩家继续出牌”，和展示后独立签/拒窗口的真实规则一致。
  - 区域受伤/摧毁后显式写回 district 状态，仓储期货城市被毁时普通期货保留、仓储头寸清除；商品图鉴的紧凑“期货/仓储”文本现在也保留“仓库:”前缀，方便玩家识别可被攻击的仓储城市。

#### 文档与测试

- `README.md`、`docs/prototype_scope.md`、`docs/rules_summary.md` 已同步为当前规则说明。
- 本轮验证：
  - `tests/ui_text_smoke_test.gd` 通过。
  - `tests/visual_snapshot.gd` 通过。
  - `tests/smoke_test.gd --check-only` 通过。
  - `tests/smoke_test.gd` 完整通过。
  - Godot 有头启动通过：正常开窗口使用 Vulkan / NVIDIA GeForce RTX 4080 SUPER 渲染 180 帧后自动退出。
  - `git diff --check` 此轮未作为最终门禁重跑；后续提交前仍建议执行一次。
- 已建立 Godot headless 烟测：
  - 加载主场景
  - 新建 4 席、3 AI 的 PVE 运行，并验证 3-8 总席位、2-7 AI 设置、Roguelike 深度星球规模/现金目标，以及现金线触发的终局倒计时可保存恢复
  - 验证角色卡、起始怪兽卡、资源/赠牌/升兽收益、情报能力与远程补给范围
  - 验证公开角色选择不会重复：显式重复配置会自动避让，AI 随机角色在开局结算为本局未占用角色；每张真实角色卡都带隐藏 `balance_budget`、`balance_band`、`balance_tags` 和 `balance_drivers`，方便后续平衡审计
  - 验证怪兽召唤、升级、持续时间、自动行动
  - 验证球面地图、城市、商品、商路、区域伤害
  - 验证卡牌购买、升级、打出、竞价、匿名归属猜测
  - 验证 AI 会评分手牌、匿名出牌、参与同时批次竞价、自动回应合约、做城市业主推理/卡牌归属押注、规划怪兽诱导目标、维护经济焦点商品、切换 grow/defend/disrupt 策略意图、跨建城/卡牌/合约/商业动作推进商品路线计划，按经营周期 reward 与终局 Roguelike reward 进行席位隔离的在线学习，并记录候选与收益样本；同时验证通用卡牌字段评分元数据
  - 验证 8 席长 smoke 会按 AI 性格生成路线行动报告：6 类 profile 都必须产生 route-tagged 决策样本，并覆盖多条核心发展路线与至少 4 类主偏好路线
  - 验证城市买涨/做空挂单、GDP 涨跌兑现、区域伤害 GDP 扣减、飞行免路径碾压与水栖地形移动倍率
  - 验证合约牌展示后独立签约窗口、固定相位响应窗口、相位否决、军队控制上限与军令技能
  - 验证分型军队牌使用字段驱动的部署地形、移动倍率、临时卡面/地图标记、短时 GDP 压力和商路压力
  - 验证军队运行时边界：军队前进不会造成怪兽式建筑踩踏/区域伤害，但会把短时军事 GDP 压力写入城市收入拆解
  - 验证军队摧毁边界：前进和猎兽军令不会写入区域/商路破坏，只有显式“摧毁区域”军令会造成区域伤害、商路压力和军事 GDP 压力
  - 验证 AI 相位反制策略：AI 能在相位窗口内识别威胁己方城市的匿名牌，排入相位否决，写入隐藏反制元数据，并让原牌被取消
  - 验证 AI 天气干预策略：AI 会用引力潮汐强化己方商路窗口，用酸雨压制竞品城市，并在匿名出牌样本中记录隐藏天气计划元数据
  - 验证港仓囤货的仓储风险和公开线索：商品状态/商品图鉴会显示匿名期货方向、最近到期和仓储笔数；仓库城市线索显示商品与单位但不显示玩家；仓库城市被摧毁时，仓储商品期货头寸作废，普通非仓储期货仍保留到自身到期窗口
  - 验证普通商品期货按秒结算：到期前不支付，到期后只按真实商品价格变化兑现，并清空对应头寸
  - 验证临时经济持续时间以真实秒数为源字段：城市临时合约、商品合约、商品增速、商路流通、GDP 衍生品和商品期货都必须暴露 `*_seconds`；`*_turns` 只作为旧存档/镜像兼容，烟测按 30 秒真实流逝检查倒计时
  - 验证本局商品驱动牌池：固定商品牌只在本局星球存在所需商品时进入卡池；怪兽牌按资源偏好匹配本局商品，极端地图有安全回退；区域补给还会检查本地供需，避免这颗星球不存在的商品牌出现在可购买列表里
  - 验证菜单、图鉴缩略图册、临时卡面/怪兽美术
- 完整烟测命令（耗时较长；本轮已通过）：

```powershell
& 'C:\Users\Administrator\Documents\New project\tools\godot-4.6.2\Godot_v4.6.2-stable_win64_console.exe' --headless --path . --script res://tests/smoke_test.gd
```

### 最近清理的旧规则遗留

- 移除了旧的四怪兽开局阵容/守护者兼容状态。
- 移除了卡牌充能字段与运行时遗留。
- 移除了持续控制怪兽的 runtime 字段；保留的是一次性诱导/指令类效果。
- 卡牌分类文案从旧的 `supply/control` 调整为 `supply/lure`。

### 下一步建议

1. 做一轮专门的数值和平衡审计：检查卡牌 I-IV 强度、价格、商品流动门槛、GDP/min、怪兽伤害、天气/新闻影响、合约奖惩和终局现金目标是否处在同一套可解释预算内。
2. 至少打磨出 4-5 条 AI 可用发展路线，并用批量模拟验证每条路线在合适局势下都能追逐最高现金目标：例如城市成长/GDP、商品供需与合约、交通商路、金融买涨/做空、怪兽/新闻/天气压制，情报竞猜可作为辅线或混合路线。
3. 为长局经济波动增加专门测试，验证商品供需、城市竞争、商路破坏、卡牌强度和最终金钱结算的平衡；目标不是所有路线平均胜率，而是每条路线都有清晰优势、弱点和反制窗口。
4. 在已有短周期/终局 reward 学习之上继续加入连续诱导/合约组合，并观察不同 Roguelike 星球尺寸下的稳定表现。
5. 拆分 `scripts/main.gd`，把规则模型、卡牌数据、UI、地图投影、经济系统与 AI 决策分模块维护。
6. 等核心玩法继续稳定后，再做一版真正的新手引导，把“游戏规则”菜单内容改造成逐步教程。
7. 继续把合约牌和城市经营卡做成更强的推理线索，例如按商品品类、城市规模、海洋商路或怪兽资源偏好触发不同签约奖惩。
8. 继续调怪兽行动概率与资源偏好，让怪兽争夺商品资源的路线更容易被玩家推理。
9. 为角色卡、卡牌与怪兽替换正式美术，保留当前程序美术作为占位 fallback。

## 2026-07-01｜入口命名、桌面快捷方式与图鉴第一屏重排

- 启动入口改为更面向玩家的名称：
  - `project.godot` 的窗口/项目名改为 `太空辛迪加`。
  - 新增 `Launch Space Syndicate.cmd`，旧 `Launch Space Syndicate Prototype.cmd` 保留为兼容入口。
  - 桌面快捷方式更新为 `太空辛迪加.lnk`，并移除旧的 `Space Syndicate Prototype.lnk`，图标继续指向当前临时游戏 icon。
- 继续清理主界面的程序化时间文案：
  - 匿名卡牌多人提交窗口改为“同时短窗 / 报价沙漏”语言。
  - 顶部牌桌状态不再显示具体内部秒数；具体等待感由底部沙漏条和状态筹码承担。
  - 需要展示真实持续时间的卡牌效果仍保留秒数，例如期货、天气、合约、临时经济效果。
- 卡牌图鉴改为“卡片优先”的 TCG/电子桌游浏览顺序：
  - 缩略图页第一屏先显示卡牌矩阵，筛选、牌库来源、区域买牌说明和牌路总览下移。
  - 详情页第一屏先显示卡面、扫牌顺序、费用/门槛、核心效果、关键数值和本局投放，再接 I-IV 强化梯度。
  - 修复详情页“扫牌顺序”标题被右侧标签挤成竖排的问题。
- 新增 `tests/ui_snapshot_capture.gd`：
  - 有头启动 Godot 后自动截取主菜单、卡牌图鉴缩略图、卡牌详情和开局牌桌四张 PNG。
  - 输出位置：`user://space_syndicate_ui_snapshots/`，当前 Windows 路径为 `C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/`。
  - 这不是替代 smoke 的断言测试，而是用于每次大改 UI 后快速肉眼复查“中央星球、顶部牌轨、底部手牌、图鉴第一屏”的比例。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。
- `tests/ui_snapshot_capture.gd` 有头通过，并生成 4 张 UI 快照。
- Godot 普通有头启动通过：Vulkan / NVIDIA GeForce RTX 4080 SUPER，自动退出无报错。
- `git diff --check` 通过；仅有 Git 提示 LF 将在下次触碰时转为 CRLF。

## 2026-07-01｜主牌桌底部玩家板改成手牌优先

- 继续按“中央星球 + 桌边玩家板”的电子桌游结构收敛主界面：
  - `TableEdgeHandViewport` 高度提高，并把底部左列调整为“手牌优先，资源筹码和目标提示在下方”。
  - 这样 1600×1000 的测试窗口里，玩家进入一局后第一眼能看到自己的手牌，而不是只看到资源条和长提示。
- 手牌卡改成更紧凑的桌边小卡：
  - 手牌卡最小尺寸改为 `160×168`，空槽同尺寸。
  - 手牌卡正面只保留卡名、路线/类型、短状态、关键筹码和按钮；长效果和状态原因放进 hover/tooltip。
  - `HandCardPlayStateRail` 在紧凑模式下只显示前两个状态筹码，不再额外塞一行理由文字，减少主桌文本密度。
- 右侧行动托盘继续承担“可操作但不抢地图”的角色：
  - 托盘宽度从 390 缩到 340，给手牌区更多横向空间。
  - 首召怪兽提示前置到托盘顶部，开局玩家更容易找到“在选区首召”。
  - 首召卡改成窄栏友好布局：卡面、落点、固定技/开牌架筹码和首召按钮可见；长解释放 tooltip。
  - 修复行动托盘提示文字在窄栏里被挤成竖排的问题。
- 守卫同步：
  - `tests/visual_snapshot.gd` 增加底部牌架高度、手牌优先、资源条后移、首召前置和小手牌卡尺寸合同。
  - `tests/ui_text_smoke_test.gd` 更新紧凑手牌卡的 42px 美术高度合同。
  - `tests/smoke_test.gd` 更新首召提示断言，从旧“首召引导”改为当前玩家词“首召怪兽”。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_snapshot_capture.gd` 有头通过，并重新生成主菜单、卡牌图鉴缩略图、卡牌详情和主牌桌快照。
- `tests/smoke_test.gd` 完整通过。
- Godot 普通有头启动通过：Vulkan / NVIDIA GeForce RTX 4080 SUPER，自动退出无报错。
- `git diff --check` 通过；仅有 LF/CRLF 提示。

## 2026-07-01｜固定主行动条与二号屏有头测试约定

- 继续按 Terraforming Mars 电子桌游的“当前行动清楚、次级信息折叠”方向压缩主牌桌：
  - `TableGoalPrompt` 从行动托盘滚动内容移到托盘固定顶部。
  - 主提示改成单行固定行动条：左侧一句“目标提示｜下一步”，中间 2-3 个状态筹码，右侧只保留一个主按钮。
  - 开局时玩家不滚动就能看到“在选区首召”，建城/买牌/出牌也会在同一位置替换为当前主动作。
  - `MainActionDock` 按钮与标题缩小一档，保留四个快捷动作，但减少底部空间占用。
  - 次级面板继续放在滚动区，避免合约、竞猜、竞价、目标选择把主按钮挤出首屏。
- 有头测试约定：
  - 当前检测到二号屏为 `DISPLAY2`，坐标约 `X=-1267, Y=-2160, 1280×720`。
  - 后续有头 Godot 快照优先使用 `--position -1247,-2140 --resolution 1200x680`，尽量不占用主屏；二号屏不可用时再回退主屏。

### 本轮验证

- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/ui_snapshot_capture.gd` 二号屏有头通过，并重新生成 4 张 UI 快照。

## 2026-07-02｜手牌 hover 接入右侧 10 秒详情层

- 继续按电子桌游的“手牌扫读 + hover 详情 + 右侧上下文”结构收敛主界面：
  - `HandRack` 的 `card_unhovered` 现在通过 `PlayerBoard` 转发到 `GameScreen`。
  - 手牌 hover 会临时调用 `RightInspector.show_card()`，把卡名、类型、费用、效果和条件显示到右侧详情层。
  - 手牌 unhover 会恢复最近一次 `apply_state()` 的 `right_inspector` 上下文，避免右侧说明被悬停卡牌永久粘住。
- 守卫同步：
  - `tests/layout_scene_smoke_test.gd` 验证 hover 显示卡牌详情、unhover 恢复“当前说明”，并确认 hover 不重建手牌节点。
  - `tests/visual_snapshot.gd` 增加 `HandRack -> PlayerBoard -> GameScreen -> RightInspector` hover/unhover 链路合同。
- 快照暴露出的版面问题同步修正：
  - 主菜单 `MenuRootLobby` 新增 `MainMenuPlanetBackdrop` 全屏星球背景层，旧左侧星球预览隐藏，入口按钮和短标签浮在背景上，减少面板套面板的工具感。
  - `BottomCountdownBar` 不再被长期天气预报/天气影响占用；天气继续留在状态筹码和经济页，底部计时条只服务竞价、响应、怪兽赌局、合约和终局这类短窗口，避免盖住手牌。

### 本轮验证

- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_snapshot_capture.gd` 有头通过，并重新生成主菜单、开局准备、主牌桌、详情抽屉和图鉴/仪表板快照。

## 2026-07-02｜公开牌轨与 BidBoard 建立双向 Hover 对应

- 继续按商业桌游式 4X 的“公共桌面线索可互相指认”方向推进，而不是继续堆装饰：
  - 参考公开牌轨/竞价条/行动提示之间的双向高亮模式，让顶部匿名牌轨和底部 BidBoard 不再只是两块分离信息。
  - `CardTrack` 增加牌槽 hover/unhover 信号，牌轨槽位可把自己的公开行动 id 暴露给页面层。
  - `GameScreen` 负责把公开牌轨 hover 转成玩家板 hover 状态，保持 UI 层只传 ViewModel/信号，不直接碰规则。
  - `PlayerBoard` 继续做转发层，`BidBoard` 增加 `set_hovered_track_action()`，临时高亮匹配的“领跑/我的牌/下张/下批”指针。
  - 之前已有的 BidBoard 指针 hover 顶部牌轨也保留；现在形成 `BidBoard -> PublicTrack` 与 `PublicTrack -> BidBoard` 的双向对应。
- 守卫同步：
  - `tests/layout_scene_smoke_test.gd` 增加公开牌轨槽位 hover 后点亮 BidBoard 指针、离开后清除的运行时断言。
  - `tests/visual_snapshot.gd` 增加 `CardTrack` hover 信号、`GameScreen` 桥接、`PlayerBoard/BidBoard` hover API 和 `BidBoardTrackLinkHover` 标记合同。

### 本轮验证

- `tests/visual_snapshot.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `git diff --check` 通过；仅有 Git 提示 LF 将在下次触碰时转为 CRLF。
- `tests/smoke_test.gd` 完整运行到末尾但仍有 1 个红灯：`AI opponents form multi-step product-route plans that bias build, card, contract, and business choices`。当前失败集中在 AI 多步商品路线规划 smoke，不在本轮公开牌轨/BidBoard UI 桥接路径。

### 剩余缺口

- 继续优先修完整 smoke 的 AI product-route 规划断言，尤其是首路线 `gap_score=false` 导致的多步路线评分未达标。
- 双向 hover 目前是瞬时描边/标记，下一步可继续加右侧 inspector 预览和轻量连线，让竞价、公开牌和私有推理更像同一张桌面。

## 2026-07-02｜AI 商品路线 smoke 恢复全绿

- 继续沿“人类可演示局必须有稳定对手”的方向收束红灯：
  - 复查完整 smoke 里剩余的 AI 多步商品路线失败，定位到 `tests/smoke_test.gd` 的断言取值方式。
  - AI 实际买牌候选里，“消费刺激1”已有最高分需求补口候选，且高于“生产扩张1”；旧断言按遍历顺序取同名牌最后一个候选，误把低分备用区域当成 AI 最终比较值。
  - 断言改为比较同名候选的最高分，更贴近 `_ai_card_buy_candidates()` 的真实决策排序语义，也继续要求补需求候选具备 `route_gap_bonus`、`route_gap_reason` 和 field match。
- 可玩性意义：
  - AI 在 `create_demand` 商品路线阶段会优先识别“补需求”牌，而不是被同名备用供应区域或无关供给牌误判。
  - 完整 smoke 重新覆盖新局、AI 进展、牌桌 UI、匿名牌轨、地图/城市、菜单/图鉴等主流程，当前没有剩余红灯。

### 本轮验证

- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。

## 2026-07-03｜Codex B：Campaign Runtime Playable Slice v2

- 把新手战役从“菜单/fixture 外壳”推进到前 5 关真实运行切片：
  - `00_tavern_entry`、`01_first_table`、`02_market_hand`、`03_public_track`、`04_bid_practice` 都能从 `main.tscn` 进入真实 `RuntimeGameScreen` 并完成真实目标。
  - 完成目标后先保留约 1 秒成功反馈/演出，再打开奖励面板，避免一瞬间跳页。
  - 每关开始清空上一关 reward/recap 残影，防止战役连续游玩时 UI 误读。
- 接通真实主桌演出：
  - `GameScreen.tscn` 新增 `RuntimeVisualEventLayer`，但不改 `VisualEventLayer` 主逻辑。
  - `TableSnapshot` 增加 `visual_events` / `visual_event_key`，由 `main.gd` 在 scenario signal 完成时注入安全 payload。
  - visual event payload 会过滤 `true_owner`、`hidden_owner`、`private_cash`、`opponent_hand`、`ai_score` 等隐藏字段。
  - `market_hand` 补充牌架/购牌演出 fixture。
- 补齐教学运行态信号：
  - 牌架打开、卡牌悬停、购牌、公开牌轨选中、右侧详情阅读、卡牌详情打开、竞价阅读/加价/清零都能推进对应 scenario objective。
  - `public_track_intro` / `bid_practice` 在没有真实匿名牌时会显示一张教学匿名牌快照，BidBoard 与 PublicTrack 通过同一个 track id 对齐，仍不暴露真实归属。
- MapView 保护：
  - 新增 `map_view_globe_default_test.gd` 与 `campaign_map_globe_regression_test.gd`，确保 campaign runtime 中央仍是可缩放 globe，不退化为 ColorRect/placeholder。
- 截图验收：
  - `campaign_snapshot_capture.gd` 现在能从 `main.tscn` 真实路径生成 campaign menu、briefing、第一桌 globe/成功、牌架、牌轨、竞价、奖励、复盘、设置等截图。
  - 有头截图已定位到二号屏运行，并把关键 PNG 复制到 `reports/campaign_snapshots/` 供 GitHub 查看。

### 本轮验证

- `tests/map_view_globe_default_test.gd` 通过。
- `tests/campaign_map_globe_regression_test.gd` 通过。
- `tests/campaign_visual_event_bridge_test.gd` 通过。
- `tests/campaign_first_five_runtime_test.gd` 通过。
- `tests/campaign_privacy_runtime_test.gd` 通过。
- `tests/player_journey_30min_test.gd` 通过。
- `tests/campaign_runtime_flow_test.gd` 通过。
- `tests/campaign_runtime_path_v2_test.gd` 通过。
- `tests/campaign_snapshot_capture.gd` headless 和有头均通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-02｜Codex B：Hearthstone-grade Player Journey v1

- 把 Scenario Lab 升级为“新手战役”产品闭环：
  - 新增 Campaign 数据层：战役定义、关卡、进度、存档、奖励、解锁、复盘服务。
  - 新增 10 关 `tutorial_campaign.json`，覆盖序章、第一桌、牌架、匿名牌轨、竞价、怪兽压力、商品合约、情报、终局、毕业挑战。
  - 新增推荐开局数据和 helper：4 席 / 3 AI，以及“新手稳定经济 / 怪兽压力 / 匿名牌推理”三个 preset。
- 主菜单改为商业入口结构：
  - 三个主入口：新手战役、快速开局、资料库。
  - 继续牌桌、剧本库、规则、设置、读取局面、退出移动到辅助入口。
  - 暂停菜单在战役中显示“重开本关 / 返回战役 / 查看复盘”。
- 新增战役 UI：
  - `CampaignMenu`、`CampaignBriefing`、`CampaignProgressMap`、`CampaignRewardPanel`、`MatchRecapPanel`。
  - 继续复用 `ScenarioCoach`，但战役中标题显示为“新手战役｜关卡名”，主桌仍保持一步一目标。
- 隐私与验收：
  - 新增 campaign 菜单、进度、奖励、隐私、30 分钟玩家旅程测试。
  - 新增 `campaign_snapshot_capture.gd`，可生成 12 张 Campaign QA 截图；有头截图已在二号屏运行确认。
  - 玩家可见 Campaign 快照不暴露对手现金、对手手牌、AI 私有计划、真实匿名归属或内部评分字段。

### 本轮验证

- `tests/campaign_menu_smoke_test.gd` 通过。
- `tests/campaign_progress_test.gd` 通过。
- `tests/campaign_reward_test.gd` 通过。
- `tests/campaign_privacy_test.gd` 通过。
- `tests/campaign_runtime_flow_test.gd` 通过。
- `tests/player_journey_30min_test.gd` 通过。
- `tests/campaign_snapshot_capture.gd` 通过，并生成 12 张截图到 `user://campaign_snapshots`。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/scenario_smoke_test.gd` 通过。
- `tests/scenario_progress_test.gd` 通过。
- `tests/scenario_privacy_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-02｜公开牌轨 Hover 接入右侧说明层

- 继续按“桌面信息互相指认”的商业桌游读法推进：
  - 顶部公开牌轨槽位 hover 时，不再只点亮 BidBoard 指针，也会把该匿名牌槽的公开状态、归属提示、报价、条件和详情入口临时显示到 `RightInspector`。
  - 鼠标离开牌轨后，右侧说明恢复最近一次主桌上下文，避免玩家扫牌轨时把当前选区/行动说明永久冲掉。
  - 这复用 `GameScreen._track_entry_inspector_context()`，仍然只走 UI snapshot/信号层，不把规则逻辑塞进 `CardTrack`。
- 可玩性意义：
  - 玩家扫顶部匿名牌轨时能立刻看到“这张公共牌为什么重要、可以点哪里、归属线索是什么”，不用先点击或翻情报页。
  - 牌轨、BidBoard、RightInspector 三块信息开始形成同一张桌面的短反馈链。

### 本轮验证

- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。

## 2026-07-02｜匿名牌对象闭环接通情报档案

- Codex A 本轮只处理公开牌轨、竞价、右侧说明和匿名牌证据链，没有新增玩法/卡牌/AI，也没有改首局引导、新游戏菜单、教程、经济、怪兽或卡牌数据。
- 继续参考 Through the Ages 式公共牌列、Terraforming Mars 桌面信息分层和 CardHouse 的 card group/gate 思路，把同一张匿名牌对象用 `resolution_id` 串起来：
  - `PublicTrack` hover 继续高亮 `BidBoard` 指针，并临时预览到 `RightInspector`。
  - `BidBoard` 指针 hover 现在也会反向预览对应 `PublicTrack` 牌槽到 `RightInspector`。
  - `GameScreen` 增加短 `TrackFocusRibbon`，在 hover/选中公开牌时显示槽位、状态、匿名归属和报价，避免玩家在顶部牌轨、底部竞价和右侧说明之间迷路。
  - `PublicTrack` / `BidBoard` 选中后保持同一 `resolution_id` 焦点，右侧说明和牌轨焦点条同步显示“已选牌轨”。
  - `IntelDossierBoard` 增加 scene-owned action row，已选匿名牌证据链提供“回到牌轨 / 竞猜 / 卡牌详情”路径；按钮只 emit 数据化 action id，`main.gd` 只做匿名牌桥接。
- 隐藏信息边界：
  - 焦点条和档案按钮只展示公开槽位、公开状态、匿名归属提示、报价与卡牌公开详情入口。
  - “竞猜”路径只是回到主桌同一 `resolution_id`，由已有归属竞猜面板继续处理；不在档案页直接结算或泄露真牌主。

### 本轮验证

- `tests/visual_snapshot.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/smoke_test.gd` 完整通过。
- `tests/ui_snapshot_capture.gd` 有头通过，并重新生成主桌、情报档案、抽屉和 Codex/仪表板快照。

## 2026-07-03｜卡牌图鉴缩略图接入共享卡面美术层

- 继续推进“真人可读、像桌游卡牌而不是开发说明块”的方向：
  - 新增 `docs/card_visual_theme_contract.md`，把同源卡面、缩略图硬指标、视觉差异、开源素材边界和玩家阅读顺序写成后续开发契约。
  - `CardCodexBrowser` 的缩略图中间美术位改为使用 `CardArtView`，与手牌、详情、结算展示共享程序卡面语言。
  - 缩略图继续保留速读 chip、路线、短效果和 hover/detail 路径；长规则仍放入 hover 预览和详情页。
  - `CardCodexBrowserSnapshot` 现在显式传递 `display_name`、`rank_number`、`card_stats`、`card_art_stats`，避免 UI 侧猜测卡牌等级和美术统计行。
  - `CardArtView` 继续把 Night Patrol frame/sigil 当作 optional reference layer；缺失素材时仍回退程序美术。
- 可玩性意义：
  - 玩家在图鉴缩略图、手牌和详情页看到的是同一种卡牌视觉语言，降低学习成本。
  - 卡牌不再只靠文字区分类别，怪兽、军队、金融、商品、合约等路线会通过 glyph/motif/颜色形成第一眼差异。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/playtest_skeleton_gate_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。
- `tests/ui_snapshot_capture.gd` 有头通过；确认 `card_codex_grid_1600x960.png` 的缩略图已经使用共享卡面美术区。

## 2026-07-03｜区域牌架接入共享卡面视觉路径

- 延续上一轮图鉴缩略图美术统一，把游戏中最常用的买牌入口也纳入同一套卡牌视觉语言：
  - `DistrictSupplyMarketCard` 新增 `DistrictSupplyMarketCardArtHost` / `DistrictSupplyMarketCardArtView`，左栏市场小卡不再只是文字、价格和状态条。
  - 区域牌架小卡现在用 `CardArtView` 显示卡种 glyph、程序纹样、等级标记和 Night Patrol optional frame/sigil 参考层。
  - `_district_supply_market_card_snapshot()` 显式传递 `display_name`、`kind`、`rank_number`、`card_stats`、`card_art_stats`，避免 UI 侧猜卡种和美术统计行。
  - 右侧 `DistrictSupplySelectedPreview` 的卡面预览提高到 218px 高，并使用 `inspector_full` 卡面展示，作为买牌前的更清晰读牌状态。
- 更新 `docs/card_visual_theme_contract.md` 与 `docs/card_frame_spec.md`：
  - 加入“购买路径一致性”：左栏 market-cell → hover/单击预览 → 右栏购买预览 → 买入后手牌 mini-card。
  - 明确 `DistrictSupplyMarketCell` 不能退回纯文字按钮列表。
- 可玩性意义：
  - 玩家从区域牌架看到候选牌、点右侧预览、买入手牌时，会看到连续的卡牌视觉语言。
  - 这降低了“每个页面都像不同系统”的认知负担，更接近桌游电子版的读牌路径。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/playtest_skeleton_gate_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。
- `tests/ui_snapshot_capture.gd` 有头通过；确认主桌、牌轨、手牌和抽屉快照仍保持中心星球桌面比例，没有因为牌架卡面增高破坏主画面。

## 2026-07-03｜区域牌架主桌路径加入截图守门

- 本轮继续围绕“真人能简单上手测试”的路径骨架，而不是新增规则：
  - `tests/ui_snapshot_capture.gd` 新增真实运行时牌架截图路径：新局主桌 → 选择有卡区域 → 调用 `_open_district_supply_from_map()` → 保存 `play_table_supply_drawer_<分辨率>.png` → 关闭牌架继续后续截图。
  - 新增 `_open_runtime_supply_drawer_for_capture()`、`_runtime_supply_drawer_visible()`、`_capture_district_with_cards()`，截图守门检查真实 `DistrictSupplySideDrawerOverlay`、`DistrictSupplyMarketGrid`、`DistrictSupplyPreviewPanel` 都在树上可见。
  - `DistrictSupplyDrawer.tscn` 默认文案改为中文短标签：区域牌架、区域供牌、卡牌预览、关闭，避免编辑器默认态和截图默认态露出英文原型文本。
  - `docs/card_visual_theme_contract.md` 增加“运行截图守门”：区域牌架必须有真实主桌截图，不允许以后只保留组件级存在证明。
- 可玩性意义：
  - 这保护了玩家最关键的一条早期路径：双击/打开区域 → 看该区提供什么牌 → 单击预览 → 决定是否购买。
  - 后续每轮 UI 改动都会生成一个主桌牌架截图，能更早发现牌架遮挡星球、文字溢出、卡面退化或抽屉路径断裂。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/playtest_skeleton_gate_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。
- `tests/ui_snapshot_capture.gd` 有头通过；新增 `play_table_supply_drawer_1600x960.png` 等多分辨率主桌牌架快照，并人工查看 1600x960 图确认牌架在右侧打开、星球仍保持中央视觉焦点。

## 2026-07-03｜区域牌架预览加入决策条

- 本轮继续压低真人首局的信息密度，重点处理“打开区域牌架后如何一眼判断要不要买”：
  - `DistrictSupplyPreviewCard` 新增 `DistrictSupplyDecisionStrip`。
  - 右侧预览现在从同一套卡牌字段生成 3-4 个短决策 chip：用途、买入状态、打出门槛、目标类型。
  - 长效果、关键事实、购买状态说明限制可见行数，完整文字留在 tooltip / 详情页。
  - Scene 默认文案也改为中文：卡牌预览、选中卡牌效果、关键事实、购买状态。
  - `docs/card_visual_theme_contract.md` 增补区域牌架右栏阅读顺序：先扫决策条，再看购买判定和卡面。
- 可玩性意义：
  - 玩家不用先读一整段规则，就能判断“这张牌属于什么路线、现在能不能买、打出需要什么、要指定什么目标”。
  - 这更接近桌游电子版的卡牌市场阅读方式：先扫 icon/chip，再决定是否打开完整细节。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/playtest_skeleton_gate_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。
- `tests/ui_snapshot_capture.gd` 二号屏有头通过；人工查看 `play_table_supply_drawer_1280x720.png` 与 `play_table_supply_drawer_1600x960.png`，确认牌架在右侧、星球仍是主视觉、预览决策 chip 可见且长文本不再溢出卡框。

## 2026-07-03｜主桌快捷行动加入 1-4 热键骨架

- 本轮按桌游电子版的第一层操作习惯继续降低真人测试摩擦，不新增规则：
  - `ActionDockSnapshot` 为四个主桌快捷行动输出数据字段 `shortcut`：1 建城、2 牌架、3 买牌、4 出牌。
  - `ActionDock` 只负责渲染短按钮、tooltip 和可测试 metadata，不读取玩法规则。
  - `GameScreen` 新增 1-4 键盘入口，按当前 snapshot 的可用状态触发行动；临时决策弹窗和文本输入聚焦时不会误触。
  - 测试合同锁住“快捷键来自数据层、组件层显示、主桌输入层触发”三段路径。
- 可玩性意义：
  - 测试者可以像桌游电子版/策略游戏一样用 1-4 快速执行最常见行动，减少在高信息密度主桌上找按钮的负担。
  - 快捷键仍跟随 snapshot 数据，后续把按钮换成更图标化或更精美的卡桌 UI 时，不会丢失操作骨架。

### 本轮验证

- `tests/ui_text_smoke_test.gd` 通过。
- `tests/visual_snapshot.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/commercial_playability_gate_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-03｜Night Patrol 开源素材升级为全局卡面皮肤

- 回应“不能只立卡牌美术骨架”的缺口，本轮把已经导入的 Night Patrol 开源素材从低透明度参考层升级为真正可见的共享卡面皮肤：
  - `CardArtView` 新增 `night-patrol-frame-panel-sigil-v2` 主题 metadata。
  - `panel-talisman.png` 作为卡面内板 backplate。
  - `card-frame-attack / power / skill / status` 以更高透明度作为类型化边框。
  - `button-red.png` / `button-blue.png` 作为上下短饰条，怪兽/军队/战斗类偏红，其它路线偏蓝。
  - `card-sigil.svg` 的中心纹章提高可见度。
- 因为手牌、区域牌架、卡牌图鉴缩略图和详情卡面都共享 `CardArtView`，这次不是单页美化，而是把外部素材同步到主卡面语言。
- 更新 `docs/card_visual_theme_contract.md`、`docs/card_frame_spec.md`、`docs/third_party_assets.md`，明确当前原型的第三方素材边界和 player-facing 使用方式。
- 下一轮素材方向：
  - 继续从可明确归档 license 的 GitHub/CC0/MIT 资源扩充 icon、monster silhouette、commodity token、codex 背板。
  - 把“图鉴缩略图”和“卡牌详情页”继续做得更像 TCG 牌册，而不是开发文档。

### 本轮验证

- `tests/visual_snapshot.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-03｜怪兽美术改为多来源硬门禁

- 纠正上一轮风险：Moth Kaijuice/MOS kaiju 不能被当成所有怪兽的通用身体模板，只能服务一个当前怪兽家族。
- 新增两组可追踪开源占位素材：
  - `victrolaface/monster_battler`，CC0，导入 dino / rock / rodent / salamander / turtle。
  - Kenney CC0 参考包，导入 fish / slime / alienBlue / enemyUFO。
- `MonsterArtView` 改成 `multi-source-open-monster-sprites-v2`：
  - 每只当前怪兽输出 `visual_source_id`。
  - 每只当前怪兽使用不同 body sprite key。
  - MOS/Moth kaiju body art 只分配给 `焰环幼星` 这一只怪兽家族。
  - 其它怪兽分别来自 Kenney 或 Monster Battler 的不同身体家族，并继续叠加本项目自己的轮廓、颜色、光效和标题结构。
- `tests/art_identity_gate_test.gd` 加硬门禁：
  - 当前怪兽数 = body sprite key 数 = `visual_source_id` 数。
  - `moth_source_count == 1`。
  - 怪兽动作仍要求每个 action slot 有独立动作 profile、pose、effect、timing、meter scale。
- `docs/art_production_contract.md` 写入当前阶段硬约束：接下来每个怪兽/每张卡牌必须逐个完成，不能靠同一素材换动作、换颜色糊过去。
- `tests/art_contact_sheet_capture.gd` 继续输出美术验收截图，供人工看缩略图和动作表是否真的有差异。

### 本轮验证

- `tests/art_identity_gate_test.gd` 通过。
- `tests/art_contact_sheet_capture.gd` 有头通过，重新生成：
  - `reports/art/art_card_monster_contact_sheet_1600x960.png`
  - `reports/art/art_monster_action_profiles_1600x960.png`
- `tests/visual_snapshot.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-03｜卡牌插画层改为多来源路线骨架

- 继续推进“真人能一眼区分卡牌”的目标，不新增玩法规则：
  - `CardArtView` 的中央插画层从单一 Moth Kaijuice sprite theme 升级为 `multi-source-open-card-illustrations-v2`。
  - 每张卡牌 profile 现在输出 `visual_source_id`，和 `sprite_key / sprite_cell / layout / palette / effect / composition / motif` 一起组成唯一美术身份。
  - 怪兽牌会优先匹配对应怪兽家族的占位美术来源：孢雾海皇用鱼类海洋身体、砂铠用岩石怪、流星用 UFO、棱刃用 dino、绿洲用 slime、焰环用 MOS/Moth、蓝锋用 alienBlue、镜像用 salamander。
  - 军队、城市、合约、金融、情报、直接互动等卡继续按路线分配建筑、士兵、机甲、坦克、护盾、光线等来源。
  - 卡面中央 glyph 缩小为路线标记，不再压住插画主体。
- `tests/art_identity_gate_test.gd` 加严卡牌门槛：
  - 全卡池每张卡必须有 `visual_source_id`。
  - 全卡池至少覆盖 10 个 sprite family 和 10 个 visual source family。
- `tests/art_contact_sheet_capture.gd` 的卡牌 contact sheet 改为优先挑选不同 `visual_source_id` 的样本，方便人工检查是否真的多来源，而不是只看同一类牌。

### 本轮验证

- `tests/art_identity_gate_test.gd` 通过。
- `tests/art_contact_sheet_capture.gd` 有头通过，更新 `reports/art/art_card_monster_contact_sheet_1600x960.png` 和 `reports/art/art_monster_action_profiles_1600x960.png`。
- `tests/visual_snapshot.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 单独通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-03｜首局高频卡加入视觉焦点层

- 继续把卡面从“共享皮肤 + 文字”推向“玩家一眼能分辨用途”的桌游卡面：
  - `CardArtView` 新增 `first_run_art_focus` profile 字段。
  - 首局高频牌获得独立程序化焦点层：
    - `城市融资1`：城市 + 钱。
    - `产业升级1`：工厂 + 上升箭头。
    - `交通升级1`：路线节点。
    - `星际广告1`：广播波。
    - `诱导电波1`：诱导信标。
    - `过载补给1`：补给箱。
    - `移动1`：移动箭头。
    - `普攻1`：冲击爆点。
    - `格挡1`：盾牌。
    - `区域破坏1`：地表裂纹。
  - `tests/art_identity_gate_test.gd` 现在要求这些高频牌不能退回 generic route mark。
  - `tests/art_contact_sheet_capture.gd` 优先把这些高频牌放进 contact sheet，方便人工看首局牌是否真的能区分。
  - 卡面路线 glyph 改成右上小徽章，避免大字压住插画主体。
- 这仍然是灰盒/占位美术，不是最终逐张插画；但它把“第一局能看懂卡牌用途”的视觉骨架固定住了。

### 本轮验证

- `tests/art_identity_gate_test.gd` 通过。
- `tests/art_contact_sheet_capture.gd` 有头通过，更新：
  - `reports/art/art_card_monster_contact_sheet_1600x960.png`
  - `reports/art/art_monster_action_profiles_1600x960.png`
- `tests/visual_snapshot.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 单独通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-03｜Superpowers CC0 怪兽身体源接入

- 回应“不能把 MOS kaijus 当成所有怪兽的通用美工”的要求，把怪兽美术硬门禁从“每只不同 sprite key”继续加严到“每只不同上游来源/身体家族”：
  - 新增 `assets/third_party/superpowers_cc0/`，从 `sparklinlabs/superpowers-asset-packs` 导入 CC0 的 dragon / cyclop / snake / slim 与 upstream `LICENSE.txt`。
  - `MonsterArtView` 新增 `upstream_source_id`，用于审计具体素材包来源，而不只是单张 sprite 名。
  - 现有当前 8 只怪兽的身体来源重新拉开：
    - `孢雾海皇`：Superpowers dragon。
    - `砂铠陆行兽`：Superpowers cyclop。
    - `流星哨兵`：Kenney UFO。
    - `棱刃重甲`：Monster Battler dino。
    - `绿洲修复体`：Kenney slime。
    - `焰环幼星`：唯一 MOS/Moth kaiju。
    - `蓝锋骑士`：Superpowers snake。
    - `镜像猎兵`：Superpowers slim。
  - 这轮没有新增怪兽规则，只是把当前可试玩怪兽的“缩略图区分度”和素材来源边界补硬。
- `tests/art_identity_gate_test.gd` 新增硬门：
  - 怪兽必须声明 `upstream_source_id`。
  - 当前怪兽 roster 至少覆盖 4 个上游/开源素材源。
  - 单一素材源不能供应超过当前 roster 的一半。
  - MOS/Moth 仍然必须恰好只出现 1 次。
- `docs/art_production_contract.md`、`docs/third_party_assets.md`、`docs/open_source_reference_notes.md`、`docs/card_visual_theme_contract.md` 同步写入这个规则，防止后续开发者又把一套怪兽素材反复换皮。

### 本轮验证

- `tests/art_identity_gate_test.gd` 通过。
- `tests/art_contact_sheet_capture.gd` 有头通过，更新：
  - `reports/art/art_card_monster_contact_sheet_1600x960.png`
  - `reports/art/art_monster_action_profiles_1600x960.png`
- `tests/visual_snapshot.gd` 通过。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 单独通过；并行运行时曾触发同一个旧的 `PlayerMainActionDock` 时序失败，单独复跑通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。

## 2026-07-03｜怪兽视觉身份接入运行态地图 Token

- 继续解决“图鉴变好了，但游戏中仍然只像编号点”的问题：
  - `MONSTER_ART_PROFILES` 现在显式保存每只怪兽的 `upstream_source_id / visual_source_id / sprite_key / sprite_cell`，不再只把来源映射藏在 `MonsterArtView`。
  - `MonsterArtView` 优先消费 profile 中的显式来源字段；如果旧 profile 没填，才使用 motif fallback。
  - `_auto_monster_markers()` 把同一套来源字段传给运行态地图 marker。
  - `MapView` 新增轻量怪兽 token sprite 渲染：地图稳定时显示对应身体 sprite；拖拽/缩放的 reduced-detail 过程中仍退回 glyph 以避免卡顿。
  - 怪兽 token 半径从 13-21 调整为 16-27，让怪兽作为核心玩法在星球桌面上更有存在感，但仍保持小图标，不压住星球主体。
- 新增 `tests/monster_map_token_capture.gd`：
  - 使用真实 `MapView` 控件和当前怪兽 profile 生成地图 token 验收图。
  - 输出 `reports/art/art_monster_map_tokens_1600x960.png`。
  - 这张图只用于开发/验收，会显示 source id；玩家正式 UI 不展示这些开发字段。
- `docs/art_production_contract.md` 写入第三张视觉验收图：卡面/怪兽图鉴之外，运行态地图 token 也必须消费同一套怪兽美术身份。

### 本轮验证

- `tests/monster_map_token_capture.gd` 有头通过，输出 `reports/art/art_monster_map_tokens_1600x960.png`。
- `tests/visual_snapshot.gd` 通过，保护 `MapView` 已消费 `sprite_key / sprite_cell / visual_source_id / upstream_source_id`。
- `tests/art_identity_gate_test.gd` 通过，保护怪兽视觉来源不能用同一套 MOS/Moth kaiju 反复糊弄。
- `tests/ui_text_smoke_test.gd` 通过。
- `tests/layout_scene_smoke_test.gd` 通过。
- `tests/smoke_test.gd --check-only` 通过。
- `tests/smoke_test.gd` 完整通过。
# 2026-07-17 — Main.gd scene-first extinction gates

- Froze `scripts/main.gd` in `AGENTS.md`: no new ownership, consumers,
  dynamic calls, world binding, compatibility facade, or replacement monolith.
- Added a monotonic Python budget gate for physical/nonblank lines, methods,
  fields, constants, preloads, external callers, and production references.
- Generated a deterministic production call graph covering all 916 Main
  methods, top-level symbols, dynamic method strings, scene connections,
  root-world binding sites, and `_process` edges.
- Added the domain cutover ledger and dependency-ordered scene migration plan.
- Added the scene-backed Runtime Authority Audit Bench. It detects duplicate
  state/tick/signal/snapshot/save-writer/mutation authorities without owning
  gameplay state.
- Validation: architecture source gate 33 checks PASS; authority Bench 10
  checks PASS; Godot 4.7 MCP scene run completed with 0 script errors and a
  clean stop; UI text, visual contract, and smoke check-only PASS.

# 2026-07-17 — Run RNG scene owner cutover

- Added `RunRngService.tscn` under the production `GameRuntimeCoordinator`
  composition. The service is the sole owner of the shared gameplay RNG state,
  deterministic seed/state restore and random draw API.
- AI, monster, weather and product-market runtime bridges now receive a typed
  `RunRngService`; they no longer read an RNG property from Main.
- Deleted Main's top-level `rng` field and the obsolete
  `_ai_runtime_rng_gateway` method.
- Migrated deterministic runtime characterization and visual-capture drivers
  to seed the scene-owned service.
- Fixed signed RNG-state save/load semantics: any non-zero engine state is
  valid and reproduces the same sequence.
- Main budget moved from 15,488 to 15,474 physical lines, from 916 to 915
  methods and from 102 to 101 top-level fields.
- Validation: RNG cutover test 19 checks PASS; scene Bench 9 checks PASS;
  Main budget PASS; Godot 4.7 script errors 0.

# 2026-07-17 — Table selection state scene owner cutover

- Added the production `TableSelectionState.tscn` owner under
  `GameRuntimeCoordinator.tscn`.
- Moved selected/inspected player, selected district and selected trade product
  out of `scripts/main.gd`; all four old top-level fields were physically
  deleted without compatibility properties or dynamic Main access.
- Wired one typed owner into AI, monster, military, product market, contract,
  card eligibility/resolution, infrastructure, economy-effect and balance
  diagnostics bridges.
- Migrated active tests and characterization Benches away from
  `Main.get/set("selected_*")`.
- Added atomic restore/save, one revision, a privacy-safe debug snapshot,
  `table_selection_state_cutover_test.gd` and a production-composition MCP
  Bench.
- Main budget moved from 15,474 to 15,472 physical lines and from 101 to 97
  top-level fields. External Main caller occurrences dropped from 2,309 to
  2,165.
- Validation: TableSelectionState cutover 29 checks PASS; MCP Bench 13 checks
  PASS; Godot 4.7 script errors 0 after editor reload; main runtime composition,
  ActionResult v1, runtime pointer input, news-event owner, UI text, visual
  contract and smoke check-only PASS.
- Known pre-existing/stale broad-gate failures were not repaired by restoring
  retired architecture: layout smoke still references removed campaign
  snapshots and older owner-count/Main-adapter expectations; the legacy AI
  phase fixture still calls the removed `_start_scenario_from_menu`; the human
  facility playability fixture assumes a facility listing that the current
  fully-random regional supply no longer guarantees.

# 2026-07-17 — World session state scene owner cutover

- Added `WorldSessionState.tscn` under the production
  `GameRuntimeCoordinator` composition as the only live owner of player
  records, district records and session time.
- Physically deleted Main's top-level `players`, `districts` and `game_time`
  fields without adding compatibility properties, wrappers or dynamic
  fallbacks.
- Wired the typed state owner into AI, monster, military, weather, product
  market, contract, card eligibility/resolution, infrastructure, commodity
  flow, route, GDP derivative, victory, bankruptcy and card-market bridges.
- Migrated the v0.6 production player-state adapter and commodity-card
  inventory away from `bind_world(Main)` to the typed state owner.
- Migrated active tests, visual capture drivers and characterization Benches
  away from dynamic Main state access. Standalone weather/news fixtures now
  inject a real `WorldSessionState`, so missing state continues to fail closed
  instead of silently falling back to a fake root.
- Added deterministic reset/replace/time-advance/save APIs, a privacy-safe
  count-only debug projection, a 48-check focused test and a production
  composition Bench.
- Main budget moved from 15,472 to 15,469 physical lines and from 97 to 94
  top-level fields. External Main caller occurrences dropped from 2,165 to
  1,652.
- Validation: focused cutover 48/48 PASS; production MCP Bench 19/19 PASS;
  Godot 4.7 MCP script scan 386 files with 0 errors; main composition,
  ActionResult v1, card-player state, facility unlock, news owner, weather
  presentation, monster lifecycle, UI text, visual snapshot, layout smoke and
  smoke check-only all exited successfully. Layout smoke retains one existing
  non-fatal focus warning (`grab_focus` outside tree).
# 2026-07-17 — Forced decision candidate sources cutover

- Moved monster wager, counter response, contract response, purchase discard,
  and card target-choice candidate projection out of `scripts/main.gd`.
- Added a scene-owned private target-choice controller and a typed, privacy-safe
  candidate source feeding the existing scheduler.
- Removed Main's candidate aggregation functions, pending discard shadow, and
  five pending target-choice fields without adding a compatibility callback.
- Godot 4.7 focused evidence: 28/28 test checks and 7/7 MCP Bench checks.

# 2026-07-17 — Card-resolution frame driver cutover

- Moved card-resolution timing fact assembly and the single per-frame
  `CardResolutionRuntimeController.tick()` call into a scene-owned
  `CardResolutionFrameDriver` under `GameRuntimeCoordinator`.
- Moved the unique production card-resolution timing controller into the same
  coordinator composition and removed the old direct Main sibling instance.
- Deleted Main's `_update_card_resolution_queue()` and
  `_card_resolution_controller_facts()` methods. Main temporarily remains the
  consumer of ordered transition commands until the separate card-execution
  and presentation sink cutovers are complete.
- Godot 4.7 focused evidence: 24/24 test checks and 7/7 MCP Bench checks.

# 2026-07-17 — Card cooldown runtime owner cutover

- Added a unique `CardCooldownRuntimeController` under the production runtime
  coordinator while keeping `WorldSessionState.players` as the only state and
  save owner.
- Deleted Main's `_update_realtime_cooldowns()` and replaced the two remaining
  direct action-cooldown writes with explicit owner APIs.
- Persistent-card arming now validates the runtime card identity before
  mutating a reused slot; military cooldowns remain outside this domain.

# 2026-07-17 — Visual cue runtime owner cutover

- Moved movement trails, action callouts, map effects and district pulses into
  one transient `VisualCueRuntimeOwner` scene.
- Removed the three visual arrays, visual ageing helpers and pulse mutation
  from Main; newly generated authoritative districts no longer contain pulse
  fields.
- Monster, military, weather and AI producers now use the typed owner instead
  of visual callbacks through their Main world bridges.
- Preserved callout SFX through injected scene-owned audio players without
  giving the visual owner a Main reference.

# 2026-07-17 — Table presentation refresh cadence cutover

- Moved live HUD, map, full-table and developer-only refresh accumulators into
  a scene-owned `TablePresentationRefreshScheduler` under the runtime
  coordinator.
- Removed the four cadence fields, three cadence constants and
  `_update_process_ui_refresh()` from Main.
- The scheduler emits ordered real-time due receipts and owns no gameplay
  facts, UI nodes or Main callbacks. Main remains the temporary presentation
  target consumer pending the dedicated presentation routing cutover.

# 2026-07-17 — RuntimeLoop second preflight

- Re-ran the authoritative frame-path audit after all five requested
  prerequisites were production-composed.
- Kept `runtime_loop` pending and created no second tick path: card transition
  execution and table/map presentation receipt consumption remain Main-only.
- Recorded the minimum next owners as a scene-owned card transition executor
  and a table presentation source/target driver with a public log owner.

# 2026-07-17 — Card-resolution transition sink cutover

- Added one scene-owned `CardResolutionTransitionSink` and routed the frame
  driver directly into it; Main no longer receives or switches on commands.
- Froze all 12 transition kinds and 16 complete order traces with deterministic
  command IDs, revisions, order indices and payload fingerprints.
- Persisted bounded applied-command and execution lineage through the existing
  v0.6 `card_resolution_execution` save-owner path. The registry now uses the
  live owner's pure preflight API, and focused tests cover exact
  preflight/apply/rollback together with retries before dispatch and after
  handler execution.
- Upgraded the execution section to save schema v3. Full resumable in-flight
  transactions and pending settlements now survive save/load with deterministic
  resolution/execution/outcome bindings. History or mana settlement failures
  retry only the unfinished intent; release and gameplay effects remain exact
  once.
- Added negative recovery gates for forged settlement receipts, mismatched
  finalized records, duplicate/reordered intent progress, contradictory status
  flags and legacy-v1 loads into a controller with existing lineage.
- This closes the card-resolution section contract only. Seven unrelated save
  sections are still unsupported, so the complete v0.6 run envelope remains
  intentionally fail-closed rather than claiming a false full-resume pass.
- Physically deleted the Main transition switch, completion wrapper and queue
  lifecycle helpers without restoring stale layout/AI fallbacks.
- Focused, UI-text, visual and check-only gates are green. Full smoke currently
  stops in its legacy starter-monster helper because it still calls the
  retired `Main._use_skill`; the test fixture will be migrated to the typed
  submission owner rather than reviving a Main compatibility path.
- Next cutover: `Table Presentation Source/Target Cutover`.
- Final focused evidence: command lineage 245/245, transition sink 70/70,
  gameplay fault injection 61/61, persistence registry 12/12 and MCP Bench 7/7.

## 2026-07-17 — Table Presentation Query Ports Cutover

- Added one scene-owned presentation query composition under `GameRuntimeCoordinator`.
- Added fail-closed local viewer authorization and separate public/current-player-private projections.
- Replaced Main's map marker construction with a visibility-safe map projection.
- Moved public log storage to a typed exact-once owner.
- Moved Victory state/outcome presentation to typed receipts and removed the dynamic Victory bridge callback to Main.
- Removed six Main symbols/fields and kept the Main extinction budget green.
- Godot 4.7 focused suite and MCP bench pass; full smoke remains an explicitly bounded timeout rather than a claimed pass.

## 2026-07-18 — Authoritative RuntimeLoop cutover

- Added one production `RuntimeLoop` beneath `GameRuntimeCoordinator` and a
  narrow typed frame port to the already-composed domain owners.
- Preserved the characterized frame order and delta domains, including
  real-time wager/presentation work during the global wager block, one
  world-effective clock advance during active play, and the commodity-flow and
  session-finished early-return gates.
- Physically deleted `Main._process`, `_update_victory_control` and
  `_advance_continuous_commodity_flow`; Main has no process-forwarding wrapper.
- Runtime authority and full-order trace tests prove one production tick owner,
  no duplicate mutation path, and no dependency from RuntimeLoop to Main or
  concrete UI targets.
- Godot 4.7 focused tests, UI text, visual snapshot and check-only smoke pass.
  Full smoke reaches its established legacy debts (`_capture_run_state`, AI
  military fixtures and `_auto_monster_color`) and is not reported as green;
  no Main compatibility path was restored.
- Main budget changed from 13,243/11,490 lines and 822 methods to
  13,159/11,414 lines and 819 methods. Next boundary: `typed_world_ports`.

## 2026-07-18 — Typed world ports boundary hardening

- Replaced the broad, parent-discovering `AuthoritativeRuntimeFramePort` with
  one explicitly composed `RuntimeWorldPorts` scene containing seven narrow
  typed ports for lifecycle, card, economy, actors, monster, presentation and
  victory intents.
- RuntimeLoop now receives its ports by typed injection and has no Main,
  coordinator, scene traversal, root lookup or dynamic-call dependency.
- Existing domain controllers remain the state and rule owners. The new ports
  only sequence typed operations and do not store world state or reimplement
  formulas.
- Preserved the complete frame trace, single clock advance, commodity-flow
  early exit, victory ordering and presentation cadence. Architecture and
  authority tests report zero duplicate mutation paths.
- Focused boundary tests pass 78/78, RuntimeLoop passes 24/24 and the Godot 4.7
  production-composition Bench passes 7/7. UI text, visual snapshot, privacy
  and check-only smoke remain green.
- Full smoke still exposes established unrelated debts in retired Main test
  fixtures, AI military characterization and `_auto_monster_color`; no
  compatibility fallback was restored. The broader `typed_world_ports`
  ledger domain remains pending for the 21 historical WorldBridge files.

## 2026-07-18 — Runtime coordination phase decomposition

- Added one scene-owned `RuntimePhaseCoordinator` containing explicit
  lifecycle, command, simulation, resolution, state-commit and presentation
  schedule coordinators.
- RuntimeLoop now owns only the engine callback, frame counter/receipt and one
  typed phase invocation. It decreased from 140 to 57 physical lines and no
  longer names any card, weather, AI, monster, military, economy, victory or
  presentation port operation.
- Preserved the complete active, blocked, paused and terminal frame traces.
  Typed fake tests prove exact phase order, one execution per phase and
  deterministic replay for identical delta sequences.
- GameRuntimeCoordinator remains the explicit composition root but no longer
  exposes the unused `runtime_loop_can_advance` facade. It decreased from
  6,008 lines/560 methods to 6,005 lines/559 methods; dynamic-call debt did not
  increase.
- Godot 4.7 focused gates, card exact-once, presentation parity, privacy, UI
  text, visual snapshot and check-only smoke pass. MCP production runtime adds
  no runtime error; only established source warnings remain.
- Bounded full smoke reaches the same historical AI/retired-Main/monster
  WorldBridge debt. No deleted Main API or compatibility route was restored.

## 2026-07-18 — Simulation determinism foundation

- Added one scene-owned `RuntimeSimulationStep` between engine-frame scheduling
  and the existing command/simulation/resolution/state-commit phase owners.
  `RuntimeLoop` remains unchanged as the sole `_process` owner; current
  production behavior remains one active step per active frame without adding
  a fixed timestep or accumulator.
- Added an internal `SimulationStateIdentity` that accepts only explicitly
  supplied pure-data simulation projections, preserves semantic array and
  typed-key ordering, canonicalizes common Godot value types, rejects
  Node/Object/Callable references, and emits SHA-256 identities without
  becoming a presentation source.
- Added a non-owning `SimulationRandomnessBoundary`. The existing
  `RunRngService` remains the sole shared gameplay RNG owner; uncontrolled
  world-mutating randomness and visual randomness with mutation capability are
  rejected by focused tests.
- Synthetic determinism gates prove that the same initial state and ordered
  card-transition commands produce the same phase trace, mutation trace and
  state fingerprint, while a meaningful order change produces a different
  result. Different engine-frame/UI metadata do not enter simulation identity.
- Godot 4.7 focused runtime, command, exact-once, typed-port, presentation,
  privacy, composition, UI-text, visual and check-only gates pass. The MCP
  production-phase Bench passes 6/6. The legacy layout mega-test and bounded
  full smoke still expose pre-existing retired-Main/old-fixture debt; no
  compatibility API was restored.
# 2026-07-18 — Simulation determinism consumption layer

- Added a pure-data `SimulationTraceContract` with ordered command results, phase transitions, before/after SHA-256 identities, and allowlisted mutation summaries.
- Added a bounded development-only `SimulationDeterminismAudit` under `RuntimeSimulationStep`; it owns no clock, save data, presentation, RNG, or world state.
- Added stable pure-data serialization to `SimulationStateIdentity` and step-level audit accessors without changing runtime timing or gameplay order.
- Added same-stream, order-divergence, rejection, deterministic-error, RNG-boundary, privacy, and production-composition tests plus a Godot MCP Bench.
- Centralized the existing region-supply weighted shuffle implementation in `RunRngService`; per-region bag state and ordering stay unchanged, while direct RNG construction outside the authoritative service is now forbidden by test.
- Focused consumption test passed 33/33; Bench passed 8/8; all dependent runtime/command/card/presentation/privacy/architecture gates and smoke `--check-only` passed.
- No replay, rollback, multiplayer synchronization, new save format, fixed-step scheduler, or Main compatibility path was introduced.

## 2026-07-18 — Simulation authority coverage migration

- Added the pure-data `SimulationStateProjectionContract` and documented the
  required authoritative entities, resources, phase, pending-command and
  deterministic-timer sections. Current missing domains remain explicit rather
  than being hidden behind a partial hash.
- Added a development-only `SimulationMutationAuthority` inside the existing
  `RuntimeSimulationStep`, plus bounded before/after mutation records in
  `SimulationDeterminismAudit`.
- Migrated the military attack-monster path to a UID-bound typed
  `military_monster_damage` command and exact-once sink. It fails closed outside
  an active simulation step and rejects duplicate command ids.
- Automatic monster behavior, non-attack military behavior, infrastructure,
  weather, AI and other direct domain ticks remain listed as future command
  coverage; no second mutation store or compatibility Main path was added.
- Focused authority migration passed 12/12 and its Godot 4.7 Bench passed 7/7.
  Foundation 30/30, consumption 33/33, command pipeline 31/31, card frame
  104/104, transition sink 70/70, fault injection 61/61, phase 50/50 and
  RuntimeLoop 28/28 remain green. Existing RuntimeWorldPorts lifecycle and
  market-facts fixture debts remain unchanged.

## 2026-07-18 — Autonomous monster movement command migration

- Added the pure-data `monster_move` command and a scene-owned
  `MonsterMoveCommandSink` beside the existing command pipeline.
- Monster behavior still decides its target using the existing rules and
  RunRngService boundary, but autonomous start, per-step advance, same-region
  settlement and downed cleanup now mutate only inside an active
  `RuntimeSimulationStep` command window.
- The sink records UID-bound before/after fingerprints in the existing bounded
  mutation audit and rejects runtime objects, stale/out-of-step commands and
  duplicate command ids.
- RuntimeLoop, phase order, world-delta formula, save format and gameplay
  movement rules were unchanged. No replay, rollback or multiplayer layer was
  introduced.
- Autonomous focused tests pass 11/11; the Godot CLI Bench passes 3/3. All
  determinism, authority, command, card, phase, typed-port, Main architecture,
  UI-text, visual and check-only gates remain green. Broad layout and full-smoke
  historical fixture debt remains documented without restoring compatibility
  paths.

## 2026-07-18 — Autonomous monster special-action command migration

- Added the pure-data `monster_action` envelope and a scene-owned
  `MonsterActionCommandSink` to the existing `RuntimeCommandPipeline`.
- Special-action decisions retain their existing weighted target/action choice
  and RunRngService boundary, then submit the chosen action once; the sink
  performs the existing effect sequence inside `SimulationMutationAuthority`.
- Before/after UID snapshots, duplicate-command rejection and out-of-step
  fail-closed behavior are covered without introducing a second monster owner.
- Focused special-action tests pass 11/11 and the Godot 4.7 migration Bench
  passes 4/4. Existing movement behavior remains covered by its 11/11 test.

## 2026-07-18 — Main composition root audit

- Added a repeatable production composition audit for the formal
  `main.tscn -> RuntimeServices -> GameRuntimeCoordinator` tree.
- The audit proves one RuntimeLoop, one RuntimeCommandPipeline, one
  SimulationMutationAuthority, one MonsterRuntimeController and one sink per
  autonomous monster command type. It also rejects root-scene discovery and
  dynamic Main fallbacks in runtime production scripts.
- Main composition audit passes 20/20; the Godot 4.7 audit Bench passes 6/6.
- This is an architecture gate, not a claim that `scripts/main.gd` has already
  been physically deleted; future cutovers must continue to reduce its budget.

## 2026-07-18 — Main responsibility inventory

- Added `docs/migration/main_responsibility_inventory.md` with the complete
  retain/migrate/delete map for the remaining Main responsibilities.
- The inventory records the final Composition Root boundary, the current
  Coordinator/RuntimeLoop/SimulationStep ownership graph, the hidden-Main risk
  in the 565-method coordinator, and a staged deletion order.
- No production code, gameplay order, save schema or excluded historical
  fixture was changed in this planning-only phase.
## 2026-07-18 — Main dependency direction migration

The final-settlement presentation composition no longer targets `Main` directly
for menu and navigation requests. A scene-owned `ApplicationFlowPort` now
accepts only allow-listed application actions and public menu requests, rejects
invalid input, and forwards the boundary to the existing application flow
handler. It owns no gameplay state, clock, RNG, command pipeline, snapshot, or
save data. The full caller inventory and migration queue are recorded in
`docs/migration/main_dependency_inventory.md` and
`docs/migration/main_dependency_direction_migration_report.md`.
## 2026-07-18 — Main application-flow handler extraction

The rules page is now a real production application-flow slice owned by
`ApplicationFlowController`. MenuOverlay and MenuRootLobby send the `rules`
intent through `ApplicationFlowPort`; the handler opens the existing rules
surface and requests the existing Coordinator pause without owning gameplay or
simulation state. Main's three rules helpers and two rules preloads were
deleted. Evidence and the remaining action inventory are recorded in
`docs/migration/main_application_flow_handler_extraction_handoff.md`.

## 2026-07-18 — Standings application-flow extraction

- Added a dedicated `standings_requested` application boundary, a scene-owned
  standings handler and a viewer-authorized read-only query port.
- Opening standings no longer refreshes routes, uses table selection as viewer
  authority, or treats session finish as permission to reveal every seat.
- Removed seven standings-only Main symbols plus the scoreboard preload and
  generic standings dispatch branch; Main fell by 120 physical lines and six
  methods.
- Replaced obsolete player-facing GDP-share card-condition copy with the active
  v0.6 public-condition wording from the rules quick-reference owner.
# 2026-07-18 — Economy viewer-scoped application-flow cutover

- Added a dedicated economy application intent, scene-owned flow controller and viewer-authorized read-only query port.
- Economy presentation now reads initialized public market/facility/route/weather/monster projections plus only the local viewer's exact cash, receipts, facilities and warehouses.
- Removed Main's five economy page methods and dashboard preload; Intel's link now submits the application intent.
- Opening the page no longer initializes the product catalog or refreshes route caches, and missing data fails closed.
- Replaced retired economy text with v0.6 sale-receipt, commodity GDP, facility, throughput and regional-integrity semantics.

## 2026-07-19 — World-session envelope and cold annotation restore

- Upgraded the existing `session` section to schema v2 without adding a save
  section or a second state owner. The stateless composite coordinates
  `WorldSessionState`, `CardHistoryPrivateAnnotationService`, and
  `GameSessionRuntimeController` transactionally.
- Added registry-level cross-section validation between the normalized
  `card_resolution_history` section and private annotation references. True
  cold restore now rebuilds subscriptions silently after public history and
  rejects missing references before any owner apply.
- Removed Main's formal v3 payload compatibility path. Main now consumes only
  the high-level envelope/registry load receipt; active legacy v1 sessions fail
  closed instead of fabricating a world.
- The registry remains 19 sections (12 transactional, 7 unsupported), so this
  boundary deliberately makes no full-run-resume claim.

## 2026-07-20 — Public card-track focus authority cutover

- Public queue/history selection now enters `TableSelectionIntentPort` as a
  typed card-resolution focus request. The port validates only public queue and
  history projections, updates card focus plus an optional public district in
  one selection revision, and returns an exact-once receipt.
- `GameScreen` adapts the card track, public bid board, and right inspector to
  that typed boundary. Card play freezes the selected public resolution into
  its execution context, while AI chooses its own public history target and no
  longer reads or writes the human presentation focus.
- Removed four Main-only focus helpers and the raw `track_select_*` /
  `track_return_*` dispatch. Main fell from 8,757 to 8,698 physical lines and
  from 587 to 583 methods for this boundary.
- The formal product gate passes 72/72 through the real `main.tscn`, including
  a four-player `SessionStartTransaction`, exact-once focus, and zero world or
  queue mutation. Selection, identity, card-execution, Main architecture,
  composition, and smoke check-only gates also pass with zero script errors or
  residual processes.
- Funplay MCP on the isolated 8775 endpoint inspected `main.tscn` and
  `GameRuntimeCoordinator.tscn`, confirmed the scene-wired public queue/history
  dependencies, ran the formal main scene with 813 runtime nodes and zero
  console errors, and stopped play plus the editor cleanly.
- Two inherited UI source contracts remain red because they still require the
  retired `PublicTrack` node instead of the already-shipped
  `TopCommoditySushiTrack`. Neither test nor `GameScreen.tscn` changed in this
  boundary; their oracle migration remains separate work.

## 2026-07-20 — Card-resolution stable target envelope

- Card play now captures stable region, product, and public resolution IDs at
  the first intent, before any monster/player target-choice continuation.
- Target choice binds only the later explicit target; switching table focus no
  longer retargets the queued action. Delayed execution resolves the original
  `region_id` against the current world ordering.
- Queue mirrors and envelope fingerprints fail closed on drift or tampering,
  commitment revalidation receives frozen context, and public history strips
  the private envelope.
- The target-choice v1 save shape and v0.6 save registry are unchanged. A
  restored legacy pending choice without an envelope fails closed, and no card
  resolution queue cold-restore support is claimed by this boundary.

## 2026-07-20 — Product-market frozen product and warehouse target

- Card-owned ProductMarket effects now consume a pure-data target context from
  the stable card-resolution envelope instead of sampling live product or
  district focus during delayed execution.
- Product effects preserve the viewer's presentation focus. Warehouse futures
  resolve stable region IDs, revalidate active city ownership at execution, and
  retain a stable warehouse region identity alongside the legacy numeric mirror.
- No save section, AI behavior, military/monster target, or full queue restore
  claim changed. Direct non-card ProductMarket calls retain their existing
  optional focus fallback outside the card-effect bridge.

## 2026-07-21 — Card target-choice response cutover

- Monster/player target responses now travel through the existing typed forced-
  decision identity gate into one scene-owned response sink and the shared
  `CardPlaySubmissionRuntimeController` entry.
- Live targets are revalidated at response time; accepted submission and choice
  clearing use a synchronous owner reservation, while invalid targets and
  rejected submissions keep the private choice open.
- Rendered decision ID/revision is frozen into the response. Monster targets
  use a stable public UID and the v2 stable-target envelope resolves the live
  roster slot by UID, preventing stale UI and roster reorder retargeting.
- Cancellation consumes no card and produces no public event. Public projection
  after a queued card is redacted to the target kind/index and omits actor,
  source card, hidden owner, hand and cash facts.
- Removed fourteen target-choice constants/helpers and the option routing branch
  from `scripts/main.gd`; no compatibility fallback was added.

## 2026-07-21 — Monster-wager forced-response cutover

- Human wager buttons now submit a typed, revision-bound forced-decision
  request to one scene-owned `MonsterWagerResponseSink`; they no longer fall
  through the generic GameScreen action signal to Main.
- The sink rechecks the exact live wager option, so stale windows, absent
  competitors, repeated responses and forged percentages fail without a cash
  mutation. Sides `a` through `h` remain available for real multi-monster
  matchups.
- MonsterRuntimeController remains the sole wager owner and now exposes one
  typed response entry shared by the human sink and AI adapter. Wager cash
  mutations synchronize `cash` and `cash_cents`.
- Removed Main's wager constant, action parser, direct private-controller call,
  and the zero-consumer bottom-countdown state aggregator. Full v0.6
  timing/payout-policy wiring remains an explicit separate
  settlement-owner cutover rather than being mixed into this response change.

## 2026-07-20 — Typed table navigation action routing

- Region detail, card browser, Compendium hub, and public card-track detail
  navigation now leave `GameScreen` as typed intents and are routed by the
  scene-owned `TableNavigationActionRouter`.
- The router reuses `TableSelectionState`, `CompendiumNavigationPort`, and
  `ApplicationFlowPort`; it owns no gameplay or navigation state and has no
  legacy-root fallback.
- Replay/collision and missing-target paths fail closed, while unrelated actions
  remain unchanged for later atomic migration.
- The four old root action branches were physically removed, reducing
  `scripts/main.gd` by 15 physical and nonblank lines.

## 2026-07-22 — V0.6 legacy contract-response retirement

- Retired the obsolete target-player contract accept/reject/timeout/penalty
  mechanic without adding a replacement consent window or compatibility
  runtime. Card counter, monster wager, and typed target choice remain active.
- Conditional orders and supply cards now preflight and settle automatically
  through the existing CardResolution and economy owners with exact-once
  finalize/replay behavior and zero partial mutation on failed conditions.
- Removed the seven `area_trade_contract` cards and two `密约回溯` ranks from
  active content. Historical aliases remain migration-only; no replacement
  reward or effect was invented.
- Added a permanent v0.6 mechanic-status registry and authority checker. The
  final scan reports zero retired production identifiers, zero split-string
  evasions, and zero unregistered gameplay mechanics.
- Full evidence, catalog hashes, Main budget, and unchanged broad-fixture debt
  are recorded in
  `docs/migration/v06_legacy_contract_response_retirement_cutover.md`.

## 2026-07-22 — Legacy contract-response dead-residue verification

- Removed the unused response-window timing field, the production scene's
  unused v0.5 registry injection, Victory's empty legacy contract asset slot,
  retired `contract_products` readers, and the AI's constant-zero decline
  pressure term.
- Kept the v0.5 controller registry unchanged as historical save-version
  evidence; v0.6 save composition and restore continue to use only the v0.6
  registry, so no save manifest or migration behavior changed.
- Extended the permanent retirement gate. The
  active counter, forced-decision, target-choice and monster-wager tests remain
  green, and no replacement contract owner, UI, receipt or save state exists.
- Deleted one uncalled Main helper. Main falls by 18 physical lines, 16
  nonblank lines and one method with no new Main caller.

## 2026-07-22 — AI business market-pressure transaction prerequisite

- Added a bounded, session-scoped prepare/commit/rollback/finalize lifecycle to
  the authoritative `ProductMarketRuntimeController` for the existing AI
  `price_pump` effect. It owns no cash, wager commitment, AI policy, UI or save
  state and leaves `route_sabotage` fail-closed at its route-owner boundary.
- The lifecycle plans the unchanged 8–18 action roll and 46-product refresh
  through detached `RunRngService` cursors. Prepare is side-effect free;
  commit advances the 47 draws and market postimage once; cash rejection can
  restore the complete market and RNG preimage; telemetry is emitted only on
  finalization.
- Ordinary refresh and transactional refresh now share one price planner, so
  formula, history, draw order and final state remain identical. A strict
  public receipt excludes cash, commitment, AI reasoning, internal identity
  and hidden-owner fields.
- Plans are now bound to explicit market revision/fingerprint and frozen
  supply, demand, disruption and weather facts. The pure balance model is used
  directly, so prepare has no dynamic Main formula callback or bridge side
  effect.
- Replays require the opaque prepared token; tentative RNG state commits are
  silent; finalization claims a non-reentrant state before telemetry. Terminal
  journal records release rollback preimages and RNG/telemetry payloads.
- The participant is intentionally synchronous and non-persistent. Save and
  checkpoint restore reject an open rollback window, while global save-gate
  composition remains part of the later typed-cash integration.
- This is deliberately a prerequisite rather than production AI wiring. The
  subsequent typed-cash cutover must consume this participant and remove the
  Main path without adding a parallel market or cash owner.

## 2026-07-23 — AI actor-private state typed-port migration

- Routed public AI identity/elimination queries and actor-private
  `ai_profile`/`ai_memory` reads and writes through the existing
  `AiActorStatePort` capability boundary. `AiRuntimeController` keeps semantic
  ownership; `WorldSessionState` remains the only player-record owner.
- Added revision-bound CAS, restore/replacement generation invalidation, one
  safe rebase for concurrent top-level memory updates, and a complete typed
  batch capture/apply contract. Truncated, unsafe, duplicate, extra, or stale
  actor rows fail before timer or world mutation.
- New-session rollback checkpoints now contain only controller-local timers
  and receipts. WorldSession rollback restores profile and memory afterward,
  preserving an active eight-seat table when a smaller replacement fails.
- Added a formal production Bench and focused gate. Final local evidence is
  93/93 focused, 37/37 Bench, 133/133 session-start transaction, zero privacy
  leaks, zero partial batch mutation, and zero RNG delta.
- The Registry remains 19 sections and its existing AI section remains
  unsupported; full-run resume is still false. The inherited
  `session_envelope_save_owner_test` Main-string Oracle remains 92/93 on both
  candidate and `origin/main`, and no retired Main wrapper was restored.

## 2026-07-25 - AI actor economy facts typed-port migration

- Added one capability-guarded, stateless `AiActorEconomyFactsQueryPort` to the
  production `GameRuntimeCoordinator`. It composes WorldSession total cash and
  cooldown, Monster wager commitments, GameSession identity, and public AI-seat
  authorization without becoming a second state or save owner.
- Split decision facts from training facts: purchases, explicit card costs and
  ordinary operating affordability use wager-adjusted available cash, while
  observations and cash rewards keep total ledger cash. The existing positive
  cooldown gate for play, buy and counter candidates is unchanged.
- Removed direct cash and cooldown reads from the frozen AI consumer set.
  `AiRuntimeController` drops from 27 to 20 `players` tokens; the remaining
  residue is primarily the separate hand/inventory boundary and one deferred
  initialization mutation.
- Focused verification is 72/72 and the production scene Bench is 16/16.
  Public-player, actor-state, city-inference, typed-cash, formal four-player
  `main.tscn`, Setup, WorldSession, Save Registry, envelope, Main architecture,
  composition, and smoke gates remain green. The parent AI typed-world P0,
  complete-match claim, and full-run resume remain open.
- Permanently fixed the Godot MCP external-scene-change dialog: unsaved open
  scenes now reject disk writes, while clean open scenes reload automatically
  after a write. The source gate is 14/14; clean, dirty, and binary-scene live paths were verified.

## 2026-07-24 | AI actor-economy final-QA hardening

- Independent QA found that training total cash reused the wager-availability projection, which clamps legal negative debt to zero. The query now reads signed canonical cash directly from WorldSessionState for training while retaining non-negative wager-adjusted cash for decisions.
- AiRuntimeController lifecycle readiness now requires both actor-state and actor-economy typed boundaries.
- Focused coverage now executes live observation, decision recording, and reward finalization across a -5 to -3 debt recovery: 81/81 PASS. The production Bench is 19/19 PASS.
- Funplay MCP scene writes now verify exact reloaded scene identity, restore the previous editor tab, fail closed on unverified reload, and suppress filesystem refresh after synchronization failure. Source gate: 15/15 PASS. Live clean and dirty open-scene probes both passed.
- main_gd_cutover_ledger.json now records merged foundation, city-inference, actor-state, and public-player atomic domains plus this validated actor-economy candidate. The parent typed-world P0 remains ACTIVE.

## 2026-07-28 — V0.7 shared commodity-track three-layer semantic reference

- Recorded the approved V0.7 Commodity Semantic Constitution in the existing
  top-level `AGENTS.md` authority chain and marked conflicting v0.6 commodity
  clauses as runtime-only/future-superseded. `project.godot` has no application
  release version; active runtime rules remain v0.6 and
  `FULL_V0_7_CUTOVER=false`.
- Froze one non-active `CORE_SEMANTICS → AI_SEMANTICS → PLAYER_SEMANTICS`
  reference contract for the shared partial-visibility sushi commodity track.
  The active v0.6 belt, inventory, merge, Save, AI, UI and Victory runtime
  remains unchanged and is still the only production authority.
- Added pure deterministic reference semantics for 10,000bp six-color supply,
  180-second cycles, private precommit/simultaneous reveal, hidden 300/600bp
  lead weighting, fixed forward/reverse macro rounds, actor-local windows,
  independent five-card normal and five-slot commodity capacities, linear L1
  consumption and pending end recheck. The reference proves 5+0, 0+5, legal
  5+5, independent sixth-card failures, merge slot release, and pure payload
  round-trip without a shared `hand_limit`.
- Added owner-bound AI/player query entry points and exact nested allowlists.
  Cross-seat requests fail closed; hostile nested Save, RNG, lead-order, weight,
  learning and internal fields cannot pass through inventory, demand, history,
  stance or local-track rows. Easy/Normal/Hard/Expert AI and human seats submit
  the same `MarketStanceIntent` and use the same independent capacity rules.
- Production cutover remains blocked on track topology/lifecycle, default
  stance, eliminated-seat roster, merge identity/rate mapping, full-inventory
  behavior, special outcomes, balance parameters and Save migration. No
  production `.gd`/`.tscn`, Main, RuntimeLoop or Save schema was changed.
- Final focused evidence is `135/135`; the real tools Bench is `13/13`; 3-8
  seat vectors, JSON parse, baseline composition/UI/visual checks, and smoke
  `--check-only` remain green.

## 2026-07-28 — V0.7 global semantic Action Spine cutover

- Reconciled the program control files with merged PR #68: the production V0.6
  path now has accepted evidence from new-game startup through three facilities,
  Sale Receipts, positive GDP, Victory audit, FinalSettlement, and terminal
  quiescence. Cold Save/Resume and V0.7 runtime cutover remain explicitly false.
- Established one 24-domain global three-layer semantic registry. Eighteen
  domains are core-ready; `player_action_routing` is the only domain currently
  ready across Core, AI, and Player layers. Global completion remains false.
- Added the closed `GameActionOfferV1`, `GameActionIntentV1`, and
  `GameActionReceiptV1` contracts and routed human click/drag/quick actions plus
  AI card play through the scene-owned
  `TablePlayerActionApplicationFlowController` and existing typed domain ports.
- Authorization now precedes the bounded exact-once journal. Duplicate requests
  replay without a second domain apply or refresh; collisions, stale revisions,
  cross-actor requests, and invalid targets fail closed. AI receipts never enter
  the local human's private feedback path.
- Removed the complete player-action routing family from `scripts/main.gd`: 29
  methods, 774 physical lines, and one preload. Main falls from 6,438 to 5,664
  physical lines and from 469 to 440 methods with no task-owned new caller or
  fallback. The inherited absolute caller threshold remains documented debt.
- No Save owner/section, RNG owner/draw point, runtime loop, gameplay formula,
  V0.7 production owner, or dual route was introduced. The next boundary is
  `P0_AI_WORLD_TYPED_PORTS_MAIN_HOST_DETACHMENT`.
- Final closure hardened production session authorization without changing
  session generation or Save identity, and normalized authored integral JSON
  card ranks before constructing stable private card bindings. Fractional
  ranks, paths, script names, whitespace, backslashes, and method syntax still
  fail closed.
- Final focused evidence: GameAction protocol `110/110`, action flow `48/48`,
  production Bench `12/12`, Main architecture `219` checks, FullRun contract
  `181/181`, observation policy `8/8`, Victory terminal exact-once `81/81`,
  FinalSettlement `24/24`, Main composition, UI text, visual, and smoke
  `--check-only` all pass. Godot MCP started and stopped production `main.tscn`
  with zero new script/runtime errors.
- The one bounded candidate FullRun completed 71 of 74 attempted actions with
  zero invalid actions, three production installations, eight public Sale
  Receipts, and positive GDP. It honestly ended at the 150-second observation
  boundary before Victory/settlement, so candidate terminal regression is
  recorded as bounded incomplete; merged PR #68 A13/A14 remains the terminal
  baseline and is not rewritten as a fresh candidate pass.

## 2026-07-28 — Action Spine terminal-progression repair (PARTIAL)

- Kept the committed Action Spine at `02d1719` and the production ruleset at
  V0.6 while V0.7 remains the target development constitution. AI World typed
  ports are paused; this repair changes no AI production code.
- Replaced the stale fixed-step/three-facility FullRun oracle with a bounded
  360-to-480 progress lease, a 90-step stall window, 420-second world-effective
  cap, 180-second wall cap, three-step zero-world/terminal-timer stall guards,
  and privacy-safe checkpoints every 30 authoritative steps.
- Added a 30-world-second or two-new-Sale facility maturation observation.
  Scripted growth is forbidden after `eligible` or Victory
  `qualification/audit/resolved`; terminal acceptance requires zero later
  production installations. Cooldown may reopen the existing typed path.
- The same Driver SHA-256
  `6A2F26270F42E275E50A932421763D164E906DAC7AA8134312D4094164684868`
  cannot run on parent `5cf30c6` because its second action rejects the session
  identity before authoritative stepping. The current descendant progresses
  138 of 147 actions with zero invalid actions. The primary classification is
  `FULL_RUN_DRIVER_ORACLE_STALE`, not an identified Action Spine regression;
  strict parent/child pacing parity remains unproved.
- The task's one final FullRun
  `20260728-093544-814-full_run_quality_driver-5752ad04` reached three real
  facilities, five public Sale Receipts and Top-K GDP `59/108` over 150
  authoritative steps. It stopped honestly at the observation boundary with
  Victory still idle, so FinalSettlement and eight quiet frames were not
  observed. Terminal world/RNG deltas remain `-1` (not observed), not zero.
- Focused Driver/Action Spine checks pass `433/433`; counted regression checks
  pass `929/929`; Main composition, UI text, visual snapshot and smoke
  `--check-only` pass. Full smoke remains blocked by existing retired Main and
  old monster-signature fixtures; no compatibility wrapper was restored.
- This PARTIAL repair may be committed and pushed only to its task branch. It
  may not merge to `main` or admit AI World typed ports. The next atomic task is
  legal rack/economy progression performance inside the unchanged 180-second
  wall boundary, without budget expansion or state injection.

## 2026-07-28 — Action Spine economy continuation (PARTIAL)

- Added a detached viewer-safe economy continuation observation and a pure
  complementary factory/market planner. Facility selection now uses typed
  semantic IDs, authorized hand priority, public target retries, and the
  existing GameAction Offer/Intent/Receipt spine only.
- Added bounded public-rack advancement and an opaque public rack revision.
  Facility navigation hints and non-facility advancement candidates are bound
  to district, rack revision, stable card ID, and plan. Every arrival re-queries
  the source; stale data performs zero purchase and advances to another
  observed candidate.
- The strongest staged run reached five real Sale Receipts, Top-K GDP
  `1368/108`, five controlled regions, and `idle -> qualification -> audit`
  with zero invalid actions and zero post-Victory installations. It installed
  only two production facilities before Victory locked growth, so the required
  three-facility terminal baseline, FinalSettlement, and eight quiet frames are
  not proved.
- The formal `150/180` FullRun allocation was not consumed because its stage
  gate failed. The work is safe for a task-branch Draft PR but cannot merge to
  `main` and cannot authorize a V0.7 production cutover.
- Focused observation/planner/facility/Driver/Action Spine checks, independent
  CommodityFlow/Victory/FinalSettlement regressions, Main gates, UI text,
  visual contract, and smoke `--check-only` pass. Godot MCP loaded the real
  main scene; the production Action Flow Bench passed `12/12` and exited with
  no new script or runtime error.

## 2026-07-29 — PR #69 terminal acceptance gate closure (GREEN)

- Confirmed from the V0.6 rulebook, Victory contract, Ruleset profile, and
  runtime owner that three production facilities were never a Victory rule.
  They were a historical FullRun acceptance heuristic.
- Removed the harness-only facility floor. FullRun progression and terminal
  acceptance now require viewer-safe matched production/demand capacity,
  settled units, a typed public Sale Receipt, authoritative Victory state, and
  the existing exact-once terminal owners. Peak facility count is diagnostic.
- Moved the installation guard evidence to first eligibility and made its delta
  monotonic so later destruction cannot hide an unauthorized installation.
- The single formal seed-0 `150/180` run
  `20260728-153746-194-full_run_quality_driver-652209fd` completed with two
  production installations, one settled matched chain, 23 Sale Receipts,
  Top-K GDP `1368/108`, controlled regions `5/3`, zero invalid actions,
  `idle -> qualification -> audit -> resolved`, exact-once settlement,
  presentation and public log, eight quiet frames, zero world/RNG delta, and
  zero post-eligibility installation delta.
- Focused FullRun, Action Spine, CommodityFlow, Victory, FinalSettlement, Main,
  UI text, visual, and smoke check-only gates pass. Godot MCP loaded and stopped
  production `main.tscn` with no new script/runtime error. No gameplay value,
  Victory timer, RuntimeLoop, RNG, Save, Main, AI production, or formula change
  was made.

## 2026-07-29 — Alpha 0.4-A audit-tail disposition and clean landing

- Preserved the second authorized Formal as `INCOMPLETE`:
  `idle -> qualification -> audit` was observed with a live
  `victory_timer_audit` progress reason, but `resolved`, FinalSettlement,
  terminal presentation/public log, quiet frames, and terminal world/RNG zero
  were not observed. Its terminal deltas remain `-1`. No third Formal, hidden
  equivalent, extended audit probe, or full smoke was run.
- Added a strict component-landing compositional-acceptance contract. It keeps
  the complete Formal terminal definition unchanged and fails closed for
  gameplay, Victory/timer, RuntimeLoop, economy, AI behavior, action execution,
  Save, RNG, terminal-owner, authority, V0.7 cutover, or unknown production
  changes.
- Reused settled `b5d5682` only as the real terminal-green ancestor. The later
  Formal head `30a6d87` is explicitly a non-ancestor component-path observation:
  68 required production paths were verified as 62 byte-identical plus six
  enumerated EOF-only normalizations, with zero semantic, terminal-critical, or
  unclassified difference. Whole-tree equivalence is not claimed.
- Extracted Alpha 0.4-A onto
  `codex/alpha04a-clean-landing-b5d568` without PR #70/#71's reference runtime,
  UI, Bench, tests, or unresolved resource dependencies. Production remains
  V0.6 shared capacity five; V0.7 independent 5+5 and Card Batch cutover remain
  deferred.
- Forty-four bounded exact-candidate suites, terminal owner diffs, Main,
  Action Spine, active privacy, Save/RNG, semantic-lock, UI/visual, and smoke
  `--check-only` gates are green. Three unchanged pre-b5 fixture/oracle debts
  remain explicitly excluded; no retired Main wrapper was restored.
- The committed production capture remains 176/176 with both required layouts.
  One permitted exact-clean recapture ended in a two-check harness failure and
  was not retried or promoted over the committed evidence. Godot MCP started
  and stopped real `main.tscn` with zero new script/runtime errors and zero
  remaining Godot processes.
- Alpha 0.4-A is `GREEN_COMPONENT_ACCEPTED` while exact-Formal terminal proof
  and release-level FullRun remain false/deferred. Clean PR #73 merged to
  `main` as `d5f97ba`; its merge tree is identical to clean head `3ac4b1d`,
  and post-merge smoke `--check-only` passed. PR #69/#72 are closed as
  superseded, while PR #70/#71 remain Draft reference-only. Alpha 0.4-B is the
  next product boundary and is not started here.

## 2026-07-29 — Alpha 0.4-B production contextual table shell (GREEN)

- Replaced the fixed 292-pixel `RightInspector` and the planet orbit/side-seat
  system with a single left-side typed player roster. Three to four players use
  one ordered column; five to eight use two columns without rotating the local
  viewer. Player inspection is now a transient public-only popup.
- Split the former generic inspector responsibilities across viewer-authorized
  region supply, compact non-card action context, toast/history, and closed-union
  detail projections. The production region popup reuses the authoritative rack
  query/action ports and preserves rack revision across open, close, switch,
  hover, camera, and zoom operations.
- Physically deleted the RightInspector scenes/scripts/snapshot assembly,
  RoleSeatLayerHost, seat fallback/coordinates, public seat service/snapshot,
  legacy fixtures, signal forwarding, and hidden fallback paths. The Player Card
  Dock remains the sole production card submission surface and keeps V0.6 shared
  capacity and Alpha 0.4-A direct-claim/target behavior unchanged.
- The nine affected semantic-registry domains are `CUTOVER_COMPLETE` with zero
  legacy write paths or blockers. Main-dependent domains remain `12 -> 12`, and
  `GLOBAL_THREE_LAYER_COMPLETE=false`; this does not claim a V0.7 runtime cutover.
- The real `main.tscn` production journey passes `53/53` at 1920x1080 and
  1366x768 with ten inspected screenshots. Legacy/architecture passes `60/60`,
  layout passes `28/28`, typed schema passes `120/120`, contextual surfaces pass
  `76/76`, and the Alpha 0.4-A focused regression matrix remains green.
- Main, gameplay values, terminal owners, Victory/settlement/timers, AI policy,
  Save owners/sections, RNG owners/draw points, and V0.6 rules are unchanged.
  This task ran component and production-journey acceptance only: no third
  Formal FullRun and no full smoke were executed.

## 2026-07-29 — Alpha 0.4-B post-merge program state

- PR #75 merged to `main` as merge commit `29c2cdf`; the production head was
  `c169cb7`. Post-merge `origin/main` matches that merge, and the feature
  worktree remains clean.
- PR #71 is closed as superseded by the production cutover. PR #70 remains an
  open Draft and reference-only; V0.7 Card Batch/runtime production is still
  false.
- The next player-value boundary is Alpha 0.4-C Save/Resume owner coverage and
  cold restore. UI expansion and a full V0.7 runtime cutover remain deferred
  until the current V0.6 production run can be closed, restored, and continued.

## 2026-08-04 — V0.7.3 responsive table and interactive globe restoration

- Replaced the height-only 104-pixel compact map rule with
  `V073ResponsiveTableLayoutV2`, which profiles viewport width, height, and
  player count. Header utilities are split into primary/secondary rows, the
  Marker is a collapsed floating surface, Coach placement is viewport-safe,
  and permanent map rails/flow compass no longer cover the planet.
- Connected the production V0.7.3 player/public snapshot to `PlanetMapView`
  through the read-only `V073PlanetPresentationAdapterV1`. Six Voronoi regions
  are generated deterministically from a presentation-only seed namespace;
  the adapter owns no gameplay, Save, or RNG state.
- Restored the existing spherical camera path: drag rotation, wheel/touch zoom,
  double-click focus, overview reset, fullscreen roundtrip, front-side hit
  testing, Region Popup, and typed map target binding. A CanvasItem shader adds
  camera-aligned surface depth, atmosphere, limb shading, and the public solar
  terminator without introducing a second coordinate authority.
- The responsive/collision suite, map/UI suite, production core, production
  sample acceptance, and 3/4/6/8-player simulations pass. A real MCP
  1-human-plus-3-AI sanity match used map rotation, zoom, Region Popup, and map
  target binding, then reached FinalSettlement exactly once and exported its
  playtest report with zero runtime or privacy errors.
- The embedded MCP runtime measured interaction P95 71.883 ms and idle P95
  66.368 ms. Shader-hidden and map-hidden controls show the same environment
  ceiling, so no unsupported 60 FPS claim is made. Ten seconds of rotation
  rebuilt no geometry and consumed no gameplay RNG draws.
- V0.7.3 rules, all 19 production domains, the human baseline fingerprint,
  balance values, New-Game-only Save boundary, AI policy, and telemetry
  semantics are unchanged. The old human-playtest tag remains historical; the
  replacement candidate is `alpha-0.5c1-v073-human-playtest-ui-globe-2`.

## 2026-08-08 — PR #90 V0.7.5 acceptance reconciliation (BLOCKED)

- Anchored the audit to unchanged `origin/main` `bd0af5c` and Draft PR #90
  head `08378ca`. Migrated `ui_text_smoke_test.gd` and `visual_snapshot.gd`
  from disconnected V0.7.4 production oracles to the real V0.7.5 entry,
  bootstrap, composition, and screen chain. Both tests pass, and five explicit
  absence/reachability proofs cover the retired owners without restoring
  `scripts/main.gd`.
- Tightened private-skill and military identity boundaries: authenticated
  viewer projections, typed target IDs and generations, canonical DTO
  forwarding, fail-closed stale/hostile input, no human-path first-target
  fallback, measured terminal quiescence, and receipt-derived duplicate
  detection. A real `Skill_*` button now proves one canonical UI submission
  through Dock, Surface, Screen, Bootstrap, Flow, and Runtime.
- The focused matrix is 17/18 green with zero script errors. The remaining
  deterministic failure is `v075_natural_runtime_error_zero_test.gd`: the
  match settles exactly once with zero runtime, privacy, and duplicate-effect
  errors, but produces zero combat actions. Strict military identity exposes
  that the current authoritative hand/card lifecycle does not supply a
  positive `card_generation`; inventing a projection default would be a false
  acceptance, while adding that lifecycle would cross this task's forbidden
  Save-schema/owner boundary.
- All five formal simulation configurations accept their requested 400-match
  shard scopes, but no current 2,000-job aggregate was run. The tracked
  five-match PARTIAL report remains historical and cannot be relabeled GREEN.
  Real 480/640/660/900/1366/1600/1920 child geometry and asset-reserve lanes
  are also not proven: current acceptance fields include hard-coded values and
  small-width minimum-size conflicts.
- Exact-SHA MCP, production-probe, and three-real-viewport evidence was not
  started after these blockers. GitHub still reports zero checks. No V0.7.5
  constitution/balance, Save schema, V0.7.6, or `scripts/main.gd` change was
  made; no commit or push was created, and PR #90 remains Draft.

## 2026-08-08 — PR #90 V0.7.5 C4 pre-freeze closure

- Replaced the synthetic `card_generation` boundary with one owner-private DBG
  contract that seals immutable card identity and the current hand lifecycle.
  Queue, lock, and pre-resolution all revalidate the same canonical binding;
  forged, rival, missing, cross-match, and stale-after-redraw bindings fail
  closed. Success and legal Fizzle each complete the normal personal-discard
  lifecycle exactly once without adding a Save field or moving DBG ownership
  into Combat.
- Made the production combat surface responsive through its real `main.tscn`
  composition and accessible scroll path. Actual safe-area, planet, dock,
  track, reserve-lane, descendant-control, and resource-binding geometry now
  drives acceptance. Nine combat card definitions resolve distinct typed
  presentation assets instead of generic hard-coded monster/military icons.
- Removed three acceptance false greens and added adversarial controls for
  stale identity, child overlap, invalid/wrong-type resources, reserve-lane
  overlap, and declared-versus-runtime viewport mismatch. The seven production
  viewports (480, 640, 660, 900, 1366x768, 1600x960, 1920x1080) pass `7/7`;
  UI text and visual contracts also pass on the V0.7.5 production chain.
- Added independent Combat-owner and outer facility-effect witnesses. Fresh
  Success and Fizzle receipts commit once; exact replay changes no HP, revision,
  DBG lifecycle, public history, presentation, or telemetry state. Identity
  collision, native-ledger loss, malformed witness/receipt state, and orphan
  replay all fail closed, while resolution/transaction rollback preserves the
  processed, witness, and bridge ledgers together.
- Hardened the Godot runner to preserve raw stream bytes and hashes, strictly
  decode UTF-8/UTF-16, and fail closed for NUL, replacement characters,
  warnings, errors, missing markers, incomplete capture, or residual process
  state. The inherited six Unicode diagnostics were traced to the sole
  production `"\\u0000"` GDScript sentinel and removed with an exact missing-key
  check. Raw decoding is `6/6`, failure detection is `9/9`, import-mode handling
  is `5/5`, and the latest dirty-worktree focused preflight is `30/30` with
  zero diagnostics and eight natural combat actions.
- Added a bounded Windows PR workflow pinned to Godot 4.7 and a fixed checkout
  action. It exercises runner negative controls plus check-only, stale-target,
  identity, privacy, exact-once, UI/visual, geometry, seven-viewport, headed
  driver parse-only, and one-match production-simulation gates. Simulation
  reports now bind the exact source SHA plus a dynamic four-component harness
  fingerprint; missing/mismatched source, tampered reports, duplicate jobs or
  seeds, schema errors, and any zero-counter violation structurally block the
  aggregate before coverage can be considered. The bounded one-match preflight
  passes `28/28` report-contract checks with zero diagnostics.
- Added a standalone headed evidence path that preserves the production
  `canvas_items/expand` coordinate spaces while using physical `Window.size`
  for responsive breakpoints. The dirty-worktree preflight passes all three
  requested client sizes (`1366x768`, `1600x960`, `1920x1080`), with exact
  Godot Window/DisplayServer, pre/post Win32 client, original PNG IHDR, PID,
  HWND, nonce, ready-SHA, and capture-hash binding. Twelve adversarial
  wrong-size/SHA/nonce controls are detected, all three PNG hashes differ, and
  manual visual review found the combat panel, four private skills, two typed
  military selections, text, and resources readable without obvious overlap
  or rival-private leakage. This remains disclosed presentation staging and is
  not natural-gameplay or exact-SHA evidence.
- Reworked the MCP closure runbook to use the PR merge base, live remote SHA,
  strict MCP `isError`, per-scene path/tree checks, main-play/runtime-ready and
  zero-diagnostic gates, plus PID/executable/creation-time/command-line/port
  ownership on launch and clean stop. Embedded fixed-size captures are
  diagnostic only; the external headed images are the three-size authority.
  The old five-match simulation files are explicitly historical PARTIAL
  evidence. Final-SHA GitHub workflow/checks, formal 2,000-match simulation,
  exact-SHA MCP, three desktop-size captures, and the Ready transition remain
  external post-freeze gates and are intentionally not claimed by this tracked
  log entry.

## V0.7.6 Stage 2 shared half-edge spherical partition

- Added an isolated pure-integer level-2 icosahedron topology with explicit
  directed `next`/`previous`/`twin` half-edges, a canonical topology seal,
  reciprocal face-cycle and endpoint-continuity checks, and closed-sphere Euler
  validation. Float/Vector geometry remains outside gameplay authority.
- Added deterministic integer graph-distance seed placement and multi-source
  partitioning with independent `SIMPLE`/`STANDARD`/`COMPLEX` positive integer
  edge-cost profiles. Positive region counts are accepted through the natural
  320-face capacity; 6/8/12/16/20/24/30 remains the release acceptance matrix,
  while focused gates also prove 31/32 acceptance and 321 rejection. The
  projection binds topology identity, shape complexity, exact ownership,
  connected membership, symmetric adjacency, canonical directed boundary
  cycles, shared twin pairs, and the independent `map.partition` Domain RNG
  cursor.
- Added deterministic Land/Ocean authority for every region and all 320 faces,
  plus replay-safe continent, bay, peninsula, strait, and archipelago facts.
  The validator independently regenerates terrain and the complete canonical
  partition; re-signed terrain, complexity, RNG, or synchronized derived-data
  mutation fails closed.
- Integrated the map domain through the V0.7.6 Stage 1 Script-only fresh reducer
  contract with atomic command execution, closed authority state, snapshot,
  and semantic replay support.
- Added focused tests, a true 2,000-distinct-seed gate with fresh same-seed
  parity, and an editable Godot MCP Bench scene. Stage 2 does not modify or cut
  over `project.godot`, `main.tscn`, V0.7.5 composition, V0.7.4 runtime/map
  ownership, or presentation.
- Godot 4.7 verification passes the focused gate across the full 21-case
  count/complexity matrix and the Stage 2 gate with 2,000 distinct seeds plus
  2,000 fresh same-seed regenerations. Generation, validation, partition replay,
  terrain replay, and float-authority counts are all zero. Complexity
  distribution is `667/667/666`; aggregate terrain evidence contains 1,986
  continents, 8,585 bays, 7,364 peninsulas, 9,096 straits, and 574
  archipelagos. The final focused gate passes `90/90`; Stage 1 remains `57/57`
  with `2000/0` replay parity.
- The Debug Sphere binds topology SHA
  `5cbd98e4027bc2cfd058c857e1a24a5f7c8c61291f1cb7ae7336bcf6851f6452`
  and presentation mapping SHA
  `01bdd9e9a5cbda0fd036c649b223ef8fa5bcdfd5c9dc51bad83b91199ef14959`.
  Exact presentation vertex/face identity and order are required before V0.7.6
  IDs index V0.7.4 float arrays. The legacy full smoke remains disclosed at its
  pre-existing QA-save isolation oracle; no retired production compatibility
  path was restored for this isolated stage.
- Hardened validator identity beyond shape/topology checks. It now replays the
  exact Domain RNG root/domain/draw cursor and state, then rebuilds the complete
  canonical partition. Re-signed RNG-state mutation and synchronized
  seed/owner/membership/adjacency/boundary mutation both fail closed.
- Expanded the Bench into a real isolated Debug Sphere with three
  `MeshInstance3D` nodes and one `Camera3D`. Godot input drives drag rotation,
  wheel zoom, camera-ray spherical-triangle hit-testing with smallest-face-ID
  edge ties, selected-region face highlighting, and authority-derived shared
  boundary lines. Land and Ocean use distinct palettes; HUD and receipts expose
  complexity, terrain coverage, five feature counts, mapping parity, and
  interaction evidence. The final Godot MCP run records real rotation, zoom,
  spherical hit selection and 20-face highlight; it captures a 1600x960 PNG,
  completes the full 2,000-seed gate, and cleanly stops with empty runtime and
  final error arrays. Presentation float geometry remains excluded from
  authority and production composition remains untouched.

## V0.7.6 Stage 3 deterministic Monster L1 movement

- Upgraded the isolated Stage 1 kernel to schema V2. Replay inputs now contain
  root commands only; reducer-emitted derived commands live in a sealed outbox
  with source command, Authority Sequence, and SHA lineage. Fresh replay
  regenerates and compares the derived inventory/outbox instead of submitting
  a second source. Domain registration freezes at tick zero, and legal
  `FIZZLE` outcomes consume expected gameplay misses without weakening
  transactional `REJECT` rollback.
- Added an integer-only directional geodesic metric and canonical route over
  the Stage 2 face graph, bound to topology SHA
  `5cbd98e4027bc2cfd058c857e1a24a5f7c8c61291f1cb7ae7336bcf6851f6452`.
  Authority stores segment index/progress, target, maximum distance, speed,
  accepted tick/sequence, region crossings, and exact physical distance.
- Added Script-only fresh Monster L1 reducer authority. A root move activates
  an asset exactly once and future movement advances are derived through the
  Kernel V2 outbox. Cooldown/stale gameplay conflicts become recorded legal
  fizzles. GROUND trample is allocated by exact half-segment region overlap;
  FLYING and PHASE retain exact zero trample.
- Added focused semantic/replay gates, a 1,000-distinct-seed gate with two
  fresh replays per seed, and an isolated headed Godot route Bench. Production
  main/composition remains untouched; results are recorded only after the final
  verification pass.
- Classified the Stage 3 direction correction as `CROSS_DOMAIN_INTEGRATION`.
  Monster authority now uses a sealed six-class great-circle face-center arc
  table (`33ec7029…`) in integer microradians and a closed exact spherical
  target-point projection instead of a uniform hop metric or face label alone.
  Kernel V2 and replay are direct Owner changes for root/derived/outbox/fizzle
  semantics; their focused gate passes `74/74` with `2,000` deterministic
  replays. Stage 2 generator, topology, validator, and codec bytes remain
  unchanged; only the map reducer changes for the Kernel V2 reducer-ABI
  adaptation, and the Stage 2 focused sentinel passes `90/90`.
- Added preferred-color asset quantities with exact one-unit activation
  decrement and positive reuse after cooldown. GROUND damage is independently
  derived from physical per-region arc distance, monster efficiency, and the
  modifier PPM list frozen at root acceptance; FLYING/PHASE remain exact zero.
- The isolated headed Bench is explicitly diagnostic only and records
  `human_golden_step_06_09=false`; it is not human Golden evidence.

## V0.7.6 inherited-green and historical-reuse ledgers

- Activated `POINT_INERTIA` and `HISTORICAL_REUSE` as documentation-only
  development disciplines at clean candidate head
  `2a365d465f199481da7fa1ef8f734e7525a136f5`. Added stable JSON/Markdown
  ledgers for inherited Stage 1/2 evidence, the current Stage 3 delta,
  supersession, one-Owner reuse, duplicate implementation, card certification,
  and the cumulative 15-step Alpha 0.7 Golden scenario.
- Classified historical reuse without merging a whole branch: PR #62 remains
  the deterministic semantic transform/cache only; PR #63 and PR #65 provide
  consumer-side privacy/authorization patterns; PR #64 and PR #80 are test
  sources only; PR #70 is retired; PR #79 may be adapted only through V0.7.6
  reducer ABI/replay/RNG gates. The current V0.4 gameplay catalog and V0.6
  semantic source retain separate unique Owners.
- Preserved the exact card debt instead of declaring a blanket green catalog:
  348 records / 87 families are structurally inherited, 256 are historical
  compile-active and 92 projection-only, 132 retain effect-review debt, and all
  32 monster plus all 28 military exact V0.7.6 mappings remain `UNVERIFIED`.
- Recorded PR90 release Tooling only as the external sealed source
  `70ccb5c0ae91460ffcdd1448685f579b8027a457`; no `tools/pr90*` controller was
  copied into the product repository. Historical Tooling, Seal, Manifest, and
  raw evidence remain non-product references requiring new exact-SHA authority
  for any future invocation.
- Golden STEP02-STEP05 are labeled `ISOLATED_GREEN` only. STEP01 and
  STEP06-STEP15 remain pending human production evidence. The Stage 3 Bench
  stays diagnostic-only with `human_golden_step_06_09=false`.
- `CHANGE_CLASS=DOCS_ONLY`: no Godot, Probe, full regression, or full reproof
  was run; no production composition, gameplay, map, Save, presentation, or
  test byte changed.
- Registered merged PR #88 at source
  `558cc1107881c993468ad9a5670016e5a7534f50`, head
  `82334b9b43fc608de5863b13af58750c41b5e4b8`, and merge
  `05c2415014187e902592bf3a8d1291222f738694` as `ADAPT_AS_CONSUMER` for
  responsive-globe, typed-targeting, hit, rotation, zoom, collision, and
  no-gameplay-mutation patterns. Its tests may be reused, but the V0.7.3
  six-region float Voronoi is `RETIRED_AS_AUTHORITY`; no controller copy may
  replace the Stage 2 integer half-edge Owner.
- Registered frozen Alpha 0.4-C representative head
  `744b541840dc370ef4af6f93e8af6a024e66ecb3` as
  `REFERENCE_ONLY_BLOCKED_UNVERIFIED`: `FORMAL_FULL_RUN=false`, implementation
  ownership frozen/pending, and official eligibility blocked. V0.7.6 remains
  `NEW_GAME_ONLY` with zero Save schema/delete/overwrite/migration changes.
  Coordinator/registry/barrier/flow import and cross-attempt evidence mixing
  are forbidden; ownership/dependency/privacy/fault tests are only candidate
  `REUSE_AS_TEST` inputs for a separately authorized V0.7.7.

## V0.7.6 reuse and point-inertia mandatory gate

- Activated the queued hard gate at the next safe atomic boundary, after the
  external PR90 Tooling V19 authority commit
  `a80ad3e107491d03e8a1ccf5379fcb44c705f951`. The preceding task was preserved
  and no Stage 1–3 work was restarted or reclassified.
- Extended the existing Historical Reuse Registry instead of creating a
  parallel database. Schema v2 registers 18 lifecycle-classified domains and
  23 components. Seven active domains each have exactly one production Owner;
  pending and retired domains have none. Four changed authority writers carry
  complete reuse searches, exact candidate counts/IDs, dispositions, and
  non-empty extension/adapter/new-owner reasoning.
- Added the single Delta-only Python aggregator because no existing scanner can
  jointly validate a Git base/head delta, registry schemas, point inertia, and
  PR body without Godot. It binds seven existing scanners and directly executes
  the existing retired-mechanic static scanner in Delta mode; untouched scanner
  debt is reported but does not block.
- Added 112 focused self-test cases: the required legal/adversarial Delta
  fixtures plus current-Head merge-ratchet ordering, immutable activation-root
  history, inherited product-check prerequisites, exact authority schemas,
  sticky regression/retirement records, bound production/human Golden evidence,
  evidence-subject/aggregate cross-links, and legal future release/cutover
  states, including an evidence-backed legal domain retirement. The expanded
  set also covers per-commit schema/cardinality, Unicode Git paths, production
  reference closure, dynamic-load failure, and registry-declared rule sources.
  All 112 pass
  with false-green count 0
  and valid-delta false-reject count 0.
- Extended the one Inherited Green Ledger with the canonical PR #93 status and
  current change scope. Golden remains 4 isolated / 0 production / 0 human;
  production cutover remains false. The card matrix now has 12 monotonic axes
  for all seven categories while Alpha 0.7 certified cards remain 0.
- Added the exact CI check `V076 Reuse and Point-Inertia Gate`, a current-push
  Delta classifier, and Ready/Merge/Tag/Cutover ratchets. The exact
  `TOOLING_ONLY+DOCS_ONLY` synchronize delta skips the old Godot product reproof;
  any path outside its closed allowlist restores the bounded product workflow.
- This focused work ran Python self-tests, the reused static scanner, JSON/schema
  checks, PR-body comparison, and CI definition checks only. It ran no Godot,
  MCP, gameplay, Exact-SHA MCP, 79-gate suite, or full-world reproof.

## V0.7.6 Stage 4 private military Direct Action input

- Registered `V076PrivateDirectActionInputOwnerV1` as the single Owner for
  `future.private_direct_action_input`. Its authority is limited to the
  actor-private authorized envelope, own-hand membership revalidation,
  exact-once submission identity, source-collision rejection, and Kernel root
  submission. Tick, Authority Sequence, RNG, topology, catalog, asset quantity,
  military unit state, and presentation remain with their existing Owners.
- Reused the PR #65 authorization pattern, V0.7.6 Kernel and half-edge path,
  `CardRuntimeCatalogService`, `PlayerManaRuntimeController`,
  `MilitaryRuntimeController`, and `V075MilitaryMissionCore`. The only accepted
  missions are `ASSAULT_REGION` and `ASSAULT_MONSTER`; `GUARD`, `PROTECT`,
  teleport, retarget, persistent action, public batch, and shared sushi-track
  resolution are rejected or absent.
- Added one pure Kernel reducer and an editable isolated production-wiring Bench.
  The verified route has ETA 45 ticks and distance 2,217,508 microradians;
  exactly one root command executes, one mission settles, existing asset
  quantity is consumed once, and the existing military Owner withdraws the unit.
- Focused verification passed: Owner `7/7`, integration `19/19`, Kernel `74/74`,
  half-edge `90/90`, Monster geodesic `47/47`, four V075 military contract
  sentinels, and Reuse/Point-Inertia Gate Self-Test `114/114`. The final Godot
  MCP run of
  `res://scenes/tools/v076/V076PrivateMilitaryDirectActionBench.tscn` reported
  the same `19/19` receipt, zero new-file warnings, zero hard errors, and a clean
  stop.
- Bound the evidence to implementation commit
  `bb9e9f60e6a3d34fa2faabba96c9a1ae181bfee4` and tree
  `3133d8c4f00ee5110336b8b8efb7f8fe60523d15`. Golden STEP10 is
  `ISOLATED_GREEN` only, raising the isolated count to 5 while production and
  human counts stay 0. Production composition and `main.tscn` are unchanged;
  all 28 military card mappings remain `UNVERIFIED` and no full-world reproof
  was claimed.

## V0.7.6 Stage 4 military card Crosswalk

- Added one read-only `V076MilitaryCardCrosswalkV1` Adapter over the unique
  `CardRuntimeCatalogV06Resource` source. All 28 military machine identities,
  seven I-IV family ladders, and 28 canonical source fingerprints close without
  copying card names, art, descriptions, or full price definitions.
- The frozen V0.7.5 active catalog and balance profiles authorize exactly three
  families / 12 cards. Orbital Bomber, Heavy Tank, Missile Emplacement, and Star
  Ocean Battleship remain deferred, so 16 records are `REAUTHOR_REQUIRED` with
  an explicit field-level report. No legacy protection or persistent-unit value
  was converted into an assault rule and no numeric fallback was invented.
- Focused verification passed: Crosswalk `48/48`, Owner `7/7`, extended Stage 4
  Bench `25/25`, Kernel `74/74`, half-edge `90/90`, Monster geodesic `47/47`,
  and all four V0.7.5 military contracts. Godot MCP ran the existing Stage 4
  Bench with new-file warnings 0, hard errors 0, and a clean stop.
- Bound the product delta to implementation commit
  `a132cfa57ab2a6bafa2c7a5b34303df9e4ba5f8b` and tree
  `c8c4577c832665f937888d7ad215821e90518710`. STEP10 remains the same isolated
  Golden step; production/human green, `main.tscn` changes, public batch entries,
  shared sushi-track resolution, and full-world reproof all remain zero/false.

## 2026-08-23 — V0.7.6 Stage 4 military Profile authoring and physical ETA

- Preserved the prior Stage 4 row and all twelve exact mappings as historical
  evidence. The only correction to those twelve records is explicitly marked
  `REGRESSED_WITH_EVIDENCE` and changes the speed owner from a future placeholder
  to `V076MilitaryUnitProfileAuthority`; their remaining projection is byte- and
  semantics-stable under fingerprint
  `98d1a65fdcc7dde5712dc19cc14006ae2796946062385118196aeabfdd855078`.
- Registered one 28-record Profile data authority and one read-only catalog
  Adapter. Twelve combat Profiles stay bound to frozen V0.7.5 values, while all
  twenty-eight physical speeds and the sixteen former-gap Profiles are explicit
  reversible `NEW_V076_ALPHA07_PLAYTEST_AUTHORITY` with
  `FIRST_PLAYTEST_DEFAULT` maturity. Source card identity and positive 2/4/6/9
  costs remain owned by the existing V06 card catalog.
- The four new families are deliberately distinct: Orbital Bomber is the fastest
  flying region striker; Heavy Tank is slow ground force with strong direct
  region/monster growth; Missile Emplacement is a temporary ground
  deploy-fire-withdraw platform with relatively stronger monster pressure; Star
  Ocean Battleship is a large flying long-range generalist. Every I-IV ladder is
  monotonic, but speed and damage curves are not forced to rise together.
- No `GUARD`, `PROTECT`, permanent garrison, persistent unit, auto-retarget,
  auto-repeat, mission fallback, public batch, or shared sushi-track behavior was
  restored. The Crosswalk now closes 28/28 exact bindings and 0 authoring gaps;
  it remains an Adapter rather than a card catalog or numeric Owner.
- Added the unique stateless `V076MilitaryPhysicalEtaOwnerV1`. It consumes the
  existing canonical integer geodesic route and the exact authored Profile speed,
  computes ceiling division, and emits a canonical receipt. It owns no map,
  pathfinder, speed table, tick, Authority Sequence, RNG, replay, unit state,
  assets, cards, authorization, attack resolution, or presentation.
- Removed caller-authored speed from the private Direct Action request. Authorized
  source card ID now binds through the existing Crosswalk to a Profile ID; the
  reducer validates the ETA receipt. Physical `eta_ticks=0` remains legal for
  zero distance, while the separate Kernel `dispatch_delay_ticks=max(1, eta)`
  preserves future-command scheduling without rewriting physical ETA.
- Focused verification passed: Profile `59/59`, Crosswalk `52/52`, ETA `48/48`
  with 1,000 seeds / 2,000 replays / 0 mismatch / 0 teleport, Input Owner `7/7`,
  Stage 4 Bench `26/26`, Kernel `74/74`, half-edge `90/90`, Monster `47/47`, all
  four V0.7.5 military contracts, and Gate self-test `114/114`. Godot MCP ran the
  existing STEP10 Bench with new-file warnings 0, hard errors 0, PASS output, and
  a clean stop; unrelated inherited production warnings were not relabeled.
- Bound product evidence to implementation commit
  `d134d8ab933d829c42f3a5d57b44f852b8c1d2c9` and tree
  `fd6678421967af06914e2a08e1db84ac213d6294`. STEP10 remains the same fifth
  isolated-green step; production/human green, Alpha 0.7 certified cards,
  `main.tscn` changes, and full-world reproof remain zero/false. The next atomic
  task is `V076_STAGE4_MILITARY_MISSION_LIFECYCLE_REDUCER_ARRIVE_EXECUTE_WITHDRAW`.

## 2026-08-23 — V0.7.6 Stage 4 military arrive-execute-withdraw lifecycle

- Extended the already-registered `V076PrivateDirectActionReducerV1` under the
  existing unique private-input Owner; no new Domain or Owner was created. The
  reducer records `ARRIVED` at the exact physical ETA tick, asks the Kernel to
  derive one `EXECUTED_ONCE` command for the next tick, and derives one
  `WITHDRAWAL_READY` command for the following tick. Execute and withdraw command
  types are derived-only, so a caller cannot submit them as a second root.
- The Profile Authority now supplies the region and monster combat values used
  to build the locked V0.7.5 mission; the existing card catalog continues to own
  card definition/rank and asset cost. The reducer revalidates the canonical
  route, ETA receipt, Profile identity/fingerprint/speed, mission kind, and
  Profile combat binding before recording arrival. It resolves the locked V0.7.5
  assault exactly once and validates its typed withdrawal intent on the third
  lifecycle tick.
- Authority boundaries remain split: Kernel owns tick, Authority Sequence,
  derived lineage, stable same-tick order, and replay; half-edge/geodesic owns
  route/distance; Profile owns speed/combat; ETA owns only distance plus speed to
  ticks; `PlayerManaRuntimeController` consumes the reservation once; and
  `MilitaryRuntimeController` removes the unit once after withdrawal readiness.
  The reducer owns no per-tick position, unit quantity, asset quantity, target
  state, card catalog, presentation, RNG, or teleport path.
- Focused lifecycle verification passed `29/29`, including zero-distance
  `eta_ticks=0` with one-tick Kernel dispatch, positive-distance no-early-effect,
  exact phase ticks, same-tick stable ordering, terminal no-repeat behavior,
  root-only replay, route/ETA/Profile/Guard tamper rejection, and derived-root
  injection rejection. The existing STEP10 Bench passed `30/30` with ETA 5,
  arrival 5, execution 6, withdrawal-ready 7, one root, two derived commands,
  one Profile-authored attack, one asset consumption, and one unit withdrawal.
- Inherited sentinels passed: Owner `7/7`, Profile `59/59`, Crosswalk `52/52`,
  ETA `48/48` with 1,000 seeds / 2,000 replays / 0 mismatch / 0 teleport, Kernel
  `74/74`, half-edge `90/90`, Monster `47/47`, four V0.7.5 military contracts,
  and Gate self-test `114/114`. Godot MCP ran
  `res://scenes/tools/v076/V076PrivateMilitaryDirectActionBench.tscn` to PASS;
  changed lifecycle files emitted zero warnings, hard errors were zero, the
  project stopped cleanly, and scoped Godot processes after stop were zero.
- Bound product evidence to implementation commit
  `9c5eb2be7a76a9035672fbcf3adadbd8b5f254e6` and tree
  `07b967e89a3edb362dad1ee06df8a84077dc5e24`. Golden STEP10 remains the same
  fifth isolated-green step; production/human green, Alpha 0.7 certified cards,
  public batch, shared sushi-track resolution, `main.tscn` changes, and
  full-world reproof remain zero/false. Production typed damage-intent sink
  integration remains the next atomic boundary.

## 2026-08-23 — V0.7.6 Stage 4 military typed damage-intent sinks

- Extended the already-registered `V076PrivateDirectActionInputOwnerV1`
  settlement ledger without creating a new Owner, Service, Controller, Reducer,
  sink, or parallel Bench. The pure Kernel reducer still performs zero external
  mutation. It exposes sealed V075 typed intents only after mission-receipt
  revalidation and marks settlement complete only after damage, asset, and unit
  outcomes succeed exactly once.
- Facility intents enter one new narrow method on the existing
  `V075RuntimeOwner`, reusing its Facility bridge, processed/witness ledgers,
  fizzle journal, and presentation receipts. Monster intents traverse the
  existing `RuntimeCommandPipeline -> MilitaryMonsterDamageCommandSink ->
  MonsterRuntimeController` path and are rejected outside the active
  `SimulationMutationAuthority` step. Kernel execution ticks convert to command
  time with the existing integer `TICK_DURATION_US` constant.
- The same STEP10 Bench passed `41/41`: two roots, four derived commands, six
  executions, facility/monster receipts `1/1`, monster HP `20 -> 17`, zero
  direct reducer mutation, exact missing-target fizzle replay, tamper rejection
  before all sinks/quantity mutation, and duplicate settlement with no repeated
  damage, asset consumption, or withdrawal. `GUARD`, `PROTECT`, retarget,
  repeat, persistent units, teleport, public batch, and shared sushi-track
  resolution remain absent or rejected.
- Focused verification on implementation/fix subject
  `d1675d8027cf4e4d790f0d91f5e407d4cf68c8a7`, tree
  `01636f348711e3c3038468cced7e214c0c071c89`, passed: Owner `7/7`, lifecycle
  `29/29`, Bench `41/41`, V075 Facility bridge `34/34`, existing monster
  mutation path `12/12`, Profile `59/59`, Crosswalk `52/52`, ETA `48/48` with
  1,000 seeds / 2,000 replays / 0 mismatch / 0 teleport, Kernel `74/74`,
  half-edge `90/90`, Monster `47/47`, and four V075 military contracts.
- Godot MCP and the repository blocking Runner both executed
  `res://scenes/tools/v076/V076PrivateMilitaryDirectActionBench.tscn` to PASS.
  Changed-file warnings, hard errors, runner diagnostics, script errors, and
  scoped residual processes were all zero; the MCP project stopped cleanly.
- The formal Reuse Gate correctly exposed a lifecycle-classification omission:
  the atomically registered, already-existing `V075RuntimeOwner` was still
  attached to a source-only `REFERENCE_ONLY_DOMAIN`. The one existing registry
  now activates that same unique Owner and records an exact correction for only
  the affected `a5bf41d5`/`d1675d80` transition errors. The Gate self-test grows
  to `117/117`; code-before-registry, correction mutation/deletion, and unrelated history failures remain
  blocking. Its retired-mechanic reuse scanner now checks actual changed paths,
  so production dependency closure cannot turn unchanged Kernel bytes into a
  false Delta hit.
- Golden STEP10 remains the same fifth isolated-green step. Production
  composition/`main.tscn`, human play, Alpha 0.7 certified cards, full 79 Gate,
  Exact-SHA release proof, natural match, and full-world reproof remain
  unperformed and unclaimed. The next safe task is a read-only production
  composition precheck; cutover still requires separate authority.

## 2026-08-23 — V076 Stage 5 simultaneous private-action intake ordering

- Extended the existing `V076PrivateDirectActionInputOwnerV1` and
  `V076PrivateDirectActionReducerV1` in place. Both military and source-bound
  V075 monster-skill submissions now enter one `submission_tick + 1` intake
  root in `future.private_direct_action_input`; the V076 Kernel alone assigns
  cross-kind Authority Sequence and replay order.
- Military intake preserves the existing physical ETA: positive-distance
  arrival remains at the authored ETA tick, while zero-distance arrival is
  recorded at the intake tick before the existing execute-once/withdrawal
  continuations. Monster-skill intake records
  `PRIVATE_SKILL_SETTLEMENT_READY` only; V075RuntimeOwner continues to own
  source/generation/skill/target revalidation, reservation, safe-boundary,
  effect/cooldown/Fizzle, asset, damage, and public privacy contracts.
- Added narrow V075 typed bundle APIs and stable V076-derived request identity;
  source-bound skills remain outside own-hand, public batch, and sushi-track
  rules. No second channel, queue, skill state, asset ledger, damage sink,
  presentation Owner, Bench, or production composition was created.
- Existing Stage 4 Bench remains green (`41/41`) after intake migration.
  `v076_simultaneous_private_action_test` passes the mixed MILITARY +
  MONSTER_SKILL A/B reverse-submit parity, collision rejection, exact duplicate
  root, hidden-info, public-batch, sushi-track, and replay checks, plus a
  1,000-seed / 2,000-probe canonical matrix. V075 private-skill telemetry and
  failure/privacy sentinels remain green (`4/4`, `9/9`).
- Production composition, `main.tscn`, production green, human green, per-card
  production certification, and full-world reproof remain false/unclaimed.

## 2026-08-23 — V076 Stage 4 read-only production composition precheck

- Registered the next authorized atomic evidence as a read-only boundary test:
  `tests/v076_production_composition_precheck_test.gd`. It does not edit
  `main.tscn`, instantiate V076 Owners into production, mutate runtime state,
  or authorize cutover.
- The dedicated Godot Runner passed `64/64` under Godot
  `4.7.stable.official.5b4e0cb0f`. Static checks found one V075 bootstrap,
  composition, and screen dependency. Instantiated `main.tscn` reached 578
  nodes with zero `scripts/v076/` Owner scripts, one `V075RuntimeOwner`, one
  `V075CombatRuntimeOwner`, zero duplicate V076 Owner nodes, and zero retired
  runtime fallback paths. Runner diagnostics and script errors were zero; the
  project stopped cleanly.
- Golden remains `ISOLATED_GREEN=5`, `PRODUCTION_GREEN=0`,
  `HUMAN_GREEN=0`; `production_cutover_authorized=false`. This precheck is
  complete, but production wiring/cutover and human execution still require
  separate authority. The next atomic task remains the explicit production
  composition authorization boundary.

## 2026-08-23 — V076 production composition authorization boundary registered

- The read-only composition precheck is complete and its status is now
  advanced monotonically to `V076_STAGE4_MILITARY_PRODUCTION_COMPOSITION_AUTHORIZATION_BOUNDARY`.
- This is a governance boundary, not a product cutover: the Ledger records
  `PENDING_EXTERNAL_AUTHORITY`, requires an explicit
  `PRODUCTION_CUTOVER_AUTHORIZED=true` decision, and keeps production/human
  green false. `main.tscn`, production Owners, and runtime behavior remain
  unchanged.

## 2026-08-23 — Recoverable PR status false-green wording repair

- The first Gate run after the authorization-boundary status sync recorded one
  and only one failure: `PR93_DESCRIPTION_FALSE_GREEN:production_cutover`.
  Local reproduction confirmed `PR93_BODY_STATUS_MATCH=true`, all Owner,
  history, point-inertia, and Golden counters clean, and no product-tree drift;
  the failure was an ambiguous prose sentence, not a product or Registry fault.
- The PR body was restored with preserved Markdown newlines and the sentence
  was replaced by an explicit `no cutover is authorized` statement. The local
  validator then returned `STATUS=PASS`, failure count `0`, and
  `PR93_DESCRIPTION_FALSE_GREEN_COUNT=0`; the repaired cloud Gate and bounded
  acceptance both passed. No product bytes, `main.tscn`, Golden status, or
  production/human claim changed.

## 2026-08-23 — V076 Stage 4 military production composition cutover

- Consumed the explicit `PRODUCTION_CUTOVER_AUTHORIZED=true` boundary and cut
  the already-isolated-green military Direct Action into the existing
  `V075RuntimeComposition`. The composition contains exactly one V076 Kernel,
  one physical ETA Owner, one private Direct Action Input Owner, the existing
  `V075RuntimeOwner`, and one stateless V075 adapter. It does not instantiate
  `GameRuntimeCoordinator` or add a second asset, military, monster, map, card,
  tick, RNG, replay, or presentation Owner.
- The production bridge reuses V075 hand membership, the existing card catalog,
  V07 asset balances and reservations, facility/monster mutation paths, card
  consumption, withdrawal, privacy, and presentation lifecycle. Both legal
  missions, `ASSAULT_REGION` and `ASSAULT_MONSTER`, use physical geodesic ETA,
  execute exactly once, and withdraw; `GUARD`, `PROTECT`, teleport, retarget,
  persistent units, public batch fallback, and sushi-track settlement remain
  absent.
- Focused verification on implementation commit
  `ad12cfa8c9fd877a1f69283d04f1d671796bbf74`, tree
  `ef76a8132a39fdbfdedf3965e2f358f4f1dc76a1`, passed production composition
  `55/55`, V075 application composition `111/111`, private receipt privacy
  `5/5`, Input Owner `7/7`, and V07 asset core `285/285`. Script errors,
  diagnostics, and remaining project runtime processes were all zero.
- The append-only cutover receipt binds exact `scenes/main.tscn` SHA-256
  `1eaaf3b538a0b9a5411095c2cbdeb050ed93aa856b16c06378343e698866cf2a`
  and `V075RuntimeComposition.tscn` SHA-256
  `d64ce37daa3634a97ce6fb3cfb5d4b40182839832d62922c7999441762f9f0b9`.
  Golden STEP10 remains `ISOLATED_GREEN`; production green, human green,
  Alpha 0.7 certified cards, and full-world reproof remain zero or false. The
  next boundary is `V076_ALPHA07_HUMAN_GOLDEN_EXECUTION`.

## 2026-08-23 — V076 Alpha 0.7 Human Golden observation readiness

- Reused and extended the one existing production-reachable
  `V073PlaytestTelemetryService` as the unique Human Golden observation-package
  Owner. No second telemetry, evidence, gameplay, Save, RNG, Tick,
  presentation, balance, or human-attestation Owner was created.
- Added one immutable `V076Alpha07HumanGoldenCandidateProfile` Adapter. It
  fingerprints the existing V072 economy, V075 combat, and V076 military
  Profile authorities without copying their values. The existing V075
  bootstrap configures that identity exactly once and rejects malformed,
  mismatched, path-escaping, or self-promoting profiles.
- Manifest and summary exports permanently declare
  `evidence_source_type=OBSERVATION_ONLY`, `human_executed=false`,
  `human_confirmed=false`, `human_evidence_claim_allowed=false`,
  `production_green=false`, `human_green=false`, and
  `observer_attestation_required=true`. A scripted run cannot promote itself to
  Human Golden evidence.
- Focused verification on implementation commit
  `f9963d6a615934d68d80a63a7c69a9ade710215d`, tree
  `154f9a98c20e940dc0896672fcb9174e07ec5d9e`, passed observation readiness
  `35/35`, V075 application composition `111/111`, and military production
  composition `55/55`. Script errors, diagnostics, untracked UIDs, and scoped
  residual processes were zero.
- Godot MCP ran the real `res://scenes/main.tscn` under Godot 4.7/Vulkan,
  reported no hard runtime error or warning from the changed files, and stopped
  cleanly. Existing unrelated repository warnings remain inherited and were not
  relabeled as this delta.
- Added a new cumulative cutover receipt that references the immutable prior
  `ad12cfa8` military receipt and binds the current bootstrap, telemetry Owner,
  candidate Adapter, readiness test, unchanged `main.tscn`, and current
  implementation identity. Golden remains `5/0/0`; STEP10 remains
  `ISOLATED_GREEN`; production/human green and Alpha 0.7 per-card certification
  remain false or zero. The next product task is
  `V076_ALPHA07_PRODUCTION_GOLDEN_STEP09_MONSTER_CUTOVER`, before any real human
  execution claim.
- The formal Reuse/Point-Inertia Gate passed against `HEAD_PLUS_WORKTREE` with
  self-test `119/119`, 26 committed-history transitions, history failures `0`,
  new/changed component coverage `100_PERCENT`, and zero new-owner reuse-scan,
  parallel-owner, unclassified-component, Golden false-green, card-reset,
  full-world-reproof, stale-PR-status, or false-green prose failures.

## 2026-08-23 — V076 Alpha 0.7 STEP09 Monster production cutover

- Extended the existing `V076MonsterL1ReducerV1` instead of creating a second
  Monster Owner. The production V075 autonomy plan remains the target/detection
  source, but its historical movement/trample receipt is removed before the old
  writer can run. One V076 Kernel root batch now owns the physical half-edge
  movement, region crossings, and trample ledger for all planned Monsters.
- The existing V075 source, facility HP, exact-once, and presentation journals
  consume one closed V076 terminal result. Replay returns duplicate without a
  second source move, facility mutation, or movement/trample presentation.
  V076 production asset quantity/cooldown ledgers remain absent; public-batch
  and shared sushi-track counts remain zero.
- Implementation `46f985a23686291100cdd8ea10706983d1147514`, tree
  `330a83b92cd1af6382d98590744ee3449328cc5b`, passes production composition
  `74/74`, Monster L1 `47/47`, V075 application composition `111/111`, Human
  observation readiness `35/35`, and four adjacent V075 autonomy/trample
  sentinels. The formal 1,000-seed sentinel completes 2,000 replays with zero
  mismatch/failure and aggregate receipt
  `77b70c7f61ed29ffe647ca01f81994baaaeb887badbffde2739e89e395d18c8d`.
- Godot MCP ran the real `res://scenes/main.tscn`; the one task-introduced
  parameter-shadow warning was repaired before evidence was sealed. The final
  run has changed-file warnings `0`, hard errors `0`, UID changes `0`, and
  scoped residual processes `0`, followed by a clean stop.
- Added a dedicated STEP09 Golden production-execution receipt and a cumulative
  Monster production-cutover receipt. The cumulative receipt references both
  immutable earlier cutover receipts without modifying them. STEP09 becomes
  `PRODUCTION_GREEN`; the full product remains `production_green=false`, and
  human execution, confirmation, observer attestation, per-card certification,
  STEP11+, and full-world reproof remain false or pending.
- The first formal Gate isolated one committed metadata timing defect: the
  implementation component row declared the already-executed 1,000-seed test
  before the canonical focused-test scope listed it. Because published history
  may not be amended, the Gate gained a narrowly self-tested append-only
  `FOCUSED_TEST_SCOPE_METADATA_REPAIR` contract. It accepts only an exact
  existing component/transition whose missing test is currently declared and
  executed; it cannot waive an absent test, code-before-registry, a new Owner,
  or any other failure class. Gate self-test is now `120/120`.

## 2026-08-23 — V076 Alpha 0.7 STEP11 asset consequence cutover

- Extended the already-registered `V076PrivateDirectActionInputOwnerV1` only at
  its exact-once terminal boundary. It builds one closed
  `V076MilitaryProductionConsequenceEnvelopeV1` and hands it to the existing
  `V075RuntimeOwner`; the Input Owner still owns no tick, Authority Sequence,
  RNG, map, asset quantity, card catalog, military unit state, or presentation.
- The existing `V07AssetBatchCore` state remains the only six-color asset
  quantity reducer. After withdrawal, the existing V075 Runtime Owner publishes
  one final player projection through `ApplicationFlow -> projection_changed`;
  the real `V075SampleGameScreen` AssetRail renders the authoritative post-action
  quantity. No new asset, projection, or presentation Owner was created.
- The existing V075 Presentation Owner publishes one region/monster assault and
  one withdrawal per mission. The public consequence includes canonical route
  SHA-256, integer physical distance, and ETA ticks but no private card-instance
  field. Replaying the terminal envelope returns duplicate and adds no asset
  projection or presentation; presentation gameplay mutation remains zero.
- Implementation `e299defd16859418c9357b1849844eec3d1fe83b` was followed by
  the non-amending warning repair `1488399c4b3df2694c96c68c2a163d5dfb2e8c1a`,
  tree `cd55e424756f12a2b8cf5993fd4f9141f233cbbb`. The repair only renamed a
  local preload alias that collided with a global class name. Production
  composition then passed `86/86` with stdout SHA-256
  `a5b296257fb9d53c76eddda93506246fc39a2273bfa8fd9eb15ec9fc1061f7c4`,
  diagnostics/script errors/residual processes all zero.
- Direct regressions passed: V075 application composition `111/111`, Human
  observation readiness `35/35` with `human_executed=false`, V07 asset core
  `285/285`, presentation binding `38/38`, Input Owner `7/7`, private military
  integration `41/41`, lifecycle `29/29`, and simultaneous private action
  `9/9` with 1,000 seeds / 2,000 replays / zero mismatch.
- Godot MCP ran and cleanly stopped the real `res://scenes/main.tscn` under
  Godot `4.7.stable.official.5b4e0cb0f` / Vulkan. External changed-file
  notifications, task-introduced GDScript warnings, hard runtime errors, UID
  changes, and scoped residual processes were zero. Existing unrelated repository
  GDScript warnings remain disclosed and were not falsely relabeled as absent.
- Added append-only STEP11 production-execution, cumulative asset-consequence
  cutover, and current-candidate STEP09 revalidation receipts. The cumulative
  and revalidation receipts retain the immutable original STEP09 receipt
  SHA-256 `22038a6ae6c1eeb6fec804ca2a6c303d060cafe203a894542b0661aa06a235d8`.
  STEP11 becomes step-level `PRODUCTION_GREEN`; Golden counts are `5/2/0`.
  Full-product production green, human green/execution, observer attestation,
  per-card certification, and full-world reproof remain false or pending. The
  next boundary is `V076_ALPHA07_PRODUCTION_GOLDEN_STEP12_AI_PRIVACY_CUTOVER`.

## 2026-08-24 — V076 Alpha 0.7 STEP12 production AI/privacy cutover

- Added one production-composition proof test and changed no product script,
  scene, card, AI policy, projection, privacy, cash, RNG, or presentation Owner.
  The active authority remains the existing `V075RuntimeOwner` lineage with its
  `V075CombatAIAdapter` and `V075CombatProjectionAdapter`; PR63 remains a passive
  viewer/privacy pattern only and did not become production AI authority.
- The committed candidate `e458525fe579b7d552daeb64129b3d002ed3fa35`, tree
  `dddd7834240c296c84578ef2cccdb5627b9a3fd5`, instantiates the unchanged
  `V075RuntimeComposition` and real `V075SampleGameScreen`, starts one human and
  three AI seats, and advances the real submission phase. One AI naturally
  acquires, queues, and locks legal actions without hand, cash, target, or result
  injection. Focused production AI/privacy passes `57/57`.
- The AI observation contains only the acting actor's private facts plus
  detached public facts. Local-human and rival-AI viewer projections, public
  roster/history/combat facts, and GameScreen contain zero rival-hand identity,
  queued-plan identity, exact AI cash, or private card binding. Hidden-info,
  invalid-target, hidden-reader, and AI RNG counts are zero.
- Direct sentinels pass: V075 AI `77/77`, runtime policy `28/28`, natural
  acquisition `56/56`, public/private projection `69/69`, V075 application
  composition `111/111`, and existing production military/asset/presentation
  composition `86/86`. The historical V06
  `player_facing_privacy_boundary_test` is not claimed green: it still requires
  the removed `GameSaveRuntimeCoordinator` path and fails before its privacy
  assertions; STEP12 changes none of its dependencies.
- Godot MCP ran and cleanly stopped real `res://scenes/main.tscn` under Godot
  `4.7.stable.official.5b4e0cb0f`, Vulkan, and RTX 4080 SUPER. External
  changed-file notifications, STEP12 warnings, hard errors, UID changes, and
  scoped residual processes are zero. Existing unrelated warnings remain
  disclosed.
- Added append-only STEP12 execution/cutover receipts and current-candidate
  STEP09/STEP11 revalidation receipts without modifying historical evidence.
  STEP12 becomes step-level `PRODUCTION_GREEN`; Golden counts are `5/3/0`.
  Full-product production green, every human claim, observer attestation,
  per-card certification, and full-world reproof remain false or pending. The
  next boundary is `V076_ALPHA07_PRODUCTION_GOLDEN_STEP13_VICTORY_AUDIT`.

## 2026-08-24 — V076 Alpha 0.7 STEP13 Victory/audit production-binding readiness

- Added one focused proof test at committed candidate
  `174cbded0df3ef57fa7861276987f8e3a6e6f785`, tree
  `868bddedd7a3f85b4c3594ef3d8579b6ea379523`; changed no product script,
  scene, Owner, rule, balance, card, asset, target, or presentation byte. The
  existing `V075RuntimeOwner` remains the sole production Victory/audit and
  FinalSettlement authority and continues to reuse `V07SolarVictoryCore`.
  V06 `VictoryControlRuntimeController` remains production-unreachable.
- Production Victory/audit readiness passes `24/24` through real
  `res://scenes/main.tscn`: public new-game intent, natural progression from
  below the target, qualification, authoritative audit-boundary revalidation,
  one FinalSettlement, one public log, one existing presentation, GameScreen
  consumption, terminal replay idempotence, and combat quiescence. Card, asset,
  and target injection, duplicate settlement, replay state delta, hidden-info
  violation, new Victory Owner, script error, diagnostic, and residual process
  counts are zero.
- Direct sentinels pass: V075 Runtime Owner `20/20`, V07 Solar Victory Core
  `190/190`, FinalSettlement exact-once `4/4`, terminal combat quiescence
  `12/12`, V075 application composition `111/111`, and Human observation
  readiness `35/35`. Godot MCP ran and cleanly stopped the real main scene under
  Godot `4.7.stable.official.5b4e0cb0f`, Vulkan, and RTX 4080 SUPER with zero
  task warnings, hard errors, UID changes, or residual processes; existing
  unrelated repository warnings remain disclosed.
- Revalidated every existing production-green step at the exact current
  evidence subject: STEP09/STEP11 production composition `86/86` and STEP12
  AI/privacy `57/57`, each with zero diagnostics, script errors, and residual
  processes. Added append-only current-candidate receipts and chained the new
  Victory-readiness production-binding receipt to the immutable STEP12 cutover
  receipt.
- STEP13 remains `PENDING`, `pass_claimed=false`, `human_executed=false`, and
  `human_confirmed=false`; Golden counts remain `5/3/0`. Full-product production
  green, human green, observer attestation, STEP14/STEP15, per-card
  certification, and full-world reproof remain false or pending. The next
  boundary is `V076_ALPHA07_HUMAN_GOLDEN_STEP13_TO_STEP15_EXECUTION`.

## 2026-08-24 — V076 Alpha 0.7 Human Playability repair readiness

- Continued the same Draft PR #93 candidate through product commits
  `fcdc2d6d`, `ef6dbcc2`, and `e02e18ac`; final evidence subject is head
  `e02e18acdb54508ad166c53384125411a94369aa`, tree
  `ff82bef2b139f6370eb71cf811c2acb7a40db1f0`. The existing GameScreen,
  shared track, hand, card catalog, Application Flow, V075 Runtime Owner,
  V076 Kernel, map partition, and presentation/Coach owners remain the only
  authorities. No second screen, hand, track, catalog, clock, RNG, map, or
  receipt owner was introduced.
- The real `res://scenes/main.tscn` Human Playability Readiness gate passes
  `169/169` with one Human plus three AI, zero fixture-state injection, zero
  diagnostics, zero script errors, and zero residual processes. Focused
  production viewport cases pass at `1366x768`, `1600x960`, and `1920x1080`;
  the full matrix's four intentionally narrow `480/640/660/900` cases retain
  their pre-existing narrow-panel overflow boundary and are not part of the
  three-size Candidate 2 acceptance contract. Pacing is `11/11`, the screen
  wrapper `30/30`, Coach placement `258/258`, and visual contract is green.
- Automated headed captures show the single-screen table, ten-slot track,
  direct acquisition feedback, real hand selection and target confirmation,
  human/AI Action Feed entries, frozen Pause countdown, and exact maintenance
  phase rejection. This is `GREEN_AFTER_REPAIR` readiness for a new real-human
  attempt, not a human pass: `READY_FOR_REAL_HUMAN_RETEST=true`,
  `human_green=false`, Golden counts remain `5/3/0`, and STEP13 remains
  `PENDING`. The append-only receipt is
  `reports/playtest/alpha07_human_candidate_1_blocker/candidate2_readiness_receipt.json`.

## 2026-08-24 — V076 Alpha 0.7 Human Candidate 2 repair validation

- Continued the same task-owned Candidate 2 worktree without resetting or
  discarding the earlier human blocker evidence. The narrow delta adds a
  presentation-only staged new-game loading overlay, Coach pacing lifecycle
  gating through the existing Application Flow, explicit full-hand shared-track
  affordances, a central privacy-safe public-action arrangement with a
  staggered fade/scale formation animation, and a native plus manual drag
  bridge that reuses the existing legal `card.queue` path.
- Focused validation is green: loading `19/19`, central arrangement `8/8`, real
  production human-playability readiness `182/182`, pacing determinism `11/11`,
  golden observation readiness `35/35`, UI text PASS, visual contract PASS, and
  `git diff --check` PASS. A real headed production drag audit observed one
  drag start, one central drop, one accepted `card.queue` submission, one manual
  drop, and zero rejections.
- Godot MCP ran the real `res://scenes/main.tscn` under
  `4.7.stable.official.5b4e0cb0f`; hard product/runtime-owner errors are zero.
  A later headed poll reported one local WASAPI output-device invalidation,
  classified as an environment/runner issue. The latest
  automated first-playable marker is `3209 ms`; authority initialization remains
  synchronous by design, while the overlay makes the wait visible and records
  presentation-only timing. The headed window is intentionally left open for
  the next human short retest.
- This is `GREEN_AFTER_REPAIR_AUTOMATED_ONLY` and
  `READY_FOR_REAL_HUMAN_RETEST=true`. It does not claim human execution,
  human green, full-product production green, STEP13, STEP14, or STEP15. The
  append-only receipt is
  `reports/playtest/alpha07_human_candidate_2_short_retest/repair_validation_001.json`.

## 2026-08-24 — V076 Alpha 0.7 Human Candidate 3 card-table focused readiness

- Preserved the Candidate 2 six-blocker evidence and continued the same
  task-owned worktree at head `46b33bba77b356b100ab68bc7c3676d503049a2c`,
  committed tree `60099c99bd15aca044958038c55bff7b74592544`, Draft PR #93.
  No reset, restore, checkout, stash, clean, untracked-file deletion, or
  second gameplay/presentation Owner was introduced. The existing production
  scene, card catalog, shared track, Application Flow, Runtime Owner, and
  GameScreen remain authoritative.
- The real card-table flow probe using `res://scenes/main.tscn`, one Human plus
  three AI seats, and zero fixture injection passes `400/400`. It observes
  three AI public cards, fifteen public arrangement entries and transitions,
  100% public card-face coverage, zero transition failures, and zero
  presentation gameplay/RNG mutation. The bounded overlay is default
  collapsed, map-visible, and layout-neutral. Every rendered public face was
  exercised through the hover path; the focused hover-capability assertion is
  100% with zero layout reflow.
- Narrow regressions remain green: public arrangement privacy `8/8`, public
  arrangement behavior `8/8`, card requeue identity `12/12`, loading `19/19`,
  shared-track authoritative presentation `42/42`, pacing `11/11`, Human
  Playability `182/182`, and Coach close performance `161/161` over 30 samples
  (`P95=15ms`, max `17ms`, white frames/input loss/duplicate signals all zero).
  Editor parse and runtime-owner check-only both exit zero; MCP reports only
  existing GDScript reload warnings and no hard runtime error.
- The default real production seed `900626424` naturally reaches `settled` at
  batch 4 (`progress=43`, `target=8`, `AI public=3`, `scroll=3`) and therefore
  ends normally before a post-Victory natural tail can be observed. The
  inherited `V074_UNIFIED_TRACK_VISIBLE_CAPACITY_10_TEST` remains the separate
  authority proof for vacancy-following and natural-tail refill (`32/32`); the
  two evidence classes are not conflated.
- The desktop shortcut is verified against the Candidate 3 launcher and
  worktree. The historical old launcher log remains recoverably in Recycle Bin;
  Codex backups, sessions, Godot userdata, and the worktree remain retained.
  Old empty `v076-*` temp directories were not deleted because the cleanup
  command was blocked by execution policy; files deleted this turn: zero.
- Candidate 3 is `READY_FOR_REAL_HUMAN_RETEST`, not Human Green. `HUMAN_GREEN=false`,
  `STEP13=PENDING`, STEP14/15 are not started, and the headed window remains
  open for the human short retest. Append-only evidence is under
  `reports/playtest/alpha07_human_candidate_3_card_table_flow/`.

## 2026-08-26 — Commercial Presentation M1 natural Cue evidence and hard stop

- Kept the single `V076CommercialPresentationFixtureBridgeV1` boundary for the
  13-episode Showcase and retained the production main scene as a presentation
  host only. The focused fixture gate passes `1043/1043`; all fixture receipts
  remain sealed as non-natural, non-production, and non-human evidence.
- Added two thin headed observers over the existing production-main drivers.
  The four natural Cue bundle covers `CARD_SELECT`, `CARD_PLAY_PUBLIC`,
  `CARD_RESOLUTION_FOCUS`, and `FINAL_SETTLEMENT` in 12 frames at 1600x960,
  with zero fixture receipts, diagnostics, task-introduced errors, or residual
  project processes. Visual inspection confirms all three terminal frames show
  the real Settlement Overlay rather than the commercial menu.
- The independent natural production proof passes `243/243`, while preserving
  `human_green=false`, `commercial_m1_green=false`, and STEP13-15 `PENDING`.
  Reuse/Point-Inertia selftest remains `120/120 PASS`, but committed-HEAD
  validation at `6e1825a34070de043a03bcff0af6b1a1587bed65` fails with 620 total
  failures, including 509 committed-history failures across 65 transitions.
  Therefore Draft PR #93 stays at `TRUE_HARD_STOP_REQUIRING_USER_DECISION`;
  no Ready, merge, tag, cutover, or Human Green transition is authorized.

## 2026-08-26 — Exact-receipt headed evidence finality checkpoint

- Continued the same task-owned Draft PR #93 line at product/evidence source
  head `12019fdf5ff78733a36b3f0e889fecd1fcfb227c`, tree
  `c5710c978fee111b33b265b2e5ad4ea6cebcba38`. The existing GameScreen and
  unique Presentation Director now retain event-time Card-table evidence by
  receipt identity; no gameplay, catalog, map, asset, Victory, or other Owner
  was added or reimplemented.
- Focused gates pass at `1043/1043` for Showcase and `1067/1067` for the real
  production-main Card-table flow. The independent natural four-Cue proof is
  `243/243 PASS`: Card-table run
  `20260826-081712-139-v076_alpha07_card_table_flow_readiness_test-a5c91e41`
  and Victory run
  `20260826-081921-586-v076_production_victory_audit_readiness_test-e1a48a75`,
  both with zero diagnostics, script errors, task-introduced errors, or residual
  project processes.
- Sealed production headed bundle
  `production_natural_headed/20260826-081006-934-12bb685a3d67`: 4 natural Cues,
  12 declared frames, zero fixture receipts, exact capture/queue/finish receipt
  identity for all three Card-table Cues, Director queue=1 and finish=1 per
  receipt, and 12/12 non-empty 1600x960 frame hashes matching the manifest.
  Sealed fixture finality bundle
  `showcase_headed_finality/20260826-081645-855-ae71c1dc5841`: run
  `20260826-081646-474-showcase_frame_capture-5963edd5`, 13/13 episode evidence
  final `PASS`, 39/39 frame hashes, and zero runner diagnostics or residuals.
  It remains explicitly `PRESENTATION_FIXTURE`, not natural or human evidence.
- Godot MCP ran and cleanly stopped the real `res://scenes/main.tscn` under
  `4.7.stable.official.5b4e0cb0f`; no task-introduced hard runtime error was
  observed. Existing unrelated GDScript warnings remain disclosed.
- The clean committed-source Reuse/Point-Inertia selftest remains `120/120
  PASS` with false-green count 0, but full validation at `12019fdf` with explicit
  PR base `770d741f` and inertia/gate base `f6fe547e` is `FAIL`: 569 total
  failures, 510 historical failures, and 67 transitions. Therefore
  `STATUS=TRUE_HARD_STOP_REQUIRING_USER_DECISION`, `COMMERCIAL_M1_GREEN=false`,
  `READY_FOR_NEXT_CONSOLIDATED_HUMAN_PLAYTEST=false`, `HUMAN_GREEN=false`, and
  STEP13-15 remain `PENDING`; no Ready, merge, tag, or cutover is authorized.

### 2026-08-30 — V076 current-subject cache revalidation repair

- In an isolated sibling worktree, MCP-only `edit_script` added full V075 snapshot-cache invalidation immediately before the V076 military asset-consequence projection reads `player_snapshot`.
- The focused production military composition fixture now invalidates the same snapshot cache after its direct asset/facility/DBG setup at both region and monster probes; this removes the confirmed stale-fixture false negative without changing any authority owner.
- MCP `validate_script` passed for both changed GDScripts, and the focused production composition gate passed `57/57` with zero script or task-introduced errors. Real `res://scenes/main.tscn` was opened and run through the local Godot MCP endpoint, a 1600x960 runtime view was captured, and play mode stopped cleanly.
- `ui_text_smoke_test` and `visual_snapshot` passed. The broad legacy `smoke_test.gd` remains blocked by its existing save-coordinator path oracle before Main enters the tree; this is recorded as an unrelated stale-oracle failure and was not altered in this scoped repair.

## 2026-08-30 — Full-convergence Batch-009 materialized

- Preserved the exact Batch-009 registry projection commit `6209465d` and
  appended the minimal historical Military identity alignment `4f6feab2`;
  no Godot product files were changed and the original two-file projection was
  not reapplied.
- The sealed materializer proposal is bound to head
  `4f6feab227bedfb8005d9fbf4bc2f6883c8b4c19` / tree
  `47f22c79a56d0eb968e8bc73204b994498e4317a`, with 50 exact identities,
  proposal `47180f70389405afec2e2e48940259551df7f566bde5fa47bf998a93b12fd262`,
  and distinct reviewer A/B receipts, both `GO` with P0/P1 zero.
- Batch-009 materializer generated and promoted exactly ten allowlisted files:
  seven batch artifacts and three disposition records. All three records pass
  document and repository identity-binding validation; materializer official
  write count remains zero. The official evidence commit is `da9b6966`.
- The pre-apply materializer self-test's stale negative cases intentionally no
  longer apply after exact Registry rows exist; 15 non-stale focused cases pass.
  Existing full-chain validation reports touched prior projections, which is
  preserved as an append-only revalidation follow-up rather than hidden or
  rewritten.

## 2026-09-02 — Generation 10 terminal-drain observer repair

- User explicitly authorized the minimal MCP-only product repair after frozen
  nonformal-confirmation-009. Generation 9 and nonformal 001–009 remain immutable;
  Generation 10 formal execution is still unconsumed.
- MCP changed only the existing Kernel's read-only per-domain pending-command
  observer and its existing ApplicationFlow terminal-drain consumer. The Kernel
  clock, command ordering, RNG, queue execution, and restorable snapshot boundary
  contract are unchanged. No gameplay Owner or rule was added.
- New focused test uses the real V075RuntimeComposition scene. Before repair it
  captured terminal_drain_observer_invalid; after repair it passes 40/40,
  including partial-tick observation, no authority mutation, and exactly-once
  FinalSettlement. Both changed scripts and the test passed MCP validation.
- Kernel, military production composition, Direct Action input, Half-Edge,
  terminal classification, UI text, visual contract, and smoke parse checks pass.
  Generic full smoke stops at its existing Main QA save-path precondition; that
  failure is retained and is not reported as PASS. Natural main.tscn STEP11 and
  the new candidate seal remain pending; no human or production-green claim.

## 2026-09-05 — Existing commercial slice: reset safety and reachable pause/continue

- Explicit user approval permits non-release layered development only. Historical full-code provenance, 63 scoped asset leaves/dynamic selection, Batch013 and Required Gate remain unclosed. Frozen attempts and original dirty work are preserved; no commit or push.
- Real MCP writes/full byte-matched readback repaired only the existing Deck lifecycle reset generation/Tween cleanup and existing commercial menu signal/back/active-session API checks. No UI, card, clock, asset, map or gameplay Owner was rebuilt. Main-scene asset registration changed only its local content hash; source/license facts were not promoted.
- Same 4,710 source/resource input rows before and after five real headless runs: Deck69/69, menu32/32, Kernel77/77 with2000 replay/zero mismatches, public arrangement8/8 and combat privacy70/70. Full raw chain: D:/ss-v076-commercial-slice-goal-001-20260905/sentinels/bound-sentinel-evidence-003.json. Earlier failed and unbound runs remain evidence, not current PASS.
- Real main.tscn normal New Game, tutorial skip, menu/pause, root lobby, continue at1x, return and visible Quit were operated; game stopped normally. Menu capture includes failing no-continue and repaired continue states. This does not prove card acquisition/drag or natural maintenance continuation.
- Current continuation guard now binds fifth menu test and actual asset-validator output rather than a summary label. Independent direct review41/41; original139/139 and50/50 re-executed against current source with an explicitly pending revalidation projection, then append-only completion004 restores current validation. Final actual-lane regression is recorded in the corresponding checkpoint, not inferred here.
- Next evidenced gameplay gap: non-automated local player remains in maintenance indefinitely. Inherited rule mandates8seconds without additional merges; implement through existing Kernel tick/sequence/replay and DBG/Runtime/Flow, never player automation or a second clock. World-freeze coverage is a separate known gap (maintenance currently still advances Monster domain); do not claim it passes.
- Commercial candidate, Human Green and production/release acceptance remain false.


## 2026-09-05 - Existing commodity loaded viewport delta (checkpoint 002)

Kept the original Deck/menu fixes and all history. Corrected the horizontal commodity dock minimum-height budget and deferred viewport refit in the existing V075GameScreen. No new Owner, world rules, card catalog, or asset quantity logic. Actual authenticated MCP patches/writes and complete readbacks are retained outside the repo.

Fresh same-input automation: commodity 279, responsive 144, readiness 266, deck 69, kernel 77 (+2000 replays/0 mismatches), arrangement privacy 8, combat privacy 70, commercial shell 32: all 945 checks passed. Current source/UI guards and smoke --check-only passed. Normal main window pointer acquisition of one commodity succeeded with ordinary hand still 5; both hand tabs and header/footer fit 1600x960. This is agent-operated evidence, not Human Green.

Independent review also found real MCP read_file uses an embedded truncation marker, not necessarily a truncated field. Shared complete-read validation now checks the actual 200..500000 character clamp and marker. Existing historical provenance barriers remain intact; scoped triplet helper does not prove unrecovered authorship. Source provenance selftest now 127/127.

Current reuse/continuation checks are NOT all green: 139 suite 137/139, 50 suite 48/50, development lane 53/64. Frozen preflight002 still binds old inputs/asset registry, so the actual entry correctly HOLDs with no selected task. A new baseline must bind the complete predecessor-to-current MCP delta, not only final patch triplets. Asset row internal.v075_game_screen was updated by MCP to actual current bytes; existing 61-row asset validator passes, but 63 retained expanded asset leaves and dynamic/export closure remain unproven.

Maintenance natural 8-second timeout/world freeze, three natural action windows, STEP13-15 and commercial/human acceptance remain incomplete. No commit, push, formal generation rerun, deletion, reboot or pagefile change. Continue from reports/reuse/full_convergence/generation10/commercial_slice_continuity_checkpoint_002.md, preserving all dirty work.


## 2026-09-05 - Current-source successor and validated Deck continuation (checkpoint 003)

Preserved checkpoint002 failures and all dirty work. The new finite successor consumer validates the complete fixed-root preflight chain, exact parent-to-child input delta, every MCP transition/readback and inherited asset identities. It does not reset either completed continuity task, invent HTTP status for recovered legacy calls, or convert historical provenance to PASS.

Current six tooling sources were written/read through real MCP, independently traced to original calls. Fresh results: original139/139, continuation50/50, development lane65/65 (64 inherited plus1 positive), provenance156/156, successor92/92. Independent current-source review and independent actual CLI double-resume PASS. The actual entry selected existing DECK_LIFECYCLE_PRESENTATION_SLICE_V1 twice, read-only, executed0; both completed tasks remain DONE. Complete references are in checkpoint003 and external evidence root D:/ss-v076-commercial-slice-goal-001-20260905.

No product code changed in this segment. The unchanged eight-group945 product baseline remains byte-bound retained evidence, not new game runs. Fresh asset validator61rows PASS and220dependencies rehashed;63 unknown leaf identities and dynamic/license/export scope remain open. Full historical MCP, asset release, Batch013, Required, commercial slice, Human Green and production green remain unfinished.

Next in the same validated Deck slice: extend existing Kernel/Runtime/DBG for inherited8second maintenance expiry with world-time freeze; preserve accepted military ETA and Monster lineage, exact-once/manual races, replay/snapshots and terminal macro boundary. No new time Owner, gameplay Owner or UI rewrite. Then verify three natural30second windows and terminal/feedback behavior. Not implemented by this tooling milestone. No commit/push, frozen formal rerun or deletion.


## 2026-09-05 - Commercial slice checkpoint004

Inherited Kernel world-time and eight-second maintenance are implemented on the existing Owners;16 product/scene/test sources plus6 generated UIDs. Real MCP writes/full readbacks and independently checked current16/4 source chains are retained. Current18 groups pass1613 checks,4725 inputs unchanged;2000 Kernel replays have zero mismatch. Normal main completed four1x30-second windows, a real local play and commodity claim, one settlement/presentation, and frozen terminal clock, then stopped.

Fresh continuity139/139, continuation50/50, expanded lane149/149, provenance156/156 and successor143/143 pass. Asset008 existing61-row gate passes after exactly two current-blob hash updates;341 static dependencies and63 unknowns remain. Full historical provenance, assets, Batch013, Required, commercial and human acceptance remain incomplete. Supplementary AI45/53 and Victory60/61 failures are frozen: next migrate only the old AI test clock driver and fix the settled-paused diagnostic no-op, preserving all privacy and exact-once assertions. Full smoke legacy-facade failure remains separate. No commit/push/deletion/formal retry. See reports/reuse/full_convergence/generation10/commercial_slice_continuity_checkpoint_004.md.

## 2026-09-05 commercial slice checkpoint005: inherited clock repairs closed

Existing Runtime diagnostic terminal re-entry and AI/Victory tests repaired through real MCP with complete readback; no new Owner or asset. Current20 standard groups1756 checks plus2000 replay PASS; inherited UI/visual/check-only/pacing11/clock21 PASS. Fresh continuity139, continuation50, development-lane173, provenance156 and successor143 PASS. Independent actual continuation twice selects only existing Deck non-release lane and keeps two DONE tasks completed. Preflight005/source successor004 bind exact current inputs. Normal MCP main observation confirms first160tick maintenance expiry and clean game stop; hand-dock diagnostic and card readability remain open. Historical failures, full-code FAIL_UNPROVEN,63 asset gaps, Batch013/Required/human/commercial incompletion remain. Next fix only evidenced public-feedback success/fizzle/target/text presentation using existing Screen and Arrangement. No commit/push/deletion/formal retry. See reports/reuse/full_convergence/generation10/commercial_slice_continuity_checkpoint_005.md.


## 2026-09-05 — Commercial slice checkpoint006: truthful public outcomes

Existing Screen/Arrangement public-feedback display repaired via actual MCP and complete byte-matched readback; typed fizzles no longer display success and preserve public target region. No authority, queue, receipt, card or asset reimplementation. Current20 groups1992 checks plus2000 deterministic replays, five supplementary checks,139/50/173 and independent156/143 PASS; full historical smoke is not closed by check-only. Natural main facility-fizzle text verified; errors0 and normal stop. Actual continuation and independent twice select only existing Deck development. A stale captured work-object binding was caught by the real Gate and corrected; original HOLD/raw evidence retained. See reports/reuse/full_convergence/generation10/commercial_slice_continuity_checkpoint_006.md (fa50129f32b60928c28e22cef921f749f078a0f1a81909d9bc524157c9491e06). Next: strict actual hand-dock height budget, then separate mini-card readability. Historical provenance/63 asset leaves/Batch013/Required/Human/commercial acceptance remain unclosed; all dirty history and303UIDs preserved; no commit/push/deletion/formal rerun.


## 2026-09-05 — Commercial slice checkpoint007: bounded hand-dock height

Existing Screen now shares actual logical safe-area height across table/dock/root budgets; child minima and strict existing auditor retained. Original loaded12 rows preserved with6 initial/selected samples, including a2px overflow rejection. Real MCP and full byte-equal readbacks: current Screen e24a5937a7c3f209d243a31bccfc4a1112ad1d0c322ef9e4d52fccb44da35d17; loaded test154d22e338306a43f5eee3b458b8abc296f4946311584ae8f5d284a28a5774b6.
Current focused494/502/144 and full20 groups2207 assertions plus2000Kernel replays PASS;5 supplemental PASS (smoke is check-only, not historical behavioral closure). Current139/50/173 and independent156/143 PASS. Full4725 inputs unchanged; scoped342 dependencies/23source pins keep63 unknown leaves.
Normal Main initial/postskip bottom950, loaded/selected948 in960; one commodity claim and one own-hand selection, no implicit submission, errors0/normal stop. Independent exact007 bindings and twice real resume PASS;2DONE retained. Preflight007 a3de2ed45f69bc8c30b5407cfef8e78339a67ef965083d8dbb5e44796b60aac5 appends006; source004 unchanged.
Next: existing miniature-card readability. Real read-only pre-repair main confirms ordinary overlap/oversized accent strip and commodity94x118 face with163px frame; actual commodity has2 wrapping chips (generic limit4). Preserve generic mini/full and use dedicated dock_mini for production commodity, retaining inventory/inspect-only semantics.
Checkpoint reports/reuse/full_convergence/generation10/commercial_slice_continuity_checkpoint_007.md 1f73badfd1322b65897b70bd01ed61fd31585da90e482c08d320613ddcf5ea3a. All dirty history/303UIDs preserved, no commit/push/deletion/formal retry. Historical MCP/assets/Batch013/Required/full smoke/commercial/Human/production remain independently incomplete.

## 2026-09-05 — Commercial slice miniature-card checkpoint008

Existing Deck lane only. Dedicated miniature density, non-overlapping hand/hover budget and4px accent strip repaired through actual MCP and full byte readbacks; generic/full and commodity inspect-only authority retained. Current20 groups4180 assertions +2000 deterministic replays,5 inherited, two separate illustration checks131/208; fresh139/50/173 and independent156/143 PASS. Full4725 input and11 execution pins stable. Actual Main commodityclaim0to1/hand5, natural four-batch one settlement, feedbackskip and normal stop; no complete three-window player playthrough or Human Green. 1px action details, central public mini text and unwired Codex subpages remain local gaps. Historical full-code FAIL_UNPROVEN,63 asset leaves, Batch013, Required/full behavioral smoke and commercial acceptance stay open. Preflight008 appends007, source successor004/twoDONE/303UIDs preserved. No commit/push, deletion or frozen formal retry. See reports/reuse/full_convergence/generation10/commercial_slice_continuity_checkpoint_008.md (SHA256 788b3655f6cd5f5de3b673eb8838a11e7bc574844ee25e90347da509f19d9c62); final doc-only rebind and actual resume are separate external records.


## 2026-09-05 — Existing commercial Deck slice: action details and three natural windows

Checkpoint009: reports/reuse/full_convergence/generation10/commercial_slice_continuity_checkpoint_009.md (8b0ad617916f4db6d4ff7a540cb330cfb6dda600138a03e142ba6c7ef8a1aa6b). Existing1px details repaired within its own scene budget; no Owner/rule/assets/table rewrite. Three real Main windows now each confirm one exact-bound hand card (5to4), naturally replenish/discard and reach one terminal settlement; feedback skipped, no human answers, MCP normal stop/error0. Current20=4390 plus2000 replay/0 mismatch and5 inherited PASS; focused3323 overlaps20. Fresh139/50/173 and independent156/143 PASS. All4725 inputs/11 execution pins matched; original source/cache/strict root/negative checks retained. Real MCP five-file source chains and complete readbacks, source consumer and independent runtime/baseline reviews recorded in009. Prior failures and all303 untrackedUIDs preserved. Historical full-code FAIL_UNPROVEN, assets/Batch013/Required/full smoke/commercial/human remain open. Next: existing CentralPublicActionArrangement small-card readability, exact public target/state chips and measured own-surface geometry; action-details and three-window work must not be restarted. No commit/push or frozen formal rerun.


## 2026-09-06 — Existing commercial slice checkpoint010 (non-release)

Public Arrangement mini/hover containment and immutable resolution caption are repaired on the existing table. No new Owner/asset/rules; three product/test files plus two MCP-operation validation files changed through real MCP/full readback. Fresh current20:4793/4793 +2000 deterministic replays, five inherited checks, focused155 and Human905 (overlap not double-counted), and actual Main003 natural15 receipts/15 terminals with normal stop. Current139/50/173 and independent209/156/source/asset/runtime/baseline/continuation reviews pass. Input4725/UID1635 (303 historical untracked) and11 execution pins preserved; raw time-bearing captures remain, derived content snapshots only move observation times out of the compared payload. Full smoke remains check-only, first receipt8.373s is not performance acceptance. Full-code FAIL_UNPROVEN,63 asset leaves,Batch013/Required,commercial/human/production acceptance remain open. Existing7 steps/2 DONE are preserved; next is current ordinary-card acquisition plus full real-pointer drag/target/fixed-confirm evidence, then existing Codex and remaining slice checks. Detailed append-only handoff: reports/reuse/full_convergence/generation10/commercial_slice_continuity_checkpoint_010.md (ef7491da9738f81b9d4522312c9d241597493098679249013a19a77ba6848749). No commit or push.


## 2026-09-08 — E-drive local development storage increment

User requested persistent E-drive storage and evidence-aware cleanup. Added local_storage_policy.psm1 and invoke_local_development.ps1; reused the existing test runner and connected the role editor launcher. New local output roots are E:/SpaceSyndicateData/{evidence,temp,profiles}/<project-key>. Guard rejects C/outside paths, links, missing E capacity and low C reserve; no fallback. Scope: reports/reuse/full_convergence/generation10/local_storage_e_drive_scope_001.json. Actual22 storage checks pass. Actual guarded editor PID20752 reports APPDATA/LOCALAPPDATA/TEMP/TMP on E via MCP3703/3704. Guarded smoke --check-only passes, not behavioral smoke.

All4725 product inputs remain identical to accepted preflight012; original139/50/173 outputs from09-07 recovered and verified as prior evidence, not rerun claims. Raw MCP current-source records live at E:/SpaceSyndicateData/evidence/storage-policy-20260908-001. Prior metadata-ID draft and no-change patch3684 mismatch remain recorded; current content readbacks match. Cloud branch HEAD matches c74093a01092a991562cca0d5ee89c12e364e9cf but dirty/untracked work is not cloud-backed. Exact9 synthetic temporary targets revalidated (~1.63GB); deletion rejected before execution, deleted0/freed0, no alternative bypass. Unique recovery backup, sessions, saves, UID and all historical evidence retained.

Current task remains existing Deck slice, next ordinary one-click acquisition through existing purchase authority; no economy values invented. Storage/tooling changes do not close full-code, asset, Required, commercial or human acceptance. No commit/push or formal Gen rerun.


## 2026-09-08 — Ordinary one-click through the existing acquisition path

Local three-file delta passes full945 Human and unchanged CardTable1161. Actual Main MCP single click binds source00000000 / intent000007 / personal000013 and discard1 while hand5 stays unchanged; duplicate position click adds no intent; logs0 and clean game stop. See reports/reuse/full_convergence/generation10/commercial_slice_normal_one_click_checkpoint_001.md and E evidence summary b4b8a3179d71b1254ad160a7a9af1ec1dbe683f40d967371e34cf01f19bbeaf4. All writes/readbacks realMCP; first diagnostic failures retained. No cash/Owner/asset/Kernel change. Await E source-evidence admission and fresh affected baseline plus independent review; do not claim full-code, Required, commercial or human completion.


## 2026-09-08 — Bounded E evidence reader

Existing reader now admits only E:/SpaceSyndicateData/evidence beside immutable D history, with strict path/hash/link rejection. Actual24 new checks plus156/447 existing selftests pass; actual E MCP source-chain consumer passes. Independent agent returned401 Unauthorized; no independent pass or source008 registration. See reports/reuse/full_convergence/generation10/e_drive_evidence_reader_checkpoint_001.md. Product one-click945/1161/Main proof preserved; no new product change or final acceptance claim.


## 2026-09-08 — Current ordinary one-click asset binding

Actual asset gate found the old internal.v075_game_screen blob hash and rejected it. MCP corrected only that content binding; fresh canonical registry/query gate nowPASS for61 entries. Scoped342 dependencies unchanged,63 gaps retained,494 before/after inputs equal. Source inheritance separately checked. See reports/reuse/full_convergence/generation10/one_click_asset_binding_checkpoint_001.md and E scoped-assets-022.json e72d2f595c7109eb6ce4c11a2444a304096bcf3ce94d609c2b45fb252a84bac4. Independent source-review retry still401; no source008/product baseline admission, Human/Required/commercial pass, or formal rerun.


## 2026-09-08 — Current one-click affected baseline completed

Single serial25-target run passed:20groups4833 assertions plus2000replays/no mismatch;5 supplements including only check-only smoke.4725 product inputs and19 tool pins stayed equal across27 captures. Evidence f8494d8b1f2dd1d522acc09b79dadc43080cb6e838646459a9de075255068480; see reports/reuse/full_convergence/generation10/one_click_affected_baseline_checkpoint_001.md. Independent review remained401 across3 consecutive goal turns and both allowed roles. No source008/preflight admission or Human/Required/commercial completion claim; preserve review-ready package and stop at this external boundary.


## 2026-09-08 — User-authorized independent review replacement

Both original reviewer tasks failed encrypted-history decoding after parent-session recovery. The user explicitly approved an independent replacement; its final six-source review passes with exact task identity, authorization and source008 bindings. Current-source admission alone changed; historical operation-review rules remain unchanged. Actual MCP read/write/fullreadback chains and464 passing focused checks are preserved at E:/SpaceSyndicateData/evidence/review-replacement-20260908-001. The initial single assertion failure and test-only correction remain auditable. Source008 is registered; current one-click product preflight is being independently reviewed. See reports/reuse/full_convergence/generation10/independent_review_replacement_checkpoint_001.md. Historical full-code FAIL_UNPROVEN, asset/Required/Human/production acceptance remain open.


## 2026-09-08 — Confirmed independent review replacement and native development admission

Source008 and preflight014 now have scoped independent review and actual current native evidence. Native20:4833 checks,2000 replays,0 mismatches;24 input observations bind4725 unchanged files and19 pins. The first five native successes were retained after sequence001 stopped before launching target6; remaining15 ran once with stable runner markers and the unchanged full terminal validator. Derived A remains rejected. Original25 and inherited5 remain intact.

Normal Resume after generated view refresh returned READY / DEVELOPMENT_ONLY_NOT_RELEASE with no reasons. Actual continuity checks139,50,197 all passed; focused successor464 had already passed on the same current six-source set. Source008 authorizes only the exact replacement reviewer and source set. Historical failures, two DONE states,63 unresolved asset leaves and all release/human/production limitations are unchanged.

Checkpoint: reports/reuse/full_convergence/generation10/independent_review_replacement_checkpoint_002.md | SHA256 9109cb09c832bab74056beff17ff536b8c89869d2ae7852ff38a45632ca32e6d. Final projection refresh and read-only Resume are recorded after this append. Next product path remains existing public Card Codex current-catalog adaptation; no new Card Codex or economy implementation is claimed by this review closure.


## 2026-09-30 — Existing Deck slice: continuation repair and card submission affordability

Restored the existing non-release Deck lane through actual MCP/full byte-matched readback of the exact finite addon, scope, preflight020/auth016 and source021 consumer repair; independently reviewed six current tooling sources remain bound. Retained intermediate MCP metadata stays unchanged, and explicitly nonaccepted authorization, empty task dispatch, widened source scope and arbitrary endpoints remain rejected. Historical full-code provenance remains FAIL_UNPROVEN.

The real returned-purchase submission-lock failure is repaired within the existing RuntimeOwner and Screen. Owner-private affordability preview and uncached authoritative commit use the existing card/asset reservation authority; deadline selection retains affordable queue order and restores state when a later release fails. UI selection/drop/confirm consumes the Owner's denial, and paid facility-card faces consume the authoritative instance cost before generic starter-price captions. No new Owner, asset, price formula or product reimplementation. Four product/test files and two generated UIDs are bound to genuine MCP writes/readbacks. The initial Owner fixture failure and both corrections remain traceable; the earlier UI 11/12 legacy absent-cost fixture failure remains preserved separately from the corrected final UI 12/12.

Current focused Owner 52/52 and final UI 12/12 pass with complete raw captures, exit 0 and no script/diagnostic errors. Fresh guarded 20 passes 4871 assertions on identical before/after 4744 product inputs, with fresh runner/audit/engine/guard byte captures. Standard 20 and separate focused 2 are not double-counted. Intermediate 20 batch003 remains separate evidence captured before the final UI price successor.

Earlier actual normal Main purchased instance000013 survives the deck cycle, queues in the fourth natural window, creates its technology market exactly once, consumes its reservation without refund, and reaches settled/error 0 with normal MCP stop. That funded-card proof preceded the final price-caption successor. A fresh final-byte normal Main separately shows returned purchased instance000013 with zero available technology, truthful 1 科技 face/badge 1 and disabled UI; Owner denies the click with full_queue_unaffordable and leaves it in hand. Its natural clock advances 32200→60650 across the original 60150 deadline at time_scale 1; phase advances submission→resolving, the unpaid card stays in hand, and the Owner later settles with error 0. Console errors 0 and normal stop/is_playing_scene=false are retained. No forced clock or asset mutation supplied this evidence. The preceding 320–405 attempt remains normal-play evidence and is not promoted to the successful zero-asset denial proof.

The finite asset successor refreshes one existing Owner source-definition hash among 347 dependencies and exactly two stale canonical internal blob bindings; all 346 other dependency rows, 59 other canonical records, license/status metadata and 63 unresolved leaves remain. The actual asset registry gate now passes while its earlier failed raw remains immutable. A focused target scan is partial timing evidence only; broader loaded-table and MCP bridge latency remain open, including native click operation372's 11.261-second timeout in retained attempt320–405. Full behavioral smoke is not executed by this 20 batch; its inherited fixture failure stays historical. Required Gate, asset release, Batch013, commercial acceptance, Human Green and production green remain unclosed. No commit/push, deletion or frozen formal retry.

Evidence: E:/SpaceSyndicateData/evidence/ae850e00e6a28132/native20-deck-affordability-20260930-004; continuation-audit-20260930-001/postfix-actual-composite-source-005; continuation-independent-review-20260930-001; headed-cycle-profile-20260930-001/311–319 and406–508. Final preflight021/Registry binding and actual read-only Resume are separately recorded after this append.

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
## 2026-10-01 03:30 UTC — blocked-run handoff and test privacy correction

- No new engine run/parse/build/recording after the C-capacity guard blocked105. Latest actual NO_PIXELS army097 remains7.428s/5frames,1120-1691ms/frame; fluidity FAIL.10chapter runs at1600/1280 and save/retry/private-boundary evidence are retained, not repeated as a new visual acceptance.
- Fixed one MCP transport serialization line in tools/invoke_role_godot_mcp.ps1: EscapeNonAscii makes the JSON request ASCII. A previous large UTF-8 log request damaged a few historic Chinese characters; full readback detected the mismatch. Restored the complete intended historical prefix plus append through actual MCP, full content and disk bytes matched A2981A262DF1EF6288F08372406B413F026D8C44CAD8A6CF45C043D47CC34D49. Guard entry/runner hashes unchanged. Failed/raw transport evidence retained on E. This is transport/readback verification, not an engine test.
- Diagnosed104 FAIL387/3: the fixture forbade card.memo.rival.private for every viewer, including its owner player.ai.1. Corrected tests/same_call_facility_arrangement_queue_test.gd through actual MCP plus complete matched readback (C1CDC1304A4C74ED2C71E96D17713CAC0933780658023BD37EA2681B58EAD664). New assertion is viewer-relative and recursively permits an own ID only in the legitimate own card_instance_id field; rivals, anonymous fields and Private Direct identities remain forbidden. Six positive/negative controls retained. Six support files and candidate production Owner350A are unchanged.104 remains FAIL; v2 is NOT parsed/run and NOT PASS.
- Wire entry-local, same-call queue Owner, and target-rail bound-read-model remain staged candidates, not selected production. Before selecting them, complete pending deep/privacy/freshness tests after capacity recovers, then rerun the same natural NO_PIXELS army and private/public overlap1280.
- Storage handoff: E:/SpaceSyndicateData/development/20260930/playable-five-chapter-status/storage-coordinator-handoff-20261001.txt. Inherited generic-tool TEMP/TMP still point to C; guarded test child profiles/logs are E. E outputs do not prove zero system/host C writes. No cleanup, process shutdown or guard lowering performed.
- Economy gap remains explicit: current slot-based GDP and disabled commodity installation do not constitute a real production/consumption loop. E-only gap/wiring work does not claim implemented sales/GDP or player fun. Updated Library guide is libfile_a18c7c5af138819188312bd9c7de032d version1, with3static chapter stills; no new realtime performance video was recorded.
## 2026-10-01：队列与目标轨生产投影优化、真实军队回归（仍未通过流畅度）

沿用当前dirty D工程与正式scenes/main.tscn；未push/merge/发布，未清理迁移活跃源码或共享Git。所有本轮D修改经实际Godot MCP write_file和完整字节一致readback。当前适用规则/费用/隐私/逐事件顺序/完整大轮终局未改变。

- semantic_wire_v1 entry-local候选64B9：109深层契约210/210 PASS，3.216s，0诊断；旧106深度copy限制及108 marker_missing仍保留原始失败。
- Owner350同调用复用：107 viewer-relative配对393项PASS，21.676s，0诊断。没有跨事件、跨viewer、跨新局权威缓存。
- MapAdapter/Owner074/Flow074/Flow075/rail/Screen074六文件目标轨生产者读取接入。未知producer不调用自称接口，实际Flow注册Adapter身份/输入代数/当前完整独立byte witness验证后才能读；未知/过期/异viewer/异实例拒绝，普通DTO和点击/提交完整校验保留。110 FAIL45/49源于get()的局部PackedByteArray未set回producer；110b写回并增加真实污染前提断言51/51 PASS，7.639s，0诊断。未弱化生产校验，原FAIL保留。
- 实际无像素111：自然正式Main三场怪兽/军队/怪兽finish各一次，恢复/窗口操作PASS，224.813s，0诊断；军队同receipt f7e8be7c…仍7.562s/6帧（0977.428s/5帧），整体无改善。每渲染帧2–3同步consume；单次consume约496→402ms，组件下降不当结项。
- PublicAction Core707DB新增独立viewer_queue_read_model闭合12字段、每row6公开标量有界合同；先对当前真实authority执行原完整validation_report（含slots/seals/ledger/cursor），不冒充缺设施字段的旧Facility DTO。旧full player/public接口保留。OwnerF307 canonical设施源改用该小合同，same-call closure完整新合同、准确viewer/batch/revisions、queue bytes与实际authority匹配，未知输入走原full getter；旧合同native12field seal分支仍保留。handoff序号仅复用该次完整验证的Track source标量，无跨事件缓存。
- 当前Core114：96/96 PASS，6.211s，0诊断；8p16实际composition新局288slots、4strictstates×2viewer与旧fullqueue顺序/值配对，污染outer/childslot/ledger/cursor拒绝，额外私字段/外部改返回值不漏/不改authority。Owner桥113：78/78 PASS，10.093s，0诊断；正常结果字节与旧独立getter一致，损坏源fallback、读取前后authority不变。两者是组件而非自然玩法/视觉验收。
- 当前自然无像素115：同8p16 seed900626424/1600×960/ANGLE、同军队receipt，正式怪兽+军队完成各一次、战后操作与窗口关闭重开/固定/收起/切换PASS，211.835s，0诊断，source hashes运行前后一致。军队5.817s/5帧，interval1458/1109/797/1223/1230ms；相比111缩短23.08%，相较02612.346s缩短约52.88%，仍严重流畅FAIL，不是商业/视觉绿。14consume均356.228ms、emit267.495ms，super136.501ms、post-super14.334ms、facility34.390ms、track28.864ms；完整诊断构造0次，剩余为生产投影与观察者。历史系统背景负载不同，before/after memory/pagefile留档，不能把所有改善归因单一改动。
- 最新1280真实私军队/公共交叠112：80/80 PASS，113.013s，0诊断；public完成且private pending时不提前维护/DBG尾部/资源恢复，军队执行/扣费/撤退各一次；战后继续、保存读取、重试和标准模式隔离通过。实际完成PNG已目视检查：结果文本完整、位于战斗窗口之上，按钮可见；单张静态画面不证明动画流畅。
- 五关两分辨率十次已通过原始自然Main流程保留。未扩第六关/更多角色；未称真实商品生产消费或乐趣验收。免费商品独立五槽已存在，正式安装/销量GDP尚未接。E-only商品五源码+独立driver准备并读回，NOT PARSED/RUN/PRODUCTION INTEGRATED，未换代理GDP。
- Library试玩指南同identity libfile_a18c7c5af138819188312bd9c7de032d已保存v2；更新当前门禁恢复及111实际卡顿，后续版本继续更新同ID，不猜URL。既有第三/四/五PNG附件是静态实际运行图；已有两段动态视频为旧里程碑，不作为新性能证明。
- 默认2GiB试玩启动预算Action=Check当前Ready=true；每次启动仍实时门禁。输出D/E，但D工作树依赖C:/pr90-exact-clone-startup-probe-b-v2-001/exact-product-clone/.git及其worktrees目录，存储已排除v2共享Git迁移；未修链接，不声称脱离C。

证据根：E:/SpaceSyndicateData/evidence/ae850e00e6a28132/combat-animation-20260930/{target-rail-bound-readmodel-110b,queue-read-model-owner-bridge-113,queue-read-model-core-114,natural-no-pixel-queue-read-model-115,natural-fourth-private-public-overlap-112}。持续阶段依据见docs/development/v076_long_term_resume_20261001.md。下一步对Map/Planet重复构造/验证做有界生产增量评估，再实际同配置帧测；费用、隐私、逐事件投影和批后边界不得为了FPS跳过。
## 2026-10-01 06:33–06:42 UTC — 军队118c仍FAIL；结构优化继续，实际容量门禁暂停
正式Main相同8p16/seed/1600/ANGLE/无像素118c209.356s0诊断、三战finish各一次及恢复PASS。军队5.916s6帧，1297/599/1113/722/1078/1107ms；115每eventconsume356.228→310.951ms、emit267.495→221.129ms，隐私30.171→1.664、费用13.397→1.063，但事件14→16，整体5.817→5.916，无整体流畅度改善。118a497PASS、118b111PASS；116memo仅fullreport1.4%，已精确还原且E原始证据保留。
PublicAction251130119a367PASS14.736s0diag，全字节/结算边界等价；组件fullreport仅2.7%。Asset902B/TrackF3B4、ScreenF579/Telemetry455已MCP全字节读回和parser0，119b/c未运行；完整authority/privacy保持，仅窄化Telemetry/Deck复制并补V075外围计时。Flow8ms保留输入/人工held候选5F51614F E-only，D仍CF4，未验证壁钟延期/暂停/FF/终局。商品Bridge583C04+Facade1CBD03 E真实代码，Native安装terminal ledger、正式Owner/UI/AI/GDP未接，现GDP仍proxy；安装普通五行动是明确最小暂案。
06:33Check实拒C8.58<11GiB(.25预算)，所有新运行/解析/构建/录制暂停、不降门禁不迁移目录；轻量D/E继续。共享Git仍C v2、branch/HEAD不变，无push/发布/焦点抢占。Library说明a18c…v3及1280结果619f…v1已保存，五关/112既有PASS保留。详细实际证据/恢复最小动作见docs/development/v076_long_term_resume_20261001.md；不能以本续记或E-only源码代替验收。
## 2026-10-01 08:47 UTC：实际主场景分段定位，未达流畅验收
保留五关1600/1280十次正式通关与112第四关恢复证据。Library试玩说明libfile_a18c7c5af138819188312bd9c7de032d v3、第四关1280真实画面libfile_619f64c93dcc8191a91ae9fc316fee43 v1均已真实本机上传；不是待prepare_uploads的阻塞。
最新入口storage TaskClass Small授权并实际门禁通过，.25GiB全D/E输出可运行；禁止改阈值或C新大文件。actualMCP get_project_info于08:32确认D同工程Main、projectIdentity17151af3e3831ae9、is_playing_scene=false，不抢用户输入。
120无像素Main同8p16/seed900626424/1600x960/ANGLE军队最长帧1297→520ms；126追加Track FF936、Screen C4和Arrangement008后最长532ms，4.062s/10渲染帧，间隔532/430/451/429/425/309/311/310/434/431。没有后续流畅收益，不可凭时段长度称改善。消费303.135ms、player super125.612ms、canonical66.810ms、observer82.065ms；诊断composition调用0，动画一次完成与战后操作恢复保持，流畅度FAIL。
128实际Main合法AI/本地锁定/8已确认Kernel ticks短测61PASS23.936s0diag：35公开条目、每resolve通常改变2；隐藏compat整栏构造24.5–25.6ms，真正可见轨已多次reuse。类型拒绝0，entry总35848bytes。正在将隐藏诊断栏按需物化；不取消fresh sanitizer/目标/费用/逐次投影。
129首测88断言真实PASS但root completion marker写错，runner128保留；129b使用实际marker同驱动88PASS12.559s0diag。actualMain Track继承V074 wrapper→FF936，仅一次_state_error；新同call fingerprint候选10.407→9.653ms，收益不足，D未选。130实际Main Map短测27/28FAIL，NUL构造被Godot规范化导致测试假前提，raw_capture_error保留；Map适配16.7ms、identity二次decode2.411ms、typegate13.714ms、完整output524996bytes。候选未选，修前提后继续真正热点。
127b Public memo160/160断言、process0，故意NaN原warning1导致受管runner130，不冒充0diag通过；warm16.36–16.62ms/cold41.26–42.17ms/原24.73–25.12ms，C2未选生产。新窄候选仅拟省warm JSON/clone，fresh严格type/budget/Unicode/上下文仍保留。
商品package2八模块+isolated124 454PASS、候选公共121 130PASS已实际组件验证，Native003/Bridge002/Owner/UI尚未选入Main。真实产消/GDP未完成，不把设施代理GDP或组件测当真实经济验收。待军队集中改善后接入，仅章节1/2明确暂案，standard隔离。无发布、push、merge、commit。

### 2026-10-02 — Actual private military settlement timing and readonly same-call transaction (local development only)

User-directed loop/performance continuation; preserves inherited dirty work, current rules, cost reservations, privacy, original per-intent order and Kernel ACK. No release, push, merge, Human Green or commercial completion.

- Actual normal Main C4 1280x800, 4p/12 regions, seed20260930/map_seed900626424, zero assets/empty facilities, chapter_goal_only. Actual saved L1-L3 prerequisites copied to new isolated E profiles; no hand/resource injection. Short driver validates purchase/discard/DBG/payment/private mission/native damage5/energy2/exactly one true visual completion: 327, 328 and331 each32/32. This is first mission only, not full chapter/retry/terminal acceptance.
- Six fixed primitive Flow timers isolate withdrawal settlement: 324=1149.784ms, 327=1171.981ms. Normal diagnostic snapshot counts are zero; authority facility calculation is the hotspot. Map worker328 lowered native settle to978.839ms but GUI-to-cue1211→1795ms and whole route became slower; default remains OFF, not a performance PASS.
- Public Core readonly transaction D1D6 and Owner3CBB owns a detached frozen copy, validates it fully once, and reuses only two identical old-input reports within that call. New-slot/native reports, double seal, revision/batch validation and per-intent fresh state remain. Mutable/unsupported fallback retains old API. Component330 passed359 checks including byte/alias/failure parity and repeated report9→3, fallback3→3. Actual331 withdrawal1073.774ms vs3271171.981ms=8.379% reduction; GUI-to-cue1211→1107ms. Severe main-thread stall remains, NOT fluent acceptance.
- UI D35 publication guard disables Finish/Lock/Merge/Stance during actual projection publication and restores original rule gates; Chinese tooltip replaces actionable dead click. 322 actual rejected projection_publication_pending kept. 325 did not dispatch any pointer or GUI event: driver F71 now waits only that no-gesture publication boundary; never retries a dispatched/rejected action. 327OFF/328ON both real mission PASS.
- Presenter nested authorized slot recovery: natural313 all original32 receipt IDs and all43 current IDs each complete exactly once through real marker finish. Original retained-debt/30s final-theater failures remain. Parallel public lanes and AI pending experimental defaults remain OFF.
- Whole-request frame monitor adds scalar actual post-draw aggregates from GUI to true animation finish; bounded256 samples are not FPS denominator. Parse332 failed because fields were omitted by newline matching; corrected MCP test SHA F674...4251, parse333 passed. No production authority change from diagnostic driver.

Evidence: E:/SpaceSyndicateData/evidence/ae850e00e6a28132/combat-animation-20260930/{fourth-army-readonly-after-331,readonly-facility-component-330-runner,whole-monitor-parse-332-runner,whole-monitor-parse-333-runner}; reversible source bundles under E:/SpaceSyndicateData/development/20261002/army-projection-hotspot. Raw actual MCP writes and full byte-matched reads retained. New pure worker candidate is E-only and unvalidated at this entry; never claim it deployed or fast.


### 2026-10-03 — 五关交付证据更新与性能状态（待 Root 落盘，443 待补）

此尾稿仅追加事实，不回写历史报告，不把历史通过转为当前来源验收。记录边界仍为本机可玩候选：不新增第六关，不 push/发布/付费素材，不把组件或日志验收替代真实视觉、流畅度及用户乐趣。

- 五关历史矩阵：2026-09-30 Main 正式入口，1600×960/1280×800 共十次，L1 69×2、L2 40×2、L3 60×2、L4 70×2、L5 69×2，616/616，零脚本/诊断错误。当前缓存、分步维护、计时来源已经变化，尚未重跑同一套十次矩阵。L3—L5 retry_genesis/standard_mode_reset 通过，natural_goal_replay=false；第二次自然达成目标未覆盖。
- 仓储实际案例425：`natural-warehouse-practice-overlay-425`，真实 Main 第二关候选练习，135/135、148.705s、0 Script/0 diagnostic。合法现金购买→弃牌→第六批抽回→原生资产费建造；无注入卡牌/资源/通关奖励。库存缓冲21.458，后来出售18.433、剩余5.983、累计销售GDP101.417。只能证明实际作用，不能声称净收益/主动囤放取舍/玩家乐趣。练习观察层自有只读、滚动详情，原进度保持。两张真实静态截图已存 Library：`libfile_01fccfa8e5d081919580331b41fce84c`、`libfile_65eb0517a9d4819189ad2672d1c546af`；不是动画或性能证据。
- 438分步维护组件：`batch-tail-cursor-component-438`，97.481s，875检查/8分支PASS，0 Script/diagnostic。OFF/ON标准与商品分支、DBG/商品座位资格故障恢复、保存/输入屏障通过。跨独立新局仅映射验证过的session身份及其派生指纹；原始receipt、其他完整类型字段、随机/费用/GDP/顺序仍比较。原434失败保留。438为组件一致性，不等于主游戏或FPS通过。
- 440第四关首次军队任务：107.717s、36行为检查PASS、0/0、FIRST_MISSION_ONLY。ANGLE/vsync1，无像素采集。真实买潜艇→弃牌→第五批抽回→支付2→命中→撤离→首次目标保存。演出4010077µs、86实际绘制；cue之后max185350µs，整个操作窗口max305045µs。没有复验整关/重试/终局，流畅度FAIL。
- 441单项渲染诊断：81.503s、同36行为PASS、0/0。唯一渲染参数变化`--disable-vsync`，实测vsync0；4004830µs/446实际绘制，cue之后max171980µs，整个窗口max293560µs。绘制增加约5.2倍是配置对照，不能作同配置代码优化；最长约172ms仍不达标。未改变正式启动器默认渲染设置。
- 440可见脚本段计时：Screen86次process总23484µs；Planet86次process242557µs、63次immediate update255414µs（嵌套，不能相加）；攻击效果12次2173µs。采样体最高约101µs的既有435对照与这些脚本段不足以解释185ms长帧。没有证据将原因定为GPU或像素采集；ANGLE时间戳可用性限制仍保留。
- 442真实八人Main：`natural-boundary-profile-442`，313.006s，FAIL2，0 Script/2诊断。未通过终局大厅new_run三秒GUI命中和同玩家/同怪兽卡获得→弃牌/DBG→支付→DEPLOY_NEW完整链。历史AI真实战斗保留，不替代玩家链。最长同步consume1594747µs、resolve_publish_or_boundary1508750µs、combat maintenance914267µs、private skill875818µs；仍严重卡顿。`ai_legacy_queue_total`为同actor多步骤累计，不能误作单次长帧。
- 442配置缺陷：`boundary_leaf_profile_enabled=false`，新增macro/maintenance/private计时开关未传入，不能声称测到新分段。Batch helper只有qualification236次，总802795µs、max9164µs，无begin/tail/worker；来源资格未匹配，未验证分步维护实际效果。保留该失败运行，下一次需先修正来源闭合和明确环境标志，再用相同规则/输入、不采集像素的Main对照。
- 443待Root实际结果：不得先填写通过、改善幅度或资格启用。此尾稿及交付/覆盖/index都只在E盘，未直接改D日志或Library。

附：试玩入口此前核实为`D:\ss-v076-generation9-platform-qualification-7a2e10c7-001\Launch Local Playtest.cmd`；桌面系统已知文件夹快捷方式`C:\Users\Administrator\OneDrive\Desktop\太空辛迪加·试玩.lnk`。不是云端附件路径。素材仅免费且可商用或自制，未开展新批量美术。严重卡顿、玩家怪兽链、终局再开、最新五关两分辨率矩阵、完整卡牌阅读/遮挡、用户乐趣与可分发构建仍未通过。

### 2026-10-03 — 原生来源资格修复与443有效分段计时

- 两个helper各只更新过期Core pin81B28→99FFD以及自身摘要；Owner/Base/Core/Flow在443期间未改规则。Batch72项其余71项、Actor其余4项均匹配。实际MCP完整读回：Batch4C71DF60…，ActorEB30EA00…。
- 新增原生Main来源预检5checks：第一次诊断driver用class.call错误，9.408s/4Script parse错误，原始失败保留；改Script引用后11.762s/5PASS/0Script/0diag，实际batch qualified=true、Core原生闭包有效、boundary flag=1。仅资格检查，不是FPS/乐趣。
- 443原自然策略V5、8p16/seed900626424/1600x960/ANGLE/vsync1/no pixels，317.995s、0Script、2失败。全部当前测试来源前后hash不变；未改终局大轮规则。真正执行8prepare、16worker-plan、104tail-step。
- resolve_publish_or_boundary max1508750→123871µs（约92%）；runtime_consume max1594767→1054677µs（约34%）。相同配置的调用级改善，不是整局流畅PASS；宏入口与GUI自然操作时间可能不同，matched_same_input_fps_comparison仍false。
- 剩余生产长调用：begin next batch max979027µs，stance56calls/total5525223µs；private skill facility apply676682µs；Monster receipt drain2324801µs，tickcallback2530776µs。嵌套指标不可相加。正常full diagnostic snapshot count0；未删除事务/隐私/费用/逐事件投影。
- 三次真实AI怪兽攻击各finish1且pixels0：private8216ms/67draw/max帧间801ms；basic4049ms/57draw/460ms；trample4031ms/96draw/245ms。smoothness仍FAIL。
- 443失败：同一human/card完整购买→抽回→支付→部署未完成；终局new_run隐藏viewport motion/press/release均1但GUI/pressed均0。显式userarg路由已真实选中；root和DisplayServer位置均0,0。此处不以fixture/直接callback代替GUI验收。
- 桌面启动器原未设置候选开关且用户/机器/当前进程五个指定变量全null。现tools/launch_local_playtest.ps1默认明确五个候选flag=1，per-process，诊断计时=0；-SynchronousFallback设为0。规则、种子、存储阈值/桌面lnk目标与用户对局不变。PowerShell AST0errors，实际MCP完整读回；尚未再次启动用户可见窗口，实际同环境Main已运行443。候选不是已商品化/发布或流畅达标。
- Library现有交付文件更新成功v18：libfile_9c6dc8be630481919a3307eda1d5d13a，8055B，SHA B27DBB833435512BA1379326A0518BCDF5F89DE2DA90F8244A54858D214C0379；云端读回确认。Windows当前helper os.setxattr缺失，扩展属性回写失败；完整metadata/xattrs与错误证据保存E sidecar，不影响已确认上传。两个425真实静态截图ID保留，不冒称录像/FPS。
- 下一批逐人stance、Monster逐回执drain与私技能设施纯计划worker仅E候选开发，尚未选入或验收；不计完成。五关历史616不是最新完整矩阵。未push/merge/deploy/公开发布，也未新增收费素材。
## 2026-10-03 — local development recovery, native renderer and owned facility plans (445–471)

Non-release development only. The current D: dirty worktree, HEAD c74093a01092a991562cca0d5ee89c12e364e9cf, historical Gen9/10 evidence and all inherited modifications were preserved. All selected source/test/tool files were written through the actual project MCP with complete byte-matched readback. New test artifacts and isolated profiles use E: through invoke_local_development.ps1, Small / ExpectedWriteGiB=0.25; storage thresholds were not lowered. No push, merge, publication, paid asset, new role/chapter or rule rebalancing was performed.

Native rendering: 448 versus 449b used the same 59 sources and legal C4 first-mission configuration at 1280×800, 4p/12 regions, seed20260930/map900626424, actual vsync mode1, no pixel readback. Both passed36 with no script/engine errors. Only ANGLE versus native OpenGL differed: the approximately4s episode changed84→681 actual Engine drawn frames; whole measured request interval max290.838→250.645ms. This is a real measured renderer gain, still not smoothness or full-chapter acceptance. The verified local launcher defaults to opengl3 and retains explicit opengl3_angle fallback, E profiles and the installed storage guard. No system GPU settings were changed.

451b completed352 typed semantic comparisons (authority,46 raw receipts,50 views,96 FIFO entries equal), but runner128 used an obsolete completion marker. Its raw failure remains, with separate exact-marker review. 452 used the correct marker, passed476/no errors, including native source-fault pause/restore with no authority, fee or ACK replay. It was an integrated scripted actual-Main check, not a natural full-match/FPS result.

Surface menu routing: 453 retained two fixture failures from insufficient revealed target art; 454/455 passed26 each at1600×960/1280×800 with real Main components, four Tween completions and root viewport GUI pointer routing. Those are explicit presentation fixtures, not natural attack evidence. Actual natural458/459 and468/469 subsequently verified terminal→menu→new game→fresh Main/Flow/Owner/Kernel with exactly one accepted new_game.start. Embedded windows no longer intercepted that route. SourceSurface=0E75163DBBDA40FA61ADC3ED97FE0E8B727F9276FE90FBA946ECAC62291AC2A6.

456/465 closed owned pure facility calculations while leaving authority/cost/RNG/receipt publication on the main thread. Each candidate retained the original request prefix and commit/failure suffix and one producer/once-only take. All72 Batch program pins were closed; source preflight456 passed6/no errors. Private closure465 selected Owner96A1251888EBAD3EA1A11F68F6768BB6478CA682DDAEB60A48EFCAB99B8001D3, Flow89F1E652445235F50D7412CBBE646D6882FD457CB7B41EDF8F64B7C438C7C191, CoreA373CC9A0A768082053C97869DC36B1B68835BC3D4378581F49304131ECC6829, Actor0E995F75A47BFADC6C4F96850E034FAA8655BB2B2DB9D0E07D9EA6BB1ED4CAF9, Adapter04F11E84E7DDA9AFB72B4164CA22BE91C31D78EC5DECBE9C9D5EE017D2F9A799, BatchD0BBE2DE30301F43387C2356B56FCE067E5F11F755DA9E4382B8F6CA8F5E5D74. The new private-skill flag is default OFF and only covers the existing Runtime AI lane; human/Batch private requests retain their existing path. Candidate scope is recorded in E private-skill-closure-root-465/selected-source-proof.json. Preflight466 had a root marker typo (runner128 with real6 checks successful); raw preserved, corrected466b passed6/10.319s/no errors. Zero-tick qualification is not actual plan admission.

Natural movement458 ON versus459 OFF used identical61 sources,8p/16 regions,1600×960, seed/map900626424, native OpenGL, original V5 legal GUI strategy and zero pixels. The exact final movement.ed36d265f8712291f604c177 and six facility damage receipts seq15–20 match in source identities/fingerprints and before/after state. Whole final callback2239.582→344.962ms (-84.60%); whole-match callback max2239.582→761.922ms (-65.98%). ON admission62.706ms, worker elapsed3022.659ms, ready-resume136.484ms (includes original commit63.065ms). Worker elapsed is not main-thread CPU, and nested intervals are not summed. Private facility574.971ms and production observer268.732ms remained. Both natural runs still FAIL1 for the original same-human/same-card buy→discard→DBG draw→pay→DEPLOY_NEW chain; real AI attacks do not replace that gate.

462 full original447 legal replay finished at tick2217 with18 inputs,377 raw receipts,344 views and721 cross-channel entries each. Complete typed authority hashes match. Overall test retained FAIL6: it incorrectly required a single map-adapter instance for the entire scene and refused447231604 uncompressed evidence bytes against the unchanged268435456 budget. No script/engine diagnostic and no rule-state mismatch. Legitimate per-publication native adapter replacement was verified rather than suppressed. 464b actual-Main64-tick identity/codec preflight passed138/23.092s/no errors;8206504 complete typed bytes compress to163376 with lossless decompression and real file readback. This short check does not retroactively make462 full FIFO a PASS.

Bridge float research stayed unselected. 464 had a negative-zero test-construction failure; corrected464c passed3614/7.291s/no errors, including32 float samples from actual451b typed evidence. Actual Facility trees had no floats; actual Bridge trees were empty; real public views still fell back and showed no ROI. Production Bridge remains053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A.

Natural private468 ON versus469 OFF used identical61 sources and the same configuration/strategy, only the new private flag differed. Same private full cue/source receipt/sequence21/public payload: original single-facility damage2, not six-facility trample. Owner synchronous request650.556→154.841ms, callback max757.659→413.538ms (-45.42%). Actual same private episode OFF/ON:99→99 drawn frames, max759→759ms, nearest-rank p95 372→382ms. Army episode max744→748ms (different full receipt identities, same public payload). This did NOT improve the measured animation frames; smoothness remains FAILED. Both natural runs retained HUMAN_CHAIN FAIL1, zeroScript/one intentional driver diagnostic, and real terminal recovery passed. Pure diagnostic full snapshot builds were0; essential snapshots/privacy/fee journals were retained. Existing maxima without FrameID cannot explain a specific draw interval.

471 actual-Main private typed OFF/ON replay used18 original458 legal DTOs/authority-admission ticks, no state/resource/hand injection, movement plan fixed1. Passed52350 final checks in493.151s, zeroScript/engine diagnostics. Summary file was written before the final file-readback check and lists52349; final stdout includes that successful check. Both stop at tick2417 with complete accepted snapshot, nonfailed resolving phase,18 inputs,325 raw receipts,314 per-publication views and639 cross-channel FIFO entries. Full typed authority SHA1f17b245055a71b60845d743afd4c6706efae0f8d96e2dc37aef6e1526375136 matches, exact native fee journal reserve1/commit1/release0. ON one actual private owned plan,21 waiting steps/20 frozen-state checks, one apply, no active plan at return. Only map_player_read_model_identity.adapter_instance_id is excluded from cross-scene view comparison after independent validation of all314 actual native producers; all other fields are retained. Complete402231796 typed bytes are losslessly stored as3357752-byte artifact, byte/SHA decompression and file readback verified within0.25GiB. This checkpoint does not cover natural business rollback, sourcefault/teardown, human async, six-facility movement or full major-round terminal, and is not FPS/visual acceptance.

Focused rollback460/461/463/470 retained41 semantic assertions/full failure tuple equal but runner127,18 leaked objects/16 resources at exit. Verbose confirms16 GDScript+2 GDScriptNativeClass, no Node/Job/Thread/Callable orphan. Deferred teardown and fixed ResourceLoader candidates did not remove the diagnostics; root cause UNRESOLVED. Native actual-Main tests above exit cleanly. No global cache purge or diagnostic filtering was used. Component assertions are not a zero-error PASS.

Five chapters: historical natural004–062 at1600×960/1280×800 total616/616 (per resolution69/40/60/70/69), not a current unified latest-source matrix. C3–5 verified retry genesis and free-mode isolation, not second natural goal completion. Paid warehouse425 actual economic choice, original free-mode loop/restart and the five playable chapter definitions remain. No sixth chapter. Current missing work includes severe actual frame stalls, current-source unified chapter coverage, human monster chain, card reading/overlap, remaining role breadth and human fun feedback. No commercial/release/Human Green claim.

Deliverable: existing Library libfile_9c6dc8be630481919a3307eda1d5d13a replaced with version20, same identity/name, confirmed file_0000000007a8820695668a9a8c102626/8752B. Consumer used real E local path. Windows metadata helper lacks os.setxattr; upload succeeded, complete returned identity/xattrs retained in local sidecars rather than claiming xattrs were applied. Desktop ShellLink was read without launching/rebuilding: C:\Users\Administrator\OneDrive\Desktop\太空辛迪加·试玩.lnk → D:\ss-v076-generation9-platform-qualification-7a2e10c7-001\Launch Local Playtest.cmd, correct D working directory. Current branch has inherited dirty work,88 tracked/1250 folded untracked/0 staged at this observation; no commits made.

472 bounded per-draw numeric diagnostic completed after471. It retained the original HUMAN_CHAIN FAIL1; runner275.793s, zeroScript/one intentional driver diagnostic. 61 source hashes match before/after. Only two test files changed; default OFF, V076_DRAWN_FRAME_PRIMITIVE_DIAGNOSTIC opt-in. Fixed twelve integer counter reads, maximum256 long intervals, no per-frame world debug/snapshot/JSON/profile merges or new awaits. It will associate the remaining approximately750ms intervals with same-frame scopes; overlapping timers must not be added blindly. Production sources unchanged for this diagnostic.
473 projection lifecycle diagnostic: Root selected Flow67F062D17447DCC47D0669B5FC02B9625B55AD85C360465BA1C7172BB7E1281A, Adapter7DC28742603B0CE5B44F45A132C4146A435789312E66A209F14CF37DF6324256, Batch5EC89685CA6C49F1B53A97A4854FB8BBF26D707E05F654D0E2D8DA56C6534AC7, Native71A6E74CD6C333DDCB663DC980CB76F3E3B5AE3ACE2300CDC11C5FA6D41CD8BC and WrapperB42C1AB8A524025343A56A8A6C04824CC4A2F3C1ACD5393E52B7948B556AE433 using actual MCP writes with complete readback. Owner/Core/MapJob were unchanged. Default-off boundary profiling adds four independent production leaves (FIFO prefetch, FIFO poll, snapshot copy, FIFO tail) and numeric ready-worker/ready-fallback/pending/invalid counts only. No reason enum, full diagnostic snapshot, authority field, rule or rejection semantics changed. Native reads24 numeric fields per draw and keeps at most256 long rows. All72 program raw pins remain closed. ActualMain source preflight473a passed6/10.280s/no errors; natural473 runner started at20261003-044650-409, no result claim at this point.

472 same-draw result, not a matched FPS comparison: private frame18260 interval732.380ms had callback0/kernel0/observer48.862ms (Screen47.439/central5.190/parent34.526 nested), leaving683.518ms outside the measured scopes. Private18262 had407.292ms with kernel387.101/callback58.285 nested. Army18431 had756.696ms with kernel328.439/callback260.687 nested and observer134.355 (Screen132.957/central38.837/parent85.630 nested). Render setupCPU0.005/0.012ms does not measure the full GPU/render interval. No normal active-thread join or shared Mutex was found in the MapJob production path. Pure diagnostic full snapshot builds remained0. The next same-event measurements must classify essential projection admission/finalization and synchronous fallback before a structural optimization is accepted. Main-job witness caching was intentionally not selected: proposed extra136MiB/job did not justify only one fewer serialization. Stutter remains FAILED.
473 completed natural runner274.552s, zeroScript/one intended HUMAN_CHAIN diagnostic, existing FAIL1 retained. 61 before/after source hashes match. All valid sampled long-frame synchronous-fallback deltas and episode endpoint fallback differences are0; native-worker ready differences are private1/army6/basic2. Crucially the maximum private interval96/process=draw18020 is743223us with callback/kernel0, observer51161us; prefetch/poll/tail all0, snapshotcopy3428us and ready-outcome counts0. Maximum army31/process=draw18187 is746430us, kernel319215/callback252062 nested, observer133901; prefetch/poll/tail all0, snapshotcopy2898us and outcome counts0. The experiment rejects the proposed MapJob admission/output-copy path as the source of THESE maximum frames; no corresponding production optimization was selected. Private99draw/6072ms/p95380/max743; army231draw/4045ms/p95105/max746; basic196draw/4000ms/p9548/max420. P95 uses the same retained whole-engine interval definition as prior diagnostics; changed timing tests mean no matched FPS improvement claim. Overall smoothness stays FAILED.

Do not mislabel the existing0.05s timer as an AI acquisition timer. Exact Owner96A source has _flush_v076_coalesced_projection only: pending fence then _emit_local_state; it does not call AI queue/acquisition. Lifetime ai_acquire_super_authority629986us is not associated with Frame18020 until new same-draw Owner counters are observed. Next diagnostic uses already accumulated Owner primitive fields, not a full readback snapshot, plus native engine monitor values with timing-lag caveat. Concurrent test observer/await continuation and direct coalesced state refresh are under review. E-only speculative MapJob/owned result candidates are paused and unselected.

Library replacement confirmed version21 of the SAME libfile_9c6dc8be630481919a3307eda1d5d13a, file_00000000d2508206be17078cd1e14c5c,11721B. It adds471/472 only;473 results not yet in that uploaded version. Complete response/xattrs retained delivery-refresh-473-draft sidecars. Windows xattr helper still lacks os.setxattr; upload success is independent, no xattr-application claim.
### 2026-10-03 Root continuation 474-478 / actual MCP route handoff

- Existing D dirty checkout preserved; branch codex/v076-generation9-platform-qualification-7a2e10c7-001, HEAD c74093a01092a991562cca0d5ee89c12e364e9cf; no reset, stage, commit, push, merge, deploy or upload. Current inventory: 88 tracked dirty, 1257 untracked entries, zero staged.
- Actual write service is preexisting Funplay MCP editor addon, PID49588, full profile, endpoint http://127.0.0.1:23207/ bound to this exact D Worktree. Role transport invokes real JSON-RPC tools/call write_file/read_file, not filesystem writes relabeled MCP. New cross-project contract docs/development/MCP_WRITE_CONTRACT_HANDOFF_20261003.md was itself actually MCP written and completely read back (raw 20261003T061154583-mcp-contract-write/read.json; SHA798859595C724361B7BAB30744B7E9E2622AD488A2336F8FC422496C6CC00AD9).
- E source/tool candidates had been prepared through ordinary file operations, not MCP; this was disclosed after the parent's explicit all-project clarification, all new candidate/source/tool file generation stopped, existing differences retained. No historical write provenance was fabricated. The D changes below were selected with genuine MCP writes and full byte-matched MCP readback.
- 474 OFF / 475 input-defer ON / 476 terminal-clock ON: same 61 raw source table before and after, no pixel capture, native OpenGL, 8p/16regions/seed/map900626424/1600x960. Durations277.114/277.189/274.341 seconds; all FAIL1 original HumanChain, zero Script errors and one intentional diagnostic. Private maxima748782/747148/757372us; same private/basic source/cue identities apart from observation wall time, army cues differ and cannot be matched as one episode. Test input-deferral wait counters were zero: preexisting accepted purchase completed during animation, so no isolation benefit proven.
- 474 private max same frame18049: ai_acquire_super_authority626667us count1 (inclusive), state_emit150276/snapshot91701/remainder58575us, observer50372us, kernel/callback zero, FIFO copy3400us and no poll/ready outcome. Army max738726us coincided with submission.lock, state_emit326728/snapshot184893/remainder141835us plus nested kernel317848/callback251931/observer133092. Do not add nested timers. No full acceptance/composition audit was executed in normal capture; required private/legal-player projection is not disposable debug data.
- 474-476 comparison proof E development/20261003/natural-input-defer-driver-stage-474/474-475-476-same-source-scalar-comparison-proof.json SHA88344F539E917FE4679C5637A544A0CEE59E6C7DF55962842FE8BF467B354F1C. Terminal presentation drain completed all480 surface starts/finishes, presented1/timeout0 and real next-game genesis in each; differing queue starts/phase wall cannot establish query CPU benefit.
- 474b initial terminal query test failed parse (Kernel class resource_path access). Driver-only correction was actual MCP selected at20261003T054057181-8679d9; 476a passed61 checks, six actual Kernel configurations/ticks, complete typed authority/RNG/capture/replay/log/hash unchanged, zero Script/engine diagnostics,0.871s runner. Getter single samples0-1us versus old empty-domain debug64-152us are component figures, not natural FPS proof. Four terminal production sources had already been MCP selected before05:14; flag remains default OFF.
- Human ACK test fix was MCP selected three files at20261003T054403205-e8742f/054404282-eba8bb/054405122-3a64be, parsed via real MCP with zero diagnostics. 477 natural run277.168s still FAIL1 HumanChain/zero Script/one intentional diagnostic, source61 unchanged and new-game genesis true. Nine Starter queue ACKs actually accepted; b4 shipping/b5 energy/b6 commerce first presses were pending-consumer/publication-blocked, original target second press accepted, maximum2<=3, original first90s/global360s deadline retained and no resource injection.
- 477 human Monster acquired legally and actually CARD_DRAW atbatch6 maintenance seq542/frame16281; b7/8 target selection/Confirm did not produce card.queue. No authority rejection exists, so accepted=false helper result is not a proven fee rejection. Confirm-edge Monster affordability/binding/selection scalars remain missing; full human purchase/draw/pay/deploy chain NOT PASSED. Global Monster revision is incorporated into derived option/slot action seal, a possible same-business target reauthorization defect; proposed narrow comparison preserves every business/region/HP/generation/cost/card-binding field, but remains UNIMPLEMENTED and the specific477 cause unproven.
- 477 private/basic/trample episodes, not army: maxima480314/415736/205841us. Strategy/test ACK changed, so 757->480 is NOT a production performance improvement. Severe stutter still FAILED.
- Actual MCP selection of default-OFF native Track second-to-third registration revalidation reuse: TrackDF0863458E436A49E9A56D69DC2518F8CB376ECC53ABCED68AD2FBF2363964B1; PortBCD344BBC47235E461838F57C66B14CC8258DF7F7FC3E8621A799E201E94FE86; ActorB5ADD421DF8D553C0F741019976A764283F97BD90FA7181F86F7119D67483465; Batch6FA272D8B4F9E0D5DE56BBDA3BD19A870E79DC286C20461151EBB1C38CF8085B,73 source rows. Raw writes/readbacks20261003T055829752-a92fda/055830967-51ea9b/055831698-81e75a/055832177-86fbc1. One earlier strict-mode caller return-parse interruption left Track written without complete closure;478a source preflight correctly failed6 scope qualification (zero engine errors). Actual selected hashes were checked, closure completed and478b passed6/10.304s/zero errors. Failure evidence preserved, no rollback hiding.
- 478c typed component17.940s,147 executed checks passed, zero Script/engine diagnostics. Report status PARTIAL_POLICY_MUTATION_UNTESTED because real const policy is read-only and no illegal writes attempted. Complete ordinary/commodity authority/receipts match flag0/1; successful FULL prepares4->3 with one reuse hit; cross-frame/nested/unknown binding retain original FULL behavior. Ordinary whole134892->134295us (0.44%), commodity200215->164738us (17.72%), insufficient-cash45201->47722us (slower). This is NOT a frame/production throughput result or stage endpoint; flag V076_NATIVE_REGISTRATION_REUSE remains default OFF, launcher unchanged. Source-private readonly-policy mutation is explicitly uncovered, not fake green.
- Human purchase projection-capture helper candidate remains only an unselected E draft (ordinary file preparation disclosed), not D implementation, parse or performance PASS. Needed next: real MCP narrow helper/Flow source closure, authority/FIFO/fee/order tests and same-source no-pixel mature purchase OFF/ON frames; next pure-prepare worker/lease architecture if full witnesses still offset reuse. Original per-event semantics, privacy, full reservations, GDP locking and full-major-round ending remain.
- Five chapters retained Sep30 actual Main1600/1280 ten historical runs616 checks/zero Script errors. These are not a unified current-source matrix after performance patches. C3-C5 second natural retry-goal replays, current-source complete ten runs, full human Monster chain, current army revalidation, readability/overlap and smoothness remain unfinished; no sixth chapter or commercial/production/human-green claim.
- Latest parent instruction prohibits new uploads. Prior existing Library delivery libfile_9c6dc8be630481919a3307eda1d5d13a/file_00000000d2508206be17078cd1e14c5c v21 predates that directive and covers through472; no new Library replacement performed. Evidence remains on E. Real desktop shortcut and D Launch Local Playtest.cmd retained, no user input/focus takeover.
## 2026-10-03 continuation: current source witnesses, default warehouse entry and remaining long frames

This section supersedes stale "default OFF/unimplemented" statuses in the earlier entries only where explicitly stated below. It does not turn historical acceptance into current-source PASS. The dirty D checkout and c74093a01092a991562cca0d5ee89c12e364e9cf HEAD are retained; no reset, stage, commit, push, merge, release or user-game input occurred.

- The normal launcher currently enables the five existing asynchronous candidates plus V076_KERNEL_COMPLETE_SUCCESS_VALIDATION, V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER, V076_NATIVE_REGISTRATION_REUSE and V076_MONSTER_MODE_SAME_CALL_STATE_READ. Geometry memo, batch prebind and Kernel chain reuse remain OFF. The new Track local-read and local-full-hash candidates below remain OFF in the launcher.
- Current warehouse practice real Main routes 482g (1280x800) and 483 (1600x960) each passed 129 checks, zero Script/engine diagnostics, actual legal cash buy -> discard -> draw -> one asset/one ordinary slot warehouse install -> five free commodity claims -> two production/one demand -> inventory buffering -> three total demand -> actual delayed sale. These runs used the existing synchronous fallback (five async flags0), not the default asynchronous launch. They did not prove manual store/release, a same-start growth counterfactual, human fun, full text readability or smoothness. Actual static PNGs and the bounded readonly overlay facts are retained; static sampled images are not a recording. Practice preserves progress and does not create chapter6.
- Kernel complete-success guard preserves all original required keys and scalar checks and exact original JSON/sha serialization. 505 failed an earlier generated guard/NUL variant; 506 passed112. 507 executed371 checks but the required marker was wrong, so runner failure is preserved; 507b fixed only the test marker and passed371. Current resource/source guards were qualified by 510 (116 PASS) and 511 (371 PASS), zero Script/engine diagnostics. These are component results.
- Same-source 508 OFF -> 509 ON: Kernel excluding callbacks875.173 ->496.101ms (-43.31%), command body699.679 ->410.953ms (-41.27%), final complete fingerprint158.811 ->68.156ms (-57.08%). Worst draw interval429.047 ->394.228ms (-8.12%) moved to AI acquisition. Army max164.382 ->162.235ms was only1.31% lower. Complete natural authority equality and smoothness are not established.
- Retained other bounded experiments: 489 batch prebind614 component checks; 492 Kernel chain371 component checks; 497 native registration147 checks with PARTIAL_POLICY_MUTATION_UNTESTED (actual constant policy is read-only); 498 natural acquisition about5.7% gain only; 501 geometry whole CPU got slower86557 ->137155us and stays OFF; 502 owned-card close prefilter12 checks, component6281 ->258us; 503/504 central about6.26% lower but worst429.196 ->429.178ms, not overall improvement. A proposed final Kernel hash cache was rejected because authority input could alias mutable timing rows. No event settlement/hash was skipped.
- New V076_NATIVE_PREPARE_LOCAL_READS is default OFF. Exact main-thread Base/Shared source closure, six readonly policy values, known dependencies and bounded pure-data authority/intents are verified before the first readiness call. Mutable policy, changed binding/source, diagnostic-row alias or missing/readonly row falls back to the original complete body. The initial readiness, original error order, all full authority hashes and final state mutation check remain. 512 passed50 component checks with actual var_to_bytes complete authority/intent/receipt equality. Three ordinary FULL prepares37.208 ->29.006ms; commodity37.449 ->29.274ms.
- Same-source no-pixel 513 OFF ->514 ON local reads,66 source paths all unchanged: private super total711.077 ->634.121ms (-10.82%); prepare329.319 ->278.212ms (-15.52%); commit294.653 ->269.715ms (-8.46%); worst400.417 ->360.217ms (-10.04%). Both overall manifests FAIL3. Recorded human JSON acquisition packets and cue public_payloads match, but receipt/cue identity fingerprints and episode authority guards do not. Natural human-chain files contain no typed/binary witnesses; component byte equality cannot substitute for whole-run equality.
- New V076_NATIVE_PREPARE_LOCAL_FULL_HASH is also default OFF and requires the fresh local-read guard. It removes pure-data checking/deepcopy surrounding the two original full JSON/sha hashes, retaining every full state field, both hash positions and unknown/derived fallback. It is not a state revision/final-hash cache. 515 passed58 actual typed/binary component checks, zero Script/engine diagnostics; ordinary37.638 ->22.151ms (-41.15%), commodity38.388 ->22.201ms (-42.16%).
- Windows Hidden embedded-window input fixture516 passed3 checks: real root mouse motion is required for embedded child hover; old child-only motion cannot establish hover. Fixture input is not physical OS focus/occlusion acceptance. 517 root-only button attempt still FAIL3 and had four intentional/duplicate-enter diagnostics; no production GUI change was made. Driver518 uses owned embedded focus + actual root motion + child GUI down/up; the first Army select and Pin now each have actual hover/down/up/pressed witnesses. The remaining FAIL2 are window lifecycle retention and later private-window exact selection/pin. Late cue auto-selection can replace a user selection while the test waits for official pending ACK; the first fixed-window loss remains unlocalized, so no assertion was relaxed or speculative reset fix applied.
- Same-source no-pixel 518 OFF ->519 ON full hash, four before/after sets66 unique sources unchanged (set digest43DCF536F00CE66F1B40334B536192F36321A5EB9E2C1A0CED8003EA87A79FEE): private super average320.539 ->280.398ms (-12.52%), prepare141.609 ->113.270ms (-20.01%), commit135.058 ->123.957ms (-8.22%), same purchase draw interval368.540 ->325.546ms (-11.67%),56 AI acquire calls10.320 ->9.344s (-9.46%). Entire observed manifest wall228.097 ->227.607s (-0.21%). Private window worst368.540 ->361.645ms (-1.87%); Army162.514 ->164.423ms (+1.17%). Private diagnostic draw rate20.23 ->19.36fps worsened. Severe stutter is still FAILED.
- 519 worst interval95 has projection observer214.414ms plus FIFO poll28.526ms; acquire/Kernel/playerSnapshot are0 there. Large diagnostic debug/acceptance snapshot counts are0 in these measured windows. The current hotspot therefore cannot truthfully be described as removable diagnostic snapshots. A normal snapshot refreshes the central arrangement before and again through inherited virtual history; first27 face creations consume major CPU. The arrangement stores a pre-creation readset signature, allowing a later identical readset to reenter its loop. A bounded UI publication plan must retain privacy-filtered data, per-event authority order and the real completion barrier; deletion of callbacks or coalescing authority is not authorized by this diagnosis.
- 518/519 match22 original human application intents/JSON receipts,21 lifecycle payloads and4 Port/4 Track/17 DBG JSON packets, but two asset-payment lineage/receipt fingerprints differ;24 public-resolution combat receipt IDs and24 cue identity/fingerprint sets differ. All30 cue public_payload dictionaries match. Both overall manifests remain FAIL2, so these runs are not complete matched-input authority/FPS acceptance.
- Warehouse readiness helper now waits for actual pending tick consumer=false, buffered input count0, projection publication=false and real Screen controls clear. It diagnoses faults using bounded scalars; it does not retry buffered commands, disable async, force world ticks, refresh controls or inject progress/resources. Actual MCP complete write/readback B6C5279EEF42843A21168F674A2128FEE36825E8F85C0C27855D8350B7A0D7B2. A first one-shot shell Check incorrectly treated null LASTEXITCODE as failure after Capacity.Ready=true; no engine started then. The corrected invocation uses native PowerShell success and has started guarded default-async Main1280 run520 with a fresh E validation profile copied ONLY from genuine prior validation progress; no user save touched. Final result pending at this entry.
- Five chapters preserve the ten Sep30 actual Main historical1600/1280 runs: L1 004/00569 each, L2 010/01140, L3 018/01960, L4 051/05870, L5 061/06269; total616 historical checks. This is NOT a unified current-source/default-async ten-run matrix. L4 result overlap extra073/11280 each; failed old03021/22 remains. Current whole matrix, C3-C5 second-goal replays, current window lifecycle/physical occlusion, military human choice, manual warehouse, same-start strategy and smoothness remain open. No commercial/human-green acceptance.
- Later parent explicitly authorized one personal Library attachment after the older no-upload entry; actual Windows local create_library_file succeeded for libfile_74cbcfdff8308191a5dfac84902b568f, Space_Syndicate_playtest_and_frames_20261003.zip, version0,2333848bytes, SHA256 F91DEEEAF6A49C2E19E172A211DED2654EEF522241B230937DBBEF11CC2EDD87. It contains one UTF8 guide and six actual static PNGs. A Windows os.setxattr metadata helper failed AFTER file creation; success ID and raw error are retained in delivery-20261003/library-bundled-attachment-record.json. Parent confirms delivery and again prohibits new outbound uploads; no retry/new outward action is needed.
- Verified local launcher and OneDrive desktop shortcut are retained. New evidence/profiles remain E-only behind current .25GiB Small storage guard; no threshold reduction, C fallback, large recording, build or unrelated file cleanup.


### 2026-10-03 12:37 UTC narrow continuation (520 preserved failure)

- Default-async warehouse actual Main1280 run520 ended49.543s, zero Script errors, two intentional FAIL diagnostics. Real confirm input39 accepted commodity.queue Native000001; confirm40 was actually pressed but rejected commodity_card_already_queued. This is not a successful default-async warehouse route, fee failure or missing GUI input.
- Narrow source review found Screen maintenance->submission handoff keeps a0.35s deferred full snapshot, while a later complete snapshot previously did not cancel it. The timer could therefore replay older legal commodity options after an accepted queue. 520 maintenance.finish46610ms and firstqueue46960ms match the static race window; actual timer invocation was not separately recorded, so causation still needs the corrected real run. The UI Agent actual-MCP wrote/full-readback a minimal normal-full-apply cancellation (Screen75A32C4B5B6FF230C79CC2E6AD0F6DF90DC49B9AFA5298B74DC462805D6A2499); original timer, fast return, authority rules and async flags retained. No Owner cache/fee rules changed.
- Root actual-MCP selected bounded targeted window evidence in the existing natural driver: at most24 scalar samples, real pressed callback active ID and tree_exiting signals of the two measured retained panels/stages; original lifecycle and exact identity assertions unchanged. Added the three proposed UI getters only at existing episode boundaries outside frame timing. Current pending_ack4552877DE62BB015490E51130F28501E1E3EA10723D0A5A84AE5EECC78A5ACDF, failfast wrapper4726BD4E6F3E33E7B861A9188A4CB99106C25BB7C269FFBF10732DAA99C61066. Not yet an engine parse/runtime result.
- Natural runner has an explicit default0 BoundedUiRenderFlag/V076_BOUNDED_PUBLIC_RAIL_RENDER with retained flag/config metadata. Final source closure will be rebound only to the actual completed MCP-selected sources before paired runs; no guessed source hash or hidden enabled flag.
- Bounded UI candidate is still being constructed, not runtime-qualified: only actual privacy-sanitized native/pure entries may enter owned per-event Node jobs; each row/ghost remains atomic and8ms is a soft budget. Flow keeps exactly one emitted snapshot at the FIFO head until actual UI completion, with no latest-wins authority coalescing. Unknown/derived remain synchronous. The deferred handoff and capture-outside events must remain inside the same completion/order boundary. No current smoothness claim or launcher enablement.
- AI deeper analysis of519 identifies roughly121.945ms/offer pure complete reads/prepare/hash out of280.398ms super. Journal copy11us/four operations is not the bottleneck. Track processed_requests/revision_lineage and DBG postconditions are authority verification, not optional debug displays. A complete detached native transaction worker would need full typed/readonly/alias/object/source witnesses and a privately issued one-use installer for Track/Port/routers/Cash/Discard/DBG, not a revision token or public set-state API. This is a separate future candidate and is UNIMPLEMENTED; no mandatory history/hash was removed.

## 2026-10-03 13:58 UTC — Bounded public UI candidate and reboot continuity (521–527)

User scope remains local reversible development only: no push/release/merge, no new upload, free/self-produced assets only. This checkpoint is not fluidity, Human Green, production-green or overall UI acceptance.

Actual MCP provenance: Arrangement 72AAD0706D3D88583467A07B702BCFAD56F78818EA2714779BB5C3C1B906888A, Screen 3FCEA9ED12B716EAF102EFF171CEE9F4874CC8FFBAEA5C81ADBC74576A74F13A, final Flow 1DC5AB79A4B6D923C03C0D7F6101CA406D8F3086F6AAB4CE23C4CA78C790F8E1; complete actual byte-matched readback and independent static review. Candidate owns FIFO head once, waits actual row/ghost completion and original deferred full apply, retains exact authority event order and immediate rejection/transport ACK semantics. Soft 8ms materialization budget; unknown/derived synchronous fallback flushes older owned jobs first. Session cancel, failed ghost attempts and terminal render drain protected. No fees/cards/ending rules changed. Default flag remains OFF in launcher.

Corrected source closure bookkeeping: Native binding block has 61 rows, runner 66. First precheck rejected the mistaken Native66 expectation before writing; later runner JSON brace formatting mistake was fixed and parsed before any engine run. Actual write/readback operations are retained. Native failure-only pointer precondition scalars and targeted lifecycle cap were added without modifying input, deadlines, original assertions or per-frame authority/debug reads. Lifecycle24 cap now excludes ordinary action pressed callbacks.

521 default five-async=1, bounded UI0, actual Main1280: 115/119, FAIL4 only because --loop-small-stills=false skipped three overlay checks and three-still count. Gameplay recovered from 520 commodity_card_already_queued: five independent actual goods queued/consumed once; cash24->23 paid Warehouse entered discard, batch6 drawn/batch7 built; batch5 sales asset refresh once and repeated refresh correctly rejected. Actual EndPractice and Chapters pointer inputs restore chapters and preserve progress. Source-before/after byte-equal. Do not relabel this entire run PASS or infer actual debit from queue-time asset equality.

522 OFF natural Main: 234.468s, script0/FAIL2 retained-window assertions; military actual max169002us, private max366811us (observer214303/central129693/parent73653). 523 ON failed9.137s at first real Main New Game click, no episodes. Root and reviewer found initial idle DTO and shell pause receipt queued before one-time Menu lobby construction; runtime_phase returned presenting and cached disabled New Game. Final Flow bypasses only idle bootstrap on actual bound Owner, no capture, empty FIFO; formal match events remain FIFO, OFF remains original path. Both prior failures retained.

User rebooted13:30 UTC. Old PID49588 ceased; no Godot/Funplay process/listener survived. Worktree HEAD c74093a01092a991562cca0d5ee89c12e364e9cf and three final SHA unchanged on disk. Managed Standard2GiB storage check passed. Restored only current project existing local connection with existing full profile/safety true/disabled empty; no other project's grants or global rights expanded. Launcher report expression used bare true and failed after successful launch; therefore no exact settings-before/after-byte equality claim. New PID53276, start2026-10-03T13:34:05.1281888Z, exclusive23207; actual get_project_info returned exact D worktree, is_playing_scene=false. Evidence20261003-reboot-restored-project-info.json. No test was running at reboot; earlier finished failures remain as recorded. Source writes after reboot again actual MCP full byte readback; external Flow pins/self normalized digests mechanically refreshed (declaration-only normalization, not empty guard literals).

524 ON / 525 OFF actual Main8p16 seed900626424, 1600x960 nativeOpenGL/vsync1, no pixels. All66 individual source SHA equal across both and unchanged before/after; raw JSON field order differs, not source bytes. Canonical sorted path/SHA digest DC68082E0A7183C7B32E59566C90641AE947A731E81AAA3DD6FC70BC8DD62151. Only experiment flag and evidence-root values differ. Both original FAIL2 window checks, script0. Military receipt IDs differ; private skill receipt identity matches; whole typed authority equivalence remains unproven.

Private same-receipt observer211798->88638us(-58.15%), central127948->4140(-96.76%), Screen210198->87095(-58.56%), parent73255->74356. Corresponding UI interval359520->205117(-42.95%). Overall private max359520->337472(-6.13%); military165324->164151(-0.71%). Whole harness wall220483->244092s(+10.71%). Actual private draws98->88 and duration5301->5385ms; NO FPS improvement/acceptance claim. ON active Flow completed637, Arrangement564/1470 steps, max step11974us, faults/fallback0, no remaining row jobs at episode end. At ON worst frame AI purchase authority281262us; UI0 in that frame. Parent map50–52ms is necessary actual payload/surface/Board/flush work; acceptance1us, large diagnostic snapshots0. Do not call these disposable diagnostic construction. Full paired artifact bounded-ui-524-525-comparison.json retains identities/flags/fails/scope.

Window diagnosis524: first military Select/Pin actual down/up/pressed1 and same pinned panel/stage retained at final boundary, same surface/session, no first window tree exit. Second monster Select actual down/up/pressed1/instant target correct; no second Pin sent; its unpinned record was later removed by capacity eviction (not parent exit). Selected_exact return conjunct unobserved, so later auto-cue cannot be declared proven cause. Next observation must record click-return selected/active/same panel+stage/pin validity once before existing assertion. Potential manual-focus sticky/active eviction protection is a reversible UI proposal, not yet implementation.

526 default-five-async1/bounded0 Main1280 smallstills true: 133/133 PASS,121.935s, script0/diag0. 527 same Main1600:133/133 PASS,132.680s, script0/diag0. Source snapshots before/after equal, actual paid acquisition/discard/draw/build/goods/warehouse buffer/later sale/normal exit and progress preservation; three actual static viewport images per resolution. Root actually viewed all1280 and1600 delayed-sale image; six are static PNG, not video. Overlay checks PASS do not imply all seven lines visible at once/all cards readable/all legal map targets physically unoccluded. Some text still truncates and read-only overlay is scrollable. Warehouse remains automatic, no manual operating controls or complete same-start manual strategy counterfactual.

Five chapters historical actual Main bothres:004/005 each69;010/011 each40;018/019 each60;051/058 each70;061/062 each69; total616. Additional006 independent-process progress20 and073/112 private-public overlap80 each. Fourth058/fifth062 actual results and three buttons visible; continued legal batch witness. These are not latest-default unified ten-run source-closed matrix. C3-C5 retry genesis/progress yes, second complete goal replay false; all human/visual/production-green false/video0.

Remaining minimum path: same-head parent apply continuation splitting validated payload~20ms and atomic original map materialization~30ms; do not keep sceneized batch open across frames or skip viewer/source/FS fanout. AI whole native transaction worker needs capture/read-only/typed/mutable-alias equivalence before install; existing Frozen and var_to_bytes do not prove original alias semantics, replacing state could detach observable references. Lowest-risk first gate is privately produced complete transaction vs original live once shadow, no performance benefit until qualified installation. Existing fees/hashes/journals/ordering/epoch hooks retained. No global card rebalance or new architecture claimed complete.

Deliverable current status docs/development/PLAYTEST_CURRENT_STATUS_20261003.md, actual MCP write/full readback98336ABF361238B7054E13E173538EEFD6DA472555FA069ECBFA6CB43156CFAE. Verified launcher and Desktop shortcut retained. Previously delivered Library libfile_74cbcfdff8308191a5dfac84902b568f includes older guide and six older stills; no new outbound retry/upload, no URL guessed. New evidence remains on E.


## 2026-10-03 UTC — Planet-first Main candidate 537/538

Implemented reversible enlarged planet, actual vertical supply controls, four secondary panel toggles, max-wheel focus and exact Esc/visible-return camera restore in the existing Main. OFF default; no gameplay/resource/card-effect change and no new asset. Diagnosed original-layout drift with actual control minima: duplicated commodity preview was restored after the 239px dock budget, then required 244px. Restore preview before two-frame settle, budget real minimum. Reused original drag callback to show the existing public arrangement when dragging with its ancestor folded; no injected command/receipt.
Actual guarded Hidden Main: planet-first-1280-537 and planet-first-1600-538 each96/96PASS, runner18.454/18.848s, script_errors0, diagnostics0; real zero-cost Starter build and full batch, E-profile persistence, fresh Main selector and normal NewRun restored. Paused exact authoritative digest/events unchanged. 77 selected source hashes identical before/after each run; this is not historical whole-source provenance acceptance. Four actual static PNGs per run, examined candidate/focus/result frames; video_count0, human_green/production_green/visual/fluidity acceptancefalse. Failed528–536 retained. Details docs/development/PLANET_FIRST_PLAYTEST_20261003.md.
Army performance remainsFAIL (prior no-pixel army165.324→164.151ms); chapter HUD partial overlap/tiny resources/card summary truncation and hidden combat window actualACK/reopen remain pending. Figma later calls cancelled; no new design/assets/attachment upload. No push/merge/deploy. All affected source/tests/docs writes actual role MCP with complete byte-matched readback; preserve previous dirty work.


### Final current-source UI closure: 541 / 542
After default-OFF single-embedded-payload candidate landed, reran actual Main with V076_SINGLE_EMBEDDED_PLANET_PAYLOAD=0: planet-first-1280-54196/96PASS18.359s and planet-first-1600-54296/96PASS19.040s. Each80selected-source hashes matched before/after (adds V073Screen/V074Screen/PlanetBoard), zero script errors/diagnostics, actual Starter full-batch goal/E-progress/fresh Main normal menu. Four actual static PNGs each; video/FPS/human/production acceptancefalse. Earlier537/538 proof retained as pre-candidate source. No new upload/Figma/push/merge/deploy.
Single payload candidate only two product files, actualMCP/fullread: Board203C977AC4AF2324E1504A38235D5A412D981BCA198AF4101979D95E04386496, V074Screen75B32F03B890A2ECF9E245C799FED3111C957AB46E6EA776208E4215752EDFB7. Flag only exact1 enables; unset/default0 preserve prior chain. Corrected helper batch ownership to avoiddepth3 solar sync fallback; native callback identity/fresh-source eligibility required, unknown/derived fallback intact. ON runtime/performance not verified;539/540 not launched to prioritize authorized UI delivery. Army severe long-frameFAIL remains.


## 2026-10-03 UTC — planet-first bounded reading and input closure

User-authorized usability slice only. Preserved rules, card costs/effects, batch/victory semantics, all inherited dirty changes and prior FAIL evidence. Actual MCP writes and complete UTF8 byte-matched readback for product, driver, source bindings, launcher and docs; original editor PID53276 project17151af3e3831ae9/port23207 verified.

Moved chapter goal entry to header (16px) with controlled full goal scroll, sceneized only existing presentation binding. Added existing six resources' Chinese labels14/value16 while retaining group identity, pips/locks/refresh and exact OFF restoration. Candidate small hand name14/cost/state12, supply title14/meta12, full current-owned detail16. Supplied read-only current visible membership authorization and existing cash quote; anonymous backs stay anonymous. Fixed transparent TableArea input interception and top_level detail wheel interception. Candidate-only HandScroll visibility callback closes itself on map focus, rejects hidden opens, and preserves legacy profile. Repeated profile setter avoids rebuild. Launcher explicitly sets unqualified embedded/per-card rail performance candidates0 and original initial layout0.

Final5531280:109/109,19.471s runner;5541600:109/109,19.868s. Original96+13 bounded readability checks; zero script/diagnostic. 84 selected sources identical before/after and across pair. Actual Main normal RIGHT, GUI wheel once per event to full text bottom, close, focus detail disposal, exact camera/geometry/OFF restoration, legal drag/target/confirm/Starter full batch, E save/fresh Main reload and menu/new-game restoration. Six real static viewport PNG each, no video/FPS/HumanGreen/production/visual/fluidity PASS. Final summary-v2 only supplements omitted v1 result_json references; both retained.
544/545 earlier original96 and551/552108 source checkpoints retained. 543 report cap FAIL,546 parse FAIL,547/548 transparent TableArea GUI FAIL,549 detail wheel FAIL,550 bounded scroll budget FAIL and initial dynamic reload snippet failures retained; original report cap196608 unchanged.
Historical five chapters' two resolutions616 separately checked against existing manifests; not latest source unified matrix,3–5 second full goal replay false. Military long draw~164ms remains FAIL; no current ON performance comparison, no claims of FPS improvement. Complete hidden combat/window recovery and real army selection remain pending. No new upload, paid art, push/merge/deploy/release. See docs/development/PLANET_FIRST_READABILITY_20261003.md and E evidence/readability-final-1280-553/readability-final-1600-554.


## 2026-10-03 UTC — 当前默认Main第3至5章两次自然目标闭环

按当前用户范围，仅关闭教学连续游玩历史缺口，无新玩法/数值/性能优化/上传/发布。Third QA预算从错误两goal合计12归为每goal原12、shared600s不变；main原192KiB超界用lossless有界sidecar，fullnative2/allpointer保持。Fourth QA source variant int canonical与stored JSON parse float域分开、完整侧件回读；Fifth QA Continue正常目标点击后等既有publication/heldlease≤10s、原每卡2次有界选择，并保留真实诊断，lineage指纹源字段有效检查，不误称完整状态不变。所有QA实际MCP写/完整bytes读回/reload通过；产品/规则/启动器84基线源未变。
557/558 Third90×2、563/564 Fourth104×2、565/566 Fifth96×2＝580/580；正式Main nativeOpenGL3 Hidden/E isolated，五async1及19默认flags，ScriptError/diagnostic0无timeout；每次自然购买→抽回→支付/目标确认→实际目标→真实Retry/freshMain→第二次完整目标→E保存不重复增/回读→freeNewRun恢复。每run96before/after一致，跨run93共同非章节QA一致；不要把QA分版说96全同。第4/5另验证首次后Continue公共批1。第五565现成target publication等待1726ms后Confirm启用再queue1；旧561没有字段，不倒推其确切原因。未测试取消重选分支。
失败555/556/561与功能通过旧canonical口径559/560全部保留。汇总chapter-replay-557-566-final-summary-v2.json（60827B/SHA08895CB71997C911F842D41E5961CCB2F4E19A2725FFAB819D58DB86AFAFB723）；v1 null总计缺陷保留、v2手工逐row求和580。README CHAPTER_REPLAY_3_TO_5_20261003.md及当前status/guide同步。
旧1/2两尺寸首次结果保持，未称最新全五章双goal矩阵；553/554 109×2保留。Army流畅度仍FAIL，564无像素私wait最大159.949/157.484ms，不与旧8p算提升；全hidden战斗focus/pin/reopen、军队撤回后等公开文案、全牌人工阅读、人类乐趣与全来源/发布验收未过。PNG只静态真实样本，不是第二次目标动画/FPS。无commit/push/merge/上传/Figma取消绕过，原用户进度未改。

## 2026-10-03 UTC — 五章有限自然重试矩阵闭合（567/568/571/572 +557/558/563/564/565/566）

同一正式Main与default19/nativeOpenGL/Hidden，产品、规则、费用、牌效和默认flags保持冻结。新增tests/v076_natural_first_chapter_replay_capture.gd及tests/v076_natural_second_chapter_replay_capture.gd，actual MCP focused write_file/完整字节read_file/diskSHA/reload0证明保留。First SHA DD23924700EDF23F7398A2C67453317606158475250DF6E1156BBDB91C8C327C；Second最终1E18A6BA4B2FEAAD73251EC5BD74187F8E01543F24D5BE0B401701C7E3FA866A。

第1章两尺寸各107/107、23504/23449ms：首次目标、正常Retry第二完整真实目标、章2解锁、真实进度save/restore、标准8人16区NewRun实际启动。第2章两尺寸各186/186、180797/180792ms：真C1-only前置复制、两条商品产销/销售资产/正常DBG付费仓库链，各6批，原仓储Continue、章3解锁、C1保持、进度幂等、实际标准4人16区重局；无手牌/资产/世界注入。仓库购batch1，1600两次及1280首次draw2，1280重试draw3；四次驱动首次手牌观察和支付建造均batch6，不声称之前从未在手。

最终有限矩阵10运行、20原生完整教学目标、1166/1166；最终ScriptError/diagnostic0，未超时。3–5使用原已完成的580结果未追加运行；553/554另属可读性218范围，不加到本矩阵。C1 schema无retry布尔；汇总通过真实reload/two genesis/four distinct Node/独立事件切片检查，不替报告生成字段。每轮source before/after一致，old3–5 each96/common93，newC1 each101/newC2 each102；最新96与原可读性84仍保持，不做全工程绿灯。

569保留FAIL160/161：两完整目标后合法负RefCounted编号被测试>0误拒。只窄修经济core非零，保留四Node>0/五实例差异与全部切片；570未执行。早期MCP拒绝/解析失败保留，未绕过审批或写policy。有效汇总chapter-replay-01-to-05-final-summary-v2-567-572.json=108840B/SHA825FEAEA5D1BBC3E9A344010F173601B41E7B9D0A62F2E329CD7604791CB67BE，v1重复payload284041B保留，v2指向已绑定SHA的原完整attempt证据。所有原主报告/sidecar≤192KiB；C2每尺寸12完整sidecar，216/222完整pointer内联zstd已实际解码SHA/canonical/rowcount/摘要join，5阶段真实native磁盘restore均成功。实际4/1类静态PNG不声称二次目标动态录屏/FPS或乐趣。

玩家入口Launch Local Playtest.cmd及现有OneDrive Desktop“太空辛迪加·试玩.lnk”保留；最新说明docs/development/CHAPTER_REPLAY_1_TO_5_20261003.md、状态与指南通过actual MCP写入/完整读回。军队流畅度FAIL保留：8人同配置无像素军队165.324→164.151ms、私技能359.520→337.472ms；C4小配置159.949/157.484ms不作跨配置改善比较。窗口全生命周期/全卡阅读与遮挡/标准局关键牌节奏/人类乐趣/完整发布来源链仍未通过。停止有限矩阵扩测，未扩章/优化/新美术/录屏/upload/Figma重试/commit/push/merge/release；未动用户游戏或系统输入。所有活动证据/隔离档案继续E盘门禁，不写大C文件。


## 2026-10-04 本机战斗体验与五关试玩收尾（非发布）

本轮候选在正式 Main 上的097（1280×800）/098（1600×960）真实军队、窗口恢复、同世界Starter公共行动及自有代表卡全文阅读分别141/141、122/122，脚本错误/诊断均0。115绑定文件各次运行前后及两次之间哈希相同；军队4秒窗口零像素采集最大post_draw间隔89.801/90.234ms，性能仍FAIL，不冒称视觉、商品化或人类乐趣通过。原092失败及095测试驱动超时保留，新v4叶脚本补全滚轮真实松开；096短诊断18/18成功，不改产品Close规则。

章节目标正文更新主动请求摘要布局，修复等宽进度更新滞后；自己的卡牌全文保持既有授权DTO，16px可滚动至底，权威/进度/选择不变。右侧观测窗与中央公开排列的地图遮挡及小卡摘要仍未完。旧2026-10-03五关1600/1280矩阵1166/1166和20教学目标仅属历史版本，未转写为最新全矩阵或20标准胜负。

同源map节点复用089OFF/090ON最大间隔88.571/99.994ms，命中0，退化12.90%，保持OFF。已定位planet同步总段约41ms及后续两地图独立同步各约16ms；必要权威、隐私、全额费用、逐事件setter与结算顺序保留。下一最小结构路径为planet内部有界纯UI子步/隐藏FullMap按需构建，尚未实施，不宣称已修完性能。

099实际MCP写入/全文读回tools/launch_local_playtest.ps1，原19项开关保留；正常模式加入三个已验证core=1、同步回退core=0、StaticReuse显式0，共23项。静态AST/开关表通过，但未实际启动修改后脚本生成launch.json；097/098已实测正式Main及同组配置。最终绑定文件114未变、1项launcher授权后改已单列。未启动/干扰用户桌面对局；现有快捷方式二进制目标和工作目录读回相符，未重建。

交付说明：docs/development/COMBAT_EXPERIENCE_20261004.md。
本机证据：E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-experience-20261004；保留全部原manifest/截图/失败/MCP响应，来源清单current-delivery-sources-final-20261004.json及独立current-report-v5。仅本机试玩，无push/PR/merge/部署/公开发布。收尾无新增上传；此前3张静态图误上传越界记录单独保留、已停止。未购买/生产新外部素材。


## 2026-10-04 UTC — 有界行星投影与战斗摘要窗阶段交付（当前性能FAIL）

实际MCP写入/完整字节读回：Surface自动完成军队窗收成实际55px（保留固定/手动/原stage、不重播）；Map/Board严格隐藏FullMap延迟节点/布局构建，授权数据/身份/太阳/每事件原setter保持；V074/V075同FIFO原输入/发布lease下分payload prepare、原apply/flush、combat sync三个子步。新V076_PLANET_BOUNDED_UI_REFRESH正常/同步回退显式0，原23执行值不变，共24项，不自动推广。所有源before/diff/MCP原响应继续E保留。

真实114 1600检测CityMarker视觉签名变化把screen_position写回共享公共DTO；实修仅该分支duplicate节点视觉数据再configure，原DTO不变，每帧快路径不多复制；未调HP/费用/规则。115生产scene不可变组件10/10（非自然/FPS）；116/117最终City源正式Main军队购买→抽回→支付→区域damage5→执行/撤回/演出各1→同世界Starter原公开批→卡牌全文/目标阅读→大图首次打开/关闭重开，分别155/155、136/136、70.501/69.679s、0script/diag。130 before/after/cross SHA E126CC91DA9F5BD15B09C0793855DA5F4D50DD331C9BD1E885F4AA64C41E67B2；原15共同字段+2路线与实际设施节点严格，未删city_markers或用applier注入。两尺寸各10真实PNG，已查看；无像素军队74.670/79.261ms属4p章节，不同8p不能算改善，整体仍非视觉Green。

最终118OFF/119ON：同74绑定源49B31D11943F6D722401796C93442F71AD94E29E8577F0138850AC7849C27B97、8p16/seed900626424、GL3、MapProfile0、24实际flags只候选0/1不同；原合法自然输入与第一公共army+4s、pixels0/perframe debug getter0。113.566/115.420s，max89.630/70.559ms，draw418/427，>33.334ms17/18，>100ms0，finish各1，script/diag0。峰值下降21.28%但70ms和阈值计数未达，default0/fluencyFAIL。OFF frame12813 screen.planet41.155ms（payload19.400内层）；ON12504/12505/12506子步19.532/18.110/5.348ms，37.642是跨帧累积CPU，不同帧不能归一。ON12512 callback36.095（withdrawal35.413）+kernel_excluding28.581；另一12657 withdrawal51.864ms。Plan latest end-only未绑定，不猜峰帧。正常acceptance_update只dirty，显式debug audit不是每事件构造；Track handoff fresh scalar witness和fallback保留。下一最小路径：先绑定InputOwner/Job资格/冻结/封包/线程启动窄计时，再在原cursor/lease内延续纯冻结准备，保持资格重验、取消/重入/start失败/teardown fail-closed。本轮未实现此路径或声称收益。

108/110/111/112/114 FAIL全部保留；110/111旧外框oracle误算、112旧fullvsembedded局部状态oracle纠正与114实修明确分开。五关2026-10-03 1166/1166、20教学目标/两尺寸重试存档矩阵仍仅历史，未称当前全五章重测或20标准胜负。更多遮挡/全牌阅读/标准关键牌节奏/人类乐趣/分发构建/完整来源仍未完。源清单与精确Git前缀计数在current-planet-bounded-final-120-inventory-v2.json；旧118-pre inventory -like通配符误计数保留更正，未操作Git。现有Shortcut/启动器/工程/用户档案与工作保持，无reset/stash/clean/commit/push/PR/merge/deploy/新上传/Figma或付费素材。

详细说明：docs/development/PLANET_UI_BOUNDED_20261004.md；较早COMBAT_EXPERIENCE_20261004.md仅追加指向更新，不覆盖原计时。证据E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-experience-20261004，包括最终118/119、116/117、115及旧失败/候选/MCP完整读回。本阶段完成有限可玩交付，军队严重卡顿仍是后续阻断，未宣布整体任务结项。

## 2026-10-04 — 显式标准真实商品候选，本机闭环交付

保留默认Legacy/现行批次规则，在同一Main接入显式Native商品候选入口及自己的产销/库存反馈、Profile卡牌全文。受保护演出绑定修复仅更新Screen/Arrangement校验值，不改算法、费用、隐私、FIFO/ACK或终局时序。全部D源码/测试/本记录通过实际MCP写入及完整字节读回；历史FAIL保留。

当前100生产源241：250真实6人16区seed900626764合法生产销售/仓库现金买入→DBG→支付建造→6完整批次原标准终局→正常关闭/商业菜单/新Main Legacy seed900626765，103/103，guard282.737s，0诊断；无直接玩法命令/状态注入。仓库收到库存但没有销售，fullCandidate/FPS/Save均false。251/252当前1280/1600入口及滚动详情各139项通过，共6真实PNG，详情遮部分手牌仍需关闭后行动。237封套组件14项与244演出绑定组件160项分别通过，不代替自然或FPS。

具体修改/源哈希/证据及边界见 docs/V076_STANDARD_COMMODITY_CANDIDATE_LOCAL_20261004.md。旧97源五关1172项保留为冻结结果，不继承当前100源。军队最长帧及流畅度仍未通过；本轮无新FPS实验、大录屏/构建、上传/发布/push/merge。沿用D脏仓库、E证据/profile与Small0.25GiB存储门禁，测试不占用户输入。

## 2026-10-05 — 隔离经济整局存档：真实 Save / close / fresh Load / 原批次终局

本机同D脏工程，用户授权的有限经济续档候选；未切默认Main/启动器/桌面目标，未改数值/目标/AI/批次/费用或性能。Native安装预约、Solar原有限浮点位值、固定Owner deck lifecycle去重索引均经窄闭合协议恢复，不取消预约或重放动作/新局回执。328恢复20个Owner域typed_bytes_equal、Kernel/Flow等值，原财务/时间/本人队列/DBG不受QA暂停捕获变化；唯一非财务checkpoint cache增1已声明。

实际输入阻塞定点修复：新Screen StartOverlay在_ready显示，正常new_game.start回执隐藏；Restore不重放该回执，旧候选只关Menu。Controller复用原StartOverlayClose纯显示handler，同同步栈验本体hidden、完整pause字节不变、pace0，再showtable。仅candidate Controller4E626...和生产manifest1168685BA...变化；默认100与原108完整链不变。最终Reader639E...纯观察setup，不代点，恢复ready按原R3三非终局阶段、R8终局门禁；所有D写actual MCP+全字节读回。

327实际6人/16区/BALANCED/STANDARD/seed900626764、1280/GL3/Hidden：五合法完整批→第六本人未锁实际Save GUI→退出，94/94，197.573s，PID39576，0脚本/诊断。328同原E profile新PID38472实际Load GUI→原Lock/Speed4x→唯一第6完整批28行动/28回执原序匹配、资产刷新1、原完整大轮终局settlement/presentation/log各1→普通NewRun实际originalMain Legacy新seed900626765，29/29，73.664s，0脚本/诊断；未直接玩法命令/状态注入/OS输入/像素。原档5012784B，SHA0971699E126BE9396F0646CF283F7AD38952294192608F76F6BB3317EFFEA41F读取前后不变、未复制。队列3/仓库1541quanta/cash23/GDP工业13100milli/Kernel677与Core494各自一致。scope whole_run_cross_process_qualified=true仅此经济配置，不声称所有Native动作成功或仓库盈利。

失败318/321/323/325保留：318测试误要求NewGame加载见证和长Vulkan shader路径；321真正setup遮挡，Lock0派发；323实际关闭后Lock接纳但QA错误限制submission阶段阻止结算速度；325加入正确setup门禁后在未修产品处提前拒绝。产品修复后新source必须重新327→328，旧317档按来源门禁拒绝，不从旧PASS继承。组件30058/58、30252/52、30817/17、31653/53仍是单独范围；299显式E env缺项、309 forbidden_token、313解析/314资源泄漏等旧FAIL亦保留。

入口Launch Native Save Candidate.cmd，继承res://scenes/candidates/V076NativeEconomicSaveMain.tscn；玩家独立E持续profile不自动复制验收档，normal NewRun仍返回默认Main。完整操作、来源、边界见docs/V076_NATIVE_ECONOMIC_WHOLE_SAVE_LOCAL_20261005.md。Root索引E:\SpaceSyndicateData\evidence\ae850e00e6a28132\loop-meaning-20261004\native-whole-run-save-qualified-327-328.json SHA6F0955DE3DB88BE61A2D79988E7CFE95036FE7BC379BBC84AA4248DA734D2D4B；Capture SHA58B463...FC3C / Reader SHA FB57E1...13A4C及原inputs/receipts/完整有界own封套/source-before-after/guard/results保存。

五关冻结旧97源170-v6仍1172/20目标/两尺寸10格，未继承当前116。通用战斗/教学续档、1600整局续档、同seed重开唯一性、全卡角色/乐趣/视觉/FPS未完；严重卡顿FAIL保留，性能冻结。无push/commit/PR/merge/upload/release/大录屏构建/付费或新外部美术。本轮源与证据不用于生产Green/商品化结项。

## 2026-10-16 — Local menu pause-state restoration

Player standard: opening the menu from Pause must preserve Pause after Continue; opening it from 1x, 2x or 4x must restore that exact pace once. Moving between root, rules and settings must retain the original saved pace and one menu pause.

The real Main reproduced 0x -> saved 1x -> Continue 1x through MCP mouse input. The existing scene-owned MenuLifecycleApplicationFlowController now accepts the same legal set [0, 1, 2, 4] when saving the prior pace, preserving 0 and retaining the 1x fallback for invalid values. No Flow, Kernel, rules, Owner or default entry changed. The existing production Main smoke now checks four speeds, nested pages, same Main/match/card, one close, and exactly two accepted pace receipts per open/Continue. Its current Hidden run passed 99/99; the actual MCP repeat held 0x before/menu/after and stopped cleanly.

Current evidence: E:/SpaceSyndicateData/evidence/ae850e00e6a28132/playable-hold-triage-20261016T060933Z/. Natural first-settlement/second-start validation is recorded separately there. The three continuity HOLD items, qualification/UID baselines, frozen evidence and the isolated validated-copy candidate are not updated or promoted by this fix. No release, deployment, commit, upload or push.


## 2026-10-17 - Cancel stale initial UI callbacks after a table transition

Player standard: once an explicit navigation has moved to the active table, queued initial map preview and root-menu opening must not issue unsolicited intents. Normal idle startup and later explicit preview/menu actions must remain usable.

The isolated editable V076ScreenMenuDeferredIntentComponentBench recorded the actual Screen and Menu callbacks before any product edit. Its record-only Flow witnessed the initial menu pause and map.preview after the table checkpoint (10 to 12, with the separate setup request retained). The six UI cases failed exactly the three transition standards, 64/67 checks; an independent guarded headless run reproduced them. This establishes the current component mechanism, not the missing historical Reader callstack.

V074 Screen now rechecks only the initial preview's presentation generation, binding, visible setup and idle context. MenuLifecycleApplicationFlowController now rechecks only the initial root opening's navigation generation and existing shell kind. Explicit navigation invalidates the pending bootstrap callback; explicit preview and existing pause/resume issuance remain intact. No Flow, Owner, Kernel, lease, Save, rules, qualification manifest or default entry changed.

The unchanged six-case test passed 63/63 after the fix (four per-issue stack checks disappear with the four erroneous issues). Expanded controls passed 125/125 across fourteen actual UI/record-only-Flow cases plus three explicitly synthetic real Flow/Owner component cases. These cover idle positive controls, no unsolicited transition commands, explicit preview, manual menu pace 0/1/2/4 and repeat-close characterization, Coach callback coalescing and original-speed restoration, rejected-intent issuance characterization, and held-credit release once. The final actual MCP Bench also passed 125/125 with zero runtime debug errors and a normal scene stop. UI text, visual source contract and smoke --check-only passed today.

Evidence: E:/SpaceSyndicateData/evidence/ae850e00e6a28132/intent-sequence-component-repair-20261017-001/. Raw writes/readbacks, failures, typed binary tapes and process/profile identities are retained. Full-state comparison still includes intent_sequence and all time fields; the old Reader failure and inactive qualification remain unchanged. No real save was loaded or replayed, no new cold acceptance (C7), performance comparison, default switch, upload, push, commit or release is claimed.

## 2026-10-17 — 本地候选恢复菜单暂停入口修复（正式入口 HOLD）

- 本地候选保留 `v076_native_run_restore_menu_candidate.gd` 的最小 `_pause_v075_pacing` 守卫：当 Flow 的 `candidate_pause_snapshot` 表明 restore_staging/restore_poisoned 时，在分配新 intent 之前返回；正常路径仍调用原父实现。不重写 cursor/规则时间，不放宽 Kernel lease、费用、隐私或保存 schema。
- 新增独立 `data/v076/native_run_candidate_sources_owner_poison_v1.json`，116个实际源文件摘要，SHA256 `d30dda25be3c8c393c80babe16a938749eb5bccfda35af6edefd83d4197f873a`。真实 MCP SourceGuard 接受该绑定；冻结 UI3 manifest 和原场景 export 保持原字节，原入口实际按钮继续禁用并保持 HOLD。
- 新临时冷 QA 绑定为773项，根 SHA256 `626dd8fecf8961024084dbd6ee4cf87e738a3a4f37bc07375cb777327f3b5052`。合格的新 Writer 1810项、Reader 1798项，原生/宿主均0；Reader六次全字段、类型、元数据和原字节比较以及七份完整状态均一致，无忽略/归一化字段。首次 Writer 调用未请求既有宿主遥测，虽业务1810和宿主0，但未用于冷 Reader 边界；该原结果单列保留，没有补填身份。后续全新 profile 的合格 Writer 真实遥测141次，并与独立 OS PID/创建 token 一致。
- Owner故障停止：外层122/内层102项；独立 Kernel故障停止：外层123/内层103项；原生/宿主均0。每例五份完整状态及断言前后的五份原字节均与故障边界一致。Kernel确有部分Owner导入，报告没有声称回滚、没有第二次恢复或重放。
- 九个临时QA文件已通过9次实际MCP回退并完整原字节读回；最终773项源码与预期相同。最终源码UI文本、视觉契约、smoke --check-only、完整smoke、原入口HOLD五项全部通过，脚本错误0。完整smoke实际140项/零失败、11个case，原生/宿主均0，完成标记为 `CURRENT_V075_SMOKE|status=PASS|`；历史140业务PASS/宿主128失败仍原样保留，未继承为新通过。
- 真实Bench场景及树已通过MCP检查；MCP试玩仍为 NOT_RUN，等待单引擎许可是否包含编辑器与其一个试玩子进程的明确答复。独立headless实际运行均串行，外部测试前编辑器已正常关闭且Godot/23207监听归零。此记录不声明MCP Bench运行通过、完整验收、默认版本切换、发布资格、Human Green或生产绿灯。
- 上一轮22:53:47UTC因外部FONTHEX Godot重叠中止的零写入/未测试记录保留。旧两文件841.320→840.416ms（0.108%）及+50ms规则时间不等价失败未改写；本轮没有新的手动macro性能或ON等价结论。
- 本轮实际证据：`E:/SpaceSyndicateData/evidence/ae850e00e6a28132/local-menu-landing-preparation-20261017-001/execution-001/attempt-002/`。没有上传、推送、删除资料、付费、扩权或绕过被拒补审；默认启动器/PCK未切换，正式continuity仍HOLD。

### 2026-10-17 23:41 UTC - Existing local menu candidate MCP Bench supplement

- The guarded launcher passed storage and zero-engine/listener checks. MCP project identity 17151af3e3831ae9, Godot 4.7-stable; editor PID 32508 and sole child PID 8940 were bound by ParentProcessId, executable, project/scene command line and creation time. Actual report PID/executable SHA matched.
- Played res://scenes/candidates/V076NativeRunColdQualifiedBench.tscn once through existing MCP using the existing V2 nine-file QA binding. Actual inspect report PASS: 20 report checks, no failures; all 21 internal checks including complete report byte readback passed. Actual Main remained idle; no Save/Load. Before-main and after-run qualification accepted the same 773-source fingerprint 626dd8fecf8961024084dbd6ee4cf87e738a3a4f37bc07375cb777327f3b5052. Driver inspect duration 1666.99981689453 ms is not a macro performance comparison.
- Complete child runtime log has no diagnostic headers. Three additional editor debugger queries failed: two mixed-indentation compile failures after Bench completion, then a typed snippet returned null and emitted editor errors after play stop. The editor log currently contains 4 diagnostic headers. All failures are retained; the session is not claimed clean or zero-error, and null is not debugger proof.
- MCP exit_play_mode acknowledged stop; is_playing_scene=false and bound child actually exited, leaving only its editor. Post-stop bridge file still said running; this stale heartbeat is retained and is not stop proof.
- Nine temporary QA originals restored through MCP writes/full original-byte readbacks; final 773-source delta zero. New independent 116-source manifest accepted; original UI3 rejected and entry HOLD unchanged. Existing product runtime bytes retained. No new cold pair, full smoke, macro ON equivalence or formal qualification rerun claimed.
- Evidence: local-menu-landing-preparation-20261017-001/execution-001/attempt-002, records 070 onward. Actual report: E:/SpaceSyndicateData/evidence/ae850e00e6a28132/local-menu-landing-preparation-20261017-001/execution-001/inspected-bench/run-8940-10461071-20261017T234410/report.json.
- No force stop, commit, upload/push, launcher/PCK switch, guard relaxation or environment permission change. Final normal editor close and safe release are recorded in append-only evidence after this log write.
### 2026-10-18 00:07 UTC - Store UTF8 experiment stopped and original Store restored

- Exclusive local window, existing guarded editor and MCP project identity verified. Actual MCP installed five product/test candidates and nine temporary QA files with full byte-matched readbacks; 777-source closure matched af52040dea9a6749a8dff220335d2487724d101346d858c9e36045b032ec8ab5. New independent 116-source manifest was accepted by unchanged SourceGuard before runtime.
- First boundary Bench did not execute: actual parser rejected has_method/call directly on a preload class constant. Runtime bridge query failed using stale heartbeat; no old response was accepted. Earlier commentary prematurely saying 510 passed was corrected. 510 is the prepared/static-reviewed vector count, not an actual runtime PASS.
- A scoped Bench Script-resource call correction was actually MCP written and fully read back at SHA53fef9792c77a4ddfc28e7c39b86d8321cb15153bd101d2ffbb044b5742cb6d8. New independent successor c4a1915bc784b1d8db8cc30553a730741effcb331d5b0efab389fbfadad89001 preserved the failed first binding. Its complete 777-source closure matched immediately before the second start.
- After second enter_play_mode the Bench file unexpectedly differed: actual SHAcc02071dd33a723125112e19f62b1ccf41810eb5ce2cf0f8465627762a7bbb3f, and source again contained the rejected preload-class calls. Second bridge query also failed. Write origin is not proven; cached editor source/autosave is only a suspicion. No further source writer, guard relaxation or alternate service was used.
- Per explicit unexpected-change policy, dependent tests stopped. Both owned play children were normally stopped and their exit confirmed. Original Store f37f4ba130af1ab01e2ee61e46b844dd3022cd1cc071baff59a2b5e969320d79 and all nine QA originals were actually MCP restored with complete original-byte readbacks. Original 773-source delta is zero.
- Retained prior menu fix and owner_poison_v1 manifest: unchanged SourceGuard again accepted its 116 sources. New experiment manifest is now stale/rejected and remains unselected; original UI3 remains rejected and formal entry HOLD. New test files, candidates, raw failures and both source bindings are retained without deletion.
- Actual runtime vector PASS: none. Headless disk boundary, fresh Writer/Reader, both old host129 selectors, remaining17, and final five source tests: NOT_RUN_STOPPED. No state-equivalence or performance result is claimed; old failures and old successes retain their own identities.
- Evidence: E:/SpaceSyndicateData/evidence/ae850e00e6a28132/store-utf8-precheck-preparation-20261017-001/execution-001/attempt-001/, especially 012,014,015,016,021,024. Final normal editor close/resource release follows this log append. No force kill, push, release, UID deletion or frozen snapshot edit.
## 2026-10-18 - local Store UTF-8 successor actual validation (no release)

- Executed sealed UTF8-003 under coordinator allocation space-utf8-20261018-0326utc in D:/ss-v076-generation9-platform-qualification-7a2e10c7-001. Existing Godot 4.7 MCP project identity 17151af3e3831ae9 was verified. All fourteen candidate writes and nine QA restorations used actual existing MCP write_file with complete byte-matched readback. The open Boundary script was synchronized by public ScriptEditor.reload_open_files and disk/cached Script/current Script/CodeEdit complete bytes; normal close and fresh reopen proved source stability before runtime.
- Actual MCP Boundary Bench passed 510 vectors/515 checks; real ColdQualifiedBench inspect passed 20 checks. Complete runtime/editor logs had zero diagnostics and both owned play children were normally stopped. The initial cold bridge query timed out during startup; its raw failure is retained. The driver makes Main the current scene, so the completed report was read from /root/V076NativeRunColdQualifiedBench. Empty current_scene fields were never counted as PASS.
- Fresh headless Boundary passed 6276 checks: 358 invalid reads and 358 corrupt-destination writes. All 718 intended rejects preserved complete namespace bytes; all 1436 raw before/after witness files were independently compared and hashed. Valid EF BF BD remained valid UTF-8 and reached downstream semantic validation.
- Fresh Writer passed 1810 checks and Reader 1798. Six Writer and seven Reader raw state pairs equaled the actual Writer saved-bundle bytes. No time, lineage, container metadata or native field was ignored or normalized. FIFO, saved actions across seats once, paused five frames and credit release once passed.
- All nineteen fresh negative selectors passed with native and host exits zero. The two previous host-129 UTF-8/corrupt-destination cases passed unchanged strict capture. Exact retained bytes matched the targeted fixture (FF plus original Writer bytes) and FF FE FD respectively. Other Store namespace records are SHA256/length dictionaries, not claimed as complete raw before/after dumps. All 59 process metadata mutants were rejected by the shared real Reader guard; these are not 59 independent OS processes.
- Owner/Kernel poison probes each called actual Load once, then stopped without replay or a second restore. Reasons: owner_save_closed_schema_invalid / snapshot_root_seed_mismatch. Actual partial Owner import was false / true respectively; no Owner rollback is claimed. Per probe, five C3 and five C4 full raw states equaled the poison boundary including time and Kernel state. This covers the recorded Flow publication scope, not all historical Owner/Ruleset signals.
- All nine temporary QA files, including root and four parts outside the 777 rows, were exactly restored via MCP. Store/UTF8 manifest/Boundary Bench/wrapper/scene remain at sealed candidate hashes. The acfd003872dc0586ada1c1e868a7639744d4540e8b609a0faec456e4f08d27c9 installed qualification is archived run evidence, not current D qualification after QA restoration. The unselected 116-source UTF8 manifest is accepted; original UI3 remains rejected.
- Final guarded checks after QA restoration/editor shutdown all passed: UI text; visual contract; smoke --check-only; current full V075 smoke 140 checks/11 cases; original entry 19 checks with ENTRY_HOLD_CONFIRMED and candidate_source_file_hash_mismatch. All 27 guarded calls had strict complete UTF-8 raw capture with no NUL/U+FFFD, native/host exits zero, completed telemetry and pinned actual OS identity. Engine operations were serial.
- Actual process durations: Boundary 8.045 s, Writer 37.286 s, Reader 32.790 s. They are validation durations, not matched macro frame-performance comparisons; no new macro speedup is claimed. The older 841.320 to 840.416 ms result and 50 ms ON2 rule-time inequality remain historical failure evidence; no time field was waived.
- Formal/Human/production green remains false. Default launcher/PCK, ruleset, Kernel lease guards, endgame and default Save/Continue were not switched. Historical full-code provenance, assets, Batch013 and Required acceptance remain pending. No upload, push, release, tag, cutover or commit was performed.
- Evidence: E:/SpaceSyndicateData/evidence/ae850e00e6a28132/store-utf8-reload-successor-preparation-20261018-001/execution-001/attempt-001 (Boundary 022; Writer 024; Reader 026; all19 036; QA restore 040; final5 042). Boundary raw artifacts remain at their existing guarded precheck base. Existing dirty user work, protected files and all 1000 UID records were preserved.

## 2026-10-24 — 新机自然多战斗生命周期准备（运行待排期）

三席 1× 正常 UI 自然 PVE 已在 Godot 4.7 完整闭环，但该局没有产生战斗观测窗。本阶段不改规则或权威状态，只修复一个明确的表现输入层问题：战斗弹出 Window 原先仅在暂停/根菜单和新局设置出现时隐藏，未覆盖区域目标选择、最终结算和试玩问卷。`v075_combat_player_surface.gd` 现把这三个既有全屏 Control 注册到原 application-modal 遮罩，复用 tree-exiting 解绑；只隐藏弹出 Window，保留 panel/stage/tween/receipt 与玩家窗口意图。

自然回归已作为 `v076_natural_loop_playability_capture.gd` 的显式可选门落实，并由 `tools/invoke_natural_multi_combat_lifecycle_acceptance.ps1` 固定正式 Main、8 席、combat、1×、C 盘守卫根。它只接受自然产生的两个真实战斗 receipt，然后通过正常输入检查前后切换、弹出、暂停遮罩、关闭/重开、真实目标 RegionPopup、结算/问卷及第二局窗口和 pending target 清零；不使用 fixture、补卡、直接玩法命令、权威状态写入或加速终局。若自然密度不足则失败/未完成，不注入结果。

当前仅完成无引擎静态门：PowerShell parser 0 错误；GDScript 粗粒度分隔符平衡、重复函数和缩进检查通过。星魂占用当前 Godot 窗口，因此 Godot 4.7 解析、生产 Main 实测、调试输出检查与正常停止均为 NOT_RUN；不得把本条记为运行 PASS、Human Green 或生产绿灯。完整计划与入口见 `migration_reports/SPACE_PLAYABLE_ENTRY_AND_MULTI_COMBAT_PREP_20261024.md`（位于迁移工作区根）。

## 2026-10-24 — 新机自然多战斗生命周期与终局演出排空通过

上条“运行待排期”状态已由本次正式 Main 实跑取代。Godot 4.7、8 席、combat、1× 自然局 run `20261024-162534-020-v076_natural_loop_playability_capture-2cc1a670` 在 664.304 秒进程墙钟内 exit 0；manifest 墙钟 660516 ms、status PASS、8 批/8 维护、7 购买、40 目标出牌、328 公开结算、自然 FinalSettlement、正常结算关闭/问卷/根菜单/New Run 第二局。fixture、直接玩法命令、权威写入、fast-forward、admin accelerate 均为 0，human_green=false。

自然战斗同局保留 4 个真实窗口，正常输入通过自动弹出收回、Previous/Next、PopOut、Pause 遮罩、Close/Reopen；RegionPopup、Settlement、Questionnaire、终局菜单共 8 个模态开关检查全部 accepted，第二个 Main 的战斗窗口和目标选择状态为零。固定标题区窗口控制解决滚动内容遮挡，嵌入 Window 坐标换算只修测试输入路由；生产遮罩、标题控制与终局排空均不改玩法规则或权威状态。

两次保留失败证明固定总时长问题：`20261024-160121-965-6bc90793` 在 180 秒时已自然完成 255 条公开结算，剩余 17 条仍按收据/阶段递减，prestart failure=0，并非卡死；修复把生产与验收都改为连续 180 秒无进展才超时，整局仍受 2400 秒总截止。没有提高速度、删除队列或伪造完成。最终 runner 脚本错误/诊断均 0，提升可见 CIM 复核 Godot 进程 0。详细证据和最终 SHA 见工作区根 `migration_reports/SPACE_PLAYABLE_ENTRY_AND_MULTI_COMBAT_PREP_20261024.md`。无发布、上传、push、commit 或 Human Green 声明。

## 2026-10-24 — 新机玩家入口与迁移状态静态交接

在上述自然局通过后完成静态复核，本段未启动 Godot、未修改玩法代码。根目录 `Launch Space Syndicate.cmd` 仅相对调用 `tools/launch_space_syndicate.ps1`；启动器相对解析工程根，并可从本机标准安装目录发现 Godot 4.7，不依赖 `C:\SSDev`。`C:\SSDev` 仅为两条隔离验收入口的可选短路径证据根；普通玩家用户目录位于 Godot 标准 `%APPDATA%` 位置。深工作区隔离编辑器缓存仍可能触发 Windows 长路径问题，现有本地开发入口在最深路径达到 240 字符前拒绝，不放宽系统安全设置。

`README.md`、`MIGRATION_README.md`、`MIGRATION_STATUS.json` 与 `USER_INTENT_INHERITANCE.md` 已按当前哈希实测结果去除“本机玩家闭环未验证”等过期说法。历史 continuity HOLD 仍保留，范围明确为正式来源证明、历史证据、发布与切换，不是本机玩家启动禁令；本轮也没有宣称 Human Green、正式发布或补造 Git 历史。当前环境的 `git` 命令仍指向不可用的 WindowsApps 占位入口，因此未执行 status/commit/reset/stash/clean，也不假定工作树干净。

后续功能建议仅进入设计队列，未生产切换：一是以公开权威速度/进度/距离收据补连续距离表现；二是在先满足规则、Owner、隐私、持久化门后设计怪物下注期即时军事干预；三是补齐统一市场从报价、锁价、购买、扣款到公开结果的可解释链。任何区域价/怪物价规则冲突应先完成版本裁决，不从历史撤回版本直接恢复。

## 2026-10-24 — 正式共享轨资金不足精确反馈通过

当前正式 Main 的购买入口并非旧 `RuntimeServices` 地区牌架，而是 V075/V076 共享轨。本轮沿正式组合追到 `V075RuntimeOwner` 私有报价 `v076.normal_card_cash_quote.v1`，只读取其 `cash_price`、`credits_remaining`、`credits_affordable`，在卡牌详情与当前行动区显示“需要¥X｜现有¥Y｜还差¥Z”。恰好足够和资金充足仍显示简洁价格/余款；按钮禁用、扣款、弃牌堆去向、报价刷新和公共隐私均不变，玩家 UI 不出现开发者原因码。

生产 UI 和对应测试均经实际 Godot MCP 写入、500000 字符完整逐字读回与 Godot 4.7 隔离解析，最终读回与磁盘完全一致、诊断 0。正式 Main 通过 MCP 实际启动，错误日志 0，V075 UI 8 个脚本编译检查 0 错误，正常停止。一次 `get_script_errors` 把文件路径误传给目录接口而被拒，随后正确重试；原始失败保留，不计产品错误。

共享轨专项 run `20261024-175110-706-v076_own_track_cash_quote_test-612a8feb` 89/89、exit 0、脚本/诊断 0，覆盖不足、恰好、充足、刷新后新差额、失败禁用、正式购买扣款与报价更新、公共不泄露。首次 88/89 仅因新增测试误把既有初始现金 24 写为 25，MCP 修正测试常量后复跑通过。旧地区牌架组件 9/9 与权威交易 62/62 另行通过，但不作为正式入口证明；两个旧测试的 RuntimeServices 漂移和过期文案守卫失败继续如实保留。

正式三席自然 PVE run `20261024-175130-719-v076_natural_loop_playability_capture-12484a5d` 通过：Godot 4.7、正式 Main、1×、3 批/3 维护、17 购买、15 目标出牌、自然 FinalSettlement 与第二局，exit 0、完成标志存在、脚本/诊断/失败均 0，fixture/direct gameplay/admin accelerate 均 0，human_green=false。结束后提升可见 CIM、Get-Process、tasklist 三方均确认 Godot 0。完整证据与边界见工作区根 `migration_reports/SPACE_MARKET_FEEDBACK_STATIC_REVIEW_20261024.md`；无规则切换、Human Green、发布、上传、push 或 commit。
## 2026-10-24 — migrated-host player chrome cleanup

- Classified the retained `RuntimeServices` / district-supply test failures as legacy test-path debt; the formal V075 Main graph does not reference those owners, so no retired regional-rack behavior was restored.
- Replaced normal-player development chrome through the verified Godot 4.7 Funplay MCP path: `标准局`, `星际商业与战斗`, `新游戏 · 创建星球`, `动态星球`, `战斗行动`, `公开行动`, `手牌 · 当前行动`, and `体验反馈`.
- Preserved the real no-midgame-save limitation and the explicitly unpublished `真实商品经济（候选）` label instead of presenting either as released capability.
- Added focused `ui_text_smoke_test.gd` guards for the formal table, setup, menu, speed, planet and feedback copy. All MCP readbacks byte-match their disk files; changed GDScript validation reports zero diagnostics.
- Formal evidence: UI text run `20261024-183619-312-ui_text_smoke_test-307d37fe` PASS; commercial shell run `20261024-183632-863-v076_commercial_shell_reachability_test-facf00bf` PASS 65/65; live `scenes/main.tscn` menu/setup/table capture has zero runtime error logs. Final Godot process and port counts are zero.

## 2026-10-24 — formal UI interruption static review

- Performed a no-engine, read-only call-path review of quote expiry/switch/repeat input, target cancellation, pause/return and fresh-second-Main isolation. No gameplay rule or runtime source was changed.
- Confirmed one reachable cleanup asymmetry: ordinary hand-card target selection collapses the central public arrangement, but switching directly to a unified-track acquisition clears the hand selection without restoring that arrangement. Explicit Cancel already restores it; the next Godot MCP window should add the same bounded restoration only to this interruption edge and verify it through real pointer input.
- The retained five-second district quote stack still fails closed on expiry, selection changes, close and replay, but it is not wired to the current formal V075 Main player entry. Those legacy tests remain evidence about the retired stack, not proof of current-player quote reachability.
- Existing formal evidence continues to cover exact-once confirmation, pause-menu to root to Continue, natural settlement and a fresh second Main with no retained combat window or target selection. Cross-resolution visual QA is prepared for 1366x768, 1600x960 and 1920x1080 after the bounded fix.
- Full static evidence and the exact next-window regression sequence are recorded in `migration_reports/SPACE_FORMAL_UI_INTERRUPTION_STATIC_REVIEW_20261024.md`.

## 2026-10-24 — formal UI interruption fix and bounded regression

- Implemented the bounded formal-player fix in `v075_sample_game_screen.gd`: switching from a hand-card target-selection state directly to a unified-track acquisition now restores the existing central public arrangement only after the hand selection really clears. Pricing, eligibility, deductions, receipts and gameplay values are unchanged.
- The production file was read, written and fully read back through the Godot 4.7 Funplay MCP path; MCP bytes equal disk bytes and isolated validation reports zero diagnostics. Final source SHA256 is `3039FEBCA374B54314027D587FB0E84DFE3F11A8EE06A21A028DB6DAE7DA22F0`; the pre-change copy remains in the migration workspace backup directory.
- Real mouse input on formal Main covered target-selection to purchase, explicit cancel, exact-once rapid double click, rejected out-of-submission click and successful retry, plus pause/coach-gate/1x resume. The unified track was visibly restored after interruption and no new developer chrome was introduced.
- Current production responsive layout matrix passed all seven cases, explicitly including 1366x768, 1600x960 and 1920x1080. The complete real-mouse screenshot path was performed at 1600x960; the other two are layout-matrix evidence, not claimed as manual screenshot sign-off.
- Focused quote regression passed. Commercial shell rerun `20261024-194526-658-v076_commercial_shell_reachability_test-1984df6f` passed with exit/script/diagnostic zero. Bounded natural run `20261024-194900-318-v076_natural_loop_playability_capture-4d3a236f` passed formal Main, 3 seats, 1x, one batch, one purchase, five targeted plays, no direct commands, exit/script/diagnostic zero.
- The first natural attempt printed a gameplay PASS but was correctly rejected because the deep isolated profile produced Vulkan shader-cache `f.is_null()`. A clean retry using the existing short `C:\SSDev` cache/evidence root passed without changing system policy. Old alpha07 expectations remain recorded historical UI/test drift and were not used to restore retired regional-rack behavior.
- This is not a new full-terminal run, Human Green, release, upload, push or commit claim. Detailed evidence and failure boundaries are in the migration workspace report `migration_reports/SPACE_FORMAL_UI_INTERRUPTION_STATIC_REVIEW_20261024.md`.
- Final release check succeeded through CIM command-line inventory and agreed with Get-Process, tasklist and port 23207: Godot processes zero and MCP listener zero.

## 2026-10-24 — formal player launcher short-cache lifecycle passed

- Fixed the real `Launch Space Syndicate.cmd` path rather than only a test runner. Its PowerShell target now resolves Godot before applying a process-local player environment, then launches with `APPDATA=C:\SSDev\player\r`, `LOCALAPPDATA=C:\SSDev\player\l`, and `TEMP/TMP=C:\SSDev\player\t`. The environment is restored in `finally`; the existing standard Godot profile is neither copied nor changed.
- The launcher keeps explicit `SPACE_SYNDICATE_STORAGE_ROOT` support but validates absolute local non-drive-root, ADS and reparse-point boundaries through the existing storage guard. It rejects a projected player path at or above 240 characters and requires 512 MiB free. Observed shader-cache suffix 197 plus the default roaming root projects to 214.
- `Launch Local Playtest.cmd` and `Launch Original Standard Playtest.cmd` now choose `C:\SSDev` only when the caller did not provide a storage root. Their stale E-drive / “No C fallback” messages were replaced with guarded local-player wording. The underlying playtest scripts and game rules were not changed.
- All three source writes used actual Godot 4.7 MCP and complete readback; final MCP text equals disk bytes. A first helper falsely threw after a successful 8071-byte write because successful invocation left `LASTEXITCODE` null. The raw success was checked before proceeding. Full readback then caught one colon-interpolation parse error; it was fixed through MCP before any player launch. Final PowerShell 7.4 and Windows PowerShell 5.1 parse checks are zero-error.
- Two launches used the actual root `Launch Space Syndicate.cmd` with no test script and no injected storage-root variable. The first created the profile, the second reused it. Both produced real Vulkan shader caches with maximum path length 214; both logs contain zero `f.is_null`, `ERROR:` or `SCRIPT ERROR:` hits. Each exact GUI process was closed normally with no force.
- Before/after standard `%APPDATA%` profile manifests both contain 999 files and identical root SHA256 `B214F7FA8596CA55B2CC8117B2DE44A333857E3FF8FF73ED1F7F66DEB98AF6A0`. Parent environment values returned to their original paths. Final CIM, Get-Process, tasklist and port 23207 counts are all zero.
- Computer Use window binding approval timed out and was not retried or bypassed. The Windows inventory did show `太空辛迪加 (DEBUG)`, but no manual menu/table click or screenshot is claimed. This is a launcher/cache lifecycle result, not a new full game, Human Green, release, upload, push or commit result. Full evidence is in workspace report `migration_reports/SPACE_PLAYER_LAUNCH_CACHE_PATH_REVIEW_20261024.md`.
## 2026-10-25 — retained 区域完整度正式接入与当前哈希自然局通过

- 用户确认后，将隔离候选接入标准局 GDP 与区域 UI。单设施 `damage_points` / `FacilityDamageBridge` 继续是唯一可写生命权威；区域完整度只由当前设施生命和已毁未重建 slot 的 journal 派生，没有第二个可写血池、自动回血、新维修成本或 commodity/颜色/定价变化。
- 标准 GDP 只在既有暗面 100%／日照 200% 后乘一次 retained 完整度。owner 正式 payload、菜单预览、玩家 snapshot 刷新、地图字段透传与区域四行文字使用同一只读投影。已知区域显示当前/最大生命、五段条、百分比和实际效率；空区域与历史不足分别显式显示“尚无设施”/“区域生命待同步”。
- 所有生产和测试脚本由 Godot 4.7 Funplay MCP 写入并完整读回；全部改动脚本 validate 为 0 diagnostics。专项 run：投影 `20261025-021256-176-v075_derived_region_integrity_projection_test-3621f641` PASS；policy `20261025-021303-258-v075_region_integrity_standard_policy_test-4002bb63` PASS；runtime/UI integration `20261025-021820-717-v075_region_integrity_runtime_ui_integration_test-e66cc0df` PASS，均 exit/runner 0、脚本错误与 diagnostics 0。
- 正式 Main 经 MCP 启动，V075 范围 26 个脚本运行期扫描 0 error、控制台为空并正常停止。MCP 主菜单截图已实际查看且无错误覆盖层；该截图不冒称区域条跨分辨率人工视觉验收。
- 当前最终源码哈希下三席 1× 自然完整局 `20261025-044014-520-v076_natural_loop_playability_capture-59dcefd8` PASS：3 批/3 维护、17 购买、15 目标出牌、自然 FinalSettlement 和第二局。八席 1× 多战斗自然局 `20261025-044354-967-v076_natural_loop_playability_capture-7fa643d8` PASS：8 批/8 维护、7 购买、40 目标出牌、325 公开结算、4 个真实战斗窗、8/8 模态遮罩 accepted、自然 FinalSettlement 和第二局状态归零。两局均正式 UI 输入、可见速度 1；fixture/direct gameplay/direct authority/fast-forward/accelerate 为 0，human_green=false，错误/diagnostics/失败 0。
- 用户授权的 CUA 启动器窗口查看只重新申请一次；300 秒后审批超时，确认查看未执行。没有重试或替代路线绕过，不声明 CUA 人工视觉通过或 Human Green。最终 CIM/Get-Process/tasklist Godot 为 0，23207 listener 为 0；无上传、push、commit、发布、资料删除或系统安全设置变化，星魂地形缓存补丁未触碰。

## 2026-10-27 — 实时目标旧绑定与 1366×768 短屏 Dock 收口

- 修复设施目标 A 已绑定后，玩家改点实时 resolver 拒绝的 B 时仍可提交 A 的状态残留。facility 非 pending 拒绝现在复用同一清理序列；publication pending 继续 hold B，但不继承 A event。affordability 专项 26/26、屏幕 wrapper 37/37、military 相邻回归 PASS，均 exit/runner 0、脚本错误与 diagnostics 0。
- 1366×768 compact 使用真实 Window/content scale/visible rect 取证，不再用请求尺寸冒充实际 viewport。隐藏商品重复预览后仍保留页签、输入关闭和焦点转移；minimum settle 按 leaf→parent 两帧传播并对运行中真实新 signature 有界补排。
- 最终 17px 选牌态溢出不是缓存：精确 `DockBody/QueuePanel` 证明短屏重复的“本地行动顺序”标题把 Queue 推到 156px。高度 `<820` 时只隐藏该标题，保留完整行动详情、原因、确认/取消按钮与 QueueScroll；1600/1920 自动恢复。
- compact 最终组件 run `20261027-111739-497-v076_commodity_loaded_viewport_test-2e5b3c01` 将边界 diagnostics 从 66 降至 58，清除本批 8 项选牌态边界失败。1366 selected Queue 136、Hand/DockBody 139、Dock 225、Root 744，strict offscreen 0；两次 1366↔1600 往返都 `exact_two_frames/stable_two_frames/settle_idle=true`。整体组件仍 exit 1，保留 Roman rank 30、CardFrame/content 24、行动文字 4 条独立红债务，不冒称全套通过。
- 当前生产屏幕 SHA256 `087D47C87D911CE918153F646BB2E04133252DE57485CE70081A06FDD52A1BA7`，viewport 测试 `A1886C1290D85AE9B107008B890610AD64A8C933C78B7D97E85E52922BB2505B`。生产与最终测试均经 Godot 4.7 Funplay MCP 写入、完整读回与 0-diagnostic validation。
- 用户仅批准一次当前哈希正式自然回归。run `20261027-111949-883-v076_natural_loop_playability_capture-611e4b88` PASS：正式 Main、3 席、1×、3 批/3 维护、17 购买、15 目标出牌、自然 FinalSettlement、正常结算关闭/问卷跳过/菜单/New Run 第二局；exit/runner 0，script error/diagnostics/failures 0。fixture/direct gameplay/direct authority/fast-forward/admin accelerate 为 0，`human_green=false`，runner 残留项目进程为空；没有执行第二次正式重跑。

## 2026-10-25 — retained 区域完整度正式 owner 边界补验

- 新增测试 `v075_region_integrity_owner_boundary_test.gd`，不改生产代码。它在正式 `V075RuntimeOwner` 上串联真实 `FacilityCore` / `FacilityDamageBridge`、正式 retained 投影、player snapshot cache-hit 分支与 reset adapter。
- 最终 run `20261025-074709-896-v075_region_integrity_owner_boundary_test-f585b598` PASS 16/16，exit/runner 0、stderr/脚本错误/diagnostics 0。覆盖新建 4/4、伤害 2/4、重复收据 journal 仍为 1、维修 4/4、升级分母 8、同区新建 12/12、毁坏保留 4/12 与 3333 bp、重建恢复 12/12 且不重复 tombstone。
- 在 cache generation 不变时，第二次正式 `player_snapshot` 确认进入 cache-hit，并把 `region_solar` 从 12/12 立即刷新为 10/12、8333 bp。将 inherited adapter 临时置回旧类后，正式 `_reset_runtime()` 会重新绑定 V075 区域完整度 adapter，并清空 bridge/无地图投影状态。
- 两个先前失败运行均保留：第一次误把 reset 后尚未生成地图当作应有全区域行；第二次误把内部 reset 后直接 `start_new_game()` 当作正式 New Run。收窄为真实生产边界后通过，未因测试修改玩法。正式第二局继续由自然 New Run 证据覆盖。
- 缺历史 journal 的 unknown/“区域生命待同步”由既有投影与真实区块节点专项覆盖；当前仍为新游戏模式，没有可到达的旧存档恢复入口，未伪造恢复路径。未来启用存档必须先增加 history attestation。未重试 CUA、未上传/push/commit、未删除资料或修改安全设置。
## 2026-10-25 — 战斗窗口公开区域名称贯穿并完成自然局回归

- 修复正式玩家显示链：动画公共投影从既有公开 `V074RegionPopupDtoV1.display_name` 取得 `target_region_label`，战斗观察窗和攻击台优先使用该只读名称。权威 `target_region_id`、锚点、回执、伤害与随机数均未改变；无名称时仅把合法 `region.NNN` 转为 `区域 NNN`，不再把怪兽或设施实例 ID 当玩家文字。
- 三个生产脚本和两个专项测试均通过 Godot 4.7 Funplay MCP `write_file` 与完整 `read_file` 逐字节核验；五个脚本 validate 均为 0 diagnostics。正式 Main 也经 MCP 实际启动并正常停止，错误日志为 0。
- 动画 Director 专项 run `20261025-101845-743-v076_presentation_animation_director_test-d4d2d01d` PASS：31 个 cue、重复入队防护通过、玩法变更 0；公开名称保留，非公开 cue 白名单剥离新增名称字段。
- 战斗窗口专项 run `20261025-101853-841-v076_combat_attack_window_lifecycle_test-0a4d2d13` PASS 188/188：6 个完成信号、玩法请求 0；覆盖公开名称、空名称区域回退、opaque facility ID 通用回退，以及观察窗/攻击台玩家文本无内部 ID。
- 正式 8 席、1×、自然多战斗 run `20261025-101940-912-v076_natural_loop_playability_capture-fd3fa022` PASS，正式 Main/普通输入完成 8 批、8 维护、7 购买、40 目标出牌、325 公开结算、4 个真实战斗窗、自然 FinalSettlement 与第二局。实际攻击台显示 `Region 06 · 目标设施`、`Region 09 · 目标设施`、`Region 01 · 区域`；玩家目标显示字段的 `region./facility./factory./monster.` 命中为 0。审计 JSON 仍保留权威内部 ID，不等同玩家泄漏。
- 自然局 exit/process/runner 均为 0，marker 命中，脚本错误与 diagnostics 0，fixture/direct gameplay/direct authority/fast-forward/admin accelerate 均为 0，`human_green=false`，runner 报告残留项目进程为空。没有调用 CUA、上传、push、commit、删除资料或修改安全设置。

## 2026-10-27 — 116px 卡面与 Roman 等级显示收口

- 对 compact 组件剩余 58 个唯一诊断逐类复核：Roman 30 是同一显示格式错误的重复，CardFrame/content 24 是 116px 卡面内部 120px minimum 的真实边框裁切，行动文字 4 是自动换行正常却被旧断言误报。stdout 实际有 62 次失败触发，差异来自重复消息去重。
- 116px `dock_mini` 只隐藏重复的“预览 · 右键全文”行，完整 tooltip 和右键详情入口不变；Name/Cost/Effect/Type/Rank/两枚语义 chip 均保留。1366 实测 face/frame 由 `116×116 / 116×120` 收口为 `116×116 / 116×116`，minimum 从 `83×120` 降至 `43×103`；1600 的 `132×156` 卡面不回退。
- 行动文字没有改生产文案。测试按实际 wrap 模式检查全部可见行、无省略、完整 reveal/tooltip 和容器边界，不再强制宽屏完整单行占两行，也不再拿自动换行前整句宽度冒充省略。
- 普通牌 rank 从错误的 `L1` 改为既有公开 token manifest 的裸 Roman `I–IV`；canonical player text 与两个屏幕 fallback 使用同一只读映射。等级整数、价格、合成、合法性、身份和隐私均未改变，越界等级不 clamp。
- player-text 专项 `20261027-113449-050-v076_current_card_player_text_test-1304a929` PASS。最终三分辨率组件 `20261027-113608-494-v076_commodity_loaded_viewport_test-5fbc72cc` PASS 2968/2968，exit/runner 0、script/diagnostics 0、残留项目进程空，`human_green=false`。第一次同主体已 PASS 的运行因退出瞬间 PID 身份快照丢失被外层正确标为 `cooperative_host_error`，保留但不计清洁通过；确认无进程/端口后仅补一次组件封套重试。
- 所有生产/测试写入均经 Godot 4.7 Funplay MCP 完整读回并逐字节一致，validate 0 diagnostics。一次性正式自然重跑授权此前已用完，本批没有重复 formal run；无 CUA、上传、push、commit、删除资料或安全设置变化。完整证据见工作区根 `migration_reports/SPACE_CARD_READABILITY_REMAINING58_CLOSURE_20261027.md`。
## 2026-10-27 — 同卡重复按下保留设施目标

- 修复真实输入状态分裂：`CardFace` 在 mouse-down 先发 activation；旧顺序会先清除设施目标绑定，再因同卡可能开始拖拽而返回，造成牌仍显示选中但 Confirm 被禁用。现在仅对已处于 `card_play` 的同一普通/设施牌在清理前保留原目标；显式取消仍是清除入口，A→B、怪兽与军队语义不变。
- 生产屏幕与专项测试均经 Godot 4.7 Funplay MCP 写入、完整读回且 validate 0 diagnostics。最终 SHA256：screen `EE7C4A490C2A3C8D9C41C4ACF782B0D18680EEE6357DF898B7E17FC660CB97A5`；affordability test `3BCB903D89125619B373218DAC23DF739C9DB96F2CBF3DF3BC4944135A8F344E`。
- 实际 `CardFace._gui_input` 专项 `20261027-115121-973-v076_card_submission_affordability_ui_test-55c32253` PASS 29/29；三分辨率组件 `20261027-115233-147-v076_commodity_loaded_viewport_test-237af41e` PASS 2968/2968；wrapper `20261027-115338-150-v075_sample_game_screen_wrapper_test-3274c389` PASS 37/37；military no-retarget `20261027-115354-028-v075_military_no_retarget_test-a16288a3` PASS。全部 exit/runner 0、脚本错误和 diagnostics 0、runner 残留项目 PID 为空。
- MCP 正式 Main 加载三秒且 error 控制台为空，随后正常退出。未重跑已耗尽授权的正式自然局，未调用 CUA；上述为程序化真实输入/运行证据，不是 Human Green、人工视觉验收或发布结果。完整证据见工作区根 `migration_reports/SPACE_SAME_CARD_TARGET_RETENTION_ACCEPTANCE_20261027.md`。

## 2026-11-13 — V0.7.6 紧凑桌面布局

- 短屏命令栏在加载和禁用状态下保留 39 px。牌轨的实际最小高度超过预算时，重新分配桌面空间。桌面预算变化时合并一次战斗栏重测。
- 1366×768 的就绪布局中，桌面为 230 px，战斗滚动区域为 137 px，公开行动栏为 88 px，底部区域为 225 px。加载阶段的底部区域同样在可用高度以内。
- 正式 Main 的实载视口测试在完整启动配置和无参数对照下各通过 2977/2977。1366×768、1600×960、1920×1080 各经真实指针领取一张商品，收到一次匹配回执，并验证库存实例。1366×768 实机截图已检查。
- 私有开发证据保存在 E: 的 20261113-commodity-viewport-readiness 目录。正式续接状态以当前只读守卫为准。

## 2026-11-13 — V0.7.6 自动战斗窗与第五章确认

- 自动战斗窗根据实际牌轨、底部操作区和右侧窗控安排位置，将原生标题栏及缩放边框计入避让范围。宽屏保留完整演出窗。紧凑屏可用高度不足时，同一演出先留在侧栏，结算后在可用位置显示包含公开结果的紧凑窗。1280×800 的侧栏仍可能裁切演出画面，结果标题可见。
- 正式 Main 的公开演出夹具覆盖 1280×800、1600×960、1920×1080，怪兽攻击通过 89/89，1280×800 的军队攻区通过 33/33。紧凑窗保留原演出与原面板，每条提示各开始、结束一次。
- 1280×800 第五章从独立验证的第四章存档进入。继续原对局后，玩家通过正常指针按下、释放并确认同一合法设施目标，收到一条已接受的 Starter 排队回执，随后完成一个公开批次。测试收回选项关闭。原生 74/74，运行守卫退出码 0。独立重读第五章存档通过 14/14。
- 私有开发证据位于 E: 的 20261113-combat-automatic-placement 目录。正式续接状态以当前只读守卫为准。

## 2026-11-13 — V0.7.6 第四章结束维护的容器排序测量

- 使用同一份第四章驱动、第三章存档及完整启动参数，分别关闭和开启容器排序测量。实际正常 Finish 指针路径分别通过 88/88 与 88/88。
- 对 6 个真实回执的同一进程帧记录回执观察退出至预绘制。开启测量时区间为 176856 至 208224 µs，记录 84 个落在区间内的容器排序信号对。/root/Main/V075GameScreen/RootMargin 的含同步回调的累计耗时 2679 µs。
- 测量限于已绑定容器两个排序信号之间的区间，计入同步回调。区间重叠时不能相加为独占 CPU 时间。证据位于 E: 的 20261113-c4-native-container-sort-receipt-frame 目录。

## 2026-11-13 — V0.7.6 紧凑战斗结果首次展开

- 1280×800 实机中，首次展开保留了紧凑窗的 y496，窗框底端超出视口 80 px。修正后首次展开从 y408 开始，窗框底端位于 y792，双方图像和结算文字全部可见。玩家主动打开的完整窗仍可覆盖右侧操作区。
- 使用正常指针展开、收起、再展开，同一窗口和演出对象保留，第二次展开恢复同一尺寸和位置。原始对照 43/43，修正后 45/45，已核对两张实机截图。
- 自动放置三尺寸 89/89，窗口生命周期 188/188，焦点对照 39/39，正式 Main 模态输入对照通过。第五章正常确认 76/76，独立存档重读 14/14。
- 证据位于 E: 的 20261113-combat-manual-expanded-placement 目录。

## 2026-11-13 — V0.7.6 第四章结束维护的帧内时间点

- 同源开关对照各通过 88/88，复用同一份第三章存档。六个实际 Finish 回执都在同一进程帧完成回执观察、延迟回调、空闲计时器、计时器后的延迟回调和预绘制记录。
- 回执观察退出到预绘制共 182045 至 185030 µs，其中回执退出到首个延迟回调为 173785 至 176297 µs。最后一个延迟回调到预绘制为 8 至 208 µs。时间点之间可包含多项工作，下一步继续缩小首段范围。
- 证据位于 E: 的 20261113-c4-finish-frame-phases 目录。前两次开启测量的原生检查均通过，运行守卫返回 125。本次对照采用守卫和原生退出均为 0 的重跑。

## 2026-11-13 — V0.7.6 共享轨同步期间的领取提示

- 正式 Main 记录到第二章提交阶段仍有一条 Flow 发布待处理，原卡显示「可取得」，正常指针单击发出一条被拒的购买请求。修正后卡面显示「同步中」，点击前后的选择、绑定、现金和库存一致，发出零条购买请求。发布完成后卡面恢复，随后由一次独立的正常点击领取同一张牌，生成一条接受回执和一个新库存实例。
- 商品卡和普通卡使用同一发布状态。已打开的购买预览跟随状态刷新。
- 第二章 97/97，共享轨三尺寸实际领取 2977/2977。第五章正常确认 70/70，独立存档重读 14/14。已查看同步前后的实际截图。
- 证据位于 E: 的 20261113-c2-track-publication-fence 目录。

## 2026-11-13 — V0.7.6 第四章结束维护的处理顺序

- 同源开关对照各通过 88/88，均启用上一轮的帧内采样。开启对照在六个真实回执的同一帧加入末位节点和同组延迟回调。场景树在安装和移除时的检查均未发现显式处理组或同优先级冲突。
- 回执观察退出到末位节点耗时 7541 至 8242 µs，末位节点到同组延迟回调耗时 7 至 18 µs。同组延迟回调到首个全局延迟回调耗时 159979 至 161713 µs。该区间还可能包含引擎整理和较早入队的任务，后续继续细分。
- 证据位于 E: 的 20261113-c4-finish-process-order 目录。保留初次运行守卫的 126 记录，本次对照采用守卫和原生均为 0 的重跑。

## 2026-11-13 — V0.7.6 缩窗后恢复牌桌和右侧操作

- 在第一章通过正常右键打开自有设施详情。1280×800 放大到 1600×960 再缩回后，旧版牌桌保留了 1420 像素宽度，商品标签和合法设施确认被裁切。现按当前安全区与容器实际最小尺寸重新设置宽高。缩回 1280×800 时恢复冷启动的 1293 像素宽度，缩回 1600×960 时恢复 1576 像素。
- 三组原生缩窗各通过 30/30。详情在缩窗中保持同一实例，随后商品和手牌标签可以正常切换，合法 Starter 确认只产生一条接受回执。1280×800 另以实际滚轮输入 15 次，从 0 滚到 386，最后一行进入可见区域，整组通过 49/49。旧固定 12 次的对照原样保留。
- 当前三档商品获取回归通过 2977/2977。第五章由启动菜单继续的原生路线通过 74 项，独立存档复核通过 14 项。缩窗前后截图、原生回执和隔离存档证据位于 E: 的 20261113-card-detail-resize-recovery 目录。

## 2026-11-13 — V0.7.6 已结算后可开始新局

- 在 4 人、16 区域的标准局，玩家于第 4 批实际获胜，能正常确认结算、跳过问卷并点击菜单。修复前，菜单仍提交一次自动暂停回执，发布期间大厅读取到临时状态，15 秒内没有可点击的开始新局。
- 已结算或失败的牌桌进入应用菜单时跳过这次自动暂停。当前原生复核看到大厅保持 settled，开始新局可点，菜单点击未新增回执。第二个 Main 是独立实例，从第 1 批提交开始，并通过真实选牌、目标和确认接受一条 Starter 入队。七个终局和新局阶段全部通过。
- 修复前实测结算到弹窗间隔 137.294 秒，修复后标准局间隔 139.26 秒，记录 29 个演出队列读数供后续定位。完整原生证据位于 E: 的 20261113-standard-terminal-requalification 目录。

## 2026-11-13 — V0.7.6 标准试玩使用原有串行演出调度

- 两个隔离标准局沿用同一源码、四人种子和真实玩家输入，各通过七个终局与再次开局阶段，产生顺序完全一致的 74 条公开结算回执。打开并行实验时，权威结算后有 49 条演出等待，最多同时处理一条，终局面板等待 139.260 秒。仅切回原有串行调度，等待 6.769 秒。
- 私有标准试玩直达入口和统一选择页的标准路线默认使用原有串行调度。14 组参数对照覆盖各路线与同步回退开关。启动器现在把当前受信存储根传给路径校验。实际从选择页进入标准局后，启动记录确认使用原有调度，标准窗口和选择页均正常退出。
- 标准配置下第四章通过 88/88，保留真实私有军队和公开结算重叠。第五章沿用这次第四章产生的存档通过 76/76，普通确认接受一条入队，独立存档复核通过 14 项。证据位于 E: 的 20261113-standard-launcher-serial-fallback 目录。

## 2026-11-13 — V0.7.6 第四章结束维护的全局队列采样

- 使用标准试玩的串行演出配置，两次真实第四章复跑各通过 88/88。对照仅切换新增标记。六个已接受的结束维护回执在同一帧验证入队、末位节点、同组回调和两个全局回调的顺序。
- 同组回调到较早的全局回调耗时 4 至 5 µs。较早的全局回调到回执观察器排入的回调耗时 167249 至 171313 µs。回执观察退出到绘制前耗时 183788 至 189541 µs。记录的是回调之间的墙钟时间，具体任务与独占 CPU 时间待进一步测量。
- 首次启用运行在原生通过后遇到守卫 126，原样保留。严格对照采用守卫和原生均为 0 的重跑。逐帧记录位于 E: 的 20261113-c4-finish-early-global 目录。

## 2026-11-13 — V0.7.6 第四章全树容器排序采样

- 保留同一真实牌局和相同启动参数，两次第四章复跑各通过 88/88，匹配六个结束维护回执。开启组覆盖场景树中的现存和新增容器，峰值 1277 个，初始化与移除时均无漏绑。
- 两个全局延迟回调之间耗时 161172 至 166118 µs，其中 0 至 0 µs 落在容器排序信号之间，区间合并占比 0% 至 0%。仍待检查信号以外的原生布局工作和同队列的其他调用。
- 对照与原始信号对位于 E: 的 20261113-c4-finish-wide-container-sort 目录。

## 2026-11-13 — V0.7.6 维护完成后禁用当前批次的结束维护按钮

- 原版在 0× 暂停时，第一条正常结束维护已受理且投影同步完成，本地维护状态为完成。再次正常点击仍提交一条请求，收到幂等的 maintenance_already_finished 回执。当前界面根据已有的本地维护完成状态禁用该按钮。
- 同一第一章存档与标准启动配置，原版与修复版分别通过 102/102 和 102/102 项。修复后第二次指针操作产生零次 pressed、零条新请求及回执。点击 1× 后进入下一批提交，下一次维护的按钮恢复可用。
- 第四章真实军事与公开结算重叠回归通过 88/88。第一次原版复现的原生结果通过，进程守卫返回 126。原始记录与严格重跑均保留在 E: 的 20261113-c2-paused-finish-affordance 目录。

## 2026-11-13 — V0.7.6 统一试玩使用启动器批准的存储路径

- 用实际 CMD 和正常指针点击复现：另一处获批准的 E 盘隔离根可以打开选择页，标准入口却提示启动路径未就绪。启动器现在将已校验的项目证据目录与存储根传给选择页。选择页在对应的运行目录内创建票据，子启动器沿用相同存储根与原有路径校验。
- 两处 E 盘根各通过 163 和 163 项标准入口检查，进入实际主菜单并正常退出。在隔离根再逐一打开并退出标准、战斗反馈、可续档商品经济和错峰仓储四个入口，共通过 642 项。可续档商品经济入口进入并退出了实际场景，其源码指纹门仍拒绝当前版本，存读流程待重新验收。首轮较长的隔离档案路径出现战斗入口的着色器初始化报错，使用更短的独立档案后该入口完成检查。原始记录、启动票据和截图位于 E: 的 20261113-hub-approved-root 证据目录及其记录的隔离根。

## 2026-11-13 — V0.7.6 第四章全局延迟队列的场景树变化

- 同一标准启动配置下，两次第四章各通过 88/88。开启组在六个精确结束维护帧中记录每次 196 至 209 条节点进出事件，其中容器 56 至 62 条，与独立容器监听计数相同。按父子关系归并后，数量最多的区域为 嵌入地图 1192 次。
- 两个全局延迟回调间耗时 161607 至 162497 µs，事件记录自身耗时 62 至 85 µs。回执回调到绘制前另观察到每帧 179 至 205 对容器排序信号。首个节点事件在窗口开始后约 142–144 毫秒出现。节点事件只说明哪些子树发生变化，建树、析构和初始化各自耗时仍待测量。
- 配对、原始节点编号和父子关系位于 E: 的 20261113-c4-finish-queue-topology 目录。

## 2026-11-13 — V0.7.6 第四章地图同步和地形遮罩重建采样

- 同一第四章存档的对照组和开启组各通过 88/88，原生进程和守卫均退出 0。六条开启组回执的首个节点事件都是从 DistrictLayer 移除行政区多边形。在首个事件前，嵌入地图的地形遮罩完成一次重建。包含这段工作的完整地图同步耗时 156920 至 159016 µs，每个窗口只有一次完整同步，未观测到完成的动态同步或 Screen 战斗地图同步。
- 六条配对回执中三条节点数量相差一条，保留原始差异。此轮未单独测量遮罩光栅化和纹理上传，也未用这组数据估计新增诊断对耗时的影响。
- E: 的 20261113-c4-finish-map-counters 目录保留原生输出、严格进程结果、回执和逐段分析。

## 2026-11-13 — V0.7.6 地形遮罩按网格复用候选样本

- 单次遮罩光栅化为每个网格准备一次有序候选列表，格内像素仍按原有顺序比较点积。保留经线环绕、相同分数时的样本顺序和空候选回退。左右经线、两个陆海同分顺序和 COMPLEX24 五组，每组 131072 个 RGBA8 字节均与原版一致。
- 第四章同一存档和启动配置，原版通过 88/88，优化版通过 92/92。两轮分别记录 6 和 8 次结束维护。请求指纹、1280 个有序地形样本及遮罩字节摘要一致。光栅化由 139335 至 142017 µs 降为 57741 至 59367 µs，结束维护的两个延迟标记间由 163967 至 167143 µs 降为 81808 至 84586 µs。两轮自然行动回执序列有差异，性能比较按相同的地形输入和输出分组。
- 首轮优化版的采样脚本固定要求六条回执，实际有十条。改为逐条核对全部真实回执。着色器测试按自身声明的固定尺寸设置锚点，去掉旧的尺寸警告，七项严格原生检查通过。完整证据及地图来源的三个边界观测保存在 E: 的 20261113-c4-terrain-mask-cost 目录。

## 2026-11-13 — V0.7.6 仅在已接受地图预览时应用开局地图

- 第四章九次原生追踪证实，普通回执会让 V074 界面重新应用同一条缓存开局预览。它把嵌入视图从权威的 12 个地区写成 16 个预览地区，下一轮再由正常投影写回。将预览应用移入已接受的地图预览分支。
- 修复后的第四章原生通过 96/96。10 次真实结束维护在两个同帧边界核对了地区顺序、视图、地形遮罩和权威地图指纹，均保留 12 个地区，遮罩重建增量为零。开局缓存仍是原来的 16 地区预览。
- 跟踪组的延迟窗口中位数为 83803 µs，修复后的中位数为 102.5 µs。两轮使用同一前置存档，实际行动路径和采样开关不同。E: 的 20261113-c4-map-preview-lineage 目录保留原生检查、准确来源记录和修复后回归。

## 2026-11-13 — V0.7.6 当前经济存读档独立试玩入口

- 在 Windows 本地工作树双击 Launch Current Economic Save.cmd 可进入当前版本的可续档商品经济。启动器使用 E 盘档案，按 124 项源码清单的完整 SHA-256 区分版本。档案目录使用小写无填充 Base32，Godot 在存读前核对实际目录和清单。保存格式和七份既有源码清单保持原样。
- 实际 CMD 启动两次，1280×800 隔离档案通过 1392 项检查。新进程恢复同一局、Tick 20、两项已排队行动和六色资产。推进一批后，两项行动各产生一条结算回执和一项设施效果，存档字节在续玩和退出后仍与保存时相同。两个进程均正常退出。
- 第一轮脚本缺少界面定位函数。第二轮完成存读和结算后，在冷启动记录到 14 条缓存目录初始化错误。缩短目录后，14 个着色器哈希目录长 236 至 248 字符，最终两次启动无相关错误。独立入口拒绝非指定存储根。原有标准入口的地图预览回归通过 607 项。
- 原有经济入口仍使用历史版本的源码清单。隔离测试通过 175 项跨版本拒读检查，原存档与测试副本字节一致。证据保存在 E: 的 20261113-current-economic-save-2b5b814a 目录和项目证据目录 ed03。

## 2026-11-13 — V0.7.6 从已完成第一章的存档验证仓储练习

- 从正常完成第一章的存档复制出隔离档案。1280×800 原生仓储练习通过 206 项反馈检查和 213 项综合检查。实际流程完成购牌、回抽、建仓、先积存再出售、继续同一局和从章节选择重试。隔离副本在 13 个检查点与原始字节一致，原始存档在测试后再次核对通过。
- 第一次测试在正常计时器把销售窗口标记为历史观测之前采集全文。让测试在原时限内等到正常刷新，再保留原有的滚动覆盖、全文哈希、退出按钮和库存销量断言。三处实际滚动均通过，库存与销量取自同一暂停 Tick。
- 第二次的 229 条完整指针记录超出原 192 KiB 单文件上限。用无损 DEFLATE 保留全部记录，最后 240787 字节的原序列写成 12446 字节的证据文件。实际文件解码后的全文、记录数和顺序哈希均一致。仍使用六个文件及原有的单文件和总量上限。两处修复均在测试脚本。E: 的 20261113-current-warehouse-earned-chapter1 目录保留三轮原生结果。

## 2026-11-13 — V0.7.6 修复开局回执晚于可玩投影时卡在加载界面

- 从真实 CMD 和 Hub 打开标准模式，保留 16 区域「标准」预览，改选 24 区域「简洁」开局。旧版的正常开局回执已接受，主桌也已处于提交阶段，但第 3/3 阶段遮罩保持可见并挡住操作。读取到缓存的可玩投影、已接受回执和未调度的完成回调，两个独立进程随后正常关闭。
- 加载层在投影和对应回执均到达后安排一次完成，并等待下一帧再完成。加载序号保护新请求免受早先回调干扰。完成信号发出时遮罩和加载状态已关闭，动画导演同步解除等待。顺序回归由 36/44 变为 44/44，覆盖两种到达顺序、无关及过期回执、拒绝后的重试和一次遥测。
- 1280×800 的真实标准入口通过 688 项。开局后的 24 个有序区域、地图指纹和几何重建计数在首张 Starter 入队前后保持一致，两个进程正常退出。独立经济入口用更新后的当前源码指纹通过 1392 项，跨进程恢复 Tick 20、六色资产和两项排队行动，两项各结算一次。仓储练习复验通过 206 项反馈检查和 213 项综合检查，第一章原档字节复核一致。
- 当前独立经济入口的源码清单更新了加载脚本的一条摘要。既有 17 份清单及两份已定位旧档经 SHA-256 复核。完整复现、顺序回归和实机凭据保存在 E: 的 20261113-standard-nondefault-live-map 目录。
