extends Control
class_name V076CombatAttackStage

## A receipt-driven, presentation-only battle stage powered by a reusable native
## Godot AnimationPlayer choreography template with distinct silhouettes for all
## 6 monster families + military artillery + restrained CPUParticles2D contact
## sparks. No rule owner, RNG or command port is referenced here. Missing HP
## stays unknown rather than being inferred from a damage amount. The caller
## retains receipt/queue ownership.

signal embedded_wheel(event: InputEventMouseButton, origin: Window)
signal impact_sound_requested(event_id: String, archetype: String)

const BESPOKE_IMPACT_ARCHETYPES := [
	"trample_slam", "spore_miasma_surge", "aerial_dive_beam", "armored_shield_ram",
	"blade_dash_cross", "prism_rift_cleave", "mirror_phase_refract",
	"solar_corona_flare", "oasis_nanite_bloom",
	"orbital_railgun_salvo", "fighter_strafe_run", "torpedo_spread_breach",
]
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
const TABLETOP_TOKENS := preload(
	"res://scripts/ui/v076/v076_tabletop_theme_tokens.gd"
)
const TABLETOP_ART := preload(
	"res://scripts/ui/v076/v076_tabletop_card_artwork.gd"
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
	"flame_ring_proto_star": "energy",
	"oasis_repairer": "life",
}
const FAMILY_ACCENTS := {
	"spore_tide_emperor": Color("#52d69a"),
	"meteor_sentinel": Color("#f3cd68"),
	"sand_armor_rover": Color("#f08a74"),
	"blue_edge_knight": Color("#68b8ff"),
	"prism_blade_colossus": Color("#d993ef"),
	"mirror_hunter": Color("#67d8d5"),
	"flame_ring_proto_star": Color("#fb923c"),
	"oasis_repairer": Color("#34d399"),
}
const FAMILY_ATTACK_ARCHETYPES := {
	"spore_tide_emperor": "spore_miasma_surge",
	"meteor_sentinel": "aerial_dive_beam",
	"sand_armor_rover": "armored_shield_ram",
	"blue_edge_knight": "blade_dash_cross",
	"prism_blade_colossus": "prism_rift_cleave",
	"mirror_hunter": "mirror_phase_refract",
	"flame_ring_proto_star": "solar_corona_flare",
	"oasis_repairer": "oasis_nanite_bloom",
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
const CHOREOGRAPHY_LIB := &"combat_choreography"

@onready var _choreography_player: AnimationPlayer = %ChoreographyPlayer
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
@onready var _impact_particles: CPUParticles2D = %ImpactParticles

# AnimationPlayer-driven relative choreography tracks (resolution-independent).
var anim_src_offset := Vector2.ZERO
var anim_src_scale := Vector2.ONE
var anim_src_rot := 0.0
var anim_tgt_offset := Vector2.ZERO
var anim_tgt_scale := Vector2.ONE
var anim_tgt_rot := 0.0
var anim_telegraph := 0.0
var anim_action_arc := 0.0
var anim_impact_wave := 0.0

var _cue: Dictionary = {}
var _payload: Dictionary = {}
var _source_facts: Dictionary = {}
var _target_facts: Dictionary = {}
var _event_kind := ""
var _receipt_id := ""
var _choreography_archetype := "melee_lunge"
var _active_clip_name := ""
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
var _impact_accent := Color("#f59e0b")
var _phase_samples: Array[Dictionary] = []
var _hp_transition: Dictionary = {}
var _public_monsters_by_id: Dictionary = {}
var _cached_backdrop_style: StyleBoxFlat
var _audio_host_ref: WeakRef = null
var _last_impact_audio_event_id := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena.mouse_filter = Control.MOUSE_FILTER_PASS
	_arena.gui_input.connect(_on_arena_gui_input)
	_effects.draw.connect(_draw_effects)
	_arena.resized.connect(_layout_actors)
	_style_tabletop_bars()
	_build_choreography_library()
	set_process(false)
	_layout_actors()


func _process(_delta: float) -> void:
	if not _playing:
		set_process(false)
		return
	_apply_choreography_pose()


func _style_tabletop_bars() -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#08111b")
	bg.border_color = Color("#2e4756")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	var src_fill := StyleBoxFlat.new()
	src_fill.bg_color = Color("#4ec994")
	src_fill.set_corner_radius_all(2)
	var tgt_fill := StyleBoxFlat.new()
	tgt_fill.bg_color = Color("#e09f4c")
	tgt_fill.set_corner_radius_all(2)
	if is_instance_valid(_source_hp):
		_source_hp.add_theme_stylebox_override("background", bg)
		_source_hp.add_theme_stylebox_override("fill", src_fill)
	if is_instance_valid(_target_hp):
		_target_hp.add_theme_stylebox_override("background", bg.duplicate())
		_target_hp.add_theme_stylebox_override("fill", tgt_fill)


func _build_choreography_library() -> void:
	if not is_instance_valid(_choreography_player):
		return
	if _choreography_player.has_animation_library(CHOREOGRAPHY_LIB):
		return
	var lib := AnimationLibrary.new()
	# Flagship trample + 6 monster family signature attack silhouettes
	lib.add_animation(&"trample_slam", _make_trample_slam_animation())
	lib.add_animation(&"spore_miasma_surge", _make_spore_miasma_surge_animation())
	lib.add_animation(&"aerial_dive_beam", _make_aerial_dive_beam_animation())
	lib.add_animation(&"armored_shield_ram", _make_armored_shield_ram_animation())
	lib.add_animation(&"blade_dash_cross", _make_blade_dash_cross_animation())
	lib.add_animation(&"prism_rift_cleave", _make_prism_rift_cleave_animation())
	lib.add_animation(&"mirror_phase_refract", _make_mirror_phase_refract_animation())
	lib.add_animation(&"solar_corona_flare", _make_solar_corona_flare_animation())
	lib.add_animation(&"oasis_nanite_bloom", _make_oasis_nanite_bloom_animation())
	# 3 bespoke military strike choreographies + generic fallback, support, aftermath, and reduced-motion clips
	lib.add_animation(&"orbital_railgun_salvo", _make_orbital_railgun_salvo_animation())
	lib.add_animation(&"fighter_strafe_run", _make_fighter_strafe_run_animation())
	lib.add_animation(&"torpedo_spread_breach", _make_torpedo_spread_breach_animation())
	lib.add_animation(&"melee_lunge", _make_melee_lunge_animation())
	lib.add_animation(&"artillery_salvo", _make_artillery_salvo_animation())
	lib.add_animation(&"support_surge", _make_support_surge_animation())
	lib.add_animation(&"impact_only", _make_impact_only_animation())
	lib.add_animation(&"reduced_step", _make_reduced_step_animation())
	_choreography_player.add_animation_library(CHOREOGRAPHY_LIB, lib)


func _add_track(anim: Animation, prop: String, keys: Array) -> void:
	var idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, NodePath(".:" + prop))
	anim.value_track_set_update_mode(idx, Animation.UPDATE_CONTINUOUS)
	anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_LINEAR)
	for entry in keys:
		var t := float(entry[0])
		var val: Variant = entry[1]
		var trans := float(entry[2]) if entry.size() >= 3 else 1.0
		anim.track_insert_key(idx, t, val, trans)


