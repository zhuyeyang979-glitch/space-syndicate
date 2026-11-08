extends SceneTree

const RUNTIME_BRIDGE_SCRIPT := preload(
	"res://addons/funplay_mcp/runtime/funplay_mcp_runtime_bridge.gd"
)
const CORE_TOOLS_SCRIPT := preload(
	"res://addons/funplay_mcp/core/funplay_core_tools.gd"
)

var _failure_count: int = 0
var _check_count: int = 0


func _init() -> void:
	call_deferred("_run_contract")


func _run_contract() -> void:
	_test_empty_and_ready_witness()
	_test_contiguous_cursor()
	_test_overflow_is_fail_closed()
	_test_cursor_validation()
	_test_stream_restart_is_detected()
	_test_legacy_snapshot_is_unproven()
	_test_client_truncation_is_unproven()
	await _test_scene_tree_freshness_contract()
	if _failure_count == 0:
		print("FUNPLAY_MCP_RUNTIME_EVENT_CURSOR_CONTRACT|status=PASS|checks=%d" % _check_count)
		quit(0)
		return
	print(
		"FUNPLAY_MCP_RUNTIME_EVENT_CURSOR_CONTRACT|status=FAIL|failures=%d" %
		_failure_count
	)
	quit(1)


func _test_empty_and_ready_witness() -> void:
	var bridge = _new_bridge()
	var stream_id := _stream_id(bridge)
	var empty := _snapshot(bridge, stream_id, 0)
	_expect(bool(empty.get("event_sequence_complete", false)), "zero-event cursor is complete")
	_expect(int(empty.get("source_event_count", -1)) == 0, "zero-event source count")
	bridge.call("_add_runtime_event", "ready", "Runtime bridge ready.", {})
	var ready := _snapshot(bridge, stream_id, 0)
	_expect(bool(ready.get("success", false)), "ready cursor succeeds")
	_expect(int(ready.get("event_sequence_first", -1)) == 1, "ready sequence starts at one")
	_expect(str((ready.get("events", []) as Array)[0].get("stream_id", "")) == stream_id, "ready carries stream id")
	_expect(str((ready.get("events", []) as Array)[0].get("kind", "")) == "ready", "ready witness is retained")
	bridge.free()


func _test_contiguous_cursor() -> void:
	var bridge = _new_bridge()
	var stream_id := _stream_id(bridge)
	for index in range(5):
		bridge.call("_add_runtime_event", "fixture", "event-%d" % index, {"index": index})
	var first := _snapshot(bridge, stream_id, 0)
	_expect(bool(first.get("event_sequence_complete", false)), "initial cursor is contiguous")
	var next := _snapshot(bridge, stream_id, 3)
	_expect(bool(next.get("success", false)), "incremental cursor succeeds")
	_expect(int(next.get("source_event_count", -1)) == 2, "incremental cursor returns only new events")
	_expect(int(next.get("event_sequence_first", -1)) == 4, "incremental cursor starts after cursor")
	_expect(int(next.get("event_sequence_last", -1)) == 5, "incremental cursor ends at newest event")
	_expect(int(next.get("event_sequence_gap_count", -1)) == 0, "incremental cursor has no gap")
	bridge.free()


func _test_overflow_is_fail_closed() -> void:
	var bridge = _new_bridge()
	var stream_id := _stream_id(bridge)
	for index in range(101):
		bridge.call("_add_runtime_event", "fixture", "event-%d" % index, {})
	var overflow := _snapshot(bridge, stream_id, 0)
	_expect(not bool(overflow.get("success", true)), "overflow cursor fails closed")
	_expect(str(overflow.get("error_code", "")) == "RUNTIME_EVENT_EVENTS_DROPPED", "overflow error code")
	_expect(int(overflow.get("event_sequence_gap_count", -1)) == 1, "overflow reports one dropped sequence")
	_expect(bool(overflow.get("event_window_saturated", false)), "overflow reports saturated ring")
	_expect(bool(overflow.get("event_window_overflowed", false)), "overflow reports eviction")
	_expect(int(overflow.get("buffered_event_count", -1)) == 100, "overflow retains only ring capacity")
	var recovered := _snapshot(bridge, stream_id, 1)
	_expect(bool(recovered.get("success", false)), "cursor at oldest retained boundary succeeds")
	_expect(int(recovered.get("event_sequence_first", -1)) == 2, "retained boundary starts at sequence two")
	bridge.free()


