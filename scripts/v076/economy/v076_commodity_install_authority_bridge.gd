extends RefCounted

## The runtime owner binds native goods inventory to the selected installation authority.
## A queued action keeps its original target until batch settlement.
const WIRE = preload("v076_commodity_wire.gd")
const INVENTORY = preload("v076_commodity_inventory_transaction.gd")
const SOURCE = preload("v076_commodity_native_source_adapter.gd")
const STANDARD_TRADE = preload("v076_standard_trade_authority.gd")
const BINDING_FIELDS := ["owner_id", "card", "facility", "mode"]
const VIEW_FIELDS := ["accepted", "reason_code", "replayed", "owner_player_id", "batch_id", "native_revision", "cards"]
const PROOF_FIELDS := ["schema", "session_id", "operation_id", "owner_player_id", "instance_id", "transition", "expected_card_fingerprint", "result_card_fingerprint", "native_revision"]
const TRANSITION_FIELDS := ["instance_id", "expected_locked", "next_locked", "remove"]
const CORE_METHODS := ["private_snapshot", "sync_inventory", "reserve_install", "commit_install", "release_install", "capture_checkpoint", "restore_checkpoint"]
const NATIVE_METHODS := ["commodity_install_authority_view", "commodity_install_capture_checkpoint", "commodity_install_restore_checkpoint", "commodity_install_apply_transition"]

var _core: Object
var _native: Object
var _session_id: String = ""
var _owner_ids: Array = []
var _holds: Dictionary = {}
var _issued: Dictionary = {}
var _blocked: bool = false


func bind_session(core: Object, native_port: Object, session_id: String, owner_ids: Array) -> Dictionary:
	if not _session_id.is_empty():
		return WIRE.outcome(false, "commodity_install_requires_fresh_bridge_instance")
	if not WIRE.identifier(session_id) or not WIRE.string_list(owner_ids) \
			or not _has_methods(core, CORE_METHODS) or not _has_methods(native_port, NATIVE_METHODS):
		return WIRE.outcome(false, "commodity_install_native_port_missing")
	for owner_id in owner_ids:
		var view := _call(core, "private_snapshot", [session_id, owner_id])
		if not _accepted(view) or view.get("owner_id") != owner_id:
			return WIRE.outcome(false, "commodity_install_core_session_not_ready")
	_core = core
	_native = native_port
	_session_id = session_id
	_owner_ids = owner_ids.duplicate()
	_holds = {}
	_issued = {}
	_blocked = false
	return WIRE.outcome(true, "commodity_install_bridge_candidate_bound", {"production_ready": false})


func sync_native_owner(owner_id: String) -> Dictionary:
	if not _ready(owner_id):
		return WIRE.outcome(false, "commodity_install_bridge_not_ready")
	for held in _holds.values():
		if held.owner_id == owner_id:
			return WIRE.outcome(false, "native_sync_waits_for_install_escrow")
	var view := _call(_native, "commodity_install_authority_view", [_session_id, owner_id])
	if not WIRE.closed(view, VIEW_FIELDS) or not _accepted(view) \
			or not WIRE.identifier(view.owner_player_id) or view.owner_player_id != owner_id or not WIRE.integer(view.batch_id, 1) \
			or not WIRE.integer(view.native_revision, 0) or typeof(view.cards) != TYPE_ARRAY:
		return WIRE.outcome(false, "commodity_install_invalid_native_view")
	return _call(_core, "sync_inventory", [_session_id, owner_id, view.batch_id, view.native_revision, view.cards])


func plan_reserve(request_id: String, binding: Dictionary) -> Dictionary:
	# Pure predeclaration for a native compound lock scope. It grants no hold,
	# spends no action, and does not substitute for actual reserve validation.
	if not _valid_binding(binding) or not _ready(binding.owner_id) or not WIRE.identifier(request_id):
		return WIRE.outcome(false, "commodity_install_invalid_queue_binding")
	var reservation_id := INVENTORY.reservation_id_for({"session_id": _session_id, "request_id": request_id, "owner_id": binding.owner_id, "instance_id": binding.card.instance_id})
	if reservation_id.is_empty():
		return WIRE.outcome(false, "commodity_install_invalid_reservation_identity")
	var transition := {"instance_id": binding.card.instance_id, "expected_locked": false, "next_locked": true, "remove": false}
	return WIRE.outcome(true, "commodity_install_reserve_plan_ready", {"reservation_id": reservation_id, "operation": {"operation_id": _native_operation_id("reserve", reservation_id), "expected_card": binding.card.duplicate(true), "transition": transition}})


