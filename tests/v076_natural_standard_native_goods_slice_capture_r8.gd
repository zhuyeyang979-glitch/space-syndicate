extends "res://tests/v076_natural_standard_native_goods_slice_capture_r3.gd"

# Test-only R8 (R7 lossless writer retained): preserve R3 economy/targets/proofs and its 90s/600s deadlines.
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
        return _goods_fail("R4 needs100 current production + six original parents + exact R3 parent + R8 self, strict108 bindings")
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
        # Artifact encoding only: preserve the COMPLETE original UTF8 JSON.
        var original_text: String = JSON.stringify(own)
        var original_bytes: PackedByteArray = original_text.to_utf8_buffer()
        if original_bytes.is_empty() or original_bytes.size() > SN_TOTAL_LIMIT:
            _goods_fail("bounded complete own JSON exceeds1MiB before compression; no unlimited inflate")
            return {"accepted": false, "name": name, "original_utf8_bytes": original_bytes.size()}
        var compressed: PackedByteArray = original_bytes.compress(FileAccess.COMPRESSION_DEFLATE)
        var restored: PackedByteArray = compressed.decompress(original_bytes.size(), FileAccess.COMPRESSION_DEFLATE)
        if compressed.is_empty() or restored != original_bytes or restored.get_string_from_utf8() != original_text:
            _goods_fail("complete own UTF8 DEFLATE byte-exact roundtrip failed")
            return {"accepted": false, "name": name}
        var counts: Dictionary = {}
        for key in own:
            if own[key] is Array:
                counts[str(key)] = (own[key] as Array).size()
        var decoded_original_text: String = JSON.stringify(JSON.parse_string(original_text))
        var envelope: Dictionary = {"schema": "V076StandardNativeOwnDeflateEnvelopeV1",
            "semantic_schema": own.get("schema", ""), "encoding": "zlib-deflate-base64",
            "original_utf8_bytes": original_bytes.size(), "original_sha256": original_text.sha256_text(),
            "canonical_decoded_original_sha256": decoded_original_text.sha256_text(),
            "compressed_bytes": compressed.size(), "payload_base64": Marshalls.raw_to_base64(compressed),
            "original_component_counts": counts, "complete_prewrite_byte_roundtrip_equal": true,
            "omitted_rows": 0, "sample_and_event_order_preserved": true,
            "maximum_envelope_utf8_bytes": limit, "maximum_artifact_total_bytes": SN_TOTAL_LIMIT,
            "maximum_decoded_utf8_bytes": SN_TOTAL_LIMIT,
            "scope": "test artifact storage only; no collection/assertion/gameplay/performance change"}
        var reference: Dictionary = super._sn_write_artifact(name, envelope, limit)
        if reference.get("accepted") == true:
            var reread: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(reference.get("path", ""))))
            if not reread is Dictionary or not _r8_check_deflate_own(reread as Dictionary, original_bytes):
                _goods_fail("complete own DEFLATE envelope readback differs; original192KiB cap unchanged")
                reference["accepted"] = false
            else:
                reference["encoding"] = "zlib-deflate-base64"
                reference["expanded_complete_readback_equal"] = true
                reference["original_utf8_bytes"] = original_bytes.size()
                reference["expanded_sha256"] = original_text.sha256_text()
                reference["canonical_decoded_original_sha256"] = decoded_original_text.sha256_text()
        return reference
    return super._sn_write_artifact(name, value, limit)


func _r8_check_deflate_own(envelope: Dictionary, expected: PackedByteArray) -> bool:
    var size: int = int(envelope.get("original_utf8_bytes", -1))
    if envelope.get("schema") != "V076StandardNativeOwnDeflateEnvelopeV1" or envelope.get("encoding") != "zlib-deflate-base64" \
            or size < 1 or size > SN_TOTAL_LIMIT or size != expected.size():
        return false
    var compressed: PackedByteArray = Marshalls.base64_to_raw(str(envelope.get("payload_base64", "")))
    if compressed.is_empty() or compressed.size() != int(envelope.get("compressed_bytes", -1)):
        return false
    var decoded: PackedByteArray = compressed.decompress(size, FileAccess.COMPRESSION_DEFLATE)
    if decoded != expected:
        return false
    var text: String = decoded.get_string_from_utf8()
    var data: Variant = JSON.parse_string(text)
    if not data is Dictionary or text.to_utf8_buffer() != decoded or text.sha256_text() != envelope.get("original_sha256"):
        return false
    var counts: Dictionary = {}
    for key in data as Dictionary:
        if (data as Dictionary)[key] is Array:
            counts[str(key)] = ((data as Dictionary)[key] as Array).size()
    # JSON numbers parse as floats. Dictionary equality compares Variant types,
    # so integer array sizes and equivalent parsed numeric metadata differ.
    # Preserve exact key/cardinality/value checks without truncating counts.
    var reported: Variant = envelope.get("original_component_counts")
    if not reported is Dictionary:
        return false
    var reported_counts: Dictionary = reported as Dictionary
    if reported_counts.size() != counts.size():
        return false
    for key in counts:
        var reported_value: Variant = reported_counts.get(key)
        if typeof(reported_value) != TYPE_INT and typeof(reported_value) != TYPE_FLOAT:
            return false
        if float(reported_value) != float(counts[key]):
            return false
    return JSON.stringify(data).sha256_text() == envelope.get("canonical_decoded_original_sha256") \
        and envelope.get("complete_prewrite_byte_roundtrip_equal") == true and int(envelope.get("omitted_rows", -1)) == 0


func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
    if purpose == "normal_settlement_acknowledge":
        # A visible button is still moving while the real settlement Tween runs.
        # Wait for its actual finish, then prime only this same live button.
        # No DOWN/UP exists yet: this is not retrying a dispatched input.
        var ready_deadline: int = mini(_sn_phase_deadline, _deadline_msec)
        while Time.get_ticks_msec() < ready_deadline and is_instance_valid(_screen):
            if str(_screen.get("_final_settlement_active_receipt_id")).is_empty() and _screen.get("_final_settlement_presentation_tween") == null:
                break
            await process_frame
        if not is_instance_valid(control) or not str(_screen.get("_final_settlement_active_receipt_id")).is_empty() or _screen.get("_final_settlement_presentation_tween") != null:
            return _goods_fail("real FinalSettlement animation did not finish in original budget")
        var hover_deadline: int = mini(ready_deadline, Time.get_ticks_msec() + 1500)
        var prior_rect: Rect2 = Rect2()
        var stable: int = 0
        var normal_motions: int = 0
        while Time.get_ticks_msec() < hover_deadline and normal_motions < 32 and is_instance_valid(control) and _loop_control_live(control):
            var rect: Rect2 = control.get_global_rect()
            _push_mouse_motion(rect.get_center(), Vector2.ZERO)
            normal_motions += 1
            await process_frame
            var hovered: Control = root.gui_get_hovered_control()
            var current: Rect2 = control.get_global_rect()
            var same_rect: bool = current.is_equal_approx(prior_rect)
            var actual_hover: bool = is_instance_valid(hovered) and (hovered == control or control.is_ancestor_of(hovered))
            stable = stable + 1 if same_rect and actual_hover else 0
            prior_rect = current
            if stable >= 2:
                break
        if stable < 2:
            return _goods_fail("settlement same live button hover did not stabilize before any click")
        return await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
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


