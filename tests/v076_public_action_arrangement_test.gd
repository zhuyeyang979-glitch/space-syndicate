extends SceneTree

const ArrangementScene := preload(
	"res://scenes/ui/v075/V075PublicActionArrangement.tscn"
)

var _checks := 0
var _failures: Array[String] = []
var _mini_moves: Dictionary = {}
var _mini_ghosts: Dictionary = {}
var _mini_focus: Dictionary = {}
var _mini_observer: Callable


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	if "--drawer-width-only" in OS.get_cmdline_user_args():
		await _run_drawer_width_only()
		return
	var requested_locale := OS.get_environment("V076_ARRANGEMENT_TEST_LOCALE")
	if not requested_locale.is_empty():
		if requested_locale not in ["en", "zh_Hans"]:
			_expect(false, "the requested arrangement test locale is supported")
			_finish()
			return
		TranslationServer.set_locale(requested_locale)
	var arrangement := ArrangementScene.instantiate()
	root.add_child(arrangement)
	await process_frame
	_watch_mini(arrangement)
	var dropped: Array[Dictionary] = []
	arrangement.card_drop_requested.connect(
		func(payload: Dictionary) -> void:
			dropped.append(payload.duplicate(true))
	)
	arrangement.apply_public_arrangement(
		[
			{
				"id": "pending.a",
				"resolution_id": -1,
				"lane": "queue",
				"kind": "queue",
				"label": "匿名行动",
				"owner_hint": "匿名",
				"state": "等待提交",
				"active": false,
			},
			{
				"id": "active.b",
				"resolution_id": 0,
				"lane": "active",
				"kind": "active",
				"label": "设施行动",
				"owner_hint": "你",
				"state": "正在结算",
				"active": true,
			},
			{
				"id": "history.c",
				"resolution_id": 1,
				"lane": "history",
				"kind": "history",
				"label": "军队行动",
				"owner_hint": "匿名",
				"state": "已结算",
				"active": false,
			},
		],
		"30秒·悬停",
		"按权威顺序排列",
		"匿名身份保持隐藏。"
	)
	await process_frame
	var debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(int(debug.get("entry_count", 0)) == 3, "arrangement renders pending/active/history entries")
	_expect(int(debug.get("queue_count", 0)) == 1, "pending queue lane remains visible")
	_expect(int(debug.get("active_count", 0)) == 1, "active lane remains visible")
	_expect(int(debug.get("history_count", 0)) == 1, "history lane remains visible")
	_expect(not bool(debug.get("has_private_text", true)), "arrangement keeps private tokens out of rendered text")
	await create_timer(1.18).timeout
	debug = arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(bool(debug.get("submission_window_active", false)), "submission window remains active past the legacy peek timeout")
	_expect(bool(debug.get("public_arrangement_expanded", false)), "public cards remain inspectable for the submission window")

	arrangement.apply_public_arrangement(
		[{
			"id": "active.b",
				"lane": "active",
				"kind": "active",
			"label": "设施行动",
			"owner_hint": "你",
			"state": "正在结算",
		}],
		"匿名轮转结算",
		"当前行动",
		"匿名身份保持隐藏。"
	)
	await process_frame
	debug = arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(int(debug.get("arrangement_animation_count", 0)) >= 1, "arrangement transition animates")

	arrangement.begin_drag_drop_mode()
	await process_frame
	var drop_rect := arrangement.drag_drop_rect() as Rect2
	_expect(drop_rect.has_area(), "real drag mode exposes a bounded drop rectangle")
	var local_drop: Vector2 = arrangement.get_global_transform().affine_inverse() * drop_rect.get_center()
	arrangement._drop_data(local_drop, {
		"drag_type": "v073_card",
		"payload": {"instance_id": "card.local.1", "definition_id": "facility.factory.life.rank_1"},
	})
	_expect(dropped.size() == 1, "valid drag payload emits one drop signal")
	arrangement._drop_data(local_drop, {
		"drag_type": "invalid",
		"payload": {"instance_id": "card.local.2"},
	})
	_expect(dropped.size() == 1, "invalid drag payload is rejected")
	arrangement.end_drag_drop_mode()

	var move_before := int((arrangement.arrangement_debug_snapshot() as Dictionary).get(
		"card_move_animation_count",
		0
	))
	arrangement.register_card_source_transition(
		"card.local.transition",
		{},
		Rect2(Vector2(20.0, 20.0), Vector2(96.0, 128.0))
	)
	arrangement.apply_public_arrangement(
		[{
			"id": "pending.transition",
			"presentation_correlation_id": "public.card.transition",
			"source_receipt": "queue.transition",
			"card_instance_id": "card.local.transition",
			"target_type": "区域",
			"card_definition_id": "facility.factory.life.rank_1",
			"viewer_owned": true,
			"card_face_mode": "face",
			"projection_role": "public_pending_card",
			"lane": "pending",
			"kind": "pending",
			"label": "工厂",
			"owner_hint": "你",
			"state": "等待提交",
		}],
		"30秒·悬停",
		"按权威顺序排列",
		"匿名身份保持隐藏。"
	)
	await process_frame
	await process_frame
	var move_after := int((arrangement.arrangement_debug_snapshot() as Dictionary).get(
		"card_move_animation_count",
		0
	))
	_expect(
		move_after == move_before + 1,
		"registered human source starts one visible move when its target row appears"
	)
	arrangement.register_card_source_transition(
		"card.local.transition",
		{},
		Rect2(Vector2(20.0, 20.0), Vector2(96.0, 128.0))
	)
	await process_frame
	_expect(
		int((arrangement.arrangement_debug_snapshot() as Dictionary).get(
			"card_move_animation_count",
			0
		)) == move_after,
		"duplicate receipt registration does not replay the same card move"
	)

	await create_timer(0.45).timeout
	var own_sample := _mini_measure(_mini_face(arrangement, "public.card.transition"))
	_assert_mini_sample(own_sample, "own rail", true)
	_expect(own_sample.get("chips") == [_text_for_test("区域", "Region"), _text_for_test("等待提交", "To submit")], "own fixture target and existing public state stay distinct")
	_expect((own_sample.get("payload", {}) as Dictionary).get("card_instance_id") == "card.local.transition", "own rail keeps exact original card identity")
	arrangement.set_source_anchor_rects({"ai_seat_01": Rect2(20.0, 20.0, 96.0, 128.0)})
	var ai_entry := {"id": "mini.ai.back", "presentation_correlation_id": "public.mini.ai.back", "source_receipt": "queue.mini.ai.back", "source_anchor": "ai_seat_01", "card_face_mode": "back", "projection_role": "public_pending_card", "lane": "pending", "kind": "pending", "label": "匿名牌", "owner_hint": "匿名", "state": "QUEUED", "detail": "公开顺序结算", "target_type": "公开顺序"}
	arrangement.apply_public_arrangement([ai_entry], "30秒·悬停", "公开队列", "匿名身份保持隐藏。")
	await create_timer(0.45).timeout
	var ai_sample := _mini_measure(_mini_face(arrangement, "public.mini.ai.back"))
	_assert_mini_sample(ai_sample, "anonymous rail", true)
	# Back projection preserves the opaque public payload, but does not authorize
	# target semantics: the existing privacy contract renders that role unrevealed.
	_expect(ai_sample.get("payload") == ai_entry and ai_sample.get("chips") == [_text_for_test("未公开", "Hidden"), _text_for_test("已排队", "Queued")], "AI back preserves exact public entry and state without private identity")
	_expect((ai_sample.get("data", {}) as Dictionary).get("name") == "匿名牌" and not (ai_sample.get("payload", {}) as Dictionary).has("card_definition_id"), "AI miniature does not invent hidden definition")
	for id in ["public.card.transition", "public.mini.ai.back"]:
		var move := _mini_moves.get(id, {}) as Dictionary
		_expect(not move.is_empty() and bool((move.get("start", {}) as Dictionary).get("from_ai_seat", false)) == (id == "public.mini.ai.back"), id + " exact transition branch observed")
		for stage in ["mid", "end"]:
			var sample := move.get(stage, {}) as Dictionary
			_assert_mini_sample(sample, id + stage)
			_expect(sample.get("payload") == (move.get("start", {}) as Dictionary).get("entry"), id + stage + " original transition payload unchanged")
	var pass_entry := {"id": "mini.public.pass", "card_face_mode": "none", "state": "PASS", "label": "明确 PASS", "detail": "本次跳过", "target_type": "公开顺序"}
	arrangement.apply_public_arrangement([pass_entry], "30秒·悬停", "公开状态", "匿名身份保持隐藏。")
	await create_timer(0.35).timeout
	var pass_sample := _mini_measure(_mini_face(arrangement, "mini.public.pass"))
	_assert_mini_sample(pass_sample, "explicit PASS rail", true)
	_expect(pass_sample.get("payload") == pass_entry and pass_sample.get("chips") == [_text_for_test("公开顺序", "Public order"), _text_for_test("跳过", "Passed")], "explicit PASS stays a public status rather than a playable card")

	var resolution_receipts: Array[Dictionary] = [
		{
			"accepted": true,
			"receipt_id": "resolution.theater.test.001",
			"anonymous_action_id": "anonymous.action.test.001",
			"action_domain": "facility",
			"facility_type": "factory",
			"target_region_id": "region.000",
			"outcome_id": "facility_action_resolved",
			"public_effect_label": "工厂建成",
			"card_definition_id": "facility.factory.life.rank_1",
		},
		{
			"accepted": true,
			"receipt_id": "resolution.theater.test.002",
			"anonymous_action_id": "anonymous.action.test.002",
			"action_domain": "facility",
			"facility_type": "market",
			"target_region_id": "region.001",
			"outcome_id": "facility_action_resolved",
			"public_effect_label": "市场建成",
			"card_definition_id": "facility.market.life.rank_1",
		},
	]
	var resolving_entries: Array[Dictionary] = [
		{
			"id": "anonymous.action.test.001",
			"presentation_correlation_id": "resolution.theater.test.001",
			"source_receipt": "resolution.theater.test.001",
			"card_definition_id": "facility.factory.life.rank_1",
			"lane": "active",
			"kind": "active",
			"label": "工厂行动",
			"owner_hint": "匿名玩家",
			"state": "正在结算",
		},
		{
			"id": "anonymous.action.test.002",
			"presentation_correlation_id": "resolution.theater.test.002",
			"source_receipt": "resolution.theater.test.002",
			"card_definition_id": "facility.market.life.rank_1",
			"lane": "queue",
			"kind": "queue",
			"label": "市场行动",
			"owner_hint": "匿名玩家",
			"state": "等待结算",
		},
	]
	# First schedule the discoverability PEEK, then enter the authoritative
	# resolving projection before its timer fires.  This is the production race
	# that used to collapse the sidecar while the second receipt was starting.
	arrangement.apply_public_arrangement(
		resolving_entries,
		"公开更新",
		"两张公开牌等待结算",
		"匿名身份保持隐藏。",
		{
			"phase": "public_update",
			"batch_id": "batch.resolution.theater.test",
			"revision": 1,
		}
	)
	await process_frame
	arrangement.apply_public_arrangement(
		resolving_entries,
		"结算中",
		"按权威顺序逐张展示",
		"匿名身份保持隐藏。",
		{
			"phase": "resolving",
			"batch_id": "batch.resolution.theater.test",
			"revision": 2,
		}
	)
	await process_frame
	await process_frame
	var pre_resolution_debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(
		bool(pre_resolution_debug.get("resolution_window_active", false))
		and bool(pre_resolution_debug.get("public_arrangement_expanded", false))
		and (pre_resolution_debug.get(
			"resolution_sidecar_panel_rect",
			Rect2()
		) as Rect2).has_area(),
		"resolving projection opens one visible sidecar with a real rectangle"
	)
	var pre_resolution_toggle := arrangement.find_child(
		"PopoutToggle",
		true,
		false
	) as Button
	_expect(pre_resolution_toggle != null, "resolution sidecar exposes its collapse intent")
	if pre_resolution_toggle != null:
		pre_resolution_toggle.pressed.emit()
		await process_frame
	var blocked_collapse_debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(
		bool(blocked_collapse_debug.get("resolution_window_active", false))
		and bool(blocked_collapse_debug.get("public_arrangement_expanded", false))
		and (blocked_collapse_debug.get(
			"resolution_sidecar_panel_rect",
			Rect2()
		) as Rect2).has_area()
		and not bool(blocked_collapse_debug.get(
			"public_arrangement_user_toggled",
			true
		)),
		"collapse intent remains fail-visible and leaves no terminal-close override"
	)
	for resolution_receipt in resolution_receipts:
		var resolution_result := arrangement.consume_public_resolution_receipt(
			resolution_receipt
		) as Dictionary
		_expect(
			bool(resolution_result.get("accepted", false))
			and not bool(resolution_result.get("replayed", false)),
			"each accepted public resolution receipt enters the existing theater once"
		)
	var focus_deadline := Time.get_ticks_msec() + 1_000
	var focus_debug := {}
	while Time.get_ticks_msec() < focus_deadline:
		await process_frame
		focus_debug = arrangement.arrangement_debug_snapshot() as Dictionary
		if (focus_debug.get("resolution_focus_global_rect", Rect2()) as Rect2).has_area():
			break
	_expect(
		bool(focus_debug.get("public_arrangement_expanded", false)),
		"resolution receipt forcibly auto-opens the bounded sidecar"
	)
	_expect(
		bool(focus_debug.get("resolution_focus_within_sidecar", false)),
		"focused resolution card rect stays inside the sidecar"
	)
	_expect(
		not bool(focus_debug.get("resolution_focus_over_planet_center", true)),
		"focused resolution card does not move over the planet center"
	)
	_expect(
		float(focus_debug.get("resolution_sidecar_center_occlusion_area_px", -1.0)) == 0.0,
		"sidecar reports zero measured planet-center overlap"
	)
	await create_timer(1.18).timeout
	var post_peek_debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(
		bool(post_peek_debug.get("resolution_window_active", false))
		and bool(post_peek_debug.get("public_arrangement_expanded", false))
		and (post_peek_debug.get(
			"resolution_sidecar_panel_rect",
			Rect2()
		) as Rect2).has_area()
		and int(post_peek_debug.get("resolution_prestart_failure_count", -1)) == 0,
		"two-receipt resolution remains visible beyond the stale PEEK timeout"
	)
	var stage_deadline := Time.get_ticks_msec() + 6_000
	var terminal_history: Array = []
	while Time.get_ticks_msec() < stage_deadline:
		await process_frame
		var resolution_debug := arrangement.arrangement_debug_snapshot() as Dictionary
		terminal_history = resolution_debug.get("resolution_stage_history", []) as Array
		if terminal_history.size() >= 10 and not bool(
			resolution_debug.get("resolution_window_active", true)
		):
			break
	var expected_stages := [
		"QUEUED", "FOCUSED", "RESOLVING", "EFFECT_PRESENTED", "RESOLVED",
		"QUEUED", "FOCUSED", "RESOLVING", "EFFECT_PRESENTED", "RESOLVED",
	]
	_expect(
		terminal_history == expected_stages,
		"two public cards record complete ordered resolution theater stages"
	)
	var post_resolution_debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(
		int(post_resolution_debug.get("resolution_focus_animation_count", 0)) == 2
		and int(post_resolution_debug.get("resolution_effect_presented_count", 0)) == 2
		and int(post_resolution_debug.get("resolution_terminal_count", 0)) == 2
		and int(post_resolution_debug.get("resolution_prestart_failure_count", -1)) == 0,
		"two public cards each have one focus, effect presentation, and terminal stage"
	)
	_expect(
		not bool(post_resolution_debug.get("resolution_window_active", true))
		and not bool(post_resolution_debug.get("public_arrangement_expanded", true)),
		"resolution theater auto-closes after the final card presentation"
	)
	for resolution_receipt in resolution_receipts:
		var duplicate_result := arrangement.consume_public_resolution_receipt(
			resolution_receipt
		) as Dictionary
		_expect(
			bool(duplicate_result.get("accepted", false))
			and bool(duplicate_result.get("replayed", false))
			and str(duplicate_result.get("reason_code", ""))
				== "resolution_receipt_duplicate_suppressed",
			"each resolution receipt is suppressed exact-once after presentation"
		)
	var collision_receipt := resolution_receipts[0].duplicate(true)
	collision_receipt["target_region_id"] = "region.002"
	var collision_result := arrangement.consume_public_resolution_receipt(
		collision_receipt
	) as Dictionary
	_expect(
		not bool(collision_result.get("accepted", false))
		and str(collision_result.get("reason_code", "")) == "resolution_receipt_identity_collision",
		"same resolution identity with a different fingerprint fails closed"
	)
	var collision_debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(int(collision_debug.get("resolution_duplicate_suppression_count", 0)) == 2, "duplicate suppression ledger records both receipts once")
	_expect(int(collision_debug.get("resolution_collision_count", 0)) == 1, "collision ledger increments once")

	for receipt in resolution_receipts:
		var id := str(receipt.get("receipt_id", ""))
		var focus := _mini_focus.get(id, {}) as Dictionary
		_expect(not focus.is_empty(), id + " exact focus start observed")
		for stage in ["mid", "end"]:
			var sample := focus.get(stage, {}) as Dictionary
			_assert_mini_sample(sample, id + stage)
			var expected: Dictionary = resolving_entries[resolution_receipts.find(receipt)]
			_expect(sample.get("payload") == expected, id + stage + " exact original focus payload preserved")
			# These entries omit face authorization, so all four focus samples remain
			# back projections; identity and target stay hidden while public state varies.
			_expect(sample.get("chips") == [_text_for_test("未公开", "Hidden"), _mini_expected_badge(str(expected.get("state")))], id + stage + " independently expected public target and state")
			_expect(bool(sample.get("sidecar_contains", false)) and bool(sample.get("viewport_contains", false)), id + stage + " actual focus inside sidecar and viewport")
	if process_frame.is_connected(_mini_observer):
		process_frame.disconnect(_mini_observer)
	_assert_mini_frame_roundoff()
	await _assert_deferred_resolution_reset(arrangement)
	await _assert_anchor_retirement_boundaries(arrangement)
	await _assert_anchor_late_source_boundaries(arrangement)
	await _assert_resolution_header_projection_continuity(arrangement)
	await _assert_previous_batch_map_handoff(arrangement)
	arrangement.queue_free()
	_finish()