func reserve_bound_install(request_id: String, binding: Dictionary) -> Dictionary:
	if not _valid_binding(binding) or not WIRE.identifier(request_id):
		return WIRE.outcome(false, "commodity_install_invalid_queue_binding")
	var owner_id: String = binding.owner_id
	if not _ready(owner_id):
		return WIRE.outcome(false, "commodity_install_bridge_not_ready")
	var current := _native_card_from_core(owner_id, binding.card.instance_id)
	# A reserve replay must retain the original unlocked queue binding. Only an
	# existing identical bridge hold can explain the current Core locked bit.
	if not current.is_empty() and current.locked and _holds.values().has(binding):
		current.locked = false
	if current != binding.card:
		return WIRE.outcome(false, "commodity_install_bound_source_changed")
	var checkpoint := capture_checkpoint()
	if not _accepted(checkpoint):
		return checkpoint
	var out := _call(_core, "reserve_install", [_session_id, request_id, owner_id, binding.card.instance_id, binding.facility.facility_id, binding.mode])
	if not _accepted(out):
		return _rollback_failure(checkpoint.checkpoint, out)
	var expected_binding := {"owner_id": owner_id, "card_instance_id": binding.card.instance_id, "facility": binding.facility, "mode": binding.mode}
	if typeof(out.get("target_binding")) != TYPE_DICTIONARY \
			or out.target_binding != expected_binding or not WIRE.identifier(out.get("reservation_id")):
		return _rollback_failure(checkpoint.checkpoint, WIRE.outcome(false, "commodity_install_bound_target_changed"))
	var reservation_id: String = out.reservation_id
	if out.replayed:
		if not _holds.has(reservation_id) or _holds[reservation_id] != binding:
			return _rollback_failure(checkpoint.checkpoint, WIRE.outcome(false, "commodity_install_bridge_journal_mismatch"))
		return _authority_result(out)
	var applied := _apply_native("reserve", reservation_id, binding.card, out.get("native_transition", {}))
	if not _accepted(applied):
		return _rollback_failure(checkpoint.checkpoint, applied)
	_holds[reservation_id] = binding.duplicate(true)
	return _authority_result(out, applied.receipt)


func commit_install(reservation_id: String) -> Dictionary:
	return _finish_install(reservation_id, true)


func release_install(reservation_id: String) -> Dictionary:
	return _finish_install(reservation_id, false)


func capture_checkpoint() -> Dictionary:
	if not _ready():
		return WIRE.outcome(false, "commodity_install_bridge_not_ready")
	var economy := _call(_core, "capture_checkpoint", [_session_id])
	var native := _call(_native, "commodity_install_capture_checkpoint", [_session_id])
	if not _accepted(economy) or not _accepted(native) \
			or typeof(economy.get("checkpoint")) != TYPE_DICTIONARY \
			or typeof(native.get("checkpoint")) != TYPE_DICTIONARY \
			or not WIRE.pure(economy.checkpoint) or not WIRE.pure(native.checkpoint):
		return WIRE.outcome(false, "commodity_install_joint_checkpoint_unavailable")
	var packet := {"schema": "v076.commodity_install_joint_checkpoint.v1", "session_id": _session_id, "core": economy.checkpoint.duplicate(true), "native": native.checkpoint.duplicate(true), "holds": _holds.duplicate(true)}
	_issued[WIRE.fingerprint(packet)] = true
	return WIRE.outcome(true, "commodity_install_joint_checkpoint_captured", {"checkpoint": packet})


