extends "res://tests/v076_natural_first_army_map_motion_base_v14.gd"
# Functional current-source candidate. All normal Main/new-game/buy/DBG inputs come from
# the frozen natural base. Exactly two extra OFFICIAL pacing intents test FIFO.
# Observer work contaminates frame timing: this leaf is NEVER an FPS comparison.
# E-only correction v2: preserve every original mutation proof, comparing the
# original consume-fee fields separately from later projection-witness binding.
# Source bindings include the current v14 base, Map, Board and Screen.
# Functional observers contaminate timings; no fluidity PASS is claimed.
const MP_SOURCE_PINS := {
  "res://scripts/ui/v075/v075_sample_game_screen.gd": "8C789DA68251468B04C45A6CE366B9E7FC7B3CAC2F1BA9D6C9BDD7AB42B09850",
  "res://scripts/ui/planet_map_view.gd": "96516D124D0EE6F58551FD2D8F37FF66AD88AA97880B965EA1773C1F21BC9D4F",
  "res://scripts/ui/planet_board.gd": "AFFEF3873FCD9E18D6D4229ED97D539B6BC1B4491835CD86CB8717146C21D266",
  "res://tests/v076_natural_first_army_map_motion_base_v14.gd": "858A873E22F4EB0E3DB7224EDFBD14801DB14E74EEF649287B03CACB371923E8",
  "res://scripts/v075_runtime/v075_runtime_owner.gd": "858D63A97E0A7CBC4860EA333AA51147B73BA17B64A5295C3412CC91EF66443B",
  "res://scripts/v075_runtime/v075_application_flow.gd": "916B9073CD6F68DAE276E9BB54A18D10C2AC4FFFE08DB93C6CA47EF0703CC05E",
  "res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd": "A69C16D54E2C978CCFF4468F459C15D10926AB3869E8FB462313D49E1D3FE734",
  "res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd": "C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB",
  "res://scripts/v07_semantic/v07_dbg_deck_core.gd": "09A9FE7EF7ADA808EF281F235A248C279036CD532B7D3068501C50E4EA14E50E",
  "res://scripts/v075/military/v075_military_mission_core.gd": "CE8899F979DA72DBEB3C62EC42D2ACBAD9EAF8CD53366C26C35F0037A972442B",
  "res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "B9EF5F9281F69ADD7797BE3B3BBF47E818CA4D4FDFF63855A095C661BC3DC1E3",
  "res://scripts/v076/simulation/v076_deterministic_kernel.gd": "4EDF2B638198DCFB642E85F33CE0E5358BCD9A2A30B05DDBC77CACFF4A92E639",
  "res://scenes/main.tscn": "6224984C80953C2CC01A067A35DCD4959539BD5916C022E6CEC91CF99B76EDCD"
}
const MP_REPORT := "military-projection-boundary-functional.json"
const MP_BYTE_LIMIT := 196608
const WithdrawalIdentity := preload("res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd")
const MissionCore := preload("res://scripts/v075/military/v075_military_mission_core.gd")
var _mp_connected := false
var _mp_checks := 0
var _mp_rows: Array[Dictionary] = []
var _mp_armed_ids: Dictionary = {}
var _mp_case: Dictionary = {}
var _mp_authority_at_pending: PackedByteArray = PackedByteArray()
var _mp_fee_at_pending: PackedByteArray = PackedByteArray()
var _mp_pause_id := ""
var _mp_resume_id := ""
var _mp_pause_frame := -1
var _mp_resume_frame := -1
var _mp_new_session: Dictionary = {}
var _mp_finishing := false

func _mp_check(ok: bool, label: String) -> bool:
	_mp_checks += 1
	if not ok:
		_fail("military projection boundary: " + label)
	return ok

func _run() -> void:
	for path: String in MP_SOURCE_PINS:
		_mp_check(FileAccess.get_sha256(path).to_upper() == MP_SOURCE_PINS[path], "exact current source " + path)
	_mp_check(OS.get_environment("V076_MILITARY_PROJECTION_CONTINUATION") == "1", "candidate explicitly ON only for this guarded process")
	if not _failures.is_empty():
		# Parent setup has not created a directory; do not fabricate its sources.
		print("V076_MILITARY_PROJECTION_BOUNDARY_FUNCTIONAL|status=FAIL|setup_source_or_flag_invalid")
		quit(1)
		return
	await super._run()

