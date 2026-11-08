extends SceneTree

const OldOwner := preload("res://tests/fixtures/same_call_facility_queue_v075_owner.old.instrumented.gd")
const NewOwner := preload("res://tests/fixtures/same_call_facility_queue_v075_owner.new.instrumented.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const Batch := preload("res://tests/fixtures/same_call_facility_queue_public_action.instrumented.gd")
const Native := preload("res://tests/fixtures/same_call_facility_queue_native_facility.instrumented.gd")
const Reference := preload("res://tests/fixtures/same_call_facility_queue_public_action.reference.gd")

var _checks := 0
var _failures: Array[String] = []
var _old: Node
var _new: Node
var _combats: Array[Node] = []
var _states: Dictionary = {}
var _fixture_facility_card_owner_by_id: Dictionary = {}
var _fixture_private_direct_card_ids: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_old = OldOwner.new()
	_new = NewOwner.new()
	for owner in [_old, _new]:
		var combat := Combat.new()
		root.add_child(owner)
		root.add_child(combat)
		owner.set_process(false)
		combat.set_process(false)
		_combats.append(combat)
		var bound := owner.call("bind_combat_owner", combat) as Dictionary
		var started := owner.call("start_new_game", 8, 900626424, false, false, {
			"map_seed": 900626424, "region_count": 16,
			"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
		}) as Dictionary
		_expect(bool(bound.get("accepted", false)), "real Owner binds Combat")
		_expect(bool(started.get("accepted", false)), "real Owner starts 8p16")
		owner.set_process(false)
		combat.set_process(false)
		# Isolate this Facility/arrangement slice after actual production genesis.
		# No synthetic replacement of the canonical projection implementation.
		owner.set("_combat_initialized", false)
	if not _failures.is_empty():
		_finish()
		return
	var viewer := str(_old.call("local_player_id"))
	var players := _old.call("player_ids") as Array
	var outer := _old.get("_facility_state") as Dictionary
	var slots_by_id := (outer.get("facility_substate", {}) as Dictionary).get("facility_slots", {}) as Dictionary
	_expect(players.size() == 8 and slots_by_id.size() == 288, "real fixture has 8 players / 288 slots")
	_expect((_old.call("map_genesis_receipt") as Dictionary).get("region_ids", []).size() == 16, "real fixture has 16 regions")
	var slots: Array = []
	var factory_slots: Array = []
	var slot_ids := slots_by_id.keys()
	slot_ids.sort()
	for slot_id in slot_ids:
		var slot := (slots_by_id[slot_id] as Dictionary).duplicate(true)
		slots.append(slot)
		if slot.get("occupancy") == "empty" and slot.get("facility_type") == "factory":
			factory_slots.append(slot)
	_expect(factory_slots.size() >= 2, "two real empty factory slots available")
	if not _failures.is_empty():
		_finish()
		return
	var rival := str(players[1])
	for actor in players:
		if str(actor) != viewer:
			rival = str(actor)
			break
	_fixture_facility_card_owner_by_id = {
		"card.memo.own.private": viewer,
		"card.memo.rival.private": rival,
	}
	_fixture_private_direct_card_ids = [
		"card.memo.own.monster.private", "card.memo.rival.military.private",
	]
	_privacy_assertion_controls(viewer, rival)
	var queues := {}
	var empty_queues := {}
	for actor in players:
		queues[actor] = []
		empty_queues[actor] = []
	var own_action := Native.build_new_action("action.memo.own.00", "card.memo.own.private", viewer, 0, factory_slots[0], _zero_assets(), "standard", 1)
	var rival_action := Native.build_new_action("action.memo.rival.00", "card.memo.rival.private", rival, 0, factory_slots[1], _zero_assets(), "standard", 1)
	queues[viewer] = [own_action, {
		"action_id": "action.memo.own.01", "actor_id": viewer,
		"local_action_index": 1, "action_domain": "monster",
		"source_card_instance_id": "card.memo.own.monster.private",
		"combat_binding": {"card_mode": "DEPLOY_NEW"},
	}]
	queues[rival] = [rival_action, {
		"action_id": "action.memo.rival.01", "actor_id": rival,
		"local_action_index": 1, "action_domain": "military",
		"source_card_instance_id": "card.memo.rival.military.private",
		"combat_binding": {"task_kind": "assault_region"},
	}]
	var batch_id := str(_old.call("_batch_id"))
	var order := players.duplicate()
	order.reverse()
	_states["empty"] = Batch.lock_batch(batch_id, players, order, empty_queues, slots)
	var initial := Batch.lock_batch(batch_id, players, order, queues, slots)
	_expect(not initial.is_empty(), "real 288-slot mixed fixture locks")
	_states["initial"] = initial.duplicate(true)
	var working := initial.duplicate(true)
	while not working.is_empty() and working.get("status") != "resolved":
		var step := Batch.resolve_next(working)
		_expect(bool(step.get("accepted", false)), "strict fixture transition accepted")
		if not bool(step.get("accepted", false)):
			break
		working = (step.get("state", {}) as Dictionary).duplicate(true)
		if int(working.get("resolution_cursor", 0)) == 2:
			_states["middle"] = working.duplicate(true)
	_states["final"] = working.duplicate(true)
	_expect(_states.has("middle") and working.get("status") == "resolved", "middle and final states reached strictly")
	if not _failures.is_empty():
		_finish()
		return
	for label in ["empty", "initial", "middle", "final"]:
		var state := _states[label] as Dictionary
		_expect(bool(Reference.validation_report(state).get("valid", false)), label + " original full validator green")
		_expect(var_to_bytes(Reference.player_projection(state, viewer)) == var_to_bytes(Batch.player_projection(state, viewer)), label + " source DTO exact original bytes")
		for actor in [viewer, rival]:
			_compare(state, str(actor), "resolving", "", label, true)
	_compare(initial, viewer, "submission", "", "submission", false)
	for mode in [
		"canonical_missing", "canonical_bad_type", "facility_missing", "facility_bad_type",
		"snapshot_viewer", "snapshot_phase", "canonical_viewer", "canonical_ruleset",
		"facility_viewer", "facility_ruleset", "facility_contract", "mixed_contract",
		"batch", "revision", "child_revision", "cursor", "queue_missing", "queue_bad_type",
		"queue_bad_entry", "queue_changed", "seal_missing", "seal_changed",
		"native_field_missing", "native_field_changed", "native_slot_changed",
		"typed_outer_contract", "typed_canonical_viewer", "typed_revision",
	]:
		_compare(initial, viewer, "resolving", str(mode), "fallback." + str(mode), false)
	# Conservatively fall back for valid-but-unusual queue status content.
	var unusual := initial.duplicate(true)
	((unusual["anonymous_global_queue"] as Array)[0] as Dictionary)["resolution_status"] = "custom.presentation.status"
	unusual.erase("state_fingerprint")
	unusual = Batch._seal(unusual)
	_expect(bool(Reference.validation_report(unusual).get("valid", false)), "unusual reseal remains original-validator valid")
	_compare(unusual, viewer, "resolving", "", "valid.unusual.queue.fallback", false)
	_unknown_and_invalid_authority(initial, viewer)
	_finish()


func _configure(owner: Node, state: Dictionary, phase_name: String, mode: String) -> void:
	owner.set("_facility_state", state.duplicate(true))
	owner.call("_sync_facility_slots")
	owner.set("_phase", phase_name)
	owner.set("_v075_player_snapshot_cache_by_viewer", {})
	owner.set("_test_injection_mode", mode)
	owner.set("_test_public_projection_count", 0)


func _authority_bytes(owner: Node) -> PackedByteArray:
	var track := owner.get("_track_core") as Object
	return var_to_bytes({
		"facility": owner.get("_facility_state"), "slots": owner.get("_facility_slots"),
		"assets": owner.get("_asset_state"), "balances": owner.get("_asset_balances"),
		"queues": owner.get("_queued_by_player"), "locks": owner.get("_locked_by_player"),
		"history": owner.get("_public_history"), "clock": owner.get("_clock_msec"),
		"batch": owner.get("_batch_number"), "track_state": track.get("_state"), "track_rng_debug": track.call("debug_snapshot_v074"),
	})


func _read(owner: Node, viewer: String) -> Dictionary:
	Batch._test_full_validation_count = 0
	Native._test_full_validation_count = 0
	var before := _authority_bytes(owner)
	var start := Time.get_ticks_usec()
	var snapshot := owner.call("player_snapshot", viewer) as Dictionary
	var elapsed := Time.get_ticks_usec() - start
	var unchanged := before == _authority_bytes(owner)
	return {
		"snapshot": snapshot, "elapsed_usec": elapsed,
		"public_calls": int(owner.get("_test_public_projection_count")),
		"outer_full": Batch._test_full_validation_count,
		"native_full": Native._test_full_validation_count,
		"unchanged": unchanged,
	}


func _compare(state: Dictionary, viewer: String, phase_name: String, mode: String, label: String, expect_reuse: bool) -> void:
	_configure(_old, state, phase_name, mode)
	_configure(_new, state, phase_name, mode)
	var old_result := _read(_old, viewer)
	var new_result := _read(_new, viewer)
	var old_snapshot := old_result["snapshot"] as Dictionary
	var new_snapshot := new_result["snapshot"] as Dictionary
	_expect(not old_snapshot.is_empty() and not new_snapshot.is_empty(), label + " both fresh snapshots available")
	var old_arrangement := old_snapshot.get("v076_public_action_arrangement", {}) as Dictionary
	var new_arrangement := new_snapshot.get("v076_public_action_arrangement", {}) as Dictionary
	_expect(var_to_bytes(old_arrangement) == var_to_bytes(new_arrangement), label + " exact complete arrangement bytes")
	_expect(bool(old_result["unchanged"]) and bool(new_result["unchanged"]), label + " authority / slots / assets / fees / order unchanged")
	var identity_leaks := _fixture_identity_leak_paths(new_arrangement, viewer)
	_expect(identity_leaks.is_empty(), label + " viewer-relative private identity fields protected")
	_expect(_facility_card_fields_match_viewer(new_arrangement, state, viewer, phase_name), label + " own card field visible / rival fields absent")
	if not identity_leaks.is_empty():
		print("V075SameCallFacilityArrangementQueue IDENTITY_LEAK " + JSON.stringify({
			"label": label, "viewer": viewer, "paths": identity_leaks,
		}))
	if phase_name == "submission":
		_expect(int(old_result["public_calls"]) == 0 and int(new_result["public_calls"]) == 0, label + " unchanged submission path")
	elif expect_reuse:
		_expect(int(old_result["public_calls"]) == 1 and int(new_result["public_calls"]) == 0, label + " redundant full public getter removed")
		_expect(int(old_result["outer_full"]) - int(new_result["outer_full"]) == 1, label + " exactly one fewer outer full validation")
		_expect(int(old_result["native_full"]) - int(new_result["native_full"]) == 2, label + " exactly two fewer native full validations")
	else:
		_expect(int(old_result["public_calls"]) == 1 and int(new_result["public_calls"]) == 1, label + " original full getter fallback used")
		_expect(int(old_result["outer_full"]) == int(new_result["outer_full"]) and int(old_result["native_full"]) == int(new_result["native_full"]), label + " fallback full validation counts preserved")
	var authority_before := _authority_bytes(_new)
	var canonical_before := var_to_bytes(new_snapshot.get("canonical_player_projection"))
	var entries := new_arrangement.get("entries", []) as Array
	if not entries.is_empty():
		(entries[0] as Dictionary)["label"] = "detached.output.edit"
		entries.append({"id": "detached.output.extra"})
	_expect(authority_before == _authority_bytes(_new), label + " output alias cannot mutate authority / original slots")
	_expect(canonical_before == var_to_bytes(new_snapshot.get("canonical_player_projection")), label + " output alias cannot mutate canonical source")
	print("V075SameCallFacilityArrangementQueue CASE " + JSON.stringify({
		"label": label, "viewer": viewer, "reuse_expected": expect_reuse,
		"old_usec": old_result["elapsed_usec"], "new_usec": new_result["elapsed_usec"],
		"old_public": old_result["public_calls"], "new_public": new_result["public_calls"],
		"old_outer_full": old_result["outer_full"], "new_outer_full": new_result["outer_full"],
		"old_native_full": old_result["native_full"], "new_native_full": new_result["native_full"],
	}))


func _unknown_and_invalid_authority(state: Dictionary, viewer: String) -> void:
	for owner in [_old, _new]:
		_configure(owner, state, "resolving", "")
		var before := _authority_bytes(owner)
		_expect((owner.call("player_snapshot", "unknown.viewer") as Dictionary).is_empty(), "unknown viewer remains fail closed")
		_expect(int(owner.get("_test_public_projection_count")) == 0, "unknown viewer never reaches reuse or public fallback")
		_expect(before == _authority_bytes(owner), "unknown viewer leaves authority unchanged")
		var helper_args := -1
		for method in owner.get_method_list():
			if method.get("name") == "_v075_public_action_arrangement_projection":
				helper_args = (method.get("args", []) as Array).size()
		_expect(helper_args == 1, "direct helper accepts no forged DTO or unchecked Callable parameter")
		var invalid := state.duplicate(true)
		((invalid["facility_substate"] as Dictionary)["facility_slots"] as Dictionary)["bad.extra.slot"] = {}
		_configure(owner, invalid, "resolving", "")
		_expect(not bool(Reference.validation_report(invalid).get("valid", true)), "same-revision poisoned slot is genuinely invalid")
		_expect((owner.call("player_snapshot", viewer) as Dictionary).is_empty(), "same-revision invalid authority fails in original canonical validation")
		owner.set("_test_public_projection_count", 0)
		var direct := owner.call("_v075_public_action_arrangement_projection", viewer) as Dictionary
		_expect(int(owner.get("_test_public_projection_count")) == 1, "direct helper always performs original full public validation")
		_expect((direct.get("entries", []) as Array).is_empty(), "forged authority cannot obtain public cards through direct helper")


func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}


