extends RefCounted

# Current Main typed-port startup. This is not pointer or whole-loop acceptance.
const ContextQuery := preload("res://scripts/v075_runtime/game_runtime_context_query.gd")
const FlowPort := preload("res://scripts/v075_runtime/v075_application_flow.gd")
const ScreenPort := preload("res://scripts/ui/v075/v075_sample_game_screen.gd")
const RulesetPort := preload("res://scripts/v075_runtime/v075_ruleset_runtime_owner.gd")
const LoadingPort := preload("res://scripts/ui/v075/v075_new_game_loading_overlay.gd")
const MAIN_PATH := "res://scenes/main.tscn"
const OWNER_PATH := "res://scripts/v075_runtime/v075_runtime_owner.gd"
const PARAMETERS := {
	"player_count": 4, "seed": 900626424, "map_seed": 900626424,
	"region_count": 16, "geography_complexity": "STANDARD",
	"land_ocean_profile": "BALANCED",
}

class ObservationSink:
	extends RefCounted
	var target: Dictionary
	func _init(observations: Dictionary) -> void:
		target = observations
	func on_receipt(receipt: Dictionary) -> void:
		(target["receipts"] as Array).append(receipt.duplicate(true))
	func on_fault(receipt: Dictionary) -> void:
		(target["runtime_faults"] as Array).append(receipt.duplicate(true))
	func on_projection(snapshot: Dictionary) -> void:
		target["projection_count"] = int(target["projection_count"]) + 1
		var roster: Variant = snapshot.get("roster", [])
		target["last_projection"] = {
			"match_id": str(snapshot.get("match_id", "")),
			"ruleset_id": str(snapshot.get("ruleset_id", "")),
			"phase": str(snapshot.get("phase", "")),
			"match_started": snapshot.get("match_started") == true,
			"roster_count": (roster as Array).size() if roster is Array else -1,
			"legal_actions_array": snapshot.get("legal_actions") is Array,
			"unified_track_dictionary": snapshot.get("unified_track") is Dictionary,
		}

static func _report() -> Dictionary:
	return {"status": "FAIL", "checks": 0, "failures": [], "observations": {}}

static func _check(report: Dictionary, condition: bool, message: String) -> bool:
	report["checks"] = int(report["checks"]) + 1
	if not condition:
		(report["failures"] as Array).append(message)
	return condition

static func _merge(report: Dictionary, other: Dictionary) -> void:
	report["checks"] = int(report["checks"]) + int(other["checks"])
	for failure: Variant in other["failures"]:
		(report["failures"] as Array).append(str(failure))

