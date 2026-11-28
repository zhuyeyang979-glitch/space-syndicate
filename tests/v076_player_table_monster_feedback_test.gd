extends SceneTree

const Bench := preload("res://scripts/tools/v075/v075_monster_autonomy_trample_bench.gd")
const Stage := preload("res://scenes/ui/v076/V076CombatAttackStage.tscn")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const Consumer := preload("res://scripts/v075/presentation/v075_combat_presentation_consumer.gd")

var output: String
var read_frames: bool
var failures: Array[String] = []
var rows := {}
var timings: Array[int] = []

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures.append(reason)

func _rule_case(profile: String) -> Dictionary:
	var fixture := Bench._movement_fixture(profile, "region.d", 1)
	var balance := Bench._balance()
	var result := Bench._resolve_fixture(fixture, balance)
	var movement: Dictionary = fixture.movement
	var totals := {}
	for segment: Dictionary in movement.region_path_segments:
		var region: String = segment.region_id
		totals[region] = int(totals.get(region, 0)) + int(segment.distance_milli_arc)
	check(result.accepted and totals.size() >= 2, profile + ": expected accepted multi-region movement")
	var ground := profile == "ground_trample"
	var checked := []
	for row: Dictionary in result.region_receipts:
		var region: String = row.region_id
		var distance := int(totals.get(region, -1))
		@warning_ignore("integer_division")
		var budget := mini(12, 2 * maxi(1, distance / 100))
		var amount := 0
		for intent: Dictionary in result.facility_damage_intents:
			if intent.combat_receipt_id in row.facility_damage_intent_receipt_ids:
				amount += int(intent.damage_amount)
		check(distance == row.distance_milli_arc and budget == row.region_damage_budget and amount == row.allocated_damage, profile + ": distance or allocation mismatch " + region)
		checked.append({"region":region,"receipt":row.trample_region_receipt_id,"distance_milli_arc":distance,"expected_budget":budget,"allocated":amount})
	check((checked.size() == totals.size() and not result.facility_damage_intents.is_empty()) if ground else (checked.is_empty() and result.facility_damage_intents.is_empty()), profile + ": wrong number of affected regions")
	return {"movement_id":movement.movement_id,"segments":movement.region_path_segments,"region_receipts":checked,"damage_intents":result.facility_damage_intents}

func _stage_case(label: String, amount: int, skip: bool, reduced: bool) -> void:
	var source := "fixture.table." + label
	var raw := {"event_kind":"monster_basic_attack","combat_receipt_id":source,"target_region_id":"region.01","source_rank":1,"damage_amount":amount,"hp_before":12,"hp_after":12-amount,"max_hp":12}
	var sealed := Identity.build_public(source, Identity.source_fingerprint(source, raw), 1, "monster_basic_attack", 0, "v0.7.5", "session.table.fixture", raw)
	var consumer := Consumer.new()
	root.add_child(consumer)
	var applied := consumer.consume_receipt(sealed)
	var duplicate := consumer.consume_receipt(sealed)
	check(applied.applied and not duplicate.applied and duplicate.reason_code == "combat_presentation_receipt_duplicate", label + ": duplicate or first receipt wrong")
	if not applied.applied:
		consumer.queue_free()
		return
	var cue: Dictionary = applied.cue
	var payload: Dictionary = cue.public_payload.duplicate(true)
	payload.presentation_receipt_id = cue.presentation_receipt_id
	var immutable := Identity.canonical_sha256(payload)
	var map_screen := V075SampleGameScreen.new()
	var effects := []
	var callouts := []
	map_screen._append_combat_cue_layers(cue, {"region.01":Vector2(90, 120)}, [], effects, callouts)
	check(effects.size() == int(amount > 0) and callouts.size() == 1, label + ": incorrect map impact count")
	if not callouts.is_empty():
		var result_label := map_screen.tr("未造成伤害") if amount == 0 else map_screen.tr("基础攻击 · %d 伤害", &"player_table") % amount
		check(callouts[0].detail == result_label and callouts[0].region_id == "region.01", label + ": incorrect map outcome")
	map_screen.free()
	var stage := Stage.instantiate() as V076CombatAttackStage
	root.add_child(stage)
	stage.play("monster_basic_attack", payload, 980, reduced)
	var seen := {}
	var images := {}
	var last := Time.get_ticks_usec()
	var end := last + 5000000
	while Time.get_ticks_usec() < end:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		timings.append(now - last)
		last = now
		var snap := stage.presentation_snapshot()
		var samples: Array = snap.phase_samples
		if not samples.is_empty():
			var phase := str(samples.back().phase)
			if not seen.has(phase):
				var damage := stage.get_node("%DamageNumber") as Label
				var caption := stage.get_node("%Phase") as Label
				seen[phase] = {"caption":caption.text,"damage_shown":damage.visible,"damage_text":damage.text,"impact":samples.back().impact_strength}
				if read_frames:
					var path := output.path_join(label + "-" + phase + ".png")
					var picture := root.get_texture().get_image()
					check(picture != null and picture.save_png(path) == OK, label + ": frame capture failed")
					images[phase] = {"path":path,"sha256":FileAccess.get_sha256(path)}
				if phase == "impact" and amount == 0:
					check(not damage.visible and float(samples.back().impact_strength) == 0.0 and caption.text != stage.tr("命中"), "zero damage displayed as a hit")
				if phase == "impact" and amount > 0:
					check(damage.visible and damage.text == "−" + str(amount), label + ": wrong visible damage")
			if skip and not snap.finished:
				check(stage.finish_now("harness_skip") and not stage.finish_now("harness_skip_repeat"), label + ": skip not single completion")
		if snap.finished:
			break
	var final := stage.presentation_snapshot()
	check(final.receipt_id == cue.presentation_receipt_id, label + ": stage receipt mismatch")
	check(final.finished and final.hp_transition.get("after",-1) == raw.hp_after and final.hp_transition.get("before",-1) == raw.hp_before, label + ": HP endpoint mismatch")
	check(immutable == Identity.canonical_sha256(payload), label + ": public input mutated")
	if not skip:
		for phase in ["windup","attack","impact","state","settled"]:
			check(seen.has(phase), label + ": missing visible phase " + phase)
	rows[label] = {"receipt":cue.presentation_receipt_id,"before":raw.hp_before,"after":raw.hp_after,"damage":amount,"hp_display":final.hp_transition,"phases":seen,"frames":images,"deduplicated":not duplicate.applied,"skip":skip,"reduced":reduced}
	stage.queue_free()
	consumer.queue_free()
	await process_frame

