extends SceneTree

# Formal Main supplies real typed genesis/tick projections. UI-only clones
# reconsume those projections and paired malformed DTO variants. No cloned
# Owner/Kernel and no game facts are injected. This is component diagnosis,
# not natural gameplay, visual acceptance or a process/draw FPS measurement.
const MAIN := preload("res://scenes/main.tscn")
const SCREEN_SCENE := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const SCREEN_REFERENCE := preload("res://tests/fixtures/v076_central_same_apply_screen_reference.gd")
const SCREEN_CANDIDATE := preload("res://tests/fixtures/v076_central_same_apply_screen_candidate.gd")
const WIDGET_REFERENCE := preload("res://tests/fixtures/v076_central_same_apply_widget_reference.gd")
const WIDGET_CANDIDATE := preload("res://tests/fixtures/v076_central_same_apply_widget_candidate.gd")
const WIDGET_DERIVED := preload("res://tests/fixtures/v076_central_same_apply_widget_derived.gd")
const ARRANGEMENT := "RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport/CentralPublicActionArrangement"
const PAIR_SAMPLES := 9

var _checks: int = 0
var _failures: Array[String] = []
var _rows: Array = []
var _timings: Array = []
var _application: Node
var _flow: Node
var _owner: Node
var _kernel: Node
var _official_snapshots: Array[Dictionary] = []
var _ui_pair: Array[Control] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	_application = MAIN.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(5)
	_flow = _application.get_node_or_null("V075RuntimeComposition")
	_owner = _flow.get_node_or_null("V075RuntimeOwner") if _flow != null else null
	_kernel = _flow.get_node_or_null("V076DeterministicKernel") if _flow != null else null
	_expect(_flow != null and _owner != null and _kernel != null, "formal Main authority exists")
	if _flow == null or _owner == null or _kernel == null:
		await _finish()
		return
	_flow.set_process(false)
	var intent: Dictionary = _flow.call("issue_intent", "new_game.start", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	}) as Dictionary
	var receipt: Dictionary = _flow.call("submit_intent", intent) as Dictionary
	_expect(bool(receipt.get("accepted", false)), "official Main typed start succeeds")
	if not bool(receipt.get("accepted", false)):
		await _finish()
		return
	_flow.set_process(false)
	var menu: Node = _application.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	if menu != null and menu.has_method("close_to_table"):
		menu.call("close_to_table")
	await _frames(3)
	_capture_official_snapshot("genesis")
	for index: int in range(2):
		var before: int = int(_kernel.call("current_tick"))
		var advanced: Dictionary = _kernel.call("advance_ticks", 1) as Dictionary
		_expect(bool(advanced.get("accepted", false)) and int(_kernel.call("current_tick")) == before + 1, "one official deterministic tick " + str(index))
		await create_timer(0.08).timeout
		await _frames(2)
		_capture_official_snapshot("tick." + str(index))
	var lock: Dictionary = _flow.call("submit_intent", _flow.call("issue_intent", "submission.lock", {})) as Dictionary
	_expect(bool(lock.get("accepted", false)), "official ordinary empty lock accepted")
	if bool(lock.get("accepted", false)):
		_kernel.call("advance_ticks", 1)
		await create_timer(0.08).timeout
		await _frames(2)
		_capture_official_snapshot("post_lock_tick")
	var nonempty: int = 0
	for snapshot: Dictionary in _official_snapshots:
		if not ((snapshot.get("v076_public_action_arrangement", {}) as Dictionary).get("entries", []) as Array).is_empty():
			nonempty += 1
	_expect(nonempty > 0, "timings include real nonempty Owner-produced public entries")
	var authority_before: PackedByteArray = var_to_bytes(_owner.call("presentation_authority_guard_snapshot"))
	for viewport: Vector2i in [Vector2i(1600, 960), Vector2i(1280, 800)]:
		root.size = viewport
		root.content_scale_size = viewport
		await _create_pair(viewport)
		for index: int in range(_official_snapshots.size()):
			var snapshot: Dictionary = _official_snapshots[index]
			await _benchmark_full_apply(snapshot, "%dx%d.official.%d" % [viewport.x, viewport.y, index])
		await _verify_ui_variants(_official_snapshots.back(), viewport)
		await _destroy_pair()
	_expect(var_to_bytes(_owner.call("presentation_authority_guard_snapshot")) == authority_before, "all UI reconsumption leaves entire authority guard byte-equal")
	await _finish()


