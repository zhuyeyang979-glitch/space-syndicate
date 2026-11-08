extends SceneTree

const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Reference := preload("res://tests/support/v075_facility_projection_reference.gd")

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var slot := FacilityCore.build_empty_slot("region.000", 0, "factory", "life", 0)
	var facility_action := FacilityCore.build_new_action(
		"action.reuse.player.one.00", "card.reuse.factory", "player.one", 0,
		slot, _zero_assets(), "standard", 1
	)
	var monster_action := {
		"action_id": "action.reuse.player.one.01",
		"actor_id": "player.one", "local_action_index": 1,
		"action_domain": "monster", "source_card_instance_id": "card.reuse.monster",
		"combat_binding": {"card_mode": "DEPLOY_NEW"},
	}
	var military_action := {
		"action_id": "action.reuse.player.two.00",
		"actor_id": "player.two", "local_action_index": 0,
		"action_domain": "military", "source_card_instance_id": "card.reuse.military",
		"combat_binding": {"task_kind": "assault_region"},
	}
	var state := BatchCore.lock_batch(
		"batch.validation.reuse.1", ["player.one", "player.two"],
		["player.two", "player.one"],
		{"player.one": [facility_action, monster_action], "player.two": [military_action]},
		[slot]
	)
	_expect(not state.is_empty(), "strict mixed batch fixture locks")
	if state.is_empty():
		_finish()
		return
	var initial := state.duplicate(true)
	_compare_valid_state(state, "initial mixed batch")
	var after_first: Dictionary = {}
	for index in range(3):
		var outcome := BatchCore.resolve_next(state)
		_expect(bool(outcome.get("accepted", false)), "strict transition %d accepts" % index)
		if not bool(outcome.get("accepted", false)):
			_finish()
			return
		state = (outcome.get("state", {}) as Dictionary).duplicate(true)
		if index == 0:
			after_first = state.duplicate(true)
		_compare_valid_state(state, "after mixed transition %d" % index)
	_expect(str(state.get("status", "")) == "resolved", "fixture reaches exact final settlement")
	_expect((state.get("resolution_receipts", []) as Array).size() == 3, "all three receipts retained")

	# Raw Facility callers continue to validate their input. Compare a nonempty
	# private facility queue, rather than only V075's empty delegate queue.
	var raw_facility := FacilityCore.lock_batch(
		"batch.validation.raw.1", ["player.one", "player.two"],
		["player.two", "player.one"],
		{"player.one": [facility_action], "player.two": []}, [slot], true
	)
	_expect(bool(FacilityCore.validation_report(raw_facility).get("valid", false)), "raw queued facility fixture validates")
	if not raw_facility.is_empty():
		_compare_facility(raw_facility, "player.one", "raw own queued action")
		_compare_facility(raw_facility, "player.two", "raw opponent privacy")

	var invalid_outer := initial.duplicate(true)
	invalid_outer["state_fingerprint"] = "0".repeat(64)
	_reject_mixed(invalid_outer, "outer hash tamper", "state_fingerprint_invalid")

	var invalid_substate := initial.duplicate(true)
	var invalid_facility := (invalid_substate.get("facility_substate", {}) as Dictionary).duplicate(true)
	invalid_facility["state_fingerprint"] = "0".repeat(64)
	invalid_substate["facility_substate"] = invalid_facility
	invalid_substate = BatchCore._seal(invalid_substate)
	_expect(FacilityCore.player_projection(invalid_facility, "player.one").is_empty(), "Facility public API rejects bad child hash")
	_expect(str(FacilityCore.validation_report(invalid_facility).get("reason_code", "")) == "state_fingerprint_invalid", "Facility hash reason remains exact")
	_reject_mixed(invalid_substate, "child hash tamper with valid outer hash", "facility_substate_invalid")

	var invalid_shape := initial.duplicate(true)
	var bad_shape := (invalid_shape.get("facility_substate", {}) as Dictionary).duplicate(true)
	(bad_shape.get("player_local_queues", {}) as Dictionary).erase("player.two")
	bad_shape.erase("state_fingerprint")
	bad_shape = FacilityCore._seal(bad_shape, "state_fingerprint")
	_expect(not bad_shape.is_empty(), "malformed child fixture is correctly resealed, not empty")
	invalid_shape["facility_substate"] = bad_shape
	invalid_shape = BatchCore._seal(invalid_shape)
	_expect(FacilityCore.player_projection(bad_shape, "player.one").is_empty(), "Facility public API rejects resealed malformed child")
	_expect(str(FacilityCore.validation_report(bad_shape).get("reason_code", "")) == "player_local_queues_invalid", "Facility structural reason remains exact")
	_reject_mixed(invalid_shape, "resealed malformed child queues", "facility_substate_invalid")

	var invalid_target := initial.duplicate(true)
	var targets := invalid_target.get("facility_target_slots_at_batch_lock", {}) as Dictionary
	for key in targets.keys():
		(targets[key] as Dictionary)["rank"] = 99
		break
	invalid_target = BatchCore._seal(invalid_target)
	_reject_mixed(invalid_target, "resealed invalid locked target", "facility_target_slot_invalid")

	var invalid_ledger := after_first.duplicate(true)
	invalid_ledger["processed_action_ids"] = {}
	invalid_ledger = BatchCore._seal(invalid_ledger)
	_reject_mixed(invalid_ledger, "resealed exact-once ledger mismatch", "exact_once_ledger_size_invalid")

	_expect(BatchCore.player_projection(initial, "player.unknown").is_empty(), "optimized mixed projection rejects unknown viewer")
	_expect(Reference.player_projection(initial, "player.unknown").is_empty(), "reference mixed projection rejects unknown viewer")
	var substate := initial.get("facility_substate", {}) as Dictionary
	_expect(FacilityCore.player_projection(substate, "player.unknown").is_empty(), "Facility public API rejects unknown viewer")
	_expect(FacilityCore._viewer_projection_from_validated_state(substate, "player.unknown", FacilityCore.PLAYER_PROJECTION_ID).is_empty(), "validated construction retains viewer rejection")

	var same_object := initial.duplicate(true)
	_expect(not BatchCore.player_projection(same_object, "player.one").is_empty(), "same object is valid before later mutation")
	same_object["revision"] = int(same_object.get("revision", 0)) + 1
	_reject_mixed(same_object, "later same-object mutation is validated again", "state_fingerprint_invalid")
	_expect(initial == (BatchCore._seal(initial)), "original fixture state and canonical hash remain unchanged")
	_finish()


