extends SceneTree

# Actual editable tool Bench and real Godot GUI events; synthetic component data.
# This is not formal Main, paid upgrades, player Save, dynamic video or human fun.
const BENCH := preload("res://scenes/tools/v076_warehouse_supply_demand_bench.tscn")
const SIZES := [Vector2i(1280, 800), Vector2i(1600, 960)]
const ACTIONS := ["reset", "advance_10", "advance_30", "production", "hold", "release", "expand"]
const SOURCE_BINDINGS := {
	"res://scripts/tools/v076_warehouse_supply_demand_bench.gd": "3AA1655200CFBA944473BB8C0E5FB2E0E0187B6C6ABB9A33DAE334F8E3676987",
	"res://scripts/tools/v076_warehouse_supply_demand_lab.gd": "8A918D680D9513D915EEEC23DA294CEAB0BED8F7D3193C849C739234C2B1C263",
	"res://scenes/tools/v076_warehouse_supply_demand_bench.tscn": "BBF6CD6AB12C06A43E599DD42A609396FFD8C9F25EC1D7203FA854DEB1AF9025",
	"res://scripts/v076/economy/v076_commodity_runtime_core.gd": "59ABB89FFFC7F66CD5BA0BEEDC11F4F6E623DC641CB0AEFDB48C9D1E2B3838EF",
}
var checks: int = 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []
var presses: Dictionary = {}
var _bench: Control
var _evidence_root := ""
var _png_path := ""
var _png_bytes := 0
var _can_write_report := false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		_expect(false, "headed Hidden Bench viewport is required; headless is not image evidence")
		_finish()
		return
	_evidence_root = OS.get_environment("V076_WAREHOUSE_UI_EVIDENCE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _evidence_root.is_absolute_path() or not _evidence_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or _evidence_root.simplify_path() != _evidence_root:
		_expect(false, "explicit guarded E evidence destination required")
		_finish()
		return
	_png_path = _evidence_root.path_join("warehouse_component_bench_1280.png")
	if FileAccess.file_exists(_png_path) or FileAccess.file_exists(_evidence_root.path_join("bench_ui_report.json")):
		_expect(false, "fresh evidence destination required; preserve previous evidence")
		_finish()
		return
	if DirAccess.make_dir_recursive_absolute(_evidence_root) not in [OK, ERR_ALREADY_EXISTS]:
		_expect(false, "E evidence directory cannot be created")
		_finish()
		return
	_can_write_report = true
	for path in SOURCE_BINDINGS:
		_expect(_sha256(path) == SOURCE_BINDINGS[path], "actual source bytes bound:" + path)
	if not failures.is_empty():
		_finish()
		return
	for dimensions in SIZES:
		await _run_size(dimensions)
	_finish()

func _run_size(dimensions: Vector2i) -> void:
	root.size = dimensions
	root.content_scale_size = dimensions
	_bench = BENCH.instantiate() as Control
	root.add_child(_bench)
	current_scene = _bench
	await _frames(8)
	presses = {}
	for action in ACTIONS:
		presses[action] = 0
		var button := _button(action)
		_expect(button != null, str(dimensions) + " actual editable Bench button:" + action)
		if button != null:
			button.pressed.connect(_on_pressed.bind(action))
	var initial: Dictionary = _snapshot()
	_expect(initial.get("ready", false) and initial.states.size() == 3, "three real Lab instances initialized")
	_expect(initial.scope == "synthetic_component_bench_only" and not initial.formal_main and not initial.native_costs_paid, "fixture and unpaid cost disclosure remains explicit")
	for state in initial.states:
		_expect(state.second == 0 and state.potential_supply_units_per_second == 1 and state.demand_units_per_second == 1, "same balanced new fixture state")
		_expect(state.factory_stock_quanta == 0 and state.warehouse_stock_quanta == 0 and state.cumulative_gdp_milli == 0 and state.choices.is_empty(), "no stock GDP or action history on reset")
	_expect(_button("hold").disabled and not _button("release").disabled, "initial held policy disables same-mode action only")
	_assert_layout(dimensions, "initial")
	await _click_disabled("hold", "same held policy")
	await _click("production", "real GUI second production")
	for state in _snapshot().states:
		_expect(state.potential_supply_units_per_second == 2, "same real Core second production installation in all strategies")
	_expect(_button("production").disabled and _has_chinese(_button("production").tooltip_text), "duplicate install disabled with Chinese reason")
	await _click_disabled("production", "duplicate production card")
	await _click("release", "real GUI release policy")
	_expect(_snapshot().states[2].release_mode == "automatic" and _button("release").disabled and not _button("hold").disabled, "release updates one active warehouse and same mode is disabled")
	await _click_disabled("release", "same release policy")
	await _click("hold", "real GUI retain stock")
	_expect(_snapshot().states[2].release_mode == "hold" and _button("hold").disabled, "retain policy restored via actual button")
	for unused in range(3):
		await _click("advance_30", "advance real fixture economics 30 seconds")
	for state in _snapshot().states:
		_expect(state.second == 90 and state.demand_units_per_second == 1 and state.cumulative_gdp_milli > 0, "ninety-second surplus phase follows real Core clock")
	await _click("advance_10", "advance across opponent-demand boundary")
	var shortage: Dictionary = _snapshot()
	for state in shortage.states:
		_expect(state.second == 100 and state.demand_units_per_second == 3 and state.potential_supply_units_per_second == 2, "opponent committed two demand installations after ninety seconds")
		_expect(state.stock_conservation_valid and not state.native_purchase_and_asset_payment_executed, "physical ledgers conserved; no paid-upgrade claim")
	_expect(shortage.states[1].warehouse_stock_quanta > 0 and shortage.states[2].warehouse_stock_quanta > 0, "real overproduction is visible as warehouse inventory")
	_assert_layout(dimensions, "opponent_demand_and_inventory")
	if dimensions == Vector2i(1280, 800):
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		_expect(image != null and image.get_size() == dimensions, "actual viewport image dimensions")
		if image != null:
			var encoded: PackedByteArray = image.save_png_to_buffer()
			_png_bytes = encoded.size()
			_expect(_png_bytes > 0 and _png_bytes <= 2097152, "single PNG at most two MiB before disk write; no video claim")
			if _png_bytes > 0 and _png_bytes <= 2097152:
				var png_file := FileAccess.open(_png_path, FileAccess.WRITE)
				_expect(png_file != null, "one actual component viewport PNG opens only on E")
				if png_file != null:
					png_file.store_buffer(encoded)
					_expect(png_file.get_error() == OK, "actual viewport PNG write completed")
					png_file.close()
					_expect(FileAccess.get_file_as_bytes(_png_path) == encoded, "E PNG bytes match the actual viewport buffer")
	await _click("expand", "actual Bench L2 physical comparison")
	var expanded: Dictionary = _snapshot()
	_expect(expanded.states[2].warehouse_rank == 2 and expanded.states[2].warehouse_capacity_quanta == 400000 and expanded.states[2].warehouse_egress_units_per_minute == 100, "canonical rank-two physical profile visible")
	_expect(_button("expand").disabled and _has_chinese(_button("expand").tooltip_text), "duplicate expansion disabled with concrete Chinese reason")
	_expect(expanded.hint.contains("尚未验证付费"), "physical expansion does not masquerade as paid upgrade")
	await _click_disabled("expand", "duplicate L2 physical expansion")
	_assert_layout(dimensions, "expanded")
	await _click("reset", "actual Bench new comparison/reset")
	var reset: Dictionary = _snapshot()
	for state in reset.states:
		_expect(state.second == 0 and state.demand_units_per_second == 1 and state.potential_supply_units_per_second == 1, "reset removes opponent response and added production")
		_expect(state.factory_stock_quanta == 0 and state.warehouse_stock_quanta == 0 and state.cumulative_gdp_milli == 0 and state.completed_gdp_last_60s_milli == 0 and state.choices.is_empty(), "reset leaves no inventory GDP mode-choice or expansion history")
	_expect(reset.states[2].warehouse_rank == 1 and reset.states[2].release_mode == "hold", "reset returns own warehouse to L1 held opening")
	_expect(not _button("production").disabled and not _button("expand").disabled and not _button("release").disabled and _button("hold").disabled, "reset reconstructs legal disabled-state feedback")
	_assert_layout(dimensions, "reset")
	rows.append({"dimensions": str(dimensions), "initial": initial, "shortage": shortage, "expanded": expanded, "reset": reset, "actual_button_pressed_counts": presses.duplicate(true)})
	_bench.queue_free()
	_bench = null
	await _frames(3)

func _assert_layout(dimensions: Vector2i, phase: String) -> void:
	var viewport := Rect2(Vector2.ZERO, Vector2(dimensions))
	var rectangles: Array[Rect2] = []
	for action in ACTIONS:
		var button := _button(action)
		if button == null:
			continue
		var rect := button.get_global_rect()
		_expect(button.is_visible_in_tree() and rect.size.x > 0 and rect.size.y >= 24 and viewport.encloses(rect), str(dimensions) + ":" + phase + ": actual button stays within viewport:" + action)
		for other in rectangles:
			_expect(not rect.intersects(other), "actual button hit areas do not overlap")
		rectangles.append(rect)
		var font: Font = button.get_theme_font("font")
		var needed := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
		_expect(needed <= button.size.x, "full button caption fits:" + action)
		_expect(_has_chinese(button.tooltip_text), "every enabled/disabled action has readable Chinese help:" + action)
	var table := _bench.find_child("SupplyDemandStockTable", true, false) as RichTextLabel
	var hint := _bench.find_child("ActionFeedback", true, false) as Label
	var title := _bench.find_child("LabTitle", true, false) as Label
	var scope := _bench.find_child("LabScope", true, false) as Label
	for control in [table, hint, title, scope]:
		_expect(control != null and control.is_visible_in_tree() and viewport.encloses(control.get_global_rect()), "key text remains within actual viewport")
	if table != null:
		for phrase in ["供给上限", "需求", "工厂库存", "仓库库存", "出库上限", "未满足需求", "累计GDP", "最近60秒完成GDP"]:
			_expect(table.text.contains(phrase), "key commodity ledger text present:" + phrase)
		_expect(table.get_content_height() <= table.size.y + 1, "all three strategy tables readable without clipped lines")
		_expect(table.get_theme_font_size("normal_font_size") >= 18, "table font retains readable minimum size")
	var snapshot := _snapshot()
	_expect(not _contains_internal_enum(snapshot.hint) and not _contains_internal_enum(snapshot.readable_table), "player-facing feedback contains no naked internal reason enum")
	for action in ACTIONS:
		_expect(not _contains_internal_enum(str(snapshot.controls[action].tooltip)), "tooltip contains no internal enum:" + action)

func _button(action: String) -> Button:
	return _bench.call("get_action_button", action) as Button if _bench != null else null

func _snapshot() -> Dictionary:
	return _bench.call("fixture_ui_snapshot") as Dictionary if _bench != null else {}

func _click(action: String, purpose: String) -> void:
	var button := _button(action)
	if button == null or button.disabled:
		_expect(false, purpose + " requires actual enabled button")
		return
	var before := int(presses.get(action, 0))
	await _pointer_press(button)
	_expect(int(presses.get(action, 0)) == before + 1, purpose + " produces exactly one real pressed signal")

func _click_disabled(action: String, purpose: String) -> void:
	var button := _button(action)
	if button == null:
		_expect(false, purpose + " requires actual disabled button")
		return
	_expect(button.disabled and _has_chinese(button.tooltip_text), purpose + " exposes concrete Chinese disable reason")
	var before: Dictionary = _snapshot()
	var signals_before := int(presses.get(action, 0))
	await _pointer_press(button)
	_expect(int(presses.get(action, 0)) == signals_before, purpose + " cannot emit pressed")
	_expect(var_to_bytes(before.states) == var_to_bytes(_snapshot().states), purpose + " changes no fixture observations")

func _pointer_press(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	Input.parse_input_event(motion)
	await process_frame
	for is_down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = is_down
		Input.parse_input_event(event)
		await process_frame
	await _frames(3)

func _on_pressed(action: String) -> void:
	presses[action] = int(presses.get(action, 0)) + 1

func _contains_internal_enum(value: String) -> bool:
	var pattern := RegEx.new()
	pattern.compile("[A-Za-z][A-Za-z0-9]*(?:_[A-Za-z0-9]+)+")
	return pattern.search(value) != null

func _has_chinese(value: String) -> bool:
	for index in range(value.length()):
		var code := value.unicode_at(index)
		if code >= 19968 and code <= 40959:
			return true
	return false

func _sha256(path: String) -> String:
	var hash := HashingContext.new()
	if hash.start(HashingContext.HASH_SHA256) != OK:
		return ""
	hash.update(FileAccess.get_file_as_bytes(path))
	return hash.finish().hex_encode().to_upper()

func _frames(count: int) -> void:
	for unused in range(count):
		await process_frame

func _expect(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)
		push_error(label)

func _finish() -> void:
	var report := {"status": "PASS" if failures.is_empty() else "FAIL", "checks": checks, "failures": failures,
		"scope": "actual_tool_Bench_GUI_synthetic_components_only", "natural_gameplay": false, "formal_main": false,
		"native_costs_paid": false, "dynamic_evidence": false, "human_visual_or_fun_accepted": false,
		"rendering_method": RenderingServer.get_current_rendering_method(), "viewport_png": _png_path,
		"viewport_png_bytes": _png_bytes, "source_bindings": SOURCE_BINDINGS, "rows": rows}
	if _can_write_report:
		var destination := _evidence_root.path_join("bench_ui_report.json")
		if FileAccess.file_exists(destination):
			_expect(false, "preserve unexpectedly existing UI evidence report")
		else:
			var file := FileAccess.open(destination, FileAccess.WRITE)
			if file == null:
				_expect(false, "E UI report could not be opened for writing")
			else:
				file.store_string(JSON.stringify(report, "\t"))
				if file.get_error() != OK:
					_expect(false, "E UI report write failed")
				file.close()
	report.status = "PASS" if failures.is_empty() else "FAIL"
	print("V076_WAREHOUSE_SUPPLY_DEMAND_BENCH_UI|status=%s|checks=%d|failures=%d|formal_main=false|paid_upgrade=false|dynamic_evidence=false" % [report.status, checks, failures.size()])
	quit(0 if failures.is_empty() else 1)