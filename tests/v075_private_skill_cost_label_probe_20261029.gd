# Isolated candidate only. Not installed into the project or run.
# The synthetic owner checks presentation; the actual rival projection test
# remains necessary for end-to-end privacy, and emitted signals are not UI input.
extends SceneTree

const DOCK_SCENE := preload("res://scenes/ui/v075/V075MonsterPrivateSkillDock.tscn")

var _failures: Array[String] = []
var _requests: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _skill(identifier: String, costs: Dictionary) -> Dictionary:
	return {
		"skill_definition_id": identifier,
		"display_name": identifier,
		"state": "READY",
		"can_request": true,
		"asset_cost_by_color": costs.duplicate(true),
		"target_contract": {"target_kind": "self"},
		"target_binding": {
			"target_kind": "monster",
			"target_id": "monster.owner",
			"target_source_generation": 1,
		},
	}


func _run() -> void:
	var dock := DOCK_SCENE.instantiate() as Control
	root.add_child(dock)
	await process_frame
	var costs := {
		"life": 1, "energy": 2, "industry": 3,
		"technology": 4, "commerce": 5, "shipping": 6,
	}
	var source := {
		"source_instance_id": "monster.owner",
		"source_generation": 1,
		"owner_player_id": "player.owner",
		"skills": [_skill("mixed", costs), _skill("free", {})],
	}
	dock.connect("private_target_selection_requested", _on_request)
	dock.call("configure", source, true, true)
	var cards := dock.get_node("Margin/Rows/SkillScroll/SkillCards")
	_expect(cards.get_child_count() == 2, "owner must see two test skills")
	if cards.get_child_count() == 2:
		var mixed := cards.get_child(0) as Button
		var free := cards.get_child(1) as Button
		_expect(mixed != null and free != null, "rendered cards must be buttons")
		if mixed != null and free != null:
			var expected := "消耗生命1、能源2、工业3、科技4、商业5、航运6"
			_expect(mixed.tooltip_text.contains(expected), "six localized costs and their order")
			_expect(str(mixed.get_meta("accessibility_label", "")) == mixed.tooltip_text, "accessible label mirrors tooltip")
			_expect((mixed.get_meta("asset_cost_by_color", {}) as Dictionary) == costs, "cost metadata remains unchanged")
			_expect(not mixed.disabled, "valid owner request remains enabled")
			_expect(free.tooltip_text.contains("消耗无；"), "zero cost remains free")
			mixed.pressed.emit()
			_expect(_requests.size() == 1, "component emits one request")
			if _requests.size() == 1:
				_expect(str(_requests[0].get("source_instance_id", "")) == "monster.owner", "request source remains unchanged")
				_expect(str(_requests[0].get("skill_definition_id", "")) == "mixed", "request skill remains unchanged")
				_expect((_requests[0].get("target_binding", {}) as Dictionary) == (source["skills"][0] as Dictionary)["target_binding"], "request target remains unchanged")
	dock.call("configure", source, false, false)
	_expect(not dock.visible and cards.get_child_count() == 0, "non-owner receives no dock cards")
	dock.queue_free()
	await process_frame
	if _failures.is_empty():
		print("SPACE_PRIVATE_SKILL_COST_LABEL_PROBE|PASS")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("SPACE_PRIVATE_SKILL_COST_LABEL_PROBE|FAIL|count=%d" % _failures.size())
		quit(1)


func _on_request(request: Dictionary) -> void:
	_requests.append(request.duplicate(true))
