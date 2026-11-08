extends SceneTree
## Pure display component contract. No match, actor, fixture insertion, input,
## scene launch, timing measurement, or authority state mutation.

const Text := preload("res://scripts/ui/v076/v076_candidate_commodity_player_text.gd")
const Profile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const Manifest := preload("res://resources/content/alpha01/alpha01_content_manifest.tres")
const Catalog := preload("res://resources/cards/runtime/card_runtime_catalog_v06.tres")
const SOURCE_BINDINGS := {
	"res://scripts/ui/v075/v075_sample_game_screen.gd": "9E6DE12D47C4C84A092897D1102AAF58BCC007021F2C8B6ADDD3DAF25474D943",
	"res://scripts/ui/v076/v076_candidate_commodity_player_text.gd": "DE42D09CB7C23DC6DE389F643EBD4839D8A973079FEA81D5264F989661179079",
	"res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd": "DC15182C62CACACBE65E88AFA35B74EF89AAEE3D276BB12FF618BA88E3EE6249",
	"res://resources/content/alpha01/alpha01_content_manifest.tres": "302BFFB7912B2890EF8B02E37DC85F9D011341DDE2D5D5AA2A3685F0245902FF",
	"res://resources/content/alpha01/alpha01_content_manifest.gd": "A49C23E9FFDEE83D51D2AC1C5F2E6CEAA0E0837A43A73D0671F202D737911A1B",
	"res://resources/cards/runtime/card_runtime_catalog_v06.tres": "5872FFC01A91860D697DEB4FE23765C80FEB5697E085B2873DD0872136FB04E8",
	"res://scripts/cards/card_runtime_catalog_v06_resource.gd": "EF3DB4858CAD658268C2D63CF99A3727559F5B88B9115315EE604D57B7A68F8E",
	"res://data/cards/card_runtime_catalog_v06.json": "B59B73489D23578558D4A7688A03F50A3EF4D776CF528CD9EAFD0E1D2A0FCB40",
	"res://scripts/presentation/v076_deck_lifecycle_presentation.gd": "0EA526D6C04745940171EF99777DD1E291D18F19E8CD5B72D4416D83B19A70A9",
	"res://scripts/ui/v075/v075_public_action_arrangement.gd": "E7C9BE8F8DE0078E077CC0F04C023E7EE0BEA3AF727ECBB270DF5592020DF9D4",
}
const DISPLAY_FIELDS := [
	"short_effect", "effect", "full_effect", "rates_confirmed", "profile_id",
	"commodity_id", "level", "production_units_per_minute", "demand_units_per_minute",
]

