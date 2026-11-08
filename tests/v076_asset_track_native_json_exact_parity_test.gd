extends SceneTree

# Frozen full-source references differ from captured originals only by removal
# of their class_name. Candidate fixtures differ only by the exact canonical
# hunk and the same class_name removal. Component proof is not natural gameplay.
const OldAsset := preload("res://tests/fixtures/v076_asset_native_json_reference.gd")
const Asset := preload("res://tests/fixtures/v076_asset_native_json_candidate.gd")
const OldTrack := preload("res://tests/fixtures/v076_track_native_json_reference.gd")
const Track := preload("res://tests/fixtures/v076_track_native_json_candidate.gd")

class TrustedTime extends RefCounted:
	var sequence := 0
	var ledger: Dictionary = {}
	func issue(at: int) -> Dictionary:
		sequence += 1
		var result := {"schema_version": 1, "interface_id": Asset.TIME_ATTESTATION_INTERFACE_ID, "attestation_id": "time.canonical.fixture.%d" % sequence, "observed_at_ms": at}
		result["attestation_fingerprint"] = Asset._fingerprint(result)
		ledger[result.get("attestation_id")] = result.duplicate(true)
		return result
	func authoritative_time_attestation_v1(id: String) -> Dictionary:
		return (ledger.get(id, {}) as Dictionary).duplicate(true)

var checks := 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []
var blocked: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_small_contracts()
	_invalid_contracts()
	_deep_canonical_contracts()
	_asset_lifecycle()
	_track_lifecycle()
	var status := "FAIL" if not failures.is_empty() else ("INCOMPLETE" if not blocked.is_empty() else "PASS")
	print("V076_ASSET_TRACK_NATIVE_JSON_EXACT_PARITY|status=%s|passed=%d|total=%d|details=%s|blocked=%s|natural_gameplay=false|fluidity_proven=false" % [status, checks-failures.size(), checks, JSON.stringify(failures), JSON.stringify(blocked)])
	print("V076_ASSET_TRACK_NATIVE_JSON_COMPONENT_COST|rows=%s|null_serializer_excluded_for_legacy_failure=true|native_copy_max_depth=64" % JSON.stringify(rows))
	quit(1 if not failures.is_empty() else (2 if not blocked.is_empty() else 0))

func _small_contracts() -> void:
	var control := ""
	for scalar in range(1, 32):
		control += String.chr(scalar)
	control += String.chr(0x2028) + String.chr(0x2029) + String.chr(0x10ffff)
	var unicode := {String.chr(0x10000): "astral", String.chr(0xe000): "bmp", "z": control, "a\\\"/\n": [Asset.MAX_SAFE_INTEGER, -Asset.MAX_SAFE_INTEGER, 2147483648, 4294967296], "é": "NFC", "e\u0301": "NFD", "": false}
	var reversed := {}
	var keys := unicode.keys()
	keys.reverse()
	for key in keys:
		reversed[key] = unicode.get(key)
	var typed_strings: Array[String] = ["叶", "typed"]
	var typed_map: Dictionary[String, Variant] = {"z": [true, 7], "a": "first"}
	var typed_string_map: Dictionary[String, String] = {"z": "last", "a": "first"}
	var samples: Array = ["", "中文太空⚡", true, false, 0, -1, Asset.MAX_SAFE_INTEGER, [], {}, ["leaf", false, 7], unicode, reversed, typed_strings, typed_map, typed_string_map]
	for index in range(samples.size()):
		_asset_parity(samples[index], "small.asset.%d" % index)
		_track_parity(samples[index], "small.track.%d" % index)
	_expect(Asset._canonical_json(unicode) == Asset._canonical_json(reversed), "Asset insertion order does not change canonical String")
	_expect(Track.canonical_json(unicode) == Track.canonical_json(reversed), "Track insertion order does not change canonical String")
	for integer in [Asset.MAX_SAFE_INTEGER + 1, -Asset.MAX_SAFE_INTEGER - 1, 9223372036854775807, -9223372036854775807 - 1]:
		_track_parity(integer, "track.full_int64.%s" % str(integer))
		_expect(Asset._canonical_json(integer).is_empty() and OldAsset._canonical_json(integer).is_empty(), "Asset original safe integer rejection unchanged")
	var presealed := {"seal": "existing", "body": unicode}
	_expect(Asset._seal(presealed, "seal").is_empty() and OldAsset._seal(presealed, "seal").is_empty(), "Asset original existing seal rejection")
	_expect(Track.sealed_copy(presealed, "seal").is_empty() and OldTrack.sealed_copy(presealed, "seal").is_empty(), "Track original existing seal rejection")
	_expect(Track.fingerprint(presealed, "seal") == OldTrack.fingerprint(presealed, "seal"), "Track omitted fingerprint field exact legacy hash")

