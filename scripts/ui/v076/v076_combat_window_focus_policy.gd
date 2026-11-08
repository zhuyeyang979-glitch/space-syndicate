extends RefCounted

# Presentation-only focus ownership. Read the existing embedded Window; no
# timing lease, input replay, saved state or gameplay command is introduced.
static func focused_popup_owns_selection(record: Dictionary) -> bool:
	if not bool(record.get("popped_out", false)) or bool(record.get("hidden", false)):
		return false
	var popup := record.get("popup_window", null) as Window
	return is_instance_valid(popup) and popup.visible and Window.get_focused_window() == popup
