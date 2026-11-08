extends SceneTree
const Actual := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const Context := preload("res://scripts/presentation/v076_ai_available_query_context.gd")
var report: Dictionary = {"programs": [], "input_fields": [], "first_rejection": {}}
func _init() -> void:
	call_deferred("_run")
func _reject(kind: String, program: String, key: String, type_name: String) -> void:
	if (report.first_rejection as Dictionary).is_empty():
		report.first_rejection = {"reason": kind, "program": program, "key": key, "type": type_name}
func _run() -> void:
	var host := Node.new()
	root.add_child(host)
	var owner: Node = Actual.new()
	var combat: Node = Combat.new()
	host.add_child(owner)
	host.add_child(combat)
	var bound: Dictionary = owner.call("bind_combat_owner", combat) as Dictionary
	var started: Dictionary = owner.call("start_new_game", 8, 901626424, true, false,
		{"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}) as Dictionary
	report["bind_reason_code"] = str(bound.get("reason_code", ""))
	report["start_reason_code"] = str(started.get("reason_code", ""))
	report["start_accepted"] = bool(bound.get("accepted", false)) and bool(started.get("accepted", false))
	if not bool(report.start_accepted):
		print("V076_AVAILABLE_ELIGIBILITY_METADATA|" + JSON.stringify(report))
		host.free()
		quit(1)
		return
	owner.set("_v076_ai_available_read_scope_enabled", true)
	var ids: Array = owner.get("_player_ids") as Array
	var actor: String = str(ids[1])
	var legal: Array = owner.call("_auto_legal_actions", actor) as Array
	owner.call("_clear_v075_submission_caches")
	var queue: Array = (owner.get("_queued_by_player") as Dictionary).get(actor, []) as Array
	report["native_owner"] = Context._native_owner(owner)
	var programs: Array = Context._programs(owner)
	for row: Array in programs:
		var program: Script = row[0] as Script
		var item: Dictionary = {"expected_path": row[1], "non_null": program != null, "const_rejections": []}
		if program == null:
			_reject("program_null", str(row[1]), "", "Nil")
			(report.programs as Array).append(item)
			continue
		item["actual_path"] = program.resource_path
		item["identity_match"] = is_same(program, load(row[1]))
		item["path_match"] = program.resource_path == row[1]
		var source: String = program.source_code
		if row[1] == "res://scripts/presentation/v076_ai_available_query_context.gd":
			var self_constants: Dictionary = program.get_script_constant_map()
			var self_digest: String = str(self_constants.get("_SELF_SOURCE_DIGEST", ""))
			source = source.replace('const _SELF_SOURCE_DIGEST := "%s"' % self_digest, 'const _SELF_SOURCE_DIGEST := ""')
		item["source_match"] = source.sha256_text().to_upper() == row[2]
		if not bool(item.identity_match) or not bool(item.path_match):
			_reject("program_identity_or_path", str(row[1]), "", "Script")
		elif not bool(item.source_match):
			_reject("program_source_digest", str(row[1]), "", "Script")
		var constants: Dictionary = program.get_script_constant_map()
		for key: Variant in constants:
			var value: Variant = constants[key]
			var accepted: bool = Context._known_import(str(row[1]), str(key), value as Object) if value is Object else Context._plain(value)
			if not accepted:
				var type_name: String = type_string(typeof(value))
				var rejected: Dictionary = {"key": str(key), "type": type_name, "object_is_script": value is Script, "reason": "unknown_object_identity" if value is Object else "unsupported_or_callback_data"}
				if value is Script:
					var inner_script: Script = value as Script
					var inner_source: String = inner_script.source_code
					rejected["script_path"] = inner_script.resource_path
					rejected["script_source_chars"] = inner_source.length()
					rejected["script_source_sha256"] = inner_source.sha256_text().to_upper()
				(item.const_rejections as Array).append(rejected)
				_reject("const_known_import" if value is Object else "const_plain", str(row[1]), str(key), type_name)
		(report.programs as Array).append(item)
	var bindings: Dictionary = owner.get("_dbg_by_player") as Dictionary
	var dbg: RefCounted = bindings.get(actor) as RefCounted
	var expected_dbg: Script = load("res://scripts/v07_semantic/v07_dbg_deck_core.gd") as Script
	report["native_dbg"] = dbg != null and is_same(dbg.get_script(), expected_dbg)
	var state: Dictionary = dbg.get("_state") as Dictionary if dbg != null else {}
	var fields: Dictionary = {"queue": queue, "legal": legal, "asset": owner.get("_asset_state"), "facility_slots": owner.get("_facility_slots"),
		"dbg_state": state, "card_cache": owner.get("_v075_submission_card_cache"), "affordability_cache": owner.get("_v075_ai_submission_asset_preview_cache"),
		"diagnostics": owner.get("_combat_projection_performance"), "commodity_policy": owner.get("_v076_commodity_policy"), "batch": owner.get("_batch_number")}
	for key: String in fields:
		var value: Variant = fields[key]
		var plain: bool = Context._plain(value)
		(report.input_fields as Array).append({"key": key, "type": type_string(typeof(value)), "plain": plain})
		if not plain:
			_reject("input_plain", "Owner/Native", key, type_string(typeof(value)))
	var commodities: Variant = state.get("commodity_inventory", [])
	report["commodity_branch_empty"] = commodities is Array and (commodities as Array).is_empty()
	report["sources_and_policy_match"] = Context._sources_and_policy_match(programs)
	report["eligible"] = Context._eligible(owner, actor, queue, legal)
	print("V076_AVAILABLE_ELIGIBILITY_METADATA|" + JSON.stringify(report))
	host.free()
	quit(0)
