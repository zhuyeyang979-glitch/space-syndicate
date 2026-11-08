extends "res://scripts/presentation/v076_manual_macro_boundary_continuation.gd"
# Local production-wiring QA inventory; no qualification or whole-instance claim.
const SOLAR_OWNER_FIELDS: Array[String] = [
	"_map_genesis_receipt", "_current_sun_direction", "_warehouse_solar_state_change_count",
	"_v075_public_facility_slots_cache", "_v076_last_published_sun",
	"_match_sequence", "_local_player_id", "_automate_local_human", "_accelerated",
	"_ai_submission_started", "_v076_last_track_advance_msec", "_v076_last_track_advance_sequence",
	"_processed_facility_damage_intents", "_facility_effect_commit_witness",
	"_facility_damage_bridge_state", "_combat_public_history", "_combat_request_sequence",
	"_combat_autonomy_completed_batch_id", "_v076_last_asset_consequence_witness",
	"_v076_military_consequence_fingerprint_by_id", "_v076_monster_production_receipt_fingerprint_by_id",
	"_v076_commodity_requested_setup", "_v076_commodity_session", "_v076_commodity_facts_revision",
	"_v076_commodity_world_tick", "_v076_commodity_facts_dirty",
	"_v076_commodity_reservations", "_v076_commodity_gdp_cache",
]
const SOLAR_FLOW_FIELDS: Array[String] = [
	"_last_published_session_id", "_new_game_publication_count", "_private_skill_issue_count",
	"_private_skill_submit_count", "_private_skill_owner_receipt_count",
	"_v076_private_military_receipt_count", "_track_presentation_receipt_forward_count",
	"_last_track_presentation_receipt_id",
]
const SOLAR_KERNEL_FIELDS: Array[String] = [
	"_elapsed_remainder_us", "_tick_consumer_active", "_tick_consumer_pending",
	"_world_consumer_failure",
]
var _solar_run_started_usec := 0
var _solar_total_elapsed_usec := 0
var _new_contract_write_failed := false

func _qa_run() -> void:
	_solar_run_started_usec = Time.get_ticks_usec()
	if OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") == "1" \
		or OS.get_environment("V076_MANUAL_MACRO_QA_MODE") in ["source_witness", "map_producer_local"]:
		push_error("Solar authority contract requires ordinary QA and R3 OFF")
		quit(2)
		return
	await super._qa_run()
	if _new_contract_write_failed:
		quit(2)
		return
	_solar_total_elapsed_usec = Time.get_ticks_usec() - _solar_run_started_usec

# Preserve the parent guard/cap. quit(2) is deferred until the current stack returns:
# inherited _qa_run can still continue that stack; this is not a synchronous exception.
# The latch denies later child captures/writes/finish and prevents any PASS/exit0.
func _qa_write(name: String, bytes: PackedByteArray) -> bool:
	if _new_contract_write_failed:
		quit(2)
		return false
	var ok: bool = super._qa_write(name, bytes)
	if not ok:
		_new_contract_write_failed = true
		quit(2)
	return ok