func _movement_map_case(profile: String) -> void:
	var fixture := Bench._movement_fixture(profile, "region.d", 1)
	var movement: Dictionary = fixture.movement
	var source: String = movement.movement_id
	var raw := {"event_kind":"monster_moved","combat_receipt_id":source,"movement_id":source,"movement_profile":profile,"ordered_region_path":movement.ordered_region_path,"start_region_id":movement.start_region_id,"destination_region_id":movement.destination_region_id}
	var sealed := Identity.build_public(source, Identity.source_fingerprint(source, raw), 1, "monster_moved", 0, "v0.7.5", "session.table.movement.fixture", raw)
	var consumer := Consumer.new()
	var applied := consumer.consume_receipt(sealed)
	check(applied.applied, profile + ": movement receipt rejected")
	var screen := V075SampleGameScreen.new()
	var centers := {"region.a":Vector2(50,80),"region.b":Vector2(140,110),"region.d":Vector2(220,70)}
	var trails := []
	var effects := []
	var notes := []
	if applied.applied:
		screen._append_combat_cue_layers(applied.cue, centers, trails, effects, notes)
		check(effects.is_empty() and notes.size() == 1, profile + ": movement alone caused impact or lost its record")
		var path: Array = movement.ordered_region_path
		check(trails.size() == (0 if profile == "teleport_no_trample" else path.size() - 1), profile + ": wrong route length")
		for i in range(trails.size()):
			check(trails[i].source_region_id == path[i] and trails[i].target_region_id == path[i + 1], profile + ": wrong route order")
			check(trails[i].style == ("monster_flight" if profile == "flying_no_trample" else "monster"), profile + ": wrong route style")
		var broken := []
		centers.erase("region.b")
		screen._append_combat_cue_layers(applied.cue, centers, broken, [], [])
		check(broken.is_empty(), profile + ": shortcut invented through missing projection")
		rows["map_" + profile] = {"receipt":applied.cue.presentation_receipt_id,"trails":trails,"details":notes}
	consumer.free()
	screen.free()


