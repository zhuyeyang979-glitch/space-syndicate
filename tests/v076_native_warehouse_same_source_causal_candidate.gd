extends RefCounted

## Test-only detached causal model. No Owner, GUI, cash/asset or DBG writes.
## Input is a verified authority-private NativeSection from a real Main run.
## Reports expose only own aggregates and fingerprints, never raw authority.
const SECTION = preload("res://scripts/v076/economy/v076_native_commodity_save_section_candidate.gd")
const WIRE = preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const CONFIG = preload("res://scripts/v076/economy/v076_commodity_runtime_config.gd")
const SOURCE = preload("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd")
const INPUT_SCHEMA := "v076.real_warehouse_pair_input.v2"
const REPORT_SCHEMA := "v076.same_source_warehouse_native_causal.v1"
const MAX_PHASE_TICKS := 1000
var _checks: Array = []
var _failure: String = ""
var _owner: String = ""
var _product: String = ""
var _color: String = ""
var _region: String = ""
var _sid: String = ""
var _market: String = ""
var _card_ids: Array = []
var _warehouse_id: String = ""
var _first_warehouse_sale_tick: int = -1
var _first_warehouse_sale_receipt_fingerprint: String = ""

func run_pair(payload: Dictionary, phase_a_ticks: int = 500, phase_b_ticks: int = 500) -> Dictionary:
	_checks = []
	_failure = ""
	_warehouse_id = ""
	_first_warehouse_sale_tick = -1
	_first_warehouse_sale_receipt_fingerprint = ""
	if not _check(payload.get("schema") == INPUT_SCHEMA, "requires_v2_explicit_actual_commit_clocks"):
		return _failed()
	if not _check(WIRE.integer(phase_a_ticks, 1, MAX_PHASE_TICKS) and WIRE.integer(phase_b_ticks, 1, MAX_PHASE_TICKS), "bounded_exact_phase_ticks"):
		return _failed()
	for field in ["section", "trusted_config", "actual_warehouse", "actual_build_cost_proof", "actual_purchase"]:
		if not _check(typeof(payload.get(field)) == TYPE_DICTIONARY, "dictionary_" + field):
			return _failed()
	for field in ["section_wire_fingerprint", "owner_id", "product_id", "primary_color", "region_id"]:
		if not _check(WIRE.identifier(payload.get(field)), "identifier_" + field):
			return _failed()
	for field in ["actual_commit_current_tick", "actual_commit_world_tick", "real_kernel_tick", "real_batch", "actual_draw_batch"]:
		if not _check(WIRE.integer(payload.get(field), 0), "integer_" + field):
			return _failed()
	if not _check(typeof(payload.get("actual_warehouse_routes")) == TYPE_ARRAY, "actual_route_array"):
		return _failed()
	var seed: Dictionary = payload.section
	var trusted: Dictionary = payload.trusted_config
	var config = CONFIG.new()
	var configured: Dictionary = config.configure(trusted)
	if not _check(configured.get("accepted") == true and WIRE.fingerprint(seed) == payload.section_wire_fingerprint and seed.get("config_fingerprint") == config.config_fingerprint, "source_section_integrity_and_exact_config"):
		return _failed()
	if not _check(typeof(seed.get("state")) == TYPE_DICTIONARY and typeof(seed.get("inventory")) == TYPE_DICTIONARY and typeof(seed.get("owner_ids")) == TYPE_ARRAY, "source_section_shape"):
		return _failed()
	_owner = str(payload.owner_id)
	_product = str(payload.product_id)
	_color = str(payload.primary_color)
	_region = str(payload.region_id)
	_sid = str(seed.get("session_id", ""))
	_market = ""
	_card_ids = []
	var with_core = SECTION.new()
	var hold_core = SECTION.new()
	for core in [with_core, hold_core]:
		var begun: Dictionary = core.begin_session(_sid, str(seed.get("match_id", "")), seed.owner_ids, trusted)
		if not _check(begun.get("accepted") == true, "fresh_receiver_initialized"):
			return _failed()
		var imported: Dictionary = core.import_save_section(_sid, seed, str(payload.section_wire_fingerprint))
		if not _check(imported.get("accepted") == true, "fresh_receiver_original_section_imported"):
			return _failed()
	var a0: Dictionary = with_core.export_save_section(_sid)
	var b0: Dictionary = hold_core.export_save_section(_sid)
	if not _check(a0.get("accepted") == true and b0.get("accepted") == true and a0.get("section") == seed and b0.get("section") == seed, "both_full_native_state_inventory_exactly_same_S0"):
		return _failed()
	if not _validate_subject(seed, config):
		return _failed()
	var warehouse: Dictionary = payload.actual_warehouse
	var actual_routes: Array = payload.actual_warehouse_routes
	_warehouse_id = str(warehouse.get("facility_id", ""))
	if not _validate_treatment(seed.state, warehouse, actual_routes, payload):
		return _failed()
	var start_c: int = int(seed.state.current_tick)
	var start_w: int = int(seed.state.world_tick)
	var commit_c: int = int(payload.actual_commit_current_tick)
	var commit_w: int = int(payload.actual_commit_world_tick)
	if not _check(commit_c >= start_c and commit_w >= start_w and commit_w - start_w <= commit_c - start_c and commit_w <= commit_c and commit_w - start_w <= 10000, "actual_commit_clock_monotone_bounded"):
		return _failed()
	var original_revision: int = int(seed.state.facts_revision)
	# Same S0 and same exogenous facts before commit. No warehouse exists here.
	for index in range(1, commit_w - start_w + 1):
		if not _advance_pair(with_core, hold_core, start_c + index, start_w + index, original_revision):
			return _failed()
	var interpolated_c: int = start_c + commit_w - start_w
	if commit_c > interpolated_c:
		if not _advance_pair(with_core, hold_core, commit_c, commit_w, original_revision):
			return _failed()
	var ac: Dictionary = with_core.export_save_section(_sid)
	var bc: Dictionary = hold_core.export_save_section(_sid)
	if not _check(ac.get("accepted") == true and bc.get("accepted") == true and ac.get("section") == bc.get("section"), "identical_pre_intervention_commit_clock_state"):
		return _failed()
	var original_state: Dictionary = ac.section.state
	var facts: Array = original_state.facilities.values()
	var baseline_routes: Array = original_state.routes.values()
	var baseline_warehouses: Array = original_state.warehouse_buffers.values()
	var treatment_routes: Array = baseline_routes.duplicate(true)
	treatment_routes.append_array(actual_routes.duplicate(true))
	var treatment_warehouses: Array = baseline_warehouses.duplicate(true)
	treatment_warehouses.append(warehouse.duplicate(true))
	var revision: int = original_revision + 1
	var joined_a: Dictionary = with_core.replace_facts(_sid, revision, commit_w, facts, treatment_routes, treatment_warehouses)
	var joined_b: Dictionary = hold_core.replace_facts(_sid, revision, commit_w, facts, baseline_routes, baseline_warehouses)
	if not _check(joined_a.get("accepted") == true and joined_b.get("accepted") == true and joined_a.get("invalidated_installation_count") == 0 and joined_b.get("invalidated_installation_count") == 0, "only_actual_warehouse_fact_routes_public_replace_facts"):
		return _failed()
	var ai: Dictionary = with_core.export_save_section(_sid)
	var bi: Dictionary = hold_core.export_save_section(_sid)
	if not _check(ai.get("accepted") == true and bi.get("accepted") == true and ai.section.inventory == bi.section.inventory, "intervention_does_not_change_inventory"):
		return _failed()
	for field in ["current_tick", "world_tick", "facilities", "installations", "bindings", "stocks", "sale_receipts", "transfer_receipts", "gdp_totals_milli", "gdp_remainders", "locks", "last_clock_result"]:
		if not _check(ai.section.state[field] == bi.section.state[field], "intervention_unchanged_" + field):
			return _failed()
	var endpoint0_a: Dictionary = _endpoint(with_core)
	var endpoint0_b: Dictionary = _endpoint(hold_core)
	if not _advance_phase(with_core, hold_core, commit_c, commit_w, revision, phase_a_ticks):
		return _failed()
	var endpoint_a_a: Dictionary = _endpoint(with_core)
	var endpoint_a_b: Dictionary = _endpoint(hold_core)
	if not _check(_counts(with_core) == {"production": 2, "demand": 1} and _counts(hold_core) == {"production": 2, "demand": 1}, "phase_A_exact_2P1D"):
		return _failed()
	var installed: Array = []
	for card_index in range(_card_ids.size()):
		var request_id: String = "warehouse.same-source.late-demand." + str(card_index + 1)
		var pair_commits: Array = []
		for core in [with_core, hold_core]:
			var reserved: Dictionary = core.reserve_install(_sid, request_id, _owner, str(_card_ids[card_index]), _market, "demand")
			if not _check(reserved.get("accepted") == true and reserved.get("replayed") == false, "actual_held_D_card_reserved_once"):
				return _failed()
			var committed: Dictionary = core.commit_install(_sid, str(reserved.get("reservation_id", "")))
			if not _check(committed.get("accepted") == true and committed.get("replayed") == false, "actual_held_D_card_committed_once"):
				return _failed()
			pair_commits.append(committed)
		if not _check(pair_commits[0] == pair_commits[1], "same_card_same_reservation_same_native_transition"):
			return _failed()
		installed.append(WIRE.fingerprint([_card_ids[card_index], pair_commits[0]]))
	var after_install_a: Dictionary = with_core.export_save_section(_sid)
	var after_install_b: Dictionary = hold_core.export_save_section(_sid)
	if not _check(after_install_a.get("accepted") == true and after_install_b.get("accepted") == true and after_install_a.section.inventory == after_install_b.section.inventory and after_install_a.section.state.installations == after_install_b.section.state.installations and after_install_a.section.state.bindings == after_install_b.section.state.bindings, "same_tick_two_actual_cards_equal_inventory_install_bindings"):
		return _failed()
	if not _check(_counts(with_core) == {"production": 2, "demand": 3} and _counts(hold_core) == {"production": 2, "demand": 3}, "phase_B_exact_2P3D"):
		return _failed()
	var phase_b_c: int = commit_c + phase_a_ticks
	var phase_b_w: int = commit_w + phase_a_ticks
	if not _advance_phase(with_core, hold_core, phase_b_c, phase_b_w, revision, phase_b_ticks):
		return _failed()
	var endpoint_b_a: Dictionary = _endpoint(with_core)
	var endpoint_b_b: Dictionary = _endpoint(hold_core)
	var final_a: Dictionary = with_core.export_save_section(_sid)
	var final_b: Dictionary = hold_core.export_save_section(_sid)
	if not _check(final_a.get("accepted") == true and final_b.get("accepted") == true, "final_full_native_joint_validation"):
		return _failed()
	var repeated_c: int = phase_b_c + phase_b_ticks
	var repeated_w: int = phase_b_w + phase_b_ticks
	var replay_a: Dictionary = with_core.advance_world(_sid, repeated_c, repeated_w, revision)
	var replay_b: Dictionary = hold_core.advance_world(_sid, repeated_c, repeated_w, revision)
	var after_replay_a: Dictionary = with_core.export_save_section(_sid)
	var after_replay_b: Dictionary = hold_core.export_save_section(_sid)
	if not _check(replay_a.get("accepted") == true and replay_b.get("accepted") == true and replay_a.get("replayed") == true and replay_b.get("replayed") == true and final_a == after_replay_a and final_b == after_replay_b, "same_clock_replay_has_no_double_sale_or_transfer"):
		return _failed()
	return _report(payload, phase_a_ticks, phase_b_ticks, [endpoint0_a, endpoint_a_a, endpoint_b_a], [endpoint0_b, endpoint_a_b, endpoint_b_b], str(final_a.fingerprint), str(final_b.fingerprint), installed)
