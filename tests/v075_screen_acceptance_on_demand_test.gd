extends SceneTree

# ISOLATED_ON_DEMAND_ACCEPTANCE_FIXTURE. Instantiate the formal production Screen
# and composition, including their real Owner/Flow dependencies. The existing
# player-surface Bench supplies presentation input. Owner phase/generation is
# explicitly arranged in this isolated fixture; no natural phase progression,
# animation, FPS, full-loop, production-green, or Human Green proof is claimed.
# Install the two Screen proposals before running through the guarded runner.
const SCREEN := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const COMPOSITION := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const BENCH := preload("res://scripts/tools/v075/v075_combat_player_surface_bench.gd")
const ADAPTER := preload("res://scripts/v075/player/v075_combat_projection_adapter.gd")
const INPUT_CLASS := "ISOLATED_ON_DEMAND_ACCEPTANCE_FIXTURE"


class CountedFlow:
	extends "res://scripts/v075_runtime/v075_application_flow.gd"
	var debug_read_count := 0
	var observer_read_count := 0
	var last_observer: Dictionary = {}
	var last_debug: Dictionary = {}
	var fixture_corruption := ""

	func presentation_acceptance_observer_snapshot() -> Dictionary:
		observer_read_count += 1
		last_observer = super.presentation_acceptance_observer_snapshot().duplicate(true)
		return last_observer


	func debug_snapshot() -> Dictionary:
		debug_read_count += 1
		# Preserve the real production implementation; detach only the test view
		# so negative source/privacy probes cannot mutate Owner diagnostic caches.
		var debug := super.debug_snapshot().duplicate(true)
		match fixture_corruption:
			"composition_schema":
				debug["schema"] = "InvalidCompositionSchema"
			"runtime_ruleset":
				(debug.get("runtime", {}) as Dictionary)["ruleset_id"] = "v0.7.4"
			"private_payload":
				var runtime := debug.get("runtime", {}) as Dictionary
				runtime["private_fixture_payload"] = {"owner_id": "secret.fixture.owner", "skill_target": "secret.fixture.target"}
				(runtime.get("combat", {}) as Dictionary)["private_fixture_payload"] = "secret.fixture.combat"
		last_debug = debug.duplicate(true)
		return debug


class AuditProbeScreen:
	extends "res://scripts/ui/v075/v075_sample_game_screen.gd"
	var legacy_live_reads := false
	var screen_combat_read_count := 0

	func combat_debug_snapshot() -> Dictionary:
		screen_combat_read_count += 1
		return super.combat_debug_snapshot()


	func _acceptance_application_debug_snapshot() -> Dictionary:
		if legacy_live_reads:
			# Reference oracle: the inherited/terminal consumers each read their
			# live production Flow, as before reuse. The proposed outer acquisition
			# still occurs, so this reference's count is not a historical baseline.
			if _flow != null and _flow.has_method("debug_snapshot"):
				return _flow.call("debug_snapshot") as Dictionary
			return {}
		return super._acceptance_application_debug_snapshot()


