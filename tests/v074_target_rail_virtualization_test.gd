extends SceneTree

const Adapter := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const Bench := preload("res://scripts/v074/player/v074_player_map_projection_bench.gd")
const RAIL_SCENE := "res://scenes/ui/v074/V074VirtualizedTargetRail.tscn"

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 620)
	var packed := load(RAIL_SCENE) as PackedScene
	_expect(packed != null, "TargetRail scene loads")
	if packed == null:
		_finish()
		return
	var rail := packed.instantiate()
	root.add_child(rail)
	await process_frame
	var adapter := Adapter.new()
	var published_map := Bench.make_map_receipt(30)
	published_map["display_name_by_region"]["region.016"] = "Region 17"
	published_map["display_name_by_region"]["region.001"] = "region.001"
	var projection: Dictionary = adapter.adapt(
		"player.local",
		published_map,
		Bench.make_public_facilities(30),
		Bench.make_legal_actions(30)
	)
	_expect(bool(rail.call("bind_projection", projection)), "rail binds DTO without runtime owner")
	rail.call("set_expanded_height", 204.0)
	rail.call("set_collapsed", false)
	await process_frame
	var region_debug := rail.call("debug_snapshot") as Dictionary
	_expect(
		is_equal_approx(float(region_debug.get("expanded_height", 0.0)), 204.0),
		"rail accepts responsive expanded height"
	)
	_expect(int(region_debug.get("filtered_entry_count", 0)) == 30, "30 region rows are searchable")
	_expect(int(region_debug.get("row_pool_size", 0)) == 10, "row pool is fixed at ten")
	_expect(int(region_debug.get("rendered_row_count", 99)) <= 10, "rendered rows stay virtualized")
	_expect(int(region_debug.get("runtime_owner_dependency_count", -1)) == 0, "rail has no runtime owner dependency")
	await _check_copy(rail, projection)
	rail.call("set_selected_card", "card.instance.warehouse.shipping")
	rail.call("set_search_text", "region.029")
	await process_frame
	_expect(int(rail.call("filtered_entry_count")) == 1, "search narrows dynamic targets")
	var binding_count := [0]
	rail.connect("target_binding_requested", func(_binding: Dictionary) -> void:
		binding_count[0] += 1
	)
	rail.call("_activate_filtered_index", 0)
	_expect(binding_count[0] == 1, "keyboard rail emits typed warehouse binding")
	rail.call("set_collapsed", true)
	_expect(bool(rail.call("is_collapsed")), "rail is collapsible")
	rail.queue_free()
	await process_frame
	_finish()


func _check_copy(rail: Control, projection: Dictionary) -> void:
	var locale := TranslationServer.get_locale().get_slice("_", 0)
	var english := locale == "en"
	var search := rail.get_node("%SearchInput") as LineEdit
	var title := rail.get_node("%TitleLabel") as Label
	var empty := rail.get_node("%EmptyLabel") as Label
	var rows := rail.get_node("%Rows") as VBoxContainer
	var first := rows.get_child(0) as Button
	var expected_title := "Regions and legal targets" if english else "区域与合法目标"
	var placeholder := "Search regions or facilities" if english else "搜索地区、地形、设施或产业"
	_expect(title.text == expected_title and search.placeholder_text == placeholder, "expanded real rail controls describe search in the current language")
	var selected_name := "Region 17" if english else "区域 17"
	rail.call("set_search_text", selected_name)
	_expect(int(rail.call("filtered_entry_count")) == 1 and first.visible and first.text == selected_name + ("  |  Ocean  |  Sunlit" if english else "  |  海洋  |  向阳"), "displayed localized region name matches the admitted ocean and sunlight values")
	var idle_text := first.text
	var idle_tip := first.tooltip_text
	_expect(idle_tip == ("View public region details or select the region on the planet." if english else "查看区域公开信息；也可直接在星球上选择区域。"), "public inspection tooltip does not promise a queued action")
	var popups: Array[Dictionary] = []
	var observe_popup := func(dto: Dictionary) -> void: popups.append(dto)
	rail.connect("region_popup_requested", observe_popup)
	first.grab_focus()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.window_id = root.get_window_id()
	key.pressed = true
	root.push_input(key, true)
	await process_frame
	var popup_count_after_down := popups.size()
	key = key.duplicate() as InputEventKey
	key.pressed = false
	root.push_input(key, true)
	await process_frame
	_expect(popup_count_after_down == 0 and popups.size() == 1, "one genuine button Enter press and release opens one public region on release")
	print("V074_TARGET_RAIL_ENTER|" + JSON.stringify({"locale": locale, "after_down": popup_count_after_down, "after_up": popups.size(), "region_id": str(popups[0].get("region_id", "")) if popups.size() == 1 else ""}))
	rail.disconnect("region_popup_requested", observe_popup)
	_expect(popups.size() == 1 and popups[0] == (projection["region_popup_by_id"] as Dictionary)["region.016"], "visible pooled region control opens the exact public DTO")
	rail.call("set_search_text", "unknown-NoRegion-400")
	_expect(empty.visible and not first.visible and int(rail.call("filtered_entry_count")) == 0 and empty.text == ("No matching targets" if english else "没有匹配目标"), "empty filtered list disables its visual rows")
	rail.call("set_search_text", "region.001")
	_expect(first.text == ("Public region  |  Ocean  |  Shaded" if english else "公开区域  |  海洋  |  背阴"), "technical display name never appears on a region row")
	rail.call("set_search_text", "")
	_expect(int(rail.call("filtered_entry_count")) == 30 and first.text.begins_with("Sector 01  |  "), "clearing search restores original order and genuine custom region names")
	rail.call("set_selected_card", "card.instance.warehouse.shipping")
	var role := "Warehouse" if english else "仓库"
	rail.call("set_search_text", role)
	_expect(int(rail.call("filtered_entry_count")) == 30, "all thirty admitted warehouse targets match their visible name")
	var wanted_mode := "Repair" if english else "维修"
	rail.call("set_search_text", wanted_mode)
	var expected := []
	for entry: Dictionary in projection["target_rail_target_entries"]:
		if entry.get("card_instance_id") == "card.instance.warehouse.shipping" and entry.get("facility_action_mode") == "REPAIR_OWN":
			expected.append(entry)
	_expect(not expected.is_empty() and rail.get("_filtered_entries") == expected, "displayed action search returns exactly the admitted repair bindings in their original order")
	var first_expected: String = "Public region  |  Warehouse / Shipping  |  Repair" if english else "公开区域  |  仓库 / 航运  |  维修"
	_expect(first.text == first_expected and first.tooltip_text == ("Select this target, then confirm the card." if english else "选择此目标，再确认出牌。"), "visible warehouse role, industry and action precede separate confirmation")
	print("V074_TARGET_RAIL_COPY|" + JSON.stringify({"locale": locale, "title": title.text, "placeholder": search.placeholder_text, "empty": empty.text, "idle": idle_text, "idle_tip": idle_tip, "target": first.text, "target_tip": first.tooltip_text, "repair_count": expected.size()}))
	rail.call("set_search_text", "")


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	print("V074_TARGET_RAIL_VIRTUALIZATION_TEST|status=%s|passed=%d|total=%d|details=%s" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)
