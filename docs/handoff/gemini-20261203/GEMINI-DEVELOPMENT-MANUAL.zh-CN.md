# 《太空辛迪加》开发交接手册（2026-12-05 更新）

**当前进度：第一项（标准局市场底栏旧排队反馈修复）已按非发布验收并保留提交 `01affc8b`；第二项（四人局 `08→11` 首笔跨区贸易，方案 A2）已完成本地开发、139 项自动化与在途检查点恢复验证以及英／简中双语标准入口实机验收（核心提交 `8ffe58a6`，收尾与检查点补充验证见同分支最新提交）。下一阶段进入“地区控制与胜利规则”裁定与后续桌面体验／真人试玩推进。**

本手册在 2026-12-03 初版（`handoff/gemini-20261203` 分支 `11d00d75`）基础上更新，直接面向下一位接手开发者，配套文档如下：
- 现状与待办总览：[STATUS-AND-REQUIREMENTS.zh-CN.md](STATUS-AND-REQUIREMENTS.zh-CN.md)
- 下一项规则审查（地区控制与胜利规则）：[REGION-CONTROL-AND-VICTORY-REVIEW.zh-CN.md](REGION-CONTROL-AND-VICTORY-REVIEW.zh-CN.md)
- 关键实机截图与自动化测试汇总：[evidence/20261204-cross-region-trade-a2/](evidence/20261204-cross-region-trade-a2/test_suite_summary.json)

---

## 1. 当前工作树、分支与提交谱系

| 项目 | 当前值 |
| --- | --- |
| 活跃开发工作树 | `E:\SpaceSyndicateData\development\20261204-gemini-cross-region-trade` |
| 当前独立分支 | `gemini/cross-region-trade-a2-20261204`（远端 `origin`：`https://github.com/zhuyeyang979-glitch/space-syndicate.git`） |
| 12 月候选基线 | `b5c3d1efcc7daea4164682c96f4a2009a67c1973`（保留原工作树 `E:\SpaceSyndicateData\development\20261112-private-skill-feedback` 及其 2 个未跟踪测试文件未动） |
| 第一项提交（市场底栏修复） | `01affc8b5df05784a901fd471ab49a3fecd95fab`（独立分支 `gemini/market-footer-feedback-20261204`，工作树 `E:\SpaceSyndicateData\development\20261204-gemini-market-footer`，已按非发布验收） |
| 第二项核心提交（四人跨区贸易 A2） | `8ffe58a6658bd7b2365c551da587f5403bb22570`（基于 `01affc8b`，含 8 个授权脚本/本地化/测试文件及 2 个 `.gd.uid`） |
| 收尾验证与交接提交 | 在 `8ffe58a6` 之上追加，仅补充在途检查点跨调价恢复重放测试（经真实 Godot MCP 写入并逐字节读回）与本交接目录文档／关键证据（不改 `8ffe58a6` 生产运行时逻辑） |
| 外部原始证据目录（工作树外） | `E:\SpaceSyndicateData\evidence\20261204-gemini-cross-region-trade\`（含 `non_release_authorization.json`、`mcp-wire/` 全部原始报文、`mcp_readback_and_scene_summary.json`、英／简中完整实机截图与 `observations.json`） |
| 发布门禁状态 | `human_green=false`、`production_green=false`、正式发布链保持 `HOLD` |

> **工作树卫生纪律**：不得对 `20261112-private-skill-feedback`、`20261204-gemini-market-footer` 或任何其他工作树执行 `reset` / `stash` / `clean` / `merge`；如开展新任务，从最新提交新建独立工作树与分支。

---

## 2. Role-Local Godot MCP 启动方式、端口与读写规范

匹配环境：Windows + PowerShell 7.4+（`pwsh`）+ Godot 4.7 Stable Win64 GUI：
`C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7-stable_win64.exe`

### 2.1 启动、核对、调用与关闭（Role = `Supervisor`，Port = `23218`）

```powershell
$wt = 'E:\SpaceSyndicateData\development\20261204-gemini-cross-region-trade'
$godot = 'C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7-stable_win64.exe'

# 1) 启动角色局部 Godot MCP 编辑器（切勿将此命令管道传给 Out-String，否则子进程 Godot 会继承管道句柄导致阻塞）
pwsh -NoProfile -ExecutionPolicy Bypass -File "$wt\tools\launch_role_godot_mcp.ps1" `
  -Role Supervisor -Port 23218 -Worktree $wt -GodotPath $godot -StartupTimeoutSeconds 90

# 2) 核对项目身份（须确认 project_root 为当前工作树且 project_identity = f8b9fb7c12cbc0db）
pwsh -NoProfile -ExecutionPolicy Bypass -File "$wt\tools\invoke_role_godot_mcp.ps1" `
  -Worktree $wt -ToolName get_project_info -ArgumentsJson '{}'