var _checks: Array[Dictionary] = []
var _derived_rows: Array[Dictionary] = []
var _failure_count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for path in SOURCE_BINDINGS:
		_check(FileAccess.get_sha256(str(path)).to_upper() == SOURCE_BINDINGS[path], "source_binding:" + str(path))
	if _failure_count > 0:
		_finish()
		return
	var native_rows: Array = []
	var cards: Dictionary = {}
	for value in Manifest.acquisition_card_ids():
		var id := str(value)
		if not id.begins_with("commodity."):
			continue
		var item := Catalog.card_snapshot(id)
		var machine := item.get("machine", {}) as Dictionary
		var player := item.get("player", {}) as Dictionary
		native_rows.append({"commodity_id": machine.get("card_id"), "primary_color": machine.get("industry_id"), "level": 1})
		cards[id] = {
			"definition_id": id, "card_kind": "commodity_card", "primary_color": machine.get("industry_id"),
			"level": 1, "effect": player.get("effect", ""), "short_effect": player.get("short_effect", ""),
		}
	_check(cards.size() == 12, "real_manifest_native_skus_are_twelve")
	var prepared := Profile.build_runtime_config(native_rows)
	_check(prepared.get("accepted") == true, "real_profile_builds_without_number_changes")
	if prepared.get("accepted") != true or cards.is_empty():
		_finish()
		return
	var config := prepared.get("config", {}) as Dictionary
	for value in config.get("commodity_definitions", []) as Array:
		var definition := value as Dictionary
		var id := str(definition.commodity_id)
		var card := (cards[id] as Dictionary).duplicate(true)
		card["level"] = int(definition.level)
		var before := card.duplicate(true)
		var displayed := Text.for_authorized_card(card, true)
		var conversion := float(60 * Profile.TICKS_PER_SECOND) / float(int(definition.rate_denominator) * int(config.quantity_scale))
		var expected_production := float(definition.production_numerator) * conversion
		var expected_demand := float(definition.demand_numerator) * conversion
		var rates_match: bool = displayed.get("rates_confirmed") == true \
			and is_equal_approx(float(displayed.get("production_units_per_minute", -1)), expected_production) \
			and is_equal_approx(float(displayed.get("demand_units_per_minute", -1)), expected_demand)
		var expected_production_text := _number(expected_production)
		var expected_demand_text := _number(expected_demand)
		var text_matches: bool = str(displayed.get("short_effect", "")).contains("产 " + expected_production_text) \
			and str(displayed.get("short_effect", "")).contains("需 " + expected_demand_text) \
			and str(displayed.get("full_effect", "")).contains("基础生产 " + expected_production_text + " 单位/分") \
			and str(displayed.get("full_effect", "")).contains("基础需求 " + expected_demand_text + " 单位/分")
		_check(rates_match and text_matches and card == before, "profile_definition:" + id + ":L" + str(definition.level))
		_derived_rows.append({"commodity_id": id, "level": int(definition.level), "production_units_per_minute": expected_production, "demand_units_per_minute": expected_demand})
	var first_id := str(cards.keys()[0])
	var actual := (cards[first_id] as Dictionary).duplicate(true)
	var authored_before := actual.duplicate(true)
	_check(Text.for_authorized_card(actual, false).is_empty() and actual == authored_before, "legacy_returns_empty_and_keeps_authored_fields")
	_check(not str(actual.get("effect", "")).is_empty() and not str(actual.get("short_effect", "")).is_empty(), "legacy_actual_catalog_effect_present")
	var normal := {"definition_id": "facility.factory.industry.rank_1", "card_kind": "normal_card", "primary_color": "industry", "level": 1, "effect": "original normal face"}
	var normal_before := normal.duplicate(true)
	_check(Text.for_authorized_card(normal, true).is_empty() and normal == normal_before, "native_normal_acquisition_keeps_original_face")
	_check(Text.for_authorized_card({"instance_id": "opaque_public_back", "card_kind": "normal_card"}, true).is_empty(), "opaque_public_back_gets_no_text")
	for level in [0, 4, 1.5]:
		var unsupported := actual.duplicate(true)
		unsupported["level"] = level
		_check_unknown(Text.for_authorized_card(unsupported, true), "unsupported_level:" + str(level))
	var unknown := actual.duplicate(true)
	unknown["definition_id"] = "commodity.unregistered.rank_1"
	_check_unknown(Text.for_authorized_card(unknown, true), "unknown_sku_has_no_guessed_rates")
	var wrong_color := actual.duplicate(true)
	wrong_color["primary_color"] = "not_a_native_color"
	_check_unknown(Text.for_authorized_card(wrong_color, true), "wrong_color_has_no_guessed_rates")
	var clean_display := Text.for_authorized_card(actual, true)
	var extra_private := actual.duplicate(true)
	extra_private.merge({"owner_id": "PRIVATE_OWNER_SENTINEL", "instance_id": "PRIVATE_CARD_SENTINEL", "source_receipt_id": "PRIVATE_RECEIPT_SENTINEL", "opponent_demand": {"amount": 99999999, "note": "PRIVATE_DEMAND_SENTINEL"}, "future_supply": ["FUTURE_BAG_SENTINEL"]}, true)
	var extra_before := extra_private.duplicate(true)
	var filtered := Text.for_authorized_card(extra_private, true)
	_check(filtered == clean_display and extra_private == extra_before, "extra_private_fields_do_not_change_display_or_input")
	var allowed_only := true
	for field in filtered:
		allowed_only = allowed_only and DISPLAY_FIELDS.has(field)
	var filtered_json := JSON.stringify(filtered)
	_check(allowed_only and not filtered_json.contains("SENTINEL"), "output_only_public_display_fields_no_private_sentinels")
	var screen_source := FileAccess.get_file_as_string("res://scripts/ui/v075/v075_sample_game_screen.gd")
	_check(screen_source.count("CandidateCommodityPlayerText.for_authorized_card(") == 3, "screen_only_three_text_callsites")
	_check(screen_source.contains("var acquisition_display := card_projection.duplicate(true)") \
		and screen_source.contains("\"consume_acquisition_receipt\",\n\t\tprivate_receipt,\n\t\tacquisition_display,"), "acquisition_passes_display_copy_and_original_receipt")
	_check(not screen_source.contains("private_receipt[\"card_projection\"][\"effect\"]") \
		and not screen_source.contains("private_receipt[\"card_projection\"][\"short_effect\"]"), "no_new_effect_write_to_receipt_projection")
	_check(screen_source.contains("var item := _current_track_item(source_id)") \
		and screen_source.contains("var card := _commodity_card_by_id(str(payload.get(\"instance_id\", \"\")))"), "existing_current_own_membership_read_guards_retained")
	_check(screen_source.contains("var catalog_player_text: Dictionary = CandidateCommodityPlayerText.catalog_text_for_authorized_visible_commodity(item)") \
		and screen_source.contains("\"name\": str(catalog_player_text.get(\"name\", item.get(\"name\", \"商品 · \" + _combat_color_label(color))))") \
		and screen_source.contains("commodity_player_text.get(\"full_effect\", catalog_player_text.get(\"effect\", item.get(\"effect\", item.get(\"short_effect\", \"\"))))"), "visible_supply_catalog_name_and_native_full_effect_priority_wired")
	_check_catalog_public_fallback(cards)
	_finish()