func _assert_mini_frame_roundoff() -> void:
	var outer := Rect2(0.0, 0.0, 100.0, 100.0)
	for direction in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
		_expect(_mini_frame_contains(outer, Rect2(direction * 0.00001, outer.size)), "local frame admits only subpixel float32 roundoff " + str(direction))
		_expect(not _mini_frame_contains(outer, Rect2(direction * 0.01, outer.size)), "local frame rejects 0.01px overflow " + str(direction))
		_expect(not _mini_frame_contains(outer, Rect2(direction, outer.size)), "local frame rejects visible one-pixel overflow " + str(direction))


func _assert_resolution_header_projection_continuity(arrangement: Control) -> void:
	# Presentation-only contract fixture, separate from the natural Main proof.
	arrangement.call("reset_for_new_game", "header_projection_continuity")
	var receipt := {"accepted": true, "receipt_id": "mini.header.continuity", "outcome_id": "facility_action_resolved", "reason_code": "facility_action_resolved", "anonymous_action_id": "mini.header.action"}
	var accepted := arrangement.call("consume_public_resolution_receipt", receipt) as Dictionary
	_expect(accepted.get("accepted") == true, "header continuity receipt is accepted")
	var deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline and str(arrangement.get("_resolution_stage")) != "FOCUSED":
		await process_frame
	_expect(str(arrangement.get("_resolution_stage")) == "FOCUSED", "header continuity observes an actual active focus")
	var header := arrangement.get("_popout_phase") as Label
	var detail := arrangement.get("_popout_detail") as Label
	var expected_header := header.tr(header.text)
	var expected_detail := detail.tr(detail.text)
	var current_receipt := (arrangement.get("_resolution_current_receipt") as Dictionary).duplicate(true)
	var current_queue := (arrangement.get("_resolution_receipt_queue") as Array).duplicate(true)
	for phase in ["resolving", "submission"]:
		var public_label := "结算中" if phase == "resolving" else "30秒·悬停"
		arrangement.call("apply_public_arrangement", [], public_label, "公开队列", "匿名身份保持隐藏。", {"phase": phase, "batch_id": "mini.header.next", "revision": 2 if phase == "submission" else 1})
		_expect(header.tr(header.text) == expected_header, phase + " projection preserves active receipt header")
		_expect(detail.tr(detail.text) == expected_detail, phase + " projection preserves active receipt detail")
		_expect(arrangement.get("_resolution_current_receipt") == current_receipt, phase + " projection does not replace active receipt")
		_expect(arrangement.get("_resolution_receipt_queue") == current_queue and str(arrangement.get("_resolution_stage")) == "FOCUSED", phase + " projection does not alter presentation queue or stage")
	deadline = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline and str(arrangement.get("_resolution_stage")) != "IDLE":
		await process_frame
	_expect(str(arrangement.get("_resolution_stage")) == "IDLE", "header continuity presentation naturally finishes")
	_expect(header.tr(header.text) == _text_for_test("30秒·悬停", "Submission · Hover for details") and str(arrangement.get("_last_public_phase")) == "30秒·悬停", "idle header restores latest public projection phase")