func _qa_authority(owner: Node, kernel: Node, flow: Node) -> PackedByteArray:
	if _new_contract_write_failed or not _qa_failures.is_empty():
		quit(2)
		return PackedByteArray()
	var values: Dictionary = bytes_to_var(super._qa_authority(owner, kernel, flow))
	var capture: Dictionary = (values.get("owner_complete", {}) as Dictionary).get("kernel_complete_snapshot", {}) as Dictionary
	var clear: bool = capture.get("accepted") == true \
		and not (capture.get("snapshot", {}) as Dictionary).is_empty() \
		and kernel.get("_elapsed_remainder_us") == 0 \
		and kernel.get("_tick_consumer_active") == false \
		and kernel.get("_tick_consumer_pending") == false \
		and kernel.get("_world_consumer_failure") == ""
	_qa_expect(clear, "solar contract captures accepted complete Kernel at clear committed boundary")
	if not clear:
		quit(2)
		return PackedByteArray()
	var extra_owner: Dictionary = {}
	for field: String in SOLAR_OWNER_FIELDS:
		var value: Variant = owner.get(field)
		extra_owner[field] = value.duplicate(true) if value is Array or value is Dictionary else value
	var authority: RefCounted = owner.get("_time_authority") as RefCounted
	var ledger: Dictionary = authority.get("_ledger") as Dictionary
	extra_owner["time_authority"] = {"ledger": ledger.duplicate(true), "sequence": authority.get("_sequence")}
	values["solar_owner_inventory"] = extra_owner
	var extra_flow: Dictionary = {}
	for field: String in SOLAR_FLOW_FIELDS:
		var value: Variant = flow.get(field)
		extra_flow[field] = value.duplicate(true) if value is Array or value is Dictionary else value
	extra_flow["ruleset_identity"] = (flow.get("_ruleset_owner") as Node).call("identity_snapshot")
	values["solar_flow_inventory"] = extra_flow
	var boundary: Dictionary = {}
	for field: String in SOLAR_KERNEL_FIELDS:
		boundary[field] = kernel.get(field)
	values["solar_kernel_boundary"] = boundary
	return var_to_bytes(values)

func _qa_finish(flow: Node, owner: Node, kernel: Node, extra: Dictionary) -> void:
	if _new_contract_write_failed:
		quit(2)
		return
	_solar_total_elapsed_usec = Time.get_ticks_usec() - _solar_run_started_usec
	if not _qa_failures.is_empty():
		push_error("Solar authority contract stopped after inherited or capture failure")
		quit(2)
		return
	var sources: Dictionary = {}
	for path: String in ["res://scripts/v074_runtime/v074_runtime_owner.gd", OWNER, get_script().resource_path]:
		var sha: String = FileAccess.get_sha256(path)
		_qa_expect(sha.length() == 64 and sha.is_valid_hex_number(false), "solar contract exact source SHA " + path)
		sources[path] = sha
	if not _qa_failures.is_empty():
		quit(2)
		return
	var report: Dictionary = {
		"schema": "V076SolarLeafAuthorityContractV1",
		"scope": "registered_authority_inventory_and_original_solar_boundary",
		"all_instance_variables_proven": false, "qualification_pass": false,
		"write_failure_semantics": "parent guard/cap unchanged; latch denies child writes/captures/finish, exit2; inherited current synchronous stack can continue",
		"normalized_fields": [], "ignored_authority_fields": [],
		"manual_macro_continuation": false,
		"boundary_profile_enabled": OS.get_environment("SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE") == "1",
		"total_elapsed_usec": _solar_total_elapsed_usec,
		"elapsed_scope": "ordinary QA entry through finish entry; excludes cleanup and report writes; whole-run noise only",
		"solar_outer_timer": "runtime_consume_stages.primitive_counters.batch_tail_solar_update",
		"solar_outer_timer_scope": "resolving to maintenance update; excludes initial refresh=false; nested leaf timings must not be summed",
		"source3sha": sources,
		"inventory_additions": {"owner": SOLAR_OWNER_FIELDS, "time_authority": ["_ledger", "_sequence"],
			"flow": SOLAR_FLOW_FIELDS, "ruleset": "identity_snapshot complete unchanged DTO",
			"kernel_boundary": SOLAR_KERNEL_FIELDS},
		"runtime_consume_stages": owner.call("v076_consume_stage_performance_snapshot"),
		"runtime_projection_performance": owner.call("combat_projection_performance_snapshot"),
		"same_flag_comparison": "A0/B0 total elapsed is whole-run noise; A1/B1 compare original outer solar row with identical boundary flag",
	}
	if not _qa_write("solar-leaf-authority-contract.json", JSON.stringify(report, "\t").to_utf8_buffer()):
		push_error("Solar authority contract evidence write failed")
		quit(2)
		return
	await super._qa_finish(flow, owner, kernel, extra)