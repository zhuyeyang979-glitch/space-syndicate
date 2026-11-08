extends Control

# Explicit fixture Bench. Formal chapter Main and native costs remain separate.
const Lab := preload("res://scripts/tools/v076_warehouse_supply_demand_lab.gd")
var _labs: Array = []
var _table: RichTextLabel
var _hint: Label
var _buttons: Dictionary = {}
var _ready_for_actions := false

func _ready() -> void:
	var margin := MarginContainer.new()
	margin.name = "BenchMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var box := VBoxContainer.new()
	box.name = "BenchColumn"
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	var title := Label.new()
	title.name = "LabTitle"
	title.text = "供需仓储实验台 · 合成组件候选"
	title.add_theme_font_size_override("font_size", 25)
	box.add_child(title)
	var explanation := Label.new()
	explanation.name = "LabScope"
	explanation.text = "同一深海菌毯商品：初始一份生产、一份需求，可追加第二份生产；90秒后对手增加两份需求。三方案初始库存均为0。\n这里使用合成组件设置，尚未验证正式入口购买和付费升级。标准自由模式不受影响。"
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(explanation)
	var buttons := HBoxContainer.new()
	buttons.name = "TimeControls"
	box.add_child(buttons)
	_add_button(buttons, "reset", "ResetLabButton", "重置实验", _reset)
	_add_button(buttons, "advance_10", "Advance10Button", "推进10秒", _advance.bind(10))
	_add_button(buttons, "advance_30", "Advance30Button", "推进30秒", _advance.bind(30))
	var decisions := HBoxContainer.new()
	decisions.name = "DecisionControls"
	box.add_child(decisions)
	_add_button(decisions, "production", "AddProductionButton", "追加生产（全方案）", _add_production)
	_add_button(decisions, "hold", "HoldStockButton", "主动仓：保留库存", _choose_mode.bind("hold"))
	_add_button(decisions, "release", "ReleaseStockButton", "主动仓：按需释放", _choose_mode.bind("automatic"))
	_add_button(decisions, "expand", "ExpandWarehouseButton", "主动仓：L2物理对照", _expand)
	_hint = Label.new()
	_hint.name = "ActionFeedback"
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_hint)
	_table = RichTextLabel.new()
	_table.name = "SupplyDemandStockTable"
	_table.bbcode_enabled = false
	_table.scroll_active = false
	_table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_table.add_theme_font_size_override("normal_font_size", 19)
	box.add_child(_table)
	_reset()