var _checks := 0
var _failures: Array[String] = []
var _samples: Array[Dictionary] = []
var _requests := 0
var _setup_request_count := 0
var _setup_map_preview_count := 0
var _setup_unexpected_request_count := 0
var _request_events: Array[Dictionary] = []
var _probe_context := "setup.initial_scene"
var _fixture_screen: Control
var _fixture_flow: Node
var _runtime_faults: Array[Dictionary] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	var flow_node := COMPOSITION.instantiate()
	flow_node.set_script(CountedFlow)
	var flow := flow_node as CountedFlow
	root.add_child(flow)
	var screen_node := SCREEN.instantiate()
	screen_node.set_script(AuditProbeScreen)
	var screen := screen_node as AuditProbeScreen
	_fixture_screen = screen
	_fixture_flow = flow
	root.add_child(screen)
	for _frame in range(12):
		await process_frame
	_freeze_processing(flow)
	_freeze_processing(screen)
	_expect(screen.has_method("_acceptance_application_debug_snapshot"), "proposed production accessor is installed")
	if not screen.has_method("_acceptance_application_debug_snapshot"):
		_finish(screen, flow)
		return
	var runtime := flow.get_node("V075RuntimeOwner") as Node
	runtime.connect("runtime_fault", _on_runtime_fault)
	_expect(bool(flow.debug_snapshot().get("composition_ready", false)), "real composition binds its production Owner/Flow dependencies")
	var started := flow.submit_intent(flow.issue_intent("new_game.start", {
		"player_count": 4, "seed": 900626424, "map_seed": 900626424,
		"region_count": 8, "geography_complexity": "SIMPLE", "land_ocean_profile": "BALANCED",
	}))
	_expect(bool(started.get("accepted", false)), "real Flow creates the isolated Owner fixture through its production new-game transaction")
	if not bool(started.get("accepted", false)):
		_finish(screen, flow)
		return
	screen.connect("application_intent_requested", _on_request)
	_probe_context = "setup.bind_deferred"
	screen.bind_application_flow(flow, flow.identity_snapshot(), flow.capability_snapshot())
	# Formal bind schedules Coach pacing reconciliation. Capture and drain that
	# setup edge before diagnostic probes; never clear its request evidence.
	screen.set("_coach_close_fence_active", false)
	for _setup_frame in range(3):
		await process_frame
	_expect(_setup_unexpected_request_count == 0 and _setup_map_preview_count == 1, "formal Screen bind requests exactly one initial map preview with its exact typed settings; other setup requests retain strict classification")
	_expect(screen.get("_flow") == flow and screen.get("_v075_flow") == flow, "formal bind gives both Screen aliases the same production Flow")
	_probe_context = "diagnostic.fixture_projection_setup"
	var authority := BENCH.make_authority_snapshot()
	var authority_before := _canonical_json(authority)
	var index := 0
	for phase in ["submission", "resolving", "settled"]:
		_arrange_owner_phase(runtime, str(phase))
		var snapshot := _snapshot(authority, str(phase), index)
		_probe_context = "diagnostic.%s.projection_setup" % str(phase)
		_apply_without_audit(screen, snapshot)
		_probe_context = "diagnostic.%s.normal_events" % str(phase)
		await _probe_normal_events(screen, flow, snapshot, str(phase))
		_probe_context = "diagnostic.%s.explicit_audit" % str(phase)
		_probe_audit(screen, flow, snapshot, str(phase))
		index += 1
	_probe_context = "diagnostic.live_accessors"
	_probe_live_accessors(screen, flow)
	_probe_context = "diagnostic.guards"
	_probe_guards(screen, flow)
	_probe_context = "diagnostic.nested_freshness"
	_probe_nested_restore_and_freshness(screen, flow, runtime, authority)
	_probe_context = "diagnostic.terminal_source_privacy"
	_probe_terminal_source_and_privacy(screen, flow, runtime, authority)
	_expect(_canonical_json(authority) == authority_before, "the Bench authority input remains unchanged")
	_expect(_requests == 0, "projection and acceptance probes submit no UI gameplay intent")
	_expect(_runtime_faults.is_empty(), "isolated composition emits no runtime fault")
	_finish(screen, flow)


func _arrange_owner_phase(runtime: Node, phase: String) -> void:
	# Fixture-only state arrangement, not an action or a phase-completion claim.
	runtime.set("_phase", phase)
	runtime.set("_v075_snapshot_generation", int(runtime.get("_v075_snapshot_generation")) + 1)


func _apply_without_audit(screen: AuditProbeScreen, snapshot: Dictionary) -> void:
	var before := _canonical_json(snapshot)
	var prior := bool(screen.get("_v076_acceptance_refresh_suppressed"))
	screen.set("_v076_acceptance_refresh_suppressed", true)
	screen.call("apply_snapshot", snapshot)
	screen.set("_v076_acceptance_refresh_suppressed", prior)
	_expect(_canonical_json(snapshot) == before, "apply_snapshot preserves its caller-owned presentation input")


