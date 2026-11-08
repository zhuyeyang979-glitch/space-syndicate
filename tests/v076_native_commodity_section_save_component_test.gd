extends "res://tests/v076_commodity_isolated_core_contract_test.gd"

## Isolated synthetic Core/section/file-store component only.
## Reuses the original isolated fixture helpers; does not start Main, own a
## player match, restore Owner fees/DBG/RNG, enable Continue or prove flow/FPS.
const SaveCore := preload("res://scripts/v076/economy/v076_native_commodity_save_section_candidate.gd")
const Store := preload("res://scripts/v076/economy/v076_native_commodity_section_file_store.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const SAVE_SESSION := "session.fixture.native_save"
const SAVE_BATCH := "batch.fixture.native_save"
const WH_ID := "fixture.warehouse.save"
var _report_root := ""
var _source_fp := ""
var _evidence_root_ready := false
var _report: Dictionary = {}


# Base _init schedules this override once. Do not add another deferred run.
func _run() -> void:
	var started := Time.get_ticks_msec()
	_report = {
		"schema": "V076NativeSectionSaveComponentV1",
		"scope": "isolated_synthetic_native_core_and_local_file_store",
		"natural_gameplay": false, "whole_run_resume": false,
		"player_save_continue_enabled": false, "owner_fee_save_verified": false,
		"visual_green": false, "fluidity_green": false,
	}
	if not _read_component_args():
		_finish_component(started)
		return
	_report["source_fingerprint"] = _source_fp
	_report["profile_path"] = OS.get_user_data_dir()
	var profile := OS.get_user_data_dir().replace("\\", "/")
	_expect(profile.begins_with("E:/SpaceSyndicateData/profiles/"), "isolated user profile is on guarded E")
	_expect(not FileAccess.file_exists(Store.SAVE_PATH), "fresh isolated destination")
	_expect(not FileAccess.file_exists(Store.TEMP_PATH), "fresh isolated pending path")
	if not failures.is_empty():
		_finish_component(started)
		return
	var config := _save_config()
	var source: Object = _build_save_source(config)
	if not failures.is_empty():
		_finish_component(started)
		return
	var captured: Dictionary = SaveCore.capture_active_section(source, SAVE_SESSION)
	_ok(captured, "original active Core capture through its narrow API")
	var section: Dictionary = captured.get("section", {})
	var fingerprint := str(captured.get("fingerprint", ""))
	_expect(not section.is_empty() and section.scope == SaveCore.SAVE_SECTION_SCOPE, "explicit Native-only section")
	_expect(Wire.pure(section) and Codec.validate(section).get("valid") == true, "pure exact int authority section")
	_expect(fingerprint == Wire.fingerprint(section) and fingerprint == Codec.fingerprint(section), "actual Wire and Codec section fingerprints agree")
	_expect(Codec.count_float_fields(section) == 0, "no authority floats")
	var state: Dictionary = section.state
	_expect(state.current_tick == 107 and state.world_tick == 7, "actual processed clocks saved")
	_expect(not state.stocks.is_empty() and _sum(state.gdp_totals_milli[A]) > 0, "actual produced stock and sold GDP")
	_expect(_has_positive(state.installations, "rate_remainder"), "actual commodity rate remainder")
	_expect(_has_positive(state.gdp_remainders, "remainder"), "actual sale GDP remainder")
	_expect(_has_positive(state.warehouse_rates, "ingress_remainder"), "actual warehouse ingress remainder")
	_expect(_has_positive(state.warehouse_rates, "egress_remainder"), "actual warehouse egress remainder")
	_expect(_has_positive(state.stocks, "received_quanta"), "actual physical warehouse transfer")
	_expect(state.sale_receipts.size() >= 2 and state.transfer_receipts.size() >= 2, "nontrivial receipt arrays to preserve in order")
	_expect(section.inventory.reservations.values().any(func(row: Dictionary) -> bool: return row.status == "reserved"), "actual pending card escrow preserved")
	_expect(state.locks.values().any(func(row: Dictionary) -> bool: return row.status == "locked"), "actual frozen GDP lock preserved")
	_report["initial_counts"] = _section_counts(section)
	_report["initial_section_fingerprint"] = fingerprint
	if not failures.is_empty():
		_finish_component(started)
		return
	_negative_imports(section, fingerprint, config)
	var source_checkpoint := _cp(source, SAVE_SESSION)
	var receiver: Object = _fresh_receiver(config)
	_assert_rejected_unchanged(receiver, "restore_checkpoint", [SAVE_SESSION, source_checkpoint], "old rollback rejects source checkpoint before section import", "checkpoint_not_issued_by_this_session_instance")
	var imported := _call(receiver, "import_save_section", [SAVE_SESSION, section, fingerprint])
	_ok(imported, "fresh separate candidate Core imports saved section")
	var restored := _call(receiver, "export_save_section", [SAVE_SESSION])
	_ok(restored, "restored section re-export")
	_expect(var_to_bytes(restored.section) == var_to_bytes(section), "complete state and inventory exact binary bytes after fresh import")
	_expect(restored.fingerprint == fingerprint, "restored complete section fingerprint unchanged")
	for field in ["stocks", "gdp_totals_milli", "gdp_remainders", "warehouse_rates", "locks", "bindings", "installations", "last_clock_result", "sale_receipts", "transfer_receipts"]:
		_expect(var_to_bytes(restored.section.state[field]) == var_to_bytes(state[field]), "preserve full field and order: " + field)
	_expect(var_to_bytes(restored.section.inventory) == var_to_bytes(section.inventory), "all inventory cards/reservations/journals/counters preserved")
	_assert_rejected_unchanged(receiver, "restore_checkpoint", [SAVE_SESSION, source_checkpoint], "old rollback still rejects source checkpoint after section import", "checkpoint_not_issued_by_this_session_instance")
	_assert_rejected_unchanged(receiver, "import_save_section", [SAVE_SESSION, section, fingerprint], "nonempty receiver cannot import again")
	_compare_privacy(source, receiver)
	_file_store_contract(section, fingerprint, source)
	if not failures.is_empty():
		_finish_component(started)
		return
	_replay_and_continue(source, receiver)
	_report["final_section_fingerprint"] = str(_call(receiver, "export_save_section", [SAVE_SESSION]).get("fingerprint", ""))
	_finish_component(started)


func _save_config() -> Dictionary:
	var config := _config(3)
	# Explicit synthetic fixture only: obtain actual rational carry without
	# editing production defaults or injecting a made-up ledger into authority.
	for product in config.products:
		product.sale_gdp_denominator = 3
	return config


func _build_save_source(config: Dictionary) -> Object:
	var source: Object = Core.new()
	_ok(_call(source, "begin_session", [SAVE_SESSION, MATCH, [A, B], config, 0]), "save fixture begin original Core")
	for owner in [A, B]:
		_ok(_call(source, "sync_inventory", [SAVE_SESSION, owner, 1, 1, _cards(owner)]), "save fixture real inventory sync")
	var facts := _facts()
	facts[3].region_id = "region.01"
	var warehouse := {
		"slot_id": "slot." + WH_ID, "facility_id": WH_ID,
		"facility_generation": 1, "slot_generation": 1, "owner_id": A,
		"facility_type": "warehouse", "industry_id": "life", "region_id": "region.01",
		"region_revision": 1, "rank": 1, "damage_revision": 0,
		"capacity_quanta": 100, "ingress_rate_numerator": 950,
		"egress_rate_numerator": 700, "rate_denominator": 1200,
		"profile_source_ref": REF,
	}
	var routes := _routes()
	routes.append({
		"route_id": "fixture.route.warehouse.save", "source_facility_id": WH_ID,
		"demand_facility_id": "fixture.f04", "product_id": "fixture.product.life",
		"capacity_quanta_per_tick": 1, "source_ref": REF,
	})
	_ok(_call(source, "replace_facts", [SAVE_SESSION, 1, 0, facts, routes, [warehouse]]), "explicit fixture warehouse facts through normal Core API")
	_install(source, SAVE_SESSION, A, 0, "fixture.f01", "production", "request.save.production")
	_install(source, SAVE_SESSION, B, 0, "fixture.f04", "demand", "request.save.demand")
	_ok(_call(source, "advance_world", [SAVE_SESSION, 100, 0, 1]), "save fixture frozen world boundary")
	_ok(_call(source, "advance_world", [SAVE_SESSION, 107, 7, 1]), "save fixture actual seven world ticks")
	var pending := _call(source, "reserve_install", [SAVE_SESSION, "request.save.pending", A, _id(A, 1), "fixture.f02", "demand"])
	_ok(pending, "save fixture actual pending installation escrow")
	_report["pending_reservation_id"] = str(pending.get("reservation_id", ""))
	_ok(_call(source, "lock_gdp", [SAVE_SESSION, SAVE_BATCH, A]), "save fixture actual frozen GDP lock")
	return source


func _fresh_receiver(config: Dictionary, sid: String = SAVE_SESSION, match_id: String = MATCH, owners: Array = [A, B]) -> Object:
	var receiver: Object = SaveCore.new()
	_ok(_call(receiver, "begin_session", [sid, match_id, owners, config, 0]), "separate candidate receiver begin")
	return receiver


func _negative_imports(section: Dictionary, fingerprint: String, config: Dictionary) -> void:
	var original_section_bytes := var_to_bytes(section)
	var other_config := config.duplicate(true)
	other_config.max_catchup_ticks = 7
	var wrong_config := _fresh_receiver(other_config)
	_assert_rejected_unchanged(wrong_config, "import_save_section", [SAVE_SESSION, section, fingerprint], "different configuration rejected")
	var wrong_match := _fresh_receiver(config, SAVE_SESSION, MATCH + ".other")
	_assert_rejected_unchanged(wrong_match, "import_save_section", [SAVE_SESSION, section, fingerprint], "different match rejected")
	var wrong_owners := _fresh_receiver(config, SAVE_SESSION, MATCH, [B, A])
	_assert_rejected_unchanged(wrong_owners, "import_save_section", [SAVE_SESSION, section, fingerprint], "owner order mismatch rejected")
	var fresh := _fresh_receiver(config)
	_assert_rejected_unchanged(fresh, "import_save_section", [SAVE_SESSION + ".other", section, fingerprint], "wrong caller session rejected")
	_assert_rejected_unchanged(fresh, "import_save_section", [SAVE_SESSION, section, _other_sha(fingerprint)], "content fingerprint mismatch rejected")
	_assert_rejected_unchanged(fresh, "import_save_section", [SAVE_SESSION, section, fingerprint.to_upper()], "uppercase fingerprint rejected")
	_assert_rejected_unchanged(fresh, "import_save_section", [SAVE_SESSION, section, "not-a-sha"], "malformed fingerprint rejected")
	for label in ["extra_field", "missing_field", "scope", "float_clock", "string_clock", "stock_conservation", "gdp_window", "gdp_remainder", "warehouse_remainder", "future_lock", "duplicate_sale", "duplicate_transfer", "inventory_escrow", "joint_installation"]:
		var altered := section.duplicate(true)
		match label:
			"extra_field":
				altered["unrecognized"] = true
			"missing_field":
				altered.erase("inventory")
			"string_clock":
				altered.state.world_tick = "7"
			"scope":
				altered.scope = "whole_run"
			"float_clock":
				altered.state.world_tick = float(altered.state.world_tick)
			"stock_conservation":
				altered.state.stocks.values()[0].available_quanta += 1
			"gdp_window":
				altered.state.gdp_totals_milli[A]["life"] = 0
			"gdp_remainder":
				altered.state.gdp_remainders.values()[0].remainder = 3
			"warehouse_remainder":
				altered.state.warehouse_rates.values()[0].ingress_remainder = 1200
			"future_lock":
				altered.state.locks.values()[0].locked_world_tick = altered.state.world_tick + 1
			"duplicate_sale":
				altered.state.sale_receipts.append(altered.state.sale_receipts[0].duplicate(true))
			"duplicate_transfer":
				altered.state.transfer_receipts.append(altered.state.transfer_receipts[0].duplicate(true))
			"inventory_escrow":
				altered.inventory.cards[A][_id(A, 1)].locked = false
			"joint_installation":
				altered.state.installations.values()[0].reservation_id = "reservation.not_in_inventory"
		var altered_bytes := var_to_bytes(altered)
		var changed_fingerprint := Wire.fingerprint(altered)
		# Floats are outside Wire and deliberately get a syntactically valid
		# caller digest so closed-shape rejection, rather than digest syntax, wins.
		if changed_fingerprint.is_empty():
			changed_fingerprint = fingerprint
		_assert_rejected_unchanged(fresh, "import_save_section", [SAVE_SESSION, altered, changed_fingerprint], "malformed section " + label)
		_expect(var_to_bytes(altered) == altered_bytes, "rejected caller section detached/unchanged " + label)
	_expect(var_to_bytes(section) == original_section_bytes, "negative cases do not mutate the original saved section")


func _assert_rejected_unchanged(receiver: Object, method: String, args: Array, label: String, expected_reason: String = "") -> void:
	var sid := str(receiver.get("_state").session_id)
	var before := _call(receiver, "export_save_section", [sid])
	_ok(before, label + " baseline")
	var issued_before: Dictionary = receiver.get("_issued_checkpoint_fingerprints").duplicate(true)
	var out := _call(receiver, method, args)
	_expect(out.get("accepted") == false and not str(out.get("reason_code", "")).is_empty(), label + " explicit rejection")
	if not expected_reason.is_empty():
		_expect(out.get("reason_code") == expected_reason, label + " exact existing guard reason")
	var after := _call(receiver, "export_save_section", [sid])
	_ok(after, label + " post-rejection export")
	_expect(var_to_bytes(before) == var_to_bytes(after), label + " full receiver unchanged")
	_expect(receiver.get("_issued_checkpoint_fingerprints") == issued_before, label + " issued rollback guard unchanged")


func _replay_and_continue(source: Object, receiver: Object) -> void:
	var restored_before := _call(receiver, "export_save_section", [SAVE_SESSION])
	var replay := _call(receiver, "advance_world", [SAVE_SESSION, 107, 7, 1])
	_ok(replay, "loaded previous current/world tick returns replay")
	_expect(replay.replayed == true, "loaded exact previous clock is deduplicated")
	_expect(var_to_bytes(restored_before) == var_to_bytes(_call(receiver, "export_save_section", [SAVE_SESSION])), "loaded replay does not produce/sell/transfer/credit twice")
	# _file_store_contract advanced source only to tick 8 to construct the
	# second genuine save. Receiver catches that same single tick once.
	var source_at_8: Dictionary = SaveCore.capture_active_section(source, SAVE_SESSION)
	var tick8 := _call(receiver, "advance_world", [SAVE_SESSION, 108, 8, 1])
	_ok(tick8, "restored receiver advances next actual tick")
	_expect(tick8.replayed == false and tick8.advanced_world_ticks == 1, "next tick executes once")
	_expect(var_to_bytes(tick8) == var_to_bytes(source_at_8.section.state.last_clock_result), "next tick actual outcomes match uninterrupted original Core")
	_expect(var_to_bytes(source_at_8.section) == var_to_bytes(_call(receiver, "export_save_section", [SAVE_SESSION]).section), "next tick complete uninterrupted state equality")
	var before8 := _call(receiver, "export_save_section", [SAVE_SESSION])
	var repeat8 := _call(receiver, "advance_world", [SAVE_SESSION, 108, 8, 1])
	_expect(repeat8.accepted == true and repeat8.replayed == true, "next tick repeated input is replay")
	_expect(var_to_bytes(before8) == var_to_bytes(_call(receiver, "export_save_section", [SAVE_SESSION])), "next tick replay full state unchanged")
	var original9 := _call(source, "advance_world", [SAVE_SESSION, 109, 9, 1])
	var restored9 := _call(receiver, "advance_world", [SAVE_SESSION, 109, 9, 1])
	_ok(original9, "uninterrupted tick nine")
	_ok(restored9, "restored tick nine")
	_expect(restored9.sold_quanta > 0 and restored9.sale_receipts.size() > 0, "continuation contains an actual new sale")
	_expect(var_to_bytes(original9) == var_to_bytes(restored9), "continuation sale/transfer/remainder receipts identical")
	var original_lock: Dictionary = SaveCore.capture_active_section(source, SAVE_SESSION).section.state.locks
	_expect(var_to_bytes(original_lock) == var_to_bytes(_call(receiver, "export_save_section", [SAVE_SESSION]).section.state.locks), "saved frozen GDP remains exact while live sales continue")
	for core in [source, receiver]:
		var rejected := _call(core, "complete_batch", [SAVE_SESSION, SAVE_BATCH, A, true, 1])
		_expect(rejected.accepted == false, "restored GDP lock still waits for actual private completion")
		_ok(_call(core, "release_install", [SAVE_SESSION, str(_report.pending_reservation_id)]), "saved pending card escrow can be released normally")
		var completed := _call(core, "complete_batch", [SAVE_SESSION, SAVE_BATCH, A, true, 0])
		_ok(completed, "saved lock completes after same existing boundary")
		_expect(completed.released_once == true and completed.asset_write_performed == false, "Core GDP lock releases once and does not write Owner assets")
		var before: Dictionary = SaveCore.capture_active_section(core, SAVE_SESSION).section
		var again := _call(core, "complete_batch", [SAVE_SESSION, SAVE_BATCH, A, true, 0])
		_expect(again.accepted == true and again.replayed == true and again.released_once == false, "saved lock repeat completion exactly once")
		_expect(var_to_bytes(before) == var_to_bytes(SaveCore.capture_active_section(core, SAVE_SESSION).section), "saved repeated completion does not mutate rule ledgers")
	_expect(var_to_bytes(SaveCore.capture_active_section(source, SAVE_SESSION).section) == var_to_bytes(_call(receiver, "export_save_section", [SAVE_SESSION]).section), "continuation and lock/escrow completion remain byte-identical")


func _compare_privacy(source: Object, receiver: Object) -> void:
	var public_before := _call(source, "public_snapshot", [SAVE_SESSION])
	var public_after := _call(receiver, "public_snapshot", [SAVE_SESSION])
	_expect(var_to_bytes(public_before) == var_to_bytes(public_after), "public clock snapshot unchanged after import")
	var keys := public_after.keys()
	keys.sort()
	_expect(var_to_bytes(keys) == var_to_bytes(["accepted", "reason_code", "replayed", "schema", "world_tick"]), "public snapshot remains clock-only")
	for owner in [A, B]:
		var before := _call(source, "private_snapshot", [SAVE_SESSION, owner])
		var after := _call(receiver, "private_snapshot", [SAVE_SESSION, owner])
		_expect(var_to_bytes(before) == var_to_bytes(after), "own private DTO identical " + owner)
		for sale in after.sale_receipts:
			_expect(sale.seller_owner_id == owner and not sale.has("buyer_owner_id") and not sale.has("route_id") and not sale.has("demand_facility_id"), "saved private sale does not expose rival buyer or route")


func _file_store_contract(section: Dictionary, fingerprint: String, source: Object) -> void:
	var store := Store.new()
	var saved := store.write_section(section, _source_fp)
	_expect(saved.get("accepted") == true and saved.whole_run_resume == false and saved.save_continue_enabled == false, "E store first write is section-only")
	var read := store.read_section(_source_fp)
	_expect(read.get("accepted") == true, "E file reads through strict supported store")
	if read.get("accepted") != true:
		return
	_expect(read.section_fingerprint == fingerprint and read.section_fingerprint == Codec.fingerprint(section), "store Codec fingerprint agrees with Core Wire fingerprint")
	_expect(var_to_bytes(read.section) == var_to_bytes(section), "E binary payload restores all ints and original insertion/receipt order")
	_expect(Codec.count_float_fields(read.section) == 0, "E restored authority has no floats")
	_expect(read.source_fingerprint == _source_fp, "E file binds caller-provided source vector")
	var original_bytes: PackedByteArray = read.bytes.duplicate()
	_expect(_disk_bytes(Store.SAVE_PATH) == original_bytes, "actual E destination bytes exactly match strict readback")
	var wrong_source := store.read_section(_other_sha(_source_fp))
	_expect(wrong_source.get("accepted") == false and wrong_source.get("reason_code") == "section_envelope_context_invalid", "wrong source file read fails closed")
	_expect(_disk_bytes(Store.SAVE_PATH) == original_bytes, "wrong source read leaves destination bytes unchanged")
	var floated := section.duplicate(true)
	floated.state.world_tick = float(floated.state.world_tick)
	_expect(store.write_section(floated, _source_fp).get("accepted") == false, "store rejects float authority input without writing corrupt file")
	_expect(_disk_bytes(Store.SAVE_PATH) == original_bytes, "rejected store input preserves previous bytes")
	var original_tick8 := _call(source, "advance_world", [SAVE_SESSION, 108, 8, 1])
	_ok(original_tick8, "uninterrupted original creates second genuine section")
	var next_section: Dictionary = SaveCore.capture_active_section(source, SAVE_SESSION).section
	var next_fp := Wire.fingerprint(next_section)
	_expect(next_fp != fingerprint, "second section is actual changed clock/production state")
	var next_before := var_to_bytes(next_section)
	var qa := store._write_section_qa(next_section, _source_fp, true)
	_expect(qa.get("accepted") == false and qa.get("reason_code") == "qa_before_replace", "QA injection reaches after strict staged readback before replace")
	_expect(_disk_bytes(Store.SAVE_PATH) == original_bytes, "before_replace failure preserves previous destination exact bytes")
	var after_qa := store.read_section(_source_fp)
	_expect(after_qa.get("accepted") == true and after_qa.section_fingerprint == fingerprint, "previous complete section remains readable after QA failure")
	_expect(var_to_bytes(next_section) == next_before, "QA failure leaves caller next section untouched")
	_expect(not FileAccess.file_exists(Store.TEMP_PATH), "QA removes only its verified pending file")
	var replacement := store.write_section(next_section, _source_fp)
	_expect(replacement.get("accepted") == true, "genuine second section replaces first after supported park")
	var installed := store.read_section(_source_fp)
	_expect(installed.get("accepted") == true and installed.section_fingerprint == next_fp and var_to_bytes(installed.section) == next_before, "genuine replacement strict exact readback")
	var previous_path := Store.PREVIOUS_PREFIX + str(read.file_fingerprint)
	_expect(FileAccess.file_exists(previous_path) and _disk_bytes(previous_path) == original_bytes, "actual previous owned save preserved as recoverable exact backup")
	var idempotent := store.write_section(next_section, _source_fp)
	_expect(idempotent.get("accepted") == true and idempotent.get("reason_code") == "section_already_saved", "same section write idempotent without extra replace")
	_expect(_disk_bytes(Store.SAVE_PATH) == installed.bytes, "idempotent write leaves actual installed bytes unchanged")
	_report["file_store"] = {
		"save_path": ProjectSettings.globalize_path(Store.SAVE_PATH),
		"previous_path": ProjectSettings.globalize_path(previous_path),
		"initial_file_fingerprint": str(read.file_fingerprint),
		"replacement_file_fingerprint": str(installed.get("file_fingerprint", "")),
		"initial_bytes": original_bytes.size(),
		"replacement_bytes": (installed.get("bytes", PackedByteArray()) as PackedByteArray).size(),
		"replacement_section_fingerprint": next_fp,
		"whole_run_resume": false,
	}


func _disk_bytes(path: String) -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_expect(false, "owned E file available: " + path)
		return PackedByteArray()
	var bytes := file.get_buffer(file.get_length())
	file.close()
	return bytes


func _has_positive(rows: Dictionary, field: String) -> bool:
	for row in rows.values():
		if int(row.get(field, 0)) > 0:
			return true
	return false


func _section_counts(section: Dictionary) -> Dictionary:
	return {
		"stocks": section.state.stocks.size(),
		"installations": section.state.installations.size(),
		"sale_receipts": section.state.sale_receipts.size(),
		"transfer_receipts": section.state.transfer_receipts.size(),
		"locks": section.state.locks.size(),
		"reservations": section.inventory.reservations.size(),
	}


func _other_sha(value: String) -> String:
	return ("1" if value.substr(0, 1) != "1" else "2") + value.substr(1)


func _read_component_args() -> bool:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--native-section-source-fingerprint="):
			_source_fp = argument.trim_prefix("--native-section-source-fingerprint=")
		elif argument.begins_with("--native-section-component-output-root="):
			_report_root = argument.trim_prefix("--native-section-component-output-root=").replace("\\", "/")
	var valid_sha := _source_fp.length() == 64
	for character in _source_fp:
		if not "0123456789abcdef".contains(character):
			valid_sha = false
	_expect(valid_sha, "caller source fingerprint is strict lowercase SHA256")
	var valid_root := _report_root.begins_with("E:/SpaceSyndicateData/evidence/") and not _report_root.contains("..")
	_expect(valid_root, "component evidence root is absolute guarded E evidence")
	if valid_root:
		_evidence_root_ready = DirAccess.make_dir_recursive_absolute(_report_root) == OK
		_expect(_evidence_root_ready, "component evidence directory available")
	return failures.is_empty()


func _finish_component(started: int) -> void:
	_report["status"] = "PASS" if failures.is_empty() else "FAIL"
	_report["checks"] = checks
	_report["passed"] = checks - failures.size()
	_report["failed"] = failures.size()
	_report["failures"] = failures.duplicate()
	_report["duration_ms"] = Time.get_ticks_msec() - started
	if _evidence_root_ready:
		var path := _report_root.path_join("native-section-component.json")
		var text := JSON.stringify(_report, "\t")
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			print("V076_NATIVE_SECTION_SAVE_COMPONENT|status=FAIL|evidence_write_failed")
			quit(1)
			return
		file.store_string(text)
		file.flush()
		var error := file.get_error()
		file.close()
		if error != OK or FileAccess.get_file_as_string(path) != text:
			print("V076_NATIVE_SECTION_SAVE_COMPONENT|status=FAIL|evidence_readback_failed")
			quit(1)
			return
	print("V076_NATIVE_SECTION_SAVE_COMPONENT|status=%s|checks=%d|failed=%d|whole_run_resume=false" % [_report.status, checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
