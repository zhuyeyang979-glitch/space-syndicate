extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const FIXED_SEED := 900626424
const MAX_WAIT_FRAMES := 20

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load(MAIN_SCENE) as PackedScene
	_expect(packed != null, "production main.tscn loads")
	if packed == null:
		_finish()
		return
	var application := packed.instantiate()
	root.add_child(application)
	for _frame in range(4):
		await process_frame
	var screen := application.get_node_or_null("V075GameScreen") as Control
	var flow := application.get_node_or_null("V075RuntimeComposition") as Node
	var overlay := application.get_node_or_null(
		"V075NewGameLoadingOverlay"
	) as Control
	_expect(screen != null, "production screen exists")
	_expect(flow != null, "production ApplicationFlow exists")
	_expect(overlay != null, "presentation-only loading overlay exists")
	if screen == null or flow == null or overlay == null:
		application.queue_free()
		await process_frame
		_finish()
		return
	var player_option := screen.find_child(
		"PlayerCountOption",
		true,
		false
	) as OptionButton
	var seed_input := screen.find_child("SeedInput", true, false) as LineEdit
	var start_button := screen.find_child(
		"StartConfiguredButton",
		true,
		false
	) as Button
	_expect(
		player_option != null and seed_input != null and start_button != null,
		"real New Game controls exist"
	)
	for index in range(player_option.item_count):
		if int(player_option.get_item_metadata(index)) == 4:
			player_option.select(index)
			break
	seed_input.text = str(FIXED_SEED)
	var before := overlay.call("debug_snapshot") as Dictionary
	_expect(
		not bool(before.get("active", true))
		and not bool(before.get("visible", true)),
		"loading overlay starts hidden and idle"
	)
	start_button.pressed.emit()
	var immediate := overlay.call("debug_snapshot") as Dictionary
	_expect(
		bool(immediate.get("active", false))
		and bool(immediate.get("visible", false)),
		"New Game click immediately exposes blocking loading feedback"
	)
	_expect(
		str(immediate.get("stage_id", "")) == "request_received"
		and int(immediate.get("stage_index", 0)) == 1,
		"first loading stage names request receipt"
	)
	_expect(
		not bool((flow.call("local_snapshot") as Dictionary).get(
			"match_started",
			false
		)),
		"feedback renders before synchronous authority initialization begins"
	)
	var staged: Dictionary = {}
	for _frame in range(3):
		await process_frame
		staged = overlay.call("debug_snapshot") as Dictionary
		if str(staged.get("stage_id", "")) == "authority_initialization":
			break
	_expect(
		bool(staged.get("active", false))
		and str(staged.get("stage_id", ""))
			== "authority_initialization",
		"second rendered frame explains world, track and AI initialization"
	)
	for _frame in range(MAX_WAIT_FRAMES):
		await process_frame
		if int((overlay.call("debug_snapshot") as Dictionary).get(
			"first_playable_count",
			0
		)) == 1:
			break
	var after := overlay.call("debug_snapshot") as Dictionary
	var snapshot := flow.call("local_snapshot") as Dictionary
	_expect(
		bool(snapshot.get("match_started", false))
		and str(snapshot.get("phase", "")) == "submission",
		"existing synchronous authority opens the real submission phase"
	)
	_expect(
		int(after.get("begin_count", 0)) == 1
		and int(after.get("first_playable_count", 0)) == 1
		and int(after.get("failure_count", -1)) == 0,
		"one click reaches first-playable exactly once"
	)
	_expect(
		not bool(after.get("active", true))
		and not bool(after.get("visible", true))
		and str(after.get("stage_id", "")) == "first_playable",
		"overlay closes only after one presented playable frame"
	)
	_expect(
		(after.get("stage_history", []) as Array) == [
			"request_received",
			"authority_initialization",
			"projection_received",
			"first_playable",
		],
		"loading stages advance monotonically without invented domain progress"
	)
	var latency_msec := int(after.get(
		"click_to_first_playable_msec",
		0
	))
	_expect(
		latency_msec > 0 and latency_msec < 60000,
		"click-to-first-playable uses a bounded monotonic duration"
	)
	_expect(
		str(after.get("measurement_clock", ""))
			== "Time.get_ticks_msec.presentation_only"
		and int(after.get("gameplay_owner_count", -1)) == 0
		and int(after.get("tick_owner_count", -1)) == 0
		and int(after.get("rng_owner_count", -1)) == 0
		and int(after.get("world_mutation_count", -1)) == 0
		and int(after.get(
			"authority_initialization_async_split_count",
			-1
		)) == 0,
		"loading measurement owns no gameplay, tick, RNG or world state"
	)
	var telemetry := application.get_node(
		"V075RuntimeComposition/V073PlaytestTelemetryService"
	) as Node
	var timing_events: Array = []
	for event_variant in telemetry.call("events_snapshot") as Array:
		var event := event_variant as Dictionary
		var payload := event.get("payload", {}) as Dictionary
		if (
			str(event.get("event_type", ""))
				== "playtest_marker_recorded"
			and str(payload.get("marker_type", ""))
				== "new_game_first_playable"
		):
			timing_events.append(event.duplicate(true))
	_expect(
		timing_events.size() == 1
		and bool(after.get("telemetry_recorded", false)),
		"local observation telemetry records first-playable exactly once"
	)
	if timing_events.size() == 1:
		var payload := (
			(timing_events[0] as Dictionary).get("payload", {}) as Dictionary
		)
		_expect(
			int(payload.get("latency_ms", -1)) == latency_msec
			and str(payload.get("phase", "")) == "submission"
			and str(payload.get("source_surface", ""))
				== "new_game_loading_overlay",
			"telemetry carries the exact public startup duration and phase"
		)
	var flow_debug := flow.call("debug_snapshot") as Dictionary
	_expect(
		int(flow_debug.get("v076_kernel_owner_count", 0)) == 1
		and int(flow_debug.get("gameplay_owner_count", 0)) == 1
		and int(flow_debug.get("v076_public_batch_entry_count", -1)) == 0
		and int(flow_debug.get(
			"v076_shared_sushi_track_resolution_count",
			-1
		)) == 0,
		"existing Kernel and Runtime owners remain the only authorities"
	)
	application.queue_free()
	await process_frame
	await process_frame
	await _check_loading_signal_order()
	_finish()


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error(message)


