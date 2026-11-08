extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Track := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const SharedTrack := preload("res://scripts/v074/track/v074_shared_sushi_track_core.gd")
const Original := preload("res://tests/fixtures/v076_shared_track_prepare_reference_72fc.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")

var _main: Node
var _flow: Node
var _owner: Node
var _native: RefCounted
var _reference: RefCounted
var _checks: int = 0
var _failures: Array[String] = []
var _report: Dictionary = {}
var _saved_env: String = ""

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_saved_env = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "1")
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	_flow = _main.get_node_or_null("V075RuntimeComposition")
	_expect(_flow != null, "actual Main Flow exists")
	if _flow == null:
		await _finish()
		return
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	var started: Dictionary = _intent("new_game.start", {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_expect(bool(started.get("accepted", false)), "typed ordinary eight-player new game accepted")
	_owner = _flow.get_node_or_null("V075RuntimeOwner")
	if not bool(started.get("accepted", false)) or _owner == null:
		await _finish()
		return
	_native = _owner.get("_track_core") as RefCounted
	_expect(_native != null and _native.has_method("_v076_issue_prepare_read_scope"), "actual bound native Track candidate exists")
	if _native == null or not _native.has_method("_v076_issue_prepare_read_scope"):
		await _finish()
		return
	_reference = Original.new()
	_report["source_binding"] = {}
	for path: String in ["res://scripts/v07_semantic/v07_unified_card_track_core.gd", "res://scripts/v074/track/v074_shared_sushi_track_core.gd", "res://tests/fixtures/v076_native_track_prepare_reference_72fc.gd", "res://tests/fixtures/v076_shared_track_prepare_reference_72fc.gd", "res://scripts/v075/cards/v075_card_definition_registry.gd", "res://scripts/v074/facility/v074_card_definition_registry.gd", "res://scripts/v07_semantic/v072_card_definition_registry.gd", "res://scripts/v074/facility/v074_facility_type_registry.gd"]:
		(_report["source_binding"] as Dictionary)[path] = FileAccess.get_sha256(path)
	var initial_state: Dictionary = (_native.get("_state") as Dictionary).duplicate(true)
	_reference.set("_state", initial_state.duplicate(true))
	var before_authority: PackedByteArray = _authority_bytes()
	var local: String = str(_owner.call("local_player_id"))
	var samples: Array[Dictionary] = _actual_intents()
	_expect(samples.size() >= 2, "actual roster provides multiple current authoritative source intents")
	if samples.is_empty():
		await _finish()
		return
	var original_total: int = 0
	var candidate_total: int = 0
	for sample: Dictionary in samples:
		var cases: Array[Dictionary] = _intent_cases(sample["intent"] as Dictionary)
		for index: int in range(cases.size()):
			var start_reference: int = Time.get_ticks_usec()
			var reference: Dictionary = _reference.call("prepare_visible_acquisition_v1", cases[index]) as Dictionary
			original_total += Time.get_ticks_usec() - start_reference
			var start_candidate: int = Time.get_ticks_usec()
			var candidate: Dictionary = _native.call("prepare_visible_acquisition_v1", cases[index]) as Dictionary
			candidate_total += Time.get_ticks_usec() - start_candidate
			_expect(var_to_bytes(candidate) == var_to_bytes(reference), "full authoritative prepare DTO and first reject identical seat %d case %d" % [int(sample["seat"]), index])
			_expect((_native.get("_v076_prepare_read_record") as Dictionary).is_empty(), "every early reject and success clears its scope")
	_report["paired_prepare"] = {"sample_count": samples.size(), "original_total_usec": original_total, "candidate_total_usec": candidate_total}
	_expect(_authority_bytes() == before_authority, "paired actual native read calls leave all authority bytes unchanged")
	var first_intent: Dictionary = samples[0]["intent"] as Dictionary
	# A detached Native fixture carries the exact actual Main typed state; it
	# never participates in Main/Flow or owns gameplay. Invalid edits below are
	# synthetic same-revision/rollback/alias probes, separate from actual evidence.
	_report["actual_native_script"] = (_native.get_script() as Script).resource_path
	_report["actual_native_scope_enabled"] = _native.get("_v076_prepare_read_scope_enabled")
	_expect((_native.get_script() as Script).resource_path == "res://scripts/v074/track/v074_shared_sushi_track_core.gd", "actual Main uses original shared-scroll subclass validation")
	var fixture: RefCounted = SharedTrack.new()
	fixture.set("_state", initial_state.duplicate(true))
	var outer: Dictionary = fixture.call("_v076_issue_prepare_read_scope") as Dictionary
	_expect(not outer.is_empty(), "actual complete state/const closure can issue a fresh validated scope")
	if not outer.is_empty():
		_expect(Frozen.is_frozen_data(outer.get("snapshot")) and Frozen.is_frozen_data(outer.get("constant_context")), "entire state and actual const context recursively readonly")
		_expect(bool(fixture.call("_v076_prepare_scope_matches", outer)), "fresh complete native witness matches")
		var nested: Dictionary = fixture.call("prepare_visible_acquisition_v1", first_intent) as Dictionary
		_expect(bool(nested.get("accepted", false)), "nested original prepare remains accepted")
		_expect(is_same(fixture.get("_v076_prepare_read_record"), outer), "nested wrapper restores exact prior issued record")
		var alias: Dictionary = fixture.get("_state") as Dictionary
		var old_revision: int = int(alias["revision"])
		var saved: Dictionary = alias.duplicate(true)
		alias["unknown_same_revision_scope_field"] = true
		_expect(int(alias["revision"]) == old_revision and not bool(fixture.call("_v076_prepare_scope_matches", outer)), "same-revision unknown field invalidates complete typed witness")
		_expect(not (outer["snapshot"] as Dictionary).has("unknown_same_revision_scope_field"), "mutable source alias cannot alter frozen captured input")
		_compare_fixture(fixture, alias, first_intent, "same-revision unknown field first reject")
		fixture.set("_state", saved.duplicate(true))
		_expect(not bool(fixture.call("_v076_prepare_scope_matches", outer)), "rollback to equal content with replaced authority identity invalidates old scope")
		_compare_fixture(fixture, saved, first_intent, "restored complete native source full proposal")
		var typed_damage: Dictionary = saved.duplicate(true)
		var typed_track: Dictionary = typed_damage["track_state"] as Dictionary
		typed_track["capacity"] = float(typed_track["capacity"])
		_compare_fixture(fixture, typed_damage, first_intent, "same-revision INT to FLOAT type mismatch first reject")
		var alias_damage: Dictionary = saved.duplicate(true)
		((alias_damage["track_state"] as Dictionary)["items"] as Array)[0]["level"] = 0
		_compare_fixture(fixture, alias_damage, first_intent, "nested source alias cost/metadata validation first reject")
		var metadata_damage: Dictionary = saved.duplicate(true)
		var object_typed_stances: Dictionary[String, Object] = {}
		(metadata_damage["color_cycle_state"] as Dictionary)["pending_stances"] = object_typed_stances
		fixture.set("_state", metadata_damage.duplicate(true))
		_expect(not Frozen.is_detachable_data(metadata_damage) and (fixture.call("_v076_issue_prepare_read_scope") as Dictionary).is_empty(), "empty Object-typed metadata fails scope capture closed")
		_compare_fixture(fixture, metadata_damage, first_intent, "Object-typed empty container retains original full prepare first reject")
		fixture.set("_state", saved.duplicate(true))
	fixture.set("_v076_prepare_read_record", {})
	_reference.set("_state", initial_state.duplicate(true))
	var expected: Dictionary = _reference.call("prepare_visible_acquisition_v1", first_intent) as Dictionary
	for forged: Dictionary in [{"snapshot": initial_state.duplicate(true)}, Frozen.detached_read_only({"snapshot": initial_state})]:
		_expect(not bool(fixture.call("_v076_prepare_scope_matches", forged)), "mutable or readonly unissued DTO cannot bypass full native validation")
		var fallback: Dictionary = fixture.call("_v076_prepare_visible_acquisition_body", first_intent, forged) as Dictionary
		_expect(var_to_bytes(fallback) == var_to_bytes(expected), "unissued context falls back to original full authoritative prepare DTO")
	# The real mutable legacy Catalog cache is outside this validator/read graph.
	# Its original exact value is restored synchronously before any frame yields.
	var actual_shared_script: Script = fixture.get_script() as Script
	var actual_native_script: Script = actual_shared_script.get_base_script()
	var native_constants: Dictionary = actual_native_script.get_script_constant_map()
	var catalog: Resource = native_constants["CARD_RUNTIME_CATALOG_V06"] as Resource
	var old_catalog: Dictionary = (catalog.get("_catalog_cache") as Dictionary).duplicate(true)
	var old_index: Dictionary = (catalog.get("_card_index") as Dictionary).duplicate(true)
	var catalog_alias: Dictionary = catalog.get("_catalog_cache") as Dictionary
	var index_alias: Dictionary = catalog.get("_card_index") as Dictionary
	catalog_alias["typed_probe"] = 1.0
	index_alias["typed_probe"] = 7
	var outside_reference: Dictionary = _reference.call("prepare_visible_acquisition_v1", first_intent) as Dictionary
	var outside_candidate: Dictionary = _native.call("prepare_visible_acquisition_v1", first_intent) as Dictionary
	_expect(var_to_bytes(outside_candidate) == var_to_bytes(outside_reference) and var_to_bytes(outside_candidate) == var_to_bytes(expected), "mutated legacy cache is demonstrably outside active prepare validation closure")
	catalog_alias.clear()
	catalog_alias.merge(old_catalog, true)
	index_alias.clear()
	index_alias.merge(old_index, true)
	_expect(_authority_bytes() == before_authority, "invalid/alias/context/cache probes preserve actual Main authority")
	# Real typed local acquisition goes through unchanged port/participants/fees.
	var local_sample: Dictionary = {}
	for sample: Dictionary in samples:
		if sample["actor"] == local:
			local_sample = sample
			break
	_expect(not local_sample.is_empty(), "actual local source available for typed authoritative acquisition")
	if not local_sample.is_empty():
		var committed: Dictionary = _intent("track.acquire", {"source_instance_id": local_sample["source_id"]})
		_expect(bool(committed.get("accepted", false)), "original typed acquisition commits with original fees and participants")
		var current_state: Dictionary = (_native.get("_state") as Dictionary).duplicate(true)
		_reference.set("_state", current_state.duplicate(true))
		var stale_intent: Dictionary = local_sample["intent"] as Dictionary
		var actual_stale: Dictionary = _native.call("prepare_visible_acquisition_v1", stale_intent) as Dictionary
		var original_stale: Dictionary = _reference.call("prepare_visible_acquisition_v1", stale_intent) as Dictionary
		var another_stale: Dictionary = _reseal_intent(stale_intent, {"request_id": "request.scope.stale.after_commit", "intent_id": "request.scope.stale.after_commit"})
		var actual_other_stale: Dictionary = _native.call("prepare_visible_acquisition_v1", another_stale) as Dictionary
		var original_other_stale: Dictionary = _reference.call("prepare_visible_acquisition_v1", another_stale) as Dictionary
		_report["post_commit_rejection_comparisons"] = {"consumed_request": {"actual": actual_stale, "original": original_stale}, "separate_stale_source": {"actual": actual_other_stale, "original": original_other_stale}, "shared_vacancy_count": int((current_state["track_state"] as Dictionary)["capacity"]) - ((current_state["track_state"] as Dictionary)["items"] as Array).size()}
		_expect(var_to_bytes(actual_stale) == var_to_bytes(original_stale) and not bool(actual_stale.get("accepted", false)), "fresh prepare after actual commit preserves consumed request/one-use first rejection")
		_expect(var_to_bytes(actual_other_stale) == var_to_bytes(original_other_stale), "separate stale source request after participant commit matches original exact rejection")
	_expect((_native.get("_v076_prepare_read_record") as Dictionary).is_empty(), "exit retains no prepare read scope")
	_report["native_leaf_counters"] = _native.call("acquisition_operation_performance_snapshot")
	_expect(int(((_report["native_leaf_counters"] as Dictionary)["track_acquire_prepare_scope_reuse"] as Dictionary)["count"]) > 0, "candidate actually exercised fresh scope reuse")
	_intent("ui.pacing.set", {"multiplier": 0})
	var before_drain: PackedByteArray = _authority_bytes()
	var deadline: int = Time.get_ticks_msec() + 30000
	while bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) and Time.get_ticks_msec() < deadline:
		_flow.call("_process", 0.0)
		await process_frame
	_expect(not bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)), "original full publication FIFO drains")
	_expect(_authority_bytes() == before_drain, "paused display drain preserves complete committed authority")
	await _finish()

