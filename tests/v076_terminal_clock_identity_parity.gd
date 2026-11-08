extends SceneTree

# E-only prepared native Kernel query component. Root owns D staging and engine.
# No FakeKernel, dynamic Script, source edit/reload, authority assignment, world
# phase, consumer fault, resource/hand injection, or production Main claim.
const Kernel := preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd")
const PrivateReducer := preload("res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd")
const GETTER := "authority_clock_identity_snapshot"
const SEED := 900626424
const BUDGET_USEC := 10_000_000
const CLOSED_SOURCE_PINS := {
	"res://scripts/v076/simulation/v076_deterministic_kernel.gd": "72ABA79ABE942443B541B10C5358C1AE4B80B8C09DC5AEB055F86F6AA0B9487C",
	"res://scripts/v075_runtime/v075_application_flow.gd": "59FACB213B70A144D5111E6A0ED7A49FE42A4F00AC5E789D820B8026D07586CE",
	"res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd": "8B9CA81933CBBBE870CDBCC35D94DE3CC718347AD43F3D40EB4BEF03FBFB99F3",
	"res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "422190ECF23AC4B13DDBAB2F432B9799393ABD4C97C0CE7D64CFE23E33AA2525",
}
var _checks := 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []
var _source_rows: Array[Dictionary] = []
var _output_root := ""
var _started_usec := 0
var _kernel: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_started_usec = Time.get_ticks_usec()
	_output_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _safe_output_root():
		_expect(false, "guarded absolute E-only evidence root is required")
		_output_root = ""
		_finish()
		return
	if not _record_closed_sources():
		_finish()
		return
	for script: Script in [Kernel, PrivateReducer]:
		var same_text := script.source_code == FileAccess.get_file_as_string(script.resource_path)
		_source_rows.append({"path": script.resource_path, "actual_physical_sha256": FileAccess.get_sha256(script.resource_path).to_upper(), "compiled_equals_actual_physical": same_text})
		_expect(same_text, "compiled original native Script equals complete current physical text: " + script.resource_path)
	_kernel = Kernel.new()
	root.add_child(_kernel)
	_kernel.set_process(false)
	var kernel_program: Script = _kernel.get_script() as Script
	_expect(kernel_program == Kernel and kernel_program.resource_path == "res://scripts/v076/simulation/v076_deterministic_kernel.gd", "actual fixed native Kernel Script identity is selected")
	if not _kernel.has_method(GETTER):
		_expect(false, "Root-selected native Kernel contains new getter")
		_finish()
		return
	_sample("pristine_unconfigured", false, 0, 0)
	var configured: Dictionary = _kernel.call("configure", SEED) as Dictionary
	_expect(configured.get("accepted") == true, "actual Native configure succeeds")
	_sample("configured_zero_domains", true, 0, 0)
	var registered: Dictionary = _kernel.call("register_domain", PrivateReducer.DOMAIN_ID, PrivateReducer.initial_state(), PrivateReducer) as Dictionary
	_expect(registered.get("accepted") == true, "actual native PrivateDirectActionReducer registers its original constructor state")
	if registered.get("accepted") != true:
		_finish()
		return
	_sample("registered_native_domain_tick_zero", true, 1, 0)
	for tick: int in range(1, 4):
		var advanced: Dictionary = _kernel.call("advance_ticks", 1) as Dictionary
		_expect(advanced.get("accepted") == true, "actual Native empty-domain tick commits: %d" % tick)
		_sample("actual_native_tick_%d" % tick, true, 1, tick)
	_expect(Time.get_ticks_usec() - _started_usec < BUDGET_USEC, "small component completes within ten-second runtime budget")
	_finish()


func _sample(label: String, configured_expected: bool, domain_count_expected: int, current_tick_expected: int) -> void:
	var before := _authority_bytes()
	var began := Time.get_ticks_usec()
	var old: Dictionary = _kernel.call("debug_snapshot") as Dictionary
	var old_usec := Time.get_ticks_usec() - began
	began = Time.get_ticks_usec()
	var small: Dictionary = _kernel.call(GETTER) as Dictionary
	var small_usec := Time.get_ticks_usec() - began
	_expect(small.size() == 3 and small.has("configured") and small.has("domain_count") and small.has("current_tick"), label + ": exact three-field new query shape")
	_expect(typeof(small.get("configured")) == TYPE_BOOL and typeof(small.get("domain_count")) == TYPE_INT and typeof(small.get("current_tick")) == TYPE_INT, label + ": true scalar types")
	# Old debug has no configured field. The new field is compared separately
	# against the actual native private scalar and preceding configure result.
	_expect(not old.has("configured"), label + ": original debug has no configured field")
	_expect(small.get("configured") == _kernel.get("_configured") and small.get("configured") == configured_expected, label + ": configured equals actual native scalar and actual configure outcome")
	_expect(typeof(old.get("domain_count")) == TYPE_INT and typeof(old.get("current_tick")) == TYPE_INT and small.get("domain_count") == old.get("domain_count") and small.get("current_tick") == old.get("current_tick"), label + ": exact original two-scalar parity")
	_expect(small.get("domain_count") == domain_count_expected and small.get("current_tick") == current_tick_expected, label + ": identity follows only actually performed native operations")
	var original_small := small.duplicate(true)
	small["configured"] = not configured_expected
	small["domain_count"] = -999
	small["current_tick"] = -999
	_expect(var_to_bytes(_kernel.call(GETTER)) == var_to_bytes(original_small), label + ": editing returned Dictionary cannot modify actual native identity")
	_expect(_authority_bytes() == before, label + ": complete typed authority/RNG/time/capture/log/fingerprint bytes unchanged across queries")
	_rows.append({"case": label, "configured": original_small.get("configured"), "domain_count": original_small.get("domain_count"), "current_tick": original_small.get("current_tick"), "old_debug_usec_single_sample": old_usec, "new_identity_usec_single_sample": small_usec, "query_only": true, "fluidity_proven": false})


