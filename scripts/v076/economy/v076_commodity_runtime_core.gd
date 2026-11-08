extends RefCounted

## Session-local candidate commodity authority. Native facts and consumed-card
## proposals are supplied by the existing Owner bridge. Warehouse buffering is
## explicit chapter-candidate data; this Core never changes standard-mode rules.
const WIRE = preload("v076_commodity_wire.gd")
const CONFIG = preload("v076_commodity_runtime_config.gd")
const INVENTORY = preload("v076_commodity_inventory_transaction.gd")
const SOURCE = preload("v076_commodity_native_source_adapter.gd")
const SCHEMA := "v076.commodity_economy_isolated.v2"
const STATE_FIELDS := [
	"schema", "session_id", "match_id", "owner_ids", "current_tick", "world_tick",
	"facts_revision", "facts_fingerprint", "facilities", "warehouse_buffers", "warehouse_rates", "routes", "installations", "bindings",
	"stocks", "sale_receipts", "transfer_receipts", "gdp_totals_milli", "gdp_remainders", "locks", "last_clock_result",
]
const MAX_TRANSFER_RECEIPTS := 64
const INSTALL_FIELDS := [
	"installation_id", "reservation_id", "owner_id", "card_instance_id", "commodity_id",
	"product_id", "primary_color", "level", "facility_id", "facility_generation", "mode", "status", "rate_remainder",
]
const STOCK_FIELDS := ["owner_id", "facility_id", "facility_generation", "product_id", "primary_color", "available_quanta", "produced_quanta", "sold_quanta", "destroyed_quanta", "received_quanta", "transferred_quanta"]
const SALE_FIELDS := [
	"sale_id", "world_tick", "seller_owner_id", "buyer_owner_id", "product_id", "primary_color",
	"source_facility_id", "demand_facility_id", "route_id", "quantity_quanta", "gdp_milli",
]
const WAREHOUSE_RATE_FIELDS := ["warehouse_id", "facility_generation", "owner_id", "primary_color", "region_id", "slot_generation", "profile_source_ref", "ingress_remainder", "egress_remainder"]
const TRANSFER_FIELDS := [
	"transfer_id", "world_tick", "owner_id", "product_id", "primary_color", "source_facility_id",
	"source_facility_generation", "warehouse_id", "warehouse_generation", "quantity_quanta",
]
const BINDING_FIELDS := ["owner_id", "card_instance_id", "facility", "mode"]
const LOCK_FIELDS := ["owner_id", "batch_id", "locked_world_tick", "frozen_gdp_milli", "status"]

class EconomyState:
	extends RefCounted
	var session_id: String = ""
	var match_id: String = ""
	var owner_ids: Array = []
	var current_tick: int = -1
	var world_tick: int = 0
	var facts_revision: int = -1
	var facts_fingerprint: String = ""
	var facilities: Dictionary = {}
	var warehouse_buffers: Dictionary = {}
	var warehouse_rates: Dictionary = {}
	var routes: Dictionary = {}
	var installations: Dictionary = {}
	var bindings: Dictionary = {}
	var stocks: Dictionary = {}
	var sale_receipts: Array = []
	var transfer_receipts: Array = []
	var gdp_totals_milli: Dictionary = {}
	var gdp_remainders: Dictionary = {}
	var locks: Dictionary = {}
	var last_clock_result: Dictionary = {}

var _state := EconomyState.new()
var _config = CONFIG.new()
var _inventory = INVENTORY.new()
var _production_index: Dictionary = {}
var _demand_index: Dictionary = {}
var _stock_index: Dictionary = {}
var _sorted_route_ids: Array = []
var _sorted_warehouse_route_ids: Array = []
var _sorted_warehouse_ids: Array = []
var _issued_checkpoint_fingerprints: Dictionary = {}


func begin_session(session_id: String, match_id: String, owner_ids: Array, config: Dictionary, initial_world_tick: int = 0) -> Dictionary:
	if not WIRE.identifier(session_id) or not WIRE.identifier(match_id) or not WIRE.string_list(owner_ids) \
			or not WIRE.integer(initial_world_tick, 0):
		return WIRE.outcome(false, "invalid_session_identity")
	var new_config = CONFIG.new()
	var configured: Dictionary = new_config.configure(config)
	if not configured.accepted:
		return configured
	var fresh := EconomyState.new()
	fresh.session_id = session_id
	fresh.match_id = match_id
	fresh.owner_ids = owner_ids.duplicate()
	fresh.world_tick = initial_world_tick
	for owner in owner_ids:
		fresh.gdp_totals_milli[owner] = WIRE.zero_colors(new_config.colors)
	var inventory = INVENTORY.new()
	var initialized: Dictionary = inventory.begin_session(session_id, match_id, owner_ids)
	if not initialized.accepted:
		return initialized
	_state = fresh
	_config = new_config
	_inventory = inventory
	_issued_checkpoint_fingerprints = {}
	_rebuild_indexes()
	return WIRE.outcome(true, "new_isolated_economy_session", {"execution_route": config.execution_route, "config_fingerprint": _config.config_fingerprint})


func sync_inventory(session_id: String, owner_id: String, batch_id: int, native_revision: int, native_cards: Array) -> Dictionary:
	if not _valid_owner(session_id, owner_id):
		return WIRE.outcome(false, "invalid_inventory_viewer")
	var adapted: Dictionary = SOURCE.native_commodity_rows(owner_id, native_cards)
	if not adapted.accepted:
		return adapted
	for card in adapted.cards:
		var definition: Dictionary = _config.definition_for(card.commodity_id, card.level)
		if definition.is_empty():
			return WIRE.outcome(false, "commodity_not_in_explicit_config")
		if card.level != definition.level or card.primary_color != definition.primary_color:
			return WIRE.outcome(false, "native_commodity_definition_mismatch")
	return _inventory.sync_owner(session_id, owner_id, batch_id, native_revision, adapted.cards)


func replace_facts(session_id: String, facts_revision: int, at_world_tick: int, facilities: Array, routes: Array, warehouse_buffers: Array = []) -> Dictionary:
	if not _valid_session(session_id) or not WIRE.integer(facts_revision, 0) or at_world_tick != _state.world_tick:
		return WIRE.outcome(false, "facts_must_join_last_processed_world_tick")
	var validated := _validate_facts(facilities, routes, warehouse_buffers)
	if not validated.accepted:
		return validated
	var fingerprint := WIRE.fingerprint({"facilities": validated.facilities, "routes": validated.routes, "warehouse_buffers": validated.warehouse_buffers})
	if facts_revision == _state.facts_revision:
		if fingerprint != _state.facts_fingerprint:
			return WIRE.outcome(false, "same_facts_revision_changed")
		return WIRE.replay(WIRE.outcome(true, "economy_facts_already_joined"))
	if facts_revision < _state.facts_revision:
		return WIRE.outcome(false, "facts_revision_reversed")
	_state.facilities = validated.facilities
	_state.warehouse_buffers = validated.warehouse_buffers
	_state.routes = validated.routes
	_state.facts_revision = facts_revision
	_state.facts_fingerprint = fingerprint
	var invalidated: Array = []
	for installation_id in _state.installations:
		var installation: Dictionary = _state.installations[installation_id]
		if installation.status == "active" and not _installation_has_live_facility(installation):
			installation.status = "facility_invalidated"
			invalidated.append(installation_id)
	for stock in _state.stocks.values():
		if not _stock_has_live_facility(stock):
			stock.destroyed_quanta += stock.available_quanta
			stock.available_quanta = 0
	_join_warehouse_rate_facts()
	_trim_warehouse_capacity()
	_rebuild_indexes()
	return WIRE.outcome(true, "economy_facts_joined", {"invalidated_installation_count": invalidated.size()})


