extends Node

# Opt-in diagnostic observer only. No gameplay calls, authority writes or pixels.
const OWNER_KEYS := [
	"ai_legacy_acquire", "ai_acquire_facts", "ai_acquire_facts_track_read",
	"ai_acquire_facts_asset_read", "ai_acquire_policy", "ai_acquire_supply_proof_before",
	"ai_acquire_full_commit", "ai_acquire_supply_proof_after", "ai_acquire_private_before",
	"ai_acquire_v075_track_read", "ai_acquire_super_authority", "ai_acquire_private_after",
	"ai_acquire_presentation", "ai_acquire_v074_track_read", "ai_acquire_v073_track_read",
	"ai_acquire_source_identity", "ai_acquire_intent", "ai_acquire_port_binding",
	"ai_acquire_native_prepare", "ai_acquire_native_commit", "ai_acquire_local_publication",
]
const FLOW_KEYS := ["runtime_consume", "tick_callback"]
const ROW_CAP := 2048
var _screen: Node
var _runtime: Node
var _flow: Node
var _surface: Node
var _confirm: Control
var _path := ""
var _confirm_usec := 0
var _finish_usec := 0
var _last_post := 0
var _last_pre := 0
var _intent_id := ""
var _receipt_id := ""
var _native_id := ""
var _selected := ""
var _target: Dictionary = {}
var _prior: Dictionary = {}
var _rows: Array[Dictionary] = []
var _long: Array[Dictionary] = []
var _count := 0
var _max := 0
var _sum := 0
var _omitted := 0
var _long_omitted := 0
var _over := {"33000": 0, "33334": 0, "50000": 0, "100000": 0, "250000": 0, "500000": 0, "1000000": 0}
var _observer_count := 0
var _observer_total := 0
var _observer_max := 0
var _finished := false
var _finish_evidence: Dictionary = {}
var _enabled := false

func _ready() -> void:
	set_process_input(false)
	if OS.get_environment("V076_AI_PURCHASE_FRAME_PROBE") != "1":
		return
	_path = OS.get_environment("V076_AI_PURCHASE_FRAME_REPORT").replace("\\", "/")
	if FileAccess.file_exists(_path) and str(get_tree().get_meta("v076_ai_purchase_probe_completed_path", "")) == _path:
		return
	if not _path.is_absolute_path() or not _path.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or FileAccess.file_exists(_path):
		push_error("AI purchase probe requires a fresh guarded E report")
		return
	var main := get_parent()
	_screen = main.get_node_or_null("V075GameScreen")
	_flow = main.get_node_or_null("V075RuntimeComposition")
	_runtime = main.get_node_or_null("V075RuntimeComposition/V075RuntimeOwner")
	_surface = main.get_node_or_null("V075GameScreen/RootMargin/Shell/TableArea/V075RightSidebar/V075CombatStackHost/V075CombatOverlay/Margin/Rows/SurfaceHost/CombatSurface")
	_confirm = main.find_child("CurrentActionConfirmButton", true, false) as Control
	if not is_instance_valid(_screen) or not is_instance_valid(_flow) or not is_instance_valid(_runtime) or not is_instance_valid(_surface) or not is_instance_valid(_confirm):
		push_error("AI purchase probe could not bind actual candidate controls")
		return
	_screen.connect("application_intent_requested", _on_intent)
	_flow.connect("combat_presentation_cue_ready", _on_cue)
	_surface.connect("combat_observatory_animation_finished", _on_finish)
	RenderingServer.frame_pre_draw.connect(_pre_draw)
	RenderingServer.frame_post_draw.connect(_post_draw)
	_enabled = true
	set_process_input(true)

