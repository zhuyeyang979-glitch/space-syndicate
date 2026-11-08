extends V076CombatAttackStage

## Candidate-only presentation correction. The original Surface owns receipt
## identity, finish callbacks and view lifetime. No owner, RNG or command is read.
## A visible HP transition may be displayed but never infers a damage amount.

const RESULT_EVENTS := [
	"monster_basic_attack", "monster_private_skill_resolved",
	"monster_trample_resolved", "military_region_assault",
	"military_monster_assault", "monster_damaged", "monster_downed",
	"monster_destroyed", "armor_absorbed", "facility_combat_damaged"
]
const AFTERMATH_EVENTS := [
	"monster_damaged", "monster_downed", "monster_destroyed",
	"armor_absorbed", "facility_combat_damaged"
]

var _feedback_kind := "original"
var _result_only_feedback := false
var _public_armor_blocked := false


func play(
	event_kind: String,
	public_payload: Dictionary,
	duration_ms: int = 1500,
	reduced_motion: bool = false
) -> Tween:
	_feedback_kind = classify_public_result(event_kind, public_payload)
	_result_only_feedback = _feedback_kind in ["zero_damage", "attack_strength_only", "allocation_only", "budget_only", "unreported"]
	_public_armor_blocked = _feedback_kind == "zero_damage" and (
		event_kind == "armor_absorbed"
		or (
			public_payload.get("armor_absorbed") is int
			and int(public_payload.get("armor_absorbed")) > 0
		)
	)
	return super.play(event_kind, public_payload, duration_ms, reduced_motion)


func _configure_combatants() -> void:
	super._configure_combatants()
	if _result_only_feedback:
		# Base play() assembles target recoil after this virtual call. Reuse its
		# visual no-recoil/no-flash guard without changing payload.outcome.
		# All affected phase/state/outcome labels are overridden below; this
		# internal guard never labels a valid zero/unknown result as a fizzle.
		_is_fizzle = true


func _set_beam(value: float) -> void:
	if not _result_only_feedback:
		super._set_beam(value)
		return
	# Keep a valid cast and its original duration, but no invented damage hit.
	_beam = value
	_effects.queue_redraw()


func _assign_art(image: TextureRect, facts: Dictionary, military: bool) -> void:
	super._assign_art(image, facts, military)
	var art_path := str(image.get_meta("art_path", ""))
	var is_placeholder := art_path in [
		"res://assets/third_party/commercial/icons/game_icons/source/spaceship.svg",
		"icon.board.target"
	]
	var caption := image.get_node_or_null("CandidatePlaceholderCaption") as Label
	if caption == null and is_placeholder:
		caption = Label.new()
		caption.name = "CandidatePlaceholderCaption"
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		caption.offset_top = -14.0
		caption.offset_bottom = 0.0
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size", 10)
		caption.add_theme_color_override("font_color", Color("#d4e1e8"))
		caption.add_theme_color_override("font_outline_color", Color("#061018"))
		caption.add_theme_constant_override("outline_size", 2)
		caption.text = "示意占位"
		image.add_child(caption)
	if caption != null:
		caption.visible = is_placeholder


func _show_impact() -> void:
	if not _result_only_feedback:
		super._show_impact()
		return
	_windup = 0.0
	_set_impact(0.0)
	_set_flash(0.0)
	_damage.visible = false
	_damage.text = ""
	var text := "伤害未公开"
	if _feedback_kind == "zero_damage":
		text = "装甲抵挡" if _public_armor_blocked else "未造成伤害"
	_set_phase(text, "no_damage" if _feedback_kind == "zero_damage" else "result_only")


func _show_state() -> void:
	var region_result := _military_region_target_result_text()
	if not region_result.is_empty():
		_target_state.text = region_result
		_set_phase("状态更新", "state")
		return
	if not _result_only_feedback:
		super._show_state()
		return
	# These explicit facts are displayed verbatim, never used to classify damage.
	if not _hp_transition.is_empty():
		_target_hp.value = float(_hp_transition.get("after"))
		_target_state.text = "HP %d/%d" % [
			int(_hp_transition.get("after")), int(_hp_transition.get("max_hp"))
		]
	elif _valid_nonnegative_int(_payload, "damage_after"):
		_target_state.text = "损伤 %d" % int(_payload.get("damage_after"))
	elif _payload.has("status"):
		_target_state.text = _status_text(str(_payload.get("status")))
	elif _payload.has("facility_damage_state"):
		_target_state.text = _status_text(str(_payload.get("facility_damage_state")))
	elif _feedback_kind == "zero_damage":
		_target_state.text = "装甲抵挡 · 未造成伤害" if _public_armor_blocked else "未造成伤害"
	else:
		_target_state.text = "伤害未公开"
	_set_phase("状态更新", "state")