func _r7_lossless_own_projection(original: Dictionary) -> Dictionary:
    var compact: Dictionary = original.duplicate(true)
    var counts: Dictionary = {}
    var originals: Dictionary = {}
    var pool: Dictionary = {}
    var field_paths: Array[String] = []
    _r7_visit_diagnostic_fields(compact, counts, originals, pool, field_paths, false)
    _r7_visit_diagnostic_fields(compact, counts, originals, pool, field_paths, true)
    var restored: Dictionary = _r7_expand(compact, pool) as Dictionary
    var original_text: String = JSON.stringify(original)
    var restored_text: String = JSON.stringify(restored)
    # JSON parse makes numbers floating-point (e.g.0 ->0.0 on stringify).
    # Use the same parse/stringify on BOTH readback comparison operands.
    var decoded_original_text: String = JSON.stringify(JSON.parse_string(original_text))
    if original_text != restored_text:
        _goods_fail("R7 lossless projection cannot restore exact original UTF8 JSON; no event pruning allowed")
    var component_counts: Dictionary = {}
    for key in original:
        if original[key] is Array:
            component_counts[str(key)] = (original[key] as Array).size()
    compact["shared_diagnostic_values"] = pool
    compact["report_projection"] = {"schema": "V076StandardNativeOwnLosslessDiagnosticInternV1",
        "original_utf8_bytes": original_text.to_utf8_buffer().size(), "original_sha256": original_text.sha256_text(),
        "canonical_decoded_original_sha256": decoded_original_text.sha256_text(),
        "canonical_decoded_original_utf8_bytes": decoded_original_text.to_utf8_buffer().size(),
        "expanded_sha256": restored_text.sha256_text(), "expanded_exact_json_equal": original_text == restored_text,
        "original_component_counts": component_counts, "shared_value_count": pool.size(), "field_paths": field_paths,
        "policy": "only equal diagnostic subtrees >=256bytes shared by exact JSON content; no sample/event/quantity/proof removed",
        "changed_state_is_separate_value": true, "array_order_preserved": true,
        "sample_stocks_totals_GDP_cash_assets_and_warehouse_sales_inline": true,
        "all_acquisition_install_native_consumption_paid_resolution_lock_refresh_and_play_proofs_inline": true,
        "maximum_file_bytes_unchanged": SN_FILE_LIMIT, "maximum_total_bytes_unchanged": SN_TOTAL_LIMIT}
    return compact


func _r7_visit_diagnostic_fields(data: Dictionary, counts: Dictionary, originals: Dictionary, pool: Dictionary, paths: Array[String], encode: bool) -> void:
    for category in ["readings", "physical_samples"]:
        var rows: Array = data.get(category, []) as Array
        for index in range(rows.size()):
            if not rows[index] is Dictionary:
                continue
            var row: Dictionary = rows[index] as Dictionary
            var sample: Dictionary = row.get("own_sample", {}) as Dictionary if category == "readings" else row
            for field in ["actual_product_definition", "actual_owned_facility_facts", "facilities", "warehouse_facts", "warehouse_rates"]:
                if sample.has(field):
                    var prefix: String = "%s[].%s%s" % [category, "own_sample." if category == "readings" else "", field]
                    if encode:
                        sample[field] = _r7_intern(sample[field], counts, originals, pool)
                        if not paths.has(prefix):
                            paths.append(prefix)
                    else:
                        _r7_count(sample[field], counts, originals)
            if category != "readings":
                continue
            var timechain: Dictionary = row.get("warehouse_timechain", {}) as Dictionary
            if timechain.has("actual_paid_changes"):
                if encode:
                    timechain["actual_paid_changes"] = _r7_intern(timechain["actual_paid_changes"], counts, originals, pool)
                    if not paths.has("readings[].warehouse_timechain.actual_paid_changes"):
                        paths.append("readings[].warehouse_timechain.actual_paid_changes")
                else:
                    _r7_count(timechain["actual_paid_changes"], counts, originals)
            var local_ui: Dictionary = row.get("local_UI", {}) as Dictionary
            for field in ["preview_text", "preview_tooltip", "details_text"]:
                if local_ui.has(field):
                    if encode:
                        local_ui[field] = _r7_intern(local_ui[field], counts, originals, pool)
                        var prefix: String = "readings[].local_UI.%s" % field
                        if not paths.has(prefix):
                            paths.append(prefix)
                    else:
                        _r7_count(local_ui[field], counts, originals)


func _r7_count(value: Variant, counts: Dictionary, originals: Dictionary) -> void:
    if value is Dictionary and (value as Dictionary).has("_r7_shared_ref"):
        _goods_fail("R7 reserved reference key occurs in raw diagnostics")
        return
    var encoded: String = JSON.stringify(value)
    if encoded.to_utf8_buffer().size() >= 256:
        var id: String = encoded.sha256_text()
        if originals.has(id) and JSON.stringify(originals[id]) != encoded:
            _goods_fail("R7 content SHA collision; diagnostic values not merged")
            return
        originals[id] = value
        counts[id] = int(counts.get(id, 0)) + 1
    if value is Dictionary:
        for child in (value as Dictionary).values():
            _r7_count(child, counts, originals)
    elif value is Array:
        for child in value as Array:
            _r7_count(child, counts, originals)


func _r7_intern(value: Variant, counts: Dictionary, originals: Dictionary, pool: Dictionary) -> Variant:
    var encoded: String = JSON.stringify(value)
    var bytes: int = encoded.to_utf8_buffer().size()
    var id: String = encoded.sha256_text()
    var repeats: int = int(counts.get(id, 0))
    # Reference+table overhead must leave a conservative positive saving.
    if bytes >= 256 and repeats >= 2 and (bytes - 90) * repeats - bytes - 70 >= 32:
        pool[id] = originals[id]
        return {"_r7_shared_ref": id}
    if value is Dictionary:
        var dictionary: Dictionary = {}
        for key in value as Dictionary:
            dictionary[key] = _r7_intern((value as Dictionary)[key], counts, originals, pool)
        return dictionary
    if value is Array:
        var array: Array = []
        for child in value as Array:
            array.append(_r7_intern(child, counts, originals, pool))
        return array
    return value


