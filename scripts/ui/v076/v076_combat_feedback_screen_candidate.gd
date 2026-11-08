extends "res://scripts/ui/v075/v075_sample_game_screen.gd"

## Candidate presentation only; inherited rules, controls and intents remain.
const CANDIDATE_PERSISTENCE_TEXT := "章节完成进度自动保存；本局不支持中途存档。"


func _set_v075_chrome() -> void:
	super._set_v075_chrome()
	_ruleset_label.text = "v0.7.5 · 战斗反馈候选"
	%Subtitle.text = "V0.7.5 · 战斗反馈候选"
	%PersistenceNotice.text = CANDIDATE_PERSISTENCE_TEXT


func set_standard_economic_mode(mode: String) -> bool:
	var accepted := super.set_standard_economic_mode(mode)
	if accepted:
		%PersistenceNotice.text = CANDIDATE_PERSISTENCE_TEXT
	return accepted
