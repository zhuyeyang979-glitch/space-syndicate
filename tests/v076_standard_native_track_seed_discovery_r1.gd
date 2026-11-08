extends SceneTree

# A bounded fixture for finding normal standard-track genesis only.
# It never starts Main/Owner, claims a card, changes a supply, or proves gameplay.
const Shared := preload("res://scripts/v074/track/v074_shared_sushi_track_core.gd")
const Registry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const Manifest := preload("res://resources/content/alpha01/alpha01_content_manifest.tres")
const PRODUCT := "commodity.titanium_shell_clam.rank_1"
const WAREHOUSE := "facility.warehouse.industry.rank_1"
const LOCAL := "player.local"
const ROSTER := [LOCAL, "player.ai.1", "player.ai.2", "player.ai.3"]
const REQUIRED := [
    "scripts/v074/track/v074_shared_sushi_track_core.gd",
    "scripts/v07_semantic/v07_unified_card_track_core.gd",
    "scripts/v075/cards/v075_card_definition_registry.gd",
    "resources/content/alpha01/alpha01_content_manifest.tres",
    "resources/content/alpha01/alpha01_content_manifest.gd",
    "resources/cards/runtime/card_runtime_catalog_v06.tres",
    "scripts/cards/card_runtime_catalog_v06_resource.gd",
    "data/cards/card_runtime_catalog_v06.json",
]
const FILE_CAP := 65536
const TOTAL_CAP := 196608
var _failures: Array[String] = []
var _bindings: Array = []
var _root: String = ""
var _epoch: String = ""
var _total_bytes: int = 0
var _refs: Array[Dictionary] = []
var _bindings_sha: String = ""


func _initialize() -> void:
    call_deferred("_run")


func _arg(name: String, fallback: String = "") -> String:
    for arg in OS.get_cmdline_user_args():
        if str(arg).begins_with(name + "="):
            return str(arg).substr(name.length() + 1)
    return fallback


func _sha(bytes: PackedByteArray) -> String:
    var context: HashingContext = HashingContext.new()
    context.start(HashingContext.HASH_SHA256)
    context.update(bytes)
    return context.finish().hex_encode().to_upper()


func _fail(reason: String) -> bool:
    _failures.append(reason)
    push_error("STANDARD_SEED_DISCOVERY_FAIL: " + reason)
    return false


func _source(stage: String) -> bool:
    var rows: Array[Dictionary] = []
    var seen: Dictionary = {}
    for entry in _bindings:
        if not entry is Dictionary:
            return _fail("source binding row is not Dictionary")
        var row: Dictionary = entry as Dictionary
        if row.size() != 2 or not row.has("path") or not row.has("sha256"):
            return _fail("source binding must have exact path/sha256 fields")
        var path: String = str(row.get("path", ""))
        var expected: String = str(row.get("sha256", "")).to_upper()
        if path.is_empty() or path.begins_with("/") or path.contains(":") or path.contains("..") or seen.has(path) or expected.length() != 64:
            return _fail("invalid/duplicate source binding: " + path)
        seen[path] = true
        var res: String = "res://" + path
        if not FileAccess.file_exists(res):
            return _fail("bound source absent: " + path)
        var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res)
        var actual: String = _sha(bytes)
        rows.append({"path": path, "bytes": bytes.size(), "expected_sha256": expected, "actual_sha256": actual, "matched": actual == expected})
        if actual != expected:
            return _fail("source mismatch: " + path)
    for path in REQUIRED:
        if not seen.has(path):
            return _fail("required normal supply/catalog binding absent: " + path)
    var self_path: String = (get_script() as Script).resource_path.trim_prefix("res://")
    if not seen.has(self_path):
        return _fail("actual canonical seed-discovery leaf missing from source bindings")
    return _save("source-" + stage + ".json", {"schema": "V076StandardSeedDiscoverySourceV1", "epoch": _epoch, "stage": stage, "bindings_sha256": _bindings_sha, "count": rows.size(), "bindings": rows})


