extends SceneTree

# Candidate renderer regression. No authority injection, no gameplay fixture
# called natural evidence. Root runs only after the storage guard permits it.
const Adapter := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const Bench := preload("res://scripts/v074/player/v074_player_map_projection_bench.gd")
const RAIL_SCENE := "res://scenes/ui/v074/V074VirtualizedTargetRail.tscn"
const COMPOSITION_SCENE := "res://scenes/runtime/V075RuntimeComposition.tscn"

class UnknownReadFlow extends Node:
	var invocation_count := 0
	func read_local_target_rail_model(_identity: Dictionary, _selected: String) -> Dictionary:
		invocation_count += 1
		return {"identity": {}, "entries": [], "region_popups": {}}

var _checks := 0
var _failures: Array[String] = []
var _metrics: Dictionary = {}
var _lifecycle: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(900, 620)
	_exercise_adapter_boundary()
	var packed: PackedScene = load(COMPOSITION_SCENE) as PackedScene
	var rail_packed: PackedScene = load(RAIL_SCENE) as PackedScene
	_expect(packed != null and rail_packed != null, "actual composition and rail scene load")
	if packed == null or rail_packed == null:
		call_deferred("_finish")
		return
	var flow: Node = packed.instantiate()
	var flow_weak: WeakRef = weakref(flow)
	root.add_child(flow)
	await process_frame
	await process_frame
	var intent: Dictionary = flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	}) as Dictionary
	var receipt: Dictionary = flow.call("submit_intent", intent) as Dictionary
	_expect(bool(receipt.get("accepted", false)), "formal new-game intent accepts renderer setup")
	if not bool(receipt.get("accepted", false)):
		flow.queue_free()
		await process_frame
		_lifecycle["initial_flow_freed"] = flow_weak.get_ref() == null
		call_deferred("_finish")
		return
	# Pause clocks only in this isolated renderer test; no authority state changes.
	flow.set_process(false)
	var owner: Node = flow.get_node("V075RuntimeOwner")
	owner.set_process(false)
	var snapshot: Dictionary = flow.call("local_snapshot") as Dictionary
	var identity: Dictionary = snapshot.get("map_player_read_model_identity", {}) as Dictionary
	var projection: Dictionary = snapshot.get("map_player_projection", {}) as Dictionary
	_expect(not identity.is_empty(), "actual local producer publishes pure identity metadata")
	_expect(bool(Adapter.validation_report(projection).get("valid", false)), "formal local projection remains fully valid")
	_expect(identity.get("adapter_instance_id") is String, "producer instance identity preserves full integer precision")
	_expect(str(identity.get("viewer_id", "")) == str(owner.call("local_player_id")), "identity belongs to actual local viewer")
	var rail: Node = rail_packed.instantiate()
	var ordinary: Node = rail_packed.instantiate()
	var rail_weak: WeakRef = weakref(rail)
	var ordinary_weak: WeakRef = weakref(ordinary)
	root.add_child(rail)
	root.add_child(ordinary)
	await process_frame
	var unknown := UnknownReadFlow.new()
	var unknown_weak: WeakRef = weakref(unknown)
	root.add_child(unknown)
	_expect(not bool(rail.call("bind_application_read_source", unknown)), "unknown producer cannot bypass ordinary validation")
	_expect(unknown.invocation_count == 0, "unknown producer getter is never invoked")
	_expect(bool(rail.call("bind_application_read_source", flow)), "rail binds exact actual Flow")
	_expect(bool(ordinary.call("bind_projection", projection)), "ordinary API retains full DTO path")
	var before_source: int = int((rail.call("debug_snapshot") as Dictionary).get("ordinary_validation_count", -1))
	var started_usec: int = Time.get_ticks_usec()
	_expect(bool(rail.call("bind_from_read_source", identity, "")), "actual producer packet binds regional rows")
	_metrics["source_bind_usec"] = Time.get_ticks_usec() - started_usec
	_expect(int((rail.call("debug_snapshot") as Dictionary).get("ordinary_validation_count", -2)) == before_source, "source path avoids duplicate full projection validation")
	_expect(rail.get("_all_entries") == ordinary.get("_all_entries"), "regional row content and order equal ordinary DTO renderer")
	_expect(rail.get("_region_popups") == ordinary.get("_region_popups"), "popup privacy contents equal sealed ordinary projection")
	var popup_signals := [0]
	var target_signals := [0]
	rail.connect("region_popup_requested", func(_popup: Dictionary) -> void:
		popup_signals[0] += 1
	)
	rail.connect("target_binding_requested", func(_binding: Dictionary) -> void:
		target_signals[0] += 1
	)
	rail.call("set_collapsed", false)
	rail.call("_activate_filtered_index", 0)
	_expect(popup_signals[0] == 1, "one activation emits one validated popup")
	var targets: Array = projection.get("target_rail_target_entries", []) as Array
	_expect(not targets.is_empty(), "zero-resource Starter start supplies a legal facility target")
	if not targets.is_empty():
		var first: Dictionary = targets[0] as Dictionary
		var card_id: String = str(first.get("card_instance_id", ""))
		rail.call("set_selected_card", card_id)
		ordinary.call("set_selected_card", card_id)
		_expect(rail.get("_all_entries") == ordinary.get("_all_entries"), "selected legal target identities and order equal ordinary path")
		rail.call("_activate_filtered_index", 0)
		_expect(target_signals[0] == 1, "one selected target activation emits once")
		rail.call("set_search_text", "no-existing-region-unique-query")
		_expect(int(rail.call("filtered_entry_count")) == 0, "search filter still removes unmatched rows")
		rail.call("set_search_text", "")
		var target_count: int = int(rail.call("filtered_entry_count"))
		rail.call("_move_focus", 1)
		_expect(int(rail.get("_focus_index")) == mini(1, target_count - 1), "keyboard focus still follows selected legal row order")
	var debug: Dictionary = rail.call("debug_snapshot") as Dictionary
	_expect(int(debug.get("row_pool_size", 0)) == 10 and int(debug.get("rendered_row_count", 99)) <= 10, "source path retains existing ten-row virtual pool")
	var wrong_viewer: Dictionary = identity.duplicate(true)
	wrong_viewer["viewer_id"] = "player.opponent"
	_expect((flow.call("read_local_target_rail_model", wrong_viewer, "") as Dictionary).is_empty(), "enemy viewer cannot read local capability")
	var wrong_instance: Dictionary = identity.duplicate(true)
	wrong_instance["adapter_instance_id"] = "0"
	_expect((flow.call("read_local_target_rail_model", wrong_instance, "") as Dictionary).is_empty(), "foreign adapter identity cannot read current registry")
	var stale: Dictionary = identity.duplicate(true)
	stale["input_generation"] = int(identity.get("input_generation", 0)) + 1
	_expect(not bool(rail.call("bind_from_read_source", stale, "")), "stale generation is refused")
	# Match formal Screen's fallback and prove unknown DTO remains rejected.
	_expect(bool(rail.call("bind_projection", projection)), "stale source falls back to ordinary full validated projection")
	var poisoned: Dictionary = projection.duplicate(true)
	poisoned["viewer_id"] = "player.opponent"
	_expect(not bool(rail.call("bind_projection", poisoned)), "ordinary unknown altered seal is rejected")
	_expect(int(rail.call("filtered_entry_count")) == 0, "invalid fallback clears legal target rows")
	var detached: Dictionary = flow.call("read_local_target_rail_model", identity, "") as Dictionary
	(detached.get("entries", []) as Array).clear()
	(detached.get("region_popups", {}) as Dictionary).clear()
	var reread: Dictionary = flow.call("read_local_target_rail_model", identity, "") as Dictionary
	_expect((reread.get("entries", []) as Array).size() == (projection.get("target_rail_region_entries", []) as Array).size(), "external detached edits cannot poison current producer rows")
	_expect((reread.get("region_popups", {}) as Dictionary) == (projection.get("region_popup_by_id", {}) as Dictionary), "external popup edits cannot poison private verified packet")
	# Preserve adapter so object IDs cannot be recycled in this replacement check.
	var registry: Dictionary = owner.get("_player_map_adapters") as Dictionary
	var old_adapter: RefCounted = registry.get(str(identity.get("viewer_id", ""))) as RefCounted
	_expect(old_adapter != null, "test holds actual registered adapter identity")
	flow.queue_free()
	await process_frame
	_lifecycle["initial_flow_freed"] = flow_weak.get_ref() == null
	_expect(not bool(rail.call("bind_from_read_source", identity, "")), "destroyed producer cannot reuse old session identity")
	var replacement: Node = packed.instantiate()
	var replacement_weak: WeakRef = weakref(replacement)
	root.add_child(replacement)
	await process_frame
	await process_frame
	var second_intent: Dictionary = replacement.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	}) as Dictionary
	var second_receipt: Dictionary = replacement.call("submit_intent", second_intent) as Dictionary
	_expect(bool(second_receipt.get("accepted", false)), "same-seed replacement uses formal new-game path")
	if bool(second_receipt.get("accepted", false)):
		replacement.set_process(false)
		replacement.get_node("V075RuntimeOwner").set_process(false)
		var replacement_snapshot: Dictionary = replacement.call("local_snapshot") as Dictionary
		var new_identity: Dictionary = replacement_snapshot.get("map_player_read_model_identity", {}) as Dictionary
		_expect(new_identity.get("adapter_instance_id") != identity.get("adapter_instance_id"), "same seed does not reuse prior Adapter instance identity")
		_expect((replacement.call("read_local_target_rail_model", identity, "") as Dictionary).is_empty(), "new session registry rejects prior producer identity")
		_expect(bool(rail.call("bind_application_read_source", replacement)), "expired fixed source can bind replacement actual Flow")
		_expect(bool(rail.call("bind_from_read_source", new_identity, "")), "replacement formal producer remains readable")
	replacement.queue_free()
	rail.queue_free()
	ordinary.queue_free()
	unknown.queue_free()
	await process_frame
	_lifecycle["replacement_flow_freed"] = replacement_weak.get_ref() == null
	_lifecycle["rail_freed"] = rail_weak.get_ref() == null
	_lifecycle["ordinary_rail_freed"] = ordinary_weak.get_ref() == null
	_lifecycle["unknown_flow_freed"] = unknown_weak.get_ref() == null
	# Leave this coroutine and release its local references before reporting/quit.
	call_deferred("_finish")

