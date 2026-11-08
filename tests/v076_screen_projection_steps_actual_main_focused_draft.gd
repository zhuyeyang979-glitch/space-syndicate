extends SceneTree
# E-only focused draft. NOT PARSED / NOT RUN / NOT A PASS OR PERFORMANCE CLAIM.
# Requires complete exact native candidate bindings installed by root.
# Twelve legal native queue/release pairs produce 24 genuine state events.
# This is not a 24-entry public-rail fixture. No authority/hand/DTO/receipt injection.
const MainScene := preload("res://scenes/main.tscn")
const ChapterCatalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const NativeCapture := preload("res://tests/fixtures/v076_screen_steps_native_authority_capture.gd")
const SOURCE_BINDINGS := {
	"res://scripts/ui/v075/v075_sample_game_screen.gd": "FD460876ECA41B7206FA572392B6607E73904DDE7A6488678959514191417703",
	"res://scripts/ui/v074/v074_sample_game_screen.gd": "04D0B8E6E47240028A0EE3CAC73BF163B4BCD2C3FE9778E9B216F58B412994B2",
	"res://scripts/v075_runtime/v075_application_flow.gd": "E190DD4DEAD4CBA8A26DEE14A6DC6356BB1D3C8625FAF523CE7D944F60DC3293",
	"res://tests/fixtures/v076_screen_steps_native_authority_capture.gd": "3837E3B7FF766C8C4F8D2AD9CF40895053810DD06B5E003741714ADC452D9ED8",
	"res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "7A56258918F0A53D8FDEC75D063F5F44EC143AE391B3B78D5442F4F517173605",
}
const VIEWPORT := Vector2i(1280, 800)
const PAIRS := 12
const MAX_DRAIN_FRAMES := 900
const MAX_LIFECYCLE_TICKS := 3000
const SIGNALS := ["receipt_ready", "owner_private_receipt_ready",
	"deck_lifecycle_presentation_receipt_ready", "track_presentation_receipt_ready",
	"public_resolution_ready", "final_settlement_presented", "runtime_fault_presented",
	"playtest_observation_ready"]
var _checks := 0
var _failures: Array[String] = []
var _evidence: Array[Dictionary] = []
var _saved_env: Dictionary = {}
var _capture: RefCounted = NativeCapture.new()
var _commodity_verified := false
var _window_verified := false
var _terminal_verified := false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	if not _source_bindings_ready():
		print("V076_SCREEN_PROJECTION_STEPS_FOCUSED_DRAFT|status=BLOCKED|failures=%s" % JSON.stringify(_failures))
		quit(2)
		return
	for key: String in ["V076_SCREEN_PROJECTION_STEPS", "V076_BOUNDED_PUBLIC_RAIL_RENDER",
		"SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER"]:
		_saved_env[key] = OS.get_environment(key)
	OS.set_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER", "0")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "0")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "0")
	root.size = VIEWPORT
	root.content_scale_size = VIEWPORT
	var off: Dictionary = await _paired_case(false)
	var on: Dictionary = await _paired_case(true)
	if not off.is_empty() and not on.is_empty():
		_expect(off["authority"] == on["authority"], "OFF/ON complete known native authority bytes")
		_expect(off["messages"] == on["messages"], "OFF/ON all complete official messages in order")
		_expect(off["sources"] == on["sources"], "OFF/ON exact 24 Owner-produced DTOs in order")
		_expect(off["view"] == on["view"], "OFF/ON final stable widget/card presentation contract")
	await _gate_and_view_case()
	await _commodity_case()
	await _lifecycle_case()
	_expect(_commodity_verified, "real sealed chapter commodity gate exercised")
	_expect(_window_verified, "real production window select/pin/close/reopen exercised while held")
	_expect(_terminal_verified, "real Flow terminal event waited for stages/original drain")
	for key: String in _saved_env:
		OS.set_environment(key, str(_saved_env[key]))
	print("V076_SCREEN_PROJECTION_STEPS_FOCUSED_DRAFT|status=%s|checks=%d|failures=%s|evidence=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks, JSON.stringify(_failures),
		JSON.stringify({"class": "ACTUAL_MAIN_NATIVE_COMPONENT", "natural_gameplay": false,
			"performance_acceptance": false, "authority_injection": false,
			"source_dto_injection": false, "old_rail_flag": 0, "rows": _evidence})])
	quit(0 if _failures.is_empty() else 1)