func _fixture_identity_leak_paths(arrangement: Dictionary, viewer: String) -> Array[String]:
	# Raw source-card IDs are allowed only in the viewer's own facility row,
	# exactly in card_instance_id. An ID in anonymous IDs/correlation/text or
	# another nested field remains a leak, even when the viewer owns that card.
	var allowed_paths := {}
	var entries := arrangement.get("entries", []) as Array
	for index in range(entries.size()):
		var entry := entries[index] as Dictionary
		var card_id := str(entry.get("card_instance_id", ""))
		if (
			_fixture_facility_card_owner_by_id.get(card_id) == viewer
			and entry.get("viewer_owned") == true
			and entry.get("card_face_mode") == "face"
			and entry.get("projection_role") == "public_batch_card"
			and entry.get("authority_zone") == "public_batch"
		):
			allowed_paths["$.entries[%d].card_instance_id" % index] = card_id
	var leaks: Array[String] = []
	_scan_fixture_identity_paths(arrangement, "$", allowed_paths, leaks)
	return leaks


func _privacy_assertion_controls(local_viewer: String, other_viewer: String) -> void:
	var other_own_row := {
		"card_instance_id": "card.memo.rival.private", "viewer_owned": true,
		"card_face_mode": "face", "projection_role": "public_batch_card",
		"authority_zone": "public_batch",
	}
	_expect(_fixture_identity_leak_paths({"entries": [other_own_row]}, other_viewer).is_empty(), "privacy control: second viewer's own card exact field allowed")
	_expect(not _fixture_identity_leak_paths({"entries": [other_own_row]}, local_viewer).is_empty(), "privacy control: identical raw card field forbidden for other viewer")
	var disguised := other_own_row.duplicate(true)
	disguised["viewer_owned"] = false
	_expect(not _fixture_identity_leak_paths({"entries": [disguised]}, other_viewer).is_empty(), "privacy control: false owner flag cannot allow raw card")
	_expect(not _fixture_identity_leak_paths({"entries": [other_own_row], "anonymous_action_id": "anonymous.card.memo.rival.private"}, other_viewer).is_empty(), "privacy control: raw own card in anonymous correlation still forbidden")
	_expect(not _fixture_identity_leak_paths({"entries": [], "detail": "card.memo.own.monster.private"}, local_viewer).is_empty(), "privacy control: own Private Direct card never allowed in public arrangement")
	_expect(not _fixture_identity_leak_paths({"entries": [], "detail": "card.memo.rival.military.private"}, other_viewer).is_empty(), "privacy control: other viewer's Private Direct card never allowed")


