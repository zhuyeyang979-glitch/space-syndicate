extends RefCounted

# Only this factory issues synchronous query captures; never an authority DTO cache.
const _SELF_SOURCE_DIGEST := "BF959592018480E010497CB36FFCAF17A03F4634BDED781C45A78FFEA63A1264"
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const Asset := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
static var _dispatch: Callable = Callable():
	set(_untrusted_callable):
		# Reflection cannot install a callback or a caller-authored capture.
		_dispatch = _make_dispatcher()


static func _dispatcher() -> Callable:
	if not _dispatch.is_valid():
		_dispatch = Callable()
	return _dispatch


static func run_inherited(owner: Object, actor_id: String, queue: Array, legal: Array) -> Variant:
	if not Thread.is_main_thread():
		return null
	return _dispatcher().call("run", owner, actor_id, queue, legal, "", "")


static func scoped_read(owner: Object, actor_id: String, kind: String, card_id: String) -> Variant:
	if not Thread.is_main_thread():
		return null
	return _dispatcher().call("read", owner, actor_id, [], [], kind, card_id)


static func _make_dispatcher() -> Callable:
	# Issuance stack and values stay in closures; no caller can supply a record.
	var stack: Array[Dictionary] = []
	return func(operation: String, owner: Object, actor_id: String, queue: Array, legal: Array, kind: String, card_id: String) -> Variant:
		if not Thread.is_main_thread():
			return null
		if operation == "run":
			var started: int = Time.get_ticks_usec()
			var eligible: bool = _eligible(owner, actor_id, queue, legal)
			if _native_owner(owner) and _plain(owner.get("_combat_projection_performance")):
				owner.call("_record_combat_projection_performance", "ai_available_scope_query_guard", Time.get_ticks_usec() - started)
				if not eligible:
					owner.call("_record_combat_projection_performance", "ai_available_scope_query_fallback", 0)
			if not eligible:
				# Owner selects the original direct super fallback after this returns.
				return null
			var record: Dictionary = {"owner": owner, "actor_id": actor_id, "reader": _issued_reader(owner, actor_id)}
			record.make_read_only()
			stack.append(record)
			var result: Array = owner.call("_v076_ai_available_native_inherited_actions", actor_id, queue, legal) as Array
			stack.pop_back()
			return result
		if operation != "read" or not Thread.is_main_thread() or stack.is_empty() or kind not in ["asset", "dbg", "hand", "queued"]:
			return null
		var current: Dictionary = stack.back()
		if not is_same(current.get("owner"), owner) or current.get("actor_id") != actor_id:
			return null
		var reader: Callable = current.get("reader", Callable()) as Callable
		return reader.call(kind, card_id) if reader.is_valid() else null


static func _issued_reader(owner: Object, actor_id: String) -> Callable:
	var asset_capture: Array = [null]
	var dbg_capture: Array = [null]
	var card_maps: Array[Dictionary] = [{}]
	return func(kind: String, card_id: String) -> Dictionary:
		if kind == "asset":
			if asset_capture[0] is Dictionary:
				owner.call("_record_combat_projection_performance", "ai_available_scope_asset_hit", 0)
				return asset_capture[0] as Dictionary
			var started: int = Time.get_ticks_usec()
			# Original complete _state_error and availability production, once fresh.
			var actual: Dictionary = Asset.monster_skill_available_asset_view(owner.get("_asset_state") as Dictionary, actor_id)
			owner.call("_record_combat_projection_performance", "ai_available_scope_asset_native", Time.get_ticks_usec() - started)
			if Frozen.is_detachable_data(actual):
				asset_capture[0] = Frozen.detached_read_only(actual)
			return actual
		if not (dbg_capture[0] is Dictionary):
			var started: int = Time.get_ticks_usec()
			var actual: Dictionary = owner.call("_v076_ai_available_native_dbg_projection", actor_id) as Dictionary
			owner.call("_record_combat_projection_performance", "ai_available_scope_dbg_native", Time.get_ticks_usec() - started)
			if not Frozen.is_detachable_data(actual):
				return _scan_card(actual, kind, card_id) if kind != "dbg" else actual
			dbg_capture[0] = Frozen.detached_read_only(actual)
			card_maps[0] = _card_indexes((dbg_capture[0] as Dictionary).get("facts", {}) as Dictionary)
			if kind == "dbg":
				return actual
		else:
			owner.call("_record_combat_projection_performance", "ai_available_scope_dbg_hit", 0)
		if kind == "dbg":
			return dbg_capture[0] as Dictionary
		var index: Dictionary = card_maps[0].get(kind, {}) as Dictionary
		return (index.get(card_id, {}) as Dictionary).duplicate(true)


