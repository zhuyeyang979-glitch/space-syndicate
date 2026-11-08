extends "res://tests/v076_natural_standard_native_goods_slice_capture_r3.gd"

# Test-only R6: preserve R3 economy/targets/proofs and its 90s/600s deadlines.
# 223 proved no pointer button dispatch, not a rejected acquire or stale widget.
# Reacquire only the same own-visible source; normal hover/click remains required.
const R4_PARENT_PATH := "tests/v076_natural_standard_native_goods_slice_capture_r3.gd"
const R4_PARENT_SHA := "169A5DA90D6217433832C9DB57E52B879842CC7A8CFF35E2B1CD9DD8B2EED7B3"
var _r4_pointer_witnesses: Array[Dictionary] = []
var _r4_hover_motion_count: int = 0
var _r4_zero_dispatch_retries: int = 0


func _sn_source_gate(stage: String) -> bool:
    var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_sn_bindings_path))
    if not data is Array or (data as Array).size() != 108:
        return _goods_fail("R4 needs100 current production + six original parents + exact R3 parent + R4 self, strict108 bindings")
    var parent_bound: bool = false
    for value in data as Array:
        if value is Dictionary:
            var row: Dictionary = value as Dictionary
            if row.get("path") == R4_PARENT_PATH and row.get("sha256") == R4_PARENT_SHA:
                parent_bound = true
    if not parent_bound:
        return _goods_fail("R4 exact unchanged R3 parent binding missing")
    return super._sn_source_gate(stage)


func _sn_write_artifact(name: String, value: Variant, limit: int = SN_FILE_LIMIT) -> Dictionary:
    if name == "own-readings.json" and value is Dictionary:
        var own: Dictionary = (value as Dictionary).duplicate(true)
        own["normal_track_pointer"] = {"revision": "r6_bounded_repeated_motion_real_hover_only",
            "same_source_reacquisition_only": true, "original_gui_and_acquire_proofs_retained": true,
            "extra_normal_mouse_motion_count": _r4_hover_motion_count,
            "zero_dispatch_retry_count": _r4_zero_dispatch_retries,
            "witnesses": _r4_pointer_witnesses,
            "223_cause_not_retrospectively_proven": true}
        return super._sn_write_artifact(name, own, limit)
    return super._sn_write_artifact(name, value, limit)


func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
    if purpose != "human_track_purchase_commodity":
        return await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
    # Track identity is not a personal-hand card lease. Keep original empty id.
    if not card_id.is_empty() or purchase_source.is_empty() or purchase_receipt_start < 0:
        return _goods_fail("R4 commodity gesture requires original source and empty hand lease")
    if not _sn_remaining("same_source_commodity_hover"):
        return false
    var deadline: int = mini(_sn_phase_deadline, _deadline_msec)
    _r4_witness("before_same_source_prepare", control, purchase_source)
    var actual: Control = await _r4_prepare_same_source_hover(purchase_source, deadline)
    if not is_instance_valid(actual):
        return false
    var trace_start: int = _input_trace.size()
    var receipts_start: int = _loop_receipts.size()
    var accepted: bool = await super._loop_click(actual, purpose, require_pressed, "", target, purchase_source, purchase_receipt_start)
    _r4_witness("after_original_normal_click", actual, purchase_source)
    if not _sn_remaining("after_same_source_commodity_click"):
        return false
    if accepted:
        return true
    # Never compensate a genuine dispatch or an accepted/rejected acquire.
    # Base may also return before trace append when no live control existed.
    if not _r4_no_dispatch_since(trace_start, receipts_start) or not _r4_source_is_current(purchase_source):
        return false
    _r4_zero_dispatch_retries += 1
    actual = await _r4_prepare_same_source_hover(purchase_source, deadline)
    if not is_instance_valid(actual):
        return false
    # Preparation awaits frames; recheck right before any second real dispatch.
    if not _r4_no_dispatch_since(trace_start, receipts_start) or not _r4_source_is_current(purchase_source):
        _r4_witness("zero_dispatch_retry_became_ineligible", actual, purchase_source)
        return false
    accepted = await super._loop_click(actual, purpose, require_pressed, "", target, purchase_source, purchase_receipt_start)
    _r4_witness("after_single_zero_dispatch_retry", actual, purchase_source)
    if not _sn_remaining("after_single_zero_dispatch_retry"):
        return false
    return accepted