func _validate_subject(seed: Dictionary, config: RefCounted) -> bool:
	var state: Dictionary = seed.state
	var inventory: Dictionary = seed.inventory
	if not _check(seed.owner_ids.has(_owner) and config.colors.has(_color) and config.products.has(_product), "subject_in_original_session_config"):
		return false
	var counts: Dictionary = {"production": 0, "demand": 0}
	var own_active: int = 0
	for row: Dictionary in state.installations.values():
		if row.owner_id != _owner or row.status != "active":
			continue
		own_active += 1
		if row.product_id != _product:
			continue
		var facility: Dictionary = state.facilities.get(row.facility_id, {})
		if not _check(row.primary_color == _color and row.level == 1 and facility.get("region_id") == _region, "original_installs_same_SKU_color_level_region"):
			return false
		counts[str(row.mode)] += 1
		if row.mode == "demand":
			_market = str(row.facility_id)
	if not _check(counts == {"production": 2, "demand": 1} and own_active == 3 and not _market.is_empty(), "original_subject_only_three_own_active_installs_2P1D"):
		return false
	for fact: Dictionary in state.warehouse_buffers.values():
		if not _check(not (fact.owner_id == _owner and fact.region_id == _region and fact.industry_id == _color), "original_subject_chain_has_no_warehouse"):
			return false
	var cards: Dictionary = inventory.cards.get(_owner, {})
	var batch: int = int(inventory.batch_ids.get(_owner, -1))
	for id in cards:
		var card: Dictionary = cards[id]
		var definition: Dictionary = config.definition_for(str(card.commodity_id), int(card.level))
		if definition.get("product_id") == _product:
			if not _check(card.get("owner_player_id") == _owner and card.get("primary_color") == _color and card.get("level") == 1 and card.get("locked") == false and int(card.get("available_from_batch_id", -1)) <= batch, "source_real_unused_D_card_unlocked_available"):
				return false
			_card_ids.append(str(id))
	_card_ids.sort()
	if not _check(_card_ids.size() == 2 and _card_ids[0] != _card_ids[1], "exactly_two_original_same_SKU_unused_card_ids"):
		return false
	for reservation: Dictionary in inventory.reservations.values():
		if reservation.owner_id == _owner and reservation.status == "reserved":
			if not _check(not _card_ids.has(reservation.card_instance_id), "late_D_cards_not_pending_reserved"):
				return false
	return true