func _add_button(parent: Control, action: String, node_name: String, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.name = node_name
	button.text = caption
	button.pressed.connect(callback)
	parent.add_child(button)
	_buttons[action] = button

func get_action_button(action: String) -> Button:
	return _buttons.get(action) as Button

func fixture_ui_snapshot() -> Dictionary:
	# Detached component observations only; never an arbitrary native viewer port.
	var states: Array = []
	for lab in _labs:
		states.append(lab.observation())
	var controls: Dictionary = {}
	for action in _buttons:
		var button := _buttons[action] as Button
		controls[action] = {"disabled": button.disabled, "caption": button.text, "tooltip": button.tooltip_text}
	return {"scope": "synthetic_component_bench_only", "formal_main": false, "native_costs_paid": false,
		"ready": _ready_for_actions, "states": states, "controls": controls,
		"hint": _hint.text, "readable_table": _table.text}

func _reset() -> void:
	_ready_for_actions = false
	_labs = []
	for setup in [[false, "automatic"], [true, "automatic"], [true, "hold"]]:
		var lab := Lab.new()
		var begun: Dictionary = lab.begin(setup[0], setup[1], 1)
		if not begun.get("accepted", false):
			_hint.text = _reason_in_chinese(str(begun.get("reason_code", "")))
			_refresh()
			return
		_labs.append(lab)
	_ready_for_actions = true
	_hint.text = "仓库L1：容量200，暗面入库和出库各50件/分钟。库存转移不产生GDP，只有实际满足需求的销售才产生GDP。"
	_refresh()

func _advance(seconds: int) -> void:
	if not _ready_for_actions:
		_hint.text = "实验尚未准备完成，请先重置实验。"
		return
	for lab in _labs:
		var result: Dictionary = lab.advance_seconds(seconds)
		if not result.get("accepted", false):
			_hint.text = _reason_in_chinese(str(result.get("reason_code", "")))
			_ready_for_actions = false
			_refresh()
			return
	_hint.text = "已推进%d秒。90秒后对手新增两份同商品需求；过去未满足的需求不会补算。" % seconds
	_refresh()

func _add_production() -> void:
	if not _ready_for_actions:
		_hint.text = "实验尚未准备完成，请先重置实验。"
		return
	for lab in _labs:
		var result: Dictionary = lab.add_second_production(Lab.SELLER)
		if not result.get("accepted", false):
			_hint.text = _reason_in_chinese(str(result.get("reason_code", "")))
			_refresh()
			return
	_hint.text = "第二份生产已安装。该商品卡不能同时用作需求或留作合成；三个方案同步追加，以保留同起点对照。"
	_refresh()

func _choose_mode(mode: String) -> void:
	if not _ready_for_actions or _labs.size() != 3:
		_hint.text = "实验尚未准备完成，请先重置实验。"
		return
	var result: Dictionary = _labs[2].set_release_mode(Lab.SELLER, mode)
	if result.get("accepted", false):
		_hint.text = "主动仓已%s。库存不产生GDP；放弃的需求不补算，也不会凭空增加商品。" % ("保留库存" if mode == "hold" else "按需释放")
	else:
		_hint.text = _reason_in_chinese(str(result.get("reason_code", "")))
	_refresh()

func _expand() -> void:
	if not _ready_for_actions or _labs.size() != 3:
		_hint.text = "实验尚未准备完成，请先重置实验。"
		return
	var result: Dictionary = _labs[2].expand_to_rank_two(Lab.SELLER)
	if result.get("accepted", false):
		_hint.text = "L2物理对照：容量400，暗面入库和出库各100件/分钟。正式升级仍须购买、抽回、锁定升级并支付2生命资产；这里尚未验证付费。"
	else:
		_hint.text = _reason_in_chinese(str(result.get("reason_code", "")))
	_refresh()

func _reason_in_chinese(reason: String) -> String:
	match reason:
		"second_production_requires_own_uninstalled_fixture_card":
			return "第二份生产已安装，不能重复使用同一张商品卡。请重置实验后重新选择。"
		"expansion_requires_own_l1_lab_warehouse":
			return "主动仓已为L2，本实验只比较L1与L2，不能重复扩建。"
		"release_requires_own_lab_warehouse_and_known_policy", "release_mode_unknown":
			return "只能为自己的主动仓选择保留库存或按需释放。"
		"laboratory_clock_request_invalid":
			return "实验最多推进到300秒，本次推进会超出范围。请重置实验后重试。"
		"actual_card_catalog_unreadable", "actual_card_catalog_shape_invalid", "actual_card_rank_not_exact_one", "actual_teaching_sku_missing":
			return "教学商品资料未能完整读取，实验没有开始。请重新打开实验台。"
		"commodity_or_facility_not_available", "install_requires_owned_same_color_factory_or_market":
			return "没有可安装的商品卡或自有同色设施，本次没有完成安装。"
		"invalid_native_facility_facts", "invalid_native_warehouse_buffer_facts", "invalid_explicit_route_facts":
			return "设施或运输资料未能校验，实验未完成本次操作。请重置实验。"
		_:
			return "本次操作未完成，请重置实验后重试。"

func _set_button_state(action: String, disabled: bool, reason: String, help: String) -> void:
	var button := get_action_button(action)
	button.disabled = disabled
	button.tooltip_text = reason if disabled else help

func _sync_buttons() -> void:
	_set_button_state("reset", false, "", "重建三个相同起点的实验，清除库存、需求响应、扩建与策略记录。")
	if not _ready_for_actions or _labs.size() != 3:
		for action in ["advance_10", "advance_30", "production", "hold", "release", "expand"]:
			_set_button_state(action, true, "实验尚未准备完成，请先重置实验。", "")
		return
	var current: Dictionary = _labs[2].observation()
	var second := int(current.get("second", 0))
	var production_added := true
	for lab in _labs:
		production_added = production_added and int(lab.observation().get("potential_supply_units_per_second", 0)) == 2
	_set_button_state("advance_10", second + 10 > 300, "再推进10秒会超过实验上限300秒，请重置。", "让三个方案同时推进10秒，查看真实库存与需求结果。")
	_set_button_state("advance_30", second + 30 > 300, "再推进30秒会超过实验上限300秒，请重置。", "让三个方案同时推进30秒；90秒后对手增加两份需求。")
	_set_button_state("production", production_added, "第二份生产已安装；同一张商品卡不能重复安装。", "把下一张同商品卡安装为生产；它不能再用作需求或合成。")
	_set_button_state("hold", current.get("release_mode") == "hold", "主动仓已经保留库存；需要销售时请选择按需释放。", "保留主动仓库存，牺牲当前可成交的需求，留待以后释放。")
	_set_button_state("release", current.get("release_mode") == "automatic", "主动仓已经按需释放；每次仍受真实库存与出库吞吐限制。", "只向同商品实际需求释放库存，不足部分不会凭空补货。")
	_set_button_state("expand", int(current.get("warehouse_rank", 0)) >= 2, "主动仓已为L2，本实验不再重复扩建。", "比较L2的容量与吞吐；这里只作物理对照，尚未验证正式付费升级。")

func _refresh() -> void:
	var text := ""
	for index in range(_labs.size()):
		var row: Dictionary = _labs[index].observation()
		text += "%s · %d秒 · 供给上限%d/秒 / 需求%d/秒\n" % [["无仓库", "自动仓库", "主动保留/释放仓库"][index], row.second, row.potential_supply_units_per_second, row.demand_units_per_second]
		text += "工厂库存 %.3f · 仓库库存 %.3f / %.0f · 出库上限 %d/分钟 · %s\n" % [row.factory_stock_quanta / 1000.0, row.warehouse_stock_quanta / 1000.0, row.warehouse_capacity_quanta / 1000.0, row.warehouse_egress_units_per_minute, "保留" if row.release_mode == "hold" else ("无仓库" if row.release_mode == "absent" else "按需释放")]
		text += "累计售出 %.3f · 未满足需求 %.3f · 累计GDP %.3f · 最近60秒完成GDP %.3f\n\n" % [row.sold_quanta / 1000.0, row.unmet_demand_quanta / 1000.0, row.cumulative_gdp_milli / 1000.0, row.completed_gdp_last_60s_milli / 1000.0]
	_table.text = text
	_sync_buttons()