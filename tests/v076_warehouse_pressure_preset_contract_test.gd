extends SceneTree

# Configuration-only test. No Main, Kernel, fixture progress or gameplay proof.
const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const Setup := preload("res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd")
const Supply := preload("res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd")
const Preset := preload("res://scripts/v076/chapter/v076_chapter_warehouse_pressure_preset.gd")
var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var base := Catalog.start_contract(Catalog.SECOND_CHAPTER_ID)
	var practice := Catalog.start_contract(Catalog.SECOND_CHAPTER_ID, Preset.VARIANT_ID)
	_expect(Catalog.chapter_ids().size() == 5, "preset does not add a sixth chapter")
	_expect(not base.has("variant_id") and int((base.game_parameters as Dictionary).seed) == 900626424 and int(base.chapter_revision) == 3, "original chapter-two default contract and revision remain isolated")
	_expect(Catalog.variants(Catalog.FIRST_CHAPTER_ID).is_empty() and Catalog.variants(Catalog.SECOND_CHAPTER_ID).size() == 1, "one optional second-chapter-only public variant")
	_expect(bool(Catalog.validate_start_contract(base).get("valid", false)), "default sealed contract remains valid")
	_expect(bool(Catalog.validate_start_contract(practice).get("valid", false)), "known practice sealed contract validates")
	_expect(practice.variant_id == Preset.VARIANT_ID and int((practice.game_parameters as Dictionary).seed) == 900631999 and int((practice.game_parameters as Dictionary).map_seed) == 900626424, "practice uses only its declared legal fixed seed")
	_expect(base.objective_spec == practice.objective_spec and base.unlock_spec == practice.unlock_spec, "scenario never changes paid objective or rewards")
	_expect(base.setup_declaration.card_pool == practice.setup_declaration.card_pool and Supply.track_config_for_contract(base) == Supply.track_config_for_contract(practice), "actual original six unique SKU supply and ratio retained")
	_expect(Supply.DEFINITION_IDS.size() == 6 and Supply.DEFINITION_IDS.count(Preset.PRODUCT_ID) == 1, "five sources arise as independent instances, never duplicated SKU definitions")
	_expect(practice.setup_declaration.initial_assets == base.setup_declaration.initial_assets and (practice.setup_declaration.initial_facilities as Array).is_empty(), "no starter assets or prebuilt facilities")
	_expect(practice.setup_declaration.initial_dbg == base.setup_declaration.initial_dbg and practice.setup_declaration.ai == base.setup_declaration.ai, "native Starter draw and AI preserved")
	_expect(bool(Setup.validate_request(practice, practice.game_parameters).get("valid", false)), "existing exact new-game setup validation accepts declared variant")
	_expect(Catalog.start_contract(Catalog.FIRST_CHAPTER_ID, Preset.VARIANT_ID).is_empty() and Catalog.start_contract(Catalog.SECOND_CHAPTER_ID, "unknown").is_empty(), "wrong chapter and unknown variants reject")
	var altered := practice.duplicate(true)
	altered.game_parameters.seed += 1
	_expect(not bool(Catalog.validate_start_contract(altered).get("valid", false)), "changed seed cannot impersonate the preset")
	var altered_parameters := (practice.game_parameters as Dictionary).duplicate(true)
	altered_parameters["assets"] = {"life": 100}
	_expect(not bool(Setup.validate_request(practice, altered_parameters).get("valid", false)), "external resource arguments cannot grant startup assets")
	altered = practice.duplicate(true)
	altered.variant_id = true
	_expect(not bool(Catalog.validate_start_contract(altered).get("valid", false)), "non-string variant id fails closed")
	altered = practice.duplicate(true)
	altered.setup_declaration.practice_scenario.warehouse_required = true
	_expect(not bool(Catalog.validate_start_contract(altered).get("valid", false)), "UI cannot make optional warehouse compulsory")
	print("V076_WAREHOUSE_PRESSURE_PRESET_CONTRACT|checks=%d|passed=%d|failures=%s|gameplay_evidence=false" % [_checks, _checks - _failures.size(), JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