func _r4_source_is_current(source: Dictionary) -> bool:
    if not is_instance_valid(_screen) or _loop_phase() != "submission" or str(_runtime.get("_phase")) != "submission":
        return false
    var id: String = str(source.get("instance_id", ""))
    if id.is_empty():
        return false
    var current: Dictionary = _screen.call("_current_track_item", id) as Dictionary
    return current.get("instance_id") == id and current.get("card_kind") == "commodity_card" and current.get("claimable") == true \
        and current.get("card_definition_id", current.get("definition_id")) == source.get("card_definition_id", source.get("definition_id")) \
        and current.get("local_slot_index") == source.get("local_slot_index")


func _r4_same_source_widget(source: Dictionary) -> Control:
    if not _r4_source_is_current(source):
        return null
    var rail: Control = _screen.find_child("TrackRail", true, false) as Control
    if not is_instance_valid(rail):
        return null
    for child in rail.get_children():
        if child is Control and is_instance_valid(child) and not child.is_queued_for_deletion() and child.has_method("payload"):
            var payload: Dictionary = child.call("payload") as Dictionary
            if payload.get("instance_id") == source.get("instance_id") and payload.get("card_kind") == "commodity_card" \
                    and payload.get("claimable") == true and payload.get("card_definition_id", payload.get("definition_id")) == source.get("card_definition_id", source.get("definition_id")):
                return child as Control
    return null


func _r4_prepare_same_source_hover(source: Dictionary, shared_deadline: int) -> Control:
    if not await _sn_ready(shared_deadline):
        return null
    # Hidden validation uses Input.parse_input_event; observe its real GUI hit.
    # root.get_mouse_position is recorded only, never forced by OS cursor warp.
    var deadline: int = mini(shared_deadline, Time.get_ticks_msec() + 1500)
    var previous_center: Vector2 = Vector2(-1, -1)
    var intended_motion_center: Vector2 = Vector2(-1, -1)
    var stable_frames: int = 0
    var motions: int = 0
    while Time.get_ticks_msec() < deadline:
        var actual: Control = _r4_same_source_widget(source)
        if not is_instance_valid(actual):
            _r4_witness("same_source_missing_before_button", actual, source)
            _goods_fail("same current own commodity source/widget unavailable before normal button; no replacement SKU")
            return null
        var centre: Vector2 = actual.get_global_rect().get_center()
        # Offscreen Window hover is frame-local: resend a real motion each frame,
        # bounded to32 and1500ms. A remembered point never substitutes GUI hit.
        if motions >= 32:
            break
        _push_mouse_motion(centre, Vector2.ZERO)
        intended_motion_center = centre
        _r4_hover_motion_count += 1
        motions += 1
        await process_frame
        if Time.get_ticks_msec() >= deadline:
            break
        actual = _r4_same_source_widget(source)
        var hovered: Control = root.gui_get_hovered_control()
        var hit: bool = is_instance_valid(actual) and _loop_control_live(actual) and not _goods_track_handoff_active() \
            and is_instance_valid(hovered) and (hovered == actual or actual.is_ancestor_of(hovered))
        if is_instance_valid(actual):
            centre = actual.get_global_rect().get_center()
            hit = hit and intended_motion_center.distance_to(centre) <= 1.0
        stable_frames = stable_frames + 1 if hit and centre.distance_to(previous_center) <= 0.5 else 0
        previous_center = centre
        if stable_frames >= 2:
            _r4_witness("same_source_actual_hover_stable_intended_event_coordinate", actual, source)
            return actual
    var latest: Control = _r4_same_source_widget(source)
    _r4_witness("same_source_hover_bounded_failure", latest, source)
    _goods_fail("same-source normal hover not live/hit/stable within1500ms and original90s/600s deadlines; actual witness retained")
    return null


