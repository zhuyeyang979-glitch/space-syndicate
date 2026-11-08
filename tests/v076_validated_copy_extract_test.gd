extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var scene: PackedScene = load("res://scenes/candidates/V076ValidatedCopyExtractBench.tscn")
	var bench: Node = scene.instantiate()
	root.add_child(bench)
	var report: Dictionary = await bench.completed
	bench.queue_free()
	await process_frame
	quit(0 if report.get("status") == "PASS" else 1)
