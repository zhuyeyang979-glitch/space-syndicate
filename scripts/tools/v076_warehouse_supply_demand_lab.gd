extends RefCounted

# COMPONENT / BENCH CANDIDATE ONLY. No native Owner, DBG acquisition, save import,
# victory rewrite, cash grant, stock grant, or standard-mode activation.
# A host must name this teaching-laboratory setup explicitly; all installations
# below are synthetic component fixtures with real public catalogue SKU/rates.
const Core := preload("res://scripts/v076/economy/v076_commodity_runtime_core.gd")
const Profile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const WarehousePolicy := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
const Pool := preload("res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd")
const WIRE := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const SOURCE := preload("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd")
const SELLER := "fixture.warehouse_lab.seller"
const BUYER := "fixture.warehouse_lab.buyer"
const SESSION := "fixture.warehouse_lab.session"
const PRODUCT := "commodity.deep_sea_fungal_mat.rank_1"
const FACTORY := "fixture.warehouse_lab.factory"
const MARKET := "fixture.warehouse_lab.market"
const WAREHOUSE := "fixture.warehouse_lab.warehouse"
const REF := "fixture:warehouse_supply_demand_mini_v1"
const TICKS_PER_SECOND := 20
const SHORTAGE_START_SECOND := 90
const RELEASE_MODES := ["automatic", "hold"]

var core: RefCounted
var last_error: String = ""
var _second: int = 0
var _revision: int = 0
var _with_warehouse: bool = true
var _rank: int = 1
var _mode: String = "automatic"
var _total_demand: int = 0
var _production_count: int = 2
var _shortage_installations_committed: bool = false
var _journal: Array[Dictionary] = []

func begin(with_warehouse: bool, release_mode: String = "automatic", opening_production_count: int = 2) -> Dictionary:
	if release_mode not in RELEASE_MODES or opening_production_count not in [1, 2]:
		return _reject("release_mode_unknown")
	var profile := _actual_profile()
	if not profile.get("accepted", false):
		return profile
	core = Core.new()
	_second = 0
	_revision = 0
	_with_warehouse = with_warehouse
	_rank = 1
	_mode = release_mode
	_total_demand = 0
	_production_count = opening_production_count
	_shortage_installations_committed = false
	_journal = []
	var result: Dictionary = core.call("begin_session", SESSION, "fixture.warehouse_lab.match", [SELLER, BUYER], profile.config, 0)
	if not _ok(result):
		return result
	for actor in [SELLER, BUYER]:
		result = core.call("sync_inventory", SESSION, actor, 1, 1, _fixture_cards(actor))
		if not _ok(result):
			return result
	result = _join_facts()
	if not _ok(result):
		return result
	# Exactly the same acquired fixture cards/installations for every strategy.
	var actions := [[SELLER, 0, FACTORY, "production"], [BUYER, 0, MARKET, "demand"]]
	if _production_count == 2:
		actions.append([SELLER, 1, FACTORY, "production"])
	for action in actions:
		result = _install(action)
		if not _ok(result):
			return result
	return _accept("laboratory_begun", observation())

func add_second_production(actor_id: String) -> Dictionary:
	if core == null or actor_id != SELLER or _production_count != 1:
		return _reject("second_production_requires_own_uninstalled_fixture_card")
	var committed := _install([SELLER, 1, FACTORY, "production"])
	if not _ok(committed):
		return committed
	_production_count = 2
	_journal.append({"second": _second, "choice": "install_second_same_sku_production_card", "opportunity_cost": "card_unavailable_for_market_or_later_merge"})
	return _accept("second_production_card_committed", observation())
func set_release_mode(actor_id: String, mode: String) -> Dictionary:
	if core == null or actor_id != SELLER or mode not in RELEASE_MODES or not _with_warehouse:
		return _reject("release_requires_own_lab_warehouse_and_known_policy")
	if mode == _mode:
		return _accept("release_mode_unchanged", observation())
	var prior := _mode
	_mode = mode
	var joined := _join_facts()
	if not _ok(joined):
		_mode = prior
		return joined
	_journal.append({"second": _second, "choice": mode, "effect": "warehouse_outbound_route_capacity_only"})
	return _accept("release_mode_changed", observation())