func _map_contract(with_facilities: bool) -> void:
	var fixture := Bench._movement_fixture("ground_trample", "region.d", 1)
	var trample: Dictionary
	if with_facilities:
		trample = Bench._resolve_fixture(fixture, Bench._balance())
	else:
		trample = V075MonsterTrampleCore.resolve_movement(fixture.movement, fixture.monster, [], Bench._balance())
	var screen := V075SampleGameScreen.new()
	var consumer := Consumer.new()
	var centers := {"region.a":Vector2(50,80),"region.b":Vector2(140,110),"region.d":Vector2(220,70)}
	var details := []
	for row: Dictionary in trample.region_receipts:
		var source: String = row.trample_region_receipt_id
		var raw := {"combat_receipt_id":source,"event_kind":"monster_trample_resolved","region_id":row.region_id,"distance_milli_arc":row.distance_milli_arc,"allocated_damage":row.allocated_damage,"region_damage_budget":row.region_damage_budget}
		var sealed := Identity.build_public(source, Identity.source_fingerprint(source, raw), details.size()+1, raw.event_kind, 0, "v0.7.5", "session.table.map.fixture", raw)
		var res := consumer.consume_receipt(sealed)
		check(res.applied, "public map case rejected " + source)
		if not res.applied:
			continue
		var effects := []
		var callouts := []
		screen._append_combat_cue_layers(res.cue, centers, [], effects, callouts)
		var amount := int(row.allocated_damage)
		var hits := 0
		for event: Dictionary in effects:
			check(event.region_id == row.region_id and event.position == centers[row.region_id], "feedback on wrong region " + source)
			if event.kind == "impact":
				hits += 1
				check(event.label == screen.tr("践踏 · %d 伤害", &"player_table") % amount, "wrong allocated damage " + source)
		check(hits == int(amount > 0), "unexpected impact count " + source)
		check(callouts.size() == 1, "expected one public movement record " + source)
		if callouts.size() == 1:
			var expected := screen.tr("未造成伤害") if amount == 0 else screen.tr("践踏 · %d 伤害", &"player_table") % amount
			check(str(callouts[0].detail).contains(expected) and callouts[0].region_id == row.region_id, "actual result absent from region record " + source)
		var off_map_effects := []
		var off_map_history := []
		screen._append_combat_cue_layers(res.cue, {}, [], off_map_effects, off_map_history)
		check(off_map_effects.is_empty() and off_map_history.size() == 1 and off_map_history[0].region_id == row.region_id, "missing projection must retain history without inventing a position " + source)
		details.append({"event_id":res.cue.presentation_receipt_id,"region":row.region_id,"authoritative_budget":row.region_damage_budget,"authoritative_allocated":amount,"map_effects":effects,"map_callouts":callouts})
	check(details.size() == 3, "expected three public regions")
	rows["map_occupied_regions" if with_facilities else "map_empty_regions"] = details
	consumer.free()
	screen.free()