func reserve_install(session_id: String, request_id: String, owner_id: String, card_instance_id: String, facility_id: String, mode: String) -> Dictionary:
	if not _valid_owner(session_id, owner_id) or mode not in ["production", "demand"]:
		return WIRE.outcome(false, "invalid_install_request")
	var existing_binding: Dictionary = _state.bindings.get(request_id, {})
	if not existing_binding.is_empty():
		if existing_binding.owner_id != owner_id or existing_binding.card_instance_id != card_instance_id \
				or existing_binding.facility.facility_id != facility_id or existing_binding.mode != mode:
			return WIRE.outcome(false, "install_request_id_binding_collision")
		var repeated: Dictionary = _inventory.reserve(session_id, request_id, owner_id, card_instance_id)
		if repeated.accepted:
			repeated["target_binding"] = existing_binding.duplicate(true)
		return repeated
	var card: Dictionary = _inventory.card_for_owner(session_id, owner_id, card_instance_id)
	if card.is_empty() or not _state.facilities.has(facility_id):
		return WIRE.outcome(false, "commodity_or_facility_not_available")
	var facility: Dictionary = _state.facilities[facility_id]
	var binding := {"owner_id": owner_id, "card_instance_id": card_instance_id, "facility": SOURCE.installation_binding(facility), "mode": mode}
	if not existing_binding.is_empty() and existing_binding != binding:
		return WIRE.outcome(false, "install_request_id_binding_collision")
	if not _legal_install_target(owner_id, card, facility, mode):
		return WIRE.outcome(false, "install_requires_owned_same_color_factory_or_market")
	var reserved: Dictionary = _inventory.reserve(session_id, request_id, owner_id, card_instance_id)
	if not reserved.accepted:
		return reserved
	if not reserved.replayed:
		_state.bindings[request_id] = binding
	reserved["target_binding"] = binding.duplicate(true)
	return reserved


func commit_install(session_id: String, reservation_id: String) -> Dictionary:
	if not _valid_session(session_id):
		return WIRE.outcome(false, "invalid_session_identity")
	var reservation: Dictionary = _inventory.reservation(session_id, reservation_id)
	if reservation.is_empty():
		return WIRE.outcome(false, "unknown_commodity_reservation")
	var installation_id := "commodity.install." + reservation_id
	if reservation.status == "committed" and _state.installations.has(installation_id):
		return WIRE.replay(WIRE.outcome(true, "commodity_install_committed", {"installation_id": installation_id}))
	if reservation.status != "reserved" or not _state.bindings.has(reservation.request_id):
		return WIRE.outcome(false, "commodity_install_reservation_not_active")
	var binding: Dictionary = _state.bindings[reservation.request_id]
	var facility_id: String = binding.facility.facility_id
	if not _state.facilities.has(facility_id) \
			or SOURCE.installation_binding(_state.facilities[facility_id]) != binding.facility \
			or not _legal_install_target(reservation.owner_id, reservation.card, _state.facilities[facility_id], binding.mode):
		var released: Dictionary = _inventory.release(session_id, reservation_id)
		return WIRE.outcome(false, "bound_install_target_changed_card_released", {"release_receipt": released})
	var committed: Dictionary = _inventory.commit(session_id, reservation_id)
	if not committed.accepted:
		return committed
	var definition: Dictionary = _config.definition_for(reservation.card.commodity_id, reservation.card.level)
	_state.installations[installation_id] = {
		"installation_id": installation_id, "reservation_id": reservation_id, "owner_id": reservation.owner_id,
		"card_instance_id": reservation.card_instance_id, "commodity_id": reservation.card.commodity_id,
		"product_id": definition.product_id, "primary_color": definition.primary_color, "level": definition.level,
		"facility_id": facility_id, "facility_generation": binding.facility.facility_generation,
		"mode": binding.mode, "status": "active", "rate_remainder": 0,
	}
	if binding.mode == "production":
		var stock_id := _stock_id(reservation.owner_id, facility_id, binding.facility.facility_generation, definition.product_id)
		if not _state.stocks.has(stock_id):
			_state.stocks[stock_id] = {
				"owner_id": reservation.owner_id, "facility_id": facility_id, "facility_generation": binding.facility.facility_generation, "product_id": definition.product_id,
				"primary_color": definition.primary_color, "available_quanta": 0,
				"produced_quanta": 0, "sold_quanta": 0, "destroyed_quanta": 0,
				"received_quanta": 0, "transferred_quanta": 0,
			}
	_rebuild_indexes()
	return WIRE.outcome(true, "commodity_install_committed", {"installation_id": installation_id, "native_transition": committed.native_transition})


func release_install(session_id: String, reservation_id: String) -> Dictionary:
	if not _valid_session(session_id):
		return WIRE.outcome(false, "invalid_session_identity")
	return _inventory.release(session_id, reservation_id)


func advance_world(session_id: String, current_tick: int, world_tick: int, facts_revision: int) -> Dictionary:
	if not _valid_session(session_id) or not WIRE.integer(current_tick, 0) or not WIRE.integer(world_tick, 0) \
			or world_tick > current_tick or facts_revision != _state.facts_revision or facts_revision < 0:
		return WIRE.outcome(false, "invalid_authoritative_world_clock")
	if current_tick == _state.current_tick and world_tick == _state.world_tick:
		return WIRE.replay(_state.last_clock_result)
	if current_tick <= _state.current_tick or world_tick < _state.world_tick:
		return WIRE.outcome(false, "economy_clock_reversed")
	var delta := world_tick - _state.world_tick
	if _state.current_tick >= 0 and delta > current_tick - _state.current_tick:
		return WIRE.outcome(false, "world_tick_delta_exceeds_raw_tick_delta")
	if delta > _config.max_catchup_ticks:
		return WIRE.outcome(false, "economy_catchup_exceeds_explicit_limit")
	var receipts: Array = []
	var transfers: Array = []
	var produced_quanta := 0
	var sold_quanta := 0
	var transferred_quanta := 0
	var transfer_receipt_count := 0
	for tick in range(_state.world_tick + 1, world_tick + 1):
		var tick_result := _advance_one_world_tick(tick)
		produced_quanta += tick_result.produced_quanta
		sold_quanta += tick_result.sold_quanta
		receipts.append_array(tick_result.sale_receipts)
		for transfer in tick_result.transfer_receipts:
			_append_recent_transfer(transfers, transfer)
		transferred_quanta += tick_result.transferred_quanta
		transfer_receipt_count += tick_result.transfer_receipt_count
	_state.current_tick = current_tick
	_state.world_tick = world_tick
	_prune_receipts()
	var result := WIRE.outcome(true, "economy_world_advanced" if delta > 0 else "world_frozen_or_unchanged", {
		"current_tick": current_tick, "world_tick": world_tick, "advanced_world_ticks": delta,
		"produced_quanta": produced_quanta, "sold_quanta": sold_quanta, "sale_receipts": receipts,
		"transferred_quanta": transferred_quanta, "transfer_receipts": transfers, "transfer_receipt_count": transfer_receipt_count,
	})
	_state.last_clock_result = result.duplicate(true)
	return result


func lock_gdp(session_id: String, batch_id: String, owner_id: String) -> Dictionary:
	if not _valid_owner(session_id, owner_id) or not WIRE.identifier(batch_id):
		return WIRE.outcome(false, "invalid_gdp_lock_identity")
	var key := _lock_key(owner_id, batch_id)
	if _state.locks.has(key):
		var existing: Dictionary = _state.locks[key]
		return WIRE.replay(WIRE.outcome(true, "gdp_already_frozen", {"frozen_gdp_milli": existing.frozen_gdp_milli.duplicate(true)}))
	for record in _state.locks.values():
		if record.owner_id == owner_id and record.status == "locked":
			return WIRE.outcome(false, "owner_gdp_already_locked_for_other_batch")
	var snapshot := _completed_gdp_milli(owner_id)
	_state.locks[key] = {"owner_id": owner_id, "batch_id": batch_id, "locked_world_tick": _state.world_tick, "frozen_gdp_milli": snapshot, "status": "locked"}
	return WIRE.outcome(true, "gdp_frozen_for_batch", {"frozen_gdp_milli": snapshot.duplicate(true), "locked_world_tick": _state.world_tick})


