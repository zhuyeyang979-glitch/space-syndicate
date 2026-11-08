extends "res://scripts/v075_runtime/v075_runtime_owner.gd"

# Exact pre-reuse helper body; third unused arg matches current private signature.
func _combat_player_private_facts(
	viewer_id: String,
	published_legal_actions: Array,
	_canonical_snapshot: Dictionary
) -> Dictionary:
	var military_selected := false
	for card_variant in (_dbg_projection(viewer_id).get(
		"facts",
		{}
	) as Dictionary).get("hand", []) as Array:
		if CardDefinitionsV075.card_domain(
			str((card_variant as Dictionary).get("card_type", ""))
		) == "military":
			military_selected = true
			break
	var has_region := false
	var has_monster := false
	var military_options: Array[Dictionary] = []
	for option_variant in published_legal_actions:
		var option := option_variant as Dictionary
		if str(option.get("action_domain", "")) != "military":
			continue
		var private_option := _military_private_option(option, viewer_id)
		if private_option.is_empty():
			continue
		military_options.append(private_option)
		if str(option.get("task_kind", "")) == "assault_region":
			has_region = true
		elif str(option.get("task_kind", "")) == "assault_monster":
			has_monster = true
	return {
		"military_card_selected": military_selected,
		"can_assault_region": has_region,
		"can_assault_monster": has_monster,
		"military_options": military_options,
	}