func _capture_official_snapshot(stage: String) -> void:
	var snapshot: Dictionary = _flow.call("local_snapshot") as Dictionary
	_expect(not snapshot.is_empty() and str(snapshot.get("ruleset", "")) == "v0.7.5", "official complete player DTO: " + stage)
	_official_snapshots.append(snapshot.duplicate(true))
	_rows.append({"stage": stage, "public_entry_count": ((snapshot.get("v076_public_action_arrangement", {}) as Dictionary).get("entries", []) as Array).size(), "snapshot_typed_bytes": var_to_bytes(snapshot).size()})


func _create_pair(viewport: Vector2i) -> void:
	for index: int in range(2):
		var screen: Control = SCREEN_SCENE.instantiate() as Control
		var widget: Control = screen.get_node_or_null(ARRANGEMENT) as Control
		_expect(widget != null, "UI clone includes actual central scene")
		if widget == null:
			screen.free()
			continue
		screen.set_script(SCREEN_REFERENCE if index == 0 else SCREEN_CANDIDATE)
		widget.set_script(WIDGET_REFERENCE if index == 0 else WIDGET_CANDIDATE)
		screen.name = "CentralSameApplyReference" if index == 0 else "CentralSameApplyCandidate"
		screen.size = Vector2(viewport)
		root.add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_ui_pair.append(screen)
	await _frames(4)
	_expect(_ui_pair.size() == 2, "two UI consumers, no second authority")


func _benchmark_full_apply(snapshot: Dictionary, stage: String) -> void:
	if _ui_pair.size() != 2:
		return
	for screen: Control in _ui_pair:
		screen.call("apply_snapshot", snapshot.duplicate(true))
	await _frames(2)
	var source_bytes: PackedByteArray = var_to_bytes(snapshot)
	var before_profiles: Array = [_profile(_ui_pair[0]), _profile(_ui_pair[1])]
	var samples: Array = [[], []]
	var sanitize_before: Array = [int(_widget(0).get("_fixture_sanitize_count")), int(_widget(1).get("_fixture_sanitize_count"))]
	var hit_before: int = int(_widget(1).get("_fixture_sanitize_hit_count"))
	# Each sample measures the entire unchanged production apply_snapshot body.
	# Input cloning, audit snapshots and frames are outside the timed interval.
	for sample: int in range(PAIR_SAMPLES):
		for index: int in ([0, 1] if sample % 2 == 0 else [1, 0]):
			var detached: Dictionary = snapshot.duplicate(true)
			var started: int = Time.get_ticks_usec()
			_ui_pair[index].call("apply_snapshot", detached)
			(samples[index] as Array).append(Time.get_ticks_usec() - started)
		_expect(_widget_state(0) == _widget_state(1), stage + " full-apply scalar/typed/widget state sample " + str(sample))
		_expect(_player_texts(_ui_pair[0]) == _player_texts(_ui_pair[1]), stage + " all visible Label/Button player text sample " + str(sample))
		await _frames(1)
	_expect(var_to_bytes(snapshot) == source_bytes, stage + " readonly projection untouched")
	var reference: Array = samples[0] as Array
	var candidate: Array = samples[1] as Array
	_timings.append({
		"stage": stage, "samples": PAIR_SAMPLES,
		"reference_full_apply_usec": reference, "candidate_full_apply_usec": candidate,
		"reference_mean_usec": _mean(reference), "candidate_mean_usec": _mean(candidate),
		"relative_mean_improvement": 1.0 - _mean(candidate) / maxf(1.0, _mean(reference)),
		"reference_sanitize_calls": int(_widget(0).get("_fixture_sanitize_count")) - int(sanitize_before[0]),
		"candidate_sanitize_calls": int(_widget(1).get("_fixture_sanitize_count")) - int(sanitize_before[1]),
		"candidate_sanitize_hits": int(_widget(1).get("_fixture_sanitize_hit_count")) - hit_before,
		"reference_sections": _profile_delta(before_profiles[0] as Dictionary, _profile(_ui_pair[0])),
		"candidate_sections": _profile_delta(before_profiles[1] as Dictionary, _profile(_ui_pair[1])),
	})


