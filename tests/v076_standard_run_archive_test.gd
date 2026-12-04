extends SceneTree
## Exercise the real standard-slot reader/writer in a disposable test profile.
const Slot := preload("res://scripts/v076/save/v076_standard_run_archive.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var location := ProjectSettings.globalize_path(Slot.SLOT).replace("\\", "/").to_lower()
	if not location.begins_with("e:/spacesyndicatedata/profiles/") or not location.contains("std-slot-qa") or FileAccess.file_exists(Slot.SLOT):
		printerr("STANDARD_SLOT_TEST_REQUIRES_EMPTY_ISOLATED_PROFILE")
		quit(1)
		return
	var record := {"schema":"v075.standard_run.replay.v1", "genesis":{"intent_id":"qa.start","intent_kind":"new_game.start","parameters":{"player_count":4,"seed":123}},
		"trade_id":"fixture".sha256_text(), "actions":[], "tick":0, "cursors":{"boot_intent":1,"session":1,"match":1,"intent":1},
		"clock":{"pending":0,"gated":0,"held":0,"projection":0,"remainder":0}, "witness":{}}
	for domain: String in Slot.DOMAINS:
		record.witness[domain] = domain.sha256_text()
	var errors: Array[String] = []
	if not Slot.save_run(record).accepted or Slot.load_run().get("record") != record:
		errors.append("first save/read")
	record.tick = 1
	record["view"] = {"planet":false,"guide_active":true,"guide_completed":false,"guide_index":3}
	if not Slot.save_run(record).accepted or Slot.load_run().get("record") != record:
		errors.append("replace")
	var original := FileAccess.get_file_as_bytes(Slot.SLOT)
	var invalid_view := record.duplicate(true)
	invalid_view.view.guide_index = -1
	if Slot.save_run(invalid_view).accepted or FileAccess.get_file_as_bytes(Slot.SLOT) != original:
		errors.append("invalid guide state replaced good save")
	var incomplete := record.duplicate(true)
	incomplete.witness.erase("trade")
	if Slot.save_run(incomplete).accepted or FileAccess.get_file_as_bytes(Slot.SLOT) != original:
		errors.append("missing trade fingerprint replaced a good save")
	if original.size() <= Slot.HEADER_BYTES:
		errors.append("slot empty")
	else:
		for offset: int in [8, original.size() - 1]:
			var invalid := original.duplicate()
			invalid[offset] ^= 1
			var file := FileAccess.open(Slot.SLOT, FileAccess.WRITE)
			file.store_buffer(invalid)
			file.close()
			if Slot.load_run().accepted or Slot.save_run(record).accepted or FileAccess.get_file_as_bytes(Slot.SLOT) != invalid:
				errors.append("incompatible/corrupt file was accepted or replaced")
	print("STANDARD_SLOT_DISK|checks=6|failures=", errors)
	quit(0 if errors.is_empty() else 1)