func _r4_no_dispatch_since(trace_start: int, receipt_start: int) -> bool:
    for i in range(receipt_start, _loop_receipts.size()):
        if (_loop_receipts[i] as Dictionary).get("intent_kind") == "track.acquire":
            return false # Rejected authority receipts also prohibit replay.
    if _input_trace.size() == trace_start:
        return true # Original base returned before any pointer/button dispatch.
    if _input_trace.size() != trace_start + 1:
        return false
    var trace: Dictionary = _input_trace[trace_start] as Dictionary
    return trace.get("purpose") == "human_track_purchase_commodity" and trace.get("live_hover_and_lease_before_down") == false \
        and trace.get("mouse_release_dispatched") == false and int(trace.get("mouse_down", -1)) == 0 and int(trace.get("mouse_up", -1)) == 0 \
        and int(trace.get("pressed", -1)) == 0 and int(trace.get("button_down", -1)) == 0 and int(trace.get("button_up", -1)) == 0 \
        and (trace.get("gui_states", []) as Array).is_empty()


func _r4_rect(rect: Rect2) -> Dictionary:
    return {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y}


func _r4_witness(stage: String, card: Control, source: Dictionary) -> void:
    if _r4_pointer_witnesses.size() >= 24:
        _goods_fail("R4 finite24 pointer witness cap reached")
        return
    var hovered: Control = root.gui_get_hovered_control()
    var valid: bool = is_instance_valid(card)
    var row: Dictionary = {"stage": stage, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec,
        "source_id": source.get("instance_id"), "definition_id": source.get("card_definition_id", source.get("definition_id")),
        "source_current_own_claimable": _r4_source_is_current(source), "instance_valid": valid,
        "published_phase": _loop_phase(), "owner_phase": str(_runtime.get("_phase")), "batch": _loop_batch(),
        "screen_publication_pending": bool(_screen.get("_v076_publication_controls_pending")),
        "actual_mouse_position": {"x": root.get_mouse_position().x, "y": root.get_mouse_position().y},
        "hovered_path": str(hovered.get_path()) if is_instance_valid(hovered) and hovered.is_inside_tree() else "",
        "hovered_class": hovered.get_class() if is_instance_valid(hovered) else "",
        "current_input_count": _input_trace.size(), "current_local_receipt_count": _loop_receipts.size(),
        "pace": (_screen.get("_pacing_state") as Dictionary).get("effective_multiplier"), "track_handoff_active": _goods_track_handoff_active()}
    var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
    var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
    row["gate"] = {"consumer_pending": pending.get("consumer_pending"), "buffered_input_count": pending.get("buffered_input_count"),
        "publication_pending": publication.get("pending"), "fault": pending.get("fault_reason", publication.get("fault_reason", ""))}
    if valid:
        row["instance_id"] = card.get_instance_id()
        row["path"] = str(card.get_path()) if card.is_inside_tree() else ""
        row["rect"] = _r4_rect(card.get_global_rect())
        row["live"] = _loop_control_live(card)
        row["own_centre_eligible"] = _goods_track_offer_center_live(card)
        row["scale"] = {"x": card.scale.x, "y": card.scale.y}
        row["mouse_filter"] = card.mouse_filter
        row["hover_matches_card_or_child"] = is_instance_valid(hovered) and (hovered == card or card.is_ancestor_of(hovered))
        var clips: Array[Dictionary] = []
        var ancestor: Node = card.get_parent()
        while is_instance_valid(ancestor):
            if ancestor is Control and (ancestor as Control).clip_contents:
                var clip: Rect2 = (ancestor as Control).get_global_rect()
                clips.append({"path": str(ancestor.get_path()), "rect": _r4_rect(clip),
                    "contains_full_card": clip.encloses(card.get_global_rect()), "contains_centre": clip.has_point(card.get_global_rect().get_center())})
            ancestor = ancestor.get_parent()
        row["clip_ancestors"] = clips
    _r4_pointer_witnesses.append(row)
    if JSON.stringify(_r4_pointer_witnesses).to_utf8_buffer().size() > 32768:
        _goods_fail("R4 finite32KiB pointer witness cap exceeded; original artifact caps retained")
