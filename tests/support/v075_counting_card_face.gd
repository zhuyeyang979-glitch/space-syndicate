extends "res://scripts/ui/card_face.gd"

# Test-only counting subclass installed before the real scene enters the tree.
# All visible card and interaction behavior still runs through the real base.
var data_apply_count := 0
var interaction_apply_count := 0


func set_card_data(data: Dictionary) -> void:
	data_apply_count += 1
	super.set_card_data(data)


func set_interaction_state(state: Dictionary) -> void:
	interaction_apply_count += 1
	super.set_interaction_state(state)
