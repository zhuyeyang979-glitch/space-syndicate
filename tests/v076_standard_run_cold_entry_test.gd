extends "res://tests/v076_standard_cross_region_trade_a2_test.gd"
## Two guarded Godot processes share one disposable slot. The existing A2 helpers
## choose real offers, hand cards and installations through the standard Flow.
const Slot := preload("res://scripts/v076/save/v076_standard_run_archive.gd")
var across_revision := OS.get_environment("SS_STANDARD_COLD_CASE") == "revision"
const SKU := "commodity.dream_fragrance.rank_1"

func _run() -> void:
	var user_path := ProjectSettings.globalize_path(Slot.SLOT).replace("\\", "/").to_lower()
	if not user_path.begins_with("e:/spacesyndicatedata/profiles/") or not user_path.contains("std-cold-qa"):
		printerr("STANDARD_COLD_REQUIRES_ISOLATED_PROFILE")
		quit(1)
		return
	var comp := (load(COMPOSITION_SCENE) as PackedScene).instantiate()
	root.add_child(comp)
	await process_frame
	comp.set_process(false)
	var owner := comp.get_node("V075RuntimeOwner")
	var kernel := comp.get_node("V076DeterministicKernel")
	var stage := OS.get_environment("SS_STANDARD_COLD_STAGE")
	if stage == "write" and not FileAccess.file_exists(Slot.SLOT):
		_write_game(comp, owner, kernel)
	elif stage == "manual" and FileAccess.file_exists(Slot.SLOT):
		_check_manual_save_refusal(comp)
	elif stage == "read" and FileAccess.file_exists(Slot.SLOT):
		var result: Dictionary = comp.call("submit_intent", comp.call("issue_intent", "persistence.continue", {}))
		_expect(result.get("accepted") == true, "fresh game offers load")
		if result.get("accepted") == true:
			var restored: Dictionary = await comp.standard_restore_finished
			_write_qa_state(comp,"reader")
			_expect(restored.get("accepted") == true, "fresh process restored: " + str(restored.get("reason_code")))
			if restored.get("accepted") == true:
				_check_next_sale(comp, owner, kernel, false)
	else:
		_expect(false, "wrong stage or slot already present")
	print("STANDARD_COLD_RESULT|stage=", stage, "|checks=", _checks, "|failures=", _failures)
	comp.queue_free()
	await process_frame
	quit(0 if _failures.is_empty() else 1)