func _r7_expand(value: Variant, pool: Dictionary) -> Variant:
    if value is Dictionary:
        var dictionary: Dictionary = value as Dictionary
        if dictionary.has("_r7_shared_ref"):
            if dictionary.size() != 1 or typeof(dictionary.get("_r7_shared_ref")) != TYPE_STRING or not pool.has(dictionary["_r7_shared_ref"]):
                _goods_fail("R7 malformed/missing diagnostic reference; cannot claim complete evidence")
                return {}
            # Pool stores complete raw values, never references to itself.
            return pool[dictionary["_r7_shared_ref"]]
        var expanded: Dictionary = {}
        for key in dictionary:
            expanded[key] = _r7_expand(dictionary[key], pool)
        return expanded
    if value is Array:
        var expanded_rows: Array = []
        for child in value as Array:
            expanded_rows.append(_r7_expand(child, pool))
        return expanded_rows
    return value


func _r7_check_expanded(saved: Dictionary) -> bool:
    var metadata: Dictionary = saved.get("report_projection", {}) as Dictionary
    var pool: Dictionary = saved.get("shared_diagnostic_values", {}) as Dictionary
    var body: Dictionary = saved.duplicate(false)
    body.erase("report_projection")
    body.erase("shared_diagnostic_values")
    var expanded: Dictionary = _r7_expand(body, pool) as Dictionary
    var text: String = JSON.stringify(expanded)
    return metadata.get("expanded_exact_json_equal") == true and text.sha256_text() == metadata.get("canonical_decoded_original_sha256") \
        and text.to_utf8_buffer().size() == int(metadata.get("canonical_decoded_original_utf8_bytes", -1))

const R8_SCOPE := "production_sales_payment_terminal_with_warehouse_counterexample"
var _r8_allow_terminal: bool = false
var _r8_restarting: bool = false
var _r8_scope_pass: bool = false
var _r8_terminal_pass: bool = false
var _r8_restart_pass: bool = false
var _r8_old_terminal: Dictionary = {}
var _r8_new_genesis: Dictionary = {}
var _r8_warehouse_observations: Array[Dictionary] = []
var _r8_terminal_pause_skips: Array[Dictionary] = []

func _sn_drive() -> bool:
    var core: Object = _goods_core()
    if not is_instance_valid(core):
        return _goods_fail("explicit standard candidate did not create a Native Core")
    _goods_core_instance = core.get_instance_id()
    _goods_session = str(_runtime.get("_v076_commodity_session"))
    for unused_batch in range(_loop_max_batches):
        if _loop_phase() != "submission" and not await _loop_wait_for_submission():
            return false
        if _r8_allow_terminal and str(_runtime.get("_phase")) == "settled":
            return await _r8_terminal_and_restart()
        _sn_new_phase()
        if not await _loop_set_speed("PauseButton", 0) or not _goods_goal_pending():
            return false
        _second_observe_draw()
        if _second_purchase.is_empty() and _sn_visible_warehouse():
            if not _sn_remaining("normal_paid_warehouse_purchase") or not await _pressure_buy_warehouse():
                return false
            _sn_record("warehouse_actual_bought_to_discard")
        for claim in range(2):
            if _goods_claims.size() >= 2:
                break
            if not _sn_remaining("visible_matching_claim") or not await _goods_claim_visible():
                break
        if not _failures.is_empty():
            return false
        var counts: Dictionary = _pressure_counts(_pressure_view())
        if int(counts.get("production", 0)) >= 1 and not _sn_production_interval_read:
            if not await _sn_observe("actual_production_interval_before_demand", 200):
                return false
            _sn_production_interval_read = true
        if int(counts.get("production", 0)) >= 1 and int(counts.get("demand", 0)) >= 1 and not _sn_sale_passed:
            _sn_pair_passed = _sn_verify_pair_and_consumes()
            if not _sn_pair_passed or not await _sn_observe("actual_matching_sales_before_asset_refresh", 200):
                return false
            var completed: Dictionary = _pressure_view().get("completed_gdp_milli", {}) as Dictionary
            _sn_sale_passed = _chapter_expect(int(completed.get("industry", 0)) >= GoodsAsset.DEFAULT_GDP_MILLI_PER_ASSET and _sn_matching_sales_exist(), "real product sales earn unchanged asset threshold before lock")
            _sn_refresh_required = _sn_sale_passed
            if not _sn_sale_passed:
                return false
        # A third same-SKU is optional and still comes from the real own rail.
        # The original two-card matching/consumption proof must pass first.
        # No third offer is invented; equal1P1D never promises warehouse sale.
        if _sn_pair_passed and _goods_claims.size() == 2:
            if not _sn_remaining("optional_actual_third_same_SKU_claim"):
                return false
            var previous_claims: int = _goods_claims.size()
            await _goods_claim_visible()
            if not _failures.is_empty():
                return false
            if _goods_claims.size() > previous_claims:
                _sn_record("optional_third_same_SKU_actually_claimed")
        if _sn_pair_passed and _goods_claims.size() == 3 and _goods_queues.size() == 2 and _sn_install_available("demand"):
            if not _sn_remaining("optional_normal_second_demand_install") or not await _goods_install_visible("demand"):
                return false
        if int(counts.get("production", 0)) < 1 and _sn_install_available("production"):
            if not _sn_remaining("normal_production_install") or not await _goods_install_visible("production"):
                return false
        # Read the actual production interval first; zero stock is not called a buffer.
        if int(counts.get("production", 0)) >= 1 and _sn_production_interval_read and int(counts.get("demand", 0)) < 1 and _sn_install_available("demand"):
            if not _sn_remaining("normal_demand_install") or not await _goods_install_visible("demand"):
                return false
        for unused_play in range(5):
            if _goods_queue_size() >= 5:
                break
            if not _sn_remaining("actual_starter_or_paid_facility_choice") or not await _pressure_wait_published():
                return false
            var play_before: int = _loop_plays.size()
            var income_ready: bool = _sn_sale_passed and int((_chapter_local_assets().get("values", {}) as Dictionary).get("industry", 0)) >= 1
            var attempted: bool = false
            if income_ready:
                attempted = await _loop_try_play(_loop_batch())
            else:
                attempted = await _goods_try_preparation_play(_loop_batch())
            if not attempted:
                break
            if _loop_plays.size() > play_before:
                var play: Dictionary = _loop_plays.back()
                if _goods_region.is_empty() and play.get("actual_primary_color") == "industry" and (play.get("target", {}) as Dictionary).get("facility_type") in ["factory", "market"]:
                    _goods_region = str((play.get("target", {}) as Dictionary).get("target_region_id", ""))
        if not _chapter_expect(_goods_queue_size() > 0, "every preparation resolves genuine legal action, not empty random-supply wait"):
            _sn_record("actual_no_legal_preparation_action")
            return false
        if not _sn_remaining("normal_fixed_lock_and_full_batch") or not await _goods_lock_and_resolve("standard_native_nonempty", _sn_refresh_required):
            return false
        _sn_refresh_required = false
        _loop_completed_batches += 1
        if _goods_queues.size() == 3 and _sn_extra_demand_proof.is_empty() and not _sn_verify_extra_demand():
            return false
        for value in _pressure_view().get("warehouse_buffers", []) as Array:
            var fact: Dictionary = value as Dictionary
            if fact.get("owner_id") == str(_runtime.call("local_player_id")) and fact.get("industry_id") == "industry" and fact.get("region_id") == _goods_region:
                _pressure_warehouse_id = str(fact.get("facility_id", ""))
        _sn_record("actual_standard_nonempty_batch_complete")
        if not _pressure_warehouse_id.is_empty() and not _sn_paid_built:
            _sn_paid_built = _sn_verify_paid_warehouse()
            if not _sn_paid_built:
                return false
        if _sn_paid_built:
            _r8_allow_terminal = _sn_pair_passed and _sn_sale_passed
            _r8_record_warehouse("actual_full_batch_warehouse_counterexample")
            if not _sn_verify_local_dto("actual_same_viewer_before_terminal"):
                return false
            if str(_runtime.get("_phase")) == "settled":
                return await _r8_terminal_and_restart()
        # Keep resolving actual nonempty submissions, at most the original12.
        # A zero warehouse sale remains unqualified; it never becomes slice PASS.
    _sn_record("bounded_standard_terminal_not_reached")
    return _goods_fail("original12 nonempty batches did not reach required standard terminal and normal legacy restart")


