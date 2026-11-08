extends RefCounted

# Default-OFF, one committed tick. All records and worker objects stay inside
# this weak-owner factory; no caller provides a plan, lease, or trusted verdict.
const Job := preload("res://scripts/presentation/v076_facility_damage_plan_worker_job.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const PublicCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const PresentationReceiptIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const NativeCombat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const CombatCatalog := preload("res://scripts/v075/combat/v075_combat_catalog.gd")
const SOURCE_DIGEST := "94CC2B2403A8331BBA3C4CA553DDB87CC991FC92B6292FFE501F2DC63CA0930D"
const OWNER_NORMALIZED_DIGEST := "E11B24D109A6E7D8E7097CF7A393EB2EB412762CDC0F8D2EF0E1A0DFFB137FD0"
const FLOW_DIGEST := "916B9073CD6F68DAE276E9BB54A18D10C2AC4FFFE08DB93C6CA47EF0703CC05E"
const MAX_WITNESS_BYTES: int = 32 * 1024 * 1024

static func create(owner: Object) -> Callable:
	var weak_owner: WeakRef = weakref(owner)
	var record: Dictionary = {}
	var source_cache: Dictionary = {}
	var metrics: Dictionary = {}
	return func(operation: String, candidate: Dictionary = {}) -> Dictionary:
		var live: Variant = weak_owner.get_ref()
		if not is_instance_valid(live) or not Thread.is_main_thread():
			return {"accepted": false, "active": false, "pending": false}
		if operation == "owned":
			return {"owned": is_same(candidate, record) and bool(record.get("executing", false))}
		if operation == "status":
			return {"accepted": true, "active": not record.is_empty(),
				"pending": record.get("stage", "") in ["skill_wait", "autonomy_wait", "cancel_wait"] or bool(record.get("tail_guard_blocked", false)),
				"tick": int(record.get("tick", -1)), "stage": str(record.get("stage", "idle")),
				"tail_actor_index": int(record.get("tail_actor_index", 0)), "guard_blocked": bool(record.get("tail_guard_blocked", false)),
				"guard_block_reason": str(record.get("tail_guard_block_reason", ""))}
		if operation == "close":
			# Same identity boundary as Owner's public shutdown API; raw reflection is not a port.
			if not is_instance_valid(live._v076_projection_port) or not is_same(candidate.get("port"), live._v076_projection_port):
				return {"accepted": false, "reason_code": "batch_maintenance_shutdown_port_invalid"}
			_close(record, live)
			return {"accepted": true, "active": false, "pending": false}
		if operation == "metrics":
			return metrics.duplicate(true)
		if operation == "qualified":
			var guard_started: int = Time.get_ticks_usec()
			var qualified: bool = record.is_empty() and _native_sources(live, source_cache)
			_cpu(metrics, "qualification", guard_started)
			return {"accepted": qualified}
		if operation == "defer_macro_begin":
			if record.get("mode", "") == "macro":
				if record.get("stage", "") != "macro_finalize" or not bool(record.get("executing", false)) \
						or bool(record.get("begin_requested", false)) or not _same_tick(live, record):
					record["macro_once_fault"] = true
				else:
					record["begin_requested"] = true
				# Never fall through to a sync entry after the first macro effect.
				return {"deferred": true}
			return {"deferred": false}
		if operation == "hold_macro_flush":
			if record.get("mode", "") == "macro" and not record.is_empty():
				record["macro_flush_held"] = true
				live._v076_macro_projection_flush_tick = int(record.get("tick", 0))
				return {"held": true}
			return {"held": false}
		if operation == "take_before":
			if record.get("stage", "") != "tail" or bool(record.get("before_taken", false)) or not _same_tick(live, record):
				return {"accepted": false}
			record["before_taken"] = true
			return {"accepted": true, "local_before": (record.get("local_before", {}) as Dictionary).duplicate(true)}
		if operation not in ["begin", "begin_macro", "resume"] or not _consumer_active(live):
			return {"accepted": false, "reason_code": "batch_maintenance_callback_required", "pending": false}
		if operation == "begin_macro":
			if not record.is_empty() or OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING") != "1" \
					or not bool(live._v076_batch_completion_armed) or str(live._phase) != "maintenance" \
					or not _native_sources(live, source_cache):
				return {"accepted": false, "fallback_required": true, "pending": false}
			var macro_phase: Dictionary = live._v076_clock_phase()
			if not bool(macro_phase.get("expired", false)) or str(macro_phase.get("batch_id", "")) != live._batch_id():
				return {"accepted": false, "reason_code": "macro_expiry_not_current", "pending": false}
			record["mode"] = "macro"
			record["tick"] = int(live._v076_last_committed_tick)
			if bool(live._v076_projection_flush_scheduled):
				live._v076_macro_projection_flush_tick = int(record["tick"])
			record["match"] = str(live._match_id)
			record["batch"] = int(live._batch_number)
			record["clock"] = int(live._clock_msec)
			record["flow_id"] = live._v076_projection_port.get_instance_id()
			record["kernel_id"] = live._v076_time_kernel.get_instance_id()
			record["macro_combat_id"] = live._combat_owner.get_instance_id()
			record["macro_private_id"] = live._v076_projection_port.get("_v076_private_direct_action_owner").get_instance_id()
			record["macro_production_id"] = live._v076_monster_production_adapter.get_instance_id()
			record["macro_players"] = (live._player_ids as Array).duplicate()
			record["macro_boundary_id"] = str(macro_phase.get("boundary_id", ""))
			record["macro_actor_index"] = 0
			record["stage"] = "macro_expiry"
			record["metrics"] = metrics
			record["macro_cpu_usec"] = 0
		elif operation == "begin":
			if not record.is_empty() or OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING") != "1" \
				or not bool(live._v076_batch_completion_armed) or str(live._phase) != "resolving" \
				or str((live._facility_state as Dictionary).get("status", "")) != "resolved" \
				or live._combat_autonomy_completed_batch_id == live._batch_id() or not _native_sources(live, source_cache):
				return {"accepted": false, "fallback_required": true, "pending": false}
			record["tick"] = int(live._v076_last_committed_tick)
			record["match"] = str(live._match_id)
			record["batch"] = int(live._batch_number)
			record["clock"] = int(live._clock_msec)
			record["flow_id"] = live._v076_projection_port.get_instance_id()
			record["kernel_id"] = live._v076_time_kernel.get_instance_id()
			record["stage"] = "prepare"
			record["local_before"] = (live._dbg_projection(live._local_player_id).get("facts", {}) as Dictionary).duplicate(true)
			record["cpu_usec"] = 0
			record["metrics"] = metrics
		elif record.is_empty() or not _same_tick(live, record):
			return {"accepted": false, "reason_code": "batch_maintenance_cursor_invalid", "pending": false}
		var started: int = Time.get_ticks_usec()
		record["step_started_usec"] = started
		record["executing"] = true
		var result: Dictionary = _step(live, record, source_cache)
		if not record.is_empty():
			record["executing"] = false
			record["cpu_usec"] = int(record.get("cpu_usec", 0)) + Time.get_ticks_usec() - started
		return result


static func _cpu(metrics: Dictionary, section: String, started: int) -> void:
	var row: Dictionary = metrics.get(section, {"count": 0, "total_usec": 0, "max_usec": 0}) as Dictionary
	var elapsed: int = maxi(0, Time.get_ticks_usec() - started)
	row["count"] = int(row.get("count", 0)) + 1
	row["total_usec"] = int(row.get("total_usec", 0)) + elapsed
	row["max_usec"] = maxi(int(row.get("max_usec", 0)), elapsed)
	metrics[section] = row


static func _owned(owner: Variant, record: Dictionary) -> bool:
	var port: Variant = owner._v076_batch_maintenance
	return port is Callable and (port as Callable).is_valid() and bool(((port as Callable).call("owned", record) as Dictionary).get("owned", false))


static func _consumer_active(owner: Variant) -> bool:
	if not is_instance_valid(owner._v076_time_kernel) or not is_instance_valid(owner._v076_projection_port):
		return false
	var callback: Callable = Callable(owner._v076_projection_port, "_on_v076_tick_committed")
	var observed: Dictionary = owner._v076_time_kernel.call("pending_tick_consumer_snapshot", callback) as Dictionary
	return bool(observed.get("accepted", false)) and not bool(observed.get("consumer_pending", true)) \
		and bool(owner._v076_time_kernel.get("_tick_consumer_active")) \
		and bool(owner._v076_time_kernel.get("_tick_consumer_pending_mode")) \
		and int(observed.get("current_tick", -1)) == int(owner._v076_last_committed_tick)


static func _same_tick(owner: Variant, record: Dictionary) -> bool:
	if not _consumer_active(owner) or int(record.get("tick", -1)) != int(owner._v076_last_committed_tick) \
			or str(record.get("match", "")) != str(owner._match_id) \
			or int(record.get("clock", -1)) != int(owner._clock_msec) \
			or int(record.get("flow_id", -1)) != owner._v076_projection_port.get_instance_id() \
			or int(record.get("kernel_id", -1)) != owner._v076_time_kernel.get_instance_id():
		return false
	if record.get("mode", "") == "macro":
		if not _macro_native_identity(owner, record):
			return false
		var stage: String = str(record.get("stage", ""))
		if stage in ["macro_expiry", "macro_finalize", "macro_begin_prepare"]:
			return int(owner._batch_number) == int(record.get("batch", -1)) and str(owner._phase) == "maintenance"
		if stage in ["macro_begin_actor", "macro_base_finish", "macro_combat_finish"]:
			return int(owner._batch_number) == int(record.get("batch", -1)) + 1 and str(owner._phase) == "submission"
		return false
	return int(record.get("batch", -1)) == int(owner._batch_number) \
		and str(owner._phase) == ("maintenance" if str(record.get("stage", "")) in ["tail_commodity", "tail_finish"] else "resolving")


static func _macro_native_identity(owner: Variant, record: Dictionary) -> bool:
	# Source-byte drift may be held; native object/binding or roster drift is not.
	var native: Variant = owner.get_script()
	var flow: Variant = owner._v076_projection_port
	if not (native is GDScript) or native != load("res://scripts/v075_runtime/v075_runtime_owner.gd") \
			or native.resource_path != "res://scripts/v075_runtime/v075_runtime_owner.gd" \
			or not is_instance_valid(flow) or not (flow.get_script() is GDScript) \
			or flow.get_script() != load("res://scripts/v075_runtime/v075_application_flow.gd") \
			or flow.get_script().resource_path != "res://scripts/v075_runtime/v075_application_flow.gd" \
			or native != flow.get_script().get_script_constant_map().get(&"PlayerMapReadOwner") \
			or not is_same(flow.get("_runtime_owner"), owner):
		return false
	var private_owner: Variant = flow.get("_v076_private_direct_action_owner")
	var production: Variant = flow.get("_v076_production_adapter")
	if not is_instance_valid(private_owner) or private_owner.get_script() != load("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd") \
			or private_owner.get_instance_id() != int(record.get("macro_private_id", -1)) \
			or not is_instance_valid(production) or production.get_script() != load("res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd") \
			or production.get_instance_id() != int(record.get("macro_production_id", -1)) \
			or not is_same(owner._v076_monster_production_adapter, production) \
			or not is_instance_valid(owner._combat_owner) or owner._combat_owner.get_script() != NativeCombat \
			or owner._combat_owner.get_instance_id() != int(record.get("macro_combat_id", -1)):
		return false
	var players: Array = record.get("macro_players", []) as Array
	if players.size() != owner._player_ids.size():
		return false
	for index: int in range(players.size()):
		if typeof(players[index]) != TYPE_STRING or players[index] != owner._player_ids[index]:
			return false
	return true


static func _native_sources(owner: Variant, cache: Dictionary) -> bool:
	if not Thread.is_main_thread() or not is_instance_valid(owner):
		return false
	var native: Variant = owner.get_script()
	var flow: Variant = owner._v076_projection_port
	if not (native is GDScript) or native != load("res://scripts/v075_runtime/v075_runtime_owner.gd") \
		or native.resource_path != "res://scripts/v075_runtime/v075_runtime_owner.gd" \
		or not is_instance_valid(flow) or not (flow.get_script() is GDScript) \
		or flow.get_script() != load("res://scripts/v075_runtime/v075_application_flow.gd") \
		or flow.get_script().resource_path != "res://scripts/v075_runtime/v075_application_flow.gd" \
		or native != flow.get_script().get_script_constant_map().get(&"PlayerMapReadOwner") \
		or not is_same(flow.get("_runtime_owner"), owner):
		return false
	var private_owner: Variant = flow.get("_v076_private_direct_action_owner")
	var production: Variant = flow.get("_v076_production_adapter")
	if not is_instance_valid(private_owner) or private_owner.get_script() != load("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd") \
		or not is_instance_valid(production) or production.get_script() != load("res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd") \
		or not is_same(owner._v076_monster_production_adapter, production) \
		or not is_instance_valid(owner._combat_owner) or owner._combat_owner.get_script() != NativeCombat:
		return false
	var normalized: String = native.source_code.replace(
		'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := "%s"' % OWNER_NORMALIZED_DIGEST,
		'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := ""')
	if normalized != str(cache.get("owner", "")):
		if normalized.sha256_text().to_upper() != OWNER_NORMALIZED_DIGEST:
			return false
		cache["owner"] = normalized
	var flow_source: String = flow.get_script().source_code
	if flow_source != str(cache.get("flow", "")):
		if flow_source.sha256_text().to_upper() != FLOW_DIGEST:
			return false
		cache["flow"] = flow_source
	var helper: Variant = load("res://scripts/presentation/v076_batch_combat_maintenance_pending.gd")
	if not (helper is GDScript):
		return false
	var helper_source: String = helper.source_code.replace('const SOURCE_DIGEST := "%s"' % SOURCE_DIGEST, 'const SOURCE_DIGEST := ""')
	if helper_source.sha256_text().to_upper() != SOURCE_DIGEST:
		return false
	# This literal list is private code, never a caller-supplied registry/permission.
	for entry: Array in _programs():
		var program: Variant = load(str(entry[0]))
		if not (program is GDScript):
			return false
		var source: String = program.source_code
		if source != str(cache.get(str(entry[0]), "")):
			if source.sha256_text().to_upper() != str(entry[1]):
				return false
			cache[str(entry[0])] = source
	return true


static func _programs() -> Array:
	return [
		["res://scripts/presentation/map_presentation_snapshot.gd", "68C335A894BB5719C305F10007AF3E8C70A7998AF7F9ADACF92EE872C602B221"],
		["res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd", "E0034BAEA043D9458B2EE876977510D470D1ACA5819422E88F5803BE6B89FF96"],
		["res://scripts/presentation/v076_facility_damage_plan.gd", "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816"],
		["res://scripts/presentation/v076_facility_damage_plan_worker_job.gd", "F421C94D2B0D5A29AF3EEAEFCD1D5AB32A9C231AFBA9C1AE1D74B338F2565881"],
		["res://scripts/presentation/v076_frozen_native_read_context.gd", "06230B18B4328368229ADB8E1542A9C13F4A01B84A4A7E67E4F858E8F58201A5"],
		["res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd", "B716766EB83C253604C0D46412DF3B9E5BC8784A9345E9B42CC8423AE483018B"],
		["res://scripts/semantic/semantic_wire_v1.gd", "64B9D6805EFCCDB3BECEEC7D5BCAC34122BCA8D3F44C6682AE902BBE67F10DCA"],
		["res://scripts/v073_runtime/v073_sample_runtime_owner.gd", "73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB"],
		["res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd", "B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD"],
		["res://scripts/v074/facility/v074_card_definition_registry.gd", "D67E6E6C5C6A8F962075EA83FFD6A1AB0DEE7F9C644C0D845D9927152F68FB7E"],
		["res://scripts/v074/facility/v074_facility_runtime_core.gd", "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F"],
		["res://scripts/v074/facility/v074_facility_slot_registry.gd", "7770FAAD923302F4A141A84446A7890614025684D65169E8D09F41FC3A9B78B8"],
		["res://scripts/v074/facility/v074_facility_type_registry.gd", "4801EB041311ECF8B5D7616E58CCA49E7B1D98B14380D2F49FF1F966871250FF"],
		["res://scripts/v074/map/map_genesis_receipt_v1.gd", "2CFA5207186A150652C3068A17C6035B04EB8DEBF4A334FD2A729F1A964A4D8E"],
		["res://scripts/v074/map/map_genesis_request_v1.gd", "D360D2620B132174C367EAA09D5633BFFC6FA3C6E11E35B38BDDF5383F69EB30"],
		["res://scripts/v074/map/v074_geodesic_microgrid.gd", "8B01795036A94320CA9D485E8F42B11994BEFA3B10A7EDCEC49179748959C7C4"],
		["res://scripts/v074/map/v074_map_genesis_core.gd", "86DC2A68C6DE051229B9B58945B11C4D84F7A054EBC91B9A4813679160117D28"],
		["res://scripts/v074/map/v074_map_genesis_rng.gd", "F9E1EB368FB74033DF8966AB09D7463797C73B7E0CCF3FB2E5B3BCA40A1909A5"],
		["res://scripts/v074/player/v074_map_target_binding_v1.gd", "65A151F5F88322E07718EB1EC17656ABAC5E218F2BC7C21A81A9A134BDF7F4DC"],
		["res://scripts/v074/player/v074_player_map_projection_adapter.gd", "E382C9A54CC2CB91074CA31949D6E941D46F77386B00E86DF2EEDDA262F91391"],
		["res://scripts/v074/player/v074_region_popup_dto_v1.gd", "0DA7050C20961D5EDC92617F6343E15467183C59DADDB95DEE12444808E37621"],
		["res://scripts/v074/track/v074_shared_sushi_track_core.gd", "9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB"],
		["res://scripts/v074/warehouse/v074_warehouse_card_catalog.gd", "E1D39C7793AA2C61CD3E8DD3FE984159458C831D75AEAB38A2A001FA5B5E509C"],
		["res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd", "8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285"],
		["res://scripts/v074_runtime/v074_runtime_owner.gd", "ECB4F43409B024F0C7E094696CCB0131A31C70EDE72CA22FDD6A7B6C222593C5"],
		["res://scripts/v075/cards/v075_card_definition_registry.gd", "0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932"],
		["res://scripts/v075/combat/facility_combat_damage_intent_v1.gd", "FA8778EF542C8422E01C37C576505652862A01E170A7D031A98CD35F4570F83B"],
		["res://scripts/v075/combat/v075_combat_capability_catalog.gd", "72A77C7D3933EAD8ADE671C2EC35B8CF6985F21BA303FA1FA5FE509F8D495302"],
		["res://scripts/v075/combat/v075_combat_catalog.gd", "794A96F01864BAD5BFD78BBE396D585326916CD7A01CA4A2BAEACD7B17C97B19"],
		["res://scripts/v075/combat/v075_combat_checkpoint_v1.gd", "3572D6C8EABCCBF38AD67338DC32DF40A7BB54D94F126639FA1A9B9C9D3A4644"],
		["res://scripts/v075/combat/v075_combat_damage_core.gd", "347F9112214045C4A4F4E39B157F135EE665009F39A420DDEAC79E536D982135"],
		["res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd", "053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A"],
		["res://scripts/v075/military/v075_military_mission_core.gd", "CE8899F979DA72DBEB3C62EC42D2ACBAD9EAF8CD53366C26C35F0037A972442B"],
		["res://scripts/v075/monster/v075_character_monster_capacity_port.gd", "7CF69774CDF0A17D4EC279FEF4FD52D9C0C2B5E3957FB246DFD72C9DBC6B75D1"],
		["res://scripts/v075/monster/v075_monster_autonomy_core.gd", "28D2DEB54EF36EA3EFCBB8593FA5AF1DC140955C8176C23A39169E4A886EDCE7"],
		["res://scripts/v075/monster/v075_monster_private_skill_core.gd", "400A40EC157C0CEAAA51BA5D7B13F18FBEFAF99EA95557B608FE4669D418DF58"],
		["res://scripts/v075/monster/v075_monster_source_core.gd", "D3F9F9D47AA9DEF1436F44AA88CE1BC644DE0583E2F9DA230B16D454C1038850"],
		["res://scripts/v075/monster/v075_monster_trample_core.gd", "ACAB08648EA17DE6CD15C7D7A54946288EEE0759E5079F165D9FD36337E35E68"],
		["res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd", "9526D0726B598BBD25998C52BBFF4A8B22B806D35087CDCC4F40961EC73D0945"],
		["res://scripts/v075/runtime/v075_combat_runtime_owner.gd", "B150DD4F3BBADC2395B114E78B52C24D2BAE2147A8F14CB74B8D11E2DC5B56A0"],
		["res://scripts/v075/runtime/v075_public_action_batch_core.gd", "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994"],
		["res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd", "CAFE4581931147DEE96A4EA77FF454891A37A0E9EBE7DFFB6CFAE451859FD62B"],
		["res://scripts/v076/chapter/v076_chapter_objective_adapter.gd", "D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058"],
		["res://scripts/v076/chapter/v076_military_chapter_objective.gd", "222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68"],
		["res://scripts/v076/chapter/v076_military_chapter_witness.gd", "185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6"],
		["res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd", "C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB"],
		["res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd", "A69C16D54E2C978CCFF4468F459C15D10926AB3869E8FB462313D49E1D3FE734"],
		["res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd", "175500A29A11553656C0D3CE79DA398FC5C030ACF565DF445603C9A59873F84C"],
		["res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd", "986AD371F0EFFD6A25CA6EA9FCE5FFE1F52E3F92A856B5A7E1A3880F61950CD6"],
		["res://scripts/v076/map/v076_partition_authority_codec_v1.gd", "9D545CFB135C1F6389A89A38D698D3992EC1323E6A56611CCB1CA89839A423EA"],
		["res://scripts/v076/map/v076_partition_validator_v1.gd", "0CE12EBA89C90BF9D947CBC7516D5DC09957DD8C45F1AEFCB37DB7EAADBD18FE"],
		["res://scripts/v076/map/v076_shared_half_edge_partition_v1.gd", "E744EBE674DEC3DE873C1E4907333A9DFAB579CFFB4CBB24BB3689AA0FE531A8"],
		["res://scripts/v076/map/v076_spherical_microgrid_index_v1.gd", "91F1152E6CE36EB96E9C9CF57B8A029287A8FB5677BBC7956496151C2D680A8F"],
		["res://scripts/v076/military/v076_military_card_crosswalk_v1.gd", "C38D217550F10A343E7900B60B14378358C541E56E6E417331CA3664EED2219B"],
		["res://scripts/v076/military/v076_military_physical_eta_owner_v1.gd", "8BB334009387CD30942D500DEDB41191E65EDAE8FF2E8AAB825E406E926751DA"],
		["res://scripts/v076/military/v076_military_unit_profile_catalog_v1.gd", "D84FFD882E341BEC700633F063C74D697B776A6012B87BA7AD3B344AF5B68BF4"],
		["res://scripts/v076/monster/v076_integer_geodesic_metric_v1.gd", "72E3A0833AE274F23065B2992DF65CE5662280D68E6F5E40F0257EEDAC89DA79"],
		["res://scripts/v076/monster/v076_monster_l1_authority_codec_v1.gd", "D35C545D56F9F197941C3A018E25D2EF82871F7029406942DB627B1424ECFADE"],
		["res://scripts/v076/monster/v076_monster_l1_reducer_v1.gd", "259FA0AC5465DD782FA1E7CBB578A2CA65B1CF5798D2A9AD4832FFC61FF5418D"],
		["res://scripts/v076/simulation/v076_authority_command_v1.gd", "704B69E2550CCF36011B0DBEE867EF7F22277D221B5680172C613496BFA108B2"],
		["res://scripts/v076/simulation/v076_authority_state_codec.gd", "408F415D96E79F718EF40059C84E7BCF759B1FDAFA6F8EA43AD7A3EA8B6E0D2E"],
		["res://scripts/v076/simulation/v076_deterministic_kernel.gd", "4EDF2B638198DCFB642E85F33CE0E5358BCD9A2A30B05DDBC77CACFF4A92E639"],
		["res://scripts/v076/simulation/v076_authority_success_validator.gd", "72C27279DCCA4CFCD0CD86695AF02CAEA5D5A54E0AFA7064F89ED31558541A72"],
		["res://scripts/v076/simulation/v076_domain_rng.gd", "D5E2786CED74B29B0AA0EE1FFA0698F3456D818E8549F1B40330D65D884C719E"],
		["res://scripts/v07_adapters/v07_canonical_ai_observation_adapter.gd", "197090EFC1468AA21BDE38F997FAD603C90AF3DEC119808812A6106DB6CD8B28"],
		["res://scripts/v07_adapters/v07_canonical_data_codec.gd", "F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9"],
		["res://scripts/v07_adapters/v07_canonical_player_projection_adapter.gd", "84C83FC5A800A6A477095BAA471363C67D691C951762173C62493CB12D790393"],
		["res://scripts/v07_semantic/v072_card_definition_registry.gd", "66BFD6D5D019A88CDACE6AA763F3B3A68955A797F0450235BE663C02D0EE6452"],
		["res://scripts/v07_semantic/v073_fixed_order_facility_contention_core.gd", "B579F402765F1BACAC8E756D744D5F884C47F836011501E9BB42ED726F588309"],
		["res://scripts/v07_semantic/v07_asset_batch_core.gd", "E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD"],
		["res://scripts/v07_semantic/v07_dbg_deck_core.gd", "09A9FE7EF7ADA808EF281F235A248C279036CD532B7D3068501C50E4EA14E50E"],
		["res://scripts/v07_semantic/v07_solar_victory_core.gd", "AF8EFE725F702EA4FC25BC25624FD10ACB7FD060AAAA14CC3E06E9539CDE4B52"],
		["res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd", "BCD344BBC47235E461838F57C66B14CC8258DF7F7FC3E8621A799E201E94FE86"],
		["res://scripts/v07_semantic/v07_unified_card_track_core.gd", "1537FFD8EF9514FF28A50D32CE80976A5A73A55EF370289041DB7DCAC0A75D7D"]
	]


static func _policy_packet(owner: Variant) -> PackedByteArray:
	var programs: Array = []
	for path: String in ["res://scripts/presentation/v076_facility_damage_plan.gd", "res://scripts/presentation/v076_facility_damage_plan_worker_job.gd", "res://scripts/presentation/v076_frozen_native_read_context.gd", "res://scripts/v074/facility/v074_card_definition_registry.gd", "res://scripts/v074/facility/v074_facility_runtime_core.gd", "res://scripts/v074/facility/v074_facility_type_registry.gd", "res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd", "res://scripts/v075/cards/v075_card_definition_registry.gd", "res://scripts/v075/combat/facility_combat_damage_intent_v1.gd", "res://scripts/v075/combat/v075_combat_capability_catalog.gd", "res://scripts/v075/combat/v075_combat_catalog.gd", "res://scripts/v075/combat/v075_combat_checkpoint_v1.gd", "res://scripts/v075/combat/v075_combat_damage_core.gd", "res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd", "res://scripts/v075/military/v075_military_mission_core.gd", "res://scripts/v075/monster/v075_character_monster_capacity_port.gd", "res://scripts/v075/monster/v075_monster_autonomy_core.gd", "res://scripts/v075/monster/v075_monster_private_skill_core.gd", "res://scripts/v075/monster/v075_monster_source_core.gd", "res://scripts/v075/monster/v075_monster_trample_core.gd", "res://scripts/v075/runtime/v075_combat_runtime_owner.gd", "res://scripts/v075/runtime/v075_public_action_batch_core.gd", "res://scripts/v07_semantic/v072_card_definition_registry.gd", "res://scripts/v07_semantic/v07_asset_batch_core.gd"]:
		var script: Variant = load(path)
		if not (script is GDScript):
			return PackedByteArray()
		# Same synchronous call, fresh full policy map for each actual Script.
		# Retain every key, typed value and import check; no cross-call cache.
		var constants: Dictionary = script.get_script_constant_map()
		var data: Dictionary = {}
		for key: Variant in constants:
			var value: Variant = constants[key]
			if value is Script:
				var import_known: bool = false
				for entry: Array in _programs():
					if value.resource_path == str(entry[0]) and is_same(value, load(str(entry[0]))):
						import_known = true
						break
				if not import_known:
					return PackedByteArray()
				continue # Its actual implementation is freshly in _programs(), not data.
			if (path == "res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd" and str(key) == "FACILITY_MAX_HP_BY_RANK") \
				or (path == "res://scripts/v075/monster/v075_monster_source_core.gd" and str(key) == "REFRESH_PERCENT_BY_RANK"):
				var int_map_witness: Dictionary = _policy_rank_map_witness(value)
				if int_map_witness.is_empty():
					return PackedByteArray()
				data[str(key)] = int_map_witness
			else:
				data[str(key)] = value
		var frozen: Dictionary = Frozen.detached_read_only({"path": path, "data": data})
		if frozen.is_empty():
			return PackedByteArray()
		programs.append(frozen)
	var native: Variant = owner.get_script()
	var actual: Dictionary = native.get_script_constant_map()
	var plan_script: Variant = load("res://scripts/presentation/v076_facility_damage_plan.gd")
	var plan_policy: Dictionary = plan_script.get_script_constant_map()
	var native_policy: Dictionary = {}
	for field: String in ["FACILITY_EFFECT_WITNESS_SCHEMA", "FACILITY_EFFECT_WITNESS_FIELDS", "FACILITY_EFFECT_OUTCOMES", "FACILITY_EFFECT_PROCESSED_FIELDS"]:
		native_policy[field] = actual.get(StringName(field))
		if var_to_bytes(native_policy[field]) != var_to_bytes(plan_policy.get(StringName(field))):
			return PackedByteArray()
	var frozen_policy: Dictionary = Frozen.detached_read_only(native_policy)
	if frozen_policy.is_empty():
		return PackedByteArray()
	# Raw actual cache content: reading cannot warm a later rule operation.
	var catalog_policy: Dictionary = Frozen.detached_read_only({"catalog": CombatCatalog._catalog_cache, "balance": CombatCatalog._balance_cache})
	if catalog_policy.is_empty():
		return PackedByteArray()
	var bytes: PackedByteArray = var_to_bytes({"programs": programs, "owner_policy": frozen_policy, "combat_catalog": catalog_policy})
	return bytes if bytes.size() <= MAX_WITNESS_BYTES else PackedByteArray()


static func _policy_rank_map_witness(value: Variant) -> Dictionary:
	# Only the two fixed native rank-policy constants call this encoder.
	# The exact original Variant bytes remain the witness; no key/value rewrite
	# enters Plan, Worker, FrozenContext, or the authority rule implementation.
	if not (value is Dictionary):
		return {}
	var ranks: Dictionary = value as Dictionary
	if ranks.size() != 4:
		return {}
	if ranks.is_typed():
		if ranks.get_typed_key_builtin() not in [TYPE_NIL, TYPE_INT] or ranks.get_typed_value_builtin() not in [TYPE_NIL, TYPE_INT] \
			or ranks.get_typed_key_script() != null or ranks.get_typed_value_script() != null \
			or not str(ranks.get_typed_key_class_name()).is_empty() or not str(ranks.get_typed_value_class_name()).is_empty():
			return {}
	for rank: Variant in ranks:
		if typeof(rank) != TYPE_INT or int(rank) not in [1, 2, 3, 4] \
			or typeof(ranks[rank]) != TYPE_INT or int(ranks[rank]) < 0 or int(ranks[rank]) > 9007199254740991:
			return {}
	var exact_bytes: Array[int] = []
	for byte: int in var_to_bytes(ranks):
		exact_bytes.append(byte)
	return {"encoding": "exact_typed_variant_rank_map_v1", "variant_type": TYPE_DICTIONARY,
		"read_only": ranks.is_read_only(), "typed": ranks.is_typed(),
		"typed_key_builtin": ranks.get_typed_key_builtin() if ranks.is_typed() else TYPE_NIL,
		"typed_value_builtin": ranks.get_typed_value_builtin() if ranks.is_typed() else TYPE_NIL,
		"original_variant_bytes": exact_bytes}


static func _authority_packet(owner: Variant, record: Dictionary) -> PackedByteArray:
	if not _owned(owner, record):
		return PackedByteArray()
	var combat: Variant = owner._combat_owner
	if not is_instance_valid(combat) or combat.get_script() != NativeCombat:
		return PackedByteArray()
	var combat_checkpoint: Dictionary = combat.call("capture_checkpoint", "checkpoint.pending.witness.%s.%s" % [str(record.get("batch", -1)), str(record.get("stage", ""))]) as Dictionary
	var witness: Dictionary = Frozen.detached_read_only({
		"owner": owner._v076_facility_damage_plan_authority_values(),
		"asset_state": owner._asset_state,
		"combat": combat_checkpoint,
		"phase": owner._phase,
		"candidate_public": record.get("next_public_state", {}),
		"candidate_asset": record.get("next_asset_state", {}),
	})
	if witness.is_empty() or combat_checkpoint.is_empty():
		return PackedByteArray()
	var bytes: PackedByteArray = var_to_bytes(witness)
	return bytes if bytes.size() <= MAX_WITNESS_BYTES else PackedByteArray()


static func _lease(owner: Variant, record: Dictionary) -> Dictionary:
	return Frozen.detached_read_only({"owner_instance_id": owner.get_instance_id(),
		"flow_instance_id": record.get("flow_id"), "kernel_instance_id": record.get("kernel_id"),
		"match_id": record.get("match"), "batch_number": record.get("batch"),
		"tick": record.get("tick"), "clock_msec": record.get("clock"),
		"stage": record.get("stage")})


static func _step(owner: Variant, record: Dictionary, cache: Dictionary) -> Dictionary:
	if not _owned(owner, record):
		return {"accepted": false, "reason_code": "batch_maintenance_owned_scope_required", "pending": false}
	if record.get("mode", "") == "macro":
		return _step_macro(owner, record, cache)
	if record.get("stage") in ["tail_base_begin", "tail_dbg", "tail_base_finish", "tail_commodity", "tail_finish"]:
		if not _same_tick(owner, record):
			# Identity/clock drift is not recoverable: retain failed authority in Flow,
			# and never replay any already committed tail actor through a sync entry.
			return _failure(owner, record, {"accepted": false, "reason_code": "batch_maintenance_tail_identity_changed"}, false)
		if not _native_sources(owner, cache):
			# A live source/binding mismatch may be repaired. Hold this exact cursor,
			# original Tick/phase/fees and committed actor index; no ACK or publication.
			# Flow polls once per render. Permanent mismatch requires a fresh scene.
			record["tail_guard_blocked"] = true
			record["tail_guard_block_reason"] = "batch_maintenance_tail_native_source_changed"
			return {"accepted": true, "pending": true, "guard_blocked": true, "reason_code": record["tail_guard_block_reason"]}
		record.erase("tail_guard_blocked")
		record.erase("tail_guard_block_reason")
		var tail_started: int = Time.get_ticks_usec()
		var tail_result: Dictionary = _step_tail(owner, record)
		var tail_elapsed: int = Time.get_ticks_usec() - tail_started
		record["tail_cpu_usec"] = int(record.get("tail_cpu_usec", 0)) + tail_elapsed
		_cpu(record.get("metrics") as Dictionary, "tail_steps", tail_started)
		if not bool(tail_result.get("pending", false)):
			var tail_metrics: Dictionary = record.get("metrics") as Dictionary
			var tail_row: Dictionary = tail_metrics.get("tail", {"count": 0, "total_usec": 0, "max_usec": 0}) as Dictionary
			var tail_total: int = int(record.get("tail_cpu_usec", 0))
			tail_row["count"] = int(tail_row.get("count", 0)) + 1
			tail_row["total_usec"] = int(tail_row.get("total_usec", 0)) + tail_total
			tail_row["max_usec"] = maxi(int(tail_row.get("max_usec", 0)), tail_total)
			tail_metrics["tail"] = tail_row
			record.clear()
		return tail_result
	if record.get("stage") == "prepare":
		var prepare_started: int = Time.get_ticks_usec()
		var prepared: Dictionary = _prepare(owner, record)
		_cpu(record.get("metrics") as Dictionary, "prepare", prepare_started)
		if not bool(prepared.get("accepted", false)):
			return _failure(owner, record, prepared, false)
		return _begin_damage(owner, record, "skill_wait", (record.get("safe_boundary", {}) as Dictionary).get("facility_damage_intents", []) as Array)
	if record.get("stage") in ["skill_wait", "autonomy_wait", "cancel_wait"]:
		var job: RefCounted = record.get("job") as RefCounted
		if not is_instance_valid(job):
			return _failure(owner, record, {"accepted": false, "reason_code": "batch_maintenance_worker_missing"}, true)
		if not _native_sources(owner, cache) or not _same_tick(owner, record):
			record["failure"] = {"accepted": false, "reason_code": "batch_maintenance_source_or_tick_changed"}
			job.call("cancel")
		if not bool(job.call("is_completed")):
			return {"accepted": true, "pending": true}
		var join_started: int = Time.get_ticks_usec()
		var context: Dictionary = PublicCore.capture_read_context()
		var current_authority: PackedByteArray = _authority_packet(owner, record)
		var current_policy: PackedByteArray = _policy_packet(owner)
		if context.is_empty() or current_authority.is_empty() or current_authority != (record.get("authority") as PackedByteArray) \
			or current_policy.is_empty() or current_policy != (record.get("policy") as PackedByteArray):
			record["failure"] = {"accepted": false, "reason_code": "batch_maintenance_authority_or_policy_changed"}
			job.call("cancel")
		var finished: Dictionary = job.call("finish", _lease(owner, record), context) as Dictionary
		if record.has("failure"):
			return _failure(owner, record, record.get("failure") as Dictionary, true)
		var plan: Dictionary = {}
		if bool(finished.get("accepted", false)):
			plan = job.call("take_finished_plan") as Dictionary
		record.erase("job")
		var damage: Dictionary
		if plan.is_empty():
			# No producer effect was applied. Original full boundary exactly once.
			damage = owner._apply_facility_damage_intents(record.get("next_public_state") as Dictionary, record.get("intents") as Array)
		else:
			_cpu(record.get("metrics") as Dictionary, "worker_plan_taken", Time.get_ticks_usec())
			damage = _commit_plan(owner, record, plan)
		_cpu(record.get("metrics") as Dictionary, "ready_join", join_started)
		return _after_damage(owner, record, damage)
	return _failure(owner, record, {"accepted": false, "reason_code": "batch_maintenance_stage_invalid"}, true)


static func _begin_damage(owner: Variant, record: Dictionary, stage: String, intents: Array) -> Dictionary:
	if not _owned(owner, record):
		return {"accepted": false, "reason_code": "batch_maintenance_owned_scope_required", "pending": false}
	var begin_started: int = Time.get_ticks_usec()
	record["stage"] = stage
	record["intents"] = intents.duplicate(true)
	var context: Dictionary = PublicCore.capture_read_context()
	var policy: PackedByteArray = _policy_packet(owner)
	var authority: PackedByteArray = _authority_packet(owner, record)
	var input: Dictionary = Frozen.detached_read_only({"public_batch_state": record.get("next_public_state"),
		"intents": intents, "processed": owner._processed_facility_damage_intents,
		"witnesses": owner._facility_effect_commit_witness, "bridge_state": owner._facility_damage_bridge_state,
		"public_context": context})
	if context.is_empty() or policy.is_empty() or authority.is_empty() or input.is_empty():
		_cpu(record.get("metrics") as Dictionary, "begin_worker", begin_started)
		return _after_damage(owner, record, owner._apply_facility_damage_intents(record.get("next_public_state") as Dictionary, intents))
	var job: RefCounted = Job.new()
	var begun: Dictionary = job.call("begin", input, _lease(owner, record)) as Dictionary
	if not bool(begun.get("accepted", false)):
		job.call("close_for_shutdown")
		_cpu(record.get("metrics") as Dictionary, "begin_worker", begin_started)
		return _after_damage(owner, record, owner._apply_facility_damage_intents(record.get("next_public_state") as Dictionary, intents))
	owner._invalidate_v075_debug_snapshot_cache()
	record["job"] = job
	record["policy"] = policy
	record["authority"] = authority
	_cpu(record.get("metrics") as Dictionary, "begin_worker", begin_started)
	return {"accepted": true, "pending": true}


static func _commit_plan(owner: Variant, record: Dictionary, plan: Dictionary) -> Dictionary:
	if not _owned(owner, record):
		return {"accepted": false, "reason_code": "batch_maintenance_owned_scope_required"}
	owner._invalidate_v075_debug_snapshot_cache()
	var deltas: Dictionary = plan.get("counter_deltas", {}) as Dictionary
	for field: String in ["_facility_effect_attempt_count", "_facility_effect_replay_count", "_facility_effect_duplicate_commit_count", "_facility_effect_identity_collision_count", "_facility_effect_orphan_replay_count", "_combat_facility_damage_receipt_count", "_combat_facility_damage_fizzle_count"]:
		owner.set(field, int(owner.get(field)) + int(deltas.get(field, 0)))
	var result: Dictionary = plan.get("result", {}) as Dictionary
	if bool(result.get("accepted", false)):
		var updates: Dictionary = plan.get("updates", {}) as Dictionary
		if not updates.is_empty():
			owner._processed_facility_damage_intents = (updates.get("processed", {}) as Dictionary).duplicate(true)
			owner._facility_effect_commit_witness = (updates.get("witnesses", {}) as Dictionary).duplicate(true)
			owner._facility_damage_bridge_state = (updates.get("bridge_state", {}) as Dictionary).duplicate(true)
	return result


static func _after_damage(owner: Variant, record: Dictionary, damage: Dictionary) -> Dictionary:
	if not _owned(owner, record):
		return {"accepted": false, "reason_code": "batch_maintenance_owned_scope_required", "pending": false}
	if not bool(damage.get("accepted", false)):
		return _failure(owner, record, damage, true)
	record["next_public_state"] = (damage.get("public_batch_state", record.get("next_public_state")) as Dictionary).duplicate(true)
	if record.get("stage") == "skill_wait":
		record["skill_damage"] = damage.duplicate(true)
		var autonomy_started: int = Time.get_ticks_usec()
		var autonomy: Dictionary = _autonomy(owner, record)
		_cpu(record.get("metrics") as Dictionary, "autonomy", autonomy_started)
		if not bool(autonomy.get("accepted", false)):
			return _failure(owner, record, autonomy, false)
		return _begin_damage(owner, record, "autonomy_wait", (record.get("autonomy", {}) as Dictionary).get("facility_damage_intents", []) as Array)
	record["autonomy_damage"] = damage.duplicate(true)
	var publish_started: int = Time.get_ticks_usec()
	var completed: Dictionary = _publish(owner, record)
	_cpu(record.get("metrics") as Dictionary, "publish", publish_started)
	if not bool(completed.get("accepted", false)):
		return _failure(owner, record, completed, false)
	owner._combat_autonomy_completed_batch_id = owner._batch_id()
	owner._record_combat_projection_performance("batch_boundary_combat_maintenance", int(record.get("cpu_usec", 0)) + Time.get_ticks_usec() - int(record.get("step_started_usec", Time.get_ticks_usec())))
	record["stage"] = "tail"
	var tail_started: int = Time.get_ticks_usec()
	var tail_context: Dictionary = owner._v076_complete_batch_tail_begin({})
	_cpu(record.get("metrics") as Dictionary, "tail_begin", tail_started)
	if not bool(tail_context.get("accepted", false)):
		record.clear()
		return {"accepted": false, "pending": false, "reason_code": "batch_maintenance_tail_not_owned"}
	record["tail_context"] = tail_context
	record["tail_cpu_usec"] = Time.get_ticks_usec() - tail_started
	record["tail_actor_index"] = 0
	record["stage"] = "tail_base_begin"
	return {"accepted": true, "pending": true}


static func _step_macro(owner: Variant, record: Dictionary, cache: Dictionary) -> Dictionary:
	if bool(record.get("macro_once_fault", false)):
		return _failure(owner, record, {"accepted": false, "reason_code": "macro_begin_reentry_or_scope_changed"}, false)
	if not _same_tick(owner, record):
		return _failure(owner, record, {"accepted": false, "reason_code": "macro_identity_or_clock_changed"}, false)
	if not _native_sources(owner, cache):
		# _same_tick already validated all native objects/bindings and ordered
		# seats. Only implementation bytes may now hold this exact actor index.
		record["tail_guard_blocked"] = true
		record["tail_guard_block_reason"] = "macro_native_source_changed"
		return {"accepted": true, "pending": true, "guard_blocked": true, "reason_code": "macro_native_source_changed"}
	record.erase("tail_guard_blocked")
	record.erase("tail_guard_block_reason")
	var metrics: Dictionary = record.get("metrics") as Dictionary
	var started: int = Time.get_ticks_usec()
	var result: Dictionary = _step_macro_piece(owner, record)
	var total: int = int(record.get("macro_cpu_usec", 0)) + Time.get_ticks_usec() - started
	record["macro_cpu_usec"] = total
	_cpu(metrics, "macro_steps", started)
	if not bool(result.get("accepted", false)):
		if str(owner._phase) != "failed":
			owner._fail("v076_macro_maintenance_failed", result)
		_close(record, owner)
		return result
	if not bool(result.get("pending", false)):
		var row: Dictionary = metrics.get("macro", {"count": 0, "total_usec": 0, "max_usec": 0}) as Dictionary
		row["count"] = int(row.get("count", 0)) + 1
		row["total_usec"] = int(row.get("total_usec", 0)) + total
		row["max_usec"] = maxi(int(row.get("max_usec", 0)), total)
		metrics["macro"] = row
		var held_flush: bool = bool(record.get("macro_flush_held", false))
		record.clear() # Flow ACKs only after this final original publication.
		if held_flush:
			# Run the original consumed Timer after the current callback ACK/capture
			# closes, never insert an extra snapshot between seat publications.
			owner.call_deferred("_v076_resume_macro_projection_flush")
	return result


static func _step_macro_piece(owner: Variant, record: Dictionary) -> Dictionary:
	var stage: String = str(record.get("stage", ""))
	var metrics: Dictionary = record.get("metrics") as Dictionary
	var started: int = Time.get_ticks_usec()
	var players: Array = record.get("macro_players", []) as Array
	if stage == "macro_expiry":
		var index: int = int(record.get("macro_actor_index", 0))
		if index < players.size():
			var accepted: bool = owner._v076_expire_maintenance_actor(str(players[index]), str(record.get("macro_boundary_id", "")))
			_cpu(metrics, "macro_expiry_actor", started)
			if not accepted:
				return {"accepted": false, "pending": false, "reason_code": "macro_expiry_actor_failed"}
			record["macro_actor_index"] = index + 1
			return {"accepted": true, "pending": true}
		if not owner._all_maintenance_done():
			return {"accepted": false, "pending": false, "reason_code": "macro_maintenance_not_all_finished"}
		record["stage"] = "macro_finalize"
		return {"accepted": true, "pending": true}
	if stage == "macro_finalize":
		# The original full-major-round qualification/terminal decision executes
		# once. Its only deferred call is its own original next _begin_batch.
		owner._finish_macro_boundary()
		_cpu(metrics, "macro_finish_boundary", started)
		if str(owner._phase) == "failed":
			return {"accepted": false, "pending": false, "reason_code": "macro_finish_boundary_failed"}
		if bool(record.get("macro_once_fault", false)):
			return {"accepted": false, "pending": false, "reason_code": "macro_begin_reentry_or_scope_changed"}
		if not bool(record.get("begin_requested", false)):
			if int(owner._batch_number) != int(record.get("batch", -1)) or str(owner._phase) not in ["terminal_draining", "settled"]:
				return {"accepted": false, "pending": false, "reason_code": "macro_terminal_transition_invalid"}
			return {"accepted": true, "pending": false, "reason_code": "macro_original_terminal_boundary_complete"}
		record["stage"] = "macro_begin_prepare"
		return {"accepted": true, "pending": true}
	if stage == "macro_begin_prepare":
		owner._v076_begin_batch_owner_prepare()
		var prepared: bool = owner._v076_begin_batch_base_prepare()
		_cpu(metrics, "macro_begin_prepare", started)
		if not prepared:
			return {"accepted": false, "pending": false, "reason_code": "macro_begin_prepare_failed"}
		if int(owner._batch_number) != int(record.get("batch", -1)) + 1 or str(owner._phase) != "submission":
			return {"accepted": false, "pending": false, "reason_code": "macro_begin_prepare_transition_invalid"}
		record["macro_actor_index"] = 0
		record["stage"] = "macro_begin_actor"
		return {"accepted": true, "pending": true}
	if stage == "macro_begin_actor":
		var index: int = int(record.get("macro_actor_index", 0))
		if index < players.size():
			# Preserve interleaving: initialize this seat, then its original stance
			# authority call and original publication; do not pre-fill other seats.
			owner._v076_begin_batch_base_actor(str(players[index]))
			_cpu(metrics, "macro_begin_actor", started)
			if str(owner._phase) == "failed":
				return {"accepted": false, "pending": false, "reason_code": "macro_begin_actor_failed"}
			record["macro_actor_index"] = index + 1
			return {"accepted": true, "pending": true}
		record["stage"] = "macro_base_finish"
		return {"accepted": true, "pending": true}
	if stage == "macro_base_finish":
		owner._v076_begin_batch_base_finish()
		_cpu(metrics, "macro_base_publication", started)
		record["stage"] = "macro_combat_finish"
		return {"accepted": str(owner._phase) != "failed", "pending": str(owner._phase) != "failed"}
	if stage == "macro_combat_finish":
		var completed: bool = owner._v076_begin_batch_owner_finish()
		_cpu(metrics, "macro_combat_begin_and_publication", started)
		return {"accepted": completed and str(owner._phase) != "failed", "pending": false, "reason_code": "macro_next_batch_complete"}
	return {"accepted": false, "pending": false, "reason_code": "macro_cursor_stage_invalid"}

static func _failure(owner: Variant, record: Dictionary, failure: Dictionary, rollback: bool) -> Dictionary:
	if not _owned(owner, record):
		return {"accepted": false, "pending": false, "reason_code": "batch_maintenance_owned_scope_required"}
	var result: Dictionary = failure
	if rollback and not (record.get("checkpoint", {}) as Dictionary).is_empty():
		result = owner._fail_after_maintenance_rollback(failure, record.get("checkpoint") as Dictionary, record.get("transaction_checkpoint") as Dictionary)
	_close(record, owner)
	owner._fail("combat_maintenance_failed", result)
	return {"accepted": false, "pending": false, "reason_code": "combat_maintenance_failed", "detail": result}


static func _restore_tail_coalescing(owner: Variant, record: Dictionary) -> void:
	if is_instance_valid(owner) and record.get("tail_context") is Dictionary:
		owner._projection_emit_coalesced = bool((record.get("tail_context") as Dictionary).get("was_coalesced", false))


static func _step_tail(owner: Variant, record: Dictionary) -> Dictionary:
	if not _owned(owner, record):
		return {"accepted": false, "reason_code": "batch_maintenance_owned_scope_required", "pending": false}
	var stage: String = str(record.get("stage", ""))
	var started: int = Time.get_ticks_usec()
	if stage == "tail_base_begin":
		if not owner._v076_complete_batch_base_begin():
			return _finish_tail(owner, record)
		record["stage"] = "tail_dbg"
		_cpu(record.get("metrics") as Dictionary, "tail_asset_track", started)
		return {"accepted": true, "pending": true}
	if stage == "tail_dbg":
		var index: int = int(record.get("tail_actor_index", 0))
		if index < owner._player_ids.size():
			if not owner._v076_complete_batch_base_dbg_actor(str(owner._player_ids[index])):
				return _finish_tail(owner, record)
			record["tail_actor_index"] = index + 1
			_cpu(record.get("metrics") as Dictionary, "tail_dbg_actor", started)
			return {"accepted": true, "pending": true}
		record["stage"] = "tail_base_finish"
		return {"accepted": true, "pending": true}
	if stage == "tail_base_finish":
		owner._v076_complete_batch_base_finish()
		record["tail_actor_index"] = 0
		record["commodity_active"] = owner._v076_commodity_enabled() and str(owner._phase) == "maintenance"
		record["stage"] = "tail_commodity"
		_cpu(record.get("metrics") as Dictionary, "tail_base_finish", started)
		return {"accepted": true, "pending": true}
	if stage == "tail_commodity":
		if bool(record.get("commodity_active", false)):
			var index: int = int(record.get("tail_actor_index", 0))
			if index < owner._player_ids.size():
				if not owner._v076_complete_batch_commodity_actor(str(owner._player_ids[index])):
					owner._v076_commodity_gdp_cache = {}
					return _finish_tail(owner, record)
				record["tail_actor_index"] = index + 1
				_cpu(record.get("metrics") as Dictionary, "tail_commodity_actor", started)
				return {"accepted": true, "pending": true}
			owner._v076_commodity_gdp_cache = {}
		record["stage"] = "tail_finish"
		return {"accepted": true, "pending": true}
	if stage == "tail_finish":
		return _finish_tail(owner, record)
	return {"accepted": false, "reason_code": "batch_maintenance_tail_stage_invalid", "pending": false}


static func _finish_tail(owner: Variant, record: Dictionary) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	owner._v076_complete_batch_tail_finish(record.get("tail_context") as Dictionary)
	_cpu(record.get("metrics") as Dictionary, "tail_final_publication", started)
	return {"accepted": str(owner._phase) != "failed", "pending": false, "reason_code": "v076_batch_maintenance_complete"}


static func _close(record: Dictionary, owner: Variant = null) -> void:
	_restore_tail_coalescing(owner, record)
	var job: RefCounted = record.get("job") as RefCounted
	if is_instance_valid(job):
		job.call("close_for_shutdown")
	record.clear()

static func _prepare(owner: Variant, record: Dictionary) -> Dictionary:
	if not _owned(owner, record):
		return {"accepted": false, "reason_code": "batch_maintenance_owned_scope_required"}
	if (
		not is_instance_valid(owner._combat_owner)
		or not owner._combat_owner.has_method("capture_checkpoint")
		or not owner._combat_owner.has_method("rollback_checkpoint")
	):
		return {
			"accepted": false,
			"reason_code": "combat_maintenance_checkpoint_unavailable",
		}
	var checkpoint := owner._combat_owner.call(
		"capture_checkpoint",
		"checkpoint.maintenance.%s" % owner._batch_id()
	) as Dictionary
	if checkpoint.is_empty():
		return {
			"accepted": false,
			"reason_code": "combat_maintenance_checkpoint_unavailable",
		}
	var transaction_checkpoint: Dictionary = owner._capture_combat_transaction_state()
	var phased := owner._combat_owner.call(
		"set_phase",
		"maintenance_before_autonomy"
	) as Dictionary
	if not bool(phased.get("accepted", false)):
		return owner._fail_after_maintenance_rollback(
			phased,
			checkpoint,
			transaction_checkpoint
		)
	var next_public_state: Dictionary = owner._facility_state.duplicate(true)
	var next_asset_state: Dictionary = owner._asset_state.duplicate(true)
	var safe_boundary := owner._combat_owner.call(
		"resolve_private_skill_safe_boundary",
		next_asset_state,
		owner._public_facilities_from_batch_state(next_public_state)
	) as Dictionary
	if not bool(safe_boundary.get("accepted", false)):
		return owner._fail_after_maintenance_rollback(
			safe_boundary,
			checkpoint,
			transaction_checkpoint
		)
	next_asset_state = (
		safe_boundary.get("asset_state", next_asset_state) as Dictionary
	).duplicate(true)
	record["checkpoint"] = checkpoint
	record["transaction_checkpoint"] = transaction_checkpoint
	record["next_public_state"] = next_public_state
	record["next_asset_state"] = next_asset_state
	record["safe_boundary"] = safe_boundary
	return {"accepted": true}


static func _autonomy(owner: Variant, record: Dictionary) -> Dictionary:
	if not _owned(owner, record):
		return {"accepted": false, "reason_code": "batch_maintenance_owned_scope_required"}
	var checkpoint: Dictionary = record.get("checkpoint") as Dictionary
	var transaction_checkpoint: Dictionary = record.get("transaction_checkpoint") as Dictionary
	var next_public_state: Dictionary = record.get("next_public_state") as Dictionary
	var facilities: Array = owner._public_facilities_from_batch_state(next_public_state)
	var planned := owner._combat_owner.call("plan_autonomy", facilities) as Dictionary
	if not bool(planned.get("accepted", false)):
		return owner._fail_after_maintenance_rollback(
			planned,
			checkpoint,
			transaction_checkpoint
		)
	var v076_monster_prepared: Dictionary = {}
	if is_instance_valid(owner._v076_monster_production_adapter):
		v076_monster_prepared = owner._v076_monster_production_adapter.call(
			"prepare_monster_autonomy_cutover",
			planned.get("plan", {}) as Dictionary
		) as Dictionary
		if not bool(v076_monster_prepared.get("accepted", false)):
			return owner._fail_after_maintenance_rollback(
				v076_monster_prepared,
				checkpoint,
				transaction_checkpoint
			)
		# The old V075 movement/trample receipt is removed from the only
		# production settlement plan before resolve_autonomy can reach its
		# historical writer. Target detection and basic attacks remain V075.
		owner._combat_owner.set(
			"_last_autonomy_plan",
			(v076_monster_prepared.get(
				"settlement_plan", {}
			) as Dictionary).duplicate(true)
		)
	var autonomy := owner._combat_owner.call("resolve_autonomy", facilities) as Dictionary
	if not bool(autonomy.get("accepted", false)):
		return owner._fail_after_maintenance_rollback(
			autonomy,
			checkpoint,
			transaction_checkpoint
		)
	record["v076_monster_prepared"] = v076_monster_prepared
	record["autonomy"] = autonomy
	return {"accepted": true}


static func _publish(owner: Variant, record: Dictionary) -> Dictionary:
	if not _owned(owner, record):
		return {"accepted": false, "reason_code": "batch_maintenance_owned_scope_required"}
	var checkpoint: Dictionary = record.get("checkpoint") as Dictionary
	var transaction_checkpoint: Dictionary = record.get("transaction_checkpoint") as Dictionary
	var next_public_state: Dictionary = record.get("next_public_state") as Dictionary
	var next_asset_state: Dictionary = record.get("next_asset_state") as Dictionary
	var safe_boundary: Dictionary = record.get("safe_boundary") as Dictionary
	var skill_damage: Dictionary = record.get("skill_damage") as Dictionary
	var autonomy: Dictionary = record.get("autonomy") as Dictionary
	var autonomy_damage: Dictionary = record.get("autonomy_damage") as Dictionary
	var v076_monster_prepared: Dictionary = record.get("v076_monster_prepared") as Dictionary
	var v076_monster_submission := {
		"accepted": true,
		"reason": "",
		"submitted_count": 0,
	}
	if is_instance_valid(owner._v076_monster_production_adapter):
		v076_monster_submission = owner._v076_monster_production_adapter.call(
			"submit_prepared_monster_autonomy",
			v076_monster_prepared
		) as Dictionary
		if not bool(v076_monster_submission.get("accepted", false)):
			return owner._fail_after_maintenance_rollback(
				v076_monster_submission,
				checkpoint,
				transaction_checkpoint
			)
	owner._facility_state = next_public_state
	owner._asset_state = next_asset_state
	owner._sync_facility_slots()
	owner._sync_asset_balances()
	owner._publish_private_skill_public_results(
		safe_boundary.get("public_results", []) as Array,
		safe_boundary.get("resolution_receipts", []) as Array
	)
	var autonomy_authority_sequence := int(
		(owner._combat_owner.call("public_revision" if owner._combat_owner.get_script() == NativeCombat else "debug_snapshot") as Dictionary).get("revision", -1)
	)
	for movement_variant in autonomy.get("movement_receipts", []) as Array:
		var movement := movement_variant as Dictionary
		owner._publish_combat_event(
			"monster_moved",
			movement,
			str(movement.get("movement_id", "")),
			str(movement.get("movement_id", "")),
			str(movement.get("movement_receipt_fingerprint", "")),
			autonomy_authority_sequence
		)
	for trample_variant in autonomy.get(
		"trample_region_receipts",
		[]
	) as Array:
		var trample := trample_variant as Dictionary
		owner._publish_combat_event(
			"monster_trample_resolved",
			trample,
			str(trample.get("trample_region_receipt_id", "")),
			str(trample.get("trample_region_receipt_id", "")),
			PresentationReceiptIdentity.source_fingerprint(
				str(trample.get("trample_region_receipt_id", "")),
				trample
			),
			autonomy_authority_sequence
		)
	for attack_variant in autonomy.get("basic_attack_receipts", []) as Array:
		var attack := attack_variant as Dictionary
		owner._publish_combat_event(
			"monster_basic_attack",
			attack,
			str(attack.get("combat_receipt_id", "")),
			str(attack.get("combat_receipt_id", "")),
			PresentationReceiptIdentity.source_fingerprint(
				str(attack.get("combat_receipt_id", "")),
				attack
			),
			autonomy_authority_sequence
		)
	var facility_receipts := (
		skill_damage.get("newly_committed_receipts", []) as Array
	).duplicate(true)
	facility_receipts.append_array(
		autonomy_damage.get("newly_committed_receipts", []) as Array
	)
	owner._emit_facility_damage_events(facility_receipts)
	return {
		"accepted": true,
		"reason_code": "v075_combat_maintenance_resolved",
		"autonomy": autonomy,
		"v076_monster_cutover_active": is_instance_valid(
			owner._v076_monster_production_adapter
		),
		"v076_monster_root_submission_count": int(
			v076_monster_submission.get("submitted_count", 0)
		),
	}



