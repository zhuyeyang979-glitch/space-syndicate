extends "res://tests/v076_dbg_commodity_install_bridge_contract_test.gd"

# Component-only: unchanged formal genesis and legal commodity claims, then
# explicitly isolated facilities/rates and detached Owner queue DTOs.
# Original authorities produce reserve/lock/consume receipts. No Main injected
# resources, whole-run restoration, UI Continue, natural gameplay or FPS claim.
const SAVE_CORE := preload("res://scripts/v076/economy/v076_native_commodity_save_section_candidate.gd")
const INSTALL_SAVE := preload("res://scripts/v076/save/v076_native_commodity_install_save_candidate.gd")
const ASSET := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const PUBLIC := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
var _component_reasons: Dictionary = {}


func _run() -> void:
	var flow := COMPOSITION.instantiate()
	root.add_child(flow)
	await process_frame
	if not _require(_ok(_submit(flow, "new_game.start", {
			"player_count": 4, "seed": SEED, "map_seed": SEED,
			"region_count": 16, "geography_complexity": "STANDARD",
			"land_ocean_profile": "BALANCED",
		})), "unchanged formal component genesis"):
		_done(flow)
		return
	# No frames elapse during the following synchronous component operations.
	# This does not pause or alter any user game.
	var owner := flow.get_node("V075RuntimeOwner")
	var actor: String = str(owner.call("local_player_id"))
	var ports: Dictionary = owner.get("_dbg_by_player")
	var dbg: RefCounted = ports.get(actor) as RefCounted
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var cash: RefCounted = (owner.get("_cash_by_player") as Dictionary).get(actor) as RefCounted
	if not _require(dbg != null and track != null and cash != null, "actual acquisition participants"):
		_done(flow)
		return
	var cash_before: Dictionary = cash.call("capture_checkpoint_v1")
	var offers: Array = _claimable(track, actor)
	if not _require(offers.size() >= 3, "existing seed exposes three legal commodity claims"):
		_done(flow)
		return
	# Acquire two through the actual Track -> participant protocol.
	for index in range(2):
		if not _require(_ok(_submit(flow, "track.acquire", {
				"source_instance_id": offers[index].instance_id,
			})), "actual zero-cash commodity claim %d" % index):
			_done(flow)
			return
	var cards: Array = _state(dbg).commodity_inventory.duplicate(true)
	if not _require(cards.size() == 2, "two genuine Native cards acquired"):
		_done(flow)
		return
	var players: Array = (owner.get("_player_ids") as Array).duplicate()
	var hidden: Array = (owner.get("_hidden_order") as Array).duplicate()
	var batch: int = int(owner.get("_batch_number"))
	var match_id: String = str(owner.get("_match_id"))
	var batch_id: String = "batch.%s.%04d" % [match_id, batch]
	var config: Dictionary = _fixture_config(cards)
	var core := CORE.new()
	if not _require(_ok(core.begin_session(SESSION, match_id, players, config, 0)), "original isolated Core configured"):
		_done(flow)
		return
	for actor_variant in players:
		var participant: RefCounted = ports[actor_variant]
		if not _require(_ok(participant.call("commodity_install_bind_session", SESSION)), "original DBG binds saved logical SID %s" % actor_variant):
			_done(flow)
			return
	var facade := FACADE.new()
	var bridge := BRIDGE.new()
	if not _require(_ok(facade.configure(SESSION, players, ports))
			and _ok(bridge.bind_session(core, facade, SESSION, players)), "original Facade/Bridge configure"):
		_done(flow)
		return
	for actor_variant in players:
		if not _require(_ok(bridge.sync_native_owner(actor_variant)), "original Native inventory sync %s" % actor_variant):
			_done(flow)
			return
	var fact: Dictionary = _fixture_facility(actor, cards[0], 0)
	if not _require(_ok(core.replace_facts(SESSION, 0, 0, [fact], [])), "explicit isolated target fact"):
		_done(flow)
		return
	var binding: Dictionary = {
		"owner_id": actor, "card": cards[0].duplicate(true),
		"facility": SOURCE.installation_binding(fact), "mode": "production",
	}
	var action_id := "action.install.save.component.one"
	var queue_id: String = "intent.dbg.lock.%s.%s" % [batch_id, actor]
	var scope_id: String = "commodity.lock." + WIRE.fingerprint([SESSION, batch_id, actor])
	var plan: Dictionary = bridge.plan_reserve(action_id, binding)
	if not _require(_ok(plan), "original pure plan creates exact reserve operation"):
		_done(flow)
		return
	if not _require(_ok(dbg.call("commodity_install_begin_compound",
			SESSION, scope_id, [plan.operation], queue_id, batch)), "original declared reserve and queue lock"):
		_done(flow)
		return
	var reserve: Dictionary = bridge.reserve_bound_install(action_id, binding)
	if not _require(_ok(reserve), "original Native reserve creates actual Core/DBG/Bridge hold"):
		_done(flow)
		return
	var rid: String = reserve.reservation_id
	var zero: Dictionary = WIRE.zero_colors(DBG.COLORS)
	var cost: Dictionary = zero.duplicate(true)
	cost["any"] = 0
	var target: Dictionary = ASSET.build_target_binding("binding." + action_id, [fact.facility_id], maxi(1, batch))
	var asset_action: Dictionary = ASSET.build_prebound_action(
		action_id, "commodity_card", cards[0].instance_id, 0,
		cards[0].commodity_id, target, "commodity.production", cost, zero
	)
	var public_action: Dictionary = PUBLIC.build_commodity_install_action(
		action_id, actor, 0, binding, rid, cost
	)
	var row: Dictionary = {
		"actor_id": actor, "action_id": action_id,
		"card_instance_id": cards[0].instance_id,
		"card_definition_id": cards[0].commodity_id,
		"target_slot_id": fact.slot_id, "target_region_id": fact.region_id,
		"action_domain": "commodity", "target_bound": true,
		"commodity_install_binding": binding.duplicate(true),
		"asset_action": asset_action, "facility_action": public_action,
	}
	var queues: Dictionary = {}
	var locked: Dictionary = {}
	var empty_queues: Dictionary = {}
	var opening: Dictionary = {}
	for actor_variant in players:
		queues[actor_variant] = []
		locked[actor_variant] = false
		empty_queues[actor_variant] = []
		opening[actor_variant] = zero.duplicate(true)
	queues[actor] = [row]
	var assets: Dictionary = ASSET.create_state(batch_id, players, hidden, opening)
	var asset_core: RefCounted = owner.get("_asset_core") as RefCounted
	var authority: RefCounted = owner.get("_time_authority") as RefCounted
	var clock: int = int(owner.get("_clock_msec"))
	var asset_locked: Dictionary = asset_core.call(
		"lock_player_queue", assets,
		ASSET.build_lock_intent("intent.lock.%s.%s" % [batch_id, actor], batch_id, actor, clock, [asset_action]),
		zero, authority.call("issue", clock), hidden
	)
	if not _require(_ok(asset_locked), "original Asset full-zero-fee queue reservation"):
		_component_reasons["asset_lock"] = asset_locked.get("reason_code", "")
		_done(flow)
		return
	assets = asset_locked.state.duplicate(true)
	var native_locked: Dictionary = dbg.call("apply_intent", dbg.call(
		"create_authority_intent", queue_id, DBG.ACTION_LOCK_LOCAL_QUEUE, {"batch_id": batch}
	))
	if not _require(bool(native_locked.get("success", false)), "original DBG queue lock receipt"):
		_done(flow)
		return
	if not _require(_ok(dbg.call("commodity_install_end_compound", SESSION, scope_id, true)), "original compound closes retired ID"):
		_done(flow)
		return
	locked[actor] = true
	if not _require(_ok(core.lock_gdp(SESSION, batch_id, actor)), "original GDP snapshot lock retained"):
		_done(flow)
		return
	# Existing Owner keeps the last public-batch preview while submission is open.
	var preview: Dictionary = PUBLIC.lock_batch(
		batch_id, players, hidden, empty_queues, (owner.get("_facility_slots") as Array).duplicate(true)
	)
	var owner_reservations: Dictionary = {action_id: rid}
	# A lawful claim after one held card must not force a full DBG==Core equality.
	if not _require(_ok(_submit(flow, "track.acquire", {"source_instance_id": offers[2].instance_id})), "legal acquisition after closed Native hold"):
		_done(flow)
		return
	_expect(_state(dbg).commodity_inventory.size() == 3, "DBG new unheld card preserved beside hold")
	_expect((cash.call("capture_checkpoint_v1") as Dictionary) == cash_before, "claims and Native lock do not mutate cash")
	var captured: Dictionary = INSTALL_SAVE.capture_native_install_section(
		core, bridge, facade, ports, SESSION, players, batch,
		queues, locked, owner_reservations, assets, preview
	)
	_component_reasons["capture"] = captured.get("reason_code", "")
	if not _require(_ok(captured), "closed install sidecars capture with actual pending hold"):
		_done(flow)
		return
	var section: Dictionary = captured.section.duplicate(true)
	var core_saved: Dictionary = SAVE_CORE.capture_active_section(core, SESSION)
	var dbg_saves: Dictionary = {}
	for actor_variant in players:
		dbg_saves[actor_variant] = ports[actor_variant].call("to_save_state")
	if not _require(_ok(core_saved), "original Core complete portable section includes reserved Inventory"):
		_done(flow)
		return
	var old_joint: Dictionary = bridge.capture_checkpoint()
	if not _require(_ok(old_joint), "original same-instance joint checkpoint issued only to source"):
		_done(flow)
		return
	var source_before: Dictionary = _graph_state(core, bridge, facade, ports)
	var fresh: Dictionary = _fresh_graph(config, match_id, players, core_saved, dbg_saves)
	if not _require(_ok(fresh), "portable original Core and full DBG restore into fresh participants"):
		_component_reasons["fresh"] = fresh.get("reason_code", "")
		_done(flow)
		return
	var before_old: Dictionary = _graph_state(fresh.core, fresh.bridge, fresh.facade, fresh.ports)
	_expect(not _ok(fresh.bridge.restore_checkpoint(old_joint.checkpoint))
			and _graph_state(fresh.core, fresh.bridge, fresh.facade, fresh.ports) == before_old,
		"old issued joint rollback cannot cross fresh instances")
	var section_before: Dictionary = section.duplicate(true)
	var staged: Dictionary = _stage(section, fresh, players, batch, queues, locked, owner_reservations, assets, preview)
	_component_reasons["stage"] = staged.get("reason_code", "")
	if not _require(_ok(staged), "typed install sidecars stage into fresh graph"):
		_done(flow)
		return
	_expect(section == section_before, "stage preserves caller section deeply")
	_expect(fresh.bridge._holds == bridge._holds
			and _state(fresh.ports[actor]) == _state(dbg)
			and fresh.core._state_dto() == core._state_dto()
			and fresh.core._inventory.capture_state() == core._inventory.capture_state(),
		"full held card, GDP locks, original receipt order and Inventory conserved")
	_expect(fresh.bridge._issued.is_empty() and fresh.facade._issued.is_empty()
			and (fresh.ports[actor] as RefCounted).get("_commodity_install_issued_checkpoints").is_empty(),
		"no source checkpoint capability cache imported")
	_expect((fresh.ports[actor] as RefCounted).get("_commodity_install_retired_compound_ids") ==
			dbg.get("_commodity_install_retired_compound_ids"), "closed compound replay fence preserved")
	var committed: Dictionary = fresh.bridge.commit_install(rid)
	if not _require(_ok(committed), "original fresh Bridge commit performs one valid post-restore settlement"):
		_component_reasons["commit"] = committed.get("reason_code", "")
		_done(flow)
		return
	var after_commit: Dictionary = _graph_state(fresh.core, fresh.bridge, fresh.facade, fresh.ports, false)
	var replay: Dictionary = fresh.bridge.commit_install(rid)
	_expect(_ok(replay) and replay.get("replayed") == true
			and _graph_state(fresh.core, fresh.bridge, fresh.facade, fresh.ports, false) == after_commit,
		"repeated commit cannot consume card twice or append a receipt")
	_expect(_find_card(fresh.ports[actor], cards[0].instance_id).is_empty()
			and _state(fresh.ports[actor]).commodity_inventory.size() == 2
			and fresh.bridge._holds.is_empty(), "one install leaves two unrelated genuine cards")
	_expect(_graph_state(core, bridge, facade, ports) == source_before, "fresh settlement leaves original source unchanged")
	for negative in ["rid", "card", "asset_queue", "dbg_hold"]:
		var receiver: Dictionary = _fresh_graph(config, match_id, players, core_saved, dbg_saves)
		if not _require(_ok(receiver), "fresh isolated negative receiver %s" % negative):
			continue
		var bad_section: Dictionary = section.duplicate(true)
		var bad_queues: Dictionary = queues.duplicate(true)
		var bad_reservations: Dictionary = owner_reservations.duplicate(true)
		if negative == "rid":
			bad_reservations[action_id] = "commodity.reserve.orphan"
		elif negative == "card":
			bad_section.bridge.holds[rid].card.locked = true
		elif negative == "asset_queue":
			bad_queues[actor][0].asset_action.current_effect = "commodity.consumption"
		else:
			# Deliberate malformed negative fixture, never used as an authority source.
			var negative_dbg: RefCounted = receiver.ports[actor]
			var invalid_state: Dictionary = negative_dbg.get("_state").duplicate(true)
			invalid_state.commodity_install_history[0].operation_id = "commodity.native.unmatched"
			negative_dbg.set("_state", invalid_state)
		var receiver_before: Dictionary = _graph_state(receiver.core, receiver.bridge, receiver.facade, receiver.ports)
		var input_before: Dictionary = {
			"section": bad_section.duplicate(true), "queues": bad_queues.duplicate(true),
			"reservations": bad_reservations.duplicate(true),
		}
		var rejected: Dictionary = _stage(bad_section, receiver, players, batch,
			bad_queues, locked, bad_reservations, assets, preview)
		_component_reasons[negative] = rejected.get("reason_code", "")
		_expect(not _ok(rejected), "isolated %s mismatch fails closed" % negative)
		_expect(_graph_state(receiver.core, receiver.bridge, receiver.facade, receiver.ports) == receiver_before,
			"isolated %s failure leaves receiver completely unchanged" % negative)
		_expect(bad_section == input_before.section and bad_queues == input_before.queues
				and bad_reservations == input_before.reservations,
			"isolated %s failure leaves all caller inputs unchanged" % negative)
	_evidence.append({
		"formal_genesis": true, "actual_claims": 3, "original_reserve_and_queue_lock": true,
		"fresh_component_restore": true, "original_commit_then_replay": true,
		"saved_logical_session_preserved": true, "fixture_facilities_and_rates": true,
		"whole_run_restore": false, "natural_gameplay": false, "visual_or_fps_acceptance": false,
	})
	_done(flow)


