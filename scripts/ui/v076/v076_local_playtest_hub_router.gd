extends Control

## Small process router: the original Main scenes and combat candidate keep their own profiles.
## This process owns only presentation and launch tickets, no game or Save state.
const ROUTES: Array[String] = ["standard", "combat_feedback", "economic_save", "warehouse_practice"]
const GUI_SUCCESSOR_ROUTE := "economic_save_gui_successor"
const TITLES: Dictionary = {"standard": "原标准试玩", "economic_save": "可续档商品经济候选", "economic_save_gui_successor": "经济存读续接实验", "warehouse_practice": "错峰仓储练习", "combat_feedback": "战斗反馈候选"}
@onready var _surface: Control = $Surface
var _wrapper_pid: int = -1
var _game_pid: int = -1
var _route: String = ""
var _ticket_path: String = ""
var _sequence: int = 0
var _poll_elapsed: float = 0.0
var _shown_open: bool = false

func _ready() -> void:
	_surface.connect("route_requested", _open_route)
	_surface.connect("close_requested", _close_hub)
	_surface.call("show_hub")
	_fit_hub()
	get_window().size_changed.connect(_fit_hub)

func _fit_hub() -> void:
	# Only this independent menu follows physical window size. Original games
	# keep their unchanged window/scale behaviour.
	if get_window().content_scale_size != get_window().size:
		get_window().content_scale_size = get_window().size

func _open_route(route: String) -> void:
	var successor_enabled := route == GUI_SUCCESSOR_ROUTE \
		and OS.get_environment("V076_HUB_QA_ROUTE") == GUI_SUCCESSOR_ROUTE
	if not _route.is_empty() or (not ROUTES.has(route) and not successor_enabled):
		return
	var evidence: String = OS.get_environment("V076_UNIFIED_HUB_EVIDENCE").replace("\\", "/").trim_suffix("/")
	var evidence_root: String = OS.get_environment("V076_UNIFIED_HUB_EVIDENCE_ROOT").replace("\\", "/").trim_suffix("/")
	var hub_namespace := evidence_root.path_join("unified-playtest/hub")
	var pwsh: String = OS.get_environment("V076_UNIFIED_HUB_PWSH")
	var launcher: String = ProjectSettings.globalize_path("res://tools/launch_unified_playtest.ps1")
	if not evidence_root.is_absolute_path() or evidence_root.simplify_path() != evidence_root \
			or evidence.simplify_path() != evidence or evidence.get_base_dir().to_lower() != hub_namespace.to_lower() \
			or not DirAccess.dir_exists_absolute(evidence) \
			or not pwsh.is_absolute_path() or not FileAccess.file_exists(pwsh) or not FileAccess.file_exists(launcher):
		_surface.call("finish_route_request", "请通过桌面“太空辛迪加·试玩”打开统一选择页；启动路径尚未就绪。")
		return
	_sequence += 1
	_ticket_path = evidence.path_join("route-%04d-%s.json" % [_sequence, route])
	if FileAccess.file_exists(_ticket_path):
		_surface.call("finish_route_request", "启动记录已存在，请重新打开统一选择页后重试。")
		return
	var expected_write: String = OS.get_environment("V076_UNIFIED_HUB_EXPECTED_WRITE_GIB")
	var rendering_driver: String = OS.get_environment("V076_UNIFIED_HUB_RENDERING_DRIVER")
	var synchronous_fallback: String = OS.get_environment("V076_UNIFIED_HUB_SYNCHRONOUS_FALLBACK")
	if not expected_write.is_valid_float() or not is_finite(expected_write.to_float()) \
			or expected_write.to_float() < 0.0 or expected_write.to_float() > 4096.0 \
			or rendering_driver not in ["opengl3", "opengl3_angle"] or synchronous_fallback not in ["0", "1"]:
		_surface.call("finish_route_request", "启动预算或图形配置尚未就绪，请重新打开统一选择页。")
		return
	var arguments: PackedStringArray = ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", launcher,
		"-Route", route, "-GodotPath", OS.get_executable_path(), "-ReturnTicket", _ticket_path, "-WaitForExit",
		"-ExpectedWriteGiB", expected_write, "-RenderingDriver", rendering_driver]
	if synchronous_fallback == "1":
		arguments.append("-SynchronousFallback")
	var validation: String = OS.get_environment("V076_UNIFIED_HUB_VALIDATION_ROOT")
	if not validation.is_empty():
		arguments.append_array(["-ValidationProfilesRoot", validation])
	var mode: String = OS.get_environment("V076_UNIFIED_HUB_WINDOW_MODE")
	if mode == "Hidden":
		arguments.append_array(["-WindowMode", "Hidden"])
	var window_size: String = OS.get_environment("V076_UNIFIED_HUB_WINDOW_SIZE")
	if window_size in ["1280x800", "1600x960"]:
		arguments.append_array(["-WindowSize", window_size])
	_wrapper_pid = OS.create_process(pwsh, arguments, false)
	if _wrapper_pid <= 0:
		_surface.call("finish_route_request", "未能打开试玩。请查看本机启动记录后重试。")
		_wrapper_pid = -1
		return
	_route = route
	_game_pid = -1
	_shown_open = false

