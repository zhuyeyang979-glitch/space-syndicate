extends RefCounted
## One private standard-game slot. The old slot remains authoritative until rename succeeds.

const MAGIC := "SSSTD001"
const VERSION := 4
const SLOT := "user://standard_run/current.save"
const MAX_PAYLOAD_BYTES := 16 * 1024 * 1024
const HEADER_BYTES := 44 # 8-byte format marker, 32-bit version, SHA-256
const MAX_ACTIONS := 100000
const MAX_TICKS := 2000000
const DOMAINS := ["kernel", "map", "lifecycle", "hands", "wallets", "track", "assets", "facilities", "trade", "goods", "combat"]
const ACTIONS := ["track.acquire", "track.set_stance", "card.queue", "commodity.queue",
	"merge.commodity", "queue.reorder", "queue.remove", "submission.lock", "merge.normal",
	"maintenance.finish", "combat.military_mission.select", "combat.monster_private_skill.request"]

static func valid_record(record: Dictionary) -> bool:
	if record.size() != (9 if record.has("view") else 8) or record.get("schema") != "v075.standard_run.replay.v1":
		return false
	if not record.get("genesis") is Dictionary or not record.get("actions") is Array:
		return false
	if not record.get("tick") is int or record.tick < 0 or record.tick > MAX_TICKS:
		return false
	if not record.get("cursors") is Dictionary or not record.get("clock") is Dictionary:
		return false
	if not record.get("witness") is Dictionary or record.witness.size() != DOMAINS.size():
		return false
	for key: String in DOMAINS:
		var hash_value: Variant = record.witness.get(key)
		if not hash_value is String or hash_value.length() != 64 or not hash_value.is_valid_hex_number(false):
			return false
	if record.has("view") and not valid_view(record.view):
		return false
	var trade_id: Variant = record.get("trade_id")
	if not trade_id is String or trade_id.length() != 64 or not trade_id.is_valid_hex_number(false):
		return false
	var genesis: Dictionary = record.genesis
	if genesis.get("intent_kind") != "new_game.start" or not genesis.get("parameters") is Dictionary:
		return false
	var params: Dictionary = genesis.parameters
	if not params.get("player_count") is int or params.player_count < 2 or params.player_count > 8:
		return false
	if not genesis.get("intent_id") is String or genesis.intent_id.is_empty():
		return false
	if not params.get("seed") is int or record.actions.size() > MAX_ACTIONS:
		return false
	for key in ["intent", "session", "match", "boot_intent"]:
		if not record.cursors.get(key) is int or record.cursors[key] < (0 if key == "intent" else 1):
			return false
	for key in ["remainder", "pending", "gated", "held", "projection"]:
		if not record.clock.get(key) is int or record.clock[key] < 0:
			return false
	if record.clock.remainder >= 50000 or record.clock.gated > record.clock.pending:
		return false
	var previous_tick := 0
	for row: Variant in record.actions:
		if not row is Dictionary or not row.get("tick") is int:
			return false
		if row.tick < previous_tick or row.tick > record.tick:
			return false
		previous_tick = row.tick
		if row.has("issued"):
			if row.size() != 2 or not row.issued is int or row.issued <= 0 or row.issued > record.cursors.intent:
				return false
			continue
		if not row.get("intent") is Dictionary:
			return false
		var intent: Dictionary = row.intent
		if not intent.get("intent_id") is String or intent.intent_id.is_empty() or not intent.get("parameters") is Dictionary:
			return false
		if not row.get("accepted") is bool or not row.get("reason") is String:
			return false
		if intent.get("intent_kind") not in ACTIONS:
			return false
	return record.cursors.boot_intent <= record.cursors.intent

static func valid_view(view: Variant) -> bool:
	return view is Dictionary and view.size() == 4 and view.get("planet") is bool \
		and view.get("guide_active") is bool and view.get("guide_completed") is bool \
		and view.get("guide_index") is int and view.guide_index >= -1 and view.guide_index <= 100 \
		and (not view.guide_active or (view.guide_index >= 0 and not view.guide_completed))

static func _failed(reason: String) -> Dictionary:
	return {"accepted": false, "reason_code": reason}

static func _hash(bytes: PackedByteArray) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish()

static func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failed("standard_save_unavailable")
	var length := file.get_length()
	if length <= HEADER_BYTES or length > HEADER_BYTES + MAX_PAYLOAD_BYTES:
		return _failed("standard_save_length_invalid")
	if file.get_buffer(8).get_string_from_ascii() != MAGIC or file.get_32() != VERSION:
		return _failed("standard_save_version_incompatible")
	var expected := file.get_buffer(32)
	var payload := file.get_buffer(length - HEADER_BYTES)
	if payload.size() != length - HEADER_BYTES or _hash(payload) != expected:
		return _failed("standard_save_checksum_invalid")
	var decoded: Variant = bytes_to_var(payload)
	if not decoded is Dictionary or not valid_record(decoded):
		return _failed("standard_save_record_invalid")
	return {"accepted": true, "record": decoded, "digest": expected.hex_encode()}

static func load_run() -> Dictionary:
	return _read(SLOT)

static func save_run(record: Dictionary) -> Dictionary:
	if not valid_record(record):
		return _failed("standard_save_record_invalid")
	var payload := var_to_bytes(record)
	if payload.size() > MAX_PAYLOAD_BYTES:
		return _failed("standard_save_too_large")
	var digest := _hash(payload)
	var old_digest := ""
	if FileAccess.file_exists(SLOT):
		var old := load_run()
		if not old.accepted:
			return old
		old_digest = old.digest
		if old_digest == digest.hex_encode():
			return {"accepted": true, "reason_code": "standard_save_unchanged"}
	var dest := ProjectSettings.globalize_path(SLOT)
	if DirAccess.make_dir_recursive_absolute(dest.get_base_dir()) != OK:
		return _failed("standard_save_directory_failed")
	var pending := dest + ".pending-" + str(OS.get_process_id())
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return _failed("standard_save_write_failed")
	file.store_buffer(MAGIC.to_ascii_buffer())
	file.store_32(VERSION)
	file.store_buffer(digest)
	file.store_buffer(payload)
	file.flush()
	var err := file.get_error()
	file.close()
	var check := _read(pending)
	if err != OK or not check.accepted or check.digest != digest.hex_encode():
		DirAccess.remove_absolute(pending)
		return _failed("standard_save_verify_failed")
	var same_destination: bool = not FileAccess.file_exists(SLOT) if old_digest.is_empty() else _read(SLOT).get("digest", "") == old_digest
	if not same_destination or DirAccess.rename_absolute(pending, dest) != OK:
		DirAccess.remove_absolute(pending)
		return _failed("standard_save_replace_failed")
	return {"accepted": true, "reason_code": "standard_save_written", "digest": digest.hex_encode()}
