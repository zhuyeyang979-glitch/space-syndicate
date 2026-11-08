extends "res://tests/v076_actual_main_first_submission_stage_component.gd"

const AuthorityCodec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const CodecReference := preload("res://tests/fixtures/v076_authority_codec_reference_766a.gd")
const KernelCurrent := preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd")
const KernelReference := preload("res://tests/fixtures/v076_kernel_codec_reference_766a.gd")
const KernelContracts := preload("res://tests/v076_deterministic_kernel_test.gd")
const Command := preload("res://scripts/v076/simulation/v076_authority_command_v1.gd")

var _codec_rows: Array[Dictionary] = []

func _finish() -> void:
	var candidate_path := "res://scripts/v076/simulation/v076_authority_state_codec.gd"
	_expect(FileAccess.get_sha256(candidate_path) == "408f415d96e79f718ef40059c84e7bcf759b1fdafa6f8ea43ad7a3ea8b6e0d2e", "actual exact authority codec source bound")
	for value: Variant in [null, true, false, 0, -7, 9_007_199_254_740_991, -9_007_199_254_740_991, "中文与星空😀", [], {}, {"z": [1, {"a": 2}], "a": "x"}, {"😀": 1, "\uffff": 2}]:
		_codec_parity(value, "accepted_%d" % _codec_rows.size())
	var typed_ints: Array[int] = [1, -2, 3]
	var typed_names: Array[StringName] = []
	var typed_objects: Dictionary[String, Object] = {}
	_codec_parity(typed_ints, "typed_int_values")
	_codec_parity(typed_names, "empty_StringName_metadata_original_acceptance")
	_codec_parity(typed_objects, "empty_Object_metadata_original_acceptance")
	var readonly := {"lowercase_key": [1, 2, 3]}
	(readonly["lowercase_key"] as Array).make_read_only()
	readonly.make_read_only()
	_codec_parity(readonly, "readonly_input")
	for depth: int in [99, 100, 101, 110, 180]:
		var deep: Variant = 7
		for unused: int in range(depth):
			deep = {"next": deep}
		_codec_parity(deep, "deep_%d" % depth)
	for key: String in ["ui", "UI", "UiState", "engine_frame", "engineFrame", "camera.zoom", "not_render_value", "visual-state", "animation/frame", "render:mode", "screen state", "presentation_mode", "fixture", "initial_state", "研究_key", "lowercase_label"]:
		_codec_parity({key: 1, "other": 2}, "key_" + key)
	for value: Variant in [1.0, INF, NAN, &"name", Vector2.ZERO, PackedInt32Array([1]), {1: 2}, {"bad": [1, 2.0]}, {"z": {"ui": 2}, "a": 1.0}, 9_007_199_254_740_992]:
		_codec_parity(value, "rejected_%d" % _codec_rows.size())
	var object := RefCounted.new()
	_codec_parity({"value": object}, "object_rejected")
	var mutable := {"value": 1}
	_codec_parity(mutable, "mutable_initial")
	mutable["other"] = 1.0
	_codec_parity(mutable, "mutable_float_rejected")
	mutable.erase("other")
	mutable["render"] = 1
	_codec_parity(mutable, "mutable_forbidden_rejected")
	mutable.erase("render")
	_codec_parity(mutable, "mutable_restored")
	if is_instance_valid(_kernel):
		var before: PackedByteArray = _authority_bytes()
		_codec_parity(_kernel.call("_authority_projection"), "actual_Main_complete_Kernel_authority")
		var saved: Dictionary = _kernel.call("capture_snapshot") as Dictionary
		_codec_parity(saved, "actual_Main_complete_save_envelope")
		_expect(_authority_bytes() == before, "original and candidate full reads preserve actual Main authority and RNG")
	else:
		_expect(false, "actual Main Kernel required for full source inputs")
	_pure_kernel_parity()
	_report["authority_codec_comparison"] = {
		"schema": "V076AuthorityCodecOriginalFullParityV1", "rows": _codec_rows,
		"authority_source_sha256": FileAccess.get_sha256(candidate_path),
		"original_source_sha256": "766a0c69bdaddc3dbcd8c8ee53b0c0acd81ad136583a66e00e25a1ee9e16c4d9",
		"reference_source_sha256": FileAccess.get_sha256("res://tests/fixtures/v076_authority_codec_reference_766a.gd"),
		"kernel_reference_source_sha256": FileAccess.get_sha256("res://tests/fixtures/v076_kernel_codec_reference_766a.gd"),
		"reference_changes": "original codec class_name removed; original Kernel class_name removed and StateCodec preload redirected only",
		"not_covered": ["human_visual_acceptance", "cross_mode_whole_match_final_equality", "native_string_NUL_constructor_limit"],
		"input_authority_writes": 0, "natural_frame_acceptance": false,
	}
	print("V076_AUTHORITY_CODEC_FULL_PARITY|status=%s|checks=%d|failed=%d" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	await super._finish()

func _codec_parity(value: Variant, label: String) -> void:
	var expected: Dictionary = CodecReference.serialize(value)
	var actual: Dictionary = AuthorityCodec.serialize(value)
	_expect(AuthorityCodec.validate(value) == CodecReference.validate(value), label + " exact complete validation and first rejection")
	_expect(actual == expected, label + " exact serialized bytes reason path and SHA256")
	_expect(AuthorityCodec.fingerprint(value) == CodecReference.fingerprint(value), label + " fingerprint parity")
	_expect(var_to_bytes(AuthorityCodec.canonicalize(value)) == var_to_bytes(CodecReference.canonicalize(value)), label + " unchanged canonicalize contract")
	if bool(expected.get("valid", false)):
		var actual_restored: Dictionary = AuthorityCodec.deserialize(str(expected["serialized"]), str(expected["sha256"]))
		var original_restored: Dictionary = CodecReference.deserialize(str(expected["serialized"]), str(expected["sha256"]))
		_expect(var_to_bytes(actual_restored) == var_to_bytes(original_restored), label + " full typed roundtrip parity beyond dictionary equality recursion limit")
		_expect(CodecReference.serialize(value) == expected, label + " input unchanged after synchronous native read")
	_codec_rows.append({"case": label, "valid": bool(actual.get("valid", false)), "reason": str(actual.get("reason", "")), "path": str(actual.get("path", "")), "full_equal": actual == expected, "bytes": str(actual.get("serialized", "")).to_utf8_buffer().size()})

func _pure_kernel_parity() -> void:
	var candidate := KernelCurrent.new()
	var original := KernelReference.new()
	root.add_child(candidate)
	root.add_child(original)
	for kernel: Node in [candidate, original]:
		_expect(bool((kernel.call("configure", 900626424) as Dictionary).get("accepted", false)), "pure Kernel original root seed configured")
		_expect(bool((kernel.call("register_domain", "codec_test", {"value": 0}, KernelContracts.CounterDomain) as Dictionary).get("accepted", false)), "pure existing CounterDomain registered")
		var built: Dictionary = Command.build("codec.draw.1", "codec_test", "draw_add", "actor", 1, 0, 1, {"maximum": 7})
		_expect(bool(built.get("accepted", false)), "pure original typed random command built")
		_expect(bool((kernel.call("submit_command", built.get("command", {})) as Dictionary).get("accepted", false)), "pure original command admitted")
	for tick: int in range(1, 4):
		var original_result: Dictionary = original.call("advance_elapsed_us", 50000) as Dictionary
		var candidate_result: Dictionary = candidate.call("advance_elapsed_us", 50000) as Dictionary
		_expect(candidate_result == original_result, "pure committed tick %d full result parity" % tick)
		_expect(candidate.call("tick_hashes") == original.call("tick_hashes"), "pure tick %d every appended full authority hash original parity" % tick)
		_expect(candidate.call("execution_log") == original.call("execution_log"), "pure tick %d complete result order and RNG receipt parity" % tick)
		_expect(candidate.call("state_fingerprint") == original.call("state_fingerprint"), "pure tick %d full current authority SHA parity" % tick)
		_expect(candidate.call("capture_snapshot") == original.call("capture_snapshot"), "pure tick %d full save RNG pending order envelope parity" % tick)
	candidate.queue_free()
	original.queue_free()
