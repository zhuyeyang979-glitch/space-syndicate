extends RefCounted

const NativeArrangementScript := preload("res://scripts/ui/v075/v075_public_action_arrangement.gd")
const NativeParallelScript := preload("res://scripts/presentation/v076_parallel_public_resolution_lanes.gd")
const PARALLEL_TRACE_ROW_LIMIT := 32
# Diagnostic-only read access. No Object retained, signal connection, playback,
# timer, authority write, receipt finish/cancel, or tree mutation.

const COUNT_FIELDS := {
	"card_queued": "_card_table_presentation_queued_count",
	"card_finished": "_card_table_presentation_finished_count",
	"surface_started": "_card_table_presentation_surface_started_count",
	"surface_finished": "_card_table_presentation_surface_finished_count",
	"final_presented": "_pending_final_settlement_present_count",
	"final_cancelled": "_pending_final_settlement_cancel_count",
	"final_timeouts": "_pending_final_settlement_timeout_count",
}
const SIZE_FIELDS := {
	"card_active": "_card_table_presentation_active_receipts",
	"surface_tokens": "_card_table_presentation_surface_receipt_by_token",
	"facility_active": "_facility_animation_active_receipts",
	"track_active": "_track_animation_active_receipts",
	"track_scroll_sequences": "_track_animation_receipt_by_scroll_sequence",
	"combat_active": "_combat_animation_active_receipts",
	"deck_acquisition_pending": "_pending_deck_acquisition_contexts",
	"deck_discard_pending": "_pending_deck_discard_receipts",
	"deck_deferred": "_deferred_deck_lifecycle_receipts",
}
const ARRANGEMENT_SIZES := {
	"arrangement_source_pending": "_pending_source_transitions",
	"arrangement_source_inflight": "_inflight_source_transition_card_ids",
	"arrangement_anchor_pending": "_pending_anchor_transitions",
	"arrangement_anchor_inflight": "_inflight_anchor_transition_ids",
	"arrangement_transition_active": "_active_transition_records",
	"arrangement_resolution_queued": "_resolution_receipt_queue",
}

static func count_sample(screen: Control) -> Dictionary:
	var row: Dictionary = {}
	if not is_instance_valid(screen):
		return row
	for key: String in COUNT_FIELDS:
		row[key] = int(screen.get(COUNT_FIELDS[key]))
	for key: String in SIZE_FIELDS:
		row[key] = _size(screen.get(SIZE_FIELDS[key]))
	row["final_pending"] = _size(screen.get("_pending_final_settlement"))
	var arrangement: Object = screen.get("_central_public_action_arrangement") as Object
	if is_instance_valid(arrangement):
		for key: String in ARRANGEMENT_SIZES:
			row[key] = _size(arrangement.get(ARRANGEMENT_SIZES[key]))
		row["arrangement_terminal_count"] = int(arrangement.get("_resolution_terminal_count"))
		row["arrangement_prestart_failures"] = int(arrangement.get("_resolution_prestart_failure_count"))
		var module: Object = _native_parallel_module(arrangement)
		if is_instance_valid(module):
			var waiting: Array = module.get("_waiting") as Array
			var records: Dictionary = module.get("_records") as Dictionary
			row["arrangement_legacy_resolution_queued"] = row["arrangement_resolution_queued"]
			row["arrangement_resolution_queued"] = waiting.size() + maxi(0, records.size() - 1)
			row["parallel_waiting_count"] = waiting.size()
			row["parallel_active_count"] = records.size()
			row["parallel_peak_active"] = int(module.get("_peak_active"))
			row["parallel_window_active"] = bool(module.get("_window_active"))
			row["parallel_head_receipt_id"] = _head_id(waiting)
	var director: Object = screen.get("_presentation_animation_director") as Object
	if is_instance_valid(director):
		row["director_queued"] = _size(director.get("_queued_cues"))
	return row