func _actual_intents() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var players: Array = _owner.call("player_ids") as Array
	var local: String = str(_owner.call("local_player_id"))
	for actor: Variant in players:
		var projection: Dictionary = _native.call("player_projection_v1", str(actor)) as Dictionary
		var facts: Dictionary = projection.get("viewer_private_facts", {}) as Dictionary
		for item: Variant in facts.get("own_segment_items", []) as Array:
			if not item is Dictionary or not bool((item as Dictionary).get("claimable", false)):
				continue
			var source_id: String = str((item as Dictionary).get("instance_id", ""))
			var source: Dictionary = _native.call("visible_source_identity_v1", str(actor), source_id) as Dictionary
			var batch: int = int(_owner.get("_batch_number"))
			var suffix: String = ("%s|%d" % [str(source.get("source_instance_id", "")), int(source.get("source_track_revision", 0))]).sha256_text().left(24)
			var routers: Dictionary = _owner.get("_acquisition_routers") as Dictionary
			var commodity: bool = str((item as Dictionary).get("card_kind", "")) == "commodity_card"
			var inventory: RefCounted = routers["commodity_slot" if commodity else "personal_discard"] as RefCounted
			var cash: RefCounted = routers["cash"] as RefCounted
			var authorization: Dictionary = Track.seal_viewer_segment_authorization_v1({"schema_version": Track.SCHEMA_VERSION, "capability_id": "capability.v073.track.%s.%d.%s" % [str(actor), batch, suffix], "authorization_id": "authorization.v073.track.%s.%d.%s" % [str(actor), batch, suffix], "authorization_authority_id": str(_owner.call("_runtime_track_authorization_authority_id")), "authorized_actor_id": str(actor), "authorized_source_identity_id": str(source.get("source_identity_id", "")), "authorized_source_instance_id": source_id, "authorized_segment_owner_id": str(actor), "source_track_revision": int(source.get("source_track_revision", 0)), "inventory_authority_id": str(inventory.call("acquisition_authority_id_v1")), "cash_authority_id": "authority.none" if commodity else str(cash.call("acquisition_authority_id_v1"))})
			var action: String = Track.ACTION_CLAIM_VISIBLE_COMMODITY if commodity else Track.ACTION_PURCHASE_VISIBLE_NORMAL_CARD
			var request_id: String = "request.track.%s.%d.%s" % [str(actor), batch, source_id.sha256_text().left(12)]
			var native_intent: Dictionary = _native.call("build_visible_acquisition_intent_v1", request_id, str(actor), action, source, authorization) as Dictionary
			_expect(not native_intent.is_empty(), "real current source builds full authoritative acquisition intent")
			result.append({"seat": players.find(actor), "actor": str(actor), "source_id": source_id, "intent": native_intent})
			break
		if result.size() >= 3 and not (result.filter(func(row: Dictionary) -> bool: return row["actor"] == local) as Array).is_empty():
			break
	return result

