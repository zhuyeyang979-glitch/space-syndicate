extends RefCounted

# Explicit diagnostic flag, fixed local scalars at user Confirm boundaries only.
const Commitment := preload("res://scripts/ui/v076/v076_monster_target_commitment.gd")
const MAX_LEGAL_OPTIONS := 512


static func observe(screen: Node, stage: String, affordability: Dictionary = {}) -> void:
	if OS.get_environment("V076_DIAGNOSTIC_MONSTER_CONFIRM_EDGE") != "1":
		return
	var selected: String = str(screen.get("_selected_card_id"))
	var definition: String = str(screen.get("_selected_card_definition_id"))
	var domain: String = str(screen.call("_v075_card_domain", definition))
	if domain != "monster" and stage != "pressed":
		return
	var binding: Dictionary = screen.get("_pending_confirm_binding") as Dictionary
	var snapshot: Dictionary = screen.get("_v075_snapshot") as Dictionary
	var options: Array = snapshot.get("legal_actions", []) as Array
	var own_count := 0
	var exact_count := 0
	var same_count := 0
	var current_revision := -1
	if options.size() <= MAX_LEGAL_OPTIONS:
		for value in options:
			if not value is Dictionary or str(value.get("card_instance_id", "")) != selected:
				continue
			own_count += 1
			if value.get("option_id") == binding.get("option_id") \
					and value.get("target_slot_id") == binding.get("target_slot_id"):
				exact_count += 1
			if Commitment.matches(binding, value):
				same_count += 1
				current_revision = int(value.get("expected_world_revision", -1))
	print("V076_MONSTER_CONFIRM_EDGE|" + JSON.stringify({
		"stage": stage, "batch": snapshot.get("batch_number", snapshot.get("batch_index", -1)),
		"process_frame": Engine.get_process_frames(), "ticks_usec": Time.get_ticks_usec(), "domain": domain,
		"phase": snapshot.get("phase", ""), "action_mode": screen.get("_current_action_mode"),
		"action_pending": screen.get("_action_submission_pending"), "selected_card": selected,
		"pending_empty": binding.is_empty(), "pending_card": binding.get("card_instance_id", ""),
		"mode": binding.get("monster_card_mode", ""), "region": binding.get("target_region_id", ""),
		"source": binding.get("target_source_instance_id", ""), "outer_generation_present": binding.has("target_source_generation"),
		"generation": binding.get("target_source_generation", (binding.get("prebound_monster_action", {}) as Dictionary).get("target_source_generation", -1)),
		"hp_revision": binding.get("expected_hp_revision", -2),
		"region_revision": binding.get("expected_region_revision", -1),
		"world_revision": binding.get("expected_world_revision", -1),
		"own_legal_count": own_count, "exact_match_count": exact_count,
		"same_commitment_count": same_count, "current_match_revision": current_revision,
		"affordability_known": not affordability.is_empty(),
		"affordability_accepted": affordability.get("accepted", false),
		"affordability_reason": affordability.get("reason_code", ""),
		"full_snapshot_or_rival_data_logged": false, "authority_writes": 0,
	}))