func complete_batch(session_id: String, batch_id: String, owner_id: String, public_resolved: bool, private_pending_count: int) -> Dictionary:
	if not _valid_owner(session_id, owner_id) or not WIRE.identifier(batch_id):
		return WIRE.outcome(false, "invalid_gdp_completion_identity")
	var key := _lock_key(owner_id, batch_id)
	if not _state.locks.has(key):
		return WIRE.outcome(false, "batch_gdp_was_not_locked")
	var record: Dictionary = _state.locks[key]
	if record.status == "released":
		return WIRE.replay(WIRE.outcome(true, "gdp_batch_boundary_already_released", {"released_once": false, "frozen_gdp_milli": record.frozen_gdp_milli.duplicate(true)}))
	if not public_resolved or private_pending_count != 0:
		return WIRE.outcome(false, "gdp_waits_for_public_and_private_settlement")
	_state.locks[key].status = "released"
	return WIRE.outcome(true, "gdp_batch_boundary_released", {
		"released_once": true, "frozen_gdp_milli": record.frozen_gdp_milli.duplicate(true),
		"asset_write_performed": false,
	})


func completed_gdp_for_owner(session_id: String, owner_id: String) -> Dictionary:
	# Narrow private quote source; computation and window semantics are unchanged.
	if not _valid_owner(session_id, owner_id):
		return WIRE.outcome(false, "invalid_economy_viewer")
	return WIRE.outcome(true, "economy_owner_completed_gdp", {"gdp_milli": _completed_gdp_milli(owner_id)})


func active_installations_for_authority(session_id: String) -> Dictionary:
	# Trusted Owner facts adapter only; never bind to viewer/public projections.
	if not _valid_session(session_id):
		return WIRE.outcome(false, "invalid_session_identity")
	var installations: Array = []
	for row in _state.installations.values():
		var installation: Dictionary = row
		if installation.status == "active":
			installations.append({
				"facility_id": installation.facility_id, "product_id": installation.product_id,
				"mode": installation.mode, "owner_id": installation.owner_id,
			})
	return WIRE.outcome(true, "economy_active_installations_for_authority", {"installations": installations})


func private_snapshot(session_id: String, viewer_id: String) -> Dictionary:
	if not _valid_owner(session_id, viewer_id):
		return WIRE.outcome(false, "invalid_economy_viewer")
	var installations: Array = []
	var stocks: Array = []
	var receipts: Array = []
	var locks: Array = []
	var warehouse_buffers: Array = []
	var warehouse_rates: Array = []
	var transfers: Array = []
	for warehouse in _state.warehouse_buffers.values():
		if warehouse.owner_id == viewer_id:
			warehouse_buffers.append(warehouse.duplicate(true))
	for rate in _state.warehouse_rates.values():
		if _state.warehouse_buffers.has(rate.warehouse_id) and _state.warehouse_buffers[rate.warehouse_id].owner_id == viewer_id:
			warehouse_rates.append(rate.duplicate(true))
	for receipt in _state.transfer_receipts:
		if receipt.owner_id == viewer_id:
			transfers.append(receipt.duplicate(true))
	for installation in _state.installations.values():
		if installation.owner_id == viewer_id:
			installations.append(installation.duplicate(true))
	for stock in _state.stocks.values():
		if stock.owner_id == viewer_id:
			stocks.append(stock.duplicate(true))
	for receipt in _state.sale_receipts:
		if receipt.seller_owner_id == viewer_id:
			# The buyer's private demand installation/card IDs are never projected.
			receipts.append({
				"sale_id": receipt.sale_id, "world_tick": receipt.world_tick, "seller_owner_id": viewer_id,
				"product_id": receipt.product_id, "primary_color": receipt.primary_color,
				"source_facility_id": receipt.source_facility_id, "quantity_quanta": receipt.quantity_quanta, "gdp_milli": receipt.gdp_milli,
			})
	for record in _state.locks.values():
		if record.owner_id == viewer_id:
			locks.append(record.duplicate(true))
	return WIRE.outcome(true, "economy_owner_private_snapshot", {
		"schema": SCHEMA, "owner_id": viewer_id, "world_tick": _state.world_tick,
		"inventory": _inventory.private_snapshot(session_id, viewer_id), "installations": installations,
		"stocks": stocks, "sale_receipts": receipts, "locks": locks,
		"warehouse_buffers": warehouse_buffers, "warehouse_rates": warehouse_rates, "transfer_receipts": transfers,
		"gdp_totals_milli": _state.gdp_totals_milli[viewer_id].duplicate(true), "completed_gdp_milli": _completed_gdp_milli(viewer_id),
	})


func public_snapshot(session_id: String) -> Dictionary:
	if not _valid_session(session_id):
		return WIRE.outcome(false, "invalid_session_identity")
	# Identical for worlds differing only in uninstalled private cards, stocks, GDP,
	# commodity definitions, installation identities, or privately selected routes.
	return WIRE.outcome(true, "economy_public_clock_only", {"schema": SCHEMA, "world_tick": _state.world_tick})


func capture_checkpoint(session_id: String) -> Dictionary:
	if not _valid_session(session_id):
		return WIRE.outcome(false, "invalid_session_identity")
	var state := _state_dto()
	var payload := {"schema": "v076.commodity_isolated_checkpoint.v2", "session_id": session_id, "config_fingerprint": _config.config_fingerprint, "state": state, "inventory": _inventory.capture_state()}
	var fingerprint := WIRE.fingerprint(payload)
	_issued_checkpoint_fingerprints[fingerprint] = true
	return WIRE.outcome(true, "economy_checkpoint_captured", {"checkpoint": payload, "fingerprint": fingerprint})


func restore_checkpoint(session_id: String, checkpoint: Dictionary) -> Dictionary:
	# This is an in-instance rollback interface, not a player save/import API.
	# A fresh scene/session may not restore another instance's private ledgers.
	if not _issued_checkpoint_fingerprints.has(WIRE.fingerprint(checkpoint)):
		return WIRE.outcome(false, "checkpoint_not_issued_by_this_session_instance")
	if not _valid_session(session_id) or not WIRE.closed(checkpoint, ["schema", "session_id", "config_fingerprint", "state", "inventory"]) \
			or checkpoint.schema != "v076.commodity_isolated_checkpoint.v2" or checkpoint.session_id != session_id \
			or checkpoint.config_fingerprint != _config.config_fingerprint \
			or typeof(checkpoint.state) != TYPE_DICTIONARY or typeof(checkpoint.inventory) != TYPE_DICTIONARY \
			or not _validate_state(checkpoint.state):
		return WIRE.outcome(false, "invalid_economy_checkpoint")
	# Stage the inventory first so failure never partially restores the economy.
	var staged_inventory = INVENTORY.new()
	staged_inventory.begin_session(_state.session_id, _state.match_id, _state.owner_ids)
	var restored: Dictionary = staged_inventory.restore_state(checkpoint.inventory)
	if not restored.accepted:
		return restored
	if not _validate_joint_state(checkpoint.state, checkpoint.inventory):
		return WIRE.outcome(false, "commodity_checkpoint_ledgers_disagree")
	var fresh := EconomyState.new()
	for field in STATE_FIELDS:
		if field != "schema":
			fresh.set(field, checkpoint.state[field].duplicate(true) if typeof(checkpoint.state[field]) in [TYPE_ARRAY, TYPE_DICTIONARY] else checkpoint.state[field])
	_state = fresh
	_inventory = staged_inventory
	_rebuild_indexes()
	return WIRE.outcome(true, "economy_checkpoint_restored")