func _probe_audit(screen: AuditProbeScreen, flow: CountedFlow, snapshot: Dictionary, label: String) -> void:
	var prior_active := bool(screen.get("_v076_acceptance_debug_scope_active"))
	var prior_snapshot := _canonical_json(screen.get("_v076_acceptance_debug_scope_snapshot"))
	var runtime := flow.get_node("V075RuntimeOwner") as Node
	var authority_before := _canonical_json(runtime.call("presentation_authority_guard_snapshot"))
	var audits_before := _audit_count(screen)
	flow.debug_read_count = 0
	flow.observer_read_count = 0
	var raw := screen.acceptance_state.duplicate(true)
	_expect(_audit_count(screen) == audits_before + 1, "%s raw property performs one complete audit with no recursion" % label)
	_expect(flow.observer_read_count == 1 and flow.debug_read_count == (1 if label == "settled" else 0), "%s raw read uses one narrow source or strict settled full source" % label)
	_expect(not bool(screen.get("_v076_acceptance_refresh_active")) and not bool(screen.get("_v076_acceptance_state_dirty")), "%s audit releases refresh guard and dirty status" % label)
	_expect(bool(screen.get("_v076_acceptance_debug_scope_active")) == prior_active and _canonical_json(screen.get("_v076_acceptance_debug_scope_snapshot")) == prior_snapshot, "%s restores the caller's same-audit scope" % label)
	_check_current_projection(screen, snapshot, raw, label)
	var got := (screen.get("acceptance_state") as Dictionary).duplicate(true)
	_expect(_audit_count(screen) == audits_before + 2 and _canonical_json(got) == _canonical_json(raw), "%s get property performs one full equivalent fresh audit; ignored_fields=[]" % label)
	var api := screen.call("acceptance_snapshot") as Dictionary
	_expect(_audit_count(screen) == audits_before + 3 and _canonical_json(api) == _canonical_json(raw), "%s explicit snapshot performs one full equivalent fresh audit; ignored_fields=[]" % label)
	screen.set("_v076_acceptance_refresh_suppressed", true)
	(api.get("combat_wrapper", {}) as Dictionary)["fixture_detachment_marker"] = {"private_fixture": "detached-only"}
	var blocked := screen.get("acceptance_state") as Dictionary
	_expect(_canonical_json(blocked) == _canonical_json(raw), "%s nested snapshot copy cannot mutate retained acceptance state" % label)
	screen.set("_v076_acceptance_refresh_suppressed", false)
	screen.legacy_live_reads = true
	flow.debug_read_count = 0
	flow.observer_read_count = 0
	var reference := screen.call("acceptance_snapshot") as Dictionary
	screen.legacy_live_reads = false
	_expect(_canonical_json(raw) == _canonical_json(reference), "%s complete acceptance equals independent inherited live consumers; ignored_fields=[]" % label)
	_expect(flow.observer_read_count == 1 and flow.debug_read_count == (4 if label == "settled" else 2), "%s reference exercises both inherited sources and strict terminal source" % label)
	var terminal := raw.get("runtime_acceptance_debug", {}) as Dictionary
	_expect(not terminal.is_empty() if label == "settled" else terminal.is_empty(), "%s retains terminal-only strict runtime evidence" % label)
	var debug_audits := _audit_count(screen)
	screen.call("debug_snapshot")
	_expect(_audit_count(screen) == debug_audits + 1, "%s generic explicit debug read requests one complete audit" % label)
	_expect(_canonical_json(runtime.call("presentation_authority_guard_snapshot")) == authority_before, "%s all diagnostic reads leave Owner authority/RNG fingerprint unchanged" % label)
	_samples.append({"case": label, "raw_get_api_equivalence_ignored_fields": [], "normal_event_audits": 0, "strict_terminal_source": label == "settled", "authority_fingerprint_unchanged": true})


func _probe_normal_events(screen: AuditProbeScreen, flow: CountedFlow, snapshot: Dictionary, label: String) -> void:
	var source_before := _canonical_json(snapshot)
	var audit_before := _audit_count(screen)
	var combat_reads_before := screen.screen_combat_read_count
	flow.debug_read_count = 0
	flow.observer_read_count = 0
	for _event in range(6):
		screen.call("apply_snapshot", snapshot)
		screen.call("_update_acceptance_state")
		await process_frame
	_expect(_audit_count(screen) == audit_before and flow.debug_read_count == 0 and flow.observer_read_count == 0 and screen.screen_combat_read_count == combat_reads_before, "%s ordinary projection/event/deferred edges perform no complete Screen audit or diagnostic source read" % label)
	_expect(bool(screen.get("_v076_acceptance_state_dirty")), "%s ordinary events mark diagnostic evidence dirty" % label)
	_expect(_canonical_json(snapshot) == source_before and str((screen.get("_v075_snapshot") as Dictionary).get("phase", "")) == label, "%s normal events preserve source and current player state" % label)