func _fa_on_pre_draw() -> void:
	super._fa_on_pre_draw()
	if _mp_connected or not is_instance_valid(_runtime) or not is_instance_valid(_flow):
		return
	_mp_connected = true
	_runtime.connect("combat_presentation_receipt_ready", _mp_on_combat_publication)
	_runtime.connect("map_projection_capture_ready", _mp_on_capture_reserved)
	_flow.connect("pacing_state_changed", _mp_on_pacing_applied)

func _mp_on_combat_publication(_receipt: Dictionary) -> void:
	if _mp_finishing or not _mp_case.is_empty():
		return
	var held: Dictionary = _runtime.get("_v076_military_projection_continuation") as Dictionary
	if str(held.get("phase", "")) != "armed":
		return
	var lease: Dictionary = held.get("lease", {}) as Dictionary
	var id: String = str(lease.get("submission_id", ""))
	if id.is_empty():
		return
	_mp_armed_ids[id] = Engine.get_process_frames()
	if _mp_rows.size() < 32:
		_mp_rows.append({"phase_observed": "armed", "process_frame": Engine.get_process_frames(), "submission_identity_hash": id.sha256_text()})

# Whole original mutation state is compared in memory and never exported.
# The three production operations must not rerun when only projection resumes.
func _mp_original_fee_witness_fields() -> Dictionary:
	# Keep all 17 ORIGINAL consume-reservation witness fields and their types.
	# Projection completion legitimately adds binding fields and changes its
	# whole witness fingerprint; those additions are asserted independently.
	var witness: Dictionary = _runtime.get("_v076_last_asset_consequence_witness") as Dictionary
	var fields: Dictionary = {}
	for key: String in ["schema", "reservation_id", "owner_player_id", "action", "outcome",
			"asset_revision_before", "asset_revision_after", "asset_quantities_before",
			"asset_quantities_after", "asset_delta_by_color", "reserved_asset_cost_by_color",
			"reservation_receipt_id", "reservation_receipt_fingerprint", "settlement_receipt_id",
			"settlement_receipt_fingerprint", "mission_receipt_fingerprint", "asset_debit_count"]:
		fields[key] = witness.get(key)
	return fields

func _mp_mutation_bytes() -> PackedByteArray:
	var dbgs: Dictionary = _runtime.get("_dbg_by_player") as Dictionary
	var states: Dictionary = {}
	for actor: Variant in dbgs:
		states[actor] = (dbgs[actor] as RefCounted).get("_state")
	return var_to_bytes({"asset": _runtime.get("_asset_state"), "reservations": _runtime.get("_v076_production_asset_reservations"), "claims": _runtime.get("_v076_production_military_submission_by_uid"), "dbgs": states, "facilities": _runtime.get("_facility_state"), "facility_damage_bridge": _runtime.get("_facility_damage_bridge_state"), "processed_damage": _runtime.get("_processed_facility_damage_intents"), "combat_history": _runtime.get("_combat_public_history"), "asset_witness_original_fee_fields": _mp_original_fee_witness_fields()})

func _mp_hex(bytes: PackedByteArray) -> String:
	var hash_context := HashingContext.new()
	hash_context.start(HashingContext.HASH_SHA256)
	hash_context.update(bytes)
	return hash_context.finish().hex_encode()

func _mp_count(key: String) -> int:
	var input_owner: Node = _flow.get("_v076_private_direct_action_owner") as Node
	var perf: Dictionary = input_owner.get("_private_completion_stage_performance") as Dictionary
	return int((perf.get(key, {}) as Dictionary).get("count", -1))