func _advance_one_world_tick(tick: int) -> Dictionary:
	var produced_quanta := 0
	var demand: Dictionary = {}
	var factory_ids: Array = _production_index.keys()
	factory_ids.sort()
	for facility_id in factory_ids:
		var facility: Dictionary = _state.facilities[facility_id]
		var candidates: Array = _production_index[facility_id]
		var remaining_capacity: int = facility.storage_capacity_quanta - _factory_stock_total(facility_id)
		for offset in range(candidates.size()):
			var installation: Dictionary = _state.installations[candidates[posmod(tick + offset, candidates.size())]]
			var output := _rate_amount(installation, facility, "production_numerator")
			var stored := mini(output, maxi(remaining_capacity, 0))
			var stock: Dictionary = _state.stocks[_stock_id(installation.owner_id, facility_id, installation.facility_generation, installation.product_id)]
			stock.available_quanta += stored
			stock.produced_quanta += stored
			remaining_capacity -= stored
			produced_quanta += stored
			# Capacity-blocked output is not produced; no invisible backlog or credit.
	for key in _demand_index:
		var amount := 0
		for installation_id in _demand_index[key]:
			var installation: Dictionary = _state.installations[installation_id]
			amount += _rate_amount(installation, _state.facilities[installation.facility_id], "demand_numerator")
		demand[key] = amount
	var budgets := _warehouse_tick_budgets()
	var receipts: Array = []
	var sold_quanta := 0
	# Preserve original direct-factory route ordering. New warehouse routes cannot
	# preempt fresh production or rotate the existing direct-order priority.
	for route_ids in [_sorted_route_ids, _sorted_warehouse_route_ids]:
		for offset in range(route_ids.size()):
			var route: Dictionary = _state.routes[route_ids[posmod(tick + offset, route_ids.size())]]
			var is_warehouse: bool = _state.warehouse_buffers.has(route.source_facility_id)
			var source: Dictionary = _state.warehouse_buffers[route.source_facility_id] if is_warehouse else _state.facilities[route.source_facility_id]
			var target: Dictionary = _state.facilities[route.demand_facility_id]
			var stock_id := _stock_id(source.owner_id, source.facility_id, source.facility_generation, route.product_id)
			var demand_id := _demand_key(target.facility_id, route.product_id)
			if not _state.stocks.has(stock_id) or not demand.has(demand_id):
				continue
			var stock: Dictionary = _state.stocks[stock_id]
			var quantity := mini(stock.available_quanta, mini(demand[demand_id], route.capacity_quanta_per_tick))
			if is_warehouse:
				quantity = mini(quantity, budgets[source.facility_id].egress)
			if quantity <= 0:
				continue
			var product: Dictionary = _config.products[route.product_id]
			var remainder_key := WIRE.fingerprint([source.owner_id, route.product_id])
			var prior_remainder: Dictionary = _state.gdp_remainders.get(remainder_key, {"owner_id": source.owner_id, "product_id": route.product_id, "remainder": 0})
			var value: int = quantity * product.sale_gdp_numerator + prior_remainder.remainder
			var gdp := WIRE.quotient(value, product.sale_gdp_denominator)
			_state.gdp_remainders[remainder_key] = {"owner_id": source.owner_id, "product_id": route.product_id, "remainder": value % product.sale_gdp_denominator}
			var sale := {
				"sale_id": "commodity.sale." + WIRE.fingerprint([_state.session_id, tick, route.route_id]),
				"world_tick": tick, "seller_owner_id": source.owner_id, "buyer_owner_id": target.owner_id,
				"product_id": route.product_id, "primary_color": product.primary_color,
				"source_facility_id": source.facility_id, "demand_facility_id": target.facility_id,
				"route_id": route.route_id, "quantity_quanta": quantity, "gdp_milli": gdp,
			}
			stock.available_quanta -= quantity
			stock.sold_quanta += quantity
			demand[demand_id] -= quantity
			if is_warehouse:
				budgets[source.facility_id].egress -= quantity
			_state.gdp_totals_milli[source.owner_id][product.primary_color] += gdp
			_state.sale_receipts.append(sale.duplicate(true))
			receipts.append(sale)
			sold_quanta += quantity
	# After actual orders: store only physical factory leftovers. Both ports share
	# the warehouse's per-tick budget across all SKUs/factories. No GDP on transfer.
	var transfers: Array = []
	var transferred_quanta := 0
	var transfer_receipt_count := 0
	for source_offset in range(factory_ids.size()):
		var source_id: String = factory_ids[posmod(tick + source_offset, factory_ids.size())]
		var source: Dictionary = _state.facilities[source_id]
		var stock_ids: Array = _stock_index.get(source_id, [])
		for stock_offset in range(stock_ids.size()):
			var stock_id: String = stock_ids[posmod(tick + stock_offset, stock_ids.size())]
			var stock: Dictionary = _state.stocks[stock_id]
			for offset in range(_sorted_warehouse_ids.size()):
				var warehouse: Dictionary = _state.warehouse_buffers[_sorted_warehouse_ids[posmod(tick + offset, _sorted_warehouse_ids.size())]]
				if warehouse.owner_id != source.owner_id or warehouse.industry_id != source.industry_id or warehouse.region_id != source.region_id:
					continue
				var quantity := mini(stock.available_quanta, mini(budgets[warehouse.facility_id].ingress, maxi(warehouse.capacity_quanta - _factory_stock_total(warehouse.facility_id), 0)))
				if quantity <= 0:
					continue
				var destination_id := _stock_id(warehouse.owner_id, warehouse.facility_id, warehouse.facility_generation, stock.product_id)
				if not _state.stocks.has(destination_id):
					_state.stocks[destination_id] = {
						"owner_id": warehouse.owner_id, "facility_id": warehouse.facility_id, "facility_generation": warehouse.facility_generation,
						"product_id": stock.product_id, "primary_color": stock.primary_color, "available_quanta": 0,
						"produced_quanta": 0, "sold_quanta": 0, "destroyed_quanta": 0, "received_quanta": 0, "transferred_quanta": 0,
					}
					if not _stock_index.has(warehouse.facility_id):
						_stock_index[warehouse.facility_id] = []
					_stock_index[warehouse.facility_id].append(destination_id)
					_stock_index[warehouse.facility_id].sort()
				var destination: Dictionary = _state.stocks[destination_id]
				stock.available_quanta -= quantity
				stock.transferred_quanta += quantity
				destination.available_quanta += quantity
				destination.received_quanta += quantity
				budgets[warehouse.facility_id].ingress -= quantity
				var receipt := {
					"transfer_id": "commodity.transfer." + WIRE.fingerprint([_state.session_id, tick, source.facility_id, source.facility_generation, warehouse.facility_id, warehouse.facility_generation, stock.product_id]),
					"world_tick": tick, "owner_id": source.owner_id, "product_id": stock.product_id, "primary_color": stock.primary_color,
					"source_facility_id": source.facility_id, "source_facility_generation": source.facility_generation,
					"warehouse_id": warehouse.facility_id, "warehouse_generation": warehouse.facility_generation, "quantity_quanta": quantity,
				}
				_append_recent_transfer(_state.transfer_receipts, receipt.duplicate(true))
				_append_recent_transfer(transfers, receipt)
				transfer_receipt_count += 1
				transferred_quanta += quantity
	return {"produced_quanta": produced_quanta, "sold_quanta": sold_quanta, "sale_receipts": receipts,
		"transferred_quanta": transferred_quanta, "transfer_receipts": transfers, "transfer_receipt_count": transfer_receipt_count}


