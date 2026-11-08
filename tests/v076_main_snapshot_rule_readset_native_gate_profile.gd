extends "res://tests/v076_natural_combat_projection_sections_profile.gd"

# Actual Main/normal-menu source-input component profile, not a full match or
# animation-fluidity acceptance. Never edits live hand/resources/World state.
const ReadNative := preload("res://tests/fixtures/v074_map_native_scalar_gate_candidate.gd")
const ReadReference := preload("res://tests/fixtures/v074_map_identity_read_reference.gd")
const ReadCandidate := preload("res://tests/fixtures/v074_map_identity_read_candidate.gd")
var _read_checks := 0
var _read_rows: Array = []
var _read_live_tick := -1
var _read_production_compound_selected := false


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 60000
	_no_frame_readback = true
	_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("explicit guarded E evidence root required")
		_capture_root = ""
		_finish()
		return
	if DisplayServer.get_name() == "headless":
		_fail("normal Main pointer entry needs the Hidden headed renderer")
		_finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create E evidence directory")
		_finish()
		return
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	_application = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition") as Node
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") as Node if _flow != null else null
	_surface = _screen.find_child("CombatSurface", true, false) as Control if _screen != null else null
	if _screen == null or _flow == null or _runtime == null or _surface == null:
		_fail("formal Main bindings missing")
		_finish()
		return
	if not await _start_from_normal_menu() or not await _wait_match_started(20000):
		_fail("normal legal setup/start input did not produce Main match")
		_finish()
		return
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		_read_expect(await _click_button(skip, "snapshot_readset_skip_coach"), "existing coach skip is a real button input")
	await _frames(8)
	_read_live_tick = int(_flow.get_node("V076DeterministicKernel").call("current_tick"))
	# Stop this owned test's frame source during synchronous component sampling.
	# No rule-state field or authority DTO is replaced. Reads stay event-current.
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	var viewer := str(_runtime.call("local_player_id"))
	var authority_before := _read_authority_bytes()
	var snapshot := _runtime.call("player_snapshot", viewer) as Dictionary
	_read_expect(not snapshot.is_empty() and int(snapshot.get("region_count", -1)) == 16 and (_runtime.call("player_ids") as Array).size() == 8, "real Main generated eight-player/sixteen-region snapshot")
	var receipt := _runtime.call("_player_map_receipt", true) as Dictionary
	var facilities := _runtime.call("_public_facility_slots") as Array
	var legal := _runtime.call("_player_map_legal_actions", snapshot, viewer) as Array
	_read_expect(var_to_bytes(legal) == var_to_bytes(snapshot.get("legal_actions", [])), "V074 uses same-call authorized legal actions without a second query")
	var actual_adapter := _runtime.call("_player_map_adapter", viewer) as RefCounted
	_read_production_compound_selected = actual_adapter.has_method("adapt_with_read_model_identity")
	_read_measure("main.canonical_player_projection", func() -> Variant: return _runtime.call("_canonical_player_projection", viewer), 3)
	_read_measure("main.legal_card_actions", func() -> Variant: return _runtime.call("legal_card_actions", viewer), 5)
	_read_measure("main.region_solar_projection", func() -> Variant: return _runtime.call("_region_solar_projection"), 5)
	_read_measure("main.map_receipt_readset", func() -> Variant: return _runtime.call("_player_map_receipt", true), 5)
	_read_measure("main.public_facility_slots", func() -> Variant: return _runtime.call("_public_facility_slots"), 5)
	_read_measure("main.map_legal_same_call", func() -> Variant: return _runtime.call("_player_map_legal_actions", snapshot, viewer), 5)
	_read_measure("main.map_adapter_adapt_same_input", func() -> Variant: return actual_adapter.call("adapt", viewer, receipt, facilities, legal), 5)
	_read_measure("main.map_identity_second_decode", func() -> Variant: return actual_adapter.call("read_model_identity"), 5)
	_read_measure("main.map_packet_decode_only", func() -> Variant: return actual_adapter.call("_read_model_values"), 5)
	_read_measure("main.map_input_fresh_type_gate_and_encode", func() -> Variant: return ReadReference._read_memo_input_bytes_for(viewer, receipt, facilities, legal), 5)
	var safe_rows := ReadReference._safe_facility_rows(facilities, receipt.get("region_ids", []) as Array, receipt)
	var regions := ReadReference._build_regions(receipt, receipt.get("region_ids", []) as Array, safe_rows)
	_read_measure("main.map_safe_facility_rows", func() -> Variant: return ReadReference._safe_facility_rows(facilities, receipt.get("region_ids", []) as Array, receipt), 3)
	_read_measure("main.map_build_regions", func() -> Variant: return ReadReference._build_regions(receipt, receipt.get("region_ids", []) as Array, safe_rows), 3)
	var popup_operation := func() -> Variant:
		var results: Array = []
		for region in regions:
			results.append(ReadReference.PopupDto.build(region as Dictionary, safe_rows, str(receipt.get("map_fingerprint", ""))))
		return results
	_read_measure("main.map_popup_build_all_regions", popup_operation, 3)
	_read_pair_actual_inputs(viewer, receipt, facilities, legal)
	_read_native_gate_contracts()
	_read_native_actual_inputs(viewer, receipt, facilities, legal)
	_read_expect(_read_authority_bytes() == authority_before, "all source-input comparisons preserve full live Main rule/Track/DBG/RNG authority bytes and Kernel tick")
	_read_rows.append({"source": "actual_Main_normal_menu_entry", "phase": str(snapshot.get("phase", "")), "committed_tick": _read_live_tick, "facility_rows": facilities.size(), "legal_rows": legal.size(), "map_input_packet_bytes": ReadReference._read_memo_input_bytes_for(viewer, receipt, facilities, legal).size(), "map_output_packet_bytes": (actual_adapter.call("_read_memo_current_output_bytes") as PackedByteArray).size(), "production_compound_selected": _read_production_compound_selected})
	_finish()


