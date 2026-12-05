extends SceneTree

const EFFECT_SCENE := preload("res://scenes/ui/map/PlanetMapEventEffect.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 800)
	var host := Control.new()
	host.position = Vector2.ZERO
	host.size = Vector2(760.0, 480.0)
	root.add_child(host)

	var beam := EFFECT_SCENE.instantiate() as SpaceSyndicatePlanetMapEventEffect
	var trample := EFFECT_SCENE.instantiate() as SpaceSyndicatePlanetMapEventEffect
	host.add_child(beam)
	host.add_child(trample)

	beam.configure({
		"kind": "beam",
		"from_position": Vector2(180, 240),
		"to_position": Vector2(360, 240),
		"screen_position": Vector2(360, 240),
		"accent": "#fb7185",
		"label": "Attack · 1 damage",
		"motion_family": "monster_basic_attack",
		"effect_layer": "combat",
		"radius_px": 28.0,
		"life": 4.0,
		"duration": 6.0,
		"effect_index": 0,
	})
	trample.configure({
		"kind": "impact",
		"from_position": Vector2(360, 240),
		"to_position": Vector2(360, 240),
		"screen_position": Vector2(360, 240),
		"accent": "#f97316",
		"label": "Trample · 2 damage",
		"motion_family": "monster_trample",
		"effect_layer": "combat",
		"radius_px": 28.0,
		"life": 4.2,
		"duration": 6.0,
		"effect_index": 1,
	})
	await process_frame
	await process_frame

	var trample_snap := trample.debug_snapshot()
	var beam_snap := beam.debug_snapshot()
	_expect(int(trample_snap.get("z_index", 0)) > int(beam_snap.get("z_index", 0)),
		"trample crest renders above generic combat beams in dense combat")
	_expect(trample.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"trample overlay never intercepts map clicks")
	_expect(bool(trample_snap.get("trample_pill_drawn", false)),
		"trample draws a dedicated high-contrast caption pill")
	var pill_rect: Rect2 = trample_snap.get("trample_caption_rect", Rect2())
	_expect(pill_rect.has_area() and Rect2(Vector2.ZERO, host.size).encloses(pill_rect),
		"trample caption pill stays wholly inside the map bounds")
	_expect(not pill_rect.has_point(Vector2(360, 240)),
		"trample caption pill clears the monster paw crest center")
	_expect(str(trample_snap.get("motion_mode", "")) == "FULL_MOTION",
		"default trample presentation runs in full motion")

	# Verify caption pill dodges an open embedded combat popup covering its preferred top spot.
	var popup := Window.new()
	popup.title = "Monster Attack"
	popup.position = Vector2i(int(pill_rect.position.x) - 10, int(pill_rect.position.y) - 10)
	popup.size = Vector2i(int(pill_rect.size.x) + 40, int(pill_rect.size.y) + 40)
	root.add_child(popup)
	popup.show()
	trample.queue_redraw()
	await process_frame
	await process_frame
	var dodged_rect: Rect2 = trample.debug_snapshot().get("trample_caption_rect", Rect2())
	_expect(dodged_rect.has_area() and dodged_rect != pill_rect and Rect2(Vector2.ZERO, host.size).encloses(dodged_rect),
		"trample pill relocates cleanly around an open embedded combat window")
	popup.hide()
	popup.queue_free()

	# Verify reduced-motion policy stays honored without mutating authority lifetime semantics.
	trample.set_presentation_motion_policy(true, false, false)
	await process_frame
	var reduced_snap := trample.debug_snapshot()
	_expect(str(reduced_snap.get("motion_mode", "")) == "REDUCED_MOTION"
		and str(reduced_snap.get("screen_shake_profile", "")) == "none"
		and bool(reduced_snap.get("trample_pill_drawn", false)),
		"reduced motion preserves crisp static crest and pill without shockwave motion")

	host.queue_free()
	await process_frame
	print("V076_TRAMPLE_LEGIBILITY_CONTRACT|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size(),
	])
	for f in _failures:
		push_error("V076_TRAMPLE_LEGIBILITY_CONTRACT: " + f)
	quit(0 if _failures.is_empty() else 1)


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