func _check_current_projection(screen: AuditProbeScreen, snapshot: Dictionary, acceptance: Dictionary, label: String) -> void:
	_expect(str(acceptance.get("schema", "")) == "V075SampleAcceptanceStateV1" and str(acceptance.get("ruleset_id", "")) == "v0.7.5", "%s retains the complete V075 acceptance schema" % label)
	_expect(str((screen.get("_snapshot") as Dictionary).get("phase", "")) == label and str((screen.get("_v075_snapshot") as Dictionary).get("phase", "")) == label, "%s both inherited/current Screen projections are current" % label)
	_expect(int(acceptance.get("player_count", -1)) == 4 and int(acceptance.get("initial_hand_count", -1)) == 2, "%s roster/hand counters are current" % label)
	var wrapper := acceptance.get("combat_wrapper", {}) as Dictionary
	var live := screen.call("combat_debug_snapshot") as Dictionary
	_expect(_canonical_json(wrapper) == _canonical_json(live), "%s full wrapper, privacy diagnostics, layout and anchors still reflect the completed surface" % label)
	var surface := screen.find_child("CombatSurface", true, false) as Control
	var applied := surface.get("_projection") as Dictionary
	var expected := snapshot.get("combat_player_projection", {}) as Dictionary
	_expect(str(applied.get("phase", "")) == label and _canonical_json(applied.get("public_monsters", [])) == _canonical_json(expected.get("public_monsters", [])), "%s surface uses the current phase and monster HP" % label)
	_expect(bool(wrapper.get("presentation_shared_identity_green", false)) and int(wrapper.get("presentation_shared_consumer_count", -1)) == 1, "%s preserves the real Owner presentation-consumer identity" % label)
	_expect(str(wrapper.get("combat_panel_anchor", "")) == "single_table_right_sidebar", "%s retains its formal production layout anchor" % label)
	var surface_debug := wrapper.get("surface", {}) as Dictionary
	_expect(int(surface_debug.get("public_skill_card_disclosure_count", -1)) == 0, "%s public surface exposes no private skill card" % label)
	for key in ["presentation_gameplay_mutation_count", "presentation_rng_draw_delta", "gameplay_mutation_count", "rng_draw_delta"]:
		_expect(int(wrapper.get(key, -1)) == 0, "%s %s remains zero" % [label, key])
	_expect(int(acceptance.get("combat_direct_runtime_owner_count", -1)) == 0 and int(acceptance.get("combat_direct_rng_owner_count", -1)) == 0, "%s Screen owns no gameplay/RNG" % label)
	var inherited_layout := acceptance.get("ui_layout_collision_audit", {}) as Dictionary
	_expect(acceptance.has("ui_layout_collision_audit") and not inherited_layout.is_empty() and inherited_layout.has("unintended_major_panel_intersection_count"), "%s inherited full geometry audit remains present" % label)
	for key in ["asset_pip_opponent_private_asset_disclosure_count", "asset_pip_direct_runtime_state_read_count", "asset_pip_gameplay_owner_count", "asset_pip_save_owner_count", "asset_pip_rng_owner_count", "asset_pip_gameplay_mutation_count", "asset_pip_rng_draw_delta"]:
		_expect(acceptance.has(key) and int(acceptance.get(key, -1)) == 0, "%s real inherited privacy/ownership witness %s remains zero" % [label, key])


func _probe_live_accessors(screen: AuditProbeScreen, flow: CountedFlow) -> void:
	flow.debug_read_count = 0
	var first := screen.call("_acceptance_application_debug_snapshot") as Dictionary
	var sequence := int(first.get("private_skill_issue_count", -1))
	flow.set("_private_skill_issue_count", sequence + 1)
	var second := screen.call("_acceptance_application_debug_snapshot") as Dictionary
	_expect(flow.debug_read_count == 2 and int(second.get("private_skill_issue_count", -1)) == sequence + 1, "two outside-scope accessor calls each read live and observe the newer Flow diagnostic marker")
	flow.debug_read_count = 0
	var terminal_first := screen.call("_runtime_acceptance_debug_snapshot") as Dictionary
	var terminal_second := screen.call("_runtime_acceptance_debug_snapshot") as Dictionary
	_expect(flow.debug_read_count == 2 and not terminal_first.is_empty() and terminal_first == terminal_second, "two direct outside-scope terminal helpers each retain the live source behavior")