func _check_catalog_public_fallback(cards: Dictionary) -> void:
	# Pure copies of already-authorized display DTOs. No game, actor state,
	# receipt, supply order, fixture injection, or hidden card reconstruction.
	for value in cards:
		var id: String = str(value)
		var selected: Dictionary = cards[id] as Dictionary
		var visible: Dictionary = {"card_kind": "commodity_card", "card_definition_id": id, "primary_color": selected["primary_color"]}
		var visible_before: Dictionary = visible.duplicate(true)
		var catalog: Dictionary = Catalog.card_snapshot(id)
		var player: Dictionary = catalog.get("player", {}) as Dictionary
		var expected: Dictionary = {"name": player["name"], "effect": player["effect"], "short_effect": player["short_effect"]}
		var fallback: Dictionary = Text.catalog_text_for_authorized_visible_commodity(visible)
		var native: Dictionary = Text.for_authorized_card(visible, true)
		var valid: bool = fallback == expected and visible == visible_before \
			and not str(fallback.get("name", "")).is_empty() \
			and str(fallback.get("effect", "")).contains("10 单位/分钟") \
			and str(fallback.get("short_effect", "")).contains("10 单位/分钟") \
			and Text.for_authorized_card(visible, false).is_empty() \
			and native.get("rates_confirmed") == true \
			and str(native.get("full_effect", "")).contains("基础生产 60 单位/分") \
			and str(native.get("full_effect", "")).contains("基础需求 60 单位/分")
		_check(valid, "real_sku_missing_source_fields_catalog_name_legacy10_native60:" + id)
	var first_id: String = str(cards.keys()[0])
	var first: Dictionary = cards[first_id] as Dictionary
	var base: Dictionary = {"card_kind": "commodity_card", "card_definition_id": first_id, "primary_color": first["primary_color"]}
	var clean: Dictionary = Text.catalog_text_for_authorized_visible_commodity(base)
	for rank_one in [1, 1.0]:
		var explicit_level: Dictionary = base.duplicate(true)
		explicit_level["level"] = rank_one
		_check(Text.catalog_text_for_authorized_visible_commodity(explicit_level) == clean, "catalog_explicit_rank_one:" + str(typeof(rank_one)))
	var rejected_cases: Array[Dictionary] = [
		{"id": "missing_kind", "drop": "card_kind"},
		{"id": "normal_kind", "set": {"card_kind": "normal_card"}},
		{"id": "public_back", "set": {"card_face_mode": "back"}},
		{"id": "public_none", "set": {"card_face_mode": "none"}},
		{"id": "anonymous_face", "set": {"card_face_mode": "anonymous"}},
		{"id": "anonymous_flag", "set": {"anonymous": true}},
		{"id": "anonymous_action", "set": {"anonymous_action_id": "opaque_action"}},
		{"id": "unknown_sku", "set": {"card_definition_id": "commodity.unregistered.rank_1"}},
		{"id": "wrong_color", "set": {"primary_color": "not_a_native_color"}},
		{"id": "upgraded_level", "set": {"level": 2}},
		{"id": "fractional_level", "set": {"level": 1.5}},
		{"id": "string_level", "set": {"level": "1"}},
		{"id": "bool_level", "set": {"level": true}},
		{"id": "null_level", "set": {"level": null}},
		{"id": "conflicting_identity_alias", "set": {"commodity_id": first_id, "definition_id": "commodity.unregistered.rank_1"}},
	]
	for entry in rejected_cases:
		var rejected: Dictionary = base.duplicate(true)
		if entry.has("drop"):
			rejected.erase(str(entry["drop"]))
		rejected.merge(entry.get("set", {}) as Dictionary, true)
		var rejected_before: Dictionary = rejected.duplicate(true)
		_check(Text.catalog_text_for_authorized_visible_commodity(rejected).is_empty() and rejected == rejected_before, "catalog_rejects:" + str(entry["id"]))
	var private_extra: Dictionary = base.duplicate(true)
	private_extra.merge({"owner_id": "PRIVATE_OWNER_SENTINEL", "source_receipt_id": "PRIVATE_RECEIPT_SENTINEL", "opponent_demand": {"note": "PRIVATE_DEMAND_SENTINEL"}, "future_supply": ["PRIVATE_FUTURE_SENTINEL"]}, true)
	var private_before: Dictionary = private_extra.duplicate(true)
	var filtered: Dictionary = Text.catalog_text_for_authorized_visible_commodity(private_extra)
	_check(filtered == clean and private_extra == private_before, "catalog_private_extra_fields_do_not_change_display_or_input")
	var allowed: bool = filtered.size() == 3
	for field in filtered:
		allowed = allowed and ["name", "effect", "short_effect"].has(field)
	_check(allowed and not JSON.stringify(filtered).contains("SENTINEL"), "catalog_returns_only_three_public_player_fields")