func _asset_parity(value: Variant, label: String) -> void:
	var before := var_to_bytes(value)
	var old := OldAsset._canonical_json(value)
	var candidate := Asset._canonical_json(value)
	_expect(old == candidate and old.to_utf8_buffer() == candidate.to_utf8_buffer(), label + " exact old-new canonical String and UTF-8")
	_expect(OldAsset._fingerprint(value) == Asset._fingerprint(value), label + " exact original fingerprint")
	_expect(OldAsset._is_pure_data(value) == Asset._is_pure_data(value), label + " original public pure predicate")
	_expect(var_to_bytes(value) == before, label + " canonical never mutates input or metadata")
	if value is Dictionary:
		var old_sealed := OldAsset._seal(value as Dictionary, "parity_seal")
		var candidate_sealed := Asset._seal(value as Dictionary, "parity_seal")
		_expect(var_to_bytes(old_sealed) == var_to_bytes(candidate_sealed), label + " exact seal Variant bytes and key order")
		_expect(candidate_sealed.get_typed_key_builtin() == (value as Dictionary).get_typed_key_builtin() and candidate_sealed.get_typed_value_builtin() == (value as Dictionary).get_typed_value_builtin(), label + " typed Dictionary metadata retained")
		candidate_sealed.erase("parity_seal")
		candidate_sealed["z"] = "caller.edited"
		_expect(var_to_bytes(value) == before, label + " returned seal detached from caller source")

func _track_parity(value: Variant, label: String) -> void:
	var before := var_to_bytes(value)
	var old := OldTrack.canonical_json(value)
	var candidate := Track.canonical_json(value)
	_expect(old == candidate and old.to_utf8_buffer() == candidate.to_utf8_buffer(), label + " exact old-new canonical String and UTF-8")
	_expect(OldTrack.fingerprint(value) == Track.fingerprint(value), label + " exact original fingerprint")
	_expect(OldTrack.is_pure_data(value) == Track.is_pure_data(value), label + " original public pure predicate")
	_expect(var_to_bytes(value) == before, label + " canonical never mutates input or metadata")
	if value is Dictionary:
		var old_sealed := OldTrack.sealed_copy(value as Dictionary, "parity_seal")
		var candidate_sealed := Track.sealed_copy(value as Dictionary, "parity_seal")
		_expect(var_to_bytes(old_sealed) == var_to_bytes(candidate_sealed), label + " exact seal Variant bytes and key order")
		_expect(candidate_sealed.get_typed_key_builtin() == (value as Dictionary).get_typed_key_builtin() and candidate_sealed.get_typed_value_builtin() == (value as Dictionary).get_typed_value_builtin(), label + " typed Dictionary metadata retained")
		candidate_sealed.erase("parity_seal")
		candidate_sealed["z"] = "caller.edited"
		_expect(var_to_bytes(value) == before, label + " returned seal detached from caller source")

func _invalid_contracts() -> void:
	for invalid in [0.0, NAN, INF, Vector2(1, 2), PackedByteArray([1, 2]), {1: "invalid"}, StringName("invalid"), RefCounted.new(), [false, 0.5]]:
		_expect(not Asset._native_canonical_detached_eligible(invalid) and not Track._native_canonical_detached_eligible(invalid), "unknown type never enters native serializer")
		_expect(OldAsset._canonical_json(invalid) == Asset._canonical_json(invalid), "Asset unknown-type original result")
		_expect(OldTrack.canonical_json(invalid) == Track.canonical_json(invalid), "Track unknown-type original result")
		_expect(OldAsset._fingerprint(invalid) == Asset._fingerprint(invalid) and OldTrack.fingerprint(invalid) == Track.fingerprint(invalid), "unknown fingerprint rejection unchanged")
	for nil_value in [null, [true, null], {"nil": null}]:
		# Asset's original predicate accepts NIL while its original serializer
		# falls into an invalid Dictionary cast. Do not invoke that old failure
		# as a passing negative test or claim native JSON fixes it here.
		_expect(OldAsset._is_pure_data(nil_value) and Asset._is_pure_data(nil_value), "Asset legacy NIL predicate remains unchanged")
		_expect(not Asset._native_canonical_detached_eligible(nil_value), "Asset NIL selects unchanged legacy fallback, never native")
		_expect(not OldTrack.is_pure_data(nil_value) and not Track.is_pure_data(nil_value), "Track original NIL rejection retained")
		_expect(OldTrack.canonical_json(nil_value) == Track.canonical_json(nil_value), "Track NIL canonical rejection retained")
	_expect(not Asset._native_canonical_detached_eligible(Asset.MAX_SAFE_INTEGER + 1), "Asset native eligibility never widens safe integer range")
	_expect(Track._native_canonical_detached_eligible(9223372036854775807), "Track existing full int64 acceptance remains eligible")

