extends "res://tests/v076_native_registration_reuse_pair_test.gd"

const LOCAL_FLAG := "V076_NATIVE_PREPARE_LOCAL_READS"
const FULL_HASH_FLAG := "V076_NATIVE_PREPARE_LOCAL_FULL_HASH"

func _run() -> void:
	var prior := OS.get_environment(LOCAL_FLAG)
	var prior_full := OS.get_environment(FULL_HASH_FLAG)
	OS.set_environment(FLAG, "0")
	var comparisons: Array[Dictionary] = []
	for kind: String in ["normal_card", "commodity_card"]:
		var original := _new_owner()
		var candidate := _new_owner()
		var offer := _offer(original, kind)
		_expect(not offer.is_empty(), "real current offered " + kind)
		if offer.is_empty():
			continue
		var a: RefCounted = original.get("_track_core")
		var b: RefCounted = candidate.get("_track_core")
		var ia := _intent(original, offer, kind)
		var ib := _intent(candidate, offer, kind)
		_expect(var_to_bytes(ia) == var_to_bytes(ib), "same full typed intent " + kind)
		_expect(bool(b.call("_v076_prepare_local_reads_safe", ib)), "current native fresh qualification " + kind)
		var original_usec := 0
		var candidate_usec := 0
		var before := _authority(original)
		_expect(Track.fingerprint(a.get("_state")) == JSON.stringify(a.get("_state"), "", true).sha256_text().to_lower(), "whole actual genesis state direct hash identical")
		var counters: Dictionary = b.get("_acquisition_operation_performance")
		var guard_row: Dictionary = counters["track_acquire_prepare_local_guard"]
		counters.erase("track_acquire_prepare_local_guard")
		_expect(not bool(b.call("_v076_prepare_local_reads_safe", ib)), "missing diagnostic key never qualified")
		counters["track_acquire_prepare_local_guard"] = guard_row
		guard_row.make_read_only()
		_expect(not bool(b.call("_v076_prepare_local_reads_safe", ib)), "readonly diagnostic row never qualified")
		counters["track_acquire_prepare_local_guard"] = guard_row.duplicate()
		for attempt: int in range(3):
			OS.set_environment(LOCAL_FLAG, "0")
			OS.set_environment(FULL_HASH_FLAG, "0")
			var started := Time.get_ticks_usec()
			var expected: Dictionary = a.call("_v076_prepare_visible_acquisition_body", ia, {})
			original_usec += Time.get_ticks_usec() - started
			OS.set_environment(LOCAL_FLAG, "1")
			OS.set_environment(FULL_HASH_FLAG, "1")
			started = Time.get_ticks_usec()
			var actual: Dictionary = b.call("_v076_prepare_visible_acquisition_body", ib, {})
			candidate_usec += Time.get_ticks_usec() - started
			_expect(bool(expected.get("accepted", false)), "original legitimate prepare " + kind)
			_expect(var_to_bytes(actual) == var_to_bytes(expected), "full typed proposal/result parity " + kind)
			_expect(_authority(original) == before and _authority(candidate) == before, "prepare authority and all eight participants unchanged " + kind)
		_expect(int(b.call("acquisition_operation_performance_snapshot")["track_acquire_prepare_local_reads"]["count"]) == 3, "actual candidate local reads three " + kind)
		var saved: String = (b.get_script() as Script).source_code
		(b.get_script() as Script).source_code = saved + "\n# isolated actual program source fault\n"
		_expect(not bool(b.call("_v076_prepare_local_reads_safe", ib)), "program fault uses old complete reads")
		(b.get_script() as Script).source_code = saved
		var registry: Script = Track.V075CardDefinitions
		saved = registry.source_code
		registry.source_code = saved + "\n# isolated registry source fault\n"
		_expect(not bool(b.call("_v076_prepare_local_reads_safe", ib)), "registry source fault uses old complete reads")
		registry.source_code = saved
		var state: Dictionary = b.get("_state")
		state["diagnostic_alias"] = (b.get("_acquisition_operation_performance") as Dictionary)["track_acquire_prepare_live_source"]
		_expect(not bool(b.call("_v076_prepare_local_reads_safe", ib)), "actual timing row alias excluded before callbacks")
		state.erase("diagnostic_alias")
		var budget := PackedInt32Array([8])
		var objects: Array[Object] = []
		_expect(not Track._v076_prepare_local_data(objects, budget, false, false), "empty typed Object rejected")
		var editable: Array = [1]
		_expect(not Track._v076_prepare_local_data(editable, PackedInt32Array([8]), true, false), "mutable policy rejected")
		_expect(not Track._v076_prepare_local_data({"total_usec": 1}, PackedInt32Array([8]), false, true), "conservative authority diagnostic key fallback")
		OS.set_environment(LOCAL_FLAG, "0")
		OS.set_environment(FULL_HASH_FLAG, "0")
		var expected_buy: Dictionary = original.call("acquire_track_item", offer["actor"], offer["source"])
		OS.set_environment(LOCAL_FLAG, "1")
		OS.set_environment(FULL_HASH_FLAG, "1")
		var actual_buy: Dictionary = candidate.call("acquire_track_item", offer["actor"], offer["source"])
		_expect(bool(expected_buy.get("accepted", false)), "actual complete acquisition succeeds " + kind)
		_expect(var_to_bytes(expected_buy) == var_to_bytes(actual_buy), "full receipt exactly equal " + kind)
		_expect(_authority(original) == _authority(candidate), "all authority, fees, inventory, journals and router sequences exact " + kind)
		_expect(Track.fingerprint(b.get("_state")) == JSON.stringify(b.get("_state"), "", true).sha256_text().to_lower(), "whole actual post-purchase state direct hash identical")
		comparisons.append({"kind": kind, "iterations": 3, "original_usec": original_usec, "candidate_usec": candidate_usec})
	for owner: Node in _owners:
		owner.queue_free()
	OS.set_environment(LOCAL_FLAG, prior)
	OS.set_environment(FULL_HASH_FLAG, prior_full)
	var report := {"status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures, "comparisons": comparisons, "scope": "native typed component; natural frames separate", "natural_gameplay": false, "fluidity_acceptance": false}
	var evidence := OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT")
	_expect(not evidence.is_empty(), "managed evidence root")
	if not evidence.is_empty():
		var file := FileAccess.open(evidence.path_join("native-prepare-local-reads-pair.json"), FileAccess.WRITE)
		_expect(file != null, "report open")
		if file != null:
			report["checks"] = _checks
			file.store_string(JSON.stringify(report, "\t", true))
	print("V076_NATIVE_PREPARE_LOCAL_READS_PAIR|status=%s|checks=%d|failures=%s" % [report["status"], _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
