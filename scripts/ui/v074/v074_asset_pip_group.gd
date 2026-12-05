extends PanelContainer
class_name V074AssetPipGroup

const Presenter := preload(
	"res://scripts/ui/v074/v074_asset_pip_presenter.gd"
)
const PIP_SIZE := Vector2(12.0, 12.0)

var _model: Dictionary = {}
var _color_id := ""
var _display_name := ""
var _rendered_projected_refresh_pip_count := 0
var _readable_display_enabled := false
var _readable_rows: VBoxContainer
var _readable_name: Label
var _readable_value: Label
var _readable_original: Dictionary = {}


func configure(
	color_id: String,
	display_name: String,
	symbol_texture: Texture2D,
	lock_texture: Texture2D,
	accent_color: Color,
	model: Dictionary
) -> void:
	# A fresh projection still owns the model and original pip controls.
	# Discard only references to the old presentation wrapper before rebuilding.
	_readable_original.clear()
	_readable_rows = null
	_readable_name = null
	_readable_value = null
	_clear_children()
	_color_id = color_id
	_display_name = display_name
	_model = model.duplicate(true)
	name = "AssetPips_%s" % color_id
	var refresh_count := int(model.get("projected_refresh", 0))
	var pip_strip_width := (
		PIP_SIZE.x * Presenter.PIP_SLOT_COUNT
		+ float(Presenter.PIP_SLOT_COUNT - 1)
	)
	_rendered_projected_refresh_pip_count = 0
	custom_minimum_size = Vector2(
		6.0 + 16.0 + 2.0 + pip_strip_width,
		20.0
	)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_HELP
	var details := Presenter.tooltip_text(display_name, model)
	tooltip_text = details
	set_meta("accessibility_label", details)
	set_meta("asset_color_id", color_id)
	set_meta("asset_pip_model", model.duplicate(true))
	var group_style := StyleBoxFlat.new()
	group_style.bg_color = Color(0.04, 0.07, 0.12, 0.76)
	group_style.border_color = Color(
		accent_color.r,
		accent_color.g,
		accent_color.b,
		0.52
	)
	group_style.set_border_width_all(1)
	group_style.set_corner_radius_all(4)
	group_style.content_margin_left = 3.0
	group_style.content_margin_top = 2.0
	group_style.content_margin_right = 3.0
	group_style.content_margin_bottom = 2.0
	add_theme_stylebox_override("panel", group_style)

	var row := HBoxContainer.new()
	row.name = "PipRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_theme_constant_override("separation", 2)
	add_child(row)

	var identity_icon := TextureRect.new()
	identity_icon.name = "IdentityIcon"
	identity_icon.custom_minimum_size = Vector2(16.0, 16.0)
	identity_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	identity_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	identity_icon.texture = symbol_texture
	identity_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(identity_icon)

	var pips := HBoxContainer.new()
	pips.name = "SixPips"
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pips.add_theme_constant_override("separation", 1)
	row.add_child(pips)
	var pip_states := model.get("pip_states", []) as Array
	var available_count := int(model.get("available", 0))
	for pip_index in range(pip_states.size()):
		var projected_refresh := (
			pip_index >= available_count
			and pip_index < available_count + refresh_count
		)
		if projected_refresh:
			_rendered_projected_refresh_pip_count += 1
		pips.add_child(_build_pip(
			str(pip_states[pip_index]),
			projected_refresh,
			symbol_texture,
			lock_texture,
			accent_color
		))

	if _readable_display_enabled:
		_enable_readable_display()


func set_readable_display_enabled(enabled: bool) -> void:
	## Presentation only: use this group's already-authorized owner model.
	## No authority query, projection mutation, fee change, or pip recreation.
	if enabled == _readable_display_enabled:
		if enabled and not is_instance_valid(_readable_rows):
			_enable_readable_display()
		return
	_readable_display_enabled = enabled
	if enabled:
		_enable_readable_display()
	else:
		_restore_readable_display()