func _probe_guards(screen: AuditProbeScreen, flow: CountedFlow) -> void:
	for guard in ["_v076_acceptance_refresh_suppressed", "_coach_close_fence_active"]:
		var before := _canonical_json(screen.call("acceptance_snapshot"))
		var scope_before := _canonical_json(screen.get("_v076_acceptance_debug_scope_snapshot"))
		var audits_before := _audit_count(screen)
		screen.set(str(guard), true)
		flow.debug_read_count = 0
		flow.observer_read_count = 0
		screen.call("_update_acceptance_state")
		var blocked: Variant = screen.get("acceptance_state")
		var blocked_api: Variant = screen.call("acceptance_snapshot")
		_expect(flow.debug_read_count == 0 and flow.observer_read_count == 0 and _audit_count(screen) == audits_before, "%s event/raw/API reads preserve the diagnostic fence" % guard)
		_expect(_canonical_json(blocked) == before and _canonical_json(blocked_api) == before and bool(screen.get("_v076_acceptance_state_dirty")), "%s keeps prior diagnostic evidence visible and dirty" % guard)
		_expect(not bool(screen.get("_v076_acceptance_refresh_active")) and not bool(screen.get("_v076_acceptance_debug_scope_active")) and _canonical_json(screen.get("_v076_acceptance_debug_scope_snapshot")) == scope_before, "%s leaves refresh and source scopes released" % guard)
		screen.set(str(guard), false)
		screen.call("acceptance_snapshot")
		_expect(_audit_count(screen) == audits_before + 1 and not bool(screen.get("_v076_acceptance_state_dirty")), "%s release permits one current explicit audit" % guard)


func _probe_nested_restore_and_freshness(screen: AuditProbeScreen, flow: CountedFlow, runtime: Node, authority: Dictionary) -> void:
	var prior := flow.debug_snapshot().duplicate(true)
	var prior_text := _canonical_json(prior)
	screen.set("_v076_acceptance_debug_scope_active", true)
	screen.set("_v076_acceptance_debug_scope_snapshot", prior)
	flow.debug_read_count = 0
	flow.observer_read_count = 0
	var nested := screen.call("acceptance_snapshot") as Dictionary
	_expect(flow.debug_read_count == 0 and flow.observer_read_count == 0 and not nested.is_empty(), "active caller source scope obtains no new diagnostic source")
	_expect(bool(screen.get("_v076_acceptance_debug_scope_active")) and _canonical_json(screen.get("_v076_acceptance_debug_scope_snapshot")) == prior_text and _canonical_json(prior) == prior_text, "full explicit audit restores and preserves caller-owned source scope")
	screen.set("_v076_acceptance_debug_scope_active", false)
	screen.set("_v076_acceptance_debug_scope_snapshot", prior)
	_arrange_owner_phase(runtime, "submission")
	var changed := authority.duplicate(true)
	((changed.get("public_monsters", []) as Array)[0] as Dictionary)["hp"] = 49
	var snapshot := _snapshot(changed, "submission", 9)
	_apply_without_audit(screen, snapshot)
	flow.debug_read_count = 0
	flow.observer_read_count = 0
	var current := screen.call("acceptance_snapshot") as Dictionary
	_expect(flow.observer_read_count == 1 and flow.debug_read_count == 0 and str((flow.last_observer.get("runtime", {}) as Dictionary).get("phase", "")) == "submission", "new projection reads its current source rather than the prior terminal scope")
	_check_current_projection(screen, snapshot, current, "submission")
	_expect(not bool(screen.get("_v076_acceptance_debug_scope_active")) and _canonical_json(screen.get("_v076_acceptance_debug_scope_snapshot")) == prior_text, "fresh complete audit restores an inactive caller's nonempty scope")
	screen.set("_v076_acceptance_debug_scope_snapshot", {})