# 3) 修改脚本与测试：使用 patch_script / write_file -> validate_script -> read_file 完整逐字节读回核验
#    （大文本建议先写入临时文件再用 Get-Content -Raw 传入 -ArgumentsJson，避免 Windows CreateProcess 命令行超长）

# 4) 结束 MCP 会话（跑 headless 自动化测试前须先关闭编辑器，避免 invoke_godot_test.ps1 进程重叠保护拦截）
pwsh -NoProfile -ExecutionPolicy Bypass -File "$wt\tools\stop_role_godot_mcp.ps1" -Worktree $wt
```

- **铁律**：所有游戏代码、测试、工具、CI 与行为配置均须经真实 Godot MCP 写入并完成完整逐字节读回，原始报文保存在工作树外 `E:\SpaceSyndicateData\evidence\<task>\mcp-wire\`。
- **进程检查**：若启动时提示 `RejectLiveRoleOrPort` 或测试提示 `Refusing to overlap an unresolved existing Godot process scope`，先用 `Get-CimInstance Win32_Process -Filter "Name like '%godot%'"` 核对是否为本任务残留进程；严禁未经授权终止他人或并行任务进程。

---

## 3. 本轮试玩成交规则与方案 A2 经济口径

本轮非发布试玩采用已裁定的 **方案 A2**，核心模块位于 `scripts/v076/economy/v076_standard_trade_authority.gd`、`scripts/v076/economy/v076_commodity_install_authority_bridge.gd`、`scripts/v073_runtime/v073_sample_runtime_owner.gd`（`CashParticipant`）与 `scripts/v075_runtime/v075_runtime_owner.gd`：

1. **报价与货币单位**：
   - 使用独立 Park-Miller 整数随机数流 `V076DomainRng`（`domain_id = "standard.commodity.market_quote.v1"`），零污染核内地图、牌轨、手牌、战斗或供给 RNG。
   - 保留开局 `24` 信用点、普通购卡 `1` 信用点；`1,000` 毫单位商品 = `1` 整单位成交；`100` 分 = `1` 信用点。
   - 本轮可配置价档为每整单位 `100..600` 分（4 档权重：基础消费 36 / 成长商品 32 / 奢侈品 22 / 战略稀缺 10），最终平衡待真人试玩后定。
2. **成交时点与回执幂等**：
   - **成交价时点**：本轮试玩沿用 **“到货时已经生效的最新公开价成交”**。
   - **成交回执（`v076.standard_sale_receipt.v1`）**：记录 `unit_price_cents`、`price_revision`、`dispatch_world_tick`、`settled_world_tick`、`units`、`milliunits`、`gross_cents` 与规范指纹 `receipt_fingerprint`。
   - **重放规则**：重放同一回执时严格使用原回执金额与指纹执行 exact-once 幂等校验（既不重复入账/记 GDP，也不会按后续新报价重新计价）；同 `receipt_id` 载荷篡改则 fail-closed 拒绝。
3. **卖家入账与区域 GDP**：
   - 卖家收入按整数分累计，满 `100` 分自动折算 `+1` 可用信用点，余分 `0..99` 结转（例如 `24 + 0c` 卖出 `250c` → `26` 可用信用点 + `50` 余分；`24 + 0c` 卖出 `439c` → `28` 可用信用点 + `39` 余分）。
   - 成交地（目的地市场所在区域，如 `region.010` / 11 区）记入等额整数分商品 GDP。
4. **运输时间来源**：
   - 相邻直连运输固定 **`20` 个世界 tick**（`DIRECT_TRANSIT_TICKS = 20`），直接来自项目既有权威常量：
     - `scripts/runtime/route_network_runtime_controller.gd` `direct_route_candidate()`：`distance = 1`、`arrival_seconds = float(distance) = 1.0` 秒（同区 `local` 为 `0.0` 秒）；
     - `scripts/v076/simulation/v076_deterministic_kernel.gd`：`TICK_RATE_HZ = 20`（`50 ms/tick`），`1.0s × 20 = 20 tick`。
5. **动态报价现状与既有正式规则差异（待后续裁定）**：
   - **当前实现**：每 `QUOTE_REVISION_INTERVAL_TICKS = 600` 世界 tick（20Hz 下每 30 秒）从独立报价 RNG 流按档位波动幅度（±15/25/35/45 分）做整数随机游走并钳位在 `[100, 600]` 分内，推进 `price_revision`。**尚未耦合供需失衡弹性、路线受损加成、天气倍率或商品期货**（这些逻辑目前仅存在于未接入 v0.7.5 标准局的旧 v0.4/v0.6 `ProductMarketRuntimeController` + `RuntimeBalanceModel` 中）。
   - **与历史正式规则的差异**：
     - 历史 v0.6 `CommodityFlowRuntimeController`（`docs/installed_commodity_continuous_economy_runtime_contract.md`、`scripts/runtime/commodity_flow_runtime_controller.gd:3234,3280`）**没有多 tick 在途货运队列**，`arrival_seconds` 仅用作路线择优排序（净现金 → 到达时间 → 中转数 → 路线 ID），撮合与结算在同一 tick 内即时按当刻 `price_cents_by_commodity` 完成，因此历史规则从未区分“发运锁价 vs 到货现货价”；此外历史 v0.6 包含距离溢价（`distance_premium_basis_points`）与市场/运输/仓储租金（`expected_rents`），本轮 A2 直连首笔贸易暂未启用。
     - 章节候选 `V076CommodityRuntimeCore`（`scripts/v076/economy/v076_commodity_runtime_core.gd`）同样为同 tick 即时结算且使用 1:1 固定有理数 GDP 比率，无动态市场价。
     - 若后续正式规则需要改为“发运时锁价”或启用距离溢价／设施租金／供需调价，请由项目方裁定后统一演进。
6. **检查点与标准局中盘落盘存档状态**：
   - **局内检查点 / 回滚 / 确定性回放已实现并验通**：`StandardTradeAuthority.capture_checkpoint()` / `restore_checkpoint()` 与 `CashParticipant.capture_checkpoint_v1()` / `rollback_v1()` 完整覆盖 `_quote_rng.snapshot()`、报价表、`price_revision`、`next_quote_revision_tick`、供需池、在途货运、区域 GDP、公开流向与去重回执账本；新增测试已实证在途（tick 590）存检查点 → 跨 tick 600 调价（`406c → 439c`）成交 → 恢复并重放得出逐字节相同回执与一致 RNG 状态。
   - **标准局中盘落盘存档仍为待开发状态**：`scripts/v075_runtime/v075_runtime_owner.gd:7284` 当前仍显式禁用标准局中盘存读档（`save_notice = "V0.7.5 sample save/resume disabled"`），`v076_native_commodity_section_save_owner.gd` 仅限章节候选且 `whole_run_resume = false`。待后续开放标准局落盘存档时，可直接序列化上述纯整数 JSON 安全的检查点结构。

---

## 4. 自动化测试命令与最新验证结果

在工作树根目录执行（关闭 Godot 编辑器后顺序运行）：

```powershell
$wt = 'E:\SpaceSyndicateData\development\20261204-gemini-cross-region-trade'
$godot = 'C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7-stable_win64.exe'

