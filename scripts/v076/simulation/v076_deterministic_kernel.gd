@tool
extends Node
class_name V076DeterministicKernel

const AuthorityCommand := preload("res://scripts/v076/simulation/v076_authority_command_v1.gd")
const DomainRng := preload("res://scripts/v076/simulation/v076_domain_rng.gd")
const StateCodec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const SuccessValidator := preload("res://scripts/v076/simulation/v076_authority_success_validator.gd")

const SCHEMA_VERSION := 2
const WORLD_TIME_SCHEMA_VERSION := 3
const MAINTENANCE_DURATION_TICKS := 160

signal tick_committed(tick: int)
const TICK_RATE_HZ := 20
const TICK_DURATION_US := 50_000

var _configured := false
var _root_seed := 0
var _current_tick := 0
var _elapsed_remainder_us := 0
var _next_authority_sequence := 1
var _domain_handlers: Dictionary = {}
var _derived_only_command_types_by_domain: Dictionary = {}
var _initial_domain_states: Dictionary = {}
var _domain_states: Dictionary = {}
var _domain_rngs: Dictionary = {}
var _pending_commands: Array = []
var _root_commands: Array = []
var _derived_commands: Array = []
var _accepted_command_hashes: Dictionary = {}
var _root_command_hashes: Dictionary = {}
var _derived_command_hashes: Dictionary = {}
var _derived_outbox: Array = []
var _derived_lineage_by_command_id: Dictionary = {}
var _executed_command_hashes: Dictionary = {}
var _execution_log: Array = []
var _tick_hashes: Array = []
var _rejection_count := 0
var _last_rejection := ""
# Opt-in at tick zero only; schema2 and its frozen hashes remain unchanged.
var _world_time: Dictionary = {}
var _advancing := false
var _tick_consumer_active := false
var _tick_consumer_ack_required := false
var _tick_consumer_acknowledged := false
var _required_tick_consumer := Callable()
# REVIEW candidate: transport state only; save/replay reject until ACK.
var _tick_consumer_pending := false
var _tick_consumer_pending_mode := false
var _tick_consumer_pending_nonce := 0
var _world_consumer_failure := ""


# Constant-size primitive timing only; omitted from authority/save/replay data.
var _v076_tick_primitive_performance: Dictionary = {
	"authority_rng_stage": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"commands_and_actions": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"tick_state_fingerprint": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
}


func _record_v076_tick_primitive_performance(section: String, elapsed_usec: int) -> void:
	var row := _v076_tick_primitive_performance[section] as Dictionary
	row["count"] = int(row["count"]) + 1
	row["total_usec"] = int(row["total_usec"]) + elapsed_usec
	row["last_usec"] = elapsed_usec
	row["max_usec"] = maxi(int(row["max_usec"]), elapsed_usec)


func tick_primitive_performance_snapshot() -> Dictionary:
	# Explicit bounded read; normal ticks never construct a diagnostic snapshot.
	return _v076_tick_primitive_performance.duplicate(true)


const _EMPTY_DUE_NATIVE_SOURCE_DIGEST := "6E2B01ACD816ABBDB06251E0AD5A8F6029F0B70C9A376A2E1BEEC0937AC11AEB"
# Diagnostic scalar only; never serialized as authority/save/replay state.
var _v076_command_hash_chain_reuse_count: int = 0
var _v076_empty_due_stage_count := 0


func empty_due_stage_count() -> int:
	return _v076_empty_due_stage_count


# Reconstructible canonical JSON text only; omitted from all authority DTOs.
# Invalidated by every supported non-clock mutation, never by caller tokens.
var _v076_empty_due_canonical_cache: Dictionary = {}
var _v076_empty_due_canonical_hit_count: int = 0
var _v076_empty_due_canonical_fill_count: int = 0
var _v076_empty_due_canonical_fallback_count: int = 0


func empty_due_canonical_cache_metrics() -> Dictionary:
	return {"hit_count": _v076_empty_due_canonical_hit_count,
		"fill_count": _v076_empty_due_canonical_fill_count,
		"fallback_count": _v076_empty_due_canonical_fallback_count}


func _v076_empty_due_codec_policy_matches() -> bool:
	# Source closure is checked by the native empty-due staging guard before
	# this callback-free branch. Also close over the codec's mutable policy.
	var codec_program: Script = StateCodec
	var actual_constants: Dictionary = codec_program.get_script_constant_map()
	var policy: Variant = actual_constants.get("FORBIDDEN_PRESENTATION_KEYS", null)
	var compiled_policy: Variant = StateCodec.FORBIDDEN_PRESENTATION_KEYS
	if not (policy is Dictionary) or not (compiled_policy is Dictionary) or policy != compiled_policy or (policy as Dictionary).size() != 9:
		return false
	for key_value in (policy as Dictionary).keys():
		if typeof(key_value) != TYPE_STRING:
			return false
	for key in ["animation", "camera", "engine_frame", "frame_delta", "presentation", "render", "screen", "ui", "visual"]:
		if not (policy as Dictionary).has(key) or typeof((policy as Dictionary)[key]) != TYPE_BOOL or (policy as Dictionary)[key] != true:
			return false
	return true


func _v076_empty_due_canonical_text() -> String:
	# Only these values change on an empty tick. The history and phase receipts
	# remain present in full inside the immutable serialized cache fragments.
	var dynamic_values: Dictionary = {"current_tick": _current_tick}
	var has_world: bool = bool(_v076_empty_due_canonical_cache["has_world"])
	if has_world:
		dynamic_values["frozen_tick_total"] = _world_time["frozen_tick_total"]
		dynamic_values["phase"] = _world_time["phase"]
		dynamic_values["world_tick"] = _world_time["world_tick"]
	if not bool(StateCodec.validate(dynamic_values).get("valid", false)):
		return ""
	var pieces: PackedStringArray = [str(_v076_empty_due_canonical_cache["prefix"]),
		JSON.stringify(_current_tick, "", true), str(_v076_empty_due_canonical_cache["middle"])]
	if has_world:
		pieces.append(str(_v076_empty_due_canonical_cache["world_prefix"]))
		pieces.append(JSON.stringify(_world_time["frozen_tick_total"], "", true))
		pieces.append(str(_v076_empty_due_canonical_cache["world_middle"]))
		pieces.append(JSON.stringify(_world_time["phase"], "", true))
		pieces.append(',"world_tick":')
		pieces.append(JSON.stringify(_world_time["world_tick"], "", true))
		pieces.append("}")
	pieces.append("}")
	return "".join(pieces)


func _v076_empty_due_canonical_fingerprint() -> String:
	# Called only from the exact-native, source-closed empty-due commit branch.
	# Public state_fingerprint and staged/restore fingerprints retain old code.
	if not _v076_empty_due_codec_policy_matches():
		_v076_empty_due_canonical_cache.clear()
		_v076_empty_due_canonical_fallback_count += 1
		return state_fingerprint()
	if _v076_empty_due_canonical_cache.is_empty():
		var projection: Dictionary = _authority_projection()
		var original: Dictionary = StateCodec.serialize(projection)
		if not bool(original.get("valid", false)):
			return ""
		var stable_middle: String = ""
		# ASCII key order exactly equals JSON.stringify(..., sort_keys=true).
		for key in ["derived_command_hashes", "derived_outbox", "domain_rng", "domain_states",
			"executed_command_hashes", "next_authority_sequence", "pending_commands",
			"root_command_hashes", "root_seed", "schema_version"]:
			stable_middle += ',"%s":%s' % [key, JSON.stringify(projection[key], "", true)]
		var has_world: bool = projection.has("world_time")
		_v076_empty_due_canonical_cache = {
			"prefix": '{"accepted_command_hashes":%s,"current_tick":' % JSON.stringify(projection["accepted_command_hashes"], "", true),
			"middle": stable_middle,
			"has_world": has_world,
		}
		if has_world:
			var clock: Dictionary = projection["world_time"] as Dictionary
			_v076_empty_due_canonical_cache["world_prefix"] = ',"world_time":{"completed_phases":%s,"domain_ids":%s,"frozen_tick_total":' % [
				JSON.stringify(clock["completed_phases"], "", true), JSON.stringify(clock["domain_ids"], "", true)]
			_v076_empty_due_canonical_cache["world_middle"] = ',"input_history":%s,"match_id":%s,"phase":' % [
				JSON.stringify(clock["input_history"], "", true), JSON.stringify(clock["match_id"], "", true)]
		var assembled: String = _v076_empty_due_canonical_text()
		if assembled != str(original["serialized"]):
			# A runtime codec/order discrepancy never changes authoritative bytes.
			_v076_empty_due_canonical_cache.clear()
			_v076_empty_due_canonical_fallback_count += 1
			return str(original["sha256"])
		_v076_empty_due_canonical_fill_count += 1
		return str(original["sha256"])
	_v076_empty_due_canonical_hit_count += 1
	var assembled: String = _v076_empty_due_canonical_text()
	return "" if assembled.is_empty() else assembled.sha256_text()


func _can_reuse_empty_due_staging() -> bool:
	if not Thread.is_main_thread():
		return false
	var native: Script = load("res://scripts/v076/simulation/v076_deterministic_kernel.gd") as Script
	if get_script() != native or native.resource_path != "res://scripts/v076/simulation/v076_deterministic_kernel.gd":
		return false
	var normalized := native.source_code.replace(
		'const _EMPTY_DUE_NATIVE_SOURCE_DIGEST := "%s"' % _EMPTY_DUE_NATIVE_SOURCE_DIGEST,
		'const _EMPTY_DUE_NATIVE_SOURCE_DIGEST := ""')
	if normalized.sha256_text().to_upper() != _EMPTY_DUE_NATIVE_SOURCE_DIGEST:
		return false
	var rng_program: Script = DomainRng
	var codec_program: Script = StateCodec
	var command_program: Script = AuthorityCommand
	if rng_program != load("res://scripts/v076/simulation/v076_domain_rng.gd") or rng_program.resource_path != "res://scripts/v076/simulation/v076_domain_rng.gd" \
			or rng_program.source_code.sha256_text().to_upper() != "D5E2786CED74B29B0AA0EE1FFA0698F3456D818E8549F1B40330D65D884C719E":
		return false
	if codec_program != load("res://scripts/v076/simulation/v076_authority_state_codec.gd") or codec_program.resource_path != "res://scripts/v076/simulation/v076_authority_state_codec.gd" \
			or codec_program.source_code.sha256_text().to_upper() != "408F415D96E79F718EF40059C84E7BCF759B1FDAFA6F8EA43AD7A3EA8B6E0D2E":
		return false
	if command_program != load("res://scripts/v076/simulation/v076_authority_command_v1.gd") or command_program.resource_path != "res://scripts/v076/simulation/v076_authority_command_v1.gd" \
			or command_program.source_code.sha256_text().to_upper() != "704B69E2550CCF36011B0DBEE867EF7F22277D221B5680172C613496BFA108B2":
		return false
	for domain_id in _domain_handlers:
		var handler_value: Variant = _domain_handlers[domain_id]
		if not (handler_value is Script):
			return false
		var handler: Script = handler_value as Script
		match domain_id:
			"future.private_direct_action_input":
				if handler != load("res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd") or handler.resource_path != "res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd" \
						or handler.source_code.sha256_text().to_upper() != "175500A29A11553656C0D3CE79DA398FC5C030ACF565DF445603C9A59873F84C":
					return false
			"monster.l1.move":
				if handler != load("res://scripts/v076/monster/v076_monster_l1_reducer_v1.gd") or handler.resource_path != "res://scripts/v076/monster/v076_monster_l1_reducer_v1.gd" \
						or handler.source_code.sha256_text().to_upper() != "259FA0AC5465DD782FA1E7CBB578A2CA65B1CF5798D2A9AD4832FFC61FF5418D":
					return false
			_:
				return false
	for rng_value in _domain_rngs.values():
		if not (rng_value is RefCounted) or (rng_value as RefCounted).get_script() != rng_program:
			return false
	return true