func _intent_cases(valid: Dictionary) -> Array[Dictionary]:
	var cases: Array[Dictionary] = [valid.duplicate(true), {}]
	var unknown: Dictionary = valid.duplicate(true)
	unknown["unknown_prepare_field"] = 1
	cases.append(unknown)
	cases.append(_reseal_intent(valid, {"source_revision": int(valid["source_revision"]) + 1, "expected_core_revision": int(valid["source_revision"]) + 1}))
	cases.append(_reseal_intent(valid, {"source_core_fingerprint": "ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"}))
	cases.append(_reseal_intent(valid, {"actor_id": 123}))
	cases.append(_reseal_intent(valid, {"actor_id": "player.invalid.scope"}))
	return cases

func _reseal_intent(valid: Dictionary, changes: Dictionary) -> Dictionary:
	var result: Dictionary = valid.duplicate(true)
	for key: Variant in changes:
		result[key] = changes[key]
	result.erase("intent_fingerprint")
	result["intent_fingerprint"] = Track.fingerprint(result)
	return result

func _compare_fixture(fixture: RefCounted, state: Dictionary, intent: Dictionary, label: String) -> void:
	fixture.set("_state", state.duplicate(true))
	_reference.set("_state", state.duplicate(true))
	var actual: Dictionary = fixture.call("prepare_visible_acquisition_v1", intent) as Dictionary
	var original: Dictionary = _reference.call("prepare_visible_acquisition_v1", intent) as Dictionary
	_expect(var_to_bytes(actual) == var_to_bytes(original), label)

