extends RefCounted

## Isolated pure-data boundary. No scene, Owner, asset, cash, or DBG writes.
## This file deliberately rejects floats and objects at authority boundaries.

static func closed(value: Variant, fields: Array) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var row: Dictionary = value
	if row.size() != fields.size():
		return false
	for field in fields:
		if not row.has(field):
			return false
	return pure(row)


static func pure(value: Variant) -> bool:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return true
		TYPE_ARRAY:
			for entry in value:
				if not pure(entry):
					return false
			return true
		TYPE_DICTIONARY:
			for key in value:
				if typeof(key) != TYPE_STRING or not pure(value[key]):
					return false
			return true
	return false


static func integer(value: Variant, minimum: int, maximum: int = 1000000000) -> bool:
	return typeof(value) == TYPE_INT and value >= minimum and value <= maximum


static func identifier(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING and not value.is_empty() and value.length() <= 256


static func string_list(value: Variant, allow_empty: bool = false) -> bool:
	if typeof(value) != TYPE_ARRAY or (not allow_empty and value.is_empty()):
		return false
	var seen: Dictionary = {}
	for entry in value:
		if not identifier(entry) or seen.has(entry):
			return false
		seen[entry] = true
	return true


static func canonical(value: Variant) -> String:
	if not pure(value):
		return ""
	if typeof(value) == TYPE_DICTIONARY:
		var keys: Array = value.keys()
		keys.sort()
		var fields: PackedStringArray = []
		for key in keys:
			fields.append(JSON.stringify(key) + ":" + canonical(value[key]))
		return "{" + ",".join(fields) + "}"
	if typeof(value) == TYPE_ARRAY:
		var entries: PackedStringArray = []
		for entry in value:
			entries.append(canonical(entry))
		return "[" + ",".join(entries) + "]"
	return JSON.stringify(value)


static func fingerprint(value: Variant) -> String:
	var encoded := canonical(value)
	return encoded.sha256_text() if not encoded.is_empty() else ""


static func outcome(accepted: bool, reason_code: String, payload: Dictionary = {}) -> Dictionary:
	var result := payload.duplicate(true)
	result["accepted"] = accepted
	result["reason_code"] = reason_code
	result["replayed"] = false
	return result


static func replay(result: Dictionary) -> Dictionary:
	var copy := result.duplicate(true)
	copy["replayed"] = true
	return copy


static func zero_colors(colors: Array) -> Dictionary:
	var result: Dictionary = {}
	for color in colors:
		result[color] = 0
	return result


@warning_ignore("integer_division")
static func quotient(numerator: int, denominator: int) -> int:
	return numerator / denominator
