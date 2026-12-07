extends Control
class_name V076CombatAttackStage

## A receipt-driven, presentation-only battle stage. No rule owner, RNG or
## command port is referenced here. Missing HP stays unknown rather than being
## inferred from a damage amount. The caller retains receipt/queue ownership.

signal embedded_wheel(event: InputEventMouseButton, origin: Window)

const ART_ZOOM_STEP := 0.20
const ART_ZOOM_MIN := 0.60
const ART_ZOOM_MAX := 2.00
var _art_zoom := 1.0

const CATALOG := preload(
	"res://resources/presentation/alpha01_card_illustration_catalog.tres"
)
const CARD_REGISTRY := preload(
	"res://scripts/v075/cards/v075_card_definition_registry.gd"
)
const COMBAT_CATALOG := preload(
	"res://scripts/v075/combat/v075_combat_catalog.gd"
)
const COLOR_FAMILIES := {
	"life": "spore_tide_emperor",
	"energy": "meteor_sentinel",
	"industry": "sand_armor_rover",
	"technology": "blue_edge_knight",
	"commerce": "prism_blade_colossus",
	"shipping": "mirror_hunter",
}
const FAMILY_COLORS := {
	"spore_tide_emperor": "life",
	"meteor_sentinel": "energy",
	"sand_armor_rover": "industry",
	"blue_edge_knight": "technology",
	"prism_blade_colossus": "commerce",
	"mirror_hunter": "shipping",
}
const EFFECT_LABELS := {
	"combat.effect.single_facility_damage": "光束突击",
	"combat.effect.single_monster_damage": "光束突击",
	"combat.effect.region_facility_damage_budget": "区域冲击",
	"combat.effect.current_region_facility_damage_budget": "践踏横扫",
	"combat.effect.self_armor_gain": "护甲增幅",
	"combat.effect.self_heal": "生命恢复",
}
const NON_ATTACK_EVENTS := [
	"monster_deployed", "monster_replaced", "monster_refreshed",
	"monster_upgraded", "monster_moved", "military_withdrawn",
	"monster_withdrawn", "monster_skill_cooldown_started", "monster_skill_ready",
]

@onready var _arena: Control = %Arena
@onready var _source_actor: Control = %SourceActor
@onready var _target_actor: Control = %TargetActor
@onready var _source_image: TextureRect = %SourceImage
@onready var _target_image: TextureRect = %TargetImage
@onready var _source_name: Label = %SourceName
@onready var _target_name: Label = %TargetName
@onready var _source_state: Label = %SourceState
@onready var _target_state: Label = %TargetState
@onready var _source_hp: ProgressBar = %SourceHp
@onready var _target_hp: ProgressBar = %TargetHp
@onready var _skill: Label = %Skill
@onready var _phase_label: Label = %Phase
@onready var _outcome: Label = %Outcome
@onready var _damage: Label = %DamageNumber
@onready var _effects: Control = %Effects

var _cue: Dictionary = {}
var _payload: Dictionary = {}
var _source_facts: Dictionary = {}
var _target_facts: Dictionary = {}
var _event_kind := ""
var _receipt_id := ""
var _tween: Tween
var _finished := false
var _outcome_template := ""
var _outcome_values: Array = []
var _phase_text_key := ""
var _playing := false
var _reduced_motion := false
var _is_support := false
var _is_fizzle := false
var _no_damage := false
var _is_non_attack := false
var _impact_only := false
var _duration_ms := 0
var _source_home := Vector2.ZERO
var _target_home := Vector2.ZERO
var _windup := 0.0
var _beam := 0.0
var _impact := 0.0
var _flash := 0.0
var _accent := Color("#68dbe9")
var _phase_samples: Array[Dictionary] = []
var _hp_transition: Dictionary = {}
var _public_monsters_by_id: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena.mouse_filter = Control.MOUSE_FILTER_PASS
	_arena.gui_input.connect(_on_arena_gui_input)
	_effects.draw.connect(_draw_effects)
	_arena.resized.connect(_layout_actors)
	_layout_actors()


func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	var origin := get_window()
	if origin.is_embedded() and origin.has_meta(&"combat_observatory_receipt"):
		embedded_wheel.emit(mouse, origin)


func _on_arena_gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_artwork(mouse)
		_arena.accept_event()


