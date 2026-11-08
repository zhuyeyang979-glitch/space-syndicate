extends RefCounted

func _count_exact_key(value: Variant, expected_key: String) -> int:
	var count := 0
	if value is Dictionary:
		var dictionary := value as Dictionary
		for key_variant in dictionary.keys():
			if str(key_variant) == expected_key:
				count += 1
			count += _count_exact_key(
				dictionary.get(key_variant),
				expected_key
			)
	elif value is Array:
		for child_variant in value as Array:
			count += _count_exact_key(child_variant, expected_key)
	return count


func _count_exact_keys(value: Variant, expected_keys: Array) -> int:
	var count := 0
	for expected_key_variant in expected_keys:
		count += _count_exact_key(value, str(expected_key_variant))
	return count