func _append_recent_transfer(receipts: Array, receipt: Dictionary) -> void:
	receipts.append(receipt)
	if receipts.size() > MAX_TRANSFER_RECEIPTS:
		receipts.pop_front()


func _warehouse_tick_budgets() -> Dictionary:
	var budgets: Dictionary = {}
	for warehouse_id in _sorted_warehouse_ids:
		var warehouse: Dictionary = _state.warehouse_buffers[warehouse_id]
		var rate: Dictionary = _state.warehouse_rates[_warehouse_rate_key(warehouse_id, warehouse.facility_generation)]
		var ingress_value: int = warehouse.ingress_rate_numerator + rate.ingress_remainder
		var egress_value: int = warehouse.egress_rate_numerator + rate.egress_remainder
		budgets[warehouse_id] = {"ingress": WIRE.quotient(ingress_value, warehouse.rate_denominator), "egress": WIRE.quotient(egress_value, warehouse.rate_denominator)}
		rate.ingress_remainder = ingress_value % warehouse.rate_denominator
		rate.egress_remainder = egress_value % warehouse.rate_denominator
	return budgets


func _join_warehouse_rate_facts() -> void:
	var rates: Dictionary = {}
	for warehouse in _state.warehouse_buffers.values():
		var key := _warehouse_rate_key(warehouse.facility_id, warehouse.facility_generation)
		var prior: Dictionary = _state.warehouse_rates.get(key, {})
		if prior.is_empty() or prior.profile_source_ref != warehouse.profile_source_ref \
				or prior.owner_id != warehouse.owner_id or prior.primary_color != warehouse.industry_id \
				or prior.region_id != warehouse.region_id or prior.slot_generation != warehouse.slot_generation:
			prior = {"warehouse_id": warehouse.facility_id, "facility_generation": warehouse.facility_generation,
				"owner_id": warehouse.owner_id, "primary_color": warehouse.industry_id, "region_id": warehouse.region_id,
				"slot_generation": warehouse.slot_generation, "profile_source_ref": warehouse.profile_source_ref,
				"ingress_remainder": 0, "egress_remainder": 0}
		rates[key] = prior
	_state.warehouse_rates = rates


func _trim_warehouse_capacity() -> void:
	# A changed authorized capacity cannot leave stock exceeding physical space.
	# Existing invalidation policy discards overflow; no cash/GDP or mode swap.
	var stock_ids: Array = _state.stocks.keys()
	stock_ids.sort()
	for warehouse in _state.warehouse_buffers.values():
		var remaining: int = warehouse.capacity_quanta
		for stock_id in stock_ids:
			var stock: Dictionary = _state.stocks[stock_id]
			if stock.facility_id != warehouse.facility_id or stock.facility_generation != warehouse.facility_generation:
				continue
			var kept := mini(stock.available_quanta, remaining)
			stock.destroyed_quanta += stock.available_quanta - kept
			stock.available_quanta = kept
			remaining -= kept

func _rate_amount(installation: Dictionary, facility: Dictionary, field: String) -> int:
	var definition: Dictionary = _config.definition_for(installation.commodity_id, installation.level)
	var denominator: int = definition.rate_denominator * _config.throughput_scale
	var numerator: int = definition[field] * facility.throughput_numerator + installation.rate_remainder
	var amount := WIRE.quotient(numerator, denominator)
	installation.rate_remainder = numerator % denominator
	return amount


func _completed_gdp_milli(owner_id: String) -> Dictionary:
	var result := WIRE.zero_colors(_config.colors)
	for receipt in _state.sale_receipts:
		if receipt.seller_owner_id == owner_id and receipt.world_tick > _state.world_tick - _config.gdp_window_ticks:
			result[receipt.primary_color] += receipt.gdp_milli
	return result


func _prune_receipts() -> void:
	var keep: Array = []
	for receipt in _state.sale_receipts:
		if receipt.world_tick > _state.world_tick - _config.gdp_window_ticks:
			keep.append(receipt)
	_state.sale_receipts = keep
	var keep_transfers: Array = []
	for receipt in _state.transfer_receipts:
		if receipt.world_tick > _state.world_tick - _config.gdp_window_ticks:
			keep_transfers.append(receipt)
	# Transfer history is diagnostic, not GDP authority. Lifetime counters remain
	# complete; retain only a bounded recent window without retaining an unlimited
	# all-factory/all-SKU 20 Hz log in every checkpoint and viewer projection.
	while keep_transfers.size() > MAX_TRANSFER_RECEIPTS:
		keep_transfers.pop_front()
	_state.transfer_receipts = keep_transfers


func _validate_facts(facilities: Array, routes: Array, warehouse_buffers: Array = []) -> Dictionary:
	var facility_map: Dictionary = {}
	var route_map: Dictionary = {}
	var warehouse_map: Dictionary = {}
	var slots: Dictionary = {}
	for facility in facilities:
		if not SOURCE.valid_facility_fact(facility) or facility.owner_id not in _state.owner_ids \
				or facility.industry_id not in _config.colors or facility.throughput_denominator != _config.throughput_scale \
				or facility_map.has(facility.facility_id) or slots.has(facility.slot_id):
			return WIRE.outcome(false, "invalid_native_facility_facts")
		facility_map[facility.facility_id] = facility.duplicate(true)
		slots[facility.slot_id] = true
	for warehouse in warehouse_buffers:
		if not SOURCE.valid_warehouse_buffer_fact(warehouse) or warehouse.owner_id not in _state.owner_ids \
				or warehouse.industry_id not in _config.colors or warehouse_map.has(warehouse.facility_id) \
				or facility_map.has(warehouse.facility_id) or slots.has(warehouse.slot_id):
			return WIRE.outcome(false, "invalid_native_warehouse_buffer_facts")
		warehouse_map[warehouse.facility_id] = warehouse.duplicate(true)
		slots[warehouse.slot_id] = true
	for route in routes:
		if not SOURCE.valid_route_fact(route) or route_map.has(route.route_id) \
				or (not facility_map.has(route.source_facility_id) and not warehouse_map.has(route.source_facility_id)) or not facility_map.has(route.demand_facility_id) \
				or not _config.products.has(route.product_id):
			return WIRE.outcome(false, "invalid_explicit_route_facts")
		var source: Dictionary = warehouse_map[route.source_facility_id] if warehouse_map.has(route.source_facility_id) else facility_map[route.source_facility_id]
		var demand: Dictionary = facility_map[route.demand_facility_id]
		var color: String = _config.products[route.product_id].primary_color
		if source.facility_type not in ["factory", "warehouse"] or demand.facility_type != "market" \
				or source.industry_id != color or demand.industry_id != color \
				or (source.facility_type == "warehouse" and source.region_id != demand.region_id):
			return WIRE.outcome(false, "route_requires_same_product_industry_facilities")
		route_map[route.route_id] = route.duplicate(true)
	return WIRE.outcome(true, "economy_facts_valid", {"facilities": facility_map, "routes": route_map, "warehouse_buffers": warehouse_map})


func _legal_install_target(owner_id: String, card: Dictionary, facility: Dictionary, mode: String) -> bool:
	return facility.owner_id == owner_id and facility.industry_id == card.primary_color \
		and facility.facility_type == ("factory" if mode == "production" else "market") \
		and not _config.definition_for(card.commodity_id, card.level).is_empty()


func _installation_has_live_facility(installation: Dictionary) -> bool:
	if not _state.facilities.has(installation.facility_id):
		return false
	var facility: Dictionary = _state.facilities[installation.facility_id]
	return facility.facility_generation == installation.facility_generation \
		and facility.owner_id == installation.owner_id and facility.industry_id == installation.primary_color \
		and facility.facility_type == ("factory" if installation.mode == "production" else "market")


