extends PanelContainer
class_name V073PlaytestMarkerPanel
# MCP_FINALIZE

signal marker_requested(marker_type: String, note: String)

const COLLAPSED_SIZE := Vector2(82.0, 34.0)
const EXPANDED_SIZE := Vector2(292.0, 34.0)
const SAFE_MARGIN := 12.0

@onready var _row: HBoxContainer = %MarkerRow
@onready var _reopen_button: Button = %MarkerReopen
@onready var _note: LineEdit = %MarkerNote

var _last_viewport_size := Vector2(1600.0, 960.0)
var _last_layout_mode := "REGULAR_DESKTOP"
var _top_inset := 92.0
var _in_planet_footer := false


func _ready() -> void:
	%ConfusedButton.pressed.connect(_emit_marker.bind("confused"))
	%FrustratedButton.pressed.connect(_emit_marker.bind("frustrated"))
	%FunButton.pressed.connect(_emit_marker.bind("fun"))
	%MarkerClose.pressed.connect(_set_collapsed.bind(true))
	_reopen_button.pressed.connect(_set_collapsed.bind(false))
	_apply_pill_style()
	_set_collapsed(true)


func _apply_pill_style() -> void:
	var shell := StyleBoxFlat.new()
	shell.bg_color = Color("#080f1d", 0.90)
	shell.border_color = Color("#334155")
	shell.set_border_width_all(1)
	shell.set_corner_radius_all(6)
	shell.set_content_margin_all(2.0)
	add_theme_stylebox_override("panel", shell)
	for btn: Button in [_reopen_button, %ConfusedButton as Button, %FrustratedButton as Button, %FunButton as Button, %MarkerClose as Button]:
		if btn == null:
			continue
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 11)
		btn.add_theme_color_override("font_color", Color("#94a3b8"))
		btn.add_theme_color_override("font_hover_color", Color("#e2e8f0"))
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color("#0f172a")
		normal.border_color = Color("#334155")
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(5)
		normal.content_margin_left = 6.0
		normal.content_margin_right = 6.0
		normal.content_margin_top = 3.0
		normal.content_margin_bottom = 3.0
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color("#1e293b")
		hover.border_color = Color("#38bdf8")
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
	if _note != null:
		_note.add_theme_font_size_override("font_size", 11)
		var note_box := StyleBoxFlat.new()
		note_box.bg_color = Color("#0b1324")
		note_box.border_color = Color("#334155")
		note_box.set_border_width_all(1)
		note_box.set_corner_radius_all(5)
		note_box.content_margin_left = 6.0
		note_box.content_margin_right = 6.0
		note_box.content_margin_top = 2.0
		note_box.content_margin_bottom = 2.0
		_note.add_theme_stylebox_override("normal", note_box)
		var note_focus := note_box.duplicate() as StyleBoxFlat
		note_focus.border_color = Color("#38bdf8")
		_note.add_theme_stylebox_override("focus", note_focus)


func apply_safe_layout(
	viewport_size: Vector2,
	layout_mode: String,
	top_inset: float = 92.0
) -> void:
	_last_viewport_size = viewport_size
	_last_layout_mode = layout_mode
	_top_inset = maxf(SAFE_MARGIN, top_inset)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	var expanded_w := maxf(236.0, _row.get_combined_minimum_size().x + 8.0) if _row.visible else EXPANDED_SIZE.x
	var desired_size := COLLAPSED_SIZE if not _row.visible else Vector2(minf(expanded_w, maxf(236.0, viewport_size.x - SAFE_MARGIN * 2.0)), EXPANDED_SIZE.y)
	custom_minimum_size = desired_size
	size = desired_size
	position = Vector2(
		SAFE_MARGIN,
		minf(_top_inset, maxf(SAFE_MARGIN, viewport_size.y - desired_size.y - SAFE_MARGIN))
	)
	if _in_planet_footer:
		# The planet layout reserves a 42 px footer under the hand and supply.
		position.y = maxf(0.0, viewport_size.y - size.y - 4.0)
	z_index = 80


func set_planet_footer(enabled: bool) -> void:
	if _in_planet_footer == enabled:
		return
	_in_planet_footer = enabled
	_refresh_safe_layout()


func set_temporarily_hidden(hidden: bool) -> void:
	visible = not hidden


func debug_snapshot() -> Dictionary:
	var offscreen := not Rect2(Vector2.ZERO, _last_viewport_size).grow(1.0).encloses(get_global_rect())
	return {
		"gameplay_mutation_count": 0,
		"collapsed": not _row.visible,
		"marker_types": ["confused", "frustrated", "fun"],
		"layout_mode": _last_layout_mode,
		"header_width_consumption": 0 if not (get_parent() is Container) else int(size.x),
		"offscreen": offscreen,
		"offscreen_count": 1 if offscreen else 0,
		"primary_input_block_count": 0,
	}


func _emit_marker(marker_type: String) -> void:
	marker_requested.emit(marker_type, _clean_note(_note.text))
	_note.clear()


func _set_collapsed(collapsed: bool) -> void:
	_row.visible = not collapsed
	_reopen_button.visible = collapsed
	call_deferred("_refresh_safe_layout")


func _refresh_safe_layout() -> void:
	apply_safe_layout(_last_viewport_size, _last_layout_mode, _top_inset)


func _clean_note(value: String) -> String:
	var clean := ""
	for character in value:
		var code := character.unicode_at(0)
		if code >= 32 and code != 127:
			clean += character
	return clean.left(280)