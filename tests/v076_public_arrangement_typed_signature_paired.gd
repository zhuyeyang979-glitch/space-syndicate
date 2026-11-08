extends SceneTree

# Component diagnosis only: ONE official Main supplies genesis/ordinary-lock
# DTOs. Two UI consumers replay those DTOs; no additional Owner, card or cash.
# Timings encompass the entire Screen.apply_snapshot call. No pixels are read.
const MAIN := preload("res://scenes/main.tscn")
const SCREEN_SCENE := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const WIDGET_REFERENCE := preload("res://tests/fixtures/v076_public_bytes_widget_reference.gd")
const WIDGET_CANDIDATE := preload("res://tests/fixtures/v076_public_bytes_widget_candidate.gd")
const ARRANGEMENT := "RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport/CentralPublicActionArrangement"
const SAMPLES := 7

var _checks := 0
var _failures: Array[String] = []
var _timings: Array = []
var _dto_rows: Array = []
var _application: Node
var _flow: Node
var _owner: Node
var _kernel: Node
var _snapshots: Array[Dictionary] = []
var _screens: Array[Control] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	_application = MAIN.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(4)
	_flow = _application.get_node_or_null("V075RuntimeComposition")
	_owner = _flow.get_node_or_null("V075RuntimeOwner") if _flow != null else null
	_kernel = _flow.get_node_or_null("V076DeterministicKernel") if _flow != null else null
	_expect(_flow != null and _owner != null and _kernel != null, "actual formal Main authority")
	if _owner == null or _kernel == null:
		await _finish()
		return
	_flow.set_process(false)
	var receipt: Dictionary = _flow.call("submit_intent", _flow.call("issue_intent", "new_game.start", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})) as Dictionary
	_expect(bool(receipt.get("accepted", false)), "official seeded start accepted")
	if not bool(receipt.get("accepted", false)):
		await _finish()
		return
	_flow.set_process(false)
	var menu: Node = _application.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	if menu != null and menu.has_method("close_to_table"):
		menu.call("close_to_table")
	await _frames(3)
	_capture("genesis")
	var lock: Dictionary = _flow.call("submit_intent", _flow.call("issue_intent", "submission.lock", {})) as Dictionary
	_expect(bool(lock.get("accepted", false)), "ordinary empty lock accepted")
	if bool(lock.get("accepted", false)):
		for tick: int in range(2):
			var result: Dictionary = _kernel.call("advance_ticks", 1) as Dictionary
			_expect(bool(result.get("accepted", false)), "official complete tick " + str(tick))
			await _frames(2)
			_capture("post_lock." + str(tick))
	var nonempty := 0
	for dto: Dictionary in _snapshots:
		if not ((dto.get("v076_public_action_arrangement", {}) as Dictionary).get("entries", []) as Array).is_empty():
			nonempty += 1
	_expect(nonempty > 0, "actual nonempty public arrangement exists")
	var authority: PackedByteArray = var_to_bytes(_owner.call("presentation_authority_guard_snapshot"))
	for viewport: Vector2i in [Vector2i(1600, 960), Vector2i(1280, 800)]:
		root.size = viewport
		root.content_scale_size = viewport
		await _make_pair(viewport)
		for ordinal: int in range(_snapshots.size()):
			await _benchmark(_snapshots[ordinal], "%dx%d.official.%d" % [viewport.x, viewport.y, ordinal])
		await _variants(_snapshots.back())
		_signature_boundaries()
		await _destroy_pair()
	_expect(var_to_bytes(_owner.call("presentation_authority_guard_snapshot")) == authority, "entire authoritative guard remains byte equal")
	await _finish()

func _capture(stage: String) -> void:
	var dto: Dictionary = _flow.call("local_snapshot") as Dictionary
	_expect(not dto.is_empty() and str(dto.get("ruleset_id", "")) == "v0.7.5", "actual ruleset_id typed DTO " + stage)
	_snapshots.append(dto.duplicate(true))
	_dto_rows.append({"stage": stage, "keys": dto.keys(), "entries": ((dto.get("v076_public_action_arrangement", {}) as Dictionary).get("entries", []) as Array).size()})