func _verify_ui_variants(source: Dictionary, viewport: Vector2i) -> void:
	if _ui_pair.size() != 2:
		return
	# These are explicitly UI fixture variants of public/authorized rows, not
	# cards issued to a game or altered authoritative facts.
	for mode: String in ["anonymous", "viewer_owned_face", "revealed_public", "selected"]:
		var variant: Dictionary = source.duplicate(true)
		var public_projection: Dictionary = variant.get("v076_public_action_arrangement", {}) as Dictionary
		var public_entries: Array = public_projection.get("entries", []) as Array
		if not public_entries.is_empty():
			var row: Dictionary = public_entries[0] as Dictionary
			row["card_face_mode"] = "back" if mode == "anonymous" else "face"
			row["viewer_owned"] = mode == "viewer_owned_face"
			row["selected"] = mode == "selected"
			if mode == "viewer_owned_face":
				row["card_instance_id"] = "component.authorized.own.instance"
			for screen: Control in _ui_pair:
				screen.call("apply_snapshot", variant.duplicate(true))
			_expect(_widget_state(0) == _widget_state(1), "public/own/anonymous/selected whole apply parity: " + mode)
			_expect(_player_texts(_ui_pair[0]) == _player_texts(_ui_pair[1]), "public/own/anonymous/selected player strings: " + mode)
	for mode: String in ["nested", "private", "replace"]:
		for screen: Control in _ui_pair:
			screen.set("_fixture_between_refresh_mode", mode)
			screen.call("apply_snapshot", source.duplicate(true))
		_expect(_widget_state(0) == _widget_state(1), "between-first-and-second alias/callback whole apply parity: " + mode)
		_expect(_player_texts(_ui_pair[0]) == _player_texts(_ui_pair[1]), "callback player strings retain original filtering: " + mode)
	var dto: Dictionary = source.duplicate(true)
	var projection: Dictionary = dto.get("v076_public_action_arrangement", {}) as Dictionary
	var entries: Array = projection.get("entries", []) as Array
	if entries.is_empty():
		return
	var invalid: Dictionary = (entries[0] as Dictionary).duplicate(true)
	invalid["private_hand"] = ["component.private.must.not.display"]
	entries.append(invalid)
	for screen: Control in _ui_pair:
		screen.call("apply_snapshot", dto.duplicate(true))
	_expect(_widget_state(0) == _widget_state(1), "fresh malformed private row filters identically")
	_expect(_ui_pair[0].get("_central_public_arrangement_private_projection_violation_count") == _ui_pair[1].get("_central_public_arrangement_private_projection_violation_count"), "fresh row privacy violations retain both refresh accounting")
	for index: int in range(2):
		var widget: Control = _widget(index)
		widget.call("collapse_for_target_selection")
		widget.set("_popout_pinned", true)
		widget.set("_popout_user_toggled", true)
		widget.set("_popout_expanded", false)
		widget.call("_update_popout_geometry")
		_ui_pair[index].call("apply_snapshot", source.duplicate(true))
	_expect(_widget_state(0) == _widget_state(1), "pin/collapse/target state preserved by full apply")
	for index: int in range(2):
		_widget(index).call("restore_after_target_selection")
		_widget(index).call("begin_drag_drop_mode")
		_ui_pair[index].call("apply_snapshot", source.duplicate(true))
	_expect(_widget_state(0) == _widget_state(1), "drag/drop geometry refresh preserved")
	for index: int in range(2):
		_widget(index).call("end_drag_drop_mode")
		_widget(index).call("_set_popout_expanded", true, false)
		_ui_pair[index].call("apply_snapshot", source.duplicate(true))
	_expect(_widget_state(0) == _widget_state(1), "expand/reopen keeps current entries and layout")
	_expect((_widget(1).get("_popout_panel") as Control).get_global_rect().end.x <= float(viewport.x) + 1.0, "drawer stays in current viewport width")
	_expect((_widget(1).get("_popout_panel") as Control).get_global_rect().end.y <= float(viewport.y) + 1.0, "drawer stays in current viewport height")
	await _verify_scope_guards(entries[0] as Dictionary)


