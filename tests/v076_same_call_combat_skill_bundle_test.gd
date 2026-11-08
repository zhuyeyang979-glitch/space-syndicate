extends SceneTree

const Core := preload("res://scripts/v075/monster/v075_monster_private_skill_core.gd")
const AssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const SkillBench := preload("res://scripts/tools/v075/v075_monster_private_skill_bench.gd")
const Owner := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const OwnerBench := preload("res://scripts/tools/v075/v075_combat_runtime_owner_bench.gd")
const CapacityPort := preload("res://scripts/v075/monster/v075_character_monster_capacity_port.gd")
const ProjectionAdapter := preload("res://scripts/v075/player/v075_combat_projection_adapter.gd")
const STAGE := "E:/SpaceSyndicateData/development/20260930/same-call-combat-skill-bundle"
const CORE_BASELINE_SHA256 := "2889de5c2e5cb0e8b8949b2e7d072bb38083dce21286385744963a4c96d99a42"
const OWNER_BASELINE_SHA256 := "e24cec72695b6be158e7e66175d759f505a08a6a0f7d990eddcf2de4f60a4403"

var _checks := 0
var _failures: Array[String] = []
var _phase_rows: Array[Dictionary] = []
var _negative_rows: Array[Dictionary] = []
var _legacy: RefCounted
var _counted: RefCounted
var _legacy_owner_script: GDScript
var _initial: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var core_path := STAGE + "/baseline/scripts/v075/monster/v075_monster_private_skill_core.gd"
	var owner_path := STAGE + "/baseline/scripts/v075/runtime/v075_combat_runtime_owner.gd"
	_expect(FileAccess.get_sha256(core_path) == CORE_BASELINE_SHA256, "frozen native SkillCore baseline bytes match the captured production hash")
	_expect(FileAccess.get_sha256(owner_path) == OWNER_BASELINE_SHA256, "frozen native Owner baseline bytes match the captured production hash")
	var legacy_script := _compile_clone(core_path, "V075MonsterPrivateSkillCore", false)
	var counted_script := _compile_clone("res://scripts/v075/monster/v075_monster_private_skill_core.gd", "V075MonsterPrivateSkillCore", true)
	_legacy_owner_script = _compile_clone(owner_path, "V075CombatRuntimeOwner", false)
	if legacy_script == null or counted_script == null or _legacy_owner_script == null:
		_finish()
		return
	_legacy = legacy_script.new() as RefCounted
	_counted = counted_script.new() as RefCounted
	_native_lifecycle()
	if not _initial.is_empty():
		_negative_matrix(_initial)
	_owner_parity()
	_finish()

func _compile_clone(path: String, class_id: String, count_audits: bool) -> GDScript:
	var source := FileAccess.get_file_as_string(path).replace("\r\n", "\n")
	var class_anchor := "class_name " + class_id
	_expect(source.count(class_anchor) == 1, "in-memory clone has one exact class anchor: " + class_id)
	if source.count(class_anchor) != 1:
		return null
	source = source.replace(class_anchor, "static var _same_call_test_audits := 0" if count_audits else "")
	if count_audits:
		var audit_anchor := "static func _state_error(value: Variant) -> String:\n"
		_expect(source.count(audit_anchor) == 1, "counter has one full state validation entry")
		if source.count(audit_anchor) != 1:
			return null
		source = source.replace(audit_anchor, audit_anchor + "\t_same_call_test_audits += 1\n")
		source += "\n\nstatic func same_call_test_reset_audits() -> void:\n\t_same_call_test_audits = 0\n\nstatic func same_call_test_audits() -> int:\n\treturn _same_call_test_audits\n"
	var script := GDScript.new()
	script.source_code = source
	var result := script.reload()
	_expect(result == OK, "native clone compiles only in memory: " + class_id)
	return script if result == OK else null