func _make_pair(viewport: Vector2i) -> void:
	for index: int in range(2):
		var screen: Control = SCREEN_SCENE.instantiate() as Control
		var widget: Control = screen.get_node_or_null(ARRANGEMENT) as Control
		_expect(widget != null, "actual public arrangement scene in clone " + str(index))
		if widget == null:
			screen.free()
			continue
		widget.set_script(WIDGET_REFERENCE if index == 0 else WIDGET_CANDIDATE)
		screen.name = "ByteSignatureReference" if index == 0 else "ByteSignatureCandidate"
		root.add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# UI-only read source: do not bind a second presentation consumer or input
		# controller to the live Flow. Both copies read the same frozen authority.
		screen.set("_flow", _flow)
		_screens.append(screen)
	await _frames(4)
	_expect(_screens.size() == 2, "two UI consumers and only one authority")

func _benchmark(dto: Dictionary, stage: String) -> void:
	if _screens.size() != 2:
		return
	for screen: Control in _screens:
		screen.call("apply_snapshot", dto.duplicate(true))
	await _frames(3)
	var source: PackedByteArray = var_to_bytes(dto)
	var before: Array = [_profile(0), _profile(1)]
	var samples: Array = [[], []]
	for sample: int in range(SAMPLES):
		for index: int in ([0, 1] if sample % 2 == 0 else [1, 0]):
			var detached: Dictionary = dto.duplicate(true)
			var started: int = Time.get_ticks_usec()
			_screens[index].call("apply_snapshot", detached)
			(samples[index] as Array).append(Time.get_ticks_usec() - started)
		_expect(_semantic_state(0) == _semantic_state(1), stage + " complete widget content/scalars " + str(sample))
		_expect(_texts(_screens[0]) == _texts(_screens[1]), stage + " complete Label/Button/RichText player text " + str(sample))
		await _frames(1)
	_expect(var_to_bytes(dto) == source, stage + " caller DTO remains byte equal")
	_timings.append({"stage": stage, "samples": SAMPLES,
		"reference_full_apply_usec": samples[0], "candidate_full_apply_usec": samples[1],
		"reference_mean_usec": _mean(samples[0]), "candidate_mean_usec": _mean(samples[1]),
		"relative_mean_improvement": 1.0 - _mean(samples[1]) / maxf(1.0, _mean(samples[0])),
		"reference_sections": _profile_delta(before[0], _profile(0)), "candidate_sections": _profile_delta(before[1], _profile(1)),
	})

func _variants(source: Dictionary) -> void:
	if _screens.size() != 2:
		return
	for mode: String in ["anonymous", "own", "selected", "private", "mutable_object", "reorder"]:
		var dto: Dictionary = source.duplicate(true)
		var entries: Array = (dto.get("v076_public_action_arrangement", {}) as Dictionary).get("entries", []) as Array
		_expect(not entries.is_empty(), "variant has actual public row " + mode)
		if entries.is_empty():
			continue
		var row: Dictionary = entries[0] as Dictionary
		row["card_face_mode"] = "back" if mode == "anonymous" else "face"
		row["viewer_owned"] = mode == "own"
		row["selected"] = mode == "selected"
		if mode == "own":
			row["card_instance_id"] = "component.authorized.instance"
		elif mode == "private":
			row["hidden_owner"] = "component.forbidden.owner"
		elif mode == "mutable_object":
			row["component_object"] = RefCounted.new()
		elif mode == "reorder":
			entries.reverse()
		for screen: Control in _screens:
			screen.call("apply_snapshot", dto.duplicate(true))
		await _frames(2)
		_expect(_semantic_state(0) == _semantic_state(1), "variant widget parity " + mode)
		_expect(_texts(_screens[0]) == _texts(_screens[1]), "variant complete player text parity " + mode)
		_expect(not str(_widget(1).get("_track_state")).contains("component.forbidden.owner"), "private sentinel absent " + mode)
		var caller_bytes: PackedByteArray = var_to_bytes(dto)
		row["summary"] = "changed fixture summary after first consumption"
		for screen: Control in _screens:
			screen.call("apply_snapshot", dto.duplicate(true))
		_expect(_semantic_state(0) == _semantic_state(1), "fresh mutation never inherits previous DTO " + mode)
		_expect(var_to_bytes(dto) != caller_bytes, "test actually mutated fresh contents " + mode)

