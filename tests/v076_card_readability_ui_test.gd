extends SceneTree

## Isolated UI regression draft: no Main, authority, RNG, or natural gameplay.
## Script PASS is not a natural-entry visual or human acceptance result.
const CardFaceScene := preload("res://scenes/ui/CardFace.tscn")
const InteractiveCardScene := preload("res://scenes/ui/v075/V075InteractiveCardFace.tscn")
const ReadableDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")

const StarterRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const StarterPlayerText := preload("res://scripts/ui/v076/v076_current_card_player_text.gd")

const SIX_CHARACTER_NAME := "产业研究中心"
const MULTI_COMPONENT_COST := "现金 21；打出 12 生命资产"
const MEASUREMENT_TOLERANCE_PX := 1.0
const PRIVATE_SENTINEL := "SECRET_CARD_DETAIL_SENTINEL"

var _checks := 0
var _failures: Array[String] = []
var _activations: Array[Dictionary] = []
var _drags: Array[Dictionary] = []
var _measurements: Array[Dictionary] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(960, 540)
	await _test_exact_miniature_text_geometry(Vector2(116, 116))
	await _test_exact_miniature_text_geometry(Vector2(132, 156))
	await _test_starter_faces()
	_test_authorized_text_boundary()
	await _test_detail_interaction_and_scroll()
	print("V076_CARD_READABILITY_UI_TEST|status=%s|passed=%d|total=%d|natural_gameplay=false|visual_acceptance=false|measurements=%s|failures=%s" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks - _failures.size(), _checks,
		JSON.stringify(_measurements), JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)


func _test_exact_miniature_text_geometry(requested_size: Vector2) -> void:
	var face := CardFaceScene.instantiate() as Control
	_expect(face != null, "production CardFace scene instantiates")
	if face == null:
		return
	face.custom_minimum_size = Vector2.ZERO
	face.position = Vector2(24, 24)
	root.add_child(face)
	await process_frame
	face.call("set_card_data", _readable_dto())
	face.size = requested_size
	await _settle_frames(4)
	var context := "%dx%d dock miniature" % [int(requested_size.x), int(requested_size.y)]
	_expect(face.size.is_equal_approx(requested_size), context + " retains the requested actual size")
	var name := face.find_child("NameLabel", true, false) as Label
	var cost := face.find_child("CostLabel", true, false) as Label
	_expect(SIX_CHARACTER_NAME.length() == 6, "name fixture contains exactly six characters")
	_assert_complete_label_geometry(name, SIX_CHARACTER_NAME, face, context + " name")
	_assert_complete_label_geometry(cost, MULTI_COMPONENT_COST, face, context + " compound cost")
	var blocked := _readable_dto()
	blocked["disabled"] = true
	blocked["disabled_reason"] = "已提交，等待公开结算"
	face.call("set_card_data", blocked)
	await _settle_frames(3)
	var restriction := face.find_child("EffectLabel", true, false) as Label
	_assert_complete_label_geometry(restriction, str(blocked["disabled_reason"]), face, context + " current restriction")
	face.queue_free()
	await process_frame


