extends SceneTree

const Selected := preload("res://scripts/playtest/v073_playtest_telemetry_service.gd")
const Legacy := preload("res://tests/fixtures/v073_playtest_telemetry_full_snapshot_reference.gd")
var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("TELEMETRY_READSET_FAIL|" + label)

func _run() -> void:
	var old := Legacy.new()
	var fresh := Selected.new()
	if not fresh.has_method("_telemetry_observation_snapshot"):
		_check(false, "selected candidate helper unavailable")
		old.free()
		fresh.free()
		_finish()
		return
	for observer in [old, fresh]:
		observer.set("_session_id", "v073.observer-readset.synthetic")
		observer.set("_seed", 900626424)
		observer.set("_player_count", 8)
	for phase in ["submission", "resolving", "maintenance", "submission", "settled"]:
		var snapshot := _snapshot(phase, 16, 5, passed)
		var before := JSON.stringify(snapshot)
		old.call("_on_projection_changed", snapshot)
		fresh.call("_on_projection_changed", snapshot)
		_check(JSON.stringify(snapshot) == before, "source not mutated:" + phase)
		_check(old.get("_previous_projection") == fresh.get("_previous_projection"), "counts:" + phase)
		_check(old.call("_public_batch_id") == fresh.call("_public_batch_id"), "batch:" + phase)
		_check(old.get("_events") == fresh.get("_events"), "events:" + phase)
		_check(old.get("_last_phase") == fresh.get("_last_phase"), "phase:" + phase)
		_check(old.get("_victory_pending_recorded") == fresh.get("_victory_pending_recorded"), "goal:" + phase)
	for region_count in [0, 16, 18]:
		for queue_count in [0, 5, 40]:
			var snapshot := _snapshot("resolving", region_count, queue_count, 1)
			var original_before := JSON.stringify(snapshot)
			var view: Dictionary = fresh.call("_telemetry_observation_snapshot", snapshot)
			_check(fresh.call("_projection_counts", view) == old.call("_projection_counts", snapshot), "count and solar view")
			_check((view.get("queued_actions", []) as Array).size() == queue_count, "queue count retained")
			_check(not view.has("combat_player_projection") and not view.has("map_player_projection"), "large DTO omitted")
			_check(not ((view.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).has("hand"), "hand omitted")
			_check(JSON.stringify(snapshot) == original_before, "view construction source unchanged")
			var view_before := JSON.stringify(view)
			((snapshot["personal_dbg"] as Dictionary)["facts"] as Dictionary)["hand_count"] = 999
			if region_count > 0:
				(snapshot["region_solar"][0] as Dictionary)["sunlit"] = false
			_check(JSON.stringify(view) == view_before, "detached observer primitives")
	_check((fresh.call("_telemetry_observation_snapshot", {}) as Dictionary).is_empty(), "empty remains empty for begin-session replay guard")
	var repeated_solar := _snapshot("resolving", 0, 0, 0)
	repeated_solar["region_solar"] = [{"region_id":"r.one","sunlit":true}, {"region_id":"r.one","sunlit":false}]
	var repeated_view: Dictionary = fresh.call("_telemetry_observation_snapshot", repeated_solar)
	_check(repeated_view["region_solar"] == repeated_solar["region_solar"], "repeated solar order retained")
	var replay_snapshot := _snapshot("submission", 18, 5, 2)
	for observer in [old, fresh]:
		observer.set("_session_id", "")
		observer.call("_on_projection_changed", replay_snapshot)
		observer.set("_session_id", "v073.observer-readset.replay")
		observer.set("_previous_projection", {})
		observer.set("_events", [])
		observer.set("_event_sequence", 0)
		observer.set("_last_phase", "idle")
		observer.call("_on_projection_changed", observer.get("_latest_snapshot"))
	_check(old.get("_previous_projection") == fresh.get("_previous_projection"), "begin-session latest replay counts")
	_check(old.get("_events") == fresh.get("_events"), "begin-session latest replay events")
	var samples: Array = []
	for pair in range(9):
		var payload := _snapshot("resolving", 18, 40, pair)
		var started := Time.get_ticks_usec()
		for iteration in range(100):
			var old_copy := payload.duplicate(true)
			if old_copy.is_empty():
				_check(false, "old benchmark copy unexpectedly empty")
		var old_usec := Time.get_ticks_usec() - started
		started = Time.get_ticks_usec()
		for iteration in range(100):
			var new_copy: Dictionary = fresh.call("_telemetry_observation_snapshot", payload)
			if new_copy.is_empty():
				_check(false, "new benchmark copy unexpectedly empty")
		var new_usec := Time.get_ticks_usec() - started
		samples.append({"old_copy_mean_usec":float(old_usec)/100.0,"new_readset_mean_usec":float(new_usec)/100.0})
	print("TELEMETRY_READSET_COMPONENT|natural_gameplay=false|samples=" + JSON.stringify(samples))
	old.free()
	fresh.free()
	_finish()

func _snapshot(phase: String, region_count: int, queue_count: int, value: int) -> Dictionary:
	var solar: Array = []
	for index in range(region_count):
		solar.append({"region_id":"region.%04d" % index,"sunlit":index%2==0,"ignored_full_derived_data":{"many":range(64)}})
	var queue: Array = []
	for index in range(queue_count):
		queue.append({"action_id":"action.%04d" % index,"private_instance_id":"private.owner.%04d" % index,"target_binding":{"slot":"slot.%04d"%index}})
	var map_rows: Array = []
	for index in range(region_count * 18):
		map_rows.append({"slot_id":"slot.%04d"%index,"owner_id":"player.%04d"%(index%8),"data":range(20)})
	return {
		"phase":phase,"batch_number":3,"queued_actions":queue,
		"public_progress_points":value,"public_progress_target":20,
		"personal_dbg":{"facts":{"hand_count":2+value,"draw_pile_count":10,"discard_count":value,"hand":[{"instance_id":"hand.private.001"}],"discard":[{"instance_id":"discard.private.001"}]}},
		"region_solar":solar,
		"combat_player_projection":{"public_monsters":map_rows,"history":map_rows.duplicate(true)},
		"map_player_projection":{"region_rows":map_rows},
	}

func _finish() -> void:
	print("V076_TELEMETRY_OBSERVATION_READSET|status=%s|passed=%d|failed=%d|natural_gameplay=false" % ["PASS" if failed==0 else "FAIL",passed,failed])
	quit(0 if failed==0 else 1)