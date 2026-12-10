extends SceneTree

## FIXTURE_CLASS=PRESENTATION_FIXTURE
## Exercises the existing public Consumer and production Combat Surface.
## This test issues no gameplay commands and is not natural or visual acceptance.

const FIXTURE_CLASS := "PRESENTATION_FIXTURE"
const SURFACE_SCENE := preload("res://scenes/ui/v075/V075CombatPlayerSurface.tscn")
const BENCH := preload("res://scripts/tools/v075/v075_combat_player_surface_bench.gd")
const CONSUMER := preload("res://scripts/v075/presentation/v075_combat_presentation_consumer.gd")
const IDENTITY := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const VIEWPORT_SIZE := Vector2i(1600, 1200)
const WINDOW_COUNT := 3

var _checks := 0
var _failures: Array[String] = []
var _finished: Dictionary = {}
var _evidence: Dictionary = {}
var _total_finishes := 0
var _gameplay_signal_count := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var original_size := root.size
	var original_scale_size := root.content_scale_size
	var original_embed_subwindows := root.gui_embed_subwindows
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE
	await _settle_frames(3)
	for reduced in [false, true]:
		await _run_lifecycle(bool(reduced))
	root.content_scale_size = original_scale_size
	root.size = original_size
	root.gui_embed_subwindows = original_embed_subwindows
	_finish()