func _input(event: InputEvent) -> void:
	if _confirm_usec > 0 or not event is InputEventMouseButton:
		return
	var mouse := event as InputEventMouseButton
	if mouse.button_index != MOUSE_BUTTON_LEFT or mouse.pressed:
		return
	if str(_screen.get("_current_action_mode")) != "military" or not _confirm.is_visible_in_tree() or bool(_confirm.get("disabled")) or not _confirm.get_global_rect().has_point(mouse.position):
		return
	var binding := _screen.get("_pending_confirm_binding") as Dictionary
	if str(binding.get("task_kind", "")) != "assault_region":
		return
	_selected = str(_screen.get("_selected_card_id"))
	if _selected.is_empty() or str(binding.get("card_instance_id", "")) != _selected:
		return
	_target = binding.duplicate(true)
	_confirm_usec = Time.get_ticks_usec()

func _on_intent(intent: Dictionary) -> void:
	if _confirm_usec == 0 or not _intent_id.is_empty() or str(intent.get("intent_kind", "")) != "combat.military_mission.select":
		return
	var parameters := intent.get("parameters", {}) as Dictionary
	if str(parameters.get("card_instance_id", "")) != _selected or str(parameters.get("task_kind", "")) != "assault_region":
		return
	for field: String in ["owner_player_id", "target_region_id", "target_slot_id"]:
		if _target.has(field) and str(parameters.get(field, "")) != str(_target[field]):
			return
	_intent_id = str(intent.get("intent_id", ""))
	if _intent_id.is_empty():
		return
	_native_id = "combat.mission.v076.production.military.%s.resolution" % _intent_id

func _on_cue(cue: Dictionary) -> void:
	if _native_id.is_empty() or str(cue.get("source_receipt_id", "")) != _native_id or str(cue.get("event_kind", "")) != "military_region_assault":
		return
	_receipt_id = str(cue.get("presentation_receipt_id", ""))

func _on_finish(receipt_id: String, evidence: Dictionary) -> void:
	if _receipt_id.is_empty() or receipt_id != _receipt_id or _finish_usec > 0 or str(evidence.get("completion_reason", "")) != "tween_completed":
		return
	_finish_usec = Time.get_ticks_usec()
	_finish_evidence = evidence.duplicate(true)

func _pre_draw() -> void:
	_last_pre = Time.get_ticks_usec()

func _post_draw() -> void:
	if _finished:
		return
	var began := Time.get_ticks_usec()
	var gap := began - _last_post if _last_post > 0 else 0
	var changed: Dictionary = {}
	var owner := _runtime.get("_combat_projection_performance") as Dictionary
	var flow := _flow.get("_combat_frame_performance") as Dictionary
	for group in ["owner", "flow"]:
		var keys: Array = OWNER_KEYS if group == "owner" else FLOW_KEYS
		var counters: Dictionary = owner if group == "owner" else flow
		for key: String in keys:
			if not counters.has(key):
				continue
			var row := counters[key] as Dictionary
			_delta(changed, group + "." + key, row)
	var port := _runtime.get("_track_port") as Object
	if is_instance_valid(port):
		var port_counters: Variant = port.get("_v076_actor_capture_performance")
		if port_counters is Dictionary:
			for key: String in port_counters:
				_delta(changed, "port." + key, port_counters[key] as Dictionary)
	var track := _runtime.get("_track_core") as Object
	if is_instance_valid(track):
		var track_counters: Variant = track.get("_acquisition_operation_performance")
		if track_counters is Dictionary:
			for key: String in track_counters:
				_delta(changed, "track." + key, track_counters[key] as Dictionary)
	if _confirm_usec > 0 and gap > 0:
		_count += 1
		_max = maxi(_max, gap)
		_sum += gap
		for threshold: String in _over:
			_over[threshold] += 1 if gap > int(threshold) else 0
		var sample := {"interval_usec": gap, "post_usec": began, "prior_post_usec": _last_post, "pre_draw_usec": _last_pre, "process_frame": Engine.get_process_frames(), "drawn": Engine.get_frames_drawn()}
		if _rows.size() < ROW_CAP:
			_rows.append(sample)
		else:
			_omitted += 1
		if gap > 33000 or changed.has("owner.ai_legacy_acquire"):
			if _long.size() < 128:
				var detail := sample.duplicate()
				detail["primitive_section_deltas"] = changed
				_long.append(detail)
			else:
				_long_omitted += 1
	_last_post = began
	var cost := Time.get_ticks_usec() - began
	_observer_count += 1
	_observer_total += cost
	_observer_max = maxi(_observer_max, cost)
	if _finish_usec > 0 and began >= _finish_usec + 4000000:
		_complete("COMPLETE")

