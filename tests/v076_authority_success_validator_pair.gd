extends SceneTree
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const Fast := preload("res://scripts/v076/simulation/v076_authority_success_validator.gd")
var checks := 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _pair(value: Variant, label: String) -> void:
	var before := var_to_bytes(value)
	_check(Fast.fingerprint(value) == Codec.fingerprint(value), label + " exact SHA")
	_check(var_to_bytes(value) == before, label + " exact typed input unchanged")
func _run() -> void:
	_check(Fast._qualified(), "current compiled and disk sources, immutable exact policy qualified")
	for value: Variant in [null, true, false, 0, -7, 9007199254740991, -9007199254740991, "中文🪐\n", [], {}, {"z": [1, {"a": 2}], "a": "x"}, {"🪐": 1, "\uffff": 2}]:
		_pair(value, "valid_%d" % checks)
	var typed_ints: Array[int] = [1, -2, 3]
	var typed_fields: Dictionary[String, Array] = {"a": typed_ints}
	_pair(typed_fields, "typed native containers")
	var readonly := {"lowercase_key": [1, 2, 3]}
	(readonly["lowercase_key"] as Array).make_read_only()
	readonly.make_read_only()
	_pair(readonly, "readonly")
	for key: String in ["ui", "UI", "UiState", "engine_frame", "engineFrame", "camera.zoom", "not_render_value", "visual-state", "animation/frame", "render:mode", "screen state", "presentation_mode", "fixture", "initial_state", "中文_key", "lowercase_label", "a"]:
		_pair({key: 1, "other": 2}, "policy_" + key)
	for value: Variant in [9007199254740992, -9007199254740992, 1.0, -0.0, INF, NAN, Vector3.ONE, PackedInt32Array([1, 2]), {1: "integer_key"}, {&"name": 1}, [null, {"nested": [{"hp": 1, "ui": 7}]}]]:
		_pair(value, "fallback_%d" % checks)
	var object := RefCounted.new()
	_pair({"node": object}, "Object fallback")
	var names: Array[StringName] = []
	var objects: Dictionary[String, Object] = {}
	_pair(names, "empty typed StringName retains original acceptance")
	_pair(objects, "empty typed Object retains original acceptance")
	for depth: int in [99, 192, 194, 220]:
		var deep: Variant = 7
		for unused: int in range(depth):
			deep = {"next": deep}
		_pair(deep, "deep_%d" % depth)
	var cycle: Array = []
	cycle.append(cycle)
	_check(not Fast._valid_without_paths(cycle, {}, PackedInt32Array([100000]), 0), "cycle eligibility bounded; legacy recursive failure not invoked")
	cycle.clear()
	var shared_budget := PackedInt32Array([6])
	_check(not Fast._valid_without_paths([[1], [2], [3]], {}, shared_budget, 0) and shared_budget[0] == -1, "sibling budget shared and bounded")
	shared_budget = PackedInt32Array([7])
	_check(Fast._valid_without_paths([[1], [2], [3]], {}, shared_budget, 0) and shared_budget[0] == 0, "sibling budget exact seven values")
	var unknown_before: int = int(Fast.snapshot()["original_fallbacks"])
	Fast.fingerprint(objects)
	_check(int(Fast.snapshot()["original_fallbacks"]) == unknown_before + 1, "empty typed Object actually falls back")
	unknown_before = int(Fast.snapshot()["original_fallbacks"])
	Fast.fingerprint(names)
	_check(int(Fast.snapshot()["original_fallbacks"]) == unknown_before + 1, "empty typed StringName actually falls back")
	var data := {"domain_states": [], "world_time": {"phase": {}, "world_tick": 700}, "next_authority_sequence": 1000}
	for index: int in range(2500):
		(data["domain_states"] as Array).append({"region_id": "region.%04d" % index, "hp": 45, "armor": 2, "rank": 1, "generation": 1, "source_revision": 8, "card_instance_id": "card.%06d" % index, "owned_regions": ["region.000", "region.001"]})
	var sha := Codec.fingerprint(data)
	var reference_usec := 0
	var candidate_usec := 0
	for unused: int in range(5):
		var begin := Time.get_ticks_usec()
		var original := Codec.fingerprint(data)
		reference_usec += Time.get_ticks_usec() - begin
		begin = Time.get_ticks_usec()
		var current := Fast.fingerprint(data)
		candidate_usec += Time.get_ticks_usec() - begin
		_check(original == sha and current == sha, "full projection benchmark exact SHA")
	var helper_script: Script = Fast
	var saved := helper_script.source_code
	var fallbacks_before: int = int(Fast.snapshot()["original_fallbacks"])
	helper_script.source_code = saved + "\n# unsupported in-memory source change\n"
	_pair({"hp": 1}, "helper source drift original fallback")
	helper_script.source_code = saved
	_check(int(Fast.snapshot()["original_fallbacks"]) > fallbacks_before, "hot source fallback actually used")
	var codec_script: Script = Codec
	saved = codec_script.source_code
	fallbacks_before = int(Fast.snapshot()["original_fallbacks"])
	codec_script.source_code = saved + "\n# unsupported in-memory source change\n"
	_pair({"hp": 1}, "codec source drift original fallback")
	codec_script.source_code = saved
	_check(int(Fast.snapshot()["original_fallbacks"]) > fallbacks_before, "codec source fallback actually used")
	_check(Fast._qualified(), "restored compiled source requalified")
	var report := {"status": "PASS" if failures.is_empty() else "FAIL", "checks": checks, "failures": failures, "reference_usec": reference_usec, "candidate_usec": candidate_usec, "iterations": 5, "full_projection_sha": sha, "actual_complete_validations": Fast.snapshot(), "natural_gameplay": false, "visual_acceptance": false, "pixel_capture": false, "legacy_cycle_not_invoked": true}
	var root_path := OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT")
	if not root_path.is_empty():
		var file := FileAccess.open(root_path.path_join("authority-success-validator-pair.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t", true))
	print("V076_AUTHORITY_SUCCESS_VALIDATOR|status=%s|checks=%d|reference_usec=%d|candidate_usec=%d|failures=%s" % [report["status"], checks, reference_usec, candidate_usec, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