func _run_lifecycle(reduced: bool) -> void:
	_finished.clear()
	_evidence.clear()
	var mode := "reduced" if reduced else "full"
	var surface := SURFACE_SCENE.instantiate() as Control
	_expect(surface != null, "%s: production Surface instantiates" % mode)
	if surface == null:
		return
	root.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _settle_frames(5)
	var contract_green := true
	for method in [
		"show_presentation_cue", "select_combat_observatory_window",
		"set_combat_observatory_window_expanded", "set_combat_observatory_window_pinned",
		"close_combat_observatory_window", "reopen_combat_observatory_window",
		"pop_out_combat_observatory_window", "dock_combat_observatory_window",
		"apply_projection", "set_presentation_motion_policy", "debug_snapshot",
	]:
		contract_green = contract_green and surface.has_method(method)
	_expect(contract_green, "%s: production Surface exposes lifecycle controls" % mode)
	if not contract_green:
		surface.queue_free()
		await _settle_frames(3)
		return
	surface.connect("combat_observatory_animation_finished", _on_finished)
	surface.connect("private_target_selection_requested", _on_gameplay_signal)
	surface.connect("military_mission_selected", _on_gameplay_signal)
	surface.call("set_presentation_motion_policy", reduced, not reduced)
	var projection := BENCH.make_projection("player.local")
	projection["phase"] = "batch_active"
	var projection_before := _canonical_json(projection)
	surface.call("apply_projection", projection, "monster.tech.local.01")
	await _settle_frames(5)
	_expect(
		str(surface.call(
			"_combat_observatory_public_target",
			{"target_region_id": "region.14"},
			{}
		)) == "公开目标 · 区域 14",
		"missing label uses a human region fallback rather than the raw ID"
	)
	_expect(
		str(surface.call(
			"_combat_observatory_public_target",
			{"target_facility_id": "factory.14.industry"},
			{}
		)) == "公开目标",
		"opaque facility IDs never reach player text"
	)
	var consumer := CONSUMER.new()
	root.add_child(consumer)
	var raw_receipts: Array[Dictionary] = [
		{
			"combat_receipt_id": "attack.lifecycle.%s.monster" % mode,
			"event_kind": "monster_basic_attack",
			"source_public_name": "Prism", "source_rank": 4,
			"preferred_industry_color": "technology",
			"target_kind": "monster",
			"target_monster_source_instance_id": "monster.industry.ai.02",
			"damage_amount": 8, "public_summary": "Fixture monster attack",
		},
		{
			"combat_receipt_id": "attack.lifecycle.%s.military" % mode,
			"event_kind": "military_region_assault", "military_tier": 2,
			"task_kind": "assault_region", "target_region_id": "region.14",
			"damage_amount": 7, "public_summary": "Fixture military assault",
		},
		{
			"combat_receipt_id": "attack.lifecycle.%s.facility" % mode,
			"event_kind": "facility_combat_damaged", "facility_type": "factory",
			"target_facility_id": "factory.14.industry", "region_id": "region.14",
			"damage_amount": 5, "public_summary": "Fixture facility impact",
		},
	]
	var receipts: Array[Dictionary] = []
	var cues: Array[Dictionary] = []
	var ids: Array[String] = []
	for index in range(raw_receipts.size()):
		var receipt := _v2(raw_receipts[index], index, mode)
		receipts.append(receipt)
		var consumed := consumer.consume_receipt(receipt) as Dictionary
		_expect(bool(consumed.get("applied", false)), "%s: public receipt %d accepted by Consumer" % [mode, index])
		var recent := consumer.recent_cues(1)
		if recent.is_empty():
			continue
		var cue := recent[0].duplicate(true)
		cues.append(cue)
		var receipt_id := str(cue.get("presentation_receipt_id", ""))
		ids.append(receipt_id)
		var result := surface.call(
			"show_presentation_cue",
			cue,
			_animation_cue(receipt_id, "港口")
		) as Dictionary
		_expect(bool(result.get("applied", false)), "%s: receipt %d creates a production attack window" % [mode, index])
	if ids.size() != WINDOW_COUNT:
		_expect(false, "%s: all three fixture receipts reach Surface" % mode)
		consumer.queue_free()
		surface.queue_free()
		await _settle_frames(3)
		return
	await _settle_frames(4)
	var started := surface.call("debug_snapshot") as Dictionary
	_expect(int(started.get("combat_window_count", 0)) == WINDOW_COUNT
		and int(started.get("combat_window_pending_count", 0)) == WINDOW_COUNT
		and int(started.get("combat_window_animation_started_count", 0)) == WINDOW_COUNT,
		"%s: three receipts own three concurrently pending animations" % mode)
	# An active attack clipped by the root viewport may already be popped out
	# by the production visibility policy. Count automatic and manual actions
	# separately, then require their combined total to match the three views.
	var initial_auto_count := int(started.get("combat_window_auto_popout_count", -1))
	var manual_count_before := int(started.get("combat_window_popout_action_count", -1))
	var expected_manual_count := manual_count_before
	var automatic_receipt_count := 0
	var automatic_scope_green := true
	# The first pending monster cast retains selection when the same tick
	# delivers army/facility receipts; a military attack can also pop out.
	var protected_monster_receipt_id := ids[0]
	for receipt_id in ids:
		var initial_record := _window_record(surface, receipt_id)
		var target_text := ""
		var panel := initial_record.get("panel", null) as Control
		if is_instance_valid(panel):
			var target_node := panel.find_child("PublicTarget", true, false) as Label
			if is_instance_valid(target_node):
				target_text = target_node.text
		_expect(
			target_text == "公开目标 · 港口"
			and "region." not in target_text
			and "factory." not in target_text
			and "monster." not in target_text,
			"%s: combat target line uses the public map name without opaque IDs" % mode
		)
		if bool(initial_record.get("auto_popout_for_visibility", false)):
			automatic_receipt_count += 1
			var automatic_popup := initial_record.get("popup_window", null) as Window
			automatic_scope_green = automatic_scope_green and receipt_id in [protected_monster_receipt_id, ids[1]]
			automatic_scope_green = automatic_scope_green and is_instance_valid(automatic_popup)
	_expect(initial_auto_count >= 0 and manual_count_before == 0
		and initial_auto_count <= 2 and automatic_scope_green
		and str(started.get("active_combat_window_receipt_id", "")) == protected_monster_receipt_id
		and automatic_receipt_count == initial_auto_count
		and int(started.get("combat_window_popped_out_count", -1)) == initial_auto_count,
		"%s: automatic visibility preserves monster selection and only pops live attacks (auto=%d, manual=%d, flagged=%d, active=%s)" % [mode, initial_auto_count, manual_count_before, automatic_receipt_count, str(started.get("active_combat_window_receipt_id", ""))])
	var stages: Array[Node] = []
	for candidate in surface.find_children("AttackStage", "", true, false):
		stages.append(candidate)
	_expect(stages.size() == WINDOW_COUNT, "%s: each window contains its own attack stage" % mode)
	for stage in stages:
		_expect(stage.has_method("visual_snapshot"), "%s: attack stage exposes visual evidence" % mode)
		if stage.has_method("visual_snapshot"):
			var snapshot := stage.call("visual_snapshot") as Dictionary
			_expect(bool(snapshot.get("presentation_only", false)), "%s: attack stage remains presentation only" % mode)
			var target_text := str(snapshot.get("target_label", ""))
			_expect(
				"region." not in target_text
				and "factory." not in target_text
				and "monster." not in target_text,
				"%s: attack stage never renders opaque target IDs" % mode
			)
	# Save the real view and live Tween objects before moving them to a Window.
	# Relocation must retain all three, rather than reconstruct or replay a cue.
	var panel_refs: Dictionary = {}
	var stage_refs: Dictionary = {}
	var tween_refs: Dictionary = {}
	var popup_refs: Dictionary = {}
	for index in range(ids.size()):
		var receipt_id := ids[index]
		var before_record := _window_record(surface, receipt_id)
		var already_popped_out := bool(before_record.get("popped_out", false))
		panel_refs[receipt_id] = before_record.get("panel", null)
		stage_refs[receipt_id] = before_record.get("attack_stage", null)
		var before_tweens := surface.get("_combat_observatory_tweens") as Dictionary
		tween_refs[receipt_id] = before_tweens.get(receipt_id, null)
		_expect(bool(surface.call("pop_out_combat_observatory_window", receipt_id)), "%s: pop out receipt %d during playback" % [mode, index])
		if not already_popped_out:
			expected_manual_count += 1
		var relocation_debug := surface.call("debug_snapshot") as Dictionary
		_expect(int(relocation_debug.get("combat_window_popout_action_count", -1)) == expected_manual_count
			and int(relocation_debug.get("combat_window_auto_popout_count", -1)) == initial_auto_count,
			"%s: receipt %d increments only its first manual pop-out action" % [mode, index])
		var moved_record := _window_record(surface, receipt_id)
		var popup := moved_record.get("popup_window", null) as Window
		popup_refs[receipt_id] = popup
		var panel := moved_record.get("panel", null) as Control
		var after_tweens := surface.get("_combat_observatory_tweens") as Dictionary
		_expect(is_instance_valid(popup)
			and moved_record.get("panel", null) == panel_refs[receipt_id]
			and moved_record.get("attack_stage", null) == stage_refs[receipt_id]
			and after_tweens.get(receipt_id, null) == tween_refs[receipt_id],
			"%s: pop out receipt %d retains panel, stage and live Tween" % [mode, index])
		if is_instance_valid(popup) and is_instance_valid(panel):
			_expect(panel.get_parent() == popup and popup.visible
				and not popup.exclusive and not popup.unresizable,
				"%s: receipt %d owns an independent movable, resizable popup" % [mode, index])
			popup.position = Vector2i(32 + index * 450, 360)
			popup.size = Vector2i(400, 380)
	await _settle_frames(2)
	var popup_rects: Array[Rect2] = []
	for index in range(ids.size()):
		var receipt_id := ids[index]
		var popup := popup_refs.get(receipt_id, null) as Window
		if not is_instance_valid(popup):
			continue
		_expect(popup.position == Vector2i(32 + index * 450, 360)
			and popup.size == Vector2i(400, 380),
			"%s: receipt %d popup accepts independent move and resize" % [mode, index])
		popup_rects.append(Rect2(Vector2(popup.position), Vector2(popup.size)))
	var popups_parallel := popup_rects.size() == WINDOW_COUNT
	for left_index in range(popup_rects.size()):
		for right_index in range(left_index + 1, popup_rects.size()):
			popups_parallel = popups_parallel and not popup_rects[left_index].intersection(popup_rects[right_index]).has_area()
	var popped := surface.call("debug_snapshot") as Dictionary
	_expect(popups_parallel and int(popped.get("combat_window_popped_out_count", 0)) == WINDOW_COUNT
		and int(popped.get("combat_window_popout_action_count", -1)) == expected_manual_count
		and int(popped.get("combat_window_auto_popout_count", -1)) == initial_auto_count
		and expected_manual_count + initial_auto_count == WINDOW_COUNT
		and int(popped.get("combat_window_animation_started_count", 0)) == WINDOW_COUNT,
		"%s: three pending popups can occupy independent side-by-side positions without replay" % mode)
	_expect(bool(surface.call("pop_out_combat_observatory_window", ids[0])), "%s: selecting an existing popup is idempotent" % mode)
	var selected_popup_debug := surface.call("debug_snapshot") as Dictionary
	_expect(int(selected_popup_debug.get("combat_window_popout_action_count", -1)) == expected_manual_count
		and int(selected_popup_debug.get("combat_window_auto_popout_count", -1)) == initial_auto_count,
		"%s: selecting an existing automatic or manual popup increments neither counter" % mode)
	var duplicate := surface.call("show_presentation_cue", cues[0], _animation_cue(ids[0])) as Dictionary
	_expect(str(duplicate.get("reason_code", "")) == "presentation_cue_duplicate", "%s: Surface suppresses duplicate cue" % mode)
	var collision := cues[0].duplicate(true)
	var collision_payload := collision.get("public_payload", {}) as Dictionary
	collision_payload["damage_amount"] = 9
	collision["public_payload"] = collision_payload
	var collision_result := surface.call("show_presentation_cue", collision) as Dictionary
	_expect(str(collision_result.get("reason_code", "")) == "presentation_cue_identity_collision", "%s: Surface rejects same-ID changed payload" % mode)
	var private_cue := cues[1].duplicate(true)
	private_cue["presentation_receipt_id"] = "private.cue.%s" % mode
	private_cue["public_payload"]["skill_definition_id"] = "PRIVATE_FIXTURE"
	var private_result := surface.call("show_presentation_cue", private_cue) as Dictionary
	_expect(str(private_result.get("reason_code", "")) == "presentation_cue_private_field_rejected", "%s: Surface rejects private cue payload" % mode)
	var duplicate_receipt := consumer.consume_receipt(receipts[0]) as Dictionary
	_expect(str(duplicate_receipt.get("reason_code", "")) == "combat_presentation_receipt_duplicate", "%s: existing Consumer duplicate protection remains" % mode)
	var collision_raw := raw_receipts[2].duplicate(true)
	collision_raw["damage_amount"] = 6
	var collision_receipt := consumer.consume_receipt(_v2(collision_raw, 2, mode)) as Dictionary
	_expect(str(collision_receipt.get("reason_code", "")) == "combat_presentation_receipt_collision", "%s: existing Consumer collision protection remains" % mode)
	_expect(bool(surface.call("set_combat_observatory_window_pinned", ids[0], true)), "%s: pin during animation" % mode)
	_expect(bool(surface.call("set_combat_observatory_window_expanded", ids[1], false)), "%s: collapse during animation" % mode)
	_expect(bool(surface.call("select_combat_observatory_window", ids[0])), "%s: switch during animation" % mode)
	var closing_popup := popup_refs.get(ids[2], null) as Window
	if is_instance_valid(closing_popup):
		closing_popup.close_requested.emit()
		_expect(not closing_popup.visible, "%s: popup title-bar close hides the retained view" % mode)
	_expect(bool(surface.call("close_combat_observatory_window", ids[2])), "%s: close during animation" % mode)
	await _settle_frames(3)
	var controlled := surface.call("debug_snapshot") as Dictionary
	_expect(int(controlled.get("combat_window_hidden_count", 0)) == 1
		and int(controlled.get("combat_window_pinned_count", 0)) == 1
		and int(controlled.get("combat_window_collapsed_count", 0)) == 1
		and int(controlled.get("combat_window_create_count", 0)) == WINDOW_COUNT
		and int(controlled.get("combat_window_popout_action_count", -1)) == expected_manual_count
		and int(controlled.get("combat_window_auto_popout_count", -1)) == initial_auto_count
		and int(controlled.get("combat_window_close_action_count", 0)) == 1,
		"%s: view controls retain all receipts without creating windows" % mode)
	var deadline := Time.get_ticks_msec() + 5000
	while _finished.size() < WINDOW_COUNT and Time.get_ticks_msec() < deadline:
		await process_frame
	var completed := surface.call("debug_snapshot") as Dictionary
	_expect(int(completed.get("combat_window_pending_count", -1)) == 0
		and int(completed.get("combat_window_animation_finished_count", 0)) == WINDOW_COUNT
		and int(completed.get("combat_window_finish_duplicate_count", -1)) == 0,
		"%s: visible, collapsed and closed receipts complete exactly once" % mode)
	_expect(int(completed.get("combat_window_hidden_count", 0)) == 1, "%s: closed window stays hidden through completion" % mode)
	for receipt_id in ids:
		_expect(int(_finished.get(receipt_id, 0)) == 1, "%s: %s emits one completion" % [mode, receipt_id])
		var evidence := _evidence.get(receipt_id, {}) as Dictionary
		_expect(str(evidence.get("completion_reason", "")) == "tween_completed"
			and str(evidence.get("visual_motion_mode", "")) == "actors_attack_impact_result",
			"%s: %s completes the actor stage Tween" % [mode, receipt_id])
		var stage_evidence := evidence.get("attack_stage", {}) as Dictionary
		_expect(bool(stage_evidence.get("presentation_only", false)), "%s: %s retains actor evidence" % [mode, receipt_id])
	var starts_before_reopen := int(completed.get("combat_window_animation_started_count", 0))
	_expect(bool(surface.call("reopen_combat_observatory_window", ids[2])), "%s: reopen completed receipt" % mode)
	var reopened_record := _window_record(surface, ids[2])
	var reopened_popup := reopened_record.get("popup_window", null) as Window
	_expect(is_instance_valid(reopened_popup) and reopened_popup.visible
		and reopened_popup == popup_refs[ids[2]]
		and reopened_record.get("panel", null) == panel_refs[ids[2]]
		and reopened_record.get("attack_stage", null) == stage_refs[ids[2]],
		"%s: reopening restores the same popup, panel and settled stage" % mode)
	_expect(bool(surface.call("set_combat_observatory_window_expanded", ids[1], true)), "%s: expand completed receipt" % mode)
	_expect(bool(surface.call("select_combat_observatory_window", ids[1])), "%s: select another completed receipt" % mode)
	_expect(bool(surface.call("close_combat_observatory_window", ids[0]))
		and bool(surface.call("select_combat_observatory_window", ids[0])), "%s: selection reopens same retained receipt" % mode)
	for receipt_id in ids:
		_expect(bool(surface.call("dock_combat_observatory_window", receipt_id)), "%s: dock completed popup %s" % [mode, receipt_id])
		var docked_record := _window_record(surface, receipt_id)
		var docked_panel := docked_record.get("panel", null) as Control
		var docked_popup := docked_record.get("popup_window", null) as Window
		_expect(is_instance_valid(docked_panel)
			and docked_record.get("panel", null) == panel_refs[receipt_id]
			and docked_record.get("attack_stage", null) == stage_refs[receipt_id]
			and docked_panel.get_parent().name == "ObservatoryWindowRail"
			and is_instance_valid(docked_popup) and not docked_popup.visible,
			"%s: docking retains the same view and hides its reusable popup" % mode)
	_expect(bool(surface.call("dock_combat_observatory_window", ids[0])), "%s: docking an already docked receipt is idempotent" % mode)
	var first_docked := surface.call("debug_snapshot") as Dictionary
	_expect(int(first_docked.get("combat_window_dock_action_count", -1)) == WINDOW_COUNT
		and int(first_docked.get("combat_window_popout_action_count", -1)) == expected_manual_count
		and int(first_docked.get("combat_window_auto_popout_count", -1)) == initial_auto_count,
		"%s: docking and reopening preserve the initial automatic/manual totals" % mode)
	_expect(bool(surface.call("pop_out_combat_observatory_window", ids[0])), "%s: pop out the retained completed receipt again" % mode)
	expected_manual_count += 1
	var repopped_record := _window_record(surface, ids[0])
	var repopped_debug := surface.call("debug_snapshot") as Dictionary
	_expect(repopped_record.get("popup_window", null) == popup_refs[ids[0]]
		and repopped_record.get("panel", null) == panel_refs[ids[0]]
		and repopped_record.get("attack_stage", null) == stage_refs[ids[0]]
		and int(repopped_debug.get("combat_window_popout_action_count", -1)) == expected_manual_count
		and int(repopped_debug.get("combat_window_auto_popout_count", -1)) == initial_auto_count
		and int(repopped_debug.get("combat_window_animation_started_count", -1)) == starts_before_reopen,
		"%s: a later pop-out adds exactly one manual action and reuses the settled view" % mode)
	_expect(bool(surface.call("dock_combat_observatory_window", ids[0])), "%s: dock the reused completed popup" % mode)
	await _settle_frames(6)
	var reopened := surface.call("debug_snapshot") as Dictionary
	_expect(int(reopened.get("combat_window_hidden_count", -1)) == 0
		and int(reopened.get("combat_window_animation_started_count", 0)) == starts_before_reopen
		and int(reopened.get("combat_window_animation_finished_count", 0)) == WINDOW_COUNT
		and int(reopened.get("combat_window_create_count", 0)) == WINDOW_COUNT
		and int(reopened.get("combat_window_popped_out_count", -1)) == 0
		and int(reopened.get("combat_window_popout_action_count", -1)) == expected_manual_count
		and int(reopened.get("combat_window_auto_popout_count", -1)) == initial_auto_count
		and expected_manual_count + initial_auto_count == WINDOW_COUNT + 1
		and int(reopened.get("combat_window_dock_action_count", 0)) == WINDOW_COUNT + 1,
		"%s: reopen, select and dock never replay or settle a second time" % mode)
	for receipt_id in ids:
		_expect(int(_finished.get(receipt_id, 0)) == 1, "%s: popup lifecycle retains one completion for %s" % [mode, receipt_id])
	_expect(int(reopened.get("combat_window_collision_count", 0)) == 1
		and int(reopened.get("combat_window_privacy_rejection_count", 0)) == 1
		and int(reopened.get("combat_window_duplicate_count", 0)) == 1,
		"%s: lifecycle controls preserve identity and privacy rejection counters" % mode)
	for key in [
		"presentation_gameplay_mutation_count", "presentation_rng_draw_delta",
		"presentation_authority_sequence_delta", "presentation_deck_order_mutation_count",
		"presentation_card_zone_mutation_count", "presentation_facility_state_mutation_count",
	]:
		_expect(int(reopened.get(key, -1)) == 0, "%s: %s remains zero" % [mode, key])
	_expect(_canonical_json(projection) == projection_before, "%s: source projection unchanged" % mode)
	_expect(_gameplay_signal_count == 0, "%s: animation and view controls emit no gameplay requests" % mode)
	consumer.queue_free()
	surface.queue_free()
	await _settle_frames(4)