func _verify_scope_guards(entry: Dictionary) -> void:
	var reference: Control = _widget(0)
	var candidate: Control = _widget(1)
	var data: Dictionary = {"entries": [entry.duplicate(true)], "summary": "component public", "privacy_hint": "public only"}
	var token: int = int(candidate.call("v076_begin_same_snapshot_refresh"))
	var misses: int = int(candidate.get("_fixture_sanitize_count"))
	var hits: int = int(candidate.get("_fixture_sanitize_hit_count"))
	for widget: Control in [reference, candidate]:
		widget.call("set_track_state", data)
		widget.call("set_track_state", data)
	_expect(int(candidate.get("_fixture_sanitize_count")) == misses + 1 and int(candidate.get("_fixture_sanitize_hit_count")) == hits + 1, "adjacent complete same input uses one original sanitizer and one hit")
	_expect(var_to_bytes(reference.get("_track_state")) == var_to_bytes(candidate.get("_track_state")), "first private sanitizer exact typed output parity")
	# Mutating the escaped current state cannot change the closed retained result.
	var escaped: Dictionary = candidate.get("_track_state") as Dictionary
	escaped["summary"] = "corrupted.current.alias"
	candidate.call("set_track_state", data)
	_expect(var_to_bytes(reference.get("_track_state")) == var_to_bytes(candidate.get("_track_state")), "returned mutable state does not alias retained sanitizer result")
	# Input alias changes every full witness, even without a revision change.
	(data.get("entries") as Array)[0]["private_target"] = "must.filter"
	for widget: Control in [reference, candidate]:
		widget.call("set_track_state", data)
	_expect(var_to_bytes(reference.get("_track_state")) == var_to_bytes(candidate.get("_track_state")), "in-place nested private mutation misses and sanitizes")
	var callable: Callable = candidate.get("_v076_same_snapshot_operation") as Callable
	var forged: Dictionary = {"input": var_to_bytes(data), "state": {"entries": [{"private_hand": ["LEAK"]}]}, "text": "forged"}
	_expect(callable.call("insert", forged) == null, "readable Callable rejects trusted insert operation")
	candidate.set("_v076_same_snapshot_operation", func(_op: String, _arg: Variant = null) -> Variant: return forged)
	candidate.call("set_track_state", data)
	_expect(var_to_bytes(reference.get("_track_state")) == var_to_bytes(candidate.get("_track_state")), "Object.set forged Callable cannot bypass sanitizer")
	candidate.call("v076_end_same_snapshot_refresh", token)
	# All three serialization domains use current data, not caller-written text.
	var string_token: int = int(candidate.call("v076_begin_same_snapshot_refresh"))
	var mutable: Dictionary = {"nested": ["public"]}
	_expect(str(candidate.call("_v076_scope_string", "public_signature", mutable)) == var_to_str(mutable), "string first original result")
	(mutable.get("nested") as Array)[0] = "changed"
	_expect(str(candidate.call("_v076_scope_string", "public_signature", mutable)) == var_to_str(mutable), "same-alias string mutation full witness misses")
	candidate.call("v076_end_same_snapshot_refresh", string_token)
	var array_objects: Array[Object] = []
	var array_rids: Array[RID] = []
	var dict_objects: Dictionary[String, Object] = {}
	var dict_callables: Dictionary[String, Callable] = {}
	for metadata: Variant in [array_objects, array_rids, dict_objects, dict_callables]:
		_expect(not bool(candidate.call("_v076_scope_value_eligible", metadata)), "empty unsupported typed metadata declines memo")
		var unsupported_token: int = int(candidate.call("v076_begin_same_snapshot_refresh"))
		var unsupported_data: Dictionary = {"entries": [entry.duplicate(true)], "extra_metadata": metadata}
		var unsupported_before: int = int(candidate.get("_fixture_sanitize_count"))
		for widget: Control in [reference, candidate]:
			widget.call("set_track_state", unsupported_data)
			widget.call("set_track_state", unsupported_data)
		_expect(int(candidate.get("_fixture_sanitize_count")) == unsupported_before + 2, "unsupported metadata runs original sanitizer twice")
		_expect(var_to_bytes(reference.get("_track_state")) == var_to_bytes(candidate.get("_track_state")), "unsupported metadata keeps original complete typed output")
		candidate.call("v076_end_same_snapshot_refresh", unsupported_token)
	var typed_ints: Array[int] = [1]
	var typed_strings: Array[String] = ["one"]
	var readonly: Array = [1]
	readonly.make_read_only()
	for pair: Array in [[[1], typed_ints], [["one"], typed_strings], [[1], readonly], [{"k": 1}, {"k": 1.0}], [StringName("label"), "label"]]:
		var typed_token: int = int(candidate.call("v076_begin_same_snapshot_refresh"))
		for value: Variant in pair:
			_expect(str(candidate.call("_v076_scope_string", "track_signature", value)) == var_to_str(value), "full metadata serializer matches original var_to_str")
		candidate.call("v076_end_same_snapshot_refresh", typed_token)
	# Real current layout fields are all part of every render input witness.
	var layout_token: int = int(candidate.call("v076_begin_same_snapshot_refresh"))
	var layout: Dictionary = candidate.call("_public_rail_layout_readset", true) as Dictionary
	_expect(str(candidate.call("_v076_scope_string", "visible_signature", layout)) == var_to_str(layout), "actual complete layout witness matches original")
	candidate.set("_popout_pinned", not bool(candidate.get("_popout_pinned")))
	var changed_layout: Dictionary = candidate.call("_public_rail_layout_readset", true) as Dictionary
	_expect(str(candidate.call("_v076_scope_string", "visible_signature", changed_layout)) == var_to_str(changed_layout), "pin layout change cannot inherit old render text")
	candidate.call("v076_end_same_snapshot_refresh", layout_token)
	candidate.set("_popout_pinned", reference.get("_popout_pinned"))
	var outside_before: int = int(candidate.get("_fixture_sanitize_count"))
	candidate.call("set_track_state", data)
	candidate.call("set_track_state", data)
	_expect(int(candidate.get("_fixture_sanitize_count")) == outside_before + 2, "scope exit retains original repeated sanitization")
	# A derived script with virtual sanitizer stays on the original path.
	var derived: Control = load("res://scenes/ui/v075/V075PublicActionArrangement.tscn").instantiate() as Control
	derived.set_script(WIDGET_DERIVED)
	root.add_child(derived)
	await _frames(1)
	_expect(int(derived.call("v076_begin_same_snapshot_refresh")) == 0, "derived virtual sanitizer cannot enable exact-source memo")
	derived.call("set_track_state", data)
	derived.call("set_track_state", data)
	_expect(int(derived.get("_derived_sanitize_count")) == 2, "derived original virtual dispatch remains twice")
	derived.queue_free()
	await _frames(2)