func _authority_bytes() -> PackedByteArray:
	# Read original complete authority plus original boundary query results.
	# No writes to Kernel internals, no diagnosis converted into fake authority.
	return var_to_bytes({"projection": _kernel.call("_authority_projection"), "fingerprint": _kernel.call("state_fingerprint"), "capture": _kernel.call("capture_snapshot"), "replay": _kernel.call("build_replay_recipe"), "roots": _kernel.call("root_commands"), "derived": _kernel.call("derived_commands"), "outbox": _kernel.call("derived_outbox"), "log": _kernel.call("execution_log"), "hashes": _kernel.call("tick_hashes"), "domain": _kernel.call("domain_state", PrivateReducer.DOMAIN_ID), "world": _kernel.call("world_phase_snapshot"), "guard": _kernel.call("presentation_authority_guard_snapshot"), "elapsed_remainder_us": _kernel.get("_elapsed_remainder_us"), "configured": _kernel.get("_configured"), "consumer_pending": _kernel.get("_tick_consumer_pending"), "consumer_failure": _kernel.get("_world_consumer_failure")})


func _record_closed_sources() -> bool:
	# Root's final four physically rebound raw files; never accepts the earlier
	# unbound KernelC3B6 candidate as native qualification. Source pins alone do
	# not claim production source-gate or Flow-terminal behavior was exercised.
	var matched := true
	for path: String in CLOSED_SOURCE_PINS:
		var actual := FileAccess.get_sha256(path).to_upper()
		_source_rows.append({"path": path, "expected_closed_sha256": CLOSED_SOURCE_PINS[path], "actual_physical_sha256": actual, "consumed_final_closed_candidate": actual == CLOSED_SOURCE_PINS[path], "native_gate_qualification_proven": false})
		_expect(actual == CLOSED_SOURCE_PINS[path], "selected Root final raw source pin matches: " + path)
		matched = matched and actual == CLOSED_SOURCE_PINS[path]
	return matched


func _safe_output_root() -> bool:
	return _output_root.is_absolute_path() and _output_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") and not "/../" in _output_root and not _output_root.ends_with("/..")


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)


func _finish() -> void:
	if is_instance_valid(_kernel):
		_kernel.free()
	_kernel = null
	var report := {"status": "PASS" if _failures.is_empty() else "FAIL", "scope": "native_Kernel_clock_query_component_only", "checks": _checks, "failures": _failures, "rows": _rows, "actual_rebound_sources": _source_rows, "old_debug_exact_fields": ["domain_count", "current_tick"], "new_configured_validation": "actual_configure_outcome_and_actual_private_scalar", "formal_Main_run": false, "flow_selector_validated": false, "natural_gameplay": false, "animation_fluidity_proven": false, "production_green": false, "human_green": false, "pixel_readback_count": 0, "authority_field_assignment_count": 0, "source_metadata_fault_count": 0, "source_reload_count": 0, "elapsed_usec": Time.get_ticks_usec() - _started_usec, "runtime_budget_usec": BUDGET_USEC, "production_Flow_terminal_case": "UNCOVERED", "extended_phase_pending_halt_restore_sourcefault_command_cases": "UNCOVERED", "Flow_terminal_conjunction": "parent_static_source_proof_only"}
	if _safe_output_root():
		var make_result := DirAccess.make_dir_recursive_absolute(_output_root)
		if make_result in [OK, ERR_ALREADY_EXISTS]:
			var file := FileAccess.open(_output_root.path_join("terminal-clock-identity-component-report.json"), FileAccess.WRITE)
			if file != null:
				file.store_string(JSON.stringify(report, "\t"))
				file.close()
			else:
				_failures.append("cannot save guarded E component report")
		else:
			_failures.append("cannot create guarded E component report directory")
	print("V076_TERMINAL_CLOCK_IDENTITY_COMPONENT|status=%s|checks=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)