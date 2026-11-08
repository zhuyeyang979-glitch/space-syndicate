extends SceneTree
const Owner = preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Profile = preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	var owner: Node = Owner.new()
	var definitions: Array = []
	var ids: Array = owner.call("_alpha01_commodity_track_definition_ids")
	for id in ids:
		var row: Dictionary = Owner.DBG_CORE.CARD_RUNTIME_CATALOG_V06.card_snapshot(str(id))
		var machine: Dictionary = row.get("machine", {}) as Dictionary
		definitions.append({"commodity_id": machine.get("card_id"), "primary_color": machine.get("industry_id"), "level": machine.get("rank")})
	var profile: Dictionary = Profile.build_runtime_config(definitions)
	print("V076_COMMODITY_ACTUAL_DEFINITION_PROFILE|" + JSON.stringify({"status":"OBSERVED", "real_public_definition_count":definitions.size(), "public_definitions":definitions, "profile_accepted":profile.get("accepted"), "profile_reason":profile.get("reason_code"), "world_created":false, "authority_state_injected":false}))
	owner.free()
	quit(0)