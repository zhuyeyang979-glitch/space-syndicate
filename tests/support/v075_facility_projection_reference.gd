extends RefCounted

const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")


# Isolated comparison oracle: the unchanged pre-optimization V075 player
# projection path validates the parent and then invokes Facility's public API,
# which validates the exact same facility substate a second time.
static func player_projection(state: Dictionary, viewer_id: String) -> Dictionary:
	if not bool(BatchCore.validation_report(state).get("valid", false)):
		return {}
	var projection := FacilityCore.player_projection(
		state.get("facility_substate", {}) as Dictionary,
		viewer_id
	)
	if projection.is_empty():
		return {}
	projection["ruleset_id"] = BatchCore.RULESET_ID
	projection["mixed_action_batch_contract_id"] = BatchCore.CONTRACT_ID
	projection["facility_substate_revision"] = projection.get("state_revision", 0)
	projection["state_revision"] = int(state.get("revision", 0))
	projection["anonymous_global_queue"] = (
		state.get("anonymous_global_queue", []) as Array
	).duplicate(true)
	projection["own_mixed_queue"] = (
		(state.get("player_local_queues", {}) as Dictionary).get(viewer_id, []) as Array
	).duplicate(true)
	return projection