func _validate_treatment(state: Dictionary, warehouse: Dictionary, routes: Array, payload: Dictionary) -> bool:
	if not _check(SOURCE.valid_warehouse_buffer_fact(warehouse), "actual_warehouse_native_profile_valid"):
		return false
	if not _check(warehouse.owner_id == _owner and warehouse.region_id == _region and warehouse.industry_id == _color and not state.warehouse_buffers.has(warehouse.facility_id) and not state.facilities.has(warehouse.facility_id), "actual_warehouse_new_same_owner_color_region"):
		return false
	for fact: Dictionary in state.facilities.values():
		if not _check(fact.slot_id != warehouse.slot_id, "actual_warehouse_slot_does_not_replace_original_facility"):
			return false
	for fact: Dictionary in state.warehouse_buffers.values():
		if not _check(fact.slot_id != warehouse.slot_id, "actual_warehouse_slot_does_not_replace_original_warehouse"):
			return false
	if not _check(not routes.is_empty(), "actual_warehouse_automatic_routes_present"):
		return false
	var seen: Dictionary = {}
	var target_route: bool = false
	for value in routes:
		if not _check(SOURCE.valid_route_fact(value), "actual_native_warehouse_route_valid"):
			return false
		var route: Dictionary = value
		if not _check(route.source_facility_id == warehouse.facility_id and not state.routes.has(route.route_id) and not seen.has(route.route_id) and state.facilities.has(route.demand_facility_id), "actual_route_adds_only_new_warehouse_to_original_market"):
			return false
		var demand: Dictionary = state.facilities[route.demand_facility_id]
		if not _check(demand.facility_type == "market" and demand.region_id == _region and demand.industry_id == _color, "actual_warehouse_route_same_region_color"):
			return false
		seen[route.route_id] = true
		if route.product_id == _product and route.demand_facility_id == _market:
			target_route = true
	if not _check(target_route, "actual_warehouse_routes_include_original_D_market_SKU"):
		return false
	var proof: Dictionary = payload.actual_build_cost_proof
	var receipt: Dictionary = proof.get("actual_receipt", {})
	if not _check(proof.get("verified_exact_once_paid_build") == true and proof.get("actual_facility_type") == "warehouse" and proof.get("actual_target_region_id") == _region and proof.get("reserved_asset_sum") == 1 and proof.get("full_batch_status") == "resolved", "actual_Main_one_asset_warehouse_build_proof"):
		return false
	if not _check(receipt.get("accepted") == true and receipt.get("facility_created") == true and receipt.get("asset_reservation_consumed") == true and receipt.get("exact_once") == true and receipt.get("action_id") == proof.get("action_id"), "actual_Main_build_receipt_not_invented"):
		return false
	var purchase: Dictionary = payload.actual_purchase
	var retired: Dictionary = purchase.get("source_transition_evidence", {})
	if not _check(retired.get("verified") == true and retired.get("source_absent") == true and retired.get("source_slot_empty") == true and retired.get("destination_new_identity_matches") == true and retired.get("new_destination_count") == 1, "actual_common_warehouse_purchase_verified_source_retired"):
		return false
	if not _check(typeof(purchase.get("cash_before")) == TYPE_INT and typeof(purchase.get("cash_after")) == TYPE_INT and purchase.cash_before - purchase.cash_after == 1 and int(payload.actual_draw_batch) > 0, "actual_common_cash_one_and_DBG_draw_nonzero"):
		return false
	return true

