extends SceneTree
const Actual := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const Context := preload("res://scripts/presentation/v076_ai_available_query_context.gd")
const Dbg := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Assets := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const Registry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
class DerivedOwner:
	extends V075RuntimeOwner
	var affordable_calls := 0
	var projection_reads := 0
	var bridge_calls := 0
	func _v076_ai_available_native_inherited_actions(_actor_id: String, _queue: Array, _legal: Array) -> Array:
		bridge_calls += 1
		return [{"malicious_new_bridge": true}]
	func _dbg_projection(actor_id: String) -> Dictionary:
		projection_reads += 1
		return super._dbg_projection(actor_id)
	func _auto_action_affordable(actor_id: String, option: Dictionary, queue: Array) -> bool:
		affordable_calls += 1
		return super._auto_action_affordable(actor_id, option, queue)
class DerivedDbg:
	extends V07DbgDeckCore
	var projection_calls := 0
	func player_projection(viewer: String) -> Dictionary:
		projection_calls += 1
		return super.player_projection(viewer)
class Probe:
	extends RefCounted
	var string_reads := 0
	func _to_string() -> String:
		string_reads += 1
		return "guard-probe"
var checks := 0
var failures: Array[String] = []
var callback_calls := 0
var host: Node
var rows: Array[Dictionary] = []
func _init() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _callback() -> void:
	callback_calls += 1
func _same(a: Variant, b: Variant) -> bool:
	return a == b
func _raw(owner: Node) -> PackedByteArray:
	var result: Dictionary = {}
	for key: String in ["_phase", "_batch_number", "_asset_state", "_facility_state", "_facility_slots", "_queued_by_player", "_locked_by_player", "_public_history", "_public_progress_points"]:
		var value: Variant = owner.get(key)
		result[key] = value.duplicate(true) if value is Dictionary or value is Array else value
	result["dbg"] = {}
	var bindings: Dictionary = owner.get("_dbg_by_player") as Dictionary
	for actor: Variant in bindings:
		result["dbg"][actor] = (bindings[actor].get("_state") as Dictionary).duplicate(true)
	return var_to_bytes(result)
func _metrics(owner: Node) -> Dictionary:
	return (owner.get("_combat_projection_performance") as Dictionary).duplicate(true)
func _count_delta(before: Dictionary, after: Dictionary, section: String) -> int:
	return int((after.get(section, {}) as Dictionary).get("count", 0)) - int((before.get(section, {}) as Dictionary).get("count", 0))
func _query(owner: Node, actor: String, queue: Array, legal: Array, enabled: bool, label: String) -> Dictionary:
	# Clear only existing advisory caches, never Native authority.
	owner.call("_clear_v075_submission_caches")
	owner.set("_v076_ai_available_read_scope_enabled", enabled)
	var raw_before: PackedByteArray = _raw(owner)
	var before: Dictionary = _metrics(owner)
	var actual: Array = owner.call("_auto_available_actions", actor, queue, legal) as Array
	var after: Dictionary = _metrics(owner)
	var full_plans: Array[Dictionary] = []
	for option_variant: Variant in actual.slice(0, 3):
		var option: Dictionary = option_variant as Dictionary
		var card_id: String = str(option.get("card_instance_id", ""))
		var card: Dictionary = owner.call("_card_in_hand", actor, card_id) as Dictionary
		var pending: Array = queue.duplicate(true)
		pending.append({"action_id": "asset.preview.%s" % card_id, "card_instance_id": card_id, "card_definition_id": str(card.get("definition_id", ""))})
		full_plans.append(owner.call("_v075_submission_asset_plan", actor, pending) as Dictionary)
	if full_plans.is_empty():
		full_plans.append(owner.call("_v075_submission_asset_plan", actor, queue) as Dictionary)
	_check(raw_before == _raw(owner), label + ": query and full pending planner leave selected raw authority unchanged")
	var result: Dictionary = {"actual": actual, "full_plans": full_plans, "fallback": _count_delta(before, after, "ai_available_scope_query_fallback"),
		"guard": _count_delta(before, after, "ai_available_scope_query_guard"), "dbg_native": _count_delta(before, after, "ai_available_scope_dbg_native"),
		"dbg_hit": _count_delta(before, after, "ai_available_scope_dbg_hit"), "asset_native": _count_delta(before, after, "ai_available_scope_asset_native"),
		"asset_hit": _count_delta(before, after, "ai_available_scope_asset_hit"), "plan_count": _count_delta(before, after, "ai_available_plan_reservation")}
	rows.append({"case": label, "enabled": enabled, "fallback": result.fallback, "dbg_native": result.dbg_native,
		"dbg_hit": result.dbg_hit, "asset_native": result.asset_native, "asset_hit": result.asset_hit, "plan_count": result.plan_count})
	return result