static func start(tree: SceneTree, options: Dictionary = {}) -> Dictionary:
	var session: Dictionary = _report()
	session.merge({
		"main_root": null, "query": null, "flow": null, "screen": null,
		"owner": null, "ruleset": null, "loading": null, "start_receipt": {},
		"_observer": null, "_previous_current_scene": null, "start_intent_id": "",
	})
	var observations: Dictionary = {
		"evidence_class": "CURRENT_V075_TYPED_APPLICATION_START_SMOKE",
		"normal_pointer_input": false, "whole_loop_acceptance": false,
		"positive_save_restore": false, "parameters": PARAMETERS.duplicate(true),
		"receipts": [], "runtime_faults": [], "projection_count": 0,
		"last_projection": {},
	}
	session["observations"] = observations
	if not _check(session, is_instance_valid(tree), "SceneTree exists"):
		return session
	if not _check(session, tree.root != null and not tree.paused,
			"test tree has an active root and is not paused"):
		return session
	for key: Variant in options:
		if not _check(session, key is String and str(key) == "timeout_msec",
				"only timeout_msec is configurable"):
			return session
	var timeout_value: Variant = options.get("timeout_msec", 30000)
	if not _check(session, timeout_value is int, "timeout_msec is an integer"):
		return session
	var timeout_msec: int = int(timeout_value)
	if not _check(session, timeout_msec >= 1000 and timeout_msec <= 60000,
			"timeout_msec is within 1000..60000"):
		return session
	var deadline: int = Time.get_ticks_msec() + timeout_msec
	session["_previous_current_scene"] = tree.current_scene
	var packed: PackedScene = load(MAIN_PATH) as PackedScene
	if not _check(session, packed != null, "actual current Main loads"):
		return session
	var main_root: Node = packed.instantiate()
	session["main_root"] = main_root
	tree.root.add_child(main_root)
	tree.current_scene = main_root
	await tree.process_frame
	var query: ContextQuery = ContextQuery.from_application(main_root)
	var flow: FlowPort = query.runtime_composition() as FlowPort
	var screen: ScreenPort = query.game_screen() as ScreenPort
	var loading: LoadingPort = main_root.get_node_or_null("V075NewGameLoadingOverlay") as LoadingPort
	session["query"] = query
	session["flow"] = flow
	session["screen"] = screen
	session["loading"] = loading
	if not _check(session, is_instance_valid(flow) and is_instance_valid(screen)
			and is_instance_valid(loading), "current typed startup ports exist"):
		return session
	var owner: Node = flow.get_node_or_null("V075RuntimeOwner")
	var ruleset: RulesetPort = flow.get_node_or_null("V075RulesetRuntimeOwner") as RulesetPort
	session["owner"] = owner
	session["ruleset"] = ruleset
	if not _check(session, is_instance_valid(owner) and is_instance_valid(ruleset),
			"actual runtime and ruleset owners exist"):
		return session
	if not _check(session, owner.get_script() != null
			and str(owner.get_script().resource_path) == OWNER_PATH,
			"current Main uses the current production runtime owner"):
		return session
	var bound: bool = false
	while Time.get_ticks_msec() < deadline:
		if not _same_ports(tree, session):
			break
		var debug: Dictionary = flow.debug_snapshot()
		var publication: Dictionary = flow.projection_publication_snapshot()
		observations["binding_probe"] = {
			"composition_ready": debug.get("composition_ready"),
			"publication": publication.duplicate(true),
			"connection_count": screen.application_intent_requested.get_connections().size(),
		}
		bound = debug.get("composition_ready") == true \
			and _publication_drained(publication) \
			and _expected_startup_connections(main_root, screen)
		if bound:
			break
		await tree.process_frame
	if not _check(session, bound, "bootstrap signal and composition become ready"):
		return session
	var before: Dictionary = loading.debug_snapshot()
	if not _check(session, before.get("stage_id") == "idle"
			and int(before.get("begin_count", -1)) == 0,
			"fresh actual loading overlay has not begun another startup"):
		return session
	var sink: ObservationSink = ObservationSink.new(observations)
	session["_observer"] = sink
	flow.receipt_ready.connect(sink.on_receipt)
	flow.runtime_fault_presented.connect(sink.on_fault)
	flow.projection_changed.connect(sink.on_projection)
	var intent: Dictionary = flow.issue_intent("new_game.start", PARAMETERS)
	session["start_intent_id"] = str(intent.get("intent_id", ""))
	if not _check(session, intent.get("schema") == "V075ApplicationIntentV1"
			and not str(session["start_intent_id"]).is_empty()
			and intent.get("parameters") == PARAMETERS,
			"Flow issues the exact current new_game.start request"):
		return session
	# Menu observes presentation; exactly one Bootstrap forwards through loading.
	screen.application_intent_requested.emit(intent)
	var committed: Dictionary = await _wait_until(tree, session, deadline)
	_merge(session, committed)
	observations["startup_barrier"] = committed["observations"]
	if str(committed["status"]) != "PASS":
		return session
	var projection: Dictionary = observations["last_projection"]
	if not _check(session, projection.get("phase") == "submission",
			"fresh actual Main reaches initial submission"):
		return session
	session["status"] = "PASS"
	return session

static func wait_committed(tree: SceneTree, session: Dictionary, timeout_msec: int = 30000) -> Dictionary:
	if timeout_msec < 1 or timeout_msec > 60000:
		var invalid: Dictionary = _report()
		_check(invalid, false, "commit wait timeout must be within 1..60000")
		return invalid
	return await _wait_until(tree, session, Time.get_ticks_msec() + timeout_msec)