func _delta(changed: Dictionary, key: String, row: Dictionary) -> void:
	if not row.has("count") or not row.has("total_usec"):
		return
	var current := {"count": int(row["count"]), "total_usec": int(row["total_usec"])}
	if _confirm_usec > 0 and _prior.has(key):
		var previous := _prior[key] as Dictionary
		var count := int(current["count"]) - int(previous["count"])
		var usec := int(current["total_usec"]) - int(previous["total_usec"])
		if count > 0 or usec > 0:
			changed[key] = {"delta_count": count, "delta_total_usec": usec, "last_usec": int(row.get("last_usec", 0))}
	_prior[key] = current

func _complete(status: String) -> void:
	if _finished:
		return
	_finished = true
	set_process_input(false)
	if RenderingServer.frame_pre_draw.is_connected(_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_pre_draw)
	if RenderingServer.frame_post_draw.is_connected(_post_draw):
		RenderingServer.frame_post_draw.disconnect(_post_draw)
	var report := {"schema": "v076.ai_purchase_actual_hub_draw_probe.v1", "status": status, "scope": "real military Confirm mouse release through same receipt Tween finish plus four wall seconds", "main_scene": get_parent().scene_file_path, "observer_sha256": FileAccess.get_sha256(get_script().resource_path), "native_single_detach_flag": OS.get_environment("V076_NATIVE_TRACK_FINGERPRINT_SINGLE_DETACH"), "native_single_detach_active": OS.get_environment("V076_NATIVE_TRACK_FINGERPRINT_SINGLE_DETACH") == "1", "candidate_sha256": FileAccess.get_sha256(get_parent().scene_file_path), "window": {"x": get_window().size.x, "y": get_window().size.y}, "confirm_usec": _confirm_usec, "visual_finish_usec": _finish_usec, "ended_usec": Time.get_ticks_usec(), "selected_card_instance_id": _selected, "target_binding": _target, "intent_id": _intent_id, "native_receipt_id": _native_id, "presentation_receipt_id": _receipt_id, "finish_evidence": _finish_evidence, "draw_interval_count": _count, "interval_sum_usec": _sum, "max_draw_gap_usec": _max, "threshold_counts": _over, "draw_rows": _rows, "long_draw_rows": _long, "omitted_draw_rows": _omitted, "omitted_long_rows": _long_omitted, "pixel_readbacks": 0, "authority_writes": 0, "diagnostic_snapshots_per_frame": 0, "observer_count": _observer_count, "observer_total_usec": _observer_total, "observer_max_usec": _observer_max, "nested_timings_must_not_be_summed": true, "os_focus_accepted": false}
	var text := JSON.stringify(report) + "\n"
	if text.to_utf8_buffer().size() > 1048576:
		push_error("AI purchase bounded diagnostic report exceeds 1MiB")
		return
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		push_error("AI purchase diagnostic output unavailable")
		return
	file.store_string(text)
	file.flush()
	file.close()
	if FileAccess.get_file_as_string(_path) != text:
		push_error("AI purchase diagnostic byte readback failed")
		return
	if status == "COMPLETE":
		get_tree().set_meta("v076_ai_purchase_probe_completed_path", _path)

func _exit_tree() -> void:
	if _enabled and not _finished and _confirm_usec > 0:
		_complete("INCOMPLETE")

