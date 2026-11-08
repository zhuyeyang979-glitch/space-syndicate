extends "res://tests/v076_actual_main_first_submission_stage_component.gd"

func _finish() -> void:
	if is_instance_valid(_main) and is_instance_valid(_owner) and is_instance_valid(_kernel):
		var authority_before: PackedByteArray = _authority_bytes()
		var frame_intervals: Array[int] = []
		var process_before: int = Engine.get_process_frames()
		var drawn_before: int = Engine.get_frames_drawn()
		var began: int = Time.get_ticks_usec()
		var previous: int = began
		for unused: int in range(120):
			await process_frame
			var now: int = Time.get_ticks_usec()
			frame_intervals.append(now - previous)
			previous = now
		var ended: int = Time.get_ticks_usec()
		var process_after: int = Engine.get_process_frames()
		var drawn_after: int = Engine.get_frames_drawn()
		var original_nodes: Array[Node] = []
		var pending: Array[Node] = [_main]
		while not pending.is_empty():
			var node: Node = pending.pop_back()
			for child: Node in node.get_children():
				pending.append(child)
			if node.get_script() != null and node.is_processing() and node.can_process() and node.has_method("_process"):
				original_nodes.append(node)
		var timings: Array[Dictionary] = []
		for node: Node in original_nodes:
			var total: int = 0
			var maximum: int = 0
			for unused: int in range(8):
				var start: int = Time.get_ticks_usec()
				node.call("_process", 0.0)
				var elapsed: int = Time.get_ticks_usec() - start
				total += elapsed
				maximum = maxi(maximum, elapsed)
			timings.append({"path": str(node.get_path()), "source": str(node.get_script().resource_path), "calls": 8, "total_usec": total, "mean_usec": float(total) / 8.0, "max_usec": maximum})
		frame_intervals.sort()
		timings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["mean_usec"]) > float(b["mean_usec"]))
		_expect(_authority_bytes() == authority_before, "paused natural frame sampling and zero-delta display calls preserve complete authority and RNG")
		_expect(int(_kernel.call("current_tick")) == 1, "real first committed tick remains frozen through display profiling")
		_report["paused_node_process_profile"] = {
			"evidence_class": "ACTUAL_MAIN_PAUSED_DISPLAY_COMPONENT", "zero_pixel_readbacks": true,
			"wall_usec": ended - began, "process_frame_delta": process_after - process_before, "drawn_frame_delta": drawn_after - drawn_before,
			"process_fps": float(process_after - process_before) * 1000000.0 / float(ended - began),
			"drawn_fps": float(drawn_after - drawn_before) * 1000000.0 / float(ended - began),
			"frame_p50_usec": frame_intervals[59], "frame_p95_usec": frame_intervals[113], "frame_max_usec": frame_intervals.back(),
			"draw_calls_last_monitor": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"objects_last_monitor": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			"primitives_last_monitor": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			"node_count": Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "scripted_process_nodes": original_nodes.size(), "process_callbacks": timings,
			"manual_callback_scope": "Eight isolated zero-delta calls to each currently processing scripted display node after the passive real frame cohort; callbacks may nest; draw/deferred costs not included.",
			"performance_acceptance": false, "natural_attack_acceptance": false,
		}
	print("V076_ACTUAL_MAIN_PAUSED_NODE_PROFILE|status=%s" % ("PASS" if _failures.is_empty() else "FAIL"))
	await super._finish()
