extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")

var _main: Node
var _flow: Node
var _owner: Node
var _kernel: Node
var _checks: int = 0
var _failures: Array[String] = []
var _report: Dictionary = {}
var _saved_worker_env: String = ""

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_saved_worker_env = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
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
	var start: Dictionary = _intent("new_game.start", {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_expect(bool(start.get("accepted", false)), "typed eight-player sixteen-region ordinary new game accepted")
	_owner = _flow.get_node_or_null("V075RuntimeOwner")
	_kernel = _flow.get_node_or_null("V076DeterministicKernel")
	if not bool(start.get("accepted", false)) or _owner == null or _kernel == null:
		await _finish()
		return
	_expect(_owner.has_method("_v076_ai_available_open_read_scope"), "candidate installed")
	if not _owner.has_method("_v076_ai_available_open_read_scope"):
		await _finish()
		return
	# The fixture pauses Flow. Finish publishing the new game before its first
	# typed action, as the normal input route does.
	var initial_authority := _authority_bytes()
	var ready := await _drain_publication()
	_expect(ready, "initial new-game publication drains before the queue check")
	_expect(_authority_bytes() == initial_authority, "initial publication preserves the new-game authority")
	if not ready:
		await _finish()
		return
	_report["source_binding"] = {}
	for path: String in ["res://scripts/v075_runtime/v075_runtime_owner.gd", "res://scripts/v074_runtime/v074_runtime_owner.gd", "res://scripts/v073_runtime/v073_sample_runtime_owner.gd", "res://scripts/v07_semantic/v07_dbg_deck_core.gd", "res://scripts/v07_semantic/v07_asset_batch_core.gd", "res://scripts/presentation/v076_frozen_native_read_context.gd"]:
		(_report["source_binding"] as Dictionary)[path] = FileAccess.get_sha256(path)
	var players: Array = _owner.call("player_ids") as Array
	var local: String = str(_owner.call("local_player_id"))
	var ai_players: Array[String] = []
	for actor: Variant in players:
		if str(actor) != local:
			ai_players.append(str(actor))
	_expect(ai_players.size() == 7, "actual Main contains seven AI seats")
	var before_authority: PackedByteArray = _authority_bytes()
	var samples: Array[Dictionary] = []
	for actor: String in [ai_players.front(), ai_players.back()]:
		var cases: Array = _plan_cases(actor)
		_owner.set("_v076_ai_available_read_scope_enabled", false)
		var original_started: int = Time.get_ticks_usec()
		var reference: Array[PackedByteArray] = []
		for pending: Variant in cases:
			reference.append(var_to_bytes(_owner.call("_v075_submission_asset_plan", actor, pending)))
		var original_usec: int = Time.get_ticks_usec() - original_started
		_owner.set("_v076_ai_available_read_scope_enabled", true)
		var prior: Dictionary = _owner.call("_v076_ai_available_open_read_scope", actor) as Dictionary
		var candidate_started: int = Time.get_ticks_usec()
		for index: int in range(cases.size()):
			var result: Dictionary = _owner.call("_v075_submission_asset_plan", actor, cases[index]) as Dictionary
			_expect(var_to_bytes(result) == reference[index], "exact full planner DTO parity seat %d case %d" % [players.find(actor), index])
		var candidate_usec: int = Time.get_ticks_usec() - candidate_started
		var issued: Dictionary = _owner.get("_v076_ai_available_read_record") as Dictionary
		_expect(is_same(issued.get("scope"), _owner.get("_v076_ai_available_read_scope")), "capture belongs to private issued scope identity")
		_expect(Frozen.is_frozen_data(issued.get("asset_view")), "complete captured native Asset result recursively readonly")
		_expect(Frozen.is_frozen_data(issued.get("dbg_projection")) and Frozen.is_frozen_data(issued.get("queued_cards")), "complete DBG result and exact first-match card map readonly")
		_owner.call("_v076_ai_available_close_read_scope", prior)
		_expect((_owner.get("_v076_ai_available_read_scope") as Dictionary).is_empty() and (_owner.get("_v076_ai_available_read_record") as Dictionary).is_empty(), "complete scope closes without retained event data")
		samples.append({"seat": players.find(actor), "case_count": cases.size(), "original_full_planner_usec": original_usec, "candidate_same_call_usec": candidate_usec})
		var legal: Array = _owner.call("legal_card_actions", actor) as Array
		var saved_card_cache: Dictionary = (_owner.get("_v075_submission_card_cache") as Dictionary).duplicate(true)
		_owner.set("_v076_ai_available_read_scope_enabled", false)
		var original_options: Array = _owner.call("_auto_available_actions", actor, [], legal) as Array
		_owner.set("_v075_submission_card_cache", saved_card_cache.duplicate(true))
		_owner.set("_v076_ai_available_read_scope_enabled", true)
		var candidate_options: Array = _owner.call("_auto_available_actions", actor, [], legal) as Array
		_expect(var_to_bytes(candidate_options) == var_to_bytes(original_options), "exact complete original available options and ordering preserved")
		_expect((_owner.get("_v076_ai_available_read_scope") as Dictionary).is_empty() and (_owner.get("_v076_ai_available_read_record") as Dictionary).is_empty(), "actual inherited availability closes scope before returning")
	_report["paired_planner_samples"] = samples
	_expect(_authority_bytes() == before_authority, "all paired advisory reads leave complete authority bytes unchanged")
	# Cross-player and nested scope identities must never reuse another actor's
	# private native result. The source is always the real bound native DBG.
	var actor_a: String = ai_players.front()
	var actor_b: String = ai_players.back()
	var cases_b: Array = _plan_cases(actor_b)
	_owner.set("_v076_ai_available_read_scope_enabled", false)
	var reference_b: Dictionary = _owner.call("_v075_submission_asset_plan", actor_b, cases_b[1]) as Dictionary
	_owner.set("_v076_ai_available_read_scope_enabled", true)
	var prior_a: Dictionary = _owner.call("_v076_ai_available_open_read_scope", actor_a) as Dictionary
	_owner.call("_v075_submission_asset_plan", actor_a, _plan_cases(actor_a)[1])
	var cross_b: Dictionary = _owner.call("_v075_submission_asset_plan", actor_b, cases_b[1]) as Dictionary
	_expect(var_to_bytes(cross_b) == var_to_bytes(reference_b), "cross-player call falls back to exact original live reads")
	var prior_b: Dictionary = _owner.call("_v076_ai_available_open_read_scope", actor_b) as Dictionary
	_owner.call("_v075_submission_asset_plan", actor_b, cases_b[1])
	_owner.call("_v076_ai_available_close_read_scope", prior_b)
	_expect(bool(_owner.call("_v076_ai_available_scope_matches", actor_a)), "nested advisory call restores exact outer scope identity")
	_owner.call("_v076_ai_available_close_read_scope", prior_a)
	for supplied: Dictionary in [{"actor_id": actor_b}, Frozen.detached_read_only({"actor_id": actor_b, "asset_view": {"own_available_assets": {"red": 999999}}, "dbg_projection": {"facts": {}}, "queued_cards": {}})]:
		_owner.set("_v076_ai_available_read_scope", supplied)
		_expect(not bool(_owner.call("_v076_ai_available_scope_matches", actor_b)), "supplied mutable or readonly DTO has no private issuance witness")
		var fallback: Dictionary = _owner.call("_v075_submission_asset_plan", actor_b, cases_b[1]) as Dictionary
		_expect(var_to_bytes(fallback) == var_to_bytes(reference_b), "unissued context falls back to exact complete live planner")
	_owner.set("_v076_ai_available_read_scope", {})
	_expect(_authority_bytes() == before_authority, "cross-player/context failure probes leave authority unchanged")
	# Exercise current typed commit after advisory scope teardown. The original
	# live reservation guard remains, and the next scan reads fresh committed DBG.
	var local_legal: Array = _owner.call("legal_card_actions", local) as Array
	var committed: bool = false
	for option: Variant in local_legal:
		if not option is Dictionary or str((option as Dictionary).get("action_domain", "facility")) != "facility":
			continue
		var receipt: Dictionary = _intent("card.queue", {"card_instance_id": str((option as Dictionary).get("card_instance_id", "")), "target_slot_id": str((option as Dictionary).get("target_slot_id", ""))})
		if bool(receipt.get("accepted", false)):
			committed = true
			break
	_expect(committed, "original current typed queue commit accepted after advisory teardown")
	var post_queue: Array = ((_owner.get("_queued_by_player") as Dictionary).get(local, []) as Array).duplicate(true)
	var post_legal: Array = _owner.call("legal_card_actions", local) as Array
	_owner.set("_v076_ai_available_read_scope_enabled", false)
	var post_reference: Array = _owner.call("_auto_available_actions", local, post_queue, post_legal) as Array
	_owner.set("_v076_ai_available_read_scope_enabled", true)
	var post_candidate: Array = _owner.call("_auto_available_actions", local, post_queue, post_legal) as Array
	_expect(var_to_bytes(post_reference) == var_to_bytes(post_candidate), "next actual scan captures fresh post-commit escrow and queue context")
	_expect((_owner.get("_v076_ai_available_read_scope") as Dictionary).is_empty() and (_owner.get("_v076_ai_available_read_record") as Dictionary).is_empty(), "exit has no live advisory scope")
	_report["native_leaf_counters"] = _owner.call("combat_projection_performance_snapshot")
	_intent("ui.pacing.set", {"multiplier": 0})
	var before_drain: PackedByteArray = _authority_bytes()
	_expect(await _drain_publication(), "original full publication FIFO drains")
	_expect(_authority_bytes() == before_drain, "paused publication drain preserves full post-commit authority")
	await _finish()

func _drain_publication() -> bool:
	var deadline: int = Time.get_ticks_msec() + 30000
	while bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) and Time.get_ticks_msec() < deadline:
		_flow.call("_process", 0.0)
		await process_frame
	return not bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false))


