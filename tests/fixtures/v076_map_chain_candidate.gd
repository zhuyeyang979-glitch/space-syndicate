extends "res://scripts/ui/planet_map_view.gd"

const _FIXTURE_CHAIN_SOURCE_DIGEST := "aae3794728385de22e1a8214c47aca00b5e34625bfc98b53472b14b9c505985d"

var _fixture_projection_update_count := 0
var _v076_same_chain_solar_flush_deferral_count := 0

func set_solar_presentation_snapshot(snapshot: Dictionary) -> bool:
	_public_solar_snapshot = snapshot.duplicate(true)
	_update_sceneized_projection_nodes()
	if solar_camera_controller == null or not solar_camera_controller.has_method("apply_public_solar_snapshot"):
		return false
	# Outside the explicit same-payload outer chain, preserve the original
	# geometry-before-callback edge. Only the exact verified public callback
	# below can observe immediate fields while node construction waits for end.
	if _v076_can_defer_same_chain_solar_flush():
		_v076_same_chain_solar_flush_deferral_count += 1
	else:
		_flush_sceneized_projection_batch_pending()
	return bool(solar_camera_controller.call("apply_public_solar_snapshot", snapshot))



func _v076_can_defer_same_chain_solar_flush() -> bool:
	if _sceneized_projection_batch_depth != 2:
		return false
	if get_script() != load("res://tests/fixtures/v076_map_chain_candidate.gd"):
		return false
	var own_source := (get_script() as Script).source_code
	if own_source.count(_FIXTURE_CHAIN_SOURCE_DIGEST) != 1:
		return false
	if own_source.replace(_FIXTURE_CHAIN_SOURCE_DIGEST, "0".repeat(64)).sha256_text() != _FIXTURE_CHAIN_SOURCE_DIGEST:
		return false
	var inherited_script := (get_script() as Script).get_base_script()
	if inherited_script.source_code.sha256_text() != "9a70a11948525b8ac9114a06d9e5440e6bf2474f4989f65954027f36a72ebd39":
		return false
	if solar_camera_controller == null or not is_instance_valid(solar_camera_controller):
		return false
	var callback_script := solar_camera_controller.get_script() as Script
	if callback_script != preload("res://scripts/ui/map/planet_solar_camera_controller.gd"):
		return false
	if solar_camera_controller.get("_map_view") != self:
		return false
	# Fresh source reads, never cached authorization. The official callback
	# only writes solar/camera/button fields, and never queries projection nodes.
	if callback_script.source_code.sha256_text() != "75a583d3196e24adce968536da28ce64b7ff39d255b641f6e5c20938c98cc35d":
		return false
	var camera_base := (get_script() as Script).get_base_script().get_base_script()
	if camera_base == null or camera_base.source_code.sha256_text() != "98419c35ec7a3f5b50ff306befc9ce6df8168ca7816443c0ce3f1950752b6969":
		return false
	return true
func _update_sceneized_projection_nodes_immediate() -> void:
	_fixture_projection_update_count += 1
	super._update_sceneized_projection_nodes_immediate()