# Default OFF. Only an unchanged native, pure interval within this tick can
# reuse the preceding command's full after projection as the next full before.
# Every event still records both identities; the final tick hash stays full.
func _v076_command_hash_chain_eligible(staged_rngs: Dictionary, staged_time: Dictionary) -> bool:
	if not Thread.is_main_thread() \
			or get_script() != load("res://scripts/v076/simulation/v076_deterministic_kernel.gd") \
			or _world_time.is_empty() != staged_time.is_empty():
		return false
	if not _can_reuse_empty_due_staging() or not _v076_empty_due_codec_policy_matches():
		return false
	for rng_value: Variant in staged_rngs.values():
		if not (rng_value is RefCounted) or (rng_value as RefCounted).get_script() != DomainRng:
			return false
	# Traverse the actual compiled imports, not independent load/hash witnesses.
	# Each program is fresh-qualified; no caller token or retained source cache.
	var expected: Dictionary = {
		"res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd": "175500A29A11553656C0D3CE79DA398FC5C030ACF565DF445603C9A59873F84C",
		"res://scripts/v076/monster/v076_monster_l1_reducer_v1.gd": "259FA0AC5465DD782FA1E7CBB578A2CA65B1CF5798D2A9AD4832FFC61FF5418D",
		"res://scripts/v076/simulation/v076_authority_command_v1.gd": "704B69E2550CCF36011B0DBEE867EF7F22277D221B5680172C613496BFA108B2",
		"res://scripts/v076/simulation/v076_authority_state_codec.gd": "408F415D96E79F718EF40059C84E7BCF759B1FDAFA6F8EA43AD7A3EA8B6E0D2E",
		"res://scripts/v076/monster/v076_integer_geodesic_metric_v1.gd": "72E3A0833AE274F23065B2992DF65CE5662280D68E6F5E40F0257EEDAC89DA79",
		"res://scripts/v076/military/v076_military_physical_eta_owner_v1.gd": "8BB334009387CD30942D500DEDB41191E65EDAE8FF2E8AAB825E406E926751DA",
		"res://scripts/v076/military/v076_military_unit_profile_catalog_v1.gd": "D84FFD882E341BEC700633F063C74D697B776A6012B87BA7AD3B344AF5B68BF4",
		"res://scripts/v075/military/v075_military_mission_core.gd": "E18A873DBCC6A9924297FED36ABDB57EE4CD8E45760F987AF48E5BEFDBF9E72B",
		"res://scripts/v076/monster/v076_monster_l1_authority_codec_v1.gd": "D35C545D56F9F197941C3A018E25D2EF82871F7029406942DB627B1424ECFADE",
		"res://scripts/v076/map/v076_spherical_microgrid_index_v1.gd": "91F1152E6CE36EB96E9C9CF57B8A029287A8FB5677BBC7956496151C2D680A8F",
		"res://scripts/v075/combat/v075_combat_damage_core.gd": "347F9112214045C4A4F4E39B157F135EE665009F39A420DDEAC79E536D982135",
		"res://scripts/v075/combat/facility_combat_damage_intent_v1.gd": "FA8778EF542C8422E01C37C576505652862A01E170A7D031A98CD35F4570F83B",
		"res://scripts/v075/combat/v075_combat_capability_catalog.gd": "72A77C7D3933EAD8ADE671C2EC35B8CF6985F21BA303FA1FA5FE509F8D495302",
		"res://scripts/v076/map/v076_partition_authority_codec_v1.gd": "9D545CFB135C1F6389A89A38D698D3992EC1323E6A56611CCB1CA89839A423EA",
		"res://scripts/v076/map/v076_partition_validator_v1.gd": "0CE12EBA89C90BF9D947CBC7516D5DC09957DD8C45F1AEFCB37DB7EAADBD18FE",
		"res://scripts/v076/simulation/v076_domain_rng.gd": "D5E2786CED74B29B0AA0EE1FFA0698F3456D818E8549F1B40330D65D884C719E",
		"res://scripts/v076/map/v076_shared_half_edge_partition_v1.gd": "E744EBE674DEC3DE873C1E4907333A9DFAB579CFFB4CBB24BB3689AA0FE531A8",
	}
	var pending: Array[Script] = [load("res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd") as Script, load("res://scripts/v076/monster/v076_monster_l1_reducer_v1.gd") as Script, DomainRng, StateCodec, AuthorityCommand]
	var seen: Array[Script] = []
	while not pending.is_empty():
		var program: Script = pending.pop_back()
		if seen.has(program):
			continue
		var path: String = program.resource_path
		if not expected.has(path) or program != load(path) or program.source_code.sha256_text().to_upper() != str(expected[path]):
			return false
		seen.append(program)
		for value: Variant in program.get_script_constant_map().values():
			if value is Script:
				pending.append(value as Script)
	return true


func configure(root_seed: int) -> Dictionary:
	_v076_empty_due_canonical_cache.clear()
	if _configured:
		return {"accepted": false, "reason": "kernel_already_configured"}
	var seed_validation := StateCodec.validate({"root_seed": root_seed})
	if not bool(seed_validation.get("valid", false)):
		return {"accepted": false, "reason": "kernel_root_seed_invalid"}
	_root_seed = root_seed
	_configured = true
	return {"accepted": true, "reason": "", "tick_rate_hz": TICK_RATE_HZ, "tick_duration_us": TICK_DURATION_US}


func register_domain(domain_id: String, initial_state: Dictionary, handler_script: Variant) -> Dictionary:
	_v076_empty_due_canonical_cache.clear()
	if not _configured:
		return {"accepted": false, "reason": "kernel_not_configured"}
	if (
		_current_tick != 0
		or not _world_time.is_empty()
		or not _execution_log.is_empty()
		or _next_authority_sequence != 1
		or not _accepted_command_hashes.is_empty()
	):
		return {"accepted": false, "reason": "domain_registration_requires_tick_zero"}
	if domain_id.is_empty() or _domain_handlers.has(domain_id):
		return {"accepted": false, "reason": "domain_identity_invalid_or_duplicate"}
	var handler_validation := _validate_handler_script(domain_id, handler_script)
	if not bool(handler_validation.get("valid", false)):
		return {"accepted": false, "reason": str(handler_validation.get("reason", "domain_handler_contract_missing"))}
	var validation := StateCodec.validate(initial_state, "$.domains.%s" % domain_id)
	if not bool(validation.get("valid", false)):
		return {"accepted": false, "reason": str(validation.get("reason", "")), "path": str(validation.get("path", ""))}
	var rng := DomainRng.new()
	var rng_result := rng.configure(_root_seed, domain_id)
	if not bool(rng_result.get("accepted", false)):
		return rng_result
	_domain_handlers[domain_id] = handler_script
	_derived_only_command_types_by_domain[domain_id] = (handler_validation.get("derived_only_command_types", []) as Array).duplicate()
	_initial_domain_states[domain_id] = initial_state.duplicate(true)
	_domain_states[domain_id] = initial_state.duplicate(true)
	_domain_rngs[domain_id] = rng
	return {"accepted": true, "reason": "", "domain_id": domain_id}


func submit_command(command: Dictionary) -> Dictionary:
	_v076_empty_due_canonical_cache.clear()
	if _tick_consumer_pending and not _tick_consumer_active:
		return _reject("tick_consumer_pending_external_command")
	if not _world_consumer_failure.is_empty():
		return _reject("kernel_consumer_halted")
	var validation := AuthorityCommand.validate(command)
	if not bool(validation.get("valid", false)):
		return _reject(str(validation.get("reason", "command_invalid")))
	var domain_id := str(command.get("domain_id", ""))
	if not _domain_handlers.has(domain_id):
		return _reject("command_domain_not_registered")
	if (_derived_only_command_types_by_domain.get(domain_id, []) as Array).has(str(command.get("command_type", ""))):
		return _reject("root_command_type_reserved_for_derived")
	var command_id := str(command.get("command_id", ""))
	var command_sha := AuthorityCommand.fingerprint(command)
	if command_sha.is_empty():
		return _reject("command_identity_empty")
	if _accepted_command_hashes.has(command_id):
		if _root_command_hashes.has(command_id) and str(_accepted_command_hashes[command_id]) == command_sha:
			return {"accepted": true, "reason": "", "duplicate": true, "command_sha256": command_sha}
		if _derived_command_hashes.has(command_id):
			return _reject("root_command_id_collides_with_derived_command")
		return _reject("command_id_payload_collision")
	if int(command.get("scheduled_tick", 0)) <= command_tick(domain_id):
		return _reject("command_tick_not_future")
	_accepted_command_hashes[command_id] = command_sha
	_root_command_hashes[command_id] = command_sha
	_pending_commands.append(command.duplicate(true))
	_root_commands.append(command.duplicate(true))
	_record_time_input("root", {"command_id": command_id})
	return {"accepted": true, "reason": "", "duplicate": false, "command_source": "ROOT", "command_sha256": command_sha}


func advance_elapsed_us(elapsed_us: int) -> Dictionary:
	if _tick_consumer_pending:
		return _reject("tick_consumer_pending")
	if not _world_consumer_failure.is_empty():
		return _reject("kernel_consumer_halted:" + _world_consumer_failure)
	if elapsed_us < 0:
		return _reject("negative_elapsed_us")
	if _advancing:
		return _reject("kernel_reentrant_advance")
	_elapsed_remainder_us += elapsed_us
	return _advance_available_ticks(_elapsed_remainder_us / TICK_DURATION_US, true)


func advance_ticks(tick_count: int) -> Dictionary:
	if _tick_consumer_pending:
		return _reject("tick_consumer_pending")
	if not _world_consumer_failure.is_empty():
		return _reject("kernel_consumer_halted:" + _world_consumer_failure)
	if tick_count < 0:
		return _reject("negative_tick_count")
	if _advancing:
		return _reject("kernel_reentrant_advance")
	return _advance_available_ticks(tick_count, false)


func _advance_available_ticks(tick_count: int, consume_elapsed: bool) -> Dictionary:
	_advancing = true
	var advanced := 0
	var executed := 0
	var emitted := 0
	var fizzles := 0
	for _index in range(tick_count):
		if not _tick_consumer_binding_valid():
			_world_consumer_failure = "tick_consumer_binding_lost"
			_advancing = false
			return _reject("kernel_consumer_halted:" + _world_consumer_failure)
		if _world_phase_blocked():
			break
		var result := _advance_one_tick()
		if not bool(result.get("accepted", false)):
			_advancing = false
			return result
		if consume_elapsed:
			_elapsed_remainder_us -= TICK_DURATION_US
		advanced += 1
		executed += int(result.get("executed_command_count", 0))
		emitted += int(result.get("emitted_derived_command_count", 0))
		fizzles += int(result.get("fizzle_count", 0))
		# Consumers see a fully committed tick. No frame-level double accounting.
		_tick_consumer_acknowledged = false
		_tick_consumer_active = true
		tick_committed.emit(_current_tick)
		_tick_consumer_active = false
		if _tick_consumer_ack_required and not _tick_consumer_acknowledged and not _tick_consumer_pending and _world_consumer_failure.is_empty():
			_world_consumer_failure = "tick_consumer_ack_missing"
		if not _world_consumer_failure.is_empty():
			_advancing = false
			var failure := _reject("kernel_consumer_halted:" + _world_consumer_failure)
			failure["committed_tick_count"] = advanced
			failure["current_tick"] = _current_tick
			return failure
		if _tick_consumer_pending:
			break # Already consumed in-flight elapsed; never commit the next tick.
	_advancing = false
	var result := {"accepted": true, "reason": "", "advanced_tick_count": advanced,
		"current_tick": _current_tick, "executed_command_count": executed,
		"emitted_derived_command_count": emitted, "fizzle_count": fizzles}
	if _tick_consumer_pending_mode or _tick_consumer_pending:
		result["consumer_pending"] = _tick_consumer_pending
		result["fully_consumed_tick_count"] = advanced - (1 if _tick_consumer_pending else 0)
	if not _world_time.is_empty():
		result["blocked_on_world_phase"] = _world_phase_blocked()
	return result