func _stock_has_live_facility(stock: Dictionary) -> bool:
	var is_warehouse: bool = _state.warehouse_buffers.has(stock.facility_id)
	if not is_warehouse and not _state.facilities.has(stock.facility_id):
		return false
	var facility: Dictionary = _state.warehouse_buffers[stock.facility_id] if is_warehouse else _state.facilities[stock.facility_id]
	return facility.owner_id == stock.owner_id and facility.facility_generation == stock.facility_generation \
		and facility.facility_type in ["factory", "warehouse"] and facility.industry_id == stock.primary_color

func _factory_stock_total(facility_id: String) -> int:
	var total := 0
	for stock_id in _stock_index.get(facility_id, []):
		total += _state.stocks[stock_id].available_quanta
	return total


func _rebuild_indexes() -> void:
	_production_index = {}
	_demand_index = {}
	_stock_index = {}
	for installation_id in _state.installations:
		var installation: Dictionary = _state.installations[installation_id]
		if installation.status != "active":
			continue
		var index: Dictionary = _production_index if installation.mode == "production" else _demand_index
		var key: String = installation.facility_id if installation.mode == "production" else _demand_key(installation.facility_id, installation.product_id)
		if not index.has(key):
			index[key] = []
		index[key].append(installation_id)
	for index in [_production_index, _demand_index]:
		for entries in index.values():
			entries.sort()
	for stock_id in _state.stocks:
		var stock: Dictionary = _state.stocks[stock_id]
		if not _stock_has_live_facility(stock):
			continue
		if not _stock_index.has(stock.facility_id):
			_stock_index[stock.facility_id] = []
		_stock_index[stock.facility_id].append(stock_id)
	_sorted_route_ids = []
	_sorted_warehouse_route_ids = []
	_sorted_warehouse_ids = _state.warehouse_buffers.keys()
	_sorted_warehouse_ids.sort()
	for stock_ids in _stock_index.values():
		stock_ids.sort()
	for route_id in _state.routes:
		var route: Dictionary = _state.routes[route_id]
		if _production_index.has(route.source_facility_id) and _demand_index.has(_demand_key(route.demand_facility_id, route.product_id)):
			_sorted_route_ids.append(route_id)
		elif _state.warehouse_buffers.has(route.source_facility_id) and _demand_index.has(_demand_key(route.demand_facility_id, route.product_id)):
			_sorted_warehouse_route_ids.append(route_id)
	_sorted_route_ids.sort()
	_sorted_warehouse_route_ids.sort()


func _state_dto() -> Dictionary:
	var dto := {"schema": SCHEMA}
	for field in STATE_FIELDS:
		if field == "schema":
			continue
		var value: Variant = _state.get(field)
		dto[field] = value.duplicate(true) if typeof(value) in [TYPE_ARRAY, TYPE_DICTIONARY] else value
	return dto


func _validate_state(dto: Dictionary) -> bool:
	if not WIRE.closed(dto, STATE_FIELDS) or dto.schema != SCHEMA or dto.session_id != _state.session_id \
			or dto.match_id != _state.match_id or dto.owner_ids != _state.owner_ids \
			or not WIRE.integer(dto.current_tick, -1) or not WIRE.integer(dto.world_tick, 0) \
			or not WIRE.integer(dto.facts_revision, -1) or typeof(dto.facts_fingerprint) != TYPE_STRING:
		return false
	for field in ["facilities", "warehouse_buffers", "warehouse_rates", "routes", "installations", "bindings", "stocks", "gdp_totals_milli", "gdp_remainders", "locks", "last_clock_result"]:
		if typeof(dto[field]) != TYPE_DICTIONARY:
			return false
	if typeof(dto.sale_receipts) != TYPE_ARRAY or typeof(dto.transfer_receipts) != TYPE_ARRAY:
		return false
	var facts := _validate_facts(dto.facilities.values(), dto.routes.values(), dto.warehouse_buffers.values())
	if not facts.accepted or facts.facilities != dto.facilities or facts.routes != dto.routes or facts.warehouse_buffers != dto.warehouse_buffers:
		return false
	if dto.facts_revision >= 0 and dto.facts_fingerprint != WIRE.fingerprint({"facilities": dto.facilities, "routes": dto.routes, "warehouse_buffers": dto.warehouse_buffers}):
		return false
	for installation_id in dto.installations:
		var row: Variant = dto.installations[installation_id]
		if not WIRE.closed(row, INSTALL_FIELDS) or row.installation_id != installation_id or row.owner_id not in dto.owner_ids \
				or not WIRE.identifier(row.commodity_id) or not WIRE.integer(row.level, 1, 3) or not WIRE.identifier(row.card_instance_id) \
				or not WIRE.identifier(row.reservation_id) or not WIRE.identifier(row.facility_id) \
				or not WIRE.integer(row.facility_generation, 0) or row.mode not in ["production", "demand"] \
				or row.status not in ["active", "facility_invalidated"] or not WIRE.integer(row.rate_remainder, 0, 1000000000000):
			return false
		var definition: Dictionary = _config.definition_for(row.commodity_id, row.level)
		if definition.is_empty() or row.product_id != definition.product_id or row.primary_color != definition.primary_color or row.level != definition.level \
				or row.rate_remainder >= definition.rate_denominator * _config.throughput_scale:
			return false
		if row.status == "active":
			if not dto.facilities.has(row.facility_id):
				return false
			var facility: Dictionary = dto.facilities[row.facility_id]
			if facility.facility_generation != row.facility_generation or facility.owner_id != row.owner_id \
					or facility.industry_id != row.primary_color \
					or facility.facility_type != ("factory" if row.mode == "production" else "market"):
				return false
	for stock_id in dto.stocks:
		var row: Variant = dto.stocks[stock_id]
		if not WIRE.closed(row, STOCK_FIELDS) or row.owner_id not in dto.owner_ids or not _config.products.has(row.product_id) \
				or row.primary_color != _config.products[row.product_id].primary_color \
				or not WIRE.integer(row.facility_generation, 0) \
				or stock_id != _stock_id(row.owner_id, row.facility_id, row.facility_generation, row.product_id):
			return false
		for field in ["available_quanta", "produced_quanta", "sold_quanta", "destroyed_quanta", "received_quanta", "transferred_quanta"]:
			if not WIRE.integer(row[field], 0, 9000000000000000):
				return false
		if row.produced_quanta + row.received_quanta != row.available_quanta + row.sold_quanta + row.destroyed_quanta + row.transferred_quanta:
			return false
		if row.available_quanta > 0:
			if not dto.facilities.has(row.facility_id) and not dto.warehouse_buffers.has(row.facility_id):
				return false
			var facility: Dictionary = dto.warehouse_buffers[row.facility_id] if dto.warehouse_buffers.has(row.facility_id) else dto.facilities[row.facility_id]
			if facility.owner_id != row.owner_id or facility.facility_generation != row.facility_generation \
					or facility.industry_id != row.primary_color or facility.facility_type not in ["factory", "warehouse"]:
				return false
	var seen_sales: Dictionary = {}
	var window_gdp: Dictionary = {}
	var window_sold: Dictionary = {}
	var lifetime_sold: Dictionary = {}
	for stock in dto.stocks.values():
		var key := WIRE.fingerprint([stock.owner_id, stock.facility_id, stock.product_id])
		lifetime_sold[key] = int(lifetime_sold.get(key, 0)) + stock.sold_quanta
	for owner in dto.owner_ids:
		window_gdp[owner] = WIRE.zero_colors(_config.colors)
	for row in dto.sale_receipts:
		if not WIRE.closed(row, SALE_FIELDS) or not WIRE.identifier(row.sale_id) or seen_sales.has(row.sale_id) \
				or row.seller_owner_id not in dto.owner_ids or row.buyer_owner_id not in dto.owner_ids \
				or not _config.products.has(row.product_id) or row.primary_color != _config.products[row.product_id].primary_color \
				or not WIRE.integer(row.quantity_quanta, 1) or not WIRE.integer(row.gdp_milli, 0, 9000000000000000) \
				or not WIRE.integer(row.world_tick, 1) or row.world_tick > dto.world_tick \
				or row.world_tick <= dto.world_tick - _config.gdp_window_ticks \
				or not _valid_sale_identity_and_value(row):
			return false
		seen_sales[row.sale_id] = true
		var key := WIRE.fingerprint([row.seller_owner_id, row.source_facility_id, row.product_id])
		window_sold[key] = int(window_sold.get(key, 0)) + row.quantity_quanta
		window_gdp[row.seller_owner_id][row.primary_color] += row.gdp_milli
	for key in window_sold:
		if window_sold[key] > int(lifetime_sold.get(key, 0)):
			return false
	for owner in dto.owner_ids:
		if not dto.gdp_totals_milli.has(owner) or not _valid_color_gdp(dto.gdp_totals_milli[owner]):
			return false
		for color in _config.colors:
			if window_gdp[owner][color] > dto.gdp_totals_milli[owner][color]:
				return false
	if dto.gdp_totals_milli.size() != dto.owner_ids.size():
		return false
	for key in dto.gdp_remainders:
		var remainder: Variant = dto.gdp_remainders[key]
		if not WIRE.closed(remainder, ["owner_id", "product_id", "remainder"]) or remainder.owner_id not in dto.owner_ids \
				or not _config.products.has(remainder.product_id) or key != WIRE.fingerprint([remainder.owner_id, remainder.product_id]) \
				or not WIRE.integer(remainder.remainder, 0, 1000000) \
				or remainder.remainder >= _config.products[remainder.product_id].sale_gdp_denominator:
			return false
	for key in dto.locks:
		var row: Variant = dto.locks[key]
		if not WIRE.closed(row, LOCK_FIELDS) or row.owner_id not in dto.owner_ids or not WIRE.identifier(row.batch_id) \
				or key != _lock_key(row.owner_id, row.batch_id) or row.status not in ["locked", "released"] \
				or not WIRE.integer(row.locked_world_tick, 0) or row.locked_world_tick > dto.world_tick \
				or not _valid_color_gdp(row.frozen_gdp_milli):
			return false
	for binding in dto.bindings.values():
		if not WIRE.closed(binding, BINDING_FIELDS) or binding.owner_id not in dto.owner_ids \
				or not WIRE.identifier(binding.card_instance_id) or binding.mode not in ["production", "demand"] \
				or not WIRE.closed(binding.facility, SOURCE.FACILITY_NATIVE_FIELDS):
			return false
	if dto.current_tick == -1:
		if not dto.last_clock_result.is_empty():
			return false
	else:
		if dto.world_tick > dto.current_tick \
				or not WIRE.closed(dto.last_clock_result, ["accepted", "reason_code", "replayed", "current_tick", "world_tick", "advanced_world_ticks", "produced_quanta", "sold_quanta", "sale_receipts", "transferred_quanta", "transfer_receipts", "transfer_receipt_count"]) \
				or dto.last_clock_result.accepted != true or dto.last_clock_result.replayed != false \
				or dto.last_clock_result.current_tick != dto.current_tick or dto.last_clock_result.world_tick != dto.world_tick \
				or dto.last_clock_result.reason_code not in ["economy_world_advanced", "world_frozen_or_unchanged"] \
				or typeof(dto.last_clock_result.sale_receipts) != TYPE_ARRAY or typeof(dto.last_clock_result.transfer_receipts) != TYPE_ARRAY:
			return false
		for field in ["advanced_world_ticks", "produced_quanta", "sold_quanta", "transferred_quanta", "transfer_receipt_count"]:
			if not WIRE.integer(dto.last_clock_result[field], 0, 9000000000000000):
				return false
		for receipt in dto.last_clock_result.sale_receipts:
			if not WIRE.closed(receipt, SALE_FIELDS) or receipt.seller_owner_id not in dto.owner_ids \
					or receipt.buyer_owner_id not in dto.owner_ids or not _config.products.has(receipt.product_id) \
					or receipt.primary_color != _config.products[receipt.product_id].primary_color \
					or not WIRE.integer(receipt.world_tick, 0) or receipt.world_tick > dto.world_tick \
					or not WIRE.integer(receipt.quantity_quanta, 1) or not WIRE.integer(receipt.gdp_milli, 0, 9000000000000000) \
					or not _valid_sale_identity_and_value(receipt):
				return false
	return _validate_warehouse_state(dto)


