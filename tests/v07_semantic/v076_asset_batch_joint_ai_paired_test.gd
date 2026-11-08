extends SceneTree

const Reference := preload("res://tests/fixtures/v076_asset_batch_joint_ai_reference.gd")
const Candidate := preload("res://tests/fixtures/v076_asset_batch_joint_ai_candidate.gd")
const REFERENCE_SOURCE_SHA := "3f0797e9b3097b741f1ae92e77ec63e8370e0d41ae827aa4cda642ff267569f1"
const CANDIDATE_SOURCE_SHA := "42b029d57d755d15a021c606526fd2b56242584e6f66a6f0db3f4b98406694c1"

class TrustedTimeAuthority extends RefCounted:
	var ledger: Dictionary = {}
	func authoritative_time_attestation_v1(id: String) -> Dictionary:
		return (ledger.get(id, {}) as Dictionary).duplicate(true)

var checks: int = 0
var failures: Array[String] = []
var time_sequence: int = 0
var time_authority := TrustedTimeAuthority.new()
var transition_core := Reference.new()

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_asset_batch_joint_ai_reference.gd") == REFERENCE_SOURCE_SHA, "reference source binds frozen full native baseline")
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_asset_batch_joint_ai_candidate.gd") == CANDIDATE_SOURCE_SHA, "candidate source binds exact joint API fixture")
	transition_core.bind_time_attestation_authority(time_authority)
	var roster: Array = []
	var initial_assets: Dictionary = {}
	var initial_remainders: Dictionary = {}
	for i: int in range(8):
		var id: String = "player.%d" % i
		roster.append(id)
		var assets: Dictionary = {}
		var remainders: Dictionary = {}
		for color: String in Reference.COLORS:
			assets[color] = 1 + i % 6
			remainders[color] = i * 101
		initial_assets[id] = assets
		initial_remainders[id] = remainders
	var state: Dictionary = Reference.create_state("batch.joint", roster, ["player.7", "player.6", "player.5", "player.4", "player.3", "player.2", "player.1", "player.0"], initial_assets, initial_remainders, 1000, 1000)
	_expect(not state.is_empty() and Reference.validation_report(state).get("valid") == true, "eight-seat fresh full state valid")
	_check_all(state, roster, "genesis")
	var malformed: Array[Dictionary] = []
	var invalid: Dictionary = state.duplicate(true)
	invalid.erase("revision")
	malformed.append(invalid)
	invalid = state.duplicate(true)
	invalid["revision"] = 1
	malformed.append(invalid)
	invalid = state.duplicate(true)
	((invalid["players"] as Dictionary)["player.7"] as Dictionary)["assets"]["life"] = -1
	malformed.append(invalid)
	invalid = state.duplicate(true)
	((invalid["players"] as Dictionary)["player.7"] as Dictionary)["remainders_milli"]["life"] = 1000
	malformed.append(invalid)
	invalid = state.duplicate(true)
	((invalid["players"] as Dictionary)["player.7"] as Dictionary)["reserved_totals"]["life"] = 1
	malformed.append(invalid)
	invalid = state.duplicate(true)
	(invalid["window"] as Dictionary)["locked_player_count"] = 1
	malformed.append(invalid)
	invalid = state.duplicate(true)
	invalid["receipts"] = [{"receipt_id": "forged"}]
	malformed.append(invalid)
	invalid = state.duplicate(true)
	((invalid["players"] as Dictionary)["player.7"] as Dictionary)["action_results"] = {"nonpure": RefCounted.new()}
	malformed.append(invalid)
	malformed.append({})
	for bad: Dictionary in malformed:
		_expect(Reference.validation_report(bad).get("valid") == false, "malformation full validator rejects")
		_check_all(bad, ["player.0", "player.7", "unknown", ""], "malformed")
	_check_all(state, ["unknown", ""], "wrong viewer")
	var rules_readonly: bool = Reference.COLORS.is_read_only()
	_expect(rules_readonly == Candidate.COLORS.is_read_only(), "both actual rule containers have same mutability")
	print("V076_ASSET_JOINT_RULE_CONTAINER|readonly=%s|mutation_exercised=%s" % [str(rules_readonly), str(not rules_readonly)])
	if not rules_readonly:
		Reference.COLORS.append("invalid_rule_color")
		Candidate.COLORS.append("invalid_rule_color")
		_check_all(state, ["player.0"], "changed mutable rule values")
		Reference.COLORS.pop_back()
		Candidate.COLORS.pop_back()
		_check_all(state, ["player.0"], "restored mutable rule values")
	else:
		_check_all(state, ["player.0"], "actual immutable rules remain unchanged")
	for i: int in range(8):
		var actor: String = "player.%d" % i
		var actions: Array = []
		if i == 0:
			var cost: Dictionary = _colors(0)
			cost["life"] = 1
			cost["any"] = 0
			actions.append(Reference.build_prebound_action("action.private", "monster_action", "private-source-sentinel", 0, "card.public", Reference.build_target_binding("binding.private", ["region.public"], 1), "effect.public", cost, _colors(0)))
		var intent: Dictionary = Reference.build_lock_intent("intent.joint.%d" % i, "batch.joint", actor, 1000, actions)
		var result: Dictionary = transition_core.lock_player_queue(state, intent, _colors(0), _attestation(), ["player.7", "player.6", "player.5", "player.4", "player.3", "player.2", "player.1", "player.0"])
		_expect(result.get("accepted") == true, "canonical native lock transition accepted")
		if result.get("accepted") != true:
			break
		state = result.get("state", {}) as Dictionary
		_check_all(state, roster, "after lock %d" % i)
	var own: Dictionary = Candidate.asset_batch_ai_observation(state, "player.0")
	var rival: Dictionary = Candidate.asset_batch_ai_observation(state, "player.1")
	_expect(_contains_value(own, "private-source-sentinel"), "owner retains own source identity")
	_expect(not _contains_value(rival, "private-source-sentinel"), "rival cannot read another source identity")
	var before: String = Reference._fingerprint(state)
	var own_asset: Dictionary = own.get("six_color_assets", {}) as Dictionary
	if not own_asset.is_empty():
		(own_asset.get("own_exact_assets") as Dictionary)["life"] = 0
	_expect(Reference._fingerprint(state) == before, "joint DTO is detached from authority")
	_timing(state, roster)
	print(JSON.stringify({"suite": "v076_asset_batch_joint_ai_paired", "checks": checks, "failures": failures, "status": "PASS" if failures.is_empty() else "FAIL"}))
	print("V076_ASSET_JOINT_PAIRED|status=%s|checks=%d" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)