static func _card_indexes(facts: Dictionary) -> Dictionary:
	var hand: Dictionary = {}
	var queued: Dictionary = {}
	for zone: String in ["committed_escrow", "hand"]:
		for row: Variant in facts.get(zone, []) as Array:
			var card: Dictionary = row as Dictionary
			var card_id: String = str(card.get("instance_id", ""))
			if not queued.has(card_id):
				queued[card_id] = card.duplicate(true)
			if zone == "hand" and not hand.has(card_id):
				hand[card_id] = card.duplicate(true)
	return Frozen.detached_read_only({"hand": hand, "queued": queued})


static func _scan_card(projection: Dictionary, kind: String, card_id: String) -> Dictionary:
	var facts: Dictionary = projection.get("facts", {}) as Dictionary
	var zones: Array = ["hand"] if kind == "hand" else ["committed_escrow", "hand"]
	for zone: String in zones:
		for row: Variant in facts.get(zone, []) as Array:
			var card: Dictionary = row as Dictionary
			if str(card.get("instance_id", "")) == card_id:
				return card.duplicate(true)
	return {}


static func _native_owner(owner: Object) -> bool:
	var expected: Script = load("res://scripts/v075_runtime/v075_runtime_owner.gd") as Script
	return owner != null and is_same(owner.get_script(), expected)


static func _eligible(owner: Object, actor_id: String, queue: Array, legal: Array) -> bool:
	if not Thread.is_main_thread() or not _native_owner(owner) or not bool(owner.get("_v076_ai_available_read_scope_enabled")):
		return false
	if not _sources_and_policy_match(_programs(owner)):
		return false
	var bindings: Dictionary = owner.get("_dbg_by_player") as Dictionary
	var dbg: RefCounted = bindings.get(actor_id) as RefCounted
	var expected_dbg: Script = load("res://scripts/v07_semantic/v07_dbg_deck_core.gd") as Script
	if dbg == null or not is_same(dbg.get_script(), expected_dbg):
		return false
	var state: Dictionary = dbg.get("_state") as Dictionary
	var commodities: Variant = state.get("commodity_inventory", [])
	# This branch touches lazy-loaded Resource catalogs. Keep original getters.
	if not commodities is Array or not (commodities as Array).is_empty():
		return false
	return _plain({
		"queue": queue, "legal": legal, "asset": owner.get("_asset_state"),
		"facility_slots": owner.get("_facility_slots"), "dbg_state": state,
		"card_cache": owner.get("_v075_submission_card_cache"),
		"affordability_cache": owner.get("_v075_ai_submission_asset_preview_cache"),
		"diagnostics": owner.get("_combat_projection_performance"),
		"commodity_policy": owner.get("_v076_commodity_policy"), "batch": owner.get("_batch_number"),
	})


