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
		definitions.append({"commodity_id": machine.get("card_id"), "primary_color": machine.get("industry_id"), "level": Owner._v076_commodity_catalog_rank_one(machine.get("rank"))})
	var profile: Dictionary = Profile.build_runtime_config(definitions)
	print("V076_COMMODITY_ACTUAL_DEFINITION_PROFILE|" + JSON.stringify({"status":"OBSERVED", "real_public_definition_count":definitions.size(), "public_definitions":definitions, "profile_accepted":profile.get("accepted"), "profile_reason":profile.get("reason_code"), "world_created":false, "authority_state_injected":false}))
	var failures: Array[String] = []
	for value in [1, 1.0]:
		if Owner._v076_commodity_catalog_rank_one(value) != 1:
			failures.append("valid exact rank-one source rejected")
	for value in [0, 2, 1.5, -1, true, false, "1", null, NAN, INF]:
		if Owner._v076_commodity_catalog_rank_one(value) != 0:
			failures.append("unsupported rank accepted")
	if not bool(profile.get("accepted", false)):
		failures.append("actual publiccatalog profile remains rejected")
	print("V076_COMMODITY_CATALOG_RANK_CONTRACT|status=%s|cases=13|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", JSON.stringify(failures)])
	owner.free()
	quit(0 if failures.is_empty() else 1)