extends SceneTree

# PRESENTATION_FIXTURE: formal Production Screen, existing Bench projection.
# This measures diagnostic coalescing/freshness, not natural gameplay or FPS.
# Run only after the proposed suppression save/restore change is installed.
const SCREEN := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const BENCH := preload("res://scripts/tools/v075/v075_combat_player_surface_bench.gd")
const ADAPTER := preload("res://scripts/v075/player/v075_combat_projection_adapter.gd")

var _checks := 0
var _failures: Array[String] = []
var _requests := 0
var _audit_deltas: Array[int] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	var screen := SCREEN.instantiate() as Control
	root.add_child(screen)
	for _frame in range(12):
		await process_frame
	# Isolate the synchronous apply_snapshot diagnostic edge from the existing
	# per-frame audit. No authority exists in this presentation-only fixture.
	screen.set_process(false)
	_expect(screen.has_method("combat_ui_performance_snapshot"), "production Screen exposes read-only diagnostic call counter")
	if not screen.has_method("combat_ui_performance_snapshot"):
		_finish(screen)
		return
	screen.connect("application_intent_requested", _on_request)
	var authority := BENCH.make_authority_snapshot()
	var source_before := _canonical_json(authority)
	var first := _snapshot(authority, "submission", 4, 2, "first")
	var second_authority := authority.duplicate(true)
	(second_authority.get("public_monsters", []) as Array)[0]["hp"] = 62
	var second := _snapshot(second_authority, "maintenance", 3, 1, "second")
	var third_authority := authority.duplicate(true)
	(third_authority.get("public_monsters", []) as Array)[0]["hp"] = 49
	var third := _snapshot(third_authority, "submission", 5, 3, "nested")

	_apply_and_check(screen, first, 1, "first")
	var first_phase_label := (screen.get("_phase_label") as Label).text
	_apply_and_check(screen, second, 1, "second")
	_expect((screen.get("_phase_label") as Label).text != first_phase_label, "phase label reflects the changed submission/maintenance projection")
	_expect(not bool(screen.get("_v076_acceptance_refresh_suppressed")), "ordinary snapshot restores unsuppressed diagnostic state")

	# Nested callers may already suppress acceptance. The parent wrapper must
	# preserve that state while still updating the visible projection normally.
	screen.set("_v076_acceptance_refresh_suppressed", true)
	var acceptance_before_nested := _canonical_json(screen.get("acceptance_state"))
	var third_before := _canonical_json(third)
	var before_nested := _audit_count(screen)
	screen.call("apply_snapshot", third)
	var nested_delta := _audit_count(screen) - before_nested
	_audit_deltas.append(nested_delta)
	_expect(nested_delta == 0, "pre-existing suppression prevents a diagnostic during the nested projection update")
	_expect(bool(screen.get("_v076_acceptance_refresh_suppressed")), "nested snapshot restores the caller's prior suppression flag")
	_expect(_canonical_json(screen.get("acceptance_state")) == acceptance_before_nested, "nested caller controls when the complete acceptance audit becomes visible")
	_check_visible_state(screen, third, "nested")
	_expect(_canonical_json(third) == third_before, "nested update preserves the caller-owned source projection")
	screen.set("_v076_acceptance_refresh_suppressed", false)
	var before_release := _audit_count(screen)
	screen.call("_update_acceptance_state")
	var release_delta := _audit_count(screen) - before_release
	_audit_deltas.append(release_delta)
	_expect(release_delta == 1, "releasing caller suppression allows one complete current audit")
	_check_acceptance(screen, third, "released")

	_expect(_canonical_json(authority) == source_before, "source Bench authority remains unchanged")
	_expect(_requests == 0, "projection refresh and diagnostics emit no gameplay request")
	var debug := screen.call("combat_debug_snapshot") as Dictionary
	for key in ["presentation_gameplay_mutation_count", "presentation_rng_draw_delta", "gameplay_mutation_count", "rng_draw_delta"]:
		_expect(int(debug.get(key, -1)) == 0, "%s remains zero" % key)
	var acceptance := screen.get("acceptance_state") as Dictionary
	_expect(int(acceptance.get("combat_direct_runtime_owner_count", -1)) == 0 and int(acceptance.get("combat_direct_rng_owner_count", -1)) == 0, "UI diagnostics retain zero direct gameplay/RNG ownership")
	_finish(screen)


func _apply_and_check(screen: Control, snapshot: Dictionary, expected_delta: int, label: String) -> void:
	var source_before := _canonical_json(snapshot)
	var before := _audit_count(screen)
	var projection_before := int((screen.call("combat_debug_snapshot") as Dictionary).get("projection_count", -1))
	screen.call("apply_snapshot", snapshot)
	var delta := _audit_count(screen) - before
	_audit_deltas.append(delta)
	_expect(delta == expected_delta, "%s snapshot performs one complete diagnostics pass; actual=%d" % [label, delta])
	var debug := screen.call("combat_debug_snapshot") as Dictionary
	_expect(int(debug.get("projection_count", -1)) == projection_before + 1, "%s snapshot applies its new combat projection once" % label)
	_check_visible_state(screen, snapshot, label)
	_check_acceptance(screen, snapshot, label)
	_expect(_canonical_json(snapshot) == source_before, "%s snapshot and combat projection are unchanged by refresh" % label)