func _fresh_graph(config: Dictionary, match_id: String, players: Array, core_saved: Dictionary, dbg_saves: Dictionary) -> Dictionary:
	var core := SAVE_CORE.new()
	if not _ok(core.begin_session(SESSION, match_id, players, config, 0)):
		return {"accepted": false, "reason_code": "fresh_core_begin"}
	var imported: Dictionary = core.import_save_section(SESSION, core_saved.section, core_saved.fingerprint)
	if not _ok(imported):
		return {"accepted": false, "reason_code": "fresh_core_import:" + str(imported.get("reason_code", ""))}
	var ports: Dictionary = {}
	for actor_variant in players:
		var dbg := DBG.new()
		var restored: Dictionary = dbg.apply_save_state(dbg_saves[actor_variant])
		if not bool(restored.get("applied", false)):
			return {"accepted": false, "reason_code": "fresh_dbg_import:" + str(restored.get("reason_code", ""))}
		if not _ok(dbg.commodity_install_bind_session(SESSION)):
			return {"accepted": false, "reason_code": "fresh_dbg_bind"}
		ports[actor_variant] = dbg
	var facade := FACADE.new()
	var bridge := BRIDGE.new()
	if not _ok(facade.configure(SESSION, players, ports)) or not _ok(bridge.bind_session(core, facade, SESSION, players)):
		return {"accepted": false, "reason_code": "fresh_participant_bind"}
	return {"accepted": true, "core": core, "ports": ports, "facade": facade, "bridge": bridge}