func capture_snapshot() -> Dictionary:
	if _tick_consumer_ack_required and (_tick_consumer_active or _tick_consumer_pending):
		return {"accepted": false, "reason": "tick_consumer_not_committed", "snapshot": {}, "snapshot_sha256": ""}
	if not _world_consumer_failure.is_empty():
		return {"accepted": false, "reason": "kernel_consumer_halted", "snapshot": {}, "snapshot_sha256": ""}
	if _elapsed_remainder_us != 0:
		return {"accepted": false, "reason": "snapshot_requires_tick_boundary", "snapshot": {}, "snapshot_sha256": ""}
	var sorted_pending := _sorted_commands(_pending_commands)
	var sorted_root_commands := _sorted_commands(_root_commands)
	var sorted_derived_commands := _sorted_commands(_derived_commands)
	var snapshot := {
		"schema_version": _active_schema(),
		"tick_rate_hz": TICK_RATE_HZ,
		"tick_duration_us": TICK_DURATION_US,
		"root_seed": _root_seed,
		"current_tick": _current_tick,
		"next_authority_sequence": _next_authority_sequence,
		"initial_domain_states": _initial_domain_states.duplicate(true),
		"domain_states": _domain_states.duplicate(true),
		"domain_rng": _rng_snapshots(),
		"pending_commands": sorted_pending,
		"root_commands": sorted_root_commands,
		"derived_commands": sorted_derived_commands,
		"accepted_command_hashes": _accepted_command_hashes.duplicate(true),
		"root_command_hashes": _root_command_hashes.duplicate(true),
		"derived_command_hashes": _derived_command_hashes.duplicate(true),
		"derived_outbox": _derived_outbox.duplicate(true),
		"derived_outbox_sha256": StateCodec.fingerprint(_derived_outbox),
		"executed_command_hashes": _executed_command_hashes.duplicate(true),
		"execution_log": _execution_log.duplicate(true),
		"execution_log_cursor": _execution_log.size(),
		"execution_log_sha256": StateCodec.fingerprint(_execution_log),
		"tick_hashes": _tick_hashes.duplicate(true),
		"authority_state_sha256": state_fingerprint(),
	}
	if not _world_time.is_empty():
		snapshot["world_time"] = _world_time.duplicate(true)
	var snapshot_sha := StateCodec.fingerprint(snapshot)
	if snapshot_sha.is_empty() or str(snapshot.get("authority_state_sha256", "")).is_empty() or str(snapshot.get("execution_log_sha256", "")).is_empty():
		return {"accepted": false, "reason": "snapshot_identity_empty", "snapshot": {}, "snapshot_sha256": ""}
	return {"accepted": true, "reason": "", "snapshot": snapshot, "snapshot_sha256": snapshot_sha}


## Read-only presentation witness available between deterministic Tick boundaries.
## Replay capture keeps its strict boundary rule above; this method never advances
## time, consumes RNG, allocates an authority sequence, or mutates a domain.
func presentation_authority_guard_snapshot() -> Dictionary:
	if _tick_consumer_pending:
		return {"valid": false, "reason": "tick_consumer_pending"}
	var authority_state_sha256 := state_fingerprint()
	var rng_state_sha256 := StateCodec.fingerprint(_rng_snapshots())
	var configured_ready := _configured and not _domain_handlers.is_empty() and _world_consumer_failure.is_empty()
	var pristine_unconfigured := _presentation_guard_pristine_unconfigured()
	var lifecycle_state := (
		"CONFIGURED"
		if configured_ready
		else "PRISTINE_UNCONFIGURED"
		if pristine_unconfigured
		else "PARTIAL_INVALID"
	)
	var guard_state := {
		"lifecycle_state": lifecycle_state,
		"current_tick": _current_tick,
		"next_authority_sequence": _next_authority_sequence,
		"authority_state_sha256": authority_state_sha256,
		"rng_state_sha256": rng_state_sha256,
	}
	var guard_state_sha256 := StateCodec.fingerprint(guard_state)
	return {
		"valid": (
			(configured_ready or pristine_unconfigured)
			and authority_state_sha256.length() == 64
			and rng_state_sha256.length() == 64
			and guard_state_sha256.length() == 64
		),
		"lifecycle_state": lifecycle_state,
		"configured": _configured,
		"domain_count": _domain_handlers.size(),
		"current_tick": _current_tick,
		"next_authority_sequence": _next_authority_sequence,
		"authority_state_sha256": authority_state_sha256,
		"rng_state_sha256": rng_state_sha256,
		"state_sha256": guard_state_sha256,
		"presentation_only": true,
		"writes_authority": false,
		"rng_draw_count": 0,
		"authority_sequence_delta": 0,
	}


func _presentation_guard_pristine_unconfigured() -> bool:
	## Product-shell and sealed presentation-fixture views exist before a New
	## Game configures the Kernel.  That exact untouched lifecycle state is a
	## valid read-only witness; any partial configuration still fails closed.
	return (
		not _configured
		and _root_seed == 0
		and _current_tick == 0
		and _elapsed_remainder_us == 0
		and _next_authority_sequence == 1
		and _domain_handlers.is_empty()
		and _derived_only_command_types_by_domain.is_empty()
		and _initial_domain_states.is_empty()
		and _domain_states.is_empty()
		and _domain_rngs.is_empty()
		and _pending_commands.is_empty()
		and _root_commands.is_empty()
		and _derived_commands.is_empty()
		and _accepted_command_hashes.is_empty()
		and _root_command_hashes.is_empty()
		and _derived_command_hashes.is_empty()
		and _derived_outbox.is_empty()
		and _derived_lineage_by_command_id.is_empty()
		and _executed_command_hashes.is_empty()
		and _execution_log.is_empty()
		and _tick_hashes.is_empty()
		and _rejection_count == 0
		and _last_rejection.is_empty()
	)


func restore_snapshot(snapshot: Dictionary, expected_snapshot_sha256: String) -> Dictionary:
	_v076_empty_due_canonical_cache.clear()
	if _tick_consumer_pending:
		return _reject("tick_consumer_pending")
	if not _world_consumer_failure.is_empty():
		return _reject("kernel_consumer_halted")
	if _advancing:
		return _reject("kernel_reentrant_restore")
	if _elapsed_remainder_us != 0:
		return {"accepted": false, "reason": "restore_requires_tick_boundary"}
	if expected_snapshot_sha256.is_empty() or StateCodec.fingerprint(snapshot) != expected_snapshot_sha256:
		return {"accepted": false, "reason": "snapshot_hash_mismatch"}
	var shape_validation := _validate_snapshot_shape(snapshot)
	if not bool(shape_validation.get("valid", false)):
		return {"accepted": false, "reason": str(shape_validation.get("reason", "snapshot_shape_invalid"))}
	if int(snapshot.get("schema_version", 0)) != _active_schema() or int(snapshot.get("tick_rate_hz", 0)) != TICK_RATE_HZ or int(snapshot.get("tick_duration_us", 0)) != TICK_DURATION_US:
		return {"accepted": false, "reason": "snapshot_kernel_contract_mismatch"}
	if int(snapshot.get("root_seed", 0)) != _root_seed:
		return {"accepted": false, "reason": "snapshot_root_seed_mismatch"}
	var staged_states := (snapshot.get("domain_states", {}) as Dictionary).duplicate(true)
	var staged_initial_states := (snapshot.get("initial_domain_states", {}) as Dictionary).duplicate(true)
	if not _same_string_key_set(staged_states, _domain_handlers) or not _same_string_key_set(staged_initial_states, _domain_handlers):
		return {"accepted": false, "reason": "snapshot_domain_set_mismatch"}
	var state_validation := StateCodec.validate(snapshot)
	if not bool(state_validation.get("valid", false)):
		return {"accepted": false, "reason": str(state_validation.get("reason", "snapshot_invalid"))}
	var staged_tick := int(snapshot.get("current_tick", -1))
	var staged_next_sequence := int(snapshot.get("next_authority_sequence", 0))
	if staged_tick < 0 or staged_next_sequence < 1:
		return {"accepted": false, "reason": "snapshot_cursor_invalid"}
	var staged_world_time := (snapshot.get("world_time", {}) as Dictionary).duplicate(true)
	if not _world_time_config_matches(staged_world_time):
		return {"accepted": false, "reason": "snapshot_world_time_config_mismatch"}
	var staged_pending := (snapshot.get("pending_commands", []) as Array).duplicate(true)
	var staged_root_commands := (snapshot.get("root_commands", []) as Array).duplicate(true)
	var staged_derived_commands := (snapshot.get("derived_commands", []) as Array).duplicate(true)
	var staged_accepted_hashes := (snapshot.get("accepted_command_hashes", {}) as Dictionary).duplicate(true)
	var staged_root_hashes := (snapshot.get("root_command_hashes", {}) as Dictionary).duplicate(true)
	var staged_derived_hashes := (snapshot.get("derived_command_hashes", {}) as Dictionary).duplicate(true)
	var staged_derived_outbox := (snapshot.get("derived_outbox", []) as Array).duplicate(true)
	var staged_executed_hashes := (snapshot.get("executed_command_hashes", {}) as Dictionary).duplicate(true)
	for command_variant in staged_pending + staged_root_commands + staged_derived_commands:
		if not (command_variant is Dictionary):
			return {"accepted": false, "reason": "snapshot_command_not_dictionary"}
		var command_validation := AuthorityCommand.validate(command_variant as Dictionary)
		if not bool(command_validation.get("valid", false)):
			return {"accepted": false, "reason": "snapshot_command_invalid"}
	for pending_variant in staged_pending:
		if int((pending_variant as Dictionary).get("scheduled_tick", 0)) <= int(staged_world_time.get("world_tick", staged_tick)):
			return {"accepted": false, "reason": "snapshot_pending_tick_invalid"}
	for command_id_variant in staged_accepted_hashes.keys():
		if typeof(command_id_variant) != TYPE_STRING or typeof(staged_accepted_hashes[command_id_variant]) != TYPE_STRING or str(staged_accepted_hashes[command_id_variant]).is_empty():
			return {"accepted": false, "reason": "snapshot_accepted_identity_invalid"}
	for command_id_variant in staged_executed_hashes.keys():
		if not staged_accepted_hashes.has(command_id_variant) or staged_executed_hashes[command_id_variant] != staged_accepted_hashes[command_id_variant]:
			return {"accepted": false, "reason": "snapshot_executed_identity_invalid"}
	var rng_snapshots := snapshot.get("domain_rng", {}) as Dictionary
	if not _same_string_key_set(rng_snapshots, _domain_handlers):
		return {"accepted": false, "reason": "snapshot_rng_domain_set_mismatch"}
	var staged_rngs := {}
	for domain_id_variant in _domain_rngs.keys():
		var domain_id := str(domain_id_variant)
		if not rng_snapshots.has(domain_id) or not (rng_snapshots[domain_id] is Dictionary):
			return {"accepted": false, "reason": "snapshot_rng_domain_missing"}
		var rng := DomainRng.new()
		var configured := rng.configure(_root_seed, domain_id)
		if not bool(configured.get("accepted", false)):
			return configured
		var restore_result := rng.restore(rng_snapshots[domain_id] as Dictionary)
		if not bool(restore_result.get("accepted", false)):
			return restore_result
		staged_rngs[domain_id] = rng
	var staged_execution_log := (snapshot.get("execution_log", []) as Array).duplicate(true)
	var staged_tick_hashes := (snapshot.get("tick_hashes", []) as Array).duplicate(true)
	if str(snapshot.get("derived_outbox_sha256", "")) != StateCodec.fingerprint(staged_derived_outbox):
		return {"accepted": false, "reason": "snapshot_derived_outbox_mismatch"}
	if int(snapshot.get("execution_log_cursor", -1)) != staged_execution_log.size() or str(snapshot.get("execution_log_sha256", "")) != StateCodec.fingerprint(staged_execution_log):
		return {"accepted": false, "reason": "snapshot_execution_log_mismatch"}
	var semantic_validation := _validate_snapshot_semantics(
		staged_tick,
		staged_next_sequence,
		staged_pending,
		staged_root_commands,
		staged_derived_commands,
		staged_accepted_hashes,
		staged_root_hashes,
		staged_derived_hashes,
		staged_derived_outbox,
		staged_executed_hashes,
		staged_execution_log,
		staged_tick_hashes
	)
	if not bool(semantic_validation.get("valid", false)):
		return {"accepted": false, "reason": str(semantic_validation.get("reason", "snapshot_semantic_mismatch"))}
	var staged_state_sha := _fingerprint_projection(
		staged_tick,
		staged_next_sequence,
		staged_states,
		staged_rngs,
		staged_pending,
		staged_accepted_hashes,
		staged_root_hashes,
		staged_derived_hashes,
		staged_derived_outbox,
		staged_executed_hashes,
		staged_world_time
	)
	if staged_state_sha.is_empty() or str(snapshot.get("authority_state_sha256", "")) != staged_state_sha:
		return {"accepted": false, "reason": "snapshot_authority_state_mismatch"}
	var replay_validation := _validate_snapshot_replay(
		staged_tick,
		staged_initial_states,
		staged_root_commands,
		staged_derived_commands,
		staged_derived_outbox,
		staged_execution_log,
		staged_tick_hashes,
		staged_state_sha,
		staged_world_time
	)
	if not bool(replay_validation.get("valid", false)):
		return {"accepted": false, "reason": str(replay_validation.get("reason", "snapshot_replay_mismatch"))}
	_world_time = staged_world_time
	_current_tick = staged_tick
	_next_authority_sequence = staged_next_sequence
	_initial_domain_states = staged_initial_states
	_domain_states = staged_states
	_domain_rngs = staged_rngs
	_pending_commands = staged_pending
	_root_commands = staged_root_commands
	_derived_commands = staged_derived_commands
	_accepted_command_hashes = staged_accepted_hashes
	_root_command_hashes = staged_root_hashes
	_derived_command_hashes = staged_derived_hashes
	_derived_outbox = staged_derived_outbox
	_derived_lineage_by_command_id = _lineage_by_command_id(staged_derived_outbox)
	_executed_command_hashes = staged_executed_hashes
	_execution_log = staged_execution_log
	_tick_hashes = staged_tick_hashes
	return {"accepted": true, "reason": "", "current_tick": _current_tick}