func _test_cursor_validation() -> void:
	var bridge = _new_bridge()
	var stream_id := _stream_id(bridge)
	bridge.call("_add_runtime_event", "fixture", "event", {})
	var missing_stream := bridge.call("_runtime_event_snapshot", {"since_sequence": 0}) as Dictionary
	_expect(str(missing_stream.get("error_code", "")) == "RUNTIME_EVENT_STREAM_ID_REQUIRED", "cursor requires stream id")
	var negative := bridge.call("_runtime_event_snapshot", {"stream_id": stream_id, "since_sequence": -1}) as Dictionary
	_expect(str(negative.get("error_code", "")) == "RUNTIME_EVENT_CURSOR_INVALID", "negative cursor rejected")
	var ahead := bridge.call("_runtime_event_snapshot", {"stream_id": stream_id, "since_sequence": 2}) as Dictionary
	_expect(str(ahead.get("error_code", "")) == "RUNTIME_EVENT_CURSOR_AHEAD", "future cursor rejected")
	bridge.free()


func _test_stream_restart_is_detected() -> void:
	var first_bridge = _new_bridge()
	var second_bridge = _new_bridge()
	var first_stream := _stream_id(first_bridge)
	var second_stream := _stream_id(second_bridge)
	_expect(first_stream != second_stream, "new bridge receives a new stream id")
	var changed := first_bridge.call(
		"_runtime_event_snapshot",
		{"stream_id": second_stream, "since_sequence": 0}
	) as Dictionary
	_expect(str(changed.get("error_code", "")) == "RUNTIME_EVENT_STREAM_CHANGED", "stale stream rejected")
	first_bridge.free()
	second_bridge.free()


func _test_legacy_snapshot_is_unproven() -> void:
	var bridge = _new_bridge()
	bridge.call("_add_runtime_event", "fixture", "event", {})
	var snapshot := bridge.call("_runtime_event_snapshot", {}) as Dictionary
	_expect(str(snapshot.get("event_sequence_mode", "")) == "snapshot_only", "legacy mode is explicit")
	_expect(not bool(snapshot.get("event_sequence_complete", true)), "legacy snapshot is not complete evidence")
	_expect(str(snapshot.get("continuity_status", "")) == "SNAPSHOT_ONLY", "legacy continuity status")
	bridge.free()


func _test_client_truncation_is_unproven() -> void:
	var core_tools = CORE_TOOLS_SCRIPT.new(null, null)
	var prepared := core_tools.call(
		"_prepare_runtime_event_window",
		{
			"events": [
				{"event_sequence": 1},
				{"event_sequence": 2},
				{"event_sequence": 3},
			],
			"event_sequence_complete": true,
		},
		2
	) as Dictionary
	_expect(int(prepared.get("source_event_count", -1)) == 3, "client window retains source count")
	_expect(int(prepared.get("returned_event_count", -1)) == 2, "client window reports returned count")
	_expect(bool(prepared.get("client_truncated", false)), "client window reports truncation")
	_expect(not bool(prepared.get("event_evidence_complete", true)), "client truncation is unproven")


func _new_bridge():
	var bridge = RUNTIME_BRIDGE_SCRIPT.new()
	bridge.call("_ensure_event_stream_id")
	return bridge


func _stream_id(bridge) -> String:
	var cursor := bridge.call("_runtime_event_cursor_snapshot") as Dictionary
	return str(cursor.get("stream_id", ""))


func _snapshot(bridge, stream_id: String, since_sequence: int) -> Dictionary:
	return bridge.call(
		"_runtime_event_snapshot",
		{"stream_id": stream_id, "since_sequence": since_sequence}
	) as Dictionary


func _expect(condition: bool, label: String) -> void:
	_check_count += 1
	if condition:
		return
	_failure_count += 1
	push_error("FUNPLAY_MCP_RUNTIME_EVENT_CURSOR_CONTRACT|failure=%s" % label)