func _deep_canonical_contracts() -> void:
	for depth in [63, 64, 65, 512, 513]:
		if depth + 32 >= int(ProjectSettings.get_setting("debug/settings/gdscript/max_call_stack", 1024)):
			blocked.append("depth %d requires a larger startup VM call stack; not executed" % depth)
			continue
		for shape in ["array", "dictionary", "alternating"]:
			var nested: Variant = "叶"
			var expected := JSON.stringify("叶")
			for index in range(depth):
				if shape == "dictionary" or (shape == "alternating" and index % 2 == 0):
					nested = {"z": nested}
					expected = "{\"z\":" + expected + "}"
				else:
					nested = [nested]
					expected = "[" + expected + "]"
			# Canonical-only above the detached bound. Do not invoke the original
			# duplicate-dependent fingerprint/seal APIs at 512-depth inputs.
			var old_started := Time.get_ticks_usec()
			var old_json := OldTrack.canonical_json(nested)
			var old_usec := Time.get_ticks_usec() - old_started
			var new_started := Time.get_ticks_usec()
			var new_json := Track.canonical_json(nested)
			var new_usec := Time.get_ticks_usec() - new_started
			_expect(old_json == expected and new_json == expected, "deep.%s.%d exact independently expected Track String" % [shape, depth])
			_expect(old_json.to_utf8_buffer() == new_json.to_utf8_buffer(), "deep.%s.%d Track old-new exact UTF-8" % [shape, depth])
			_expect(Track._native_canonical_detached_eligible(nested) == (depth <= 64), "deep.%s.%d conservative copy gate" % [shape, depth])
			var asset_expected := expected if depth <= 64 else ""
			_expect(OldAsset._canonical_json(nested) == asset_expected and Asset._canonical_json(nested) == asset_expected, "Asset original depth-64 acceptance/rejection unchanged")
			rows.append({"section": "deep.canonical.track", "shape": shape, "depth": depth, "whole_entry_native_eligible": depth <= 64, "old_usec": old_usec, "candidate_usec": new_usec, "canonical_bytes": new_json.to_utf8_buffer().size()})