func _assert_deferred_resolution_reset(arrangement: Control) -> void:
	arrangement.call("reset_for_new_game", "prestart_test")
	var starts: Array[String] = []
	var finishes: Array[String] = []
	var terminals: Array[int] = []
	var start_observer: Callable = func(receipt: Dictionary, _evidence: Dictionary) -> void:
		starts.append(str(receipt.get("presentation_receipt_id", "")))
	var finish_observer: Callable = func(receipt_id: String, evidence: Dictionary) -> void:
		finishes.append(receipt_id)
		terminals.append(int(evidence.get("terminal_stage_count", -1)))
	arrangement.resolution_presentation_started.connect(start_observer)
	arrangement.resolution_presentation_finished.connect(finish_observer)
	var cancelled := {"accepted": true, "receipt_id": "mini.prestart.cancelled", "outcome_id": "facility_action_resolved", "reason_code": "facility_action_resolved", "anonymous_action_id": "mini.cancelled"}
	arrangement.call("consume_public_resolution_receipt", cancelled)
	await process_frame
	arrangement.call("reset_for_new_game", "during_prestart")
	for _frame in range(4):
		await process_frame
	_expect(starts.is_empty() and finishes.is_empty(), "reset during deferred prestart emits neither a stale start nor a finish without start")
	_expect((arrangement.get("_resolution_current_receipt") as Dictionary).is_empty() and (arrangement.get("_resolution_receipt_queue") as Array).is_empty(), "reset discards old pending presentation without revival")
	var expected: Array[String] = ["mini.after_reset.one", "mini.after_reset.two"]
	for receipt_id in expected:
		var receipt := cancelled.duplicate(true)
		receipt["receipt_id"] = receipt_id
		receipt["anonymous_action_id"] = receipt_id
		var accepted := arrangement.call("consume_public_resolution_receipt", receipt) as Dictionary
		_expect(accepted.get("accepted") == true, "fresh post-reset public receipt accepted " + receipt_id)
	var deadline := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < deadline and finishes.size() < expected.size():
		await process_frame
	_expect(starts == expected and finishes == expected, "concurrent deferred starts retain ordered exact-once fresh receipt delivery")
	_expect(terminals == [1, 1], "fresh post-reset receipts each terminate once")
	arrangement.resolution_presentation_started.disconnect(start_observer)
	arrangement.resolution_presentation_finished.disconnect(finish_observer)


