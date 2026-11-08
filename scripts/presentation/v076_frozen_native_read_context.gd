extends RefCounted

# Data ownership only. This helper owns no rule state, clock, RNG or authority.
# Empty Object-typed containers are rejected because their type metadata can
# otherwise retain a Script/Object dependency despite having no elements.
static func detached_read_only(value: Dictionary) -> Dictionary:
	if not _data_tree(value, false, 0):
		return {}
	var detached: Dictionary = value.duplicate(true)
	_freeze(detached)
	return detached


static func is_frozen_data(value: Variant) -> bool:
	return _data_tree(value, true, 0)


static func is_detachable_data(value: Variant) -> bool:
	return _data_tree(value, false, 0)


static func has_exact_fields(value: Dictionary, fields: Array) -> bool:
	if value.size() != fields.size():
		return false
	for field: String in fields:
		if not value.has(field):
			return false
	return true


static func _data_tree(value: Variant, require_read_only: bool, depth: int) -> bool:
	if depth > 64:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return true
		TYPE_FLOAT:
			return is_finite(float(value))
		TYPE_VECTOR2:
			return (value as Vector2).is_finite()
		TYPE_VECTOR3:
			return (value as Vector3).is_finite()
		TYPE_COLOR:
			var color: Color = value
			return is_finite(color.r) and is_finite(color.g) and is_finite(color.b) and is_finite(color.a)
		TYPE_ARRAY:
			var array: Array = value as Array
			if array.is_typed() and array.get_typed_builtin() == TYPE_OBJECT:
				return false
			if require_read_only and not array.is_read_only():
				return false
			for child: Variant in array:
				if not _data_tree(child, require_read_only, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			var dictionary: Dictionary = value as Dictionary
			if dictionary.is_typed() and (dictionary.get_typed_key_builtin() == TYPE_OBJECT or dictionary.get_typed_value_builtin() == TYPE_OBJECT):
				return false
			if require_read_only and not dictionary.is_read_only():
				return false
			for key: Variant in dictionary.keys():
				if not (key is String) or not _data_tree(dictionary.get(key), require_read_only, depth + 1):
					return false
			return true
	return false


static func _freeze(value: Variant) -> void:
	if value is Array:
		for child: Variant in value as Array:
			_freeze(child)
		(value as Array).make_read_only()
	elif value is Dictionary:
		for child: Variant in (value as Dictionary).values():
			_freeze(child)
		(value as Dictionary).make_read_only()