func build_replay_recipe() -> Dictionary:
	if _tick_consumer_ack_required and (_tick_consumer_active or _tick_consumer_pending):
		return {"accepted": false, "reason": "tick_consumer_not_committed", "recipe": {}, "recipe_sha256": ""}
	if not _world_consumer_failure.is_empty():
		return {"accepted": false, "reason": "kernel_consumer_halted", "recipe": {}, "recipe_sha256": ""}
	var recipe := {
		"schema_version": _active_schema(),
		"root_seed": _root_seed,
		"initial_domain_states": _initial_domain_states.duplicate(true),
		"root_commands": _sorted_commands(_root_commands),
		"expected_derived_commands": _sorted_commands(_derived_commands),
		"expected_derived_outbox": _derived_outbox.duplicate(true),
		"expected_derived_outbox_sha256": StateCodec.fingerprint(_derived_outbox),
		"final_tick": _current_tick,
		"expected_pending_command_count": _pending_commands.size(),
		"expected_accepted_command_count": _accepted_command_hashes.size(),
		"expected_root_command_count": _root_command_hashes.size(),
		"expected_derived_command_count": _derived_command_hashes.size(),
		"expected_executed_command_count": _executed_command_hashes.size(),
		"expected_execution_log": _execution_log.duplicate(true),
		"expected_execution_log_sha256": StateCodec.fingerprint(_execution_log),
		"expected_terminal_state_sha256": state_fingerprint(),
	}
	if not _world_time.is_empty():
		recipe["world_time"] = _world_time.duplicate(true)
	var recipe_sha := StateCodec.fingerprint(recipe)
	if (
		recipe_sha.is_empty()
		or str(recipe.get("expected_derived_outbox_sha256", "")).is_empty()
		or str(recipe.get("expected_execution_log_sha256", "")).is_empty()
		or str(recipe.get("expected_terminal_state_sha256", "")).is_empty()
	):
		return {"accepted": false, "reason": "replay_recipe_identity_empty", "recipe": {}, "recipe_sha256": ""}
	return {"accepted": true, "reason": "", "recipe": recipe, "recipe_sha256": recipe_sha}


func state_fingerprint() -> String:
	var projection := _authority_projection()
	if OS.get_environment("V076_KERNEL_COMPLETE_SUCCESS_VALIDATION") == "1" and Thread.is_main_thread() and get_script() == load("res://scripts/v076/simulation/v076_deterministic_kernel.gd") and SuccessValidator == load("res://scripts/v076/simulation/v076_authority_success_validator.gd") and _v076_success_validator_source_qualified():
		return SuccessValidator.fingerprint(projection)
	return StateCodec.fingerprint(projection)


# Never called on a derived or unknown Kernel. No state verdict is retained.
func _v076_success_validator_source_qualified() -> bool:
	var program: Script = get_script()
	var source: String = program.source_code
	var declaration: String = 'const _EMPTY_DUE_NATIVE_SOURCE_DIGEST := "' + _EMPTY_DUE_NATIVE_SOURCE_DIGEST + '"'
	return source.replace(declaration, 'const _EMPTY_DUE_NATIVE_SOURCE_DIGEST := ""').sha256_text().to_upper() == _EMPTY_DUE_NATIVE_SOURCE_DIGEST and FileAccess.get_sha256(program.resource_path).to_upper() == source.sha256_text().to_upper()


func current_tick() -> int:
	return _current_tick


func next_tick_elapsed_input_us() -> int:
	if _tick_consumer_pending:
		return 0
	# Read-only budget; callers never own accumulated simulation time.
	if not _configured or not _world_consumer_failure.is_empty() or _advancing or _elapsed_remainder_us < 0 or _elapsed_remainder_us >= TICK_DURATION_US:
		return 0
	return TICK_DURATION_US - _elapsed_remainder_us


func domain_state(domain_id: String) -> Dictionary:
	return (_domain_states.get(domain_id, {}) as Dictionary).duplicate(true)


func execution_log() -> Array:
	return _execution_log.duplicate(true)


func root_commands() -> Array:
	return _sorted_commands(_root_commands)


func derived_commands() -> Array:
	return _sorted_commands(_derived_commands)


func derived_outbox() -> Array:
	return _derived_outbox.duplicate(true)


func tick_hashes() -> Array:
	return _tick_hashes.duplicate(true)


func pending_command_observation(domain_id: String) -> Dictionary:
	if not _world_consumer_failure.is_empty():
		return {"valid": false, "reason": "kernel_consumer_halted"}
	# Read-only at any frame position. Restorable snapshots retain their
	# exact tick-boundary requirement; observers do not advance the clock.
	if not _configured or domain_id.is_empty() or not _domain_states.has(domain_id):
		return {"valid": false, "reason": "pending_command_domain_not_configured"}
	var pending_count := 0
	for command_variant in _pending_commands:
		var command := command_variant as Dictionary
		if str(command.get("domain_id", "")) == domain_id:
			pending_count += 1
	return {
		"schema": "V076PendingCommandObservationV1",
		"valid": true,
		"domain_id": domain_id,
		"current_tick": _current_tick,
		"pending_command_count": pending_count,
		"writes_gameplay_authority": false,
	}


## Read-only native clock/domain identity for terminal-drain consumers.
## Deliberately omits debug-only full-tree float counting and fingerprints.
## No tick, RNG, command, replay, phase or authority field is changed.
func authority_clock_identity_snapshot() -> Dictionary:
	return {
		"configured": _configured,
		"domain_count": _domain_states.size(),
		"current_tick": _current_tick,
	}


func debug_snapshot() -> Dictionary:
	var result := {
		"schema_version": _active_schema(),
		"tick_rate_hz": TICK_RATE_HZ,
		"tick_duration_us": TICK_DURATION_US,
		"current_tick": _current_tick,
		"elapsed_remainder_us": _elapsed_remainder_us,
		"domain_count": _domain_states.size(),
		"pending_command_count": _pending_commands.size(),
		"accepted_command_count": _accepted_command_hashes.size(),
		"root_command_count": _root_command_hashes.size(),
		"derived_command_count": _derived_command_hashes.size(),
		"derived_outbox_count": _derived_outbox.size(),
		"executed_command_count": _execution_log.size(),
		"next_authority_sequence": _next_authority_sequence,
		"float_authority_field_count": StateCodec.count_float_fields(_authority_projection()),
		"authority_state_sha256": state_fingerprint(),
		"rejection_count": _rejection_count,
		"last_rejection": _last_rejection,
		"presentation_owns_authority": false,
	}
	if not _world_time.is_empty():
		result["tick_consumer_failure"] = _world_consumer_failure
		result["tick_consumer_pending"] = _tick_consumer_pending
	return result