func _sn_ready(deadline: int, control_name: String = "") -> bool:
    if not _r8_allow_terminal or str(_runtime.get("_phase")) != "settled":
        return await super._sn_ready(deadline, control_name)
    # Expected terminal is test-only. No playable-control requirement applies.
    while Time.get_ticks_msec() < deadline and Time.get_ticks_msec() < _deadline_msec:
        var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
        var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
        if not str(pending.get("fault_reason", "")).is_empty() or not str(publication.get("fault_reason", "")).is_empty():
            return _goods_fail("expected terminal has a real pending/publication fault")
        if pending.get("consumer_pending") != true and int(pending.get("buffered_input_count", 0)) == 0 and publication.get("pending") != true and not bool(_screen.get("_v076_publication_controls_pending")) and _loop_phase() == "settled":
            return _chapter_expect((_runtime.get("_v076_chapter_start_contract") as Dictionary).is_empty(), "expected standard terminal remains nonchapter")
        await process_frame
    return _goods_fail("expected standard terminal publication did not drain within original phase budget")


func _loop_set_speed(name: String, multiplier: int) -> bool:
    if _r8_allow_terminal and name == "PauseButton" and multiplier == 0 and str(_runtime.get("_phase")) == "settled":
        if not _sn_remaining("expected_terminal_no_pause_input") or not await _sn_ready(_sn_phase_deadline):
            return false
        _r8_terminal_pause_skips.append({"phase": _loop_phase(), "batch": _loop_batch(),
            "reason": "settled owner needs no normal Pause input", "normal_input_needed": false,
            "simulated_pressed": false, "input_trace_count": _input_trace.size()})
        return true
    return await super._loop_set_speed(name, multiplier)


func _goods_goal_pending() -> bool:
    if _r8_allow_terminal and str(_runtime.get("_phase")) == "settled":
        return _chapter_expect(_loop_phase() == "settled" and (_runtime.get("_v076_chapter_start_contract") as Dictionary).is_empty(), "expected standard terminal keeps ordinary rules and empty chapter")
    return super._goods_goal_pending()


func _loop_wait_for_submission() -> bool:
    if not _r8_allow_terminal:
        return await super._loop_wait_for_submission()
    _sn_new_phase()
    var maintenance_finished: bool = false
    var resumed: bool = false
    while _sn_remaining("next_submission_or_expected_standard_terminal"):
        var phase: String = _loop_phase()
        if str(_runtime.get("_phase")) == "settled":
            return await _sn_ready(_sn_phase_deadline)
        if phase == "submission":
            return await _sn_ready(_sn_phase_deadline, "PauseButton")
        if phase == "failed" or str(_runtime.get("_phase")) == "failed":
            return _goods_fail("actual owner failed while awaiting standard terminal")
        if not await _sn_ready(_sn_phase_deadline):
            return false
        if phase == "maintenance":
            var pacing: Dictionary = _screen.get("_pacing_state") as Dictionary
            if int(pacing.get("requested_multiplier", 0)) == 0 and not resumed:
                if not await _loop_set_speed("Speed4xButton", 4):
                    return false
                resumed = true
            var finish: Button = _visible_button("FinishMaintenanceButton")
            if not maintenance_finished and finish != null and _loop_control_live(finish):
                var receipt_start: int = _loop_receipts.size()
                if not await _loop_click(finish, "standard_normal_maintenance_finish_once") or not await _loop_wait_receipt(receipt_start, "maintenance.finish"):
                    return false
                maintenance_finished = true
        await process_frame
    return false