func _plan_cases(actor: String) -> Array:
	var projection: Dictionary = _owner.call("_dbg_projection", actor) as Dictionary
	var facts: Dictionary = projection.get("facts", {}) as Dictionary
	var result: Array = [[]]
	var selected: Array[Dictionary] = []
	for card: Variant in facts.get("hand", []) as Array:
		if not card is Dictionary or str((card as Dictionary).get("instance_id", "")).is_empty():
			continue
		var binding: Dictionary = {"action_id": "asset.parity.%d" % selected.size(), "card_instance_id": str((card as Dictionary).get("instance_id", "")), "card_definition_id": str((card as Dictionary).get("definition_id", ""))}
		selected.append(binding)
		result.append([binding.duplicate(true)])
		if selected.size() == 6:
			break
	_expect(not selected.is_empty(), "actual native hand supplies planner cases")
	if not selected.is_empty():
		result.append(selected.duplicate(true))
		result.append([selected[0].duplicate(true), selected[0].duplicate(true)])
		var wrong_identity: Dictionary = selected[0].duplicate(true)
		wrong_identity["card_definition_id"] = "definition.invalid.same_call_parity"
		result.append([wrong_identity])
	result.append([123])
	result.append([{"action_id": "missing.card", "card_instance_id": "card.invalid.same_call_parity", "card_definition_id": "definition.invalid"}])
	return result