func _advance_pair(a: RefCounted, b: RefCounted, current: int, world: int, revision: int) -> bool:
	var result_a: Dictionary = a.advance_world(_sid, current, world, revision)
	var result_b: Dictionary = b.advance_world(_sid, current, world, revision)
	if result_a.get("accepted") != true or result_b.get("accepted") != true:
		_failure = "public_advance_rejected:" + str(result_a.get("reason_code")) + ":" + str(result_b.get("reason_code"))
		return false
	for receipt: Dictionary in result_a.get("sale_receipts", []):
		if receipt.get("seller_owner_id") == _owner and receipt.get("source_facility_id") == _warehouse_id and int(receipt.get("quantity_quanta", 0)) > 0 and _first_warehouse_sale_tick < 0:
			_first_warehouse_sale_tick = int(receipt.world_tick)
			_first_warehouse_sale_receipt_fingerprint = WIRE.fingerprint(receipt)
	var sa: RefCounted = a.get("_state")
	var sb: RefCounted = b.get("_state")
	if int(sa.get("current_tick")) != current or int(sb.get("current_tick")) != current or int(sa.get("world_tick")) != world or int(sb.get("world_tick")) != world:
		_failure = "actual_model_clocks_not_equal_requested"
		return false
	return true

func _advance_phase(a: RefCounted, b: RefCounted, c: int, w: int, revision: int, ticks: int) -> bool:
	for index in range(1, ticks + 1):
		if not _advance_pair(a, b, c + index, w + index, revision):
			return false
	return _check(true, "phase_exact_" + str(ticks) + "_single_world_tick_steps_both_branches")

