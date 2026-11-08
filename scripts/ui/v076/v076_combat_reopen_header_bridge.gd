extends Node

# Move the existing public receipt menu out of the scrolling combat panel.
# Its original callbacks, metadata, identity and exact-once animations remain
# owned by the Combat Surface. This bridge issues no gameplay command.
@export var combat_surface_path: NodePath
@export var header_host_path: NodePath

func _ready() -> void:
	var surface := get_node_or_null(combat_surface_path) as Control
	var host := get_node_or_null(header_host_path) as Container
	if not is_instance_valid(surface) or not is_instance_valid(host):
		push_error("Combat reopen header bridge: authored view paths are missing")
		return
	var menu := surface.find_child("ReopenObservatoryWindow", true, false) as MenuButton
	if not is_instance_valid(menu):
		push_error("Combat reopen header bridge: original public receipt menu is missing")
		return
	menu.reparent(host, false)
	menu.custom_minimum_size = Vector2(88.0, 36.0)
	menu.tooltip_text = "重开已关闭的战斗观测窗口；保留原战斗结果，不重新结算"
