extends SceneTree

# ISOLATED_READ_ONLY_PREVIEW_PERFORMANCE_INPUT. This replays a native, public/
# owner-private projection captured by the formal game; it does not initialize
# a match, create RNG ownership, advance time, or claim natural/visual acceptance.
const AssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const CardDefinitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const INPUT_CLASS := "ISOLATED_READ_ONLY_PREVIEW_PERFORMANCE_INPUT"

class CapturedPreviewOwner:
	extends "res://scripts/v075_runtime/v075_runtime_owner.gd"
	var captured_actor := ""
	var captured_dbg_projection: Dictionary = {}

	func _dbg_projection(actor_id: String) -> Dictionary:
		return captured_dbg_projection.duplicate(true) if actor_id == captured_actor else {}

var _checks := 0
var _failures: Array[String] = []
var _source_hash := ""
var _input_path := ""
var _card_count := 0
var _callback_count := 0
var _reference_usec: Array[int] = []
var _candidate_usec: Array[int] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_input_path = OS.get_environment("V076_COMBAT_PREVIEW_PERF_INPUT")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--fixture="):
			_input_path = argument.trim_prefix("--fixture=")
	var normalized := _input_path.replace("\\", "/").simplify_path()
	var permitted := normalized.to_lower().begins_with("e:/spacesyndicatedata/evidence/") and normalized.get_file() == "local-preview-performance-input.var"
	_expect(permitted, "fixture path is an explicit local evidence .var file")
	if not permitted:
		_finish(null)
		return
	var file := FileAccess.open(normalized, FileAccess.READ)
	_expect(file != null, "native captured input exists")
	if file == null:
		_finish(null)
		return
	# Objects are disabled; the captured evidence must be native pure data.
	var decoded: Variant = file.get_var(false)
	file.close()
	_expect(decoded is Dictionary, "native input is a Dictionary")
	if not decoded is Dictionary:
		_finish(null)
		return
	var source := decoded as Dictionary
	var valid: bool = source.get("evidence_class") == INPUT_CLASS and source.get("actor_id") is String and source.get("phase") is String and source.get("batch_number") is int and source.get("asset_state") is Dictionary and source.get("dbg_projection") is Dictionary and source.get("queued_by_player") is Dictionary
	_expect(valid, "captured evidence class and required native fields match")
	if not valid:
		_finish(null)
		return
	_source_hash = _hash(source)
	var runtime := CapturedPreviewOwner.new()
	# No root.add_child/ready, initialization, authority binding, or live game.
	runtime.captured_actor = str(source.get("actor_id"))
	runtime.captured_dbg_projection = (source.get("dbg_projection") as Dictionary).duplicate(true)
	runtime.set("_asset_state", (source.get("asset_state") as Dictionary).duplicate(true))
	runtime.set("_queued_by_player", (source.get("queued_by_player") as Dictionary).duplicate(true))
	runtime.set("_batch_number", int(source.get("batch_number")))
	runtime.set("_phase", str(source.get("phase")))
	runtime.connect("state_changed", _on_callback)
	runtime.connect("action_queued", _on_callback)
	runtime.connect("runtime_fault", _on_callback)
	_expect(runtime.has_method("_v075_submission_asset_plan_with_available"), "proposed private helper exists")
	if not runtime.has_method("_v075_submission_asset_plan_with_available"):
		_finish(runtime)
		return
	var baseline := _state_hash(runtime)
	var expected := _reference_map(runtime)
	_card_count = expected.size()
	_expect(_card_count > 0, "captured hand has actual facility/monster previews")
	_compare_full_plans(runtime)
	# Warm the same immutable input twice, then retain five paired samples.
	for _warm in range(2):
		_reference_map(runtime)
		runtime.call("_v075_submission_asset_affordability_by_card", runtime.captured_actor)
	for sample in range(5):
		var started := Time.get_ticks_usec()
		var reference := _reference_map(runtime)
		_reference_usec.append(Time.get_ticks_usec() - started)
		started = Time.get_ticks_usec()
		var candidate := runtime.call("_v075_submission_asset_affordability_by_card", runtime.captured_actor) as Dictionary
		_candidate_usec.append(Time.get_ticks_usec() - started)
		_expect(candidate == reference and reference == expected, "sample %d fully preserves per-card live-wrapper output" % sample)
	_expect(_state_hash(runtime) == baseline and _hash(source) == _source_hash, "five samples preserve captured source and isolated Owner fields")
	_expect(_callback_count == 0, "read-only preview comparison emits no state/queue/fault callbacks")
	_test_invalid_assets(runtime)
	_test_card_and_budget_cases(runtime)
	_expect(_state_hash(runtime) == baseline and _hash(source) == _source_hash, "negative-case fixtures restore the same native input without source mutation")
	_expect(_callback_count == 0, "negative probes remain read-only")
	_finish(runtime)