func _settle_visuals() -> void:
	super._settle_visuals()
	if not _result_only_feedback:
		return
	if _feedback_kind == "zero_damage":
		_outcome.text = (
			"装甲抵挡 · 伤害 0 · 已结算"
			if _public_armor_blocked else "未造成伤害 · 已结算"
		)
	elif _feedback_kind == "attack_strength_only":
		_outcome.text = "攻击强度 %d · 等待公开结果" % int(_payload.get("damage_amount"))
	elif _feedback_kind == "allocation_only":
		_outcome.text = "已分配 %d · 等待设施结果" % int(_payload.get("allocated_damage"))
	elif _feedback_kind == "budget_only":
		_outcome.text = "攻击预算 %d · 伤害未公开" % int(_payload.get("region_damage_budget"))
	elif bool(_payload.get("destroyed", false)) or str(_payload.get("status", "")) in ["downed", "destroyed"]:
		_outcome.text = "目标已击倒 · 伤害未公开"
	else:
		_outcome.text = "行动已结算 · 伤害未公开"


func presentation_snapshot() -> Dictionary:
	var result := super.presentation_snapshot()
	if _result_only_feedback:
		result["visual_motion_mode"] = "combatant_cast_public_result_state"
	result["public_result_feedback_candidate"] = true
	result["public_result_feedback_kind"] = _feedback_kind
	result["public_armor_blocked"] = _public_armor_blocked
	result["damage_inferred_from_hp"] = false
	result["region_budget_displayed_as_damage"] = false
	return result


static func classify_public_result(event_kind: String, payload: Dictionary) -> String:
	if event_kind not in RESULT_EVENTS:
		return "original"
	if str(payload.get("outcome", "")) == "fizzled":
		return "original"
	if str(payload.get("public_effect_id", "")) in [
		"combat.effect.self_heal", "combat.effect.self_armor_gain"
	]:
		return "original"
	var committed_aftermath := (
		event_kind in AFTERMATH_EVENTS
		or str(payload.get("outcome", "")) == "resolved"
	)
	if payload.get("damage_amount") is int and int(payload.get("damage_amount")) >= 0:
		var amount := int(payload.get("damage_amount"))
		if amount > 0:
			return "original" if committed_aftermath else "attack_strength_only"
		if committed_aftermath:
			return "zero_damage"
	if (
		payload.get("region_damage_budget") is int
		and int(payload.get("region_damage_budget")) >= 0
	):
		return "budget_only"
	# Trample allocated_damage is a sum of allocated facility damage intents,
	# not committed HP damage (V075MonsterTrampleCore._allocate_budget).
	if payload.get("allocated_damage") is int and int(payload.get("allocated_damage")) >= 0:
		return "allocation_only"
	# An intention or cast with zero is not committed zero-damage evidence.
	# Missing/invalid damage stays unknown even if public HP happens to exist.
	return "unreported"

func _military_region_target_result_text() -> String:
	# The military receipt's status=withdrawn describes the source army.
	# It cannot turn the target region/facilities into a "withdrawn" combatant.
	if _event_kind != "military_region_assault" or str(_payload.get("status", "")) != "withdrawn" \
		or str(_payload.get("outcome", "")) == "fizzled":
		return ""
	if not _hp_transition.is_empty() or _valid_nonnegative_int(_payload, "damage_after"):
		return ""
	if _payload.has("facility_damage_state"):
		return _status_text(str(_payload.get("facility_damage_state")))
	if _feedback_kind == "original" and str(_payload.get("outcome", "")) == "resolved" \
		and _valid_nonnegative_int(_payload, "damage_amount"):
		return "设施总伤害 %d" % int(_payload.get("damage_amount"))
	if _feedback_kind == "zero_damage":
		return "未造成设施伤害"
	return "设施伤害未公开"