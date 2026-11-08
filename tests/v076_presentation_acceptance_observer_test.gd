extends SceneTree

# Focused native Owner/component proof. Natural Main latency and visual proof
# belong to the parent's identical 8-player / 16-region capture comparison.
const RuntimeOwner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const CombatOwner := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const RulesetOwner := preload("res://scripts/v075_runtime/v075_ruleset_runtime_owner.gd")
const Telemetry := preload("res://scripts/v075/telemetry/v075_combat_telemetry_service.gd")
const INTEGER_FIELDS := [
	"local_human_count", "ai_player_count", "final_settlement_count",
	"duplicate_settlement_count", "invalid_action_count", "runtime_error_count",
	"hidden_info_violation_count", "dual_authority_count", "nonfinite_count",
	"map_genesis_owner_count", "connected_domain_count",
	"unified_track_local_visible_card_capacity",
	"track_immediate_authoritative_refill_count",
	"track_supply_rng_draw_delta_on_acquisition",
	"track_supply_cursor_delta_on_acquisition",
	"track_supply_instance_sequence_delta_on_acquisition",
]


class CountedOwner:
	extends "res://scripts/v075_runtime/v075_runtime_owner.gd"
	var full_reads := 0
	var observer_reads := 0
	var poison_mode := ""

	func debug_snapshot() -> Dictionary:
		full_reads += 1
		return super.debug_snapshot()

	func presentation_acceptance_observer_snapshot() -> Dictionary:
		observer_reads += 1
		var result := super.presentation_acceptance_observer_snapshot()
		match poison_mode:
			"missing": result.erase("hidden_info_violation_count")
			"wrong_type": result["hidden_info_violation_count"] = "0"
			"extra_private": result["private_plan"] = {"fixture": true}
			"wrong_schema": result["schema"] = "fixture.invalid"
			"wrong_ruleset": result["ruleset_id"] = "fixture.invalid"
			"wrong_phase_type": result["phase"] = false
		return result


class FlowProbe:
	extends "res://scripts/v075_runtime/v075_application_flow.gd"
	var full_reads := 0

	func _ready() -> void:
		pass

	func _exit_tree() -> void:
		pass

	func debug_snapshot() -> Dictionary:
		full_reads += 1
		return super.debug_snapshot()


