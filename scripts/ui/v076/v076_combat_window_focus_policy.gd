extends RefCounted

# Presentation-only focus ownership. Read the existing embedded Window; no
# timing lease, input replay, saved state or gameplay command is introduced.
static func focused_popup_owns_selection(record: Dictionary) -> bool:
	if not bool(record.get("popped_out", false)) or bool(record.get("hidden", false)):
		return false
	var popup := record.get("popup_window", null) as Window
	return is_instance_valid(popup) and popup.visible and Window.get_focused_window() == popup


static func decorated_frame(popup: Window) -> Rect2:
	var margin := maxi(0, popup.get_theme_constant("resize_margin"))
	var title := maxi(0, popup.get_theme_constant("title_height"))
	return Rect2(Vector2(popup.position), Vector2(popup.size)).grow_individual(margin, title + margin, margin, margin)