func zoom_artwork(mouse: InputEventMouseButton) -> void:
	var amount := mouse.factor if mouse.factor > 0.0 else 1.0
	var direction := 1.0 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
	_art_zoom = clampf(_art_zoom + direction * amount * ART_ZOOM_STEP, ART_ZOOM_MIN, ART_ZOOM_MAX)
	for image: TextureRect in [_source_image, _target_image]:
		(image.material as ShaderMaterial).set_shader_parameter(&"art_zoom", _art_zoom)


func configure_public_monsters(public_monsters: Array) -> void:
	# Freeze only visible facts at receipt delivery. Never retain owner/private
	# facts or look back into the live rule owner while an animation is playing.
	_public_monsters_by_id.clear()
	for value in public_monsters:
		if not (value is Dictionary):
			continue
		var row := {}
		for key in [
			"source_instance_id", "monster_family_id", "display_name",
			"preferred_industry_color", "rank", "hp", "max_hp", "armor", "status", "region_id",
		]:
			if (value as Dictionary).has(key):
				row[key] = (value as Dictionary).get(key)
		var source_id := str(row.get("source_instance_id", ""))
		if not source_id.is_empty():
			_public_monsters_by_id[source_id] = row


func play(
	event_kind: String,
	public_payload: Dictionary,
	duration_ms: int = 1500,
	reduced_motion: bool = false
) -> Tween:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_payload = public_payload.duplicate(true)
	_event_kind = event_kind
	_receipt_id = str(public_payload.get("presentation_receipt_id", public_payload.get("receipt_id", "")))
	_reduced_motion = reduced_motion
	_finished = false
	_playing = true
	_phase_samples.clear()
	_windup = 0.0
	_beam = 0.0
	_impact = 0.0
	_flash = 0.0
	_source_actor.scale = Vector2.ONE
	_target_actor.scale = Vector2.ONE
	_target_actor.rotation = 0.0
	_source_image.modulate = Color.WHITE
	_target_image.modulate = Color.WHITE
	_damage.visible = false
	_outcome_template = ""
	_outcome_values.clear()
	_outcome.text = ""
	_is_support = str(_payload.get("public_effect_id", "")) in [
		"combat.effect.self_heal", "combat.effect.self_armor_gain"
	]
	_is_fizzle = str(_payload.get("outcome", "")) == "fizzled"
	_is_non_attack = _event_kind in NON_ATTACK_EVENTS
	_no_damage = not _is_support and not _is_non_attack and _public_amount() == 0
	_impact_only = _event_kind in ["monster_damaged", "monster_downed", "monster_destroyed", "armor_absorbed", "facility_combat_damaged"]
	_accent = Color("#84e5ae") if _is_support else Color("#68dbe9")
	_configure_combatants()
	_layout_actors()
	_skill.text = _skill_label()
	var duration := maxf(0.8, float(duration_ms) / 1000.0)
	if _reduced_motion:
		duration = clampf(duration, 0.4, 0.7)
	_duration_ms = roundi(duration * 1000.0)
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_set_phase.bind("蓄力", "windup"))
	_tween.tween_method(_set_windup, 0.0, 1.0, duration * 0.22)
	if not _reduced_motion:
		_tween.parallel().tween_property(
			_source_actor, "scale", Vector2(1.08, 1.08), duration * 0.22
		)
	_tween.tween_callback(_set_phase.bind("施放", "attack"))
	_tween.tween_method(_set_beam, 0.0, 1.0, duration * 0.24)
	if not _reduced_motion and not _is_non_attack and not _is_support and not _impact_only:
		var advance := 6.0 if _event_kind.begins_with("military_") else 18.0
		_tween.parallel().tween_property(
			_source_actor, "position", _source_home + Vector2(advance, -3.0),
			duration * 0.24
		)
	_tween.tween_callback(_show_impact)
	_tween.tween_method(_set_impact, 1.0, 0.0, duration * 0.17)
	_tween.parallel().tween_method(_set_flash, 0.55, 0.0, duration * 0.17)
	if not _reduced_motion and not _is_support and not _is_non_attack and not _is_fizzle and not _no_damage:
		_tween.parallel().tween_property(
			_target_actor, "position", _target_home + Vector2(12.0, 2.0),
			duration * 0.17
		)
	if not _hp_transition.is_empty():
		_tween.parallel().tween_property(
			_target_hp, "value", float(_hp_transition.get("after", 0)),
			duration * 0.17
		)
	_tween.tween_callback(_show_state)
	_tween.tween_property(_source_actor, "position", _source_home, duration * 0.17)
	_tween.parallel().tween_property(_source_actor, "scale", Vector2.ONE, duration * 0.17)
	_tween.parallel().tween_property(_target_actor, "position", _target_home, duration * 0.17)
	_tween.parallel().tween_method(_set_beam, 1.0, 0.0, duration * 0.17)
	_tween.tween_callback(_settle_visuals)
	_tween.tween_interval(duration * 0.20)
	_tween.tween_callback(_complete.bind("tween_completed"))
	return _tween