func _validate_warehouse_state(dto: Dictionary) -> bool:
	if dto.warehouse_rates.size() != dto.warehouse_buffers.size() or dto.transfer_receipts.size() > MAX_TRANSFER_RECEIPTS:
		return false
	for key in dto.warehouse_rates:
		var row: Variant = dto.warehouse_rates[key]
		if not WIRE.closed(row, WAREHOUSE_RATE_FIELDS) or not dto.warehouse_buffers.has(row.warehouse_id):
			return false
		var warehouse: Dictionary = dto.warehouse_buffers[row.warehouse_id]
		if key != _warehouse_rate_key(row.warehouse_id, warehouse.facility_generation) \
				or not WIRE.integer(row.facility_generation, 0, 1000000) or row.facility_generation != warehouse.facility_generation \
				or not WIRE.identifier(row.owner_id) or row.owner_id != warehouse.owner_id \
				or not WIRE.identifier(row.primary_color) or row.primary_color != warehouse.industry_id \
				or not WIRE.identifier(row.region_id) or row.region_id != warehouse.region_id \
				or not WIRE.integer(row.slot_generation, 0, 1000000) or row.slot_generation != warehouse.slot_generation \
				or row.profile_source_ref != warehouse.profile_source_ref \
				or not WIRE.integer(row.ingress_remainder, 0, warehouse.rate_denominator - 1) \
				or not WIRE.integer(row.egress_remainder, 0, warehouse.rate_denominator - 1):
			return false
	var received: Dictionary = {}
	var transferred: Dictionary = {}
	var stock_capacity: Dictionary = {}
	for stock in dto.stocks.values():
		var key := WIRE.fingerprint([stock.owner_id, stock.product_id])
		received[key] = int(received.get(key, 0)) + stock.received_quanta
		transferred[key] = int(transferred.get(key, 0)) + stock.transferred_quanta
		if stock.received_quanta > 0 and (stock.produced_quanta != 0 or stock.transferred_quanta != 0):
			return false
		if dto.warehouse_buffers.has(stock.facility_id):
			var warehouse: Dictionary = dto.warehouse_buffers[stock.facility_id]
			if warehouse.facility_generation == stock.facility_generation:
				if stock.produced_quanta != 0 or stock.transferred_quanta != 0:
					return false
				stock_capacity[stock.facility_id] = int(stock_capacity.get(stock.facility_id, 0)) + stock.available_quanta
		elif stock.available_quanta > 0 and stock.received_quanta != 0:
			return false
	for key in received:
		if received[key] != int(transferred.get(key, 0)):
			return false
	for key in transferred:
		if transferred[key] != int(received.get(key, 0)):
			return false
	for warehouse_id in stock_capacity:
		if stock_capacity[warehouse_id] > dto.warehouse_buffers[warehouse_id].capacity_quanta:
			return false
	var seen: Dictionary = {}
	var source_window: Dictionary = {}
	var destination_window: Dictionary = {}
	for row in dto.transfer_receipts:
		if not _valid_transfer_receipt(row, dto) or seen.has(row.transfer_id) \
				or row.world_tick <= dto.world_tick - _config.gdp_window_ticks:
			return false
		seen[row.transfer_id] = true
		var source_id := _stock_id(row.owner_id, row.source_facility_id, row.source_facility_generation, row.product_id)
		var target_id := _stock_id(row.owner_id, row.warehouse_id, row.warehouse_generation, row.product_id)
		source_window[source_id] = int(source_window.get(source_id, 0)) + row.quantity_quanta
		destination_window[target_id] = int(destination_window.get(target_id, 0)) + row.quantity_quanta
	for key in source_window:
		if source_window[key] > dto.stocks[key].transferred_quanta:
			return false
	for key in destination_window:
		if destination_window[key] > dto.stocks[key].received_quanta:
			return false
	if dto.current_tick >= 0:
		if dto.last_clock_result.transfer_receipts.size() > MAX_TRANSFER_RECEIPTS or dto.last_clock_result.transfer_receipt_count < dto.last_clock_result.transfer_receipts.size():
			return false
		var total := 0
		var last_seen: Dictionary = {}
		for row in dto.last_clock_result.transfer_receipts:
			if not _valid_transfer_receipt(row, dto) or last_seen.has(row.transfer_id):
				return false
			last_seen[row.transfer_id] = true
			total += row.quantity_quanta
		if total > dto.last_clock_result.transferred_quanta or (dto.last_clock_result.transfer_receipt_count == dto.last_clock_result.transfer_receipts.size() and total != dto.last_clock_result.transferred_quanta):
			return false
	return true


