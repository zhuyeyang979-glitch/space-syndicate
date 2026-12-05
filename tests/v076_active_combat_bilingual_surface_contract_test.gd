extends SceneTree

const CombatSurfaceScene := preload("res://scenes/ui/v075/V075CombatPlayerSurface.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M14_COMBAT_I18N_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _run() -> void:
	TranslationServer.set_locale("en")
	var surface: Control = CombatSurfaceScene.instantiate() as Control
	root.add_child(surface)
	for _i in range(4):
		await process_frame

	var projection := {
		"public_monsters": [{
			"monster_instance_id": "monster.energy.local.01",
			"display_name": "Volt Leviathan",
			"rank": 2,
			"status": "active",
			"preferred_industry_color": "energy",
			"hp": 14,
			"max_hp": 18,
			"armor": 3,
			"region_id": "region.007",
			"tracked_region_id": "region.010",
			"tracked_facility_id": "",
			"projected_path": ["region.007", "region.010"],
			"unlocked_skill_count": 2,
			"batch_active_skill_used": false,
		}],
		"own_monster_skill_sources": [],
		"military_cards": [],
	}
	surface.call("apply_projection", projection, "monster.energy.local.01")
	for _i in range(4):
		await process_frame

	for node_name: String in ["PreferredColorLabel", "ArmorLabel", "RegionLabel", "TargetLabel", "PathLabel", "UnlockedSkillCount", "MonsterStatus", "BatchUsedBadge"]:
		var lbl := surface.find_child(node_name, true, false) as Label
		_expect(lbl != null, "Combat surface label exists: " + node_name)
		if lbl == null:
			continue
		var rendered := lbl.atr(lbl.text).strip_edges()
		_expect(not rendered.is_empty() and not _has_cjk(rendered), "EN combat monster label localized: %s='%s'" % [node_name, rendered])
		if node_name == "PreferredColorLabel":
			_expect(rendered.contains("Energy"), "EN PreferredColorLabel shows Energy: " + rendered)

	var cues: Array = [
		["monster_deployed", {}],
		["monster_refreshed", {"refresh_percent": 50}],
		["monster_upgraded", {"new_rank": 3}],
		["monster_replaced", {}],
		["monster_moved", {}],
		["monster_private_skill_resolved", {}],
		["monster_skill_cooldown_started", {}],
		["monster_skill_ready", {}],
		["monster_damaged", {"damage_amount": 4}],
		["monster_downed", {}],
		["monster_destroyed", {}],
		["monster_withdrawn", {}],
		["military_withdrawn", {}],
		["facility_combat_damaged", {"facility_type": "Market "}],
		["armor_absorbed", {}],
	]
	for entry in cues:
		var summary := str(surface.call("_cue_summary", str(entry[0]), entry[1] as Dictionary))
		_expect(not summary.is_empty() and not _has_cjk(summary), "EN combat cue localized: %s='%s'" % [str(entry[0]), summary])

	# Verify ZH preserves native Chinese labels
	TranslationServer.set_locale("zh_Hans")
	surface.call("apply_projection", projection, "monster.energy.local.01")
	for _i in range(3):
		await process_frame
	var zh_deployed := str(surface.call("_cue_summary", "monster_deployed", {}))
	_expect(zh_deployed == "怪兽已部署", "ZH combat cue preserves Chinese: " + zh_deployed)
	var zh_pref := surface.find_child("PreferredColorLabel", true, false) as Label
	_expect(zh_pref != null and zh_pref.text.contains("能源"), "ZH PreferredColorLabel shows 能源: " + (zh_pref.text if zh_pref else ""))

	surface.queue_free()
	for _i in range(3):
		await process_frame

	print("V076_ACTIVE_COMBAT_BILINGUAL_SURFACE|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
