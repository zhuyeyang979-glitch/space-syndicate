extends RefCounted

# Deliberately unknown RefCounted projection provider, never attached to Main.
var projection_calls := 0
var identity_calls := 0
var viewer := "player.fixture.unknown"

func player_projection(viewer_player_id: String) -> Dictionary:
	projection_calls += 1
	if viewer_player_id != viewer:
		return {}
	return {"facts": {"hand": [{
		"instance_id": "dbg.player.fixture.unknown.000101",
		"card_type": "military.planetary_defense_force",
	}]}}

func authoritative_hand_identity_rows_v1(_viewer_player_id: String) -> Array:
	identity_calls += 1
	return [{"instance_id": "dbg.fixture.wrong_getter.990002", "card_type": "military.planetary_defense_force"}]