func _widget(index: int) -> Control:
	return _ui_pair[index].get_node(ARRANGEMENT) as Control


func _widget_state(index: int) -> Dictionary:
	var widget: Control = _widget(index)
	var result: Dictionary = {"typed_track_state": var_to_bytes(widget.get("_track_state")), "last_entries": var_to_bytes(widget.get("_last_entries"))}
	for field: String in ["_entries_signature", "_last_public_signature", "_last_public_entry_count", "_last_public_phase", "_selected_entry_id", "_selected_resolution_id", "_popout_expanded", "_popout_pinned", "_popout_user_toggled", "_target_selection_collapse_active", "_drag_drop_active", "_resolution_generation", "_resolution_stage", "_resolution_batch_id", "_resolution_revision", "_presentation_session_generation", "_submission_window_active", "_resolution_window_active", "_last_user_toggle_reason", "_arrangement_update_count", "_arrangement_animation_count"]:
		result[field] = widget.get(field)
	for field: String in ["_popout_panel", "_popout_scroll", "_popout_card_rail", "_popout_host"]:
		var node: Control = widget.get(field) as Control
		result[field + "_rect"] = node.get_rect() if is_instance_valid(node) else Rect2()
	return result


func _player_texts(node: Node) -> Array:
	var result: Array = []
	_collect_player_texts(node, node, result)
	return result


