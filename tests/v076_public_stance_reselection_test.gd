extends SceneTree

const Harness := preload("res://tests/support/v075_atomic_runtime_test_suite.gd")
const UP := {"increase_color": "life", "decrease_color": "energy"}
const DOWN := {"increase_color": "energy", "decrease_color": "life"}
const STANCE := "track.set_stance"

var _failures: Array[String] = []
var _checks := 0
var _state_events := 0


func _init() -> void:
	call_deferred("_run")


func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)


func _on_owner_state(_snapshot: Dictionary) -> void:
	_state_events += 1


func _pending(core: RefCounted, viewer: String) -> Dictionary:
	var projection := core.call("player_projection_v1", viewer) as Dictionary
	return (projection.get("viewer_private_facts", {}) as Dictionary).get("own_pending_stance", {}) as Dictionary


func _run() -> void:
	var fixture := Harness._fixture(self)
	var started := Harness._start_flow(fixture)
	_expect(started.get("accepted") == true, "V075 flow and real owners start")
	if started.get("accepted") == true:
		_verify(fixture)
	Harness._destroy_fixture(fixture)
	print("V076_STANCE_RESELECTION|status=%s|checks=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)


func _verify(fixture: Dictionary) -> void:
	var flow := fixture.flow as Node
	var owner := fixture.runtime as Node
	var core := owner.get("_track_core") as RefCounted
	var actor := str(owner.call("local_player_id"))
	var other := str((owner.call("player_ids") as Array)[1])
	var other_before := core.call("player_projection_v1", other) as Dictionary
	var legacy := core.call("save_state_v1") as Dictionary
	owner.connect("state_changed", _on_owner_state)

	var a := flow.call("issue_intent", STANCE, UP) as Dictionary
	var b := flow.call("issue_intent", STANCE, DOWN) as Dictionary
	var c := flow.call("issue_intent", STANCE, UP) as Dictionary
	var first := flow.call("submit_intent", a) as Dictionary
	var second := flow.call("submit_intent", b) as Dictionary
	_expect(first.get("accepted") == true and second.get("accepted") == true, "two legitimate same-batch submissions both commit")
	_expect(first.get("request_id") != second.get("request_id") and _pending(core, actor) == DOWN, "the second direction replaces the first under its own authority ID")
	if first.get("accepted") != true or second.get("accepted") != true:
		return

	var after_second := core.call("save_state_v1") as Dictionary
	var events := _state_events
	var replay := flow.call("submit_intent", a.duplicate(true)) as Dictionary
	_expect(replay == first and _pending(core, actor) == DOWN, "delayed first-message retry returns its original receipt without restoring its old choice")
	_expect((core.call("save_state_v1") as Dictionary) == after_second and _state_events == events, "retry adds no authority revision, record or state publication")
	var collision := a.duplicate(true)
	collision["parameters"] = DOWN.duplicate(true)
	var rejected := flow.call("submit_intent", collision) as Dictionary
	_expect(rejected.get("accepted") == false and rejected.get("reason_code") == "request_id_collision", "the same transport ID cannot select a different direction")
	_expect((core.call("save_state_v1") as Dictionary) == after_second and _state_events == events, "collision leaves the complete track state unchanged")
	var same := flow.call("issue_intent", STANCE, {"increase_color": "life", "decrease_color": "life"}) as Dictionary
	var invalid := flow.call("submit_intent", same) as Dictionary
	_expect(invalid.get("accepted") == false and _pending(core, actor) == DOWN, "two identical colors cannot overwrite the latest valid choice")

	var third := flow.call("submit_intent", c) as Dictionary
	_expect(third.get("accepted") == true and third.get("request_id") != first.get("request_id") and _pending(core, actor) == UP, "a new gesture may select the original direction again")
	_expect((core.call("player_projection_v1", other) as Dictionary) == other_before, "another seat sees no pending choice or private replay context")
	_expect(first.get("public_facts") == {"stance_recorded": true} and not first.has("application_stance_source_fingerprint"), "the application receipt exposes only the recorded status")
	var saved := core.call("save_state_v1") as Dictionary
	var script := core.get_script() as Script
	var cold := script.new() as RefCounted
	var legacy_restore := cold.call("restore_save_state_v1", legacy) as Dictionary
	_expect(legacy_restore.get("accepted") == true and (cold.call("save_state_v1") as Dictionary) == legacy, "previous-format records restore without a replay field")
	var modern_restore := cold.call("restore_save_state_v1", saved) as Dictionary
	_expect(modern_restore.get("accepted") == true, "a new native track instance restores the original requests and their replay bindings")
	var rebuilt := cold.call("build_intent_v1", str(second.request_id), actor, "color_cycle.set_stance", DOWN) as Dictionary
	var restored_receipt := cold.call("apply_intent_v1", rebuilt) as Dictionary
	_expect(restored_receipt == (core.call("authoritative_receipt_v1", str(second.request_id)) as Dictionary), "a delayed retry after cold track restore returns the original sealed receipt")
	_expect((cold.call("save_state_v1") as Dictionary) == saved and _pending(cold, actor) == UP, "restored retry preserves the latest private choice and all revision, RNG and ledger fields")

	# Close a real color cycle on the disposable restored authority only.
	var boundary := cold.call("build_intent_v1", "test.stance.boundary", "system", "color_cycle.commit_boundary", {}) as Dictionary
	var reveal := cold.call("apply_intent_v1", boundary) as Dictionary
	var local_rows: Array = []
	for entry: Dictionary in (reveal.get("public_facts", {}) as Dictionary).get("revealed_stances", []):
		if entry.get("actor_id") == actor:
			local_rows.append(entry)
	_expect(reveal.get("accepted") == true and local_rows == [{"actor_id":actor, "increase_color":"life", "decrease_color":"energy"}] and _pending(cold, actor).is_empty(), "the native boundary reveals only the latest legal choice once")