func _exercise_adapter_boundary() -> void:
	var adapter: RefCounted = Adapter.new()
	var map_receipt: Dictionary = Bench.make_map_receipt(16)
	var facilities: Array = Bench.make_public_facilities(16)
	var legal: Array = Bench.make_legal_actions(16)
	var original: Dictionary = adapter.call("adapt", "player.local", map_receipt, facilities, legal) as Dictionary
	var identity: Dictionary = adapter.call("read_model_identity") as Dictionary
	_expect(not identity.is_empty(), "validated packet grants a pure read identity")
	_expect(str(identity.get("adapter_instance_id", "")) == str(adapter.get_instance_id()), "Adapter identity comes from actual producer instance")
	var model: Dictionary = adapter.call("read_target_rail_model", identity, "card.instance.warehouse.shipping") as Dictionary
	var expected: Array = []
	for value in original.get("target_rail_target_entries", []) as Array:
		if str((value as Dictionary).get("card_instance_id", "")) == "card.instance.warehouse.shipping":
			expected.append(value)
	_expect(model.get("entries") == expected, "Adapter selects only exact local card rows")
	_expect((adapter.call("read_target_rail_model", identity, "enemy.private.card.instance") as Dictionary).get("entries", []) == [], "unknown private card identity reveals no target rows")
	var malformed: Dictionary = identity.duplicate(true)
	malformed["unknown_field"] = "extra"
	_expect((adapter.call("read_target_rail_model", malformed, "") as Dictionary).is_empty(), "identity shape rejects additional unvalidated fields")
	var packet: PackedByteArray = adapter.get("_read_model_packet") as PackedByteArray
	var witness: PackedByteArray = (adapter.get("_read_model_verified_packet") as PackedByteArray).duplicate()
	_expect(not packet.is_empty(), "fixture owns a validated native byte packet")
	if not packet.is_empty():
		packet[0] = (packet[0] + 1) % 256
		# Object.get may yield a copied packed-array Variant. Mutate the actual
		# producer field explicitly, then prove the intended poisoning occurred.
		adapter.set("_read_model_packet", packet)
		_expect((adapter.get("_read_model_packet") as PackedByteArray) != witness, "test poisoning reaches actual producer packet")
		_expect(not bool(adapter.call("_read_model_packet_intact")), "actual poisoned packet fails native witness comparison")
		_expect((adapter.get("_read_model_verified_packet") as PackedByteArray) == witness, "main packet edit does not share the verification witness")
		_expect((adapter.call("read_target_rail_model", identity, "") as Dictionary).is_empty(), "packet byte poisoning cannot supply trusted UI rows")
		_expect((adapter.call("read_model_identity") as Dictionary).is_empty(), "poisoned packet grants no capability")
	var rebuilt: Dictionary = adapter.call("adapt", "player.local", map_receipt, facilities, legal) as Dictionary
	var new_identity: Dictionary = adapter.call("read_model_identity") as Dictionary
	_expect(rebuilt == original, "full producer rebuild preserves sealed output after poison")
	_expect(int(new_identity.get("input_generation", 0)) > int(identity.get("input_generation", 0)), "cold rebuild invalidates prior input generation")
	_expect((adapter.call("read_target_rail_model", identity, "") as Dictionary).is_empty(), "old identity cannot resurrect after byte-equivalent rebuild")
	_expect(not (adapter.call("read_target_rail_model", new_identity, "") as Dictionary).is_empty(), "current rebuilt packet remains readable")

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	var lifecycle_complete := _lifecycle.size() == 5
	var lifecycle_ok := lifecycle_complete
	for value in _lifecycle.values():
		lifecycle_ok = lifecycle_ok and bool(value)
	print("TARGET_RAIL_FIXTURE_LIFECYCLE|" + JSON.stringify({"complete": lifecycle_complete, "all_freed": lifecycle_ok, "nodes": _lifecycle, "fixture_only": true}))
	print("V074_TARGET_RAIL_BOUND_READ_MODEL_TEST|status=%s|passed=%d|total=%d|details=%s|metrics=%s|natural_gameplay=false|fluidity_proven=false" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(),
		_checks, JSON.stringify(_failures), JSON.stringify(_metrics),
	])
	quit(0 if _failures.is_empty() and lifecycle_ok else 1)