static func _sources_and_policy_match(programs: Array) -> bool:
	# Once/query: actual current complete source and mutable const data closure.
	for row: Array in programs:
		var program: Script = row[0] as Script
		if program == null or program.resource_path != row[1] or not is_same(program, load(row[1])):
			return false
		var source: String = program.source_code
		if row[1] == "res://scripts/presentation/v076_ai_available_query_context.gd":
			source = source.replace('const _SELF_SOURCE_DIGEST := "%s"' % _SELF_SOURCE_DIGEST, 'const _SELF_SOURCE_DIGEST := ""')
		if source.sha256_text().to_upper() != row[2]:
			return false
		var constants: Dictionary = program.get_script_constant_map()
		for key: Variant in constants:
			var value: Variant = constants[key]
			if value is Object:
				if not _known_import(str(row[1]), str(key), value as Object):
					return false
			elif not _plain(value):
				return false
	return true


static func _programs(owner: Object) -> Array:
	# Fresh literals: mutable const containers cannot select or rewrite the proof.
	return [
		[owner.get_script() as Script, "res://scripts/v075_runtime/v075_runtime_owner.gd", "98740F251F7E86F636FA416550ECCE8C632AC295EB4EBE961C397CE017583A34"],
		[load("res://scripts/v074_runtime/v074_runtime_owner.gd") as Script, "res://scripts/v074_runtime/v074_runtime_owner.gd", "0F8914C0006293F8AE31BFD947274E3C495DF16DF6BA8D8F356F0B25B457A961"],
		[load("res://scripts/v073_runtime/v073_sample_runtime_owner.gd") as Script, "res://scripts/v073_runtime/v073_sample_runtime_owner.gd", "876F892E8E431E15CB64383301A881E0CF98EF4A7B3B97ECCCCE5241D62DB806"],
		[load("res://scripts/v07_semantic/v07_asset_batch_core.gd") as Script, "res://scripts/v07_semantic/v07_asset_batch_core.gd", "8A7B493248EBFF66B1DD54D7097FC30BFBA642198ED22DCBA95682037C52AC1E"],
		[load("res://scripts/v07_semantic/v07_dbg_deck_core.gd") as Script, "res://scripts/v07_semantic/v07_dbg_deck_core.gd", "3BFE1F74777F58F10B875913A82740D197A88082207CD3FF31D690B15407F118"],
		[load("res://scripts/v07_semantic/v072_card_definition_registry.gd") as Script, "res://scripts/v07_semantic/v072_card_definition_registry.gd", "66BFD6D5D019A88CDACE6AA763F3B3A68955A797F0450235BE663C02D0EE6452"],
		[load("res://scripts/v074/facility/v074_card_definition_registry.gd") as Script, "res://scripts/v074/facility/v074_card_definition_registry.gd", "D67E6E6C5C6A8F962075EA83FFD6A1AB0DEE7F9C644C0D845D9927152F68FB7E"],
		[load("res://scripts/v075/cards/v075_card_definition_registry.gd") as Script, "res://scripts/v075/cards/v075_card_definition_registry.gd", "0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932"],
		[load("res://scripts/v074/facility/v074_facility_type_registry.gd") as Script, "res://scripts/v074/facility/v074_facility_type_registry.gd", "4801EB041311ECF8B5D7616E58CCA49E7B1D98B14380D2F49FF1F966871250FF"],
		[load("res://scripts/presentation/v076_frozen_native_read_context.gd") as Script, "res://scripts/presentation/v076_frozen_native_read_context.gd", "06230B18B4328368229ADB8E1542A9C13F4A01B84A4A7E67E4F858E8F58201A5"],
		[load("res://scripts/v07_semantic/v07_unified_card_track_core.gd") as Script, "res://scripts/v07_semantic/v07_unified_card_track_core.gd", "60C15D379EDDE69E5DD325165D1502E668E788AFBD82C4BC86581DE9A6BFCC0B"],
		[load("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd") as Script, "res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd", "01A82C9F97411A03934778F6E225E8B9C4C9915375E4B433B5F8AC829F95670A"],
		[load("res://scripts/v076/economy/v076_commodity_wire.gd") as Script, "res://scripts/v076/economy/v076_commodity_wire.gd", "9B8F943BA6A5AE5C7080CFBB011B570769F753E13E66492E79324C18E015E588"],
		[load("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd") as Script, "res://scripts/v076/economy/v076_commodity_native_source_adapter.gd", "CFAD49188FFA3B9F7FCD9E8C573172E6FBC46F90FDB48AFAAC6697615423D7DC"],
		[load("res://scripts/v076/economy/v076_commodity_inventory_transaction.gd") as Script, "res://scripts/v076/economy/v076_commodity_inventory_transaction.gd", "A284C71C6F6CFD0821B6E96984C3FD2722333EA2537FC7BC8556F6142349396C"],
		[load("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd") as Script, "res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd", "DC15182C62CACACBE65E88AFA35B74EF89AAEE3D276BB12FF618BA88E3EE6249"],
		[load("res://scripts/presentation/v076_ai_available_query_context.gd") as Script, "res://scripts/presentation/v076_ai_available_query_context.gd", _SELF_SOURCE_DIGEST],
	]