func _advance_one_tick() -> Dictionary:
	if not _configured or _domain_handlers.is_empty():
		return _reject("kernel_or_domains_not_ready")
	var staged_tick := _current_tick + 1
	var staged_time := _world_time.duplicate(true)
	var frozen := not staged_time.is_empty() and not (staged_time.get("phase", {}) as Dictionary).is_empty()
	if not staged_time.is_empty():
		if frozen:
			staged_time["frozen_tick_total"] = int(staged_time["frozen_tick_total"]) + 1
		staged_time["world_tick"] = staged_tick - int(staged_time["frozen_tick_total"])
		var phase := staged_time.get("phase", {}) as Dictionary
		if str(phase.get("kind", "")) == "maintenance" and staged_tick >= int(phase["deadline_tick"]):
			phase["expired"] = true
	var staged_command_tick := int(staged_time.get("world_tick", staged_tick))
	var due: Array = []
	var remaining: Array = []
	for command_variant in _pending_commands:
		var command := command_variant as Dictionary
		var scheduled_tick := int(command.get("scheduled_tick", 0))
		if frozen:
			remaining.append(command)
		elif scheduled_tick == staged_command_tick:
			due.append(command)
		elif scheduled_tick > staged_command_tick:
			remaining.append(command)
		else:
			return _reject("pending_command_missed_tick")
	due.sort_custom(AuthorityCommand.less_than)
	var authority_rng_stage_started_usec := Time.get_ticks_usec()
	# Empty due invokes no handler and writes none of the staged ledgers below.
	# Reject inherited dispatch before entering the new native guard.
	var reuse_empty_due_staging: bool = due.is_empty() \
		and get_script() == load("res://scripts/v076/simulation/v076_deterministic_kernel.gd") \
		and _can_reuse_empty_due_staging()
	if reuse_empty_due_staging:
		_v076_empty_due_stage_count += 1
	else:
		_v076_empty_due_canonical_cache.clear()
	var staged_states := _domain_states if reuse_empty_due_staging else _domain_states.duplicate(true)
	var staged_rngs := _clone_rngs(_domain_rngs)
	if staged_rngs.is_empty() and not _domain_rngs.is_empty():
		return _reject("rng_stage_clone_failed")
	var staged_next_sequence := _next_authority_sequence
	var staged_accepted_hashes := _accepted_command_hashes if reuse_empty_due_staging else _accepted_command_hashes.duplicate(true)
	var staged_root_hashes := _root_command_hashes if reuse_empty_due_staging else _root_command_hashes.duplicate(true)
	var staged_derived_hashes := _derived_command_hashes if reuse_empty_due_staging else _derived_command_hashes.duplicate(true)
	var staged_derived_commands := _derived_commands if reuse_empty_due_staging else _derived_commands.duplicate(true)
	var staged_derived_outbox := _derived_outbox if reuse_empty_due_staging else _derived_outbox.duplicate(true)
	var staged_lineage := _derived_lineage_by_command_id if reuse_empty_due_staging else _derived_lineage_by_command_id.duplicate(true)
	var staged_executed_hashes := _executed_command_hashes if reuse_empty_due_staging else _executed_command_hashes.duplicate(true)
	var staged_log := _execution_log if reuse_empty_due_staging else _execution_log.duplicate(true)
	_record_v076_tick_primitive_performance("authority_rng_stage", Time.get_ticks_usec() - authority_rng_stage_started_usec)
	var commands_and_actions_started_usec := Time.get_ticks_usec()
	var emitted_derived_command_count := 0
	var fizzle_count := 0
	var reuse_command_hash_chain: bool = OS.get_environment("V076_KERNEL_COMMAND_HASH_CHAIN_REUSE") == "1"
	var preceding_command_after_hash: String = ""
	for command_variant in due:
		var command := (command_variant as Dictionary).duplicate(true)
		var command_id := str(command.get("command_id", ""))
		var submitted_command_sha := AuthorityCommand.fingerprint(command)
		if submitted_command_sha.is_empty():
			return _reject("submitted_command_identity_empty")
		if staged_executed_hashes.has(command_id):
			if str(staged_executed_hashes[command_id]) == submitted_command_sha:
				continue
			return _reject("executed_command_id_collision")
		var command_source := ""
		if str(staged_root_hashes.get(command_id, "")) == submitted_command_sha:
			command_source = "ROOT"
		elif str(staged_derived_hashes.get(command_id, "")) == submitted_command_sha:
			command_source = "DERIVED"
		else:
			return _reject("pending_command_source_binding_failed")
		if command_source == "ROOT" and (_derived_only_command_types_by_domain.get(str(command.get("domain_id", "")), []) as Array).has(str(command.get("command_type", ""))):
			return _reject("root_command_type_reserved_for_derived")
		var source_outbox_sha256 := str(staged_lineage.get(command_id, "")) if command_source == "DERIVED" else ""
		if command_source == "DERIVED" and source_outbox_sha256.is_empty():
			return _reject("derived_command_lineage_missing")
		var before_hash: String = ""
		if reuse_command_hash_chain and not preceding_command_after_hash.is_empty() and get_script() == load("res://scripts/v076/simulation/v076_deterministic_kernel.gd") and _v076_command_hash_chain_eligible(staged_rngs, staged_time):
			before_hash = preceding_command_after_hash
			_v076_command_hash_chain_reuse_count += 1
		else:
			before_hash = _fingerprint_projection(
				staged_tick,
				staged_next_sequence,
				staged_states,
				staged_rngs,
				remaining,
				staged_accepted_hashes,
				staged_root_hashes,
				staged_derived_hashes,
				staged_derived_outbox,
				staged_executed_hashes,
				staged_time
			)
		# Any handler call now invalidates the candidate until its complete after
		# projection has been validated and serialized below.
		preceding_command_after_hash = ""
		command["authority_sequence"] = staged_next_sequence
		staged_next_sequence += 1
		var execution_command_sha := StateCodec.fingerprint(command)
		if before_hash.is_empty() or execution_command_sha.is_empty():
			return _reject("execution_identity_empty")
		var domain_id := str(command.get("domain_id", ""))
		var rng: Variant = staged_rngs[domain_id]
		var before_rng: Dictionary = rng.snapshot()
		var handler: Variant = _create_domain_handler(domain_id)
		if handler == null:
			return _reject("domain_handler_script_instantiation_failed")
		var handler_result_variant: Variant = handler.call(
			"v076_apply_command",
			(staged_states[domain_id] as Dictionary).duplicate(true),
			command.duplicate(true),
			rng
		)
		if not (handler_result_variant is Dictionary):
			return _reject("domain_handler_result_not_dictionary")
		var handler_result := handler_result_variant as Dictionary
		var result_shape := _validate_handler_result(handler_result)
		if not bool(result_shape.get("valid", false)):
			return _reject(str(result_shape.get("reason", "domain_handler_result_invalid")))
		if not bool(handler_result.get("accepted", false)):
			return _reject(str(handler_result.get("reason", "domain_handler_rejected")))
		var outcome := str(handler_result.get("outcome", ""))
		var fizzle_reason := str(handler_result.get("reason", ""))
		var next_state := handler_result.get("state") as Dictionary
		var state_validation := StateCodec.validate(next_state, "$.domains.%s" % domain_id)
		if not bool(state_validation.get("valid", false)):
			return _reject(str(state_validation.get("reason", "domain_state_invalid")))
		var receipt: Dictionary = handler_result.get("receipt", {}) as Dictionary
		var receipt_validation := StateCodec.validate(receipt, "$.receipt")
		if not bool(receipt_validation.get("valid", false)):
			return _reject(str(receipt_validation.get("reason", "domain_receipt_invalid")))
		staged_states[domain_id] = next_state.duplicate(true)
		staged_executed_hashes[command_id] = submitted_command_sha
		var derived_stage := _stage_derived_commands(
			handler_result.get("derived_commands", []) as Array,
			command,
			execution_command_sha,
			staged_tick,
			remaining,
			staged_accepted_hashes,
			staged_derived_hashes,
			staged_derived_commands,
			staged_derived_outbox,
			staged_lineage,
			staged_command_tick
		)
		if not bool(derived_stage.get("accepted", false)):
			return _reject(str(derived_stage.get("reason", "derived_command_stage_failed")))
		emitted_derived_command_count += int(derived_stage.get("emitted_count", 0))
		if outcome == "FIZZLE":
			fizzle_count += 1
		var capture_command_hash: bool = reuse_command_hash_chain and get_script() == load("res://scripts/v076/simulation/v076_deterministic_kernel.gd") and _v076_command_hash_chain_eligible(staged_rngs, staged_time)
		var after_hash := _fingerprint_projection(
			staged_tick,
			staged_next_sequence,
			staged_states,
			staged_rngs,
			remaining,
			staged_accepted_hashes,
			staged_root_hashes,
			staged_derived_hashes,
			staged_derived_outbox,
			staged_executed_hashes,
			staged_time
		)
		if after_hash.is_empty():
			return _reject("after_state_identity_empty")
		if capture_command_hash:
			preceding_command_after_hash = after_hash
		staged_log.append({
			"authority_sequence": int(command.get("authority_sequence", 0)),
			"tick": staged_tick,
			"command_source": command_source,
			"source_outbox_sha256": source_outbox_sha256,
			"command": command,
			"submitted_command_sha256": submitted_command_sha,
			"command_sha256": execution_command_sha,
			"before_state_sha256": before_hash,
			"after_state_sha256": after_hash,
			"rng_before": before_rng,
			"rng_after": rng.snapshot(),
			"outcome": outcome,
			"fizzle_reason": fizzle_reason if outcome == "FIZZLE" else "",
			"receipt": receipt.duplicate(true),
		})
	_record_v076_tick_primitive_performance("commands_and_actions", Time.get_ticks_usec() - commands_and_actions_started_usec)
	_world_time = staged_time
	_current_tick = staged_tick
	_next_authority_sequence = staged_next_sequence
	_domain_states = staged_states
	_domain_rngs = staged_rngs
	_pending_commands = remaining
	_accepted_command_hashes = staged_accepted_hashes
	_root_command_hashes = staged_root_hashes
	_derived_command_hashes = staged_derived_hashes
	_derived_commands = staged_derived_commands
	_derived_outbox = staged_derived_outbox
	_derived_lineage_by_command_id = staged_lineage
	_executed_command_hashes = staged_executed_hashes
	_execution_log = staged_log
	var tick_state_fingerprint_started_usec := Time.get_ticks_usec()
	var tick_state_sha: String = _v076_empty_due_canonical_fingerprint() if reuse_empty_due_staging else state_fingerprint()
	_tick_hashes.append({"tick": _current_tick, "state_sha256": tick_state_sha})
	_record_v076_tick_primitive_performance("tick_state_fingerprint", Time.get_ticks_usec() - tick_state_fingerprint_started_usec)
	return {
		"accepted": true,
		"reason": "",
		"tick": _current_tick,
		"executed_command_count": due.size(),
		"emitted_derived_command_count": emitted_derived_command_count,
		"fizzle_count": fizzle_count,
	}


func _authority_projection() -> Dictionary:
	return _projection_for(
		_current_tick,
		_next_authority_sequence,
		_domain_states,
		_domain_rngs,
		_pending_commands,
		_accepted_command_hashes,
		_root_command_hashes,
		_derived_command_hashes,
		_derived_outbox,
		_executed_command_hashes
	)


func _projection_for(
	tick: int,
	next_sequence: int,
	states: Dictionary,
	rngs: Dictionary,
	pending: Array,
	accepted_hashes: Dictionary,
	root_hashes: Dictionary,
	derived_hashes: Dictionary,
	projected_derived_outbox: Array,
	executed_hashes: Dictionary,
	projected_time: Variant = null
) -> Dictionary:
	var projection := {
		"schema_version": _active_schema(),
		"root_seed": _root_seed,
		"current_tick": tick,
		"next_authority_sequence": next_sequence,
		"domain_states": states.duplicate(true),
		"domain_rng": _rng_snapshots_from(rngs),
		"pending_commands": _sorted_commands(pending),
		"accepted_command_hashes": accepted_hashes.duplicate(true),
		"root_command_hashes": root_hashes.duplicate(true),
		"derived_command_hashes": derived_hashes.duplicate(true),
		"derived_outbox": projected_derived_outbox.duplicate(true),
		"executed_command_hashes": executed_hashes.duplicate(true),
	}
	var clock: Dictionary = _world_time if projected_time == null else projected_time
	if not clock.is_empty():
		projection["world_time"] = clock.duplicate(true)
	return projection


func _fingerprint_projection(
	tick: int,
	next_sequence: int,
	states: Dictionary,
	rngs: Dictionary,
	pending: Array,
	accepted_hashes: Dictionary,
	root_hashes: Dictionary,
	derived_hashes: Dictionary,
	projected_derived_outbox: Array,
	executed_hashes: Dictionary,
	projected_time: Variant = null
) -> String:
	var projection := _projection_for(
		tick,
		next_sequence,
		states,
		rngs,
		pending,
		accepted_hashes,
		root_hashes,
		derived_hashes,
		projected_derived_outbox,
		executed_hashes,
		projected_time
	)
	if OS.get_environment("V076_KERNEL_COMPLETE_SUCCESS_VALIDATION") == "1" and Thread.is_main_thread() and get_script() == load("res://scripts/v076/simulation/v076_deterministic_kernel.gd") and SuccessValidator == load("res://scripts/v076/simulation/v076_authority_success_validator.gd") and _v076_success_validator_source_qualified():
		return SuccessValidator.fingerprint(projection)
	return StateCodec.fingerprint(projection)


func _rng_snapshots() -> Dictionary:
	return _rng_snapshots_from(_domain_rngs)


func _rng_snapshots_from(rngs: Dictionary) -> Dictionary:
	var snapshots := {}
	for domain_id_variant in rngs.keys():
		var domain_id := str(domain_id_variant)
		var rng: Variant = rngs[domain_id]
		snapshots[domain_id] = rng.snapshot()
	return snapshots


func _clone_rngs(source_rngs: Dictionary) -> Dictionary:
	var clones := {}
	for domain_id_variant in source_rngs.keys():
		var domain_id := str(domain_id_variant)
		var source_rng: Variant = source_rngs[domain_id]
		var clone := DomainRng.new()
		var configured := clone.configure(_root_seed, domain_id)
		if not bool(configured.get("accepted", false)):
			return {}
		var restored := clone.restore(source_rng.snapshot())
		if not bool(restored.get("accepted", false)):
			return {}
		clones[domain_id] = clone
	return clones


func _sorted_commands(commands: Array) -> Array:
	var sorted := commands.duplicate(true)
	sorted.sort_custom(AuthorityCommand.less_than)
	return sorted


func _validate_handler_result(result: Dictionary) -> Dictionary:
	var expected_fields := ["accepted", "reason", "outcome", "state", "receipt", "derived_commands"]
	if result.size() != expected_fields.size():
		return {"valid": false, "reason": "domain_handler_result_field_count_mismatch"}
	for field_name in expected_fields:
		if not result.has(field_name):
			return {"valid": false, "reason": "domain_handler_result_field_missing:%s" % field_name}
	if (
		typeof(result.get("accepted")) != TYPE_BOOL
		or typeof(result.get("reason")) != TYPE_STRING
		or typeof(result.get("outcome")) != TYPE_STRING
		or not (result.get("state") is Dictionary)
		or not (result.get("receipt") is Dictionary)
		or not (result.get("derived_commands") is Array)
	):
		return {"valid": false, "reason": "domain_handler_result_field_type_mismatch"}
	var accepted := bool(result.get("accepted", false))
	var reason := str(result.get("reason", ""))
	var outcome := str(result.get("outcome", ""))
	var result_derived_commands := result.get("derived_commands", []) as Array
	if not accepted:
		if outcome != "REJECT" or reason.is_empty() or not result_derived_commands.is_empty():
			return {"valid": false, "reason": "domain_handler_rejection_contract_invalid"}
		return {"valid": true, "reason": ""}
	if outcome == "COMMIT":
		if not reason.is_empty():
			return {"valid": false, "reason": "domain_handler_commit_reason_not_empty"}
	elif outcome == "FIZZLE":
		if reason.is_empty() or not result_derived_commands.is_empty():
			return {"valid": false, "reason": "domain_handler_fizzle_contract_invalid"}
	else:
		return {"valid": false, "reason": "domain_handler_outcome_invalid"}
	return {"valid": true, "reason": ""}


