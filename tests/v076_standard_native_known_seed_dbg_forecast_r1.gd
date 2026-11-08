extends "res://tests/v076_standard_native_track_seed_discovery_r1.gd"

# Pure fixture: exactly two already discovered standard seeds, no seed sweep.
# It creates only player.local DBG and one normal Track; no Main, AI DBG or map.
# Real Track purchase/escrow/discard/refill APIs are used in these new objects.
# Deck-token availability is not a playable facility target, payment or GDP proof.
const ForecastDBG := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const ForecastDefinitions := preload("res://scripts/v07_semantic/v072_card_definition_registry.gd")
const ForecastOwner := preload("res://scripts/v073_runtime/v073_sample_runtime_owner.gd")
const ForecastPort := preload("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd")
const KNOWN_SEEDS := [900626880, 900626970]
const PARENT_PATH := "tests/v076_standard_native_track_seed_discovery_r1.gd"
const LOCAL_SEED_OFFSET := 104729
const MAX_DBG_BATCHES := 4
var _forecast_deadline: int = 0
var _forecast_request: int = 0
var _forecast_catalog: Dictionary = {}


func _run() -> void:
    var began: int = Time.get_ticks_msec()
    _forecast_deadline = began + 30000
    var players_text: String = _arg("--forecast-players", "6")
    _epoch = _arg("--seed-source-epoch")
    _root = OS.get_environment("V076_STANDARD_NATIVE_SEED_DISCOVERY_ROOT").replace("\\", "/").trim_suffix("/")
    var binding_path: String = _arg("--seed-source-bindings-path").replace("\\", "/")
    _bindings_sha = _arg("--seed-source-bindings-sha256").to_upper()
    if players_text not in ["4", "6"]:
        _fail("forecast accepts only existing normal player counts4/6")
    var players: int = int(players_text)
    if _epoch.is_empty() or not _root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
        _fail("fresh epoch and guarded E evidence root required")
    if not binding_path.to_lower().begins_with("e:/spacesyndicatedata/") or _bindings_sha.length() != 64 or not FileAccess.file_exists(binding_path):
        _fail("actual E source binding path and SHA required")
    if _failures.is_empty():
        var binding_bytes: PackedByteArray = FileAccess.get_file_as_bytes(binding_path)
        if binding_bytes.size() > FILE_CAP or _sha(binding_bytes) != _bindings_sha:
            _fail("bindings UTF8 SHA/64KiB cap mismatch")
        else:
            var parsed: Variant = JSON.parse_string(binding_bytes.get_string_from_utf8())
            if not parsed is Array:
                _fail("source binding closed Array required")
            else:
                _bindings = parsed as Array
    var paths: Array[String] = []
    for row in _bindings:
        if row is Dictionary:
            paths.append(str((row as Dictionary).get("path", "")))
    if not paths.has(PARENT_PATH) or not paths.has("scripts/v07_semantic/v07_dbg_deck_core.gd") or not paths.has("scripts/v073_runtime/v073_sample_runtime_owner.gd") or not paths.has("scripts/v07_semantic/v07_track_acquisition_authority_port.gd"):
        _fail("forecast parent and real local acquisition/DBG sources must be bound")
    if _failures.is_empty() and DirAccess.make_dir_recursive_absolute(_root) not in [OK, ERR_ALREADY_EXISTS]:
        _fail("cannot create fresh E forecast output")
    if not _failures.is_empty() or not _source("before"):
        print("STANDARD_KNOWN_SEED_DBG_FORECAST|status=FAIL|tested=0|failures=%d|natural_gameplay=false" % _failures.size())
        quit(1)
        return
    var selected: Dictionary = Manifest.runtime_selection_snapshot()
    var ids: Array = (selected.get("acquisition", {}) as Dictionary).get("commodity_track_rank_1_ids", []) as Array
    if ids.size() != 12 or not ids.has(PRODUCT) or Registry.standard_definition_id("warehouse", "industry", 1) != WAREHOUSE:
        _fail("unchanged original twelve-SKU standard catalog required")
    var rows: Array[Dictionary] = []
    for seed_variant in KNOWN_SEEDS:
        if not _forecast_in_time("known seed boundary") or not _failures.is_empty():
            break
        rows.append(_forecast_seed(int(seed_variant), players, ids))
        await process_frame
    if _failures.is_empty():
        _source("after")
    _forecast_in_time("final source/readback boundary")
    var report: Dictionary = {
        "schema": "V076StandardKnownSeedDBGForecastFixtureV1",
        "status": "FORECAST_ONLY" if _failures.is_empty() else "FAIL",
        "source_epoch": _epoch, "source_before_after": _refs.duplicate(true),
        "normal_configuration": {"players": players, "regions": 16, "complexity": "STANDARD", "profile": "BALANCED"},
        "known_seeds_only": KNOWN_SEEDS, "seeds_tested": rows.size(), "seed_rows": rows,
        "standard_pool": ids, "standard_pool_count": ids.size(), "source_bindings_count": _bindings.size(),
        "maximum_wall_msec": 30000, "maximum_dbg_batches_per_seed": MAX_DBG_BATCHES,
        "wall_msec": Time.get_ticks_msec() - began, "local_DBG_seed_formula": "normal seed + (local index0 + 1) * 104729",
        "natural_gameplay": false, "fixture_opportunity_only": true, "Main_started": false,
        "AI_private_DBG_count": 0, "AI_acquisition_timing_proven": false,
        "facility_target_legality_proven": false, "paid_asset_affordability_proven": false,
        "production_matching_or_warehouse_sale_proven": false,
        "numeric_or_supply_override_count": 0, "existing_game_state_injection_count": 0,
        "limits": ["Only local viewer-private hand/discard and own Track segment are read; no rival private state",
            "New fixture objects use original standard roster/pool/ratios, default cash and real purchase port",
            "At most five actual zero-asset Starter tokens reserve/lock/play per DBG batch; no map actions are asserted",
            "Purchased warehouse is retained if drawn; no paid warehouse play or synthetic income is simulated",
            "6p roster changes own supply relative to4p; neither forecast is a real Main result",
            "The normal four/six-player full-round victory rule is unchanged and is not simulated here"],
        "failures": _failures}
    var saved: bool = _save("known-seed-dbg-forecast.json", report)
    print("STANDARD_KNOWN_SEED_DBG_FORECAST|status=%s|tested=%d|players=%d|failures=%d|natural_gameplay=false" % ["FORECAST_ONLY" if _failures.is_empty() and saved else "FAIL", rows.size(), players, _failures.size()])
    quit(0 if _failures.is_empty() and saved else 1)


