extends SceneTree

# Renderer-only behavioral regression. These declared projections are fixtures;
# no economy/card/track authority is mutated and no natural-gameplay verdict is
# inferred. The real production Screen/TrackCardButton implementations execute.
const ScreenScene := preload("res://scenes/ui/v074/V074SampleGameScreen.tscn")
class IntentProbe:
	extends Node
	var issued: Array[Dictionary] = []
	func issue_intent(kind: String, parameters: Dictionary) -> Dictionary:
		var intent := {"intent_kind": kind, "parameters": parameters.duplicate(true)}
		issued.append(intent.duplicate(true))
		return intent

var _checks := 0
var _failures: Array[String] = []
var _published: Array[Dictionary] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1600, 960)
	var screen := ScreenScene.instantiate() as V074SampleGameScreen
	root.add_child(screen)
	await process_frame
	await process_frame
	screen.set_process(false)
	screen.set("_track_instant_test_mode", true)
	var probe := IntentProbe.new()
	root.add_child(probe)
	screen.set("_flow", probe)
	screen.application_intent_requested.connect(_on_intent)
	var a := _card("track.local.a", 3, "normal_card", "facility.factory.life.rank_1")
	var b := _card("track.local.b", 6, "commodity_card", "commodity.1.life")
	_render(screen, _snapshot([a, b], 0))
	await process_frame
	await process_frame
	var rail := screen.get("_track_rail") as BoxContainer
	var a_node := _find_card(rail, "track.local.a")
	var b_node := _find_card(rail, "track.local.b")
	_expect(a_node != null and b_node != null, "authorized local normal and commodity cards render")
	if a_node == null or b_node == null:
		await _finish(screen, probe)
		return
	var a_identity := a_node.get_instance_id()
	var b_identity := b_node.get_instance_id()
	var first_nodes := _node_ids_by_slot(rail)
	_expect(rail.get_child_count() == 10, "two cards and eight explicit empty slots preserve ten physical positions")
	_expect(_ordered_slots(rail), "initial children follow authoritative physical slot order")
	_expect(_find_card(rail, "track.enemy.secret") == null, "rival segment fields are never rendered")
	var initial_descendants := _descendant_ids(a_node)
	for _repeat in range(4):
		_render(screen, _snapshot([a, b], 0))
	_expect(_node_ids_by_slot(rail) == first_nodes, "identical projection reuses every card and vacancy node")
	_expect(_descendant_ids(a_node) == initial_descendants, "identical projection preserves normal card content nodes")
	_expect(_signal_connection_count(a_node, "activated") == 1, "replayed projection keeps one production activation connection")
	_expect(_signal_connection_count(a_node, "hover_summary") == 1, "replayed projection keeps one production hover connection")

	var blocked := a.duplicate(true)
	blocked["claimable"] = false
	blocked["claimability_state"] = "insufficient_assets"
	blocked["public_claim_disabled_reason"] = "insufficient_assets"
	blocked["primary_asset_cost"] = 3
	_render(screen, _snapshot([blocked, b], 0))
	_expect(a_node.get_instance_id() == a_identity, "claimability changes retain the same real card identity")
	_expect(a_node.payload() == blocked, "retained card receives the current cost and disabled payload")
	_expect(str(a_node.get_meta("claimability_state", "")) == "insufficient_assets", "retained card updates its player-readable disabled state")
	_expect(a_node.tooltip_text.contains("对应颜色资产不足"), "retained disabled card updates its concrete reason")
	_click(a_node)
	_expect(probe.issued.is_empty() and _published.is_empty(), "click on disabled retained card issues no acquisition")

	var enabled := blocked.duplicate(true)
	enabled["claimable"] = true
	enabled["claimability_state"] = "claimable"
	enabled["public_claim_disabled_reason"] = ""
	enabled["card_definition_id"] = "facility.market.industry.rank_1"
	enabled["primary_color"] = "industry"
	enabled["primary_asset_cost"] = 2
	for _repeat in range(3):
		_render(screen, _snapshot([enabled, b], 0))
	_expect(a_node.payload() == enabled, "reuse updates definition, color, cost and legal payload together")
	_expect(str((a_node.get("_title") as Label).text).contains("市场"), "reuse updates visible title when an authorized payload changes")
	_expect(str(a_node.get_meta("human_claimability_label", "")) == "可取得", "reuse clears stale disabled affordance")
	_click(a_node)
	_expect(probe.issued.size() == 1 and _published.size() == 1, "one click after repeated configure publishes exactly one acquisition intent")
	_expect(str((probe.issued[0].get("parameters", {}) as Dictionary).get("source_instance_id", "")) == "track.local.a", "click uses the current authorized instance identity")

	a_node.grab_focus()
	_expect(root.gui_get_focus_owner() == a_node, "the purchased card owns keyboard focus before its slot becomes vacant")
	_render(screen, _snapshot([b], 0))
	_expect(a_node.get_parent() == null and a_node.is_queued_for_deletion(), "true disappearance detaches and retires the old card immediately")
	_expect(_find_card(rail, "track.local.a") == null, "purchased card is absent from the next projection")
	_expect(_find_card(rail, "track.local.b").get_instance_id() == b_identity, "unaffected commodity card survives a normal-card purchase")
	var vacancy := rail.get_child(3) as Control
	var vacancy_id := vacancy.get_instance_id()
	var vacancy_identity := str(vacancy.get_meta("track_vacancy_identity", ""))
	_expect(root.gui_get_focus_owner() == b_node and not vacancy.has_focus(), "removing the focused card transfers focus to the same surviving card and skips the vacancy")
	_expect(bool(vacancy.get_meta("track_vacancy", false)), "purchased position becomes an explicit non-interactive vacancy")
	_expect(vacancy.mouse_filter == Control.MOUSE_FILTER_IGNORE and vacancy.focus_mode == Control.FOCUS_NONE, "vacancy is neither a click nor keyboard acquisition target")
	_render(screen, _snapshot([b], 0))
	_expect((rail.get_child(3) as Control).get_instance_id() == vacancy_id, "same explicit vacancy survives an identical projection")
	await process_frame
	await process_frame
	_expect(not is_instance_valid(a_node), "removed card is actually freed after the deferred-delete boundary")

	var c := _card("track.local.c", 3, "normal_card", "facility.factory.life.rank_1")
	_render(screen, _snapshot([c, b], 0))
	var c_node := _find_card(rail, "track.local.c")
	_expect(c_node != null and c_node.get_instance_id() != a_identity, "explicit refill is a new real card node rather than resurrecting the removed card")
	_expect(vacancy.get_parent() == null and vacancy.is_queued_for_deletion(), "refill retires only the replaced vacancy")
	_expect(_ordered_slots(rail) and rail.get_child_count() == 10, "refill preserves physical ordering and ten-slot capacity")
	_click(c_node)
	_expect(probe.issued.size() == 2 and _published.size() == 2, "new refill card also publishes exactly one intent per click")
	_expect(str((probe.issued[1].get("parameters", {}) as Dictionary).get("source_instance_id", "")) == "track.local.c", "refill callback never retains the disappeared source id")
	await process_frame
	await process_frame

	var c_identity := c_node.get_instance_id()
	var shifted_c := c.duplicate(true)
	shifted_c["local_slot_index"] = 4
	var shifted_b := b.duplicate(true)
	shifted_b["local_slot_index"] = 7
	var previous_empty := rail.get_child(0) as Control
	var previous_empty_identity := previous_empty.get_instance_id()
	var previous_empty_key := str(previous_empty.get_meta("track_vacancy_identity", ""))
	_render(screen, _snapshot([shifted_b, shifted_c], 1))
	_expect(_find_card(rail, "track.local.c").get_instance_id() == c_identity, "authoritative one-slot advance retains the same surviving card identity")
	_expect(_find_card(rail, "track.local.b").get_instance_id() == b_identity, "one-slot advance also retains the commodity identity")
	_expect(_ordered_slots(rail), "unsorted incoming items are ordered by authoritative local_slot_index")
	_expect((rail.get_child(1) as Control).get_instance_id() == previous_empty_identity, "authoritative advance moves the same explicit vacancy node")
	_expect(str((rail.get_child(1) as Control).get_meta("track_vacancy_identity", "")) == previous_empty_key, "moving vacancy keeps its stable explicit identity")
	_expect(str((rail.get_child(1) as Control).get_meta("accessibility_label", "")).begins_with("第2轨位"), "moving vacancy updates its accessibility slot description")
	_render(screen, _snapshot([shifted_c, shifted_b], 1))
	_expect(_find_card(rail, "track.local.c").get_instance_id() == c_identity, "replaying an advance reuses the same card once")
	_expect(int(screen.get("_track_authoritative_advance_count")) == 1, "replay does not manufacture a second authority handoff")
	var first_card := _find_card(rail, "track.local.c")
	var last_card := _find_card(rail, "track.local.b")
	_expect(first_card.focus_neighbor_left.is_empty() and first_card.focus_previous.is_empty(), "first retained card has no stale left focus path")
	_expect(last_card.focus_neighbor_right.is_empty() and last_card.focus_next.is_empty(), "last retained card has no stale right focus path")
	_expect(first_card.get_node_or_null(first_card.focus_neighbor_right) == last_card, "retained keyboard neighbors follow the current physical order")

	_expect(root.gui_get_focus_owner() == b_node and b_node == last_card, "the surviving card keeps focus through identical and advanced projections")
	var new_match := _snapshot([shifted_c, shifted_b], 1)
	new_match["match_id"] = "fixture.track_reuse.second_match"
	_render(screen, new_match)
	var match_focus := root.gui_get_focus_owner()
	_expect(match_focus == null or not rail.is_ancestor_of(match_focus), "a new match cannot inherit card focus from the previous match")
	_expect(_find_card(rail, "track.local.c").get_instance_id() != c_identity, "same textual card id in a new match cannot reuse the former match node")
	_expect(c_node.get_parent() == null and c_node.is_queued_for_deletion(), "new-match scope retires old match-local nodes")
	_expect(_find_card(rail, "track.enemy.secret") == null, "enemy projection remains excluded after identity-scope changes")
	var other_view := new_match.duplicate(true)
	other_view["local_player_id"] = "player.other"
	other_view["viewer_player_id"] = "player.other"
	var other_track := other_view.get("unified_track", {}) as Dictionary
	var other_private := other_track.get("viewer_private_facts", {}) as Dictionary
	other_private["segment_owner_id"] = "player.other"
	other_private["own_segment_items"] = [_card("track.other.visible", 4, "normal_card", "facility.market.life.rank_1")]
	var b_in_new_match := _find_card(rail, "track.local.b")
	b_in_new_match.grab_focus()
	_expect(root.gui_get_focus_owner() == b_in_new_match and b_in_new_match.get_instance_id() != b_identity, "the outgoing viewer owns focus on its current card before the viewer changes")
	_render(screen, other_view)
	var viewer_focus := root.gui_get_focus_owner()
	_expect(viewer_focus == null or not rail.is_ancestor_of(viewer_focus), "a viewer change cannot transfer previously private focus to a new viewer's segment")
	_expect(_find_card(rail, "track.local.c") == null and _find_card(rail, "track.local.b") == null, "viewer change retires all former viewer-private cards")
	_expect(_find_card(rail, "track.other.visible") != null, "viewer change displays only the newly authorized segment")
	_expect(_find_card(rail, "track.enemy.secret") == null and rail.get_child_count() == 10, "viewer change does not expose ignored rival rows or change physical capacity")
	_expect(not vacancy_identity.is_empty(), "vacancies carry an explicit identity rather than an incidental node name")
	await _finish(screen, probe)