static func edge_sample(screen: Control, human_observer: RefCounted) -> Dictionary:
	var row: Dictionary = {
		"wall_msec": Time.get_ticks_msec(),
		"process_frame": Engine.get_process_frames(),
		"frames_drawn": Engine.get_frames_drawn(),
		"counts": count_sample(screen),
		"writes_authority": false,
	}
	if not is_instance_valid(screen):
		row["screen_valid"] = false
		return row
	row["screen_valid"] = true
	row["screen_pacing_multiplier"] = int(screen.get("_pacing_multiplier"))
	row["final_active_receipt_id"] = str(screen.get("_final_settlement_active_receipt_id"))
	row["deck_serial_active_receipt_id"] = str(screen.get("_deck_lifecycle_serial_active_receipt_id"))
	var identities: Dictionary = {}
	for key: String in SIZE_FIELDS:
		identities[key] = _identity_rows(screen.get(SIZE_FIELDS[key]))
	row["component_active_identities"] = identities
	var arrangement: Object = screen.get("_central_public_action_arrangement") as Object
	if is_instance_valid(arrangement):
		row["arrangement_stage"] = str(arrangement.get("_resolution_stage"))
		row["arrangement_generation"] = int(arrangement.get("_resolution_generation"))
		row["arrangement_window_active"] = bool(arrangement.get("_resolution_window_active"))
		var current: Dictionary = arrangement.get("_resolution_current_receipt") as Dictionary
		row["arrangement_current_receipt_id"] = str(current.get("presentation_receipt_id", ""))
		var sources: Dictionary = arrangement.get("_pending_source_transitions") as Dictionary
		var pending_sources: Array[Dictionary] = []
		for card_variant: Variant in sources:
			var source: Dictionary = sources[card_variant] as Dictionary
			var rect: Rect2 = source.get("source_rect", Rect2())
			pending_sources.append({"card_instance_id": str(card_variant), "transition_id": str(source.get("transition_id", "")), "registered_msec": int(source.get("registered_msec", -1)), "source_rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y]})
		row["arrangement_pending_sources"] = pending_sources
	var director: Object = screen.get("_presentation_animation_director") as Object
	if is_instance_valid(director):
		var cues: Array = director.get("_queued_cues") as Array
		var groups: Dictionary = {}
		for cue_variant: Variant in cues:
			if not cue_variant is Dictionary:
				continue
			var cue: Dictionary = cue_variant as Dictionary
			var cue_id: String = str(cue.get("cue_id", ""))
			if not groups.has(cue_id):
				groups[cue_id] = []
			var group: Array = groups[cue_id] as Array
			group.append({"receipt_id": str(cue.get("receipt_id", "")), "receipt_kind": str(cue.get("receipt_kind", "")), "duration_ms": int(cue.get("duration_ms", -1)), "receipt_fingerprint": str(cue.get("receipt_fingerprint", ""))})
		row["director_queued_by_cue_id"] = groups
	var map_view: Object = screen.call("_combat_map_view") as Object
	if is_instance_valid(map_view) and map_view.has_method("facility_lifecycle_trace_snapshot"):
		row["facility_lifecycle_trace"] = map_view.call("facility_lifecycle_trace_snapshot", 4096)
	var lineage: Dictionary = screen.get("_card_table_public_play_lineage_by_token") as Dictionary
	row["card_public_play_lineage_by_token"] = lineage.duplicate(true)
	row["original_accepted_card_bindings"] = _accepted_sources(human_observer)
	row["parallel_resource_edge"] = resource_edge_sample(screen)
	return row

static func _size(value: Variant) -> int:
	if value is Dictionary:
		return (value as Dictionary).size()
	if value is Array:
		return (value as Array).size()
	return -1

static func _identity_rows(value: Variant) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if value is Dictionary:
		var mapping: Dictionary = value as Dictionary
		for key: Variant in mapping:
			var mapped: Variant = mapping[key]
			var identity: String = ""
			if mapped is String:
				identity = str(mapped)
			elif mapped is Dictionary:
				var entry: Dictionary = mapped as Dictionary
				identity = str(entry.get("receipt_id", entry.get("presentation_receipt_id", entry.get("id", ""))))
			rows.append({"key": str(key), "receipt_id": identity})
	elif value is Array:
		for item: Variant in value as Array:
			if item is Dictionary:
				var entry: Dictionary = item as Dictionary
				rows.append({"receipt_id": str(entry.get("receipt_id", entry.get("presentation_receipt_id", "")))})
	return rows

static func _accepted_sources(observer: RefCounted) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not is_instance_valid(observer):
		return rows
	var events: Array = observer.get("events") as Array
	var intents: Dictionary = observer.get("intents") as Dictionary
	for event_variant: Variant in events:
		if not event_variant is Dictionary:
			continue
		var event: Dictionary = event_variant as Dictionary
		if str(event.get("channel", "")) != "application_receipts":
			continue
		var receipt: Dictionary = event.get("payload", {}) as Dictionary
		if receipt.get("accepted") != true or str(receipt.get("intent_kind", "")) != "card.queue":
			continue
		var binding: Dictionary = receipt.get("binding", {}) as Dictionary
		var intent_id: String = str(receipt.get("intent_id", ""))
		var original_event: Dictionary = intents.get(intent_id, {}) as Dictionary
		var original_intent: Dictionary = original_event.get("payload", {}) as Dictionary
		var original_parameters: Dictionary = original_intent.get("parameters", {}) as Dictionary
		var action_id: String = str(binding.get("action_id", ""))
		rows.append({"intent_id": intent_id, "action_id": action_id, "binding_card_instance_id": str(binding.get("card_instance_id", "")), "original_intent_card_instance_id": str(original_parameters.get("card_instance_id", "")), "expected_public_transition_id": "public.card." + action_id.sha256_text().substr(0, 20), "binding": binding.duplicate(true), "observer_sequence": int(event.get("sequence", -1))})
	return rows


static func _native_parallel_module(arrangement: Object) -> Object:
	# Unknown/derived adapters retain the original legacy counts, never fake 0.
	if not is_instance_valid(arrangement) or arrangement.get_script() != NativeArrangementScript:
		return null
	if not bool(arrangement.get("_parallel_public_lanes_enabled")):
		return null
	var module: Object = arrangement.get("_parallel_public_lanes") as Object
	if not is_instance_valid(module) or module.get_script() != NativeParallelScript:
		return null
	return module


static func _head_id(waiting: Array) -> String:
	if waiting.is_empty() or not (waiting[0] is Dictionary):
		return ""
	var value: Variant = (waiting[0] as Dictionary).get("presentation_receipt_id")
	return value if typeof(value) == TYPE_STRING and value.length() <= 4096 else "UNSUPPORTED_OR_OVERSIZE_PUBLIC_ID"


static func _public_strings(source: Dictionary, keys: Array[String]) -> Dictionary:
	var result: Dictionary = {}
	for key: String in keys:
		if not source.has(key):
			continue
		var value: Variant = source[key]
		if typeof(value) == TYPE_STRING and value.length() <= 4096:
			result[key] = value
		else:
			result[key + "_unsupported_or_oversize"] = true
	return result


static func resource_edge_sample(screen: Control) -> Dictionary:
	# Called at original begin/end and only existing count-change edges. It reads
	# selected public scalar fields, not receipts, state copies or full debug DTOs.
	var row: Dictionary = {"schema": "V076NativeParallelResourceEdgeV1", "diagnostic_only": true,
		"authority_or_finish_actions": false, "row_limit": PARALLEL_TRACE_ROW_LIMIT}
	if not is_instance_valid(screen):
		row["adapter"] = "SCREEN_UNAVAILABLE"
		return row
	var arrangement: Object = screen.get("_central_public_action_arrangement") as Object
	var module: Object = _native_parallel_module(arrangement)
	if not is_instance_valid(module):
		row["adapter"] = "LEGACY_OR_UNKNOWN_OR_DISABLED_OR_DERIVED"
		return row
	row["adapter"] = "EXACT_NATIVE_PARALLEL"
	var waiting: Array = module.get("_waiting") as Array
	var records: Dictionary = module.get("_records") as Dictionary
	var resources: Dictionary = module.get("_resources") as Dictionary
	row["waiting_count"] = waiting.size()
	row["active_count"] = records.size()
	row["peak_actual"] = int(module.get("_peak_active"))
	row["session"] = int(module.get("_session"))
	row["closing_generation"] = int(module.get("_closing_generation"))
	row["module_window_active"] = bool(module.get("_window_active"))
	row["module_inside_tree"] = (module as Node).is_inside_tree()
	row["module_processing"] = (module as Node).is_processing()
	row["pump_scheduled"] = bool(module.get("_pump_scheduled"))
	row["host_mirror_window_active"] = bool(arrangement.get("_resolution_window_active"))
	# Qualification lives inside a closed factory, not a readable stored bool.
	# Do not execute any program/guard or warm its cache for diagnostics.
	row["source_qualification"] = "UNKNOWN_NOT_STORED_NO_QUALIFICATION_CALL"
	var capacity: Variant = (NativeParallelScript as Script).get_script_constant_map().get(&"CAPACITY")
	if typeof(capacity) == TYPE_INT:
		row["capacity_actual_constant"] = capacity
	else:
		row["capacity_constant_unsupported"] = true
	if not waiting.is_empty() and waiting[0] is Dictionary:
		row["head_public_fields"] = _public_strings(waiting[0] as Dictionary,
			["presentation_receipt_id", "receipt_id", "receipt_kind", "schema", "action_domain", "execution_mode", "target_region_id", "region_id"])
		row["head_lease_scope"] = "WAITING_UNADMITTED_NO_HELD_LEASE"
		row["head_resource_keys"] = "UNKNOWN_NOT_STORED_NO_RESOURCE_COMPUTATION"
	var camera_owner: Variant = resources.get("camera")
	if typeof(camera_owner) == TYPE_STRING and camera_owner.length() <= 4096:
		row["held_camera_lease_owner"] = camera_owner
	else:
		row["held_camera_lease_present"] = resources.has("camera")
	var resource_rows: Array[Dictionary] = []
	for key_variant: Variant in resources:
		if resource_rows.size() >= PARALLEL_TRACE_ROW_LIMIT:
			break
		if typeof(key_variant) != TYPE_STRING or key_variant.length() > 4096:
			resource_rows.append({"unsupported_or_oversize_key": true})
			continue
		var key: String = key_variant
		var public_key: String = key if key == "camera" or key == "serial_public_surface" or key.begins_with("region:") or key.begins_with("slot:") else "REDACTED_OTHER_RESOURCE_KIND"
		var item: Dictionary = {"public_resource_key": public_key}
		var owner: Variant = resources[key]
		if typeof(owner) == TYPE_STRING and owner.length() <= 4096:
			item["public_receipt_id"] = owner
		resource_rows.append(item)
	row["held_resources"] = resource_rows
	row["held_resource_count"] = resources.size()
	row["held_resource_omitted"] = maxi(0, resources.size() - resource_rows.size())
	var links: Dictionary = screen.get("_resolution_screen_links") as Dictionary
	var link_rows: Array[Dictionary] = []
	for link_key: Variant in links:
		if link_rows.size() >= PARALLEL_TRACE_ROW_LIMIT:
			break
		var link_variant: Variant = links[link_key]
		if not (link_variant is Dictionary):
			link_rows.append({"unsupported_link_record": true})
			continue
		var link: Dictionary = link_variant as Dictionary
		var item: Dictionary = _public_strings(link, ["effect_id", "receipt_id", "region_id", "camera_scope", "facility_director_receipt_id"])
		var started: Variant = link.get("started_msec")
		if typeof(started) == TYPE_INT:
			item["started_msec"] = started
			item["age_msec"] = maxi(0, Time.get_ticks_msec() - started)
		link_rows.append(item)
	row["screen_live_links"] = link_rows
	row["screen_live_link_count"] = links.size()
	row["screen_live_link_omitted"] = maxi(0, links.size() - link_rows.size())
	return row