static func _same_ports(tree: SceneTree, session: Dictionary) -> bool:
	var main_root: Node = session.get("main_root") as Node
	var query: ContextQuery = session.get("query") as ContextQuery
	var flow: FlowPort = session.get("flow") as FlowPort
	var screen: ScreenPort = session.get("screen") as ScreenPort
	var owner: Node = session.get("owner") as Node
	var ruleset: RulesetPort = session.get("ruleset") as RulesetPort
	var loading: LoadingPort = session.get("loading") as LoadingPort
	if not is_instance_valid(tree) or not is_instance_valid(query):
		return false
	for node: Node in [main_root, flow, screen, owner, ruleset, loading]:
		if not is_instance_valid(node) or not node.is_inside_tree():
			return false
	return tree.current_scene == main_root and main_root.get_tree() == tree \
		and main_root.scene_file_path == MAIN_PATH \
		and query.application_root() == main_root \
		and query.runtime_composition() == flow and query.game_screen() == screen \
		and flow.get_parent() == main_root and screen.get_parent() == main_root \
		and loading.get_parent() == main_root \
		and flow.get_node_or_null("V075RuntimeOwner") == owner \
		and flow.get_node_or_null("V075RulesetRuntimeOwner") == ruleset

static func _expected_startup_connections(main_root: Node, screen: ScreenPort) -> bool:
	var menu: Node = main_root.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	if not is_instance_valid(menu):
		return false
	var connections: Array = screen.application_intent_requested.get_connections()
	if connections.size() != 2:
		return false
	var bootstrap_count: int = 0
	var menu_count: int = 0
	for connection: Dictionary in connections:
		var callback: Callable = connection.get("callable", Callable())
		if callback == Callable(main_root, "_on_application_intent_requested"):
			bootstrap_count += 1
		elif callback == Callable(menu, "handle_application_intent"):
			menu_count += 1
		else:
			return false
	return bootstrap_count == 1 and menu_count == 1

static func _publication_drained(publication: Dictionary) -> bool:
	return publication.get("pending") is bool \
		and publication.get("capture_active") is bool \
		and publication.get("pending_event_count") is int \
		and publication.get("fault_reason") is String \
		and publication["pending"] == false \
		and publication["capture_active"] == false \
		and publication["pending_event_count"] == 0 \
		and publication["fault_reason"] == ""

