extends SceneTree

const TARGET_PATH := "res://tests/rail_ablation_classname_control.gd"
const PROBE_ID := "rail_ablation_classname_control_load_only"

var _target_weak: WeakRef
var _loaded_path := ""
var _loaded_class := ""
var _load_ok := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var target: Resource = load(TARGET_PATH)
	if target != null:
		_loaded_path = target.resource_path
		_loaded_class = target.get_class()
		_load_ok = target is Script and _loaded_path == TARGET_PATH
		_target_weak = weakref(target)
	# Drop this function's reference; do not instantiate or change the resource.
	target = null
	call_deferred("_report_and_exit")


func _report_and_exit() -> void:
	var target_alive := _target_weak != null and _target_weak.get_ref() != null
	print("SPACE_DEPENDENCY_LOAD_PROBE|" + JSON.stringify({
		"probe_id": PROBE_ID,
		"requested_path": TARGET_PATH,
		"loaded_path": _loaded_path,
		"loaded_class": _loaded_class,
		"load_ok": _load_ok,
		"target_weak_alive_after_return": target_alive,
		"weak_state_is_leak_verdict": false,
		"fixture_only": true,
	}))
	quit(0 if _load_ok else 1)