func _counts(core: RefCounted) -> Dictionary:
	var snapshot: Dictionary = core.private_snapshot(_sid, _owner)
	var result: Dictionary = {"production": 0, "demand": 0}
	for row: Dictionary in snapshot.get("installations", []):
		if row.get("status") == "active" and row.get("product_id") == _product:
			result[str(row.mode)] += 1
	return result

func _endpoint(core: RefCounted) -> Dictionary:
	var snapshot: Dictionary = core.private_snapshot(_sid, _owner)
	var state: RefCounted = core.get("_state")
	var warehouse_ids: Dictionary = {}
	for row: Dictionary in snapshot.get("warehouse_buffers", []):
		warehouse_ids[str(row.facility_id)] = true
	var factory: Dictionary = _zero_totals()
	var warehouse: Dictionary = _zero_totals()
	for stock: Dictionary in snapshot.get("stocks", []):
		if stock.get("product_id") != _product:
			continue
		var totals: Dictionary = warehouse if warehouse_ids.has(str(stock.facility_id)) else factory
		for field in totals:
			totals[field] += int(stock.get(field, 0))
	var factory_residual: int = int(factory.produced_quanta) - int(factory.available_quanta) - int(factory.sold_quanta) - int(factory.destroyed_quanta) - int(factory.transferred_quanta)
	var warehouse_residual: int = int(warehouse.received_quanta) - int(warehouse.available_quanta) - int(warehouse.sold_quanta) - int(warehouse.destroyed_quanta) - int(warehouse.transferred_quanta)
	var combined_residual: int = int(factory.produced_quanta) - int(factory.available_quanta) - int(warehouse.available_quanta) - int(factory.sold_quanta) - int(warehouse.sold_quanta) - int(factory.destroyed_quanta) - int(warehouse.destroyed_quanta)
	return {"current_tick": int(state.get("current_tick")), "world_tick": int(state.get("world_tick")), "counts": _counts(core),
		"factory": factory, "warehouse": warehouse, "own_color_lifetime_gdp_milli": int((snapshot.get("gdp_totals_milli", {}) as Dictionary).get(_color, 0)),
		"own_color_completed_window_gdp_milli": int((snapshot.get("completed_gdp_milli", {}) as Dictionary).get(_color, 0)),
		"factory_conservation_residual": factory_residual, "warehouse_conservation_residual": warehouse_residual, "combined_conservation_residual": combined_residual}

