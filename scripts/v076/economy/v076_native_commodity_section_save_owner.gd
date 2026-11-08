extends Node
## Isolated NativeCore-only section IO; never replaces the active game Owner.
const CandidateCore = preload("res://scripts/v076/economy/v076_native_commodity_save_section_candidate.gd")
const Store = preload("res://scripts/v076/economy/v076_native_commodity_section_file_store.gd")
const Codec = preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const WIRE = preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const SCOPE := "native_commodity_core_only"
const RESULT_FIELDS := ["accepted", "reason_code", "scope", "privacy_scope", "whole_run_resume", "save_continue_enabled", "restored_core_replaced", "core_wire_section_fingerprint", "file_codec_section_fingerprint", "source_fingerprint"]
var _store: RefCounted = Store.new()
var _restored_core: RefCounted = null
var _operation_active := false

func capture_and_save(active_core: RefCounted, sid: String, trusted_config: Dictionary, source_fp: String) -> Dictionary:
	if not Thread.is_main_thread() or _operation_active:
		return _result(false, "native_section_operation_unavailable")
	_operation_active = true
	var outcome := _capture_and_save(active_core, sid, trusted_config, source_fp)
	_operation_active = false
	return outcome

func restore_section(trusted_config: Dictionary, source_fp: String) -> Dictionary:
	if not Thread.is_main_thread() or _operation_active:
		return _result(false, "native_section_operation_unavailable")
	_operation_active = true
	var outcome := _restore_section(trusted_config, source_fp)
	_operation_active = false
	return outcome

func get_restored_core() -> RefCounted:
	# Test/Bench reference only. This method is never a player projection API.
	return _restored_core if Thread.is_main_thread() and not _operation_active else null

func _capture_and_save(active_core: RefCounted, sid: String, trusted_config: Dictionary, source_fp: String) -> Dictionary:
	if not _sha_valid(source_fp) or not WIRE.pure(trusted_config):
		return _result(false, "native_section_trusted_context_invalid")
	var captured: Dictionary = CandidateCore.capture_active_section(active_core, sid)
	if not WIRE.closed(captured, ["accepted", "reason_code", "replayed", "section", "fingerprint"]) \
		or captured.accepted != true or captured.replayed != false \
		or not captured.section is Dictionary or not _sha_valid(captured.fingerprint):
		return _result(false, "native_section_capture_rejected")
	var section: Dictionary = captured.section
	if captured.fingerprint != WIRE.fingerprint(section) or section.get("session_id") != sid:
		return _result(false, "native_section_capture_fingerprint_invalid")
	var staged := _stage(section, trusted_config)
	if staged.get("accepted") != true:
		return _result(false, str(staged.get("reason_code", "native_section_stage_rejected")))
	# Store's fingerprint is Codec JSON, Core's import fingerprint is WIRE JSON.
	# Independently compute both; equal-looking hex strings are not interchangeable authorities.
	var core_fp := WIRE.fingerprint(section)
	var file_fp := Codec.fingerprint(section)
	if not _sha_valid(core_fp) or not _sha_valid(file_fp):
		return _result(false, "native_section_content_fingerprint_invalid")
	var written: Dictionary = _store.call("write_section", section, source_fp)
	if written.get("accepted") != true or written.get("whole_run_resume") != false \
		or written.get("save_continue_enabled") != false:
		return _result(false, "native_section_file_write_rejected")
	# Validate successful Store installation again without mutating active/restored Core.
	var readback: Dictionary = _store.call("read_section", source_fp)
	if not _file_result_matches(readback, source_fp) or var_to_bytes(readback.section) != var_to_bytes(section):
		return _result(false, "native_section_file_readback_rejected")
	return _result(true, "native_core_section_saved", false, core_fp, file_fp, source_fp)

