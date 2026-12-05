extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const ILLUS_SCENE := preload("res://scenes/ui/CardIllustrationLayer.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M18_CODEX_PIXEL_DISPLAY_PERSIST_FAIL: " + label)


func _run() -> void:
	# 1. CardIllustrationLayer uses NEAREST for <=64px pixel-art sprites and LINEAR for high-res art
	var layer := ILLUS_SCENE.instantiate() as SpaceSyndicateCardIllustrationLayer
	root.add_child(layer)
	await process_frame
	var px_img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	px_img.fill(Color.CYAN)
	var px_tex := ImageTexture.create_from_image(px_img)
	layer.set_illustration(px_tex, Color.CYAN, {"fit_mode": "contain", "tint_mode": "preserve", "overlay_intensity": 0.0})
	_expect(layer.source_texture.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "32x32 pixel sprite uses TEXTURE_FILTER_NEAREST")

	var hi_img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	hi_img.fill(Color.ORANGE)
	var hi_tex := ImageTexture.create_from_image(hi_img)
	layer.set_illustration(hi_tex, Color.ORANGE, {"fit_mode": "contain", "tint_mode": "preserve", "overlay_intensity": 0.0})
	_expect(layer.source_texture.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR, "256x256 hi-res art uses TEXTURE_FILTER_LINEAR")
	layer.queue_free()
	await process_frame

	# 2. Card Library real cards: pixel monster card gets NEAREST, high-res monster gets LINEAR
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	var main1 := MAIN.instantiate()
	root.add_child(main1)
	for _i in range(8):
		await process_frame
	var menu1 := main1.get_node("%CommercialMenuLifecycleApplicationFlowController")
	_expect(not bool(menu1.call("_can_mutate_os_window")), "Automated --script test does not mutate OS window")

	# Open Card Library and check actual rendered CardIllustrationLayer filter counts
	menu1.call("_on_root_lobby_action_requested", &"compendium")
	for _i in range(6):
		await process_frame
	var nearest_count := 0
	var linear_count := 0
	for node in main1.find_children("*", "SpaceSyndicateCardIllustrationLayer", true, false):
		var il := node as SpaceSyndicateCardIllustrationLayer
		if il.is_visible_in_tree() and il.source_texture != null and il.source_texture.texture != null:
			var w := il.source_texture.texture.get_width()
			var h := il.source_texture.texture.get_height()
			if w <= 64 and h <= 64:
				_expect(il.source_texture.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Live Codex %dx%d sprite uses NEAREST" % [w, h])
				nearest_count += 1
			else:
				linear_count += 1
	_expect(nearest_count >= 1 or linear_count >= 1, "Live Card Library renders authored illustrations (nearest=%d linear=%d)" % [nearest_count, linear_count])

	# 3. Full 9-setting persistence across controller restart (including window_mode & resolution)
	menu1.call("_on_commercial_settings_changed", {
		"language": "en",
		"master_volume": 0.65,
		"music_volume": 0.40,
		"sfx_volume": 0.55,
		"window_mode": "fullscreen",
		"resolution": "1920x1080",
		"reduced_motion": true,
		"screen_shake": false,
		"tooltip_delay_ms": 250,
	})
	for _i in range(3):
		await process_frame
	main1.queue_free()
	for _i in range(5):
		await process_frame

	var main2 := MAIN.instantiate()
	root.add_child(main2)
	for _i in range(8):
		await process_frame
	var menu2 := main2.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var restored: Dictionary = menu2.call("get_presentation_settings_snapshot") as Dictionary
	_expect(str(restored.get("language", "")) == "en", "Restored language='en'")
	_expect(is_equal_approx(float(restored.get("master_volume", 0.0)), 0.65), "Restored master_volume=0.65")
	_expect(is_equal_approx(float(restored.get("music_volume", 0.0)), 0.40), "Restored music_volume=0.40")
	_expect(is_equal_approx(float(restored.get("sfx_volume", 0.0)), 0.55), "Restored sfx_volume=0.55")
	_expect(str(restored.get("window_mode", "")) == "fullscreen", "Restored window_mode='fullscreen'")
	_expect(str(restored.get("resolution", "")) == "1920x1080", "Restored resolution='1920x1080'")
	_expect(bool(restored.get("reduced_motion", false)) == true, "Restored reduced_motion=true")
	_expect(bool(restored.get("screen_shake", true)) == false, "Restored screen_shake=false")
	_expect(int(restored.get("tooltip_delay_ms", 0)) == 250, "Restored tooltip_delay_ms=250")

	main2.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_CODEX_PIXEL_ART_DISPLAY_PERSISTENCE|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
