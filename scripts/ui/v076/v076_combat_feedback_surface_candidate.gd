extends V075CombatPlayerSurface

## Candidate Main overrides only this Surface script. The original Main,
## native-economic Save V3, source manifests, rules and receipt director stay intact.
const ZeroDamageStageScene := preload(
	"res://scenes/candidates/V076CombatZeroDamageStage.tscn"
)


func _create_combat_observatory_window(
	receipt_id: String,
	cue: Dictionary,
	animation_cue: Dictionary,
	fingerprint: String
) -> PanelContainer:
	var panel := super._create_combat_observatory_window(
		receipt_id, cue, animation_cue, fingerprint
	)
	if panel == null:
		return panel
	# This call is synchronous, before show_presentation_cue schedules play().
	# Replace the new, unplayed visual stage; retain the original Panel and record.
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var original := record.get("attack_stage", null) as Control
	var body := record.get("body", null) as VBoxContainer
	if not is_instance_valid(original) or not is_instance_valid(body):
		return panel
	var stage := ZeroDamageStageScene.instantiate() as V076CombatAttackStage
	if stage == null:
		return panel
	var stage_index := original.get_index()
	stage.name = "ZeroDamageStageCandidate"
	stage.configure_public_monsters(_projection.get("public_monsters", []) as Array)
	body.add_child(stage)
	body.remove_child(original)
	original.queue_free()
	stage.name = "AttackStage"
	body.move_child(stage, stage_index)
	record["attack_stage"] = stage
	_combat_observatory_windows[receipt_id] = record
	return panel

# Bounded visual-only query: do not build the heavy debug snapshot here.
func chapter_result_pending_attack_ids() -> Array[String]:
	var pending: Array[String] = []
	for receipt_id in _combat_observatory_order:
		var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
		if bool(record.get("animation_pending", false)) and _is_attack_observatory_event(str(record.get("event_kind", ""))):
			pending.append(str(receipt_id))
	return pending


func _collapse_completed_automatic_military_window(receipt_id: String) -> void:
	# Leave the truthful final result readable before the chapter feedback modal.
	# The original method rechecks all player window choices after this hold.
	var deadline := Time.get_ticks_usec() + 650000
	while Time.get_ticks_usec() < deadline and is_inside_tree() and not is_queued_for_deletion():
		await get_tree().create_timer(maxf(0.01, float(deadline - Time.get_ticks_usec()) / 1000000.0), true, false, true).timeout
	if is_inside_tree() and not is_queued_for_deletion():
		super._collapse_completed_automatic_military_window(receipt_id)