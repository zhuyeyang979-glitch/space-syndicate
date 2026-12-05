extends SceneTree

const STRIP_SCENE := preload("res://scenes/ui/weather/WeatherForecastStrip.tscn")
const PLANET_BOARD_SCENE := preload("res://scenes/ui/PlanetBoard.tscn")
const FORECAST_VIEW_MODEL := preload("res://scripts/viewmodels/weather_forecast_view_model.gd")
const WEATHER_BENCH := preload("res://scripts/tools/weather_presentation_v1_bench.gd")
const WEATHER_CONTROLLER := preload("res://scripts/runtime/weather_runtime_controller.gd")
const WEATHER_PRESENTATION_SERVICE := preload("res://scripts/runtime/weather_presentation_runtime_service.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M15_WEATHER_PLANET_I18N_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _run() -> void:
	var strip := STRIP_SCENE.instantiate() as Control
	root.add_child(strip)
	var board := PLANET_BOARD_SCENE.instantiate() as Control
	root.add_child(board)
	var controller := WEATHER_CONTROLLER.new()
	root.add_child(controller)
	var service := WEATHER_PRESENTATION_SERVICE.new()
	root.add_child(service)
	service.configure(controller)
	await process_frame

	var defs := service.definitions_public_projection()
	var vm := FORECAST_VIEW_MODEL.new()

	# 1. Clear state EN
	TranslationServer.set_locale("en")
	await process_frame
	var title_lbl := strip.find_child("WeatherTitle", true, false) as Label
	var detail_lbl := strip.find_child("WeatherDetail", true, false) as Label
	var exploit_lbl := strip.find_child("ExploitationLabel", true, false) as Label
	var counter_lbl := strip.find_child("CounterplayLabel", true, false) as Label
	var phase_lbl := strip.find_child("PhaseLabel", true, false) as Label
	var eff1 := strip.find_child("EffectOne", true, false) as Label
	var eff2 := strip.find_child("EffectTwo", true, false) as Label
	var eff3 := strip.find_child("EffectThree", true, false) as Label

	_expect(title_lbl != null and not _has_cjk(title_lbl.text) and title_lbl.text == "Clear Weather", "EN clear WeatherTitle='%s'" % (title_lbl.text if title_lbl else ""))
	_expect(detail_lbl != null and not _has_cjk(detail_lbl.text), "EN clear WeatherDetail='%s'" % (detail_lbl.text if detail_lbl else ""))
	_expect(exploit_lbl != null and not _has_cjk(exploit_lbl.text), "EN clear ExploitationLabel='%s'" % (exploit_lbl.text if exploit_lbl else ""))
	_expect(counter_lbl != null and not _has_cjk(counter_lbl.text), "EN clear CounterplayLabel='%s'" % (counter_lbl.text if counter_lbl else ""))

	# 2. All 6 real runtime weather definitions in EN
	var runtime_defs: Array = defs.get("definitions", []) as Array
	_expect(runtime_defs.size() == 6, "All 6 weather definitions present in runtime projection")
	for idx in range(runtime_defs.size()):
		var d: Dictionary = runtime_defs[idx] as Dictionary
		var def_id := str(d.get("definition_id", ""))
		var snap := {
			"schema_version": 2,
			"world_effective_us": 120_000_000,
			"sequence": idx + 1,
			"next_generation_world_us": 300_000_000,
			"new_forecasts_allowed": true,
			"events": [{
				"id": idx + 1,
				"definition_id": def_id,
				"type": def_id,
				"label": str(d.get("label", "")),
				"color": str(d.get("accent_hex", "#93C5FD")),
				"region_indices": [idx],
				"districts": [idx],
				"phase": "active",
				"source_type": "natural",
				"created_world_us": 60_000_000,
				"boundary_world_us": 165_000_000,
				"forecast_remaining_seconds": 0.0,
				"active_remaining_seconds": 45.0,
				"fade_remaining_seconds": 0.0,
				"intensity": 1.0,
			}],
		}
		var model := vm.compose_from_runtime(snap, defs)
		_expect(not model.is_empty() and bool(strip.call("set_view_model", model)), "Apply runtime weather %s" % def_id)
		await process_frame
		for pair in [["title", title_lbl.text], ["detail", detail_lbl.text], ["phase", phase_lbl.text], ["e1", eff1.text], ["e2", eff2.text], ["e3", eff3.text], ["exploit", exploit_lbl.text], ["counter", counter_lbl.text]]:
			_expect(not str(pair[1]).is_empty() and not _has_cjk(str(pair[1])), "EN %s %s localized: '%s'" % [def_id, str(pair[0]), str(pair[1])])
		var reg_buttons := strip.find_child("RegionButtons", true, false) as Container
		if reg_buttons != null and reg_buttons.get_child_count() > 0:
			var btn := reg_buttons.get_child(0) as Button
			_expect(not _has_cjk(btn.text) and not _has_cjk(btn.tooltip_text), "EN %s region btn localized: '%s' tip='%s'" % [def_id, btn.text, btn.tooltip_text])

	# 3. Live locale switch back to ZH preserves "另有1个天气" for multi-event forecast
	var full_model := vm.compose(WEATHER_BENCH.fixture_source("full"))
	strip.call("set_view_model", full_model)
	await process_frame
	_expect(detail_lbl.text.contains("+1 more") and not _has_cjk(detail_lbl.text), "EN multi-weather detail shows '+1 more': '%s'" % detail_lbl.text)
	TranslationServer.set_locale("zh_Hans")
	await process_frame
	_expect(detail_lbl.text.contains("另有1个天气"), "ZH live switch preserves '另有1个天气': '%s'" % detail_lbl.text)

	# 4. PlanetBoard flow compass & side rails in EN
	TranslationServer.set_locale("en")
	await process_frame
	board.call("_set_flow_compass", {})
	var compass_title := board.find_child("PlaytestFlowCompassTitle", true, false) as Label
	var compass_next := board.find_child("PlaytestFlowCompassNextLabel", true, false) as Label
	_expect(compass_title != null and not _has_cjk(compass_title.text), "EN PlanetBoard compass title='%s'" % (compass_title.text if compass_title else ""))
	_expect(compass_next != null and not _has_cjk(compass_next.text), "EN PlanetBoard compass next='%s'" % (compass_next.text if compass_next else ""))

	# 5. Live table fast-forward & synthesis translation sanity
	for key in ["快进到决策", "快进中…", "免费商品合成 · 选择组合", "普通手牌合成 · 选择组合", "预览所选组合", "手牌已合成", "已撤回提交，卡牌返回手牌"]:
		var tr_en := TranslationServer.translate(key)
		_expect(not tr_en.is_empty() and not _has_cjk(tr_en), "EN live table string '%s' -> '%s'" % [key, tr_en])

	service.queue_free()
	controller.queue_free()
	board.queue_free()
	strip.queue_free()
	for _i in range(3):
		await process_frame

	print("V076_WEATHER_PLANET_LIVE_BILINGUAL|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
