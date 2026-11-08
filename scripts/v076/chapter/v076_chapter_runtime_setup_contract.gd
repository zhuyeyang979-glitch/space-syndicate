extends RefCounted
class_name V076ChapterRuntimeSetupContract

const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const CapacityPort := preload("res://scripts/v075/monster/v075_character_monster_capacity_port.gd")
const TWIN_ROLE_ID := "role.22.twin_monster_stable_alliance"
const TWIN_ROLE_POLICY := "chapter_local_character_capacity_v1"
const TWIN_CAPACITY_MODIFIER := 1
const EXTERNAL_SEMANTIC_FIELDS := [
	"character_semantics_by_player", "character_capacity_semantics",
	"monster_control_capacity_modifier", "role_id", "role_ids", "roles",
	"passive", "passives", "role_passive", "role_passives",
]


static func validate_request(chapter_contract: Variant, actual_new_game_parameters: Variant) -> Dictionary:
	# The parameters are the original new_game.start values, not a setup payload
	# merged into them. Standard configuration validation remains with Flow/Owner.
	if not actual_new_game_parameters is Dictionary:
		return {"valid": false, "reason_code": "chapter_setup_parameters_not_dictionary"}
	var parameters := actual_new_game_parameters as Dictionary
	for field in EXTERNAL_SEMANTIC_FIELDS:
		if parameters.has(field):
			return {"valid": false, "reason_code": "chapter_setup_external_semantic_not_allowed"}
	if chapter_contract == null:
		return {"valid": true, "reason_code": "standard_runtime_setup"}
	if not chapter_contract is Dictionary:
		return {"valid": false, "reason_code": "chapter_setup_contract_not_dictionary"}
	var contract := chapter_contract as Dictionary
	if contract.is_empty():
		return {"valid": true, "reason_code": "standard_runtime_setup"}
	var report := Catalog.validate_start_contract(contract)
	if not bool(report.get("valid", false)):
		return {"valid": false, "reason_code": str(report.get("reason_code", "chapter_contract_invalid"))}
	# Type equality is intentional: 4.0, true, or extra request fields cannot
	# impersonate the exact integer/string Catalog request through Variant ==.
	if not _same_data(contract, Catalog.start_contract(str(contract.get("chapter_id", "")), str(contract.get("variant_id", "")))):
		return {"valid": false, "reason_code": "chapter_setup_contract_types_not_exact"}
	if not _same_data(parameters, contract.get("game_parameters", {})):
		return {"valid": false, "reason_code": "chapter_setup_parameters_not_exact"}
	var chapter_id := str(contract.get("chapter_id", ""))
	if chapter_id in [Catalog.FIRST_CHAPTER_ID, Catalog.SECOND_CHAPTER_ID, Catalog.FOURTH_CHAPTER_ID, Catalog.FIFTH_CHAPTER_ID]:
		return {"valid": true, "reason_code": "chapter_runtime_setup_without_modifier"}
	if chapter_id != Catalog.THIRD_CHAPTER_ID:
		return {"valid": false, "reason_code": "chapter_setup_role_not_supported"}
	var setup := contract.get("setup_declaration", {}) as Dictionary
	var roles := setup.get("roles", {}) as Dictionary
	if str(roles.get("policy", "")) != TWIN_ROLE_POLICY \
		or not _same_data(roles.get("assigned_role_ids", []), [TWIN_ROLE_ID]) \
		or str(roles.get("assignment_scope", "")) != "actual_local_player_only" \
		or roles.get("temporary_rule") != true \
		or typeof(roles.get("requested_effective_monster_control_capacity")) != TYPE_INT \
		or int(roles.get("requested_effective_monster_control_capacity", -1)) != 2:
		return {"valid": false, "reason_code": "chapter_setup_role_not_supported"}
	return {"valid": true, "reason_code": "chapter_runtime_setup_catalog_bound"}