func _goods_lock_and_resolve(purpose: String, require_income: bool) -> bool:
    if not await super._goods_lock_and_resolve(purpose, require_income):
        return false
    if _r8_pair_proof_salt.is_empty():
        _r8_pair_proof_salt = Crypto.new().generate_random_bytes(32)
    if _r8_pair_proof_salt.size() != 32:
        return _goods_fail("test OS Crypto salt unavailable; do not fall back to Game RNG")
    var state: Dictionary = _runtime.get("_facility_state") as Dictionary
    var queue: Array = state.get("authority_queue", []) as Array
    var receipts: Array = state.get("resolution_receipts", []) as Array
    var complete: bool = state.get("status") == "resolved" and not queue.is_empty() and queue.size() == receipts.size()
    var seen: Dictionary = {}
    var queue_ids: Array[String] = []
    var receipt_ids: Array[String] = []
    var rows: Array[Dictionary] = []
    for index in range(queue.size()):
        var action: Dictionary = (queue[index] as Dictionary).get("action", {}) as Dictionary
        var receipt: Dictionary = receipts[index] as Dictionary if index < receipts.size() else {}
        var action_id: String = str(action.get("action_id", ""))
        var receipt_id: String = str(receipt.get("action_id", ""))
        var id_equal: bool = not action_id.is_empty() and action_id == receipt_id
        var unique: bool = not seen.has(action_id)
        complete = complete and id_equal and unique
        seen[action_id] = true
        queue_ids.append(action_id)
        receipt_ids.append(receipt_id)
        # Commit the exact action/source identity without exporting either ID,
        # actor, target, card definition, source color, or salt.
        rows.append({"index": index, "identity_fingerprint": _r8_pair_commitment("action_source", [
                action_id, action.get("source_card_instance_id")]),
            "action_receipt_equal": id_equal, "action_unique": unique,
            "outcome_id": receipt.get("outcome_id"),
            "asset_reservation_consumed": receipt.get("asset_reservation_consumed")})
    if not _chapter_expect(complete and seen.size() == queue.size(), "entire real full-batch authority queue pairs once in order with every resolution receipt"):
        return false
    var queue_fingerprint: String = _r8_pair_commitment("ordered_action_ids", queue_ids)
    var receipt_fingerprint: String = _r8_pair_commitment("ordered_action_ids", receipt_ids)
    if not _chapter_expect(not queue_fingerprint.is_empty() and queue_fingerprint == receipt_fingerprint, "opaque full ordered queue and receipt commitments match after exact runtime identity checks"):
        return false
    if not _goods_batches.is_empty():
        _goods_batches.back()["full_ordered_receipt_pairing"] = {
            "queue_count": queue.size(), "receipt_count": receipts.size(), "unique_action_count": seen.size(),
            "complete": complete, "queue_order_fingerprint": queue_fingerprint,
            "receipt_order_fingerprint": receipt_fingerprint,
            "raw_action_ids_exported": false, "raw_private_source_ids_exported": false,
            "test_salt_persisted": false, "game_rng_consumed": false, "rows": rows}
    return true

func _r8_record_warehouse(stage: String) -> void:
    var view: Dictionary = _pressure_view()
    var actor: String = str(_runtime.call("local_player_id"))
    var stocks: Array[Dictionary] = []
    var sales: Array[Dictionary] = []
    var buffers: Array[Dictionary] = []
    var received: int = 0
    var sold: int = 0
    var available: int = 0
    var positive_sale: bool = false
    for value in view.get("stocks", []) as Array:
        var stock: Dictionary = value as Dictionary
        if stock.get("facility_id") == _pressure_warehouse_id and stock.get("product_id") == SN_PRODUCT:
            stocks.append(stock.duplicate(true))
            received += int(stock.get("received_quanta", 0))
            sold += int(stock.get("sold_quanta", 0))
            available += int(stock.get("available_quanta", 0))
    for value in view.get("sale_receipts", []) as Array:
        var sale: Dictionary = value as Dictionary
        if sale.get("seller_owner_id") == actor and sale.get("product_id") == SN_PRODUCT and sale.get("source_facility_id") == _pressure_warehouse_id:
            sales.append(sale.duplicate(true))
            positive_sale = positive_sale or (int(sale.get("quantity_quanta", 0)) > 0 and int(sale.get("gdp_milli", 0)) > 0)
    for value in view.get("warehouse_buffers", []) as Array:
        var buffer: Dictionary = value as Dictionary
        if buffer.get("owner_id") == actor and buffer.get("facility_id") == _pressure_warehouse_id:
            buffers.append(buffer.duplicate(true))
    var qualified: bool = received > 0 and sold > 0 and positive_sale
    _sn_warehouse_sale = qualified
    _r8_warehouse_observations.append({"stage": stage, "batch": _loop_batch(),
        "world_tick": view.get("world_tick", -1), "runtime_current_tick_gate": _flow.call("pending_submission_tick_snapshot"),
        "owner_id": actor, "facility_id": _pressure_warehouse_id, "product_id": SN_PRODUCT,
        "received_quanta": received, "sold_quanta": sold, "available_quanta": available,
        "stocks": stocks, "sale_receipts": sales, "warehouse_buffers": buffers,
        "qualified": qualified, "zero_sale_counterexample": sold == 0 and not positive_sale,
        "fullCandidate": false, "prior229_overall_FAIL_retained": true})


func _r8_terminal_and_restart() -> bool:
    _sn_new_phase()
    if not _r8_allow_terminal or not _sn_pair_passed or not _sn_sale_passed or not _sn_paid_built or not await _sn_ready(_sn_phase_deadline):
        return _goods_fail("required real matching/sale/payment proof absent before expected terminal")
    _r8_record_warehouse("actual_standard_terminal_warehouse_counterexample")
    var snap: Dictionary = (_screen.get("_v075_snapshot") as Dictionary).duplicate(true)
    var final: Dictionary = (snap.get("final_settlement", {}) as Dictionary).duplicate(true)
    var old_match_id: String = str(snap.get("match_id", ""))
    var chapter: Dictionary = _runtime.get("_v076_chapter_start_contract") as Dictionary
    var target: int = int(_runtime.call("_victory_target"))
    var condition: String = str(_runtime.call("_runtime_victory_condition_id"))
    _r8_terminal_pass = _chapter_expect(not old_match_id.is_empty() and _loop_phase() == "settled" and str(_runtime.get("_phase")) == "settled" and chapter.is_empty() and not final.is_empty() and target == maxi(6, _loop_players * 2) and condition == "v075.public_facility_network_threshold", "real nonchapter ordinary standard threshold reaches public final settlement")
    if not _r8_terminal_pass:
        return false
    _sn_record("actual_old_native_terminal_before_new_run")
    _r8_old_terminal = {"old_main_instance_id": _application.get_instance_id(),
        "old_flow_instance_id": _flow.get_instance_id(), "old_owner_instance_id": _runtime.get_instance_id(),
        "match_id": old_match_id, "session_id": str(_runtime.get("_v076_commodity_session")),
        "published_phase": _loop_phase(), "actual_owner_phase": str(_runtime.get("_phase")),
        "batch": _loop_batch(), "chapter_contract_empty": chapter.is_empty(),
        "standard_victory_target": target, "standard_victory_condition": condition,
        "public_progress_points": snap.get("public_progress_points"), "published_standard_settlement": final,
        "own_assets": _chapter_local_assets(), "own_sample": _pressure_sample("old_native_terminal"),
        "current_tick_gate": _flow.call("pending_submission_tick_snapshot"),
        "publication_gate": _flow.call("projection_publication_snapshot"),
        "warehouse_purchase_batch": _second_purchase.get("batch", -1),
        "warehouse_draw_batch": _second_draw_batch, "warehouse_hand_visible_batch": _second_hand_visible_batch,
        "warehouse_built": _sn_paid_built, "warehouse_sale": _sn_warehouse_sale,
        "recorded_before_Main_replacement": true, "Core_and_Gate_clocks_recorded_separately": true}
    _sn_end = _r8_old_terminal.duplicate(true)
    # R3 _run does not initialize the older loop helper's first-match field.
    _loop_first_match_id = old_match_id
    _r8_restarting = true
    var global_deadline: int = _deadline_msec
    _deadline_msec = mini(global_deadline, _sn_phase_deadline)
    var restarted: bool = await _loop_start_next_game()
    _deadline_msec = global_deadline
    _r8_restarting = false
    _r8_restart_pass = restarted and _r8_new_genesis.get("verified") == true
    _r8_scope_pass = _r8_terminal_pass and _r8_restart_pass and _failures.is_empty()
    return _r8_scope_pass and _sn_remaining("normal_legacy_restart_complete")


