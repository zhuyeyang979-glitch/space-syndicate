# Isolated combined-candidate privacy probe; not installed, parsed, or run.
# Exercises actual adapter -> owner/rival/public projection -> surface, using
# synthetic authority data. It is not a natural match or real input test.
extends SceneTree

const Adapter := preload("res://scripts/v075/player/v075_combat_projection_adapter.gd")
const Bench := preload("res://scripts/tools/v075/v075_combat_player_surface_bench.gd")
const Surface := preload("res://scenes/ui/v075/V075CombatPlayerSurface.tscn")
const MARKER := "PRIVATE_SKILL_COST_SENTINEL_84291"
const MONSTER := "monster.tech.local.01"
const SKILL := "skill.tech.prism.l1"

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _expect(ok: bool, text: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(text)


func _has_key(value: Variant, target: String) -> bool:
	if value is Dictionary:
		for key in (value as Dictionary).keys():
			if str(key) == target or _has_key((value as Dictionary)[key], target):
				return true
	elif value is Array:
		for item in value as Array:
			if _has_key(item, target):
				return true
	return false


func _has_marker_in_controls(node: Node) -> bool:
	if node is Control:
		var control := node as Control
		if control.tooltip_text.contains(MARKER):
			return true
		if str(control.get_meta("accessibility_label", "")).contains(MARKER):
			return true
	if node is Label and (node as Label).text.contains(MARKER):
		return true
	if node is Button and (node as Button).text.contains(MARKER):
		return true
	for child in node.get_children():
		if _has_marker_in_controls(child):
			return true
	return false


func _run() -> void:
	var authority: Dictionary = Bench.make_authority_snapshot()
	var zones := authority.get("private_skill_zones_by_player", {}) as Dictionary
	var own_zone := zones.get("player.local", []) as Array
	_expect(own_zone.size() == 1, "fixture has local source")
	if own_zone.size() != 1:
		_finish()
		return
	var source := own_zone[0] as Dictionary
	var skills := source.get("skills", []) as Array
	_expect(not skills.is_empty(), "fixture has owner skills")
	if skills.is_empty():
		_finish()
		return
	var marked_skill := skills[0] as Dictionary
	_expect(str(marked_skill.get("skill_definition_id", "")) == SKILL, "fixture targets known skill")
	var costs := {"life": 1, "energy": 2, "industry": 3, "technology": 4, "commerce": 5, "shipping": 6}
	marked_skill["display_name"] = MARKER
	marked_skill["asset_cost_by_color"] = costs.duplicate(true)
	var before := authority.duplicate(true)
	var adapter := Adapter.new()
	var owner: Dictionary = adapter.project_for_viewer(authority, "player.local")
	var rival: Dictionary = adapter.project_for_viewer(authority, "player.ai.1")
	var public_view: Dictionary = adapter.public_projection(authority)
	_expect(authority == before, "projection must not mutate authority")
	_expect(bool(adapter.privacy_report(owner).get("valid", false)), "owner projection privacy audit")
	_expect(bool(adapter.privacy_report(rival).get("valid", false)), "rival projection privacy audit")
	_expect(JSON.stringify(owner).contains(MARKER), "owner receives marked private skill")
	_expect(not JSON.stringify(rival).contains(MARKER), "rival projection excludes owner's marker")
	_expect(not JSON.stringify(public_view).contains(MARKER), "public projection excludes owner's marker")
	_expect(not JSON.stringify(rival).contains(SKILL), "rival projection excludes owner's skill identity")
	_expect(not JSON.stringify(public_view).contains(SKILL), "public projection excludes owner's skill identity")
	for view in [rival, public_view]:
		_expect(not _has_key(view.get("public_monsters", []), "asset_cost_by_color"), "public monsters exclude costs")
		_expect(not _has_key(view.get("public_monsters", []), "skill_definition_id"), "public monsters exclude private skills")
	var rival_sources := rival.get("own_monster_skill_sources", []) as Array
	_expect(not rival_sources.is_empty(), "rival retains its own private source")
	for own_source in rival_sources:
		_expect(str((own_source as Dictionary).get("owner_player_id", "")) == "player.ai.1", "rival own sources belong to rival")
		_expect(str((own_source as Dictionary).get("source_instance_id", "")) != MONSTER, "owner source absent from rival private zone")

	var surface := Surface.instantiate() as Control
	root.add_child(surface)
	await process_frame
	surface.call("apply_projection", owner, MONSTER)
	await process_frame
	var dock := surface.get_node("Rows/PrivateGrid/SkillDock") as Control
	var cards := dock.get_node("Margin/Rows/SkillScroll/SkillCards")
	var owner_button: Button = null
	for child in cards.get_children():
		if child is Button and str(child.get_meta("skill_definition_id", "")) == SKILL:
			owner_button = child as Button
			break
	_expect(owner_button != null, "owner skill button reaches real surface")
	if owner_button != null:
		_expect(owner_button.tooltip_text.contains(MARKER), "owner tooltip keeps skill name")
		# Six-cost Chinese localization is an independent, uninstalled dock
		# candidate and is not claimed by this combined status/text batch.
		_expect(str(owner_button.get_meta("accessibility_label", "")) == owner_button.tooltip_text, "accessible text matches tooltip")
		_expect((owner_button.get_meta("asset_cost_by_color", {}) as Dictionary) == costs, "UI cost metadata is unchanged")
		_expect(not owner_button.disabled, "ready owner skill remains enabled")
	_expect(_has_marker_in_controls(surface), "owner surface contains private marker")

	surface.call("apply_projection", rival, MONSTER)
	await process_frame
	var debug: Dictionary = surface.call("debug_snapshot")
	var dock_debug := debug.get("owner_skill_dock", {}) as Dictionary
	_expect(not bool(debug.get("viewer_is_owner", true)), "rival is not selected monster owner")
	_expect(not bool(dock_debug.get("visible", true)) and cards.get_child_count() == 0, "rival surface removes owner cards")
	_expect(bool(debug.get("public_monster_visible", false)), "rival still sees public monster")
	_expect(not _has_marker_in_controls(surface), "rival surface removes private tooltip and accessible text")
	surface.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	print("SPACE_PRIVATE_SKILL_COMBINED_RIVAL_PROBE|status=%s|passed=%d|total=%d|failures=%s" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)