func _assert_anchor_retirement_boundaries(arrangement: Control) -> void:
	# Real presenter projections replace a queued AI surface before its deferred
	# first frame. Observe signals and the actual ghost, never advance its tween.
	arrangement.call("reset_for_new_game", "anchor_retirement_setup")
	var starts: Array[String] = []
	var finishes: Array[String] = []
	var events: Array[Dictionary] = []
	var on_start: Callable = func(id: String, evidence: Dictionary) -> void:
		starts.append(id)
		events.append({"kind": "start", "id": id, "evidence": evidence.duplicate(true), "surface": _anchor_flight_start_surface(arrangement, id)})
	var on_finish: Callable = func(id: String, evidence: Dictionary) -> void:
		finishes.append(id)
		events.append({"kind": "finish", "id": id, "evidence": evidence.duplicate(true)})
	arrangement.card_transition_started.connect(on_start)
	arrangement.card_transition_finished.connect(on_finish)
	var source_rect := Rect2(20, 20, 96, 128)
	arrangement.call("set_source_anchor_rects", {"ai_seat_01": source_rect})
	var old_entry := _anchor_fixture_entry("removed")
	var next_entry := _anchor_fixture_entry("survivor")
	var old_id := str(old_entry["presentation_correlation_id"])
	var next_id := str(next_entry["presentation_correlation_id"])
	var old_checksum := JSON.stringify(old_entry).sha256_text()
	var next_checksum := JSON.stringify(next_entry).sha256_text()
	var retired_before := int((arrangement.call("arrangement_debug_snapshot") as Dictionary).get("anchor_transition_retired_count", -1))
	arrangement.call("apply_public_arrangement", [old_entry], "结算中", "上一批公开牌", "匿名身份保持隐藏。")
	var queued := arrangement.call("presentation_drain_snapshot") as Dictionary
	var old_face := _mini_face(arrangement, old_id)
	_expect(is_instance_valid(old_face) and old_face.is_inside_tree()
		and int(queued.get("pending_anchor_transition_count", -1)) == 1
		and int(queued.get("inflight_anchor_transition_count", -1)) == 1,
		"removed AI card owns a real surface and deferred flight before replacement")
	# Deliberately no await between these two public projections.
	arrangement.call("apply_public_arrangement", [next_entry], "结算中", "下一批公开牌", "匿名身份保持隐藏。")
	_expect(_mini_face(arrangement, old_id) == null and is_instance_valid(_mini_face(arrangement, next_id))
		and starts.is_empty() and finishes.is_empty(),
		"next projection removes the old surface before any flight starts")
	var replacement := await _await_anchor_fixture_drain(arrangement, next_id)
	var debug := arrangement.call("arrangement_debug_snapshot") as Dictionary
	var retirement := debug.get("last_anchor_transition_retirement", {}) as Dictionary
	_expect(_anchor_fixture_drained(replacement["drain"] as Dictionary),
		"removed unstarted anchor cannot strand pending, inflight or active work")
	_expect(starts.count(old_id) == 0 and finishes.count(old_id) == 0,
		"removed prestart card emits neither a fabricated start nor a finish without start")
	_expect(retired_before >= 0 and int(debug.get("anchor_transition_retired_count", -1)) == retired_before + 1
		and str(retirement.get("schema", "")) == "V076PublicAnchorTransitionRetirementV1"
		and str(retirement.get("presentation_id", "")) == old_id
		and str(retirement.get("reason_code", "")) == "projection_removed_before_start"
		and retirement.get("start_emitted") == false and retirement.get("finish_emitted") == false,
		"one exact removed identity retires with an explicit prestart lifecycle witness")
	_assert_anchor_real_flight(next_entry, source_rect, events, replacement["mid"] as Dictionary, "surviving AI card")
	_expect(JSON.stringify(old_entry).sha256_text() == old_checksum
		and JSON.stringify(next_entry).sha256_text() == next_checksum,
		"replacement preserves both original public entry payloads")
	var event_count := events.size()
	arrangement.call("apply_public_arrangement", [next_entry], "结算中", "下一批公开牌", "匿名身份保持隐藏。")
	for _frame in range(4):
		await process_frame
	_expect(events.size() == event_count
		and _anchor_fixture_drained(arrangement.call("presentation_drain_snapshot") as Dictionary)
		and int((arrangement.call("arrangement_debug_snapshot") as Dictionary).get("anchor_transition_retired_count", -1)) == retired_before + 1,
		"repeated surviving projection neither replays its flight nor retires it")
	print("V076_ANCHOR_RETIREMENT_BOUNDARY|" + JSON.stringify({
		"case": "replacement", "old_id": old_id, "next_id": next_id,
		"retirement": retirement, "drain": replacement["drain"], "events": events,
		"mid": replacement["mid"], "fixture_class": "UI_PRESENTER_FIXTURE",
	}))

	arrangement.call("reset_for_new_game", "anchor_reset_setup")
	starts.clear()
	finishes.clear()
	events.clear()
	var reused_entry := _anchor_fixture_entry("reset_reused")
	var reused_id := str(reused_entry["presentation_correlation_id"])
	arrangement.call("set_source_anchor_rects", {"ai_seat_01": source_rect})
	var reset_debug := arrangement.call("arrangement_debug_snapshot") as Dictionary
	var reset_retired_before := int(reset_debug.get("anchor_transition_retired_count", -1))
	_expect(reset_retired_before == 0 and (reset_debug.get("last_anchor_transition_retirement", {}) as Dictionary).is_empty(),
		"a fresh session clears the previous public card retirement record and count")
	arrangement.call("apply_public_arrangement", [reused_entry], "结算中", "旧局公开牌", "匿名身份保持隐藏。")
	queued = arrangement.call("presentation_drain_snapshot") as Dictionary
	_expect(int(queued.get("pending_anchor_transition_count", -1)) == 1
		and int(queued.get("inflight_anchor_transition_count", -1)) == 1 and starts.is_empty(),
		"reset boundary begins with a real unstarted AI anchor flight")
	arrangement.call("reset_for_new_game", "anchor_prestart_reset")
	# Let queue_free and the old deferred callback finish just as the existing
	# prestart reset test does; no projection or private ledger is manufactured.
	for _frame in range(4):
		await process_frame
	_expect(starts.is_empty() and finishes.is_empty()
		and _anchor_fixture_drained(arrangement.call("presentation_drain_snapshot") as Dictionary),
		"new-game reset discards prestart work without stale start or orphan finish")
	_expect(int((arrangement.call("arrangement_debug_snapshot") as Dictionary).get("anchor_transition_retired_count", -1)) == reset_retired_before,
		"an old session reset is not misreported as a current projection retirement")
	var fresh_entry := reused_entry.duplicate(true)
	fresh_entry["source_receipt"] = "queue.anchor.reset.new_session"
	fresh_entry["state"] = "NEW_SESSION_QUEUED"
	var fresh_checksum := JSON.stringify(fresh_entry).sha256_text()
	arrangement.call("set_source_anchor_rects", {"ai_seat_01": source_rect})
	arrangement.call("apply_public_arrangement", [fresh_entry], "结算中", "新局公开牌", "匿名身份保持隐藏。")
	var fresh := await _await_anchor_fixture_drain(arrangement, reused_id)
	_expect(_anchor_fixture_drained(fresh["drain"] as Dictionary),
		"new-session AI flight drains after reuse of the exact public identity")
	_assert_anchor_real_flight(fresh_entry, source_rect, events, fresh["mid"] as Dictionary, "new-session reused AI identity")
	_expect(int((arrangement.call("arrangement_debug_snapshot") as Dictionary).get("anchor_transition_retired_count", -1)) == reset_retired_before
		and JSON.stringify(fresh_entry).sha256_text() == fresh_checksum,
		"old session cannot retire or overwrite the new session entry")
	print("V076_ANCHOR_RETIREMENT_BOUNDARY|" + JSON.stringify({
		"case": "new_game_reset", "reused_id": reused_id, "drain": fresh["drain"],
		"events": events, "mid": fresh["mid"], "fixture_class": "UI_PRESENTER_FIXTURE",
	}))
	arrangement.card_transition_started.disconnect(on_start)
	arrangement.card_transition_finished.disconnect(on_finish)


