extends PanelContainer
class_name V074VirtualizedTargetRail

signal region_popup_requested(dto: Dictionary)
signal target_binding_requested(binding: Dictionary)
signal typed_feedback_requested(reason_code: String)
signal collapsed_changed(collapsed: bool)
signal filtered_count_changed(count: int)

const Adapter := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const PopupDto := preload("res://scripts/v074/player/v074_region_popup_dto_v1.gd")
const TargetBinding := preload("res://scripts/v074/player/v074_map_target_binding_v1.gd")

const V074_READ_FLOW_PATH := "res://scripts/v074_runtime/v074_application_flow.gd"
const V075_READ_FLOW_PATH := "res://scripts/v075_runtime/v075_application_flow.gd"
const ROW_POOL_SIZE := 10
const ROW_HEIGHT := 38.0
const ROW_SEPARATION := 4.0
const ROW_STRIDE := ROW_HEIGHT + ROW_SEPARATION

@onready var _toggle_button: Button = %ToggleButton
@onready var _title_label: Label = %TitleLabel
@onready var _count_label: Label = %CountLabel
@onready var _body: VBoxContainer = %Body
@onready var _search_input: LineEdit = %SearchInput
@onready var _scroll: ScrollContainer = %TargetScroll
@onready var _top_spacer: Control = %TopSpacer
@onready var _rows: VBoxContainer = %Rows
@onready var _bottom_spacer: Control = %BottomSpacer
@onready var _empty_label: Label = %EmptyLabel

var search_shortcut_allowed: Callable

var _read_source: Node = null
var _read_identity: Dictionary = {}
var _bound_read_model := false
var _validated_source_bind_count := 0
var _ordinary_validation_count := 0
var _projection: Dictionary = {}
var _region_popups: Dictionary = {}
var _all_entries: Array = []
var _filtered_entries: Array = []
var _row_pool: Array[Button] = []
var _selected_card_instance_id := ""
var _collapsed := true
var _focus_index := -1
var _window_start := 0
var _window_end := 0
var _refresh_count := 0
var _scroll_refresh_count := 0
var _activation_count := 0
var _last_region_popup_id := ""
var _last_binding_fingerprint := ""
var _last_reason_code := "rail_unbound"
var _expanded_height := 250.0


func _ready() -> void:
	_polish_rail_chrome()
	_toggle_button.pressed.connect(func() -> void:
		set_collapsed(not _collapsed)
	)
	# A guarded target request can leave focus in this field for a second Return.
	_search_input.keep_editing_on_text_submit = true
	_search_input.text_changed.connect(func(_value: String) -> void:
		_apply_filter()
	)
	_search_input.text_submitted.connect(func(_value: String) -> void:
		if not _filtered_entries.is_empty():
			_focus_index = maxi(0, _focus_index)
			_activate_filtered_index(_focus_index)
	)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void:
		_scroll_refresh_count += 1
		_refresh_window()
	)
	resized.connect(_refresh_window)
	_build_row_pool()
	set_collapsed(true)
	_apply_filter()


func _polish_rail_chrome() -> void:
	var shell := StyleBoxFlat.new()
	shell.bg_color = Color("#081322", 0.96)
	shell.border_color = Color("#38bdf8", 0.72)
	shell.set_border_width_all(1)
	shell.set_corner_radius_all(8)
	shell.content_margin_left = 10.0
	shell.content_margin_right = 10.0
	shell.content_margin_top = 8.0
	shell.content_margin_bottom = 8.0
	add_theme_stylebox_override("panel", shell)
	if _toggle_button != null:
		var tb := StyleBoxFlat.new()
		tb.bg_color = Color("#0f1c2e")
		tb.border_color = Color("#334155")
		tb.set_border_width_all(1)
		tb.set_corner_radius_all(5)
		tb.content_margin_left = 8.0
		tb.content_margin_right = 8.0
		tb.content_margin_top = 2.0
		tb.content_margin_bottom = 2.0
		var tbh := tb.duplicate() as StyleBoxFlat
		tbh.border_color = Color("#38bdf8")
		_toggle_button.add_theme_stylebox_override("normal", tb)
		_toggle_button.add_theme_stylebox_override("hover", tbh)
		_toggle_button.add_theme_stylebox_override("focus", tbh)
	if _search_input != null:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#0c1829")
		sb.border_color = Color("#334155")
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 8.0
		sb.content_margin_right = 8.0
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 4.0
		var sbf := sb.duplicate() as StyleBoxFlat
		sbf.border_color = Color("#38bdf8")
		_search_input.add_theme_stylebox_override("normal", sb)
		_search_input.add_theme_stylebox_override("focus", sbf)


