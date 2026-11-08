extends RefCounted

# UI selection lease only; authority still validates the single original intent.
# A global Monster revision may move forward without changing this commitment.
const DERIVED_OPTION_FIELDS := [
	"candidate_id", "option_id", "target_slot_id", "candidate_fingerprint",
	"expected_world_revision",
]
const MODES := ["DEPLOY_NEW", "REFRESH_EXISTING", "UPGRADE_EXISTING", "REPLACE_EXISTING"]


static func matches(expected: Dictionary, current: Dictionary) -> bool:
	if not _valid_shape(expected) or not _valid_shape(current):
		return false
	var before: Dictionary = expected.prebound_monster_action
	var after: Dictionary = current.prebound_monster_action
	if int(after.bound_state_revision) < int(before.bound_state_revision):
		return false
	var left := expected.duplicate(true)
	var right := current.duplicate(true)
	for key in DERIVED_OPTION_FIELDS:
		left.erase(key)
		right.erase(key)
	var left_action: Dictionary = left.prebound_monster_action
	var right_action: Dictionary = right.prebound_monster_action
	for key in ["action_fingerprint", "bound_state_revision"]:
		left_action.erase(key)
		right_action.erase(key)
	# Full typed packets retain unknown future fields, privacy fingerprints,
	# definitions, HP/region/source revisions, prices and the DBG zone binding.
	return var_to_bytes(left) == var_to_bytes(right)


static func _valid_shape(option: Dictionary) -> bool:
	for key in ["card_generation", "card_rank", "expected_world_revision",
			"expected_hp_revision", "primary_asset_cost", "score"]:
		if typeof(option.get(key)) != TYPE_INT:
			return false
	for key in ["schema_version", "contract_id", "actor_id", "actor_player_id", "card_instance_id",
			"card_definition_id", "action_domain", "action_kind", "variant_type",
			"monster_card_mode", "primary_color", "target_region_id",
			"target_source_instance_id", "option_id", "target_slot_id",
			"candidate_id", "candidate_fingerprint", "legality_reason",
			"public_information_fingerprint", "private_information_fingerprint"]:
		if typeof(option.get(key)) != TYPE_STRING:
			return false
	if option.action_domain != "monster" or option.action_kind != "monster_card" \
			or option.monster_card_mode not in MODES or option.actor_id != option.actor_player_id \
			or option.card_instance_id.is_empty() or option.target_region_id.is_empty() \
			or option.option_id.is_empty() or option.target_slot_id.is_empty():
		return false
	for key in ["asset_cost", "card_action_binding", "target_binding", "prebound_monster_action", "priority_features"]:
		if not option.get(key) is Dictionary:
			return false
	for key in ["enabled", "mode_prebound", "target_bound"]:
		if typeof(option.get(key)) != TYPE_BOOL or option[key] != true:
			return false
	for key in ["runtime_reselection_allowed", "runtime_mode_conversion_allowed"]:
		if typeof(option.get(key)) != TYPE_BOOL or option[key] != false:
			return false
	var action: Dictionary = option.prebound_monster_action
	if typeof(action.get("bound_state_revision")) != TYPE_INT \
			or int(action.bound_state_revision) <= 0 \
			or option.expected_world_revision != action.bound_state_revision \
			or typeof(action.get("action_fingerprint")) != TYPE_STRING \
			or action.action_fingerprint.is_empty():
		return false
	if option.monster_card_mode in ["DEPLOY_NEW", "REPLACE_EXISTING"] \
			and typeof(option.get("expected_region_revision")) != TYPE_INT:
		return false
	if option.monster_card_mode != "DEPLOY_NEW" \
			and typeof(option.get("target_source_generation")) != TYPE_INT:
		return false
	if option.monster_card_mode == "UPGRADE_EXISTING" and typeof(option.get("target_rank")) != TYPE_INT:
		return false
	if option.monster_card_mode == "REPLACE_EXISTING":
		if typeof(option.get("withdraw_source_generation")) != TYPE_INT \
				or typeof(option.get("withdraw_source_id")) != TYPE_STRING \
				or typeof(option.get("deploy_target_region_id")) != TYPE_STRING:
			return false
	return true