func _assert_complete_label_geometry(label: Label, expected: String, face: Control, context: String) -> void:
	_expect(label != null, context + " has its production Label")
	if label == null:
		return
	_expect(label.is_visible_in_tree() and label.text == expected, context + " retains the complete authored string")
	_expect(label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING, context + " does not trim or substitute ellipsis")
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	_expect(font != null and font_size > 0, context + " has a measurable font")
	if font == null or font_size <= 0:
		return
	var paragraph := TextParagraph.new()
	paragraph.width = label.size.x
	paragraph.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	paragraph.line_spacing = float(label.get_theme_constant("line_spacing"))
	paragraph.break_flags = _line_break_flags(label.autowrap_mode)
	paragraph.add_string(expected, font, font_size)
	var widest_line := 0.0
	for index in range(paragraph.get_line_count()):
		widest_line = maxf(widest_line, paragraph.get_line_width(index))
	var shaped_height := paragraph.get_size().y
	var actual_line_count := label.get_line_count()
	var minimum_line_height := font.get_height(font_size)
	_expect(label.size.x > 0 and widest_line <= label.size.x + MEASUREMENT_TOLERANCE_PX,
		context + " every shaped line fits the actual label width")
	_expect(shaped_height > 0 and shaped_height <= label.size.y + MEASUREMENT_TOLERANCE_PX,
		context + " shaped text height fits the actual label height")
	_expect(actual_line_count > 0 and label.get_visible_line_count() == actual_line_count,
		context + " exposes all actual lines")
	_expect(label.size.y + MEASUREMENT_TOLERANCE_PX >= minimum_line_height * actual_line_count,
		context + " actual height accommodates font line height and line count")
	_expect(label.max_lines_visible < 0 or label.max_lines_visible >= actual_line_count,
		context + " does not hide overflow lines")
	_expect(face.get_global_rect().grow(MEASUREMENT_TOLERANCE_PX).encloses(label.get_global_rect()),
		context + " measured label remains inside the card")
	_expect(_visible_through_control_ancestors(label), context + " actual label is not clipped by an ancestor")
	_measurements.append({
		"context": context, "text": label.text, "font_size": font_size,
		"label_rect": str(label.get_global_rect()), "card_rect": str(face.get_global_rect()),
		"unwrapped_width": font.get_string_size(expected, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x,
		"widest_shaped_line": widest_line, "shaped_height": shaped_height,
		"font_line_height": minimum_line_height, "actual_lines": actual_line_count,
		"visible_lines": label.get_visible_line_count(),
	})


func _line_break_flags(autowrap_mode: int) -> int:
	match autowrap_mode:
		TextServer.AUTOWRAP_ARBITRARY:
			return TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND
		TextServer.AUTOWRAP_WORD:
			return TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
		TextServer.AUTOWRAP_WORD_SMART:
			return TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	return TextServer.BREAK_MANDATORY


func _test_starter_faces() -> void:
	var locale := TranslationServer.get_locale().get_slice("_", 0)
	var english := locale == "en"
	var face := CardFaceScene.instantiate() as Control
	face.custom_minimum_size = Vector2.ZERO
	face.position = Vector2(24, 24)
	root.add_child(face)
	for kind: String in ["factory", "market"]:
		var color := "commerce" if kind == "factory" else "shipping"
		var definition := StarterRegistry.definition(StarterRegistry.starter_definition_id(kind, color))
		var standard := StarterRegistry.definition(StarterRegistry.standard_definition_id(kind, color, 1))
		_expect(not StarterPlayerText.for_registered_card(definition).has("starter_face_effect") and not StarterPlayerText.for_owned_hand(standard, true).has("starter_face_effect"), kind + " private short caption stays off public and standard cards")
		for commodity: bool in [false, true]:
			var player := StarterPlayerText.for_owned_hand(definition, commodity)
			var expected := "Build or repair" if english else "建造或修复"
			if commodity:
				expected = ("Produce on load" if english else "装同色商品可生产") if kind == "factory" else ("Loads raise demand" if english else "装同色商品增需求")
			var dto := _readable_dto()
			dto.merge(player, true)
			dto["name"] = tr(str(player["name"]))
			dto["cost"] = tr(str(player["cost"]))
			dto["summary"] = player["short_effect"]
			dto["full_effect"] = player["effect"]
			var complete := ReadableDetail.authorized_text(dto)
			var old_dto := dto.duplicate(true)
			old_dto.erase("starter_face_effect")
			_expect(complete == ReadableDetail.authorized_text(old_dto), kind + " full details are independent of its dock caption")
			face.call("set_card_data", dto)
			for planet: bool in [false, true]:
				face.call("set_readable_profile", planet)
				for dimensions: Vector2 in [Vector2(116, 116), Vector2(132, 156)]:
					face.size = dimensions
					for selected: bool in [false, true]:
						face.call("set_interaction_state", {"selected": selected})
						await _settle_frames(3)
						var context := "%s %s commodity=%s planet=%s size=%s selected=%s" % [locale, kind, commodity, planet, dimensions, selected]
						var effect := face.find_child("EffectLabel", true, false) as Label
						var name := face.find_child("NameLabel", true, false) as Label
						var cost := face.find_child("CostLabel", true, false) as Label
						var chips := face.find_child("KeywordChipRail", true, false) as Control
						_assert_complete_label_geometry(effect, expected, face, context + " effect")
						_expect(face.size == dimensions and (face.get_node("CardFrame") as Control).get_global_rect() == face.get_global_rect(), context + " actual card and frame keep requested size")
						_expect(name.text == dto["name"] and cost.text == dto["cost"] and _visible_through_control_ancestors(name) and _visible_through_control_ancestors(cost) and name.get_visible_line_count() == name.get_line_count(), context + " complete authorized name and cost keep their own space")
						var state := "Ready" if english else "可出牌"
						var found_state := false
						for chip in chips.get_children():
							var badge := chip.find_child("CardFaceKeywordChipLabel", true, false) as Label
							if badge != null and badge.tr(badge.text) == state and _visible_through_control_ancestors(badge):
								found_state = true
						_expect(chips.is_visible_in_tree() and found_state and not chips.get_global_rect().intersects(effect.get_global_rect()), context + " state stays visible beside complete effect")
						var art := face.find_child("ArtPanel", true, false) as Control
						var hint := face.find_child("CardDetailHint", true, false) as Label
						var footer := face.find_child("Footer", true, false) as Control
						var margin := face.find_child("CardMargin", true, false) as MarginContainer
						var rows := face.find_child("CardRows", true, false) as VBoxContainer
						if not planet and dimensions == Vector2(132, 156):
							_expect(art.is_visible_in_tree() and art.custom_minimum_size.y == 24 and _visible_through_control_ancestors(art), context + " wide table retains its original complete illustration")
							_expect(hint.is_visible_in_tree() and hint.text == "预览 · 右键全文" and _visible_through_control_ancestors(hint), context + " wide table retains its native detail hint")
							_expect(footer.is_visible_in_tree() and _visible_through_control_ancestors(footer) and rows.get_theme_constant("separation") == 2 and margin.get_theme_constant("margin_top") == 3 and margin.get_theme_constant("margin_bottom") == 3, context + " wide table preserves category, rank, and original row spacing")
						if planet and dimensions == Vector2(116, 116) and name.get_line_count() == 1:
							_expect(footer.is_visible_in_tree() and _visible_through_control_ancestors(footer), context + " short planet name leaves room for category and rank")
						var sample: Dictionary = _measurements.back().duplicate()
						sample.merge({"title_width": name.get_theme_font("font").get_string_size(name.tr(name.text), HORIZONTAL_ALIGNMENT_LEFT, -1, name.get_theme_font_size("font_size")).x, "title_available": name.size.x, "title_lines": name.get_line_count(), "frame_size": str((face.get_node("CardFrame") as Control).size)})
						sample.merge({"art_visible": art.is_visible_in_tree(), "art_height": art.size.y, "hint_visible": hint.is_visible_in_tree(), "footer_visible": footer.is_visible_in_tree(), "row_gap": rows.get_theme_constant("separation"), "top_inset": margin.get_theme_constant("margin_top"), "bottom_inset": margin.get_theme_constant("margin_bottom")})
						sample.merge({"locale": locale, "kind": kind, "commodity": commodity, "planet": planet, "selected": selected, "size": str(dimensions), "name": name.text, "cost": cost.text, "state": state})
						print("V076_STARTER_FACE|sample=" + JSON.stringify(sample))
	face.call("set_readable_profile", false)
	face.call("set_card_data", _readable_dto())
	await _settle_frames(2)
	_expect((face.find_child("TypeLabel", true, false) as Label).is_visible_in_tree() and (face.find_child("EffectLabel", true, false) as Label).text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, "reused generic card recovers its original footer and summary layout")
	face.queue_free()
	await process_frame


func _test_authorized_text_boundary() -> void:
	var dto := _readable_dto()
	var original := dto.duplicate(true)
	var clean := str(ReadableDetail.authorized_text(dto))
	for visible_value in [SIX_CHARACTER_NAME, MULTI_COMPONENT_COST, "设施", "Ⅰ", "建造设施", "区域", "Ready" if TranslationServer.get_locale().get_slice("_", 0) == "en" else "可出牌", "选择空闲位置", "完整效果测试"]:
		_expect(clean.contains(visible_value), "authorized detail retains expected public field " + visible_value)
	var contaminated := dto.duplicate(true)
	for key in ["tooltip", "actor_id", "owner_id", "card_instance_id", "card_definition_id", "private_hand", "target_binding", "machine", "player", "developer", "effect_payload", "skill", "method_name", "script_path", "hidden_order"]:
		contaminated[key] = PRIVATE_SENTINEL + ":" + key
	_expect(str(ReadableDetail.authorized_text(contaminated)) == clean,
		"raw keys and caller tooltip cannot add detail text")
	_expect(not clean.contains(PRIVATE_SENTINEL) and dto == original,
		"detail projection does not leak private input or mutate its DTO")
	var coded_reason := dto.duplicate(true)
	coded_reason["disabled_reason"] = "full_queue_unaffordable"
	var coded_text := str(ReadableDetail.authorized_text(coded_reason))
	_expect(coded_text.contains("资产不足") and not coded_text.contains("full_queue_unaffordable"),
		"detail reuses the formal player feedback mapping instead of an internal reason enum")
	var malformed := {"name": SIX_CHARACTER_NAME, "cost": {"cash": PRIVATE_SENTINEL}, "type": [PRIVATE_SENTINEL], "rank": 902734, "full_effect": null, "disabled_reason": true}
	var malformed_text := str(ReadableDetail.authorized_text(malformed))
	_expect(malformed_text.contains(SIX_CHARACTER_NAME) and not malformed_text.contains(PRIVATE_SENTINEL)
		and not malformed_text.contains("902734") and not malformed_text.contains("<null>"),
		"non-String values are omitted rather than stringified")
	for marker in [{"name": "匿名牌"}, {"type": "牌背"}]:
		var anonymous_clean := str(ReadableDetail.authorized_text(marker))
		var anonymous_dirty := contaminated.duplicate(true)
		for field in ["name", "cost", "type", "rank", "route", "use_case", "purpose", "target", "target_type", "legality_state", "action_state", "play_state", "requirement", "play_requirement", "condition", "disabled_reason", "block_reason", "full_effect", "effect", "summary"]:
			anonymous_dirty[field] = PRIVATE_SENTINEL + ":" + field
		anonymous_dirty.merge(marker, true)
		anonymous_dirty["full_effect"] = {"hidden": PRIVATE_SENTINEL}
		_expect(not anonymous_clean.is_empty() and str(ReadableDetail.authorized_text(anonymous_dirty)) == anonymous_clean,
			"anonymous marker forces fixed generic detail despite contaminated named fields")
		_expect(not anonymous_clean.contains(PRIVATE_SENTINEL), "anonymous generic detail contains no hidden sentinel")


func _test_detail_interaction_and_scroll() -> void:
	var host := Control.new()
	host.name = "ReadableCardTestHost"
	host.position = Vector2(24, 200)
	host.size = Vector2(720, 240)
	root.add_child(host)
	var hand_scroll := ScrollContainer.new()
	hand_scroll.name = "HandScroll"
	hand_scroll.size = Vector2(700, 200)
	host.add_child(hand_scroll)
	var content := Control.new()
	content.custom_minimum_size = Vector2(700, 200)
	hand_scroll.add_child(content)
	var source := InteractiveCardScene.instantiate() as Control
	_expect(source != null, "production interactive hand card instantiates in an isolated HandScroll host")
	if source == null:
		host.queue_free()
		return
	source.custom_minimum_size = Vector2.ZERO
	source.size = Vector2(132, 156)
	source.position = Vector2(8, 8)
	content.add_child(source)
	await _settle_frames(3)
	source.connect("activated", func(payload: Dictionary) -> void: _activations.append(payload.duplicate(true)))
	source.connect("drag_started", func(payload: Dictionary) -> void: _drags.append(payload.duplicate(true)))
	var dto := _readable_dto()
	dto["disabled"] = true
	dto["disabled_reason"] = "资产不足，卡牌仍在手中"
	dto["full_effect"] = "完整效果测试：选择当前合法区域建造设施。\n".repeat(40)
	dto["tooltip"] = PRIVATE_SENTINEL
	var payload := {"instance_id": "readability.fixture.own-card", "definition_id": "facility.market.technology.rank_1", "authority_zone": "general_hand", "projection_role": "private_hand_card"}
	var payload_before := payload.duplicate(true)
	source.call("configure", payload, dto, true)
	_expect(source.has_method("open_readable_detail") and source.has_method("close_readable_detail"),
		"production hand wrapper exposes its readable-detail controls")
	if not source.has_method("open_readable_detail") or not source.has_method("close_readable_detail"):
		host.queue_free()
		return
	var face := source.call("card_face") as Control
	var right := _mouse_button(MOUSE_BUTTON_RIGHT)
	face.emit_signal("gui_input", right)
	await _settle_frames(4)
	var panel := ReadableDetail.active_for(source) as PanelContainer
	_expect(is_instance_valid(panel) and panel.is_visible_in_tree(), "right click opens readable detail even for a disabled card")
	_expect(_activations.is_empty() and _drags.is_empty(), "opening disabled-card detail emits neither play activation nor drag")
	_expect(source.call("payload") == payload_before, "reading detail preserves the private owned-card payload")
	if not is_instance_valid(panel):
		host.queue_free()
		return
	var body := panel.find_child("ReadableCardDetailBody", true, false) as Label
	var detail_scroll := panel.find_child("ReadableCardDetailScroll", true, false) as ScrollContainer
	var close_button := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button
	_expect(body != null and body.text.contains("完整效果测试") and body.text.contains("资产不足")
		and not body.text.contains(PRIVATE_SENTINEL) and not body.text.contains(str(payload.get("instance_id"))),
		"real detail body shows safe effect and disabled reason without raw tooltip or owned identity")
	_expect(hand_scroll.get_global_rect().grow(MEASUREMENT_TOLERANCE_PX).encloses(panel.get_global_rect()),
		"real detail panel stays within its HandScroll region")
	_expect(detail_scroll != null, "long detail uses its named ScrollContainer")
	if detail_scroll != null:
		var bar := detail_scroll.get_v_scroll_bar()
		_expect(bar.max_value > bar.page, "long text exceeds the scroll page and exposes reachable overflow")
		detail_scroll.scroll_vertical = int(bar.max_value)
		await _settle_frames(2)
		_expect(detail_scroll.scroll_vertical > 0, "long detail can actually scroll to later content")
	_expect(close_button != null, "readable detail exposes the title close button")
	if close_button != null:
		close_button.pressed.emit()
		await _settle_frames(2)
		_expect(ReadableDetail.active_for(source) == null, "title button closes the readable detail")
	_expect(_activations.is_empty() and _drags.is_empty(), "detail scroll and close stay read-only")
	dto["disabled"] = false
	dto["disabled_reason"] = ""
	source.call("configure", payload, dto, true)
	_expect(bool(source.call("open_readable_detail")), "enabled owned card also opens readable detail")
	await _settle_frames(2)
	face.call("_gui_input", _mouse_button(MOUSE_BUTTON_LEFT))
	await _settle_frames(2)
	_expect(_activations.size() == 1 and _activations[0] == payload_before,
		"ordinary left-click selection retains exactly one original activation")
	_expect(ReadableDetail.active_for(source) == null, "ordinary left-click selection closes the detail")
	_expect(_drags.is_empty(), "left selection does not fabricate a drag")
	_expect(bool(source.call("open_readable_detail")), "detail can be reopened before the original drag path")
	await _settle_frames(2)
	# Exercise the existing CardFace-owned drag adapter rather than a new test API.
	face.emit_signal("gui_input", _mouse_button(MOUSE_BUTTON_LEFT))
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(32, 8)
	motion.global_position = face.get_global_rect().position + motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	face.emit_signal("gui_input", motion)
	await _settle_frames(2)
	_expect(_drags.size() == 1 and _drags[0] == payload_before, "original drag still emits one unchanged owned-card payload")
	_expect(_activations.size() == 1 and ReadableDetail.active_for(source) == null,
		"drag adapter closes the detail without adding a play activation")
	# End the native force_drag operation before destroying the isolated fixture.
	var release := _mouse_button(MOUSE_BUTTON_LEFT)
	release.pressed = false
	release.position = Vector2(900, 500)
	release.global_position = release.position
	root.push_input(release, true)
	source.call("close_readable_detail")
	host.queue_free()
	await _settle_frames(2)


func _readable_dto() -> Dictionary:
	return {
		"name": SIX_CHARACTER_NAME, "cost": MULTI_COMPONENT_COST,
		"type": "设施", "rank": "Ⅰ", "route": "科技",
		"use_case": "建造设施", "target": "区域", "target_type": "区域",
		"legality_state": "可出牌", "action_state": "可出牌",
		"requirement": "选择空闲位置", "full_effect": "完整效果测试：在合法区域建造科技市场。",
		"effect": "建造科技市场", "summary": "建造科技市场",
		"presentation": "dock_mini", "disabled": false,
		"keywords": [{"text": "区域", "tooltip": "公开目标区域"}, {"text": "可出牌", "tooltip": "当前出牌状态"}],
		"keywords_authoritative": true,
	}


func _mouse_button(button_index: int) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	event.pressed = true
	event.position = Vector2(8, 8)
	event.global_position = event.position
	return event


func _visible_through_control_ancestors(control: Control) -> bool:
	var rect := control.get_global_rect()
	var ancestor := control.get_parent()
	while ancestor != null:
		if ancestor is Control and (ancestor as Control).clip_contents:
			if not (ancestor as Control).get_global_rect().grow(MEASUREMENT_TOLERANCE_PX).encloses(rect):
				return false
		ancestor = ancestor.get_parent()
	return root.get_visible_rect().grow(MEASUREMENT_TOLERANCE_PX).encloses(rect)


func _settle_frames(count: int) -> void:
	for index in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