func _check_unknown(value: Dictionary, label: String) -> void:
	_check(value.get("rates_confirmed") == false \
		and not value.has("production_units_per_minute") and not value.has("demand_units_per_minute") \
		and str(value.get("short_effect", "")).contains("待确认"), label)


func _check(passed: bool, label: String) -> void:
	_checks.append({"id": label, "passed": passed})
	if not passed:
		_failure_count += 1
		printerr("FAIL: " + label)


func _number(value: float) -> String:
	return str(int(value)) if value == float(int(value)) else "%.2f" % value


func _finish() -> void:
	var report := {
		"schema": "v076.native_commodity_candidate_text_component_contract.v1",
		"passed": _failure_count == 0, "check_count": _checks.size(), "failure_count": _failure_count,
		"checks": _checks, "derived_rows": _derived_rows, "source_bindings": SOURCE_BINDINGS,
		"scope": "pure_display_component_and_static_wiring_only",
		"natural_gameplay": false, "visual_acceptance": false, "runtime_privacy_acceptance": false,
		"full_match_acceptance": false, "performance_acceptance": false,
		"authority_state_or_receipt_mutated": false,
		"helper_is_authorization_boundary": false,
	}
	var encoded := JSON.stringify(report, "\t")
	var report_path := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--native-text-report="):
			report_path = argument.trim_prefix("--native-text-report=")
	if not report_path.is_empty():
		var normalized := report_path.replace("\\", "/")
		if not normalized.begins_with("E:/SpaceSyndicateData/evidence/") or normalized.contains("/../"):
			printerr("Component report destination must remain under explicit E evidence root")
			quit(1)
			return
		var file := FileAccess.open(report_path, FileAccess.WRITE)
		if file == null:
			printerr("Could not write requested E component report")
			quit(1)
			return
		file.store_string(encoded)
		file.close()
		if FileAccess.get_file_as_string(report_path) != encoded:
			printerr("E component report exact readback mismatch")
			quit(1)
			return
		print("TEXT_COMPONENT_REPORT: " + report_path)
	print("V076_NATIVE_COMMODITY_TEXT_CONTRACT_PASS" if _failure_count == 0 else "V076_NATIVE_COMMODITY_TEXT_CONTRACT_FAIL")
	print("checks=%d failures=%d; component_only=true natural_gameplay=false visual_acceptance=false" % [_checks.size(), _failure_count])
	quit(0 if _failure_count == 0 else 1)