func _probe_terminal_source_and_privacy(screen: AuditProbeScreen, flow: CountedFlow, runtime: Node, authority: Dictionary) -> void:
	_arrange_owner_phase(runtime, "settled")
	_apply_without_audit(screen, _snapshot(authority, "settled", 10))
	for corruption in ["composition_schema", "runtime_ruleset"]:
		flow.fixture_corruption = str(corruption)
		flow.debug_read_count = 0
		var rejected := screen.call("acceptance_snapshot") as Dictionary
		_expect(flow.debug_read_count == 1 and (rejected.get("runtime_acceptance_debug", {}) as Dictionary).is_empty(), "%s strict settled source rejection is unchanged" % corruption)
	flow.fixture_corruption = "private_payload"
	flow.debug_read_count = 0
	var filtered := (screen.call("acceptance_snapshot") as Dictionary).get("runtime_acceptance_debug", {}) as Dictionary
	_expect(flow.debug_read_count == 1 and not filtered.is_empty() and _scalar_debug_tree(filtered), "settled debug remains a scalar-only sanitized dictionary")
	_expect(not _canonical_json(filtered).contains("secret.fixture") and not _canonical_json(filtered).contains("private_fixture_payload"), "strict terminal evidence does not copy extra owner IDs, hidden targets or private payloads")
	flow.fixture_corruption = ""
	var alternate_node := COMPOSITION.instantiate()
	alternate_node.set_script(CountedFlow)
	var alternate := alternate_node as CountedFlow
	root.add_child(alternate)
	_freeze_processing(alternate)
	flow.debug_read_count = 0
	alternate.debug_read_count = 0
	screen.set("_v075_flow", alternate)
	var independent := screen.call("acceptance_snapshot") as Dictionary
	_expect(flow.debug_read_count == 1 and alternate.debug_read_count == 1 and (independent.get("runtime_acceptance_debug", {}) as Dictionary).is_empty(), "independent idle alias keeps its own source and cannot inherit settled primary evidence")
	screen.set("_v075_flow", null)
	flow.debug_read_count = 0
	var invalid := screen.call("acceptance_snapshot") as Dictionary
	_expect(flow.debug_read_count == 1 and (invalid.get("runtime_acceptance_debug", {}) as Dictionary).is_empty(), "invalid terminal alias cannot adopt primary source authority")
	screen.set("_v075_flow", flow)
	alternate.free()


func _snapshot(authority: Dictionary, phase: String, index: int) -> Dictionary:
	var source := authority.duplicate(true)
	source["phase"] = phase
	var projection := ADAPTER.new().project_for_viewer(source, "player.local")
	var roster: Array = []
	for player in range(4):
		roster.append({"player_id": "player.local" if player == 0 else "player.ai.%d" % player, "display_name": "audit fixture %d/%d" % [index, player], "is_local_player": player == 0, "is_ai": player != 0, "public_order_index": player, "facility_count": player})
	var hand: Array = []
	for card in range(2):
		hand.append({"instance_id": "fixture.audit.%d.hand.%d" % [index, card], "definition_id": "facility.factory.industry.rank_1", "card_type": "facility.factory", "primary_color": "industry", "level": 1, "authority_zone": "general_hand"})
	return {"ruleset_id": "v0.7.5", "session_id": "fixture.audit.debug.reuse", "phase": phase, "match_started": false, "submission_seconds_remaining": 17.0, "roster": roster, "personal_dbg": {"facts": {"hand": hand, "hand_count": 2, "commodity_inventory": [], "commodity_inventory_count": 0, "draw_pile_count": 4, "discard_count": 0}}, "combat_player_projection": projection, "preferred_source_instance_id": "monster.tech.local.01"}


func _scalar_debug_tree(value: Variant) -> bool:
	if value is Dictionary:
		for key in (value as Dictionary).keys():
			if not _scalar_debug_tree((value as Dictionary)[key]):
				return false
		return true
	return value is String or value is bool or value is int or value is float


