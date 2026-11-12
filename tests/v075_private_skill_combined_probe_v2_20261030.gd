# Owner-guard combined candidate; not yet run in Godot, no actual player input.
extends SceneTree

const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const Bench := preload("res://scripts/tools/v075/v075_combat_player_surface_bench.gd")
const Adapter := preload("res://scripts/v075/player/v075_combat_projection_adapter.gd")
const Feedback := preload("res://scripts/ui/v076/v076_player_action_feedback.gd")
const KIND := "combat.monster_private_skill.request"
const REASON := "available_unreserved_assets_insufficient"
const SKILL_FAILURE := "可用资产不足，已预留的资产不能重复使用。"
const CARD_FAILURE := "可用资产不足（已预留的资产不能重复使用），请选择其他卡牌。"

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
	_expect(Feedback.text_for_reason(REASON, false, KIND) == SKILL_FAILURE, "private skill uses appropriate failure text")
	_expect(Feedback.text_for_reason(REASON, false, "card.queue") == CARD_FAILURE, "ordinary card failure text remains unchanged")
	_expect(Feedback.text_for_reason(REASON, false, "unrelated.intent") == CARD_FAILURE, "other intents retain generic text")
	_expect(Feedback.text_for_reason(REASON, true, KIND) == "操作已受理。", "accepted result remains accepted")
	_expect(Feedback.text_for_reason("private_skill_request_accepted", true, "") == "操作已受理。",
		"generic feedback does not adopt owner-private skill wording")
	_expect(Feedback.text_for_reason("private_skill_has_no_legal_target", false, KIND) == "该技能目前没有合法目标。", "different rejection remains unchanged")
	await _case("sync_success")
	await _case("sync_failure")
	await _case("async_success")
	await _case("async_failure")
	print("SPACE_PRIVATE_SKILL_COMBINED_PROBE_V2|status=%s|passed=%d|total=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks - failures.size(), checks, JSON.stringify(failures)])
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
	var action_status := screen.get_node("%ActionStatus") as Label
	var observed := {"count": 0, "after_receipt": "", "last_id": ""}
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void:
		observed["count"] = int(observed["count"]) + 1
		observed["last_id"] = str(intent.get("intent_id", ""))
		if mode.begins_with("sync_"):
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": str(intent.get("intent_id", "")), "intent_kind": KIND, "accepted": mode == "sync_success", "reason_code": "available_unreserved_assets_insufficient" if mode == "sync_failure" else "private_skill_request_accepted"})
			observed["after_receipt"] = status.text
	)
	var surface := screen.find_child("CombatSurface", true, false) as V075CombatPlayerSurface
	var request := {"source_instance_id": "monster.tech.local.01", "source_generation": 4, "skill_definition_id": "skill.tech.prism.l1", "target_binding": {"target_kind": "monster", "target_id": "monster.tech.local.01", "target_source_generation": 4}, "target_contract": {"target_kind": "self_source"}}
	_expect(surface != null, "combat surface exists")
	if surface != null:
		surface.private_target_selection_requested.emit(request)
		_expect(int(observed["count"]) == 1, "one private intent emitted")
		if mode.begins_with("sync_"):
			_expect(not bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", true)), "synchronous matching receipt clears pending")
			_expect(status.text == str(observed["after_receipt"]), "completed status not overwritten after callback")
			var expected_sync := "技能请求已接受。" if mode == "sync_success" else SKILL_FAILURE
			_expect(status.text == expected_sync and not status.text.contains("技能请求已提交，等待结果"), "synchronous completion shows actual player feedback, not pending")
			_expect(action_status.text == expected_sync, "synchronous owner action status matches its receipt")
		else:
			_expect(bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", false)), "asynchronous request stays pending")
			_expect(status.text == "技能请求已提交，等待结果", "only pending request shows waiting")
			var first_id := str(observed["last_id"])
			surface.private_target_selection_requested.emit(request)
			_expect(int(observed["count"]) == 1, "duplicate input while pending emits no new intent")
			var first_accepted := mode == "async_success"
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": first_id, "intent_kind": KIND, "accepted": first_accepted, "reason_code": "private_skill_request_accepted" if first_accepted else "available_unreserved_assets_insufficient"})
			_expect(not bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", true)), "asynchronous matching receipt clears pending")
			var expected_async := "技能请求已接受。" if first_accepted else SKILL_FAILURE
			_expect(status.text == expected_async and not status.text.contains("技能请求已提交，等待结果"), "asynchronous completion shows actual player feedback, not pending")
			_expect(action_status.text == expected_async, "asynchronous owner action status matches its receipt")
			surface.private_target_selection_requested.emit(request)
			var second_id := str(observed["last_id"])
			_expect(int(observed["count"]) == 2 and first_id != second_id, "new request gets a distinct ID")
			var guard_sequence := int(screen.get("_local_feedback_sequence"))
			var guard_feed := JSON.stringify(screen.get("_local_public_feedback"))
			var rendered_feed := screen.get_node("%PublicActionFeed") as RichTextLabel
			var guard_rendered := rendered_feed.text
			var guard_status := status.text
			var guard_action := action_status.text
			var foreign_marker := "FOREIGN_PRIVATE_SENTINEL_84292"
			# Adversarial component inputs exercise a misrouted foreign owner and
			# malformed empty-owner cases; they are not produced as real results.
			for bad in [
				{"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.ai.1", "intent_id": second_id, "intent_kind": KIND, "accepted": false, "reason_code": REASON, "source_instance_id": foreign_marker},
				{"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "", "intent_id": first_id, "intent_kind": KIND, "accepted": false, "reason_code": REASON, "source_instance_id": foreign_marker},
				{"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "", "intent_id": "", "intent_kind": KIND, "accepted": false, "reason_code": REASON, "source_instance_id": foreign_marker},
				{"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "", "intent_id": second_id, "intent_kind": KIND, "accepted": true, "reason_code": REASON, "source_instance_id": foreign_marker},
				{"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "", "intent_id": second_id, "intent_kind": "other.kind", "accepted": false, "reason_code": REASON, "source_instance_id": foreign_marker},
				{"schema": "other.schema", "receipt_scope": "owner_private", "owner_player_id": "", "intent_id": second_id, "intent_kind": KIND, "accepted": false, "reason_code": REASON, "source_instance_id": foreign_marker},
			]:
				screen.apply_owner_private_receipt(bad)
				_expect(bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", false)) and str(screen.get("_private_pending_id")) == second_id, "foreign or unmatched empty owner cannot clear pending")
				_expect(status.text == guard_status and action_status.text == guard_action, "foreign or unmatched empty owner cannot change status")
				_expect(int(screen.get("_local_feedback_sequence")) == guard_sequence and JSON.stringify(screen.get("_local_public_feedback")) == guard_feed, "foreign or unmatched empty owner adds no local feed")
				_expect(rendered_feed.text == guard_rendered and not rendered_feed.text.contains(foreign_marker), "foreign receipt leaves rendered public feed unchanged")
				_expect(not status.text.contains(foreign_marker) and not action_status.text.contains(foreign_marker) and not JSON.stringify(screen.get("_local_public_feedback")).contains(foreign_marker), "foreign private marker does not enter visible feedback")
			var feedback_sequence_before := int(screen.get("_local_feedback_sequence"))
			var old_receipt := {"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": first_id, "intent_kind": KIND, "accepted": first_accepted, "reason_code": "private_skill_request_accepted" if first_accepted else REASON}
			var old_receipt_before := old_receipt.duplicate(true)
			screen.apply_owner_private_receipt(old_receipt)
			_expect(old_receipt == old_receipt_before, "old receipt and authority reason remain unchanged")
			_expect(bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", false)) and str(screen.get("_private_pending_id")) == second_id, "old receipt cannot clear newer pending request")
			_expect(status.text == "技能请求已提交，等待结果", "old receipt cannot overwrite newer combat pending status")
			_expect(action_status.text == "当前技能请求处理中｜另一技能结果：" + expected_async, "old result is distinguished from current pending with correct text")
			_expect(not action_status.text.contains(first_id) and not action_status.text.contains(second_id) and not action_status.text.contains("available_unreserved_assets_insufficient"), "action text does not expose internal IDs or reason code")
			_expect(int(screen.get("_local_feedback_sequence")) == feedback_sequence_before + 1, "old owner receipt remains in existing local feedback")
			var feed_text := JSON.stringify(screen.get("_local_public_feedback"))
			_expect(not feed_text.contains(first_id) and not feed_text.contains(second_id) and not feed_text.contains(REASON) and not feed_text.contains(SKILL_FAILURE), "local public feedback excludes receipt IDs and private failure details")
			surface.private_target_selection_requested.emit(request)
			_expect(int(observed["count"]) == 2, "duplicate remains blocked after old receipt")
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": second_id, "intent_kind": "other.kind", "accepted": false, "reason_code": "target_invalid"})
			_expect(bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", false)) and str(screen.get("_private_pending_id")) == second_id, "wrong kind cannot clear pending request")
			_expect(status.text == "技能请求已提交，等待结果", "wrong kind cannot overwrite newer combat pending status")
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": second_id, "intent_kind": KIND, "accepted": false, "reason_code": "available_unreserved_assets_insufficient"})
			_expect(not bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", true)), "new matching receipt releases pending")
			_expect(status.text == SKILL_FAILURE, "new matching failure replaces combat pending status")
			_expect(action_status.text == SKILL_FAILURE, "new matching failure replaces owner action status")
			surface.private_target_selection_requested.emit(request)
			var third_id := str(observed["last_id"])
			_expect(int(observed["count"]) == 3 and third_id != second_id, "third request receives a fresh ID")
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "", "intent_id": third_id, "intent_kind": KIND, "accepted": false, "reason_code": "v075_runtime_composition_not_ready"})
			_expect(not bool(screen.combat_debug_snapshot().get("private_skill_submission_pending", true)), "matching empty-owner early rejection releases pending")
			_expect(status.text == "对局尚未准备完成，请稍候。" and action_status.text == status.text, "matching empty-owner rejection remains visible")
			var idle_sequence := int(screen.get("_local_feedback_sequence"))
			screen.apply_owner_private_receipt({"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "", "intent_id": third_id, "intent_kind": KIND, "accepted": false, "reason_code": REASON})
			_expect(int(screen.get("_local_feedback_sequence")) == idle_sequence and status.text == "对局尚未准备完成，请稍候。", "empty owner without a current request is ignored")
	screen.queue_free()
	flow.queue_free()
	await process_frame