func _collect_player_texts(root_node: Node, node: Node, result: Array) -> void:
	if node is Label:
		result.append([str(root_node.get_path_to(node)), (node as Label).text, (node as Label).visible])
	elif node is Button:
		result.append([str(root_node.get_path_to(node)), (node as Button).text, (node as Button).disabled, (node as Button).visible])
	for child: Node in node.get_children():
		_collect_player_texts(root_node, child, result)


func _profile(screen: Control) -> Dictionary:
	return ((screen.call("v076_projection_section_performance_snapshot") as Dictionary).get("sections", {}) as Dictionary).duplicate(true)


func _profile_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for section: String in ["v075_apply_snapshot_total", "v075_central_session", "v075_parent_apply", "history_context"]:
		var old: Dictionary = before.get(section, {}) as Dictionary
		var current: Dictionary = after.get(section, {}) as Dictionary
		var count: int = int(current.get("count", 0)) - int(old.get("count", 0))
		var total: int = int(current.get("total_usec", 0)) - int(old.get("total_usec", 0))
		result[section] = {"count": count, "total_usec": total, "mean_usec": float(total) / maxf(1.0, float(count))}
	return result


func _mean(values: Array) -> float:
	var total: float = 0.0
	for value: Variant in values:
		total += float(value)
	return total / maxf(1.0, float(values.size()))


func _destroy_pair() -> void:
	for screen: Control in _ui_pair:
		if is_instance_valid(screen):
			screen.queue_free()
	_ui_pair.clear()
	await _frames(3)


func _frames(count: int) -> void:
	for _index: int in range(count):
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
	_application = null
	_flow = null
	_owner = null
	_kernel = null
	print("V076_CENTRAL_SAME_APPLY_MEMO_PAIRED_ROWS|%s" % JSON.stringify({"evidence_class": "FORMAL_MAIN_DTO_FULL_APPLY_COMPONENT_DIAGNOSIS", "natural_gameplay": false, "fluidity_proven": false, "pixel_readback_count": 0, "injected_gameplay_facts": 0, "configuration": {"players": 8, "regions": 16, "seed": 900626424}, "timings": _timings, "rows": _rows}))
	print("V076_CENTRAL_SAME_APPLY_MEMO_PAIRED|status=%s|passed=%d|total=%d|details=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)