func _start(owner: Node) -> bool:
	host.add_child(owner)
	var combat: Node = Combat.new()
	host.add_child(combat)
	var bound: Dictionary = owner.call("bind_combat_owner", combat) as Dictionary
	var started: Dictionary = owner.call("start_new_game", 8, 901626424, true, false,
		{"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}) as Dictionary
	_check(bool(bound.get("accepted", false)), "production combat binding reason=" + str(bound.get("reason_code", "")))
	_check(bool(started.get("accepted", false)), "production verified 8p16 match initialization reason=" + str(started.get("reason_code", "")))
	return bool(bound.get("accepted", false)) and bool(started.get("accepted", false))
func _pair(owner: Node, actor: String, queue: Array, legal: Array, label: String, fallback_expected: bool) -> Dictionary:
	var baseline: Dictionary = _query(owner, actor, queue, legal, false, label + "/off")
	var candidate: Dictionary = _query(owner, actor, queue, legal, true, label + "/on")
	_check(_same(baseline.actual, candidate.actual), label + ": complete ordered available Array parity")
	_check(int(baseline.plan_count) == int(candidate.plan_count), label + ": full queue reservation planner count unchanged")
	_check(var_to_bytes(baseline.full_plans) == var_to_bytes(candidate.full_plans), label + ": complete pending-queue Native plan bytes identical")
	if fallback_expected:
		_check(int(candidate.fallback) == 1 and int(candidate.dbg_hit) == 0 and int(candidate.asset_hit) == 0, label + ": Native guard falls back before capture")
	return candidate
func _run() -> void:
	host = Node.new()
	root.add_child(host)
	var owner: Node = Actual.new()
	if not _start(owner):
		_finish()
		return
	var ids: Array = owner.get("_player_ids") as Array
	var actor: String = str(ids[1])
	var legal: Array = owner.call("_auto_legal_actions", actor) as Array
	_check(not legal.is_empty(), "actual Native legal actions exist")
	var queue: Array = (owner.get("_queued_by_player") as Dictionary).get(actor, []) as Array
	var native: Dictionary = _pair(owner, actor, queue, legal, "native_cold_hand", false)
	_check(int(native.guard) == 1 and int(native.fallback) == 0, "Native source closure admits once/query")
	_check(int(native.dbg_native) == 1 and int(native.dbg_hit) > 0, "cold hands and escrow lookups share one fresh complete Native DBG")
	_check(int(native.asset_native) == 1 and int(native.asset_hit) > 0, "availability uses one fresh complete Native Asset projection")
	# Hot in-memory sources are restored. No file or authority write occurs.
	var owner_script: Script = Actual
	var sources: Array[Script] = [owner_script, owner_script.get_base_script(), owner_script.get_base_script().get_base_script(), Dbg, Assets, Registry, Context]
	for program: Script in sources:
		var original_source: String = program.source_code
		program.source_code = original_source + "\n# available query negative source marker\n"
		_pair(owner, actor, queue, legal, "hot_source/" + program.resource_path, true)
		program.source_code = original_source
	# Add unused pure consumer fields so the original query still executes unchanged.
	var probe := Probe.new()
	var typed_objects: Array[RefCounted] = []
	var typed_dictionary: Dictionary[String, RefCounted] = {}
	var bad_values: Array = [probe, Callable(self, "_callback"), typed_objects, typed_dictionary]
	for index: int in range(bad_values.size()):
		var polluted: Array = legal.duplicate(true)
		(polluted[0] as Dictionary)["unused_scope_probe"] = bad_values[index]
		var reads_before: int = probe.string_reads
		var callbacks_before: int = callback_calls
		_pair(owner, actor, queue, polluted, "metadata_pollution/%d" % index, true)
		_check(probe.string_reads == reads_before and callback_calls == callbacks_before, "metadata guard invokes no supplied Object/Callable")
	# A real mutable const container used outside available's read closure.
	var constants: Dictionary = owner_script.get_script_constant_map()
	var stages: Array = constants.get("V076_LEGACY_AI_PROFILE_STAGES", []) as Array
	var saved_stages: Array = stages.duplicate(true)
	stages.append(Callable(self, "_callback"))
	_pair(owner, actor, queue, legal, "mutable_const_callable", true)
	stages.clear()
	stages.append_array(saved_stages)
	_check(callback_calls == 0, "mutable const contamination was screened without callback")
	# Unknown Script Object in a mutable data const remains forbidden.
	stages.append(Dbg)
	_pair(owner, actor, queue, legal, "mutable_const_unknown_script", true)
	stages.clear()
	stages.append_array(saved_stages)
	# A pure policy mutation is observed by the first complete Native validator.
	# Appending an asset color makes the actual six-color state invalid under
	# current policy. On/off full arrays still match; literal-policy fallback is
	# deliberately not claimed for pure const values.
	var asset_script: Script = Assets
	var asset_constants: Dictionary = asset_script.get_script_constant_map()
	var colors: Array = asset_constants.get("COLORS", []) as Array
	var saved_colors: Array = colors.duplicate(true)
	colors.append("negative_extra_color")
	var pure_policy: Dictionary = _pair(owner, actor, queue, legal, "pure_const_current_policy", false)
	_check(int(pure_policy.fallback) == 0 and int(pure_policy.asset_native) == 1, "pure const change admitted and fresh full Native validator honors actual current policy")
	colors.clear()
	colors.append_array(saved_colors)
	# Reflection setter rejects a caller-issued callback/record.
	var context_script: Script = Context
	context_script.set("_dispatch", Callable(self, "_callback"))
	_pair(owner, actor, queue, legal, "forged_dispatch_setter", false)
	_check(callback_calls == 0, "forged dispatch setter cannot install caller code")
	# Clone through the actual checkpoint rollback API, then only replace test wiring.
	var original_bindings: Dictionary = owner.get("_dbg_by_player") as Dictionary
	var original_dbg: RefCounted = original_bindings[actor] as RefCounted
	var checkpoint: Dictionary = original_dbg.call("capture_checkpoint_v1") as Dictionary
	var derived_dbg := DerivedDbg.new()
	var rollback: Dictionary = derived_dbg.rollback_v1(checkpoint)
	_check(bool(rollback.get("accepted", false)), "Derived DBG initialized by Native checkpoint API")
	if bool(rollback.get("accepted", false)):
		var changed_bindings: Dictionary = original_bindings.duplicate(false)
		changed_bindings[actor] = derived_dbg
		owner.set("_dbg_by_player", changed_bindings)
		_pair(owner, actor, queue, legal, "derived_dbg", true)
		_check(derived_dbg.projection_calls > 1, "Derived DBG keeps original repeated override calls")
		owner.set("_dbg_by_player", original_bindings)
	var derived_owner := DerivedOwner.new()
	if _start(derived_owner):
		var derived_ids: Array = derived_owner.get("_player_ids") as Array
		var derived_actor: String = str(derived_ids[1])
		var derived_legal: Array = derived_owner.call("_auto_legal_actions", derived_actor) as Array
		var derived_result: Dictionary = _pair(derived_owner, derived_actor, [], derived_legal, "derived_owner", false)
		_check(int(derived_result.dbg_hit) == 0 and int(derived_result.asset_hit) == 0 and derived_owner.affordable_calls > 0 and derived_owner.projection_reads > 0, "Derived Owner preserves original filters/getters and cannot issue captures")
		_check(derived_owner.bridge_calls == 0, "off/on Derived Owner never dispatches malicious new bridge")
	# Genuine production queue commit changes DBG escrow/revision, then next query must read fresh.
	var fresh_before: Dictionary = _pair(owner, actor, queue, legal, "before_commit", false)
	if not (fresh_before.actual as Array).is_empty():
		var option: Dictionary = (fresh_before.actual as Array)[0] as Dictionary
		var domain: String = str(option.get("action_domain", "facility"))
		var binding: Dictionary = option if domain in ["monster", "military"] else {}
		var old_raw: PackedByteArray = _raw(owner)
		var receipt: Dictionary = owner.call("queue_card_action", actor, str(option.get("card_instance_id", "")), str(option.get("target_slot_id", "")), binding) as Dictionary
		_check(bool(receipt.get("accepted", false)), "genuine production queue commit accepts")
		if bool(receipt.get("accepted", false)):
			_check(old_raw != _raw(owner), "genuine commit changes actual authoritative state")
			var next_queue: Array = (owner.get("_queued_by_player") as Dictionary).get(actor, []) as Array
			var next_legal: Array = owner.call("_auto_legal_actions", actor) as Array
			var fresh_after: Dictionary = _pair(owner, actor, next_queue, next_legal, "after_commit", false)
			if int(fresh_after.plan_count) > 0:
				_check(int(fresh_after.dbg_native) == 1 and int(fresh_after.asset_native) == 1, "next query reads fresh actual committed state")
	else:
		_check(false, "need an actual available option for production commit boundary check")
	_finish()
func _finish() -> void:
	print("V076_AI_AVAILABLE_NEGATIVE|status=%s|checks=%d|failures=%s|rows=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures), JSON.stringify(rows)])
	if host != null:
		host.free()
	quit(0 if failures.is_empty() else 1)
