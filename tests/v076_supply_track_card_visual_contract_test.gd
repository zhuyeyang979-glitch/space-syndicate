extends SceneTree

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 800)
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(app)
	await _frames(8)

	var menu: Node = app.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow: Node = app.get_node("%V075RuntimeComposition")
	var screen: Control = app.get_node("%V075GameScreen") as Control
	menu.call("_apply_language", "en")

	# 1. Verify all 3 facility domains resolve to full-color commercial tabletop illustrations (not legacy wall textures)
	for pair in [
		[V075CardDefinitionRegistry.standard_definition_id("factory", "life", 1), "card_facility_factory.png"],
		[V075CardDefinitionRegistry.standard_definition_id("market", "energy", 1), "card_facility_market.png"],
		[V075CardDefinitionRegistry.standard_definition_id("warehouse", "industry", 1), "card_facility_warehouse.png"],
	]:
		var tex: Texture2D = screen.call("_card_art", {
			"card_kind": "normal_card",
			"card_definition_id": pair[0],
			"primary_color": "life",
		}) as Texture2D
		_expect(tex != null and str(tex.resource_path).ends_with(pair[1]), "facility %s resolves to 3D portrait %s (got %s)" % [pair[0], pair[1], str(tex.resource_path) if tex != null else "null"])

	# 2. Verify combat cards still pass v075_card_presentation_audit cleanly
	for combat_id in [
		V075CardDefinitionRegistry.standard_definition_id("monster.spore_tide_emperor", "life", 1),
		V075CardDefinitionRegistry.standard_definition_id("military.air_superiority_fighter", "energy", 1),
		V075CardDefinitionRegistry.standard_definition_id("military.submarine_fleet", "life", 1),
	]:
		var audit: Dictionary = screen.call("v075_card_presentation_audit", {
			"card_kind": "normal_card",
			"card_definition_id": combat_id,
			"local_slot_index": 0,
			"primary_color": "energy",
		}) as Dictionary
		_expect(bool(audit.get("combat_art_mapping_green", false)) and not bool(audit.get("uses_facility_art", true)), "combat card audit stays green for %s" % combat_id)

	# 3. Start real 4-seat game and verify live Shared Supply Track cards + Feedback pill + Combat header
	flow.set_process(false)
	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"
	}))
	for _i in range(10):
		while flow.call("_v076_projection_barrier_active"):
			flow.call("_drain_one_v076_projection_event")
		await process_frame
	menu.call("close_to_table")
	var loading := app.get_node_or_null("V075NewGameLoadingOverlay") as Control
	if loading != null:
		loading.visible = false
	await _frames(4)

	var track_cards := screen.find_children("*", "V074TrackCardButton", true, false)
	_expect(track_cards.size() >= 8, "live supply track renders cards (got %d)" % track_cards.size())
	var saw_facility_3d := 0
	var saw_spaceship_tinted := 0
	var saw_nearest_pixel := 0
	for node in track_cards:
		var card := node as V074TrackCardButton
		var art_rect := card.get("_art") as TextureRect
		var art_path_check := str(art_rect.texture.resource_path) if (art_rect != null and art_rect.texture != null) else ""
		var expected_stretch := TextureRect.STRETCH_KEEP_ASPECT_COVERED if art_path_check.contains("assets/art/cards/tabletop/") else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_expect(art_rect != null and art_rect.stretch_mode == expected_stretch, "track card %s uses expected banner/icon framing" % card.name)
		if art_rect != null and art_rect.texture != null:
			var rpath := str(art_rect.texture.resource_path)
			_expect(not rpath.contains("ambientcg"), "track card %s no longer uses ambientCG flat wall texture (%s)" % [card.name, rpath])
			if rpath.contains("current_codex/model.facility.") or rpath.contains("assets/art/cards/tabletop/card_facility_"):
				saw_facility_3d += 1
			if rpath.ends_with("/spaceship.svg"):
				saw_spaceship_tinted += 1
				_expect(art_rect.self_modulate != Color.WHITE, "monochrome spaceship.svg gets industry accent tint")
			var tsz := art_rect.texture.get_size()
			if tsz.x <= 64.0 and tsz.y <= 64.0:
				saw_nearest_pixel += 1
				_expect(art_rect.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "small pixel sprite %s uses crisp NEAREST filter" % rpath)
	_expect(saw_facility_3d >= 1, "at least one live track facility card uses 3D commercial portrait (got %d)" % saw_facility_3d)

	# 4. Verify Feedback pill styling & non-empty border
	var marker := screen.find_child("V073PlaytestMarkerPanel", true, false) as PanelContainer
	_expect(marker != null, "playtest marker panel exists")
	if marker != null:
		var reopen := marker.find_child("MarkerReopen", true, false) as Button
		var sb := reopen.get_theme_stylebox("normal") as StyleBoxFlat if reopen != null else null
		_expect(sb != null and sb.border_width_left >= 1 and sb.content_margin_left >= 5.0, "collapsed Feedback pill has crisp border and padding")

	# 5. Verify English CombatStatus fits without clipping
	var combat_status := screen.get("_combat_status") as Label
	if combat_status != null and combat_status.is_visible_in_tree():
		var shown := combat_status.atr(combat_status.text)
		var f := combat_status.get_theme_font("font")
		var fs := combat_status.get_theme_font_size("font_size")
		var tw := f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_expect(shown == "No active combat" or tw <= combat_status.size.x + 2.0, "combat status '%s' (%.1fpx) fits inside %.1fpx label" % [shown, tw, combat_status.size.x])

	app.queue_free()
	await _frames(3)
	print("SUPPLY_TRACK_VISUAL_CONTRACT " + JSON.stringify({"checks": _checks, "failures": _failures, "facility_3d": saw_facility_3d, "spaceship_tinted": saw_spaceship_tinted, "nearest_pixel": saw_nearest_pixel}))
	quit(0 if _failures.is_empty() else 1)


func _expect(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _frames(count: int) -> void:
	for _i in range(count):
		await process_frame
