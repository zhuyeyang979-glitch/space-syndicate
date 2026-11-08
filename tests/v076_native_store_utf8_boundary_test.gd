extends SceneTree

const BenchScene := preload("res://scenes/candidates/V076NativeStoreUtf8BoundaryBench.tscn")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var bench: Node = BenchScene.instantiate()
	bench.set("auto_run", false)
	bench.set("disk_cases_enabled", true)
	root.add_child(bench)
	var report: Dictionary = await bench.call("run") as Dictionary
	var disk: Dictionary = report.get("disk", {}) as Dictionary
	var guard: Dictionary = report.get("profile_guard", {}) as Dictionary
	var passed: bool = report.get("status") == "PASS" and report.get("disk_cases_enabled") == true \
		and guard.get("accepted") == true and disk.get("executed") == true \
		and disk.get("all_invalid_vectors_exercised_through_real_Store") == true \
		and disk.get("nonempty_pending_read_preserved") == true and report.get("report_persisted") == true
	print("STORE_UTF8_BOUNDARY_REPORT|" + JSON.stringify(report))
	print("STORE_UTF8_BOUNDARY|status=%s|mode=headless|checks=%d|failures=%d" % [
		"PASS" if passed else "FAIL", int(report.get("check_count", 0)), (report.get("failures", []) as Array).size()])
	bench.queue_free()
	await process_frame
	await process_frame
	quit(0 if passed else 1)