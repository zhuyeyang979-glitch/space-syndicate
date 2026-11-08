# ISOLATED / NOT REGISTERED / NOT EXECUTED. A trusted callable supplies the
# fixed-path handle; the separately reviewed integration still supplies null.
@tool
extends RefCounted

const ALLOWED_PATH := "res://scripts/ui/v075/v075_sample_game_screen.gd"
const MAX_BYTES := 2097152
const MAX_CHUNK_BYTES := 65536

var _normalize: Callable
var _opener: Callable

func _init(normalize: Callable, opener: Callable) -> void:
	_normalize = normalize
	_opener = opener

static func bounded_integer(value: Variant, maximum: int) -> Variant:
	if typeof(value) == TYPE_INT:
		if value < 0 or value > maximum:
			return null
		return value
	if typeof(value) == TYPE_FLOAT:
		if not is_finite(value) or value < 0.0 or value > float(maximum) or floor(value) != value:
			return null
		return int(value)
	return null

static func buffer_digest(bytes: PackedByteArray) -> Variant:
	var hash := HashingContext.new()
	if hash.start(HashingContext.HASH_SHA256) != OK:
		return null
	# Godot's update rejects an empty buffer; finish is valid without update.
	if not bytes.is_empty() and hash.update(bytes) != OK:
		return null
	var digest := hash.finish()
	if digest.size() != 32:
		return null
	return digest.hex_encode()

static func checked_end(offset: int, length: int, size: int) -> Variant:
	if offset < 0 or length <= 0 or size < 0 or offset > size:
		return null
	return mini(offset + length, size)

func read_range(arguments: Dictionary) -> Dictionary:
	if not _normalize.is_valid() or not _opener.is_valid():
		return {"ok": false, "error": "path_check_unavailable"}
	for key in arguments.keys():
		if typeof(key) != TYPE_STRING or key not in ["path", "offset", "length"]:
			return {"ok": false, "error": "invalid_arguments"}
	if typeof(arguments.get("path")) != TYPE_STRING or arguments["path"] != ALLOWED_PATH:
		return {"ok": false, "error": "path_denied"}
	var normalized: Variant = _normalize.call(arguments["path"])
	if not normalized is String or normalized != ALLOWED_PATH:
		return {"ok": false, "error": "path_denied"}
	var offset_value: Variant = bounded_integer(arguments.get("offset"), MAX_BYTES)
	var length_value: Variant = bounded_integer(arguments.get("length"), MAX_CHUNK_BYTES)
	if offset_value == null or length_value == null or length_value == 0:
		return {"ok": false, "error": "invalid_range"}
	var offset: int = offset_value
	var length: int = length_value
	var opened: Variant = _opener.call(ALLOWED_PATH)
	if not opened is FileAccess:
		return {"ok": false, "error": "open_unavailable"}
	var file := opened as FileAccess
	var size := file.get_length()
	if size < 0 or size > MAX_BYTES:
		return {"ok": false, "error": "size_limit"}
	var end_value: Variant = checked_end(offset, length, size)
	if end_value == null:
		return {"ok": false, "error": "invalid_range"}
	var bytes := file.get_buffer(size)
	if bytes.size() != size:
		return {"ok": false, "error": "short_read"}
	if file.get_length() != size:
		return {"ok": false, "error": "length_changed"}
	if bytes.has(0) or bytes.get_string_from_utf8().to_utf8_buffer() != bytes:
		return {"ok": false, "error": "not_utf8_text"}
	var digest: Variant = buffer_digest(bytes)
	if digest == null:
		return {"ok": false, "error": "hash_failed"}
	var end: int = end_value
	var segment := bytes.slice(offset, end)
	var encoded := "" if segment.is_empty() else Marshalls.raw_to_base64(segment)
	return {"ok": true, "path": ALLOWED_PATH, "offset": offset, "length": segment.size(), "total_bytes": size, "sha256": digest, "eof": end == size, "data_base64": encoded}