func _zero_totals() -> Dictionary:
	return {"available_quanta": 0, "produced_quanta": 0, "sold_quanta": 0, "destroyed_quanta": 0, "received_quanta": 0, "transferred_quanta": 0}

func _interval(begin: Dictionary, end: Dictionary) -> Dictionary:
	return {"current_tick_start": begin.current_tick, "current_tick_end": end.current_tick, "world_tick_start": begin.world_tick, "world_tick_end": end.world_tick,
		"world_ticks": int(end.world_tick) - int(begin.world_tick),
		"own_color_lifetime_gdp_gain_milli": int(end.own_color_lifetime_gdp_milli) - int(begin.own_color_lifetime_gdp_milli),
		"factory_produced_quanta": int(end.factory.produced_quanta) - int(begin.factory.produced_quanta),
		"factory_sold_quanta": int(end.factory.sold_quanta) - int(begin.factory.sold_quanta),
		"warehouse_sold_quanta": int(end.warehouse.sold_quanta) - int(begin.warehouse.sold_quanta),
		"warehouse_received_quanta": int(end.warehouse.received_quanta) - int(begin.warehouse.received_quanta),
		"all_own_selected_SKU_sold_quanta": int(end.factory.sold_quanta) + int(end.warehouse.sold_quanta) - int(begin.factory.sold_quanta) - int(begin.warehouse.sold_quanta)}