func _check_manual_save_refusal(comp: Node) -> void:
	_expect(OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") == "1" and comp.get("_v076_manual_macro_enabled") == true, "manual continuation is actually active")
	var original := FileAccess.get_file_as_bytes(Slot.SLOT)
	_expect(not original.is_empty() and Slot.load_run().accepted, "retained archive is initially valid")
	if not _failures.is_empty():
		return
	var start: Dictionary = comp.call("submit_intent", comp.call("issue_intent", "new_game.start", {
		"player_count":4, "seed":900626427, "map_seed":900626427, "region_count":16,
		"geography_complexity":"STANDARD", "land_ocean_profile":"BALANCED"}))
	_expect(start.get("accepted") == true and comp.call("runtime_phase") == "submission", "manual-mode standard game is playable")
	var attempt: Dictionary = comp.call("submit_intent", comp.call("issue_intent", "persistence.save", {}))
	_expect(attempt.get("accepted") == false and attempt.get("reason_code") == "standard_save_manual_continuation", "manual-mode save is rejected before writing")
	_expect(FileAccess.get_file_as_bytes(Slot.SLOT) == original and Slot.load_run().accepted, "existing valid archive is byte-identical after refusal")

func _write_game(comp: Node, owner: Node, kernel: Node) -> void:
	var started: Dictionary = comp.call("submit_intent", comp.call("issue_intent", "new_game.start", {
		"player_count":4, "seed":900626427, "map_seed":900626427, "region_count":16,
		"geography_complexity":"STANDARD", "land_ocean_profile":"BALANCED"}))
	_expect(started.get("accepted") == true, "standard start")
	var actor := str(owner.call("local_player_id"))
	var snap: Dictionary = owner.call("player_snapshot", actor)
	_expect(_claim_track_def(comp, snap, SKU).get("accepted") == true, "first actual commodity")
	_expect(_queue_hand_build(comp, owner, actor, "starter.facility.factory.commerce.rank_1", "region.007", "factory", "commerce").get("accepted") == true, "factory order")
	_expect(_queue_hand_build(comp, owner, actor, "starter.facility.market.commerce.rank_1", "region.010", "market", "commerce").get("accepted") == true, "market order")
	_advance_to_next_submission(comp, owner, kernel, 2)
	snap = owner.call("player_snapshot", actor)
	_expect(_claim_track_def(comp, snap, SKU).get("accepted") == true, "second actual commodity")
	snap = owner.call("player_snapshot", actor)
	_expect(_queue_commodity_install_in(comp, snap, "region.007", "production", SKU).get("accepted") == true, "production order")
	var market := _queue_commodity_install_in(comp, snap, "region.010", "demand", SKU)
	_advance_to_next_submission(comp, owner, kernel, 3)
	if market.get("accepted") != true:
		snap = owner.call("player_snapshot", actor)
		_expect(_queue_commodity_install_in(comp, snap, "region.010", "demand", SKU).get("accepted") == true, "demand order")
		if across_revision:
			# The first unshifted dispatch is at work tick 63. Leave the ordinary
			# submission open while the clock advances before locking its last install.
			var clock_before: int = owner.get("_v076_commodity_core").work_tick
			while owner.get("_v076_commodity_core").work_tick < clock_before + 527:
				if owner.phase() != "submission" or not kernel.call("advance_ticks", 1).accepted:
					_expect(false, "ordinary wait before demand installation")
					return
		_advance_to_next_submission(comp, owner, kernel, 4)
	if not _failures.is_empty():
		return
	var core = owner.get("_v076_commodity_core")
	var last_shipment := -1
	for step in 1450:
		var trade: Dictionary = core.trade.capture_checkpoint()
		if trade.next_shipment_sequence != last_shipment:
			last_shipment = trade.next_shipment_sequence
			print("STANDARD_DISPATCH|kernel=",kernel.current_tick(),"|work=",trade.last_world_tick,"|phase=",owner.phase(),"|shipment=",last_shipment,"|next_revision=",trade.next_quote_revision_tick)
		if owner.phase() == "maintenance":
			comp.call("submit_intent", comp.call("issue_intent", "maintenance.finish", {}))
		if owner.phase() == "settled":
			break
		var crossing := false
		for shipment: Dictionary in trade.in_transit_shipments:
			if shipment.commodity_id == SKU and shipment.dispatch_world_tick < trade.next_quote_revision_tick and shipment.arrival_world_tick >= trade.next_quote_revision_tick:
				crossing = true
		if not trade.in_transit_shipments.is_empty() and (crossing or not across_revision) and owner.phase() == "submission":
			var saved: Dictionary = comp.call("submit_intent", comp.call("issue_intent", "persistence.save", {}))
			_expect(saved.get("accepted") == true, "save real shipment: " + str(saved.get("reason_code")))
			if saved.get("accepted") == true:
				_write_qa_state(comp,"writer")
				_check_next_sale(comp, owner, kernel, true)
			return
		if kernel.call("advance_ticks", 1).get("accepted") != true:
			break
	print("STANDARD_TRACE_END|kernel=",kernel.current_tick(),"|work=",core.work_tick,"|phase=",owner.phase(),"|batch=",owner.get("_batch_number"))
	_expect(false, "shipment crossing a scheduled price revision observed in submission")

func _check_next_sale(comp: Node, owner: Node, kernel: Node, original: bool) -> void:
	var actor := str(owner.call("local_player_id"))
	var core = owner.get("_v076_commodity_core")
	var before: Dictionary = core.trade.capture_checkpoint()
	var wallet = owner.get("_cash_by_player")[actor]
	var cash: Dictionary = wallet.capture_checkpoint_v1()
	_expect(not before.in_transit_shipments.is_empty(), "in-flight shipment survives")
	var shipment_id := ""
	for shipment: Dictionary in before.in_transit_shipments:
		if shipment.commodity_id == SKU and (not across_revision or (shipment.dispatch_world_tick < before.next_quote_revision_tick and shipment.arrival_world_tick >= before.next_quote_revision_tick)):
			shipment_id = shipment.shipment_id
			break
	_expect(not shipment_id.is_empty(), "capture identifies the shipment under test")
	var outcome := {}
	for step in 40:
		if kernel.call("advance_ticks", 1).get("accepted") != true:
			break
		var after: Dictionary = core.trade.capture_checkpoint()
		if after.next_sale_sequence > before.next_sale_sequence:
			var end: Dictionary = wallet.capture_checkpoint_v1()
			var sale: Dictionary = {}
			for candidate: Dictionary in after.owner_sales_by_actor[actor]:
				if candidate.shipment_id == shipment_id:
					sale = candidate
					break
			if sale.is_empty():
				continue
			var revised_price: int = after.quotes_by_product[sale.product_id].price_cents
			_expect(sale.from_region_id == "region.007" and sale.to_region_id == "region.010" and sale.commodity_id == SKU, "actual 08 to 11 shipment")
			if across_revision:
				_expect(sale.dispatch_world_tick < before.next_quote_revision_tick and sale.settled_world_tick >= before.next_quote_revision_tick, "sale crosses scheduled price revision")
			_expect((not across_revision or sale.price_revision > before.price_revision) and sale.price_revision == after.price_revision and sale.unit_price_cents == revised_price, "sale uses arrival quote")
			var delta: int = 100 * (end.credits - cash.credits) + end.remainder_cents - cash.remainder_cents
			var gdp: int = after.region_commodity_gdp_cents.get("region.010",0) - before.region_commodity_gdp_cents.get("region.010",0)
			_expect(delta > 0 and delta == gdp, "seller amount equals new destination GDP")
			_expect(end.applied_sale_receipts.size() == cash.applied_sale_receipts.size()+1, "one new seller receipt")
			outcome = {"tick":kernel.current_tick(), "credits":end.credits, "remainder":end.remainder_cents,
				"region_gdp":after.region_commodity_gdp_cents, "ids":end.applied_sale_receipts, "quote_rng":after.quote_rng, "sale":sale}
			break
	_expect(not outcome.is_empty(), "shipment reached recipient")
	if not outcome.is_empty():
		var sale: Dictionary = outcome.sale
		var duplicate_receipt := _reconstruct_settled_receipt(str(owner.get("_v076_commodity_session")), actor, sale)
		var replay: Dictionary = owner.call("apply_standard_sale_receipt_batch", [duplicate_receipt])
		_expect(replay.get("accepted") == true and replay.get("applied_count") == 0 and replay.get("replayed_count") == 1, "one already-applied shipment rejected as duplicate")
		_expect(wallet.capture_checkpoint_v1().applied_sale_receipts == outcome.ids and core.trade.capture_checkpoint().region_commodity_gdp_cents == outcome.region_gdp, "duplicate preserves seller receipts and GDP")
		print("STANDARD_COLD_PRICE|departure=", sale.dispatch_world_tick, "|revision_at=", before.next_quote_revision_tick, "|arrival=", sale.settled_world_tick, "|price=", sale.unit_price_cents, "|gross=",sale.gross_cents, "|gdp=", outcome.region_gdp.get("region.010"))
	var proof_path := "user://standard_run/qa-uninterrupted.sha256"
	var fingerprint := JSON.stringify(outcome,"",true,true).sha256_text()
	if original:
		var file := FileAccess.open(proof_path,FileAccess.WRITE)
		file.store_string(fingerprint)
		file.close()
	else:
		_expect(FileAccess.get_file_as_string(proof_path) == fingerprint, "uninterrupted and cold terminal outputs match")
	print("STANDARD_COLD_A2|original=", original, "|tick=", outcome.get("tick"), "|cash=", outcome.get("credits"), "|remainder=", outcome.get("remainder"), "|digest=", fingerprint)

# Local test evidence only. This private snapshot is confined to the disposable QA profile.
func _write_qa_state(comp: Node, stage: String) -> void:
	var kernel := comp.get_node("V076DeterministicKernel")
	var file := FileAccess.open("user://standard_run/qa-" + stage + ".json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"witness":comp.get("_standard_journal").witness(comp),
			"kernel":kernel.call("_authority_projection"), "timeline":_domain_evidence(comp)}, "", true, true))
		file.close()

func _domain_evidence(comp: Node) -> Dictionary:
	var owner := comp.get_node("V075RuntimeOwner")
	var state := {}
	for field: String in ["_match_id", "_phase", "_batch_number", "_clock_msec", "_submission_deadline_msec",
			"_queued_by_player", "_locked_by_player", "_hidden_order", "_public_history", "_region_sunlit",
			"_ai_submission_started", "_public_progress_points", "_final_settlement", "_solar_state",
			"_submission_identity_sequence", "_victory_qualification_latched", "_v075_acquisition_opportunities",
			"_v075_acquisition_last_combat_opportunity", "_v075_acquisition_facility_count", "_v075_acquisition_monster_count",
			"_v075_acquisition_military_count", "_v075_acquisition_facility_since_combat"]:
		state[field] = owner.get(field)
	return state
