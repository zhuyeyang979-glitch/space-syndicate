extends SceneTree

const MAIN := preload("res://scenes/main.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M20_CODEX_DETAIL_CHAPTER_SAVE_FAIL: " + label)


func _run() -> void:
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	var main := MAIN.instantiate()
	root.add_child(main)
	for _i in range(8):
		await process_frame

	var menu := main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var cur: Dictionary = (menu.call("get_presentation_settings_snapshot") as Dictionary).duplicate(true)
	cur["language"] = "en"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(4):
		await process_frame

	# 1. Open Card Library -> CardCodexDetail and verify zero horizontal clipping of CardFrame
	menu.call("_on_root_lobby_action_requested", &"compendium")
	for _i in range(6):
		await process_frame
	var thumbs := main.find_children("*", "SpaceSyndicateCardCodexThumbnailCard", true, false)
	_expect(not thumbs.is_empty(), "Card Library renders thumbnail cards")
	if not thumbs.is_empty():
		(thumbs[-1] as Node).call("simulate_detail_for_test")
	for _i in range(6):
		await process_frame

	var face := main.find_child("CardCodexSceneCardFace", true, false) as Control
	var face_col := main.find_child("CardCodexTcgFaceColumn", true, false) as Control
	_expect(face != null and face.is_visible_in_tree(), "CardCodexSceneCardFace visible in Card Detail")
	_expect(face_col != null and face_col.is_visible_in_tree(), "CardCodexTcgFaceColumn visible in Card Detail")
	if face != null and face_col != null:
		var face_rect := face.get_global_rect()
		var col_rect := face_col.get_global_rect()
		var frame := face.get_node_or_null("CardFrame") as Control
		_expect(frame != null, "CardFrame exists inside CardCodexSceneCardFace")
		if frame != null:
			var fr := frame.get_global_rect()
			_expect(fr.position.x >= face_rect.position.x - 1.5 and fr.end.x <= face_rect.end.x + 1.5, "EN CardFrame fits horizontally inside CardFace: frame=%s face=%s" % [str(fr), str(face_rect)])
			_expect(face_rect.position.x >= col_rect.position.x - 1.5 and face_rect.end.x <= col_rect.end.x + 1.5, "EN CardFace fits horizontally inside CardCodexTcgFaceColumn: face=%s col=%s" % [str(face_rect), str(col_rect)])
			var cost_lbl := frame.find_child("CostLabel", true, false) as Label
			_expect(cost_lbl != null and cost_lbl.text.length() <= 6, "Codex CardFace CostLabel uses compact token: '%s'" % (cost_lbl.text if cost_lbl else ""))

	# 2. Verify ZH CardCodexDetail also fits with zero clipping
	cur["language"] = "zh-Hans"
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(4):
		await process_frame
	if face != null and face_col != null:
		var frame2 := face.get_node_or_null("CardFrame") as Control
		if frame2 != null:
			var fr2 := frame2.get_global_rect()
			var face_rect2 := face.get_global_rect()
			_expect(fr2.position.x >= face_rect2.position.x - 1.5 and fr2.end.x <= face_rect2.end.x + 1.5, "ZH CardFrame fits horizontally inside CardFace: frame=%s face=%s" % [str(fr2), str(face_rect2)])

	# 3. Verify Chapter Coordinator removes E-drive copy & supports customer release save directory
	var coord := main.find_child("*ChapterCoordinator*", true, false)
	_expect(coord != null, "V076ChapterCoordinator present in main.tscn")
	if coord != null:
		var save_msg := str(coord.get("_save_message"))
		_expect(not save_msg.contains("E 盘") and not save_msg.contains("E盘") and not save_msg.contains("试玩启动器"), "Chapter save message contains no internal E-drive dev copy: '%s'" % save_msg)
		_expect(bool(coord.call("_chapter_save_directory_allowed", "C:/Users/Player/AppData/Roaming/Godot/app_userdata/SpaceSyndicate/chapter_progress", true)), "Release build allows standard customer AppData chapter save directory")
		_expect(not bool(coord.call("_chapter_save_directory_allowed", "C:/Users/Player/AppData/Roaming/Godot/app_userdata/SpaceSyndicate/chapter_progress", false)), "Dev mode preserves isolated E:/SpaceSyndicateData/profiles guard")
		_expect(bool(coord.call("_chapter_save_directory_allowed", "E:/SpaceSyndicateData/profiles/playtest/chapter_progress", false)), "Dev mode allows isolated E:/SpaceSyndicateData/profiles path")
		TranslationServer.set_locale("zh_Hans")
		var zh_sub := str((coord.call("_selection_projection") as Dictionary).get("subtitle", ""))
		_expect(not zh_sub.contains("Local chapter"), "ZH chapter selector subtitle has no English leak: " + zh_sub)
		TranslationServer.set_locale("en")
		var en_sub := str((coord.call("_selection_projection") as Dictionary).get("subtitle", ""))
		_expect(not en_sub.contains("开发模式"), "EN chapter selector subtitle has no Chinese leak: " + en_sub)

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_CODEX_DETAIL_CHAPTER_SAVE|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
