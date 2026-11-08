# Isolated startup-component test; not run. The presentation snapshot is a
# synthetic bench input. No receipt/result or authority state is injected.
# The real, unready Flow constructs and emits its own owner-private rejection.
extends SceneTree

const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const FlowScript := preload("res://scripts/v075_runtime/v075_application_flow.gd")
const Bench := preload("res://scripts/tools/v075/v075_combat_player_surface_bench.gd")
const Adapter := preload("res://scripts/v075/player/v075_combat_projection_adapter.gd")
const KIND := "combat.monster_private_skill.request"
const MARKER := "PRIVATE_SKILL_OWNER_ROUTE_SENTINEL_84301"
const SKILL := "skill.tech.prism.l1"

class IssuerProxy:
	extends Node
	var real_flow: Node
	func issue_intent(kind: String, parameters: Dictionary = {}) -> Dictionary:
		return real_flow.call("issue_intent", kind, parameters) as Dictionary
	func debug_snapshot() -> Dictionary:
		return {"runtime": {}}
	func planet_map_view_payload(_card: String, _region: String) -> Dictionary:
		return {}

var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)

func _contains_text(node: Node, marker: String) -> bool:
	if node is Label and (node as Label).text.contains(marker):
		return true
	if node is RichTextLabel and (node as RichTextLabel).text.contains(marker):
		return true
	if node is Button and ((node as Button).text.contains(marker) or (node as Button).tooltip_text.contains(marker)):
		return true
	if node is Control and str(node.get_meta("accessibility_label", "")).contains(marker):
		return true
	for child in node.get_children():
		if _contains_text(child, marker):
			return true
	return false

