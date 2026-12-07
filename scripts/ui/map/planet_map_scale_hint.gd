@tool
extends PanelContainer
class_name SpaceSyndicatePlanetMapScaleHint

@onready var mode_label: Label = %ScaleHintModeLabel
@onready var detail_label: Label = %ScaleHintDetailLabel

var _payload := {}
var _action_hint := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta("mcp_sceneized_component", "PlanetMapScaleHint")
	_apply_panel_style()
	_apply_labels()


func configure(data: Dictionary) -> void:
	_payload = data.duplicate(false)
	name = "PlanetMapScaleHint"
	visible = true
	_apply_labels()


func debug_snapshot() -> Dictionary:
	return {
		"kind": "scale_hint",
		"sceneized": true,
		"mode": str(_payload.get("mode", "globe")),
		"sceneized_visual_cutover_enabled": bool(_payload.get("sceneized_visual_cutover_enabled", false)),
		"legacy_draw_fallback_used": bool(_payload.get("legacy_draw_fallback_used", false)),
	}


func set_action_hint(value: String) -> void:
	if value != _action_hint:
		_action_hint = value
		_apply_labels()


func _apply_labels() -> void:
	var has_action_hint := not _action_hint.strip_edges().is_empty()
	if mode_label != null:
		mode_label.text = str(_payload.get("scale_hint_text", _fallback_mode_text()))
		mode_label.add_theme_font_size_override("font_size", 11)
		mode_label.add_theme_color_override("font_color", Color("#e5b55a"))
		mode_label.visible = has_action_hint
	if detail_label != null:
		detail_label.text = _action_hint if has_action_hint else ""
		detail_label.add_theme_font_size_override("font_size", 11)
		detail_label.add_theme_color_override("font_color", Color("#f5f0e6"))
		detail_label.visible = has_action_hint
	self_modulate = Color.WHITE if has_action_hint else Color(1.0, 1.0, 1.0, 0.0)


func _fallback_mode_text() -> String:
	var mode := str(_payload.get("mode", "globe"))
	var globe_blend := float(_payload.get("globe_blend", 1.0))
	if mode == "local" or globe_blend <= 0.001:
		return "局部地表 | 双击看牌架"
	if mode == "transition" or globe_blend < 0.985:
		return "过渡中 | 地表卷成星球"
	return "星球全景 | 滚轮贴近"


func _apply_panel_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0a1526", 0.86)
	style.border_color = Color("#e5b55a", 0.65)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_top = 5
	style.content_margin_right = 10
	style.content_margin_bottom = 5
	add_theme_stylebox_override("panel", style)