func _save(name: String, payload: Dictionary) -> bool:
    var text: String = JSON.stringify(payload)
    var bytes: PackedByteArray = text.to_utf8_buffer()
    if bytes.size() > FILE_CAP or _total_bytes + bytes.size() > TOTAL_CAP or _refs.size() >= 3:
        return _fail("fixed three files/64KiB each/192KiB total evidence cap exceeded")
    var path: String = _root.path_join(name)
    if FileAccess.file_exists(path):
        return _fail("refusing to overwrite seed fixture evidence: " + name)
    var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        return _fail("cannot write guarded E fixture report")
    file.store_buffer(bytes)
    file.close()
    var readback: PackedByteArray = FileAccess.get_file_as_bytes(path)
    if readback != bytes:
        return _fail("full UTF8 readback differs: " + name)
    _total_bytes += bytes.size()
    _refs.append({"name": name, "path": path, "bytes": bytes.size(), "sha256": _sha(readback), "readback_equal": true})
    return true


func _run() -> void:
    var began: int = Time.get_ticks_msec()
    var seed_text: String = _arg("--seed-start", "900626424")
    var count_text: String = _arg("--seed-count", "256")
    _epoch = _arg("--seed-source-epoch")
    _root = OS.get_environment("V076_STANDARD_NATIVE_SEED_DISCOVERY_ROOT").replace("\\", "/").trim_suffix("/")
    var binding_path: String = _arg("--seed-source-bindings-path").replace("\\", "/")
    _bindings_sha = _arg("--seed-source-bindings-sha256").to_upper()
    if not seed_text.is_valid_int() or not count_text.is_valid_int():
        _fail("seed-start/seed-count must be exact integers")
    var first: int = int(seed_text)
    var count: int = int(count_text)
    if first < 1 or count < 1 or count > 1024 or first + count > 2147483647:
        _fail("discovery limited to positive 32-bit seeds and 1..1024 candidates")
    if _epoch.is_empty() or not _root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
        _fail("fresh epoch and guarded E evidence root required")
    if not binding_path.to_lower().begins_with("e:/spacesyndicatedata/") or _bindings_sha.length() != 64 or not FileAccess.file_exists(binding_path):
        _fail("actual E source bindings path and SHA required")
    if _failures.is_empty():
        var binding_bytes: PackedByteArray = FileAccess.get_file_as_bytes(binding_path)
        if binding_bytes.size() > FILE_CAP or _sha(binding_bytes) != _bindings_sha:
            _fail("bindings file SHA/64KiB cap mismatch")
        else:
            var parsed: Variant = JSON.parse_string(binding_bytes.get_string_from_utf8())
            if not parsed is Array:
                _fail("source binding closed Array required")
            else:
                _bindings = parsed as Array
    if _failures.is_empty() and DirAccess.make_dir_recursive_absolute(_root) not in [OK, ERR_ALREADY_EXISTS]:
        _fail("cannot create E discovery evidence directory")
    if not _failures.is_empty() or not _source("before"):
        print("STANDARD_SEED_DISCOVERY|status=FAIL|tested=0|candidates=0|failures=%d" % _failures.size())
        quit(1)
        return
    var selected: Dictionary = Manifest.runtime_selection_snapshot()
    var ids: Array = (selected.get("acquisition", {}) as Dictionary).get("commodity_track_rank_1_ids", []) as Array
    if ids.size() != 12 or not ids.has(PRODUCT) or Registry.standard_definition_id("warehouse", "industry", 1) != WAREHOUSE:
        _fail("actual original standard twelve-SKU catalog/industry warehouse mismatch")
    var tested: int = 0
    var duplicate_sku_count: int = 0
    var warehouse_visible_count: int = 0
    var candidates: Array[Dictionary] = []
    var valid_first_own: Array = []
    while tested < count and _failures.is_empty():
        if Time.get_ticks_msec() - began >= 30000:
            _fail("bounded 30s discovery budget exhausted; completed candidates retained")
            break
        var seed: int = first + tested
        var track: RefCounted = Shared.new()
        var config: Dictionary = {"balance_profile_id": Shared.BALANCE_PROFILE_ID,
            "balance_profile_fingerprint": Shared.BALANCE_PROFILE_FINGERPRINT,
            "normal_card_ratio_basis_points": 6000, "commodity_card_ratio_basis_points": 4000,
            "local_visible_slot_count": 10, "match_instance_id": "match.v075.sample.%d.1" % absi(seed),
            "card_definition_registry_id": Registry.REGISTRY_ID, "commodity_definition_ids": ids.duplicate(true)}
        var started: Dictionary = track.call("start_match", ROSTER, seed, config) as Dictionary
        if started.get("accepted") != true:
            _fail("actual normal track refused seed%d: %s" % [seed, JSON.stringify(started)])
            break
        var projection: Dictionary = track.call("player_projection_v1", LOCAL) as Dictionary
        if projection.get("viewer_actor_id") != LOCAL:
            _fail("seed projection viewer is not player.local")
            break
        var own: Array = (projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
        if own.size() != 10:
            _fail("genesis own visible segment must contain exactly ten normal slots")
            break
        var local_rows: Array[Dictionary] = []
        var goods: Array[Dictionary] = []
        var warehouses: Array[Dictionary] = []
        for item_variant in own:
            var item: Dictionary = item_variant as Dictionary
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
            valid_first_own = local_rows.duplicate(true)
        if goods.size() >= 2:
            duplicate_sku_count += 1
        if not warehouses.is_empty():
            warehouse_visible_count += 1
        if goods.size() >= 2 and not warehouses.is_empty() and goods[0].get("instance_id") != goods[1].get("instance_id"):
            candidates.append({"seed": seed, "product": PRODUCT, "warehouse": WAREHOUSE,
                "normal_configuration": {"players": 4, "regions": 16, "complexity": "STANDARD", "profile": "BALANCED", "seed": str(seed)},
                "track_config": config, "local_viewer": LOCAL, "own_visible_segment": local_rows,
                "two_distinct_claimable_same_SKU": goods.slice(0, 2), "claimable_matching_warehouse": warehouses,
                "natural_gameplay": false, "AI_acquisition_timing_proven": false, "Starter_hand_or_targets_proven": false,
                "matching_sale_GDP_proven": false, "warehouse_payment_or_sale_proven": false})
        tested += 1
        if candidates.size() >= 3:
            break
        if tested % 16 == 0:
            await process_frame
    if Time.get_ticks_msec() - began >= 30000 and _failures.is_empty():
        _fail("bounded 30s discovery budget expired at final candidate boundary; candidates retained")
    var before_refs: Array[Dictionary] = _refs.duplicate(true)
    if _failures.is_empty():
        _source("after")
    if Time.get_ticks_msec() - began >= 30000 and _failures.is_empty():
        _fail("bounded 30s discovery budget expired during final source readback; candidates retained")
    var report: Dictionary = {"schema": "V076StandardNativeSeedDiscoveryFixtureV1", "status": "DISCOVERY_ONLY" if _failures.is_empty() else "FAIL",
        "source_epoch": _epoch, "source_before_after": _refs.duplicate(true), "source_before_refs": before_refs,
        "seed_start": first, "seed_count_requested": count, "seeds_tested": tested, "candidate_count": candidates.size(),
        "duplicate_target_SKU_seeds": duplicate_sku_count, "matching_warehouse_visible_seeds": warehouse_visible_count,
        "candidates": candidates, "initial_seed_own_visible_segment": valid_first_own, "standard_pool_count": ids.size(), "standard_pool": ids,
        "maximum_wall_msec": 30000, "wall_msec": Time.get_ticks_msec() - began, "maximum_candidates": 3,
        "natural_gameplay": false, "fixture_seed_discovery_only": true, "production_or_rule_changes": 0,
        "runtime_state_injection_count": 0, "authority_or_rival_private_selection": false,
        "limits": ["candidate is only normal own-visible genesis; normal Main GUI/acquire/DBG/install still unverified",
            "same exact titanium SKU and original twelve-SKU6000/4000 supply; no chapter pool/guarantee",
            "map/Starter hand/AI response/standard terminal unchanged and require separate real run"], "failures": _failures}
    var saved: bool = _save("seed-candidates.json", report)
    print("STANDARD_SEED_DISCOVERY|status=%s|tested=%d|candidates=%d|duplicates=%d|warehouses=%d|failures=%d|natural_gameplay=false" % ["DISCOVERY_ONLY" if _failures.is_empty() and saved else "FAIL", tested, candidates.size(), duplicate_sku_count, warehouse_visible_count, _failures.size()])
    quit(0 if _failures.is_empty() and saved else 1)