# 方案 A2 跨区贸易全链路 + 在途检查点跨调价恢复重放 + 英/简中 UI 与双地图投影
pwsh -NoProfile -ExecutionPolicy Bypass -File "$wt\tools\invoke_local_development.ps1" -Action Test -ProjectPath $wt -GodotPath $godot -TestScript 'res://tests/v076_standard_cross_region_trade_a2_test.gd'

# 关键回归
pwsh -NoProfile -ExecutionPolicy Bypass -File "$wt\tools\invoke_local_development.ps1" -Action Test -ProjectPath $wt -GodotPath $godot -TestScript 'res://tests/v076_player_action_feedback_ui_test.gd'
pwsh -NoProfile -ExecutionPolicy Bypass -File "$wt\tools\invoke_local_development.ps1" -Action Test -ProjectPath $wt -GodotPath $godot -TestScript 'res://tests/route_visibility_opt_in_v06_test.gd'
pwsh -NoProfile -ExecutionPolicy Bypass -File "$wt\tools\invoke_local_development.ps1" -Action Test -ProjectPath $wt -GodotPath $godot -TestScript 'res://tests/market_before_factory_integration_v06_test.gd'
pwsh -NoProfile -ExecutionPolicy Bypass -File "$wt\tools\invoke_local_development.ps1" -Action Test -ProjectPath $wt -GodotPath $godot -TestScript 'res://tests/commodity_flow_postcommit_exact_once_test.gd'
pwsh -NoProfile -ExecutionPolicy Bypass -File "$wt\tools\invoke_local_development.ps1" -Action Test -ProjectPath $wt -GodotPath $godot -TestScript 'res://tests/v076_flow_retained_frame_budget_test.gd'
pwsh -NoProfile -ExecutionPolicy Bypass -File "$wt\tools\invoke_local_development.ps1" -Action Test -ProjectPath $wt -GodotPath $godot -TestScript 'res://tests/smoke_test.gd' -TestArgument @('--check-only')
```

### 最新完整套件结果（7/7 全绿，均 `exit=0`, `script_error_count=0`, `diagnostic_count=0`，零泄漏）
完整 JSON 汇总：[evidence/20261204-cross-region-trade-a2/test_suite_summary.json](evidence/20261204-cross-region-trade-a2/test_suite_summary.json)

| 测试脚本 | 结果 | 关键验证覆盖 |
| --- | --- | --- |
| `tests/v076_standard_cross_region_trade_a2_test.gd` | **PASS 139/139** | 独立报价 RNG 流、100..600 分可配置价档、A2 整数分入账与结转、先建市场后建厂、在途拆市场负对照、四人局 `seed 900626427` 自然 `08→11` 成交与真实回执幂等重放、**在途 tick 590 检查点 → 跨 tick 600 调价（`406c→439c`）成交 → 跨 tick 1200 原回执重放 → 恢复检查点（RNG `draw_count=24, state=806107513` / 在途货 / `24+0c` / GDP `0` / 去重账本空）→ 重放逐字节相同成交（`receipt_identical=true`, RNG `draw_count=36, state=911104634`）**、英／简中 HUD 与大小地图流向 |
| `tests/v076_player_action_feedback_ui_test.gd` | **PASS 332/332** | 第一项市场底栏旧排队修复与全套操作反馈回归 |
| `tests/route_visibility_opt_in_v06_test.gd` | **PASS 79/79** | 公开货流可选可见性与脱敏边界 |
| `tests/market_before_factory_integration_v06_test.gd` | **PASS 18/18** | 市场先于工厂建造需求积压回归 |
| `tests/commodity_flow_postcommit_exact_once_test.gd` | **PASS 115/115** | 提交后商品流向 exact-once 回归 |
| `tests/v076_flow_retained_frame_budget_test.gd` | **PASS 450/450** | 流向帧预算与对象复用回归 |
| `tests/smoke_test.gd --check-only` | **PASS** | 全工程静态加载冒烟 |

---

## 5. Windows 桌面启动命令与四人局 `seed 900626427` 复现步骤

### 5.1 桌面启动入口
- **一键双击**：工作树根目录 `Launch Original Standard Playtest.cmd`
- **推荐 PowerShell 单行命令（未改动 `scenes/main.tscn`，标准入口，`1280x800` 普通窗口，OpenGL3 Compatibility）**：

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File "E:\SpaceSyndicateData\development\20261204-gemini-cross-region-trade\tools\launch_unified_playtest.ps1" -Route standard -WindowMode Normal -WindowSize 1280x800 -GodotPath "C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7-stable_win64.exe"
```

