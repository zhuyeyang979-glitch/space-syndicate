extends SceneTree
# E-only pure rollback pre-read candidate fixture. Source guards require staged native paths. No engine run by this agent.
# Compare complete known authority and ALL final official receipt rows unchanged.
# Only two new unaccepted transport schemas are omitted from the sync comparison.
const MainScene := preload("res://scenes/main.tscn")
const RECEIPT_CHANNELS := {
	"receipt_ready": "application", "owner_private_receipt_ready": "private",
	"deck_lifecycle_presentation_receipt_ready": "deck", "track_presentation_receipt_ready": "track",
	"public_resolution_ready": "resolution", "final_settlement_presented": "final",
	"runtime_fault_presented": "fault", "playtest_observation_ready": "observation",
}
var checks := 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _copy(value: Variant) -> Variant:
	return value.duplicate(true) if value is Dictionary or value is Array else value
func intent(flow: Node, kind: String, parameters: Dictionary = {}) -> Dictionary:
	return flow.call("submit_intent", flow.call("issue_intent", kind, parameters)) as Dictionary
func _observe(flow: Node) -> Array:
	var rows: Array = []
	for signal_name in RECEIPT_CHANNELS:
		var channel := str(RECEIPT_CHANNELS[signal_name])
		flow.connect(signal_name, func(row: Dictionary) -> void: rows.append({"channel": channel, "receipt": row.duplicate(true)}))
	return rows
func _final_receipts(rows: Array) -> Array:
	var official: Array = []
	for row in rows:
		var receipt: Dictionary = row["receipt"]
		if str(receipt.get("schema", "")) in ["V076BufferedApplicationInputV1", "V076BufferedInputCancellationV1"]:
			check(receipt.get("authority_committed") == false and not receipt.has("accepted"), "excluded transport remains explicitly unaccepted")
			continue
		official.append(row.duplicate(true))
	return official
func _binding_proof(flow: Node, owner: Node, kernel: Node, pending_enabled: bool) -> bool:
	var ok: bool = flow.get_script().resource_path == "res://scripts/v075_runtime/v075_application_flow.gd" \
		and owner.get_script().resource_path == "res://scripts/v075_runtime/v075_runtime_owner.gd" \
		and kernel.get_script() == preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd") \
		and owner.get("_v076_projection_port") == flow and owner.get("_v076_time_kernel") == kernel \
		and owner.get_parent() == flow and kernel.get_parent() == flow \
		and bool(owner.get("_v076_world_time_enabled")) and int(kernel.call("current_tick")) == 0 \
		and bool(owner.call("can_v076_pend_submission_tick")) \
		and bool((flow.call("pending_submission_tick_snapshot") as Dictionary).get("candidate_enabled", false)) == pending_enabled
	check(ok, "authored script/scene identities, pristine world clock and constructed env eligibility")
	var connections := kernel.get_signal_connection_list("tick_committed")
	check(connections.size() == 1 and connections[0].get("callable") == Callable(flow, "_on_v076_tick_committed") and int(connections[0].get("flags", -1)) == 0, "one unique synchronous Flow consumer")
	return ok
func _capture_failed(flow: Node, owner: Node, rows: Array, label: String) -> bool:
	var pending: Dictionary = flow.call("pending_submission_tick_snapshot") as Dictionary
	if str(pending.get("fault_reason", "")).is_empty() and str(owner.get("_phase")) != "failed":
		return false
	_report_capture_fault(flow, owner, rows, label)
	return true