static func _authorized_flow_script(script: Script) -> bool:
	if script == null:
		return false
	# Resolve only the attached producer's known script. The path is a
	# filter; authorization still requires the canonical Script object.
	match script.resource_path:
		V074_READ_FLOW_PATH:
			return script == load(V074_READ_FLOW_PATH)
		V075_READ_FLOW_PATH:
			return script == load(V075_READ_FLOW_PATH)
	return false


func bind_application_read_source(flow: Node) -> bool:
	if not is_instance_valid(flow) or not _authorized_flow_script(flow.get_script() as Script):
		return false
	if _read_source != null and is_instance_valid(_read_source):
		return _read_source == flow
	_read_source = flow
	return true


func bind_from_read_source(identity: Dictionary, selected_card_instance_id: String) -> bool:
	if not is_instance_valid(_read_source) or not _authorized_flow_script(_read_source.get_script() as Script):
		return false
	var model: Dictionary = _read_source.call("read_local_target_rail_model", identity, selected_card_instance_id) as Dictionary
	if model.is_empty() or not (model.get("identity") is Dictionary) or (model.get("identity") as Dictionary) != identity or not (model.get("entries") is Array) or not (model.get("region_popups") is Dictionary):
		return false
	_read_identity = identity.duplicate(true)
	_bound_read_model = true
	_selected_card_instance_id = selected_card_instance_id
	_projection = {"region_count": int(model.get("region_count", 0))}
	_region_popups = model.get("region_popups") as Dictionary
	_all_entries = model.get("entries") as Array
	_validated_source_bind_count += 1
	_apply_filter()
	_last_reason_code = "projection_bound"
	return true


func bind_projection(dto: Dictionary) -> bool:
	_bound_read_model = false
	_read_identity = {}
	_ordinary_validation_count += 1
	var report := Adapter.validation_report(dto)
	if not bool(report.get("valid", false)):
		_projection = {}
		_region_popups = {}
		_all_entries = []
		_last_reason_code = str(report.get("reason_code", "projection_invalid"))
		_apply_filter()
		return false
	_projection = dto.duplicate(true)
	_region_popups = (
		dto.get("region_popup_by_id", {}) as Dictionary
	).duplicate(true)
	_rebuild_source_entries()
	_last_reason_code = "projection_bound"
	return true


func set_selected_card(card_instance_id: String) -> void:
	if card_instance_id == _selected_card_instance_id:
		return
	_selected_card_instance_id = card_instance_id
	_rebuild_source_entries()


func selected_card_instance_id() -> String:
	return _selected_card_instance_id


func set_expanded_height(value: float) -> void:
	_expanded_height = clampf(value, 180.0, 250.0)
	_scroll.custom_minimum_size.y = maxf(100.0, _expanded_height - 80.0)
	if not _collapsed:
		custom_minimum_size.y = _expanded_height


func set_collapsed(value: bool) -> void:
	_collapsed = value
	_body.visible = not value
	_toggle_button.text = ">" if value else "v"
	_refresh_rail_copy()
	custom_minimum_size.y = 36.0 if value else _expanded_height
	collapsed_changed.emit(value)
	if not value:
		call_deferred("_refresh_window")


func is_collapsed() -> bool:
	return _collapsed


func set_search_text(value: String) -> void:
	_search_input.text = value
	_search_input.caret_column = value.length()
	_apply_filter()


func focus_search() -> void:
	visible = true
	if _collapsed:
		set_collapsed(false)
	_search_input.grab_focus()


func restore_public_region_focus(region_id: String) -> void:
	if not is_visible_in_tree() or _collapsed:
		return
	for button in _row_pool:
		var index := int(button.get_meta("entry_index", -1))
		if not button.visible or index < 0 or index >= _filtered_entries.size():
			continue
		var entry := _filtered_entries[index] as Dictionary
		if entry.get("entry_kind") == "region_popup" and entry.get("region_id") == region_id:
			button.grab_focus()
			return
	_search_input.grab_focus()


