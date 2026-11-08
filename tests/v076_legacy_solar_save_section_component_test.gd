extends SceneTree
## Root runs this small component through the guarded isolated E-output entry.
## No full-game, visual, frame-time or Save/Continue acceptance is claimed here.
const Solar := preload("res://scripts/v07_semantic/v07_solar_victory_core.gd")
const Portable := preload("res://scripts/v076/save/v076_legacy_solar_save_section_candidate.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
var checks: Array = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	for sunlit in [false, true]:
		var label: String = "sunlit" if sunlit else "dark"
		var original: Dictionary = Solar.create_state(sunlit, 1, "match.solar.portable.component")
		_check(label + "_original_genesis_valid", Solar.is_valid_state(original))
		var save: Dictionary = Solar.to_save_state(original)
		_check(label + "_native_save_available", not save.is_empty())
		_check(label + "_native_float_is_required", typeof(original.solar.work_rate_multiplier) == TYPE_FLOAT)
		_check(label + "_original_integer_wire_rejects_float", not Wire.pure(save))
		var before: PackedByteArray = var_to_bytes(save)
		var packed: Dictionary = Portable.pack(save)
		_check(label + "_pack_accepted", bool(packed.get("accepted", false)))
		if not bool(packed.get("accepted", false)):
			_finish()
			return
		var section: Dictionary = packed.section
		_check(label + "_wrapper_integer_pure", Wire.pure(section))
		_check(label + "_wrapper_strict_codec", bool(Codec.validate(section).get("valid", false)))
		var unpacked: Dictionary = Portable.unpack(section)
		_check(label + "_unpack_accepted", bool(unpacked.get("accepted", false)))
		if not bool(unpacked.get("accepted", false)):
			_finish()
			return
		_check(label + "_source_native_save_bytes_unchanged", var_to_bytes(save) == before)
		_check(label + "_native_save_exact_bytes", var_to_bytes(unpacked.native_save) == before)
		_check(label + "_authority_state_exact_bytes", var_to_bytes(unpacked.restored_state) == var_to_bytes(original))
		_check(label + "_float_variant_bits_exact", var_to_bytes(unpacked.restored_state.solar.work_rate_multiplier) == var_to_bytes(original.solar.work_rate_multiplier))
		_check(label + "_native_source_seal_kept", unpacked.native_save.source_state_fingerprint == save.source_state_fingerprint)
		_check(label + "_native_save_seal_kept", unpacked.native_save.save_fingerprint == save.save_fingerprint)
		_check(label + "_roundtrip_wrapper_exact", var_to_bytes(Portable.pack(Solar.to_save_state(unpacked.restored_state)).section) == var_to_bytes(section))
		var corrupt: Dictionary = section.duplicate(true)
		corrupt.raw_length += 1
		_check(label + "_length_corruption_rejected", not bool(Portable.unpack(corrupt).get("accepted", false)))
		corrupt = section.duplicate(true)
		corrupt.raw_sha256 = "0".repeat(64)
		_check(label + "_raw_sha_corruption_rejected", not bool(Portable.unpack(corrupt).get("accepted", false)))
		corrupt = section.duplicate(true)
		corrupt.source_state_fingerprint = "0".repeat(64)
		_check(label + "_source_seal_corruption_rejected", not bool(Portable.unpack(corrupt).get("accepted", false)))
		corrupt = section.duplicate(true)
		corrupt["unknown"] = true
		_check(label + "_closed_fields_rejected", not bool(Portable.unpack(corrupt).get("accepted", false)))
		corrupt = section.duplicate(true)
		corrupt.raw_length = 1.0
		_check(label + "_outer_float_rejected", not bool(Portable.unpack(corrupt).get("accepted", false)))
		corrupt = section.duplicate(true)
		corrupt.raw_length = Portable.MAX_RAW_BYTES + 1
		_check(label + "_raw_cap_rejected", not bool(Portable.unpack(corrupt).get("accepted", false)))
		var hostile: Dictionary = save.duplicate(true)
		hostile.state.solar.work_rate_multiplier = NAN
		_check(label + "_nan_rejected", not bool(Portable.pack(hostile).get("accepted", false)))
		hostile = save.duplicate(true)
		hostile.state.solar.work_rate_multiplier = INF
		_check(label + "_infinity_rejected", not bool(Portable.pack(hostile).get("accepted", false)))
		hostile = save.duplicate(true)
		hostile["unexpected_object"] = RefCounted.new()
		_check(label + "_object_rejected", not bool(Portable.pack(hostile).get("accepted", false)))
		hostile = save.duplicate(true)
		hostile[1] = true
		_check(label + "_nonstring_key_rejected", not bool(Portable.pack(hostile).get("accepted", false)))
		hostile = save.duplicate(true)
		hostile["unexpected_vector"] = Vector3.ZERO
		_check(label + "_vector_rejected", not bool(Portable.pack(hostile).get("accepted", false)))
	_finish()

func _check(label: String, ok: bool) -> void:
	checks.append({"check": label, "passed": ok})

func _finish() -> void:
	var failed: int = 0
	for row in checks:
		if not row.passed:
			failed += 1
	print("NATIVE_SOLAR_SECTION_COMPONENT " + JSON.stringify({
		"schema": "V076LegacySolarSectionComponentEvidenceV1",
		"scope": "original_solar_genesis_component_only",
		"whole_run_resume": false, "natural_gameplay": false,
		"checks": checks, "passed": checks.size() - failed, "failed": failed,
	}))
	quit(0 if failed == 0 else 1)