func finish_now(reason: String = "skip_to_end") -> bool:
	if _finished or not _playing:
		return false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_show_state()
	_settle_visuals()
	_complete(reason)
	return true


func presentation_snapshot() -> Dictionary:
	return {
		"schema": "V076CombatAttackStageEvidenceV1",
		"receipt_id": _receipt_id,
		"event_kind": _event_kind,
		"visual_motion_mode": "combatant_cast_beam_hit_state",
		"duration_ms": _duration_ms,
		"presentation_only": true,
		"public_only": true,
		"gameplay_mutation_count": 0,
		"rng_draw_delta": 0,
		"hp_transition_authoritative": not _hp_transition.is_empty(),
		"hp_transition": _hp_transition.duplicate(true),
		"source_art_path": str(_source_image.get_meta("art_path", "")),
		"target_art_path": str(_target_image.get_meta("art_path", "")),
		"source_label": _source_name.text,
		"target_label": _target_name.text,
		"outcome_label": _outcome.text,
		"phase_samples": _phase_samples.duplicate(true),
		"finished": _finished,
	}


func visual_snapshot() -> Dictionary:
	return presentation_snapshot()


func _configure_combatants() -> void:
	_source_facts = _public_facts("source_monster")
	_target_facts = _public_facts("target_monster")
	if _source_facts.is_empty():
		_source_facts = (_public_monsters_by_id.get(
			str(_payload.get("source_instance_id", "")), {}
		) as Dictionary).duplicate(true)
	if _target_facts.is_empty():
		_target_facts = (_public_monsters_by_id.get(
			str(_payload.get("target_monster_source_instance_id", "")), {}
		) as Dictionary).duplicate(true)
	if _source_facts.is_empty():
		_source_facts = _payload.duplicate(true)
	if _event_kind in ["monster_damaged", "monster_downed", "monster_destroyed", "armor_absorbed"]:
		if _target_facts.is_empty():
			_target_facts = _source_facts.duplicate(true)
		_source_facts = {}
	if _is_support and _target_facts.is_empty():
		_target_facts = _source_facts.duplicate(true)
	var military := _event_kind.begins_with("military_")
	_source_name.text = _public_name(_source_facts, "军队" if military else "怪兽")
	if _source_facts.is_empty():
		_source_name.text = "来袭攻击"
	_target_name.text = _target_label()
	_assign_art(_source_image, _source_facts, military)
	_assign_art(_target_image, _target_facts, false)
	_configure_hp(_source_hp, _source_state, _source_facts, false)
	_configure_hp(_target_hp, _target_state, _target_facts, true)
	_hp_transition = {}
	if _valid_hp_transition():
		_hp_transition = {
			"before": int(_payload.get("hp_before")),
			"after": int(_payload.get("hp_after")),
			"max_hp": int(_payload.get("max_hp")),
		}
		_target_hp.visible = true
		_target_hp.max_value = float(_hp_transition.get("max_hp"))
		_target_hp.value = float(_hp_transition.get("before"))
		_target_state.text = "HP %d/%d" % [
			int(_hp_transition.get("before")), int(_hp_transition.get("max_hp"))
		]


func _public_facts(field_name: String) -> Dictionary:
	var value: Variant = _payload.get(field_name, {})
	if not (value is Dictionary):
		return {}
	var result := {}
	for key in [
		"source_instance_id", "monster_family_id", "display_name", "source_public_name",
		"preferred_industry_color", "rank", "hp", "max_hp", "armor", "status", "region_id",
	]:
		if (value as Dictionary).has(key):
			result[key] = (value as Dictionary).get(key)
	return result