func _report_capture_fault(flow: Node, owner: Node, rows: Array, label: String) -> void:
	var reasons: Array[Dictionary] = []
	var fifo: Variant = flow.get("_v076_projection_fifo")
	if fifo is Array:
		for row: Variant in fifo as Array:
			if row is Dictionary and (row as Dictionary).get("payload") is Dictionary:
				var payload: Dictionary = (row as Dictionary).get("payload") as Dictionary
				if payload.has("reason_code"):
					reasons.append({"channel": str((row as Dictionary).get("kind", "")), "reason_code": str(payload.get("reason_code", "")), "accepted": payload.get("accepted"), "detail": payload.get("detail", {})})
	for row: Variant in rows:
		if row is Dictionary and (row as Dictionary).get("receipt") is Dictionary:
			var payload: Dictionary = (row as Dictionary).get("receipt") as Dictionary
			if payload.has("reason_code"):
				reasons.append({"channel": str((row as Dictionary).get("channel", "")), "reason_code": str(payload.get("reason_code", "")), "accepted": payload.get("accepted"), "detail": payload.get("detail", {})})
	var recent: Array[Dictionary] = []
	for index: int in range(maxi(0, reasons.size()-12), reasons.size()):
		recent.append(reasons[index])
	var last_error: Variant = null
	for property: Dictionary in owner.get_property_list():
		if str(property.get("name", "")) == "_last_error":
			last_error = owner.get("_last_error")
	print("V076_ROLLBACK_PREREAD_FIRST_FAULT|label=%s|owner_phase=%s|last_error=%s|snapshot=%s|recent_receipt_reasons=%s" % [label, str(owner.get("_phase")), JSON.stringify(last_error), JSON.stringify(flow.call("pending_submission_tick_snapshot")), JSON.stringify(recent)])
	check(false, "first fault or absolute deadline: "+label)