### 5.2 四人局 `seed 900626427` 自然复现 `08→11` 首笔跨区贸易步骤
1. 启动进入主大厅（如需中文，先点击 **Settings / 设置 → 简体中文 → 应用设置**，退出并以同档案重开可顺带验证语言持久化），再点击 **开始新局 / New Game**。
2. 玩家人数选 **`4`**，种子输入框填 **`900626427`**（保持 16 区 / 标准 / 均衡），点击开始对局。
3. **第 1 轮（R1）**：
   - 左侧 **统一卡牌轨 · 现金 24** 向下滚动，单击免费领取第 1 张 **梦境香氛**（进入商品库存）。
   - 手牌选 **商业工厂** → 目标选 **区域 08**（`region.007`，陆地）→ 点击 **确认**。
   - 手牌选 **商业市场** → 目标选 **区域 11**（`region.010`，相邻海洋）→ 点击 **确认**。
   - 点击 **锁定提交**，结算后进入维护阶段点击 **完成维护**。
4. **第 2 轮（R2）**：
   - 左侧牌轨再免费领取第 2 张 **梦境香氛**。
   - 切至右下角 **商品 2/5** 标签页，依次安装两张梦境香氛：第一张点 **选择工厂**（08 区商业工厂）→ **确认**；第二张点 **选择市场**（11 区商业市场）→ **确认**。
   - 点击 **锁定提交**，进入第 3 轮提交窗口。
