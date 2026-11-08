extends "res://tests/v076_native_economic_owner_capture_preflight.gd"
## Reuses the real Main original new-game / Coach close / complete first Tick.
## All added receipt IDs live only in a detached captured-state fixture. The
## original Owner builder is called, but its live emitter/ledger is never changed.
## This is a Codec component, not a natural receipt, saved run or restoration.
const FixtureReceiptIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")

func _finish() -> void:
	var failed: int = 0
	for row in checks:
		if not row.passed:
			failed += 1
	if failed == 0 and is_instance_valid(owner) and capture_reason == "economic_owner_captured":
		_run_detached_index_checks()
	failed = 0
	for row in checks:
		if not row.passed:
			failed += 1
	print("LEGACY_DECK_RECEIPT_INDEX_COMPONENT " + JSON.stringify({
		"schema": "V076LegacyDeckReceiptIndexComponentV1",
		"scope": "real_Main_first_tick_then_detached_Codec_fixture_only",
		"natural_gameplay": false, "whole_run_save": false, "whole_run_resume": false,
		"fixture_source_metadata": true, "original_Owner_receipt_builder": true,
		"live_emitter_called": false, "reason": capture_reason,
		"checks": checks, "passed": checks.size() - failed, "failed": failed,
	}))
	if is_instance_valid(application):
		application.queue_free()
	quit(0 if failed == 0 else 1)