func _assert_anchor_late_source_boundaries(arrangement: Control) -> void:
	var source_rect := Rect2(20, 20, 96, 128)
	for source_case: String in ["empty_layout", "missing_seat"]:
		arrangement.call("reset_for_new_game", "late_source_" + source_case)
		for _frame in range(4):
			await process_frame
		var events: Array[Dictionary] = []
		var on_start: Callable = func(id: String, evidence: Dictionary) -> void:
			events.append({"kind": "start", "id": id, "evidence": evidence.duplicate(true), "surface": _anchor_flight_start_surface(arrangement, id)})
		var on_finish: Callable = func(id: String, evidence: Dictionary) -> void:
			events.append({"kind": "finish", "id": id, "evidence": evidence.duplicate(true)})
		arrangement.card_transition_started.connect(on_start)
		arrangement.card_transition_finished.connect(on_finish)
		var anchors := {} if source_case == "empty_layout" else {"ai_seat_02": source_rect}
		arrangement.call("set_source_anchor_rects", anchors)
		var old_entry := _anchor_fixture_entry(source_case + ".removed")
		var next_entry := _anchor_fixture_entry(source_case + ".waiting")
		var old_id := str(old_entry["presentation_correlation_id"])
		var next_id := str(next_entry["presentation_correlation_id"])
		var retired_before := int((arrangement.call("arrangement_debug_snapshot") as Dictionary).get("anchor_transition_retired_count", -1))
		arrangement.call("apply_public_arrangement", [old_entry], "结算中", "来源尚未布局", "匿名身份保持隐藏。")
		for _frame in range(2):
			await process_frame
		var queued := arrangement.call("presentation_drain_snapshot") as Dictionary
		_expect(int(queued.get("pending_anchor_transition_count", -1)) == 1
			and int(queued.get("inflight_anchor_transition_count", -1)) == 0 and events.is_empty(),
			source_case + " holds a real current AI card while its source seat is unavailable")
		arrangement.call("apply_public_arrangement", [next_entry], "结算中", "下一批等待来源", "匿名身份保持隐藏。")
		for _frame in range(4):
			await process_frame
		var waiting := arrangement.call("presentation_drain_snapshot") as Dictionary
		var debug := arrangement.call("arrangement_debug_snapshot") as Dictionary
		var retirement := debug.get("last_anchor_transition_retirement", {}) as Dictionary
		_expect(_mini_face(arrangement, old_id) == null and is_instance_valid(_mini_face(arrangement, next_id))
			and events.is_empty(), source_case + " replaces only the old real surface without inventing a flight")
		_expect(int(waiting.get("pending_anchor_transition_count", -1)) == 1
			and int(waiting.get("inflight_anchor_transition_count", -1)) == 0
			and int(waiting.get("active_transition_count", -1)) == 0,
			source_case + " retires the removed anchor before any valid source layout arrives but retains the current card")
		_expect(retired_before >= 0 and int(debug.get("anchor_transition_retired_count", -1)) == retired_before + 1
			and str(retirement.get("presentation_id", "")) == old_id
			and str(retirement.get("reason_code", "")) == "projection_removed_before_start"
			and retirement.get("start_emitted") == false and retirement.get("finish_emitted") == false,
			source_case + " gives the exact removed identity its source-independent prestart retirement")
		arrangement.call("set_source_anchor_rects", {"ai_seat_01": source_rect})
		var completed := await _await_anchor_fixture_drain(arrangement, next_id)
		_expect(_anchor_fixture_drained(completed["drain"] as Dictionary),
			source_case + " drains naturally after the current card receives its source layout")
		var old_events := 0
		for event: Dictionary in events:
			if str(event["id"]) == old_id:
				old_events += 1
		_expect(old_events == 0, source_case + " source arrival cannot revive the removed prestart card")
		_assert_anchor_real_flight(next_entry, source_rect, events, completed["mid"] as Dictionary, source_case + " late-source current AI card")
		_expect(int((arrangement.call("arrangement_debug_snapshot") as Dictionary).get("anchor_transition_retired_count", -1)) == retired_before + 1,
			source_case + " never retires the current card while it awaits or flies from its source")
		print("V076_ANCHOR_SOURCE_LATE_BOUNDARY|" + JSON.stringify({
			"case": source_case, "old_id": old_id, "next_id": next_id,
			"before": queued, "waiting_before_source": waiting, "retirement_before_source": retirement,
			"completed": completed, "events": events, "fixture_class": "UI_PRESENTER_FIXTURE",
		}))
		arrangement.card_transition_started.disconnect(on_start)
		arrangement.card_transition_finished.disconnect(on_finish)


func _anchor_fixture_entry(suffix: String) -> Dictionary:
	return {
		"id": "anchor.boundary." + suffix,
		"presentation_correlation_id": "public.anchor.boundary." + suffix,
		"source_receipt": "queue.anchor.boundary." + suffix,
		"source_anchor": "ai_seat_01", "card_face_mode": "back",
		"projection_role": "public_batch_card", "lane": "queue", "kind": "queue",
		"label": "匿名牌", "owner_hint": "匿名", "state": "QUEUED",
		"detail": "公开顺序结算", "target_type": "公开顺序",
	}


func _anchor_fixture_drained(snapshot: Dictionary) -> bool:
	return int(snapshot.get("pending_anchor_transition_count", -1)) == 0 \
		and int(snapshot.get("inflight_anchor_transition_count", -1)) == 0 \
		and int(snapshot.get("active_transition_count", -1)) == 0 \
		and int(snapshot.get("pending_render_count", -1)) == 0


func _await_anchor_fixture_drain(arrangement: Control, identity: String) -> Dictionary:
	var mid: Dictionary = {}
	var deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline:
		# The existing presenter ledger only locates the genuine live Control.
		# Payload, alpha and rectangle below are read from that Control itself.
		var record := (arrangement.get("_active_transition_records") as Dictionary).get(identity, {}) as Dictionary
		var ghost := record.get("ghost") as Control
		if mid.is_empty() and is_instance_valid(ghost) and ghost.modulate.a > 0.05 and ghost.modulate.a < 0.95:
			mid = {"rect": ghost.get_global_rect(), "alpha": ghost.modulate.a,
				"payload": (ghost.call("payload") as Dictionary).duplicate(true),
				"frame": Engine.get_process_frames()}
		if _anchor_fixture_drained(arrangement.call("presentation_drain_snapshot") as Dictionary):
			break
		await process_frame
	return {"drain": arrangement.call("presentation_drain_snapshot") as Dictionary, "mid": mid}