func _public_name(facts: Dictionary, fallback: String) -> String:
	for key in ["source_public_name", "display_name"]:
		var label := str(facts.get(key, "")).strip_edges()
		if not label.is_empty():
			return label
	var family_id := _family_id(facts)
	if not family_id.is_empty():
		var family := COMBAT_CATALOG.monster_family(family_id)
		return str(family.get("legacy_display_name_zh", fallback))
	return fallback


func _family_id(facts: Dictionary) -> String:
	var family_id := str(facts.get("monster_family_id", ""))
	if FAMILY_COLORS.has(family_id):
		return family_id
	return str(COLOR_FAMILIES.get(str(facts.get("preferred_industry_color", "")), ""))


func _assign_art(image: TextureRect, facts: Dictionary, military: bool) -> void:
	var texture: Texture2D
	var family_id := _family_id(facts)
	var art_path := ""
	if not family_id.is_empty():
		var color_id := str(FAMILY_COLORS.get(family_id, ""))
		var definition_id := CARD_REGISTRY.standard_definition_id(
			"monster.%s" % family_id, color_id, 1
		)
		texture = CARD_REGISTRY.presentation_texture(definition_id)
		var descriptor := CARD_REGISTRY.presentation_descriptor(definition_id)
		art_path = str(descriptor.get("resource_path", ""))
	elif military:
		# The public event does not always disclose a military definition. Use
		# the established generic military silhouette, without guessing a unit.
		art_path = "res://assets/third_party/commercial/icons/game_icons/source/spaceship.svg"
		if ResourceLoader.exists(art_path, "Texture2D"):
			texture = load(art_path) as Texture2D
	if texture == null:
		texture = CATALOG.resource_for_asset_key(&"icon.board.target") as Texture2D
		art_path = "icon.board.target"
	image.texture = texture
	image.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
		if texture != null and maxi(texture.get_width(), texture.get_height()) <= 64
		else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	)
	image.set_meta("art_path", art_path)
	image.flip_h = image == _target_image and not family_id.is_empty()


func _target_label() -> String:
	if not _target_facts.is_empty():
		return _public_name(_target_facts, "目标怪兽")
	var region_id := str(_payload.get("target_region_id", _payload.get("region_id", "")))
	var display_label := str(_payload.get("target_display_label", "")).strip_edges()
	var target_kind := str(_payload.get("target_kind", ""))
	if target_kind == "monster" or not str(_payload.get("target_monster_source_instance_id", "")).is_empty():
		return "目标怪兽"
	var kind := str({"factory": "工厂", "market": "市场", "warehouse": "仓库"}.get(
		str(_payload.get("facility_type", "")), "区域" if target_kind == "region" else "目标设施"
	))
	if display_label.is_empty():
		display_label = _public_region_fallback(region_id)
	return "%s · %s" % [display_label, tr(kind)] if not display_label.is_empty() else tr(kind)


func _public_region_fallback(region_id: String) -> String:
	var clean_id := region_id.strip_edges()
	if not clean_id.begins_with("region."):
		return ""
	var suffix := clean_id.trim_prefix("region.")
	if suffix.is_empty() or not suffix.is_valid_int() or int(suffix) < 0:
		return ""
	return tr("区域 %s") % suffix


func _configure_hp(bar: ProgressBar, label: Label, facts: Dictionary, is_target: bool) -> void:
	if is_target and not _valid_hp_transition() and not _is_non_attack and not _is_support:
		bar.visible = false
		label.text = tr("等待公开结果", &"battle_stage")
		return
	bar.visible = _valid_nonnegative_int(facts, "hp") and _valid_positive_int(facts, "max_hp")
	if bar.visible and int(facts.get("hp")) <= int(facts.get("max_hp")):
		bar.max_value = float(facts.get("max_hp"))
		bar.value = float(facts.get("hp"))
		label.text = tr("观测 HP %d/%d", &"battle_stage") % [int(facts.get("hp")), int(facts.get("max_hp"))]
		return
	bar.visible = false
	if is_target and _valid_nonnegative_int(_payload, "damage_before"):
		label.text = tr("损伤 %d", &"battle_stage") % int(_payload.get("damage_before"))
	elif not str(facts.get("status", "")).is_empty():
		label.text = tr(_status_text(str(facts.get("status"))), &"battle_status")
	else:
		label.text = tr("公开目标") if is_target else tr("准备行动")