func _test_scene_tree_freshness_contract() -> void:
	# Isolated contract process only; never a gameplay fixture or Main input.
	var autoload := root.get_node_or_null("FunplayMcpRuntimeBridge")
	if autoload != null:
		autoload.set_process(false)
	var previous_scene := current_scene
	var previous_size := root.size
	var previous_scale := root.content_scale_size
	var original_switch := OS.get_environment("V076_RUNTIME_BRIDGE_REFRESH_COALESCE")
	var original_json_switch := OS.get_environment("V076_RUNTIME_BRIDGE_TREE_JSON_CACHE")
	OS.set_environment("V076_RUNTIME_BRIDGE_REFRESH_COALESCE", "1")
	OS.set_environment("V076_RUNTIME_BRIDGE_TREE_JSON_CACHE", "1")
	var scene := Control.new()
	scene.name = "BridgeRefreshContractScene"
	root.add_child(scene)
	current_scene = scene
	var label := Label.new()
	label.name = "ContractLabel"
	label.text = "太空辛迪加 · 技能 \"光束\"\n路径 C:\\战场\\\t结果"
	scene.add_child(label)
	var bridge = _new_bridge()
	root.add_child(bridge) # Actual ready edge publishes the initial tree.
	bridge.set_process(false)
	var initial := _read_bridge_state()
	var revision := int(initial.get("scene_tree_revision", -1))
	_expect(initial.get("status") == "ready", "ready state is synchronous")
	_expect(revision > 0 and int(initial.get("scene_tree_refreshed_usec", 0)) > 0, "ready tree has freshness evidence")
	_expect(_cached_node(initial, "ContractLabel").get("properties", {}).get("text") == label.text, "ready tree contains current visible text")
	_expect(initial.get("scene_tree_json_cache_enabled") == true, "ready state reports actual JSON cache branch")
	var initial_tree_json: String = bridge.get("_scene_tree_json")
	_expect_json_write_equivalence(bridge, initial, "ready")
	_test_cached_json_values(bridge, initial, label.text)
	label.text = label.text + "\n第二阶段 · 实时文本"
	var extra := Control.new()
	extra.name = "AddedAfterReady"
	scene.add_child(extra)
	scene.name = "BridgeMetadataChanged"
	var request := {"id": "contract.live.query", "command": "query_node",
		"arguments": {"node_path": str(label.get_path()), "properties": ["text"], "include_children": false}}
	_write_contract_command(request)
	bridge.call("_poll_command")
	var command := _read_bridge_state()
	var response: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(bridge.RESPONSE_PATH))
	_expect(response.get("id") == request.id and response.get("success") == true, "response correlation remains synchronous")
	_expect(response.get("result", {}).get("requested_properties", {}).get("text") == label.text, "explicit query reads live text, not cached tree")
	_expect(command.get("last_command_id") == request.id, "command metadata immediately identifies latest command")
	_expect(command.get("current_scene", {}).get("name") == scene.name, "scene metadata is live while diagnostic tree is cached")
	_expect(int(command.get("scene_tree_revision", -1)) == revision, "same-scene command reuses diagnostic tree")
	_expect(_cached_node(command, "ContractLabel").get("properties", {}).get("text") != label.text, "cached tree does not pretend to be live")
	_expect(command.get("scene_tree_refreshed_usec") == initial.get("scene_tree_refreshed_usec"), "cached tree retains its original timestamp")
	_expect(bridge.get("_scene_tree_json") == initial_tree_json, "command reuses original tree JSON text")
	_expect_json_write_equivalence(bridge, command, "command")
	var cursor := command.get("runtime_event_cursor", {}) as Dictionary
	var latest := _snapshot(bridge, str(cursor.get("stream_id", "")), 0)
	_expect(int(latest.get("event_sequence_last", 0)) == 2, "ready and command event sequence remains current")
	bridge.call("_poll_command")
	_expect(int((_snapshot(bridge, _stream_id(bridge), 0)).get("event_sequence_last", 0)) == 2, "same command id does not execute twice")
	bridge.call("_process", 0.5)
	bridge.call("_process", 0.5)
	_expect(int(_read_bridge_state().get("scene_tree_revision", -1)) == revision, "same-frame command and due periodic writes coalesce tree refresh")
	await process_frame
	await process_frame # The signal can resume before the engine increments its frame counter.
	_expect(Engine.get_process_frames() > int(initial.get("scene_tree_process_frame", -1)), "periodic check runs in a later actual process frame")
	bridge.call("_process", 0.49)
	_expect(int(_read_bridge_state().get("scene_tree_revision", -1)) == revision, "tree does not refresh before the half-second boundary")
	bridge.call("_process", 0.01)
	var periodic := _read_bridge_state()
	_expect(int(periodic.get("scene_tree_revision", -1)) == revision + 1, "next-frame half-second boundary refreshes tree")
	_expect(_cached_node(periodic, "ContractLabel").get("properties", {}).get("text") == label.text, "periodic tree catches changed visible text")
	_expect(int(periodic.get("node_count", 0)) == int(initial.get("node_count", 0)) + 1, "periodic count catches added node")
	_expect(int(periodic.get("scene_tree_refreshed_usec", 0)) > int(initial.get("scene_tree_refreshed_usec", 0)), "tree freshness timestamp advances only on refresh")
	_expect(bridge.get("_scene_tree_json") != initial_tree_json, "periodic refresh updates cached JSON text")
	_expect_json_write_equivalence(bridge, periodic, "periodic")
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1280, 800)
	await process_frame
	bridge.call("_write_state", "command")
	var before_resize := _read_bridge_state()
	root.size = Vector2i(1600, 960)
	await process_frame
	bridge.call("_write_state", "command")
	var resized := _read_bridge_state()
	_expect(resized.get("viewport_size") != before_resize.get("viewport_size"), "live metadata tracks real window resize before tree refresh")
	_expect(int(resized.get("scene_tree_revision", -1)) == int(before_resize.get("scene_tree_revision", -2)), "window-only metadata update need not traverse tree")
	_expect_json_write_equivalence(bridge, resized, "resized")
	var replacement := Control.new()
	replacement.name = "ReplacementContractScene"
	root.add_child(replacement)
	current_scene = replacement
	bridge.call("_write_state", "command")
	var switched := _read_bridge_state()
	_expect(switched.get("current_scene", {}).get("name") == replacement.name, "scene change updates live identity")
	_expect(switched.get("scene_tree", {}).get("name") == replacement.name and int(switched.get("node_count", 0)) == 1, "new scene cannot inherit old diagnostic tree/count")
	_expect_json_write_equivalence(bridge, switched, "scene switch")
	current_scene = null
	bridge.call("_write_state", "command")
	var no_scene := _read_bridge_state()
	_expect(no_scene.get("scene_tree") == null and int(no_scene.get("node_count", -1)) == 0, "empty scene writes a JSON null tree and zero count")
	_expect_json_write_equivalence(bridge, no_scene, "empty scene")
	label.text = "final exit visible text"
	current_scene = scene
	bridge.call("_write_state", "command")
	var before_exit := _read_bridge_state()
	label.text = "实际退出 · 最新文本 \"结算\"\n完成\\恢复"
	var exit_budget := {"remaining": RUNTIME_BRIDGE_SCRIPT.MAX_TREE_NODES, "truncated": false}
	var expected_exit_tree: Variant = JSON.parse_string(JSON.stringify(bridge.call("_serialize_node_tree", scene, 0, exit_budget)))
	bridge.free() # Actual _exit_tree, not a direct _write_state imitation.
	var exited := _read_bridge_state()
	_expect(exited.get("status") == "exit", "actual exit publishes final state synchronously")
	_expect(int(exited.get("scene_tree_revision", -1)) == int(before_exit.get("scene_tree_revision", -2)) + 1, "exit forces refresh even in same frame")
	_expect(_cached_node(exited, "ContractLabel").get("properties", {}).get("text") == label.text, "exit publishes latest visible text")
	_expect(exited.get("scene_tree") == expected_exit_tree, "actual exit JSON tree equals a fresh direct serialization")
	_expect(int(exited.get("runtime_event_cursor", {}).get("buffered_last_event_sequence", -1)) == 3, "exit retains final event cursor")
	OS.set_environment("V076_RUNTIME_BRIDGE_REFRESH_COALESCE", "0")
	OS.set_environment("V076_RUNTIME_BRIDGE_TREE_JSON_CACHE", "0")
	var legacy = _new_bridge()
	root.add_child(legacy)
	legacy.set_process(false)
	var old_revision := int(_read_bridge_state().get("scene_tree_revision", -1))
	label.text = "legacy command freshness"
	legacy.call("_write_state", "command")
	var legacy_state := _read_bridge_state()
	_expect(legacy_state.get("scene_tree_coalescing_enabled") == false, "comparison flag genuinely selects legacy branch")
	_expect(legacy_state.get("scene_tree_json_cache_enabled") == false, "comparison flag genuinely selects ordinary JSON serialization")
	_expect_json_write_equivalence(legacy, legacy_state, "uncached JSON")
	_expect(int(legacy_state.get("scene_tree_revision", -1)) == old_revision + 1 and _cached_node(legacy_state, "ContractLabel").get("properties", {}).get("text") == label.text, "legacy branch retains per-command full refresh")
	legacy.free()
	OS.set_environment("V076_RUNTIME_BRIDGE_REFRESH_COALESCE", original_switch)
	OS.set_environment("V076_RUNTIME_BRIDGE_TREE_JSON_CACHE", original_json_switch)
	current_scene = previous_scene
	scene.free()
	replacement.free()
	root.content_scale_size = previous_scale
	root.size = previous_size