func _native_lifecycle() -> void:
	var state := SkillBench.TestFixture.state(4, true)
	_initial = state.duplicate(true)
	var assets := AssetCore.create_state("batch.test.001", ["player.0", "player.1"], ["player.0", "player.1"], {"player.0": _all_six(6), "player.1": _all_six(6)}, {}, 0, 1000)
	_checkpoint(state, assets, "native_ready")
	var started := Core.begin_atomic_receipt(state, "atomic.bundle.fixture")
	_expect(bool(started.get("accepted", false)), "native atomic receipt starts")
	_expect(var_to_bytes(started) == var_to_bytes(_legacy.call("begin_atomic_receipt", state, "atomic.bundle.fixture")), "atomic transition remains byte-identical to frozen core")
	state = started.get("state", {}) as Dictionary
	_checkpoint(state, assets, "atomic_inflight")
	for index in range(2):
		var player_id := "player.%d" % index
		var source_id := "monster.owner.001" if index == 0 else "monster.rival.001"
		var request := Core.build_request("request.bundle.%d" % index, "batch.test.001", player_id, source_id, 1, "skill.owner.1", {"target_kind": "enemy_facility", "target_id": "facility.target.%d" % index})
		var view := AssetCore.monster_skill_available_asset_view(assets, player_id)
		var submitted := Core.submit_request(state, request, view)
		_expect(bool(submitted.get("accepted", false)), "native request accepted during atomic receipt")
		_expect(var_to_bytes(submitted) == var_to_bytes(_legacy.call("submit_request", state, request, view)), "submit result, receipt and authority order match frozen core")
		state = submitted.get("state", {}) as Dictionary
		_checkpoint(state, assets, "awaiting_asset_reservation_%d" % index)
		var reserved := AssetCore.prepare_monster_skill_asset_reservation(assets, submitted.get("asset_reservation_request", {}) as Dictionary)
		_expect(bool(reserved.get("accepted", false)), "real AssetCore prepares authored private skill reservation")
		assets = reserved.get("state", {}) as Dictionary
		var receipt := reserved.get("reservation_receipt", {}) as Dictionary
		var applied := Core.apply_asset_reservation_receipt(state, receipt)
		_expect(bool(applied.get("accepted", false)), "native SkillCore consumes actual AssetCore reservation receipt")
		_expect(var_to_bytes(applied) == var_to_bytes(_legacy.call("apply_asset_reservation_receipt", state, receipt)), "reservation receipt, private stage and batch use retain native bytes")
		state = applied.get("state", {}) as Dictionary
		_expect(not bool(applied.get("execution_due", true)), "atomic receipt defers execution until its safe boundary")
		_expect(int((AssetCore.monster_skill_available_asset_view(assets, player_id).get("own_available_assets", {}) as Dictionary).get("technology", -1)) == 5, "authored cost reserves exactly one technology")
		_expect(((assets.get("players", {}) as Dictionary).get(player_id, {}) as Dictionary).get("assets") == _all_six(6), "reservation leaves exact asset holdings intact")
		_checkpoint(state, assets, "reserved_pending_safe_boundary_%d" % index)
	_expect(not bool(Core.take_next_ready_request(state).get("accepted", true)), "native core forbids resolving inside an atomic receipt")
	var completed := Core.complete_atomic_receipt(state, "atomic.bundle.fixture")
	_expect(bool(completed.get("accepted", false)) and bool(completed.get("execution_due", false)), "native completion releases the measured safe boundary")
	_expect(var_to_bytes(completed) == var_to_bytes(_legacy.call("complete_atomic_receipt", state, "atomic.bundle.fixture")), "safe boundary sequence and due work match baseline")
	state = completed.get("state", {}) as Dictionary
	_checkpoint(state, assets, "boundary_ready_two_reserved")
	for index in range(2):
		var taken := Core.take_next_ready_request(state)
		_expect(bool(taken.get("accepted", false)), "native next request starts resolving")
		_expect(var_to_bytes(taken) == var_to_bytes(_legacy.call("take_next_ready_request", state)), "execution intent and resolving authority bytes match baseline")
		state = taken.get("state", {}) as Dictionary
		var intent := taken.get("execution_intent", {}) as Dictionary
		_expect(str(intent.get("request_id", "")) == "request.bundle.%d" % index, "native receive order selects exactly the next request")
		_checkpoint(state, assets, "resolving_%d" % index)
		var effect := Core.build_effect_receipt(intent, true, "resolved", {"target_kind": "enemy_facility", "target_id": "facility.target.%d" % index, "target_region_id": "region.001"}, {"damage_amount": index + 1, "combat_receipt_id": "combat.bundle.%d" % index})
		var resolved := Core.resolve_current(state, effect)
		_expect(bool(resolved.get("accepted", false)), "native effect resolves and emits settlement intent")
		_expect(var_to_bytes(resolved) == var_to_bytes(_legacy.call("resolve_current", state, effect)), "receipt identity, public result, cooldown and settlement bytes match baseline")
		state = resolved.get("state", {}) as Dictionary
		var settled := AssetCore.commit_monster_skill_asset_reservation(assets, resolved.get("asset_settlement_intent", {}) as Dictionary)
		_expect(bool(settled.get("accepted", false)), "real AssetCore commits successful private skill fee")
		assets = settled.get("state", {}) as Dictionary
		var expected := _all_six(6)
		expected["technology"] = 5
		var player := ((assets.get("players", {}) as Dictionary).get("player.%d" % index, {}) as Dictionary)
		_expect(player.get("assets") == expected and player.get("reserved_totals") == _all_six(0), "successful native settlement debits exactly one authored cost and clears reservations")
		_checkpoint(state, assets, "resolved_%d" % index)
	var resolved_request_ids: Array[String] = []
	for receipt: Dictionary in state.get("receipt_journal", []) as Array:
		if str(receipt.get("operation_id", "")) == "resolve":
			resolved_request_ids.append(str(receipt.get("request_id", "")))
	_expect(resolved_request_ids == ["request.bundle.0", "request.bundle.1"], "authoritative resolution receipt journal preserves receive order")
	var public_ids: Array[String] = []
	for row: Dictionary in Core.public_projection(state).get("public_results", []) as Array:
		public_ids.append(str(row.get("source_instance_id", "")))
	_expect(public_ids == ["monster.owner.001", "monster.rival.001"], "sealed public results preserve authoritative receipt order")
	for phase: String in Core.TERMINAL_PHASES:
		var terminal := Core.set_phase(state, phase)
		_expect(bool(terminal.get("accepted", false)), "native quiescent transition accepts terminal phase " + phase)
		_expect(var_to_bytes(terminal) == var_to_bytes(_legacy.call("set_phase", state, phase)), "terminal transition matches frozen baseline: " + phase)
		state = terminal.get("state", {}) as Dictionary
		_checkpoint(state, assets, phase)

