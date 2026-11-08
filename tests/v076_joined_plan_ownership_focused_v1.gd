extends "res://tests/v076_facility_damage_plan_worker_test.gd"

# Real dedicated Thread/native Plan component qualification; no gameplay/FPS claim.
const OWNED_PLAN_MARKER := "V076_JOINED_PLAN_OWNERSHIP_FOCUSED_V1"
const OWNED_PLAN_SOURCES := {
	"res://scripts/presentation/v076_facility_damage_plan_worker_job.gd": "84ABCC5C341D79F6681E4A5EFED6C90EA560F71D55774DFE6DACC7C53EB6EDD2",
	"res://scripts/presentation/v076_facility_damage_plan.gd": "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816",
	"res://scripts/presentation/v076_frozen_native_read_context.gd": "06230B18B4328368229ADB8E1542A9C13F4A01B84A4A7E67E4F858E8F58201A5",
	"res://scripts/v074/facility/v074_facility_runtime_core.gd": "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F",
	"res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd": "8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285",
	"res://scripts/v075/combat/facility_combat_damage_intent_v1.gd": "FA8778EF542C8422E01C37C576505652862A01E170A7D031A98CD35F4570F83B",
	"res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd": "053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A",
	"res://scripts/v075/runtime/v075_public_action_batch_core.gd": "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994",
	"res://tests/v076_facility_damage_plan_worker_test.gd": "F03E9653827D771C027ADBE69F692FCD43A55A1069585BA22B6932BF3DF88767",
}
var _owned_cases: Array[Dictionary] = []

