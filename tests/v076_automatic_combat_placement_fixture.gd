extends "res://tests/v076_commodity_loaded_viewport_readiness_capture.gd"

# Presentation fixture on a normally started Main. The two revealed monsters and
# public cue exercise the real automatic window path without submitting combat.
const CombatCatalog := preload("res://scripts/v075/combat/v075_combat_catalog.gd")
const PresentationConsumer := preload("res://scripts/v075/presentation/v075_combat_presentation_consumer.gd")
const PresentationIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const VIEWPORTS := [Vector2i(1280, 800), Vector2i(1600, 960), Vector2i(1920, 1080)]

var _placement_rows: Array[Dictionary] = []
var _baseline_overlap := false
var _military_summary := false
var _still_directory := ""


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_baseline_overlap = args.has("--baseline-overlap")
	_military_summary = args.has("--military-summary")
	_still_directory = OS.get_environment("V076_AUTOMATIC_COMBAT_PLACEMENT_EVIDENCE")
	if _military_summary:
		_expect(not _baseline_overlap, "compact military summary mode uses the fixed production surface")
		await _run_placement_case(VIEWPORTS[0])
	else:
		for dimensions in VIEWPORTS:
			await _run_placement_case(dimensions)
	print("V076_AUTOMATIC_COMBAT_PLACEMENT|status=%s|baseline=%s|checks=%d|passed=%d|rows=%s|failures=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", str(_baseline_overlap), _checks,
		_checks - _failures.size(), JSON.stringify(_placement_rows), JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)


func _run_placement_case(dimensions: Vector2i) -> void:
	await _resize_root_and_wait(dimensions, "automatic_combat_placement")
	var main := MAIN_SCENE.instantiate()
	root.add_child(main)
	await _frames(8)
	var screen := main.get_node("V075GameScreen") as Control
	var flow := main.get_node("V075RuntimeComposition")
	var lobby := screen.find_child("MainMenuPlanetLobbyPanel", true, false)
	await _click(lobby.call("get_action_button", "new_run") as Control)
	await _click(screen.find_child("StartConfiguredButton", true, false) as Control)
	await _frames(20)
	var coach := screen.find_child("CoachSkipAll", true, false) as Button
	if is_instance_valid(coach) and coach.is_visible_in_tree():
		await _click(coach)
	if await _wait_for_published_view(screen, flow, 0):
		await _click(screen.find_child("PauseButton", true, false) as Button)
		_expect((screen.get("_pacing_state") as Dictionary).get("effective_multiplier") == 0, "actual Pause freezes the fixture world")
		await _show_and_check_automatic_window(screen, dimensions)
	main.queue_free()
	await _frames(4)


