extends SceneTree

# Actual Main genesis provides the full native inputs. Detached fixtures below
# stress dependencies/privacy only; they are never written back to RuntimeOwner.
const MainScene := preload("res://scenes/main.tscn")
const Asset := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const Public := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Facility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Warehouse := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
# These existing fixtures byte-match the selected native baseline after only
# class-name removal / Facility reference preload substitution. Manifest records
# that comparison, including the exact fixture SHA256 values.
const OriginalAsset := preload("res://tests/fixtures/v076_asset_native_json_candidate.gd")
const OriginalFacility := preload("res://tests/fixtures/v076_facility_substate_read_reference.gd")
const OriginalPublic := preload("res://tests/fixtures/v076_facility_public_queue_reference.gd")
var _main: Node
var _owner: Node
var _flow: Node
var _kernel: Node
var _checks: int = 0
var _failures: Array[String] = []
var _observed: Array[Dictionary] = []
var _deadline: int = 0
var _saved_worker_environment: String = ""

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_deadline = Time.get_ticks_usec() + 55000000
	_saved_worker_environment = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "0")
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	_flow = _main.get_node_or_null("V075RuntimeComposition")
	_expect(_flow != null, "actual Main composition exists")
	if _flow == null:
		await _finish()
		return
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	var faults: Array = []
	_flow.connect("runtime_fault_presented", func(value: Dictionary) -> void: faults.append(value.duplicate(true)))
	var started: Dictionary = _flow.call("_start_new_game", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_expect(bool(started.get("accepted", false)), "actual eight-player sixteen-region Main genesis accepted")
	if not bool(started.get("accepted", false)):
		_observed.append({"start_failure": started})
		await _finish()
		return
	_owner = _flow.get_node_or_null("V075RuntimeOwner")
	_kernel = _flow.get_node_or_null("V076DeterministicKernel")
	_expect(_owner != null and _kernel != null, "actual Owner and Kernel exist")
	if _owner == null or _kernel == null:
		await _finish()
		return
	var before: PackedByteArray = _authority_bytes()
	var asset: Dictionary = (_owner.get("_asset_state") as Dictionary).duplicate(true)
	var outer: Dictionary = (_owner.get("_facility_state") as Dictionary).duplicate(true)
	var players: Array = asset.get("player_ids", []) as Array
	var asset_context: Dictionary = Asset.capture_read_context()
	var public_context: Dictionary = Public.capture_read_context()
	_expect(players.size() == 8 and not asset.is_empty() and not outer.is_empty(), "captured complete actual native inputs")
	_expect(Frozen.is_frozen_data(asset_context) and Frozen.is_frozen_data(public_context), "both dependency captures recursively immutable")
	_expect(bool(Asset.read_context_validation_report(asset_context).get("valid", false)), "asset native program capture valid")
	_expect(bool(Public.read_context_validation_report(public_context).get("valid", false)), "complete Public Facility Warehouse context valid")
	_expect(var_to_bytes((public_context.get("facility_context") as Dictionary).get("warehouse_context").get("catalog")) == var_to_bytes(Warehouse._catalog()), "captured catalog exact actual current cache bytes")
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_asset_native_json_candidate.gd").to_upper() == "EA6E4DFEF55FB94F45C6065FBDF95F9DCC60432B73AB3632E3D18D9FA7AF64FF", "exact original Asset fixture bound")
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_facility_substate_read_reference.gd").to_upper() == "F230142BB0F9E86D3DC9215FC8F556B6666969AC60FF35CB2B9958D59DD4A881", "exact original Facility fixture bound")
	_expect(FileAccess.get_sha256("res://tests/fixtures/v076_facility_public_queue_reference.gd").to_upper() == "241B156381C5BA80C5A740B290312A5EF71BA1DB76C3DA95C2E9A8870EA1CEAC", "exact original Public wrapper fixture bound")
	var capsule: Dictionary = {"asset_state": asset, "public_action_batch_state": outer, "asset_context": asset_context, "public_context": public_context, "viewer_id": str(players[0])}
	_write_capsule(capsule, players)
	for actor: Variant in players:
		_compare_pair(capsule, str(actor), "actual_main")
	_compare_pair(capsule, "unknown.viewer", "unknown_viewer")
	_corruption_and_types(capsule)
	var mixed: Dictionary = _mixed_fixture(outer, players)
	if not mixed.is_empty():
		var mixed_capsule: Dictionary = capsule.duplicate(true)
		mixed_capsule["public_action_batch_state"] = mixed
		# duplicate(true) intentionally returns mutable containers. Restore the
		# same captured context data, not current live dependencies.
		mixed_capsule["asset_context"] = asset_context
		mixed_capsule["public_context"] = public_context
		for viewer in [str(players[0]), str(players[1])]:
			_compare_pair(mixed_capsule, viewer, "mixed_detached_fixture")
			var dto: Dictionary = Public.player_queue_read_model_with_context(mixed, viewer, public_context)
			_expect(not JSON.stringify(dto).contains("card.frozen.") and not _has_key_recursive(dto, "actor_id") and not _has_key_recursive(dto, "source_card_instance_id"), "bounded queue contains no private actor/card binding")
		var own: Dictionary = Public.player_projection_with_context(mixed, str(players[0]), public_context)
		var rival: Dictionary = Public.player_projection_with_context(mixed, str(players[1]), public_context)
		_expect(JSON.stringify(own).contains("card.frozen.own.") and not JSON.stringify(own).contains("card.frozen.rival."), "own full projection preserves only own private mixed cards")
		_expect(JSON.stringify(rival).contains("card.frozen.rival.") and not JSON.stringify(rival).contains("card.frozen.own."), "rival full projection receives its own private queue only")
	_asset_privacy_fixture(capsule, players)
	_catalog_change_contract(capsule, str(players[0]))
	await _thread_pause_and_exit(capsule, str(players[0]), before)
	_expect(_authority_bytes() == before, "all contexts/reads/threads leave complete actual authority and RNG unchanged")
	_expect(int(_kernel.call("current_tick")) == 0, "component emits no authority tick")
	_expect(faults.is_empty(), "actual Main produced no runtime fault")
	await _finish()

func _compare_pair(capsule: Dictionary, viewer: String, label: String) -> void:
	var asset: Dictionary = capsule["asset_state"] as Dictionary
	var outer: Dictionary = capsule["public_action_batch_state"] as Dictionary
	var asset_context: Dictionary = capsule["asset_context"] as Dictionary
	var public_context: Dictionary = capsule["public_context"] as Dictionary
	var child: Dictionary = outer.get("facility_substate", {}) as Dictionary
	var child_context: Dictionary = public_context["facility_context"] as Dictionary
	var input_before: PackedByteArray = var_to_bytes([asset, outer])
	var began: int = Time.get_ticks_usec()
	var original_asset: Dictionary = OriginalAsset.asset_batch_player_projection(asset, viewer)
	var original_queue: Dictionary = OriginalPublic.player_queue_read_model(outer, viewer)
	var original_usec: int = Time.get_ticks_usec() - began
	began = Time.get_ticks_usec()
	var pure_asset: Dictionary = Asset.asset_batch_player_projection_with_context(asset, viewer, asset_context)
	var pure_queue: Dictionary = Public.player_queue_read_model_with_context(outer, viewer, public_context)
	var frozen_usec: int = Time.get_ticks_usec() - began
	_expect(var_to_bytes(original_asset) == var_to_bytes(pure_asset), label + " complete Asset/Batch sealed DTO bytes exact " + viewer)
	_expect(var_to_bytes(original_queue) == var_to_bytes(pure_queue), label + " bounded mixed queue DTO bytes exact " + viewer)
	_expect(var_to_bytes(OriginalAsset.monster_skill_available_asset_view(asset, viewer)) == var_to_bytes(Asset.monster_skill_available_asset_view_with_context(asset, viewer, asset_context)), label + " strict original skill affordability view exact")
	_expect(var_to_bytes(OriginalPublic.player_projection(outer, viewer)) == var_to_bytes(Public.player_projection_with_context(outer, viewer, public_context)), label + " complete mixed private DTO bytes exact")
	_expect(var_to_bytes(OriginalPublic.public_projection(outer)) == var_to_bytes(Public.public_projection_with_context(outer, public_context)), label + " original arrangement fallback public DTO exact")
	_expect(var_to_bytes(OriginalFacility.player_projection(child, viewer)) == var_to_bytes(Facility.player_projection_with_context(child, viewer, child_context)), label + " complete child private projection exact")
	_expect(OriginalAsset.validation_report(asset) == Asset.validation_report_with_context(asset, asset_context), label + " exact Asset first verdict")
	_expect(OriginalPublic.validation_report(outer) == Public.validation_report_with_context(outer, public_context), label + " exact full outer/child verdict")
	_expect(OriginalFacility.validation_report(child) == Facility.validation_report_with_context(child, child_context), label + " exact child first verdict")
	_expect(var_to_bytes([asset, outer]) == input_before, label + " all complete inputs remain unchanged")
	_observed.append({"section": label, "viewer": viewer, "original_source_usec": original_usec, "frozen_source_usec": frozen_usec, "asset_dto_bytes": var_to_bytes(pure_asset).size(), "queue_dto_bytes": var_to_bytes(pure_queue).size()})

func _corruption_and_types(capsule: Dictionary) -> void:
	var asset: Dictionary = capsule["asset_state"] as Dictionary
	var outer: Dictionary = capsule["public_action_batch_state"] as Dictionary
	var ac: Dictionary = capsule["asset_context"] as Dictionary
	var pc: Dictionary = capsule["public_context"] as Dictionary
	var fc: Dictionary = pc["facility_context"] as Dictionary
	var child: Dictionary = outer["facility_substate"] as Dictionary
	var viewer: String = str((asset["player_ids"] as Array)[0])
	var asset_bad: Array[Dictionary] = []
	var bad: Dictionary = asset.duplicate(true)
	bad["schema_version"] = -1
	asset_bad.append(bad)
	bad = asset.duplicate(true)
	bad["players"] = null
	asset_bad.append(bad)
	bad = asset.duplicate(true)
	((bad["players"] as Dictionary)[viewer] as Dictionary)["assets"] = null
	asset_bad.append(bad)
	for candidate: Dictionary in asset_bad:
		_expect(OriginalAsset.validation_report(candidate) == Asset.validation_report_with_context(candidate, ac), "bad Asset first rejection identity preserved")
		_expect(Asset.asset_batch_player_projection_with_context(candidate, viewer, ac).is_empty(), "bad Asset cannot publish")
	var child_bad: Array[Dictionary] = []
	bad = child.duplicate(true)
	bad["state_fingerprint"] = "0".repeat(64)
	child_bad.append(bad)
	bad = child.duplicate(true)
	bad["schema_version"] = -1
	bad.erase("state_fingerprint")
	bad = Facility._seal(bad, "state_fingerprint")
	child_bad.append(bad)
	bad = child.duplicate(true)
	var slots: Dictionary = bad["facility_slots"] as Dictionary
	(slots[slots.keys()[0]] as Dictionary)["region_revision"] = -1
	bad.erase("state_fingerprint")
	bad = Facility._seal(bad, "state_fingerprint")
	child_bad.append(bad)
	var expected_child_reasons: Array[String] = ["state_fingerprint_invalid", "state_context_invalid", "facility_slot_invalid"]
	for index: int in range(child_bad.size()):
		var candidate: Dictionary = child_bad[index]
		var original_report: Dictionary = OriginalFacility.validation_report(candidate)
		_expect(original_report.get("reason_code") == expected_child_reasons[index], "corrupt child is the intended closed fixture with original first reason")
		_expect(original_report == Facility.validation_report_with_context(candidate, fc), "bad child reseal/slot/seal first rejection exact")
		_expect(Facility.player_projection_with_context(candidate, viewer, fc).is_empty(), "bad complete child cannot publish")
	bad = outer.duplicate(true)
	bad["resolution_cursor"] = int(bad.get("resolution_cursor", 0)) + 1
	_expect(OriginalPublic.validation_report(bad) == Public.validation_report_with_context(bad, pc), "bad outer cursor/ledger/error ordering exact")
	_expect(Public.player_queue_read_model_with_context(bad, viewer, pc).is_empty(), "bad full outer cannot publish bounded queue")
	for malformed: Variant in [null, [], "wrong.type", 1]:
		_expect(OriginalFacility.validation_report(malformed) == Facility.validation_report_with_context(malformed, fc), "typed bad root first reason exact")
		_expect(OriginalAsset.validation_report(malformed) == Asset.validation_report_with_context(malformed, ac), "typed bad Asset root first reason exact")
		_expect(OriginalPublic.validation_report(malformed) == Public.validation_report_with_context(malformed, pc), "typed bad Public root first reason exact")
	var typed: Dictionary = child.duplicate(true)
	var untyped: Dictionary = child.duplicate(true)
	var typed_players: Array[String] = []
	var untyped_players: Array = []
	typed_players.assign(child["player_ids"] as Array)
	untyped_players.assign(child["player_ids"] as Array)
	typed["player_ids"] = typed_players
	untyped["player_ids"] = untyped_players
	_expect(var_to_bytes(typed) != var_to_bytes(untyped), "typed native input witness retains array metadata")
	_expect(OriginalFacility.validation_report(typed) == Facility.validation_report_with_context(typed, fc), "supported typed String array has original semantic verdict")
	_expect(OriginalFacility.validation_report(untyped) == Facility.validation_report_with_context(untyped, fc), "supported untyped array has original semantic verdict")
	_observed.append({"section": "typed_input_witness_control", "actual_players_typed": (child["player_ids"] as Array).is_typed(), "actual_players_builtin": (child["player_ids"] as Array).get_typed_builtin(), "typed_players_typed": typed_players.is_typed(), "untyped_players_typed": untyped_players.is_typed(), "typed_bytes": var_to_bytes(typed).size(), "untyped_bytes": var_to_bytes(untyped).size()})
	var typed_object: Array[Node] = []
	_expect(not Frozen.is_detachable_data({"typed_object": typed_object}), "empty Node metadata rejected before worker transfer")
	var typed_values: Dictionary[String, Node] = {}
	_expect(not Frozen.is_detachable_data({"typed_object": typed_values}), "empty Object typed Dictionary rejected before worker transfer")
	var object: Node = Node.new()
	_expect(not Frozen.is_detachable_data({"object": object}) and not Frozen.is_detachable_data({"rid": RID()}), "no Node/RID can enter context/capsule")
	object.free()
	_expect(Frozen.is_detachable_data({"null": null, "typed_strings": typed_players}), "supported null and typed scalar containers are retained")
	var unfrozen: Dictionary = ac.duplicate(true)
	_expect(not bool(Asset.read_context_validation_report(unfrozen).get("valid", true)), "mutable context copy cannot select pure API")
	var changed: Dictionary = ac.duplicate(true)
	(changed["program_context"] as Dictionary)["RULESET_ID"] = "invalid.program"
	changed = Frozen.detached_read_only(changed)
	_expect(Asset.asset_batch_player_projection_with_context(asset, viewer, changed).is_empty(), "wrong program context cannot bypass full native validation")
	var wrong_viewer: Dictionary = Public.player_queue_read_model_with_context(outer, "unknown.viewer", pc)
	_expect(wrong_viewer.is_empty(), "unknown viewer does not acquire own private capability")

func _mixed_fixture(outer: Dictionary, players: Array) -> Dictionary:
	var child: Dictionary = outer["facility_substate"] as Dictionary
	var slots: Array = []
	var factories: Array[Dictionary] = []
	for value: Variant in (child["facility_slots"] as Dictionary).values():
		var row: Dictionary = (value as Dictionary).duplicate(true)
		slots.append(row)
		if row.get("facility_type") == "factory" and row.get("occupancy") == "empty":
			factories.append(row)
	if factories.size() < 2:
		_expect(false, "actual registered map provides two factory fixture targets")
		return {}
	var own: String = str(players[0])
	var rival: String = str(players[1])
	var queues: Dictionary = {}
	for actor: Variant in players:
		queues[str(actor)] = []
	var own_action: Dictionary = Facility.build_new_action("action.frozen.own.00", "card.frozen.own.facility", own, 0, factories[0], _zero_assets(), "standard", 1)
	var rival_action: Dictionary = Facility.build_new_action("action.frozen.rival.00", "card.frozen.rival.facility", rival, 0, factories[1], _zero_assets(), "standard", 1)
	queues[own] = [own_action, {"action_id": "action.frozen.own.01", "actor_id": own, "local_action_index": 1, "action_domain": "monster", "source_card_instance_id": "card.frozen.own.monster", "combat_binding": {"card_mode": "DEPLOY_NEW"}}]
	queues[rival] = [rival_action, {"action_id": "action.frozen.rival.01", "actor_id": rival, "local_action_index": 1, "action_domain": "military", "source_card_instance_id": "card.frozen.rival.military", "combat_binding": {"task_kind": "assault_region"}}]
	var order: Array = players.duplicate()
	order.reverse()
	var result: Dictionary = Public.lock_batch(str(outer["batch_id"]), players, order, queues, slots)
	_expect(not result.is_empty() and bool(OriginalPublic.validation_report(result).get("valid", false)), "strict original native builders create detached mixed fixture")
	return result

func _asset_privacy_fixture(capsule: Dictionary, players: Array) -> void:
	var initial: Dictionary = {}
	for index: int in range(players.size()):
		var assets: Dictionary = _zero_assets()
		assets["life"] = index % 7
		initial[str(players[index])] = assets
	var state: Dictionary = Asset.create_state("batch.frozen.private.component", players, players, initial)
	var ac: Dictionary = capsule["asset_context"] as Dictionary
	_expect(not state.is_empty(), "strict builder creates distinct per-player private Asset fixture")
	for actor: Variant in [players[0], players[1]]:
		var viewer: String = str(actor)
		var dto: Dictionary = Asset.asset_batch_player_projection_with_context(state, viewer, ac)
		_expect(var_to_bytes(dto) == var_to_bytes(OriginalAsset.asset_batch_player_projection(state, viewer)), "distinct private Asset DTO matches original per viewer")
		var assets: Dictionary = dto.get("six_color_assets", {}) as Dictionary
		_expect(assets.get("own_exact_assets") == initial[viewer] and not _has_key_recursive(dto, "players") and not _has_key_recursive(dto, "private_owner_bindings"), "only current viewer exact six colors cross privacy boundary")

func _catalog_change_contract(capsule: Dictionary, viewer: String) -> void:
	var outer: Dictionary = capsule["public_action_batch_state"] as Dictionary
	var child: Dictionary = (outer["facility_substate"] as Dictionary).duplicate(true)
	var slots: Dictionary = child["facility_slots"] as Dictionary
	var selected: Dictionary = {}
	for value: Variant in slots.values():
		if (value as Dictionary).get("facility_type") == "warehouse":
			selected = value as Dictionary
			break
	_expect(not selected.is_empty(), "actual native map has Warehouse fixture slot")
	if selected.is_empty():
		return
	var occupied: Dictionary = Facility.build_occupied_slot(str(selected["region_id"]), int(selected["region_revision"]), "warehouse", str(selected["industry_id"]), int(selected["slot_generation"]), "facility.frozen.warehouse", 1, viewer, 1, 0, 0, "dark")
	_expect(not occupied.is_empty(), "original closed Warehouse builder usable")
	if occupied.is_empty():
		return
	slots[str(occupied["slot_id"])] = occupied
	child.erase("state_fingerprint")
	child = Facility._seal(child, "state_fingerprint")
	var fc: Dictionary = Facility.capture_read_context()
	var wc: Dictionary = fc["warehouse_context"] as Dictionary
	var saved: Dictionary = Warehouse._catalog_cache.duplicate(true)
	var saved_bytes: PackedByteArray = var_to_bytes(Warehouse._catalog_cache)
	var old_projection: Dictionary = Facility.player_projection_with_context(child, viewer, fc)
	var original_fixture_report: Dictionary = OriginalFacility.validation_report(child)
	var frozen_fixture_report: Dictionary = Facility.validation_report_with_context(child, fc)
	_expect(not old_projection.is_empty() and bool(original_fixture_report.get("valid", false)), "closed Warehouse fixture validates with actual catalog")
	_expect(original_fixture_report == frozen_fixture_report, "closed Warehouse fixture native/frozen complete first verdict exact")
	_observed.append({"section": "warehouse_closed_fixture", "slot_original_report": OriginalFacility.slot_validation_report(occupied), "state_original_report": original_fixture_report, "state_frozen_report": frozen_fixture_report, "state_bytes": var_to_bytes(child).size(), "projection_bytes": var_to_bytes(old_projection).size()})
	var changed_catalog: Dictionary = saved.duplicate(true)
	var profile: Dictionary = (changed_catalog["rank_profiles"] as Dictionary)["1"] as Dictionary
	profile["capacity"] = int(profile["capacity"]) + 1
	Warehouse._catalog_cache = changed_catalog
	var changed_fc: Dictionary = Facility.capture_read_context()
	var changed_wc: Dictionary = changed_fc["warehouse_context"] as Dictionary
	var actual_original: Dictionary = OriginalFacility.validation_report(child)
	var frozen_changed: Dictionary = Facility.validation_report_with_context(child, changed_fc)
	var old_frozen: Dictionary = Facility.validation_report_with_context(child, fc)
	var retained_projection: Dictionary = Facility.player_projection_with_context(child, viewer, fc)
	var original_slot: String = Warehouse.slot_runtime_error(occupied)
	var frozen_slot: String = Warehouse.slot_runtime_error_with_context(occupied, changed_wc)
	Warehouse._catalog_cache = saved
	_expect(var_to_bytes(Warehouse._catalog_cache) == saved_bytes, "real live catalog restored exact bytes")
	_expect(var_to_bytes(wc["catalog"]) == saved_bytes, "old event retained complete immutable actual catalog")
	_expect(var_to_bytes(changed_wc["catalog"]) != var_to_bytes(wc["catalog"]), "new event captures actual in-place catalog change")
	_expect(actual_original == frozen_changed and not bool(frozen_changed.get("valid", true)), "changed captured catalog preserves original whole-validator first reject")
	_expect(original_slot == frozen_slot and original_slot.begins_with("warehouse_runtime_field_mismatch:"), "Warehouse first mismatching field identity preserved")
	_expect(bool(old_frozen.get("valid", false)) and var_to_bytes(retained_projection) == var_to_bytes(old_projection), "prior event pure result independent of later live cache mutation")
	var rebuilt: Dictionary = occupied.duplicate(true)
	var facts: Dictionary = Warehouse.runtime_facts_with_context(1, "dark", changed_wc)
	for field: Variant in facts.keys():
		if field != "solar_efficiency_multiplier":
			rebuilt[field] = facts[field]
	_expect(Warehouse.slot_runtime_error_with_context(rebuilt, changed_wc).is_empty() and not Warehouse.slot_runtime_error_with_context(rebuilt, wc).is_empty(), "supplied full catalog drives computation instead of live/static cache")
	var hostile: Dictionary = saved.duplicate(true)
	var node: Node = Node.new()
	hostile["unsupported_object"] = node
	Warehouse._catalog_cache = hostile
	var impossible_capture: Dictionary = Warehouse.capture_read_context()
	Warehouse._catalog_cache = saved
	node.free()
	_expect(impossible_capture.is_empty(), "non-data actual dependency fails capture for original synchronous fallback")
	_expect(var_to_bytes(Warehouse._catalog_cache) == saved_bytes, "unsupported dependency probe restores live catalog")

func _thread_pause_and_exit(capsule: Dictionary, viewer: String, authority_before: PackedByteArray) -> void:
	var thread: Thread = Thread.new()
	var packet: PackedByteArray = var_to_bytes(capsule)
	var expected: Dictionary = _worker_read(packet, viewer)
	var began: int = Time.get_ticks_usec()
	_expect(thread.start(_worker_read.bind(packet.duplicate(), viewer)) == OK, "pure worker starts from complete admitted packet")
	while thread.is_alive() and Time.get_ticks_usec() < _deadline:
		await process_frame
	var finished: bool = not thread.is_alive()
	var returned: Variant = thread.wait_to_finish()
	_expect(finished and returned is Dictionary and var_to_bytes(returned) == var_to_bytes(expected), "actual pure threaded output exact same input/context completed DTO bytes")
	_expect(_authority_bytes() == authority_before and int(_kernel.call("current_tick")) == 0, "paused Main thread drain advances no tick/clock/RNG/authority")
	var exit_thread: Thread = Thread.new()
	_expect(exit_thread.start(_worker_read.bind(packet.duplicate(), viewer)) == OK, "second pure exit job starts")
	var shutdown: Variant = exit_thread.wait_to_finish()
	_expect(shutdown is Dictionary and var_to_bytes(shutdown) == var_to_bytes(expected), "orderly exit joins one pure job without dropping its result")
	_expect(not exit_thread.is_alive(), "shutdown retains no active thread")
	_observed.append({"section": "pure_thread_pause_exit_component", "elapsed_usec": Time.get_ticks_usec() - began, "packet_bytes": packet.size(), "expected_bytes": var_to_bytes(expected).size(), "authority_tick": int(_kernel.call("current_tick")), "scope": "component_only_not_natural_debt_acceptance"})

static func _worker_read(packet: PackedByteArray, viewer: String) -> Dictionary:
	var decoded: Variant = bytes_to_var(packet)
	if not (decoded is Dictionary) or not Frozen.is_detachable_data(decoded):
		return {}
	var input: Dictionary = decoded as Dictionary
	var ac: Dictionary = Frozen.detached_read_only(input.get("asset_context", {}) as Dictionary)
	var pc: Dictionary = Frozen.detached_read_only(input.get("public_context", {}) as Dictionary)
	var asset: Dictionary = input.get("asset_state", {}) as Dictionary
	var outer: Dictionary = input.get("public_action_batch_state", {}) as Dictionary
	return {
		"asset": Asset.asset_batch_player_projection_with_context(asset, viewer, ac),
		"asset_verdict": Asset.validation_report_with_context(asset, ac),
		"skill": Asset.monster_skill_available_asset_view_with_context(asset, viewer, ac),
		"queue": Public.player_queue_read_model_with_context(outer, viewer, pc),
		"full": Public.player_projection_with_context(outer, viewer, pc),
		"public": Public.public_projection_with_context(outer, pc),
		"public_verdict": Public.validation_report_with_context(outer, pc),
	}

func _authority_bytes() -> PackedByteArray:
	var track: Object = _owner.get("_track_core") as Object
	return var_to_bytes({
		"assets": _owner.get("_asset_state"), "facilities": _owner.get("_facility_state"),
		"balances": _owner.get("_asset_balances"), "queues": _owner.get("_queued_by_player"),
		"locks": _owner.get("_locked_by_player"), "history": _owner.get("_public_history"),
		"clock": _owner.get("_clock_msec"), "batch": _owner.get("_batch_number"),
		"track_state": track.get("_state"), "track_rng_debug": track.call("debug_snapshot_v074"),
		"kernel_tick": int(_kernel.call("current_tick")),
	})

func _write_capsule(capsule: Dictionary, players: Array) -> void:
	var path: String = OS.get_environment("V076_NATIVE_READ_CAPSULE_OUTPUT")
	if path.is_empty():
		path = "E:/SpaceSyndicateData/development/20261001/pure-asset-facility-context/component-capsules.bin"
	if not path.to_lower().begins_with("e:/spacesyndicatedata/"):
		_expect(false, "capsule evidence output must remain under authorized E storage")
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "actual Owner capsule evidence output opens")
	if file == null:
		return
	file.store_var({
		"evidence_class": "CAPTURED_ACTUAL_MAIN_NATIVE_READ_INPUTS_NOT_NATURAL_EVENT_PERFORMANCE",
		"capture_boundary": "actual_main_genesis_before_any_kernel_tick",
		"owner_source_sha256": FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd"),
		"native_asset_source_sha256": FileAccess.get_sha256("res://scripts/v07_semantic/v07_asset_batch_core.gd"),
		"native_public_source_sha256": FileAccess.get_sha256("res://scripts/v075/runtime/v075_public_action_batch_core.gd"),
		"viewers": players, "capsules": [capsule],
	}, false)
	file.close()
	_observed.append({"section": "actual_owner_capsule", "path": path, "sha256": FileAccess.get_sha256(path), "evidence_class": "actual_main_genesis_component_only"})

static func _has_key_recursive(value: Variant, wanted: String) -> bool:
	if value is Dictionary:
		if (value as Dictionary).has(wanted):
			return true
		for child: Variant in (value as Dictionary).values():
			if _has_key_recursive(child, wanted):
				return true
	elif value is Array:
		for child: Variant in value as Array:
			if _has_key_recursive(child, wanted):
				return true
	return false

static func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", _saved_worker_environment)
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused: int in range(4):
		await process_frame
	print("V076_PURE_ASSET_FACILITY_CONTEXT|%s" % JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks,
		"failures": _failures, "observed": _observed, "performance_acceptance": false,
		"component_scope": "native_complete_input_context_first_reject_privacy_thread_pause_exit",
	}))
	quit(0 if _failures.is_empty() else 1)