static func _known_import(program_path: String, key: String, value: Object) -> bool:
	# Named inner classes are immutable compiled Script consts, not preload imports.
	# Their exact parent source is already in the full source closure above.
	if program_path == "res://scripts/v073_runtime/v073_sample_runtime_owner.gd" and key in ["TrustedTimeAuthority", "CashParticipant", "PersonalDiscardParticipant", "AcquisitionParticipantRouter", "VictoryAuthority"]:
		return _known_empty_inner_script("res://scripts/v073_runtime/v073_sample_runtime_owner.gd", key, value)
	if program_path == "res://scripts/v076/economy/v076_commodity_inventory_transaction.gd" and key == "InventoryState":
		return _known_empty_inner_script("res://scripts/v076/economy/v076_commodity_inventory_transaction.gd", "InventoryState", value)
	match program_path:
		"res://scripts/v075_runtime/v075_runtime_owner.gd":
			match key:
				"TRACK_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_unified_card_track_core.gd"))
				"TRACK_ACQUISITION_PORT": return is_same(value, load("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd"))
				"DBG_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_dbg_deck_core.gd"))
				"ASSET_BATCH_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_asset_batch_core.gd"))
				"FACILITY_CORE": return is_same(value, load("res://scripts/v07_semantic/v073_fixed_order_facility_contention_core.gd"))
				"SOLAR_VICTORY_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_solar_victory_core.gd"))
				"PLAYER_ADAPTER": return is_same(value, load("res://scripts/v07_adapters/v07_canonical_player_projection_adapter.gd"))
				"AI_ADAPTER": return is_same(value, load("res://scripts/v07_adapters/v07_canonical_ai_observation_adapter.gd"))
				"MapRequest": return is_same(value, load("res://scripts/v074/map/map_genesis_request_v1.gd"))
				"MapGenesis": return is_same(value, load("res://scripts/v074/map/v074_map_genesis_core.gd"))
				"FacilityTypes": return is_same(value, load("res://scripts/v074/facility/v074_facility_type_registry.gd"))
				"FacilityCore": return is_same(value, load("res://scripts/v074/facility/v074_facility_runtime_core.gd"))
				"CardDefinitions": return is_same(value, load("res://scripts/v074/facility/v074_card_definition_registry.gd"))
				"WarehouseCardCatalog": return is_same(value, load("res://scripts/v074/warehouse/v074_warehouse_card_catalog.gd"))
				"PlayerMapAdapter": return is_same(value, load("res://scripts/v074/player/v074_player_map_projection_adapter.gd"))
				"MapTargetBinding": return is_same(value, load("res://scripts/v074/player/v074_map_target_binding_v1.gd"))
				"AiMapAdapter": return is_same(value, load("res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd"))
				"PlanetPresentationAdapter": return is_same(value, load("res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd"))
				"SharedSushiTrackCore": return is_same(value, load("res://scripts/v074/track/v074_shared_sushi_track_core.gd"))
				"ChapterRuntimeSetup": return is_same(value, load("res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd"))
				"ChapterCommoditySupply": return is_same(value, load("res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd"))
				"CommodityEconomyCore": return is_same(value, load("res://scripts/v076/economy/v076_commodity_runtime_core.gd"))
				"CommodityInstallBridge": return is_same(value, load("res://scripts/v076/economy/v076_commodity_install_authority_bridge.gd"))
				"CommodityNativeFacade": return is_same(value, load("res://scripts/v076/economy/v076_commodity_native_owner_facade.gd"))
				"CommodityCandidateProfile": return is_same(value, load("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd"))
				"CommoditySourceAdapter": return is_same(value, load("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd"))
				"CommodityWire": return is_same(value, load("res://scripts/v076/economy/v076_commodity_wire.gd"))
				"CardDefinitionsV075": return is_same(value, load("res://scripts/v075/cards/v075_card_definition_registry.gd"))
				"ALPHA01_CONTENT_MANIFEST": return is_same(value, load("res://resources/content/alpha01/alpha01_content_manifest.tres"))
				"PublicActionBatchCore": return is_same(value, load("res://scripts/v075/runtime/v075_public_action_batch_core.gd"))
				"CombatCatalog": return is_same(value, load("res://scripts/v075/combat/v075_combat_catalog.gd"))
				"CapabilityCatalog": return is_same(value, load("res://scripts/v075/combat/v075_combat_capability_catalog.gd"))
				"MonsterAutonomyCore": return is_same(value, load("res://scripts/v075/monster/v075_monster_autonomy_core.gd"))
				"MonsterSourceCore": return is_same(value, load("res://scripts/v075/monster/v075_monster_source_core.gd"))
				"CombatProjectionAdapter": return is_same(value, load("res://scripts/v075/player/v075_combat_projection_adapter.gd"))
				"CombatAIAdapter": return is_same(value, load("res://scripts/v075/ai/v075_combat_ai_adapter.gd"))
				"V074AIMapAdapter": return is_same(value, load("res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd"))
				"CombatCandidate": return is_same(value, load("res://scripts/v075/ai/v075_ai_combat_action_candidate_v1.gd"))
				"FacilityDamageBridge": return is_same(value, load("res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd"))
				"FacilityDamageIntent": return is_same(value, load("res://scripts/v075/combat/facility_combat_damage_intent_v1.gd"))
				"CombatTelemetryBridge": return is_same(value, load("res://scripts/v075/telemetry/v075_combat_telemetry_bridge.gd"))
				"CombatPresentationConsumer": return is_same(value, load("res://scripts/v075/presentation/v075_combat_presentation_consumer.gd"))
				"PresentationReceiptIdentity": return is_same(value, load("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd"))
				"V076StateCodec": return is_same(value, load("res://scripts/v076/simulation/v076_authority_state_codec.gd"))
				"V076CombatDamageCore": return is_same(value, load("res://scripts/v075/combat/v075_combat_damage_core.gd"))
				"MilitaryMissionCore": return is_same(value, load("res://scripts/v075/military/v075_military_mission_core.gd"))
				"MapProjectionWorkerJob": return is_same(value, load("res://scripts/presentation/v076_map_projection_worker_job.gd"))
				"SnapshotTail": return is_same(value, load("res://scripts/presentation/v076_player_snapshot_tail.gd"))
				"AvailableQueryContext": return is_same(value, load("res://scripts/presentation/v076_ai_available_query_context.gd"))
				"FrozenNativeContext": return is_same(value, load("res://scripts/presentation/v076_frozen_native_read_context.gd"))
				"PrimitiveProfileMerge": return is_same(value, load("res://scripts/presentation/v076_primitive_operation_profile_merge.gd"))
		"res://scripts/v074_runtime/v074_runtime_owner.gd":
			match key:
				"TRACK_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_unified_card_track_core.gd"))
				"TRACK_ACQUISITION_PORT": return is_same(value, load("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd"))
				"DBG_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_dbg_deck_core.gd"))
				"ASSET_BATCH_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_asset_batch_core.gd"))
				"FACILITY_CORE": return is_same(value, load("res://scripts/v07_semantic/v073_fixed_order_facility_contention_core.gd"))
				"SOLAR_VICTORY_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_solar_victory_core.gd"))
				"PLAYER_ADAPTER": return is_same(value, load("res://scripts/v07_adapters/v07_canonical_player_projection_adapter.gd"))
				"AI_ADAPTER": return is_same(value, load("res://scripts/v07_adapters/v07_canonical_ai_observation_adapter.gd"))
				"MapRequest": return is_same(value, load("res://scripts/v074/map/map_genesis_request_v1.gd"))
				"MapGenesis": return is_same(value, load("res://scripts/v074/map/v074_map_genesis_core.gd"))
				"FacilityTypes": return is_same(value, load("res://scripts/v074/facility/v074_facility_type_registry.gd"))
				"FacilityCore": return is_same(value, load("res://scripts/v074/facility/v074_facility_runtime_core.gd"))
				"CardDefinitions": return is_same(value, load("res://scripts/v074/facility/v074_card_definition_registry.gd"))
				"WarehouseCardCatalog": return is_same(value, load("res://scripts/v074/warehouse/v074_warehouse_card_catalog.gd"))
				"PlayerMapAdapter": return is_same(value, load("res://scripts/v074/player/v074_player_map_projection_adapter.gd"))
				"MapTargetBinding": return is_same(value, load("res://scripts/v074/player/v074_map_target_binding_v1.gd"))
				"AiMapAdapter": return is_same(value, load("res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd"))
				"PlanetPresentationAdapter": return is_same(value, load("res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd"))
				"SharedSushiTrackCore": return is_same(value, load("res://scripts/v074/track/v074_shared_sushi_track_core.gd"))
		"res://scripts/v073_runtime/v073_sample_runtime_owner.gd":
			match key:
				"TRACK_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_unified_card_track_core.gd"))
				"TRACK_ACQUISITION_PORT": return is_same(value, load("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd"))
				"DBG_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_dbg_deck_core.gd"))
				"ASSET_BATCH_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_asset_batch_core.gd"))
				"FACILITY_CORE": return is_same(value, load("res://scripts/v07_semantic/v073_fixed_order_facility_contention_core.gd"))
				"SOLAR_VICTORY_CORE": return is_same(value, load("res://scripts/v07_semantic/v07_solar_victory_core.gd"))
				"PLAYER_ADAPTER": return is_same(value, load("res://scripts/v07_adapters/v07_canonical_player_projection_adapter.gd"))
				"AI_ADAPTER": return is_same(value, load("res://scripts/v07_adapters/v07_canonical_ai_observation_adapter.gd"))
		"res://scripts/v07_semantic/v07_asset_batch_core.gd":
			match key:
				"FrozenContext": return is_same(value, load("res://scripts/presentation/v076_frozen_native_read_context.gd"))
				"CardDefinitions": return is_same(value, load("res://scripts/v07_semantic/v072_card_definition_registry.gd"))
		"res://scripts/v07_semantic/v07_dbg_deck_core.gd":
			match key:
				"TrackCore": return is_same(value, load("res://scripts/v07_semantic/v07_unified_card_track_core.gd"))
				"AcquisitionPort": return is_same(value, load("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd"))
				"CardDefinitions": return is_same(value, load("res://scripts/v07_semantic/v072_card_definition_registry.gd"))
				"V074CardDefinitions": return is_same(value, load("res://scripts/v074/facility/v074_card_definition_registry.gd"))
				"V075CardDefinitions": return is_same(value, load("res://scripts/v075/cards/v075_card_definition_registry.gd"))
				"CARD_RUNTIME_CATALOG_V06": return is_same(value, load("res://resources/cards/runtime/card_runtime_catalog_v06.tres"))
				"PRESENTATION_ASSET_CATALOG": return is_same(value, load("res://resources/presentation/alpha01_card_illustration_catalog.tres"))
		"res://scripts/v074/facility/v074_card_definition_registry.gd":
			match key:
				"FacilityTypes": return is_same(value, load("res://scripts/v074/facility/v074_facility_type_registry.gd"))
		"res://scripts/v075/cards/v075_card_definition_registry.gd":
			match key:
				"V074Definitions": return is_same(value, load("res://scripts/v074/facility/v074_card_definition_registry.gd"))
		"res://scripts/v07_semantic/v07_unified_card_track_core.gd":
			match key:
				"CardDefinitions": return is_same(value, load("res://scripts/v07_semantic/v072_card_definition_registry.gd"))
				"V074CardDefinitions": return is_same(value, load("res://scripts/v074/facility/v074_card_definition_registry.gd"))
				"V075CardDefinitions": return is_same(value, load("res://scripts/v075/cards/v075_card_definition_registry.gd"))
				"CARD_RUNTIME_CATALOG_V06": return is_same(value, load("res://resources/cards/runtime/card_runtime_catalog_v06.tres"))
				"ChapterCommoditySupply": return is_same(value, load("res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd"))
				"V076FrozenPrepareData": return is_same(value, load("res://scripts/presentation/v076_frozen_native_read_context.gd"))
		"res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd":
			match key:
				"TrackCore": return is_same(value, load("res://scripts/v07_semantic/v07_unified_card_track_core.gd"))
		"res://scripts/v076/economy/v076_commodity_native_source_adapter.gd":
			match key:
				"WIRE": return is_same(value, load("res://scripts/v076/economy/v076_commodity_wire.gd"))
				"INVENTORY": return is_same(value, load("res://scripts/v076/economy/v076_commodity_inventory_transaction.gd"))
		"res://scripts/v076/economy/v076_commodity_inventory_transaction.gd":
			match key:
				"WIRE": return is_same(value, load("res://scripts/v076/economy/v076_commodity_wire.gd"))
		"res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd":
			match key:
				"WIRE": return is_same(value, load("res://scripts/v076/economy/v076_commodity_wire.gd"))
		"res://scripts/presentation/v076_ai_available_query_context.gd":
			match key:
				"Frozen": return is_same(value, load("res://scripts/presentation/v076_frozen_native_read_context.gd"))
				"Asset": return is_same(value, load("res://scripts/v07_semantic/v07_asset_batch_core.gd"))
	return false