func _valid_hp_transition() -> bool:
	return (
		_valid_nonnegative_int(_payload, "hp_before")
		and _valid_nonnegative_int(_payload, "hp_after")
		and _valid_positive_int(_payload, "max_hp")
		and int(_payload.get("hp_before")) <= int(_payload.get("max_hp"))
		and int(_payload.get("hp_after")) <= int(_payload.get("max_hp"))
	)


func _valid_nonnegative_int(facts: Dictionary, field: String) -> bool:
	return facts.has(field) and facts.get(field) is int and int(facts.get(field)) >= 0


func _valid_positive_int(facts: Dictionary, field: String) -> bool:
	return _valid_nonnegative_int(facts, field) and int(facts.get(field)) > 0


func _skill_label() -> String:
	var effect_id := str(_payload.get("public_effect_id", ""))
	if EFFECT_LABELS.has(effect_id):
		return str(EFFECT_LABELS.get(effect_id))
	return str({
		"monster_basic_attack": "近身攻击",
		"monster_private_skill_resolved": "技能施放",
		"monster_trample_resolved": "践踏冲击",
		"monster_damaged": "遭受攻击",
		"monster_downed": "击倒",
		"monster_destroyed": "击毁",
		"armor_absorbed": "装甲抵挡",
		"facility_combat_damaged": "设施受击",
		"military_region_assault": "炮火突击",
		"military_monster_assault": "集火怪兽",
		"military_withdrawn": "军队撤回",
		"monster_deployed": "怪兽登场",
		"monster_replaced": "怪兽更替",
		"monster_refreshed": "生命恢复",
		"monster_upgraded": "怪兽强化",
		"monster_moved": "怪兽移动",
	}.get(_event_kind, "战斗结果"))


func _status_text(status: String) -> String:
	return str({
		"active": "行动中", "downed": "已击倒", "destroyed": "已击毁",
		"withdrawn": "已撤回", "damaged": "已受损", "fizzled": "目标失效",
	}.get(status, "结果已更新"))


