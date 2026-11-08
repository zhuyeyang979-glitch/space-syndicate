extends SceneTree
var rows: Array = []
func _init() -> void:
	for path: String in ["res://scripts/v07_semantic/v07_dbg_deck_core.gd", "res://scripts/v07_semantic/v07_unified_card_track_core.gd", "res://scripts/v075/v075_card_definition_registry.gd"]:
		if not ResourceLoader.exists(path):
			rows.append({"path":path,"missing":true})
			continue
		var script: Script = load(path) as Script
		var constants: Dictionary = script.get_script_constant_map()
		for key: Variant in constants.keys():
			var value: Variant = constants.get(key)
			if value is Array or value is Dictionary:
				_visit(value, path + ":" + str(key), 0)
	print("V076_CONST_MUTABILITY_READONLY_CHECK|" + JSON.stringify({"rows":rows,"mutations":0}))
	quit(0)
func _visit(value: Variant, path: String, depth: int) -> void:
	if depth > 2 or rows.size() >= 100:
		return
	if value is Array:
		rows.append({"path":path,"kind":"array","readonly":(value as Array).is_read_only(),"size":(value as Array).size()})
		var index: int = 0
		for child: Variant in value:
			if child is Array or child is Dictionary:
				_visit(child, path + "/" + str(index), depth + 1)
			index += 1
			if index >= 8:
				break
	elif value is Dictionary:
		rows.append({"path":path,"kind":"dictionary","readonly":(value as Dictionary).is_read_only(),"size":(value as Dictionary).size()})
		var index: int = 0
		for key: Variant in (value as Dictionary).keys():
			var child: Variant = (value as Dictionary).get(key)
			if child is Array or child is Dictionary:
				_visit(child, path + "/" + str(key), depth + 1)
			index += 1
			if index >= 8:
				break