func _read_pair_actual_inputs(viewer: String, receipt: Dictionary, facilities: Array, legal: Array) -> void:
	var old: RefCounted = ReadReference.new()
	var candidate: RefCounted = ReadCandidate.new()
	for phase in ["cold", "same_input", "same_input_again"]:
		var old_started := Time.get_ticks_usec()
		var old_projection := old.call("adapt", viewer, receipt, facilities, legal) as Dictionary
		var old_identity := old.call("read_model_identity") as Dictionary
		var old_elapsed := Time.get_ticks_usec() - old_started
		var new_started := Time.get_ticks_usec()
		var read := candidate.call("adapt_with_read_model_identity", viewer, receipt, facilities, legal) as Dictionary
		var new_elapsed := Time.get_ticks_usec() - new_started
		_read_expect(var_to_bytes(read.get("projection")) == var_to_bytes(old_projection), phase + " exact full projection bytes/ordering/seal parity")
		_read_expect(_read_normalized_identity(read.get("identity", {}) as Dictionary) == _read_normalized_identity(old_identity), phase + " exact producer identity after only instance-id normalization")
		_read_expect(var_to_bytes(old.call("debug_snapshot")) == var_to_bytes(candidate.call("debug_snapshot")), phase + " same presentation counters/reason and hidden-info metadata")
		_read_expect(bool(ReadCandidate.validation_report(read.get("projection")).get("valid", false)), phase + " independent full projection privacy/seal validation still passes")
		var target := candidate.call("read_target_rail_model", read.get("identity", {}) as Dictionary, "") as Dictionary
		var original_target := old.call("read_target_rail_model", old_identity, "") as Dictionary
		target["identity"] = _read_normalized_identity(target.get("identity", {}) as Dictionary)
		original_target["identity"] = _read_normalized_identity(original_target.get("identity", {}) as Dictionary)
		_read_expect(var_to_bytes(target) == var_to_bytes(original_target), phase + " original target rail/popup reader stays identical")
		_read_rows.append({"section": "actual_main_input.compound_identity." + phase, "reference_usec": old_elapsed, "candidate_usec": new_elapsed})
	var old_samples: Array = []
	var new_samples: Array = []
	for index in range(7):
		if index % 2 == 0:
			var began := Time.get_ticks_usec()
			old.call("adapt", viewer, receipt, facilities, legal)
			old.call("read_model_identity")
			old_samples.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			candidate.call("adapt_with_read_model_identity", viewer, receipt, facilities, legal)
			new_samples.append(Time.get_ticks_usec() - began)
		else:
			var began := Time.get_ticks_usec()
			candidate.call("adapt_with_read_model_identity", viewer, receipt, facilities, legal)
			new_samples.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			old.call("adapt", viewer, receipt, facilities, legal)
			old.call("read_model_identity")
			old_samples.append(Time.get_ticks_usec() - began)
	_read_rows.append({"section": "actual_main_input.compound_identity.paired_warm", "samples": 7, "reference_median_usec": _read_median(old_samples), "candidate_median_usec": _read_median(new_samples), "reference_samples_usec": old_samples, "candidate_samples_usec": new_samples})
	old.call("adapt", viewer, receipt, facilities, legal)
	var detached := candidate.call("adapt_with_read_model_identity", viewer, receipt, facilities, legal) as Dictionary
	var detached_projection := detached.get("projection", {}) as Dictionary
	(detached_projection.get("regions", []) as Array)[0]["display_name"] = "CALLER_ONLY"
	(detached.get("identity", {}) as Dictionary)["viewer_id"] = "caller.only"
	var recovered := candidate.call("adapt_with_read_model_identity", viewer, receipt, facilities, legal) as Dictionary
	_read_expect(var_to_bytes(recovered.get("projection")) == var_to_bytes(old.call("adapt", viewer, receipt, facilities, legal)), "caller directly mutating compound projection does not poison producer packet")
	_read_expect((recovered.get("identity", {}) as Dictionary).get("viewer_id") == viewer, "caller identity mutation remains detached")
	var packet: PackedByteArray = candidate.get("_read_model_packet")
	packet[0] = packet[0] ^ 1
	candidate.set("_read_model_packet", packet)
	_read_expect((candidate.call("read_model_identity") as Dictionary).is_empty(), "direct packet poison still blocks legacy identity until strict rebuild")
	var rebuilt := candidate.call("adapt_with_read_model_identity", viewer, receipt, facilities, legal) as Dictionary
	_read_expect(var_to_bytes(rebuilt.get("projection")) == var_to_bytes(old.call("adapt", viewer, receipt, facilities, legal)), "poisoned packet triggers original strict rebuild and same complete output")
	_read_expect(not (rebuilt.get("identity", {}) as Dictionary).is_empty(), "same-call identity follows rebuilt current packet proof")
	# These are detached adversarial read-input cases, never live rule-state edits.
	var bypass_receipt := receipt.duplicate(true)
	# String.chr(0) is sanitized to U+FFFD before this gate in actual Godot4.7.
	# Use an ignored nonfinite INPUT field instead. It bypasses input memo
	# eligibility without changing accepted normalized output or its identity.
	bypass_receipt["ignored_type_value"] = NAN
	var old_bypass := old.call("adapt", viewer, bypass_receipt, facilities, legal) as Dictionary
	var candidate_bypass := candidate.call("adapt_with_read_model_identity", viewer, bypass_receipt, facilities, legal) as Dictionary
	_read_expect(var_to_bytes(candidate_bypass.get("projection")) == var_to_bytes(old_bypass), "original ignored-NaN input gate-bypass accepted output is preserved")
	_read_expect((old.get("_read_memo_input_bytes") as PackedByteArray).is_empty() and (candidate.get("_read_memo_input_bytes") as PackedByteArray).is_empty() and _read_normalized_identity(old.call("read_model_identity") as Dictionary) == _read_normalized_identity(candidate_bypass.get("identity", {}) as Dictionary), "input eligibility bypass preserves original valid output identity and binds no memo")
	var old_rejected := old.call("adapt", "BAD VIEWER", receipt, facilities, legal) as Dictionary
	var candidate_rejected := candidate.call("adapt_with_read_model_identity", "BAD VIEWER", receipt, facilities, legal) as Dictionary
	_read_expect(old_rejected.is_empty() and (candidate_rejected.get("projection", {}) as Dictionary).is_empty() and (candidate_rejected.get("identity", {}) as Dictionary).is_empty(), "invalid viewer remains fail closed under same-call wrapper")
	_read_expect(var_to_bytes(old.call("debug_snapshot")) == var_to_bytes(candidate.call("debug_snapshot")), "failure and rebuild counters remain identical")


