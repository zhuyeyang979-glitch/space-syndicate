extends "res://scripts/ui/v076/v076_warehouse_practice_readonly_overlay.gd"

## Isolated candidate presentation: normal parent timer/DTO/schema stay intact.
## Never queries opponents, authority, saves, kernel, inventory mutation or intents.
## Actual warehouse sale volume is a contribution, NOT incremental GDP or profit.
const FEEDBACK_SCHEMA := "v076.warehouse_own_feedback_presentation.v1"
var _feedback_previous: Dictionary = {}
var _feedback_codes: Array = []
var _feedback_observed: Dictionary = {}
var _feedback_detail_text: String = ""

func _render(summary: Dictionary) -> void:
	# All inputs have already passed the original own-view summarizer.
	# A display cadence interval is neither one raw frame nor a fixed world second.
	_feedback_codes = []
	_feedback_observed = _observed_own_sale_delta(summary)
	var production: int = int(summary.nominal_production_units_per_second)
	var demand: int = int(summary.own_nominal_demand_units_per_second)
	var held: int = int(summary.held_product_cards)
	var locked: int = int(summary.locked_product_cards)
	var factory_stock: float = float(summary.factory_stock_units)
	var warehouse_stock: float = float(summary.warehouse_stock_units)
	var capacity: float = float(summary.warehouse_capacity_units)
	var shared_stock: float = float(summary.warehouse_total_stock_units)
	var ingress: float = float(summary.ingress_units_per_minute)
	var egress: float = float(summary.egress_units_per_minute)
	var warehouse_sold: float = float(summary.warehouse_sold_units)
	var count: int = int(summary.warehouse_count)
	var actual_rate: String = "等待两个观测点"
	if summary.get("observed_production_rate_known") == true:
		actual_rate = "%.2f 单位/秒" % float(summary.observed_production_units_per_second)
	var latest_sale: String = "未知，等待两个不同世界时点"
	if _feedback_observed.get("known") == true:
		latest_sale = "%.2f 单位 / %.2f 世界秒" % [float(_feedback_observed.warehouse_sold_gain_units), float(_feedback_observed.world_seconds)]
	var reason: String = ""
	var explanations: Array[String] = []
	if _feedback_observed.get("known") == true and float(_feedback_observed.warehouse_sold_gain_units) > 0.0:
		_feedback_codes.append("observed_actual_warehouse_sales")
		reason = "最近观测窗口已有真实仓售：工厂优先供货，仓库满足剩余可达需求。"
		explanations.append("最近观测窗口新增仓售 %.2f 单位；这是真实销售贡献，不能独立视为建仓带来的增量或利润。" % float(_feedback_observed.warehouse_sold_gain_units))
	elif production == 0:
		_feedback_codes.append("no_own_production_configured")
		reason = "尚未配置生产：可装工厂补充新货；已有库存仍可按可达需求销售。"
		explanations.append("当前没有本方同款生产配置。已有仓存仍可满足可达需求；需要补充新货时再安排生产。")
	elif count == 0:
		_feedback_codes.append("no_own_warehouse")
		reason = "尚未建仓：货物留在工厂，按可达市场需求销售；建仓是有投入的备选。"
		explanations.append("没有本方生命仓库，不能据此判断建仓是否比直接增加需求更划算。")
	elif warehouse_stock > 0.0:
		_feedback_codes.append("warehouse_stock_waiting_for_residual_demand")
		if factory_stock > 0.0:
			_feedback_codes.append("factory_has_priority_stock")
			reason = "已有仓存等待出货：工厂优先供货；仓库只满足剩余可达需求，并受出口限制。"
		else:
			reason = "已有仓存：出货仍需可达市场的剩余需求，并受出口限制；库存本身尚不是 GDP。"
		if _feedback_observed.get("known") == true:
			explanations.append("最近观测窗口未新增仓售，不等于仓库失效；本面板不能看到对手的需求配置。")
		else:
			_feedback_codes.append("warehouse_sale_window_unknown")
			reason = "已有仓存，本次销售窗口未知：出货仍需可达市场需求，并受出口限制。"
			explanations.append("目前没有可比较的销售观测窗口，不能把未知记作零销量；本面板不能看到对手的需求配置。")
	elif factory_stock > 0.0:
		_feedback_codes.append("factory_stock_waiting_for_warehouse_ingress")
		reason = "货物仍在工厂：先销售，再把余货自动入仓；入库受共享空间与入口吞吐限制。"
		explanations.append("工厂有货、同款仓库为空。先核对进货端口与共享剩余空间，不能据单次快照断定规则卡住。")
	else:
		_feedback_codes.append("no_current_selected_SKU_stock")
		reason = "目前同款库存为空：生产可能直接被销售消耗；结合实际生产与下一时点观察。"
		explanations.append("生产配置与库存是不同指标。没有库存不能独立证明停产，也不能证明销售成功。")
	if production == 0 and not _feedback_codes.has("no_own_production_configured"):
		_feedback_codes.append("no_own_production_configured")
		explanations.append("当前无同款生产配置，但已有仓存仍可按需求销售；需要补充新货时再安排生产。")
	if _feedback_observed.get("known") == true and _feedback_observed.get("fresh_sample") != true:
		_feedback_codes.append("same_world_tick_cached_sale_window")
		explanations.append("本次世界时点未变，保留最近有效销售窗口；这是历史观测，不代表又发生了一次销售。")
	if production > demand:
		_feedback_codes.append("own_configured_production_exceeds_own_demand")
		explanations.append("本方同款配置生产 %d/秒，高于本方需求 %d/秒；这只比较本方，未统计对手或全场的可达需求。" % [production, demand])
	elif production == demand and production > 0:
		_feedback_codes.append("own_nominal_supply_equals_own_demand")
		explanations.append("本方同款名义供需相等。工厂优先销售时，仓库不一定有剩余需求可接。")
	elif demand > production:
		_feedback_codes.append("own_configured_demand_exceeds_own_production")
		explanations.append("本方名义需求高于生产，库存可支持后续销售；实际还受生产状态、可达路线和端口限制。")
	if count > 0:
		_feedback_codes.append("warehouse_capacity_and_port_bounds_visible")
		explanations.append("入口上限 %.1f、出口上限 %.1f 单位/分；本方生命仓库合计占用 %.2f/%.2f 单位空间，各仓内由商品共享。上限不代表当前实际流量。" % [ingress, egress, shared_stock, capacity])
		if capacity > 0.0 and shared_stock >= capacity:
			_feedback_codes.append("shared_warehouse_capacity_full")
			explanations.append("当前共享仓空间已满，余货无法继续进入；不要把未售库存计成 GDP。")
		if ingress <= 0.0:
			_feedback_codes.append("warehouse_ingress_zero")
			explanations.append("当前入货端口显示为零，不能期待货物进入仓库。")
		if egress <= 0.0 and warehouse_stock > 0.0:
			_feedback_codes.append("warehouse_egress_zero")
			explanations.append("当前出货端口显示为零，仓存不能经该端口销售。")
	if held > 0:
		_feedback_codes.append("real_owned_card_choice_available")
		explanations.append("手中同款 %d 张：可装生产、装需求或暂留。增加需求可能更早销售，暂留保留以后安排；仍按真实目标与费用确认。" % held)
	if warehouse_sold > 0.0 and not _feedback_codes.has("observed_actual_warehouse_sales"):
		_feedback_codes.append("past_actual_warehouse_sales_recorded")
		explanations.append("已记录仓售累计 %.2f 单位；这是已发生销售，不代表当前仍在销售。" % warehouse_sold)
	var details: String = "\n".join(explanations)
	_feedback_detail_text = details
	_hint.text = reason
	_hint.tooltip_text = details
	_toggle.tooltip_text = "查看本方供需、端口与建仓投入；不显示其他玩家私有配置。"
	tooltip_text = "本方真实商品快照。库存未售出不计 GDP；仓售量不是增量收益或净利润。"
	var title: Label = get_node_or_null("PracticeHeader/PracticeCandidateLabel") as Label
	if title != null:
		title.text = "仓储反馈 · 本方同款商品"
	_numbers.text = (
		"工厂库存 %.2f · 同款仓存 %.2f\n"
		+ "本方配置：生产 %d/s · 需求 %d/s\n"
		+ "仓库同款已售累计 %.2f\n"
		+ "最近观测窗口仓售 %s\n"
		+ "实际生产 %s\n"
		+ "仅本方配置，不含对手与全场需求\n"
		+ "手中同款 %d 张 · 锁定 %d 张\n"
		+ "生命仓库合计占用 %.2f/%.2f\n"
		+ "入口/出口合计上限 %.1f/%.1f 单位/分\n"
		+ "本方生命商品 GDP 累计 %.2f\n"
		+ "仓售是销售贡献，非建仓增量或利润\n\n"
		+ "为何存货 / 为什么暂未出售\n%s\n\n"
		+ "建仓投入（本练习已有规则）\n"
		+ "1 现金买入普通仓库牌 → 弃牌堆\n"
		+ "经过 DBG 抽回 → 手中可出牌\n"
		+ "建造需 1 生命资产 + 1 行动槽\n"
		+ "持有仓库牌不花建造资产与行动\n"
		+ "买牌、等待抽回与建造均有机会成本\n"
		+ "库存未售出不计 GDP；GDP 不是现金利润"
	) % [factory_stock, warehouse_stock, production, demand, warehouse_sold, latest_sale,
		actual_rate, held, locked, shared_stock, capacity, ingress, egress, float(summary.sale_gdp_units), details]