func _mp_on_capture_reserved(sequence: int) -> void:
	if _mp_finishing or not _mp_case.is_empty():
		return
	var held: Dictionary = _runtime.get("_v076_military_projection_continuation") as Dictionary
	if str(held.get("phase", "")) != "projection_pending" or int(held.get("reserved_sequence", -1)) != sequence:
		return # Unchanged ordinary projections are outside this test.
	var lease: Dictionary = (held.get("lease", {}) as Dictionary).duplicate(true)
	var id: String = str(lease.get("submission_id", ""))
	var kernel: Node = _flow.get("_v076_kernel") as Node
	var pending: Dictionary = kernel.call("pending_tick_consumer_snapshot", Callable(_flow, "_on_v076_tick_committed")) as Dictionary
	var domain: Dictionary = kernel.call("domain_state", "future.private_direct_action_input") as Dictionary
	var entry: Dictionary = (domain.get("submission_ledger", {}) as Dictionary).get(id, {}) as Dictionary
	var receipt: Dictionary = entry.get("mission_receipt", {}) as Dictionary
	var action: Dictionary = ((entry.get("root_payload", {}) as Dictionary).get("action_payload", {}) as Dictionary)
	var actor_id: String = str(entry.get("actor_id", ""))
	var card_id: String = str(action.get("card_instance_id", ""))
	var dbgs: Dictionary = _runtime.get("_dbg_by_player") as Dictionary
	var dbg: RefCounted = dbgs.get(actor_id) as RefCounted
	_mp_check(_mp_armed_ids.has(id), "real synchronous armed publication observed before reserved capture")
	_mp_check(pending.get("accepted") == true and bool(kernel.get("_tick_consumer_active")) and not bool(kernel.get("_tick_consumer_acknowledged")), "actual original Kernel consumer active and unacknowledged at reservation")
	_mp_check(not id.is_empty() and lease == (_flow.get("_v076_private_submission_lease") as Dictionary) and str(entry.get("phase", "")) == "WITHDRAWAL_READY", "lease is read from original Flow and detached genuine Kernel ledger")
	_mp_check(bool(MissionCore.receipt_validation_report(receipt).get("valid", false)) and str(receipt.get("outcome", "")) == "resolved" and int(receipt.get("allocated_damage_total", 0)) > 0, "actual positive resolved military mission; no handcrafted mission")
	var witness: Dictionary = _runtime.get("_v076_last_asset_consequence_witness") as Dictionary
	_mp_check(str(witness.get("reservation_id", "")) == str(entry.get("asset_reservation_id", "")) and witness.get("outcome") == "consumed" and int(witness.get("asset_debit_count", -1)) == 1, "original reservation witness proves one fee consumed for this actual mission")
	if not is_instance_valid(dbg):
		_mp_check(false, "real claimed actor DBG exists")
		return
	var dbg_state: Dictionary = dbg.get("_state") as Dictionary
	var withdrawal_id: String = WithdrawalIdentity.request_id(id, actor_id, card_id)
	var withdrawal: Dictionary = (dbg_state.get("receipt_journal", {}) as Dictionary).get(withdrawal_id, {}) as Dictionary
	_mp_check(withdrawal.get("success") == true and withdrawal.get("action_kind") == "play_card" and withdrawal.get("destination_zone") == "discard", "one original DBG withdrawal journal identity succeeds")
	var hand_count := 0
	var discard_count := 0
	for row: Variant in dbg_state.get("hand", []) as Array:
		if row is Dictionary and str((row as Dictionary).get("instance_id", "")) == card_id:
			hand_count += 1
	for row: Variant in dbg_state.get("discard", []) as Array:
		if row is Dictionary and str((row as Dictionary).get("instance_id", "")) == card_id:
			discard_count += 1
	_mp_check(hand_count == 0 and discard_count == 1, "actual purchased/drawn card left hand once and exists once in own discard")
	_mp_case = {"admitted_frame": Engine.get_process_frames(), "kernel_tick": int(kernel.call("current_tick")), "reserved_sequence": sequence, "source_session": str(held.get("projection_session", "")), "source_generation": int(held.get("generation", -1)), "lease": lease, "lease_hash": _mp_hex(var_to_bytes(lease)), "settlement_id": id, "mission_receipt_hash": str(receipt.get("receipt_fingerprint", "")), "damage_total": int(receipt.get("allocated_damage_total", 0)), "counts": {"consume_damage": _mp_count("consume_damage"), "asset_consume": _mp_count("asset_consume"), "unit_remove": _mp_count("unit_remove")}, "pace_before": int(_flow.get("_effective_playtest_pace_multiplier"))}
	_mp_fee_at_pending = var_to_bytes(_mp_original_fee_witness_fields())
	_mp_case["projection_count_before"] = int(held.get("projection_count_before", -1))
	_mp_case["original_fee_witness_sha256"] = _mp_hex(_mp_fee_at_pending)
	_mp_authority_at_pending = _mp_mutation_bytes()
	_mp_case["mutation_state_sha256"] = _mp_hex(_mp_authority_at_pending)
	_mp_rows.append({"phase_observed": "projection_pending", "process_frame": Engine.get_process_frames(), "kernel_tick": _mp_case["kernel_tick"], "reserved_sequence": sequence})
	# Exactly official inputs, no mutation/re-entry/caller-authored lease.
	var pause: Dictionary = _flow.call("issue_intent", "ui.pacing.set", {"multiplier": 0}) as Dictionary
	var resume: Dictionary = _flow.call("issue_intent", "ui.pacing.set", {"multiplier": 1}) as Dictionary
	_mp_pause_id = str(pause.get("intent_id", ""))
	_mp_resume_id = str(resume.get("intent_id", ""))
	var pause_response: Dictionary = _flow.call("submit_intent", pause) as Dictionary
	var resume_response: Dictionary = _flow.call("submit_intent", resume) as Dictionary
	_mp_check(pause_response.get("buffered") == true and not pause_response.has("accepted") and pause_response.get("authority_committed") == false, "Pause is transport-only while capture is pending")
	_mp_check(resume_response.get("buffered") == true and not resume_response.has("accepted") and resume_response.get("authority_committed") == false, "later Resume is buffered after Pause and cannot overtake")
	_mp_check(int(_flow.get("_effective_playtest_pace_multiplier")) == int(_mp_case["pace_before"]) and _mp_mutation_bytes() == _mp_authority_at_pending, "neither request changes pace or committed rule state before capture")

