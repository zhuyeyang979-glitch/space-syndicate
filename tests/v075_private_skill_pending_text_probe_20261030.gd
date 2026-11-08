# Isolated candidate only: no engine run, no actual player input.
extends SceneTree

const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const Bench := preload("res://scripts/tools/v075/v075_combat_player_surface_bench.gd")
const Adapter := preload("res://scripts/v075/player/v075_combat_projection_adapter.gd")
const KIND := "combat.monster_private_skill.request"

class FakeFlow:
	extends Node
	var sequence := 0
	func issue_intent(kind: String, parameters: Dictionary = {}) -> Dictionary:
		sequence += 1
		return {"intent_id": "intent.synthetic.%03d" % sequence, "intent_kind": kind, "parameters": parameters.duplicate(true)}
	func debug_snapshot() -> Dictionary:
		return {"runtime": {}}
	func planet_map_view_payload(_card: String, _region: String) -> Dictionary:
		return {}

var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures.append(message)

func _run() -> void:
	await _case("sync_success")
	await _case("sync_failure")
	await _case("async")
	print("SPACE_PRIVATE_SKILL_PENDING_TEXT_PROBE|status=%s|passed=%d|total=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks - failures.size(), checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)

func _case(mode: String) -> void:
	var screen := ScreenScene.instantiate() as V075SampleGameScreen
	root.add_child(screen)
	await process_frame
	var flow := FakeFlow.new()
	flow.set_meta("v075_isolated_preview_flow", true)
	root.add_child(flow)
	screen.bind_application_flow(flow, {"ruleset_id": "v0.7.5", "viewer_player_id": "player.local"}, {"combat": {"private_skill_intent_kind": KIND}})
	var authority := Bench.make_authority_snapshot()
	var projection := Adapter.new().project_for_viewer(authority, "player.local")
	screen.apply_snapshot({"ruleset_id": "v0.7.5", "phase": "batch_active", "match_started": false, "combat_player_projection": projection})
	screen.apply_combat_projection(projection, "monster.tech.local.01")
	await process_frame
	var status := screen.get_node("%Status") as Label
	var observed := {"count": 0, "after_receipt": "", "last_id": ""}
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void:
		observed["count"] = int(observed["count"]) + 1
		observed["last_id"] = str(intent.get("intent_id", ""))
		if mode != "async":
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": str(intent.get("intent_id", "")), "intent_kind": KIND, "accepted": mode == "sync_success", "reason_code": "available_unreserved_assets_insufficient" if mode == "sync_failure" else "private_skill_request_accepted"})
			observed["after_receipt"] = status.text
	)
	var surface := screen.find_child("CombatSurface", true, false) as V075CombatPlayerSurface
	var request := {"source_instance_id": "monster.tech.local.01", "source_generation": 4, "skill_definition_id": "skill.tech.prism.l1", "target_binding": {"target_kind": "monster", "target_id": "monster.tech.local.01", "target_source_generation": 4}, "target_contract": {"target_kind": "self_source"}}
	_expect(surface != null, "combat surface exists")
	if surface != null:
		surface.private_target_selection_requested.emit(request)
		_expect(int(observed["count"]) == 1, "one private intent emitted")
		if mode != "async":
			_expect(not bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", true)), "synchronous matching receipt clears pending")
			_expect(status.text == str(observed["after_receipt"]), "completed status not overwritten after callback")
		else:
			_expect(bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", false)), "asynchronous request stays pending")
			_expect(status.text == "技能请求已提交，等待结果", "only pending request shows waiting")
			var first_id := str(observed["last_id"])
			surface.private_target_selection_requested.emit(request)
			_expect(int(observed["count"]) == 1, "duplicate input while pending emits no new intent")
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": first_id, "intent_kind": KIND, "accepted": false, "reason_code": "available_unreserved_assets_insufficient"})
			_expect(not bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", true)), "asynchronous matching receipt clears pending")
			surface.private_target_selection_requested.emit(request)
			var second_id := str(observed["last_id"])
			_expect(int(observed["count"]) == 2 and first_id != second_id, "new request gets a distinct ID")
			var feedback_sequence_before := int(screen.get("_local_feedback_sequence"))
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": first_id, "intent_kind": KIND, "accepted": false, "reason_code": "available_unreserved_assets_insufficient"})
			_expect(bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", false)) and str(screen.get("_private_pending_id")) == second_id, "old receipt cannot clear newer pending request")
			var action_status := screen.get_node("%ActionStatus") as Label
			_expect(action_status.text.begins_with("当前技能请求处理中｜另一技能结果："), "old result is distinguished from current pending")
			_expect(not action_status.text.contains(first_id) and not action_status.text.contains(second_id) and not action_status.text.contains("available_unreserved_assets_insufficient"), "action text does not expose internal IDs or reason code")
			_expect(int(screen.get("_local_feedback_sequence")) == feedback_sequence_before + 1, "old owner receipt remains in existing local feedback")
			surface.private_target_selection_requested.emit(request)
			_expect(int(observed["count"]) == 2, "duplicate remains blocked after old receipt")
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": second_id, "intent_kind": "other.kind", "accepted": false, "reason_code": "target_invalid"})
			_expect(bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", false)) and str(screen.get("_private_pending_id")) == second_id, "wrong kind cannot clear pending request")
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": second_id, "intent_kind": KIND, "accepted": false, "reason_code": "available_unreserved_assets_insufficient"})
			_expect(not bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", true)), "new matching receipt releases pending")
	screen.queue_free()
	flow.queue_free()
	await process_frame