func _asset_lifecycle() -> void:
	var players: Array = []
	var initial := {}
	for index in range(8):
		var id := "player.canonical.%d" % index
		players.append(id)
		initial[id] = _colors(5)
	var left := OldAsset.create_state("batch.canonical.fixture", players, players.duplicate(), initial)
	var right := Asset.create_state("batch.canonical.fixture", players, players.duplicate(), initial)
	_expect(not left.is_empty() and var_to_bytes(left) == var_to_bytes(right), "actual 8-player Asset creation exact state bytes")
	if left.is_empty() or right.is_empty():
		return
	_asset_state_pair(left, right, "asset.created", players)
	var reservation := _private_reservation(str(players[0]), int(left.get("revision", 0)))
	var old_reserved := OldAsset.prepare_private_direct_action_asset_reservation(left, reservation)
	var new_reserved := Asset.prepare_private_direct_action_asset_reservation(right, reservation)
	_expect(bool(old_reserved.get("accepted", false)) and var_to_bytes(old_reserved) == var_to_bytes(new_reserved), "actual private reservation outcome bytes")
	left = old_reserved.get("state", {}) as Dictionary
	right = new_reserved.get("state", {}) as Dictionary
	_asset_state_pair(left, right, "asset.private_reserved", players)
	var old_core := OldAsset.new()
	var new_core := Asset.new()
	var time := TrustedTime.new()
	_expect(bool(old_core.bind_time_attestation_authority(time).get("bound", false)) and bool(new_core.bind_time_attestation_authority(time).get("bound", false)), "both actual asset instances bind the same lookup-backed attestation")
	var binding := Asset.build_target_binding("binding.canonical.public", ["facility.canonical.public"], 1)
	var cost := _colors(0)
	cost["industry"] = 2
	cost["any"] = 0
	var action := Asset.build_prebound_action("action.canonical.public", "normal_card", "card.canonical.public", 0, "facility.canonical.paid", binding, "facility.build_new", cost, _colors(0))
	for index in range(players.size()):
		var queue: Array = [action] if index == 0 else []
		var intent := Asset.build_lock_intent("intent.canonical.lock.%d" % index, "batch.canonical.fixture", str(players[index]), index + 1, queue)
		var attestation := time.issue(index + 1)
		var old_lock := old_core.lock_player_queue(left, intent, _colors(0), attestation, players)
		var new_lock := new_core.lock_player_queue(right, intent, _colors(0), attestation, players)
		_expect(bool(old_lock.get("accepted", false)) and var_to_bytes(old_lock) == var_to_bytes(new_lock), "actual player lock exact authoritative outcome bytes")
		left = old_lock.get("state", {}) as Dictionary
		right = new_lock.get("state", {}) as Dictionary
	_asset_state_pair(left, right, "asset.public_locked_private_pending", players)
	var old_settled := OldAsset.settle_next_action(left, "action.canonical.public", "success")
	var new_settled := Asset.settle_next_action(right, "action.canonical.public", "success")
	_expect(bool(old_settled.get("accepted", false)) and var_to_bytes(old_settled) == var_to_bytes(new_settled), "actual public debit/cursor/receipt exact outcome bytes")
	left = old_settled.get("state", {}) as Dictionary
	right = new_settled.get("state", {}) as Dictionary
	_asset_state_pair(left, right, "asset.public_settled_private_pending", players)
	var settlement := _private_settlement(str(players[0]))
	var old_private := OldAsset.commit_private_direct_action_asset_reservation(left, settlement)
	var new_private := Asset.commit_private_direct_action_asset_reservation(right, settlement)
	_expect(bool(old_private.get("accepted", false)) and var_to_bytes(old_private) == var_to_bytes(new_private), "actual private consumption exact fee/ledger outcome bytes")
	left = old_private.get("state", {}) as Dictionary
	right = new_private.get("state", {}) as Dictionary
	_asset_state_pair(left, right, "asset.private_consumed", players)
	_expect(var_to_bytes(OldAsset.commit_private_direct_action_asset_reservation(left, settlement)) == var_to_bytes(Asset.commit_private_direct_action_asset_reservation(right, settlement)), "actual private exact-once replay retained")
	var old_refresh := OldAsset.refresh_assets_after_batch(left)
	var new_refresh := Asset.refresh_assets_after_batch(right)
	_expect(bool(old_refresh.get("accepted", false)) and var_to_bytes(old_refresh) == var_to_bytes(new_refresh), "actual completed-batch refresh exact outcome bytes")
	_asset_state_pair(old_refresh.get("state", {}) as Dictionary, new_refresh.get("state", {}) as Dictionary, "asset.refreshed", players)

func _asset_state_pair(left: Dictionary, right: Dictionary, label: String, players: Array) -> void:
	_expect(var_to_bytes(left) == var_to_bytes(right), label + " exact authority Variant bytes")
	_expect(OldAsset.validation_report(left) == Asset.validation_report(right), label + " complete original validation result")
	var before_left := var_to_bytes(left)
	var before_right := var_to_bytes(right)
	for viewer in [str(players[0]), str(players[1])]:
		var old_start := Time.get_ticks_usec()
		var old_projection := OldAsset.asset_batch_player_projection(left, viewer)
		var old_usec := Time.get_ticks_usec() - old_start
		var new_start := Time.get_ticks_usec()
		var projection := Asset.asset_batch_player_projection(right, viewer)
		var new_usec := Time.get_ticks_usec() - new_start
		_expect(var_to_bytes(old_projection) == var_to_bytes(projection), label + " viewer-safe Asset/Batch DTO bytes")
		_expect(var_to_bytes(OldAsset.monster_skill_available_asset_view(left, viewer)) == var_to_bytes(Asset.monster_skill_available_asset_view(right, viewer)), label + " private available asset bytes")
		rows.append({"section": label, "viewer": viewer, "old_projection_usec": old_usec, "candidate_projection_usec": new_usec, "component_only": true})
	_expect(var_to_bytes(left) == before_left and var_to_bytes(right) == before_right, label + " reads preserve authority, fees and reservations")