func _mp_on_pacing_applied(state: Dictionary) -> void:
	if _mp_finishing or _mp_case.is_empty() or _mp_resume_frame >= 0:
		return
	var multiplier: int = int(state.get("multiplier", -1))
	if multiplier != 0 and multiplier != 1:
		return
	var dispatch: Dictionary = _flow.get("_v076_projection_pacing_dispatch_intent") as Dictionary
	var expected: String = _mp_pause_id if multiplier == 0 else _mp_resume_id
	_mp_check(str(dispatch.get("intent_id", "")) == expected, "only the exact internally dequeued original pacing intent is applied")
	var frame: int = Engine.get_process_frames()
	var kernel: Node = _flow.get("_v076_kernel") as Node
	var records: Dictionary = _runtime.get("_v076_projection_records") as Dictionary
	var record: Dictionary = records.get(int(_mp_case["reserved_sequence"]), {}) as Dictionary
	_mp_check(frame > int(_mp_case["admitted_frame"]), "pacing waits for a later actual render frame")
	_mp_check(not bool(_runtime.call("v076_military_projection_continuation_pending_v1")) and record.get("reserved_capture") != true and record.get("snapshot") is Dictionary and not (record.get("snapshot", {}) as Dictionary).is_empty(), "same reserved sequence contains the completed original capture before pacing")
	_mp_check(str(record.get("session_id", "")) == str(_mp_case["source_session"]) and int(record.get("generation", -1)) == int(_mp_case["source_generation"]), "filled event snapshot retains original session and generation before later pace changes")
	# Both pacing requests dispatch synchronously inside the SAME withdrawal
	# cursor before ACK. Original Flow._process does NOT drain projection records
	# while this Tick is pending, so the filled reserved record still exists.
	var completed_witness: Dictionary = _runtime.get("_v076_last_asset_consequence_witness") as Dictionary
	_mp_check(var_to_bytes(_mp_original_fee_witness_fields()) == _mp_fee_at_pending,
			"projection binding preserves every original fee witness field and type")
	_mp_check(completed_witness.get("consequence_bound") == true
			and str(completed_witness.get("mission_receipt_fingerprint", "")) == str(_mp_case["mission_receipt_hash"])
			and int(completed_witness.get("asset_debit_count", -1)) == 1
			and int(completed_witness.get("projection_count_before", -1)) == int(_mp_case["projection_count_before"])
			and int(completed_witness.get("projection_count_after", -1)) == int(_mp_case["projection_count_before"]) + 1,
			"completed original consequence witness binds exactly one capture to the same consumed fee and mission")
	_mp_check(int(kernel.call("current_tick")) == int(_mp_case["kernel_tick"]) and _mp_mutation_bytes() == _mp_authority_at_pending, "projection/Pause/Resume cannot repeat damage, fee, withdrawal or advance the held Tick")
	for stage: String in _mp_case["counts"] as Dictionary:
		_mp_check(_mp_count(stage) == int((_mp_case["counts"] as Dictionary)[stage]), "no extra original " + stage + " invocation during projection continuation")
	if multiplier == 0:
		_mp_check(_mp_pause_frame < 0 and _mp_resume_frame < 0, "Pause is first applied pacing request")
		_mp_pause_frame = frame
	else:
		_mp_check(_mp_pause_frame >= 0 and frame > _mp_pause_frame, "Resume applies strictly after Pause on another render")
		_mp_resume_frame = frame
	_mp_rows.append({"phase_observed": "pacing_applied_after_capture", "multiplier": multiplier, "process_frame": frame, "kernel_tick": int(kernel.call("current_tick")), "capturing_directly_observed": false, "capturing_guard_success_inferred_from_original_filled_reserved_record": true})

