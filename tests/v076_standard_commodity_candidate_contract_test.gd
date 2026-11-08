extends SceneTree

# Component and pre-world rejection contract only: no scene launch, economy
# advance, card/resource injection, player Save, natural match or visual claim.
# Root must install using actual MCP write/readback and run through storage gate.
const Contract := preload("res://scripts/v076/economy/v076_standard_commodity_candidate_contract.gd")
const Profile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const Chapter := preload("res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd")
const Owner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Flow := preload("res://scripts/v075_runtime/v075_application_flow.gd")
const EXPECTED_PROFILE_ID := "commodity_chain_candidate_v1"
const EXPECTED_CANDIDATE_ID := "standard_commodity_chain_candidate_v1"
var checks := 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var owner: Node = Owner.new()
	var flow: Node = Flow.new()
	_request_cases()
	_setup_cases(owner)
	_chapter_cases(owner, flow)
	_early_flow_rejections(flow)
	owner.free()
	flow.free()
	print("V076_STANDARD_COMMODITY_CANDIDATE_CONTRACT|" + JSON.stringify({
		"status": "PASS" if failures.is_empty() else "FAIL",
		"checks": checks, "failures": failures,
		"world_created": false, "authority_state_injected": false,
		"natural_gameplay": false, "save_resume_verified": false,
		"visual_verified": false,
	}))
	quit(0 if failures.is_empty() else 1)

func _request_cases() -> void:
	_expect(Profile.PROFILE_ID == EXPECTED_PROFILE_ID, "profile identity is the existing fixed candidate")
	_expect(Contract.CANDIDATE_ID == EXPECTED_CANDIDATE_ID, "standard identity is distinct from legacy/chapter route")
	_expect(Contract.REQUEST_FIELD == "standard_economic_mode", "external request field is explicit")
	_expect(Contract.LEGACY_MODE == "legacy", "legacy option retains fixed explicit identity")
	var ordinary := {"player_count": 4, "seed": 900626424}
	var before := var_to_bytes(ordinary)
	var absent: Dictionary = Contract.validate_request(ordinary, {})
	_expect(absent.get("valid") == true and (absent.get("commodity_setup", {}) as Dictionary).is_empty(), "absent mode preserves legacy route")
	_expect(var_to_bytes(ordinary) == before, "request validation does not mutate ordinary request")
	var legacy: Dictionary = Contract.validate_request({Contract.REQUEST_FIELD: Contract.LEGACY_MODE}, {})
	_expect(legacy.get("valid") == true and (legacy.get("commodity_setup", {}) as Dictionary).is_empty(), "explicit legacy preserves legacy route")
	var native_request := {Contract.REQUEST_FIELD: Profile.PROFILE_ID, "player_count": 4}
	before = var_to_bytes(native_request)
	var native: Dictionary = Contract.validate_request(native_request, {})
	var setup: Dictionary = native.get("commodity_setup", {}) as Dictionary
	_expect(native.get("valid") == true, "explicit native mode accepted")
	_expect(Wire.closed(setup, ["economic_policy", "profile_id", "standard_candidate_id"]), "native returns exactly three pure fields")
	_expect(setup.get("economic_policy") == EXPECTED_PROFILE_ID and setup.get("profile_id") == EXPECTED_PROFILE_ID and setup.get("standard_candidate_id") == EXPECTED_CANDIDATE_ID, "native values bind fixed candidate identity")
	_expect(var_to_bytes(native_request) == before, "request validation does not mutate explicit candidate request")
	setup["profile_id"] = "caller.changed.profile"
	var later: Dictionary = Contract.validate_request(native_request, {})
	_expect((later.get("commodity_setup", {}) as Dictionary).get("profile_id") == Profile.PROFILE_ID, "each decision returns fresh candidate data")
	var invalid_modes: Array = [null, true, false, 1, 1.0, "", "native", Contract.CANDIDATE_ID, [], {}, StringName(Profile.PROFILE_ID)]
	for index in range(invalid_modes.size()):
		_reject_request({Contract.REQUEST_FIELD: invalid_modes[index]}, {}, "standard_commodity_mode_invalid", "invalid mode type/value %d" % index)
	for chapter_id in Chapter.Catalog.chapter_ids():
		var contract: Dictionary = Chapter.Catalog.start_contract(chapter_id)
		var preserved: Dictionary = Contract.validate_request({}, contract)
		_expect(preserved.get("valid") == true and (preserved.get("commodity_setup", {}) as Dictionary).is_empty(), "absent mode leaves chapter %s route to existing resolver" % chapter_id)
		for mode in [Contract.LEGACY_MODE, Profile.PROFILE_ID]:
			_reject_request({Contract.REQUEST_FIELD: mode}, contract, "standard_commodity_candidate_cannot_mix_chapter", "explicit standard mode cannot mix chapter %s" % chapter_id)

