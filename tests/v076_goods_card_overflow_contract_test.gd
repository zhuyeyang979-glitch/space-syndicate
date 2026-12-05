extends SceneTree

## Verifies all 12 active commodities fit inside their dock_mini CardFrame
## across English and Simplified Chinese, 116x116 and 132x156 card sizes,
## both unselected/selected borders, and both standard/readable dock profiles.
const CardFaceScene := preload("res://scenes/ui/CardFace.tscn")
const GoodsArt := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")

const COMMODITY_ZH_NAMES := {
	"blue_tide_algae": "蓝潮藻",
	"deep_sea_fungal_mat": "深海菌毯",
	"dream_fragrance": "梦境香氛",
	"gravity_ceramic": "重力陶瓷",
	"living_chip": "活体芯片",
	"photosynthetic_gel": "光合凝胶",
	"ring_crystal_battery": "环晶电池",
	"solar_scale": "太阳鳞片",
	"star_whale_canning": "星鲸罐头",
	"storm_pearl": "风暴珍珠",
	"titanium_shell_clam": "钛壳贝",
	"trajectory_ink": "轨迹墨水",
}

const TOLERANCE_PX := 0.5

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("FAIL: " + label)


func _goods_dto(product_id: String, locale: String) -> Dictionary:
	var zh_name: String = str(COMMODITY_ZH_NAMES[product_id])
	var title := TranslationServer.translate(zh_name, &"deck_zones")
	var generic := TranslationServer.translate(&"商品牌", &"owned_goods")
	var cost := TranslationServer.translate(&"免费")
	var summary := TranslationServer.translate(&"安装或合成", &"standard_install")
	var inventory := TranslationServer.translate(&"库存", &"owned_goods")
	var inspect := TranslationServer.translate(&"可查看", &"owned_goods")
	var art_key := str(GoodsArt.presentation_key_for_card("commodity." + product_id + ".rank_1"))
	if locale == "en":
		_expect(title != zh_name and summary != "安装或合成" and generic != "商品牌", "EN translations resolved for " + product_id)
	return {
		"name": title,
		"type": generic,
		"rank": "I",
		"cost": cost,
		"route": "商",
		"kind": "commodity_card",
		"owned_inventory_face": true,
		"presentation": "dock_mini",
		"accent": Color("#f59e0b"),
		"illustration_key": art_key,
		"card_frame_key": "card.frame.commodity",
		"effect": summary,
		"summary": summary,
		"short_effect": summary,
		"full_effect": summary + " (" + locale + ")",
		"use_case": inspect,
		"purpose": inspect,
		"target_type": inventory,
		"legality_state": inspect,
		"play_state": inspect,
		"disabled": false,
		"disabled_reason": "",
		"keywords": [
			{"text": inventory, "tooltip": inventory, "accent": Color("#bfdbfe")},
			{"text": inspect, "tooltip": inspect, "accent": Color("#86efac")},
		],
		"keywords_authoritative": true,
		"tooltip": title + "\n" + summary,
	}


func _run() -> void:
	root.size = Vector2i(1024, 640)
	var ids: Array = COMMODITY_ZH_NAMES.keys()
	ids.sort()
	_expect(ids.size() == 12, "all 12 active commodities present")
	var saved_locale := TranslationServer.get_locale()
	var face := CardFaceScene.instantiate() as Control
	face.custom_minimum_size = Vector2.ZERO
	face.position = Vector2(24, 24)
	root.add_child(face)
	await process_frame
	for locale: String in ["en", "zh_Hans"]:
		TranslationServer.set_locale(locale)
		for product_id: String in ids:
			var dto := _goods_dto(product_id, locale)
			face.call("set_card_data", dto)
			for readable: bool in [false, true]:
				face.call("set_readable_profile", readable)
				for dims: Vector2 in [Vector2(116, 116), Vector2(132, 156)]:
					face.size = dims
					for selected: bool in [false, true]:
						face.call("set_interaction_state", {"selected": selected})
						await process_frame
						await process_frame
						var ctx := "%s|%s|readable=%s|%dx%d|sel=%s" % [locale, product_id, str(readable), int(dims.x), int(dims.y), str(selected)]
						var frame := face.get_node("CardFrame") as Control
						var local_face := Rect2(Vector2.ZERO, face.size).grow(TOLERANCE_PX)
						_expect(local_face.encloses(Rect2(frame.position, frame.size)), ctx + " CardFrame fits face (frame=%s face=%s)" % [str(frame.size), str(face.size)])
						var fmin := frame.get_combined_minimum_size()
						_expect(fmin.x <= face.size.x + TOLERANCE_PX and fmin.y <= face.size.y + TOLERANCE_PX, ctx + " frame min fits face (min=%s face=%s)" % [str(fmin), str(face.size)])
						var name_lbl := face.find_child("NameLabel", true, false) as Label
						var cost_lbl := face.find_child("CostLabel", true, false) as Label
						var type_lbl := face.find_child("TypeLabel", true, false) as Label
						var stat_lbl := face.find_child("StatLabel", true, false) as Label
						var face_rect := face.get_global_rect().grow(TOLERANCE_PX)
						_expect(name_lbl.is_visible_in_tree() and name_lbl.get_theme_font_size("font_size") >= 12 and name_lbl.get_visible_line_count() == name_lbl.get_line_count() and face_rect.encloses(name_lbl.get_global_rect()), ctx + " NameLabel complete & >=12px")
						_expect(cost_lbl.is_visible_in_tree() and face_rect.encloses(cost_lbl.get_global_rect()), ctx + " CostLabel visible inside face")
						_expect(type_lbl.is_visible_in_tree() and stat_lbl.is_visible_in_tree() and stat_lbl.text == "I" and face_rect.encloses(type_lbl.get_global_rect()) and face_rect.encloses(stat_lbl.get_global_rect()), ctx + " Footer Type/Rank I visible inside face")
	face.queue_free()
	await process_frame

	# Capture rendered 12-card contact sheets in English (readable profile) when running with a renderer
	var ev_root := OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT")
	if DisplayServer.get_name() != "headless" and not ev_root.is_empty():
		TranslationServer.set_locale("en")
		for dims: Vector2 in [Vector2(132, 156), Vector2(116, 116)]:
			var bg := ColorRect.new()
			bg.color = Color("#0b1220")
			bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			root.add_child(bg)
			var pad_x := 24.0
			var pad_y := 24.0
			var gap := 16.0
			for idx: int in range(ids.size()):
				var col := idx % 6
				var row := idx / 6
				var card := CardFaceScene.instantiate() as Control
				card.custom_minimum_size = Vector2.ZERO
				card.position = Vector2(pad_x + col * (dims.x + gap), pad_y + row * (dims.y + gap))
				bg.add_child(card)
				card.call("set_card_data", _goods_dto(str(ids[idx]), "en"))
				card.call("set_readable_profile", true)
				card.size = dims
			await process_frame
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var png_path := ev_root.path_join("goods-cards-en-%dx%d.png" % [int(dims.x), int(dims.y)])
			root.get_texture().get_image().save_png(png_path)
			bg.queue_free()
			await process_frame

	TranslationServer.set_locale(saved_locale)
	print("V076_GOODS_CARD_OVERFLOW_CONTRACT|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()
	])
	quit(0 if _failures.is_empty() else 1)