static func resolve(
	chapter_contract: Variant,
	actual_new_game_parameters: Variant,
	actual_local_player_id: Variant,
	actual_player_ids: Variant
) -> Dictionary:
	# Production caller must pass Owner.local_player_id()/player_ids() after its
	# roster genesis, inside the same new-game transaction. A UI-supplied seat or
	# semantic map is not an authority source. This pure function starts no match.
	var request_report := validate_request(chapter_contract, actual_new_game_parameters)
	if not bool(request_report.get("valid", false)):
		return _rejected(str(request_report.get("reason_code", "chapter_setup_invalid")))
	if chapter_contract == null or (chapter_contract as Dictionary).is_empty():
		return _accepted("standard_runtime_setup", "", {})
	var contract := chapter_contract as Dictionary
	var chapter_id := str(contract.get("chapter_id", ""))
	if chapter_id in [Catalog.FIRST_CHAPTER_ID, Catalog.SECOND_CHAPTER_ID, Catalog.FOURTH_CHAPTER_ID, Catalog.FIFTH_CHAPTER_ID]:
		return _accepted("chapter_runtime_setup_without_modifier", chapter_id, {})
	if not actual_local_player_id is String or not actual_player_ids is Array:
		return _rejected("chapter_setup_actual_player_context_invalid")
	var local_player_id := str(actual_local_player_id)
	var player_ids := actual_player_ids as Array
	if player_ids.size() != int((contract.get("game_parameters", {}) as Dictionary).get("player_count", -1)) \
		or not player_ids.has(local_player_id):
		return _rejected("chapter_setup_actual_player_context_invalid")
	var seen := {}
	for player_variant in player_ids:
		if not player_variant is String:
			return _rejected("chapter_setup_actual_player_context_invalid")
		var player_id := str(player_variant)
		if seen.has(player_id) or CapacityPort.build_semantic(player_id, 0).is_empty():
			return _rejected("chapter_setup_actual_player_context_invalid")
		seen[player_id] = true
	var semantic_id := "character.chapter.twin.monster." + Identity.canonical_sha256({
		"chapter_id": chapter_id, "local_player_id": local_player_id,
	}).left(32)
	# The only approved temporary role is translated to the existing Port here.
	# The modifier is a module constant; no request-provided number is consumed.
	var semantic := CapacityPort.build_semantic(local_player_id, TWIN_CAPACITY_MODIFIER, 1, semantic_id)
	var capacity := CapacityPort.capacity_receipt(semantic)
	if not bool(CapacityPort.validation_report(semantic).get("valid", false)) \
		or not bool(capacity.get("accepted", false)) \
		or str(capacity.get("player_id", "")) != local_player_id \
		or int(capacity.get("effective_capacity", -1)) != 2:
		return _rejected("chapter_setup_capacity_port_rejected")
	return _accepted("chapter_runtime_setup_local_twin_capacity_resolved", chapter_id, {local_player_id: semantic})


static func _same_data(left: Variant, right: Variant) -> bool:
	if typeof(left) != typeof(right):
		return false
	if left is Dictionary:
		var left_dictionary := left as Dictionary
		var right_dictionary := right as Dictionary
		if left_dictionary.size() != right_dictionary.size():
			return false
		for key in left_dictionary:
			if not key is String or not right_dictionary.has(key) \
				or not _same_data(left_dictionary[key], right_dictionary[key]):
				return false
		return true
	if left is Array:
		var left_array := left as Array
		var right_array := right as Array
		if left_array.size() != right_array.size():
			return false
		for index in range(left_array.size()):
			if not _same_data(left_array[index], right_array[index]):
				return false
		return true
	return left == right and (left == null or left is String or left is bool or left is int)


static func _accepted(reason_code: String, chapter_id: String, semantics: Dictionary) -> Dictionary:
	return {"accepted": true, "reason_code": reason_code, "chapter_id": chapter_id, "character_semantics_by_player": semantics.duplicate(true)}


static func _rejected(reason_code: String) -> Dictionary:
	return {"accepted": false, "reason_code": reason_code, "chapter_id": "", "character_semantics_by_player": {}}