func _intent(action: String, payload: Dictionary = {}) -> Dictionary:
	return _flow.call("submit_intent", _flow.call("issue_intent", action, payload)) as Dictionary

func _authority_bytes() -> PackedByteArray:
	var dbg: Dictionary = {}
	for actor: Variant in (_owner.get("_dbg_by_player") as Dictionary).keys():
		dbg[actor] = ((_owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted).call("core_authority_snapshot")
	var track: RefCounted = _owner.get("_track_core") as RefCounted
	return var_to_bytes({"asset": _owner.get("_asset_state"), "facility": _owner.get("_facility_state"), "solar": _owner.get("_solar_state"), "queues": _owner.get("_queued_by_player"), "locks": _owner.get("_locked_by_player"), "track": track.get("_state"), "dbg": dbg, "tick": _kernel.call("current_tick"), "clock": _owner.get("_clock_msec"), "phase": _owner.get("_phase"), "batch": _owner.get("_batch_number"), "map": _owner.get("_map_genesis_receipt")})

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	_report["schema"] = "V076AIAvailableSameCallReadScopeComponentV1"
	_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	_report["checks"] = _checks
	_report["failures"] = _failures
	_report["evidence_class"] = "ACTUAL_MAIN_READ_ONLY_FULL_PLANNER_DTO_PARITY_COMPONENT"
	_report["performance_acceptance"] = false
	_report["natural_frame_acceptance"] = false
	_report["fixture_authority_writes"] = 0
	_report["typed_gameplay_commands"] = 1
	var output_path: String = OS.get_environment("V076_AI_AVAILABLE_SCOPE_OUTPUT")
	if output_path.is_empty():
		output_path = "E:/SpaceSyndicateData/development/20261001/projection-ai-acquire-available/same-call-scope/component-report.json"
	if output_path.is_absolute_path() and output_path.to_lower().begins_with("e:/spacesyndicatedata/"):
		var file: FileAccess = FileAccess.open(output_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(_report, "\t"))
			file.close()
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", _saved_worker_env)
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused: int in range(4):
		await process_frame
	print("V076_AI_AVAILABLE_SAME_CALL_READ_SCOPE|%s" % JSON.stringify(_report))
	quit(0 if _failures.is_empty() else 1)