func _expect_json_write_equivalence(bridge: Node, state: Dictionary, context: String) -> void:
	var expected: Dictionary = state.duplicate(true)
	expected["scene_tree"] = bridge.get("_scene_tree_cache")
	var reference: Variant = JSON.parse_string(JSON.stringify(expected, "\t"))
	var cached: Variant = JSON.parse_string(str(bridge.call("_serialize_state_for_write", expected)))
	_expect(reference is Dictionary and cached == reference, context + " cached and ordinary JSON parse identically")
	_expect(state == reference, context + " immediate disk state equals complete reference")


func _test_cached_json_values(bridge: Node, state: Dictionary, text: String) -> void:
	var values: Dictionary = state.duplicate(true)
	values["contract_text"] = text
	values["contract_values"] = [true, false, null, -3, 1.25, {"name": text}]
	var original: Dictionary = values.duplicate(true)
	var reference: Variant = JSON.parse_string(JSON.stringify(values, "\t"))
	var cached: Variant = JSON.parse_string(str(bridge.call("_serialize_state_for_write", values)))
	bridge.set("_scene_tree_json_cache_enabled", false)
	var uncached: Variant = JSON.parse_string(str(bridge.call("_serialize_state_for_write", values)))
	bridge.set("_scene_tree_json_cache_enabled", true)
	_expect(cached == reference and uncached == reference, "cache branches preserve complete parsed state and scalar types")
	_expect(cached is Dictionary and cached.get("contract_text") == text, "Chinese quotes newline backslash and tab survive JSON cache")
	_expect(values == original, "JSON cache writer does not mutate its input or cached tree")


func _read_bridge_state() -> Dictionary:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUNTIME_BRIDGE_SCRIPT.STATE_PATH))
	return value as Dictionary if value is Dictionary else {}


func _write_contract_command(request: Dictionary) -> void:
	var file := FileAccess.open(RUNTIME_BRIDGE_SCRIPT.COMMAND_PATH, FileAccess.WRITE)
	_expect(file != null, "isolated command file is writable")
	if file != null:
		file.store_string(JSON.stringify(request))
		file.close()


func _cached_node(state: Dictionary, name: String) -> Dictionary:
	return _tree_named_node(state.get("scene_tree"), name)


func _tree_named_node(value: Variant, name: String) -> Dictionary:
	if not value is Dictionary:
		return {}
	if value.get("name") == name:
		return value
	for child: Variant in value.get("children", []):
		var found := _tree_named_node(child, name)
		if not found.is_empty():
			return found
	return {}
