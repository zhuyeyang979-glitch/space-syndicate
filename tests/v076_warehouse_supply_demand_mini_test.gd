extends SceneTree

# Pure Core comparison, not acquisition/UI/persistence/human-fun acceptance.
const Lab := preload("res://scripts/tools/v076_warehouse_supply_demand_lab.gd")
var checks: int = 0
var failures: Array[String] = []
var samples: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var balanced_plain := Lab.new()
	var balanced_warehouse := Lab.new()
	for balanced in [[balanced_plain, false], [balanced_warehouse, true]]:
		_ok(balanced[0].begin(balanced[1], "automatic", 1), "balanced one-production one-demand setup")
		_ok(balanced[0].advance_seconds(60), "balanced physical flow")
	_expect(balanced_plain.observation().cumulative_gdp_milli == balanced_warehouse.observation().cumulative_gdp_milli, "balanced demand makes warehouse yield no automatic bonus")
	_expect(balanced_warehouse.observation().warehouse_stock_quanta == 0 and balanced_warehouse.observation().warehouse_native_build_asset_cost == 1 and not balanced_warehouse.observation().native_purchase_and_asset_payment_executed, "warehouse discloses catalogue cost with no surplus benefit; purchase not executed")
	_ok(balanced_warehouse.add_second_production(Lab.SELLER), "second production card is a real Core install decision")
	var before_second_duplicate := balanced_warehouse.core_checkpoint()
	_expect(not balanced_warehouse.add_second_production(Lab.SELLER).accepted, "same production card cannot be installed twice")
	_expect(var_to_bytes(before_second_duplicate) == var_to_bytes(balanced_warehouse.core_checkpoint()), "duplicate production choice leaves checkpoint gameplay state unchanged")
	var plain := Lab.new()
	var automatic := Lab.new()
	var reserved := Lab.new()
	var expanded := Lab.new()
	for row in [[plain, false, "automatic"], [automatic, true, "automatic"], [reserved, true, "hold"], [expanded, true, "automatic"]]:
		_ok(row[0].begin(row[1], row[2]), "same zero-stock component setup")
		_expect(row[0].observation().initial_inventory_quanta == 0 and row[0].observation().sold_quanta == 0, "no opening stock or GDP injection")
		_ok(row[0].advance_seconds(90), "overproduction follows two production and one demand installations")
	_expect(plain.observation().warehouse_stock_quanta == 0, "no warehouse cannot invent inventory")
	_expect(automatic.observation().warehouse_stock_quanta > 0, "actual physical excess reaches warehouse")
	_expect(automatic.observation().cumulative_gdp_milli == plain.observation().cumulative_gdp_milli, "surplus storage and warehouse transfers alone earn no GDP")
	_expect(automatic.observation().warehouse_stock_quanta == reserved.observation().warehouse_stock_quanta, "automatic and held strategy have identical stocks before shortage")
	_record("second_90", [plain, automatic, reserved, expanded])
	_ok(expanded.expand_to_rank_two(Lab.SELLER), "physical L2 comparison does not pretend paid native upgrade")
	for lab in [plain, automatic, reserved, expanded]:
		_ok(lab.advance_seconds(60), "opponent installs two demand cards to create genuine shortage")
	_record("second_150_before_release", [plain, automatic, reserved, expanded])
	_expect(automatic.observation().sold_quanta > reserved.observation().sold_quanta, "withholding sacrifices early sales and leaves real demand unfilled")
	_expect(automatic.observation().sold_quanta > plain.observation().sold_quanta, "warehouse matches later orders from actual overproduction")
	_expect(expanded.observation().unmet_demand_quanta < automatic.observation().unmet_demand_quanta, "egress upgrade changes shortage coverage without new stock or bonus")
	var before := reserved.core_checkpoint()
	_expect(not reserved.set_release_mode(Lab.BUYER, "automatic").accepted, "rival cannot set own warehouse release policy")
	_expect(not reserved.set_release_mode(Lab.SELLER, "unknown").accepted, "unknown policy rejected")
	_expect(var_to_bytes(before) == var_to_bytes(reserved.core_checkpoint()), "failed requests leave checkpoint gameplay state unchanged")
	_ok(reserved.set_release_mode(Lab.SELLER, "automatic"), "explicit delayed release changes only own lab route cap")
	for lab in [plain, automatic, reserved, expanded]:
		_ok(lab.advance_seconds(90), "same production/demand rates through later GDP window")
	_record("second_240", [plain, automatic, reserved, expanded])
	_expect(reserved.observation().cumulative_gdp_milli < automatic.observation().cumulative_gdp_milli and reserved.observation().warehouse_stock_quanta > 0, "late-window gain carries forgone early sales and unsold real stock")
	_expect(reserved.observation().completed_gdp_last_60s_milli > automatic.observation().completed_gdp_last_60s_milli, "release timing changes existing completed-GDP window at an early-sales opportunity cost")
	_expect(plain.observation().initial_inventory_quanta == automatic.observation().initial_inventory_quanta, "warehouse comparison retains identical zero opening stock")
	for lab in [plain, automatic, reserved, expanded]:
		_ok(lab.advance_seconds(30), "both strategies eventually sell their finite stored goods")
	_record("second_270", [plain, automatic, reserved, expanded])
	_expect(reserved.observation().cumulative_gdp_milli == automatic.observation().cumulative_gdp_milli and reserved.observation().warehouse_stock_quanta == 0, "eventually same goods give same cumulative GDP without a timing bonus")
	for lab in [plain, automatic, reserved, expanded]:
		_expect(lab.observation().stock_conservation_valid, "all goods conserved and double-entry transfer closes")
		var checkpoint: Dictionary = lab.core_checkpoint()
		_expect(lab.core.call("_validate_state", checkpoint.checkpoint.state), "full actual Core state validates")
	print("V076_WAREHOUSE_SUPPLY_DEMAND_MINI|" + JSON.stringify({"status": "PASS" if failures.is_empty() else "FAIL", "checks": checks, "failures": failures, "samples": samples, "evidence_scope": "actual_Core_component_only", "natural_gameplay": false, "player_facing_release_port_integrated": false, "fun_accepted": false}))
	quit(0 if failures.is_empty() else 1)

func _record(label: String, labs: Array) -> void:
	var result: Dictionary = {}
	for index in range(labs.size()):
		var lab = labs[index]
		result[["no_warehouse", "automatic", "reserve_to_150", "l2_at_90"][index]] = lab.observation()
		_expect(lab.observation().stock_conservation_valid, label + " physical conservation")
	samples[label] = result

func _ok(result: Dictionary, label: String) -> void:
	_expect(bool(result.get("accepted", false)), label + ":" + str(result.get("reason_code", "missing")))

func _expect(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)
		push_error(label)