func _scan_fixture_identity_paths(value: Variant, path: String, allowed_paths: Dictionary, leaks: Array[String]) -> void:
	if value is String:
		for card_id in _fixture_facility_card_owner_by_id:
			if (value as String).contains(str(card_id)) and not (
				value == card_id and allowed_paths.get(path) == card_id
			):
				leaks.append("%s=%s" % [path, str(card_id)])
		for card_id in _fixture_private_direct_card_ids:
			if (value as String).contains(card_id):
				leaks.append("%s=%s" % [path, card_id])
	elif value is Array:
		var items := value as Array
		for index in range(items.size()):
			_scan_fixture_identity_paths(items[index], "%s[%d]" % [path, index], allowed_paths, leaks)
	elif value is Dictionary:
		var fields := value as Dictionary
		for key in fields:
			_scan_fixture_identity_paths(str(key), path + ".<key>", {}, leaks)
			_scan_fixture_identity_paths(fields[key], path + "." + str(key), allowed_paths, leaks)


func _facility_card_fields_match_viewer(arrangement: Dictionary, state: Dictionary, viewer: String, phase_name: String) -> bool:
	var expected_own_card_ids: Array[String] = []
	if phase_name != "submission":
		for authority_variant in state.get("authority_queue", []) as Array:
			var authority := authority_variant as Dictionary
			if authority.get("actor_id") == viewer and authority.get("action_domain") == "facility":
				expected_own_card_ids.append(str((authority.get("action", {}) as Dictionary).get("source_card_instance_id", "")))
	var actual_own_card_ids: Array[String] = []
	for entry_variant in arrangement.get("entries", []) as Array:
		var entry := entry_variant as Dictionary
		if entry.get("projection_role") != "public_batch_card":
			continue
		if entry.get("viewer_owned") == true:
			var card_id := str(entry.get("card_instance_id", ""))
			if _fixture_facility_card_owner_by_id.get(card_id) != viewer or entry.get("card_face_mode") != "face":
				return false
			actual_own_card_ids.append(card_id)
		else:
			if entry.has("card_instance_id") or entry.has("card_definition_id") or entry.get("card_face_mode") != "back":
				return false
	actual_own_card_ids.sort()
	expected_own_card_ids.sort()
	return var_to_bytes(actual_own_card_ids) == var_to_bytes(expected_own_card_ids)


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		push_error(label)


func _finish() -> void:
	for owner in [_old, _new]:
		if is_instance_valid(owner):
			owner.free()
	for combat in _combats:
		if is_instance_valid(combat):
			combat.free()
	print("V075SameCallFacilityArrangementQueue %s checks=%d failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	for failure in _failures:
		print("FAIL " + failure)
	quit(0 if _failures.is_empty() else 1)
