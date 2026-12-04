# 《太空辛迪加》开发现状与验收要求（2026-12-05 更新）

**交接日期：2026-12-05，日本时间。**
**已完成（非发布本地开发验收）**：① 标准局市场底栏旧排队反馈修复（`01affc8b`）→ ② 四人局 `08→11` 首笔跨区贸易，方案 A2（核心实现 `8ffe58a6` + 在途检查点恢复重放验证）。
**当前优先级**：**地区控制与胜利规则裁定与实现** → 商品识别与全图视角衔接 → 经济深度与标准局中盘落盘存档 → 五分钟无指导真人试玩 → Windows 导出包与正式关卡放行。

---

## 1. 版本、分支与证据边界

| 对象 | 核对结果 |
| --- | --- |
| 公开 `main` | `bd0af5c99c5267cdbe7d66c01034f80db4d704fd`（V0.7.4 8 月合并） |
| 12 月候选基线 | `b5c3d1efcc7daea4164682c96f4a2009a67c1973`（保留在 `E:\SpaceSyndicateData\development\20261112-private-skill-feedback`，含 2 个未跟踪测试文件未改动） |
| 第一项提交 | `01affc8b5df05784a901fd471ab49a3fecd95fab`（分支 `gemini/market-footer-feedback-20261204`，按非发布开发验收，保留真人桌面试玩待验与 4 条父提交已预存的 `ui_text_smoke_test.gd` 失败） |
| 第二项核心提交 | `8ffe58a6658bd7b2365c551da587f5403bb22570`（分支 `gemini/cross-region-trade-a2-20261204`，工作树 `E:\SpaceSyndicateData\development\20261204-gemini-cross-region-trade`） |
| 第二项收尾与交接提交 | 在 `8ffe58a6` 之上补充在途检查点跨调价恢复重放测试、更新交接文档、增加地区控制与胜利规则审查文档，并将关键截图与测试汇总放入 `docs/handoff/gemini-20261203/evidence/20261204-cross-region-trade-a2/`，已推送远端 `origin/gemini/cross-region-trade-a2-20261204` |
| 实际入口 | Godot 4.7 Stable Windows，标准 `scenes/main.tscn` → `V075RuntimeComposition` + `V075SampleGameScreen` + `V076ChapterCoordinator`（规则标识 `v0.7.5`） |
| 验收边界 | 本轮所有实机对局通过 `FunplayMcpRuntimeBridge send_input` 在隔离桌面驱动未改动 `scenes/main.tscn` 完成（零注入、零快进）；未经过当前 Windows 桌面真人键鼠试玩与 Windows 导出包实测。正式门禁保持 `human_green=false`、`production_green=false`、`HOLD` |

---

## 2. 功能现状与剩余缺口

| 项目 | 已实现与已验证 | 仍需验证 / 缺口 |
| --- | --- | --- |
| 市场底栏旧排队反馈（第一项） | `01affc8b` 修复并在 `8ffe58a6` 保留；`v076_player_action_feedback_ui_test.gd` **332/332 PASS**；英／简中八席实机验证旧排队在 R3 正常消退、新单保留显示、同槽争位区分成功／落空 | 缺本机 Windows 桌面真人试玩签认；`ui_text_smoke_test.gd` 4 条父提交即存在的文本诊断待另案清理 |
| 四人局 `08→11` 跨区贸易（第二项，方案 A2） | 完整打通：独立报价 RNG 流 `V076DomainRng`（`100..600` 分 4 档可配置 + 每 600 tick / 30 秒随机波动）、`1,000` 毫单位 = `1` 整单位、`20` tick 相邻直连运输（源自 `RouteNetworkRuntimeController` 1.0s × `V076DeterministicKernel` 20Hz）、到货时最新公开价成交、整数分累计满 `100` 进位并结转余分、目的地 11 区商品 GDP 记账、公开脱敏流向投影至小地图与全屏地图、回执 exact-once 幂等与在途检查点跨调价恢复重放（`v076_standard_cross_region_trade_a2_test.gd` **139/139 PASS，0 泄漏**；英／简中四人局 `seed 900626427` 实机验收 `406c → 439c`，余额 `24 → 28.39 → 32.78 → 37.17`，11 区 GDP `0 → 439 → 878` 分） | ① 尚未耦合供需失衡调价、距离溢价、设施租金与多跳交通设施路线；② 全屏地图打开时默认朝向未自动同步到嵌入式小地图当前观察半球（需手动拖动球体查看背面）；③ 标准局中盘落盘存档仍关闭（`V0.7.5 sample save/resume disabled`），目前仅完成局内检查点恢复与确定性重放；④ 需真人桌面试玩评估价档与 20 tick 节奏手感 |
| 地区控制与胜利规则（下一项） | 历史 v0.6 有完整 `VictoryControlRuntimeController` 实现（30 秒窗商品 GDP ≥30% 且唯一最高控制、`K = ceil(0.4A)`、`K×36 GDP/分`、10s 资格 + 120s 审计、前 K GDP → 控区数 → 精确现金）；v0.7 宪法确立“完整大轮终局闸门（`V07SolarVictoryCore`）”；但当前标准局 `v073_sample_runtime_owner.gd` 仍按公共设施行动进度触发终局并按 `设施数 → 资产总量 → 公共顺序` 判单人胜者 | 标准局尚未接入地区控制与商品 GDP 判胜；且项目方已要求“以控制地区判胜”。具体规则冲突、实现缺口与选项影响已整理在 [REGION-CONTROL-AND-VICTORY-REVIEW.zh-CN.md](REGION-CONTROL-AND-VICTORY-REVIEW.zh-CN.md)，待裁定后开发 |
| 商品识别、IV 级与章节 | 12 族商品基础图在清单内，标准局已跑通 I 级安装与跨区流向文字／筛选；五章场景已存在 | 地图上 12 族商品图标化与轮廓区分、IV 级普通安装与结算、滚轮到底进出全图、五章在当前版本双语通测 |
| 怪物与战斗 | 规则与组件测试存在 | 球面跨区践踏、飞行／瞬移反例、并发战斗与背面／窄屏标准局实机复验 |
| 存读档、导出包与正式发布 | 局内检查点恢复与重放在方案 A2 贸易层已验证；自动化 7 项套件全绿 | 标准局中盘落盘存档、五分钟无指导真人试玩、Windows 导出包启动与全流程验收、Forward+ 性能基线与正式发布门禁放行 |