func _checkpoint(state: Dictionary, assets: Dictionary, label: String) -> void:
	_expect(bool(Core.validation_report(state).get("valid", false)), label + " is native sealed skill authority")
	_expect(bool(AssetCore.validation_report(assets).get("valid", false)), label + " retains valid real asset authority")
	if not bool(Core.validation_report(state).get("valid", false)):
		return
	var assets_before := var_to_bytes(assets)
	_compare_core(state, label)
	_expect(var_to_bytes(assets) == assets_before, label + " projection preserves all asset fees, receipts and reservations")

func _compare_core(state: Dictionary, label: String) -> void:
	var before := var_to_bytes(state)
	for viewer: String in ["player.0", "player.1", "player.unknown", "", "INVALID", "player..invalid", "p".repeat(193)]:
		var expected := {
			"terminal_quiescence": _legacy.call("terminal_quiescence_report", state),
			"public_projection": _legacy.call("public_projection", state),
			"owner_private_projection": _legacy.call("owner_private_projection", state, viewer),
		}
		var bundle := Core.projection_bundle_for_viewer(state, viewer)
		_expect(bundle.keys() == expected.keys() and var_to_bytes(bundle) == var_to_bytes(expected), label + " exact sealed bundle bytes match all three frozen wrappers: " + viewer)
		_expect(var_to_bytes(Core.terminal_quiescence_report(state)) == var_to_bytes(expected["terminal_quiescence"]), label + " standalone terminal wrapper retains baseline bytes")
		_expect(var_to_bytes(Core.public_projection(state)) == var_to_bytes(expected["public_projection"]), label + " standalone public wrapper retains baseline bytes")
		_expect(var_to_bytes(Core.owner_private_projection(state, viewer)) == var_to_bytes(expected["owner_private_projection"]), label + " standalone private wrapper retains baseline viewer rejection and bytes")
		_counted.call("same_call_test_reset_audits")
		_counted.call("terminal_quiescence_report", state)
		_counted.call("public_projection", state)
		_counted.call("owner_private_projection", state, viewer)
		var individual_count := int(_counted.call("same_call_test_audits"))
		_counted.call("same_call_test_reset_audits")
		var counted_bundle := _counted.call("projection_bundle_for_viewer", state, viewer) as Dictionary
		var bundle_count := int(_counted.call("same_call_test_audits"))
		_expect(individual_count == 3 and bundle_count == 1, label + " actual full state validation count falls from three to one")
		_expect(var_to_bytes(counted_bundle) == var_to_bytes(bundle), label + " counter instrumentation preserves exact production DTO bytes")
		var private_dto := bundle.get("owner_private_projection", {}) as Dictionary
		var public_dto := bundle.get("public_projection", {}) as Dictionary
		for dto: Dictionary in [private_dto, public_dto]:
			if dto.is_empty():
				continue
			var unsealed := dto.duplicate(true)
			var seal := str(unsealed.get("projection_fingerprint", ""))
			unsealed.erase("projection_fingerprint")
			_expect(seal == Core._fingerprint(unsealed), label + " individual DTO seal remains exact")
		for source: Dictionary in private_dto.get("sources", []) as Array:
			_expect(str(source.get("owner_player_id", "")) == viewer, label + " private source ownership never crosses viewer")
		_expect(bool(Core.public_projection_privacy_report(public_dto).get("valid", false)), label + " original public skill privacy audit remains clean")
		_phase_rows.append({"phase": label, "viewer": viewer, "revision": state.get("revision"), "individual_state_audits": individual_count, "bundle_state_audits": bundle_count, "terminal": bundle.get("terminal_quiescence"), "public_fingerprint": public_dto.get("projection_fingerprint"), "private_fingerprint": private_dto.get("projection_fingerprint")})
		var public_before := var_to_bytes(public_dto)
		var own_sources := private_dto.get("sources", []) as Array
		if not own_sources.is_empty():
			var cards := (own_sources[0] as Dictionary).get("skill_cards", []) as Array
			if not cards.is_empty():
				((cards[0] as Dictionary).get("asset_cost_by_color", {}) as Dictionary)["technology"] = 999
			(own_sources[0] as Dictionary)["source_generation"] = 999
		_expect(var_to_bytes(public_dto) == public_before, label + " private DTO mutation never aliases public DTO")
		(public_dto.get("sources", []) as Array).clear()
		(public_dto.get("public_results", []) as Array).clear()
		_expect(var_to_bytes(state) == before, label + " DTO mutations preserve complete authority bytes, queues and receipt order")
		_expect(var_to_bytes(Core.projection_bundle_for_viewer(state, viewer)) == var_to_bytes(expected), label + " later same-revision read is detached from earlier DTO mutations")
	_expect(var_to_bytes(state) == before, label + " all projection reads preserve authority exactly")

