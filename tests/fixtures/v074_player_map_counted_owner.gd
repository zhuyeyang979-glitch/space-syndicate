extends "res://scripts/v074_runtime/v074_runtime_owner.gd"

var legal_call_count := 0
var reuse_same_call := true


func legal_card_actions(viewer_id: String) -> Array:
	legal_call_count += 1
	return super.legal_card_actions(viewer_id)


func _player_map_legal_actions(snapshot: Dictionary, viewer_id: String) -> Array:
	if reuse_same_call:
		return super._player_map_legal_actions(snapshot, viewer_id)
	# Isolate the pre-change second producer call without changing any authority.
	return legal_card_actions(viewer_id)