func _read_normalized_identity(value: Dictionary) -> Dictionary:
	var result := value.duplicate(true)
	if result.has("adapter_instance_id"):
		result["adapter_instance_id"] = "same_instance_comparison"
	return result


func _read_measure(label: String, operation: Callable, samples: int) -> void:
	var elapsed: Array = []
	for index in range(samples):
		var began := Time.get_ticks_usec()
		operation.call()
		elapsed.append(Time.get_ticks_usec() - began)
	_read_rows.append({"section": label, "samples": samples, "median_usec": _read_median(elapsed), "samples_usec": elapsed})


func _read_median(values: Array) -> int:
	var sorted := values.duplicate()
	sorted.sort()
	return int(sorted[sorted.size() >> 1])


func _read_authority_bytes() -> PackedByteArray:
	var dbg: Dictionary = {}
	for actor_variant in (_runtime.get("_dbg_by_player") as Dictionary).keys():
		var actor := str(actor_variant)
		dbg[actor] = ((_runtime.get("_dbg_by_player") as Dictionary).get(actor) as RefCounted).call("core_authority_snapshot")
	var track := _runtime.get("_track_core") as RefCounted
	return var_to_bytes({"map": _runtime.get("_map_genesis_receipt"), "sun": _runtime.get("_current_sun_direction"), "asset": _runtime.get("_asset_state"), "facility": _runtime.get("_facility_state"), "solar": _runtime.get("_solar_state"), "region_sunlit": _runtime.get("_region_sunlit"), "batch": _runtime.get("_batch_number"), "queued": _runtime.get("_queued_by_player"), "locks": _runtime.get("_locked_by_player"), "track": track.get("_state"), "dbg": dbg, "tick": int(_flow.get_node("V076DeterministicKernel").call("current_tick"))})