func _signature_boundaries() -> void:
	var widget: Control = _widget(1)
	var object_array: Array[Node] = []
	var object_dictionary: Dictionary[String, Node] = {}
	for value: Variant in [RefCounted.new(), RID(), Callable(), object_array, object_dictionary, PackedInt32Array([1, 2])]:
		_expect(not bool(widget.call("_v076_visual_signature_bytes_eligible", value)), "unsupported Object/RID/Callable/metadata retains formatter")
		_expect(str(widget.call("_v076_visual_signature", value)) == var_to_str(value), "unsupported signature equals original formatter")
	_expect(str(widget.call("_v076_visual_signature", {"x": 1})) != str(widget.call("_v076_visual_signature", {"x": 1.0})), "integer and float contents remain distinct")
	_expect(str(widget.call("_v076_visual_signature", {"a": 1, "b": 2})) != str(widget.call("_v076_visual_signature", {"b": 2, "a": 1})), "original dictionary insertion order remains distinct")
	var original: Dictionary = {"nested": ["before"]}
	var sig: String = str(widget.call("_v076_visual_signature", original))
	(original["nested"] as Array)[0] = "after"
	_expect(str(widget.call("_v076_visual_signature", original)) != sig, "full bytes respond to aliased fresh mutation")

func _widget(index: int) -> Control:
	return _screens[index].get_node(ARRANGEMENT) as Control

func _semantic_state(index: int) -> Dictionary:
	var widget: Control = _widget(index)
	var result: Dictionary = {"state": var_to_bytes(widget.get("_track_state")), "entries": var_to_bytes(widget.get("_last_entries"))}
	for field: String in ["_last_public_entry_count", "_last_public_phase", "_selected_entry_id", "_selected_resolution_id", "_popout_expanded", "_popout_pinned", "_popout_user_toggled", "_target_selection_collapse_active", "_drag_drop_active", "_resolution_stage", "_resolution_batch_id", "_resolution_revision", "_presentation_session_generation", "_submission_window_active", "_resolution_window_active", "_last_user_toggle_reason"]:
		result[field] = widget.get(field)
	return result

func _texts(node: Node) -> Array:
	var result: Array = []
	_collect_texts(node, "", result)
	return result

func _collect_texts(node: Node, indexed_path: String, result: Array) -> void:
	if node is Label:
		result.append([indexed_path, (node as Label).text, (node as Label).visible])
	elif node is RichTextLabel:
		result.append([indexed_path, (node as RichTextLabel).text, (node as RichTextLabel).visible])
	elif node is Button:
		result.append([indexed_path, (node as Button).text, (node as Button).disabled, (node as Button).visible])
	for index: int in range(node.get_child_count()):
		_collect_texts(node.get_child(index), indexed_path + "/" + str(index), result)

func _profile(index: int) -> Dictionary:
	return ((_screens[index].call("v076_projection_section_performance_snapshot") as Dictionary).get("sections", {}) as Dictionary).duplicate(true)

func _profile_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: String in ["v075_apply_snapshot_total", "v075_central_session", "v075_parent_apply", "history_context", "planet"]:
		var current: Dictionary = after.get(key, {}) as Dictionary
		var old: Dictionary = before.get(key, {}) as Dictionary
		var count := int(current.get("count", 0)) - int(old.get("count", 0))
		var total := int(current.get("total_usec", 0)) - int(old.get("total_usec", 0))
		result[key] = {"count": count, "total_usec": total, "mean_usec": float(total) / maxf(1.0, float(count))}
	return result

func _mean(values: Array) -> float:
	var total := 0.0
	for value: Variant in values:
		total += float(value)
	return total / maxf(1.0, float(values.size()))

func _destroy_pair() -> void:
	for screen: Control in _screens:
		if is_instance_valid(screen):
			screen.queue_free()
	_screens.clear()
	await _frames(3)

func _frames(count: int) -> void:
	for tick: int in range(count):
		await process_frame

func _expect(ok: bool, reason: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(reason)

func _finish() -> void:
	await _destroy_pair()
	if is_instance_valid(_application):
		current_scene = null
		_application.queue_free()
		await _frames(5)
	var report: Dictionary = {"schema": "V076PublicArrangementTypedSignaturePairedV1", "status": "PASS" if _failures.is_empty() else "FAIL", "passed": _checks - _failures.size(), "total": _checks, "failures": _failures, "timings": _timings, "actual_dto_rows": _dto_rows, "natural_gameplay": false, "fluidity_proven": false, "pixel_readback_count": 0, "injected_gameplay_facts": 0, "not_covered": ["foreground dynamic visual QA", "natural army draw frames", "worker threads", "all Script container metadata variants"]}
	var output: String = OS.get_environment("V076_PUBLIC_BYTES_REPORT_PATH")
	if not output.is_empty():
		var file: FileAccess = FileAccess.open(output, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
	print("V076_PUBLIC_BYTES_PAIRED_ROWS|" + JSON.stringify(report))
	print("V076_PUBLIC_BYTES_PAIRED_DONE|status=%s|passed=%d|total=%d" % [report["status"], report["passed"], _checks])
	quit(0 if _failures.is_empty() else 1)