func _check_all(state: Dictionary, viewers: Array, label: String) -> void:
	for actor: String in viewers:
		var before: String = Reference._fingerprint(state) if Reference.is_pure_data(state) else "nonpure"
		var expected_asset: Dictionary = Reference.asset_ai_observation(state, actor)
		var expected_batch: Dictionary = Reference.batch_ai_observation(state, actor)
		var actual: Dictionary = Candidate.asset_batch_ai_observation(state, actor)
		_expect(actual.get("six_color_assets", {}) == expected_asset, "%s %s exact asset DTO" % [label, actor])
		_expect(actual.get("card_batch", {}) == expected_batch, "%s %s exact batch DTO" % [label, actor])
		_expect(Reference.is_pure_data(actual), "%s %s pure two DTOs" % [label, actor])
		_expect(Reference._fingerprint(state) == before if before != "nonpure" else not Reference.is_pure_data(state), "%s %s original state unchanged" % [label, actor])
		if expected_asset.is_empty() and expected_batch.is_empty():
			_expect(actual.is_empty(), "%s %s fail closed" % [label, actor])
		else:
			_expect(actual.size() == 2, "%s %s only original domain DTOs" % [label, actor])

func _attestation() -> Dictionary:
	time_sequence += 1
	var result: Dictionary = {"schema_version": 1, "interface_id": Reference.TIME_ATTESTATION_INTERFACE_ID, "attestation_id": "time.joint.%06d" % time_sequence, "observed_at_ms": 1000}
	result["attestation_fingerprint"] = Reference._fingerprint(result)
	time_authority.ledger[result["attestation_id"]] = result.duplicate(true)
	return result

func _colors(amount: int) -> Dictionary:
	var result: Dictionary = {}
	for color: String in Reference.COLORS:
		result[color] = amount
	return result

func _contains_value(value: Variant, needle: String) -> bool:
	if value is String:
		return value == needle
	if value is Array:
		for child: Variant in value:
			if _contains_value(child, needle):
				return true
	if value is Dictionary:
		for key: Variant in value:
			if _contains_value(value[key], needle):
				return true
	return false

func _timing(state: Dictionary, roster: Array) -> void:
	# No pass threshold: host noise and full Owner operation are assessed separately.
	var started: int = Time.get_ticks_usec()
	for iteration: int in range(16):
		for actor: String in roster:
			Reference.asset_ai_observation(state, actor)
			Reference.batch_ai_observation(state, actor)
	var reference_usec: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for iteration: int in range(16):
		for actor: String in roster:
			Candidate.asset_batch_ai_observation(state, actor)
	print(JSON.stringify({"counter": "same_state_joint_asset_ai", "pairs": 128, "reference_usec": reference_usec, "candidate_usec": Time.get_ticks_usec() - started}))

func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