func restore_checkpoint(checkpoint: Dictionary) -> Dictionary:
	# In-instance rollback only. This is NOT a save/load or checkpoint import API.
	if not is_instance_valid(_core) or not is_instance_valid(_native) \
			or not WIRE.closed(checkpoint, ["schema", "session_id", "core", "native", "holds"]) \
			or checkpoint.schema != "v076.commodity_install_joint_checkpoint.v1" \
			or checkpoint.session_id != _session_id or not _issued.has(WIRE.fingerprint(checkpoint)):
		return WIRE.outcome(false, "commodity_install_checkpoint_not_issued_here")
	# Attempt both restorations, including when one rejects; never hide a half rollback.
	var native := _call(_native, "commodity_install_restore_checkpoint", [_session_id, checkpoint.native])
	var economy := _call(_core, "restore_checkpoint", [_session_id, checkpoint.core])
	if not _accepted(native) or not _accepted(economy):
		_blocked = true
		return WIRE.outcome(false, "commodity_install_atomic_rollback_failed", {"requires_owner_recovery": true})
	_holds = checkpoint.holds.duplicate(true)
	_blocked = false
	return WIRE.outcome(true, "commodity_install_joint_checkpoint_restored")


func _finish_install(reservation_id: String, committing: bool) -> Dictionary:
	if not _ready() or not WIRE.identifier(reservation_id):
		return WIRE.outcome(false, "commodity_install_bridge_not_ready")
	var checkpoint := capture_checkpoint()
	if not _accepted(checkpoint):
		return checkpoint
	var method := "commit_install" if committing else "release_install"
	var out := _call(_core, method, [_session_id, reservation_id])
	if _accepted(out) and out.replayed:
		if _holds.has(reservation_id):
			return _rollback_failure(checkpoint.checkpoint, WIRE.outcome(false, "commodity_install_bridge_journal_mismatch"))
		return _authority_result(out)
	# Target invalidation is a rejected installation with an explicit release,
	# not a neutral rejection. Its native unlock must succeed atomically too.
	var transition_result: Dictionary = out
	if not _accepted(out):
		if not committing or typeof(out.get("release_receipt")) != TYPE_DICTIONARY:
			return _rollback_failure(checkpoint.checkpoint, out)
		transition_result = out.release_receipt
		if not _accepted(transition_result) or transition_result.replayed:
			return _rollback_failure(checkpoint.checkpoint, WIRE.outcome(false, "commodity_install_invalid_release_result"))
	if not _holds.has(reservation_id):
		return _rollback_failure(checkpoint.checkpoint, WIRE.outcome(false, "commodity_install_bound_source_missing"))
	var held: Dictionary = _holds[reservation_id]
	var expected_card: Dictionary = held.card.duplicate(true)
	expected_card.locked = true
	var kind := "consume" if committing and _accepted(out) else "release"
	var applied := _apply_native(kind, reservation_id, expected_card, transition_result.get("native_transition", {}))
	if not _accepted(applied):
		return _rollback_failure(checkpoint.checkpoint, applied)
	_holds.erase(reservation_id)
	return _authority_result(out, applied.receipt)


