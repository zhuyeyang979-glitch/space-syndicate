extends VBoxContainer

# Presentation only: opt-in L2 practice, local published commodity DTO only.
# No gameplay intent, resource/GDP writer, save access, fixture or rival query.
const CHAPTER_ID := "chapter.02.normal_paid_facility"
const VARIANT_ID := "warehouse_pressure_v1"
const PRODUCT_ID := "commodity.deep_sea_fungal_mat.rank_1"
const COLOR_ID := "life"
const CandidateProfile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const QUANTITY_SCALE: float = CandidateProfile.QUANTITY_SCALE
const TICKS_PER_SECOND: float = CandidateProfile.TICKS_PER_SECOND
const MAX_INSTALLATIONS := 256
const MAX_STOCKS := 512
const MAX_FACILITY_SUMMARIES := 256

@onready var _hint: Label = %PracticeHint
@onready var _numbers: Label = %PracticeNumbers
@onready var _scroll: ScrollContainer = %PracticeNumbersScroll
@onready var _toggle: Button = %PracticeDetailsToggle
@onready var _timer: Timer = %PracticeReadTimer

var _flow: Node
var _coordinator: Node
var _current: Dictionary = {}
var _baseline: Dictionary = {}
var _previous: Dictionary = {}


func _ready() -> void:
	_toggle.pressed.connect(_toggle_details)
	_timer.timeout.connect(_refresh_once)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		if not _current.is_empty():
			_render(_current)
		if is_instance_valid(_toggle) and is_instance_valid(_scroll):
			_toggle.text = "收起" if _scroll.visible else "详情"


func configure(flow: Node, coordinator: Node) -> void:
	_flow = flow
	_coordinator = coordinator
	if not _flow.has_method("local_commodity_display_snapshot") \
			or not _coordinator.has_method("warehouse_practice_readonly_context"):
		hide()
		return
	if not _flow.is_connected("projection_changed", _on_projection_changed):
		_flow.connect("projection_changed", _on_projection_changed)
	_timer.start()
	call_deferred("_refresh_once")


func _practice_active() -> bool:
	if not is_instance_valid(_coordinator):
		return false
	var value: Variant = _coordinator.call("warehouse_practice_readonly_context")
	return value is Dictionary and value.get("chapter_id") == CHAPTER_ID \
		and value.get("variant_id") == VARIANT_ID


func _on_projection_changed(snapshot: Dictionary) -> void:
	# Capture the first actual publication only; never refresh a tree per event.
	if not _baseline.is_empty() or not _practice_active():
		return
	var economy: Variant = snapshot.get("commodity_economy")
	if not economy is Dictionary:
		return
	var view := {
		"accepted": true, "schema": "v076.local_commodity_display.v1",
		"viewer_id": snapshot.get("viewer_id"), "match_id": snapshot.get("match_id"),
		"session_id": economy.get("session_id"), "commodity_economy": economy,
	}
	var summary := _summarize(view)
	if summary.get("available") == true:
		_record_baseline(summary)
		# The first authoritative publication is already a complete own DTO.
		# Display it while the normal low-frequency reader waits for pending work.
		_current = summary
		_render(summary)


func _refresh_once() -> void:
	if not _practice_active():
		hide()
		_timer.stop()
		return
	show()
	var view: Variant = _flow.call("local_commodity_display_snapshot")
	if not view is Dictionary:
		_hint.text = "等待本轮真实商品结算。"
		return
	var summary := _summarize(view)
	if summary.get("available") != true:
		_hint.text = "等待本轮真实商品结算，保留上次显示。"
		return
	if not _baseline.is_empty() and _baseline.get("session_id") != summary.session_id:
		_baseline = {}
		_previous = {}
	_record_baseline(summary)
	_update_observed_rate(summary)
	_current = summary
	_render(summary)


