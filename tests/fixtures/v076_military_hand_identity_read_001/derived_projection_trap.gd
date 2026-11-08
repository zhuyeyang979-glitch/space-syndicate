extends "res://scripts/v07_semantic/v07_dbg_deck_core.gd"

# Detached test authority only. Override semantics must reach the old projection fallback.
var projection_calls := 0
var identity_calls := 0

func player_projection(viewer_player_id: String) -> Dictionary:
	projection_calls += 1
	var projection := super.player_projection(viewer_player_id)
	if not projection.is_empty():
		var facts := projection.get("facts", {}) as Dictionary
		var hand := facts.get("hand", []) as Array
		hand.append({
			"instance_id": "dbg.fixture.derived.990001",
			"card_type": "military.planetary_defense_force",
		})
	return projection

func authoritative_hand_identity_rows_v1(_viewer_player_id: String) -> Array:
	identity_calls += 1
	return [{"instance_id": "dbg.fixture.wrong_getter.990002", "card_type": "military.planetary_defense_force"}]