func _negative_matrix(state: Dictionary) -> void:
	_negative({}, "empty_state", "state_contract_invalid")
	var bad := state.duplicate(true)
	bad.erase("private_queue")
	_negative(bad, "missing_queue", "state_contract_invalid")
	bad = state.duplicate(true)
	bad["private_queue"] = "malformed"
	_negative(bad, "wrong_queue_type", "state_contract_invalid")
	bad = state.duplicate(true)
	bad["state_fingerprint"] = "0".repeat(64)
	_negative(bad, "invalid_full_state_seal", "state_fingerprint_invalid")
	bad = state.duplicate(true)
	(bad.get("atomic_transaction", {}) as Dictionary)["inflight"] = true
	_negative(bad, "invalid_atomic_binding", "atomic_transaction_contract_invalid")
	var marker := Node.new()
	bad = state.duplicate(true)
	bad["nonpure_marker"] = marker
	_negative(bad, "nonpure_object", "state_not_pure_dictionary")
	marker.free()
	var same_object := state.duplicate(true)
	var revision := int(same_object.get("revision", -1))
	_expect(bool(Core.projection_bundle_for_viewer(same_object, "player.0").get("terminal_quiescence", {}).get("valid", false)), "same object initially validates")
	var definitions := same_object.get("skill_definitions", {}) as Dictionary
	var definition := definitions.get("skill.owner.1", {}) as Dictionary
	var cost := definition.get("asset_cost_by_color", {}) as Dictionary
	var prior_cost := int(cost.get("technology", -1))
	cost["technology"] = prior_cost + 1
	_expect(int(same_object.get("revision", -2)) == revision, "corruption retains the exact same revision")
	_negative(same_object, "same_object_same_revision_nested_corruption", "state_fingerprint_invalid")
	cost["technology"] = prior_cost
	_expect(var_to_bytes(Core.projection_bundle_for_viewer(same_object, "player.0")) == var_to_bytes(Core.projection_bundle_for_viewer(state, "player.0")), "restored same object is validated afresh with no persistent failed or valid cache")
	for selectors: Array in [[], ["unknown"], ["public_projection", "unknown"], ["terminal_quiescence", "terminal_quiescence"], [null], [1], [{"validation": true}]]:
		_counted.call("same_call_test_reset_audits")
		var rejected := _counted.call("projection_bundle_for_viewer", state, "player.0", selectors) as Dictionary
		_expect(rejected.is_empty() and int(_counted.call("same_call_test_audits")) == 1, "invalid selectors fail closed after fresh state audit: " + str(selectors))
	for selectors: Array in [["public_projection"], ["owner_private_projection"], ["terminal_quiescence"], ["owner_private_projection", "public_projection"]]:
		var selected := Core.projection_bundle_for_viewer(state, "player.0", selectors)
		var full := Core.projection_bundle_for_viewer(state, "player.0")
		_expect(selected.keys() == selectors, "valid selectors retain requested DTO order")
		for selector: String in selectors:
			_expect(var_to_bytes(selected.get(selector)) == var_to_bytes(full.get(selector)), "selector cannot alter individual seal or bytes")

