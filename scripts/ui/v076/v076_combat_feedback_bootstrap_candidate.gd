extends "res://scripts/v075_runtime/v075_application_bootstrap.gd"

# Keep the inherited fresh-game lifecycle and setup metadata in this candidate.
func _replace_finished_scene() -> void:
	if not is_inside_tree() or get_tree().current_scene != self:
		_finished_restart_pending = false
		return
	var root_window := get_tree().root
	root_window.set_meta(FINISHED_RESTART_SETUP_META, true)
	var error := get_tree().change_scene_to_file("res://scenes/candidates/V076CombatFeedbackMain.tscn")
	if error != OK:
		root_window.remove_meta(FINISHED_RESTART_SETUP_META)
		_finished_restart_pending = false
		push_error("Could not reopen Combat Feedback candidate: %s" % error_string(error))
