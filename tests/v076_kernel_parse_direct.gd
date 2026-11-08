extends SceneTree
func _initialize() -> void:
	var script: Script = load("res://scripts/v076/simulation/v076_deterministic_kernel.gd")
	if script == null:
		print("V076_KERNEL_PARSE_DIRECT|failed_load")
		quit(1)
		return
	var result: int = script.reload()
	print("V076_KERNEL_PARSE_DIRECT|reload=%d|instantiate=%s" % [result, str(script.can_instantiate())])
	quit(0 if result == OK and script.can_instantiate() else 1)