func filtered_entry_count() -> int:
	return _filtered_entries.size()


func rendered_entry_count() -> int:
	var count := 0
	for button in _row_pool:
		if button.visible:
			count += 1
	return count


func debug_snapshot() -> Dictionary:
	return {
		"schema": "V074VirtualizedTargetRailDebugV1",
		"projection_bound": not _projection.is_empty(),
		"validated_source_bind_count": _validated_source_bind_count,
		"ordinary_validation_count": _ordinary_validation_count,
		"bound_validated_read_model": _bound_read_model,
		"region_count": int(_projection.get("region_count", 0)),
		"selected_card_instance_id": _selected_card_instance_id,
		"collapsed": _collapsed,
		"expanded_height": _expanded_height,
		"searchable": true,
		"collapsible": true,
		"virtualized": true,
		"secondary_to_globe": true,
		"planet_primary_target_selection_surface": true,
		"target_rail_primary_surface": false,
		"total_entry_count": _all_entries.size(),
		"filtered_entry_count": _filtered_entries.size(),
		"rendered_row_count": rendered_entry_count(),
		"row_pool_size": _row_pool.size(),
		"permanent_entry_button_count": _row_pool.size(),
		"window_start": _window_start,
		"window_end": _window_end,
		"refresh_count": _refresh_count,
		"scroll_refresh_count": _scroll_refresh_count,
		"activation_count": _activation_count,
		"last_region_popup_id": _last_region_popup_id,
		"last_binding_fingerprint": _last_binding_fingerprint,
		"last_reason_code": _last_reason_code,
		"runtime_owner_dependency_count": 0,
		"gameplay_mutation_count": 0,
		"rng_draw_count": 0,
		"header_width_consumption": 0,
	}


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.ctrl_pressed and key_event.keycode == KEY_F:
		if search_shortcut_allowed.is_valid() and not search_shortcut_allowed.call():
			return
		focus_search()
		get_viewport().set_input_as_handled()
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus == null or not (focus == self or is_ancestor_of(focus)):
		return
	match key_event.keycode:
		KEY_DOWN:
			_move_focus(1)
			get_viewport().set_input_as_handled()
		KEY_UP:
			_move_focus(-1)
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			# The focused button activates on release; the search field submits
			# its own text. Neither needs a second activation on key-down here.
			if focus is BaseButton or focus is LineEdit:
				return
			if _focus_index >= 0:
				_activate_filtered_index(_focus_index)
				get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			set_collapsed(true)
			get_viewport().set_input_as_handled()


func _build_row_pool() -> void:
	for index in range(ROW_POOL_SIZE):
		var button := Button.new()
		button.name = "VirtualTargetRow%02d" % index
		button.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_ALL
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.visible = false
		button.pressed.connect(_on_pool_button_pressed.bind(button))
		button.focus_entered.connect(_on_pool_button_focus_entered.bind(button))
		_rows.add_child(button)
		_row_pool.append(button)


func _rebuild_source_entries() -> void:
	if _bound_read_model:
		if bind_from_read_source(_read_identity, _selected_card_instance_id):
			return
		# An expired source is not a license to reuse stale selected targets.
		_bound_read_model = false
		_read_identity = {}
		_projection = {}
		_region_popups = {}
		_all_entries = []
		_apply_filter()
		return
	if _projection.is_empty():
		_all_entries = []
	elif _selected_card_instance_id.is_empty():
		_all_entries = (
			_projection.get("target_rail_region_entries", []) as Array
		).duplicate(true)
	else:
		_all_entries = []
		for value in _projection.get("target_rail_target_entries", []) as Array:
			var entry := value as Dictionary
			if str(entry.get("card_instance_id", "")) == _selected_card_instance_id:
				_all_entries.append(entry.duplicate(true))
	_apply_filter()


