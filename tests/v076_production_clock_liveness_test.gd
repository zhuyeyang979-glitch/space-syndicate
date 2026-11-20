extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const FIXED_SEED := 900626424
const TEST_VIEWPORT := Vector2i(1600, 960)

var _checks := 0
var _failures: Array[String] = []
var _application: Node
var _screen: Control
var _flow: Node
var _runtime: Node
var _pace_terminals: Dictionary = {}
var _pace_changes := 0
var _pace_requests := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = TEST_VIEWPORT
	var packed := load(MAIN_SCENE) as PackedScene
	_expect(packed != null, "production main scene loads for clock liveness")
	if packed == null:
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	for _frame in range(8):
		await process_frame
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition") as Node
	_expect(_screen != null, "production V075 screen is composed")
	_expect(_flow != null, "production runtime composition is composed")
	if _screen == null or _flow == null:
		await _finish()
		return
	_runtime = _flow.get("_runtime_owner") as Node
	_expect(_runtime != null, "liveness probe uses the existing RuntimeOwner")
	if _runtime == null:
		await _finish()
		return

	_flow.connect("receipt_ready", _observe_pace_terminal)
	_flow.connect("pacing_state_changed", func(_state: Dictionary) -> void: _pace_changes += 1)
	_screen.connect("application_intent_requested", func(intent: Dictionary) -> void:
		if intent.get("intent_kind") == "ui.pacing.set":
			_pace_requests += 1
	)
	_configure_new_game()
	var start := _screen.find_child("StartConfiguredButton", true, false) as Button
	_expect(start != null, "production new-game action is present")
	if start == null:
		await _finish()
		return
	start.pressed.emit()
	for _frame in range(60):
		await process_frame
		if bool((_flow.call("local_snapshot") as Dictionary).get("match_started", false)):
			break
	var initial := _flow.call("local_snapshot") as Dictionary
	_expect(bool(initial.get("match_started", false)), "new game starts in the production path")

	var coach := _screen.get_node_or_null("V073PlaytestCoachMarks") as Node
	var skip := coach.find_child("CoachSkipAll", true, false) as Button if coach != null else null
	_expect(skip != null, "coach exposes the real skip control")
	for _frame in range(30):
		await process_frame
		if coach != null and bool((coach.call("debug_snapshot") as Dictionary).get("active", false)):
			break
	var paused_before := _runtime.call("debug_snapshot") as Dictionary
	var paused_clock := int(paused_before.get("authoritative_clock_msec", -1))
	var paused_pace := int(paused_before.get("playtest_pace_multiplier", -1))
	_expect(paused_pace == 0, "coach pause is visible as zero effective runtime pace")
	await create_timer(1.0).timeout
	var paused_after := _runtime.call("debug_snapshot") as Dictionary
	_expect(
		int(paused_after.get("authoritative_clock_msec", -2)) == paused_clock,
		"coach pause does not advance the authoritative submission clock"
	)

	_check_coach_pace_status()
	if skip != null and bool((coach.call("debug_snapshot") as Dictionary).get("active", false)):
		skip.pressed.emit()
	for _frame in range(120):
		await process_frame
		var coach_closed := coach == null or not bool((coach.call("debug_snapshot") as Dictionary).get("active", false))
		var pace_restored := int((_flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", 0)) > 0
		if coach_closed and pace_restored:
			break
	var resumed_before := _runtime.call("debug_snapshot") as Dictionary
	var resumed_clock := int(resumed_before.get("authoritative_clock_msec", -1))
	var resumed_remaining := float(resumed_before.get("submission_seconds_remaining", -1.0))
	_expect(int(resumed_before.get("playtest_pace_multiplier", 0)) > 0, "closing coach restores a running pace")

	var countdown := _screen.find_child("BottomCountdownOverlay", true, false) as Control
	_expect(countdown != null, "production screen contains the reused BottomCountdownBar")
	if countdown != null:
		_expect(countdown.mouse_filter == Control.MOUSE_FILTER_IGNORE, "countdown bar does not intercept input")
		var label := countdown.find_child("CardResolutionRevealTimerLabel", true, false) as Label
		var bar := countdown.find_child("CardResolutionRevealTimerBar", true, false) as ProgressBar
		_expect(label != null and bar != null, "countdown bar exposes its existing label and progress controls")
		_expect(countdown.visible, "countdown is visible during the submission phase")
		if label != null:
			_expect(not label.text.strip_edges().is_empty(), "countdown label is populated from the submission view model")
		if bar != null:
			_expect(bar.value >= 0.0 and bar.value <= 100.0, "countdown ratio is bounded")

	await create_timer(1.0).timeout
	var resumed_after := _runtime.call("debug_snapshot") as Dictionary
	_expect(
		int(resumed_after.get("authoritative_clock_msec", -1)) > resumed_clock,
		"authoritative clock advances after coach close"
	)
	_expect(
		float(resumed_after.get("submission_seconds_remaining", -1.0)) < resumed_remaining,
		"submission remaining decreases after coach close"
	)

	# The production composition is intentionally rendered in this probe. On a
	# headless machine its full presentation tree can run below real-time, so
	# use the existing user-facing 4x pacing control for the expiry leg after
	# proving the default Candidate 2 pace is live. This remains an ordinary
	# pacing intent and never injects a clock value or locks the submission.
	await _check_terminal_pace_statuses()
	var fast_pace_result := _flow.submit_intent(
		_flow.issue_intent("ui.pacing.set", {"multiplier": 4})
	) as Dictionary
	_expect(bool(fast_pace_result.get("accepted", false)), "4x pacing intent is accepted for the expiry leg")
	_expect(
		int((_flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", 0)) == 4,
		"4x pacing is effective for the natural expiry leg"
	)

	var resolving_seen := false
	var wait_until := Time.get_ticks_msec() + 60_000
	while Time.get_ticks_msec() < wait_until:
		await process_frame
		var snapshot := _flow.call("local_snapshot") as Dictionary
		var phase := str(snapshot.get("phase", ""))
		if phase == "resolving":
			resolving_seen = true
			break
	_expect(resolving_seen, "natural submission expiry reaches resolving without a lock injection")
	# Resolution-to-maintenance is covered by the existing settlement/readiness
	# probes. This production liveness probe stops at the first authoritative
	# resolving edge so a slow headless presentation tree cannot turn a proven
	# clock expiry into a timeout.
	await _finish()


func _observe_pace_terminal(receipt: Dictionary) -> void:
	if receipt.get("intent_kind") == "ui.pacing.set" and receipt.get("schema") == "V075ApplicationReceiptV1":
		_pace_terminals[str(receipt.get("intent_id", ""))] = receipt.duplicate(true)


func _check_pace_label(tag: String, raw: String, visible: String, positive: bool) -> void:
	var label := _screen.get_node("%ActionStatus") as Label
	var rendered := label.tr(label.text) if label.can_auto_translate() else label.text
	_expect(label.is_visible_in_tree() and label.text == raw and rendered == visible and label.modulate == Color("#7ce5ae" if positive else "#ff8f8f"), "production pace status text and polarity: " + tag)
	print("V076_PACING_ACTION_STATUS|case=%s|locale=%s|raw=%s|visible=%s" % [tag, TranslationServer.get_locale(), label.text, rendered])


func _check_coach_pace_status() -> void:
	var english := TranslationServer.get_locale().get_slice("_", 0) == "en"
	var saved := int(_screen.get("_coach_pacing_restore_multiplier"))
	var receipts_before := _pace_terminals.size()
	var changes_before := _pace_changes
	var intents_before := _pace_requests
	_screen.call("_request_pacing_multiplier", 2)
	var expected := "Resumes at 2× after the tutorial." if english else "教学结束后恢复 2×"
	_check_pace_label("coach_deferred_2", expected, expected, true)
	_expect(_screen.get("_coach_pacing_gate_active") == true and _screen.get("_coach_pacing_restore_multiplier") == 2
		and _pace_requests == intents_before and _pace_terminals.size() == receipts_before and _pace_changes == changes_before
		and int((_flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 0 and int(_runtime.call("playtest_pace_multiplier")) == 0,
		"tutorial defers only the restore selection, without a new request, receipt or clock change")
	# Restore the original preference through the same presentation callback before the liveness leg.
	_screen.call("_request_pacing_multiplier", saved)


func _check_terminal_pace_statuses() -> void:
	var english := TranslationServer.get_locale().get_slice("_", 0) == "en"
	var older_two: Dictionary = {}
	for multiplier: int in [0, 1, 2, 4, 3]:
		var before := _flow.call("pacing_snapshot") as Dictionary
		var changes_before := _pace_changes
		var command := _flow.call("issue_intent", "ui.pacing.set", {"multiplier":multiplier}) as Dictionary
		var id := str(command.get("intent_id", ""))
		_flow.call("submit_intent", command)
		for frame in range(120):
			if _pace_terminals.has(id):
				break
			await process_frame
		var receipt := _pace_terminals.get(id, {}) as Dictionary
		var valid := multiplier != 3
		var after := _flow.call("pacing_snapshot") as Dictionary
		var expected_pace := multiplier if valid else int(before.get("effective_multiplier", -1))
		var state := receipt.get("pacing", {}) as Dictionary
		_expect(not id.is_empty() and receipt.get("intent_id") == id and receipt.get("accepted") == valid and receipt.get("reason_code") == ("playtest_pace_applied" if valid else "playtest_pace_multiplier_invalid"),
			"same terminal application receipt for multiplier " + str(multiplier))
		_expect(after.get("effective_multiplier") == expected_pace and after.get("multiplier") == expected_pace and int(_runtime.call("playtest_pace_multiplier")) == expected_pace
			and _pace_changes == changes_before + (1 if valid else 0)
			and (state.get("multiplier") == multiplier and state.get("effective_multiplier") == multiplier if valid else state.is_empty()),
			"actual Flow state, RuntimeOwner and change signal for multiplier " + str(multiplier))
		var source := "速度切换被拒绝"
		var expected := "Speed change declined." if english else source
		if valid and multiplier == 0:
			source = "已暂停"
			expected = "Paused" if english else source
		elif valid:
			source = ("Speed set to %d×" if english else "已切换至 %d×") % multiplier
			expected = source
		_check_pace_label("terminal_" + str(multiplier), source, expected, valid)
		if multiplier == 2:
			older_two = receipt.duplicate(true)
		elif multiplier == 4:
			# Replay the earlier real terminal at the screen boundary. This exercises
			# the late FIFO guard independently of native input and time progression.
			var count_before := _pace_terminals.size()
			_screen.call("apply_receipt", older_two)
			_check_pace_label("older_2_after_4", source, expected, true)
			_expect(_pace_terminals.size() == count_before and _pace_changes == changes_before + 1 and int(_screen.get("_pacing_multiplier")) == 4 and int(_runtime.call("playtest_pace_multiplier")) == 4, "an old acknowledgement cannot revert a newer pace or publish another terminal")


func _configure_new_game() -> void:
	var player_option := _screen.find_child("PlayerCountOption", true, false) as OptionButton
	var seed_input := _screen.find_child("SeedInput", true, false) as LineEdit
	if player_option != null:
		for index in range(player_option.item_count):
			if int(player_option.get_item_metadata(index)) == 4:
				player_option.select(index)
				break
	if seed_input != null:
		seed_input.text = str(FIXED_SEED)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error(message)


func _finish() -> void:
	if _application != null and is_instance_valid(_application):
		_application.queue_free()
		await process_frame
		await process_frame
	print(
		"V076_PRODUCTION_CLOCK_LIVENESS|status=%s|passed=%d|total=%d|failures=%s"
		% [
			"PASS" if _failures.is_empty() else "FAIL",
			_checks - _failures.size(),
			_checks,
			JSON.stringify(_failures),
		]
	)
	quit(0 if _failures.is_empty() else 1)