func _finish() -> void:
	print((
		"V076_NEW_GAME_LOADING_FEEDBACK_TEST|status=%s|passed=%d|total=%d|"
		+ "failures=%s"
	) % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks - _failures.size(),
		_checks,
		JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)



class LoadingOrderFlow:
	extends Node

	signal projection_changed(snapshot: Dictionary)
	signal receipt_ready(receipt: Dictionary)

	var submitted_intents: Array[Dictionary] = []

	func submit_intent(intent: Dictionary) -> void:
		submitted_intents.append(intent.duplicate(true))


class LoadingOrderTelemetry:
	extends Node

	var events: Array[Dictionary] = []

	func record_presentation_event(event_type: String, payload: Dictionary) -> bool:
		events.append({"event_type": event_type, "payload": payload.duplicate(true)})
		return true


class LoadingOrderFixture:
	extends RefCounted

	var container: Node
	var flow: LoadingOrderFlow
	var telemetry: LoadingOrderTelemetry
	var overlay: Control
	var stages: Array[Dictionary] = []

	func record_stage(snapshot: Dictionary) -> void:
		stages.append(snapshot.duplicate(true))

	func state() -> Dictionary:
		return overlay.call("debug_snapshot") as Dictionary


func _check_loading_signal_order() -> void:
	var packed := load("res://scenes/ui/v075/V075NewGameLoadingOverlay.tscn") as PackedScene
	_expect(packed != null, "real loading scene exists for publication-order regression")
	if packed == null:
		return
	await _check_projection_before_receipt(packed)
	await _check_receipt_before_projection(packed)
	await _check_rejected_and_stale_receipts(packed)


