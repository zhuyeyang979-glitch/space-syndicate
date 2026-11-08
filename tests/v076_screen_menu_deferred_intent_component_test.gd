extends SceneTree

const BenchScene := preload("res://scenes/bench/V076ScreenMenuDeferredIntentComponentBench.tscn")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var bench := BenchScene.instantiate()
	bench.set("auto_run", false)
	root.add_child(bench)
	bench.call_deferred("_run")
	var report: Dictionary = await bench.completed
	print("V076_SCREEN_MENU_DEFERRED_INTENT_COMPONENT_TEST|status=%s|checks=%d|failed=%d" % [
		str(report.get("status", "FAIL")), int(report.get("checks", 0)),
		(report.get("failures", []) as Array).size()])
	bench.queue_free()
	await process_frame
	await process_frame
	quit(0 if str(report.get("status", "FAIL")) == "PASS" else 1)