func readable_display_snapshot() -> Dictionary:
	var font_name := _readable_name.get_theme_font_size("font_size") if is_instance_valid(_readable_name) else 0
	var font_value := _readable_value.get_theme_font_size("font_size") if is_instance_valid(_readable_value) else 0
	var expected_value := "%d/%d" % [
		int(_model.get("available", 0)), int(_model.get("cap", Presenter.ASSET_CAP)),
	]
	return {
		"enabled": _readable_display_enabled,
		"name_font_size": font_name,
		"value_font_size": font_value,
		"name_font_height": _readable_name.get_theme_font("font").get_height(font_name) if is_instance_valid(_readable_name) else 0.0,
		"value_font_height": _readable_value.get_theme_font("font").get_height(font_value) if is_instance_valid(_readable_value) else 0.0,
		"value_matches_available_model": _readable_value.text == expected_value if is_instance_valid(_readable_value) else not _readable_display_enabled,
		"minimum": get_combined_minimum_size(),
		"rect": get_global_rect(),
		"original_pip_row_restored": get_node_or_null("PipRow") != null,
		"original_style_restored": _readable_original.is_empty(),
	}


func _enable_readable_display() -> void:
	if is_instance_valid(_readable_rows):
		return
	var row := get_node_or_null("PipRow") as HBoxContainer
	if row == null:
		return
	var identity_icon := row.get_node_or_null("IdentityIcon") as TextureRect
	var anchors: Array[float] = []
	var offsets: Array[float] = []
	for side in range(4):
		anchors.append(row.get_anchor(side))
		offsets.append(row.get_offset(side))
	_readable_original = {
		"row": row, "index": row.get_index(),
		"anchors": anchors, "offsets": offsets,
		"row_minimum": row.custom_minimum_size, "row_visible": row.visible,
		"row_horizontal": row.size_flags_horizontal, "row_vertical": row.size_flags_vertical,
		"minimum": custom_minimum_size,
		"had_panel_override": has_theme_stylebox_override("panel"),
		"panel_style": get_theme_stylebox("panel"),
		"identity_icon": identity_icon,
		"identity_minimum": identity_icon.custom_minimum_size if identity_icon != null else Vector2.ZERO,
	}
	var original_style := get_theme_stylebox("panel") as StyleBoxFlat
	if original_style != null:
		var readable_style := original_style.duplicate() as StyleBoxFlat
		readable_style.bg_color = Color("#0b1624")
		add_theme_stylebox_override("panel", readable_style)
	_readable_rows = VBoxContainer.new()
	_readable_rows.name = "ReadableAssetRows"
	_readable_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_readable_rows.add_theme_constant_override("separation", 1)
	remove_child(row)
	add_child(_readable_rows)
	var header := HBoxContainer.new()
	header.name = "ReadableResourceHeader"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 4)
	_readable_rows.add_child(header)
	_readable_name = Label.new()
	_readable_name.name = "ReadableResourceName"
	_readable_name.text = _display_name
	_readable_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_readable_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_readable_name.add_theme_font_size_override("font_size", 14)
	_readable_name.add_theme_color_override("font_color", Color("#dceaf7"))
	header.add_child(_readable_name)
	_readable_value = Label.new()
	_readable_value.name = "ReadableResourceValue"
	_readable_value.text = "%d/%d" % [
		int(_model.get("available", 0)), int(_model.get("cap", Presenter.ASSET_CAP)),
	]
	_readable_value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_readable_value.tooltip_text = "可用资产 / 上限；黄色锁定槽为已预留资产"
	_readable_value.add_theme_font_size_override("font_size", 16)
	_readable_value.add_theme_color_override("font_color", Color("#f5fbff"))
	header.add_child(_readable_value)
	# The original six pips retain availability, reservation and refresh cues.
	# Compact only the redundant identity icon; restore its 16px original on OFF.
	if identity_icon != null:
		identity_icon.custom_minimum_size = PIP_SIZE
	_readable_rows.add_child(row)
	custom_minimum_size = Vector2((_readable_original["minimum"] as Vector2).x, 0.0)
	update_minimum_size()
	queue_sort()


func _restore_readable_display() -> void:
	if _readable_original.is_empty():
		return
	var row := _readable_original.get("row") as HBoxContainer
	var identity_icon := _readable_original.get("identity_icon") as TextureRect
	if is_instance_valid(row):
		var row_parent := row.get_parent()
		if row_parent != self:
			if row_parent != null:
				row_parent.remove_child(row)
			if is_instance_valid(_readable_rows) and _readable_rows.get_parent() == self:
				remove_child(_readable_rows)
			add_child(row)
		var row_index := mini(int(_readable_original["index"]), get_child_count() - 1)
		if row.get_index() != row_index:
			move_child(row, row_index)
		row.custom_minimum_size = _readable_original["row_minimum"] as Vector2
		row.size_flags_horizontal = int(_readable_original["row_horizontal"])
		row.size_flags_vertical = int(_readable_original["row_vertical"])
		for side in range(4):
			row.set_anchor(side, float((_readable_original["anchors"] as Array)[side]), false, false)
			row.set_offset(side, float((_readable_original["offsets"] as Array)[side]))
		row.visible = bool(_readable_original["row_visible"])
	if is_instance_valid(identity_icon):
		identity_icon.custom_minimum_size = _readable_original["identity_minimum"] as Vector2
	custom_minimum_size = _readable_original["minimum"] as Vector2
	if bool(_readable_original["had_panel_override"]):
		add_theme_stylebox_override("panel", _readable_original["panel_style"] as StyleBox)
	else:
		remove_theme_stylebox_override("panel")
	if is_instance_valid(_readable_rows):
		_readable_rows.queue_free()
	_readable_rows = null
	_readable_name = null
	_readable_value = null
	_readable_original.clear()
	update_minimum_size()
	queue_sort()