func _run() -> void:
	var screen := ScreenScene.instantiate() as V075SampleGameScreen
	root.add_child(screen)
	await process_frame
	# Do not put Flow in tree: its real initial composition_ready=false path
	# is under test. Proxy delegates intent creation, not outcome generation.
	var flow := FlowScript.new()
	var proxy := IssuerProxy.new()
	proxy.real_flow = flow
	proxy.set_meta("v075_isolated_preview_flow", true)
	root.add_child(proxy)
	screen.bind_application_flow(proxy, {"ruleset_id": "v0.7.5", "viewer_player_id": "player.local"}, {"combat": {"private_skill_intent_kind": KIND}})
	var authority := Bench.make_authority_snapshot()
	var sources := (authority.get("private_skill_zones_by_player", {}) as Dictionary).get("player.local", []) as Array
	_expect(sources.size() > 0, "positive owner source fixture")
	if sources.is_empty():
		_finish(screen, proxy, flow)
		return
	var skills := (sources[0] as Dictionary).get("skills", []) as Array
	var found_marker := false
	for skill_variant in skills:
		var skill := skill_variant as Dictionary
		if str(skill.get("skill_definition_id", "")) == SKILL:
			skill["display_name"] = MARKER
			found_marker = true
	_expect(found_marker, "owner fixture contains selected skill")
	var adapter := Adapter.new()
	var owner := adapter.project_for_viewer(authority, "player.local")
	var rival := adapter.project_for_viewer(authority, "player.ai.1")
	var public_view := adapter.public_projection(authority)
	_expect(int(owner.get("public_monster_count", 0)) > 0 and int(rival.get("public_monster_count", 0)) > 0, "positive nonempty public monster views")
	_expect(JSON.stringify(owner).contains(MARKER), "owner projection contains private sentinel")
	_expect(not JSON.stringify(rival).contains(MARKER) and not JSON.stringify(public_view).contains(MARKER), "rival/public projection exclude owner sentinel")
	screen.apply_snapshot({"ruleset_id": "v0.7.5", "phase": "batch_active", "match_started": false, "combat_player_projection": owner})
	screen.apply_combat_projection(owner, "monster.tech.local.01")
	var observed := {"intent": {}, "private": {}, "public_count": 0}
	var route_to_flow := func(intent: Dictionary) -> void:
		observed["intent"] = intent.duplicate(true)
		flow.submit_intent(intent)
	screen.application_intent_requested.connect(route_to_flow)
	flow.owner_private_receipt_ready.connect(func(receipt: Dictionary) -> void:
		observed["private"] = receipt.duplicate(true)
		screen.apply_owner_private_receipt(receipt)
	)
	flow.receipt_ready.connect(func(receipt: Dictionary) -> void:
		observed["public_count"] = int(observed["public_count"]) + 1
		screen.apply_receipt(receipt)
	)
	var dock := screen.find_child("SkillDock", true, false)
	var button: Button = null
	if dock != null:
		var cards := dock.get_node_or_null("Margin/Rows/SkillScroll/SkillCards")
		if cards != null:
			for child in cards.get_children():
				if child is Button and str(child.get_meta("skill_definition_id", "")) == SKILL:
					button = child as Button
	_expect(button != null and not button.disabled, "real owner skill control is enabled")
	if button == null or button.disabled:
		_finish(screen, proxy, flow)
		return
	_expect(button.tooltip_text.contains(MARKER), "owner control shows positive sentinel")
	button.pressed.emit() # Programmatic control signal, not a human click.
	var intent := observed["intent"] as Dictionary
	var private_receipt := observed["private"] as Dictionary
	var intent_id := str(intent.get("intent_id", ""))
	_expect(not intent_id.is_empty() and str(intent.get("intent_kind", "")) == KIND, "real flow issued skill intent")
	_expect(not private_receipt.is_empty() and str(private_receipt.get("owner_player_id", "missing")) == "", "real unready flow emitted empty-owner rejection")
	_expect(str(private_receipt.get("intent_id", "")) == intent_id and str(private_receipt.get("reason_code", "")) == "v075_runtime_composition_not_ready" and not bool(private_receipt.get("accepted", true)), "rejection preserves generated ID and real reason")
	_expect(not bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", true)), "empty-owner matching rejection releases pending")
	var status := screen.get_node("%Status") as Label
	var action := screen.get_node("%ActionStatus") as Label
	_expect(status.text == "对局尚未准备完成，请稍候。" and action.text == status.text, "both status labels show startup rejection")
	var redacted := flow.get("_last_receipt") as Dictionary
	_expect(str(redacted.get("receipt_scope", "")) == "owner_private_redacted" and redacted.size() > 0, "real flow retains nonempty redacted receipt")
	var redacted_text := JSON.stringify(redacted)
	_expect(not redacted_text.contains(intent_id) and not redacted_text.contains(SKILL) and not redacted_text.contains(MARKER), "redacted receipt contains no owner intent or skill")
	var entries := screen.get("_local_public_feedback") as Array
	var feed := screen.get_node("%PublicActionFeed") as RichTextLabel
	_expect(entries.size() > 0 and not feed.text.is_empty() and not feed.text.contains("等待第一条公开行动"), "real screen renders a nonempty feedback entry")
	var feed_text := JSON.stringify(entries) + feed.text
	_expect(not feed_text.contains(intent_id) and not feed_text.contains(SKILL) and not feed_text.contains(MARKER) and not feed_text.contains("v075_runtime_composition_not_ready"), "rendered feed omits owner identifiers and raw reason")
	_expect(int(observed["public_count"]) == 0, "private rejection not emitted as generic public receipt")
	# A separate screen consumes the adapter's rival projection, not an injected
	# owner receipt. This is a component route, not a live multiplayer broadcast.
	screen.application_intent_requested.disconnect(route_to_flow)
	var rival_screen := ScreenScene.instantiate() as V075SampleGameScreen
	root.add_child(rival_screen)
	await process_frame
	rival_screen.bind_application_flow(proxy, {"ruleset_id": "v0.7.5", "viewer_player_id": "player.ai.1"}, {"combat": {"private_skill_intent_kind": KIND}})
	rival_screen.apply_snapshot({"ruleset_id": "v0.7.5", "phase": "batch_active", "match_started": false, "combat_player_projection": rival})
	rival_screen.apply_combat_projection(rival, "monster.tech.local.01")
	var rival_surface := rival_screen.find_child("CombatSurface", true, false)
	var rival_debug := rival_surface.call("debug_snapshot") as Dictionary if rival_surface != null else {}
	_expect(rival_surface != null and bool(rival_debug.get("public_monster_visible", false)), "rival sees an actual public monster surface")
	_expect(not _contains_text(rival_screen, MARKER) and not _contains_text(rival_screen, SKILL) and not _contains_text(rival_screen, intent_id), "rival controls exclude owner sentinel, skill and intent")
	rival_screen.queue_free()
	_finish(screen, proxy, flow)

func _finish(screen: Node, proxy: Node, flow: Node) -> void:
	screen.queue_free()
	proxy.queue_free()
	flow.free()
	print("SPACE_PRIVATE_SKILL_UNREADY_OWNER_ROUTE|status=%s|passed=%d|total=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks - failures.size(), checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
