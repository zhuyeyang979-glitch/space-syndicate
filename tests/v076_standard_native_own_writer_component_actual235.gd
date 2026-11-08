extends "res://tests/v076_natural_standard_native_goods_slice_capture_r8.gd"

const ACTUAL_235_PATH := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/loop-meaning-20261004/standard-native-natural-r8-r5-6p-seed900626764-witness-235/own-readings.json"
const ACTUAL_235_SHA := "92ED9A30A5DE4A9330FE832C08BF891E9143C36C3B530DC94172E94D4E0B3504"
var _component_rows: Array[Dictionary] = []

func _run() -> void:
    if FileAccess.get_sha256(ACTUAL_235_PATH).to_upper() != ACTUAL_235_SHA:
        push_error("actual235 immutable artifact drift")
        quit(1)
        return
    var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ACTUAL_235_PATH)) as Dictionary
    var compressed: PackedByteArray = Marshalls.base64_to_raw(str(saved.payload_base64))
    var original: PackedByteArray = compressed.decompress(int(saved.original_utf8_bytes), FileAccess.COMPRESSION_DEFLATE)
    _case("actual complete235 envelope passes fixed checker", _r8_check_deflate_own(saved, original))
    var decoded: Dictionary = JSON.parse_string(original.get_string_from_utf8()) as Dictionary
    var counts: Dictionary = {}
    for key in decoded:
        if decoded[key] is Array:
            counts[str(key)] = (decoded[key] as Array).size()
    _case("old int-vs-JSON-float Dictionary equality rejects equivalent counts", counts != (saved.original_component_counts as Dictionary))
    var first: String = str(counts.keys()[0])
    for delta in [1.0, 0.5]:
        var bad: Dictionary = saved.duplicate(true)
        bad.original_component_counts[first] = float(counts[first]) + delta
        _case("reject wrong count delta " + str(delta), not _r8_check_deflate_own(bad, original))
    for wrong in [str(counts[first]), true, null]:
        var bad: Dictionary = saved.duplicate(true)
        bad.original_component_counts[first] = wrong
        _case("reject nonnumeric count type " + str(typeof(wrong)), not _r8_check_deflate_own(bad, original))
    var missing: Dictionary = saved.duplicate(true)
    missing.original_component_counts.erase(first)
    _case("reject missing count key", not _r8_check_deflate_own(missing, original))
    var extra: Dictionary = saved.duplicate(true)
    extra.original_component_counts["unrecorded"] = 0.0
    _case("reject extra count key", not _r8_check_deflate_own(extra, original))
    for field in ["original_sha256", "canonical_decoded_original_sha256"]:
        var bad: Dictionary = saved.duplicate(true)
        bad[field] = "0".repeat(64)
        _case("reject changed " + field, not _r8_check_deflate_own(bad, original))
    var flag: Dictionary = saved.duplicate(true)
    flag.complete_prewrite_byte_roundtrip_equal = false
    _case("reject false roundtrip flag", not _r8_check_deflate_own(flag, original))
    var omitted: Dictionary = saved.duplicate(true)
    omitted.omitted_rows = 1.0
    _case("reject omitted row declaration", not _r8_check_deflate_own(omitted, original))
    var wrong_size: Dictionary = saved.duplicate(true)
    wrong_size.original_utf8_bytes = float(original.size() + 1)
    _case("reject wrong decoded size before inflate", not _r8_check_deflate_own(wrong_size, original))
    var good: bool = true
    for row in _component_rows:
        good = good and bool(row.pass)
    var report: Dictionary = {"schema": "V076OwnDeflateNumericCountsActual235ComponentV1",
        "status": "PASS" if good else "FAIL", "checks": _component_rows.size(), "rows": _component_rows,
        "actual235_sha256": ACTUAL_235_SHA, "decoded_original_bytes": original.size(),
        "decoded_original_sha256": original.get_string_from_utf8().sha256_text(),
        "prior235_overall_FAIL_retained": true, "no_retroactive_run_promotion": true,
        "natural_gameplay": false, "visual_acceptance": false, "FPS_acceptance": false,
        "runtime_state_injection_count": 0, "new_Main_count": 0}
    var dest: String = OS.get_environment("V076_COMPONENT_REPORT_ROOT").path_join("writer-component.json")
    var text: String = JSON.stringify(report)
    if text.to_utf8_buffer().size() > 16384 or FileAccess.file_exists(dest):
        quit(1)
        return
    var file := FileAccess.open(dest, FileAccess.WRITE)
    if file == null:
        quit(1)
        return
    file.store_string(text)
    file.close()
    good = good and FileAccess.get_file_as_string(dest) == text
    print("STANDARD_WRITER_COMPONENT|status=%s|checks=%d|actual235=true" % ["PASS" if good else "FAIL", _component_rows.size()])
    quit(0 if good else 1)

func _case(label: String, accepted: bool) -> void:
    _component_rows.append({"label": label, "pass": accepted})