func _apply_native(kind: String, reservation_id: String, expected_card: Dictionary, transition: Dictionary) -> Dictionary:
	if not WIRE.closed(transition, TRANSITION_FIELDS) \
			or not WIRE.identifier(transition.instance_id) or transition.instance_id != expected_card.instance_id \
			or typeof(transition.expected_locked) != TYPE_BOOL or typeof(transition.next_locked) != TYPE_BOOL \
			or typeof(transition.remove) != TYPE_BOOL or transition.expected_locked != expected_card.locked:
		return WIRE.outcome(false, "commodity_install_invalid_native_transition")
	var required := {"reserve": [false, true, false], "release": [true, false, false], "consume": [true, true, true]}
	if not required.has(kind) or [transition.expected_locked, transition.next_locked, transition.remove] != required[kind]:
		return WIRE.outcome(false, "commodity_install_transition_kind_mismatch")
	var operation_id := _native_operation_id(kind, reservation_id)
	var result := _call(_native, "commodity_install_apply_transition", [_session_id, operation_id, expected_card.owner_player_id, expected_card.duplicate(true), transition.duplicate(true)])
	if not _accepted(result) or result.replayed or typeof(result.get("receipt")) != TYPE_DICTIONARY:
		return WIRE.outcome(false, "commodity_install_native_transition_not_committed")
	var receipt: Dictionary = result.receipt
	var next_card := expected_card.duplicate(true)
	next_card.locked = transition.next_locked
	var next_fingerprint: String = "" if transition.remove else WIRE.fingerprint(next_card)
	if not WIRE.closed(receipt, PROOF_FIELDS) \
			or not WIRE.identifier(receipt.schema) or not WIRE.identifier(receipt.session_id) \
			or not WIRE.identifier(receipt.operation_id) or not WIRE.identifier(receipt.owner_player_id) \
			or not WIRE.identifier(receipt.instance_id) or typeof(receipt.transition) != TYPE_DICTIONARY \
			or typeof(receipt.expected_card_fingerprint) != TYPE_STRING or typeof(receipt.result_card_fingerprint) != TYPE_STRING \
			or receipt.schema != "v076.dbg_commodity_transition_receipt.v1" \
			or receipt.session_id != _session_id or receipt.operation_id != operation_id \
			or receipt.owner_player_id != expected_card.owner_player_id \
			or receipt.instance_id != expected_card.instance_id or receipt.transition != transition \
			or receipt.expected_card_fingerprint != WIRE.fingerprint(expected_card) \
			or receipt.result_card_fingerprint != next_fingerprint or not WIRE.integer(receipt.native_revision, 0):
		return WIRE.outcome(false, "commodity_install_native_proof_mismatch")
	return WIRE.outcome(true, "commodity_install_native_proof_verified", {"receipt": receipt.duplicate(true)})


func _authority_result(out: Dictionary, receipt: Dictionary = {}) -> Dictionary:
	# Owner-only result; publish neither this native proof nor queue binding publicly.
	var result := out.duplicate(true)
	result.erase("native_transition")
	if result.get("release_receipt") is Dictionary:
		(result.release_receipt as Dictionary).erase("native_transition")
	if not receipt.is_empty():
		result["native_receipt"] = receipt.duplicate(true)
	return result


func _rollback_failure(checkpoint: Dictionary, cause: Dictionary) -> Dictionary:
	var restored := restore_checkpoint(checkpoint)
	if not _accepted(restored):
		return restored
	return WIRE.outcome(false, str(cause.get("reason_code", "commodity_install_transaction_rejected")), {"atomic_rollback_performed": true})


func _native_card_from_core(owner_id: String, instance_id: String) -> Dictionary:
	var view := _call(_core, "private_snapshot", [_session_id, owner_id])
	if not _accepted(view) or typeof(view.get("inventory")) != TYPE_DICTIONARY:
		return {}
	var inventory: Dictionary = view.inventory
	if typeof(inventory.get("cards")) != TYPE_ARRAY:
		return {}
	for card in inventory.cards:
		if INVENTORY.valid_native_card(card, owner_id) and card.instance_id == instance_id:
			return card.duplicate(true)
	return {}


func _valid_binding(binding: Dictionary) -> bool:
	if not WIRE.closed(binding, BINDING_FIELDS) or not WIRE.identifier(binding.owner_id) \
			or not INVENTORY.valid_native_card(binding.card, binding.owner_id) or binding.card.locked \
			or not WIRE.closed(binding.facility, SOURCE.FACILITY_NATIVE_FIELDS):
		return false
	for field in ["slot_id", "facility_id", "owner_id", "facility_type", "industry_id", "region_id"]:
		if not WIRE.identifier(binding.facility[field]):
			return false
	for field in ["facility_generation", "slot_generation", "region_revision", "rank", "damage_revision"]:
		if not WIRE.integer(binding.facility[field], 0, 1000000):
			return false
	return typeof(binding.mode) == TYPE_STRING and binding.mode in ["production", "demand"] \
		and binding.facility.owner_id == binding.owner_id and binding.facility.industry_id == binding.card.primary_color \
		and binding.facility.rank > 0 \
		and binding.facility.facility_type == ("factory" if binding.mode == "production" else "market")


func _ready(owner_id: String = "") -> bool:
	return not _blocked and is_instance_valid(_core) and is_instance_valid(_native) \
		and not _session_id.is_empty() and (owner_id.is_empty() or owner_id in _owner_ids)


