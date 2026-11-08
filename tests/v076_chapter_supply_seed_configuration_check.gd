extends SceneTree

# INITIALIZATION_CONFIGURATION_CHECK_ONLY. This is not natural gameplay.
# Root must MCP-write/read back this candidate and run through the guarded entry.
const Registry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const MAIN_SCENE := "res://scenes/main.tscn"
const SEEDS: Array[int] = [900626424, 900626423, 900626425, 900626426, 900626427, 900626428, 42, 20260930]

var _rows: Array[Dictionary] = []
var _failures: Array[String] = []
var _selected: Dictionary = {}
var _started := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_started = Time.get_ticks_msec()
	var destination := OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not destination.is_absolute_path() or not destination.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or FileAccess.file_exists(destination.path_join("seed_configuration.json")):
		_failures.append("fresh guarded E evidence destination required")
		await _finish("")
		return
	if DirAccess.make_dir_recursive_absolute(destination) not in [OK, ERR_ALREADY_EXISTS]:
		_failures.append("E evidence directory unavailable")
		await _finish("")
		return
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_failures.append("formal Main cannot load")
		await _finish(destination)
		return
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	for seed_value in SEEDS:
		var row: Dictionary = {"seed": seed_value, "map_seed": 900626424, "player_count": 4, "region_count": 12, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}
		var main := packed.instantiate()
		root.add_child(main)
		current_scene = main
		await _frames(8)
		var flow := main.get_node_or_null("V075RuntimeComposition")
		var owner := main.get_node_or_null("V075RuntimeComposition/V075RuntimeOwner")
		if flow == null or owner == null or not flow.has_method("issue_intent") or not owner.has_method("_v075_track_projection"):
			_failures.append("formal composition contract unavailable for seed %d" % seed_value)
			row["initialized"] = false
		else:
			var parameters: Dictionary = {"player_count": 4, "seed": seed_value, "map_seed": 900626424, "region_count": 12, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}
			var intent: Dictionary = flow.call("issue_intent", "new_game.start", parameters)
			var receipt: Dictionary = flow.call("submit_intent", intent)
			row["initialized"] = bool(receipt.get("accepted", false))
			row["initialization_reason"] = receipt.get("reason_code", "")
			row["initialization_intent_id"] = intent.get("intent_id", "")
			if bool(row["initialized"]):
				var pause_intent: Dictionary = flow.call("issue_intent", "ui.pacing.set", {"multiplier": 0})
				var paused: Dictionary = flow.call("submit_intent", pause_intent)
				row["pause_accepted"] = paused.get("accepted", false)
				row["phase"] = flow.call("runtime_phase")
				var actor := str(owner.call("local_player_id"))
				var projection: Dictionary = owner.call("_v075_track_projection", actor)
				row["viewer_player_id"] = actor
				var items: Array = (projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
				row["visible_item_count"] = items.size()
				var families: Array[String] = []
				var eligible: Array[Dictionary] = []
				var visible: Array[Dictionary] = []
				for value in items:
					var item := value as Dictionary
					var definition := Registry.definition(str(item.get("card_definition_id", "")))
					var family := Registry.monster_family_id_from_card_type(str(definition.get("card_type", "")))
					var facts: Dictionary = {"instance_id": item.get("instance_id", ""), "local_slot_index": item.get("local_slot_index", -1), "card_definition_id": item.get("card_definition_id", ""), "claimable": item.get("claimable", false), "claimability_state": item.get("claimability_state", ""), "level": definition.get("level", item.get("level", 0)), "primary_color": definition.get("primary_color", item.get("primary_color", "")), "primary_asset_cost": definition.get("primary_asset_cost", -1), "family_id": family}
					visible.append(facts)
					if bool(item.get("claimable", false)) and not family.is_empty() and int(definition.get("level", -1)) == 1 and int(definition.get("primary_asset_cost", -1)) == 2:
						eligible.append(facts.duplicate(true))
						if family not in families:
							families.append(family)
				row["local_visible_items"] = visible
				row["claimable_rank1_monster_candidates"] = eligible
				row["distinct_claimable_rank1_family_count"] = families.size()
				row["has_two_distinct_claimable_rank1_families"] = families.size() >= 2
				if _selected.is_empty() and families.size() >= 2:
					_selected = row.duplicate(true)
				if actor.is_empty() or items.size() != 10 or str(row["phase"]) != "submission" or not bool(row["pause_accepted"]):
					_failures.append("genesis facts invalid for seed %d" % seed_value)
			else:
				_failures.append("new_game.start rejected for seed %d" % seed_value)
		var old_owner_ref: WeakRef = weakref(owner) if owner != null else null
		# Keep controls inside their viewport through the deferred deletion turn.
		# Off-tree removal can run queued native layout callbacks without a viewport.
		await _frames(3)
		current_scene = null
		main.queue_free()
		await _frames(8)
		row["previous_owner_freed"] = old_owner_ref == null or old_owner_ref.get_ref() == null
		if not bool(row["previous_owner_freed"]):
			_failures.append("fresh-Main cleanup failed for seed %d" % seed_value)
		_rows.append(row)
		print("V076_CHAPTER_SUPPLY_SEED_ROW|seed=%d|initialized=%s|family_count=%d|old_owner_freed=%s" % [seed_value, row.get("initialized", false), row.get("distinct_claimable_rank1_family_count", -1), row.get("previous_owner_freed", false)])
		if not _failures.is_empty():
			break
	await _finish(destination)

func _frames(count: int) -> void:
	for _index in range(count):
		await process_frame

func _finish(destination: String) -> void:
	var result: Dictionary = {"schema": "V076ChapterSupplySeedConfigurationCheckV1", "status": "PASS" if _failures.is_empty() else "FAIL", "evidence_class": "PRODUCTION_MAIN_INITIALIZATION_CONFIGURATION_CHECK_ONLY", "natural_gameplay": false, "visual_acceptance": false, "human_green": false, "production_green": false, "gameplay_card_grant_count": 0, "resource_injection_count": 0, "purchase_command_count": 0, "chapter_contract_count": 0, "progress_write_count": 0, "fresh_main_per_seed": true, "maximum_seed_count": 8, "rows": _rows, "selected_initial_two_family_seed": _selected, "elapsed_wall_msec": Time.get_ticks_msec() - _started, "limitations": ["A claimable listing is a configuration candidate, not a proved purchase, DBG draw, asset payment or chapter completion.", "Only local viewer-safe supply facts are read. No enemy segment, supply bag future order or authority modification is used.", "No matching seed is a valid negative configuration result, not a natural gameplay pass."], "failures": _failures}
	if not destination.is_empty():
		var file := FileAccess.open(destination.path_join("seed_configuration.json"), FileAccess.WRITE)
		if file == null:
			_failures.append("E JSON cannot open")
		else:
			file.store_string(JSON.stringify(result, "\t") + "\n")
			file.close()
	print("V076_CHAPTER_SUPPLY_SEED_CONFIGURATION|status=%s|seeds_checked=%d|selected_seed=%s|natural_gameplay=false|elapsed_ms=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _rows.size(), _selected.get("seed", "none"), Time.get_ticks_msec() - _started, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