func _new_context(enabled: bool, chapter_id: String = "") -> Dictionary:
	OS.set_environment("V076_SCREEN_PROJECTION_STEPS", "1" if enabled else "0")
	var main: Node = MainScene.instantiate()
	var flow: Node = main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	await _frames(4)
	var screen: Control = main.get_node("V075GameScreen") as Control
	var owner: Node = flow.get_node("V075RuntimeOwner")
	var kernel: Node = flow.get_node("V076DeterministicKernel")
	var ctx: Dictionary = {"main": main, "flow": flow, "screen": screen, "owner": owner,
		"kernel": kernel, "enabled": enabled, "messages": [], "sources": [],
		"projections": [], "max_backlog": 0, "step_frames": []}
	for channel: String in SIGNALS:
		_expect(flow.has_signal(channel), "real Flow signal " + channel)
		if flow.has_signal(channel):
			flow.connect(channel, _record_message.bind(channel, ctx))
	flow.connect("projection_changed", _record_projection.bind(ctx))
	owner.connect("state_changed", _record_source.bind(ctx))
	var parameters: Dictionary = {"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}
	if not chapter_id.is_empty():
		var contract: Dictionary = ChapterCatalog.start_contract(chapter_id)
		_expect(bool(ChapterCatalog.validate_start_contract(contract).get("valid", false)),
			"Catalog creates sealed chapter contract")
		parameters = (contract.get("game_parameters", {}) as Dictionary).duplicate(true)
		parameters["chapter_start_contract"] = contract.duplicate(true)
	var started: Dictionary = _intent(flow, "new_game.start", parameters)
	_expect(bool(started.get("accepted", false)), "actual Main typed genesis accepted")
	if not bool(started.get("accepted", false)):
		await _dispose(ctx)
		return {}
	_expect(flow.get_script() == load("res://scripts/v075_runtime/v075_application_flow.gd")
		and screen.get_script() == load("res://scripts/ui/v075/v075_sample_game_screen.gd")
		and owner.get_script() == load("res://scripts/v075_runtime/v075_runtime_owner.gd"),
		"exact native Flow/Screen/Owner scripts")
	_expect(main.scene_file_path == "res://scenes/main.tscn" and flow.get_parent() == main
		and screen.get_parent() == main and owner.get_parent() == flow,
		"actual authored Main instance ancestry")
	_expect(screen.get("_v075_flow") == flow and owner.get("_v076_projection_port") == flow
		and owner.get("_v076_time_kernel") == kernel, "exact native instance binding")
	var connections: Array = kernel.get_signal_connection_list("tick_committed")
	_expect(connections.size() == 1
		and connections[0].get("callable") == Callable(flow, "_on_v076_tick_committed")
		and int(connections[0].get("flags", -1)) == 0, "one synchronous real Kernel consumer")
	_expect(int(kernel.call("current_tick")) == 0 and int(owner.get("_clock_msec")) == 0,
		"genesis before first committed Tick")
	_expect(screen.has_method("screen_projection_steps_snapshot"), "complete candidate Screen getter exists")
	if not screen.has_method("screen_projection_steps_snapshot"):
		await _dispose(ctx)
		return {}
	await _drain(ctx, "genesis")
	await _frames(4)
	for node: Node in main.find_children("CoachSkipAll", "Button", true, false):
		var skip: Button = node as Button
		if skip.is_visible_in_tree() and not skip.disabled:
			skip.emit_signal("pressed")
	await _frames(6)
	_expect(not bool(screen.get("_coach_pacing_gate_active")), "real CoachSkipAll closes original pacing fence")
	var menu: Node = main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	_expect(menu != null and menu.has_method("close_to_table"), "authored menu controller exists")
	if menu != null and menu.has_method("close_to_table"):
		_expect(bool(menu.call("close_to_table")), "original initial menu close to table")
	_expect(bool(_intent(flow, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)),
		"official 1x pacing selection")
	await _drain(ctx, "setup")
	await _frames(3)
	var steps: Dictionary = screen.call("screen_projection_steps_snapshot") as Dictionary
	_expect(bool(steps.get("enabled", false)) == enabled and not bool(steps.get("pending", true)),
		"new flag controls stages independently; old rail remains OFF")
	_expect(int(steps.get("max_sections_per_frame", -1)) == 2
		and int(steps.get("soft_budget_usec", -1)) == 8000, "fixed two-section/8000usec soft contract")
	_expect(flow.process_mode == Node.PROCESS_MODE_DISABLED, "fixture exclusively supplies world ticks")
	ctx["messages"] = []
	ctx["sources"] = []
	ctx["projections"] = []
	return ctx

func _paired_case(enabled: bool) -> Dictionary:
	var ctx: Dictionary = await _new_context(enabled)
	if ctx.is_empty():
		return {}
	var owner: Node = ctx["owner"]
	var flow: Node = ctx["flow"]
	var screen: Control = ctx["screen"]
	for pair_index: int in range(PAIRS):
		var option: Dictionary = _facility_option(owner)
		_expect(not option.is_empty(), "fresh native legal Starter option %d" % pair_index)
		if option.is_empty():
			break
		var queued: Dictionary = _queue_native(owner, option)
		_expect(bool(queued.get("accepted", false)), "native A queue accepted")
		if not bool(queued.get("accepted", false)) or (ctx["sources"] as Array).is_empty():
			_expect(false, "A must produce a genuine complete Owner state event")
			break
		var a_source: PackedByteArray = ((ctx["sources"] as Array)[-1] as Dictionary)["bytes"]
		flow.call("_process", 0.0)
		var publication: Dictionary = flow.call("bounded_ui_publication_snapshot") as Dictionary
		var a_sequence: int = int(publication.get("issued_event_sequence", 0))
		if enabled:
			_expect(bool((screen.call("screen_projection_steps_snapshot") as Dictionary).get("pending", false))
				and a_sequence > 0, "A owns actual privately issued Flow head")
			_expect(var_to_bytes(screen.get("_v075_snapshot")) == a_source, "A complete fresh model/readsets before yield")
		var completed: int = int(publication.get("completed_event_count", 0))
		var emitted: int = (ctx["projections"] as Array).size()
		var removed: Dictionary = owner.call("remove_queued_action", owner.call("local_player_id"),
			str((queued.get("binding", {}) as Dictionary).get("action_id", ""))) as Dictionary
		_expect(bool(removed.get("accepted", false)), "native B release accepted while A UI held")
		var b_source: PackedByteArray = ((ctx["sources"] as Array)[-1] as Dictionary)["bytes"]
		if enabled:
			_expect(int(flow.call("current_bounded_ui_publication_sequence", screen)) == a_sequence,
				"B cannot overwrite A issuer scope")
			_expect((ctx["projections"] as Array).size() == emitted
				and var_to_bytes(screen.get("_v075_snapshot")) == a_source, "B publication cannot overtake A")
			for repeated_poll: int in range(2):
				flow.call("_process", 0.0)
			_expect(int((flow.call("bounded_ui_publication_snapshot") as Dictionary).get("completed_event_count", 0))
				== completed, "same-frame polls cannot retire A early")
		await _drain(ctx, "pair.%d" % pair_index)
		_expect(var_to_bytes(screen.get("_v075_snapshot")) == b_source, "B completes with exact current model")
		_expect(not (screen.get("_pending_public_card_instance_ids") as Dictionary).has(
			str(option.get("card_instance_id", ""))), "released B card never retains A pending marker")
		await _frames(2)
		_expect(_face_present(screen, str(option.get("card_instance_id", ""))), "current released card has real hand Face")
	var sources: Array = ctx["sources"]
	var projections: Array = ctx["projections"]
	_expect(sources.size() == PAIRS * 2, "24 genuine native queue/release source events")
	_expect(projections.size() == sources.size(), "all complete source DTOs published once")
	for index: int in range(mini(sources.size(), projections.size())):
		_expect((sources[index] as Dictionary)["bytes"] == (projections[index] as Dictionary)["bytes"],
			"source FIFO complete DTO order %d" % index)
	await _frames(6)
	var result: Dictionary = {"authority": _authority_bytes(ctx), "messages": var_to_bytes(ctx["messages"]),
		"sources": _source_bytes(sources), "view": var_to_bytes(_view_contract(screen))}
	_evidence.append({"case": "paired", "enabled": enabled, "sources": sources.size(),
		"projections": projections.size(), "max_backlog": ctx["max_backlog"],
		"steps": screen.call("screen_projection_steps_snapshot"), "frame_steps": ctx["step_frames"]})
	await _dispose(ctx)
	return result

func _gate_and_view_case() -> void:
	var ctx: Dictionary = await _new_context(true)
	if ctx.is_empty():
		return
	await _binding_negatives(ctx)
	var option: Dictionary = _facility_option(ctx["owner"] as Node)
	_expect(not option.is_empty(), "input-gate fixture has genuine native legal option")
	if option.is_empty():
		await _dispose(ctx)
		return
	_expect(bool(_queue_native(ctx["owner"] as Node, option).get("accepted", false)), "input-gate real A admitted")
	(ctx["flow"] as Node).call("_process", 0.0)
	_expect(bool(((ctx["screen"] as Node).call("screen_projection_steps_snapshot") as Dictionary).get("pending", false)),
		"input probe tests actual pending head")
	await _input_and_view_probe(ctx, option)
	await _drain(ctx, "input gate")
	await _dispose(ctx)


func _binding_negatives(ctx: Dictionary) -> void:
	var flow: Node = ctx["flow"]
	var screen: Control = ctx["screen"]
	var before: PackedByteArray = _authority_bytes(ctx)
	var wrong := Control.new()
	root.add_child(wrong)
	_expect(not bool(flow.call("bind_bounded_ui_render_port", wrong)), "non-native Screen rejected")
	_expect(not bool(screen.call("begin_bounded_projection_publication", flow)),
		"native bound Flow outside emission cannot mint a scope")
	var other: Node = MainScene.instantiate()
	var other_flow: Node = other.get_node("V075RuntimeComposition")
	other_flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(other)
	await _frames(4)
	_expect(not bool(flow.call("bind_bounded_ui_render_port", other.get_node("V075GameScreen"))),
		"different actual Main Screen rejected")
	_expect(not bool(screen.call("begin_bounded_projection_publication", other_flow)),
		"different actual Main Flow issuer rejected")
	_expect(_authority_bytes(ctx) == before, "identity denials preserve authority bytes")
	wrong.queue_free()
	other.queue_free()
	await _frames(4)

func _input_and_view_probe(ctx: Dictionary, option: Dictionary) -> void:
	var screen: Control = ctx["screen"]
	var flow: Node = ctx["flow"]
	var before: PackedByteArray = _authority_bytes(ctx)
	var source: PackedByteArray = var_to_bytes(screen.get("_v075_snapshot"))
	var selection: PackedByteArray = var_to_bytes(_selection_contract(screen))
	var message_count: int = (ctx["messages"] as Array).size()
	var hand: Node = screen.get("_hand_rail") as Node
	_expect(hand != null and not hand.get_children().is_empty(), "current actual hand exists")
	if hand != null:
		for child: Node in hand.get_children():
			if not child.has_method("payload") or not child.has_method("debug_snapshot"):
				continue
			var card: Control = child as Control
			var face_state: Dictionary = card.call("debug_snapshot") as Dictionary
			_expect(bool(face_state.get("disabled", false)) and not bool(face_state.get("draggable", true)),
				"current real CardFace disabled and nondraggable")
			_expect(card.call("_get_drag_data", Vector2.ONE) == null, "actual Face drag payload null")
			var payload: Dictionary = card.call("payload") as Dictionary
			screen.call("_on_hand_card_activated", payload)
			screen.call("_on_hand_card_dragged", payload)
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = Vector2.ONE * 4.0
			var face: Control = card.call("card_face") as Control
			if face != null:
				face.call("_gui_input", click)
			click.position = screen.get_global_transform_with_canvas().affine_inverse() * card.get_global_rect().get_center()
			screen.call("_input", click)
			var motion := InputEventMouseMotion.new()
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			motion.position = click.position + Vector2(20.0, 0.0)
			motion.relative = Vector2(20.0, 0.0)
			screen.call("_input", motion)
			click.pressed = false
			var arrangement: Node = screen.get("_central_public_action_arrangement") as Node
			if arrangement != null:
				var drop_rect: Rect2 = arrangement.call("drag_drop_rect")
				if drop_rect.has_area():
					click.position = screen.get_global_transform_with_canvas().affine_inverse() * drop_rect.get_center()
			screen.call("_input", click)
			screen.call("_on_central_card_drop_requested", payload)
	screen.call("_handle_region_selection", str(option.get("target_region_id", "")), "planet_map")
	screen.call("_queue_option_binding", option.duplicate(true), "planet_map")
	screen.call("_confirm_current_action")
	var confirm: Button = screen.get("_current_action_confirm_button") as Button
	_expect(confirm != null and confirm.disabled, "fixed target confirm disabled while held")
	_expect(var_to_bytes(_selection_contract(screen)) == selection, "manual drag/Face/target/confirm leave selection unchanged")
	_expect((ctx["messages"] as Array).size() == message_count, "held paths emit no gameplay/rejection messages")
	_expect(var_to_bytes(screen.get("_v075_snapshot")) == source and _authority_bytes(ctx) == before,
		"all held input probes preserve complete source DTO and native authority")
	var seq: int = int(flow.call("current_bounded_ui_publication_sequence", screen))
	root.size = Vector2i(1152, 720)
	await _frames(2)
	root.size = VIEWPORT
	await _frames(2)
	_expect(int(flow.call("current_bounded_ui_publication_sequence", screen)) == seq
		and bool((screen.call("screen_projection_steps_snapshot") as Dictionary).get("pending", false)),
		"actual resize cannot complete/cancel held event")
	var modal: Control = (ctx["main"] as Node).get_node_or_null(
		"OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay") as Control
	_expect(modal != null, "actual authored modal exists")
	if modal != null:
		var previous: bool = modal.visible
		modal.visible = true
		await _frames(1)
		modal.visible = previous
		await _frames(1)
	var coach: Node = screen.get("_coach_marks") as Node
	_expect(coach != null and coach.has_method("restart_from_settings"), "real Coach view API exists")
	if coach != null:
		coach.call("restart_from_settings")
		await _frames(1)
		var close: Button = coach.get_node_or_null("%CoachClose") as Button
		_expect(close != null, "actual CoachClose exists")
		if close != null:
			close.emit_signal("pressed")
		await _frames(3)
	_expect(int(flow.call("current_bounded_ui_publication_sequence", screen)) == seq,
		"modal and Coach close fence never retire current head")
	_expect(_authority_bytes(ctx) == before, "resize/modal/Coach view operations preserve native authority")

func _commodity_case() -> void:
	var ctx: Dictionary = await _new_context(true, "chapter.01.first_starter_facility")
	if ctx.is_empty():
		return
	var owner: Node = ctx["owner"]
	var screen: Control = ctx["screen"]
	var flow: Node = ctx["flow"]
	_expect(str(owner.get("_v076_commodity_policy")) == "commodity_chain_candidate_v1",
		"commodity case uses only validated sealed chapter economics")
	var snapshot: Dictionary = flow.call("local_snapshot") as Dictionary
	var facts: Dictionary = (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var inventory: Array = facts.get("commodity_inventory", []) as Array
	if inventory.is_empty():
		# Strict fixture blocker. Do not substitute synthetic inventory or claim coverage.
		_expect(false, "BLOCKED: sealed chapter produced no native commodity inventory; provide a legal native acquisition fixture")
		await _dispose(ctx)
		return
	var commodity: Dictionary = inventory[0] as Dictionary
	screen.call("_on_commodity_inventory_activated", commodity.duplicate(true))
	var option: Dictionary = _facility_option(owner)
	_expect(not option.is_empty(), "commodity fixture has legal native state producer")
	if option.is_empty():
		await _dispose(ctx)
		return
	_expect(bool(_queue_native(owner, option).get("accepted", false)), "commodity held event is native queue")
	flow.call("_process", 0.0)
	_expect(bool((screen.call("screen_projection_steps_snapshot") as Dictionary).get("pending", false)),
		"commodity gate owns privately issued actual head")
	var before: PackedByteArray = _authority_bytes(ctx)
	var source: PackedByteArray = var_to_bytes(screen.get("_v075_snapshot"))
	var selection: PackedByteArray = var_to_bytes(_selection_contract(screen))
	screen.call("_on_commodity_inventory_activated", commodity.duplicate(true))
	screen.call("_confirm_current_action")
	var choices: Node = screen.get("_region_popup_choices") as Node
	if choices != null:
		for node: Node in choices.find_children("*", "Button", true, false):
			_expect((node as Button).disabled, "actual commodity target/install/merge choice disabled")
	var preview: Node = screen.get("_commodity_hand_preview_rail") as Node
	_expect(preview != null and not preview.get_children().is_empty(), "actual commodity Face consumer exists")
	if preview != null:
		for card: Node in preview.get_children():
			if card.has_method("debug_snapshot"):
				_expect(bool((card.call("debug_snapshot") as Dictionary).get("disabled", false)),
					"actual commodity Face disabled")
	_expect(var_to_bytes(_selection_contract(screen)) == selection
		and var_to_bytes(screen.get("_v075_snapshot")) == source and _authority_bytes(ctx) == before,
		"commodity callbacks and confirmation preserve source/authority")
	_commodity_verified = true
	await _drain(ctx, "commodity")
	await _dispose(ctx)

func _lifecycle_case() -> void:
	var ctx: Dictionary = await _new_context(true)
	if ctx.is_empty():
		return
	var owner: Node = ctx["owner"]
	var flow: Node = ctx["flow"]
	var kernel: Node = ctx["kernel"]
	var screen: Control = ctx["screen"]
	for tick_index: int in range(MAX_LIFECYCLE_TICKS):
		var drained: bool = await _drain(ctx, "lifecycle")
		if not drained:
			break
		var phase: String = str(owner.call("phase"))
		if phase == "settled":
			await _frames(4)
			var overlay: Control = screen.get("_settlement_overlay") as Control
			_expect(overlay != null and overlay.visible, "production terminal overlay appears after full drain")
			var final_count := 0
			for row: Dictionary in ctx["messages"] as Array:
				final_count += int(str(row.get("channel", "")) == "final_settlement_presented")
			_expect(final_count == 1, "one real Flow final-settlement message; no fixture final")
			_terminal_verified = true
			break
		if phase == "failed":
			_expect(false, "native lifecycle failed")
			break
		var local: String = str(owner.call("local_player_id"))
		if phase == "submission" and not bool((owner.get("_locked_by_player") as Dictionary).get(local, false)):
			_expect(bool(_intent(flow, "submission.lock").get("accepted", false)), "normal local lock accepted")
			await _drain(ctx, "local lock")
		elif phase == "maintenance" and not bool((owner.get("_maintenance_done") as Dictionary).get(local, false)):
			_expect(bool(_intent(flow, "maintenance.finish").get("accepted", false)), "normal local maintenance accepted")
			await _drain(ctx, "maintenance")
		var advanced: Dictionary = kernel.call("advance_ticks", 1) as Dictionary
		_expect(bool(advanced.get("accepted", false)) and int(advanced.get("advanced_tick_count", 0)) == 1,
			"real native Kernel commits/consumes one tick")
		if not bool(advanced.get("accepted", false)):
			break
		flow.call("_process", 0.0)
		if bool((screen.call("screen_projection_steps_snapshot") as Dictionary).get("pending", false)):
			if str(owner.call("phase")) == "settled":
				var overlay: Control = screen.get("_settlement_overlay") as Control
				_expect(overlay != null and not overlay.visible, "terminal overlay waits for held stages/original drain")
			if not _window_verified:
				_window_verified = await _window_probe(ctx)
	await _drain(ctx, "lifecycle complete")
	_evidence.append({"case": "native lifecycle", "actual_window": _window_verified,
		"actual_terminal": _terminal_verified, "tick": kernel.call("current_tick"), "phase": owner.call("phase")})
	owner.call("_emit_local_state")
	flow.call("_process", 0.0)
	_expect(int(flow.call("current_bounded_ui_publication_sequence", screen)) > 0, "exit abandons real native head")
	var before_exit: PackedByteArray = _authority_bytes(ctx)
	screen.queue_free()
	await _frames(3)
	flow.call("_process", 0.0)
	_expect(not str((flow.call("bounded_ui_publication_snapshot") as Dictionary).get("fault_reason", "")).is_empty(),
		"lost actual Screen cannot silently finish/publish following FIFO")
	_expect(_authority_bytes(ctx) == before_exit, "Screen exit preserves authority bytes")
	await _dispose(ctx)

func _window_probe(ctx: Dictionary) -> bool:
	var screen: Control = ctx["screen"]
	var flow: Node = ctx["flow"]
	var surface: Node = screen.get("_combat_surface") as Node
	if surface == null:
		return false
	var windows: Dictionary = surface.get("_combat_observatory_windows") as Dictionary
	if windows.is_empty():
		return false
	var ids: Array = windows.keys()
	ids.sort()
	var id: String = str(ids[0])
	var before: PackedByteArray = _authority_bytes(ctx)
	var seq: int = int(flow.call("current_bounded_ui_publication_sequence", screen))
	surface.call("select_combat_observatory_window", id, false)
	_expect(bool(surface.call("set_combat_observatory_window_pinned", id, true)), "real view window pin usable")
	_expect(bool(surface.call("close_combat_observatory_window", id)), "real view window close usable")
	_expect(bool(surface.call("reopen_combat_observatory_window", id)), "real view window reopen usable")
	surface.call("set_combat_observatory_window_pinned", id, false)
	await _frames(2)
	_expect(_authority_bytes(ctx) == before and int(flow.call("current_bounded_ui_publication_sequence", screen)) == seq,
		"window select/pin/close/reopen preserves authority and held issuer")
	return true

func _drain(ctx: Dictionary, label: String) -> bool:
	var flow: Node = ctx["flow"]
	var screen: Node = ctx["screen"]
	for frame_index: int in range(MAX_DRAIN_FRAMES):
		var barrier: Dictionary = flow.call("projection_publication_snapshot") as Dictionary
		var publication: Dictionary = flow.call("bounded_ui_publication_snapshot") as Dictionary
		ctx["max_backlog"] = maxi(int(ctx["max_backlog"]), int(publication.get("queued_event_count", 0)))
		if not str(barrier.get("fault_reason", "")).is_empty() or not str(publication.get("fault_reason", "")).is_empty():
			_expect(false, label + " actual publication fault")
			return false
		if not bool(barrier.get("pending", false)) and not bool(publication.get("pending", false)):
			return true
		await process_frame
		var before: Dictionary = screen.call("screen_projection_steps_snapshot") as Dictionary
		flow.call("_process", 0.0)
		var after: Dictionary = screen.call("screen_projection_steps_snapshot") as Dictionary
		var performed: int = int(after.get("step_count", 0)) - int(before.get("step_count", 0))
		_expect(performed >= 0 and performed <= 2, "at most two original sections in one actual process frame")
		(ctx["step_frames"] as Array).append({"frame": Engine.get_process_frames(), "sections": performed,
			"cursor": after.get("section_cursor", -1), "pending": after.get("pending", false)})
	_expect(false, label + " exceeds bounded real-frame drain limit")
	return false

func _facility_option(owner: Node) -> Dictionary:
	var native: Dictionary = owner.call("player_snapshot", owner.call("local_player_id")) as Dictionary
	for value: Variant in native.get("legal_actions", []) as Array:
		var option: Dictionary = value as Dictionary
		if str(option.get("action_domain", "facility")) == "facility":
			return option.duplicate(true)
	return {}

func _queue_native(owner: Node, option: Dictionary) -> Dictionary:
	return owner.call("queue_card_action", owner.call("local_player_id"),
		str(option.get("card_instance_id", "")), str(option.get("target_slot_id", "")),
		option.get("target_binding", {}) as Dictionary) as Dictionary

func _selection_contract(screen: Node) -> Dictionary:
	var result: Dictionary = {}
	for field: String in ["_selected_card_id", "_selected_card_definition_id",
		"_pending_confirm_binding", "_current_action_mode", "_selected_commodity_item",
		"_selected_track_item", "_manual_drag_active", "_manual_drag_payload",
		"_manual_drag_card_id", "_manual_drag_start_count", "_manual_drag_drop_count"]:
		var value: Variant = screen.get(field)
		result[field] = value.duplicate(true) if value is Dictionary or value is Array else value
	return result

func _face_present(screen: Node, id: String) -> bool:
	var hand: Node = screen.get("_hand_rail") as Node
	if hand == null:
		return false
	for card: Node in hand.get_children():
		if card.has_method("payload") and str((card.call("payload") as Dictionary).get("instance_id", "")) == id:
			return true
	return false

func _view_contract(screen: Control) -> Array:
	var result: Array = []
	_collect_view(screen, screen, result)
	return result

func _collect_view(node: Node, screen: Control, result: Array) -> void:
	# Actual production widget reads; no duplicate candidate render calculations.
	if node is Label or node is Button or node.has_method("payload"):
		var row: Dictionary = {"path": str(screen.get_path_to(node)),
			"class": node.get_class(), "visible": (node as Control).is_visible_in_tree()}
		# Auto-generated Node names contain global creation counters. Match actual
		# widget hierarchy positions instead of those unrelated process identities.
		row["path"] = _view_node_position(node, screen)
		if node is Label:
			row["text"] = (node as Label).text
		if node is Button:
			row["text"] = (node as Button).text
			row["disabled"] = (node as Button).disabled
			row["button_pressed"] = (node as Button).button_pressed
		if node.has_method("payload"):
			row["payload"] = node.call("payload")
		if node.has_method("presentation_data"):
			row["presentation"] = node.call("presentation_data")
		result.append(row)
	for child: Node in node.get_children():
		_collect_view(child, screen, result)

func _authority_bytes(ctx: Dictionary) -> PackedByteArray:
	return _capture.call("complete_bytes", ctx["owner"], ctx["kernel"]) as PackedByteArray

func _source_bytes(rows: Array) -> Array:
	var result: Array = []
	for row: Dictionary in rows:
		result.append(row["bytes"])
	return result

func _record_message(receipt: Dictionary, channel: String, ctx: Dictionary) -> void:
	(ctx["messages"] as Array).append({"channel": channel, "receipt": receipt.duplicate(true)})

func _record_source(snapshot: Dictionary, ctx: Dictionary) -> void:
	(ctx["sources"] as Array).append({"bytes": var_to_bytes(snapshot), "snapshot": snapshot.duplicate(true)})

func _record_projection(snapshot: Dictionary, ctx: Dictionary) -> void:
	(ctx["projections"] as Array).append({"bytes": var_to_bytes(snapshot)})

func _intent(flow: Node, kind: String, parameters: Dictionary = {}) -> Dictionary:
	return flow.call("submit_intent", flow.call("issue_intent", kind, parameters)) as Dictionary

func _frames(count: int) -> void:
	for frame_index: int in range(count):
		await process_frame

func _dispose(ctx: Dictionary) -> void:
	if is_instance_valid(ctx.get("main")):
		(ctx["main"] as Node).queue_free()
	await _frames(4)

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)

func _view_node_position(node: Node, screen: Node) -> String:
	var positions: Array[String] = []
	var current: Node = node
	while current != screen and current != null:
		positions.push_front("%s.%d" % [current.get_class(), current.get_index()])
		current = current.get_parent()
	return "/".join(positions)

func _source_bindings_ready() -> bool:
	for path: String in SOURCE_BINDINGS:
		var expected: String = str(SOURCE_BINDINGS[path])
		if expected == "REQUIRED_ROOT_BIND":
			_expect(false, "BLOCKED: Root must bind exact installed helper SHA256 before any Main instance")
			return false
		if not FileAccess.file_exists(path):
			_expect(false, "required source missing: " + path)
			return false
		var hashing := HashingContext.new()
		hashing.start(HashingContext.HASH_SHA256)
		hashing.update(FileAccess.get_file_as_bytes(path))
		if hashing.finish().hex_encode().to_upper() != expected:
			_expect(false, "exact source binding mismatch: " + path)
			return false
	return true