func _card(id: String, slot: int, kind: String, definition: String) -> Dictionary:
	return {
		"instance_id": id, "local_slot_index": slot, "card_kind": kind,
		"card_definition_id": definition, "primary_color": "life",
		"primary_asset_cost": 1, "claimable": true, "claimability_state": "claimable",
	}


func _snapshot(items: Array, sequence: int) -> Dictionary:
	return {
		"ruleset_id": "v0.7.4", "match_id": "fixture.track_reuse.first_match",
		"local_player_id": "player.local", "viewer_player_id": "player.local",
		"phase": "submission", "roster": [
			{"player_id": "player.local", "display_name": "LOCAL"},
			{"player_id": "player.enemy", "display_name": "ENEMY"},
		],
		"unified_track": {
			"public_facts": {"scroll_sequence": sequence},
			"viewer_private_facts": {
				"segment_owner_id": "player.local", "own_segment_items": items.duplicate(true),
				"other_segment_items": [_card("track.enemy.secret", 0, "normal_card", "facility.market.life.rank_1")],
			},
		},
	}


func _render(screen: V074SampleGameScreen, snapshot: Dictionary) -> void:
	screen.set("_snapshot", snapshot.duplicate(true))
	screen.call("_refresh_track")


func _find_card(rail: BoxContainer, id: String) -> V074TrackCardButton:
	for child in rail.get_children():
		if child is V074TrackCardButton and str((child as V074TrackCardButton).payload().get("instance_id", "")) == id:
			return child as V074TrackCardButton
	return null


