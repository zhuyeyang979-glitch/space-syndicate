extends "res://scripts/v07_semantic/v07_asset_batch_core.gd"

# Frozen legacy DTO constructors extracted from baseline SHA256
# ABC1FC79904ACC983D6E0FAB7F4F03C7D65B6B6C23421A643728071E1D55E121.
# They retain original construction order and use the unchanged native guard/seal.

static func _legacy_asset_view_contract(
	state: Dictionary,
	viewer_id: String,
	contract_id: String
) -> Dictionary:
	if not _state_error(state).is_empty() \
			or not (state.get("player_ids") as Array).has(viewer_id):
		return {}
	var player := (state.get("players") as Dictionary).get(viewer_id) as Dictionary
	var available := _zero_color_map()
	for color in COLORS:
		available[color] = int((player.get("assets") as Dictionary).get(color, 0)) \
			- int((player.get("reserved_totals") as Dictionary).get(color, 0))
	var public_costs: Array = []
	for action_variant in player.get("local_queue") as Array:
		var action := action_variant as Dictionary
		public_costs.append({
			"action_id": action.get("action_id"),
			"cost": (action.get("cost") as Dictionary).duplicate(true),
			"any_payment": (action.get("any_payment") as Dictionary).duplicate(true),
		})
	return _seal({
		"schema_version": SCHEMA_VERSION,
		"state_version": STATE_VERSION,
		"ruleset_id": RULESET_ID,
		"balance_profile_id": BALANCE_PROFILE_ID,
		"balance_profile_fingerprint": BALANCE_PROFILE_FINGERPRINT,
		"default_invalid_target_policy_id": DEFAULT_INVALID_TARGET_POLICY_ID,
		"max_asset_refresh_per_color_per_batch": (
			MAX_ASSET_REFRESH_PER_COLOR_PER_BATCH
		),
		"contract_id": contract_id,
		"viewer_id": viewer_id,
		"state_revision": state.get("revision"),
		"own_exact_assets": (player.get("assets") as Dictionary).duplicate(true),
		"own_remainders": (player.get("remainders_milli") as Dictionary).duplicate(true),
		"own_reservations": (player.get("reservations") as Dictionary).duplicate(true),
		"own_available_assets": available,
		"own_projected_refresh": _projected_refresh_after_success(state, player),
		"public_costs": public_costs,
	}, "projection_fingerprint")


static func _legacy_batch_view_contract(
	state: Dictionary,
	viewer_id: String,
	contract_id: String
) -> Dictionary:
	if not _state_error(state).is_empty() \
			or not (state.get("player_ids") as Array).has(viewer_id):
		return {}
	var player := (state.get("players") as Dictionary).get(viewer_id) as Dictionary
	var own_queue: Array = []
	var own_targets := {}
	for action_variant in player.get("local_queue") as Array:
		var action := (action_variant as Dictionary).duplicate(true)
		action.erase("lock_fingerprint")
		own_queue.append(action)
		own_targets[str(action.get("action_id", ""))] = (
			action.get("target_binding") as Dictionary
		).duplicate(true)
	var anonymous_queue: Array = []
	var aftermath: Array = []
	for entry_variant in state.get("authority_queue") as Array:
		var public_entry := ((entry_variant as Dictionary).get("public") as Dictionary).duplicate(true)
		anonymous_queue.append(public_entry)
		if str(public_entry.get("result", "")) != "pending":
			aftermath.append(public_entry.duplicate(true))
	return _seal({
		"schema_version": SCHEMA_VERSION,
		"state_version": STATE_VERSION,
		"ruleset_id": RULESET_ID,
		"balance_profile_id": BALANCE_PROFILE_ID,
		"balance_profile_fingerprint": BALANCE_PROFILE_FINGERPRINT,
		"default_invalid_target_policy_id": DEFAULT_INVALID_TARGET_POLICY_ID,
		"contract_id": contract_id,
		"viewer_id": viewer_id,
		"state_revision": state.get("revision"),
		"own_local_queue": own_queue,
		"own_prebound_targets": own_targets,
		"own_reserved_costs": (player.get("reservations") as Dictionary).duplicate(true),
		"anonymous_public_queue": anonymous_queue,
		"public_resolution_aftermath": aftermath,
	}, "projection_fingerprint")