func _restore_section(trusted_config: Dictionary, source_fp: String) -> Dictionary:
	if not _sha_valid(source_fp) or not WIRE.pure(trusted_config):
		return _result(false, "native_section_trusted_context_invalid")
	var loaded: Dictionary = _store.call("read_section", source_fp)
	if not _file_result_matches(loaded, source_fp):
		return _result(false, "native_section_file_read_rejected")
	var section: Dictionary = loaded.section
	var staged := _stage(section, trusted_config)
	if staged.get("accepted") != true:
		return _result(false, str(staged.get("reason_code", "native_section_stage_rejected")))
	var next_core: RefCounted = staged.get("core") as RefCounted
	if next_core == null or not is_instance_valid(next_core):
		return _result(false, "native_section_staged_core_unavailable")
	var core_fp := WIRE.fingerprint(section)
	var file_fp := Codec.fingerprint(section)
	# Sole publication point: every earlier failure retains the old private reference.
	_restored_core = next_core
	return _result(true, "native_core_section_restored", true, core_fp, file_fp, source_fp)

func _stage(section: Dictionary, trusted_config: Dictionary) -> Dictionary:
	if Codec.validate(section).get("valid") != true or not WIRE.pure(section) \
		or not CandidateCore._valid_save_section_shape(section):
		return {"accepted": false, "reason_code": "native_section_closed_shape_invalid"}
	var core: RefCounted = CandidateCore.new()
	# Only caller's trusted configuration is used; never configuration supplied by a file.
	var started: Dictionary = core.call("begin_session", section.session_id, section.match_id,
		section.owner_ids.duplicate(true), trusted_config.duplicate(true), 0)
	if started.get("accepted") != true or started.get("config_fingerprint") != section.config_fingerprint:
		return {"accepted": false, "reason_code": "native_section_trusted_config_mismatch"}
	var expected_wire_fp := WIRE.fingerprint(section)
	var imported: Dictionary = core.call("import_save_section", section.session_id, section, expected_wire_fp)
	if not WIRE.closed(imported, ["accepted", "reason_code", "replayed", "fingerprint"]) \
		or imported.accepted != true or imported.replayed != false or imported.fingerprint != expected_wire_fp:
		return {"accepted": false, "reason_code": "native_section_import_rejected"}
	var exported: Dictionary = core.call("export_save_section", section.session_id)
	if not WIRE.closed(exported, ["accepted", "reason_code", "replayed", "section", "fingerprint"]) \
		or exported.accepted != true or exported.replayed != false \
		or exported.fingerprint != expected_wire_fp or exported.section != section \
		or Codec.fingerprint(exported.section) != Codec.fingerprint(section) \
		or var_to_bytes(exported.section) != var_to_bytes(section):
		return {"accepted": false, "reason_code": "native_section_export_roundtrip_mismatch"}
	return {"accepted": true, "reason_code": "native_section_staged", "core": core}

func _file_result_matches(result: Dictionary, source_fp: String) -> bool:
	if result.get("accepted") != true or result.get("scope") != "native_core_section_only" \
		or result.get("privacy_scope") != "authority_secret" or result.get("whole_run_resume") != false \
		or result.get("save_continue_enabled") != false or result.get("source_fingerprint") != source_fp \
		or not result.get("section") is Dictionary or not result.get("bytes") is PackedByteArray:
		return false
	var section: Dictionary = result.section
	return Codec.validate(section).get("valid") == true and WIRE.pure(section) \
		and result.get("section_fingerprint") == Codec.fingerprint(section) \
		and _sha_valid(str(result.get("file_fingerprint", "")))

static func _sha_valid(value: String) -> bool:
	if value.length() != 64:
		return false
	for character in value:
		if not "0123456789abcdefABCDEF".contains(character):
			return false
	return true

static func _result(accepted: bool, reason: String, replaced: bool = false, core_fp: String = "", file_fp: String = "", source_fp: String = "") -> Dictionary:
	return {"accepted": accepted, "reason_code": reason, "scope": SCOPE, "privacy_scope": "authority_secret",
		"whole_run_resume": false, "save_continue_enabled": false, "restored_core_replaced": replaced,
		"core_wire_section_fingerprint": core_fp, "file_codec_section_fingerprint": file_fp, "source_fingerprint": source_fp}