func _layout_actors() -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_layout_actors()
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_layout_actors()
	_v076_record_motion_cpu("attack_layout_actors", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_layout_actors() -> void:
	if not is_instance_valid(_arena):
		return
	var width := maxf(_arena.size.x, 260.0)
	var actor_width := clampf(width * 0.33, 85.0, 150.0)
	var actor_size := Vector2(actor_width, 152.0)
	_source_actor.size = actor_size
	_target_actor.size = actor_size
	_source_actor.pivot_offset = actor_size * 0.5
	_target_actor.pivot_offset = actor_size * 0.5
	_source_home = Vector2(4.0, 2.0)
	_target_home = Vector2(width - actor_width - 4.0, 2.0)
	if not _playing or _tween == null:
		_source_actor.position = _source_home
		_target_actor.position = _target_home
	_effects.queue_redraw()
	queue_redraw()


func _set_phase(label: String, phase: String) -> void:
	_phase_text_key = label
	_phase_label.text = tr(label, &"battle_phase")
	_phase_samples.append({
		"phase": phase,
		"elapsed_msec": Time.get_ticks_msec(),
		"source_rect": _source_image.get_global_rect(),
		"target_rect": _target_image.get_global_rect(),
		"beam_progress": _beam,
		"impact_strength": _impact,
		"target_hp_display": _target_state.text,
	})


func _set_windup(value: float) -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_set_windup(value)
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_set_windup(value)
	_v076_record_motion_cpu("attack_set_windup", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_set_windup(value: float) -> void:
	_windup = value
	_effects.queue_redraw()


func _set_beam(value: float) -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_set_beam(value)
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_set_beam(value)
	_v076_record_motion_cpu("attack_set_beam", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_set_beam(value: float) -> void:
	_beam = 0.0 if _is_fizzle or _is_non_attack else value
	_effects.queue_redraw()


func _set_flash(value: float) -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_set_flash(value)
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_set_flash(value)
	_v076_record_motion_cpu("attack_set_flash", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_set_flash(value: float) -> void:
	_flash = 0.0 if _is_fizzle or _is_non_attack or _no_damage else value
	var material := _target_image.material as ShaderMaterial
	if material != null:
		material.set_shader_parameter("flash_amount", _flash)


func _set_impact(value: float) -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_set_impact(value)
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_set_impact(value)
	_v076_record_motion_cpu("attack_set_impact", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_set_impact(value: float) -> void:
	_impact = 0.0 if _is_fizzle or _is_non_attack or _no_damage else value
	_effects.queue_redraw()


func _show_impact() -> void:
	_windup = 0.0
	_set_impact(1.0)
	_set_flash(0.55)
	var impact_caption := "命中"
	if _is_fizzle:
		impact_caption = "目标失效"
	elif _is_support or _is_non_attack:
		impact_caption = "生效"
	elif _no_damage:
		impact_caption = "护甲吸收" if int(_payload.get("armor_absorbed", 0)) > 0 else "未造成伤害"
	_set_phase(impact_caption, "impact")
	if not _is_fizzle and not _is_non_attack:
		var damage := _public_amount()
		_damage.visible = damage > 0
		_damage.text = ("+%d" if _is_support else "−%d") % damage if damage > 0 else ""
		var portrait := _target_image.get_rect()
		_damage.position = _target_home + portrait.get_center() - _damage.size * 0.5
		_damage.modulate = Color("#84e5ae") if _is_support else Color("#ffe4a3")


func _public_amount() -> int:
	if _valid_nonnegative_int(_payload, "damage_amount"):
		return int(_payload.get("damage_amount"))
	if _valid_nonnegative_int(_payload, "allocated_damage"):
		return int(_payload.get("allocated_damage"))
	# A regional budget is a ceiling. Only an actual public allocation or
	# an authoritative loss of HP supports a damage number.
	if not _is_support and _valid_hp_transition():
		return maxi(0, int(_payload.hp_before) - int(_payload.hp_after))
	return -1


func _show_state() -> void:
	if not _hp_transition.is_empty():
		_target_hp.value = float(_hp_transition.get("after"))
		_target_state.text = "HP %d/%d" % [
			int(_hp_transition.get("after")), int(_hp_transition.get("max_hp"))
		]
	elif _valid_nonnegative_int(_payload, "damage_after"):
		_target_state.text = tr("损伤 %d", &"battle_stage") % int(_payload.get("damage_after"))
	elif _is_fizzle:
		_target_state.text = "目标失效"
	elif _event_kind in ["military_monster_assault", "military_region_assault"]:
		# The mission's withdrawal describes the attacker. Its public allocation
		# describes the attack target without inventing an HP or status change.
		var dealt := V075CombatPresentationConsumer.observed_damage(_payload)
		if dealt > 0:
			var pattern := "总伤害 %d" if _event_kind == "military_region_assault" else "伤害 %d"
			_target_state.text = tr(pattern, &"battle_stage") % dealt
		elif dealt == 0:
			_target_state.text = tr("未造成伤害")
		else:
			_target_state.text = tr("未公布伤害", &"battle_stage")
	elif _payload.has("status"):
		_target_state.text = tr(_status_text(str(_payload.get("status"))), &"battle_status")
	elif _payload.has("facility_damage_state"):
		_target_state.text = tr(_status_text(str(_payload.get("facility_damage_state"))), &"battle_status")
	elif _public_amount() >= 0:
		_target_state.text = tr("效果 %d" if _is_support else "伤害 %d", &"battle_stage") % _public_amount() if _public_amount() > 0 else tr("未造成伤害")
	_set_phase("状态更新", "state")


func _settle_visuals() -> void:
	_source_actor.position = _source_home
	_target_actor.position = _target_home
	_source_actor.scale = Vector2.ONE
	_target_actor.scale = Vector2.ONE
	_windup = 0.0
	_set_beam(0.0)
	_set_impact(0.0)
	_set_flash(0.0)
	var amount := _public_amount()
	if _is_fizzle:
		_observe_settled_outcome("目标失效 · 已结算")
	elif bool(_payload.get("destroyed", false)) or str(_payload.get("status", "")) in ["downed", "destroyed"]:
		_observe_settled_outcome("目标已击倒 · 已结算")
	elif not _hp_transition.is_empty():
		_observe_settled_outcome("HP %d → %d · 已结算", [
			int(_hp_transition.get("before")), int(_hp_transition.get("after"))
		])
	elif _valid_nonnegative_int(_payload, "damage_before") and _valid_nonnegative_int(_payload, "damage_after"):
		_observe_settled_outcome("损伤 %d → %d · 已结算", [
			int(_payload.get("damage_before")), int(_payload.get("damage_after"))
		])
	elif amount >= 0:
		_observe_settled_outcome("%s %d · 已结算", ["效果" if _is_support else "伤害", amount])
	else:
		_observe_settled_outcome("%s · 已结算", [_skill_label()])
	_set_phase("结算", "settled")


func _observe_settled_outcome(template: String, values: Array = []) -> void:
	# Keep the existing stage's source label and evidence. Native Window titles
	# can render the same settled public observations in the player's language.
	_outcome_template = template
	_outcome_values = values
	_outcome.text = localized_settled_outcome()


func localized_settled_outcome() -> String:
	if _outcome_template.is_empty():
		return ""
	var values: Array = []
	for value: Variant in _outcome_values:
		values.append(tr(str(value)) if value is String else value)
	var template := tr(_outcome_template)
	return template if values.is_empty() else template % values


func _complete(_reason: String) -> void:
	if _finished:
		return
	_finished = true
	_playing = false
	# The caller appends its single receipt-finish callback to the returned
	# Tween. This stage never emits or consumes the Director's completion.


func _draw() -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_draw()
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_draw()
	_v076_record_motion_cpu("attack_draw_cpu", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_draw() -> void:
	draw_style_box(_backdrop_style(), Rect2(Vector2.ZERO, size))


func _backdrop_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#071724")
	style.border_color = Color("#214557")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style


func _draw_effects() -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_draw_effects()
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_draw_effects()
	_v076_record_motion_cpu("attack_effects_draw_cpu", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_draw_effects() -> void:
	var source := _source_actor.position + Vector2(_source_actor.size.x * 0.5, 58.0)
	var target := _target_actor.position + Vector2(_target_actor.size.x * 0.5, 58.0)
	for index in range(14):
		var star := Vector2(
			fposmod(float(index * 59 + 13), maxf(1.0, _arena.size.x)),
			8.0 + fposmod(float(index * 31), 110.0)
		)
		_effects.draw_circle(star, 0.8, Color(0.7, 0.85, 1.0, 0.22))
	_effects.draw_line(Vector2(6.0, 110.0), Vector2(_arena.size.x - 6.0, 110.0), Color("#224353"), 1.0)
	if _windup > 0.0 and not _impact_only:
		var glow := _accent
		glow.a = _windup * 0.55
		_effects.draw_arc(source, 22.0 + _windup * 12.0, 0.0, TAU, 32, glow, 2.0, true)
		_effects.draw_arc(source, 16.0 + _windup * 5.0, -PI * 0.6, PI * 0.3, 20, glow, 3.0, true)
	if _beam > 0.0 and not _is_non_attack and not _impact_only:
		var beam_target := target if not _is_support else source
		var endpoint := source.lerp(beam_target, minf(1.0, _beam * 2.0))
		var glow := _accent
		glow.a = _beam * (0.30 if _reduced_motion else 0.5)
		_effects.draw_line(source, endpoint, glow, 9.0, true)
		var core := _accent.lightened(0.45)
		core.a = _beam
		_effects.draw_line(source, endpoint, core, 2.5, true)
	if _impact > 0.0:
		var hit_point := target if not _is_support else source
		var impact_color := _accent.lightened(0.45)
		impact_color.a = _impact * 0.72
		var radius := 14.0 + (1.0 - _impact) * 24.0
		_effects.draw_arc(hit_point, radius, 0.0, TAU, 32, impact_color, 3.0, true)
		for index in range(8):
			var direction := Vector2.from_angle(float(index) * TAU / 8.0)
			_effects.draw_line(hit_point + direction * radius * 0.65, hit_point + direction * (radius + 10.0), impact_color, 2.0, true)


func _notification(what: int) -> void:
	# Reparenting a live panel briefly exits the tree; preserve its current
	# Node-bound Tween so the Surface's existing finish callback still runs.
	# Actual deletion keeps explicit cleanup. Node.create_tween also binds
	# lifetime to this stage and automatically kills the Tween when freed.
	if what == NOTIFICATION_PREDELETE:
		if _tween != null and _tween.is_valid():
			_tween.kill()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and (not _payload.is_empty() or not _event_kind.is_empty()):
		refresh_language()


func refresh_language() -> void:
	if (_payload.is_empty() and _event_kind.is_empty()) or not is_node_ready():
		return
	var military := _event_kind.begins_with("military_")
	if is_instance_valid(_source_name):
		_source_name.text = "来袭攻击" if _source_facts.is_empty() else _public_name(_source_facts, "军队" if military else "怪兽")
	if is_instance_valid(_target_name):
		_target_name.text = _target_label()
	if is_instance_valid(_skill):
		_skill.text = _skill_label()
	if is_instance_valid(_phase_label) and not _phase_text_key.is_empty():
		_phase_label.text = tr(_phase_text_key, &"battle_phase")
	if is_instance_valid(_source_hp) and is_instance_valid(_source_state):
		_configure_hp(_source_hp, _source_state, _source_facts, false)
	if is_instance_valid(_target_hp) and is_instance_valid(_target_state):
		if _finished:
			_refresh_settled_target_state_copy()
		elif not _hp_transition.is_empty():
			_target_state.text = "HP %d/%d" % [int(_hp_transition.get("before")), int(_hp_transition.get("max_hp"))]
		else:
			_configure_hp(_target_hp, _target_state, _target_facts, true)
	if is_instance_valid(_outcome) and not _outcome_template.is_empty():
		_outcome.text = localized_settled_outcome()


func _refresh_settled_target_state_copy() -> void:
	if not _hp_transition.is_empty():
		_target_state.text = "HP %d/%d" % [int(_hp_transition.get("after")), int(_hp_transition.get("max_hp"))]
	elif _valid_nonnegative_int(_payload, "damage_after"):
		_target_state.text = tr("损伤 %d", &"battle_stage") % int(_payload.get("damage_after"))
	elif _is_fizzle:
		_target_state.text = "目标失效"
	elif _event_kind in ["military_monster_assault", "military_region_assault"]:
		var dealt := V075CombatPresentationConsumer.observed_damage(_payload)
		if dealt > 0:
			var pattern := "总伤害 %d" if _event_kind == "military_region_assault" else "伤害 %d"
			_target_state.text = tr(pattern, &"battle_stage") % dealt
		elif dealt == 0:
			_target_state.text = tr("未造成伤害")
		else:
			_target_state.text = tr("未公布伤害", &"battle_stage")
	elif _payload.has("status"):
		_target_state.text = tr(_status_text(str(_payload.get("status"))), &"battle_status")
	elif _payload.has("facility_damage_state"):
		_target_state.text = tr(_status_text(str(_payload.get("facility_damage_state"))), &"battle_status")
	elif _public_amount() >= 0:
		_target_state.text = tr("效果 %d" if _is_support else "伤害 %d", &"battle_stage") % _public_amount() if _public_amount() > 0 else tr("未造成伤害")
	else:
		_configure_hp(_target_hp, _target_state, _target_facts, true)


# Development-only bounded CPU counters. No scene, authority, RNG, receipt,
# resource, pixel or private gameplay data is read by this instrumentation.
# Counts persist per Node; callers compare primitive snapshots at cue boundaries.
var _v076_motion_cpu_profile_enabled := OS.get_environment("V076_MAP_MOTION_CPU_PROFILE") == "1"
var _v076_motion_cpu_profile: Dictionary = {
	"attack_set_windup": {"count": 0, "total_usec": 0, "max_usec": 0},
	"attack_set_beam": {"count": 0, "total_usec": 0, "max_usec": 0},
	"attack_set_flash": {"count": 0, "total_usec": 0, "max_usec": 0},
	"attack_set_impact": {"count": 0, "total_usec": 0, "max_usec": 0},
	"attack_draw_cpu": {"count": 0, "total_usec": 0, "max_usec": 0},
	"attack_effects_draw_cpu": {"count": 0, "total_usec": 0, "max_usec": 0},
	"attack_layout_actors": {"count": 0, "total_usec": 0, "max_usec": 0},
}


func _v076_record_motion_cpu(section: String, elapsed_usec: int) -> void:
	var counter: Dictionary = _v076_motion_cpu_profile[section]
	counter["count"] = int(counter["count"]) + 1
	counter["total_usec"] = int(counter["total_usec"]) + elapsed_usec
	counter["max_usec"] = maxi(int(counter["max_usec"]), elapsed_usec)


func presentation_cpu_profile_snapshot() -> Dictionary:
	return {
		"schema": "V076PresentationMotionCpuPrimitiveProfileV1",
		"enabled": _v076_motion_cpu_profile_enabled,
		"diagnostic_only": true,
		"authority_reads": 0,
		"authority_writes": 0,
		"gpu_timing": false,
		"timings_may_nest_do_not_sum": true,
		"counters": _v076_motion_cpu_profile.duplicate(true),
	}