5. **第 3 轮（R3）自然观察首笔成交**：
   - 保持 1× 正常时钟等待约 5～8 秒，可见左侧标题从 **`统一卡牌轨 · 现金 24`** 跳升（在 tick `< 600` 成交为初始价 `406` 分 → `现金 28.06`；若跨过 tick 600 调价点以 `439` 分成交 → `现金 28.39`，随后每笔继续按 `+4.39` 递增至 `32.78`、`37.17`）。
   - 点击 **区域 11** 查看详情弹窗中的 **`商品 GDP`** 与梦境香氛 **`公开价`**。
   - 点击地图上方 **`商品流`** 菜单选 **`全部商品`** 或 **`梦境香氛`**，在小地图及点 **`全屏`**（拖动球体转向 08/11 一侧）均可见 `区域 08 → 区域 11` 的金色流向弧线。

### 5.3 关键实机截图（仓库内直接可看）
> 注：以下截图由非发布测试桥 `FunplayMcpRuntimeBridge send_input` 在隔离桌面驱动未改动 `scenes/main.tscn` 采集（零注入、零快进），不替代您本机真人桌面键鼠试玩（`human_green=false`）。

- 首笔成交后 HUD（`统一卡牌轨 · 现金 28.39`）：[04_after_first_trade_hud_zh.png](evidence/20261204-cross-region-trade-a2/04_after_first_trade_hud_zh.png)（英文版：[04_after_first_trade_hud_en.png](evidence/20261204-cross-region-trade-a2/04_after_first_trade_hud_en.png)）
- 区域 11 弹窗（`商品 GDP 8.78（878 分）` 与 `公开价 4.39（439 分）`）：[05_region11_gdp_popup_zh.png](evidence/20261204-cross-region-trade-a2/05_region11_gdp_popup_zh.png)（英文版：[05_region11_gdp_popup_en.png](evidence/20261204-cross-region-trade-a2/05_region11_gdp_popup_en.png)）
- 小地图流向（`梦境香氛 · 3 条流向`，08→11 金色弧线 `梦境香氛 ×3`）：[06_embedded_map_goods_flow_zh.png](evidence/20261204-cross-region-trade-a2/06_embedded_map_goods_flow_zh.png)（英文版：[06_embedded_map_goods_flow_en.png](evidence/20261204-cross-region-trade-a2/06_embedded_map_goods_flow_en.png)）
- 全屏地图流向（`梦境香氛 · 3 条流向`，旋转至 08/11 半球可见 `梦境香氛 ×3`）：[07_fullscreen_map_goods_flow_zh.png](evidence/20261204-cross-region-trade-a2/07_fullscreen_map_goods_flow_zh.png)

---

## 6. 尚待完成的功能与下一轮优先顺序

1. **【下一项待裁定】地区控制与胜利规则**：详见 [REGION-CONTROL-AND-VICTORY-REVIEW.zh-CN.md](REGION-CONTROL-AND-VICTORY-REVIEW.zh-CN.md)，待项目方拍板控制权归属口径、GDP 窗口与门槛、终局排序顺位及审计机制后再动代码。
2. **经济深度扩展（待试玩后定）**：多跳交通设施路线（道路/海港/空港）、供需失衡弹性调价、距离溢价与设施租金、IV 级商品普通安装与结算、以及标准局中盘落盘存档（`save_continue_enabled`）。
3. **玩家可读桌面与商品识别**：12 族商品跨轨道／手牌／图鉴／地图统一轮廓图标、I–IV 等级标记、滚轮缩放到底无缝进出全图、全屏地球打开时沿用或同步当前观察半球。
4. **真人桌面试玩与正式发布门禁**：
   - 在您当前 Windows 桌面亲自复验第一项（市场底栏）与第二项（四人局 `seed 900626427` `08→11` 贸易）；
   - 新手五分钟无指导试玩（先英文后简中）；
   - 五章双语完整核验、怪物践踏与并发战斗实机验证、Windows 导出包与 Forward+ 性能验收；
   - 第一项留存的 `ui_text_smoke_test.gd` 4 条预存文本失败与 `v076_own_track_cash_quote_test.gd` 英文环境中文硬编码断言待后续专项治理。