func _stage(section: Dictionary, graph: Dictionary, players: Array, batch: int, queues: Dictionary,
		locked: Dictionary, reservations: Dictionary, assets: Dictionary, preview: Dictionary) -> Dictionary:
	return INSTALL_SAVE.stage_native_install_section(
		section, graph.core, graph.bridge, graph.facade, graph.ports,
		SESSION, players, batch, queues, locked, reservations, assets, preview
	)


func _graph_state(core: RefCounted, bridge: RefCounted, facade: RefCounted, ports: Dictionary, include_capabilities: bool = true) -> Dictionary:
	var native: Dictionary = {}
	for actor in ports:
		var dbg: RefCounted = ports[actor]
		native[actor] = {
			"state": dbg.get("_state").duplicate(true),
			"sid": dbg.get("_commodity_install_session_id"),
			"issued": dbg.get("_commodity_install_issued_checkpoints").duplicate(true),
			"retired": dbg.get("_commodity_install_retired_compound_ids").duplicate(true),
			"scope": dbg.get("_commodity_install_compound_scope").duplicate(true),
			"restoring": dbg.get("_commodity_install_restoring_scoped_checkpoint"),
		}
	var out: Dictionary = {
		"economy": core.call("_state_dto"), "inventory": core.get("_inventory").call("capture_state"),
		"core_issued": core.get("_issued_checkpoint_fingerprints").duplicate(true),
		"holds": bridge.get("_holds").duplicate(true), "bridge_issued": bridge.get("_issued").duplicate(true),
		"blocked": bridge.get("_blocked"), "facade_issued": facade.get("_issued").duplicate(true),
		"native": native,
	}
	if not include_capabilities:
		# The unchanged Bridge captures a fresh rollback capability before every
		# commit attempt, including a replay. This is a normal diagnostic write;
		# every authoritative rule ledger/history is still compared in full.
		out.erase("core_issued")
		out.erase("bridge_issued")
		out.erase("facade_issued")
		for actor in native:
			native[actor].erase("issued")
	return out


func _done(flow: Node) -> void:
	var evidence_root: String = OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT").replace("\\", "/").trim_suffix("/")
	var report: Dictionary = {
		"schema": "v076.native_install_save_component_report.v1",
		"passed": _failures.is_empty(), "checks": _checks,
		"failures": _failures.duplicate(), "reasons": _component_reasons.duplicate(true),
		"evidence": _evidence.duplicate(true), "whole_run_restore": false,
		"natural_gameplay": false, "visual_or_fps_acceptance": false,
	}
	var written := false
	if evidence_root.to_lower().begins_with("e:/") and evidence_root.length() > 3 \
			and DirAccess.make_dir_recursive_absolute(evidence_root) == OK:
		var file := FileAccess.open(evidence_root + "/native-install-save-component.json", FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
			written = true
	_expect(written, "report writes only caller-declared E evidence root")
	print("V076_NATIVE_INSTALL_SAVE_COMPONENT|status=%s|passed=%d|total=%d|whole_run_restore=false|natural_gameplay=false|reasons=%s|failures=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks,
		JSON.stringify(_component_reasons), JSON.stringify(_failures),
	])
	if is_instance_valid(flow):
		flow.queue_free()
	quit(0 if _failures.is_empty() else 1)
