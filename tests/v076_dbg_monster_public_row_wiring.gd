extends SceneTree

# Isolated presentation wiring; no RuntimeOwner, Kernel, Flow, rule command,
# live state/resource injection, or natural-game/FPS acceptance. The literal
# below replays the captured actual288 native binding, with integer types kept.
const Classifier := preload("res://scripts/presentation/v076_public_dbg_monster_arrangement.gd")
const Tail := preload("res://scripts/presentation/v076_player_snapshot_tail.gd")
const OwnerScript := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Definitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const CARD_ID := "dbg.player.local.000013"
const ACTION_ID := "action.batch.match.v075.sample.900626424.1.0007.player.local.000220"
const TOKEN := "public.card.11732f4d002cf1ea3176"
const BINDING := {
	"action_domain": "monster", "action_id": ACTION_ID, "actor_id": "player.local",
	"authority_zone": "committed_escrow", "card_instance_id": CARD_ID,
	"card_definition_id": "monster.mirror_hunter.life.rank_1", "target_region_id": "region.004",
	"card_action_binding": {
		"authoritative_zone": "committed_escrow", "authority_domain_id": "v07.personal_dbg",
		"authority_lineage_fingerprint": "6f41762ebcc645e7e73151e89167ce8cc8e68ee58a9bdb3645976f5f9f9b50aa",
		"binding_fingerprint": "16471fa10bd45bb36faf58cd1f396a0f9d7c38179e00b1c7ce0230ad7f9496dc",
		"card_definition_id": "monster.mirror_hunter.life.rank_1", "card_instance_id": CARD_ID,
		"expected_action_lifecycle": "v075.combat.queue_resolve_personal_discard",
		"immutable_identity_fingerprint": "884dddf4b653080537605fb53aed98cea7cd828aee6f83b71391575c0b75d075",
		"lifecycle_evidence_fingerprint": "7f8d410549ea2e27ce070fd508307859342a283718876dd1d83829bba470c740",
		"owner_player_id": "player.local", "schema_id": "v07.personal_dbg.authoritative_card_action_binding.v1",
		"schema_version": 1, "zone_revision": 7,
	},
}
const SOURCES := {
	"res://scripts/presentation/v076_public_dbg_monster_arrangement.gd": "61ABD97CE3303B05D42E829EC549A3684BF073EBBD66DB4A173A4ACC40B9DCF4",
	"res://scripts/presentation/v076_player_snapshot_tail.gd": "2D4EA044CA14BC1D3DE0907F309753856ABCCC38ACBEF5D3EA65EA8EDC18B288",
	"res://scripts/v075_runtime/v075_runtime_owner.gd": "A46C8780B979E2645CF0C017C31D53FF16A05B764A3A28CFA2A14598D082BC16",
	"res://scripts/ui/v075/v075_sample_game_screen.gd": "0780F4C68EE9E836F0919D5E9DCA0012824AAEA9EF6A4B72ACBCCC6A326D7B18",
	"res://scripts/ui/v075/v075_public_action_arrangement.gd": "B2443D66ED9FB971A1A1149CC779BD02756ED22C1159A56F010D6AB0C3DD37AE",
}
var _checks: int = 0
var _failures: Array[String] = []
var _started: Array = []
var _finished: Array = []
var _projection_trace: Array = []
var _report: Dictionary = {"scope": "ISOLATED_PRESENTATION_WIRING", "natural_game": false, "FPS_acceptance": false}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	for path: String in SOURCES:
		_expect(FileAccess.get_file_as_string(path).sha256_text().to_upper() == SOURCES[path], "source bound: " + path)
	_expect("public.card.%s" % ACTION_ID.sha256_text().left(20) == TOKEN, "exact accepted-action source token")
	_expect(Classifier.allows(BINDING), "actual ordinary DBG Monster source admitted")
	_expect(Classifier.queued([BINDING]), "actual queued ordinary source recognized")
	var locked: Dictionary = BINDING.duplicate(true)
	locked["source_card_instance_id"] = locked["card_instance_id"]
	locked["source_card_definition_id"] = locked["card_definition_id"]
	locked.erase("card_instance_id")
	locked.erase("card_definition_id")
	locked.erase("authority_zone")
	_expect(Classifier.allows(locked, true), "frozen native action source fields admitted")
	for change: Array in [["schema_id", "bound.skill"], ["schema_version", 1.0], ["schema_version", 2], ["zone_revision", 7.0], ["zone_revision", 0], ["authoritative_zone", "hand"], ["authority_domain_id", "private.skill"], ["expected_action_lifecycle", "private.direct"], ["owner_player_id", "player.other"], ["card_instance_id", "other.card"], ["card_definition_id", "other.definition"]]:
		var bad: Dictionary = BINDING.duplicate(true)
		bad["card_action_binding"][change[0]] = change[1]
		_expect(not Classifier.allows(bad) and not Classifier.queued([bad]), "native source negative: " + str(change[0]) + "/" + str(change[1]))
	for change: Array in [["action_domain", "military"], ["action_domain", "direct_attack"], ["private_direct_action", true], ["authority_zone", "hand"], ["actor_id", "player.other"], ["card_instance_id", "other.card"], ["card_definition_id", "other.definition"], ["card_action_binding", {}]]:
		var bad: Dictionary = BINDING.duplicate(true)
		bad[change[0]] = change[1]
		_expect(not Classifier.allows(bad), "outer source negative: " + str(change[0]))
		_expect(_rows(bad, "player.local").is_empty(), "negative has no public card row: " + str(change[0]))
	var own_rows: Array = _rows(BINDING, "player.local")
	var rival_rows: Array = _rows(BINDING, "player.other")
	_expect(own_rows.size() == 1 and rival_rows.size() == 1, "one native source yields one viewer-scoped row each")
	if own_rows.size() != 1 or rival_rows.size() != 1:
		_finish()
		return
	var own: Dictionary = own_rows[0] as Dictionary
	var rival: Dictionary = rival_rows[0] as Dictionary
	# A detached, never-in-tree projection receiver uses captured fixture input.
	# It owns no running match, children, Tick, Flow, resources, or command stream.
	var owner: Node = OwnerScript.new() as Node
	var players: Array[String] = ["player.local", "player.other"]
	owner.set("_phase", "submission")
	owner.set("_player_ids", players)
	owner.set("_queued_by_player", {"player.local": [BINDING.duplicate(true)]})
	var owner_own: Dictionary = owner.call("_v075_public_action_arrangement_projection", "player.local") as Dictionary
	var owner_rival: Dictionary = owner.call("_v075_public_action_arrangement_projection", "player.other") as Dictionary
	_expect((owner_own.get("entries", []) as Array) == own_rows and (owner_rival.get("entries", []) as Array) == rival_rows, "detached actual Owner and frozen Tail exact viewer rows agree")
	_expect(int(owner_own.get("private_direct_action_entry_count", -1)) == 0 and int(owner_rival.get("private_direct_action_entry_count", -1)) == 0, "Owner ordinary-card privateDirect counts agree")
	owner.free()
	_expect(own.get("card_instance_id") == CARD_ID and own.get("card_definition_id") == BINDING["card_definition_id"] and own.get("presentation_correlation_id") == TOKEN, "own row retains exact card/definition/token")
	_expect(own.get("card_face_mode") == "face" and own.get("viewer_owned") == true and Classifier.row(own), "own ordinary card public face contract")
	_expect(rival.get("card_face_mode") == "back" and rival.get("viewer_owned") == false and Classifier.row(rival), "rival ordinary card anonymous back contract")
	for field: String in ["actor_id", "owner_player_id", "card_instance_id", "card_definition_id", "card_action_binding", "target_binding", "target_region_id", "prebound_monster_action"]:
		_expect(not rival.has(field), "rival row omits private field: " + field)
	_expect(Tail._v075_private_direct_action_entry_count(own_rows) == 0 and Tail._v075_private_direct_action_entry_count(rival_rows) == 0, "ordinary row not mislabeled privateDirect")
	var marked_private: Dictionary = own.duplicate(true)
	marked_private["private_direct_action"] = true
	_expect(Tail._v075_private_direct_action_entry_count([marked_private]) == 1, "private flag still counted fail closed")
	_report["own_projection"] = own
	_report["rival_projection"] = rival
	root.size = Vector2i(1600, 1000)
	root.content_scale_size = root.size
	var screen: Control = ScreenScene.instantiate() as Control
	root.add_child(screen)
	screen.show()
	await _frames(6)
	var arrangement: Control = screen.get("_central_public_action_arrangement") as Control
	_expect(is_instance_valid(arrangement), "actual Screen owns actual arrangement")
	if not is_instance_valid(arrangement):
		screen.queue_free()
		await _frames(2)
		_finish()
		return
	arrangement.connect("card_transition_started", Callable(self, "_on_started"))
	arrangement.connect("card_transition_finished", Callable(self, "_on_finished"))
	var source_rect := Rect2(30.0, 650.0, 122.0, 164.0)
	arrangement.call("register_card_source_transition", CARD_ID, {}, source_rect, "public.card.wrong.token")
	_apply(arrangement, own_rows, 1)
	await _frames(3)
	var wrong: Dictionary = arrangement.call("presentation_drain_snapshot") as Dictionary
	_expect(_started.is_empty() and int(wrong.get("pending_source_transition_count", 0)) == 1, "wrong token stays pending without synthetic finish")
	_expect(not bool((screen.call("_final_settlement_theater_snapshot") as Dictionary).get("drained", true)), "wrong token blocks unchanged final drain gate")
	# This is the existing second UI source registration, not a pending clear or
	# a rule receipt injection. Production Screen/Director receive real signals.
	arrangement.call("register_card_source_transition", CARD_ID, {}, source_rect, TOKEN)
	_apply(arrangement, own_rows, 2)
	var deadline: int = Time.get_ticks_msec() + 8000
	while _started.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(_started.size() == 1 and _finished.is_empty(), "one real move starts before it finishes")
	_report["active_theater"] = screen.call("_final_settlement_theater_snapshot")
	_expect(not bool((_report["active_theater"] as Dictionary).get("drained", true)), "active real Tween blocks unchanged final drain gate")
	_apply(arrangement, own_rows, 3)
	_apply(arrangement, own_rows, 4)
	while _finished.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	await _frames(2)
	_expect(_started.size() == 1 and _finished.size() == 1, "repeat projection retains exact-once real Tween completion")
	if not _started.is_empty() and not _finished.is_empty():
		_expect(int(_finished[0]["msec"]) - int(_started[0]["msec"]) >= 300, "real 0.34-second transition runs, no direct finish")
		_expect(_started[0]["token"] == TOKEN and _finished[0]["token"] == TOKEN, "start and finish bind exact actual source token")
	arrangement.call("register_card_source_transition", CARD_ID, {}, source_rect, TOKEN)
	_apply(arrangement, own_rows, 5)
	await _frames(2)
	var drain: Dictionary = arrangement.call("presentation_drain_snapshot") as Dictionary
	var bridge: Dictionary = screen.call("card_table_presentation_debug_snapshot") as Dictionary
	_report["drain"] = drain
	_report["bridge"] = bridge
	_report["finished_theater"] = screen.call("_final_settlement_theater_snapshot")
	_expect(int(drain.get("pending_source_transition_count", -1)) == 0 and int(drain.get("inflight_source_transition_count", -1)) == 0 and int(drain.get("active_transition_count", -1)) == 0, "ordinary source retires through existing real finish")
	_expect(_started.size() == 1 and _finished.size() == 1, "post-finish receipt registration does not replay")
	var counts: Dictionary = (bridge.get("cue_counts", {}) as Dictionary).get("CARD_PLAY_PUBLIC", {}) as Dictionary
	_expect(int(counts.get("queued_count", -1)) == 1 and int(counts.get("finished_count", -1)) == 1, "production Screen bridge queues and finishes CARD_PLAY_PUBLIC once")
	_expect(int(bridge.get("active_receipt_count", -1)) == 0 and int(bridge.get("finish_missing_count", -1)) == 0 and int(bridge.get("rejection_count", -1)) == 0, "production bridge has no leaked active/rejected/finish-missing receipt")
	_expect(bool((_report["finished_theater"] as Dictionary).get("drained", false)), "isolated production theater drains normally; no terminal receipt synthesized")
	_report["projection_delivery_order"] = _projection_trace.duplicate(true)
	_expect(_projection_trace == [1, 2, 3, 4, 5], "all five explicit fixture projections delivered in order")
	_report["transition_start"] = _started.duplicate(true)
	_report["transition_finish"] = _finished.duplicate(true)
	screen.queue_free()
	await _frames(2)
	_finish()


