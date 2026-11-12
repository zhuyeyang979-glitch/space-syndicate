extends "res://tests/v076_natural_second_submission_transition_capture.gd"

const TRACK_FENCE_REPORT_LIMIT := 12 * 1024

var _track_fence_baseline := OS.get_cmdline_user_args().has("--track-fence-baseline")
var _track_fence_capture: Dictionary = {}
var _track_ready_capture: Dictionary = {}
var _track_fence_hover_attempts := 0
var _track_fence_flow_only_frames := 0
var _track_fence_live_offer_frames := 0


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if started and not process_frame.is_connected(_watch_track_fence):
		process_frame.connect(_watch_track_fence)
	return started


func _watch_track_fence() -> void:
	if not _track_fence_capture.is_empty() or _track_fence_hover_attempts >= 8 \
			or not is_instance_valid(_runtime) or not is_instance_valid(_screen) or not is_instance_valid(_flow) \
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	if _loop_batch() != 2 or _loop_phase() != "submission" or _goods_claims.size() != 1 or _goods_product.is_empty():
		return
	var publication := _flow.call("projection_publication_snapshot") as Dictionary
	var steps := _screen.call("screen_projection_steps_snapshot") as Dictionary
	var visible := _screen.get("_v075_snapshot") as Dictionary
	var flow_view := _flow.get("_v076_last_published_snapshot") as Dictionary
	if not bool(publication.get("pending", false)) or bool(steps.get("pending", false)) or bool(steps.get("input_hold", false)) \
			or visible.get("phase") != "submission" or int(visible.get("batch_number", -1)) != 2 \
			or flow_view.get("phase") != "submission" or int(flow_view.get("batch_number", -1)) != 2:
		return
	_track_fence_flow_only_frames += 1
	var rail := _screen.get("_track_rail") as Control
	if not is_instance_valid(rail):
		return
	for child in rail.get_children():
		var card := child as V074TrackCardButton
		if not is_instance_valid(card) or not _loop_control_live(card):
			continue
		var offer := card.payload()
		if offer.get("card_kind") != "commodity_card" or not bool(offer.get("claimable", false)) or offer.get("card_definition_id") != _goods_product:
			continue
		var current := _screen.call("_current_track_item", str(offer.get("instance_id", ""))) as Dictionary
		if current.get("instance_id") != offer.get("instance_id") or not bool(current.get("claimable", false)):
			continue
		_track_fence_live_offer_frames += 1
		_track_fence_hover_attempts += 1
		var point := card.get_global_rect().get_center()
		_push_mouse_motion(point, Vector2.ZERO)
		Input.flush_buffered_events()
		var hovered := root.gui_get_hovered_control()
		var live := is_instance_valid(hovered) and (hovered == card or card.is_ancestor_of(hovered))
		if live and bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)):
			_probe_track_fence_pointer(card, offer, point, publication, steps)
		return


func _probe_track_fence_pointer(card: V074TrackCardButton, offer: Dictionary, point: Vector2, publication: Dictionary, steps: Dictionary) -> void:
	var observed := {"down": 0, "up": 0}
	var intents: Array[Dictionary] = []
	var gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var key := "down" if (event as InputEventMouseButton).pressed else "up"
			observed[key] = int(observed[key]) + 1
	var intent := func(request: Dictionary) -> void:
		if request.get("intent_kind") == "track.acquire":
			intents.append({
				"intent_id": request.get("intent_id"),
				"source_instance_id": (request.get("parameters", {}) as Dictionary).get("source_instance_id"),
			})
	card.gui_input.connect(gui)
	_screen.connect(&"application_intent_requested", intent)
	var actor := str(_runtime.call("local_player_id"))
	var before_cash: Variant = _goods_cash_remaining(actor)
	var before_inventory := _track_fence_inventory()
	var before_selection := _track_fence_selection()
	var label := str(card.get_meta("human_claimability_label", ""))
	var badge := card.get("_badge") as Label
	var badge_text := badge.text if is_instance_valid(badge) else ""
	var receipt_start := _loop_receipts.size()
	_push_mouse_button(point, true)
	Input.flush_buffered_events()
	_push_mouse_button(point, false)
	Input.flush_buffered_events()
	if is_instance_valid(card):
		card.gui_input.disconnect(gui)
	_screen.disconnect(&"application_intent_requested", intent)
	_track_fence_capture = {
		"source_instance_id": offer.get("instance_id"), "definition_id": offer.get("card_definition_id"),
		"batch": _loop_batch(), "process_frame": Engine.get_process_frames(), "point": str(point),
		"publication": publication, "screen_steps_pending": steps.get("pending"), "screen_input_hold": steps.get("input_hold"),
		"actual_hover": true, "actual_down": observed["down"], "actual_up": observed["up"],
		"human_claimability_label": label, "badge_text": badge_text, "intents": intents, "receipt_start": receipt_start,
		"cash_unchanged": _goods_cash_remaining(actor) == before_cash,
		"inventory_unchanged": _track_fence_inventory() == before_inventory,
		"selection_before": before_selection,
		"selection_after": _track_fence_selection(),
		"selection_unchanged": _track_fence_selection() == before_selection,
		"last_drawn_frame": Engine.get_frames_drawn(),
	}
	_save_track_fence_still("track-before-publication-release.png")