func debug_snapshot() -> Dictionary:
	return {
		"schema": "V074AssetPipGroupDebugV1",
		"readability": readable_display_snapshot(),
		"color_id": _color_id,
		"display_name": _display_name,
		"pip_slot_count": (
			_model.get("pip_states", []) as Array
		).size(),
		"available_count": int(_model.get("available", 0)),
		"reserved_count": int(_model.get("reserved", 0)),
		"empty_count": int(_model.get("empty", 0)),
		"projected_refresh_count": int(
			_model.get("projected_refresh", 0)
		),
		"rendered_projected_refresh_pip_count": (
			_rendered_projected_refresh_pip_count
		),
		"focus_enabled": focus_mode == Control.FOCUS_ALL,
		"accessibility_label_present": not str(
			get_meta("accessibility_label", "")
		).is_empty(),
		"rendered_width": size.x,
		"minimum_width": get_combined_minimum_size().x,
		"trailing_blank_width": maxf(
			0.0,
			size.x - get_combined_minimum_size().x
		),
	}


func _build_pip(
	state: String,
	projected_refresh: bool,
	symbol_texture: Texture2D,
	lock_texture: Texture2D,
	accent_color: Color
) -> Control:
	var pip := Control.new()
	pip.name = "Pip_%s%s" % [
		state,
		"_projected_refresh" if projected_refresh else "",
	]
	pip.custom_minimum_size = PIP_SIZE
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip.set_meta("projected_refresh_preview", projected_refresh)

	var background := Panel.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	match state:
		Presenter.PIP_AVAILABLE:
			style.bg_color = Color(
				accent_color.r,
				accent_color.g,
				accent_color.b,
				0.32
			)
			style.border_color = accent_color
		Presenter.PIP_RESERVED:
			style.bg_color = Color(
				accent_color.r,
				accent_color.g,
				accent_color.b,
				0.18
			)
			style.border_color = Color("#f4cd66")
		_:
			style.bg_color = Color(0.05, 0.08, 0.13, 0.72)
			style.border_color = Color(
				accent_color.r,
				accent_color.g,
				accent_color.b,
				0.24
			)
	if projected_refresh:
		style.border_color = Color(0.46, 0.95, 0.86, 0.92)
		style.border_width_bottom = 2
	background.add_theme_stylebox_override("panel", style)
	pip.add_child(background)

	var symbol := TextureRect.new()
	symbol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	symbol.offset_left = 2.0
	symbol.offset_top = 2.0
	symbol.offset_right = -2.0
	symbol.offset_bottom = -2.0
	symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	symbol.texture = symbol_texture
	symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if state == Presenter.PIP_RESERVED:
		symbol.modulate = Color(1.0, 1.0, 1.0, 0.62)
	elif state == Presenter.PIP_EMPTY:
		symbol.modulate = Color(1.0, 1.0, 1.0, 0.12)
	if projected_refresh:
		symbol.modulate = Color(
			1.0,
			1.0,
			1.0,
			0.72 if state == Presenter.PIP_RESERVED else 0.38
		)
	pip.add_child(symbol)

	if state == Presenter.PIP_RESERVED:
		var lock := TextureRect.new()
		lock.name = "ReservationLock"
		lock.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		lock.offset_left = -7.0
		lock.offset_top = -7.0
		lock.offset_right = 0.0
		lock.offset_bottom = 0.0
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.texture = lock_texture
		lock.modulate = Color("#ffe49a")
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_child(lock)
	return pip


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _display_name.is_empty():
		var details := Presenter.tooltip_text(_display_name, _model)
		tooltip_text = details
		set_meta("accessibility_label", details)


func _clear_children() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
