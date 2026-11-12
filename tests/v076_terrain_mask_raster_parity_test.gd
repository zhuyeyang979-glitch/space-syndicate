extends SceneTree

const ORIGINAL_SHA := "0205B57D4AADE9DFBBB8C649CA5D1739266336E21D2E97CE6C9B6087A464F07C"
const ORIGINAL_CLASS := "class_name SpaceSyndicatePlanetGlobeBackdrop"
const EVIDENCE_PREFIX := "e:/spacesyndicatedata/evidence/"
const CURRENT_PATH := "res://scripts/ui/map/planet_globe_backdrop.gd"
const Support := preload("res://tests/v074_planet_test_support.gd")
const Adapter := preload("res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd")
const MASK_SIZE := Vector2i(256, 128)

var _original: Control
var _current: Control
var _current_sha := ""
var _cases_completed := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var requested_path := OS.get_environment("V076_TERRAIN_PARITY_ORIGINAL")
	var original_path := requested_path.replace("\\", "/").simplify_path()
	if not original_path.to_lower().begins_with(EVIDENCE_PREFIX) \
			or original_path.substr(2).contains(":") or not FileAccess.file_exists(original_path):
		_finish("original_path_outside_evidence_or_missing")
		return
	var original_bytes := FileAccess.get_file_as_bytes(original_path)
	if _digest(original_bytes) != ORIGINAL_SHA:
		_finish("original_source_hash_mismatch")
		return
	var original_source := original_bytes.get_string_from_utf8()
	var declaration := "\n" + ORIGINAL_CLASS
	if original_source.count(declaration) != 1 \
			or not (original_source.contains(declaration + "\n") or original_source.contains(declaration + "\r\n")):
		_finish("original_class_declaration_not_unique")
		return
	var original_program := GDScript.new()
	original_program.source_code = original_source.replace(declaration, "\n")
	if original_program.reload() != OK or not original_program.can_instantiate():
		_finish("original_source_compile_failed")
		return
	var current_bytes := FileAccess.get_file_as_bytes(CURRENT_PATH)
	_current_sha = _digest(current_bytes)
	var current_program := ResourceLoader.load(CURRENT_PATH, "GDScript", ResourceLoader.CACHE_MODE_IGNORE) as GDScript
	if _current_sha.is_empty() or current_program == null or current_program.resource_path != CURRENT_PATH \
			or current_program.source_code.replace("\r\n", "\n") \
			!= current_bytes.get_string_from_utf8().replace("\r\n", "\n"):
		_finish("current_preload_source_binding_mismatch")
		return
	_original = original_program.new() as Control
	_current = current_program.new() as Control
	if not is_instance_valid(_original) or not is_instance_valid(_current):
		_finish("backdrop_instance_missing")
		return

	var receipt := Support.build_receipt(24, "COMPLEX")
	var payload := Adapter.new().build_map_view_payload(receipt, Support.public_projection(receipt))
	var surface := payload.get("authoritative_surface", {}) as Dictionary
	var complex_samples := surface.get("terrain_surface_samples", []) as Array
	if complex_samples.size() != 168:
		_finish("complex24_authoritative_sample_count_changed")
		return

	var seam_step := TAU / 64.0
	var tie_land := _equator_sample(PI, "land")
	var tie_ocean := _equator_sample(PI, "ocean")
	var cases: Array[Dictionary] = [
		{
			"name": "longitude_wrap_left",
			"samples": [_equator_sample(-TAU / 1024.0, "land"), _equator_sample(0.75 * seam_step, "ocean")],
			"probe": Vector2i(0, 64),
			"probe_color": Color.WHITE,
		},
		{
			"name": "longitude_wrap_right",
			"samples": [_equator_sample(TAU / 1024.0, "land"), _equator_sample(-0.75 * seam_step, "ocean")],
			"probe": Vector2i(255, 64),
			"probe_color": Color.WHITE,
		},
		{
			"name": "ordered_tie_land_first",
			"samples": [tie_land, tie_ocean],
			"probe": Vector2i(128, 64),
			"probe_color": Color.WHITE,
		},
		{
			"name": "ordered_tie_ocean_first",
			"samples": [tie_ocean, tie_land],
			"probe": Vector2i(128, 64),
			"probe_color": Color.BLACK,
		},
		{
			"name": "authoritative_complex24",
			"samples": complex_samples,
		},
	]
	for fixture: Dictionary in cases:
		var failure := _compare_case(fixture)
		if not failure.is_empty():
			_finish(failure)
			return
		_cases_completed += 1
	_finish("")