func _anchor_flight_start_surface(arrangement: Control, identity: String) -> Dictionary:
	# Capture the actual native Control synchronously at the real start signal,
	# before the production Tween changes it. Its minimum may clamp seat size.
	var record := (arrangement.get("_active_transition_records") as Dictionary).get(identity, {}) as Dictionary
	var ghost := record.get("ghost") as Control
	if not is_instance_valid(ghost) or not ghost.is_inside_tree():
		return {}
	return {"rect": ghost.get_global_rect(), "minimum": ghost.get_combined_minimum_size(),
		"payload": (ghost.call("payload") as Dictionary).duplicate(true),
		"data": (ghost.call("presentation_data") as Dictionary).duplicate(true)}


func _assert_anchor_real_flight(entry: Dictionary, source_rect: Rect2, events: Array[Dictionary], mid: Dictionary, context: String) -> void:
	var identity := str(entry["presentation_correlation_id"])
	var order: Array[String] = []
	var started: Dictionary = {}
	var started_surface: Dictionary = {}
	var finished: Dictionary = {}
	for event: Dictionary in events:
		if str(event["id"]) != identity:
			continue
		order.append(str(event["kind"]))
		if event["kind"] == "start":
			started = event["evidence"] as Dictionary
			started_surface = event.get("surface", {}) as Dictionary
		else:
			finished = event["evidence"] as Dictionary
	var start_rect := started.get("source_rect", Rect2()) as Rect2
	var target_rect := started.get("target_rect", Rect2()) as Rect2
	var end_rect := finished.get("end_rect", Rect2()) as Rect2
	var mid_rect := mid.get("rect", Rect2()) as Rect2
	_expect(order == ["start", "finish"], context + " emits exactly one ordered real start and finish")
	var native_start_rect := started_surface.get("rect", Rect2()) as Rect2
	var native_minimum := started_surface.get("minimum", Vector2.ZERO) as Vector2
	var expected_start_rect := Rect2(source_rect.position, source_rect.size.max(native_minimum))
	_expect(started.get("entry") == entry and started.get("from_ai_seat") == true
		and native_minimum.x > 0.0 and native_minimum.y > 0.0
		and start_rect.has_area() and start_rect.is_equal_approx(native_start_rect)
		and native_start_rect.is_equal_approx(expected_start_rect) and target_rect.has_area(),
		context + " starts at its configured AI seat with the actual native minimum-clamped surface geometry")
	_expect(started_surface.get("payload") == entry
		and str(entry.get("source_anchor", "")) == "ai_seat_01"
		and str(entry.get("card_face_mode", "")) == "back"
		and not (started_surface.get("payload", {}) as Dictionary).has("card_definition_id")
		and str((started_surface.get("data", {}) as Dictionary).get("name", "")) == "匿名牌",
		context + " actual starting surface preserves the original anonymous public source and identity")
	_expect(mid.get("payload") == entry and float(mid.get("alpha", 0.0)) > 0.05
		and float(mid.get("alpha", 1.0)) < 0.95 and mid_rect.has_area()
		and not mid_rect.is_equal_approx(start_rect) and not mid_rect.is_equal_approx(target_rect),
		context + " traverses an observed natural tween frame between actual source and destination")
	_expect(end_rect.has_area() and end_rect.is_equal_approx(target_rect)
		and str(finished.get("terminal_status", "")).is_empty(),
		context + " naturally completes at its actual target without cancellation")


func _mini_face(arrangement: Control, identity: String) -> Control:
	var rail := arrangement.find_child("PublicCardFaceRail", true, false) as Control
	for wrapper in rail.get_children():
		if str(wrapper.get_meta("presentation_id", "")) == identity:
			return wrapper.get_child(wrapper.get_child_count() - 1) as Control
	return null


func _mini_frame_contains(outer: Rect2, inner: Rect2) -> bool:
	# The natural tween endpoint showed one float32 step (2^-16 px) between
	# face and frame. Only this local numeric comparison gets a 0.001px bound;
	# semantic rows, labels and all viewport/host/toolbar clipping stay exact.
	return outer.grow(0.001).encloses(inner)


func _mini_bounds_sample(outer: Rect2, inner: Rect2, label: String) -> Dictionary:
	return {"label": label, "outer": [outer.position.x, outer.position.y, outer.size.x, outer.size.y], "inner": [inner.position.x, inner.position.y, inner.size.x, inner.size.y], "contains": outer.encloses(inner), "overflow": [maxf(0.0, outer.position.x - inner.position.x), maxf(0.0, outer.position.y - inner.position.y), maxf(0.0, inner.end.x - outer.end.x), maxf(0.0, inner.end.y - outer.end.y)]}