func _valid_transfer_receipt(row: Variant, dto: Dictionary) -> bool:
	if not WIRE.closed(row, TRANSFER_FIELDS) or row.owner_id not in dto.owner_ids \
			or not _config.products.has(row.product_id) or row.primary_color != _config.products[row.product_id].primary_color \
			or not WIRE.identifier(row.source_facility_id) or not WIRE.identifier(row.warehouse_id) \
			or row.source_facility_id == row.warehouse_id or not WIRE.integer(row.world_tick, 1) or row.world_tick > dto.world_tick \
			or not WIRE.integer(row.source_facility_generation, 0) or not WIRE.integer(row.warehouse_generation, 0) \
			or not WIRE.integer(row.quantity_quanta, 1, 9000000000000000):
		return false
	if row.transfer_id != "commodity.transfer." + WIRE.fingerprint([_state.session_id, row.world_tick, row.source_facility_id, row.source_facility_generation, row.warehouse_id, row.warehouse_generation, row.product_id]):
		return false
	var source_id := _stock_id(row.owner_id, row.source_facility_id, row.source_facility_generation, row.product_id)
	var target_id := _stock_id(row.owner_id, row.warehouse_id, row.warehouse_generation, row.product_id)
	return dto.stocks.has(source_id) and dto.stocks.has(target_id) \
		and dto.stocks[source_id].received_quanta == 0 and dto.stocks[target_id].produced_quanta == 0 \
		and dto.stocks[source_id].transferred_quanta >= row.quantity_quanta and dto.stocks[target_id].received_quanta >= row.quantity_quanta


func _valid_sale_identity_and_value(receipt: Dictionary) -> bool:
	if not WIRE.identifier(receipt.route_id) or not WIRE.identifier(receipt.source_facility_id) \
			or not WIRE.identifier(receipt.demand_facility_id) \
			or receipt.sale_id != "commodity.sale." + WIRE.fingerprint([_state.session_id, receipt.world_tick, receipt.route_id]):
		return false
	var product: Dictionary = _config.products[receipt.product_id]
	var numerator: int = receipt.quantity_quanta * product.sale_gdp_numerator
	var lower := WIRE.quotient(numerator, product.sale_gdp_denominator)
	# An integer conversion can carry only one unit from a prior sale remainder.
	var upper := lower + (1 if numerator % product.sale_gdp_denominator > 0 else 0)
	return receipt.gdp_milli >= lower and receipt.gdp_milli <= upper


func _validate_joint_state(economy: Dictionary, inventory: Dictionary) -> bool:
	var used_cards: Dictionary = {}
	var installed_reservations: Dictionary = {}
	for installation in economy.installations.values():
		if not inventory.reservations.has(installation.reservation_id) or used_cards.has(installation.card_instance_id):
			return false
		var reservation: Dictionary = inventory.reservations[installation.reservation_id]
		if reservation.status != "committed" or reservation.owner_id != installation.owner_id \
				or reservation.card_instance_id != installation.card_instance_id \
				or reservation.card.commodity_id != installation.commodity_id or reservation.card.level != installation.level \
				or reservation.card.primary_color != installation.primary_color \
				or inventory.retired.get(installation.card_instance_id, {}) != {"owner_id": installation.owner_id, "reason": "installed"}:
			return false
		if not economy.bindings.has(reservation.request_id):
			return false
		var binding: Dictionary = economy.bindings[reservation.request_id]
		if binding.owner_id != installation.owner_id or binding.card_instance_id != installation.card_instance_id \
				or binding.mode != installation.mode or binding.facility.facility_id != installation.facility_id \
				or binding.facility.facility_generation != installation.facility_generation:
			return false
		used_cards[installation.card_instance_id] = true
		installed_reservations[installation.reservation_id] = true
		if installation.mode == "production" and not economy.stocks.has(_stock_id(installation.owner_id, installation.facility_id, installation.facility_generation, installation.product_id)):
			return false
	for reservation_id in inventory.reservations:
		var reservation: Dictionary = inventory.reservations[reservation_id]
		if not economy.bindings.has(reservation.request_id):
			return false
		var binding: Dictionary = economy.bindings[reservation.request_id]
		if binding.owner_id != reservation.owner_id or binding.card_instance_id != reservation.card_instance_id \
				or binding.facility.owner_id != reservation.owner_id or binding.facility.industry_id != reservation.card.primary_color \
				or binding.facility.facility_type != ("factory" if binding.mode == "production" else "market"):
			return false
		if reservation.status == "committed" and not installed_reservations.has(reservation_id):
			return false
	for request_id in economy.bindings:
		if not inventory.request_journal.has(request_id):
			return false
	for stock in economy.stocks.values():
		if stock.received_quanta > 0:
			if stock.produced_quanta != 0 or stock.transferred_quanta != 0:
				return false
			continue
		var has_source_installation := false
		for installation in economy.installations.values():
			if installation.mode == "production" and installation.owner_id == stock.owner_id \
					and installation.facility_id == stock.facility_id and installation.facility_generation == stock.facility_generation \
					and installation.product_id == stock.product_id:
				has_source_installation = true
				break
		if not has_source_installation:
			return false
	return true


func _valid_color_gdp(value: Variant) -> bool:
	if not WIRE.closed(value, _config.colors):
		return false
	for amount in value.values():
		if not WIRE.integer(amount, 0, 9000000000000000):
			return false
	return true


func _valid_session(session_id: String) -> bool:
	return not session_id.is_empty() and session_id == _state.session_id


func _valid_owner(session_id: String, owner_id: String) -> bool:
	return _valid_session(session_id) and owner_id in _state.owner_ids


static func _stock_id(owner_id: String, facility_id: String, facility_generation: int, product_id: String) -> String:
	return "commodity.stock." + WIRE.fingerprint([owner_id, facility_id, facility_generation, product_id])


static func _warehouse_rate_key(warehouse_id: String, generation: int) -> String:
	return WIRE.fingerprint([warehouse_id, generation])


static func _demand_key(facility_id: String, product_id: String) -> String:
	return WIRE.fingerprint([facility_id, product_id])


static func _lock_key(owner_id: String, batch_id: String) -> String:
	return WIRE.fingerprint([owner_id, batch_id])