---

## 3. 本轮试玩成交与报价口径备忘（给接手者与项目方）

1. **成交价时点**：本轮试玩采用 **到货时已生效的最新公开价**；回执 `v076.standard_sale_receipt.v1` 记录实际单价（`unit_price_cents`）、报价版本（`price_revision`）、发运 tick（`dispatch_world_tick`）与成交 tick（`settled_world_tick`）；重放同一回执沿用原回执金额，不重新计价。
2. **动态调价状态**：当前仅实现每 `600` 世界 tick（30 秒）一次的独立 RNG 随机波动（钳位 `100..600` 分）；**供需调价尚未接入标准局**（旧公式位于未挂载的 `ProductMarketRuntimeController` / `RuntimeBalanceModel`）。
3. **运输时间来源**：相邻直连 `20` tick = `RouteNetworkRuntimeController.direct_route_candidate()` 的 `1.0s` × `V076DeterministicKernel.TICK_RATE_HZ` 的 `20Hz`。
4. **与历史正式规则差异**：历史 v0.6 `CommodityFlowRuntimeController` 在单 tick 内即时撮合并算价（无在途队列，且含距离溢价与设施租金），未曾定义在途跨调价时的“发运锁价 vs 到货现货价”差异。若正式规则需更改成交时点或接入供需调价／租金，待项目方裁定。

---

## 4. 关键证据索引

- 自动化 7 项测试汇总（含在途检查点恢复重放实录）：[evidence/20261204-cross-region-trade-a2/test_suite_summary.json](evidence/20261204-cross-region-trade-a2/test_suite_summary.json)
- 首笔成交后 HUD（简中 / 英文）：[04_after_first_trade_hud_zh.png](evidence/20261204-cross-region-trade-a2/04_after_first_trade_hud_zh.png) / [04_after_first_trade_hud_en.png](evidence/20261204-cross-region-trade-a2/04_after_first_trade_hud_en.png)
- 11 区商品 GDP 与报价弹窗（简中 / 英文）：[05_region11_gdp_popup_zh.png](evidence/20261204-cross-region-trade-a2/05_region11_gdp_popup_zh.png) / [05_region11_gdp_popup_en.png](evidence/20261204-cross-region-trade-a2/05_region11_gdp_popup_en.png)
- 小地图 `08→11` 流向（简中 / 英文）：[06_embedded_map_goods_flow_zh.png](evidence/20261204-cross-region-trade-a2/06_embedded_map_goods_flow_zh.png) / [06_embedded_map_goods_flow_en.png](evidence/20261204-cross-region-trade-a2/06_embedded_map_goods_flow_en.png)
- 全屏地图 `08→11` 流向（简中）：[07_fullscreen_map_goods_flow_zh.png](evidence/20261204-cross-region-trade-a2/07_fullscreen_map_goods_flow_zh.png)
- 完整本地工作树外原始证据（含 MCP 全部 wire 报文与逐字节读回摘要）：`E:\SpaceSyndicateData\evidence\20261204-gemini-cross-region-trade\`