func _summarize(display: Dictionary) -> Dictionary:
	var economy: Variant = display.get("commodity_economy")
	var viewer: Variant = display.get("viewer_id")
	if display.get("accepted") != true or display.get("schema") != "v076.local_commodity_display.v1" \
			or not viewer is String or viewer.is_empty() or not economy is Dictionary \
			or economy.get("accepted") != true or economy.get("owner_id") != viewer \
			or not display.get("session_id") is String or display.get("session_id").is_empty() \
			or economy.get("session_id") != display.get("session_id") \
			or economy.get("economic_policy") != "commodity_chain_candidate_v1" \
			or economy.get("profile_id") != "commodity_chain_candidate_v1" \
			or typeof(economy.get("world_tick")) != TYPE_INT or int(economy.world_tick) < 0:
		return {"available": false}
	var installations: Variant = economy.get("installations")
	var stocks: Variant = economy.get("stocks")
	var facilities: Variant = economy.get("facility_status_by_id")
	var gdp: Variant = economy.get("gdp_totals_milli")
	if not installations is Array or installations.size() > MAX_INSTALLATIONS \
			or not stocks is Array or stocks.size() > MAX_STOCKS \
			or not facilities is Dictionary or facilities.size() > MAX_FACILITY_SUMMARIES \
			or not gdp is Dictionary or typeof(gdp.get(COLOR_ID)) != TYPE_INT:
		return {"available": false}
	var inventory: Variant = economy.get("inventory")
	if not inventory is Dictionary or inventory.get("accepted") != true \
			or inventory.get("owner_id") != viewer or not inventory.get("cards") is Array \
			or inventory.cards.size() > 5:
		return {"available": false}
	var held_product_cards := 0
	var locked_product_cards := 0
	for card in inventory.cards:
		if not card is Dictionary or card.get("owner_player_id") != viewer \
				or typeof(card.get("locked")) != TYPE_BOOL:
			return {"available": false}
		if card.get("commodity_id") != PRODUCT_ID:
			continue
		if card.locked:
			locked_product_cards += 1
		else:
			held_product_cards += 1
	var production := 0
	var own_demand := 0
	for row in installations:
		if not row is Dictionary or row.get("owner_id") != viewer:
			return {"available": false}
		if row.get("product_id") != PRODUCT_ID or row.get("status") != "active":
			continue
		if typeof(row.get("level")) != TYPE_INT or int(row.level) < 1 or int(row.level) > 3:
			return {"available": false}
		if row.get("mode") == "production":
			production += int(row.level)
		elif row.get("mode") == "demand":
			own_demand += int(row.level)
	var warehouses: Dictionary = {}
	var capacity := 0.0
	var ingress_per_minute := 0.0
	var egress_per_minute := 0.0
	var warehouse_total_available := 0.0
	for value in facilities.values():
		if not value is Dictionary or value.get("owner_id") != viewer:
			return {"available": false}
		if value.get("facility_type") != "warehouse" or value.get("primary_color") != COLOR_ID:
			continue
		for field in ["capacity_quanta", "quantity_scale", "ticks_per_minute", "ingress_rate_numerator",
				"egress_rate_numerator", "rate_denominator", "stock_available_quanta"]:
			if typeof(value.get(field)) != TYPE_INT or int(value[field]) < 0:
				return {"available": false}
		if int(value.quantity_scale) <= 0 or int(value.rate_denominator) <= 0:
			return {"available": false}
		warehouses[str(value.get("facility_id", ""))] = true
		var scale := float(value.quantity_scale)
		var denominator := float(value.rate_denominator)
		capacity += float(value.capacity_quanta) / scale
		warehouse_total_available += float(value.stock_available_quanta) / scale
		ingress_per_minute += float(value.ingress_rate_numerator) * float(value.ticks_per_minute) / (denominator * scale)
		egress_per_minute += float(value.egress_rate_numerator) * float(value.ticks_per_minute) / (denominator * scale)
	var produced := 0
	var factory_stock := 0
	var warehouse_sold := 0
	var warehouse_product_available := 0
	for row in stocks:
		if not row is Dictionary or row.get("owner_id") != viewer:
			return {"available": false}
		if row.get("product_id") != PRODUCT_ID:
			continue
		for field in ["produced_quanta", "available_quanta", "sold_quanta"]:
			if typeof(row.get(field)) != TYPE_INT or int(row[field]) < 0:
				return {"available": false}
		produced += int(row.produced_quanta)
		if warehouses.has(str(row.get("facility_id", ""))):
			warehouse_sold += int(row.sold_quanta)
			warehouse_product_available += int(row.available_quanta)
		else:
			factory_stock += int(row.available_quanta)
	return {
		"available": true, "candidate": true,
		"session_id": display.session_id, "match_id": display.get("match_id"),
		"world_tick": int(economy.world_tick), "product_id": PRODUCT_ID,
		"nominal_production_units_per_second": production,
		"own_nominal_demand_units_per_second": own_demand,
		"global_or_rival_demand_observed": false,
		"produced_quanta": produced, "factory_stock_units": factory_stock / QUANTITY_SCALE,
		"warehouse_count": warehouses.size(), "warehouse_stock_units": warehouse_product_available / QUANTITY_SCALE,
		"warehouse_total_stock_units": warehouse_total_available,
		"held_product_cards": held_product_cards, "locked_product_cards": locked_product_cards,
		"warehouse_capacity_units": capacity, "ingress_units_per_minute": ingress_per_minute,
		"egress_units_per_minute": egress_per_minute,
		"warehouse_sold_units": warehouse_sold / QUANTITY_SCALE,
		"sale_gdp_units": float(gdp[COLOR_ID]) / QUANTITY_SCALE,
		"authority_or_save_writes": false,
	}