func _negative(state: Dictionary, label: String, expected_reason: String) -> void:
	var expected := {"terminal_quiescence": _legacy.call("terminal_quiescence_report", state), "public_projection": _legacy.call("public_projection", state), "owner_private_projection": _legacy.call("owner_private_projection", state, "player.0")}
	var bundled := Core.projection_bundle_for_viewer(state, "player.0")
	_expect(var_to_bytes(bundled) == var_to_bytes(expected), label + " preserves exact baseline fail-closed DTOs")
	var terminal := bundled.get("terminal_quiescence", {}) as Dictionary
	_expect(not bool(terminal.get("valid", true)) and str(terminal.get("reason_code", "")) == expected_reason, label + " retains native error reason")
	_expect((bundled.get("public_projection", {}) as Dictionary).is_empty() and (bundled.get("owner_private_projection", {}) as Dictionary).is_empty(), label + " exposes no public or private skill DTO")
	_counted.call("same_call_test_reset_audits")
	_counted.call("terminal_quiescence_report", state)
	_counted.call("public_projection", state)
	_counted.call("owner_private_projection", state, "player.0")
	var individual := int(_counted.call("same_call_test_audits"))
	_counted.call("same_call_test_reset_audits")
	_counted.call("projection_bundle_for_viewer", state, "player.0")
	var bundled_count := int(_counted.call("same_call_test_audits"))
	_expect(individual == 3 and bundled_count == 1, label + " invalid state also audits every standalone call and each new bundle")
	_negative_rows.append({"case": label, "reason_code": terminal.get("reason_code"), "individual_state_audits": individual, "bundle_state_audits": bundled_count})

func _owner_parity() -> void:
	var candidate := Owner.new()
	var reference := _legacy_owner_script.new() as Node
	_compare_owner(reference, candidate, "uninitialized")
	var fixture := OwnerBench.new()
	var players := ["player.alpha", "player.beta", "player.gamma"]
	var semantics := {"player.alpha": CapacityPort.build_semantic("player.alpha", 1)}
	for owner: Node in [reference, candidate]:
		_expect(bool((owner.call("initialize", players, fixture.call("_map_receipt"), semantics) as Dictionary).get("accepted", false)), "actual Owner native fixture initializes")
		var assets := AssetCore.create_state("batch.owner.001", players, players, {"player.alpha": _all_six(6), "player.beta": _all_six(6), "player.gamma": _all_six(6)}, {}, 0, 1000)
		_expect(bool((owner.call("begin_batch", "batch.owner.001", 0, assets, fixture.call("_facilities")) as Dictionary).get("accepted", false)), "actual Owner native fixture begins")
		for deployment: Array in [["player.alpha", "card.monster.alpha.001", "spore_tide_emperor", "life", "region.000"], ["player.alpha", "card.monster.alpha.002", "meteor_sentinel", "energy", "region.001"], ["player.beta", "card.monster.beta.001", "spore_tide_emperor", "life", "region.002"]]:
			_expect(bool((fixture.call("_deploy", owner, deployment[0], deployment[1], deployment[2], deployment[3], deployment[4]) as Dictionary).get("accepted", false)), "actual native source deployment succeeds")
	_expect(var_to_bytes(candidate.call("_checkpoint_state")) == var_to_bytes(reference.call("_checkpoint_state")), "actual SourceCore fixture authority starts byte-identical")
	_compare_owner(reference, candidate, "three_native_sources")
	var valid_skill := (candidate.get("_skill_state") as Dictionary).duplicate(true)
	var bad_skill := valid_skill.duplicate(true)
	bad_skill["state_fingerprint"] = "0".repeat(64)
	reference.set("_skill_state", bad_skill.duplicate(true))
	candidate.set("_skill_state", bad_skill.duplicate(true))
	_compare_owner(reference, candidate, "corrupted_skill_same_revision")
	reference.set("_skill_state", valid_skill.duplicate(true))
	candidate.set("_skill_state", valid_skill.duplicate(true))
	for owner: Node in [reference, candidate]:
		_expect(bool((owner.call("set_phase", "terminal") as Dictionary).get("accepted", false)), "actual Owner reaches native terminal phase")
	_compare_owner(reference, candidate, "native_terminal")
	reference.free()
	candidate.free()
	fixture.free()

