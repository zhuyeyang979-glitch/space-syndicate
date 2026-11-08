extends RefCounted

# STANDARD_COMMODITY_NATIVE_CANDIDATE: explicit reversible new-run opt-in.
# Authority: current user delegation (2026-10-04), existing candidate profile.
# Default legacy, chapter contracts, balance values and standard victory stay.
const Profile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const REQUEST_FIELD := "standard_economic_mode"
const CANDIDATE_ID := "standard_commodity_chain_candidate_v1"
const LEGACY_MODE := "legacy"


static func validate_request(parameters: Dictionary, chapter: Dictionary) -> Dictionary:
	if not parameters.has(REQUEST_FIELD):
		return {"valid": true, "reason_code": "existing_economic_route_preserved", "commodity_setup": {}}
	if not chapter.is_empty():
		return {"valid": false, "reason_code": "standard_commodity_candidate_cannot_mix_chapter"}
	var mode: Variant = parameters.get(REQUEST_FIELD)
	if typeof(mode) != TYPE_STRING or mode not in [LEGACY_MODE, Profile.PROFILE_ID]:
		return {"valid": false, "reason_code": "standard_commodity_mode_invalid"}
	if mode == LEGACY_MODE:
		return {"valid": true, "reason_code": "legacy_economy_preserved", "commodity_setup": {}}
	return {"valid": true, "reason_code": "explicit_standard_commodity_candidate", "commodity_setup": standard_setup()}


static func standard_setup() -> Dictionary:
	return {"economic_policy": Profile.PROFILE_ID, "profile_id": Profile.PROFILE_ID,
		"standard_candidate_id": CANDIDATE_ID}


static func standard_setup_reason(setup: Dictionary) -> String:
	if not Wire.closed(setup, ["economic_policy", "profile_id", "standard_candidate_id"]):
		return "standard_commodity_candidate_setup_invalid"
	for field in ["economic_policy", "profile_id", "standard_candidate_id"]:
		if typeof(setup.get(field)) != TYPE_STRING:
			return "standard_commodity_candidate_setup_invalid"
	if setup.economic_policy != Profile.PROFILE_ID or setup.profile_id != Profile.PROFILE_ID \
			or setup.standard_candidate_id != CANDIDATE_ID:
		return "standard_commodity_candidate_setup_invalid"
	return ""