func _show_and_check_automatic_window(screen: Control, dimensions: Vector2i) -> void:
	var surface := screen.find_child("CombatSurface", true, false) as Control
	var combat := screen.find_child("V075CombatOverlay", true, false) as Control
	var toggle := combat.find_child("CollapseButton", true, false) as Button
	if bool(screen.get("_combat_collapsed")) and is_instance_valid(toggle):
		await _click(toggle)
	var revealed := _revealed_monsters()
	surface.call("apply_projection", {
		"schema": "V075CombatProjectionV1", "phase": "batch_active", "viewer_id": "fixture.observer",
		"public_monsters": revealed,
	}, str(revealed[0]["source_instance_id"]))
	await _frames(5)
	var before := surface.call("debug_snapshot") as Dictionary
	var completions: Array[Dictionary] = []
	var compact_summary := not _baseline_overlap and dimensions.x != 1920
	if compact_summary:
		surface.connect("combat_observatory_animation_finished", func(id: String, evidence: Dictionary) -> void:
			var running_record := _record(surface, id)
			completions.append({
				"receipt_id": id, "evidence": evidence,
				"docked_for_layout": running_record.get("automatic_visibility_docked", false),
				"expanded": running_record.get("expanded", false),
				"popped_out": running_record.get("popped_out", true),
			})
		)
	var receipt_id := _submit_fixture_cue(surface, revealed)
	var first := _record(surface, receipt_id)
	var stage := first.get("attack_stage") as Control
	var panel := first.get("panel") as Control
	_expect(not receipt_id.is_empty() and is_instance_valid(stage) and is_instance_valid(panel), "public cue constructs a real live stage")
	if not is_instance_valid(stage) or not is_instance_valid(panel):
		return
	var stage_id := stage.get_instance_id()
	var panel_id := panel.get_instance_id()
	var deadline := Time.get_ticks_msec() + 8000
	var running_docked := false
	while Time.get_ticks_msec() < deadline and bool(_record(surface, receipt_id).get("animation_pending", true)):
		var running := _record(surface, receipt_id)
		if bool(running.get("automatic_visibility_docked", false)):
			running_docked = (
				bool(running.get("expanded", false))
				and not bool(running.get("popped_out", true))
				and not is_instance_valid(running.get("popup_window"))
				and panel.get_parent().name == &"ObservatoryWindowRail"
				and stage == running.get("attack_stage") and panel == running.get("panel")
			)
		await process_frame
	await _frames(3)
	var after := surface.call("debug_snapshot") as Dictionary
	var record := _record(surface, receipt_id)
	var kept_stage := record.get("attack_stage") as Control
	var kept_panel := record.get("panel") as Control
	var popup := record.get("popup_window") as Window
	var visible_popup := is_instance_valid(popup) and popup.visible and popup.is_embedded()
	var window_rect := _popup_input_rect(popup) if visible_popup else Rect2()
	var dock := screen.get_node("RootMargin/Shell/DockPanel") as Control
	var track := screen.get_node("RootMargin/Shell/TrackPanel") as Control
	var header := screen.get_node("RootMargin/Shell/Header") as Control
	var controls := combat.get_node("Margin/Rows/WindowControls") as Control
	var dock_rect := dock.get_global_rect()
	var track_rect := track.get_global_rect()
	var controls_rect := controls.get_global_rect()
	var started := int(after.get("combat_window_animation_started_count", -1)) - int(before.get("combat_window_animation_started_count", -2))
	var finished := int(after.get("combat_window_animation_finished_count", -1)) - int(before.get("combat_window_animation_finished_count", -2))
	var automatic := int(after.get("combat_window_auto_popout_count", -1)) - int(before.get("combat_window_auto_popout_count", -2))
	var manual_dock := int(after.get("combat_window_dock_action_count", -1)) - int(before.get("combat_window_dock_action_count", -2))
	var manual_popout := int(after.get("combat_window_popout_action_count", -1)) - int(before.get("combat_window_popout_action_count", -2))
	_expect(is_instance_valid(kept_stage) and kept_stage.get_instance_id() == stage_id and is_instance_valid(kept_panel) and kept_panel.get_instance_id() == panel_id, "the same stage and panel survive automatic presentation")
	_expect(started == 1 and finished == 1 and not bool(record.get("animation_pending", true)), "the public stage starts and completes once")
	_expect(manual_dock == 0 and manual_popout == 0, "no manual window gesture is used by the fixture")
	var roomy := dimensions.x == 1920
	if _baseline_overlap and not roomy:
		_expect(visible_popup and automatic == 1 and window_rect.intersects(dock_rect), "old compact automatic Window overlaps the live Dock")
	elif not _baseline_overlap:
		if compact_summary:
			_expect(dock_rect.position.y - track_rect.end.y < 424.0, "compact viewport has no full client-and-title slot")
			_check_completed_attack_summary(before, after, record, completions, running_docked, automatic, visible_popup)
		else:
			_expect(visible_popup and automatic == 1 and popup.size.y >= 380, "roomy viewport retains a real full-size automatic Window")
		_expect(root.get_visible_rect().encloses(window_rect) and not window_rect.intersects(dock_rect) and not window_rect.intersects(track_rect) and not window_rect.intersects(header.get_global_rect()) and not window_rect.intersects(controls_rect), "automatic client and input chrome clear actual Main controls")
	_placement_rows.append({
		"size": str(dimensions), "stage_id": stage_id, "panel_id": panel_id, "receipt_id": receipt_id,
		"started": started, "finished": finished, "automatic_popouts": automatic, "manual_docks": manual_dock,
		"manual_popouts": manual_popout, "visible_popup": visible_popup, "popped_out": record.get("popped_out"),
		"input_bounds": _rect_json(window_rect), "dock": _rect_json(dock_rect), "track": _rect_json(track_rect),
		"header": _rect_json(header.get_global_rect()), "window_controls": _rect_json(controls_rect),
		"overlap_dock": window_rect.intersects(dock_rect), "overlap_track": window_rect.intersects(track_rect),
		"military_summary": _military_summary, "running_docked": running_docked,
		"stage_visible_at_start": _rect_json((record.get("evidence", {}) as Dictionary).get("start_stage_visible_rect", Rect2())),
		"summary_collapsed": record.get("automatic_summary_collapsed", false),
		"full_attack_popped_out": record.get("auto_popout_for_visibility", false),
		"popup_title": popup.title if visible_popup else "",
		"popup_height": popup.size.y if visible_popup else 0,
		"matching_completion_signals": completions.size(),
	})
	await _save_placement_still(dimensions)