func _mp_check_new_session() -> void:
	if _mp_case.is_empty() or not is_instance_valid(_flow):
		return
	_mp_check(int(_flow.get("_v076_ai_pending_tick")) == 0 and not bool(_flow.call("_v076_projection_barrier_active")), "completed original Tick ACK and public projection drain before new-session probe")
	if int(_flow.get("_v076_ai_pending_tick")) != 0 or bool(_flow.call("_v076_projection_barrier_active")):
		return
	var old_session: int = int(_flow.get("_session_sequence"))
	var old_match: String = str(_runtime.get("_match_id"))
	var original_mode: int = _flow.process_mode
	_flow.process_mode = Node.PROCESS_MODE_DISABLED # Test scheduling only; never authority injection.
	var request: Dictionary = _flow.call("issue_intent", "new_game.start", {"player_count": 4, "seed": 900626424, "map_seed": 900626424, "region_count": 6, "geography_complexity": "SIMPLE", "land_ocean_profile": "BALANCED"}) as Dictionary
	var start: Dictionary = _flow.call("submit_intent", request) as Dictionary
	_mp_check(start.get("accepted") == true, "fresh new session uses official standard new_game.start")
	if start.get("accepted") != true:
		_flow.process_mode = original_mode
		return
	_mp_check(int(_flow.get("_session_sequence")) == old_session + 1 and str(_runtime.get("_match_id")) != old_match, "actual genesis advances native session and match identities")
	_mp_check((_runtime.get("_v076_military_projection_continuation") as Dictionary).is_empty(), "new session has no old military continuation")
	var records: Dictionary = _runtime.get("_v076_projection_records") as Dictionary
	var old_record_count := 0
	for value: Variant in records.values():
		if value is Dictionary and str((value as Dictionary).get("session_id", "")) == str(_mp_case["source_session"]):
			old_record_count += 1
	_mp_check(old_record_count == 0, "no capture record from previous projection session survives")
	var input_owner: Node = _flow.get("_v076_private_direct_action_owner") as Node
	var before: PackedByteArray = _mp_mutation_bytes()
	# This is the exact old lease read from the real previous event. The negative
	# is OUTSIDE an active consumer; it does not claim an old-lease/new-live-Tick test.
	var rejected: Dictionary = _runtime.call("resume_v076_military_consequence_projection_pending", _flow, _mp_case["lease"], input_owner) as Dictionary
	_mp_check(rejected.get("accepted") == false and rejected.get("reason_code") == "military_projection_continuation_resume_invalid", "original API rejects stale old lease in fresh inactive session")
	_mp_check(_mp_mutation_bytes() == before, "stale resume changes no new-session fee/DBG/damage authority")
	_mp_new_session = {"official_start_accepted": start.get("accepted") == true, "old_session_sequence": old_session, "new_session_sequence": int(_flow.get("_session_sequence")), "match_identity_changed": str(_runtime.get("_match_id")) != old_match, "old_session_capture_count": old_record_count, "stale_resume_outside_active_consumer_accepted": rejected.get("accepted"), "new_session_state_unchanged_by_stale_resume": _mp_mutation_bytes() == before, "old_lease_during_new_active_tick_tested": false, "pending_teardown_tested": false}
	_flow.process_mode = original_mode

