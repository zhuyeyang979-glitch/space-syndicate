extends "res://tests/v076_first_trade_hint_main_test.gd"

func _trade_hint_role(screen: Control, flow: Node, spec: Array) -> Dictionary:
	var role: String = spec[0]
	var definition := "starter.facility.%s.commerce.rank_1" % role
	var hand := screen.get("_hand_rail") as Control
	var wrapper: V075InteractiveCardFace
	for node in hand.get_children():
		var card := node as V075InteractiveCardFace
		if is_instance_valid(card) and card.is_visible_in_tree() and card.payload().get("definition_id") == definition:
			wrapper = card
			break
	if not is_instance_valid(wrapper):
		return {"failure": "missing visible authored starter: " + definition}
	var face := wrapper.card_face()
	if not is_instance_valid(face):
		return {"failure": "missing live CardUI"}
	var type := face.find_child("TypeLabel", true, false) as Label
	var cost := face.find_child("CostLabel", true, false) as Label
	var name_tag := face.find_child("NameLabel", true, false) as Label
	var rank := face.find_child("StatLabel", true, false) as Label
	var labels: Array[Label] = [type, cost, name_tag, rank]
	var label_ids := ["TypeLabel", "CostLabel", "NameLabel", "StatLabel"]
	var geometry := {}
	var ready_by := Time.get_ticks_msec() + 800
	while Time.get_ticks_msec() < ready_by:
		geometry.clear()
		for i in range(labels.size()):
			var label := labels[i]
			if not is_instance_valid(label):
				geometry[label_ids[i]] = "missing"
			elif not label.is_visible_in_tree() or not label.get_global_rect().intersection(root.get_visible_rect()).has_area():
				geometry[label_ids[i]] = {"visible": label.is_visible_in_tree(), "rect": str(label.get_global_rect()), "text": label.text}
		if geometry.is_empty():
			break
		await process_frame
	if not geometry.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_evidence_root + "/starter-face-layout-failure-" + role + ".png")
		return {"failure": "missing or hidden semantic row: " + definition, "geometry": geometry}
	var caption := type.tr(type.text)
	var font := type.get_theme_font("font")
	var font_size := type.get_theme_font_size("font_size")
	if font == null or font_size <= 0:
		return {"failure": "TypeLabel did not resolve a live font"}
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var column_width := type.size.x
	var long_type := "起始设施牌" if _qa_zh else "Starter Facility"
	var short_type := "起始" if _qa_zh else "Starter"
	var expected_role := ("工厂" if role == "factory" else "市场") if _qa_zh else ("Factory" if role == "factory" else "Market")
	var shown_name := name_tag.tr(name_tag.text)
	var shown_cost := cost.tr(cost.text)
	var shown_rank := rank.tr(rank.text)
	var tooltip := str(wrapper.tooltip_text)
	if caption != short_type or width <= 0.0 or width > column_width + 0.01:
		return {"failure": "starter footer clipped/wrong: %s %.2f/%.2fpx" % [caption, width, column_width]}
	if not shown_name.contains(expected_role) or shown_cost != ("免费" if _qa_zh else "Free") or shown_rank != "I":
		return {"failure": "factory/market, free cost or rank changed: %s | %s | %s" % [shown_name, shown_cost, shown_rank]}
	if not tooltip.contains(long_type) or face.tooltip_text != tooltip:
		return {"failure": "full starter type missing from readable wrapper/face tooltip: " + tooltip}
	# Take pre-selection board evidence; the inherited parent also captures
	# the selected real target and verifies normal input/cancel and zero queue changes.
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(_evidence_root + "/starter-face-" + role + ".png") != OK:
		return {"failure": "cannot save starter face screenshot"}
	var result := await super._trade_hint_role(screen, flow, spec)
	if result.get("ok") == true:
		result["starter_face"] = {"caption": caption, "font_size": font_size, "text_px": width, "column_px": column_width, "name": shown_name, "cost": shown_cost, "rank": shown_rank, "tooltip": tooltip}
	return result