func _run_detached_index_checks() -> void:
	var captured: Dictionary = owner.call("save_candidate_capture_state") as Dictionary
	_check("actual20_Owner_capture_available", captured.get("accepted") == true)
	if captured.get("accepted") != true:
		return
	var real_state: Dictionary = captured.state
	var real_bytes: PackedByteArray = var_to_bytes(real_state)
	var real_hash: String = Wire.fingerprint(real_state)
	var live_ledger_bytes: PackedByteArray = var_to_bytes(owner.get("_v076_deck_lifecycle_receipt_ids"))
	var test_state: Dictionary = real_state.duplicate(true)
	var ledger: Dictionary = test_state.witnesses.deck_lifecycle_receipt_ids
	var initial_count: int = ledger.size()
	for index in range(2):
		var event_kind: String = "CARD_ACQUIRE" if index == 0 else "CARD_DRAW"
		var source_receipt: Dictionary = {
			"receipt_id": "source.fixture.component.%d" % index,
			"receipt_fingerprint": Wire.fingerprint({"fixture_source_index": index}),
			"revision_after": index + 1,
		}
		var receipt: Dictionary = owner.call("_v076_build_deck_lifecycle_receipt", event_kind, source_receipt) as Dictionary
		_check("actual_Owner_builder_" + event_kind, not receipt.is_empty())
		var ordinal: int = 1 if event_kind == "CARD_DRAW" else 0
		var expected_id: String = "presentation.card_lifecycle." + FixtureReceiptIdentity.canonical_sha256({
			"domain": "v076.owner_private.card_lifecycle.presentation.v1",
			"source_receipt_id": source_receipt.receipt_id,
			"source_authority_sequence": source_receipt.revision_after,
			"event_kind": event_kind, "presentation_ordinal": ordinal,
			"owner_player_id": owner.get("_local_player_id"), "match_id": owner.get("_match_id"),
		})
		_check("original_generated_ID_contract_" + event_kind, receipt.get("receipt_id") == expected_id)
		# Explicit fixture-only mutation: do not call the live Owner emitter.
		ledger[receipt.receipt_id] = receipt.receipt_fingerprint
	_check("two_fixture_receipts_in_detached_index", ledger.size() == initial_count + 2)
	var original_keys: Array = ledger.keys().duplicate()
	var fixture_bytes: PackedByteArray = var_to_bytes(test_state)
	var fixture_hash: String = Wire.fingerprint(test_state)
	_check("default_Codec_rejects_dynamic_presentation_ID_key", Codec.validate({"witnesses": test_state.witnesses}).get("valid") == false)
	_check("exact20_Owner_context_accepts_index", LegacyCodec.validate(test_state).get("valid") == true)
	_check("fingerprint_is_all_original_fixture_data", LegacyCodec.fingerprint(test_state) == fixture_hash)
	_check("validation_keeps_fixture_bytes_and_key_order", var_to_bytes(test_state) == fixture_bytes and ledger.keys() == original_keys)
	var view: Dictionary = test_state.duplicate(true)
	_check("detached_mapping_accepted", LegacyCodec._prepare_deck_lifecycle_ledger_view(view).is_empty())
	var entries: Array = view.witnesses.deck_lifecycle_receipt_ids
	_check("detached_mapping_preserves_entry_count", entries.size() == ledger.size())
	for index in range(entries.size()):
		_check("detached_mapping_preserves_entry_" + str(index), entries[index] == {
			"receipt_id": original_keys[index], "receipt_fingerprint": ledger[original_keys[index]],
		})
	_check("saved_index_remains_Dictionary", typeof(test_state.witnesses.deck_lifecycle_receipt_ids) == TYPE_DICTIONARY)
	var bundle: Dictionary = {"schema": LegacyCodec.BUNDLE_SCHEMA, "scope": LegacyCodec.BUNDLE_SCOPE, "owner_state": test_state}
	_check("bundle_exact_Owner_path_accepts_index", LegacyCodec.validate(bundle).get("valid") == true)
	_check("unknown_schema_has_no_ID_exception", LegacyCodec.validate({"schema": "arbitrary", "witnesses": test_state.witnesses}).get("valid") == false)
	var invalid: Dictionary = test_state.duplicate(true)
	invalid["presentation"] = true
	_check("presentation_field_elsewhere_rejects", LegacyCodec.validate(invalid).get("valid") == false)
	invalid = test_state.duplicate(true)
	invalid.witnesses.facility_effect_commit_witness[original_keys[0]] = ledger[original_keys[0]]
	_check("same_ID_in_other_witness_map_rejects", LegacyCodec.validate(invalid).get("valid") == false)
	invalid = test_state.duplicate(true)
	invalid.combat.effect_counters[original_keys[0]] = ledger[original_keys[0]]
	_check("same_ID_in_other_domain_rejects", LegacyCodec.validate(invalid).get("valid") == false)
	for kind in ["wrong_prefix", "short_digest", "uppercase_ID", "nonhex_ID", "uppercase_value", "short_value", "value_object", "value_dictionary", "index_array", "nonstring_key"]:
		invalid = test_state.duplicate(true)
		var bad_index: Dictionary = {}
		match kind:
			"wrong_prefix": bad_index["presentation.other." + "a".repeat(64)] = "b".repeat(64)
			"short_digest": bad_index["presentation.card_lifecycle." + "a".repeat(63)] = "b".repeat(64)
			"uppercase_ID": bad_index["presentation.card_lifecycle." + "A".repeat(64)] = "b".repeat(64)
			"nonhex_ID": bad_index["presentation.card_lifecycle." + "g".repeat(64)] = "b".repeat(64)
			"uppercase_value": bad_index[original_keys[0]] = "B".repeat(64)
			"short_value": bad_index[original_keys[0]] = "b".repeat(63)
			"value_object": bad_index[original_keys[0]] = RefCounted.new()
			"value_dictionary": bad_index[original_keys[0]] = {"presentation": true}
			"nonstring_key": bad_index[1] = "b".repeat(64)
			"index_array": pass
		invalid.witnesses.deck_lifecycle_receipt_ids = entries if kind == "index_array" else bad_index
		_check("invalid_index_rejected_" + kind, LegacyCodec.validate(invalid).get("valid") == false)
	invalid = test_state.duplicate(true)
	invalid.witnesses["unexpected"] = true
	_check("witness_closed_fields_reject", LegacyCodec.validate(invalid).get("valid") == false)
	_check("all_negatives_keep_fixture_bytes", var_to_bytes(test_state) == fixture_bytes)
	_check("all_negatives_keep_fixture_hash", Wire.fingerprint(test_state) == fixture_hash)
	_check("actual_capture_bytes_and_hash_unchanged", var_to_bytes(real_state) == real_bytes and Wire.fingerprint(real_state) == real_hash)
	_check("live_Owner_index_unchanged", var_to_bytes(owner.get("_v076_deck_lifecycle_receipt_ids")) == live_ledger_bytes)
	var live_after: Dictionary = owner.call("save_candidate_capture_state") as Dictionary
	_check("live_Owner_full_capture_unchanged", live_after.get("accepted") == true and var_to_bytes(live_after.state) == real_bytes)