func _loop_start_normal_game(restarted: bool) -> bool:
    if _r8_restarting:
        var mode: OptionButton = _screen.find_child("StandardEconomicModeOption", true, false) as OptionButton
        if mode == null or mode.get_item_metadata(mode.selected) != "legacy":
            return _goods_fail("new Main ordinary setup did not reset economic mode to legacy")
    # Match IDs are deterministic seed+owner-local sequence; a fresh Owner
    # resets its sequence. Choose a different next seed via the normal input,
    # recording this actual config. Do not claim same-seed restart uniqueness.
    var first_seed: int = _sn_seed
    if _r8_restarting:
        _sn_seed = first_seed + 1 if first_seed < 2147483647 else first_seed - 1
    var started: bool = await super._loop_start_normal_game(restarted)
    _sn_seed = first_seed # Initial-game manifest/strategy seed stays truthful.
    if not started:
        return false
    if not _r8_restarting:
        return true
    if not await _sn_ready(_sn_phase_deadline, "PauseButton") or not await _loop_set_speed("PauseButton", 0):
        return false
    var snap: Dictionary = _screen.get("_v075_snapshot") as Dictionary
    var new_match_id: String = str(snap.get("match_id", ""))
    var policy: String = str(_runtime.get("_v076_commodity_policy"))
    var dto: Dictionary = _flow.call("local_commodity_display_snapshot") as Dictionary
    var chapter: Dictionary = _runtime.get("_v076_chapter_start_contract") as Dictionary
    var verified: bool = _application.get_instance_id() != int(_r8_old_terminal.get("old_main_instance_id", 0)) and _flow.get_instance_id() != int(_r8_old_terminal.get("old_flow_instance_id", 0)) and _runtime.get_instance_id() != int(_r8_old_terminal.get("old_owner_instance_id", 0)) and not new_match_id.is_empty() and not str(_r8_old_terminal.get("match_id", "")).is_empty() and new_match_id != str(_r8_old_terminal.get("match_id", "")) and _loop_phase() == "submission" and policy == "legacy_facility_proxy" and _runtime.get("_v076_commodity_core") == null and _runtime.get("_v076_commodity_bridge") == null and str(_runtime.get("_v076_commodity_session")).is_empty() and dto.is_empty() and chapter.is_empty()
    _r8_new_genesis = {"verified": verified, "new_main_instance_id": _application.get_instance_id(),
        "new_flow_instance_id": _flow.get_instance_id(), "new_owner_instance_id": _runtime.get_instance_id(),
        "match_id": new_match_id, "phase": _loop_phase(), "batch": _loop_batch(),
        "economic_policy": policy, "Native_Core_absent": _runtime.get("_v076_commodity_core") == null,
        "Native_bridge_absent": _runtime.get("_v076_commodity_bridge") == null,
        "Native_session_empty": str(_runtime.get("_v076_commodity_session")).is_empty(),
        "local_commodity_DTO_empty": dto.is_empty(), "chapter_contract_empty": chapter.is_empty(),
        "normal_configuration": _normal_configuration.duplicate(true), "next_seed_chosen_via_normal_input": true, "same_seed_restart_qualified": false,
        "normal_pointer_start": true, "Save_or_Continue_tested": false}
    return _chapter_expect(verified, "actual new Main starts different nonempty match with ordinary legacy economics and no old Native state")