func _battle_window_copy_case() -> void:
	var previous := TranslationServer.get_locale()
	var surface := V075CombatPlayerSurface.new()
	for language: String in ["en", "zh_Hans"]:
		TranslationServer.set_locale(language)
		var actual := {}
		for amount: int in [0, 2]:
			var facts := {"region_id":"region.012", "region_damage_budget":5, "allocated_damage":amount}
			var summary := surface._cue_summary("monster_trample_resolved", facts)
			var expected := ("No damage" if language == "en" else "未造成伤害") if amount == 0 else ("Trample · 2 damage" if language == "en" else "践踏 · 2 伤害")
			check(summary.contains(expected) and not summary.contains("5"), language + " trample amount " + str(amount) + ": " + summary)
			actual[str(amount)] = summary
		var unknown := surface._cue_summary("monster_trample_resolved", {"region_damage_budget":5, "region_id":"region.012"})
		check(not unknown.contains("5") and not unknown.contains("0"), language + " undisclosed damage: " + unknown)
		var melee := surface._cue_summary("monster_basic_attack", {"damage_amount":2})
		var army := surface._cue_summary("military_monster_assault", {"allocated_damage":3, "damage_amount":3})
		var region := surface._combat_observatory_public_target({}, {"target_region_label":"Region 13"})
		if language == "en":
			check(melee == "Basic attack · 2 damage" and army == "Monster assault · 3 damage" and region == "Target · Region 13", "English public window: " + melee + " / " + army + " / " + region)
		var expected_name := "Region 13" if language == "en" else "区域 13"
		var expected_target_line := ("Target · " if language == "en" else "公开目标 · ") + expected_name
		for published_name: String in ["Region 13", "区域 13", "North Reach", "Region 13 Annex"]:
			var numeric := published_name in ["Region 13", "区域 13"]
			var projection := {"target_region_label":published_name}
			var stage_target := surface._combat_attack_stage_payload("military_region_assault", {}, projection)
			var target_line := surface._combat_observatory_public_target({}, projection)
			check(stage_target.get("target_display_label") == (expected_name if numeric else published_name), language + " defender caption " + published_name)
			if numeric:
				check(target_line == expected_target_line, language + " history caption " + published_name)
		var district := preload("res://scenes/ui/map/PlanetDistrictNode.tscn").instantiate() as SpaceSyndicatePlanetDistrictNode
		root.add_child(district)
		var tile := {"index":0,"selected":true,"terrain":"ocean","name":"North Reach","sunlit":false,"region_integrity_status":"known","facility_efficiency_multiplier":0.5,"products":["暗面｜实际 ×0.50"]}
		district.configure(tile)
		check(district.product_label.text == ("Shaded · Output ×0.50" if language == "en" else "暗面｜实际 ×0.50"), language + " known region output")
		var face := district.product_label.get_theme_font("font")
		var width := face.get_string_size(district.product_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, district.product_label.get_theme_font_size("font_size")).x
		check(width + district.get_theme_stylebox("panel").get_minimum_size().x <= district.custom_minimum_size.x, language + " selected district clips output")
		# The live table also forwards previously published strings when the view rotates.
		# Their original light and number must survive changes to presentation fields.
		tile.merge({"sunlit":true, "facility_efficiency_multiplier":1.0}, true)
		district.configure(tile)
		check(district.product_label.text == ("Shaded · Output ×0.50" if language == "en" else "暗面｜实际 ×0.50"), language + " published light and output survive view refresh")
		tile["products"] = ["日照｜实际 ×0.50 / Cobalt"]
		district.configure(tile)
		check(district.product_label.text == "日照｜实际 ×0.50 / Cobalt", language + " custom text with a numbered prefix")
		tile.merge({"sunlit":true, "region_integrity_status":"unknown", "products":["日照｜待同步"]}, true)
		district.configure(tile)
		check(district.product_label.text == ("Sunlit · Updating" if language == "en" else "日照｜待同步"), language + " unknown region output")
		tile["products"] = ["Cobalt"]
		district.configure(tile)
		check(district.product_label.text == "Cobalt", language + " custom region products")
		district.free()
		if language == "en":
			check(surface.tr("本轮行动或玩家已变化，请重新选择目标", &"target_rail") == "The turn changed. Choose a target again.", "English expired target instruction")
		actual.merge({"unknown":unknown, "melee":melee, "army":army, "target":region})
		rows["battle_window_" + language] = actual
		for kind: String in ["military_monster_assault", "military_region_assault"]:
			var kind_region := kind == "military_region_assault"
			var dealt := 5 if kind_region else 3
			var public_facts := {"status":"withdrawn", "outcome":"resolved", "target_kind":"region" if kind_region else "monster", "allocated_damage":dealt, "damage_amount":dealt}
			var stage := Stage.instantiate() as V076CombatAttackStage
			root.add_child(stage)
			stage.play(kind, public_facts, 800)
			stage._show_impact()
			var name_rect := (stage.get_node("%TargetName") as Label).get_global_rect()
			var number_rect := (stage.get_node("%DamageNumber") as Label).get_global_rect()
			check(not name_rect.intersects(number_rect), language + " " + kind + ": damage obscures defender name")
			stage.finish_now()
			var actor: String = (stage.get_node("%SourceState") as Label).text
			var target: String = (stage.get_node("%TargetState") as Label).text
			var expected_target := ("Total damage 5" if kind_region else "Damage 3") if language == "en" else ("总伤害 5" if kind_region else "伤害 3")
			var expected_actor := "Withdrawn" if language == "en" else "已撤回"
			var summary := surface._cue_summary(kind, public_facts)
			if kind_region:
				var expected_summary := "Region assault · 5 total damage" if language == "en" else "地区突击 · 共 5 伤害"
				check(summary == expected_summary, language + " artillery summary: " + summary)
			check(actor == expected_actor and target == expected_target, language + " " + kind + " actor/target: " + actor + " / " + target)
			rows[language + "_" + kind] = {"source":actor, "target":target, "public_amount":dealt, "public_mission_status":"withdrawn", "summary":summary}
			stage.free()
	TranslationServer.set_locale(previous)
	surface.free()


func _run() -> void:
	output = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/")
	read_frames = OS.get_environment("V076_COMBAT_NO_FRAME_READBACK") != "1"
	if not output.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or DirAccess.make_dir_recursive_absolute(output) != OK or FileAccess.file_exists(output.path_join("result.json")) or DisplayServer.get_name() == "headless":
		printerr("Needs a fresh E: evidence directory and a windowed renderer")
		quit(2)
		return
	root.size = Vector2i(800, 480)
	_battle_window_copy_case()
	for profile in ["ground_trample","flying_no_trample","teleport_no_trample"]:
		rows[profile] = _rule_case(profile)
		_movement_map_case(profile)
	for name in ["ground_trample","flying_no_trample","trample_exact_once","trample_distance_scaling"]:
		var stock := Bench.run_case(name)
		rows["bench_" + name] = stock
		check(stock.passed, "stock bench " + name)
	_map_contract(false)
	_map_contract(true)
	await _stage_case("hit", 3, false, false)
	await _stage_case("zero", 0, false, false)
	await _stage_case("skip", 3, true, true)
	var file := FileAccess.open(output.path_join("result.json"), FileAccess.WRITE)
	if file == null:
		quit(2)
		return
	file.store_string(JSON.stringify({"evidence_type":"rules fixture + rendered production stage fixture","readback":read_frames,"pid":OS.get_process_id(),"frame_intervals_usec":timings,"cases":rows,"failures":failures,"normal_windows_game":"separate evidence"}, "\t"))
	file.close()
	print("MONSTER_TABLE_HARNESS|status=%s|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