func _stage_derived_commands(
	emitted_commands: Array,
	source_command: Dictionary,
	source_execution_sha256: String,
	staged_tick: int,
	pending: Array,
	accepted_hashes: Dictionary,
	derived_hashes: Dictionary,
	all_derived_commands: Array,
	staged_outbox: Array,
	lineage_by_command_id: Dictionary,
	staged_command_tick: int = -1
) -> Dictionary:
	var ordered := _sorted_commands(emitted_commands)
	for command_variant in ordered:
		if not (command_variant is Dictionary):
			return {"accepted": false, "reason": "derived_command_not_dictionary"}
		var derived_command := (command_variant as Dictionary).duplicate(true)
		var validation := AuthorityCommand.validate(derived_command)
		if not bool(validation.get("valid", false)):
			return {"accepted": false, "reason": "derived_command_invalid:%s" % str(validation.get("reason", ""))}
		var command_id := str(derived_command.get("command_id", ""))
		var domain_id := str(derived_command.get("domain_id", ""))
		var command_sha256 := AuthorityCommand.fingerprint(derived_command)
		if not _domain_handlers.has(domain_id):
			return {"accepted": false, "reason": "derived_command_domain_not_registered"}
		if int(derived_command.get("scheduled_tick", 0)) <= (staged_tick if staged_command_tick < 0 else staged_command_tick):
			return {"accepted": false, "reason": "derived_command_tick_not_future"}
		if int(derived_command.get("producer_sequence", -1)) != int(source_command.get("authority_sequence", 0)):
			return {"accepted": false, "reason": "derived_command_producer_sequence_mismatch"}
		if command_sha256.is_empty() or accepted_hashes.has(command_id):
			return {"accepted": false, "reason": "derived_command_identity_collision"}
		var outbox_entry := {
			"emitted_at_tick": staged_tick,
			"source_authority_sequence": int(source_command.get("authority_sequence", 0)),
			"source_command_id": str(source_command.get("command_id", "")),
			"source_command_sha256": source_execution_sha256,
			"derived_command": derived_command.duplicate(true),
			"derived_command_sha256": command_sha256,
		}
		var outbox_sha256 := StateCodec.fingerprint(outbox_entry)
		if outbox_sha256.is_empty():
			return {"accepted": false, "reason": "derived_outbox_identity_empty"}
		accepted_hashes[command_id] = command_sha256
		derived_hashes[command_id] = command_sha256
		all_derived_commands.append(derived_command.duplicate(true))
		pending.append(derived_command.duplicate(true))
		staged_outbox.append(outbox_entry)
		lineage_by_command_id[command_id] = outbox_sha256
	return {"accepted": true, "reason": "", "emitted_count": ordered.size()}


func _lineage_by_command_id(outbox: Array) -> Dictionary:
	var result := {}
	for entry_variant in outbox:
		if not (entry_variant is Dictionary):
			return {}
		var entry := entry_variant as Dictionary
		if not (entry.get("derived_command") is Dictionary):
			return {}
		var command_id := str((entry.get("derived_command", {}) as Dictionary).get("command_id", ""))
		var entry_sha256 := StateCodec.fingerprint(entry)
		if command_id.is_empty() or entry_sha256.is_empty() or result.has(command_id):
			return {}
		result[command_id] = entry_sha256
	return result


func _validate_snapshot_semantics(
	tick: int,
	next_sequence: int,
	pending: Array,
	snapshot_root_commands: Array,
	snapshot_derived_commands: Array,
	accepted_hashes: Dictionary,
	root_hashes: Dictionary,
	derived_hashes: Dictionary,
	snapshot_derived_outbox: Array,
	executed_hashes: Dictionary,
	snapshot_execution_log: Array,
	snapshot_tick_hashes: Array
) -> Dictionary:
	if (
		_sorted_commands(pending) != pending
		or _sorted_commands(snapshot_root_commands) != snapshot_root_commands
		or _sorted_commands(snapshot_derived_commands) != snapshot_derived_commands
	):
		return {"valid": false, "reason": "snapshot_command_inventory_not_canonical"}
	if (
		accepted_hashes.size() != snapshot_root_commands.size() + snapshot_derived_commands.size()
		or root_hashes.size() != snapshot_root_commands.size()
		or derived_hashes.size() != snapshot_derived_commands.size()
		or accepted_hashes.size() != pending.size() + executed_hashes.size()
		or snapshot_derived_outbox.size() != snapshot_derived_commands.size()
	):
		return {"valid": false, "reason": "snapshot_command_inventory_count_mismatch"}
	var accepted_ids := {}
	for source_case_variant in [
		{"commands": snapshot_root_commands, "source_hashes": root_hashes, "other_hashes": derived_hashes},
		{"commands": snapshot_derived_commands, "source_hashes": derived_hashes, "other_hashes": root_hashes},
	]:
		var source_case := source_case_variant as Dictionary
		var source_hashes := source_case.get("source_hashes", {}) as Dictionary
		var other_hashes := source_case.get("other_hashes", {}) as Dictionary
		for command_variant in source_case.get("commands", []) as Array:
			var command := command_variant as Dictionary
			var command_id := str(command.get("command_id", ""))
			var domain_id := str(command.get("domain_id", ""))
			var command_sha := AuthorityCommand.fingerprint(command)
			if (
				command_id.is_empty()
				or not _domain_handlers.has(domain_id)
				or command_sha.is_empty()
				or accepted_ids.has(command_id)
				or other_hashes.has(command_id)
				or str(source_hashes.get(command_id, "")) != command_sha
				or str(accepted_hashes.get(command_id, "")) != command_sha
			):
				return {"valid": false, "reason": "snapshot_accepted_command_cross_binding_failed"}
			accepted_ids[command_id] = true
	for pending_variant in pending:
		var pending_command := pending_variant as Dictionary
		var pending_id := str(pending_command.get("command_id", ""))
		if not accepted_ids.has(pending_id) or executed_hashes.has(pending_id) or str(accepted_hashes.get(pending_id, "")) != AuthorityCommand.fingerprint(pending_command):
			return {"valid": false, "reason": "snapshot_pending_command_cross_binding_failed"}
	var lineage_by_command_id := _lineage_by_command_id(snapshot_derived_outbox)
	if lineage_by_command_id.size() != snapshot_derived_commands.size():
		return {"valid": false, "reason": "snapshot_derived_outbox_identity_invalid"}
	for entry_variant in snapshot_derived_outbox:
		var entry := entry_variant as Dictionary
		var expected_fields := [
			"emitted_at_tick", "source_authority_sequence", "source_command_id",
			"source_command_sha256", "derived_command", "derived_command_sha256",
		]
		if entry.size() != expected_fields.size():
			return {"valid": false, "reason": "snapshot_derived_outbox_shape_invalid"}
		for field_name in expected_fields:
			if not entry.has(field_name):
				return {"valid": false, "reason": "snapshot_derived_outbox_shape_invalid"}
		if not (entry.get("derived_command") is Dictionary):
			return {"valid": false, "reason": "snapshot_derived_outbox_command_invalid"}
		var derived_command := entry.get("derived_command", {}) as Dictionary
		var derived_id := str(derived_command.get("command_id", ""))
		var derived_sha := AuthorityCommand.fingerprint(derived_command)
		if (
			int(entry.get("emitted_at_tick", 0)) < 1
			or int(entry.get("emitted_at_tick", 0)) > tick
			or int(entry.get("source_authority_sequence", 0)) < 1
			or str(entry.get("source_command_id", "")).is_empty()
			or str(entry.get("source_command_sha256", "")).is_empty()
			or derived_sha.is_empty()
			or str(entry.get("derived_command_sha256", "")) != derived_sha
			or str(derived_hashes.get(derived_id, "")) != derived_sha
			or int(derived_command.get("producer_sequence", -1)) != int(entry.get("source_authority_sequence", 0))
		):
			return {"valid": false, "reason": "snapshot_derived_outbox_cross_binding_failed"}
	if snapshot_execution_log.size() != executed_hashes.size() or next_sequence != snapshot_execution_log.size() + 1:
		return {"valid": false, "reason": "snapshot_execution_cursor_mismatch"}
	var previous_entry: Dictionary = {}
	var execution_entry_by_sequence := {}
	for index in range(snapshot_execution_log.size()):
		if not (snapshot_execution_log[index] is Dictionary):
			return {"valid": false, "reason": "snapshot_execution_entry_invalid"}
		var entry := snapshot_execution_log[index] as Dictionary
		if not (entry.get("command") is Dictionary):
			return {"valid": false, "reason": "snapshot_execution_command_shape_invalid"}
		var execution_command := entry.get("command", {}) as Dictionary
		var authority_sequence := int(entry.get("authority_sequence", 0))
		if authority_sequence != index + 1 or int(execution_command.get("authority_sequence", 0)) != authority_sequence:
			return {"valid": false, "reason": "snapshot_authority_sequence_gap"}
		var entry_tick := int(entry.get("tick", 0))
		if entry_tick < 1 or entry_tick > tick or (not previous_entry.is_empty() and entry_tick < int(previous_entry.get("tick", 0))):
			return {"valid": false, "reason": "snapshot_execution_tick_order_invalid"}
		var submitted_command := execution_command.duplicate(true)
		submitted_command.erase("authority_sequence")
		var submitted_validation := AuthorityCommand.validate(submitted_command)
		var command_id := str(submitted_command.get("command_id", ""))
		if not bool(submitted_validation.get("valid", false)) or not _domain_handlers.has(str(submitted_command.get("domain_id", ""))) or str(entry.get("submitted_command_sha256", "")) != AuthorityCommand.fingerprint(submitted_command):
			return {"valid": false, "reason": "snapshot_submitted_command_binding_failed"}
		if str(entry.get("command_sha256", "")) != StateCodec.fingerprint(execution_command) or str(executed_hashes.get(command_id, "")) != str(entry.get("submitted_command_sha256", "")):
			return {"valid": false, "reason": "snapshot_execution_command_binding_failed"}
		var command_source := str(entry.get("command_source", ""))
		var source_outbox_sha256 := str(entry.get("source_outbox_sha256", ""))
		if command_source == "ROOT":
			if not root_hashes.has(command_id) or not source_outbox_sha256.is_empty():
				return {"valid": false, "reason": "snapshot_root_execution_source_invalid"}
		elif command_source == "DERIVED":
			if not derived_hashes.has(command_id) or source_outbox_sha256 != str(lineage_by_command_id.get(command_id, "")):
				return {"valid": false, "reason": "snapshot_derived_execution_source_invalid"}
		else:
			return {"valid": false, "reason": "snapshot_execution_source_invalid"}
		var outcome := str(entry.get("outcome", ""))
		var fizzle_reason := str(entry.get("fizzle_reason", ""))
		if (
			(outcome != "COMMIT" and outcome != "FIZZLE")
			or (outcome == "COMMIT" and not fizzle_reason.is_empty())
			or (outcome == "FIZZLE" and fizzle_reason.is_empty())
		):
			return {"valid": false, "reason": "snapshot_execution_outcome_invalid"}
		if str(entry.get("before_state_sha256", "")).is_empty() or str(entry.get("after_state_sha256", "")).is_empty():
			return {"valid": false, "reason": "snapshot_execution_state_identity_empty"}
		if not previous_entry.is_empty() and int(previous_entry.get("tick", 0)) == entry_tick and str(previous_entry.get("after_state_sha256", "")) != str(entry.get("before_state_sha256", "")):
			return {"valid": false, "reason": "snapshot_execution_hash_chain_broken"}
		execution_entry_by_sequence[authority_sequence] = entry
		previous_entry = entry
	for outbox_variant in snapshot_derived_outbox:
		var outbox_entry := outbox_variant as Dictionary
		var source_sequence := int(outbox_entry.get("source_authority_sequence", 0))
		if not execution_entry_by_sequence.has(source_sequence):
			return {"valid": false, "reason": "snapshot_derived_outbox_source_missing"}
		var source_entry := execution_entry_by_sequence[source_sequence] as Dictionary
		var source_command := source_entry.get("command", {}) as Dictionary
		if (
			int(outbox_entry.get("emitted_at_tick", 0)) != int(source_entry.get("tick", 0))
			or str(outbox_entry.get("source_command_id", "")) != str(source_command.get("command_id", ""))
			or str(outbox_entry.get("source_command_sha256", "")) != str(source_entry.get("command_sha256", ""))
			or str(source_entry.get("outcome", "")) != "COMMIT"
		):
			return {"valid": false, "reason": "snapshot_derived_outbox_source_binding_failed"}
	if snapshot_tick_hashes.size() != tick:
		return {"valid": false, "reason": "snapshot_tick_hash_count_mismatch"}
	for index in range(snapshot_tick_hashes.size()):
		if not (snapshot_tick_hashes[index] is Dictionary):
			return {"valid": false, "reason": "snapshot_tick_hash_invalid"}
		var tick_entry := snapshot_tick_hashes[index] as Dictionary
		if int(tick_entry.get("tick", 0)) != index + 1 or str(tick_entry.get("state_sha256", "")).is_empty():
			return {"valid": false, "reason": "snapshot_tick_hash_sequence_invalid"}
	return {"valid": true, "reason": ""}