func _loading_order_fixture(packed: PackedScene) -> LoadingOrderFixture:
	var fixture := LoadingOrderFixture.new()
	fixture.container = Node.new()
	fixture.flow = LoadingOrderFlow.new()
	fixture.telemetry = LoadingOrderTelemetry.new()
	fixture.overlay = packed.instantiate() as Control
	var screen := Control.new()
	fixture.container.add_child(fixture.flow)
	fixture.container.add_child(fixture.telemetry)
	fixture.container.add_child(screen)
	fixture.container.add_child(fixture.overlay)
	root.add_child(fixture.container)
	_expect(bool(fixture.overlay.call("bind_sources", fixture.flow, screen, fixture.telemetry)),
		"real loading scene binds the test Flow and telemetry sources")
	fixture.overlay.connect("loading_stage_changed", Callable(fixture, "record_stage"))
	return fixture


func _loading_order_frames(count: int) -> void:
	for _frame in range(count):
		await process_frame


func _begin_loading_order_case(fixture: LoadingOrderFixture, intent_id: String) -> void:
	var before := fixture.flow.submitted_intents.size()
	fixture.overlay.call("intercept_application_intent", {
		"schema": "V075ApplicationIntentV1",
		"intent_kind": "new_game.start",
		"intent_id": intent_id,
		"parameters": {},
	})
	for _frame in range(MAX_WAIT_FRAMES):
		await process_frame
		if fixture.flow.submitted_intents.size() > before:
			break
	_expect(fixture.flow.submitted_intents.size() == before + 1
		and str(fixture.flow.submitted_intents.back().get("intent_id", "")) == intent_id
		and fixture.state().get("stage_id") == "authority_initialization",
		intent_id + " submits once after actual loading feedback frames")


func _loading_order_projection() -> Dictionary:
	return {
		"match_started": true,
		"phase": "submission",
		"roster": [{"player_id": "a"}, {"player_id": "b"}, {"player_id": "c"}],
		"unified_track": {},
		"legal_actions": [],
	}


func _loading_order_receipt(intent_id: String, accepted: bool, intent_kind := "new_game.start") -> Dictionary:
	return {
		"schema": "V075ApplicationReceiptV1",
		"intent_kind": intent_kind,
		"intent_id": intent_id,
		"accepted": accepted,
		"reason_code": "fixture_new_game_accepted" if accepted else "fixture_new_game_rejected",
	}


func _expect_loading_order_wait(fixture: LoadingOrderFixture, stage: String, accepted: bool, label: String) -> void:
	var state := fixture.state()
	_expect(state.get("active") == true and state.get("visible") == true
		and state.get("stage_id") == stage and state.get("receipt_accepted") == accepted
		and state.get("first_playable_count") == 0 and fixture.telemetry.events.is_empty(),
		label)


func _expect_loading_order_completion(fixture: LoadingOrderFixture, intent_id: String, failures: int) -> void:
	var state := fixture.state()
	_expect(state.get("intent_id") == intent_id
		and state.get("stage_id") == "first_playable"
		and state.get("active") == false and state.get("visible") == false
		and state.get("receipt_accepted") == true
		and state.get("begin_count") == failures + 1
		and state.get("first_playable_count") == 1 and state.get("failure_count") == failures,
		intent_id + " reaches first playable once and releases the overlay")
	var published: Array[Dictionary] = []
	for stage in fixture.stages:
		if stage.get("stage_id") == "first_playable":
			published.append(stage)
	_expect(published.size() == 1 and published[0].get("intent_id") == intent_id
		and published[0].get("active") == false and published[0].get("visible") == false
		and published[0].get("receipt_accepted") == true,
		intent_id + " publishes one first-playable event with final cleared flags")
	var event: Dictionary = fixture.telemetry.events[0] if fixture.telemetry.events.size() == 1 else {}
	var payload := event.get("payload", {}) as Dictionary
	_expect(state.get("telemetry_recorded") == true
		and event.get("event_type") == "playtest_marker_recorded"
		and payload.get("marker_type") == "new_game_first_playable"
		and payload.get("phase") == "submission"
		and payload.get("source_surface") == "new_game_loading_overlay",
		intent_id + " records one actual overlay completion marker")