func _capture(pending_enabled: bool, schedule_gap: int, pre_read_enabled: bool = false) -> Dictionary:
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_ACQUISITION_BACKUP_PREREAD", "1" if pre_read_enabled else "")
	var native_stager: Script = load("res://scripts/presentation/v076_native_rollback_pre_read_stager.gd") as Script
	var before_diagnostic: Dictionary = native_stager.call("native_pre_read_diagnostics") as Dictionary
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "1" if pending_enabled else "")
	var main := MainScene.instantiate()
	var flow := main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED # Before _ready/process can run.
	root.add_child(main)
	for startup_frame in range(4):
		await process_frame
	var rows := _observe(flow)
	var started := intent(flow, "new_game.start", {"player_count": 8, "seed": 900626424,
		"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	check(bool(started.get("accepted", false)), "eight-seat real Main genesis")
	if bool(started.get("accepted", false)):
		for coach_ready_frame in range(4):
			await process_frame
		var screen: Node = main.get_node("V075GameScreen")
		var skip_buttons: Array[Node] = main.find_children("CoachSkipAll", "Button", true, false)
		for skip_node: Node in skip_buttons:
			var skip_button: Button = skip_node as Button
			if skip_button.is_visible_in_tree() and not skip_button.disabled:
				skip_button.emit_signal("pressed")
		for coach_fence_frame in range(6):
			await process_frame
		check(not bool(screen.get("_coach_pacing_gate_active")), "official CoachSkipAll closes the teaching pause gate")
		var menu: Node = main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
		check(menu != null and menu.has_method("close_to_table"), "authored initial menu lifecycle present")
		if menu != null and menu.has_method("close_to_table"):
			check(bool(menu.call("close_to_table")), "official initial main menu closed to active table")
		check(bool(intent(flow, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)), "official 1x pacing after initial menu release")
		for unused in range(3):
			await process_frame
		check(int(flow.get("_effective_playtest_pace_multiplier")) == 1, "1x effective pace before manual first Tick")
		check(flow.process_mode == Node.PROCESS_MODE_DISABLED, "framework process remains disabled during fixture")
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	if not bool(started.get("accepted", false)) or not owner.has_method("can_v076_pend_submission_tick") or not _binding_proof(flow, owner, kernel, pending_enabled):
		main.queue_free()
		await process_frame
		return {}
	var snapshot: Dictionary = flow.call("local_snapshot")
	var selected: Dictionary = {}
	for option in snapshot.get("legal_actions", []) as Array:
		if option is Dictionary and str((option as Dictionary).get("action_domain", "facility")) == "facility":
			selected = option as Dictionary
			break
	check(not selected.is_empty(), "one official Starter legal binding")
	# Identical IDs in both schedules/reference. Only admission time differs.
	var queue_intent: Dictionary = flow.call("issue_intent", "card.queue", {"card_instance_id": str(selected.get("card_instance_id", "")), "target_slot_id": str(selected.get("target_slot_id", ""))})
	var lock_intent: Dictionary = flow.call("issue_intent", "submission.lock", {})
	var absolute_deadline_usec: int = Time.get_ticks_usec() + 90000000
	flow.call("_process", 0.05)
	if _capture_failed(flow, owner, rows, "first_tick"):
		main.queue_free()
		await process_frame
		return {}
	var tick: int = int(kernel.call("current_tick"))
	var clock: int = int(owner.get("_clock_msec"))
	check(tick == 1 and clock == 50, "exact first committed Tick/decision clock")
	var diagnostic: Dictionary = flow.call("pending_submission_tick_snapshot")
	check(bool(diagnostic.get("consumer_pending", false)) == pending_enabled, "explicit opt-in marker; default synchronous marker")
	if pending_enabled:
		check(int(diagnostic.get("pending_nonce", 0)) > 0, "live continuation nonce")
		var queued: Dictionary = flow.call("submit_intent", queue_intent)
		var locked: Dictionary = flow.call("submit_intent", lock_intent)
		check(bool(queued.get("buffered", false)) and not queued.has("accepted") and bool(locked.get("buffered", false)), "queue and lock transport only in exact FIFO order")
		check((owner.get("_queued_by_player") as Dictionary).get(owner.call("local_player_id"), []).is_empty(), "no early local card authority write")
		var steps := 0
		while bool((flow.call("pending_submission_tick_snapshot") as Dictionary).get("consumer_pending", false)) and steps < 2000 and Time.get_ticks_usec() < absolute_deadline_usec:
			for unused in range(schedule_gap):
				await process_frame
			flow.call("_process", 0.0)
			if _capture_failed(flow, owner, rows, "pending_resume"):
				main.queue_free()
				await process_frame
				return {}
			check(int(kernel.call("current_tick")) == tick and int(owner.get("_clock_msec")) == clock, "frame gaps preserve Tick/decision clock")
			steps += 1
		if steps >= 2000 or Time.get_ticks_usec() >= absolute_deadline_usec:
			_report_capture_fault(flow, owner, rows, "pending_resume_absolute_90s_deadline")
			main.queue_free()
			await process_frame
			return {}
		check(steps < 2000 and str((flow.call("pending_submission_tick_snapshot") as Dictionary).get("fault_reason", "")).is_empty(), "finite continuation without fault")
		var drain := 0
		while bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) and drain < 2000 and Time.get_ticks_usec() < absolute_deadline_usec:
			flow.call("_process", 0.0)
			await process_frame
			drain += 1
		if drain >= 2000 or Time.get_ticks_usec() >= absolute_deadline_usec:
			_report_capture_fault(flow, owner, rows, "projection_drain_absolute_90s_deadline")
			main.queue_free()
			await process_frame
			return {}
		check(drain < 2000, "complete AI output drain before official human input admission")
	# Pacing receipt is at the SAME final official receipt boundary in all runs.
	check(bool(intent(flow, "ui.pacing.set", {"multiplier": 0}).get("accepted", false)), "Pause after complete AI output and before human input")
	if pending_enabled:
		var drain := 0
		while int((flow.call("pending_submission_tick_snapshot") as Dictionary).get("buffered_input_count", 0)) > 0 and drain < 64 and Time.get_ticks_usec() < absolute_deadline_usec:
			flow.call("_process", 0.0)
			await process_frame
			drain += 1
		if drain >= 64 or Time.get_ticks_usec() >= absolute_deadline_usec:
			_report_capture_fault(flow, owner, rows, "human_fifo_absolute_90s_deadline")
			main.queue_free()
			await process_frame
			return {}
		check(drain < 64, "buffered human inputs admitted once while paused without a new Tick")
	else:
		check(bool((flow.call("submit_intent", queue_intent) as Dictionary).get("accepted", false)), "sync reference official queue")
		check(bool((flow.call("submit_intent", lock_intent) as Dictionary).get("accepted", false)), "sync reference official lock")
	check(not bool(owner.get("_v076_ai_pending_lane_active")) and (owner.get("_v076_ai_pending_state") as Dictionary).is_empty(), "Owner continuation fully cleared after complete round")
	check(owner.get("_v076_native_acquisition_cursor") == null and (owner.get("_v076_native_acquisition_plan") as Dictionary).is_empty(), "pure backup storage completely cleared at final ACK")
	var after_diagnostic: Dictionary = native_stager.call("native_pre_read_diagnostics") as Dictionary
	var captured_leaves: int = int(after_diagnostic.get("completed_delegate_capture_count", 0)) - int(before_diagnostic.get("completed_delegate_capture_count", 0))
	var consumed_providers: int = int(after_diagnostic.get("consumed_provider_count", 0)) - int(before_diagnostic.get("consumed_provider_count", 0))
	check(captured_leaves > 0 and consumed_providers > 0 if pre_read_enabled else captured_leaves == 0 and consumed_providers == 0, "source-bound native pre-read actually exercised when ON, absent when OFF")
	print("V076_ROLLBACK_PRE_READ_ROUTE|enabled=%s|leaves=%d|consumed=%d|before=%s|after=%s" % [str(pre_read_enabled), captured_leaves, consumed_providers, JSON.stringify(before_diagnostic), JSON.stringify(after_diagnostic)])
	var complete: Dictionary = kernel.call("capture_snapshot")
	check(bool(complete.get("accepted", false)), "complete checkpoint after final ACK")
	var authority := _raw_authority(owner)
	authority["_ai_submission_started"] = owner.get("_ai_submission_started")
	authority["_v076_last_committed_tick"] = owner.get("_v076_last_committed_tick")
	authority["kernel_complete_snapshot"] = complete.get("snapshot", {})
	var official := _final_receipts(rows)
	var final_pending: Dictionary = flow.call("pending_submission_tick_snapshot")
	var tick_performance: Dictionary = final_pending.get("last_completed_tick_performance", {}) as Dictionary
	if pending_enabled:
		check(int(tick_performance.get("tick", 0)) == tick and int(tick_performance.get("cpu_usec", 0)) > 0 and int(tick_performance.get("max_step_usec", 0)) > 0 and int(tick_performance.get("step_count", 0)) > 0, "actual complete Tick numeric performance counters")
	print("V076_ROLLBACK_PREREAD_COMPLETE_TICK|pending=%s|preread=%s|gap=%d|tick=%d|cpu_usec=%d|max_step_usec=%d|step_count=%d|wall_usec=%d" % [str(pending_enabled), str(pre_read_enabled), schedule_gap, tick, int(tick_performance.get("cpu_usec", -1)), int(tick_performance.get("max_step_usec", -1)), int(tick_performance.get("step_count", -1)), int(tick_performance.get("wall_usec", -1))])
	print("V076_PENDING_ACTUAL_MAIN_SCHEDULE|pending=%s|gap=%d|official_receipts=%d|transport_receipts=%d|diagnostic=%s" % [str(pending_enabled), schedule_gap, official.size(), rows.size()-official.size(), JSON.stringify(flow.call("pending_submission_tick_snapshot"))])
	main.queue_free()
	for unused in range(4):
		await process_frame
	return {"authority": authority, "official_receipts": official, "raw_receipts": rows, "tick_performance": tick_performance}
func run() -> void:
	var saved_pending: String = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING")
	var saved_worker: String = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	var saved_pre_read: String = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_ACQUISITION_BACKUP_PREREAD")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "")
	var first: Dictionary = await _capture(true, 1, true)
	if first.is_empty():
		_finish_run(saved_pending, saved_worker, saved_pre_read)
		return
	var second: Dictionary = await _capture(true, 3, true)
	if second.is_empty():
		_finish_run(saved_pending, saved_worker, saved_pre_read)
		return
	var pending_reference: Dictionary = await _capture(true, 1, false)
	if pending_reference.is_empty():
		_finish_run(saved_pending, saved_worker, saved_pre_read)
		return
	var pending_reference_gap3: Dictionary = await _capture(true, 3, false)
	if pending_reference_gap3.is_empty():
		_finish_run(saved_pending, saved_worker, saved_pre_read)
		return
	var reference: Dictionary = await _capture(false, 0, false)
	if reference.is_empty():
		_finish_run(saved_pending, saved_worker, saved_pre_read)
		return
	if not first.is_empty() and not second.is_empty() and not reference.is_empty() and not pending_reference.is_empty() and not pending_reference_gap3.is_empty():
		check(var_to_bytes(first["authority"]) == var_to_bytes(second["authority"]), "two pre-read frame schedules: complete typed Owner/native/Kernel authority incl RNG")
		check(var_to_bytes(reference["authority"]) == var_to_bytes(first["authority"]), "original default synchronous vs pre-read: complete typed Owner/native/Kernel authority incl RNG")
		check(var_to_bytes(pending_reference["authority"]) == var_to_bytes(first["authority"]), "original pending-only vs pre-read: complete typed Owner/native/Kernel authority incl RNG")
		check(JSON.stringify(first["authority"], "", true) == JSON.stringify(second["authority"], "", true), "two frame schedules: exact complete JSON authority")
		check(JSON.stringify(reference["authority"], "", true) == JSON.stringify(first["authority"], "", true), "default synchronous vs pre-read: complete JSON authority")
		check(var_to_bytes(first["raw_receipts"]) == var_to_bytes(second["raw_receipts"]), "two schedules: exact raw typed receipt channel/FIFO/content including transport")
		check(var_to_bytes(pending_reference["raw_receipts"]) == var_to_bytes(first["raw_receipts"]), "pending-only vs pre-read: exact raw typed receipt channel/FIFO/content including transport")
		check(var_to_bytes(pending_reference_gap3["authority"]) == var_to_bytes(second["authority"]), "same gap3 pending-only vs pre-read: complete typed authority incl RNG")
		check(var_to_bytes(pending_reference_gap3["raw_receipts"]) == var_to_bytes(second["raw_receipts"]), "same gap3 pending-only vs pre-read: exact raw typed receipt channel/FIFO/content")
		for pair: Array in [[first, pending_reference], [second, pending_reference_gap3]]:
			var candidate_perf: Dictionary = (pair[0] as Dictionary).get("tick_performance", {}) as Dictionary
			var reference_perf: Dictionary = (pair[1] as Dictionary).get("tick_performance", {}) as Dictionary
			print("V076_ROLLBACK_PREREAD_PERFORMANCE_PAIR|candidate=%s|reference=%s|cpu_delta_usec=%d|max_atom_delta_usec=%d|step_delta=%d" % [JSON.stringify(candidate_perf), JSON.stringify(reference_perf), int(candidate_perf.get("cpu_usec", 0))-int(reference_perf.get("cpu_usec", 0)), int(candidate_perf.get("max_step_usec", 0))-int(reference_perf.get("max_step_usec", 0)), int(candidate_perf.get("step_count", 0))-int(reference_perf.get("step_count", 0))])
		check(var_to_bytes(reference["official_receipts"]) == var_to_bytes(first["official_receipts"]), "default synchronous vs pre-read: exact full official receipt channel/FIFO/content; two unaccepted transport schemas only excluded")
	_finish_run(saved_pending, saved_worker, saved_pre_read)
func _finish_run(saved_pending: String, saved_worker: String, saved_pre_read: String) -> void:
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", saved_pending)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", saved_worker)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_ACQUISITION_BACKUP_PREREAD", saved_pre_read)
	print("V076_NATIVE_ROLLBACK_PREREAD_ACTUAL_MAIN_PAIRED|status=%s|checks=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)

func _raw_authority(owner: Node) -> Dictionary:
	# Full authority values, no removal of fields or performance-derived state.
	# Native diagnostic counters are collected separately below, outside timers.
	var fields := [
		"_match_id", "_seed", "_phase", "_batch_number", "_clock_msec",
		"_opened_at_msec", "_submission_deadline_msec", "_player_ids",
		"_hidden_order", "_submission_identity_sequence", "_asset_state",
		"_asset_balances", "_facility_state", "_facility_slots", "_solar_state",
		"_region_sunlit", "_queued_by_player", "_locked_by_player",
		"_maintenance_done", "_public_history", "_public_progress_points",
		"_final_settlement", "_runtime_error_count", "_invalid_action_count",
		"_invalid_action_reasons", "_nonfinite_count", "_hidden_info_violation_count",
		"_dual_authority_count", "_combat_monster_purchase_count",
		"_combat_first_monster_purchase_batch", "_combat_military_purchase_count",
		"_combat_first_military_purchase_batch", "_v075_acquisition_opportunities",
		"_v075_acquisition_last_domain", "_v075_acquisition_facility_count",
		"_v075_acquisition_monster_count", "_v075_acquisition_military_count",
		"_v075_acquisition_facility_since_combat",
		"_v075_acquisition_last_combat_opportunity", "_v075_acquisition_deferred_count",
		"_v075_acquisition_hook_count", "_v075_acquisition_rejection_count",
		"_v075_acquisition_no_mutation_violation_count",
		"_v076_deck_lifecycle_lineage_failure_count", "_v076_deck_lifecycle_receipt_count",
		"_v076_deck_lifecycle_receipt_ids", "_v076_deck_lifecycle_duplicate_count",
		"_v076_deck_lifecycle_collision_count", "_v075_ai_public_action_by_actor",
		"_v075_ai_observation_count_by_actor", "_v075_ai_observation_witness_by_actor",
		"_v075_ai_observation_witness_sequence", "_v075_ai_public_action_sequence",
		"_combat_ai_private_skill_count", "_combat_ai_military_region_count",
		"_combat_ai_military_monster_count", "_combat_ai_invalid_target_count",
	]
	var values: Dictionary = {}
	for field in fields:
		values[field] = _copy(owner.get(field))
	var track: Object = owner.get("_track_core")
	values["track_raw_state"] = _copy(track.get("_state"))
	values["track_save_complete"] = track.call("save_state_v1")
	values["dbg_raw_states"] = {}
	values["dbg_full_checkpoints"] = {}
	var dbg_by_player: Dictionary = owner.get("_dbg_by_player")
	for actor in owner.get("_player_ids"):
		var dbg: Object = dbg_by_player[actor]
		values["dbg_raw_states"][actor] = _copy(dbg.get("_state"))
		values["dbg_full_checkpoints"][actor] = dbg.call("capture_checkpoint_v1")
	values["cash_full_checkpoints"] = {}
	var cash_by_player: Dictionary = owner.get("_cash_by_player")
	for actor in cash_by_player:
		values["cash_full_checkpoints"][actor] = cash_by_player[actor].call("capture_checkpoint_v1")
	var combat: Object = owner.get("_combat_owner")
	values["combat_full_checkpoint_state"] = combat.call("_checkpoint_state")
	return values