func _check_visible_state(screen: Control, snapshot: Dictionary, label: String) -> void:
	var actual := screen.get("_v075_snapshot") as Dictionary
	var parent := screen.get("_snapshot") as Dictionary
	_expect(str(actual.get("phase", "")) == str(snapshot.get("phase", "")) and str(parent.get("phase", "")) == str(snapshot.get("phase", "")), "%s current and inherited phase are current" % label)
	var roster := snapshot.get("roster", []) as Array
	var roster_grid := screen.get("_roster_grid") as Control
	_expect(roster_grid.get_child_count() == roster.size(), "%s roster controls are rebuilt from the current projection" % label)
	var first_roster_label := roster_grid.get_child(0).get_child(0) as Label
	_expect(first_roster_label.text.contains(str((roster[0] as Dictionary).get("display_name", ""))), "%s roster label has the new snapshot identity" % label)
	var facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var hand := facts.get("hand", []) as Array
	var expected_ids: Array[String] = []
	for variant in hand:
		expected_ids.append(str((variant as Dictionary).get("instance_id", "")))
	var actual_ids: Array[String] = []
	var rail := screen.get("_hand_rail") as Control
	for child in rail.get_children():
		if child.has_method("payload"):
			actual_ids.append(str((child.call("payload") as Dictionary).get("instance_id", "")))
	_expect(actual_ids == expected_ids, "%s hand controls retain only the latest projected instances" % label)
	var expected_projection := snapshot.get("combat_player_projection", {}) as Dictionary
	var surface := screen.find_child("CombatSurface", true, false) as Control
	var applied_projection := surface.get("_projection") as Dictionary
	var expected_monsters := expected_projection.get("public_monsters", []) as Array
	var actual_monsters := applied_projection.get("public_monsters", []) as Array
	_expect(str(applied_projection.get("phase", "")) == str(snapshot.get("phase", "")) and _canonical_json(actual_monsters) == _canonical_json(expected_monsters), "%s production combat surface has current phase and monster HP" % label)


func _check_acceptance(screen: Control, snapshot: Dictionary, label: String) -> void:
	var acceptance := screen.get("acceptance_state") as Dictionary
	var debug := screen.call("combat_debug_snapshot") as Dictionary
	var wrapper := acceptance.get("combat_wrapper", {}) as Dictionary
	_expect(str(acceptance.get("schema", "")) == "V075SampleAcceptanceStateV1" and str(acceptance.get("ruleset_id", "")) == "v0.7.5", "%s complete V075 acceptance schema remains available" % label)
	_expect(int(acceptance.get("player_count", -1)) == (snapshot.get("roster", []) as Array).size(), "%s final acceptance has current roster count" % label)
	var facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	_expect(int(acceptance.get("initial_hand_count", -1)) == int(facts.get("hand_count", -2)), "%s final acceptance has current hand count" % label)
	_expect(int(wrapper.get("projection_count", -1)) == int(debug.get("projection_count", -2)) and _canonical_json(wrapper.get("surface", {})) == _canonical_json(debug.get("surface", {})), "%s retained single audit observes the completed combat wrapper and surface" % label)


func _snapshot(authority: Dictionary, phase: String, roster_count: int, hand_count: int, label: String) -> Dictionary:
	var phase_authority := authority.duplicate(true)
	phase_authority["phase"] = phase
	var projection := ADAPTER.new().project_for_viewer(phase_authority, "player.local")
	var roster: Array = []
	for index in range(roster_count):
		roster.append({"player_id": "player.local" if index == 0 else "player.ai.%d" % index, "display_name": "%s roster %d" % [label, index], "is_local_player": index == 0, "is_ai": index != 0, "public_order_index": index, "facility_count": index})
	var hand: Array = []
	for index in range(hand_count):
		hand.append({"instance_id": "fixture.%s.hand.%d" % [label, index], "definition_id": "facility.factory.industry.rank_1", "card_type": "facility.factory", "primary_color": "industry", "level": 1, "authority_zone": "general_hand"})
	return {"ruleset_id": "v0.7.5", "session_id": "fixture.audit.coalescing", "phase": phase, "match_started": false, "submission_seconds_remaining": 17.0, "roster": roster, "personal_dbg": {"facts": {"hand": hand, "hand_count": hand_count, "commodity_inventory": [], "commodity_inventory_count": 0, "draw_pile_count": 4, "discard_count": 0}}, "combat_player_projection": projection, "preferred_source_instance_id": "monster.tech.local.01"}


func _audit_count(screen: Control) -> int:
	return int((screen.call("combat_ui_performance_snapshot") as Dictionary).get("acceptance_call_count", -1))


func _on_request(_request: Dictionary) -> void:
	_requests += 1


func _canonical_json(value: Variant) -> String:
	if value is Dictionary:
		var keys: Array[String] = []
		for key in (value as Dictionary).keys():
			keys.append(str(key))
		keys.sort()
		var fields: Array[String] = []
		for key in keys:
			fields.append("%s:%s" % [JSON.stringify(key), _canonical_json((value as Dictionary).get(key))])
		return "{%s}" % ",".join(fields)
	if value is Array:
		var fields: Array[String] = []
		for child in value as Array:
			fields.append(_canonical_json(child))
		return "[%s]" % ",".join(fields)
	return JSON.stringify(value)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error("V075 SNAPSHOT AUDIT COALESCING: %s" % message)


func _finish(screen: Control) -> void:
	screen.free()
	print("V075_SNAPSHOT_AUDIT_COALESCING|status=%s|fixture_class=PRESENTATION_FIXTURE|passed=%d|total=%d|audit_deltas=%s|gameplay_request_count=%d|natural_gameplay=false|production_green=false|human_green=false|image_readback_count=0|details=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_audit_deltas), _requests, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