func _freeze_processing(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	for child in node.get_children():
		_freeze_processing(child)


func _audit_count(screen: Control) -> int:
	return int((screen.call("combat_ui_performance_snapshot") as Dictionary).get("acceptance_call_count", -1))


func _on_request(request: Dictionary) -> void:
	var kind := str(request.get("intent_kind", ""))
	var parameters := request.get("parameters", {}) as Dictionary
	var multiplier: Variant = parameters.get("multiplier")
	var coach_active := (
		bool(_fixture_screen.get("_coach_pacing_gate_active"))
		if is_instance_valid(_fixture_screen) else false
	)
	var setup_pause := (
		_probe_context == "setup.bind_deferred"
		and kind == "ui.pacing.set"
		and typeof(multiplier) == TYPE_INT
		and int(multiplier) == 0
		and coach_active
	)
	var screen_snapshot := (
		_fixture_screen.get("_v075_snapshot") as Dictionary
		if is_instance_valid(_fixture_screen) else {}
	)
	var owner_phase := (
		str(_fixture_flow.call("runtime_phase"))
		if is_instance_valid(_fixture_flow) else ""
	)
	var initial_preview_parameters := {
		"player_count": 4, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
		"seed": 900626424, "map_seed": 900626424,
	}
	var initial_preview_parameters_exact := (
		parameters.size() == initial_preview_parameters.size()
	)
	for field in initial_preview_parameters:
		if (
			typeof(parameters.get(field)) != typeof(initial_preview_parameters[field])
			or parameters.get(field) != initial_preview_parameters[field]
		):
			initial_preview_parameters_exact = false
	var setup_preview: bool = (
		_probe_context == "setup.bind_deferred"
		and _setup_map_preview_count == 0
		and request.size() == 5
		and request.get("schema") == "V075ApplicationIntentV1"
		and request.get("ruleset_id") == "v0.7.5"
		and typeof(request.get("intent_id")) == TYPE_STRING
		and str(request.get("intent_id", "")).begins_with("intent.v075.sample.")
		and kind == "map.preview"
		and str(screen_snapshot.get("phase", "")) == ""
		and owner_phase == "submission"
		and initial_preview_parameters_exact
	)
	_request_events.append({
		"request": request.duplicate(true),
		"intent_kind": kind,
		"probe_context": _probe_context,
		"screen_phase": str(screen_snapshot.get("phase", "")),
		"owner_phase": owner_phase,
		"coach_pacing_gate_active": coach_active,
		"process_frame": Engine.get_process_frames(),
		"classification": "SETUP_MAP_PREVIEW" if setup_preview else "SETUP_COACH_PAUSE" if setup_pause else "UNEXPECTED_REQUEST",
		"call_stack": get_stack(),
	})
	if _probe_context.begins_with("setup."):
		_setup_request_count += 1
		if setup_preview:
			_setup_map_preview_count += 1
		elif not setup_pause:
			_setup_unexpected_request_count += 1
	else:
		_requests += 1


func _on_runtime_fault(receipt: Dictionary) -> void:
	_runtime_faults.append(receipt.duplicate(true))


func _canonical_json(value: Variant) -> String:
	if value is Dictionary:
		var keys: Array[String] = []
		for key in (value as Dictionary).keys():
			keys.append(str(key))
		keys.sort()
		var fields: Array[String] = []
		for key in keys:
			fields.append("%s:%s" % [JSON.stringify(key), _canonical_json((value as Dictionary).get(key))])
		return "{%s}" % ",".join(fields)
	if value is Array:
		var fields: Array[String] = []
		for child in value as Array:
			fields.append(_canonical_json(child))
		return "[%s]" % ",".join(fields)
	return JSON.stringify(value)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error("V075 ON DEMAND ACCEPTANCE: %s" % message)


func _finish(screen: Control, flow: Node) -> void:
	screen.free()
	flow.free()
	print("V075_SCREEN_ACCEPTANCE_ON_DEMAND|status=%s|input_class=%s|passed=%d|total=%d|samples=%s|gameplay_request_count=%d|setup_request_count=%d|setup_map_preview_count=%d|setup_unexpected_request_count=%d|request_events=%s|runtime_fault_count=%d|native_gui_scene_fixture=true|natural_gameplay=false|natural_phase_progression=false|flow_fluidity_claim=false|production_green=false|human_green=false|image_readback_count=0|ignored_equivalence_fields=[]|details=%s" % ["PASS" if _failures.is_empty() else "FAIL", INPUT_CLASS, _checks - _failures.size(), _checks, JSON.stringify(_samples), _requests, _setup_request_count, _setup_map_preview_count, _setup_unexpected_request_count, JSON.stringify(_request_events), _runtime_faults.size(), JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