func _forecast_in_time(purpose: String) -> bool:
    if Time.get_ticks_msec() >= _forecast_deadline:
        return _fail("original bounded30s fixture deadline: " + purpose)
    return true


func _forecast_seed(seed: int, players: int, ids: Array) -> Dictionary:
    _forecast_catalog = {}
    var roster: Array[String] = [LOCAL]
    for index in range(1, players):
        roster.append("player.ai.%d" % index)
    var track: RefCounted = Shared.new()
    var config: Dictionary = {"balance_profile_id": Shared.BALANCE_PROFILE_ID,
        "balance_profile_fingerprint": Shared.BALANCE_PROFILE_FINGERPRINT,
        "normal_card_ratio_basis_points": 6000, "commodity_card_ratio_basis_points": 4000,
        "local_visible_slot_count": 10, "match_instance_id": "match.v075.sample.%d.1" % absi(seed),
        "card_definition_registry_id": Registry.REGISTRY_ID, "commodity_definition_ids": ids.duplicate(true)}
    var started: Dictionary = track.call("start_match", roster, seed, config) as Dictionary
    if started.get("accepted") != true:
        _fail("actual normal Track rejected known seed%d: %s" % [seed, JSON.stringify(started)])
        return {"seed": seed, "track_start": started}
    var projection: Dictionary = track.call("player_projection_v1", LOCAL) as Dictionary
    if projection.get("viewer_actor_id") != LOCAL:
        _fail("known-seed own Track viewer mismatch")
        return {"seed": seed}
    var own: Array = (projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
    if own.size() != 10:
        _fail("normal local segment must have ten visible slots")
    var own_rows: Array[Dictionary] = []
    var goods: Array[Dictionary] = []
    var warehouse: Dictionary = {}
    for variant in own:
        var item: Dictionary = variant as Dictionary
        var item_row: Dictionary = {"instance_id": item.get("instance_id"), "card_definition_id": item.get("card_definition_id"),
            "card_kind": item.get("card_kind"), "claimable": item.get("claimable"), "local_slot_index": item.get("local_slot_index")}
        own_rows.append(item_row)
        if item.get("claimable") == true and item.get("card_definition_id") == PRODUCT and item.get("card_kind") == "commodity_card":
            goods.append(item_row)
        if warehouse.is_empty() and item.get("claimable") == true and item.get("card_definition_id") == WAREHOUSE and item.get("card_kind") == "normal_card":
            warehouse = item_row.duplicate(true)
    var dbg: RefCounted = ForecastDBG.new()
    var local_seed: int = seed + LOCAL_SEED_OFFSET
    var initialized: Dictionary = dbg.call("initialize", LOCAL, local_seed) as Dictionary
    if initialized.get("initialized") != true:
        _fail("local actual DBG initialization failed")
        return {"seed": seed, "initialized": initialized}
    var initial: Dictionary = _forecast_read_local(dbg, "initial_hand")
    var purchase: Dictionary = {}
    if not warehouse.is_empty() and _failures.is_empty():
        purchase = _forecast_purchase(dbg, track, warehouse, seed)
    var snapshots: Array[Dictionary] = [] # Initial hand is already retained once as initial_own_hand.
    snapshots.append(_forecast_read_local(dbg, "after_actual_purchase_or_bounded_miss"))
    var actions: Array[Dictionary] = []
    var first_factory_batch: int = -1
    var first_market_batch: int = -1
    var first_both_batch: int = -1
    var warehouse_available_batch: int = -1
    var warehouse_id: String = str(purchase.get("destination_instance_id", ""))
    for batch in range(1, MAX_DBG_BATCHES + 1):
        if not _forecast_in_time("local DBG batch") or not _failures.is_empty():
            break
        var before: Dictionary = _forecast_read_local(dbg, "before_token_batch%d" % batch)
        if int(before.get("batch_index", -1)) != batch or before.get("phase") != ForecastDBG.PHASE_BATCH:
            _fail("local real DBG phase/batch mismatch")
            break
        snapshots.append(before)
        var factory_visible: bool = before.get("industry_factory_visible") == true
        var market_visible: bool = before.get("industry_market_visible") == true
        if first_factory_batch < 0 and factory_visible:
            first_factory_batch = batch
        if first_market_batch < 0 and market_visible:
            first_market_batch = batch
        if first_both_batch < 0 and factory_visible and market_visible:
            first_both_batch = batch
        if warehouse_available_batch < 0 and not warehouse_id.is_empty() and (before.get("hand_ids", []) as Array).has(warehouse_id):
            warehouse_available_batch = batch
        var playable: Array[String] = []
        for id_variant in before.get("hand_ids", []) as Array:
            var card_id: String = str(id_variant)
            var card: Dictionary = _forecast_catalog.get(card_id, {}) as Dictionary
            if int(card.get("primary_asset_cost", -1)) == 0 and str(card.get("origin_class", "")) == ForecastDefinitions.ORIGIN_STARTER and not (before.get("hand_locked_ids", []) as Array).has(card_id):
                playable.append(card_id)
        if playable.size() > 5:
            _fail("normal hand/ordinary five-token limit changed")
            break
        for card_id in playable:
            if not _forecast_apply(dbg, ForecastDBG.ACTION_RESERVE_CARD_SUBMISSION, {"instance_id": card_id}, true, actions):
                break
        if not _failures.is_empty() or not _forecast_apply(dbg, ForecastDBG.ACTION_LOCK_LOCAL_QUEUE, {"batch_id": batch}, true, actions):
            break
        for card_id in playable:
            if not _forecast_apply(dbg, ForecastDBG.ACTION_PLAY_CARD, {"instance_id": card_id}, false, actions):
                break
        if not _failures.is_empty() or not _forecast_apply(dbg, ForecastDBG.ACTION_COMPLETE_BATCH, {}, true, actions):
            break
        var refill: Dictionary = _forecast_read_local(dbg, "after_refill_batch%d_available_batch%d" % [batch, batch + 1])
        snapshots.append(refill)
        if int(refill.get("hand_count", 0)) > 5 or int(refill.get("committed_escrow_count", -1)) != 0:
            _fail("actual complete batch did not preserve hand5/empty escrow")
            break
        if warehouse_available_batch < 0 and not warehouse_id.is_empty() and (refill.get("hand_ids", []) as Array).has(warehouse_id):
            warehouse_available_batch = batch + 1
        if batch < MAX_DBG_BATCHES and not _forecast_apply(dbg, ForecastDBG.ACTION_END_MAINTENANCE, {}, false, actions):
            break
    return {"seed": seed, "players": players, "local_DBG_seed": local_seed, "track_configuration": config,
        "local_viewer": LOCAL, "own_visible_segment": own_rows, "claimable_target_SKU_count": goods.size(),
        "claimable_target_SKU_sources": goods, "claimable_industry_warehouse_source": warehouse,
        "initial_own_hand": initial, "actual_fixture_purchase": purchase,
        "first_industry_factory_available_batch": first_factory_batch, "first_industry_market_available_batch": first_market_batch,
        "first_both_industry_starters_in_hand_batch": first_both_batch,
        "warehouse_first_hand_available_batch": warehouse_available_batch,
        "own_card_metadata_by_instance": _forecast_catalog.duplicate(true),
        "fixture_local_snapshots": snapshots, "actual_DBG_token_actions": actions,
        "natural_gameplay": false, "zero_asset_Starter_token_cycle_only": true,
        "warehouse_fixture_bought": purchase.get("accepted") == true, "ware_sale_or_payable_proven": false}


func _forecast_read_local(dbg: RefCounted, checkpoint: String) -> Dictionary:
    var projected: Dictionary = dbg.call("player_projection", LOCAL) as Dictionary
    if projected.get("visibility_scope") != "viewer_private":
        _fail("DBG forecast must use actual local viewer-private projection")
        return {}
    var facts: Dictionary = projected.get("facts", {}) as Dictionary
    var hand_ids: Array[String] = []
    var hand_locked_ids: Array[String] = []
    var factory: bool = false
    var market: bool = false
    for variant in facts.get("hand", []) as Array:
        var card: Dictionary = variant as Dictionary
        var card_id: String = str(card.get("instance_id", ""))
        _forecast_register_card(card)
        hand_ids.append(card_id)
        if card.get("locked") == true:
            hand_locked_ids.append(card_id)
        if card.get("primary_color") == "industry" and int(card.get("primary_asset_cost", -1)) == 0:
            factory = factory or card.get("card_type") == "factory"
            market = market or card.get("card_type") == "market"
    var discard_ids: Array[String] = []
    for variant in facts.get("discard", []) as Array:
        var card: Dictionary = variant as Dictionary
        _forecast_register_card(card)
        discard_ids.append(str(card.get("instance_id", "")))
    return {"checkpoint": checkpoint, "visibility_scope": projected.get("visibility_scope"), "viewer": LOCAL,
        "phase": facts.get("phase"), "batch_index": facts.get("batch_index"), "hand_ids": hand_ids, "hand_locked_ids": hand_locked_ids,
        "hand_count": facts.get("hand_count"), "draw_pile_count": facts.get("draw_pile_count"),
        "discard_ids": discard_ids, "discard_count": facts.get("discard_count"), "committed_escrow_count": facts.get("committed_escrow_count"),
        "industry_factory_visible": factory, "industry_market_visible": market,
        "normal_deck_total_card_count": facts.get("normal_deck_total_card_count")}


func _forecast_card(card: Dictionary) -> Dictionary:
    return {"instance_id": card.get("instance_id"), "definition_id": card.get("definition_id"),
        "primary_color": card.get("primary_color"), "card_type": card.get("card_type"), "level": card.get("level"),
        "origin_class": card.get("origin_class"), "primary_asset_cost": card.get("primary_asset_cost")}


func _forecast_register_card(card: Dictionary) -> void:
    var identity: String = str(card.get("instance_id", ""))
    var immutable: Dictionary = _forecast_card(card)
    if identity.is_empty():
        _fail("local projected card has no instance identity")
    elif _forecast_catalog.has(identity) and JSON.stringify(_forecast_catalog[identity]) != JSON.stringify(immutable):
        _fail("projected immutable card metadata changed for actual ID: " + identity)
    else:
        _forecast_catalog[identity] = immutable


func _forecast_apply(dbg: RefCounted, action: String, arguments: Dictionary, authority: bool, rows: Array[Dictionary]) -> bool:
    if not _forecast_in_time("DBG action"):
        return false
    _forecast_request += 1
    var request_id: String = "request.fixture.known_seed.%06d" % _forecast_request
    var intent: Dictionary = {}
    if authority:
        intent = dbg.call("create_authority_intent", request_id, action, arguments) as Dictionary
    else:
        intent = dbg.call("create_intent", request_id, LOCAL, action, arguments) as Dictionary
    var receipt: Dictionary = dbg.call("apply_intent", intent) as Dictionary
    rows.append({"request_id": request_id, "action": action, "arguments": arguments.duplicate(true),
        "authority": authority, "success": receipt.get("success"), "reason_code": receipt.get("reason_code"),
        "receipt_sha256": _sha(JSON.stringify(receipt).to_utf8_buffer())})
    if receipt.get("success") != true:
        return _fail("actual DBG forecast action refused: %s/%s" % [action, str(receipt.get("reason_code", "unknown"))])
    return true


func _forecast_purchase(dbg: RefCounted, track: RefCounted, item: Dictionary, seed: int) -> Dictionary:
    var bound: Dictionary = dbg.call("bind_unified_track_receipt_authority", track) as Dictionary
    if bound.get("bound") != true:
        _fail("normal receipt authority binding refused")
        return {}
    var cash: RefCounted = ForecastOwner.CashParticipant.new(LOCAL)
    var discard: RefCounted = ForecastOwner.PersonalDiscardParticipant.new(LOCAL, dbg)
    var cash_router: RefCounted = ForecastOwner.AcquisitionParticipantRouter.new("cash")
    var discard_router: RefCounted = ForecastOwner.AcquisitionParticipantRouter.new("personal_discard")
    var commodity_router: RefCounted = ForecastOwner.AcquisitionParticipantRouter.new("commodity_slot")
    if cash_router.call("register_actor", LOCAL, cash) != true or discard_router.call("register_actor", LOCAL, discard) != true or commodity_router.call("register_actor", LOCAL, dbg) != true:
        _fail("normal local participant routing rejected")
        return {}
    var port: RefCounted = ForecastPort.new()
    var configured: Dictionary = port.call("configure_v1", track, {"cash": cash_router, "personal_discard": discard_router, "commodity_slot": commodity_router}) as Dictionary
    if configured.get("accepted") != true:
        _fail("actual normal acquisition port rejected: " + str(configured.get("reason_code", "")))
        return {}
    var source_id: String = str(item.get("instance_id", ""))
    var source: Dictionary = track.call("visible_source_identity_v1", LOCAL, source_id) as Dictionary
    var suffix: String = ("%s|%d" % [source_id, int(source.get("source_track_revision", 0))]).sha256_text().left(24)
    var authorization: Dictionary = Shared.seal_viewer_segment_authorization_v1({
        "schema_version": Shared.SCHEMA_VERSION,
        "capability_id": "capability.v073.track.%s.1.%s" % [LOCAL, suffix],
        "authorization_id": "authorization.v073.track.%s.1.%s" % [LOCAL, suffix],
        "authorization_authority_id": "v073.player_segment_authority",
        "authorized_actor_id": LOCAL, "authorized_source_identity_id": str(source.get("source_identity_id", "")),
        "authorized_source_instance_id": source_id, "authorized_segment_owner_id": LOCAL,
        "source_track_revision": int(source.get("source_track_revision", 0)),
        "inventory_authority_id": str(discard_router.call("acquisition_authority_id_v1")),
        "cash_authority_id": str(cash_router.call("acquisition_authority_id_v1"))})
    var request_id: String = "request.fixture.purchase.known_seed.%d" % seed
    var intent: Dictionary = track.call("build_visible_acquisition_intent_v1", request_id, LOCAL, Shared.ACTION_PURCHASE_VISIBLE_NORMAL_CARD, source, authorization) as Dictionary
    var before_cash: Dictionary = cash.call("normal_card_cash_quote_v1") as Dictionary
    var receipt: Dictionary = port.call("transact_v1", intent) as Dictionary
    var after_cash: Dictionary = cash.call("normal_card_cash_quote_v1") as Dictionary
    if receipt.get("accepted") != true or int(before_cash.get("credits_remaining", -1)) != 24 or int(after_cash.get("credits_remaining", -1)) != 23:
        _fail("real fixture normal warehouse purchase/one cash debit failed: " + str(receipt.get("reason_code", "")))
        return {"accepted": false, "source": item, "cash_before": before_cash, "cash_after": after_cash, "receipt": receipt}
    var after: Dictionary = _forecast_read_local(dbg, "real_purchase_destination")
    var destinations: Array[Dictionary] = []
    for variant in after.get("discard_ids", []) as Array:
        var card: Dictionary = _forecast_catalog.get(str(variant), {}) as Dictionary
        if card.get("definition_id") == WAREHOUSE:
            destinations.append(card)
    if destinations.size() != 1 or (after.get("hand_ids", []) as Array).has(str(destinations[0].get("instance_id", ""))):
        _fail("normal purchased warehouse must be exactly once in personal discard, not hand")
        return {"accepted": false, "source": item, "cash_before": before_cash, "cash_after": after_cash, "receipt": receipt}
    return {"accepted": true, "source": item, "request_id": request_id, "source_identity": source,
        "cash_before": before_cash, "cash_after": after_cash, "receipt": receipt,
        "destination_instance_id": destinations[0].get("instance_id"), "destination_card": destinations[0],
        "paid_cash": 1, "paid_assets": false, "natural_gameplay": false}