func _record_baseline(summary: Dictionary) -> void:
	if not _baseline.is_empty():
		return
	_baseline = summary.duplicate(true)
	_baseline["first_actual_publication_world_tick"] = summary.world_tick
	_baseline["exact_tick_zero_observed"] = summary.world_tick == 0
	# A later first display is recorded honestly; never reset assets/world to match.


func _update_observed_rate(summary: Dictionary) -> void:
	summary["observed_production_rate_known"] = false
	if not _previous.is_empty() and _previous.get("session_id") == summary.session_id:
		var ticks: int = int(summary.world_tick) - int(_previous.world_tick)
		var quanta: int = int(summary.produced_quanta) - int(_previous.produced_quanta)
		if ticks > 0 and quanta >= 0:
			summary["observed_production_rate_known"] = true
			summary["observed_production_units_per_second"] = quanta * TICKS_PER_SECOND / (QUANTITY_SCALE * ticks)
	_previous = {"session_id": summary.session_id, "world_tick": summary.world_tick,
		"produced_quanta": summary.produced_quanta}


func _render(summary: Dictionary) -> void:
	var actual := "%.2f" % float(summary.observed_production_units_per_second) \
		if summary.get("observed_production_rate_known") == true else tr("待测")
	_numbers.text = "\n".join([
		tr("实际生产 %s/s · 配置 %d/s") % [actual, summary.nominal_production_units_per_second],
		tr("本方需求 %d/s（不含对手）") % [summary.own_nominal_demand_units_per_second],
		tr("手中同款 %d 张 · 已锁定 %d 张") % [summary.held_product_cards, summary.locked_product_cards],
		tr("工厂 %.2f · 同款仓存 %.2f") % [summary.factory_stock_units, summary.warehouse_stock_units],
		tr("共享仓占用 %.2f/%.2f") % [summary.warehouse_total_stock_units, summary.warehouse_capacity_units],
		tr("进/出 %.1f/%.1f 单位/分") % [summary.ingress_units_per_minute, summary.egress_units_per_minute],
		tr("仓库已售 %.2f · 本方商品GDP %.2f") % [summary.warehouse_sold_units, summary.sale_gdp_units],
	])
	if int(summary.nominal_production_units_per_second) == 0:
		_hint.text = "选择同款商品，装进工厂作生产或市场作需求；也可以暂留手中。"
	elif int(summary.held_product_cards) > 0:
		_hint.text = "现在装需求可尽早销售；暂留商品会减少当前需求，但留有后续安排。建仓还需现金、资产和抽牌时间，未必更划算。"
	elif float(summary.warehouse_sold_units) > 0.0:
		_hint.text = "仓库已按真实需求自动售出。比较实际销售、剩余库存与建仓投入；剩余货物还不是GDP。"
	elif float(summary.warehouse_stock_units) > 0.0:
		_hint.text = "同款余货已入仓，之后按真实需求与吞吐自动出货。后续取得同款商品可补需求，也可继续观察。"
	elif int(summary.warehouse_count) == 0:
		_hint.text = "可直接增加需求，或花费建仓缓冲余货。保持相同开局重试另一策略，比较机会成本。"
	else:
		_hint.text = "仓库暂为空：先检查生产、需求与实际流量，再决定如何安装商品。"

func _toggle_details() -> void:
	_scroll.visible = not _scroll.visible
	_toggle.text = "收起" if _scroll.visible else "详情"

func readonly_practice_snapshot() -> Dictionary:
	# Fixed local presentation output for the real-Main observer; no full audit.
	return {"schema": "v076.warehouse_practice_readonly.v1",
		"candidate": true, "available": _current.get("available", false),
		"current": _current.duplicate(true), "first_actual_observation": _baseline.duplicate(true),
		"actual_gui_numbers": _numbers.text if is_node_ready() else "",
		"authority_or_save_writes": false, "gameplay_intents": 0}