func _apply_filter() -> void:
	var previous_count := _filtered_entries.size()
	_filtered_entries = []
	var query := _search_input.text.strip_edges().to_lower() if is_instance_valid(_search_input) else ""
	var number := _region_number(query, true)
	for value in _all_entries:
		var entry := value as Dictionary
		if not number.is_empty():
			var name_text := str(entry.get("display_name", ""))
			var entry_number := _region_number(name_text)
			if entry_number.is_empty():
				if not safe_public_name(name_text) or not name_text.to_lower().contains(query):
					continue
			elif number.to_int() != entry_number.to_int():
				continue
		elif not query.is_empty() and not str(entry.get("search_text", "")).to_lower().contains(query) and not _entry_label(entry).to_lower().contains(query):
			continue
		_filtered_entries.append(entry.duplicate(true))
	_focus_index = 0 if not _filtered_entries.is_empty() else -1
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = 0
	_count_label.text = "%d" % _filtered_entries.size()
	_empty_label.visible = _filtered_entries.is_empty()
	_last_reason_code = "filter_applied"
	_refresh_window()
	if previous_count != _filtered_entries.size():
		filtered_count_changed.emit(_filtered_entries.size())


func _refresh_window() -> void:
	if not is_instance_valid(_scroll) or _row_pool.is_empty():
		return
	var visible_rows := clampi(
		int(ceil(maxf(_scroll.size.y, ROW_HEIGHT) / ROW_STRIDE)) + 2,
		4,
		ROW_POOL_SIZE
	)
	var first := maxi(0, int(floor(float(_scroll.scroll_vertical) / ROW_STRIDE)) - 1)
	var maximum_first := maxi(0, _filtered_entries.size() - visible_rows)
	first = mini(first, maximum_first)
	var last := mini(_filtered_entries.size(), first + visible_rows)
	_window_start = first
	_window_end = last
	_top_spacer.custom_minimum_size.y = float(first) * ROW_STRIDE
	_bottom_spacer.custom_minimum_size.y = float(_filtered_entries.size() - last) * ROW_STRIDE
	for pool_index in range(_row_pool.size()):
		var button := _row_pool[pool_index]
		var entry_index := first + pool_index
		if entry_index >= last:
			button.visible = false
			button.set_meta("entry_index", -1)
			continue
		var entry := _filtered_entries[entry_index] as Dictionary
		button.visible = true
		button.set_meta("entry_index", entry_index)
		button.text = _entry_label(entry)
		button.tooltip_text = _entry_tooltip(entry)
		button.disabled = false
	_refresh_count += 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_rail_copy()
		if _search_input.text.strip_edges().is_empty():
			_refresh_window()
		else:
			_apply_filter()


func _refresh_rail_copy() -> void:
	_toggle_button.tooltip_text = tr("展开区域与合法目标", &"target_rail") if _collapsed else tr("收起目标列表", &"target_rail")
	_title_label.text = tr("目标列表", &"target_rail") if _collapsed else tr("区域与合法目标", &"target_rail")
	_search_input.placeholder_text = tr("搜索地区、地形、设施或产业", &"target_rail")
	_empty_label.text = tr("没有匹配目标", &"target_rail")


static func _region_number(value: String, allow_bare: bool = false) -> String:
	var clean := value.strip_edges().to_lower()
	var digits := clean.trim_prefix("region ").trim_prefix("区域").strip_edges()
	if digits == clean and not allow_bare:
		return ""
	if digits.length() > 4 or not digits.is_valid_int() or (not allow_bare and digits.to_int() == 0) or digits[0] in ["+", "-"]:
		return ""
	return digits


static func region_name(public_name: String) -> String:
	var value := public_name.strip_edges()
	var digits := _region_number(value)
	if not digits.is_empty():
		return TranslationServer.translate("区域 %s", &"target_rail") % digits
	return value if safe_public_name(value) else str(TranslationServer.translate("公开区域", &"target_rail"))


static func safe_public_name(value: String) -> bool:
	if value.is_empty() or value.contains("::") or value.contains("://") or value.contains("[") or value.contains("]") or value.contains("\n") or value.contains("\r"):
		return false
	var lower := value.to_lower()
	for prefix: String in ["region.", "slot.", "card.", "player.", "facility.", "owner.", "track.", "skill.", "monster.", "map.", "resource.", "debug.", "rail.", "action."]:
		if lower.begins_with(prefix):
			return false
	return true


static func terrain_name(terrain: String) -> String:
	var source: String = {"land": "陆地", "ocean": "海洋"}.get(terrain, "未知")
	return TranslationServer.translate(source, &"target_rail")


static func light_name(sunlit: bool) -> String:
	return TranslationServer.translate("向阳" if sunlit else "背阴", &"target_rail")