func _setup_cases(owner: Node) -> void:
	var valid: Dictionary = Contract.standard_setup()
	_expect(Contract.standard_setup_reason(valid).is_empty(), "fixed native setup accepted")
	_expect(_owner_reason(owner, valid, {}).is_empty(), "Owner accepts explicit three-field standard setup")
	_expect(_owner_reason(owner, {}, {}).is_empty(), "Owner still accepts empty legacy setup")
	var fields: Array = ["economic_policy", "profile_id", "standard_candidate_id"]
	for field in fields:
		var missing := valid.duplicate(true)
		missing.erase(field)
		_expect(Contract.standard_setup_reason(missing) == "standard_commodity_candidate_setup_invalid", "pure contract rejects missing field %s" % field)
		for bad in [null, true, 1, 1.0, StringName(str(valid[field])), "unexpected"]:
			var changed := valid.duplicate(true)
			changed[field] = bad
			_expect(Contract.standard_setup_reason(changed) == "standard_commodity_candidate_setup_invalid", "pure contract rejects altered field %s type %d" % [field, typeof(bad)])
			_expect(not _owner_reason(owner, changed, {}).is_empty(), "Owner rejects altered field %s type %d" % [field, typeof(bad)])
	for extra in ["initial_assets", "roles", "card_pool", "victory_threshold", "private_snapshot"]:
		var enlarged := valid.duplicate(true)
		enlarged[extra] = {"unapproved": 1}
		_expect(Contract.standard_setup_reason(enlarged) == "standard_commodity_candidate_setup_invalid", "pure contract rejects extra setup field %s" % extra)
		_expect(_owner_reason(owner, enlarged, {}) == "standard_commodity_candidate_setup_invalid", "Owner rejects extra setup field %s" % extra)

func _chapter_cases(owner: Node, flow: Node) -> void:
	var legacy_chapter_setup := {"economic_policy": Profile.PROFILE_ID, "profile_id": Profile.PROFILE_ID}
	_expect(_owner_reason(owner, legacy_chapter_setup, {}) == "commodity_candidate_requires_explicit_chapter", "two-field setup cannot opt standard match into native chain")
	for chapter_id in Chapter.Catalog.chapter_ids():
		var contract: Dictionary = Chapter.Catalog.start_contract(chapter_id)
		var game_parameters: Dictionary = (contract.get("game_parameters", {}) as Dictionary).duplicate(true)
		_expect(Chapter.validate_request(contract, game_parameters).get("valid") == true, "sealed chapter still validates %s" % chapter_id)
		var derived: Dictionary = flow.call("_commodity_setup_for_validated_chapter", contract)
		var enabled: bool = chapter_id in [Chapter.Catalog.FIRST_CHAPTER_ID, Chapter.Catalog.SECOND_CHAPTER_ID]
		_expect(derived == legacy_chapter_setup if enabled else derived.is_empty(), "Flow retains prior chapter economics routing %s" % chapter_id)
		var expected := "" if enabled else "commodity_candidate_chapter_not_enabled"
		_expect(_owner_reason(owner, legacy_chapter_setup, contract) == expected, "Owner retains prior two-field chapter gate %s" % chapter_id)
		_expect(_owner_reason(owner, Contract.standard_setup(), contract) == "commodity_economic_setup_invalid", "three-field standard setup cannot leak into chapter %s" % chapter_id)

func _early_flow_rejections(flow: Node) -> void:
	# These calls must reject before Flow consults its unset Ruleset/Runtime owners.
	_flow_reject(flow, {Contract.REQUEST_FIELD: "unknown"}, "standard_commodity_mode_invalid", "invalid mode fails before world creation")
	_flow_reject(flow, {Contract.REQUEST_FIELD: Profile.PROFILE_ID, "chapter_start_contract": []}, "chapter_setup_contract_not_dictionary", "non-dictionary chapter still fails original chapter validation")
	var contract: Dictionary = Chapter.Catalog.start_contract(Chapter.Catalog.FIRST_CHAPTER_ID)
	var mixed: Dictionary = (contract.get("game_parameters", {}) as Dictionary).duplicate(true)
	mixed["chapter_start_contract"] = contract
	mixed[Contract.REQUEST_FIELD] = Profile.PROFILE_ID
	_flow_reject(flow, mixed, "standard_commodity_candidate_cannot_mix_chapter", "mixed valid chapter/native mode rejected before owners")
	for semantic_field in Chapter.EXTERNAL_SEMANTIC_FIELDS:
		var forged := {Contract.REQUEST_FIELD: Profile.PROFILE_ID}
		forged[semantic_field] = {"caller_defined": 1}
		_flow_reject(flow, forged, "chapter_setup_external_semantic_not_allowed", "explicit candidate cannot forge role semantic %s" % semantic_field)
	var extra_chapter: Dictionary = (contract.get("game_parameters", {}) as Dictionary).duplicate(true)
	extra_chapter["chapter_start_contract"] = contract
	extra_chapter["extra"] = 1
	_flow_reject(flow, extra_chapter, "chapter_setup_parameters_not_exact", "original exact chapter parameters still reject extra fields")

func _owner_reason(owner: Node, setup: Dictionary, chapter: Dictionary) -> String:
	return str(owner.call("_v076_commodity_setup_reason", setup, chapter))

func _reject_request(parameters: Dictionary, chapter: Dictionary, expected: String, label: String) -> void:
	var result: Dictionary = Contract.validate_request(parameters, chapter)
	_expect(result.get("valid") == false and result.get("reason_code") == expected and not result.has("commodity_setup"), label)

func _flow_reject(flow: Node, parameters: Dictionary, expected: String, label: String) -> void:
	var before := var_to_bytes(parameters)
	var result: Dictionary = flow.call("_execute_new_game_transaction", parameters)
	_expect(result.get("accepted") == false and result.get("reason_code") == expected, label)
	_expect(var_to_bytes(parameters) == before, label + "; original request unchanged")

func _expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)