func _intent(action: String, payload: Dictionary = {}) -> Dictionary:
	return _flow.call("submit_intent", _flow.call("issue_intent", action, payload)) as Dictionary

func _authority_bytes() -> PackedByteArray:
	var dbg: Dictionary = {}
	for actor: Variant in (_owner.get("_dbg_by_player") as Dictionary).keys():
		dbg[actor] = ((_owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted).call("core_authority_snapshot")
	return var_to_bytes({"track": _native.get("_state"), "asset": _owner.get("_asset_state"), "facility": _owner.get("_facility_state"), "solar": _owner.get("_solar_state"), "queue": _owner.get("_queued_by_player"), "lock": _owner.get("_locked_by_player"), "dbg": dbg, "clock": _owner.get("_clock_msec"), "phase": _owner.get("_phase"), "batch": _owner.get("_batch_number")})

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	_report["schema"] = "V076NativeTrackFreshPrepareScopeComponentV1"
	_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	_report["checks"] = _checks
	_report["failures"] = _failures
	_report["performance_acceptance"] = false
	_report["actual_main_authority_fixture_writes"] = 0
	_report["isolated_reference_and_invalid_native_fixture_writes"] = true
	_report["outside_closure_legacy_catalog_fixture_restored"] = true
	_report["typed_gameplay_commands"] = 1
	var path: String = OS.get_environment("V076_NATIVE_PREPARE_SCOPE_OUTPUT")
	if path.is_empty():
		path = "E:/SpaceSyndicateData/development/20261001/projection-ai-acquire-available/native-track-fresh-scope/component-report.json"
	if path.is_absolute_path() and path.to_lower().begins_with("e:/spacesyndicatedata/"):
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(_report, "\t"))
			file.close()
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", _saved_env)
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused: int in range(4):
		await process_frame
	print("V076_NATIVE_TRACK_FRESH_PREPARE_SCOPE|%s" % JSON.stringify(_report))
	quit(0 if _failures.is_empty() else 1)