func _validate_snapshot_shape(snapshot: Dictionary) -> Dictionary:
	var expected_types := {
		"schema_version": TYPE_INT,
		"tick_rate_hz": TYPE_INT,
		"tick_duration_us": TYPE_INT,
		"root_seed": TYPE_INT,
		"current_tick": TYPE_INT,
		"next_authority_sequence": TYPE_INT,
		"initial_domain_states": TYPE_DICTIONARY,
		"domain_states": TYPE_DICTIONARY,
		"domain_rng": TYPE_DICTIONARY,
		"pending_commands": TYPE_ARRAY,
		"root_commands": TYPE_ARRAY,
		"derived_commands": TYPE_ARRAY,
		"accepted_command_hashes": TYPE_DICTIONARY,
		"root_command_hashes": TYPE_DICTIONARY,
		"derived_command_hashes": TYPE_DICTIONARY,
		"derived_outbox": TYPE_ARRAY,
		"derived_outbox_sha256": TYPE_STRING,
		"executed_command_hashes": TYPE_DICTIONARY,
		"execution_log": TYPE_ARRAY,
		"execution_log_cursor": TYPE_INT,
		"execution_log_sha256": TYPE_STRING,
		"tick_hashes": TYPE_ARRAY,
		"authority_state_sha256": TYPE_STRING,
	}
	if int(snapshot.get("schema_version", 0)) == WORLD_TIME_SCHEMA_VERSION:
		expected_types["world_time"] = TYPE_DICTIONARY
	if snapshot.size() != expected_types.size():
		return {"valid": false, "reason": "snapshot_field_count_mismatch"}
	for field_name_variant in expected_types.keys():
		var field_name := str(field_name_variant)
		if not snapshot.has(field_name) or typeof(snapshot.get(field_name)) != int(expected_types[field_name]):
			return {"valid": false, "reason": "snapshot_field_type_mismatch:%s" % field_name}
	if (
		str(snapshot.get("derived_outbox_sha256", "")).is_empty()
		or str(snapshot.get("execution_log_sha256", "")).is_empty()
		or str(snapshot.get("authority_state_sha256", "")).is_empty()
	):
		return {"valid": false, "reason": "snapshot_required_identity_empty"}
	return {"valid": true, "reason": ""}


func _validate_snapshot_replay(
	tick: int,
	initial_states: Dictionary,
	replay_root_commands: Array,
	expected_derived_commands: Array,
	expected_derived_outbox: Array,
	expected_execution_log: Array,
	expected_tick_hashes: Array,
	expected_state_sha256: String,
	expected_time: Dictionary = {}
) -> Dictionary:
	var verifier: Variant = (get_script() as Script).new()
	var configured: Dictionary = verifier.configure(_root_seed)
	if not bool(configured.get("accepted", false)):
		verifier.free()
		return {"valid": false, "reason": "snapshot_replay_configure_failed"}
	var domain_ids: Array = initial_states.keys()
	domain_ids.sort()
	for domain_id_variant in domain_ids:
		var domain_id := str(domain_id_variant)
		if not _domain_handlers.has(domain_id):
			verifier.free()
			return {"valid": false, "reason": "snapshot_replay_domain_missing"}
		var registered: Dictionary = verifier.register_domain(domain_id, initial_states[domain_id] as Dictionary, _domain_handlers[domain_id])
		if not bool(registered.get("accepted", false)):
			verifier.free()
			return {"valid": false, "reason": "snapshot_replay_domain_rejected"}
	var advanced: Dictionary
	if not expected_time.is_empty():
		var enabled: Dictionary = verifier.enable_world_time(str(expected_time.get("match_id", "")), expected_time.get("domain_ids", []) as Array)
		if not bool(enabled.get("accepted", false)):
			verifier.free()
			return {"valid": false, "reason": "snapshot_replay_time_config_failed"}
		advanced = verifier.replay_world_inputs(expected_time.get("input_history", []) as Array, replay_root_commands, tick)
	else:
		for command_variant in replay_root_commands:
			var submitted: Dictionary = verifier.submit_command(command_variant as Dictionary)
			if not bool(submitted.get("accepted", false)) or bool(submitted.get("duplicate", false)):
				verifier.free()
				return {"valid": false, "reason": "snapshot_replay_command_rejected"}
		advanced = verifier.advance_ticks(tick)
	if not bool(advanced.get("accepted", false)) or verifier.current_tick() != tick:
		verifier.free()
		return {"valid": false, "reason": "snapshot_replay_advance_failed"}
	var replay_green: bool = (
		verifier.state_fingerprint() == expected_state_sha256
		and verifier.derived_commands() == expected_derived_commands
		and verifier.derived_outbox() == expected_derived_outbox
		and verifier.execution_log() == expected_execution_log
		and verifier.tick_hashes() == expected_tick_hashes
	)
	verifier.free()
	return {"valid": replay_green, "reason": "" if replay_green else "snapshot_replay_evidence_mismatch"}


func _validate_handler_script(domain_id: String, handler_script: Variant) -> Dictionary:
	# The kernel accepts an instantiable Script, not a user-controlled factory.
	# Every reducer is therefore created by Script.new(); cached or rotating child
	# instances cannot satisfy the registration API.
	if handler_script == null or not (handler_script is Script) or not handler_script.can_instantiate():
		return {"valid": false, "reason": "domain_handler_script_not_instantiable"}
	var sample_a: Variant = handler_script.new()
	var sample_b: Variant = handler_script.new()
	if sample_a == null or sample_b == null or not (sample_a is RefCounted) or not (sample_b is RefCounted) or sample_a == sample_b:
		return {"valid": false, "reason": "domain_handler_script_did_not_create_fresh_handler"}
	if not sample_a.has_method("v076_domain_contract") or not sample_a.has_method("v076_apply_command"):
		return {"valid": false, "reason": "domain_handler_script_contract_missing"}
	if not sample_b.has_method("v076_domain_contract") or not sample_b.has_method("v076_apply_command"):
		return {"valid": false, "reason": "domain_handler_script_contract_missing"}
	var contract_variant: Variant = sample_a.call("v076_domain_contract", domain_id)
	if not (contract_variant is Dictionary):
		return {"valid": false, "reason": "domain_handler_contract_not_dictionary"}
	var contract := contract_variant as Dictionary
	var expected_contract := {
		"schema_version": 1,
		"domain_id": domain_id,
		"stateless_handler": true,
		"deterministic": true,
		"replay_safe": true,
		"external_side_effects_allowed": false,
		"owns_presentation": false,
		"derived_only_command_types": contract.get("derived_only_command_types", []),
	}
	if contract != expected_contract:
		return {"valid": false, "reason": "domain_handler_purity_contract_rejected"}
	if sample_b.call("v076_domain_contract", domain_id) != expected_contract:
		return {"valid": false, "reason": "domain_handler_purity_contract_rejected"}
	if not (contract.get("derived_only_command_types") is Array):
		return {"valid": false, "reason": "domain_handler_derived_only_types_not_array"}
	var derived_only_types := (contract.get("derived_only_command_types", []) as Array).duplicate()
	var seen_types := {}
	for command_type_variant in derived_only_types:
		if typeof(command_type_variant) != TYPE_STRING or str(command_type_variant).is_empty() or seen_types.has(command_type_variant):
			return {"valid": false, "reason": "domain_handler_derived_only_type_invalid"}
		seen_types[command_type_variant] = true
	var sorted_types := derived_only_types.duplicate()
	sorted_types.sort()
	if sorted_types != derived_only_types:
		return {"valid": false, "reason": "domain_handler_derived_only_types_not_sorted"}
	return {"valid": true, "reason": "", "derived_only_command_types": derived_only_types}


func _create_domain_handler(domain_id: String) -> Variant:
	if not _domain_handlers.has(domain_id):
		return null
	var handler_script: Variant = _domain_handlers[domain_id]
	if not (handler_script is Script) or not handler_script.can_instantiate():
		return null
	var handler: Variant = handler_script.new()
	if handler == null or not (handler is RefCounted) or not handler.has_method("v076_apply_command"):
		return null
	return handler


func _same_string_key_set(left: Dictionary, right: Dictionary) -> bool:
	var left_keys: Array = left.keys()
	var right_keys: Array = right.keys()
	left_keys.sort()
	right_keys.sort()
	return left_keys == right_keys


func _reject(reason: String) -> Dictionary:
	_rejection_count += 1
	_last_rejection = reason
	return {"accepted": false, "reason": reason}


# World-time v3 is an opt-in interpretation inside this existing Kernel.
# No second accumulator, reducer, command queue, or authority-sequence owner.
func enable_world_time(match_id: String, domain_ids: Array) -> Dictionary:
	_v076_empty_due_canonical_cache.clear()
	if not _configured or _advancing or _current_tick != 0 or _elapsed_remainder_us != 0 or not _accepted_command_hashes.is_empty() or not _world_time.is_empty():
		return _reject("world_time_requires_pristine_configured_tick_zero")
	for domain_id in domain_ids:
		if typeof(domain_id) != TYPE_STRING:
			return _reject("world_time_domain_type_invalid")
	var expected: Array = _domain_handlers.keys()
	expected.sort()
	if match_id.is_empty() or expected.is_empty() or domain_ids != expected:
		return _reject("world_time_requires_complete_canonical_domain_set")
	_world_time = {"match_id": match_id, "domain_ids": domain_ids.duplicate(),
		"world_tick": 0, "frozen_tick_total": 0, "phase": {},
		"completed_phases": {}, "input_history": []}
	return {"accepted": true, "reason": "", "schema_version": WORLD_TIME_SCHEMA_VERSION}


func command_tick(domain_id: String) -> int:
	if not _domain_handlers.has(domain_id):
		return -1
	return int(_world_time.get("world_tick", _current_tick))


func require_tick_consumer_ack(consumer: Callable) -> Dictionary:
	if _world_time.is_empty() or _current_tick != 0 or _elapsed_remainder_us != 0 or _advancing or _tick_consumer_ack_required or not consumer.is_valid():
		return _reject("tick_consumer_ack_binding_not_initial")
	var connections := get_signal_connection_list("tick_committed")
	if connections.size() != 1 or connections[0].get("callable") != consumer or int(connections[0].get("flags", -1)) != 0:
		return _reject("tick_consumer_ack_requires_unique_synchronous_connection")
	_required_tick_consumer = consumer
	_tick_consumer_ack_required = true
	return {"accepted": true, "reason": ""}


