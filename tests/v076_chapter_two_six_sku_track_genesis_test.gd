extends SceneTree

# Production SharedTrack genesis-only component contract. No Main, Owner
# instance, Kernel, OS input, chapter progress, gameplay recording or visual proof.
# Four batch boundaries use explicitly synthetic component receipts, and the
# availability trace excludes competitor purchases. It is not natural gameplay.
const Shared := preload("res://scripts/v074/track/v074_shared_sushi_track_core.gd")
const Core := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const Registry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const Manifest := preload("res://resources/content/alpha01/alpha01_content_manifest.tres")
const Profile := preload("res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd")
const SEED := 900626424
const LOCAL := "player.local"
const ROSTER := [LOCAL, "player.ai.1", "player.ai.2", "player.ai.3"]
const EXPECTED_IDS := [
	"commodity.deep_sea_fungal_mat.rank_1",
	"commodity.ring_crystal_battery.rank_1",
	"commodity.gravity_ceramic.rank_1",
	"commodity.living_chip.rank_1",
	"commodity.dream_fragrance.rank_1",
	"commodity.blue_tide_algae.rank_1",
]
var _checks := 0
var _passed := 0
var _failures: Array[String] = []
var _timeline: Array[Dictionary] = []
var _seen_sources: Dictionary = {}
var _first_pair_batch: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_expect(Profile.POOL_ID == "v076.chapter2.one_sku_per_color.v1", "explicit chapter-2 pool identity")
	_expect(Profile.DEFINITION_IDS == EXPECTED_IDS, "six actual Alpha first-per-color IDs and order")
	_expect(Profile.COLORS == Core.COLOR_IDS, "profile keeps the canonical six-color order")
	var selected: Dictionary = Manifest.runtime_selection_snapshot()
	var standard_ids := ((selected.get("acquisition", {}) as Dictionary).get("commodity_track_rank_1_ids", []) as Array).duplicate(true)
	_expect(standard_ids.size() == 12, "actual standard Alpha source still contains twelve SKUs")
	var standard_config := _config(standard_ids)
	var chapter_config := _config(EXPECTED_IDS)
	chapter_config.merge(Profile.track_config(), true)
	_expect(chapter_config.get("commodity_definition_pool_id") == Profile.POOL_ID, "new pool is explicitly declared at genesis")
	var standard := Shared.new()
	var chapter := Shared.new()
	var standard_started: Dictionary = standard.start_match(ROSTER, SEED, standard_config)
	var chapter_started: Dictionary = chapter.start_match(ROSTER, SEED, chapter_config)
	_expect(bool(standard_started.get("accepted", false)), "standard twelve-SKU no-policy genesis accepts")
	_expect(bool(chapter_started.get("accepted", false)), "explicit six-SKU genesis accepts: " + JSON.stringify(chapter_started))
	var undeclared := Shared.new()
	_expect(not bool(undeclared.start_match(ROSTER, SEED, _config(EXPECTED_IDS)).get("accepted", false)), "six SKUs without policy fail closed")
	var extra := chapter_config.duplicate(true)
	(extra["commodity_definition_ids"] as Array).append("commodity.titanium_shell_clam.rank_1")
	_expect(not bool(Shared.new().start_match(ROSTER, SEED, extra).get("accepted", false)), "extra catalog SKU is rejected by exact declared pool")
	var wrong := chapter_config.duplicate(true)
	(wrong["commodity_definition_ids"] as Array)[2] = "commodity.titanium_shell_clam.rank_1"
	_expect(not bool(Shared.new().start_match(ROSTER, SEED, wrong).get("accepted", false)), "same-color unselected SKU is rejected by exact declared pool")
	var unknown := chapter_config.duplicate(true)
	unknown["commodity_definition_pool_id"] = "v076.chapter2.unknown.v1"
	_expect(not bool(Shared.new().start_match(ROSTER, SEED, unknown).get("accepted", false)), "unknown policy fails closed")
	if not bool(standard_started.get("accepted", false)) or not bool(chapter_started.get("accepted", false)):
		_finish()
		return
	_expect(((_state(standard).get("commodity_supply_state", {}) as Dictionary).get("templates", []) as Array) == standard_ids, "standard keeps exact original twelve templates")
	_expect(((_state(chapter).get("commodity_supply_state", {}) as Dictionary).get("templates", []) as Array) == EXPECTED_IDS, "teaching genesis uses only its six declared templates")
	for batch in range(1, 5):
		_pair_invariants(standard, chapter, batch)
		_record_offers(chapter, batch)
		if batch < 4:
			var before_standard_scroll: int = standard.authoritative_scroll_sequence_v1()
			var before_chapter_scroll: int = chapter.authoritative_scroll_sequence_v1()
			_expect(_batch_boundary(standard, batch, "standard"), "standard synthetic component boundary commits once")
			_expect(_batch_boundary(chapter, batch, "chapter"), "teaching synthetic component boundary commits once")
			_expect(_advance_once(standard, "standard.%d" % batch), "standard native step-one advance accepts")
			_expect(_advance_once(chapter, "chapter.%d" % batch), "teaching native step-one advance accepts")
			_expect(standard.authoritative_scroll_sequence_v1() == before_standard_scroll + 1 and chapter.authoritative_scroll_sequence_v1() == before_chapter_scroll + 1, "both timelines advance exactly one scroll sequence")
	# This expectation proves component availability, not a human/AI acquisition.
	var industry_key := LOCAL + "|commodity.gravity_ceramic.rank_1"
	_expect(_first_pair_batch.has(industry_key) and int(_first_pair_batch.get(industry_key, 99)) <= 4, "local player can encounter two distinct claimable industry sources by batch four without rival acquisitions")
	_finish()