func _compare_full_plans(runtime: CapturedPreviewOwner) -> void:
	var available := (AssetCore.monster_skill_available_asset_view(runtime.get("_asset_state") as Dictionary, runtime.captured_actor).get("own_available_assets", {}) as Dictionary).duplicate(true)
	var queue := ((runtime.get("_queued_by_player") as Dictionary).get(runtime.captured_actor, []) as Array).duplicate(true)
	for card_variant in (runtime.captured_dbg_projection.get("facts", {}) as Dictionary).get("hand", []) as Array:
		var card := card_variant as Dictionary
		if CardDefinitions.card_domain(str(card.get("card_type", ""))) not in ["facility", "monster"]:
			continue
		var pending := queue.duplicate(true)
		pending.append(_binding(card, "asset.preview.%s" % str(card.get("instance_id", ""))))
		var live := runtime.call("_v075_submission_asset_plan", runtime.captured_actor, pending) as Dictionary
		var shared := runtime.call("_v075_submission_asset_plan_with_available", runtime.captured_actor, pending, available) as Dictionary
		_expect(live == shared, "shared view preserves every full-plan field for actual identity %s" % str(card.get("instance_id", "")))


func _reference_map(runtime: CapturedPreviewOwner) -> Dictionary:
	var expected := {}
	var facts := runtime.captured_dbg_projection.get("facts", {}) as Dictionary
	var queue := ((runtime.get("_queued_by_player") as Dictionary).get(runtime.captured_actor, []) as Array).duplicate(true)
	for card_variant in facts.get("hand", []) as Array:
		var card := card_variant as Dictionary
		if CardDefinitions.card_domain(str(card.get("card_type", ""))) not in ["facility", "monster"]:
			continue
		var id := str(card.get("instance_id", ""))
		var pending := queue.duplicate(true)
		pending.append(_binding(card, "asset.preview.%s" % id))
		# Existing live-state wrapper validates the full asset authority separately
		# per card. No reservation or identity algorithm is copied into this test.
		var preview := runtime.call("_v075_submission_asset_plan", runtime.captured_actor, pending) as Dictionary
		expected[id] = {"accepted": bool(preview.get("accepted", false)), "reason_code": str(preview.get("reason_code", "submission_asset_preview_failed"))}
	return expected


func _test_invalid_assets(runtime: CapturedPreviewOwner) -> void:
	var original := (runtime.get("_asset_state") as Dictionary).duplicate(true)
	var malformed := original.duplicate(true)
	malformed.erase("players")
	for asset_state in [{}, malformed]:
		runtime.set("_asset_state", asset_state.duplicate(true))
		var before := _state_hash(runtime)
		var reference := _reference_map(runtime)
		var actual := runtime.call("_v075_submission_asset_affordability_by_card", runtime.captured_actor) as Dictionary
		_expect(actual == reference and actual.size() == _card_count, "invalid AssetCore state retains identical per-card rejection map")
		for receipt_variant in actual.values():
			_expect_reason(receipt_variant as Dictionary, "submission_asset_authority_invalid", "invalid authority takes precedence over pending identity/cost")
		_expect(_state_hash(runtime) == before, "invalid authority probes change no fixture fields")
	runtime.set("_asset_state", original)
	var available := _zero_colors(runtime)
	var missing := available.duplicate(true)
	missing.erase("technology")
	var negative := available.duplicate(true)
	negative["technology"] = -1
	var floating := available.duplicate(true)
	floating["technology"] = 0.0
	var boolean := available.duplicate(true)
	boolean["technology"] = false
	for value in [{}, missing, negative, floating, boolean]:
		_probe(runtime, ["also-invalid-card"], value, "submission_asset_authority_invalid", "helper preserves authority-first six-color type/completeness checks")
	var extra := available.duplicate(true)
	extra["legacy_extra_key"] = "ignored"
	var before := _state_hash(runtime)
	_expect(bool((runtime.call("_v075_submission_asset_plan_with_available", runtime.captured_actor, [], extra) as Dictionary).get("accepted", false)), "helper preserves existing tolerance for extra available-asset keys")
	_expect(_state_hash(runtime) == before, "extra-key preview is read-only")