static func _wait_until(tree: SceneTree, session: Dictionary, deadline: int) -> Dictionary:
	var report: Dictionary = _report()
	var expected_id: String = str(session.get("start_intent_id", ""))
	if not _check(report, not expected_id.is_empty(), "issued startup identity exists"):
		return report
	while Time.get_ticks_msec() < deadline:
		if not _same_ports(tree, session):
			_check(report, false, "actual Main or bound ports changed during commit wait")
			return report
		var query: ContextQuery = session["query"] as ContextQuery
		var flow: FlowPort = session["flow"] as FlowPort
		var loading: LoadingPort = session["loading"] as LoadingPort
		var observations: Dictionary = session["observations"]
		var context: Dictionary = query.snapshot()
		var publication: Dictionary = flow.projection_publication_snapshot()
		var loading_state: Dictionary = loading.debug_snapshot()
		var projection: Dictionary = observations["last_projection"]
		var matching: Array[Dictionary] = []
		for value: Variant in observations["receipts"]:
			var receipt: Dictionary = value as Dictionary
			if receipt.get("schema") == "V075ApplicationReceiptV1" \
					and receipt.get("intent_kind") == "new_game.start" \
					and receipt.get("intent_id") == expected_id:
				matching.append(receipt)
		report["observations"] = {
			"context": context, "publication": publication,
			"loading": loading_state, "last_projection": projection.duplicate(true),
			"matching_start_receipts": matching.size(),
			"receipt_count": (observations["receipts"] as Array).size(),
			"runtime_fault_count": (observations["runtime_faults"] as Array).size(),
		}
		if matching.size() > 1:
			_check(report, false, "startup emitted more than one official receipt")
			return report
		if matching.size() == 1:
			session["start_receipt"] = matching[0].duplicate(true)
			if matching[0].get("accepted") != true:
				_check(report, false, "exact startup intent was rejected")
				return report
		if not (observations["runtime_faults"] as Array).is_empty() \
				or loading_state.get("stage_id") == "failed" \
				or not str(publication.get("fault_reason", "")).is_empty():
			_check(report, false, "runtime, publication or loading reported a fault")
			return report
		var receipt_ok: bool = matching.size() == 1
		var actual_receipt: Dictionary = matching[0] if receipt_ok else {}
		var loading_ok: bool = loading_state.get("intent_id") == expected_id \
			and loading_state.get("stage_id") == "first_playable" \
			and loading_state.get("receipt_accepted") == true \
			and loading_state.get("active") == false \
			and loading_state.get("visible") == false \
			and int(loading_state.get("begin_count", -1)) == 1 \
			and int(loading_state.get("first_playable_count", -1)) == 1 \
			and int(loading_state.get("failure_count", -1)) == 0 \
			and int(loading_state.get("duplicate_begin_rejection_count", -1)) == 0 \
			and not loading.is_loading() and not loading.is_visible_in_tree()
		var projection_ok: bool = projection.get("match_started") == true \
			and projection.get("match_id") == actual_receipt.get("match_id") \
			and not str(projection.get("match_id", "")).is_empty() \
			and int(projection.get("roster_count", -1)) == 4 \
			and projection.get("legal_actions_array") == true \
			and projection.get("unified_track_dictionary") == true
		if receipt_ok and context.get("schema") == "GameRuntimeContextQueryV1" \
				and context.get("ready") == true \
				and context.get("session_state") == "committed" \
				and context.get("ruleset_id") == "v0.7.5" \
				and loading_ok and projection_ok and _publication_drained(publication):
			_check(report, true, "exact official startup receipt is accepted once")
			_check(report, true, "current typed runtime context is committed and ready")
			_check(report, true, "real loading interceptor completed first_playable")
			_check(report, true, "actual committed projection publication is drained")
			report["status"] = "PASS"
			return report
		await tree.process_frame
	(report["observations"] as Dictionary)["deadline_expired"] = true
	_check(report, false, "current Main commit/loading/publication deadline expired")
	return report

static func dispose(tree: SceneTree, session: Dictionary) -> Dictionary:
	var report: Dictionary = _report()
	if not _check(report, is_instance_valid(tree), "dispose has a SceneTree"):
		return report
	var flow: FlowPort = session.get("flow") as FlowPort
	var sink: ObservationSink = session.get("_observer") as ObservationSink
	if is_instance_valid(flow) and is_instance_valid(sink):
		if flow.receipt_ready.is_connected(sink.on_receipt):
			flow.receipt_ready.disconnect(sink.on_receipt)
		if flow.runtime_fault_presented.is_connected(sink.on_fault):
			flow.runtime_fault_presented.disconnect(sink.on_fault)
		if flow.projection_changed.is_connected(sink.on_projection):
			flow.projection_changed.disconnect(sink.on_projection)
	var main_root: Node = session.get("main_root") as Node
	if is_instance_valid(main_root):
		if tree.current_scene == main_root:
			tree.current_scene = null
		main_root.queue_free()
		var deadline: int = Time.get_ticks_msec() + 5000
		while is_instance_valid(main_root) and Time.get_ticks_msec() < deadline:
			await tree.process_frame
	var disposed: bool = not is_instance_valid(main_root)
	_check(report, disposed, "owned actual Main completed normal tree teardown")
	var previous: Node = session.get("_previous_current_scene") as Node
	if disposed and tree.current_scene == null \
			and is_instance_valid(previous) and previous.is_inside_tree():
		tree.current_scene = previous
	session["_observer"] = null
	report["observations"] = {"main_root_freed": disposed}
	report["status"] = "PASS" if (report["failures"] as Array).is_empty() else "FAIL"
	return report