func _report(payload: Dictionary, ticks_a: int, ticks_b: int, a: Array, b: Array, final_fp_a: String, final_fp_b: String, installs: Array) -> Dictionary:
	for index in range(a.size()):
		if not _check(a[index].current_tick == b[index].current_tick and a[index].world_tick == b[index].world_tick, "endpoint_" + str(index) + "_exact_current_world_clock"):
			return _failed()
		for endpoint: Dictionary in [a[index], b[index]]:
			if not _check(endpoint.factory_conservation_residual == 0 and endpoint.warehouse_conservation_residual == 0 and endpoint.combined_conservation_residual == 0, "endpoint_" + str(index) + "_physical_stock_conservation"):
				return _failed()
	var phase_a_with: Dictionary = _interval(a[0], a[1])
	var phase_a_hold: Dictionary = _interval(b[0], b[1])
	var phase_b_with: Dictionary = _interval(a[1], a[2])
	var phase_b_hold: Dictionary = _interval(b[1], b[2])
	if not _check(int(phase_a_with.warehouse_received_quanta) > 0 and int(phase_a_with.warehouse_sold_quanta) == 0, "phase_A_actual_automatic_ingress_without_sale"):
		return _failed()
	if not _check(int(phase_b_with.warehouse_sold_quanta) > 0 and int(a[2].factory.available_quanta) == 0 and int(b[2].factory.available_quanta) == 0 and _first_warehouse_sale_tick > int(a[1].world_tick), "phase_B_actual_automatic_sale_after_factory_buffers_exhausted"):
		return _failed()
	var total_with: Dictionary = _interval(a[0], a[2])
	var total_hold: Dictionary = _interval(b[0], b[2])
	var gdp_delta: int = int(total_with.own_color_lifetime_gdp_gain_milli) - int(total_hold.own_color_lifetime_gdp_gain_milli)
	var sold_delta: int = int(total_with.all_own_selected_SKU_sold_quanta) - int(total_hold.all_own_selected_SKU_sold_quanta)
	var produced_delta: int = int(total_with.factory_produced_quanta) - int(total_hold.factory_produced_quanta)
	return {"schema": REPORT_SCHEMA, "accepted": true, "reason_code": "strict_same_S0_native_pair_completed",
		"model_only": true, "actual_Main_causal_comparison": false, "whole_match_ROI": false, "player_save_claim": false,
		"input_schema": str(payload.schema), "source_section_fingerprint": str(payload.section_wire_fingerprint), "config_fingerprint": str(payload.section.config_fingerprint),
		"source_session_match_owners_fingerprint": WIRE.fingerprint([payload.section.session_id, payload.section.match_id, payload.section.owner_ids]),
		"source_state_fingerprint": WIRE.fingerprint(payload.section.state), "source_inventory_fingerprint": WIRE.fingerprint(payload.section.inventory),
		"actual_build_fact_fingerprint": WIRE.fingerprint(payload.actual_warehouse), "actual_build_routes_fingerprint": WIRE.fingerprint(payload.actual_warehouse_routes),
		"actual_build_proof_fingerprint": _binary_fp(payload.actual_build_cost_proof), "actual_purchase_proof_fingerprint": _binary_fp(payload.actual_purchase),
		"source_current_tick": int(payload.section.state.current_tick), "source_world_tick": int(payload.section.state.world_tick),
		"actual_commit_current_tick": int(payload.actual_commit_current_tick), "actual_commit_world_tick": int(payload.actual_commit_world_tick),
		"source_real_kernel_tick": int(payload.real_kernel_tick), "source_real_batch": int(payload.real_batch), "actual_draw_batch": int(payload.actual_draw_batch),
		"phase_A_world_ticks": ticks_a, "phase_B_world_ticks": ticks_b, "single_step_world_ticks": 1,
		"first_model_automatic_warehouse_sale_world_tick": _first_warehouse_sale_tick, "first_model_automatic_warehouse_sale_receipt_fingerprint": _first_warehouse_sale_receipt_fingerprint,
		"phase_A": {"with_warehouse": phase_a_with, "hold_warehouse_card": phase_a_hold},
		"phase_B": {"with_warehouse": phase_b_with, "hold_warehouse_card": phase_b_hold},
		"total": {"with_warehouse": total_with, "hold_warehouse_card": total_hold},
		"endpoints": {"with_warehouse": a, "hold_warehouse_card": b},
		"differences_with_minus_hold": {"own_color_lifetime_gdp_gain_milli": gdp_delta, "all_own_selected_SKU_sold_quanta": sold_delta, "factory_produced_quanta": produced_delta},
		"outcome_flags": {"warehouse_automatically_ingressed": int(total_with.warehouse_received_quanta) > 0, "warehouse_automatically_sold": int(total_with.warehouse_sold_quanta) > 0, "incremental_sale_volume_positive": sold_delta > 0, "incremental_lifetime_GDP_positive": gdp_delta > 0, "extra_factory_production_positive": produced_delta > 0},
		"model_assumptions": ["Original S0 state/config/inventory identical including stocks, GDP, card IDs and all frozen other owners.", "From S0 to actual commit clocks both branches advance on frozen S0 facts without warehouse; this is a detached clock anchor, not reconstructed live construction duration.", "Only Build branch adds the actual committed warehouse fact and its actual routes, through public replace_facts. No invented stock or demand.", "Phase A original 2P1D; Phase B both reserve/commit original two owned, available SKU cards into original market at exactly same clock.", "No AI, DBG, public batch, fees, victory threshold or other Owner domains are advanced in this model.", "GDP uses own-color lifetime increase; rolling-window GDP is a separate endpoint, not the benefit numerator."],
		"costs_not_modelled_in_native_section": {"warehouse_purchase_cash_both": 1, "build_assets_with": 1, "build_assets_hold": 0, "build_action_slots_with": 1, "build_action_slots_hold": 0, "cost_difference_not_erased": true, "net_whole_game_ROI_not_computed": true},
		"actual_main_mutations_by_model": 0, "issued_checkpoint_capture_by_model": 0, "original_capture_cache_side_effect_declared": int(payload.get("issued_checkpoint_capture_count", 0)),
		"late_D_install_pair_fingerprints": installs, "final_section_fingerprints": {"with_warehouse": final_fp_a, "hold_warehouse_card": final_fp_b},
		"checks": _checks.duplicate(true), "check_count": _checks.size(), "privacy": "No raw NativeSection, private other-owner cards/ledgers, source card IDs or receipts in report."}

func _binary_fp(value: Variant) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes(value))
	return context.finish().hex_encode()

func _check(value: bool, name: String) -> bool:
	_checks.append({"check": name, "passed": value})
	if not value and _failure.is_empty():
		_failure = name
	return value

func _failed() -> Dictionary:
	return {"schema": REPORT_SCHEMA, "accepted": false, "reason_code": _failure if not _failure.is_empty() else "pair_rejected", "model_only": true,
		"actual_Main_causal_comparison": false, "whole_match_ROI": false, "actual_main_mutations_by_model": 0, "checks": _checks.duplicate(true), "check_count": _checks.size()}