func _v2(raw: Dictionary, sequence: int, mode: String) -> Dictionary:
	var source_id := str(raw.get("combat_receipt_id", ""))
	return IDENTITY.build_public(source_id, IDENTITY.source_fingerprint(source_id, raw),
		sequence, str(raw.get("event_kind", "")), 0, "v0.7.5",
		"session.attack.lifecycle.%s" % mode, raw)


func _window_record(surface: Node, receipt_id: String) -> Dictionary:
	var records := surface.get("_combat_observatory_windows") as Dictionary
	return records.get(receipt_id, {}) as Dictionary


func _animation_cue(receipt_id: String, target_region_label: String = "") -> Dictionary:
	return {
		"receipt_id": receipt_id, "privacy_class": "PUBLIC", "duration_ms": 1600,
		"projection": {
			"source_anchor": {"global_rect": Rect2(20, 20, 8, 8)},
			"target_anchor": {"global_rect": Rect2(200, 20, 8, 8)},
			"target_region_label": target_region_label,
		},
	}


func _on_finished(receipt_id: String, evidence: Dictionary) -> void:
	_finished[receipt_id] = int(_finished.get(receipt_id, 0)) + 1
	_evidence[receipt_id] = evidence.duplicate(true)
	_total_finishes += 1


func _on_gameplay_signal(_payload: Dictionary) -> void:
	_gameplay_signal_count += 1


func _canonical_json(value: Variant) -> String:
	if value is Dictionary:
		var source := value as Dictionary
		var keys: Array[String] = []
		for key in source.keys():
			keys.append(str(key))
		keys.sort()
		var fields: Array[String] = []
		for key in keys:
			fields.append("%s:%s" % [JSON.stringify(key), _canonical_json(source.get(key))])
		return "{%s}" % ",".join(fields)
	if value is Array:
		var fields: Array[String] = []
		for child in value as Array:
			fields.append(_canonical_json(child))
		return "[%s]" % ",".join(fields)
	return JSON.stringify(value)


func _settle_frames(count: int) -> void:
	for _frame in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error("V076 COMBAT ATTACK WINDOW LIFECYCLE: %s" % message)


func _finish() -> void:
	print("V076_COMBAT_ATTACK_WINDOW_LIFECYCLE|status=%s|fixture_class=%s|passed=%d|total=%d|finish_signal_count=%d|gameplay_request_count=%d|natural_gameplay=false|human_green=false|production_green=false|details=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", FIXTURE_CLASS,
		_checks - _failures.size(), _checks, _total_finishes,
		_gameplay_signal_count, JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)