func _check_projection_before_receipt(packed: PackedScene) -> void:
	var fixture := _loading_order_fixture(packed)
	var intent_id := "order.projection_first"
	await _begin_loading_order_case(fixture, intent_id)
	fixture.flow.projection_changed.emit(_loading_order_projection())
	await _loading_order_frames(3)
	_expect_loading_order_wait(fixture, "projection_received", false,
		"eligible projection can precede receipt by multiple frames without unlocking")
	fixture.flow.receipt_ready.emit(_loading_order_receipt(intent_id, true, "map.preview"))
	fixture.flow.receipt_ready.emit(_loading_order_receipt("order.other_intent", true))
	await _loading_order_frames(2)
	_expect_loading_order_wait(fixture, "projection_received", false,
		"wrong-kind and wrong-ID acceptance cannot unlock pending Start")
	fixture.flow.receipt_ready.emit(_loading_order_receipt(intent_id, true))
	_expect_loading_order_wait(fixture, "projection_received", true,
		"matching acceptance still waits for a later frame")
	# No later projection is emitted. Acceptance must wake the retained one.
	await _loading_order_frames(3)
	_expect_loading_order_completion(fixture, intent_id, 0)
	fixture.flow.receipt_ready.emit(_loading_order_receipt(intent_id, true))
	await _loading_order_frames(2)
	_expect(fixture.state().get("first_playable_count") == 1 and fixture.telemetry.events.size() == 1,
		"duplicate matching acceptance cannot replay a completed Start")
	fixture.container.queue_free()
	await process_frame


func _check_receipt_before_projection(packed: PackedScene) -> void:
	var fixture := _loading_order_fixture(packed)
	var intent_id := "order.receipt_first"
	await _begin_loading_order_case(fixture, intent_id)
	fixture.flow.receipt_ready.emit(_loading_order_receipt(intent_id, true))
	fixture.flow.projection_changed.emit({"match_started": false, "phase": "idle"})
	await _loading_order_frames(3)
	_expect_loading_order_wait(fixture, "authority_initialization", true,
		"receipt-first still requires a qualifying playable projection")
	fixture.flow.projection_changed.emit(_loading_order_projection())
	fixture.flow.projection_changed.emit(_loading_order_projection())
	_expect_loading_order_wait(fixture, "projection_received", true,
		"qualifying projection schedules first playable without completing synchronously")
	await _loading_order_frames(3)
	_expect_loading_order_completion(fixture, intent_id, 0)
	fixture.container.queue_free()
	await process_frame


func _check_rejected_and_stale_receipts(packed: PackedScene) -> void:
	var fixture := _loading_order_fixture(packed)
	var rejected_id := "order.rejected"
	await _begin_loading_order_case(fixture, rejected_id)
	fixture.flow.projection_changed.emit(_loading_order_projection())
	await _loading_order_frames(2)
	fixture.flow.receipt_ready.emit(_loading_order_receipt(rejected_id, false))
	await _loading_order_frames(2)
	var rejected := fixture.state()
	_expect(rejected.get("intent_id") == rejected_id and rejected.get("stage_id") == "failed"
		and rejected.get("active") == false and rejected.get("visible") == false
		and rejected.get("receipt_accepted") == false and rejected.get("failure_count") == 1
		and rejected.get("last_failure_reason") == "fixture_new_game_rejected"
		and rejected.get("first_playable_count") == 0 and fixture.telemetry.events.is_empty(),
		"matching rejection releases the overlay without presenting first playable")
	var current_id := "order.after_rejection"
	await _begin_loading_order_case(fixture, current_id)
	fixture.flow.projection_changed.emit(_loading_order_projection())
	fixture.flow.receipt_ready.emit(_loading_order_receipt(rejected_id, true))
	fixture.flow.receipt_ready.emit(_loading_order_receipt(rejected_id, false))
	await _loading_order_frames(3)
	_expect_loading_order_wait(fixture, "projection_received", false,
		"old generation acceptance and rejection cannot alter the new Start")
	fixture.flow.receipt_ready.emit(_loading_order_receipt(current_id, true))
	await _loading_order_frames(3)
	_expect_loading_order_completion(fixture, current_id, 1)
	fixture.container.queue_free()
	await process_frame