func _check_completed_attack_summary(before: Dictionary, after: Dictionary, record: Dictionary, completions: Array[Dictionary], running_docked: bool, automatic: int, visible_popup: bool) -> void:
	_expect(running_docked, "full attack begins with the same stage retained in the compact sidebar")
	_expect(completions.size() == 1, "exactly one public attack animation completion is emitted")
	var completed: Dictionary = completions[0] if completions.size() == 1 else {}
	var evidence := completed.get("evidence", {}) as Dictionary
	var stage := evidence.get("attack_stage", {}) as Dictionary
	_expect(completed.get("receipt_id") == record.get("receipt_id") and evidence.get("receipt_id") == record.get("receipt_id") and evidence.get("completion_reason") == "tween_completed" and bool(stage.get("finished", false)), "the same attack receipt completes naturally")
	_expect(bool(completed.get("docked_for_layout", false)) and bool(completed.get("expanded", false)) and not bool(completed.get("popped_out", true)), "the live stage completes in the sidebar before the deferred summary")
	var collapsed := int(after.get("combat_window_collapse_action_count", -1)) - int(before.get("combat_window_collapse_action_count", -2))
	_expect(automatic == 1 and collapsed == 1 and visible_popup and bool(record.get("automatic_summary_collapsed", false)) and not bool(record.get("auto_popout_for_visibility", false)), "only the completed summary gets an automatic embedded Window")
	if not visible_popup:
		return
	var popup := record.get("popup_window") as Window
	var panel := record.get("panel") as Control
	var body := record.get("body") as Control
	var expected_height := maxi(48, ceili(panel.get_combined_minimum_size().y))
	_expect(panel.get_parent() == popup and not body.visible and not bool(record.get("expanded", true)) and popup.size.y == expected_height and popup.min_size.y == expected_height and expected_height < 380, "real Window and retained panel are compact with their details folded")
	var outcome := str(stage.get("outcome_label", ""))
	var expected_outcome := "伤害 7 · 已结算" if _military_summary else "伤害 2 · 已结算"
	var attack_title := "军队攻区" if _military_summary else "怪兽攻击"
	_expect(outcome == expected_outcome and popup.title == attack_title + " - " + outcome, "compact Window shows the exact public attack outcome")