func _compare_valid_state(state: Dictionary, label: String) -> void:
	_expect(bool(BatchCore.validation_report(state).get("valid", false)), "%s fully validates" % label)
	var before := var_to_bytes(state)
	for viewer_variant in state.get("player_ids", []) as Array:
		var viewer := str(viewer_variant)
		var reference := Reference.player_projection(state, viewer)
		var candidate := BatchCore.player_projection(state, viewer)
		_expect(not candidate.is_empty(), "%s %s projection exists" % [label, viewer])
		_expect(reference == candidate, "%s %s projection Dictionary exactly equal" % [label, viewer])
		_expect(var_to_bytes(reference) == var_to_bytes(candidate), "%s %s serialized DTO exactly equal" % [label, viewer])
		_compare_facility(state.get("facility_substate", {}) as Dictionary, viewer, label)
	_expect(before == var_to_bytes(state), "%s does not mutate state, hash, queues, or receipts" % label)


func _compare_facility(state: Dictionary, viewer: String, label: String) -> void:
	if not bool(FacilityCore.validation_report(state).get("valid", false)):
		_expect(false, "%s comparison state failed strict Facility validation" % label)
		return
	var reference := FacilityCore.player_projection(state, viewer)
	var candidate := FacilityCore._viewer_projection_from_validated_state(state, viewer, FacilityCore.PLAYER_PROJECTION_ID)
	_expect(reference == candidate, "%s %s Facility construction equals strict public API" % [label, viewer])
	_expect(var_to_bytes(reference) == var_to_bytes(candidate), "%s %s Facility seal and byte encoding equal" % [label, viewer])
	var unsealed := candidate.duplicate(true)
	var fingerprint := str(unsealed.get("projection_fingerprint", ""))
	unsealed.erase("projection_fingerprint")
	_expect(fingerprint == FacilityCore._fingerprint(unsealed), "%s %s Facility DTO seal is unchanged and correct" % [label, viewer])


func _reject_mixed(state: Dictionary, label: String, expected_error: String) -> void:
	var report := BatchCore.validation_report(state)
	_expect(not bool(report.get("valid", true)), "%s full report rejects" % label)
	_expect((report.get("errors", []) as Array).has(expected_error), "%s retains expected validation error" % label)
	_expect(BatchCore.player_projection(state, "player.one").is_empty(), "%s candidate rejects" % label)
	_expect(Reference.player_projection(state, "player.one").is_empty(), "%s reference rejects" % label)


func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	for failure in _failures:
		printerr(failure)
	print("V075FacilityProjectionValidationReuse %s checks=%d failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