func _config(ids: Array) -> Dictionary:
	return {"balance_profile_id": Core.BALANCE_PROFILE_ID,
		"balance_profile_fingerprint": Core.BALANCE_PROFILE_FINGERPRINT,
		"normal_card_ratio_basis_points": 6000,
		"commodity_card_ratio_basis_points": 4000,
		"local_visible_slot_count": 10,
		"match_instance_id": "match.component.chapter2.sixsku",
		"card_definition_registry_id": Registry.REGISTRY_ID,
		"commodity_definition_ids": ids.duplicate(true)}


func _state(track: RefCounted) -> Dictionary:
	return ((track.call("core_authority_v1") as Dictionary).get("authority_state", {}) as Dictionary).duplicate(true)


func _pair_invariants(standard: RefCounted, chapter: RefCounted, batch: int) -> void:
	var baseline := _state(standard)
	var actual := _state(chapter)
	_expect(bool((standard.call("validation_report_v1") as Dictionary).get("valid", false)) and bool((chapter.call("validation_report_v1") as Dictionary).get("valid", false)), "batch %d both complete Track states validate" % batch)
	_expect(baseline.get("type_supply_state") == actual.get("type_supply_state"), "batch %d whole 60/40 type stream remains identical" % batch)
	_expect(baseline.get("color_cycle_state") == actual.get("color_cycle_state"), "batch %d whole six-color authority stream remains identical" % batch)
	_expect(baseline.get("normal_supply_state") == actual.get("normal_supply_state"), "batch %d normal DBG purchase card supply remains identical" % batch)
	_expect(baseline.get("hidden_lead_cycle_state") == actual.get("hidden_lead_cycle_state"), "batch %d hidden lead/segment order remains identical" % batch)
	var ratios := (actual.get("type_supply_state", {}) as Dictionary).get("ratio_basis_points", {}) as Dictionary
	_expect(ratios == {"normal_card": 6000, "commodity_card": 4000}, "batch %d exact ordinary/commodity supply ratio" % batch)
	var weights := (actual.get("color_cycle_state", {}) as Dictionary).get("distribution_weight_units", {}) as Dictionary
	var uniform := weights.size() == 6
	for color in Core.COLOR_IDS:
		uniform = uniform and int(weights.get(color, -1)) == 10000
	_expect(uniform, "batch %d initial unmodified color weights remain uniform" % batch)
	_expect(_identity_geometry(baseline) == _identity_geometry(actual), "batch %d instance identity/type/color/normal definition/path geometry remain equal" % batch)
	var pool_only := true
	for value in (actual.get("track_state", {}) as Dictionary).get("items", []) as Array:
		var item := value as Dictionary
		if str(item.get("card_kind", "")) == "commodity_card":
			pool_only = pool_only and str(item.get("card_definition_id", "")) in EXPECTED_IDS
	_expect(pool_only, "batch %d commodity offers contain only the declared six real SKUs" % batch)