static func facility_name(facility_type: String) -> String:
	var source: String = {"factory": "工厂", "market": "市场", "warehouse": "仓库"}.get(facility_type, "设施")
	return TranslationServer.translate(source, &"target_rail")


static func industry_name(industry: String) -> String:
	var source: String = {"life": "生命", "energy": "能源", "industry": "工业", "technology": "科技", "commerce": "商业", "shipping": "航运"}.get(industry, "产业")
	return TranslationServer.translate(source, &"target_rail")


static func mode_name(mode: String) -> String:
	var source: String = {"BUILD_NEW": "建造", "UPGRADE_OWN": "升级", "REPAIR_OWN": "维修"}.get(mode, "设施行动")
	return TranslationServer.translate(source, &"target_rail")


func _entry_label(entry: Dictionary) -> String:
	var region := region_name(str(entry.get("display_name", "")))
	if entry.get("entry_kind") == "region_popup":
		return "%s  |  %s  |  %s" % [region, terrain_name(str(entry.get("terrain_class", ""))), light_name(bool(entry.get("sunlit", false)))]
	return "%s  |  %s / %s  |  %s" % [
		region, facility_name(str(entry.get("facility_type", ""))),
		industry_name(str(entry.get("industry_id", ""))), mode_name(str(entry.get("facility_action_mode", ""))),
	]


func _entry_tooltip(entry: Dictionary) -> String:
	if entry.get("entry_kind") == "region_popup":
		return tr("查看区域公开信息；也可直接在星球上选择区域。", &"target_rail")
	return tr("选择此目标，再确认出牌。", &"target_rail")


func _on_pool_button_pressed(button: Button) -> void:
	_activate_filtered_index(int(button.get_meta("entry_index", -1)))


func _on_pool_button_focus_entered(button: Button) -> void:
	_focus_index = int(button.get_meta("entry_index", -1))


func public_region_popup(region_id: String) -> Dictionary:
	var popup := _region_popups.get(region_id, {}) as Dictionary
	if str(popup.get("region_id", "")) != region_id or not bool(PopupDto.validation_report(popup).get("valid", false)):
		return {}
	return popup.duplicate(true)


func _activate_filtered_index(index: int) -> void:
	if index < 0 or index >= _filtered_entries.size():
		_emit_feedback("target_rail_index_invalid")
		return
	var entry := _filtered_entries[index] as Dictionary
	match str(entry.get("entry_kind", "")):
		"region_popup":
			var region_id := str(entry.get("region_id", ""))
			var popup := public_region_popup(region_id)
			if popup.is_empty():
				_emit_feedback("region_popup_invalid")
				return
			_activation_count += 1
			_last_region_popup_id = region_id
			_last_reason_code = "region_popup_requested"
			region_popup_requested.emit(popup)
		"target_binding":
			var binding := entry.get("binding", {}) as Dictionary
			if not bool(TargetBinding.validation_report(binding).get("valid", false)):
				_emit_feedback("target_binding_invalid")
				return
			_activation_count += 1
			_last_binding_fingerprint = str(binding.get("binding_fingerprint", ""))
			_last_reason_code = "target_binding_requested"
			target_binding_requested.emit(binding.duplicate(true))
		_:
			_emit_feedback("target_rail_entry_kind_invalid")


func _move_focus(direction: int) -> void:
	if _filtered_entries.is_empty():
		return
	_focus_index = clampi(_focus_index + direction, 0, _filtered_entries.size() - 1)
	var top := float(_focus_index) * ROW_STRIDE
	var bottom := top + ROW_HEIGHT
	if top < float(_scroll.scroll_vertical):
		_scroll.scroll_vertical = int(top)
	elif bottom > float(_scroll.scroll_vertical) + _scroll.size.y:
		_scroll.scroll_vertical = int(bottom - _scroll.size.y)
	_refresh_window()
	call_deferred("_focus_rendered_index", _focus_index)


func _focus_rendered_index(index: int) -> void:
	for button in _row_pool:
		if button.visible and int(button.get_meta("entry_index", -1)) == index:
			button.grab_focus()
			return


func _emit_feedback(reason_code: String) -> void:
	_last_reason_code = reason_code
	typed_feedback_requested.emit(reason_code)