static func _known_empty_inner_script(parent_path: String, key: String, value: Object) -> bool:
	var parent: Script = load(parent_path) as Script
	if parent == null or not value is Script:
		return false
	var actual: Script = value as Script
	var constants: Dictionary = parent.get_script_constant_map()
	return is_same(actual, constants.get(key)) and actual.resource_path.is_empty() and actual.source_code.is_empty()


static func _plain(value: Variant, depth: int = 0) -> bool:
	if depth > 64:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME:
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
		TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_STRING_ARRAY:
			return true
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			for scalar: float in value:
				if not is_finite(scalar):
					return false
			return true
		TYPE_ARRAY:
			var array: Array = value as Array
			if array.is_typed() and (array.get_typed_builtin() == TYPE_OBJECT or array.get_typed_script() != null or not array.get_typed_class_name().is_empty()):
				return false
			for child: Variant in array:
				if not _plain(child, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			var dictionary: Dictionary = value as Dictionary
			if dictionary.is_typed() and (dictionary.get_typed_key_builtin() == TYPE_OBJECT or dictionary.get_typed_value_builtin() == TYPE_OBJECT or dictionary.get_typed_key_script() != null or dictionary.get_typed_value_script() != null or not dictionary.get_typed_key_class_name().is_empty() or not dictionary.get_typed_value_class_name().is_empty()):
				return false
			for key: Variant in dictionary:
				if typeof(key) not in [TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME] or not _plain(dictionary[key], depth + 1):
					return false
			return true
	return false