var _checks := 0
var _failures: Array[String] = []
var _cases: Array[Dictionary] = []
var _flow: FlowProbe
var _projection_callbacks := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var owner := CountedOwner.new()
	var combat := CombatOwner.new()
	root.add_child(owner)
	root.add_child(combat)
	owner.set_process(false)
	combat.set_process(false)
	_flow = FlowProbe.new()
	var ruleset := RulesetOwner.new()
	var telemetry := Telemetry.new()
	_flow.set("_runtime_owner", owner)
	_flow.set("_ruleset_owner", ruleset)
	_flow.set("_combat_owner", combat)
	_flow.set("_combat_telemetry", telemetry)
	_flow.projection_changed.connect(_on_projection)
	_compare(owner, "native idle")
	var bound := owner.bind_combat_owner(combat)
	var started := owner.start_new_game(8, 900626424, false, false, {
		"map_seed": 900626424, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	owner.set_process(false)
	combat.set_process(false)
	_expect(bool(bound.get("accepted", false)) and bool(started.get("accepted", false)), "native 8-player / 16-region Owner genesis succeeds")
	if not bool(started.get("accepted", false)):
		_finish(owner, combat, ruleset, telemetry)
		return
	_compare(owner, "native submission genesis")
	var old_count := int(owner.presentation_acceptance_observer_snapshot()["invalid_action_count"])
	var rejected := owner.queue_card_action("player.unregistered.fixture", "card.invalid.fixture", "slot.invalid.fixture")
	_expect(not bool(rejected.get("accepted", false)), "public queue API rejects an unregistered actor")
	_compare(owner, "state-neutral rejection counter changes")
	_expect(int(owner.presentation_acceptance_observer_snapshot()["invalid_action_count"]) > old_count, "next observer reads the fresh rejection counter without projection/cache invalidation dependence")
	# Empty queues are legitimate pass submissions. The existing native Owner
	# performs every lock, batch completion and phase transition itself.
	for actor_id: String in owner.get("_player_ids"):
		var locked := owner.lock_player_submission(actor_id)
		_expect(bool(locked.get("accepted", false)), "native actor %s can pass-lock its empty submission" % actor_id)
	_expect(str(owner.call("phase")) == "maintenance", "actual empty batch completion reaches maintenance")
	_compare(owner, "native maintenance phase")
	var signature_before := owner.presentation_authority_guard_snapshot()
	var local_snapshot := owner.player_snapshot(owner.local_player_id())
	var before_callbacks := _projection_callbacks
	var before_full := _flow.full_reads
	for _index in range(3):
		_flow.call("_on_runtime_state_changed", local_snapshot)
	_expect(_projection_callbacks - before_callbacks == 3, "every emitted production projection still reaches the observer")
	_expect(_flow.full_reads == before_full, "healthy projection callbacks use no full composition debug")
	_expect(owner.presentation_authority_guard_snapshot() == signature_before, "observer callbacks preserve native authority signatures")
	for mode: String in ["missing", "wrong_type", "extra_private", "wrong_schema", "wrong_ruleset", "wrong_phase_type"]:
		owner.poison_mode = mode
		var before := _flow.full_reads
		var result := _flow.presentation_acceptance_observer_snapshot()
		_expect(_flow.full_reads == before + 1 and result.get("schema") == "V075RuntimeCompositionDebugV1", "malformed observer %s retains the complete diagnostic source instead of default-zero audit" % mode)
		_expect((result.get("runtime", {}) as Dictionary).has("combat") and (result.get("runtime", {}) as Dictionary).has("facility_effect_integrity"), "malformed observer %s cannot bypass full integrity diagnostics" % mode)
	owner.poison_mode = ""
	# This fixture changes only the routing discriminator, not a claimed gameplay
	# settlement. It proves that even a complete lightweight DTO cannot select
	# the lightweight path for settled; actual settlement stays in the old gate.
	var prior_phase := str(owner.call("phase"))
	owner.set("_phase", "settled")
	var before_terminal := _flow.full_reads
	var terminal := _flow.presentation_acceptance_observer_snapshot()
	_expect(_flow.full_reads == before_terminal + 1 and terminal.get("schema") == "V075RuntimeCompositionDebugV1", "settled discriminator unconditionally selects the original full composition API")
	_expect((terminal.get("runtime", {}) as Dictionary).has("combat_effect_integrity") or ((terminal.get("runtime", {}) as Dictionary).get("combat", {}) as Dictionary).has("combat_effect_integrity"), "settled diagnostic retains native combat integrity")
	owner.set("_phase", prior_phase)
	var failed := owner.call("_fail", "observer.contract.failure.fixture", {}) as Dictionary
	_expect(not bool(failed.get("accepted", true)) and str(owner.call("phase")) == "failed", "actual Owner fault boundary enters failed")
	_compare(owner, "native failed phase and current fault counter")
	_expect(int(owner.presentation_acceptance_observer_snapshot()["runtime_error_count"]) > 0, "failed source never reports a fabricated zero fault count")
	var before_default := _flow.full_reads
	var full_default := _flow.debug_snapshot()
	_expect(_flow.full_reads == before_default + 1 and full_default.get("schema") == "V075RuntimeCompositionDebugV1" and (full_default.get("runtime", {}) as Dictionary).has("track_validation"), "ordinary default debug still returns the complete inherited diagnostics")
	_finish(owner, combat, ruleset, telemetry)


func _compare(owner: CountedOwner, label: String) -> void:
	var authority_before := owner.presentation_authority_guard_snapshot()
	var native_full := owner.debug_snapshot().duplicate(true)
	var before_full := owner.full_reads
	var before_observer := owner.observer_reads
	var compact := _flow.presentation_acceptance_observer_snapshot()
	var runtime := compact.get("runtime", {}) as Dictionary
	_expect(owner.full_reads == before_full and owner.observer_reads == before_observer + 1, "%s reads fresh native scalars exactly once and performs no full traversal" % label)
	_expect(compact.get("schema") == "V075PresentationAcceptanceObserverV1" and runtime.size() == INTEGER_FIELDS.size() + 4, "%s exposes only the declared scalar observer contract" % label)
	for field: String in INTEGER_FIELDS:
		_expect(typeof(runtime.get(field)) == TYPE_INT and runtime.get(field) == native_full.get(field), "%s equals full debug for %s" % [label, field])
	_expect(typeof(runtime.get("track_refill_mode_id")) == TYPE_STRING and runtime.get("track_refill_mode_id") == native_full.get("track_refill_mode_id"), "%s equals full debug for native track mode" % label)
	_expect(runtime.get("phase") == native_full.get("phase") and runtime.get("ruleset_id") == native_full.get("ruleset_id"), "%s preserves phase and ruleset identity" % label)
	for value: Variant in runtime.values():
		_expect(not (value is Dictionary) and not (value is Array), "%s exports no private collection or nested authority" % label)
	_expect(owner.presentation_authority_guard_snapshot() == authority_before, "%s getter changes no native authority or RNG signature" % label)
	runtime["invalid_action_count"] = -100
	var fresh := owner.presentation_acceptance_observer_snapshot()
	_expect(fresh.get("invalid_action_count") == native_full.get("invalid_action_count"), "%s returned DTO mutation cannot change subsequent native reads" % label)
	_cases.append({"case": label, "full_traversals_for_observer": owner.full_reads - before_full, "native_observer_reads": owner.observer_reads - before_observer, "consumed_field_parity": true})


func _on_projection(_snapshot: Dictionary) -> void:
	_projection_callbacks += 1
	_flow.presentation_acceptance_observer_snapshot()


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		push_error(label)


func _finish(owner: Node, combat: Node, ruleset: Node, telemetry: Node) -> void:
	_flow.free()
	owner.free()
	combat.free()
	ruleset.free()
	telemetry.free()
	print("V076_PRESENTATION_ACCEPTANCE_OBSERVER_RESULT ", JSON.stringify({"checks": _checks, "failures": _failures, "cases": _cases, "input_class": "NATIVE_OWNER_GENESIS_AND_COMPONENT_ROUTING", "natural_gameplay": false, "natural_latency_measured": false, "settled_case": "ROUTING_DISCRIMINATOR_ONLY"}))
	quit(0 if _failures.is_empty() else 1)