# The existing advance_elapsed_us / advance_ticks remain synchronous by default.
# Only the bound production render consumer may opt into a resumable callback.
func advance_elapsed_us_with_pending_consumer(elapsed_us: int, consumer: Callable) -> Dictionary:
	if not _tick_consumer_ack_required or consumer != _required_tick_consumer \
			or not _tick_consumer_binding_valid() or _tick_consumer_pending_mode:
		return _reject("pending_tick_consumer_identity_invalid")
	_tick_consumer_pending_mode = true
	var result := advance_elapsed_us(elapsed_us)
	_tick_consumer_pending_mode = false
	return result


func pend_committed_tick_consumer(consumer: Callable, tick: int) -> Dictionary:
	if not _world_consumer_failure.is_empty() or not _tick_consumer_pending_mode \
			or not _tick_consumer_ack_required or not _tick_consumer_active \
			or _tick_consumer_acknowledged or _tick_consumer_pending \
			or consumer != _required_tick_consumer or tick != _current_tick:
		return _reject("tick_consumer_pending_not_current")
	_tick_consumer_pending = true
	_tick_consumer_pending_nonce += 1
	return {"accepted": true, "current_tick": tick, "consumer_pending": true, "pending_nonce": _tick_consumer_pending_nonce}


func pending_tick_consumer_snapshot(consumer: Callable) -> Dictionary:
	if consumer != _required_tick_consumer or not _tick_consumer_binding_valid():
		return {"accepted": false, "reason": "pending_tick_consumer_identity_invalid"}
	return {"accepted": true, "consumer_pending": _tick_consumer_pending,
		"current_tick": _current_tick, "reason": _world_consumer_failure, "pending_nonce": _tick_consumer_pending_nonce}


func resume_pending_tick_consumer(consumer: Callable, tick: int, pending_nonce: int) -> Dictionary:
	if not _world_consumer_failure.is_empty():
		return _reject("kernel_consumer_halted:" + _world_consumer_failure)
	if not _tick_consumer_pending or _advancing or _tick_consumer_active \
			or pending_nonce != _tick_consumer_pending_nonce \
			or consumer != _required_tick_consumer or tick != _current_tick \
			or not _tick_consumer_binding_valid():
		return _reject("pending_tick_consumer_resume_invalid")
	_advancing = true
	_tick_consumer_pending = false
	_tick_consumer_pending_mode = true
	_tick_consumer_active = true
	# The signal is emitted ONCE for this Tick. Resume only its bound consumer.
	_required_tick_consumer.call(tick)
	_tick_consumer_active = false
	_tick_consumer_pending_mode = false
	if not _tick_consumer_acknowledged and not _tick_consumer_pending \
			and _world_consumer_failure.is_empty():
		_world_consumer_failure = "tick_consumer_ack_missing_on_resume"
	_advancing = false
	if not _world_consumer_failure.is_empty():
		return _reject("kernel_consumer_halted:" + _world_consumer_failure)
	return {"accepted": true, "current_tick": _current_tick,
		"advanced_tick_count": 0, "consumer_pending": _tick_consumer_pending,
		"fully_consumed_tick_count": 0 if _tick_consumer_pending else 1, "pending_nonce": _tick_consumer_pending_nonce}


func acknowledge_committed_tick(consumer: Callable, tick: int) -> Dictionary:
	if not _world_consumer_failure.is_empty() or not _tick_consumer_ack_required or not _tick_consumer_active or _tick_consumer_pending or _tick_consumer_acknowledged or consumer != _required_tick_consumer or tick != _current_tick:
		return _reject("tick_consumer_ack_not_current")
	_tick_consumer_acknowledged = true
	return {"accepted": true, "reason": ""}


func _tick_consumer_binding_valid() -> bool:
	if not _tick_consumer_ack_required:
		return true
	var connections := get_signal_connection_list("tick_committed")
	return _required_tick_consumer.is_valid() and connections.size() == 1 and connections[0].get("callable") == _required_tick_consumer and int(connections[0].get("flags", -1)) == 0


func halt_failed_tick_consumer(reason: String) -> Dictionary:
	if _world_time.is_empty() or not _tick_consumer_active or reason.is_empty():
		return _reject("consumer_failure_requires_live_v3_tick_callback")
	if _world_consumer_failure.is_empty():
		_world_consumer_failure = reason
	return {"accepted": true, "reason": "", "current_tick": _current_tick}


func world_phase_snapshot() -> Dictionary:
	if not _world_consumer_failure.is_empty():
		return {"valid": false, "reason": "kernel_consumer_halted", "current_tick": _current_tick}
	if _world_time.is_empty():
		return {"valid": false, "reason": "world_time_not_enabled"}
	return {"valid": true, "reason": "", "match_id": _world_time["match_id"],
		"current_tick": _current_tick, "world_tick": _world_time["world_tick"],
		"frozen_tick_total": _world_time["frozen_tick_total"],
		"phase": (_world_time["phase"] as Dictionary).duplicate(true)}


func enter_world_phase(match_id: String, batch_id: String, kind: String) -> Dictionary:
	_v076_empty_due_canonical_cache.clear()
	if _tick_consumer_pending and not _tick_consumer_active:
		return _reject("tick_consumer_pending_external_phase_change")
	if not _world_consumer_failure.is_empty():
		return _reject("kernel_consumer_halted")
	if _world_time.is_empty() or str(_world_time.get("match_id", "")) != match_id or batch_id.is_empty() or kind not in ["resolving", "maintenance"]:
		return _reject("world_phase_identity_invalid")
	var phase_key := StateCodec.fingerprint({"batch_id": batch_id, "kind": kind})
	var active := _world_time["phase"] as Dictionary
	if not active.is_empty():
		if str(active.get("phase_key", "")) == phase_key:
			return {"accepted": true, "reason": "", "duplicate": true, "phase": active.duplicate(true)}
		return _reject("world_phase_already_active")
	if (_world_time["completed_phases"] as Dictionary).has(phase_key):
		return _reject("world_phase_already_completed")
	var phase := {"match_id": match_id, "batch_id": batch_id, "kind": kind,
		"phase_key": phase_key, "entered_tick": _current_tick,
		"deadline_tick": _current_tick + MAINTENANCE_DURATION_TICKS if kind == "maintenance" else -1,
		"expired": false}
	phase["boundary_id"] = StateCodec.fingerprint(phase)
	_world_time["phase"] = phase
	_record_time_input("enter", {"match_id": match_id, "batch_id": batch_id, "kind": kind})
	return {"accepted": true, "reason": "", "duplicate": false, "phase": phase.duplicate(true)}


func close_world_phase(boundary_id: String, reason: String) -> Dictionary:
	_v076_empty_due_canonical_cache.clear()
	if _tick_consumer_pending and not _tick_consumer_active:
		return _reject("tick_consumer_pending_external_phase_change")
	if not _world_consumer_failure.is_empty():
		return _reject("kernel_consumer_halted")
	if _world_time.is_empty() or boundary_id.is_empty():
		return _reject("world_phase_identity_invalid")
	var completed := _world_time["completed_phases"] as Dictionary
	for entry in completed.values():
		if str(entry.get("boundary_id", "")) == boundary_id:
			if str(entry.get("reason", "")) == reason:
				return {"accepted": true, "reason": "", "duplicate": true}
			return _reject("world_phase_completion_collision")
	var phase := _world_time["phase"] as Dictionary
	if str(phase.get("boundary_id", "")) != boundary_id:
		return _reject("world_phase_not_current")
	var valid_reason := (reason == "resolved" if str(phase["kind"]) == "resolving" else reason == ("system_expiry" if bool(phase["expired"]) else "manual_complete"))
	if not valid_reason:
		return _reject("world_phase_completion_reason_invalid")
	completed[str(phase["phase_key"])] = {"boundary_id": boundary_id, "reason": reason, "closed_tick": _current_tick}
	_world_time["phase"] = {}
	_record_time_input("close", {"boundary_id": boundary_id, "reason": reason})
	return {"accepted": true, "reason": "", "duplicate": false}


func _world_phase_blocked() -> bool:
	return not _world_time.is_empty() and bool((_world_time.get("phase", {}) as Dictionary).get("expired", false))


func _active_schema() -> int:
	return SCHEMA_VERSION if _world_time.is_empty() else WORLD_TIME_SCHEMA_VERSION


func _record_time_input(kind: String, payload: Dictionary) -> void:
	if not _world_time.is_empty():
		(_world_time["input_history"] as Array).append({"at_tick": _current_tick, "kind": kind, "payload": payload.duplicate(true)})


func _world_time_config_matches(clock: Dictionary) -> bool:
	if _world_time.is_empty():
		return clock.is_empty()
	var fields := {"match_id": TYPE_STRING, "domain_ids": TYPE_ARRAY,
		"world_tick": TYPE_INT, "frozen_tick_total": TYPE_INT, "phase": TYPE_DICTIONARY,
		"completed_phases": TYPE_DICTIONARY, "input_history": TYPE_ARRAY}
	if clock.size() != fields.size():
		return false
	for key in fields:
		if typeof(clock.get(key)) != int(fields[key]):
			return false
	return clock["match_id"] == _world_time["match_id"] and clock["domain_ids"] == _world_time["domain_ids"] and int(clock["world_tick"]) >= 0 and int(clock["frozen_tick_total"]) >= 0


# Only fresh v3 verifiers can consume this journal. Inputs are replayed after
# their recorded committed tick, in original order, never preloaded at tick0.
func replay_world_inputs(history: Array, roots: Array, final_tick: int) -> Dictionary:
	if _world_time.is_empty() or _advancing or _current_tick != 0 or not _accepted_command_hashes.is_empty() or not (_world_time["input_history"] as Array).is_empty() or final_tick < 0:
		return _reject("world_replay_requires_fresh_kernel")
	var roots_by_id := {}
	for root_variant in roots:
		if not (root_variant is Dictionary):
			return _reject("world_replay_root_shape")
		var root := root_variant as Dictionary
		var id := str(root.get("command_id", ""))
		if not bool(AuthorityCommand.validate(root).get("valid", false)) or roots_by_id.has(id):
			return _reject("world_replay_root_identity")
		roots_by_id[id] = root
	for index in range(history.size()):
		if not (history[index] is Dictionary):
			return _reject("world_replay_input_shape")
		var entry := history[index] as Dictionary
		if entry.size() != 3 or typeof(entry.get("at_tick")) != TYPE_INT or typeof(entry.get("kind")) != TYPE_STRING or not (entry.get("payload") is Dictionary):
			return _reject("world_replay_input_shape")
		var at_tick := int(entry["at_tick"])
		if at_tick < _current_tick or at_tick > final_tick:
			return _reject("world_replay_input_order")
		var step := advance_ticks(at_tick - _current_tick)
		if not bool(step.get("accepted", false)) or _current_tick != at_tick:
			return _reject("world_replay_tick_boundary_blocked")
		var payload := entry["payload"] as Dictionary
		var result: Dictionary
		match str(entry["kind"]):
			"root":
				var id := str(payload.get("command_id", ""))
				if not roots_by_id.has(id):
					return _reject("world_replay_root_missing")
				result = submit_command(roots_by_id[id] as Dictionary)
			"enter":
				result = enter_world_phase(str(payload.get("match_id", "")), str(payload.get("batch_id", "")), str(payload.get("kind", "")))
			"close":
				result = close_world_phase(str(payload.get("boundary_id", "")), str(payload.get("reason", "")))
			_:
				return _reject("world_replay_input_kind")
		if not bool(result.get("accepted", false)) or bool(result.get("duplicate", false)) or (_world_time["input_history"] as Array).size() != index + 1 or (_world_time["input_history"] as Array)[index] != entry:
			return _reject("world_replay_input_not_exact")
	if _root_commands.size() != roots.size():
		return _reject("world_replay_root_coverage")
	var advanced := advance_ticks(final_tick - _current_tick)
	if not bool(advanced.get("accepted", false)) or _current_tick != final_tick:
		return _reject("world_replay_final_boundary_blocked")
	return {"accepted": true, "reason": "", "current_tick": _current_tick}