func _test_card_and_budget_cases(runtime: CapturedPreviewOwner) -> void:
	var projection := runtime.captured_dbg_projection.duplicate(true)
	var facts := projection.get("facts", {}) as Dictionary
	var candidates: Array = []
	for zone in ["hand", "committed_escrow"]:
		for card_variant in facts.get(zone, []) as Array:
			var card := card_variant as Dictionary
			if CardDefinitions.card_domain(str(card.get("card_type", ""))) in ["facility", "monster"]:
				candidates.append(card)
	_expect(not candidates.is_empty(), "captured DBG has a public-queue card identity")
	if candidates.is_empty():
		return
	var card := candidates[0] as Dictionary
	for candidate in candidates:
		if int((candidate as Dictionary).get("primary_asset_cost", 0)) > 0:
			card = candidate as Dictionary
			break
	var valid := _zero_colors(runtime)
	var pending := [_binding(card, "preview.actual.identity")]
	_probe(runtime, ["invalid-card"], valid, "submission_card_identity_invalid", "non-dictionary pending entry stays rejected")
	var wrong := _binding(card, "preview.actual.wrong-definition")
	wrong["card_definition_id"] = "facility.not-the-live-definition"
	_probe(runtime, [wrong], valid, "submission_card_identity_invalid", "actual card definition remains checked against captured DBG")
	_probe(runtime, [pending[0], _binding(card, "preview.actual.duplicate")], valid, "submission_card_identity_invalid", "duplicate actual card identity remains rejected before budget planning")
	var cost := int(card.get("primary_asset_cost", -1))
	if cost > 0:
		_probe(runtime, pending, valid, "full_queue_unaffordable", "zero budget rejects actual paid card")
		var exact := valid.duplicate(true)
		exact[str(card.get("primary_color", ""))] = cost
		var before := _state_hash(runtime)
		var available_before := _hash(exact)
		var accepted := runtime.call("_v075_submission_asset_plan_with_available", runtime.captured_actor, pending, exact) as Dictionary
		_expect(bool(accepted.get("accepted", false)) and str(accepted.get("reason_code", "")) == "none", "exact primary-color budget admits actual paid card")
		_expect(_hash(exact) == available_before and _state_hash(runtime) == before, "exact budget argument and authority fixture remain unchanged")
	else:
		# Initial starters can all be free; do not invent a paid card or declare
		# an unobserved positive-cost boundary covered by this captured input.
		print("V075_CAPTURED_ASSET_PREVIEW_BUDGET|positive_cost_card_available=false")
	# Cost failures use cloned captured facts only. The live game and original
	# source file are never altered; the real Owner performs all validations.
	for bad_cost in [-1, 0.0, false]:
		var altered := projection.duplicate(true)
		for zone in ["hand", "committed_escrow"]:
			for row in ((altered.get("facts", {}) as Dictionary).get(zone, []) as Array):
				var changed_card := row as Dictionary
				if str(changed_card.get("instance_id", "")) == str(card.get("instance_id", "")):
					changed_card["primary_asset_cost"] = bad_cost
		runtime.captured_dbg_projection = altered
		_probe(runtime, pending, valid, "submission_card_cost_invalid", "malformed primary cost remains rejected after valid identity")
		runtime.captured_dbg_projection = projection.duplicate(true)


func _probe(runtime: CapturedPreviewOwner, pending: Array, available: Dictionary, reason: String, message: String) -> void:
	var before := _state_hash(runtime)
	var available_before := _hash(available)
	_expect_reason(runtime.call("_v075_submission_asset_plan_with_available", runtime.captured_actor, pending, available) as Dictionary, reason, message)
	_expect(_state_hash(runtime) == before and _hash(available) == available_before, "negative probe preserves its isolated source and budget")


func _zero_colors(runtime: CapturedPreviewOwner) -> Dictionary:
	return (runtime.call("_zero_colors") as Dictionary).duplicate(true)


func _binding(card: Dictionary, action_id: String) -> Dictionary:
	return {"action_id": action_id, "card_instance_id": str(card.get("instance_id", "")), "card_definition_id": str(card.get("definition_id", ""))}


func _state_hash(runtime: CapturedPreviewOwner) -> String:
	return _hash({"asset_state": runtime.get("_asset_state"), "dbg_projection": runtime.captured_dbg_projection, "queued_by_player": runtime.get("_queued_by_player"), "phase": runtime.get("_phase"), "batch_number": runtime.get("_batch_number")})


func _hash(value: Variant) -> String:
	return _canonical_json(value).sha256_text()


func _canonical_json(value: Variant) -> String:
	if value is Dictionary:
		var keys: Array[String] = []
		for key in (value as Dictionary).keys():
			keys.append(str(key))
		keys.sort()
		var parts: Array[String] = []
		for key in keys:
			parts.append("%s:%s" % [JSON.stringify(key), _canonical_json((value as Dictionary).get(key))])
		return "{%s}" % ",".join(parts)
	if value is Array:
		var parts: Array[String] = []
		for child in value as Array:
			parts.append(_canonical_json(child))
		return "[%s]" % ",".join(parts)
	return JSON.stringify(value)


func _on_callback(_receipt: Dictionary) -> void:
	_callback_count += 1


func _expect_reason(receipt: Dictionary, reason: String, message: String) -> void:
	_expect(not bool(receipt.get("accepted", true)) and str(receipt.get("reason_code", "")) == reason, message)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error("V075 CAPTURED ASSET PREVIEW REUSE: %s" % message)


func _finish(runtime: CapturedPreviewOwner) -> void:
	if runtime != null:
		runtime.free()
	print("V075_CAPTURED_SUBMISSION_ASSET_PREVIEW_REUSE|status=%s|evidence_class=%s|passed=%d|total=%d|source_sha256=%s|card_count=%d|reference_usec=%s|candidate_usec=%s|callback_count=%d|rng_owner_count=0|natural_gameplay=false|production_green=false|human_green=false|details=%s" % ["PASS" if _failures.is_empty() else "FAIL", INPUT_CLASS, _checks - _failures.size(), _checks, _source_hash, _card_count, JSON.stringify(_reference_usec), JSON.stringify(_candidate_usec), _callback_count, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