func _compare_owner(reference: Node, candidate: Node, label: String) -> void:
	var before := var_to_bytes(candidate.call("_checkpoint_state"))
	for viewer: String in ["player.alpha", "player.beta", "player.gamma", "player.unknown", "", "INVALID"]:
		var facts := {"private_marker": {"viewer": viewer}}
		var expected := reference.call("projection_authority_for_viewer", viewer, facts) as Dictionary
		var actual := candidate.call("projection_authority_for_viewer", viewer, facts) as Dictionary
		_expect(var_to_bytes(actual) == var_to_bytes(expected), label + " full Owner authority DTO bytes match frozen baseline for " + viewer)
		_expect(var_to_bytes(candidate.call("terminal_quiescence_report")) == var_to_bytes(reference.call("terminal_quiescence_report")), label + " standalone Owner terminal wrapper remains identical")
		_expect(var_to_bytes(candidate.call("public_monsters")) == var_to_bytes(reference.call("public_monsters")), label + " standalone public roster remains identical")
		_expect(var_to_bytes(candidate.call("owner_private_skill_zone", viewer)) == var_to_bytes(reference.call("owner_private_skill_zone", viewer)), label + " standalone Owner private zone remains identical")
		var adapter := ProjectionAdapter.new()
		var projected := adapter.project_for_viewer(actual, viewer)
		var baseline_projected := adapter.project_for_viewer(expected, viewer)
		_expect(var_to_bytes(projected) == var_to_bytes(baseline_projected), label + " final adapter projection bytes remain identical")
		if viewer in ["player.alpha", "player.beta", "player.gamma"]:
			_expect(bool(adapter.privacy_report(projected).get("valid", false)), label + " final unchanged CombatProjectionAdapter privacy boundary passes")
		((actual.get("private_player_facts_by_player", {}) as Dictionary).get(viewer, {}) as Dictionary).clear()
		(actual.get("public_monsters", []) as Array).clear()
		_expect(var_to_bytes(candidate.call("projection_authority_for_viewer", viewer, facts)) == var_to_bytes(expected), label + " later Owner read is detached from returned DTO mutation")
	_expect(var_to_bytes(candidate.call("_checkpoint_state")) == before, label + " full Owner authority, effect witnesses and receipt journal remain unchanged")

func _all_six(amount: int) -> Dictionary:
	return {"life": amount, "energy": amount, "industry": amount, "technology": amount, "commerce": amount, "shipping": amount}

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	var report := {"schema": "V076SameCallCombatSkillBundleTestV1", "status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures, "phases": _phase_rows, "negative_cases": _negative_rows, "evidence_class": "NATIVE_CORE_FACTORY_AND_ACTUAL_OWNER_EQUIVALENCE", "natural_gameplay": false, "visual_acceptance": false, "production_green": false, "human_green": false, "frozen_skill_core_sha256": CORE_BASELINE_SHA256, "frozen_combat_owner_sha256": OWNER_BASELINE_SHA256}
	var path := OS.get_environment("V076_SKILL_BUNDLE_REPORT")
	if not path.is_empty():
		var output := FileAccess.open(path, FileAccess.WRITE)
		_expect(output != null, "specified E report opens")
		if output != null:
			output.store_string(JSON.stringify(report, "\t"))
			output.close()
	report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	for failure in _failures:
		push_error(failure)
	print("V076_SAME_CALL_COMBAT_SKILL_BUNDLE|status=%s|checks=%d|failures=%d|natural_gameplay=false|visual_acceptance=false" % [report["status"], _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)