func _mini_measure(wrapper: Control) -> Dictionary:
	if not is_instance_valid(wrapper):
		return {"present": false}
	var face := wrapper.get_node("CardFace") as Control
	var data := wrapper.call("presentation_data") as Dictionary
	var payload := wrapper.call("payload") as Dictionary
	var frame := face.get_node("CardFrame") as Control
	var rows := frame.get_node("CardMargin/CardRows") as Control
	var inner_bounds: Array[Dictionary] = [_mini_bounds_sample(Rect2(Vector2.ZERO, face.size), Rect2(frame.position, frame.size), "frame"), _mini_bounds_sample(Rect2(Vector2.ZERO, (rows.get_parent() as Control).size), Rect2(rows.position, rows.size), "rows")]
	var inside := _mini_frame_contains(Rect2(Vector2.ZERO, face.size), Rect2(frame.position, frame.size))
	inside = inside and Rect2(Vector2.ZERO, (rows.get_parent() as Control).size).encloses(Rect2(rows.position, rows.size))
	var labels := {}
	for name in ["NameLabel", "CostLabel", "TypeLabel", "StatLabel", "EffectLabel"]:
		var label := face.find_child(name, true, false) as Label
		var fits := label != null and label.is_visible_in_tree() and not label.text.is_empty() and label.size.x > 0.0 and label.size.y >= label.get_combined_minimum_size().y
		if label != null:
			fits = fits and Rect2(Vector2.ZERO, (label.get_parent() as Control).size).encloses(Rect2(label.position, label.size))
			labels[name] = {"text": label.text, "rect": str(label.get_global_rect()), "fits": fits}
		inside = inside and fits
	for row in rows.get_children():
		if row is Control and row.is_visible_in_tree():
			inner_bounds.append(_mini_bounds_sample(Rect2(Vector2.ZERO, rows.size), Rect2(row.position, row.size), str(row.name)))
			inside = inside and Rect2(Vector2.ZERO, rows.size).encloses(Rect2(row.position, row.size))
	var chips := face.find_child("KeywordChipRail", true, false) as Control
	var texts: Array[String] = []
	var chip_tips: Array[String] = []
	var chip_metrics: Array[Dictionary] = []
	var chips_fit := true
	for chip in chips.get_children():
		var label := chip.find_child("CardFaceKeywordChipLabel", true, false) as Label
		var visible_copy := str(label.tr(label.text))
		texts.append(visible_copy)
		chip_tips.append(label.tooltip_text)
		chip_metrics.append({"text":visible_copy, "row_y":chip.position.y, "badge_width":chip.size.x,
			"label_width":label.size.x, "text_width":label.get_theme_font("font").get_string_size(visible_copy, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x})
		chips_fit = chips_fit and chip.position.y == 0.0 and Rect2(Vector2.ZERO, chips.size).encloses(Rect2(chip.position, chip.size))
		chips_fit = chips_fit and label.get_theme_font_size("font_size") >= 9 and not label.tooltip_text.is_empty() and label.get_theme_font("font").get_string_size(visible_copy, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x <= label.size.x
	var clipping: Array[String] = []
	var ancestors: Array[Dictionary] = []
	var ancestor := face.get_parent()
	while ancestor != null:
		if ancestor is Control and (ancestor as Control).clip_contents and not (ancestor as Control).get_global_rect().encloses(face.get_global_rect()):
			clipping.append(str(ancestor.name))
		if ancestor is Control:
			ancestors.append({"name": str(ancestor.name), "rect": str((ancestor as Control).get_global_rect()), "clip": (ancestor as Control).clip_contents})
		ancestor = ancestor.get_parent()
	var sidecar := root.find_child("PublicArrangementCardTablePopout", true, false) as Control
	var viewport_contains := root.get_visible_rect().encloses(face.get_global_rect())
	var sidecar_contains := sidecar != null and sidecar.get_global_rect().encloses(face.get_global_rect())
	var effect := face.find_child("EffectLabel", true, false) as Label
	return {"present": true, "frame": Engine.get_process_frames(), "rect": str(face.get_global_rect()), "wrapper": str(wrapper.get_global_rect()), "minimum": str(frame.get_combined_minimum_size()), "face_size": str(face.size), "frame_local": str(Rect2(frame.position, frame.size)), "rows_local": str(Rect2(rows.position, rows.size)), "rows_parent_size": str((rows.get_parent() as Control).size), "ancestors": ancestors, "viewport_contains": viewport_contains, "sidecar_contains": sidecar_contains, "data": data, "payload": payload, "labels": labels, "inside": inside, "inner_bounds": inner_bounds, "frame_roundoff_limit_px": 0.001, "numeric_tolerance_used": not bool(inner_bounds[0].get("contains")) and _mini_frame_contains(Rect2(Vector2.ZERO, face.size), Rect2(frame.position, frame.size)), "chips": texts, "chip_tips": chip_tips, "chip_metrics": chip_metrics, "chips_fit": chips_fit, "clipping": clipping, "art_clear": not (face.find_child("ArtLabel", true, false) as Control).visible and not bool(face.find_child("ArtView", true, false).get("show_semantic_overlay")), "single_line": effect.max_lines_visible == 1 and effect.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, "tooltip_equal": face.tooltip_text == str(data.get("tooltip", "")) and wrapper.tooltip_text == face.tooltip_text, "draggable": bool((wrapper.call("debug_snapshot") as Dictionary).get("draggable", true))}


func _text_for_test(source: String, english: String) -> String:
	return english if TranslationServer.get_locale().get_slice("_", 0) == "en" else source


func _mini_expected_badge(source: String) -> String:
	if TranslationServer.get_locale().get_slice("_", 0) == "en":
		match source:
			"等待提交": return "To submit"
			"等待结算": return "To resolve"
			"待锁定": return "To lock"
	return str(TranslationServer.translate(source))


func _assert_mini_sample(sample: Dictionary, context: String, require_clip := false) -> void:
	_expect(bool(sample.get("present", false)), context + " actual face present")
	if not bool(sample.get("present", false)):
		return
	var data := sample.get("data", {}) as Dictionary
	_expect(data.get("presentation") == "dock_mini" and bool(sample.get("art_clear", false)), context + " reuses text-free dock miniature")
	_expect(sample.get("chips") == [str(TranslationServer.translate(str(data.get("target_type", "")))), _mini_expected_badge(str(data.get("action_state", "")))] and bool(sample.get("chips_fit", false)), context + " exact target and public-state chips fit")
	_expect(sample.get("chip_tips") == [
		str(TranslationServer.translate("目标：%s")) % str(TranslationServer.translate(str(data.get("target_type", "")))),
		str(TranslationServer.translate("状态：%s")) % str(TranslationServer.translate(str(data.get("action_state", "")))),
	], context + " complete target and state remain available on the two badges")
	_expect(bool(sample.get("inside", false)) and bool(sample.get("single_line", false)), context + " actual semantic rows fit with one-line summary")
	_expect(bool(sample.get("tooltip_equal", false)) and not str(data.get("effect", "")).is_empty(), context + " complete existing effect and tooltip retained")
	_expect(not bool(sample.get("draggable", true)) and data.get("actions") == [{"label": "查看公开详情", "disabled": false}], context + " inspect-only with no play authority")
	if require_clip:
		_expect((sample.get("clipping", ["missing"]) as Array).is_empty(), context + " fully visible interior card is not clipped")
	print("V076_PUBLIC_MINI_SAMPLE|context=%s|sample=%s" % [context, JSON.stringify(sample)])


func _watch_mini(arrangement: Control) -> void:
	arrangement.card_transition_started.connect(func(id: String, evidence: Dictionary) -> void:
		_mini_moves[id] = {"start": evidence.duplicate(true), "mid": {}, "end": {}}
	)
	arrangement.card_transition_finished.connect(func(id: String, evidence: Dictionary) -> void:
		if _mini_moves.has(id):
			_mini_moves[id]["end_evidence"] = evidence.duplicate(true)
			var ghost := (_mini_ghosts.get(id) as WeakRef).get_ref() as Control if _mini_ghosts.has(id) else null
			_mini_moves[id]["end"] = _mini_measure(ghost)
	)
	arrangement.resolution_presentation_started.connect(func(receipt: Dictionary, evidence: Dictionary) -> void:
		var id := str(receipt.get("presentation_receipt_id", ""))
		_mini_focus[id] = {"start": evidence.duplicate(true), "mid": {}, "end": {}}
	)
	arrangement.resolution_focus_ready.connect(func(receipt: Dictionary, _rect: Rect2) -> void:
		var id := str(receipt.get("presentation_receipt_id", ""))
		if _mini_focus.has(id):
			_mini_focus[id]["end"] = _mini_measure(arrangement.get("_resolution_focus_face") as Control)
	)
	_mini_observer = _observe_mini.bind(arrangement)
	process_frame.connect(_mini_observer)


func _observe_mini(arrangement: Control) -> void:
	# Observe actual natural tween frames, never seek/pause/advance a tween.
	for id in arrangement.get("_active_transition_records"):
		if not _mini_moves.has(id):
			continue
		var record := (arrangement.get("_active_transition_records") as Dictionary)[id] as Dictionary
		var ghost := record.get("ghost") as Control
		_mini_ghosts[id] = weakref(ghost)
		if (_mini_moves[id]["mid"] as Dictionary).is_empty() and ghost.modulate.a > 0.05 and ghost.modulate.a < 0.95:
			_mini_moves[id]["mid"] = _mini_measure(ghost)
			_mini_moves[id]["mid_alpha"] = ghost.modulate.a
	var focus := arrangement.get("_resolution_focus_face") as Control
	if is_instance_valid(focus) and focus.scale.x > 0.82 and focus.scale.x < 1.0:
		var id := str((arrangement.get("_resolution_current_receipt") as Dictionary).get("presentation_receipt_id", ""))
		if _mini_focus.has(id) and (_mini_focus[id]["mid"] as Dictionary).is_empty():
			_mini_focus[id]["mid"] = _mini_measure(focus)
			_mini_focus[id]["mid_scale"] = focus.scale.x


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)


func _finish() -> void:
	if _failures.is_empty():
		print("V076_PUBLIC_ACTION_ARRANGEMENT_TEST|status=PASS|checks=%d" % _checks)
	else:
		print("V076_PUBLIC_ACTION_ARRANGEMENT_TEST|status=FAIL|checks=%d|failures=%s" % [_checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)


func _assert_previous_batch_map_handoff(arrangement: Control) -> void:
	arrangement.call("reset_for_new_game", "serial_map_handoff")
	var old := "batch.match.ui.serial-map.0001"
	var now := "batch.match.ui.serial-map.0002"
	var receipts: Array[Dictionary] = []
	for i in range(2):
		var anonymous := "anonymous.%06d" % i
		receipts.append({"accepted": true, "combat_receipt_id": "receipt.%s.%s.proof" % [old, anonymous], "anonymous_action_id": anonymous, "outcome_id": "facility_action_resolved", "public_effect_label": "设施建成", "action_domain": "facility"})
	var first := str(receipts[0].combat_receipt_id)
	var second := str(receipts[1].combat_receipt_id)
	var started: Array[String] = []
	var finished: Array[String] = []
	var folded_anchors: Array[Rect2] = []
	var terminal_counts: Array[int] = []
	var start := func(r: Dictionary, evidence: Dictionary) -> void:
		started.append(str(r.get("combat_receipt_id")))
		if r.get("combat_receipt_id") == second:
			folded_anchors.append(evidence.get("source_rect", Rect2()) as Rect2)
			folded_anchors.append(evidence.get("target_rect", Rect2()) as Rect2)
	var finish := func(id: String, evidence: Dictionary) -> void:
		finished.append(id)
		terminal_counts.append(int(evidence.get("terminal_stage_count", 0)))
	arrangement.connect("resolution_presentation_started", start)
	arrangement.connect("resolution_presentation_finished", finish)
	arrangement.call("apply_public_arrangement", [], "结算中", "", "", {"phase": "resolving", "batch_id": old})
	for receipt in receipts:
		var queued := arrangement.call("consume_public_resolution_receipt", receipt) as Dictionary
		_expect(queued.get("queued") == true, "each public opening receipt enters the normal serial presentation queue")
	var deadline := Time.get_ticks_msec() + 3000
	while started.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	var toggle := arrangement.find_child("PopoutToggle", true, false) as Button
	var pin := arrangement.get("_popout_pin") as Button
	var handle := arrangement.get("_popout_handle") as Button
	_expect(started == [first] and toggle.is_visible_in_tree(), "the previous batch has a genuine active public receipt and expanded drawer")
	for context: Dictionary in [{"phase": "maintenance", "batch_id": old}, {"phase": "submission", "batch_id": now}, {"phase": "submission", "batch_id": now, "previous_planning_batch": "batch.match.other.0001"}]:
		arrangement.call("apply_public_arrangement", [], "提交", "", "", context)
		toggle.pressed.emit()
		_expect(toggle.is_visible_in_tree() and not handle.is_visible_in_tree(), "same, locked or foreign projection keeps its full serial presentation")
	var actionable := {"phase": "submission", "batch_id": now, "previous_planning_batch": old}
	arrangement.call("apply_public_arrangement", [], "提交", "", "", actionable)
	pin.set_pressed_no_signal(true)
	pin.pressed.emit()
	arrangement.call("collapse_for_target_selection")
	_expect(toggle.is_visible_in_tree(), "pinned serial presentation remains expanded")
	pin.set_pressed_no_signal(false)
	pin.pressed.emit()
	toggle.pressed.emit()
	_expect(handle.is_visible_in_tree() and not toggle.is_visible_in_tree() and not (arrangement.call("drawer_global_rect") as Rect2).has_area(), "player collapse returns hit testing to the current map")
	_expect(arrangement.call("serial_resolution_yields_camera", first) == true and arrangement.call("serial_resolution_yields_camera", second) == false, "only the actually playing folded receipt yields its camera")
	handle.pressed.emit()
	_expect(toggle.is_visible_in_tree() and arrangement.call("serial_resolution_yields_camera", first) == false, "the normal handle restores inspection of the same playing card")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape, true)
	escape = escape.duplicate() as InputEventKey
	escape.pressed = false
	root.push_input(escape, true)
	_expect(handle.is_visible_in_tree() and not toggle.is_visible_in_tree(), "a genuine Escape key pair folds the verified previous serial presentation")
	handle.pressed.emit()
	arrangement.call("collapse_for_target_selection")
	_expect(handle.is_visible_in_tree(), "selecting a target can also fold the previous batch")
	arrangement.call("restore_after_target_selection")
	_expect(toggle.is_visible_in_tree(), "ending a temporary target selection restores the expanded presentation")
	arrangement.call("collapse_for_target_selection")
	arrangement.call("apply_public_arrangement", [], "提交", "", "", {"phase": "submission", "batch_id": now})
	_expect(toggle.is_visible_in_tree(), "closing the local submission gate revokes a previous target fold")
	arrangement.call("apply_public_arrangement", [], "提交", "", "", actionable)
	toggle.pressed.emit()
	arrangement.call("apply_public_arrangement", [], "提交", "更新", "", actionable)
	_expect(handle.is_visible_in_tree(), "passive public refresh preserves the player's explicit collapse")
	var replay := arrangement.call("consume_public_resolution_receipt", receipts[0]) as Dictionary
	_expect(replay.get("replayed") == true and handle.is_visible_in_tree(), "replayed receipt cannot reopen a folded drawer or enter the queue")
	deadline = Time.get_ticks_msec() + 12000
	while finished.size() < 2 and Time.get_ticks_msec() < deadline:
		await process_frame
	var handle_rect := handle.get_global_rect()
	_expect(started == [first, second] and finished == started and terminal_counts == [1, 1], "both original IDs start and finish in order with exactly one terminal each")
	_expect(handle_rect.has_area() and folded_anchors == [handle_rect, handle_rect] and handle.is_visible_in_tree(), "the real compact control anchors the next serial animation while the map remains exposed")
	var debug := arrangement.call("arrangement_debug_snapshot") as Dictionary
	_expect(int(debug.get("resolution_prestart_failure_count", -1)) == 0 and int(debug.get("resolution_collision_count", -1)) == 0, "folding causes no prestart failure or receipt collision")
	print("V076_PREVIOUS_BATCH_MAP|started=%d|finished=%d|terminals=%s|handle=%s|prestart=%d" % [started.size(), finished.size(), str(terminal_counts), str(handle_rect), int(debug.get("resolution_prestart_failure_count", -1))])
	arrangement.disconnect("resolution_presentation_started", start)
	arrangement.disconnect("resolution_presentation_finished", finish)


func _run_drawer_width_only() -> void:
	var host_width := 832.0 # playable stage in the 1280x800 layout
	var stage := Control.new()
	stage.size = Vector2(host_width, 620.0)
	root.add_child(stage)
	var arrangement := ArrangementScene.instantiate() as Control
	stage.add_child(arrangement)
	arrangement.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	var phase := "Resolved · Factory construction on the opposite side of the planet"
	arrangement.apply_public_arrangement([], phase, "", "")
	arrangement.call("_set_popout_expanded", true, false)
	for pass_index in range(4):
		await process_frame
	var host := arrangement.find_child("PublicArrangementPopoutHost", true, false) as Control
	var panel := arrangement.find_child("PublicArrangementCardTablePopout", true, false) as PanelContainer
	var label := arrangement.get("_popout_phase") as Label
	var rect := panel.get_global_rect()
	var safe_right := host.get_global_rect().end.x
	_expect(panel.is_visible_in_tree() and absf(host.size.x - host_width) < 2.0, "drawer measured expanded at the compact game stage")
	_expect(label.text == phase and panel.tooltip_text == phase, "full phase remains available even when truncated")
	_expect(rect.end.x <= safe_right and rect.position.x >= safe_right - host_width * 0.39, "long phase does not expand the drawer into playable planet space")
	print("DRAWER_WIDTH_ONLY|", JSON.stringify({"width": panel.size.x, "combined_minimum": panel.get_combined_minimum_size().x, "host": host.size.x, "x": rect.position.x, "right": rect.end.x}))
	_finish()