func _track_lifecycle() -> void:
	var players: Array = []
	for index in range(8):
		players.append("player.canonical.%d" % index)
	var old := OldTrack.new()
	var candidate := Track.new()
	var config := {"match_instance_id": "match.canonical.serializer.fixture", "local_visible_slot_count": 10}
	var old_start := old.start_match(players, 900626424, config)
	var new_start := candidate.start_match(players, 900626424, config)
	_expect(bool(old_start.get("accepted", false)) and var_to_bytes(old_start) == var_to_bytes(new_start), "actual 8-player Track genesis exact outcome")
	if not bool(old_start.get("accepted", false)) or not bool(new_start.get("accepted", false)):
		return
	_track_state_pair(old, candidate, "track.created", players)
	for index in range(3):
		var old_intent := old.build_intent_v1("intent.canonical.advance.%d" % index, "system", OldTrack.ACTION_ADVANCE_TRACK, {"steps": 1})
		var new_intent := candidate.build_intent_v1("intent.canonical.advance.%d" % index, "system", Track.ACTION_ADVANCE_TRACK, {"steps": 1})
		_expect(var_to_bytes(old_intent) == var_to_bytes(new_intent), "Track system advance authorization exact bytes")
		var old_result := old.apply_intent_v1(old_intent)
		var new_result := candidate.apply_intent_v1(new_intent)
		_expect(bool(old_result.get("accepted", false)) and var_to_bytes(old_result) == var_to_bytes(new_result), "Track actual advance/RNG/receipt outcome exact bytes")
		_track_state_pair(old, candidate, "track.advanced.%d" % index, players)

func _track_state_pair(old: RefCounted, candidate: RefCounted, label: String, players: Array) -> void:
	var old_authority := old.core_authority_v1() as Dictionary
	var candidate_authority := candidate.core_authority_v1() as Dictionary
	_expect(var_to_bytes(old_authority) == var_to_bytes(candidate_authority), label + " full authority/revision/RNG lineage exact bytes")
	_expect(old.validation_report_v1() == candidate.validation_report_v1(), label + " complete original validation result")
	for viewer in [str(players[0]), str(players[1])]:
		var old_start := Time.get_ticks_usec()
		var old_projection := old.player_projection_v1(viewer) as Dictionary
		var old_usec := Time.get_ticks_usec() - old_start
		var new_start := Time.get_ticks_usec()
		var projection := candidate.player_projection_v1(viewer) as Dictionary
		var new_usec := Time.get_ticks_usec() - new_start
		_expect(var_to_bytes(old_projection) == var_to_bytes(projection), label + " viewer-safe Track player DTO exact bytes")
		_expect(var_to_bytes(old.ai_observation_v1(viewer)) == var_to_bytes(candidate.ai_observation_v1(viewer)), label + " AI privacy DTO exact bytes")
		rows.append({"section": label, "viewer": viewer, "old_projection_usec": old_usec, "candidate_projection_usec": new_usec, "component_only": true})
	_expect(var_to_bytes(old.core_authority_v1()) == var_to_bytes(old_authority) and var_to_bytes(candidate.core_authority_v1()) == var_to_bytes(candidate_authority), label + " all reads preserve Track authority and RNG")

func _private_reservation(owner_id: String, revision: int) -> Dictionary:
	var cost := _colors(0)
	cost["industry"] = 2
	var result := {"schema_version": 1, "contract_id": Asset.PRIVATE_DIRECT_ACTION_RESERVATION_REQUEST_ID, "reservation_id": "reservation.private.direct.action.canonical.fixture", "request_id": "request.canonical.military", "owner_player_id": owner_id, "source_instance_id": "card.canonical.military", "source_generation": 1, "asset_snapshot_revision": revision, "asset_cost_by_color": cost, "purpose": "private_direct_action", "request_fingerprint": "a".repeat(64)}
	result["reservation_request_fingerprint"] = Asset._fingerprint(result)
	return result

func _private_settlement(owner_id: String) -> Dictionary:
	var cost := _colors(0)
	cost["industry"] = 2
	var result := {"schema_version": 1, "contract_id": Asset.PRIVATE_DIRECT_ACTION_SETTLEMENT_INTENT_ID, "settlement_intent_id": "settlement.canonical.military", "reservation_id": "reservation.private.direct.action.canonical.fixture", "request_id": "request.canonical.military", "owner_player_id": owner_id, "source_instance_id": "card.canonical.military", "action": "commit", "asset_cost_by_color": cost, "full_reservation_release": false, "effect_receipt_id": "effect.canonical.military"}
	result["settlement_fingerprint"] = Asset._fingerprint(result)
	return result

func _colors(amount: int) -> Dictionary:
	return {"life": amount, "energy": amount, "industry": amount, "technology": amount, "commerce": amount, "shipping": amount}

func _expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