func _make_trample_slam_animation() -> Animation:
	# Normalized 1.0s flagship ground-trample choreography:
	# 0.00-0.29 Coil & rear-up + Into-the-Breach amber landing zone lock
	# 0.29-0.56 Parabolic heavy leap + downward crushing slam (header-clear apex)
	# 0.56-0.74 Contact squash, elliptical shockwave & heavy target recoil
	# 0.74-1.00 Damped recovery onto tabletop brass plinths
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.45],
		[0.14, Vector2(-10.0, 5.0), 0.50],
		[0.29, Vector2(-6.0, -5.0), 1.85],
		[0.44, Vector2(20.0, -11.0), 2.20],
		[0.56, Vector2(38.0, 5.0), 0.35],
		[0.64, Vector2(35.0, 3.0), 0.55],
		[0.85, Vector2.ZERO, 0.40],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50],
		[0.14, Vector2(1.09, 0.88), 0.50],
		[0.29, Vector2(0.93, 1.11), 1.60],
		[0.44, Vector2(0.97, 1.08), 2.00],
		[0.56, Vector2(1.16, 0.83), 0.35],
		[0.68, Vector2(1.03, 0.97), 0.50],
		[0.85, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [
		[0.00, 0.0, 0.50],
		[0.14, -0.10, 0.50],
		[0.29, -0.16, 1.80],
		[0.44, 0.08, 2.00],
		[0.56, 0.20, 0.35],
		[0.68, 0.06, 0.50],
		[0.85, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0],
		[0.55, Vector2.ZERO, 0.25],
		[0.61, Vector2(14.0, 5.0), 0.45],
		[0.72, Vector2(-4.0, 1.5), 0.50],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.55, Vector2.ONE, 0.25],
		[0.60, Vector2(1.12, 0.86), 0.45],
		[0.72, Vector2(0.97, 1.03), 0.50],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [
		[0.00, 0.0, 1.0],
		[0.55, 0.0, 0.25],
		[0.61, 0.14, 0.45],
		[0.72, -0.04, 0.50],
		[0.86, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.18, 1.0, 1.0], [0.54, 1.0, 0.35], [0.62, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.29, 0.0, 1.60], [0.56, 1.0, 0.45], [0.74, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.55, 0.0, 0.25], [0.57, 1.0, 0.45], [0.79, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_spore_miasma_surge_animation() -> Animation:
	# Spore Tide Emperor (Life): deep organic inhale swell -> pulsing miasma heave -> corrosive splash.
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.50],
		[0.24, Vector2(-11.0, 3.0), 1.60],
		[0.42, Vector2(14.0, -5.0), 1.40],
		[0.56, Vector2(24.0, 1.0), 0.40],
		[0.70, Vector2(18.0, 2.0), 0.50],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50],
		[0.24, Vector2(1.13, 0.90), 1.60],
		[0.48, Vector2(1.06, 1.08), 0.45],
		[0.56, Vector2(0.95, 1.09), 0.45],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [
		[0.00, 0.0, 0.50],
		[0.24, -0.12, 1.50],
		[0.56, 0.13, 0.45],
		[0.86, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0],
		[0.55, Vector2.ZERO, 0.30],
		[0.62, Vector2(10.0, 3.0), 0.50],
		[0.72, Vector2(-3.5, 1.0), 0.50],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.55, Vector2.ONE, 0.30],
		[0.62, Vector2(0.92, 1.07), 0.50],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [
		[0.00, 0.0, 1.0],
		[0.55, 0.0, 0.30],
		[0.62, 0.09, 0.50],
		[0.72, -0.04, 0.50],
		[0.86, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.20, 1.0, 1.0], [0.54, 1.0, 0.35], [0.62, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.27, 0.0, 1.45], [0.56, 1.0, 0.45], [0.75, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.55, 0.0, 0.25], [0.57, 1.0, 0.45], [0.79, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_aerial_dive_beam_animation() -> Animation:
	# Meteor Sentinel (Energy, flying_no_trample): high-altitude hover ascend -> steep swoop dive + solar beam!
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.45],
		[0.24, Vector2(-6.0, -12.0), 1.65],
		[0.44, Vector2(18.0, -10.0), 1.90],
		[0.56, Vector2(26.0, -4.0), 0.40],
		[0.70, Vector2(16.0, -9.0), 0.50],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50],
		[0.24, Vector2(0.95, 1.07), 1.50],
		[0.50, Vector2(1.09, 0.94), 0.45],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [
		[0.00, 0.0, 0.50],
		[0.24, -0.10, 1.80],
		[0.48, 0.24, 0.40],
		[0.58, 0.20, 0.50],
		[0.74, -0.05, 0.50],
		[0.88, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0],
		[0.54, Vector2.ZERO, 0.25],
		[0.61, Vector2(9.0, 6.0), 0.45],
		[0.72, Vector2(-3.0, 2.0), 0.50],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.54, Vector2.ONE, 0.25],
		[0.61, Vector2(1.10, 0.88), 0.45],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [
		[0.00, 0.0, 1.0],
		[0.54, 0.0, 0.25],
		[0.61, 0.09, 0.45],
		[0.86, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.18, 1.0, 1.0], [0.54, 1.0, 0.35], [0.62, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.28, 0.0, 1.75], [0.56, 1.0, 0.45], [0.76, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.54, 0.0, 0.25], [0.57, 1.0, 0.45], [0.79, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_armored_shield_ram_animation() -> Animation:
	# Sand Armor Rover (Industry, heavy armor): braced low squat + shield lock -> bulldozer horizontal ram!
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.45],
		[0.24, Vector2(-14.0, 6.0), 2.30],
		[0.48, Vector2(36.0, 5.0), 0.35],
		[0.56, Vector2(44.0, 4.0), 0.30],
		[0.67, Vector2(38.0, 4.0), 0.55],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50],
		[0.24, Vector2(1.16, 0.84), 2.00],
		[0.52, Vector2(1.13, 0.87), 0.35],
		[0.60, Vector2(1.18, 0.84), 0.45],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [
		[0.00, 0.0, 0.50],
		[0.24, -0.07, 2.00],
		[0.56, 0.09, 0.40],
		[0.86, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0],
		[0.54, Vector2.ZERO, 0.22],
		[0.61, Vector2(17.0, 2.0), 0.45],
		[0.72, Vector2(5.0, 0.5), 0.50],
		[0.87, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.54, Vector2.ONE, 0.22],
		[0.61, Vector2(0.86, 1.12), 0.45],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [
		[0.00, 0.0, 1.0],
		[0.54, 0.0, 0.22],
		[0.61, 0.16, 0.45],
		[0.72, 0.04, 0.50],
		[0.87, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.20, 1.0, 1.0], [0.54, 1.0, 0.35], [0.62, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.26, 0.0, 1.85], [0.56, 1.0, 0.40], [0.74, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.54, 0.0, 0.22], [0.57, 1.0, 0.45], [0.80, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_blade_dash_cross_animation() -> Animation:
	# Blue Edge Knight (Technology): taut fencer draw-back -> razor twin-beat dash X-slash!
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.40],
		[0.24, Vector2(-12.0, 2.0), 2.40],
		[0.39, Vector2(36.0, -7.0), 0.30],
		[0.48, Vector2(30.0, 2.0), 1.70],
		[0.56, Vector2(41.0, -4.0), 0.35],
		[0.70, Vector2(28.0, -1.0), 0.50],
		[0.85, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.45],
		[0.24, Vector2(0.91, 1.08), 2.10],
		[0.40, Vector2(1.14, 0.90), 0.40],
		[0.56, Vector2(1.12, 0.91), 0.45],
		[0.85, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [
		[0.00, 0.0, 0.45],
		[0.24, -0.18, 2.20],
		[0.40, 0.20, 0.40],
		[0.48, 0.05, 1.50],
		[0.56, 0.22, 0.40],
		[0.85, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0],
		[0.54, Vector2.ZERO, 0.22],
		[0.60, Vector2(12.0, -2.0), 0.45],
		[0.72, Vector2(-4.0, 1.5), 0.50],
		[0.85, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.54, Vector2.ONE, 0.25],
		[0.60, Vector2(0.92, 1.08), 0.45],
		[0.85, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [
		[0.00, 0.0, 1.0],
		[0.54, 0.0, 0.25],
		[0.60, 0.12, 0.45],
		[0.72, -0.05, 0.50],
		[0.85, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.40], [0.18, 1.0, 1.0], [0.52, 1.0, 0.35], [0.60, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.25, 0.0, 1.80], [0.56, 1.0, 0.40], [0.74, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.54, 0.0, 0.22], [0.57, 1.0, 0.45], [0.78, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_prism_rift_cleave_animation() -> Animation:
	# Prism Blade Colossus (Commerce): towering vertical lift -> crushing amethyst-gold prism rift cleave!
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.50],
		[0.27, Vector2(-8.0, -7.0), 2.10],
		[0.46, Vector2(16.0, -8.0), 2.20],
		[0.56, Vector2(31.0, 5.0), 0.35],
		[0.68, Vector2(28.0, 3.0), 0.55],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50],
		[0.27, Vector2(0.92, 1.12), 1.90],
		[0.56, Vector2(1.13, 0.87), 0.35],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [
		[0.00, 0.0, 0.50],
		[0.27, -0.15, 2.00],
		[0.56, 0.19, 0.35],
		[0.68, 0.08, 0.50],
		[0.86, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0],
		[0.55, Vector2.ZERO, 0.25],
		[0.62, Vector2(13.0, 5.0), 0.45],
		[0.72, Vector2(-3.5, 2.0), 0.50],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.55, Vector2.ONE, 0.25],
		[0.61, Vector2(1.11, 0.88), 0.45],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [
		[0.00, 0.0, 1.0],
		[0.55, 0.0, 0.25],
		[0.62, 0.13, 0.45],
		[0.86, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.20, 1.0, 1.0], [0.54, 1.0, 0.35], [0.62, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.29, 0.0, 1.75], [0.56, 1.0, 0.45], [0.75, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.55, 0.0, 0.25], [0.57, 1.0, 0.45], [0.79, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_mirror_phase_refract_animation() -> Animation:
	# Mirror Hunter (Shipping, teleport_no_trample): crisp phase-step warp -> twin-mirror angular refraction beam!
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.35],
		[0.18, Vector2(-13.0, -3.0), 0.25],
		[0.32, Vector2(14.0, -8.0), 0.40],
		[0.56, Vector2(16.0, -6.0), 0.45],
		[0.72, Vector2(8.0, -3.0), 0.50],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.40],
		[0.18, Vector2(0.76, 1.09), 0.25],
		[0.32, Vector2(1.06, 0.95), 0.45],
		[0.56, Vector2(1.03, 0.98), 0.50],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [
		[0.00, 0.0, 0.40],
		[0.18, -0.09, 0.30],
		[0.34, 0.07, 0.45],
		[0.86, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0],
		[0.54, Vector2.ZERO, 0.25],
		[0.61, Vector2(10.0, -2.5), 0.45],
		[0.72, Vector2(-3.5, 1.5), 0.50],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.54, Vector2.ONE, 0.25],
		[0.60, Vector2(0.92, 1.07), 0.45],
		[0.86, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [
		[0.00, 0.0, 1.0],
		[0.54, 0.0, 0.25],
		[0.61, 0.09, 0.45],
		[0.86, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.40], [0.16, 1.0, 1.0], [0.54, 1.0, 0.35], [0.62, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.27, 0.0, 1.65], [0.56, 1.0, 0.45], [0.75, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.54, 0.0, 0.25], [0.57, 1.0, 0.45], [0.79, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_melee_lunge_animation() -> Animation:
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.45],
		[0.24, Vector2(-10.0, 2.0), 1.90],
		[0.54, Vector2(30.0, -5.0), 0.35],
		[0.66, Vector2(26.0, -2.0), 0.50],
		[0.84, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50],
		[0.24, Vector2(1.06, 0.93), 1.70],
		[0.54, Vector2(1.11, 0.92), 0.40],
		[0.84, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [
		[0.00, 0.0, 0.50],
		[0.24, -0.10, 1.80],
		[0.54, 0.14, 0.40],
		[0.84, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0],
		[0.54, Vector2.ZERO, 0.25],
		[0.61, Vector2(11.0, 2.0), 0.45],
		[0.72, Vector2(-3.0, 0.5), 0.50],
		[0.84, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.54, Vector2.ONE, 0.25],
		[0.60, Vector2(0.93, 1.07), 0.45],
		[0.84, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [
		[0.00, 0.0, 1.0],
		[0.54, 0.0, 0.25],
		[0.61, 0.10, 0.45],
		[0.84, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.20, 1.0, 1.0], [0.52, 1.0, 0.35], [0.60, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.26, 0.0, 1.50], [0.54, 1.0, 0.45], [0.74, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.54, 0.0, 0.25], [0.57, 1.0, 0.45], [0.78, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_artillery_salvo_animation() -> Animation:
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.50],
		[0.24, Vector2(-3.0, 0.0), 0.50],
		[0.34, Vector2(-9.0, 1.5), 0.45],
		[0.56, Vector2(-6.0, 1.0), 0.50],
		[0.78, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.34, Vector2(0.95, 1.05), 0.45],
		[0.78, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [
		[0.00, 0.0, 1.0],
		[0.34, -0.06, 0.45],
		[0.78, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0],
		[0.55, Vector2.ZERO, 0.25],
		[0.62, Vector2(9.0, 3.0), 0.45],
		[0.72, Vector2(-3.0, 1.0), 0.50],
		[0.85, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.55, Vector2.ONE, 0.25],
		[0.61, Vector2(1.08, 0.91), 0.45],
		[0.85, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [
		[0.00, 0.0, 1.0],
		[0.55, 0.0, 0.25],
		[0.61, 0.08, 0.45],
		[0.85, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.18, 1.0, 1.0], [0.55, 1.0, 0.35], [0.62, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.26, 0.0, 1.40], [0.56, 1.0, 0.45], [0.75, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.55, 0.0, 0.25], [0.58, 1.0, 0.45], [0.79, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_solar_corona_flare_animation() -> Animation:
	# Flame Ring Proto-Star: rising solar ring levitation -> blinding corona discharge -> plasma shock recoil!
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.50], [0.24, Vector2(-6.0, -14.0), 0.50],
		[0.48, Vector2(12.0, -10.0), 0.40], [0.84, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50], [0.24, Vector2(1.12, 1.12), 0.45],
		[0.50, Vector2(1.18, 0.94), 0.40], [0.84, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [[0.00, 0.0, 0.50], [0.26, -0.09, 0.45], [0.52, 0.06, 0.40], [0.84, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0], [0.50, Vector2.ZERO, 0.20],
		[0.58, Vector2(16.0, -6.0), 0.35], [0.70, Vector2(-4.0, 2.0), 0.45],
		[0.86, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0], [0.50, Vector2.ONE, 0.25],
		[0.58, Vector2(0.86, 1.16), 0.40], [0.86, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [[0.00, 0.0, 1.0], [0.50, 0.0, 0.25], [0.58, 0.16, 0.40], [0.86, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.20, 1.0, 1.0], [0.36, 0.95, 0.35], [0.44, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.28, 0.0, 1.60], [0.56, 1.0, 0.40], [0.78, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.50, 0.0, 0.20], [0.56, 1.0, 0.40], [0.84, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_oasis_nanite_bloom_animation() -> Animation:
	# Oasis Repairer: crystalline hover glide -> emerald-gold twin helix nanite surge!
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.50], [0.24, Vector2(4.0, -10.0), 0.50],
		[0.52, Vector2(14.0, -6.0), 0.45], [0.86, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50], [0.26, Vector2(1.08, 1.08), 0.50],
		[0.86, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [[0.00, 0.0, 0.50], [0.26, -0.05, 0.50], [0.54, 0.05, 0.50], [0.86, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0], [0.52, Vector2.ZERO, 0.25],
		[0.60, Vector2(10.0, -4.0), 0.40], [0.86, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0], [0.52, Vector2.ONE, 0.25],
		[0.60, Vector2(0.92, 1.09), 0.45], [0.86, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [[0.00, 0.0, 1.0], [0.52, 0.0, 0.25], [0.60, 0.09, 0.45], [0.86, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.20, 1.0, 1.0], [0.36, 0.90, 0.40], [0.44, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.26, 0.0, 1.50], [0.58, 1.0, 0.40], [0.80, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.52, 0.0, 0.25], [0.58, 1.0, 0.40], [0.84, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_orbital_railgun_salvo_animation() -> Animation:
	# Planetary Defense Force: heavy tripod brace -> capacitor lock-on -> hypersonic twin railgun recoil!
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.50], [0.22, Vector2(-4.0, 2.0), 0.50],
		[0.34, Vector2(-12.0, 1.0), 0.25], [0.46, Vector2(-6.0, 0.0), 0.40],
		[0.58, Vector2(-14.0, 2.0), 0.30], [0.84, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50], [0.24, Vector2(1.06, 0.94), 0.40],
		[0.36, Vector2(0.92, 1.08), 0.35], [0.58, Vector2(0.90, 1.10), 0.40],
		[0.84, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [[0.00, 0.0, 0.50], [0.34, -0.07, 0.35], [0.58, -0.09, 0.40], [0.84, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0], [0.50, Vector2.ZERO, 0.20],
		[0.57, Vector2(16.0, -2.0), 0.35], [0.66, Vector2(-5.0, 1.0), 0.45],
		[0.84, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0], [0.50, Vector2.ONE, 0.20],
		[0.57, Vector2(0.86, 1.15), 0.40], [0.84, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [[0.00, 0.0, 1.0], [0.50, 0.0, 0.20], [0.57, 0.16, 0.40], [0.84, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.40], [0.18, 1.0, 1.0], [0.34, 1.0, 0.35], [0.42, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.30, 0.0, 1.80], [0.56, 1.0, 0.40], [0.76, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.50, 0.0, 0.20], [0.54, 1.0, 0.40], [0.80, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_fighter_strafe_run_animation() -> Animation:
	# Air Superiority Fighter: fast banking dive sweep + rapid twin autocannon strafe bursts!
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.45], [0.18, Vector2(-10.0, -14.0), 1.60],
		[0.44, Vector2(28.0, -16.0), 1.40], [0.62, Vector2(44.0, -8.0), 0.50],
		[0.86, Vector2.ZERO, 0.45], [1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50], [0.22, Vector2(1.08, 0.94), 0.50],
		[0.50, Vector2(1.12, 0.90), 0.50], [0.86, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [[0.00, 0.0, 0.45], [0.20, -0.14, 1.30], [0.48, 0.16, 0.50], [0.86, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0], [0.42, Vector2.ZERO, 0.30],
		[0.48, Vector2(8.0, 2.0), 0.40], [0.55, Vector2(-3.0, -1.0), 0.35],
		[0.62, Vector2(12.0, 3.0), 0.45], [0.84, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0], [0.44, Vector2.ONE, 0.30],
		[0.56, Vector2(1.10, 0.90), 0.45], [0.84, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [[0.00, 0.0, 1.0], [0.44, 0.0, 0.30], [0.58, 0.12, 0.45], [0.84, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.16, 1.0, 1.0], [0.34, 0.90, 0.40], [0.42, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.24, 0.0, 1.40], [0.60, 1.0, 0.40], [0.78, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.46, 0.0, 0.25], [0.54, 1.0, 0.40], [0.80, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_torpedo_spread_breach_animation() -> Animation:
	# Submarine Fleet: sonar dive pulse -> curved hydro-torpedo volley -> upward water-geyser breach!
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.50], [0.20, Vector2(-6.0, 7.0), 0.50],
		[0.44, Vector2(-10.0, 4.0), 0.50], [0.84, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50], [0.24, Vector2(1.06, 0.93), 0.50],
		[0.84, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [[0.00, 0.0, 0.50], [0.24, -0.06, 0.50], [0.84, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0], [0.54, Vector2.ZERO, 0.22],
		[0.61, Vector2(6.0, -14.0), 0.35], [0.72, Vector2(-2.0, 4.0), 0.45],
		[0.86, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0], [0.54, Vector2.ONE, 0.25],
		[0.61, Vector2(0.88, 1.16), 0.40], [0.86, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [[0.00, 0.0, 1.0], [0.54, 0.0, 0.25], [0.62, -0.14, 0.45], [0.86, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.45], [0.22, 1.0, 1.0], [0.40, 0.92, 0.40], [0.48, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.26, 0.0, 1.30], [0.58, 1.0, 0.45], [0.78, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.54, 0.0, 0.22], [0.59, 1.0, 0.40], [0.84, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_support_surge_animation() -> Animation:
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [
		[0.00, Vector2.ZERO, 0.50],
		[0.32, Vector2(0.0, -7.0), 0.50],
		[0.66, Vector2(0.0, -3.0), 0.50],
		[0.86, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_src_scale", [
		[0.00, Vector2.ONE, 0.50],
		[0.32, Vector2(1.06, 1.06), 0.50],
		[0.84, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_src_rot", [[0.00, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_tgt_offset", [[0.00, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0]])
	_add_track(a, "anim_tgt_scale", [[0.00, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0]])
	_add_track(a, "anim_tgt_rot", [[0.00, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.50], [0.28, 1.0, 0.50], [0.76, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.25, 0.0, 0.50], [0.58, 1.0, 0.50], [0.84, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.52, 0.0, 0.40], [0.60, 0.85, 0.50], [0.84, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_impact_only_animation() -> Animation:
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.01
	_add_track(a, "anim_src_offset", [[0.00, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0]])
	_add_track(a, "anim_src_scale", [[0.00, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0]])
	_add_track(a, "anim_src_rot", [[0.00, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_tgt_offset", [
		[0.00, Vector2.ZERO, 1.0],
		[0.54, Vector2.ZERO, 0.25],
		[0.61, Vector2(10.0, 3.0), 0.45],
		[0.72, Vector2(-3.0, 0.5), 0.50],
		[0.85, Vector2.ZERO, 1.0],
		[1.00, Vector2.ZERO, 1.0],
	])
	_add_track(a, "anim_tgt_scale", [
		[0.00, Vector2.ONE, 1.0],
		[0.54, Vector2.ONE, 0.25],
		[0.60, Vector2(1.09, 0.90), 0.45],
		[0.85, Vector2.ONE, 1.0],
		[1.00, Vector2.ONE, 1.0],
	])
	_add_track(a, "anim_tgt_rot", [
		[0.00, 0.0, 1.0],
		[0.54, 0.0, 0.25],
		[0.61, 0.11, 0.45],
		[0.85, 0.0, 1.0],
		[1.00, 0.0, 1.0],
	])
	_add_track(a, "anim_telegraph", [[0.00, 0.0, 0.50], [0.22, 0.85, 1.0], [0.54, 0.85, 0.40], [0.60, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.54, 0.0, 0.25], [0.57, 1.0, 0.45], [0.78, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _make_reduced_step_animation() -> Animation:
	# Calm, legible, zero-leap, zero-shake step sequence for reduced_motion.
	var a := Animation.new()
	a.length = 1.0
	a.step = 0.02
	_add_track(a, "anim_src_offset", [[0.00, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0]])
	_add_track(a, "anim_src_scale", [[0.00, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0]])
	_add_track(a, "anim_src_rot", [[0.00, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_tgt_offset", [[0.00, Vector2.ZERO, 1.0], [1.00, Vector2.ZERO, 1.0]])
	_add_track(a, "anim_tgt_scale", [[0.00, Vector2.ONE, 1.0], [1.00, Vector2.ONE, 1.0]])
	_add_track(a, "anim_tgt_rot", [[0.00, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_telegraph", [[0.00, 0.85, 1.0], [0.55, 0.85, 1.0], [0.62, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_action_arc", [[0.00, 0.0, 1.0], [0.28, 0.75, 1.0], [0.62, 0.75, 1.0], [0.76, 0.0, 1.0], [1.00, 0.0, 1.0]])
	_add_track(a, "anim_impact_wave", [[0.00, 0.0, 1.0], [0.55, 0.0, 1.0], [0.58, 0.72, 1.0], [0.80, 0.0, 1.0], [1.00, 0.0, 1.0]])
	return a


func _reset_choreography_tracks() -> void:
	anim_src_offset = Vector2.ZERO
	anim_src_scale = Vector2.ONE
	anim_src_rot = 0.0
	anim_tgt_offset = Vector2.ZERO
	anim_tgt_scale = Vector2.ONE
	anim_tgt_rot = 0.0
	anim_telegraph = 0.0
	anim_action_arc = 0.0
	anim_impact_wave = 0.0
	if is_instance_valid(_choreography_player):
		_choreography_player.stop()
	if is_instance_valid(_impact_particles):
		_impact_particles.emitting = false


func _select_choreography_archetype() -> String:
	var effect_id := str(_payload.get("public_effect_id", ""))
	if _is_support or _is_non_attack:
		return "support_surge"
	if _impact_only:
		return "impact_only"
	if _event_kind == "monster_trample_resolved":
		return "trample_slam"
	if _event_kind.begins_with("military_"):
		return _military_choreography_archetype()
	var fam := _family_id(_source_facts)
	# Public-fact-only family signature selection (never reads private skill IDs).
	if effect_id in [
		"combat.effect.current_region_facility_damage_budget",
		"combat.effect.region_facility_damage_budget",
	]:
		if fam == "prism_blade_colossus":
			return "prism_rift_cleave"
		if fam == "sand_armor_rover":
			return "armored_shield_ram"
		if fam == "mirror_hunter":
			return "mirror_phase_refract"
		return "trample_slam"
	if FAMILY_ATTACK_ARCHETYPES.has(fam):
		return str(FAMILY_ATTACK_ARCHETYPES[fam])
	return "melee_lunge"


func _military_choreography_archetype() -> String:
	var hint := (
		str(_source_facts.get("unit_kind", ""))
		+ " " + str(_source_facts.get("card_definition_id", ""))
		+ " " + str(_source_facts.get("display_name", ""))
		+ " " + str(_payload.get("military_unit_kind", ""))
		+ " " + str(_payload.get("source_label", ""))
	).to_lower()
	if hint.contains("air") or hint.contains("fighter") or hint.contains("战机") or hint.contains("空优"):
		return "fighter_strafe_run"
	if hint.contains("sub") or hint.contains("marine") or hint.contains("潜艇") or hint.contains("潜航"):
		return "torpedo_spread_breach"
	return "orbital_railgun_salvo"


func _apply_choreography_pose() -> void:
	if not is_instance_valid(_source_actor) or not is_instance_valid(_target_actor):
		return
	var allow_target_recoil := (
		not _reduced_motion
		and not _is_support
		and not _is_non_attack
		and not _is_fizzle
		and not _no_damage
	)
	if _reduced_motion:
		_source_actor.position = _source_home
		_source_actor.scale = Vector2.ONE
		_source_actor.rotation = 0.0
		_target_actor.position = _target_home
		_target_actor.scale = Vector2.ONE
		_target_actor.rotation = 0.0
	else:
		_source_actor.position = _source_home + anim_src_offset
		_source_actor.scale = anim_src_scale
		_source_actor.rotation = anim_src_rot
		if allow_target_recoil:
			_target_actor.position = _target_home + anim_tgt_offset
			_target_actor.scale = anim_tgt_scale
			_target_actor.rotation = anim_tgt_rot
		else:
			_target_actor.position = _target_home
			_target_actor.scale = Vector2.ONE
			_target_actor.rotation = 0.0
	if is_instance_valid(_effects):
		_effects.queue_redraw()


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
	_reset_choreography_tracks()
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
	_source_actor.rotation = 0.0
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
	_configure_combatants()
	_choreography_archetype = _select_choreography_archetype()
	_accent = _resolve_stage_accent()
	_impact_accent = Color("#f59e0b") if _choreography_archetype == "trample_slam" else _accent.lightened(0.18)
	_layout_actors()
	_skill.text = _skill_label()
	var min_duration := 1.25 if (not _reduced_motion and _choreography_archetype == "trample_slam") else 0.8
	var duration := maxf(min_duration, float(duration_ms) / 1000.0)
	if _reduced_motion:
		duration = clampf(duration, 0.4, 0.7)
	_duration_ms = roundi(duration * 1000.0)
	_start_choreography_clip(duration)
	set_process(true)
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_set_phase.bind("蓄力", "windup"))
	_tween.tween_method(_set_windup, 0.0, 1.0, duration * 0.28)
	_tween.tween_callback(_set_phase.bind("施放", "attack"))
	_tween.tween_method(_set_beam, 0.0, 1.0, duration * 0.28)
	_tween.tween_callback(_show_impact)
	var peak_flash := 0.22 if _reduced_motion else 0.56
	_tween.tween_method(_set_impact, 1.0, 0.0, duration * 0.16)
	_tween.parallel().tween_method(_set_flash, peak_flash, 0.0, duration * 0.16)
	if not _hp_transition.is_empty():
		_tween.parallel().tween_property(
			_target_hp, "value", float(_hp_transition.get("after", 0)),
			duration * 0.16
		)
	_tween.tween_callback(_show_state)
	_tween.tween_method(_set_beam, 1.0, 0.0, duration * 0.14)
	_tween.tween_callback(_settle_visuals)
	_tween.tween_interval(duration * 0.14)
	_tween.tween_callback(_complete.bind("tween_completed"))
	return _tween


func _start_choreography_clip(duration: float) -> void:
	if not is_instance_valid(_choreography_player):
		return
	_build_choreography_library()
	var clip_id := "reduced_step" if _reduced_motion else _choreography_archetype
	_active_clip_name = "%s/%s" % [String(CHOREOGRAPHY_LIB), clip_id]
	if _choreography_player.has_animation(_active_clip_name):
		_choreography_player.speed_scale = 1.0 / maxf(0.1, duration)
		_choreography_player.play(_active_clip_name)


func _resolve_stage_accent() -> Color:
	if _is_support:
		return Color("#5fd39f")
	if _choreography_archetype == "orbital_railgun_salvo":
		return Color("#38bdf8")
	if _choreography_archetype == "fighter_strafe_run":
		return Color("#fbbf24")
	if _choreography_archetype == "torpedo_spread_breach":
		return Color("#2dd4bf")
	if _choreography_archetype == "artillery_salvo":
		return Color("#e8b058")
	var fam := _family_id(_source_facts)
	if FAMILY_ACCENTS.has(fam):
		return FAMILY_ACCENTS[fam]
	if _choreography_archetype == "trample_slam":
		return Color("#f0944d")
	return Color("#7ec7d8")


func finish_now(reason: String = "skip_to_end") -> bool:
	if _finished or not _playing:
		return false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_reset_choreography_tracks()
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
		"choreography_archetype": _choreography_archetype,
		"animation_player_clip": _active_clip_name,
		"bespoke_impact_shockwave": _choreography_archetype in BESPOKE_IMPACT_ARCHETYPES,
		"impact_audio_event_id": _last_impact_audio_event_id,
		"source_monster_family": _family_id(_source_facts),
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
		art_path = TABLETOP_ART.path_for_monster_family(family_id)
		texture = TABLETOP_ART.texture_for_path(art_path)
		if texture == null:
			var color_id := str(FAMILY_COLORS.get(family_id, ""))
			var definition_id := CARD_REGISTRY.standard_definition_id(
				"monster.%s" % family_id, color_id, 1
			)
			texture = CARD_REGISTRY.presentation_texture(definition_id)
			var descriptor := CARD_REGISTRY.presentation_descriptor(definition_id)
			art_path = str(descriptor.get("resource_path", ""))
	elif military:
		var mil_hint := str(facts.get("unit_kind", facts.get("card_definition_id", facts.get("display_name", "")))) + " " + str(_payload.get("military_unit_kind", ""))
		art_path = TABLETOP_ART.path_for_military_unit(mil_hint)
		texture = TABLETOP_ART.texture_for_path(art_path)
		if texture == null:
			art_path = "res://assets/third_party/commercial/icons/game_icons/source/spaceship.svg"
			if ResourceLoader.exists(art_path, "Texture2D"):
				texture = load(art_path) as Texture2D
	elif image == _target_image:
		var fac_type := str(_payload.get("facility_type", facts.get("facility_type", "")))
		if not fac_type.is_empty():
			art_path = TABLETOP_ART.path_for_facility_type(fac_type)
			texture = TABLETOP_ART.texture_for_path(art_path)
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
	else:
		_apply_choreography_pose()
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


func _trigger_impact_particles() -> void:
	if not is_instance_valid(_impact_particles):
		return
	if _reduced_motion or _is_fizzle or _is_non_attack or _no_damage:
		_impact_particles.emitting = false
		return
	var contact_y := 78.0 if _choreography_archetype in ["trample_slam", "armored_shield_ram"] else 62.0
	var contact := _target_home + Vector2(_target_actor.size.x * 0.5, contact_y)
	if _is_support:
		contact = _source_home + Vector2(_source_actor.size.x * 0.5, 68.0)
	_impact_particles.position = contact
	_impact_particles.color = _impact_accent.lightened(0.22)
	_impact_particles.amount = 16 if _choreography_archetype in ["trample_slam", "armored_shield_ram", "prism_rift_cleave"] else 12
	_impact_particles.restart()
	_impact_particles.emitting = true


func _show_impact() -> void:
	_windup = 0.0
	_set_impact(1.0)
	_set_flash(0.22 if _reduced_motion else 0.56)
	_trigger_impact_particles()
	_emit_impact_audio_cue()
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
		var anchor_home := _source_home if _is_support else _target_home
		_damage.position = anchor_home + portrait.get_center() - _damage.size * 0.5 - Vector2(0.0, 8.0)
		_damage.modulate = Color("#7be0ae") if _is_support else Color("#ffe49e")
		if not _reduced_motion and damage > 0 and is_inside_tree():
			_damage.pivot_offset = _damage.size * 0.5
			_damage.scale = Vector2(1.48, 1.48)
			var dt := create_tween()
			dt.set_trans(Tween.TRANS_BACK)
			dt.set_ease(Tween.EASE_OUT)
			dt.tween_property(_damage, "scale", Vector2.ONE, 0.24)


func _public_amount() -> int:
	if _valid_nonnegative_int(_payload, "damage_amount"):
		return int(_payload.get("damage_amount"))
	if _valid_nonnegative_int(_payload, "allocated_damage"):
		return int(_payload.get("allocated_damage"))
	if not _is_support and _valid_hp_transition():
		return maxi(0, int(_payload.hp_before) - int(_payload.hp_after))
	return -1


func _show_state() -> void:
	if not _hp_transition.is_empty():
		var next_hp := float(_hp_transition.get("after"))
		if not _reduced_motion and is_inside_tree():
			var hp_tw := create_tween()
			hp_tw.set_trans(Tween.TRANS_CUBIC)
			hp_tw.set_ease(Tween.EASE_OUT)
			hp_tw.tween_property(_target_hp, "value", next_hp, 0.26)
		else:
			_target_hp.value = next_hp
		_target_state.text = "HP %d/%d" % [
			int(_hp_transition.get("after")), int(_hp_transition.get("max_hp"))
		]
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
	_set_phase("状态更新", "state")


func _settle_visuals() -> void:
	_reset_choreography_tracks()
	_source_actor.position = _source_home
	_target_actor.position = _target_home
	_source_actor.scale = Vector2.ONE
	_source_actor.rotation = 0.0
	_target_actor.scale = Vector2.ONE
	_target_actor.rotation = 0.0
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
	set_process(false)
	_reset_choreography_tracks()


func _draw() -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_draw()
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_draw()
	_v076_record_motion_cpu("attack_draw_cpu", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_draw() -> void:
	draw_style_box(_backdrop_style(), Rect2(Vector2.ZERO, size))
	draw_line(Vector2(8.0, 26.0), Vector2(maxf(8.0, size.x - 8.0), 26.0), Color("#c4a258", 0.30), 1.0)


func _backdrop_style() -> StyleBoxFlat:
	if _cached_backdrop_style == null:
		var style := StyleBoxFlat.new()
		style.bg_color = TABLETOP_TOKENS.BG_CHART_DEEP if TABLETOP_TOKENS != null else Color("#0b1526")
		style.border_color = Color("#c4a258", 0.62)
		style.set_border_width_all(1)
		style.set_corner_radius_all(6)
		_cached_backdrop_style = style
	return _cached_backdrop_style


func _draw_effects() -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_draw_effects()
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_draw_effects()
	_v076_record_motion_cpu("attack_effects_draw_cpu", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_draw_effects() -> void:
	var arena_w := maxf(1.0, _arena.size.x)
	var source_base := _source_home + Vector2(_source_actor.size.x * 0.5, 108.0)
	var target_base := _target_home + Vector2(_target_actor.size.x * 0.5, 108.0)
	var source := _source_actor.position + Vector2(_source_actor.size.x * 0.5, 64.0)
	var target := _target_actor.position + Vector2(_target_actor.size.x * 0.5, 64.0)

	# 1. Nautical Star-Chart Tabletop Stage Grid & Brass Standee Plinths.
	var brass_faint := Color("#c4a258", 0.14)
	var chart_center := Vector2(arena_w * 0.5, 76.0)
	_effects.draw_arc(chart_center, minf(arena_w * 0.38, 72.0), 0.0, TAU, 40, brass_faint, 1.0, true)
	for index in range(10):
		var star := Vector2(
			fposmod(float(index * 67 + 19), arena_w),
			10.0 + fposmod(float(index * 29 + 7), 96.0)
		)
		_effects.draw_circle(star, 0.9, Color(0.88, 0.84, 0.72, 0.18))
	_effects.draw_line(Vector2(6.0, 112.0), Vector2(arena_w - 6.0, 112.0), Color("#c4a258", 0.28), 1.0)
	_draw_tabletop_plinth(source_base, Color("#8cc4d4", 0.36))
	_draw_tabletop_plinth(target_base, Color("#d4a056", 0.36))

	# 2. Beat 1 — Telegraph / Wind-up + Family-Distinct Landing Zone Reticle.
	var telegraph := maxf(anim_telegraph, _windup)
	if telegraph > 0.01 and not _is_non_attack:
		if not _is_support and not _is_fizzle:
			_draw_landing_zone_reticle(target_base, target, telegraph)
			if not _impact_only:
				_draw_family_telegraph(source, source_base, target, target_base, telegraph)
		if not _impact_only:
			var charge_color := _accent
			charge_color.a = telegraph * 0.56
			_effects.draw_arc(source, 20.0 + (1.0 - telegraph) * 14.0, 0.0, TAU, 28, charge_color, 2.0, true)
			_effects.draw_arc(source, 14.0 + telegraph * 8.0, -PI * 0.72, PI * 0.28, 18, charge_color.lightened(0.25), 2.4, true)

	# 3. Beat 2 — Family-Distinct Action Silhouette.
	var action_t := maxf(anim_action_arc, _beam)
	if action_t > 0.01 and not _is_non_attack and not _impact_only and not _is_fizzle:
		match _choreography_archetype:
			"trample_slam":
				_draw_trample_leap_arc(source_base, target_base, action_t)
			"spore_miasma_surge":
				_draw_spore_miasma_wave(source, target, action_t)
			"aerial_dive_beam":
				_draw_aerial_dive_beam(source, target, action_t)
			"armored_shield_ram":
				_draw_armored_shield_ram(source, source_base, target_base, action_t)
			"blade_dash_cross":
				_draw_blade_dash_cross(source, target, action_t)
			"prism_rift_cleave":
				_draw_prism_rift_cleave(source, target, action_t)
			"mirror_phase_refract":
				_draw_mirror_phase_refract(source, target, action_t)
			"solar_corona_flare":
				_draw_solar_corona_flare(source, target, action_t)
			"oasis_nanite_bloom":
				_draw_oasis_nanite_bloom(source, target, action_t)
			"orbital_railgun_salvo":
				_draw_orbital_railgun_salvo(source, target, action_t)
			"fighter_strafe_run":
				_draw_fighter_strafe_run(source, target, action_t)
			"torpedo_spread_breach":
				_draw_torpedo_spread_breach(source_base, target, target_base, action_t)
			"artillery_salvo":
				_draw_artillery_salvo_arcs(source, target, action_t)
			"support_surge":
				_draw_support_surge_rings(source, action_t)
			_:
				_draw_melee_strike_wake(source, target, action_t)

	# 4. Beat 3 — Family-Distinct Impact Signature.
	var wave := maxf(_impact, anim_impact_wave) if (not _is_fizzle and not _is_non_attack and not _no_damage) else 0.0
	if wave > 0.01:
		var hit_point := target_base if _choreography_archetype in ["trample_slam", "armored_shield_ram"] else (source if _is_support else target)
		_draw_impact_shockwave(hit_point, wave)


func _draw_tabletop_plinth(center: Vector2, rim_color: Color) -> void:
	var pts := PackedVector2Array()
	var steps := 24
	for i in range(steps + 1):
		var ang := TAU * float(i) / float(steps)
		pts.append(center + Vector2(cos(ang) * 32.0, sin(ang) * 6.5))
	_effects.draw_colored_polygon(pts, Color("#050a11", 0.52))
	_effects.draw_polyline(pts, rim_color, 1.2, true)


func _draw_landing_zone_reticle(base_pt: Vector2, body_pt: Vector2, strength: float) -> void:
	var danger := Color("#f59e0b") if _choreography_archetype == "trample_slam" else _accent.lerp(Color("#fb7185"), 0.42)
	var pad := 34.0 + (1.0 - strength) * (0.0 if _reduced_motion else 12.0)
	var half_h := 28.0 + (1.0 - strength) * (0.0 if _reduced_motion else 8.0)
	var bracket_len := 10.0
	var b_col := Color(danger.r, danger.g, danger.b, strength * 0.88)
	var corners := [
		[Vector2(-pad, -half_h), Vector2(1, 0), Vector2(0, 1)],
		[Vector2(pad, -half_h), Vector2(-1, 0), Vector2(0, 1)],
		[Vector2(-pad, half_h), Vector2(1, 0), Vector2(0, -1)],
		[Vector2(pad, half_h), Vector2(-1, 0), Vector2(0, -1)],
	]
	for item in corners:
		var c: Vector2 = body_pt + item[0]
		var dx: Vector2 = item[1]
		var dy: Vector2 = item[2]
		_effects.draw_line(c, c + dx * bracket_len, b_col, 2.2, true)
		_effects.draw_line(c, c + dy * bracket_len, b_col, 2.2, true)
	var ell_pts := PackedVector2Array()
	var rx := 24.0 + strength * 12.0
	var ry := 6.0 + strength * 3.5
	for i in range(25):
		var a := TAU * float(i) / 24.0
		ell_pts.append(base_pt + Vector2(cos(a) * rx, sin(a) * ry))
	_effects.draw_colored_polygon(ell_pts, Color(danger.r, danger.g, danger.b, strength * 0.16))
	_effects.draw_polyline(ell_pts, Color(danger.r, danger.g, danger.b, strength * 0.78), 1.8, true)


func _draw_family_telegraph(source: Vector2, source_base: Vector2, target: Vector2, target_base: Vector2, strength: float) -> void:
	match _choreography_archetype:
		"aerial_dive_beam":
			# Overhead solar rangefinder sightline sloping downward from flying hover height.
			var high_origin := source + Vector2(6.0, -18.0)
			var col := Color("#f8dc88", strength * 0.75)
			_effects.draw_arc(high_origin, 11.0 + (1.0 - strength) * 10.0, 0.0, TAU, 24, col, 1.8, true)
			_draw_dashed_line(high_origin, target, col, 1.7, 9)
		"armored_shield_ram":
			# Curved terracotta-brass armored prow shield + twin ground charge lanes.
			var prow := source + Vector2(24.0, 4.0)
			var shield_col := Color("#f3a183", strength * 0.90)
			_effects.draw_arc(prow, 24.0, -PI * 0.36, PI * 0.36, 16, shield_col, 3.6, true)
			_effects.draw_arc(prow, 19.0, -PI * 0.30, PI * 0.30, 14, Color("#fff3d1", strength * 0.72), 1.6, true)
			_draw_dashed_line(source_base + Vector2(12.0, -4.0), target_base + Vector2(-12.0, -4.0), Color("#f08a74", strength * 0.65), 1.8, 8)
			_draw_dashed_line(source_base + Vector2(12.0, 2.0), target_base + Vector2(-12.0, 2.0), Color("#f08a74", strength * 0.45), 1.4, 8)
		"blade_dash_cross":
			# Sharp cobalt 4-point blade glint star + taut horizontal dash sightline.
			var glint := source + Vector2(18.0, -10.0)
			var col := Color("#9bd4ff", strength * 0.92)
			var r := 6.0 + strength * 8.0
			_effects.draw_line(glint + Vector2(-r, 0), glint + Vector2(r, 0), col, 2.0, true)
			_effects.draw_line(glint + Vector2(0, -r), glint + Vector2(0, r), col, 2.0, true)
			_draw_dashed_line(source, target, Color("#68b8ff", strength * 0.60), 1.6, 10)
		"prism_rift_cleave":
			# Rotating amethyst-gold geometric diamond prism framing the target.
			var d_col := Color("#e4a8f8", strength * 0.82)
			var r := 22.0 + (1.0 - strength) * 10.0
			var diamond := PackedVector2Array([
				target + Vector2(0.0, -r),
				target + Vector2(r * 0.85, 0.0),
				target + Vector2(0.0, r),
				target + Vector2(-r * 0.85, 0.0),
				target + Vector2(0.0, -r),
			])
			_effects.draw_polyline(diamond, d_col, 2.0, true)
			_draw_telegraph_trajectory(source, target, strength)
		"mirror_phase_refract":
			# Twin cyan nautical mirror-prism relay diamonds above and below arena midline.
			var relays := _mirror_relay_points(source, target)
			var r_col := Color("#7ee8e6", strength * 0.88)
			for pt: Vector2 in relays:
				var d := PackedVector2Array([
					pt + Vector2(0, -7), pt + Vector2(7, 0), pt + Vector2(0, 7), pt + Vector2(-7, 0), pt + Vector2(0, -7)
				])
				_effects.draw_colored_polygon(d, Color("#0a222b", strength * 0.80))
				_effects.draw_polyline(d, r_col, 1.8, true)
			_draw_dashed_line(source, relays[0], Color("#67d8d5", strength * 0.55), 1.4, 7)
			_draw_dashed_line(relays[0], relays[1], Color("#67d8d5", strength * 0.55), 1.4, 7)
			_draw_dashed_line(relays[1], target, Color("#67d8d5", strength * 0.65), 1.6, 7)
		"solar_corona_flare":
			_effects.draw_arc(source, 24.0 + strength * 12.0, 0.0, TAU, 32, Color("#fb923c", strength * 0.88), 2.4, true)
			_effects.draw_arc(source, 16.0 + (1.0 - strength) * 14.0, 0.0, TAU, 28, Color("#fef08a", strength * 0.90), 1.8, true)
			_draw_dashed_line(source, target, Color("#fb923c", strength * 0.78), 2.0, 10)
		"oasis_nanite_bloom":
			_effects.draw_arc(source, 20.0 + strength * 10.0, 0.0, TAU, 24, Color("#34d399", strength * 0.85), 2.2, true)
			_draw_dashed_line(source, target, Color("#6ee7b7", strength * 0.75), 1.8, 9)
		"orbital_railgun_salvo":
			var rail_col := Color("#7dd3fc", strength * 0.85)
			_draw_dashed_line(source + Vector2(8, -7), target + Vector2(0, -5), rail_col, 1.8, 10)
			_draw_dashed_line(source + Vector2(8, 5), target + Vector2(0, 5), rail_col, 1.8, 10)
			_effects.draw_arc(source + Vector2(10, 0), 12.0 + (1.0 - strength) * 10.0, -PI * 0.45, PI * 0.45, 16, Color("#e0f2fe", strength * 0.90), 2.2, true)
		"fighter_strafe_run":
			var dive_pt := source + Vector2(6.0, -24.0)
			_draw_dashed_line(dive_pt, target, Color("#fbbf24", strength * 0.82), 1.9, 10)
			_effects.draw_arc(target, 16.0 + (1.0 - strength) * 12.0, 0.0, TAU, 24, Color("#fde68a", strength * 0.78), 1.8, true)
		"torpedo_spread_breach":
			for r_i in range(2):
				var sr := 10.0 + strength * 20.0 + float(r_i) * 10.0
				_effects.draw_arc(source_base + Vector2(8, -4), sr, -PI * 0.35, PI * 0.15, 16, Color("#2dd4bf", strength * 0.75), 2.0, true)
			_draw_telegraph_trajectory(source_base, target_base, strength)
		_:
			_draw_telegraph_trajectory(source, target_base, strength)


func _mirror_relay_points(from_pt: Vector2, to_pt: Vector2) -> Array[Vector2]:
	var mid_x := lerpf(from_pt.x, to_pt.x, 0.42)
	var mid_x2 := lerpf(from_pt.x, to_pt.x, 0.68)
	return [
		Vector2(mid_x, maxf(18.0, minf(from_pt.y, to_pt.y) - 34.0)),
		Vector2(mid_x2, minf(106.0, maxf(from_pt.y, to_pt.y) + 26.0)),
	]


func _draw_dashed_line(p0: Vector2, p1: Vector2, col: Color, width: float, segments: int) -> void:
	for i in range(segments):
		if i % 2 == 1:
			continue
		var t0 := float(i) / float(segments)
		var t1 := float(i + 1) / float(segments)
		_effects.draw_line(p0.lerp(p1, t0), p0.lerp(p1, t1), col, width, true)


func _draw_telegraph_trajectory(from_pt: Vector2, to_pt: Vector2, strength: float) -> void:
	var ctrl := (from_pt + to_pt) * 0.5 + Vector2(0.0, -40.0 if _choreography_archetype == "trample_slam" else -20.0)
	var dash_col := Color(_impact_accent.r, _impact_accent.g, _impact_accent.b, strength * 0.62)
	var segments := 10
	for i in range(segments):
		if i % 2 == 1:
			continue
		var t0 := float(i) / float(segments)
		var t1 := float(i + 1) / float(segments)
		var p0 := from_pt.bezier_interpolate(ctrl, ctrl, to_pt, t0)
		var p1 := from_pt.bezier_interpolate(ctrl, ctrl, to_pt, t1)
		_effects.draw_line(p0, p1, dash_col, 1.8, true)


func _draw_trample_leap_arc(from_base: Vector2, to_base: Vector2, progress: float) -> void:
	var start := from_base + Vector2(0.0, -34.0)
	var ctrl := (start + to_base) * 0.5 + Vector2(0.0, -60.0)
	var tip_t := clampf(progress * 1.15, 0.0, 1.0)
	var tail_t := maxf(0.0, tip_t - 0.52)
	var pts := PackedVector2Array()
	var steps := 14
	for i in range(steps + 1):
		var t := lerpf(tail_t, tip_t, float(i) / float(steps))
		pts.append(start.bezier_interpolate(ctrl, ctrl, to_base, t))
	if pts.size() >= 2:
		var wake := Color(_impact_accent.r, _impact_accent.g, _impact_accent.b, progress * 0.38)
		var core := Color("#fff3d1", progress * 0.84)
		_effects.draw_polyline(pts, wake, 11.0, true)
		_effects.draw_polyline(pts, core, 2.8, true)
	var tip := start.bezier_interpolate(ctrl, ctrl, to_base, tip_t)
	_effects.draw_circle(tip, 4.5 + progress * 3.0, Color("#fff7e0", progress * 0.90))


func _draw_spore_miasma_wave(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	# Cascading organic emerald spore plume + twin undulating corrosive ribbons.
	var tip_t := clampf(progress * 1.25, 0.0, 1.0)
	for band in range(2):
		var pts := PackedVector2Array()
		var amp := 10.0 if band == 0 else -8.0
		for i in range(13):
			var s := float(i) / 12.0 * tip_t
			var base := from_pt.lerp(to_pt, s)
			var wave_y := sin(s * PI * 2.5 + float(band) * 1.6) * amp * (1.0 - s * 0.4)
			pts.append(base + Vector2(0.0, wave_y))
		if pts.size() >= 2:
			_effects.draw_polyline(pts, Color("#52d69a", progress * 0.38), 8.0, true)
			_effects.draw_polyline(pts, Color("#d1fae5", progress * 0.82), 2.2, true)
	# Floating bioluminescent spore motes riding the wave.
	for mote in range(5):
		var mt := clampf(tip_t - float(mote) * 0.14, 0.05, 1.0)
		var pos := from_pt.lerp(to_pt, mt) + Vector2(0.0, sin(mt * 9.0 + float(mote) * 1.7) * 11.0)
		_effects.draw_circle(pos, 2.4 + (1.0 - mt) * 2.0, Color("#86efac", progress * 0.88))


func _draw_aerial_dive_beam(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	# Precision steep diagonal solar spectrum lance firing from elevated swoop position.
	var origin := from_pt + Vector2(10.0, -14.0)
	var tip := origin.lerp(to_pt, clampf(progress * 1.45, 0.0, 1.0))
	var outer := Color("#f3cd68", progress * 0.40)
	var mid := Color("#fde68a", progress * 0.78)
	var core := Color("#ffffff", progress * 0.96)
	_effects.draw_line(origin, tip, outer, 12.0, true)
	_effects.draw_line(origin, tip, mid, 5.2, true)
	_effects.draw_line(origin, tip, core, 2.0, true)
	# Swept dive wing-wake chevron behind attacker.
	_effects.draw_arc(origin, 14.0 + progress * 10.0, PI * 0.75, PI * 1.45, 14, mid, 2.2, true)
	_effects.draw_circle(tip, 4.5 + progress * 3.0, core)


func _draw_armored_shield_ram(source: Vector2, from_base: Vector2, to_base: Vector2, progress: float) -> void:
	# Heavy curved kinetic ramming bumper + twin ground dust/gravel wake tracks.
	var prow := source + Vector2(26.0, 4.0)
	var outer := Color("#f08a74", progress * 0.52)
	var hot := Color("#ffedd5", progress * 0.92)
	_effects.draw_arc(prow, 28.0, -PI * 0.42, PI * 0.42, 18, outer, 8.5, true)
	_effects.draw_arc(prow, 25.0, -PI * 0.38, PI * 0.38, 16, hot, 2.8, true)
	var track_end := from_base.lerp(to_base, clampf(progress * 1.15, 0.0, 1.0))
	_effects.draw_line(from_base + Vector2(0.0, -3.0), track_end + Vector2(0.0, -3.0), Color("#f08a74", progress * 0.45), 3.6, true)
	_effects.draw_line(from_base + Vector2(0.0, 3.0), track_end + Vector2(0.0, 3.0), Color("#fbbf24", progress * 0.35), 2.2, true)


func _draw_blade_dash_cross(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	# High-speed cobalt dash streak + crisp intersecting X-slash across target.
	var tip := from_pt.lerp(to_pt, clampf(progress * 1.50, 0.0, 1.0))
	_effects.draw_line(from_pt, tip, Color("#68b8ff", progress * 0.38), 7.5, true)
	_effects.draw_line(from_pt, tip, Color("#e0f2fe", progress * 0.90), 2.0, true)
	var slash1_t := clampf((progress - 0.18) * 1.8, 0.0, 1.0)
	if slash1_t > 0.02:
		var a0 := to_pt + Vector2(-24.0, -20.0)
		var a1 := a0.lerp(to_pt + Vector2(24.0, 20.0), slash1_t)
		_effects.draw_line(a0, a1, Color("#38bdf8", progress * 0.55), 6.5, true)
		_effects.draw_line(a0, a1, Color("#f0f9ff", progress * 0.95), 2.2, true)
	var slash2_t := clampf((progress - 0.42) * 2.0, 0.0, 1.0)
	if slash2_t > 0.02:
		var b0 := to_pt + Vector2(-22.0, 22.0)
		var b1 := b0.lerp(to_pt + Vector2(24.0, -20.0), slash2_t)
		_effects.draw_line(b0, b1, Color("#60a5fa", progress * 0.55), 6.5, true)
		_effects.draw_line(b0, b1, Color("#ffffff", progress * 0.95), 2.2, true)


func _draw_prism_rift_cleave(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	# Overhead amethyst-gold geometric crescent cleave + twin refracted prism shards.
	var ctrl := (from_pt + to_pt) * 0.5 + Vector2(6.0, -54.0)
	var tip_t := clampf(progress * 1.25, 0.0, 1.0)
	var pts := PackedVector2Array()
	for i in range(13):
		var t := float(i) / 12.0 * tip_t
		pts.append(from_pt.bezier_interpolate(ctrl, ctrl, to_pt, t))
	if pts.size() >= 2:
		_effects.draw_polyline(pts, Color("#d993ef", progress * 0.46), 11.0, true)
		_effects.draw_polyline(pts, Color("#fef3c7", progress * 0.90), 2.6, true)
	# Twin vertical/horizontal rift blades bisecting target.
	if progress > 0.35:
		var span := (progress - 0.35) * 46.0
		_effects.draw_line(to_pt + Vector2(0.0, -span), to_pt + Vector2(0.0, span), Color("#f5d0fe", progress * 0.92), 3.0, true)
		_effects.draw_line(to_pt + Vector2(-span * 0.8, 0.0), to_pt + Vector2(span * 0.8, 0.0), Color("#f5d68a", progress * 0.78), 2.0, true)


func _draw_mirror_phase_refract(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	# Triple-segment angular cyan laser bouncing through both mirror-prism relay diamonds!
	var relays := _mirror_relay_points(from_pt, to_pt)
	var path: Array[Vector2] = [from_pt, relays[0], relays[1], to_pt]
	var total_segs := 3.0
	var scaled := clampf(progress * 1.35, 0.0, 1.0) * total_segs
	var glow := Color("#67d8d5", progress * 0.44)
	var core := Color("#ecfeff", progress * 0.96)
	for seg in range(3):
		var seg_t := clampf(scaled - float(seg), 0.0, 1.0)
		if seg_t <= 0.01:
			continue
		var p0 := path[seg]
		var p1 := p0.lerp(path[seg + 1], seg_t)
		_effects.draw_line(p0, p1, glow, 8.0, true)
		_effects.draw_line(p0, p1, core, 2.2, true)
	# Light up prism relay diamonds as beam hits them.
	for r_idx in range(relays.size()):
		var pt := relays[r_idx]
		var lit := scaled >= float(r_idx + 1)
		var size_r := 9.0 if lit else 6.5
		var d := PackedVector2Array([
			pt + Vector2(0, -size_r), pt + Vector2(size_r, 0), pt + Vector2(0, size_r), pt + Vector2(-size_r, 0), pt + Vector2(0, -size_r)
		])
		_effects.draw_colored_polygon(d, Color("#a5f3fc", 0.55 if lit else 0.18))
		_effects.draw_polyline(d, core if lit else glow, 2.0, true)


func _draw_melee_strike_wake(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	var tip := from_pt.lerp(to_pt, minf(1.0, progress * 1.35))
	var glow := Color(_accent.r, _accent.g, _accent.b, progress * 0.44)
	var core := _accent.lightened(0.50)
	core.a = progress * 0.92
	_effects.draw_line(from_pt, tip, glow, 8.0, true)
	_effects.draw_line(from_pt, tip, core, 2.4, true)
	if progress > 0.35:
		var slash_r := 18.0 + progress * 18.0
		_effects.draw_arc(to_pt, slash_r, -PI * 0.72, PI * 0.42, 20, core, 3.0, true)


func _draw_solar_corona_flare(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	var tip := from_pt.lerp(to_pt, minf(1.0, progress * 1.40))
	_effects.draw_arc(from_pt, 28.0 + progress * 10.0, 0.0, TAU, 32, Color("#f97316", progress * 0.78), 4.5, true)
	_effects.draw_line(from_pt, tip, Color("#ea580c", progress * 0.56), 14.0, true)
	_effects.draw_line(from_pt, tip, Color("#fbbf24", progress * 0.86), 6.2, true)
	_effects.draw_line(from_pt, tip, Color("#fffbeb", progress * 0.96), 2.4, true)
	for r_i in range(3):
		var rt := clampf(progress * 1.15 - float(r_i) * 0.22, 0.05, 0.96)
		var c := from_pt.lerp(tip, rt)
		_effects.draw_arc(c, 12.0 + float(r_i) * 5.0, 0.0, TAU, 24, Color("#fde047", (1.0 - rt * 0.45) * 0.85), 2.2, true)


func _draw_oasis_nanite_bloom(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	var tip_t := clampf(progress * 1.32, 0.0, 1.0)
	for strand in range(2):
		var pts := PackedVector2Array()
		var phase := float(strand) * PI
		for s in range(17):
			var u := float(s) / 16.0 * tip_t
			var base := from_pt.lerp(to_pt, u)
			var off_y := sin(u * PI * 3.0 + phase) * 14.0 * (1.0 - u * 0.35)
			pts.append(base + Vector2(0.0, off_y))
		if pts.size() >= 2:
			var col := Color("#34d399", progress * 0.78) if strand == 0 else Color("#f5d68a", progress * 0.78)
			_effects.draw_polyline(pts, col, 4.2, true)
			_effects.draw_polyline(pts, Color("#ecfdf5", progress * 0.92), 1.6, true)
	var tip := from_pt.lerp(to_pt, tip_t)
	_effects.draw_arc(tip, 14.0 + progress * 8.0, 0.0, TAU, 24, Color("#6ee7b7", progress * 0.88), 2.4, true)


func _draw_orbital_railgun_salvo(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	var tip := from_pt.lerp(to_pt, minf(1.0, progress * 1.45))
	var outer := Color("#38bdf8", clampf(progress * 0.72, 0.0, 0.72))
	var core := Color("#f0f9ff", clampf(progress * 0.96, 0.0, 0.96))
	for barrel in [-5.0, 5.0]:
		var p0 := from_pt + Vector2(10.0, barrel)
		var p1 := tip + Vector2(0.0, barrel * 0.65)
		_effects.draw_line(p0, p1, outer, 7.5, true)
		_effects.draw_line(p0, p1, core, 2.4, true)
	var dir := (to_pt - from_pt).normalized()
	var perp := Vector2(-dir.y, dir.x)
	for ring in range(3):
		var rt := clampf(progress * 1.1 - float(ring) * 0.24, 0.0, 0.95)
		if rt <= 0.05:
			continue
		var c := from_pt.lerp(tip, rt)
		var w := 11.0 + float(ring) * 3.0
		_effects.draw_line(c - perp * w, c + perp * w, Color("#bae6fd", (1.0 - rt * 0.4) * 0.75), 1.8, true)


func _draw_fighter_strafe_run(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	var start := from_pt + Vector2(0.0, -22.0)
	var trail_col := Color("#f59e0b", progress * 0.68)
	_effects.draw_line(start - Vector2(28.0, 10.0), start + Vector2(10.0, 2.0), trail_col, 4.0, true)
	for round_i in range(4):
		var lt := clampf(progress * 1.45 - float(round_i) * 0.16, 0.0, 1.0)
		if lt <= 0.02 or lt >= 0.99:
			continue
		var spread_y := float((round_i % 2) * 2 - 1) * 5.0
		var p0 := start.lerp(to_pt + Vector2(0.0, spread_y), maxf(0.0, lt - 0.22))
		var p1 := start.lerp(to_pt + Vector2(0.0, spread_y), lt)
		_effects.draw_line(p0, p1, Color("#fbbf24", 0.52), 5.0, true)
		_effects.draw_line(p0, p1, Color("#fffbeb", 0.95), 2.2, true)


func _draw_torpedo_spread_breach(from_base: Vector2, to_body: Vector2, to_base: Vector2, progress: float) -> void:
	for t_i in range(3):
		var lt := clampf(progress * 1.30 - float(t_i) * 0.12, 0.0, 1.0)
		if lt <= 0.02:
			continue
		var start := from_base + Vector2(10.0, -4.0 + float(t_i) * 3.0)
		var ctrl := start.lerp(to_base, 0.55) + Vector2(0.0, 18.0 + float(t_i) * 6.0)
		var end_pt := to_body if t_i == 1 else to_base + Vector2(float(t_i - 1) * 14.0, -6.0)
		var tail_t := maxf(0.0, lt - 0.36)
		var pts := PackedVector2Array()
		for s in range(9):
			var u := lerpf(tail_t, lt, float(s) / 8.0)
			pts.append(start.bezier_interpolate(ctrl, ctrl, end_pt, u))
		_effects.draw_polyline(pts, Color("#14b8a6", 0.48), 5.2, true)
		_effects.draw_polyline(pts, Color("#ccfbf1", 0.92), 2.0, true)
	if progress > 0.65:
		var plume := (progress - 0.65) / 0.35
		_effects.draw_line(to_base, to_base + Vector2(0.0, -42.0 * plume), Color("#5eead4", 0.62 * (1.0 - plume * 0.4)), 9.0, true)
		_effects.draw_line(to_base, to_base + Vector2(0.0, -38.0 * plume), Color("#f0fdfa", 0.90 * (1.0 - plume * 0.4)), 3.2, true)


func _draw_artillery_salvo_arcs(from_pt: Vector2, to_pt: Vector2, progress: float) -> void:
	for shell in range(2):
		var lift := -48.0 - float(shell) * 18.0
		var ctrl := (from_pt + to_pt) * 0.5 + Vector2(0.0, lift)
		var local_t := clampf(progress * 1.25 - float(shell) * 0.14, 0.0, 1.0)
		if local_t <= 0.02:
			continue
		var tail_t := maxf(0.0, local_t - 0.34)
		var pts := PackedVector2Array()
		for i in range(9):
			var t := lerpf(tail_t, local_t, float(i) / 8.0)
			pts.append(from_pt.bezier_interpolate(ctrl, ctrl, to_pt, t))
		_effects.draw_polyline(pts, Color(_accent.r, _accent.g, _accent.b, 0.45), 5.0, true)
		_effects.draw_polyline(pts, Color("#fff5d8", 0.90), 2.0, true)


func _draw_support_surge_rings(center: Vector2, progress: float) -> void:
	for ring in range(2):
		var r := 16.0 + progress * 24.0 + float(ring) * 9.0
		var col := Color(_accent.r, _accent.g, _accent.b, (1.0 - progress * 0.4) * 0.65)
		_effects.draw_arc(center, r, 0.0, TAU, 28, col, 2.2, true)


func _draw_impact_shockwave(hit_point: Vector2, strength: float) -> void:
	var spread := 1.0 - strength
	var col := _impact_accent.lightened(0.28)
	col.a = strength * 0.88
	var hot := Color("#fff8e1", strength * 0.92)
	match _choreography_archetype:
		"trample_slam":
			var rx := 18.0 + spread * 42.0
			var ry := 6.0 + spread * 14.0
			var ring_pts := PackedVector2Array()
			for i in range(33):
				var ang := TAU * float(i) / 32.0
				ring_pts.append(hit_point + Vector2(cos(ang) * rx, sin(ang) * ry))
			_effects.draw_polyline(ring_pts, Color("#050810", strength * 0.65), 5.0, true)
			_effects.draw_polyline(ring_pts, col, 2.8, true)
			for crack in range(8):
				var ang := float(crack) * TAU / 8.0 + 0.22
				var dir := Vector2(cos(ang), sin(ang) * 0.45)
				_effects.draw_line(hit_point + dir * (10.0 + spread * 12.0), hit_point + dir * (24.0 + spread * 26.0), hot, 2.0, true)
		"aerial_dive_beam":
			# Vertical solar star-flare pillar + crisp concentric radiation ring.
			var r := 14.0 + spread * 28.0
			_effects.draw_line(hit_point + Vector2(0.0, -34.0 * strength), hit_point + Vector2(0.0, 24.0 * strength), hot, 4.5, true)
			_effects.draw_arc(hit_point, r, 0.0, TAU, 28, col, 2.6, true)
			for i in range(4):
				var d := Vector2.from_angle(float(i) * PI * 0.5 + PI * 0.25)
				_effects.draw_line(hit_point + d * 6.0, hit_point + d * (r + 12.0), hot, 2.0, true)
		"armored_shield_ram":
			# Vertical concussion shock-wall + directional horizontal knockback chevrons.
			var wall_x := hit_point.x - 10.0 + spread * 14.0
			_effects.draw_line(Vector2(wall_x, hit_point.y - 34.0), Vector2(wall_x, hit_point.y + 8.0), Color("#050810", strength * 0.65), 7.0, true)
			_effects.draw_line(Vector2(wall_x, hit_point.y - 34.0), Vector2(wall_x, hit_point.y + 8.0), hot, 3.2, true)
			for k in range(3):
				var cx := wall_x + 8.0 + float(k) * 8.0 + spread * 16.0
				var cy := hit_point.y - 14.0
				_effects.draw_polyline(PackedVector2Array([
					Vector2(cx - 5.0, cy - 11.0), Vector2(cx + 5.0, cy), Vector2(cx - 5.0, cy + 11.0)
				]), col, 2.2, true)
		"blade_dash_cross":
			# Precision diagonal X-cut flare + tight shock ring.
			var r := 16.0 + spread * 24.0
			_effects.draw_line(hit_point + Vector2(-r, -r * 0.8), hit_point + Vector2(r, r * 0.8), hot, 3.0, true)
			_effects.draw_line(hit_point + Vector2(-r, r * 0.8), hit_point + Vector2(r, -r * 0.8), hot, 3.0, true)
			_effects.draw_arc(hit_point, r * 0.72, 0.0, TAU, 24, col, 2.0, true)
		"prism_rift_cleave":
			# 4-point crystalline amethyst-gold diamond shockwave.
			var r := 18.0 + spread * 30.0
			var pts := PackedVector2Array([
				hit_point + Vector2(0.0, -r), hit_point + Vector2(r, 0.0),
				hit_point + Vector2(0.0, r), hit_point + Vector2(-r, 0.0),
				hit_point + Vector2(0.0, -r),
			])
			_effects.draw_polyline(pts, col, 3.0, true)
			_effects.draw_line(hit_point + Vector2(0.0, -r * 1.2), hit_point + Vector2(0.0, r * 1.2), hot, 2.2, true)
		"mirror_phase_refract":
			# Crisp hexagonal refractive focal burst.
			var r := 14.0 + spread * 26.0
			var hex := PackedVector2Array()
			for i in range(7):
				var ang := float(i) * TAU / 6.0
				hex.append(hit_point + Vector2(cos(ang), sin(ang)) * r)
			_effects.draw_polyline(hex, col, 2.6, true)
			_effects.draw_circle(hit_point, 4.0 + strength * 5.0, hot)
		"spore_miasma_surge":
			# Expanding bioluminescent emerald spore cloud + 6 organic pods.
			var r := 14.0 + spread * 30.0
			_effects.draw_arc(hit_point, r, 0.0, TAU, 28, Color("#52d69a", strength * 0.85), 3.0, true)
			_effects.draw_arc(hit_point, r * 0.62, 0.0, TAU, 22, Color("#a7f3d0", strength * 0.72), 1.8, true)
			for i in range(6):
				var ang := float(i) * TAU / 6.0 + spread * 0.65
				var pod := hit_point + Vector2(cos(ang), sin(ang)) * (r * 0.88)
				_effects.draw_circle(pod, 3.2 + strength * 3.0, Color("#6ee7b7", strength * 0.90))
		"solar_corona_flare":
			# Blazing dual-ring solar corona flare + 8 golden-orange sun-spikes.
			var r := 16.0 + spread * 32.0
			_effects.draw_arc(hit_point, r, 0.0, TAU, 32, Color("#fb923c", strength * 0.90), 3.6, true)
			_effects.draw_arc(hit_point, r * 0.68, 0.0, TAU, 28, Color("#fde047", strength * 0.92), 2.2, true)
			for i in range(8):
				var ang := float(i) * TAU / 8.0 + 0.18
				var dir := Vector2(cos(ang), sin(ang))
				var outer_len := r + (14.0 if i % 2 == 0 else 7.0)
				_effects.draw_line(hit_point + dir * (r * 0.45), hit_point + dir * outer_len, hot, 2.4 if i % 2 == 0 else 1.6, true)
			_effects.draw_circle(hit_point, 5.5 + strength * 5.0, Color("#fffbeb", strength * 0.92))
		"oasis_nanite_bloom":
			# Emerald-gold 6-petal crystalline nanite mandala bloom.
			var r := 15.0 + spread * 26.0
			_effects.draw_arc(hit_point, r, 0.0, TAU, 28, Color("#34d399", strength * 0.84), 2.4, true)
			_effects.draw_arc(hit_point, r * 0.58, 0.0, TAU, 24, Color("#f5d68a", strength * 0.82), 2.0, true)
			for i in range(6):
				var ang := float(i) * TAU / 6.0
				var dir := Vector2(cos(ang), sin(ang))
				var p := hit_point + dir * (r * 0.78)
				var perp := Vector2(-dir.y, dir.x) * 4.5
				var petal := PackedVector2Array([hit_point + dir * (r * 0.35), p + perp, hit_point + dir * (r + 7.0), p - perp, hit_point + dir * (r * 0.35)])
				_effects.draw_polyline(petal, Color("#a7f3d0", strength * 0.88), 1.8, true)
		"orbital_railgun_salvo":
			# Hypersonic cyan-white railgun directional exit cone + Mach shock-diamond rings.
			var r := 14.0 + spread * 30.0
			_effects.draw_line(hit_point + Vector2(-12.0, 0.0), hit_point + Vector2(r + 18.0, -14.0), Color("#38bdf8", strength * 0.84), 2.8, true)
			_effects.draw_line(hit_point + Vector2(-12.0, 0.0), hit_point + Vector2(r + 18.0, 14.0), Color("#38bdf8", strength * 0.84), 2.8, true)
			_effects.draw_line(hit_point + Vector2(-10.0, 0.0), hit_point + Vector2(r + 22.0, 0.0), Color("#f0f9ff", strength * 0.96), 3.6, true)
			for k in range(3):
				var rx := hit_point.x - 4.0 + float(k) * (9.0 + spread * 7.0)
				var rh := 11.0 + float(k) * 5.0
				_effects.draw_line(Vector2(rx, hit_point.y - rh), Vector2(rx, hit_point.y + rh), Color("#bae6fd", strength * (0.90 - float(k) * 0.22)), 2.2, true)
		"fighter_strafe_run":
			# Staggered twin-burst amber autocannon blasts + directional crosshairs.
			var offsets: Array[Vector2] = [Vector2(-10.0, -9.0), Vector2(10.0, 7.0)]
			for idx_b in range(offsets.size()):
				var center := hit_point + offsets[idx_b]
				var r := 10.0 + spread * (20.0 + float(idx_b) * 5.0)
				_effects.draw_arc(center, r, 0.0, TAU, 22, Color("#fbbf24", strength * 0.88), 2.6, true)
				_effects.draw_line(center + Vector2(-r - 5.0, 0.0), center + Vector2(r + 5.0, 0.0), hot, 2.0, true)
				_effects.draw_line(center + Vector2(0.0, -r - 5.0), center + Vector2(0.0, r + 5.0), hot, 2.0, true)
		"torpedo_spread_breach":
			# Upward aqua-white hydro-geyser breach column + concentric water ripple ellipses.
			var geyser_h := 22.0 + spread * 36.0
			_effects.draw_line(hit_point + Vector2(0.0, 8.0), hit_point + Vector2(0.0, -geyser_h), Color("#2dd4bf", strength * 0.72), 11.0, true)
			_effects.draw_line(hit_point + Vector2(0.0, 6.0), hit_point + Vector2(0.0, -geyser_h * 0.92), Color("#f0fdfa", strength * 0.94), 3.4, true)
			for ring_i in range(2):
				var rx := 16.0 + spread * 34.0 + float(ring_i) * 10.0
				var ry := 5.0 + spread * 10.0 + float(ring_i) * 3.0
				var ell := PackedVector2Array()
				for i in range(25):
					var a := TAU * float(i) / 24.0
					ell.append(hit_point + Vector2(cos(a) * rx, 6.0 + sin(a) * ry))
				_effects.draw_polyline(ell, Color("#5eead4", strength * (0.85 - float(ring_i) * 0.28)), 2.2, true)
		_:
			var radius := 14.0 + spread * 28.0
			_effects.draw_arc(hit_point, radius, 0.0, TAU, 32, col, 3.0, true)
			for index in range(8):
				var direction := Vector2.from_angle(float(index) * TAU / 8.0)
				_effects.draw_line(
					hit_point + direction * radius * 0.60,
					hit_point + direction * (radius + 11.0),
					hot, 2.0, true
				)


func _resolve_impact_audio_event_id() -> String:
	if _is_fizzle or _is_non_attack:
		return ""
	if _is_support:
		return "asset.refresh"
	if _no_damage:
		return ""
	if _choreography_archetype in [
		"orbital_railgun_salvo", "fighter_strafe_run", "torpedo_spread_breach", "artillery_salvo"
	]:
		return "military.action"
	return "monster.attack"


func _emit_impact_audio_cue() -> void:
	var event_id := _resolve_impact_audio_event_id()
	_last_impact_audio_event_id = event_id
	if event_id.is_empty():
		return
	impact_sound_requested.emit(event_id, _choreography_archetype)
	if not is_inside_tree():
		return
	var host: Node = _audio_host_ref.get_ref() as Node if _audio_host_ref != null else null
	if not is_instance_valid(host):
		var tree := get_tree()
		if tree != null and tree.root != null:
			host = tree.root.find_child("CommercialAudioPresentationHost", true, false)
			if is_instance_valid(host):
				_audio_host_ref = weakref(host)
	if is_instance_valid(host) and host.has_method("emit_presentation_event"):
		host.call("emit_presentation_event", event_id, {
			"source": "combat_attack_stage",
			"archetype": _choreography_archetype,
			"receipt_id": _receipt_id,
		})


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _tween != null and _tween.is_valid():
			_tween.kill()
		if is_instance_valid(_choreography_player):
			_choreography_player.stop()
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