func expand_to_rank_two(actor_id: String) -> Dictionary:
	# This Bench compares physical throughput only. The production host MUST first
	# finish legal purchase -> discard -> DBG -> bound UPGRADE -> asset 2 payment.
	# The candidate never calls this method a paid upgrade or credits fake costs.
	if core == null or actor_id != SELLER or not _with_warehouse or _rank != 1:
		return _reject("expansion_requires_own_l1_lab_warehouse")
	_rank = 2
	var joined := _join_facts()
	if not _ok(joined):
		_rank = 1
		return joined
	_journal.append({"second": _second, "choice": "rank_2_physical_fixture", "native_upgrade_payment_proven": false})
	return _accept("rank_two_physical_comparison_only", observation())

func advance_seconds(count: int) -> Dictionary:
	if core == null or count < 1 or count > 300 or _second + count > 300:
		return _reject("laboratory_clock_request_invalid")
	for unused in range(count):
		if _second == SHORTAGE_START_SECOND and not _shortage_installations_committed:
			for index in [1, 2]:
				var committed := _install([BUYER, index, MARKET, "demand"])
				if not _ok(committed):
					return committed
			_shortage_installations_committed = true
			_journal.append({"second": _second, "opponent_response": "two_same_sku_demand_cards_installed", "new_demand_units_per_second": 3})
		_second += 1
		_total_demand += 3000 if _shortage_installations_committed else 1000
		var tick := _second * TICKS_PER_SECOND
		var advanced: Dictionary = core.call("advance_world", SESSION, tick, tick, _revision)
		if not _ok(advanced):
			return advanced
	return _accept("laboratory_advanced", observation())

func observation() -> Dictionary:
	if core == null:
		return {}
	var view: Dictionary = core.call("private_snapshot", SESSION, SELLER)
	if not _ok(view):
		return {}
	var factory_stock := 0
	var warehouse_stock := 0
	var produced := 0
	var sold := 0
	var destroyed := 0
	var received := 0
	var transferred := 0
	var per_stock_conserved := true
	for row in view.stocks:
		produced += int(row.produced_quanta)
		sold += int(row.sold_quanta)
		destroyed += int(row.destroyed_quanta)
		received += int(row.received_quanta)
		transferred += int(row.transferred_quanta)
		if row.facility_id == FACTORY:
			factory_stock += int(row.available_quanta)
		elif row.facility_id == WAREHOUSE:
			warehouse_stock += int(row.available_quanta)
		per_stock_conserved = per_stock_conserved and int(row.produced_quanta) + int(row.received_quanta) == int(row.available_quanta) + int(row.sold_quanta) + int(row.destroyed_quanta) + int(row.transferred_quanta)
	var native := WarehousePolicy.runtime_facts(_rank, "dark") if _with_warehouse else {}
	return {
		"second": _second, "product_id": PRODUCT, "primary_color": "life", "lab_owner_id": SELLER,
		"setup_scope": "explicit_synthetic_component_bench", "standard_mode_changed": false,
		"initial_inventory_quanta": 0, "warehouse_rank": _rank if _with_warehouse else 0,
		"release_mode": _mode if _with_warehouse else "absent", "potential_supply_units_per_second": _production_count,
		"demand_units_per_second": 3 if _shortage_installations_committed else 1,
		"demand_change_source": "actual_core_committed_fixture_installations",
		"factory_stock_quanta": factory_stock, "warehouse_stock_quanta": warehouse_stock,
		"warehouse_capacity_quanta": int(native.get("capacity", 0)) * 1000,
		"warehouse_ingress_units_per_minute": int(native.get("ingress_throughput", 0)),
		"warehouse_egress_units_per_minute": int(native.get("egress_throughput", 0)),
		"produced_quanta": produced, "sold_quanta": sold, "unmet_demand_quanta": _total_demand - sold,
		"cumulative_gdp_milli": int(view.gdp_totals_milli.life), "completed_gdp_last_60s_milli": int(view.completed_gdp_milli.life),
		"stock_conservation_valid": per_stock_conserved and received == transferred and produced == factory_stock + warehouse_stock + sold + destroyed,
		"warehouse_native_build_asset_cost": int(WarehousePolicy.primary_asset_cost_for_rank(1)) if _with_warehouse else 0,
		"rank_2_native_upgrade_asset_cost": int(WarehousePolicy.primary_asset_cost_for_rank(2)),
		"native_purchase_and_asset_payment_executed": false, "choices": _journal.duplicate(true),
	}

func core_checkpoint() -> Dictionary:
	return core.call("capture_checkpoint", SESSION) as Dictionary if core != null else {}