func _identity_geometry(state: Dictionary) -> Array:
	var rows: Array = []
	for value in (state.get("track_state", {}) as Dictionary).get("items", []) as Array:
		var item := value as Dictionary
		rows.append([item.get("instance_id"), item.get("card_kind"), item.get("primary_color"),
			item.get("path_position"), item.get("segment_owner_id"), item.get("claimable_from_scroll_sequence"),
			item.get("card_definition_id") if item.get("card_kind") == "normal_card" else "chapter_pool_changes_only_commodity_sku"])
	return rows


func _record_offers(track: RefCounted, batch: int) -> void:
	for owner in ROSTER:
		var projection: Dictionary = track.call("player_projection_v1", owner)
		var facts := projection.get("viewer_private_facts", {}) as Dictionary
		var offers: Array[Dictionary] = []
		for value in facts.get("own_segment_items", []) as Array:
			var item := value as Dictionary
			if item.get("card_kind") != "commodity_card":
				continue
			var row := {"source_instance_id": item.get("instance_id"), "definition_id": item.get("card_definition_id"),
				"color": item.get("primary_color"), "slot": item.get("local_slot_index"),
				"claimable": item.get("claimable"), "claimability_state": item.get("claimability_state"),
				"claimable_from_scroll_sequence": item.get("claimable_from_scroll_sequence")}
			offers.append(row)
			if item.get("claimable") != true:
				continue
			var key := str(owner) + "|" + str(item.get("card_definition_id", ""))
			var ids := _seen_sources.get(key, {}) as Dictionary
			ids[str(item.get("instance_id", ""))] = true
			_seen_sources[key] = ids
			if ids.size() >= 2 and not _first_pair_batch.has(key):
				_first_pair_batch[key] = batch
		_timeline.append({"batch": batch, "viewer_owner": owner,
			"scroll_sequence": track.call("authoritative_scroll_sequence_v1"), "actual_own_segment_commodity_offers": offers,
			"competitor_purchases_and_UI_visibility_not_simulated": true})


func _batch_boundary(track: RefCounted, batch: int, label: String) -> bool:
	# Valid synthetic receipt for isolated Track boundary semantics. No assets
	# are awarded, no facility state is injected, and no real match is driven.
	var boundary := {"schema_version": Core.COMPLETED_BATCH_RECEIPT_SCHEMA_VERSION,
		"contract_id": Core.COMPLETED_BATCH_RECEIPT_ID,
		"receipt_id": "receipt.component.%s.%d" % [label, batch],
		"batch_id": "batch.component.%s.%d" % [label, batch],
		"lineage_fingerprint": ("component boundary " + label + str(batch)).sha256_text(),
		"operation_id": "refresh_assets_after_batch", "accepted": true,
		"reason_code": "frozen_snapshot_applied", "state_revision": batch,
		"actor_id": "", "action_id": "", "outcome_id": "assets_refreshed",
		"invalid_target_policy_id": "none", "public_history_reason_code": "none",
		"asset_refund_applied": false, "normal_card_destination": "none",
		"action_slot_refunded": false, "intent_id": "", "intent_fingerprint": ""}
	boundary = Core.sealed_copy(boundary, "receipt_fingerprint")
	var intent: Dictionary = track.call("build_intent_v1", "request.component.boundary.%s.%d" % [label, batch],
		"system", Core.ACTION_COMMIT_BATCH_BOUNDARY, {"completed_batch_receipt": boundary})
	return bool((track.call("apply_intent_v1", intent) as Dictionary).get("accepted", false))


func _advance_once(track: RefCounted, label: String) -> bool:
	var intent: Dictionary = track.call("build_intent_v1", "request.component.advance." + label,
		"system", Core.ACTION_ADVANCE_TRACK, {"steps": 1})
	return bool((track.call("apply_intent_v1", intent) as Dictionary).get("accepted", false))


func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if ok:
		_passed += 1
	else:
		_failures.append(label)
		push_error(label)


func _finish() -> void:
	print("V076_CHAPTER_TWO_SIX_SKU_COMPONENT|" + JSON.stringify({"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks, "passed": _passed, "seed": SEED, "source_roster_order": ROSTER,
		"component_genesis_only": true, "synthetic_boundary_receipts": true,
		"ignored_AI_acquisitions": true, "formal_Main": false, "natural_gameplay": false,
		"visual_acceptance": false, "human_green": false,
		"timeline": _timeline, "same_SKU_two_distinct_claimable_sources_first_batch": _first_pair_batch,
		"failures": _failures}))
	quit(0 if _failures.is_empty() else 1)