func _read_expect(ok: bool, label: String) -> void:
	_read_checks += 1
	if not ok:
		_failures.append(label)


func _finish() -> void:
	if _finished:
		return
	_finished = true
	var report := {"status": "PASS" if _failures.is_empty() else "FAIL", "scope": "actual_Main_normal_menu_generated_input_component_profile", "full_match": false, "natural_combat": false, "animation_fluidity_proven": false, "fixture_world_injection_count": 0, "pixel_readback_count": 0, "checks": _read_checks, "failures": _failures, "elapsed_msec": Time.get_ticks_msec() - _started_msec, "input_trace": _input_trace, "rows": _read_rows}
	if not _capture_root.is_empty():
		var handle := FileAccess.open(_capture_root.path_join("main-snapshot-rule-readset-report.json"), FileAccess.WRITE)
		if handle != null:
			handle.store_string(JSON.stringify(report, "\t"))
		else:
			_failures.append("cannot save E-only profile evidence")
	print("V076_MAIN_SNAPSHOT_RULE_READSET|status=%s|checks=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _read_checks, JSON.stringify(_failures)])
	print("V076_MAIN_SNAPSHOT_RULE_READSET_TIMINGS|%s" % JSON.stringify(_read_rows))
	quit(0 if _failures.is_empty() else 1)

func _read_native_compare_gate(value: Variant, nodes: int, bytes: int, depth: int, label: String) -> void:
	var reference_budget := [nodes, bytes]
	var native_budget := [nodes, bytes]
	var reference_ok := ReadReference._read_memo_type_gate(value, reference_budget, depth)
	var native_ok := ReadNative._read_memo_type_gate(value, native_budget, depth)
	_read_expect(reference_ok == native_ok and reference_budget == native_budget, label + " native boolean and exact post-call per-occurrence budget parity")


func _read_native_gate_contracts() -> void:
	# No String.chr(0), surrogates or out-of-range construction: Godot sanitizes
	# such constructors BEFORE the gate. Raw predicate boundaries stay explicit.
	var cases: Array = ["", "x", "region.0001", "a\n", "a\r\n", "\t", "汉字", "日本語", "한국어", "😀", "a汉😀z"]
	var all_ascii := ""
	for scalar in range(1, 128):
		all_ascii += String.chr(scalar)
	cases.append(all_ascii)
	for scalar in [1, 0x7f, 0x80, 0xd7ff, 0xe000, 0xffff, 0x10000, 0x10ffff]:
		cases.append(String.chr(scalar))
	for index in range(cases.size()):
		var text := str(cases[index])
		var exact := 16 + 4 * text.length()
		_read_native_compare_gate(text, 1, exact, 0, "native.string.%d.exact" % index)
		_read_native_compare_gate(text, 1, exact - 1, 0, "native.string.%d.byte_short" % index)
		_read_native_compare_gate(text, 0, exact, 0, "native.string.%d.node_short" % index)
		_read_native_compare_gate(text, 1, exact, 65, "native.string.%d.depth_exceeded" % index)
		_read_native_compare_gate([text, text], 3, 128 + 2 * exact, 0, "native.string.%d.repeat_exact" % index)
		_read_native_compare_gate({text: text}, 3, 256 + 2 * exact, 0, "native.string.%d.key_value_exact" % index)
	for scalar in [-1, 0, 0xd800, 0xdbff, 0xdc00, 0xdfff, 0x110000]:
		_read_expect(not ReadNative._read_memo_unicode_scalar_allowed(scalar), "native unchanged raw rejection boundary%d" % scalar)
	for special in [null, false, 0, 1.0, NAN, INF, Vector3(1, 2, 3), Vector3(INF, 0, 0), Callable(), PackedByteArray([1, 2, 3]), RefCounted.new()]:
		_read_native_compare_gate(["prefix", "prefix", special], 32, 8192, 0, "native supported prefix then type%d" % typeof(special))
	var typed_integers: Array[int] = [1, 2, 3]
	var typed_objects: Array[RefCounted] = []
	var typed_numbers: Dictionary[String, int] = {"a": 1}
	var typed_node_values: Dictionary[String, Node] = {}
	for typed in [typed_integers, typed_objects, typed_numbers, typed_node_values]:
		_read_native_compare_gate(typed, 100, 8192, 0, "native typed container parity")
	var deep: Variant = "leaf"
	for depth in range(65):
		deep = [deep]
	_read_native_compare_gate(deep, 1000, 131072, 0, "native depth64 rejection")
	var mixed: Array = []
	for index in range(96):
		mixed.append("component.%03d.汉😀." % index + "X_9".repeat(index % 23))
	_read_native_compare_gate(mixed, 1000, 131072, 0, "native distinct ASCII/CJK/astral repeated payload")
	var wrong_pattern := RegEx.new()
	_read_expect(wrong_pattern.compile(".*") == OK, "native adversarial broad pattern fixture compiles")
	var cleared_pattern := RegEx.new()
	_read_expect(cleared_pattern.compile("\\A[\\x{0001}-\\x{d7ff}\\x{e000}-\\x{10ffff}]*\\z") == OK, "native cleared predicate fixture originally compiles")
	cleared_pattern.clear()
	for pattern in [null, wrong_pattern, cleared_pattern]:
		var reference_budget := [100, 8192]
		var native_budget := [100, 8192]
		var reference_ok := ReadReference._read_memo_type_gate(["汉😀", "a\n"], reference_budget, 0)
		var native_ok := ReadNative._read_memo_type_gate_with_strings_and_native_scalars(["汉😀", "a\n"], native_budget, 0, {}, pattern)
		_read_expect(reference_ok == native_ok and reference_budget == native_budget, "native null/altered/cleared predicate uses exact original scalar fallback")


func _read_native_actual_inputs(viewer: String, receipt: Dictionary, facilities: Array, legal: Array) -> void:
	var expected_key := ReadReference._read_memo_input_bytes_for(viewer, receipt, facilities, legal)
	_read_expect(ReadNative._read_memo_input_bytes_for(viewer, receipt, facilities, legal) == expected_key, "native actual Main full input key/dependency witness byte parity")
	var old: RefCounted = ReadReference.new()
	var native: RefCounted = ReadNative.new()
	for phase in ["cold", "warm", "warm_again"]:
		var began := Time.get_ticks_usec()
		var old_projection := old.call("adapt", viewer, receipt, facilities, legal) as Dictionary
		var old_identity := old.call("read_model_identity") as Dictionary
		var old_usec := Time.get_ticks_usec() - began
		began = Time.get_ticks_usec()
		var native_projection := native.call("adapt", viewer, receipt, facilities, legal) as Dictionary
		var native_identity := native.call("read_model_identity") as Dictionary
		var native_usec := Time.get_ticks_usec() - began
		_read_expect(var_to_bytes(old_projection) == var_to_bytes(native_projection), phase + " native full projection field order/bytes/seal identical")
		_read_expect(_read_normalized_identity(old_identity) == _read_normalized_identity(native_identity), phase + " native presentation identity identical")
		_read_expect(var_to_bytes(old.call("debug_snapshot")) == var_to_bytes(native.call("debug_snapshot")), phase + " native counters/reason/privacy metadata identical")
		_read_expect(bool(ReadNative.validation_report(native_projection).get("valid", false)), phase + " native independent full projection/hidden field validator preserved")
		_read_expect((old.call("_read_memo_current_output_bytes") as PackedByteArray) == (native.call("_read_memo_current_output_bytes") as PackedByteArray), phase + " native exact validated full output packet preserved")
		_read_rows.append({"section": "actual_main_input.native_scalar_gate." + phase, "reference_usec": old_usec, "candidate_usec": native_usec})
	var gate_old: Array = []
	var gate_new: Array = []
	var complete_old: Array = []
	var complete_new: Array = []
	for index in range(7):
		if index % 2 == 0:
			var began := Time.get_ticks_usec()
			ReadReference._read_memo_input_bytes_for(viewer, receipt, facilities, legal)
			gate_old.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			ReadNative._read_memo_input_bytes_for(viewer, receipt, facilities, legal)
			gate_new.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			old.call("adapt", viewer, receipt, facilities, legal)
			old.call("read_model_identity")
			complete_old.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			native.call("adapt", viewer, receipt, facilities, legal)
			native.call("read_model_identity")
			complete_new.append(Time.get_ticks_usec() - began)
		else:
			var began := Time.get_ticks_usec()
			ReadNative._read_memo_input_bytes_for(viewer, receipt, facilities, legal)
			gate_new.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			ReadReference._read_memo_input_bytes_for(viewer, receipt, facilities, legal)
			gate_old.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			native.call("adapt", viewer, receipt, facilities, legal)
			native.call("read_model_identity")
			complete_new.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			old.call("adapt", viewer, receipt, facilities, legal)
			old.call("read_model_identity")
			complete_old.append(Time.get_ticks_usec() - began)
	_read_rows.append({"section": "actual_main_input.native_scalar_gate.paired_input_gate", "samples": 7, "reference_median_usec": _read_median(gate_old), "candidate_median_usec": _read_median(gate_new), "reference_samples_usec": gate_old, "candidate_samples_usec": gate_new})
	_read_rows.append({"section": "actual_main_input.native_scalar_gate.paired_full_adapt_and_identity", "samples": 7, "reference_median_usec": _read_median(complete_old), "candidate_median_usec": _read_median(complete_new), "reference_samples_usec": complete_old, "candidate_samples_usec": complete_new})