func _rows(binding: Dictionary, viewer: String) -> Array:
	var inputs := {
		"asset_state": {}, "facility_state": {}, "queued_by_player": {"player.local": [binding]},
		"player_ids": ["player.local", "player.other"], "phase": "submission", "batch_number": 7,
		"match_id": "match.v075.sample.900626424.1", "batch_id": "batch.match.v075.sample.900626424.1.0007",
		"ai_public_actions": {}, "ai_observation_counts": {}, "facility_revision": 1,
		"pending_public_card_instance_ids": [CARD_ID], "track_handoff_sequence": 0,
		"card_context": {"definition_by_id": {BINDING["card_definition_id"]: Definitions.definition(BINDING["card_definition_id"])}},
	}
	var projection: Dictionary = Tail._v075_public_action_arrangement_projection(viewer, inputs)
	return projection.get("entries", []) as Array


func _apply(arrangement: Control, rows: Array, sequence: int) -> void:
	_projection_trace.append(sequence)
	arrangement.call("apply_public_arrangement", rows, "submission", "ordinary DBG Monster", "viewer-scoped fixture", {"phase": "submission", "batch_id": "fixture.ordinary-monster", "revision": sequence})


func _on_started(token: String, evidence: Dictionary) -> void:
	_started.append({"token": token, "msec": Time.get_ticks_msec(), "evidence": evidence.duplicate(true)})


func _on_finished(token: String, evidence: Dictionary) -> void:
	_finished.append({"token": token, "msec": Time.get_ticks_msec(), "evidence": evidence.duplicate(true)})


func _frames(count: int) -> void:
	for index: int in range(count):
		await process_frame


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL|" + label)


func _finish() -> void:
	_report["checks"] = _checks
	_report["failures"] = _failures.duplicate()
	_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	var report_path := OS.get_environment("V076_DBG_MONSTER_PUBLIC_ROW_REPORT")
	if not report_path.is_empty():
		var output := FileAccess.open(report_path, FileAccess.WRITE)
		if output != null:
			output.store_string(JSON.stringify(_report, "\t"))
			output.close()
	print("V076_DBG_MONSTER_PUBLIC_ROW_WIRING|status=%s|checks=%d|failures=%d" % [_report["status"], _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