func _actual_profile() -> Dictionary:
	var file := FileAccess.open("res://data/cards/card_runtime_catalog_v06.json", FileAccess.READ)
	if file == null:
		return _reject("actual_card_catalog_unreadable")
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or not (parsed as Dictionary).get("cards") is Array:
		return _reject("actual_card_catalog_shape_invalid")
	var definitions: Array = []
	for id in Pool.DEFINITION_IDS:
		var found: Dictionary = {}
		for row in (parsed as Dictionary).cards:
			if row is Dictionary and row.get("machine") is Dictionary and row.machine.get("card_id") == id:
				if row.machine.get("rank") != 1 or typeof(row.machine.get("rank")) not in [TYPE_INT, TYPE_FLOAT]:
					return _reject("actual_card_rank_not_exact_one")
				found = {"commodity_id": id, "primary_color": row.machine.get("industry_id"), "level": 1}
				break
		if found.is_empty():
			return _reject("actual_teaching_sku_missing")
		definitions.append(found)
	return Profile.build_runtime_config(definitions)

func _fixture_cards(actor: String) -> Array:
	var cards: Array = []
	for index in range(3):
		var id := "fixture.warehouse_lab.card.%s.%d" % [actor, index]
		cards.append({"instance_id": id, "owner_player_id": actor, "commodity_id": PRODUCT, "primary_color": "life", "level": 1,
			"locked": false, "available_from_batch_id": 1, "source_track_instance_ids": ["fixture.track." + id], "claim_receipt_ids": ["fixture.claim." + id]})
	return cards

func _install(action: Array) -> Dictionary:
	var id := "fixture.warehouse_lab.card.%s.%d" % [action[0], action[1]]
	var reserved: Dictionary = core.call("reserve_install", SESSION, "fixture.install." + id, action[0], id, action[2], action[3])
	if not _ok(reserved):
		return reserved
	return core.call("commit_install", SESSION, reserved.reservation_id) as Dictionary

func _native(id: String, owner: String, type: String, rank: int = 1) -> Dictionary:
	return {"slot_id": "fixture.slot." + id, "facility_id": id, "facility_generation": 1, "slot_generation": rank,
		"owner_id": owner, "facility_type": type, "industry_id": "life", "region_id": "fixture.warehouse_lab.region",
		"region_revision": 1, "rank": rank, "damage_revision": 0, "occupancy": "occupied"}

func _join_facts() -> Dictionary:
	var facts: Array = []
	for row in [[FACTORY, SELLER, "factory"], [MARKET, BUYER, "market"]]:
		var adapted := SOURCE.occupied_facility_fact(_native(row[0], row[1], row[2]), Profile.facility_profile(1, 1000, 1000))
		if not _ok(adapted):
			return adapted
		facts.append(adapted.facility)
	var warehouses: Array = []
	if _with_warehouse:
		var native := WarehousePolicy.runtime_facts(_rank, "dark")
		var profile := {"capacity_quanta": int(native.capacity) * 1000, "ingress_rate_numerator": int(native.ingress_throughput) * 1000,
			"egress_rate_numerator": int(native.egress_throughput) * 1000, "rate_denominator": 1200, "source_ref": REF + ":native_warehouse_rank_%d" % _rank}
		var adapted := SOURCE.warehouse_buffer_fact(_native(WAREHOUSE, SELLER, "warehouse", _rank), profile)
		if not _ok(adapted):
			return adapted
		warehouses.append(adapted.warehouse_buffer)
	var routes: Array = []
	for source in [FACTORY, WAREHOUSE] if _with_warehouse else [FACTORY]:
		var cap: int = 0 if source == WAREHOUSE and _mode == "hold" else Profile.SAME_REGION_ROUTE_CAPACITY_QUANTA_PER_TICK
		routes.append({"route_id": "fixture.route." + source, "source_facility_id": source, "demand_facility_id": MARKET,
			"product_id": PRODUCT, "capacity_quanta_per_tick": cap, "source_ref": REF + ":explicit_lab_release_route"})
	var next_revision := _revision + 1
	var joined: Dictionary = core.call("replace_facts", SESSION, next_revision, _second * TICKS_PER_SECOND, facts, routes, warehouses)
	if joined.get("accepted", false):
		_revision = next_revision
	return joined

func _ok(result: Dictionary) -> bool:
	if not result.get("accepted", false):
		last_error = str(result.get("reason_code", "unknown_error"))
		return false
	return true

func _accept(reason: String, payload: Dictionary) -> Dictionary:
	return {"accepted": true, "reason_code": reason, "observation": payload}

func _reject(reason: String) -> Dictionary:
	return {"accepted": false, "reason_code": reason}