func _finish() -> void:
    if _sn_finalizing:
        return
    _sn_finalizing = true
    if not _capture_root.is_empty():
        # Never query old Native Core through the new Legacy Main.
        if _r8_old_terminal.is_empty() and is_instance_valid(_runtime):
            _sn_record("actual_R8_failure_boundary_before_terminal")
            _sn_end = {"published_phase": _loop_phase(), "actual_owner_phase": str(_runtime.get("_phase")),
                "batch": _loop_batch(), "current_tick_gate": _flow.call("pending_submission_tick_snapshot"),
                "publication_gate": _flow.call("projection_publication_snapshot"),
                "own_sample": _pressure_sample("R8_failure_boundary") if is_instance_valid(_goods_core()) else {}}
        else:
            _sn_end = _r8_old_terminal.duplicate(true)
        if not _sn_bindings_path.is_empty() and _sn_source_refs.size() == 1:
            _sn_source_gate("after")
        var inputs: Dictionary = _sn_write_artifact("normal-inputs.json", _input_trace)
        var receipts: Dictionary = _sn_write_artifact("local-receipts.json", _loop_receipts)
        var own_data: Dictionary = {"schema": "V076StandardNativeOwnEvidenceR8",
            "readings": _sn_readings, "actual_own_supply": _goods_supply,
            "actual_acquisitions": _goods_claims, "actual_warehouse_purchase": _second_purchase,
            "actual_effective_facility_choices": _sn_strategy_decisions, "actual_optional_extra_demand": _sn_extra_demand_proof,
            "actual_owner_private_lifecycle": _second_lifecycle, "actual_install_queues": _goods_queues,
            "actual_selection_proofs": _goods_selection_proofs, "actual_paid_resolution": _second_resolution_evidence,
            "actual_native_consumptions": _goods_native_consumes,
            "actual_GDP_lock_refresh": _goods_refresh_proof, "actual_batches": _goods_batches,
            "actual_plays": _loop_plays, "physical_samples": _pressure_samples,
            "actual_old_Native_terminal": _r8_old_terminal, "actual_new_Legacy_genesis": _r8_new_genesis,
            "warehouse_counterexamples": _r8_warehouse_observations, "terminal_no_Pause_input": _r8_terminal_pause_skips}
        var readings: Dictionary = _sn_write_artifact("own-readings.json", own_data)
        readings["component_counts"] = {"readings": _sn_readings.size(), "claims": _goods_claims.size(),
            "batches": _goods_batches.size(), "plays": _loop_plays.size(), "warehouse_observations": _r8_warehouse_observations.size()}
        if _sn_status == "PASS" and (Time.get_ticks_msec() >= _deadline_msec or Time.get_ticks_msec() >= _sn_phase_deadline):
            _goods_fail("R8 final source/readback exceeded original90s/600s budgets")
        if not _r8_scope_pass or not _failures.is_empty():
            _sn_status = "FAIL"
        var manifest: Dictionary = {"schema": "V076NaturalStandardNativeTerminalScopeR8",
            "status": _sn_status, "scope": R8_SCOPE, "scope_PASS": _sn_status == "PASS" and _r8_scope_pass,
            "fullCandidate": false, "source_epoch": _sn_epoch, "source_before_after": _sn_source_refs,
            "checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "actual_Main": MAIN_SCENE,
            "driver_revision": "r8r4_thin_modal_witness_private_identity_deflate_evidence",
            "normal_UI_candidate_mode": SN_PROFILE_ID, "normal_menu_action": _sn_menu_route, "chapter": false,
            "seed": _sn_seed, "player_count": _loop_players, "region_count": 16,
            "actual_genesis": _sn_genesis, "actual_old_Native_terminal": _sn_end, "actual_new_Legacy_genesis": _r8_new_genesis,
            "actual_full_batch_count": _goods_batches.size(), "actual_stage_count": _sn_phase_count,
            "milestones": {"production_matching": _sn_pair_passed, "real_sale_GDP": _sn_sale_passed,
                "paid_warehouse": _sn_paid_built, "warehouse_in_out_sale": _sn_warehouse_sale,
                "standard_terminal": _r8_terminal_pass, "normal_legacy_restart": _r8_restart_pass},
            "warehouse_sale_qualified": _sn_warehouse_sale, "warehouse_counterexample_count": _r8_warehouse_observations.size(),
            "prior229_overall_FAIL_retained": true, "prior229_own_readings_cap_FAIL_retained": true, "prior232_overall_FAIL_retained": true,
            "terminal_modal_failure_witness": _r8_modal_failure_witness, "pairing_identity_privacy": "per-test OS Crypto salt, not persisted; no Game RNG",
            "normal_inputs": inputs, "local_receipts": receipts, "own_readings": readings,
            "wall_msec": Time.get_ticks_msec() - _started_msec, "maximum_wall_seconds": 600,
            "maximum_phase_seconds": 90, "maximum_nonempty_batches": _loop_max_batches,
            "artifact_count": _sn_artifact_count, "artifact_total_bytes": _sn_artifact_bytes,
            "sidecar_file_limit_bytes": SN_FILE_LIMIT, "total_limit_bytes": SN_TOTAL_LIMIT,
            "direct_gameplay_command_count": 0, "runtime_state_injection_count": 0, "fixture_progress_count": 0,
            "frame_readback_count": 0, "realtime_video_count": 0, "human_fun_proven": false, "FPS_acceptance": false,
            "standard_terminal_qualified": _r8_terminal_pass, "cross_instance_save_restore_qualified": false,
            "Save_Continue_qualified": false, "visual_acceptance": false, "net_warehouse_profit_proven": false,
            "full_warehouse_qualified": false, "strict_same_tick_causal_comparison": false,
            "limits": ["scope PASS covers actual production/sale/payment/standard terminal/normal legacy restart only",
                "warehouse zero sale remains qualified=false; prior229 overall FAIL is retained",
                "Core world tick and runtime gate tick are separate observed clocks",
                "original90s phase600s global12 nonempty batches and artifact caps remain",
                "normal New Run tests legacy reset; Save/Continue remains unsupported by this test",
                "no rival private state exported or used for decisions"], "failures": _failures}
        var text: String = JSON.stringify(manifest)
        if text.to_utf8_buffer().size() > SN_FILE_LIMIT or _sn_artifact_bytes + text.to_utf8_buffer().size() > SN_TOTAL_LIMIT:
            _goods_fail("R8 finite manifest exceeded unchanged192KiB/1MiB cap")
            manifest = {"schema": "V076NaturalStandardNativeTerminalScopeR8", "status": "FAIL", "scope": R8_SCOPE,
                "scope_PASS": false, "fullCandidate": false, "source_epoch": _sn_epoch, "source_before_after": _sn_source_refs,
                "normal_inputs": inputs, "local_receipts": receipts, "own_readings": readings,
                "old_terminal_recorded": not _r8_old_terminal.is_empty(), "new_legacy_verified": _r8_restart_pass,
                "warehouse_sale_qualified": _sn_warehouse_sale, "original_manifest_bytes": text.to_utf8_buffer().size(), "failures": _failures}
            text = JSON.stringify(manifest)
            _sn_status = "FAIL"
        var file: FileAccess = FileAccess.open(_capture_root.path_join("manifest.json"), FileAccess.WRITE)
        if file == null:
            _goods_fail("R8 manifest E write failed")
            _sn_status = "FAIL"
        else:
            file.store_string(text)
            file.close()
            if FileAccess.get_file_as_string(_capture_root.path_join("manifest.json")) != text:
                _goods_fail("R8 manifest full UTF8 readback mismatch")
                _sn_status = "FAIL"
    else:
        _sn_status = "FAIL"
    print("STANDARD_NATIVE_SLICE|status=%s|scope=%s|scope_PASS=%s|fullCandidate=false|checks=%d|passed=%d|failures=%d|source_epoch=%s|pair=%s|sale=%s|warehouse=%s|ware_sale=%s|terminal=%s|restart=%s" % [_sn_status, R8_SCOPE, _sn_status == "PASS" and _r8_scope_pass, _chapter_checks, _chapter_passed_checks, _failures.size(), _sn_epoch, _sn_pair_passed, _sn_sale_passed, _sn_paid_built, _sn_warehouse_sale, _r8_terminal_pass, _r8_restart_pass])
    await _frames(2)
    quit(0 if _sn_status == "PASS" else 1)


var _r8_modal_failure_witness: Dictionary = {}
var _r8_pair_proof_salt: PackedByteArray = PackedByteArray()


func _loop_start_next_game() -> bool:
    # Observe exactly the old Screen, including when a later restart stage fails.
    # No new waits/polls/frames/captures; inherited normal gestures stay unchanged.
    var old_screen: Control = _screen
    var old_screen_id: int = old_screen.get_instance_id()
    var started: int = Time.get_ticks_msec()
    var accepted: bool = await super._loop_start_next_game()
    if not accepted:
        _r8_modal_failure_witness = _r8_thin_modal_witness(old_screen, old_screen_id, Time.get_ticks_msec() - started)
    return accepted