func _node_ids_by_slot(rail: BoxContainer) -> Dictionary:
	var result := {}
	for child in rail.get_children():
		result[int(child.get_meta("track_local_slot_index", -1))] = child.get_instance_id()
	return result


func _ordered_slots(rail: BoxContainer) -> bool:
	for index in range(rail.get_child_count()):
		if int(rail.get_child(index).get_meta("track_local_slot_index", -1)) != index:
			return false
	return true


func _descendant_ids(node: Node) -> Array[int]:
	var result: Array[int] = []
	for child in node.get_children():
		result.append(child.get_instance_id())
		result.append_array(_descendant_ids(child))
	return result


func _signal_connection_count(node: Node, name: StringName) -> int:
	return node.get_signal_connection_list(name).size()


func _click(card: V074TrackCardButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	# Exercise the actual card GUI handler without taking operating-system focus.
	card.call("_gui_input", event)


func _on_intent(intent: Dictionary) -> void:
	_published.append(intent.duplicate(true))


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _finish(screen: V074SampleGameScreen, probe: Node) -> void:
	screen.set("_flow", null)
	screen.queue_free()
	probe.queue_free()
	await process_frame
	await process_frame
	print(JSON.stringify({
		"schema": "V076TrackRendererReuseBehaviorV1", "checks": _checks,
		"passed": _checks - _failures.size(), "failures": _failures,
		"fixture_only": true, "natural_gameplay": false, "production_green": false,
		"human_green": false, "runtime_authority_mutation_count": 0,
	}))
	quit(0 if _failures.is_empty() else 1)
