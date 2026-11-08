extends "res://tests/v076_standard_native_track_seed_discovery_r1.gd"

# One bounded six-player normal genesis discovery. No Main/map/AI DBG.
# Reads only player.local's present ten Track slots and candidate opening hand.
# The original four-player190/198 failures are neither changed nor qualified.
const SixDBG := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const SIX_PARENT := "tests/v076_standard_native_track_seed_discovery_r1.gd"
const SIX_KNOWN_FIRST := 900626424
const SIX_MAX_SEEDS := 512
const SIX_LOCAL_DBG_OFFSET := 104729


func _run() -> void:
    var began: int = Time.get_ticks_msec()
    var seed_text: String = _arg("--seed-start", str(SIX_KNOWN_FIRST))
    var count_text: String = _arg("--seed-count", str(SIX_MAX_SEEDS))
    var players_text: String = _arg("--seed-players", "6")
    _epoch = _arg("--seed-source-epoch")
    _root = OS.get_environment("V076_STANDARD_NATIVE_SEED_DISCOVERY_ROOT").replace("\\", "/").trim_suffix("/")
    var binding_path: String = _arg("--seed-source-bindings-path").replace("\\", "/")
    _bindings_sha = _arg("--seed-source-bindings-sha256").to_upper()
    if players_text != "6":
        _fail("this bounded discovery is limited to existing normal six-player setup")
    if not seed_text.is_valid_int() or not count_text.is_valid_int():
        _fail("seed-start/seed-count must be exact integers")
    var first: int = int(seed_text)
    var count: int = int(count_text)
    if first != SIX_KNOWN_FIRST or count < 1 or count > SIX_MAX_SEEDS:
        _fail("this one discovery stays within known start900626424 and at most512 seeds")
    if _epoch.is_empty() or not _root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
        _fail("fresh epoch and guarded E evidence root required")
    if not binding_path.to_lower().begins_with("e:/spacesyndicatedata/") or _bindings_sha.length() != 64 or not FileAccess.file_exists(binding_path):
        _fail("actual strict two-field E source bindings and SHA required")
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
    if not paths.has(SIX_PARENT) or not paths.has("scripts/v07_semantic/v07_dbg_deck_core.gd"):
        _fail("actual inherited discovery parent and local DBG source must be bound")
    if _failures.is_empty() and DirAccess.make_dir_recursive_absolute(_root) not in [OK, ERR_ALREADY_EXISTS]:
        _fail("cannot create fresh E six-player discovery directory")
    if not _failures.is_empty() or not _source("before"):
        print("STANDARD_SIX_PLAYER_SEED_DISCOVERY|status=FAIL|tested=0|candidates=0|failures=%d|natural_gameplay=false" % _failures.size())
        quit(1)
        return
    var selected: Dictionary = Manifest.runtime_selection_snapshot()
    var ids: Array = (selected.get("acquisition", {}) as Dictionary).get("commodity_track_rank_1_ids", []) as Array
    if ids.size() != 12 or not ids.has(PRODUCT) or Registry.standard_definition_id("warehouse", "industry", 1) != WAREHOUSE:
        _fail("unchanged original standard twelve-SKU catalog/industry warehouse required")
    var roster: Array[String] = [LOCAL, "player.ai.1", "player.ai.2", "player.ai.3", "player.ai.4", "player.ai.5"]
    var tested: int = 0
    var duplicate_count: int = 0
    var warehouse_count: int = 0
    var candidates: Array[Dictionary] = []
    var first_own: Array[Dictionary] = []
    while tested < count and _failures.is_empty():
        if Time.get_ticks_msec() - began >= 30000:
            _fail("bounded30s six-player discovery exhausted; completed observations retained")
            break
        var seed: int = first + tested
        var track: RefCounted = Shared.new()
        var config: Dictionary = {"balance_profile_id": Shared.BALANCE_PROFILE_ID,
            "balance_profile_fingerprint": Shared.BALANCE_PROFILE_FINGERPRINT,
            "normal_card_ratio_basis_points": 6000, "commodity_card_ratio_basis_points": 4000,
            "local_visible_slot_count": 10, "match_instance_id": "match.v075.sample.%d.1" % absi(seed),
            "card_definition_registry_id": Registry.REGISTRY_ID, "commodity_definition_ids": ids.duplicate(true)}
        var started: Dictionary = track.call("start_match", roster, seed, config) as Dictionary
        if started.get("accepted") != true:
            _fail("actual normal six-player Track refused seed%d: %s" % [seed, JSON.stringify(started)])
            break
        var projection: Dictionary = track.call("player_projection_v1", LOCAL) as Dictionary
        if projection.get("viewer_actor_id") != LOCAL:
            _fail("six-player discovery must use actual player.local Track viewer")
            break
        var own: Array = (projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
        if own.size() != 10:
            _fail("normal six-player own segment must contain ten present visible slots")
            break
        var local_rows: Array[Dictionary] = []
        var goods: Array[Dictionary] = []
        var warehouses: Array[Dictionary] = []
        for variant in own:
            var item: Dictionary = variant as Dictionary
            var row: Dictionary = {"instance_id": item.get("instance_id"), "card_definition_id": item.get("card_definition_id"),
                "card_kind": item.get("card_kind"), "level": item.get("level"), "primary_color": item.get("primary_color"),
                "claimable": item.get("claimable"), "local_slot_index": item.get("local_slot_index")}
            local_rows.append(row)
            if row.get("claimable") == true and row.get("card_kind") == "commodity_card" and int(row.get("level", 0)) == 1 and row.get("card_definition_id") == PRODUCT:
                goods.append(row)
            if row.get("claimable") == true and row.get("card_kind") == "normal_card" and row.get("card_definition_id") == WAREHOUSE:
                var definition: Dictionary = Registry.definition(str(row.get("card_definition_id", "")))
                if definition.get("primary_color") == "industry" and definition.get("card_type") == "warehouse" and int(definition.get("level", 0)) == 1:
                    warehouses.append(row)
        if tested == 0:
            first_own = local_rows.duplicate(true)
        if goods.size() >= 2:
            duplicate_count += 1
        if not warehouses.is_empty():
            warehouse_count += 1
        if goods.size() >= 2 and not warehouses.is_empty() and goods[0].get("instance_id") != goods[1].get("instance_id"):
            var opening: Dictionary = _six_candidate_opening(seed)
            if not _failures.is_empty():
                break
            candidates.append({"seed": seed, "product": PRODUCT, "warehouse": WAREHOUSE,
                "normal_configuration": {"players": 6, "regions": 16, "complexity": "STANDARD", "profile": "BALANCED", "seed": str(seed)},
                "normal_track_configuration": config, "local_viewer": LOCAL,
                "own_visible_segment": local_rows, "two_distinct_claimable_same_SKU": goods.slice(0, 2),
                "claimable_matching_warehouse": warehouses, "local_DBG_opening": opening,
                "natural_gameplay": false, "AI_acquisition_timing_proven": false, "facility_target_legality_proven": false,
                "warehouse_buy_draw_payable_or_sale_proven": false, "six_player_full_loop_proven": false})
        tested += 1
        if candidates.size() >= 3:
            break
        if tested % 16 == 0:
            await process_frame
    if Time.get_ticks_msec() - began >= 30000 and _failures.is_empty():
        _fail("bounded30s discovery expired at final candidate boundary")
    if _failures.is_empty():
        _source("after")
    if Time.get_ticks_msec() - began >= 30000 and _failures.is_empty():
        _fail("bounded30s discovery expired during final source readback")
    var report: Dictionary = {"schema": "V076StandardSixPlayerNativeSeedDiscoveryFixtureV1",
        "status": "DISCOVERY_ONLY" if _failures.is_empty() else "FAIL", "source_epoch": _epoch,
        "source_before_after": _refs.duplicate(true), "source_binding_count": _bindings.size(),
        "seed_start": first, "seed_count_requested": count, "seeds_tested": tested, "candidate_count": candidates.size(),
        "duplicate_target_SKU_seeds": duplicate_count, "matching_warehouse_visible_seeds": warehouse_count,
        "normal_players": 6, "normal_roster": roster, "maximum_candidates": 3,
        "maximum_seeds": SIX_MAX_SEEDS, "maximum_wall_msec": 30000, "wall_msec": Time.get_ticks_msec() - began,
        "standard_pool_count": ids.size(), "standard_pool": ids,
        "candidates": candidates, "initial_seed_own_visible_segment": first_own,
        "natural_gameplay": false, "fixture_opportunity_only": true, "Main_started": false, "AI_private_DBG_count": 0,
        "future_bag_or_rival_private_state_read": false, "runtime_state_injection_count": 0, "rule_or_supply_changes": 0,
        "limits": ["Only current local own segment is inspected; no future supply or rival private inventory",
            "Opening hand is initialized only for at most three actual present-offer candidates using local normalSeed+104729",
            "No fixture acquire/draw/AI/map loop; natural Main must reprove all candidates",
            "Six-player supply is distinct from failed4p190/198 and known6p880/970 misses",
            "No card-pool/rate/asset/terminal override; same original twelve-SKU6000/4000 standard supply",
            "Zero candidates is an actual bounded miss, not permission to keep scanning"], "failures": _failures}
    var saved: bool = _save("six-player-seed-candidates.json", report)
    if Time.get_ticks_msec() - began >= 30000 and _failures.is_empty():
        _fail("bounded30s discovery expired during final report write/full UTF8 readback")
    print("STANDARD_SIX_PLAYER_SEED_DISCOVERY|status=%s|tested=%d|candidates=%d|duplicates=%d|warehouses=%d|failures=%d|natural_gameplay=false" % ["DISCOVERY_ONLY" if _failures.is_empty() and saved else "FAIL", tested, candidates.size(), duplicate_count, warehouse_count, _failures.size()])
    quit(0 if _failures.is_empty() and saved else 1)


func _six_candidate_opening(seed: int) -> Dictionary:
    var dbg: RefCounted = SixDBG.new()
    var derived_seed: int = seed + SIX_LOCAL_DBG_OFFSET
    var initialized: Dictionary = dbg.call("initialize", LOCAL, derived_seed) as Dictionary
    if initialized.get("initialized") != true:
        _fail("candidate local normal DBG initialization rejected")
        return {"derived_seed": derived_seed, "initialized": initialized}
    var projected: Dictionary = dbg.call("player_projection", LOCAL) as Dictionary
    if projected.get("visibility_scope") != "viewer_private":
        _fail("candidate opening must be actual local viewer-private projection")
        return {}
    var facts: Dictionary = projected.get("facts", {}) as Dictionary
    var hand: Array = facts.get("hand", []) as Array
    if hand.size() != 5 or int(facts.get("batch_index", -1)) != 1:
        _fail("normal candidate opening must have five actual first-batch cards")
        return {}
    var cards: Array[Dictionary] = []
    var factory: bool = false
    var market: bool = false
    for variant in hand:
        var card: Dictionary = variant as Dictionary
        cards.append({"instance_id": card.get("instance_id"), "definition_id": card.get("definition_id"),
            "card_type": card.get("card_type"), "primary_color": card.get("primary_color"), "level": card.get("level"),
            "origin_class": card.get("origin_class"), "primary_asset_cost": card.get("primary_asset_cost"),
            "authority_zone": card.get("authority_zone"), "locked": card.get("locked")})
        if card.get("primary_color") == "industry" and int(card.get("primary_asset_cost", -1)) == 0:
            factory = factory or card.get("card_type") == "factory"
            market = market or card.get("card_type") == "market"
    return {"viewer": LOCAL, "visibility_scope": projected.get("visibility_scope"), "derived_seed": derived_seed,
        "seed_formula": "normalSeed+(localIndex0+1)*104729", "phase": facts.get("phase"), "batch_index": facts.get("batch_index"),
        "hand_count": facts.get("hand_count"), "draw_pile_count": facts.get("draw_pile_count"),
        "actual_hand": cards, "industry_factory_visible": factory, "industry_market_visible": market,
        "both_industry_starters_visible": factory and market, "map_target_legality_proven": false,
        "DBG_batch_actions_count": 0, "AI_private_DBG_count": 0}
