extends RefCounted
class_name V076ChapterProgress

const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const ObjectiveAdapter := preload("res://scripts/v076/chapter/v076_chapter_objective_adapter.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const STATE_SCHEMA := "V076ChapterProgressStateV1"
const SAVE_SCHEMA := "V076ChapterProgressSaveV1"
const STATE_FIELDS := ["schema", "catalog_id", "revision", "completed_by_chapter", "granted_unlocks", "progress_fingerprint"]


static func create_state() -> Dictionary:
	return _seal_state({"schema": STATE_SCHEMA, "catalog_id": Catalog.CATALOG_ID, "revision": 0, "completed_by_chapter": {}, "granted_unlocks": {"chapter_ids": [], "role_ids": []}})


static func validation_report(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {"valid": false, "reason_code": "chapter_progress_not_dictionary"}
	var state := value as Dictionary
	if state.size() != STATE_FIELDS.size():
		return {"valid": false, "reason_code": "chapter_progress_fields_invalid"}
	for key in STATE_FIELDS:
		if not state.has(key):
			return {"valid": false, "reason_code": "chapter_progress_fields_invalid"}
	if str(state.get("schema", "")) != STATE_SCHEMA \
		or str(state.get("catalog_id", "")) != Catalog.CATALOG_ID \
		or not state.get("revision") is int \
		or int(state.get("revision", -1)) < 0 \
		or not state.get("completed_by_chapter") is Dictionary \
		or not state.get("granted_unlocks") is Dictionary:
		return {"valid": false, "reason_code": "chapter_progress_context_invalid"}
	var completed := state.get("completed_by_chapter", {}) as Dictionary
	if int(state.get("revision", -1)) != completed.size():
		return {"valid": false, "reason_code": "chapter_progress_exact_once_count_invalid"}
	for chapter_id_variant in completed.keys():
		var chapter_id := str(chapter_id_variant)
		var result_variant: Variant = completed[chapter_id_variant]
		if chapter_id not in Catalog.chapter_ids() \
			or not bool(ObjectiveAdapter.validate_stored_completion(result_variant).get("valid", false)) \
			or str((result_variant as Dictionary).get("chapter_id", "")) != chapter_id:
			return {"valid": false, "reason_code": "chapter_progress_completion_invalid"}
	for chapter_id_variant in completed.keys():
		var chapter := Catalog.definition(str(chapter_id_variant))
		for prerequisite_variant in chapter.get("prerequisite_chapter_ids", []) as Array:
			if not completed.has(str(prerequisite_variant)):
				return {"valid": false, "reason_code": "chapter_progress_prerequisite_not_completed"}
	var expected_unlocks := _unlocks_from_completions(completed)
	if (state.get("granted_unlocks", {}) as Dictionary) != expected_unlocks:
		return {"valid": false, "reason_code": "chapter_progress_unlocks_not_earned"}
	var unsealed := state.duplicate(true)
	unsealed.erase("progress_fingerprint")
	if str(state.get("progress_fingerprint", "")) != Identity.canonical_sha256(unsealed):
		return {"valid": false, "reason_code": "chapter_progress_fingerprint_invalid"}
	return {"valid": true, "reason_code": "chapter_progress_valid"}


static func record_completion(state: Dictionary, completion: Dictionary) -> Dictionary:
	# Root/Main calls this only with the completion produced by its owned
	# objective observer. This local profile does not write gameplay authority.
	if not bool(validation_report(state).get("valid", false)):
		return {"accepted": false, "reason_code": "chapter_progress_invalid", "state": {}}
	if not bool(ObjectiveAdapter.validate_completion(completion).get("valid", false)):
		return {"accepted": false, "reason_code": "chapter_completion_invalid", "state": state.duplicate(true)}
	var chapter_id := str(completion.get("chapter_id", ""))
	var completed := state.get("completed_by_chapter", {}) as Dictionary
	var chapter := Catalog.definition(chapter_id)
	for prerequisite_variant in chapter.get("prerequisite_chapter_ids", []) as Array:
		if not completed.has(str(prerequisite_variant)):
			return {"accepted": false, "reason_code": "chapter_prerequisite_incomplete", "state": state.duplicate(true)}
	if completed.has(chapter_id):
		return {"accepted": true, "reason_code": "chapter_already_completed", "new_completion": false, "state": state.duplicate(true)}
	var next := state.duplicate(true)
	(next.get("completed_by_chapter", {}) as Dictionary)[chapter_id] = completion.duplicate(true)
	next["revision"] = int(state.get("revision", 0)) + 1
	next["granted_unlocks"] = _unlocks_from_completions(next.get("completed_by_chapter", {}) as Dictionary)
	next = _seal_state(next)
	return {"accepted": true, "reason_code": "chapter_completion_recorded", "new_completion": true, "state": next}


static func chapter_access(state: Dictionary, chapter_id: String) -> Dictionary:
	if not bool(validation_report(state).get("valid", false)):
		return {"available": false, "reason_code": "chapter_progress_invalid"}
	var chapter := Catalog.definition(chapter_id)
	if chapter.is_empty():
		return {"available": false, "reason_code": "chapter_not_defined"}
	var completed := state.get("completed_by_chapter", {}) as Dictionary
	for prerequisite_variant in chapter.get("prerequisite_chapter_ids", []) as Array:
		if not completed.has(str(prerequisite_variant)):
			return {"available": false, "reason_code": "chapter_prerequisite_incomplete", "prerequisite_chapter_id": str(prerequisite_variant)}
	return {"available": true, "reason_code": "chapter_available", "already_completed": completed.has(chapter_id)}


static func to_save_state(state: Dictionary) -> Dictionary:
	if not bool(validation_report(state).get("valid", false)):
		return {}
	var result := {"schema": SAVE_SCHEMA, "catalog_id": Catalog.CATALOG_ID, "state": state.duplicate(true)}
	result["save_fingerprint"] = Identity.canonical_sha256(result)
	return result


static func restore_save_state(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {"restored": false, "reason_code": "chapter_save_not_dictionary", "state": {}}
	var saved := value as Dictionary
	if saved.size() != 4 \
		or str(saved.get("schema", "")) != SAVE_SCHEMA \
		or str(saved.get("catalog_id", "")) != Catalog.CATALOG_ID \
		or not saved.get("state") is Dictionary:
		return {"restored": false, "reason_code": "chapter_save_context_invalid", "state": {}}
	var unsealed := saved.duplicate(true)
	unsealed.erase("save_fingerprint")
	if str(saved.get("save_fingerprint", "")) != Identity.canonical_sha256(unsealed) \
		or not bool(validation_report(saved.get("state")).get("valid", false)):
		return {"restored": false, "reason_code": "chapter_save_validation_failed", "state": {}}
	return {"restored": true, "reason_code": "chapter_save_restored", "state": (saved.get("state", {}) as Dictionary).duplicate(true)}


static func _unlocks_from_completions(completed: Dictionary) -> Dictionary:
	var chapters: Array[String] = []
	var roles: Array[String] = []
	for chapter_id_variant in completed.keys():
		var unlocks := Catalog.definition(str(chapter_id_variant)).get("unlock_spec", {}) as Dictionary
		for id_variant in unlocks.get("chapter_ids", []) as Array:
			if str(id_variant) not in chapters:
				chapters.append(str(id_variant))
		for id_variant in unlocks.get("role_ids", []) as Array:
			if str(id_variant) not in roles:
				roles.append(str(id_variant))
	chapters.sort()
	roles.sort()
	return {"chapter_ids": chapters, "role_ids": roles}


static func _seal_state(value: Dictionary) -> Dictionary:
	var result := value.duplicate(true)
	result.erase("progress_fingerprint")
	result["progress_fingerprint"] = Identity.canonical_sha256(result)
	return result