func _finish() -> void:
	if _finished or _mp_finishing:
		return
	_mp_finishing = true
	_fa_observing = false
	_mp_check(not _mp_case.is_empty(), "a real facility-military projection continuation was reached; generic army cue is insufficient")
	_mp_check(_mp_pause_frame >= 0 and _mp_resume_frame > _mp_pause_frame, "both requested pacing operations completed in original FIFO order")
	if _failures.is_empty():
		_mp_check_new_session()
	for path: String in MP_SOURCE_PINS:
		_mp_check(FileAccess.get_sha256(path).to_upper() == MP_SOURCE_PINS[path], "source unchanged after actual boundary run " + path)
	var public_case: Dictionary = _mp_case.duplicate(true)
	public_case.erase("lease")
	public_case.erase("settlement_id")
	var report: Dictionary = {"schema": "V076MilitaryProjectionBoundaryFunctionalV1", "status": "PASS" if _failures.is_empty() else "FAIL", "checks": _mp_checks, "failures": _failures, "source_pins": MP_SOURCE_PINS, "rows": _mp_rows, "case": public_case, "pause_applied_frame": _mp_pause_frame, "resume_applied_frame": _mp_resume_frame, "new_session": _mp_new_session, "normal_main_inputs_inherited": true, "extra_official_pacing_requests": 2 if not _mp_case.is_empty() else 0, "extra_official_new_game_after_completed_tick": 1 if not _mp_new_session.is_empty() else 0, "injected_hand_asset_or_auth_lease_count": 0, "capturing_phase_directly_observed": false, "capturing_evidence": "Filled same reserved sequence is accepted only by source-pinned original _capture_v076_local_projection when phase=capturing; infer guard traversal, not external phase sampling.", "pending_teardown_tested": false, "old_lease_during_new_active_tick_tested": false, "single_step_button_tested": false, "frame_timings_contaminated_by_functional_observers": true, "fluidity_claimed": false, "visual_acceptance": false}
	var text: String = JSON.stringify(report) + "\n"
	if not _capture_root.is_empty():
		if text.to_utf8_buffer().size() > MP_BYTE_LIMIT:
			_mp_check(false, "functional report refuses oversized 192 KiB output")
		else:
			var destination: String = _capture_root.path_join(MP_REPORT)
			var file: FileAccess = FileAccess.open(destination, FileAccess.WRITE)
			if file == null:
				_mp_check(false, "functional E report opens")
			else:
				file.store_string(text)
				file.close()
				_mp_check(FileAccess.get_file_as_bytes(destination) == text.to_utf8_buffer(), "whole functional report bytes read back after close")
	print("V076_MILITARY_PROJECTION_BOUNDARY_FUNCTIONAL|status=%s|checks=%d|pause_frame=%d|resume_frame=%d|pending_teardown_tested=false|FPS_claim=false" % ["PASS" if _failures.is_empty() else "FAIL", _mp_checks, _mp_pause_frame, _mp_resume_frame])
	super._finish()