func _run() -> void:
	for path: String in OWNED_PLAN_SOURCES:
		_expect(FileAccess.get_sha256(path).to_upper() == OWNED_PLAN_SOURCES[path], "exact source binding: " + path)
	if not _failures.is_empty():
		_finish()
		return
	var context: Dictionary = PublicCore.capture_read_context()
	var initial: Dictionary = _fixture()
	_expect(not context.is_empty() and not initial.is_empty(), "actual native catalog and Public fixture available")
	if context.is_empty() or initial.is_empty():
		_finish()
		return
	var intents: Array = [_intent("factory", 1, "ownership.factory"), _intent("market", 2, "ownership.market"), _intent("warehouse", 3, "ownership.warehouse")]
	var input: Dictionary = _input(initial, intents, {}, {}, {}, context)
	var input_before: PackedByteArray = var_to_bytes(input)
	var expected: Dictionary = Plan.build(input)
	_expect(not expected.is_empty() and bool((expected.get("result", {}) as Dictionary).get("accepted", false)), "complete native three-target plan accepted")
	var lease: Dictionary = Frozen.detached_read_only({"session_sequence": 1, "kernel_tick": 42, "case": "owned_once"})
	for kind: String in ["valid", "cancel_before_finish", "cancel_after_finish", "wrong_lease", "changed_context", "tampered_input_witness", "tampered_output_witness", "shutdown_before_take"]:
		var job: RefCounted = Job.new()
		var begun: Dictionary = job.call("begin", input, lease) as Dictionary
		_expect(bool(begun.get("accepted", false)), kind + ": real worker started")
		_expect((job.call("take_finished_plan") as Dictionary).is_empty(), kind + ": output unavailable before join")
		_expect((job.get("_finished_plan") as Dictionary).is_empty(), kind + ": no cached plan before complete validation")
		if not bool(begun.get("accepted", false)):
			job.call("close_for_shutdown")
			continue
		if kind == "cancel_before_finish":
			_expect(bool(job.call("cancel")), kind + ": cancellation succeeds while untaken")
		var deadline: int = Time.get_ticks_msec() + 30000
		while not bool(job.call("is_completed")) and Time.get_ticks_msec() < deadline:
			await process_frame
		_expect(bool(job.call("is_completed")), kind + ": real worker completed within component deadline")
		var passed_lease: Dictionary = lease
		var passed_context: Dictionary = context
		if kind == "wrong_lease":
			passed_lease = Frozen.detached_read_only({"session_sequence": 2, "kernel_tick": 42, "case": "owned_once"})
		elif kind == "changed_context":
			var changed: Dictionary = context.duplicate(true)
			changed["context_id"] = "invalid.context"
			passed_context = Frozen.detached_read_only(changed)
		elif kind == "tampered_input_witness":
			var broken_input: PackedByteArray = (job.get("_input_witness") as PackedByteArray).duplicate()
			_expect(not broken_input.is_empty(), kind + ": original packet exists")
			if not broken_input.is_empty():
				broken_input[0] = int(broken_input[0]) ^ 1
				job.set("_input_witness", broken_input)
		var finished: Dictionary = job.call("finish", passed_lease, passed_context) as Dictionary
		var should_accept: bool = kind in ["valid", "cancel_after_finish", "tampered_output_witness", "shutdown_before_take"]
		_expect(bool(finished.get("accepted", false)) == should_accept and not bool(finished.get("pending", true)), kind + ": finish preserves complete native validation outcome")
		if should_accept:
			var cached: Dictionary = job.get("_finished_plan") as Dictionary
			_expect(not cached.is_empty() and Frozen.is_frozen_data(cached), kind + ": cached plan is recursively read only")
			_expect(var_to_bytes(cached) == var_to_bytes(expected), kind + ": cached native state/receipts/order/counters equal complete producer")
		else:
			_expect((job.get("_finished_plan") as Dictionary).is_empty(), kind + ": failed finish leaves no claimable cache")
			_expect(not bool(finished.get("fallback_required", true)), kind + ": stale/cancelled/proof failure discarded without unsafe fallback")
		if kind == "cancel_after_finish":
			_expect(bool(job.call("cancel")), kind + ": joined but untaken cancellation succeeds")
			_expect((job.get("_finished_plan") as Dictionary).is_empty(), kind + ": cancellation drops cache immediately")
		elif kind == "tampered_output_witness":
			var broken_output: PackedByteArray = (job.get("_output_packet") as PackedByteArray).duplicate()
			_expect(not broken_output.is_empty(), kind + ": joined original output packet exists")
			if not broken_output.is_empty():
				broken_output[0] = int(broken_output[0]) ^ 1
				job.set("_output_packet", broken_output)
		elif kind == "shutdown_before_take":
			_expect(bool(job.call("close_for_shutdown")), kind + ": joined job shutdown succeeds")
		var taken: Dictionary = job.call("take_finished_plan") as Dictionary
		_expect(not taken.is_empty() if kind == "valid" else taken.is_empty(), kind + ": only fresh witnessed uncancelled output can be taken")
		if kind == "valid":
			_expect(Frozen.is_frozen_data(taken), "valid: transferred plan remains recursively read only")
			_expect(var_to_bytes(taken) == var_to_bytes(expected), "valid: taken native state/receipts/order/counters equal producer")
			_expect((job.get("_finished_plan") as Dictionary).is_empty(), "valid: one take clears internal cache reference")
			_expect(not bool(job.call("cancel")), "valid: original taken cancellation return remains false")
		_expect((job.call("take_finished_plan") as Dictionary).is_empty(), kind + ": second take never exposes output")
		_expect(var_to_bytes(input) == input_before, kind + ": no authority input or native source mutation")
		_expect(bool(job.call("close_for_shutdown")), kind + ": final abort/shutdown cleanup succeeds")
		_expect((job.get("_finished_plan") as Dictionary).is_empty() and (job.get("_output_packet") as PackedByteArray).is_empty() and (job.get("_output_witness") as PackedByteArray).is_empty(), kind + ": abort cleanup drops all joined output/cache storage")
		_owned_cases.append({"case": kind, "finish_accepted": finished.get("accepted", false), "take_accepted": not taken.is_empty()})
	_finish()

func _finish() -> void:
	var report: Dictionary = {"status": "PASS_COMPONENT_ONLY" if _failures.is_empty() else "FAIL", "checks": _checks, "passed": _checks - _failures.size(), "failures": _failures, "cases": _owned_cases, "source_bindings": OWNED_PLAN_SOURCES, "real_thread": true, "native_plan": true, "natural_gameplay": false, "visual_green": false, "production_green": false}
	var destination: String = OS.get_environment("V076_JOINED_PLAN_OWNERSHIP_REPORT")
	if not destination.is_empty():
		var file: FileAccess = FileAccess.open(destination, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
	print("%s|status=%s|passed=%d|total=%d|failures=%s" % [OWNED_PLAN_MARKER, report["status"], report["passed"], report["checks"], JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
