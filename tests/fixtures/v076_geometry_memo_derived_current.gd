extends "res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd"
var normalization_calls: int = 0
var surface_calls: int = 0
var context_calls: int = 0
func _receipt_dictionary(raw: Variant) -> Dictionary:
	normalization_calls += 1
	var value := super._receipt_dictionary(raw)
	if normalization_calls % 2 == 0:
		value["map_id"] = str(value.get("map_id", "")) + ".derived.second"
	return value
func build_authoritative_surface(raw: Variant, projection: Dictionary = {}) -> Dictionary:
	surface_calls += 1
	return super.build_authoritative_surface(raw, projection)
func _geometry_memo_context(_receipt: Dictionary) -> PackedByteArray:
	context_calls += 1
	return PackedByteArray()