func _process(delta: float) -> void:
	if _route.is_empty():
		return
	_poll_elapsed += delta
	if _poll_elapsed < 0.5:
		return
	_poll_elapsed = 0.0
	var ticket: Dictionary = _read_ticket()
	var state: String = str(ticket.get("state", ""))
	if state == "started":
		_game_pid = _ticket_pid(ticket.get("process_id"))
		if not _shown_open:
			_shown_open = true
			_surface.call("set_route_busy_message", "已打开" + str(TITLES.get(_route, "")) + "。在游戏菜单选择“退出游戏”后返回本页。")
			# The main window cannot be hidden. Keep this selector behind the game.
	var wrapper_alive: bool = OS.is_process_running(_wrapper_pid)
	var game_alive: bool = _game_pid > 0 and OS.is_process_running(_game_pid)
	if state == "returned":
		var exit_code: Variant = ticket.get("exit_code")
		var normal_exit: bool = typeof(exit_code) in [TYPE_INT, TYPE_FLOAT] \
			and is_finite(float(exit_code)) and float(exit_code) == 0.0
		var message: String = str(TITLES.get(_route, "试玩")) + "已关闭。可重新选择试玩；未保存的局面不会保留。"
		if not normal_exit:
			message = str(TITLES.get(_route, "试玩")) + "未正常退出，请查看本机启动记录；现可重新选择。"
		_finish_route(message)
		return
	if game_alive:
		# A dead wrapper is not proof that its already-started game ended.
		# Retain the exact owned PID; never close or kill a game process.
		if not wrapper_alive:
			_surface.call("set_route_busy_message", "试玩仍在运行，但启动记录连接已结束。请在游戏菜单退出，等待本页恢复。")
		return
	if state == "failed" or not wrapper_alive:
		var message: String = str(TITLES.get(_route, "试玩")) + "未正常完成启动，请查看本机启动记录；现可重新选择。"
		if _shown_open:
			message = str(TITLES.get(_route, "试玩")) + "进程已结束，但未取得完整退出回执。请查看启动记录；现可重新选择。"
		_finish_route(message)

func _finish_route(message: String) -> void:
	_route = ""
	_wrapper_pid = -1
	_game_pid = -1
	_shown_open = false
	# Keep the existing window visible; Windows handles natural return focus.
	# Never request foreground while the user is working in another application.
	_surface.call("finish_route_request", message)

func _read_ticket() -> Dictionary:
	if not FileAccess.file_exists(_ticket_path):
		return {}
	var file: FileAccess = FileAccess.open(_ticket_path, FileAccess.READ)
	if file == null or file.get_length() > 65536:
		return {}
	var value: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not value is Dictionary:
		return {}
	var ticket: Dictionary = value as Dictionary
	if ticket.get("schema") != "v076.unified_playtest_return.v1" \
			or str(ticket.get("route", "")) != _route \
			or _ticket_pid(ticket.get("launcher_pid")) != _wrapper_pid \
			or str(ticket.get("state", "")) not in ["starting", "started", "returned", "failed"]:
		return {}
	var state: String = str(ticket.get("state", ""))
	if state in ["started", "returned"]:
		var game_pid: int = _ticket_pid(ticket.get("process_id"))
		if game_pid <= 0 or (_game_pid > 0 and game_pid != _game_pid):
			return {}
	return ticket

func _ticket_pid(value: Variant) -> int:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
		return -1
	var number: float = float(value)
	if not is_finite(number) or number < 1.0 or number > 2147483647.0 or number != floorf(number):
		return -1
	return int(number)

func _close_hub() -> void:
	if _route.is_empty():
		get_tree().quit()