func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	if purpose == "human_track_purchase_commodity" and not _track_fence_capture.is_empty() \
			and _track_ready_capture.is_empty() and purchase_source.get("instance_id") == _track_fence_capture.get("source_instance_id"):
		var publication := _flow.call("projection_publication_snapshot") as Dictionary
		var steps := _screen.call("screen_projection_steps_snapshot") as Dictionary
		_track_ready_capture = {
			"source_instance_id": purchase_source.get("instance_id"),
			"label": str(control.get_meta("human_claimability_label", "")),
			"pending": publication.get("pending"), "screen_input_hold": steps.get("input_hold"),
			"process_frame": Engine.get_process_frames(), "last_drawn_frame": Engine.get_frames_drawn(),
		}
		_save_track_fence_still("track-after-publication-release.png")
	return await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)


func _save_track_fence_still(file_name: String) -> void:
	var path := _capture_root.path_join(file_name)
	if not path.begins_with("E:/SpaceSyndicateData/evidence/") or FileAccess.file_exists(path):
		_fail("Track publication screenshot destination differs")
		return
	var screenshot := root.get_texture().get_image()
	if screenshot == null or screenshot.get_size() != Vector2i(1280, 800) or screenshot.save_png(path) != OK:
		_fail("actual Track viewport screenshot could not be recorded")


func _track_fence_inventory() -> Array[String]:
	var result: Array[String] = []
	for row in _goods_owned_cards():
		result.append(str((row as Dictionary).get("instance_id", "")))
	result.sort()
	return result


func _track_fence_selection() -> Array[String]:
	var track := _screen.get("_selected_track_item") as Dictionary
	return [
		str(_screen.get("_selected_card_id")), str(_screen.get("_current_action_mode")),
		str(track.get("instance_id", "")), str(_screen.get("_current_action_source_surface")),
		str(_screen.get("_track_purchase_hover_source_id")), str(_screen.get("_track_card_activation_count")),
		var_to_str(_screen.get("_pending_confirm_binding")),
	]


func _finish() -> void:
	if _finished:
		return
	if process_frame.is_connected(_watch_track_fence):
		process_frame.disconnect(_watch_track_fence)
	var before_release_receipts: Array[Dictionary] = []
	var accepted_after_release: Dictionary = {}
	if not _track_fence_capture.is_empty():
		var emitted := _track_fence_capture.get("intents", []) as Array
		for entry: Dictionary in _loop_receipts.slice(int(_track_fence_capture["receipt_start"])):
			for candidate: Dictionary in emitted:
				if entry.get("intent_id") == candidate.get("intent_id"):
					before_release_receipts.append(entry)
		for claim: Dictionary in _goods_claims:
			var source := claim.get("source", {}) as Dictionary
			if claim.get("batch") == 2 and source.get("instance_id") == _track_fence_capture["source_instance_id"]:
				accepted_after_release = claim.get("source_transition_evidence", {}) as Dictionary
	if _chapter_status == "PASS":
		if _track_fence_capture.is_empty() or _track_fence_capture.get("actual_down") != 1 or _track_fence_capture.get("actual_up") != 1:
			_fail("no exact live Track pointer gesture during authentic Flow-only submission publication")
		else:
			var emitted := _track_fence_capture.get("intents", []) as Array
			if _track_fence_baseline:
				if _track_fence_capture.get("human_claimability_label") != "可取得" or emitted.size() != 1 or before_release_receipts.size() != 1 \
						or before_release_receipts[0].get("accepted") != false or before_release_receipts[0].get("reason_code") != "projection_publication_pending":
					_fail("old live Track affordance did not reproduce one real publication rejection")
			elif _track_fence_capture.get("human_claimability_label") != "同步中" or not emitted.is_empty() \
					or not bool(_track_fence_capture.get("cash_unchanged", false)) or not bool(_track_fence_capture.get("inventory_unchanged", false)) \
					or not bool(_track_fence_capture.get("selection_unchanged", false)):
				_fail("busy Track offer did not show sync and preserve state without dispatch")
			if _track_ready_capture.get("label") != "可取得" or _track_ready_capture.get("pending") != false or _track_ready_capture.get("screen_input_hold") != false:
				_fail("same Track card did not visibly reopen before the later deliberate claim")
			if not bool(accepted_after_release.get("verified", false)) or int(accepted_after_release.get("new_destination_count", 0)) != 1:
				_fail("ordinary later claim did not commit the same Track offer into exactly one inventory instance")
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("track-publication-fence.json")
		var report := {
			"schema": "V076TrackPublicationFenceV1", "baseline": _track_fence_baseline,
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"busy_gesture": _track_fence_capture, "busy_receipts": before_release_receipts,
			"ready_gesture": _track_ready_capture,
			"same_offer_accepted_after_release": accepted_after_release, "hover_attempts": _track_fence_hover_attempts,
			"flow_only_frames": _track_fence_flow_only_frames, "live_offer_frames": _track_fence_live_offer_frames,
		}
		var encoded := JSON.stringify(report) + "\n"
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > TRACK_FENCE_REPORT_LIMIT:
			_fail("bounded Track publication fence proof cannot be persisted")
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("Track publication fence path unavailable")
			else:
				file.store_string(encoded)
				file.close()
	await super._finish()