func _equator_sample(longitude: float, terrain: String) -> Dictionary:
	return {
		"terrain_class": terrain,
		"unit_sphere": Vector3(cos(longitude), 0.0, sin(longitude)),
	}


func _compare_case(fixture: Dictionary) -> String:
	var name := str(fixture["name"])
	var source_samples := fixture["samples"] as Array
	var old_samples := _original.call("_normalized_terrain_samples", source_samples.duplicate(true)) as Array
	var new_samples := _current.call("_normalized_terrain_samples", source_samples.duplicate(true)) as Array
	if old_samples.size() != source_samples.size() or new_samples != old_samples:
		return name + ":normalized_order_or_values_differ"

	var started := Time.get_ticks_usec()
	var old_mask := _original.call("_rasterize_terrain_mask", old_samples) as Image
	var original_usec := Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	var new_mask := _current.call("_rasterize_terrain_mask", new_samples) as Image
	var current_usec := Time.get_ticks_usec() - started
	if old_mask == null or new_mask == null or old_mask.is_empty() or new_mask.is_empty():
		return name + ":empty_mask"
	if old_mask.get_size() != MASK_SIZE or new_mask.get_size() != old_mask.get_size() \
			or old_mask.get_format() != Image.FORMAT_RGBA8 or new_mask.get_format() != old_mask.get_format():
		return name + ":format_or_size_differs"

	var old_pixels := old_mask.get_data()
	var new_pixels := new_mask.get_data()
	var old_hash := _digest(old_pixels)
	var new_hash := _digest(new_pixels)
	var raw_equal := old_pixels.size() == MASK_SIZE.x * MASK_SIZE.y * 4 and old_pixels == new_pixels \
		and not old_hash.is_empty() and old_hash == new_hash
	var probe_ok := true
	if fixture.has("probe"):
		var point: Vector2i = fixture["probe"]
		var color: Color = fixture["probe_color"]
		probe_ok = old_mask.get_pixelv(point) == color and new_mask.get_pixelv(point) == color
	print("V076_TERRAIN_RASTER_PARITY_CASE|" + JSON.stringify({
		"case": name, "samples": source_samples.size(), "normalized_samples": old_samples.size(),
		"width": MASK_SIZE.x, "height": MASK_SIZE.y, "format": "RGBA8", "byte_count": old_pixels.size(),
		"original_raster_usec": original_usec, "current_raster_usec": current_usec,
		"original_sha256": old_hash, "current_sha256": new_hash, "raw_equal": raw_equal,
		"probe_expected": fixture.has("probe"), "probe_pass": probe_ok,
	}))
	if not raw_equal:
		return name + ":image_bytes_differ"
	if not probe_ok:
		return name + ":wrap_or_tie_probe_differs"
	return ""


func _digest(raw: PackedByteArray) -> String:
	if raw.is_empty():
		return ""
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK or context.update(raw) != OK:
		return ""
	return context.finish().hex_encode().to_upper()


func _finish(failure: String) -> void:
	if is_instance_valid(_original):
		_original.free()
	if is_instance_valid(_current):
		_current.free()
	var status := "PASS" if failure.is_empty() else "FAIL"
	print("V076_TERRAIN_RASTER_PARITY|status=%s|cases=%d|original_sha256=%s|current_sha256=%s|failure=%s" \
		% [status, _cases_completed, ORIGINAL_SHA, _current_sha, failure])
	quit(0 if failure.is_empty() else 1)