func _revealed_monsters() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for family_id in ["blue_edge_knight", "sand_armor_rover"]:
		var family := CombatCatalog.monster_family(family_id)
		var definition := CombatCatalog.monster_source_definition(family_id)
		var rank := CombatCatalog.monster_rank_profile(family_id, 1)
		rows.append({
			"source_instance_id": "fixture.public.%s" % family_id, "source_generation": 1,
			"owner_id": "fixture.revealed_owner", "monster_family_id": family_id,
			"display_name": family.get("display_name", family_id), "rank": 1, "status": "active",
			"preferred_industry_color": definition.get("preferred_industry_color"),
			"hp": rank.get("max_hp"), "max_hp": rank.get("max_hp"), "armor": rank.get("armor"),
			"region_id": "fixture.public.region",
		})
	return rows


func _submit_fixture_cue(surface: Control, revealed: Array[Dictionary]) -> String:
	var id := "fixture.actual.main.automatic.combat.placement"
	var source := revealed[0]
	var target := revealed[1]
	var raw := {
		"combat_receipt_id": id, "event_kind": "monster_basic_attack",
		"source_instance_id": source["source_instance_id"], "source_public_name": source["display_name"],
		"source_rank": 1, "monster_family_id": source["monster_family_id"],
		"preferred_industry_color": source["preferred_industry_color"], "target_kind": "monster",
		"target_monster_source_instance_id": target["source_instance_id"],
		"damage_amount": CombatCatalog.monster_basic_attack_damage(str(source["monster_family_id"]), 1),
		"public_summary": "PRESENTATION_FIXTURE: automatic combat window placement",
	}
	if _military_summary:
		raw = {
			"combat_receipt_id": id, "event_kind": "military_region_assault", "military_tier": 2,
			"task_kind": "assault_region", "target_region_id": "region.14", "damage_amount": 7,
			"public_summary": "PRESENTATION_FIXTURE: compact military summary",
		}
	var consumer := PresentationConsumer.new()
	root.add_child(consumer)
	var receipt := PresentationIdentity.build_public(id, PresentationIdentity.source_fingerprint(id, raw), 1,
		str(raw["event_kind"]), 0, "v0.7.5", "session.actual.main.automatic.placement.fixture", raw)
	var consumed := consumer.consume_receipt(receipt)
	var cues := consumer.recent_cues(1)
	consumer.free()
	if not bool(consumed.get("applied", false)) or cues.is_empty():
		return ""
	var cue := cues[0] as Dictionary
	var receipt_id := str(cue.get("presentation_receipt_id", ""))
	var result := surface.call("show_presentation_cue", cue, {
		"receipt_id": receipt_id, "privacy_class": "PUBLIC", "duration_ms": 750,
		"projection": {
			"source_anchor": {"global_rect": Rect2(20, 20, 8, 8)},
			"target_anchor": {"global_rect": Rect2(200, 20, 8, 8)},
		},
	}) as Dictionary
	return receipt_id if bool(result.get("applied", false)) else ""


func _record(surface: Control, receipt_id: String) -> Dictionary:
	return (surface.get("_combat_observatory_windows") as Dictionary).get(receipt_id, {}) as Dictionary


func _popup_input_rect(popup: Window) -> Rect2:
	var margin := popup.get_theme_constant("resize_margin")
	return Rect2(Vector2(popup.position), Vector2(popup.size)).grow_individual(
		margin, popup.get_theme_constant("title_height") + margin, margin, margin
	)


func _save_placement_still(dimensions: Vector2i) -> void:
	if _still_directory.is_empty():
		return
	var path := _still_directory.path_join("actual-main-%dx%d.png" % [dimensions.x, dimensions.y])
	_expect(path.begins_with("E:/SpaceSyndicateData/evidence/") and not FileAccess.file_exists(path), "native still uses a fresh E: path")
	if not path.begins_with("E:/SpaceSyndicateData/evidence/") or FileAccess.file_exists(path):
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_expect(image != null and image.get_size() == dimensions and image.save_png(path) == OK, "native Main still matches the physical viewport")