func _observed_own_sale_delta(summary: Dictionary) -> Dictionary:
	var result: Dictionary = {"known": false, "fresh_sample": false, "warehouse_sold_gain_units": 0.0, "world_ticks": 0, "world_seconds": 0.0}
	var current: Dictionary = {"session_id": summary.get("session_id"), "world_tick": int(summary.world_tick), "warehouse_sold_units": float(summary.warehouse_sold_units)}
	# Only validated own-display scalars; no new API or authority reads.
	if _feedback_previous.is_empty() or _feedback_previous.get("session_id") != current.session_id:
		_feedback_previous = current
		return result
	var ticks: int = int(current.world_tick) - int(_feedback_previous.world_tick)
	var gain: float = float(current.warehouse_sold_units) - float(_feedback_previous.warehouse_sold_units)
	if ticks < 0 or gain < 0.0:
		# New clock/counter origin: never infer a negative sale or bridge a reset.
		_feedback_previous = current
		return result
	if ticks == 0:
		if gain == 0.0 and _feedback_observed.get("known") == true:
			result = _feedback_observed.duplicate(true)
			result["fresh_sample"] = false
		else:
			# Same-tick cumulative change has no valid interval denominator.
			# It invalidates the old window; don't add it or invent a sale rate.
			_feedback_previous = current
		return result
	result["known"] = true
	result["fresh_sample"] = true
	result["warehouse_sold_gain_units"] = gain
	result["world_ticks"] = ticks
	result["world_seconds"] = ticks / TICKS_PER_SECOND
	_feedback_previous = current
	return result

func readonly_practice_snapshot() -> Dictionary:
	var result: Dictionary = super.readonly_practice_snapshot()
	# Preserve parent's schema/current/baseline and authority/intents invariants.
	result["presentation_schema"] = FEEDBACK_SCHEMA
	result["actual_gui_hint"] = _hint.text if is_node_ready() else ""
	result["actual_gui_details"] = _feedback_detail_text if is_node_ready() else ""
	result["actual_gui_details_visible"] = _scroll.visible if is_node_ready() else false
	result["actual_gui_toggle"] = _toggle.text if is_node_ready() else ""
	result["own_feedback_reason_codes"] = _feedback_codes.duplicate()
	result["own_observed_warehouse_sale"] = _feedback_observed.duplicate(true)
	result["warehouse_sales_are_not_incremental_profit"] = true
	result["global_or_rival_demand_observed"] = false
	result["new_authority_reads"] = 0
	return result