func _r8_thin_modal_witness(screen: Control, old_screen_id: int, elapsed: int) -> Dictionary:
    var result: Dictionary = {"schema": "V076TerminalModalFailureThinWitnessV1",
        "sampled_after_inherited_false_before_manifest": true,
        "old_screen_instance_id": old_screen_id, "old_screen_alive": is_instance_valid(screen),
        "elapsed_msec": elapsed, "original_phase_deadline_msec": _sn_phase_deadline,
        "original_global_deadline_msec": _deadline_msec,
        "new_poll_count": 0, "new_frame_readback_count": 0, "raw_snapshot_exported": false}
    if not is_instance_valid(screen):
        return result
    var overlay: Control = screen.find_child("SettlementOverlay", true, false) as Control
    var close: Button = screen.find_child("SettlementClose", true, false) as Button
    result["overlay"] = _r8_thin_control_witness(overlay)
    result["close_button"] = _r8_thin_control_witness(close)
    # These are already computed by production's existing drain poll.
    # Do NOT call _final_settlement_theater_snapshot or force a new poll here.
    var theater: Dictionary = screen.get("_pending_final_settlement_last_theater_debug") as Dictionary
    result["pending_final"] = {
        "pending_projection_nonempty": not (screen.get("_pending_final_settlement") as Dictionary).is_empty(),
        "generation": screen.get("_pending_final_settlement_generation"),
        "check_scheduled": screen.get("_pending_final_settlement_check_scheduled"),
        "deadline_msec": screen.get("_pending_final_settlement_deadline_msec"),
        "present_count": screen.get("_pending_final_settlement_present_count"),
        "cancel_count": screen.get("_pending_final_settlement_cancel_count"),
        "timeout_count": screen.get("_pending_final_settlement_timeout_count"),
        "publication_controls_pending": screen.get("_v076_publication_controls_pending")}
    result["last_computed_theater"] = _r8_thin_values(theater, [
        "drained", "arrangement_drained", "card_table_drained", "component_drained", "director_drained",
        "director_queued_cue_count", "card_table_active_receipt_count",
        "pending_deck_acquisition_count", "pending_deck_discard_count", "deferred_deck_lifecycle_count"])
    var arrangement: Dictionary = theater.get("arrangement", {}) as Dictionary
    result["last_computed_arrangement"] = _r8_thin_values(arrangement, [
        "pending_render_count", "active_transition_count", "pending_source_transition_count",
        "inflight_source_transition_count", "pending_anchor_transition_count",
        "inflight_anchor_transition_count", "resolution_queue_count", "resolution_stage",
        "resolution_window_active", "resolution_prestart_failure_count"])
    result["last_computed_arrangement"]["current_receipt_empty"] = str(arrangement.get("resolution_current_receipt_id", "missing")).is_empty()
    # Export only counts/emptiness for existing component collections.
    for field in ["_v076_screen_steps_input", "_facility_animation_active_receipts",
        "_track_animation_active_receipts", "_track_animation_receipt_by_scroll_sequence",
        "_combat_animation_active_receipts", "_pending_deck_acquisition_contexts",
        "_pending_deck_discard_receipts", "_deferred_deck_lifecycle_receipts",
        "_card_table_presentation_active_receipts", "_card_table_presentation_surface_receipt_by_token"]:
        var value: Variant = screen.get(field)
        result[field + "_count"] = value.size() if value is Array or value is Dictionary else -1
    result["deck_lifecycle_serial_active_receipt_empty"] = str(screen.get("_deck_lifecycle_serial_active_receipt_id")).is_empty()
    result["card_table_counts"] = {
        "queued": screen.get("_card_table_presentation_queued_count"),
        "finished": screen.get("_card_table_presentation_finished_count"),
        "surface_started": screen.get("_card_table_presentation_surface_started_count"),
        "surface_finished": screen.get("_card_table_presentation_surface_finished_count")}
    result["director_current_kind_histogram"] = _r8_thin_director_kinds(screen.get("_presentation_animation_director") as Node)
    return result


func _r8_thin_values(source: Dictionary, keys: Array) -> Dictionary:
    var result: Dictionary = {}
    for key in keys:
        var value: Variant = source.get(key)
        if value == null or value is bool or value is int or value is float or value is String:
            result[key] = value
    return result


func _r8_thin_control_witness(control: Control) -> Dictionary:
    if not is_instance_valid(control):
        return {"exists": false}
    var rect: Rect2 = control.get_global_rect()
    var clipped: bool = false
    var clip_count: int = 0
    var ancestor: Node = control.get_parent()
    while ancestor != null:
        if ancestor is Control and (ancestor as Control).clip_contents:
            clip_count += 1
            clipped = clipped or not (ancestor as Control).get_global_rect().encloses(rect)
        ancestor = ancestor.get_parent()
    return {"exists": true, "inside_tree": control.is_inside_tree(),
        "visible": control.visible, "visible_in_tree": control.is_visible_in_tree(),
        "disabled": (control as Button).disabled if control is Button else null,
        "live": _loop_control_live(control), "mouse_filter": control.mouse_filter,
        "rect": {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y},
        "rect_has_area": rect.has_area(), "viewport_encloses_rect": root.get_visible_rect().encloses(rect),
        "clipped_by_ancestor": clipped, "clipping_ancestor_count": clip_count,
        "clip_contents": control.clip_contents}


func _r8_pair_commitment(tag: String, value: Variant) -> String:
    # OS cryptographic entropy only. No randomize/randi/Game RNG is used.
    # Salt stays in this test's memory, never in a manifest, sidecar, or log.
    var context := HashingContext.new()
    if context.start(HashingContext.HASH_SHA256) != OK:
        _goods_fail("opaque pair commitment initialization failed")
        return ""
    context.update(_r8_pair_proof_salt)
    context.update(JSON.stringify([tag, value]).to_utf8_buffer())
    return context.finish().hex_encode()




func _r8_thin_director_kinds(director: Node) -> Dictionary:
    # Current count-only observation, intentionally separate from cached theater.
    # No animation_debug_snapshot/catalog/performance/full queued body is built.
    if not is_instance_valid(director):
        return {"exists": false}
    var queued: Array = director.get("_queued_cues") as Array
    var finished: Array = director.get("_finished_cues") as Array
    var public_catalog_kinds: Dictionary = director.get("_cue_by_id") as Dictionary
    var histogram: Dictionary = {}
    for value in queued:
        var cue: Dictionary = value as Dictionary
        var kind: String = str(cue.get("cue_id", ""))
        # Export only existing static catalog names, never arbitrary receipt IDs.
        if not public_catalog_kinds.has(kind):
            kind = "unknown_catalog_kind"
        histogram[kind] = int(histogram.get(kind, 0)) + 1
    return {"exists": true, "sampled_current_once": true,
        "cached_theater_tick_equivalence_asserted": false,
        "queued_count": queued.size(), "finished_count": finished.size(),
        "queued_catalog_kind_counts": histogram,
        "raw_receipt_ids_exported": false, "raw_queued_cue_bodies_exported": false}
