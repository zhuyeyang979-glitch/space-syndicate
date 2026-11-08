extends SceneTree
## Owner capture type preflight only. Uses the real candidate Main and original
## validated Flow new_game.start / ui.pacing.set APIs. No actions/resources/
## cards are injected, no save file is written and no restore/visual claim is made.
const Main := preload("res://scenes/candidates/V076NativeEconomicSaveMain.tscn")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const LegacyCodec := preload("res://scripts/v076/save/v076_candidate_legacy_authority_codec.gd")
const Profile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const FIELDS := ["schema", "scope", "privacy_scope", "identity", "lifecycle", "ai", "native_owner", "witnesses", "track", "dbg", "asset", "public_batch", "facility", "solar", "acquisition", "native", "native_install", "time_authority", "victory_authority", "combat"]
var checks: Array = []
var diagnostics: Array = []
var application: Node
var flow: Node
var owner: Node
var deadline: int
var capture_reason: String = ""

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	deadline = Time.get_ticks_msec() + 60000
	var profile_path: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	_check("isolated_E_profile", profile_path.to_lower().begins_with("e:/spacesyndicatedata/profiles/"))
	if not profile_path.to_lower().begins_with("e:/spacesyndicatedata/profiles/"):
		capture_reason = "preflight_requires_isolated_E_profile"
		_finish()
		return
	application = Main.instantiate()
	root.add_child(application)
	current_scene = application
	flow = application.get_node("V075RuntimeComposition")
	owner = flow.get_node("V075RuntimeOwner")
	while not bool(flow.get("_composition_ready")) and Time.get_ticks_msec() < deadline:
		await process_frame
	_check("real_candidate_Main", application.scene_file_path == "res://scenes/candidates/V076NativeEconomicSaveMain.tscn")
	_check("original_composition_ready", bool(flow.get("_composition_ready")))
	_check("candidate_Owner_script", owner.get_script().resource_path == "res://scripts/v076/save/v076_native_economic_run_owner_candidate.gd")
	if not bool(flow.get("_composition_ready")):
		capture_reason = "preflight_composition_not_ready"
		_finish()
		return
	var started: Dictionary = flow.call("submit_intent", {
		"intent_id": "qa.owner.capture.preflight.new_game", "intent_kind": "new_game.start",
		"parameters": {"player_count": 6, "seed": 900626764, "map_seed": 900626764,
			"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
			"standard_economic_mode": Profile.PROFILE_ID},
	}) as Dictionary
	_check("original_validated_new_game_accepted", started.get("accepted") == true)
	if started.get("accepted") != true:
		capture_reason = str(started.get("reason_code", "preflight_new_game_rejected"))
		_finish()
		return
	# Let deferred startup/open-menu and normal coach creation finish. Close
	# their actual UI gates before requesting pace; do not write pause internals.
	for index in range(4):
		await process_frame
	var menu: Node = application.get_node("CommercialMenuLifecycleApplicationFlowController")
	_check("original_menu_close_to_table", menu.call("close_to_table") == true)
	for index in range(4):
		await process_frame
	var coach_skip: Button = application.find_child("CoachSkipAll", true, false) as Button
	_check("normal_coach_skip_control_exists", coach_skip != null)
	if coach_skip != null:
		coach_skip.pressed.emit()
	for index in range(4):
		await process_frame
	var running_intent: Dictionary = flow.call("issue_intent", "ui.pacing.set", {"multiplier": 1}) as Dictionary
	var running: Dictionary = flow.call("submit_intent", running_intent) as Dictionary
	_check("original_running_pace_accepted", running.get("accepted") == true)
	if running.get("accepted") != true:
		capture_reason = str(running.get("reason_code", "preflight_running_pace_rejected"))
		_finish()
		return
	# Let the original pacing produce and acknowledge a real first complete Tick.
	# Do not skip AI, inject clock input, reset remainder or publish a fake receipt.
	while Time.get_ticks_msec() < deadline:
		if int(owner.get("_v076_last_committed_tick")) >= 1 \
				and str(flow.call("_candidate_complete_boundary_reason")).is_empty():
			break
		if str(owner.get("_phase")) in ["failed", "settled"]:
			break
		await process_frame
	var boundary: String = str(flow.call("_candidate_complete_boundary_reason"))
	_check("original_complete_tick_boundary", int(owner.get("_v076_last_committed_tick")) >= 1 and boundary.is_empty())
	if int(owner.get("_v076_last_committed_tick")) < 1 or not boundary.is_empty():
		capture_reason = boundary if not boundary.is_empty() else "preflight_first_tick_not_committed"
		_finish()
		return
	var paused: Dictionary = flow.call("submit_intent", {
		"intent_id": "qa.owner.capture.preflight.pause", "intent_kind": "ui.pacing.set",
		"parameters": {"multiplier": 0},
	}) as Dictionary
	_check("original_pause_accepted", paused.get("accepted") == true)
	if paused.get("accepted") != true:
		capture_reason = str(paused.get("reason_code", "preflight_pause_rejected"))
		_finish()
		return
	for index in range(4):
		await process_frame
	boundary = str(flow.call("_candidate_complete_boundary_reason"))
	_check("paused_complete_boundary", boundary.is_empty() and int(flow.get("_playtest_pace_multiplier")) == 0)
	_check("standard_nonchapter_profile", str(owner.get("_v076_commodity_policy")) == Profile.PROFILE_ID and (owner.get("_v076_chapter_start_contract") as Dictionary).is_empty())
	if not boundary.is_empty():
		capture_reason = boundary
		_finish()
		return
	# These probes stay in this private test process. Only reason/type/domain
	# metadata is emitted; no card, target, hidden order, value or receipt leaves.
	for row in [["lifecycle", "_candidate_lifecycle"], ["ai", "_candidate_ai"],
			["native_owner", "_candidate_native_owner"], ["witnesses", "_candidate_witnesses"]]:
		var section: Dictionary = owner.call(row[1]) as Dictionary
		var checked: Dictionary = Codec.validate(section)
		diagnostics.append({"topdomain": row[0], "reason": str(checked.get("reason", "")),
			"type": str(checked.get("type", "")), "integer_pure": Wire.pure(section)})
	var before_tick: int = int(owner.get("_v076_last_committed_tick"))
	var captured: Dictionary = owner.call("save_candidate_capture_state") as Dictionary
	capture_reason = str(captured.get("reason_code", "preflight_capture_missing_reason"))
	_check("Owner_capture_accepted", captured.get("accepted") == true)
	_check("capture_did_not_advance_Tick", int(owner.get("_v076_last_committed_tick")) == before_tick)
	if captured.get("accepted") == true:
		var state: Dictionary = captured.state
		_check("exact20_sections", state.size() == 20 and Wire.closed(state, FIELDS))
		_check("all_sections_integer_pure", Wire.pure(state))
		var checked: Dictionary = LegacyCodec.validate(state)
		_check("original_candidate_legacy_codec", checked.get("valid") == true)
		for domain in FIELDS:
			var native_check: Dictionary = Codec.validate(state[domain])
			# Combat has its already-approved exact legacy metadata exception.
			# Report raw strict diagnosis only; LegacyCodec is the acceptance test.
			if native_check.get("valid") != true:
				diagnostics.append({"topdomain": domain, "reason": str(native_check.get("reason", "")),
					"type": str(native_check.get("type", "")), "integer_pure": Wire.pure(state[domain])})
	_finish()

func _check(label: String, ok: bool) -> void:
	checks.append({"check": label, "passed": ok})

func _finish() -> void:
	var failed: int = 0
	for row in checks:
		if not row.passed:
			failed += 1
	print("NATIVE_OWNER_CAPTURE_PREFLIGHT " + JSON.stringify({
		"schema": "V076CandidateOwnerCaptureTypePreflightV1",
		"scope": "candidate_Main_genesis_complete_tick_capture_types_only",
		"natural_gameplay": false, "whole_run_save": false, "whole_run_resume": false,
		"visual_acceptance": false, "injected_authority": false,
		"reason": capture_reason, "diagnostics": diagnostics,
		"checks": checks, "passed": checks.size() - failed, "failed": failed,
	}))
	if is_instance_valid(application):
		application.queue_free()
	quit(0 if failed == 0 else 1)