func _has_methods(port: Object, methods: Array) -> bool:
	if not is_instance_valid(port):
		return false
	for method in methods:
		if not port.has_method(method):
			return false
	return true


func _call(port: Object, method: String, args: Array) -> Dictionary:
	if not is_instance_valid(port) or not port.has_method(method):
		return {}
	var result: Variant = port.callv(method, args)
	return result if typeof(result) == TYPE_DICTIONARY and WIRE.pure(result) else {}


func _accepted(out: Dictionary) -> bool:
	return typeof(out.get("accepted")) == TYPE_BOOL and bool(out.accepted) and typeof(out.get("reason_code")) == TYPE_STRING \
		and typeof(out.get("replayed")) == TYPE_BOOL


func _native_operation_id(kind: String, reservation_id: String) -> String:
	return "commodity.native." + WIRE.fingerprint([_session_id, kind, reservation_id])

# Facility placement uses native inventory transactions and the existing joint
# rollback bridge. Standard play has no dependency on the trial economy clock.
class StandardPlacements:
	extends RefCounted

	var inventory := INVENTORY.new()
	var session := ""
	var lookup_site: Callable
	var requests: Dictionary = {}
	var issued: Dictionary = {}

	# Sixty seconds at the authoritative 50 ms world step. Retain the fraction
	# per installation so small rates survive normal frame and phase boundaries.
	const WORK_TICKS_PER_MINUTE := 1200
	var work_tick := 0
	var raw_tick := 0
	var work_by_installation := {}
	var fresh_claims := {}
	var _rates := {}
	var _rates_dirty := true
	var _rate_slots: Array = []
	var _rate_damage := {}
	var _rate_sun := Vector3.ZERO
	var _neighbors := {}
	var _map_revision := ""
	var _direct_pairs: Array = []
	var _direct_pairs_dirty := true
	var trade := STANDARD_TRADE.new()
	var _due_sale_receipts: Array = []

	func begin(id: String, match_id: String, owners: Array, lookup: Callable, map_receipt: Dictionary = {}, match_seed: int = 0, price_policy: Dictionary = {}) -> Dictionary:
		if not session.is_empty() or not lookup.is_valid():
			return WIRE.outcome(false, "standard_placement_registration_invalid")
		var started: Dictionary = inventory.begin_session(id, match_id, owners)
		if started.accepted:
			var map_rev := str(map_receipt.get("map_fingerprint", ""))
			var trade_ready: Dictionary = trade.begin(id, match_seed, map_rev, price_policy)
			if not bool(trade_ready.get("accepted", false)):
				return trade_ready
			session = id
			lookup_site = lookup
			_neighbors = (map_receipt.get("adjacency_graph", {}) as Dictionary).duplicate(true)
			_map_revision = map_rev
			_due_sale_receipts = []
		return started

	func private_snapshot(id: String, viewer: String) -> Dictionary:
		var view := inventory.private_snapshot(id, viewer)
		if not view.accepted:
			return view
		return WIRE.outcome(true, "standard_placement_inventory", {"owner_id":viewer, "inventory":view,
			"work_world_tick":work_tick, "fresh_work_claims":_owner_fresh_claims(viewer)})

	func sync_inventory(id: String, actor: String, batch: int, revision: int, cards: Array) -> Dictionary:
		var adapted := SOURCE.native_commodity_rows(actor, cards)
		if not adapted.accepted:
			return adapted
		return inventory.sync_owner(id, actor, batch, revision, adapted.cards)

	func reserve_install(id: String, request: String, actor: String, card_id: String, facility_id: String, mode: String) -> Dictionary:
		if id != session or session.is_empty():
			return WIRE.outcome(false, "invalid_session_identity")
		var prior: Dictionary = requests.get(request, {})
		if not prior.is_empty():
			var target: Dictionary = prior.target
			if target.owner_id != actor or target.card_instance_id != card_id or target.facility.facility_id != facility_id or target.mode != mode:
				return WIRE.outcome(false, "install_request_id_binding_collision")
			var replay := inventory.reserve(id, request, actor, card_id)
			if replay.accepted:
				replay["target_binding"] = target.duplicate(true)
			return replay
		var card := inventory.card_for_owner(id, actor, card_id)
		var site: Dictionary = lookup_site.call(facility_id)
		if card.is_empty() or site.is_empty() or site.owner_id != actor or site.industry_id != card.primary_color:
			return WIRE.outcome(false, "install_requires_owned_same_color_factory_or_market")
		var expected := "production" if site.facility_type == "factory" else "demand"
		if site.facility_type not in ["factory","market"] or expected != mode:
			return WIRE.outcome(false, "commodity_install_mode_invalid")
		var terms := SOURCE.standard_installation_terms(card.commodity_id, card.level, card.primary_color)
		if terms.is_empty():
			return WIRE.outcome(false, "standard_commodity_card_terms_missing")
		var reserved := inventory.reserve(id, request, actor, card_id)
		if reserved.accepted:
			var target := {"owner_id":actor,"card_instance_id":card_id,"facility":site.duplicate(true),"mode":mode}
			requests[request] = {"target":target,"reservation_id":reserved.reservation_id,"terms":terms}
			reserved["target_binding"] = target.duplicate(true)
		return reserved

	func commit_install(id: String, reservation_id: String) -> Dictionary:
		var record := inventory.reservation(id, reservation_id)
		if record.is_empty() or not requests.has(record.request_id):
			return WIRE.outcome(false, "unknown_commodity_reservation")
		var original: Dictionary = requests[record.request_id].target.facility
		if record.status == "reserved" and lookup_site.call(original.facility_id) != original:
			var released := inventory.release(id, reservation_id)
			return WIRE.outcome(false, "bound_install_target_changed_card_released", {"release_receipt":released})
		var committed := inventory.commit(id, reservation_id)
		if committed.accepted:
			var installation_id := "commodity.install." + reservation_id
			committed["installation_id"] = installation_id
			if not work_by_installation.has(installation_id):
				var item: Dictionary = requests[record.request_id]
				work_by_installation[installation_id] = {"owner_id":item.target.owner_id,
					"facility_id":original.facility_id, "region_id":original.region_id,
					"commodity_id":item.terms.commodity_id, "mode":item.target.mode,
					"total_milliunits":0, "remainder":0}
				_rates_dirty = true
				_direct_pairs_dirty = true
		return committed

	func release_install(id: String, reservation_id: String) -> Dictionary:
		return inventory.release(id, reservation_id)


	func advance_standard_work(id: String, tick: int, world: int, slots: Array, sun: Vector3, damage_state: Dictionary, read_regions: Callable) -> bool:
		if id != session or session.is_empty():
			return false
		if tick == raw_tick and world == work_tick:
			return true
		if tick != raw_tick + 1 or world < work_tick or world > work_tick + 1:
			return false
		fresh_claims.clear()
		raw_tick = tick
		if world == work_tick:
			return true
		work_tick = world
		if work_by_installation.is_empty():
			return true
		# The runtime replaces its slot array and damage snapshot on publish.
		# Solar direction and committed installations can change independently.
		if _rates_dirty or not is_same(slots, _rate_slots) or not is_same(damage_state, _rate_damage) or sun != _rate_sun:
			var actors := {}
			for work: Dictionary in work_by_installation.values():
				actors[work.owner_id] = true
			var regions: Array = read_regions.call()
			_rates.clear()
			for actor: String in actors:
				for row: Dictionary in player_projection(actor, slots, regions).placements:
					var rate: Variant = row.get("site_rate_milliunits_per_minute")
					if typeof(rate) == TYPE_INT and rate > 0:
						_rates[row.installation_id] = rate
			_rate_slots = slots
			_rate_damage = damage_state
			_rate_sun = sun
			_rates_dirty = false
		for installation_id: String in _rates:
			var work: Dictionary = work_by_installation[installation_id]
			var numerator := int(work.remainder) + int(_rates[installation_id])
			var due := numerator / WORK_TICKS_PER_MINUTE
			work.remainder = numerator % WORK_TICKS_PER_MINUTE
			work.total_milliunits += due
			if due > 0:
				fresh_claims[installation_id] = due
		if _direct_pairs_dirty:
			_rebuild_direct_pairs()
		_due_sale_receipts = trade.advance_world_tick(work_tick, work_by_installation, fresh_claims, _direct_pairs, lookup_site)
		return true

	func drain_due_sale_receipts(id: String) -> Array:
		if id != session or session.is_empty():
			return []
		var out := _due_sale_receipts.duplicate(true)
		_due_sale_receipts.clear()
		return out

	func record_settled_sale_receipt(id: String, receipt: Dictionary, credits_before: int = -1, remainder_before: int = -1, credits_after: int = -1, remainder_after: int = -1) -> Dictionary:
		if id != session or session.is_empty():
			return WIRE.outcome(false, "invalid_session_identity")
		return trade.record_settled_sale_receipt(receipt, credits_before, remainder_before, credits_after, remainder_after)

	func public_market_snapshot() -> Dictionary:
		return trade.public_market_snapshot()

	func public_actual_flow_snapshot(commodity_id: String = "") -> Dictionary:
		return trade.public_actual_flow_snapshot(commodity_id)

	func route_geometry_by_route_id() -> Dictionary:
		return trade.route_geometry_by_route_id()

	func region_commodity_gdp_cents() -> Dictionary:
		return trade.region_commodity_gdp_cents()

	func owner_sales_snapshot(actor_id: String) -> Array:
		return trade.owner_sales_snapshot(actor_id)

	func trade_debug_snapshot() -> Dictionary:
		return trade.debug_snapshot()

	func _rebuild_direct_pairs() -> void:
		_direct_pairs_dirty = false
		_direct_pairs.clear()
		if _map_revision.is_empty() or _neighbors.is_empty():
			return
		# Price books use the installed product; the map filter uses its acquisition card ID.
		# Both endpoints retain their authored terms through checkpoint restoration.
		var installed_products := {}
		for request: Dictionary in requests.values():
			var installation_id := "commodity.install." + str(request.reservation_id)
			if work_by_installation.has(installation_id):
				installed_products[installation_id] = request.terms.product_id
		var ids := work_by_installation.keys()
		ids.sort()
		var markets_by_sku := {}
		for key: String in ids:
			var market: Dictionary = work_by_installation[key]
			if market.mode == "demand" and _neighbors.has(market.region_id):
				if not markets_by_sku.has(market.commodity_id):
					markets_by_sku[market.commodity_id] = []
				markets_by_sku[market.commodity_id].append(key)
		for key: String in ids:
			var factory: Dictionary = work_by_installation[key]
			var product_id: String = installed_products.get(key, "")
			if product_id.is_empty() or factory.mode != "production" or not _neighbors.has(factory.region_id):
				continue
			for target_id: String in markets_by_sku.get(factory.commodity_id, []):
				if installed_products.get(target_id) != product_id:
					continue
				var market: Dictionary = work_by_installation[target_id]
				var route := RouteNetworkRuntimeController.direct_route_candidate(factory.region_id, market.region_id, _neighbors[factory.region_id], _map_revision)
				if not route.is_empty():
					_direct_pairs.append({"supply_installation_id":key, "demand_installation_id":target_id, "commodity_id":factory.commodity_id, "product_id":product_id, "route":route})

	## Internal settlement input. Candidate pairs can share supply or demand.
	func direct_work_candidates(id: String, world: int) -> Array:
		var pairs := []
		if id != session or session.is_empty() or world != work_tick or fresh_claims.size() < 2:
			return pairs
		for candidate: Dictionary in _direct_pairs:
			var offer: int = fresh_claims.get(candidate.supply_installation_id, 0)
			var request: int = fresh_claims.get(candidate.demand_installation_id, 0)
			if offer > 0 and request > 0:
				var pair := candidate.duplicate(true)
				pair["world_tick"] = world
				pair["offered_milliunits"] = offer
				pair["requested_milliunits"] = request
				pairs.append(pair)
		return pairs

	func visible_work_totals(id: String, viewer: String, region: String, installations: Array) -> Dictionary:
		var totals := {}
		if id != session or session.is_empty() or viewer.is_empty() or region.is_empty():
			return totals
		for key: String in installations:
			var work: Dictionary = work_by_installation.get(key, {})
			if work.get("owner_id") != viewer or work.get("region_id") != region:
				continue
			var site: Dictionary = lookup_site.call(work.facility_id)
			if site.get("owner_id") == viewer and site.get("region_id") == region:
				totals[key] = int(work.total_milliunits)
		return totals

	func _owner_fresh_claims(viewer: String) -> Array:
		var visible := []
		for installation_id: String in fresh_claims:
			var work: Dictionary = work_by_installation[installation_id]
			if work.owner_id == viewer:
				visible.append({"installation_id":installation_id, "facility_id":work.facility_id,
					"region_id":work.region_id, "commodity_id":work.commodity_id, "mode":work.mode,
					"world_tick":work_tick, "milliunits":fresh_claims[installation_id]})
		return visible

	func player_projection(actor: String, slots: Array = [], regions: Array = []) -> Dictionary:
		var placements: Array = []
		var outcomes: Array = []
		for request_id: String in requests:
			var item: Dictionary = requests[request_id]
			var target: Dictionary = item.target
			if target.owner_id != actor:
				continue
			var status: String = inventory.reservation(session, item.reservation_id).get("status", "")
			if status not in ["committed", "released"]:
				continue
			var original: Dictionary = target.facility
			outcomes.append({"action_id":request_id,"status":status,"region_id":original.region_id,
				"product_id":item.terms.product_id})
			if status != "committed":
				continue
			var site: Dictionary = lookup_site.call(original.facility_id)
			# Installed card terms last until this facility is destroyed. Damage,
			# repairs and upgrades revise the same facility and keep its identity.
			if site.get("facility_id") != original.facility_id or site.get("owner_id") != actor \
					or site.get("slot_id") != original.slot_id or site.get("facility_type") != original.facility_type \
					or site.get("industry_id") != original.industry_id:
				continue
			var installation_id := "commodity.install." + str(item.reservation_id)
			var work: Dictionary = work_by_installation.get(installation_id, {})
			placements.append({"installation_id":installation_id, "work_total_milliunits":work.get("total_milliunits",0), "facility_id":original.facility_id,
				"slot_id":original.slot_id,"region_id":original.region_id,"mode":target.mode,
				"commodity_id":item.terms.commodity_id,"product_id":item.terms.product_id,"level":item.terms.level,
				"units_per_minute":item.terms.units_per_minute})
		SOURCE.bind_standard_work_rates(placements, slots, regions, actor)
		return {"placements":placements,"outcomes":outcomes}

	func capture_checkpoint(id: String) -> Dictionary:
		if session.is_empty() or id != session:
			return WIRE.outcome(false, "invalid_session_identity")
		var packet := {"session_id":id,"inventory":inventory.capture_state(),"requests":requests.duplicate(true),
			"work":work_by_installation.duplicate(true), "claims":fresh_claims.duplicate(), "raw_tick":raw_tick, "work_tick":work_tick,
			"trade":trade.capture_checkpoint(), "due_sale_receipts":_due_sale_receipts.duplicate(true)}
		issued[WIRE.fingerprint(packet)] = true
		return WIRE.outcome(true, "standard_placement_checkpoint", {"checkpoint":packet})

	func restore_checkpoint(id: String, packet: Dictionary) -> Dictionary:
		if session.is_empty() or id != session or packet.get("session_id") != id or not issued.has(WIRE.fingerprint(packet)):
			return WIRE.outcome(false, "checkpoint_not_issued_by_this_session_instance")
		var restored := inventory.restore_state(packet.inventory)
		if restored.accepted:
			var trade_restored: Dictionary = trade.restore_checkpoint(packet.get("trade", {}))
			if not bool(trade_restored.get("accepted", false)):
				return trade_restored
			requests = packet.requests.duplicate(true)
			work_by_installation = packet.work.duplicate(true)
			fresh_claims = packet.claims.duplicate()
			raw_tick = packet.raw_tick
			work_tick = packet.work_tick
			_due_sale_receipts = (packet.get("due_sale_receipts", []) as Array).duplicate(true)
			_rates.clear()
			_rates_dirty = true
			_rebuild_direct_pairs()
		return restored
