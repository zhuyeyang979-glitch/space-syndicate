extends SceneTree

# Guarded real desktop-target CMD and ordinary controls only.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var evidence := OS.get_environment("V076_COMBAT_HUB_QA_EVIDENCE")
	var profiles := OS.get_environment("V076_COMBAT_HUB_QA_PROFILES")
	var size := OS.get_environment("V076_COMBAT_HUB_QA_SIZE")
	var pwsh := OS.get_environment("V076_COMBAT_HUB_QA_PWSH")
	var godot := OS.get_environment("V076_COMBAT_HUB_QA_GODOT")
	var earned := OS.get_environment("V076_COMBAT_HUB_QA_EARNED")
	var earned_sha := OS.get_environment("V076_COMBAT_HUB_QA_EARNED_SHA256")
	if not evidence.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or not profiles.to_lower().begins_with("e:/spacesyndicatedata/profiles/") or size not in ["1280x800", "1600x960"] or not FileAccess.file_exists(pwsh) or not FileAccess.file_exists(godot) or not FileAccess.file_exists(earned) or earned_sha.length() != 64:
		push_error("Combat Hub requires guarded E paths and earned prerequisite proof")
		quit(1)
		return
	var output: Array = []
	var args: PackedStringArray = ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ProjectSettings.globalize_path("res://tools/invoke_track_copy_v4_combat_hub_gui_qa.ps1"), "-EvidenceRoot", evidence, "-ValidationProfilesRoot", profiles, "-WindowSize", size, "-GodotPath", godot, "-EarnedManifest", earned, "-EarnedManifestSHA256", earned_sha]
	var code := OS.execute(pwsh, args, output, true, false)
	for line: Variant in output:
		print(str(line))
	var path := evidence.path_join("runtime-gui/combat-hub-c4-gui-report.json")
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var passed: bool = code == 0 and report is Dictionary and report.get("status") == "PASS" and int(report.get("failed_check_count", -1)) == 0 and bool(report.get("actual_controls_lifecycle_verified", false)) and bool(report.get("normal_exit_verified", false))
	print("V076_TRACK_COPY_V4_COMBAT_HUB|status=%s|window=%s|report=%s" % ["PASS" if passed else "FAIL", size, path])
	quit(0 if passed else 1)

class TrackCopySemanticChecks extends Node:
	var Track
	var Owner
	var CurrentOwner
	var CombatOwner
	var SharedTrack
	var Port
	var ActorCheckpoint
	var BatchPending
	var Adapter
	const FLAG := "V076_TRACK_FINGERPRINT_OWNED_COPY_REUSE"
	const FIXED_FLAGS := {
		"V076_NATIVE_TRACK_FINGERPRINT_SINGLE_DETACH": "0",
		"V076_NATIVE_PREPARE_LOCAL_READS": "0",
		"V076_NATIVE_PREPARE_LOCAL_FULL_HASH": "0",
		"V076_NATIVE_REGISTRATION_REUSE": "1",
	}
	const DIAGNOSTIC_FIELDS := [
		"_acquisition_operation_performance", "_v076_actor_capture_performance", "_resolution_operation_performance",
		"_combat_projection_performance", "_v076_consume_slow_tick_traces",
		"_v076_consume_ai_actor_traces",
	]
	var _checks: int = 0
	var _failures: Array[String] = []
	var _rows: Array[Dictionary] = []
	var _skipped: Dictionary = {}
	var _differences: Dictionary = {}
	var _binding_proofs: Array[Dictionary] = []
	var _initial_binding_by_owner: Dictionary = {}
	var _cues: Dictionary = {"off": [], "on": []}

	func _ready() -> void:
		call_deferred("_run")

	func _expect(ok: bool, label: String) -> void:
		_checks += 1
		if not ok:
			_failures.append(label)
			print("V076_TRACK_COPY_V4_SEMANTIC_CHECK_FAIL|" + label)

	func _same(a: Variant, b: Variant, label: String) -> void:
		var equal: bool = var_to_bytes(a) == var_to_bytes(b)
		_expect(equal, label)
		if not equal:
			var left: Variant = bytes_to_var(a) if a is PackedByteArray else a
			var right: Variant = bytes_to_var(b) if b is PackedByteArray else b
			var paths: Array[Dictionary] = []
			_diff_paths(left, right, "$", paths)
			_differences[label] = paths
			print("V076_TRACK_COPY_V4_SEMANTIC_DIFF|" + label + "|" + JSON.stringify(paths))

	func _diff_paths(a: Variant, b: Variant, path: String, rows: Array[Dictionary]) -> void:
		if rows.size() >= 32 or var_to_bytes(a) == var_to_bytes(b):
			return
		if a is Dictionary and b is Dictionary:
			var keys: Array = a.keys()
			for key: Variant in b:
				if not keys.has(key):
					keys.append(key)
			for key: Variant in keys:
				if not a.has(key) or not b.has(key):
					rows.append({"path": path + "/" + str(key), "reason": "missing_key"})
				else:
					_diff_paths(a[key], b[key], path + "/" + str(key), rows)
			return
		if a is Array and b is Array and a.size() == b.size():
			for index: int in range(a.size()):
				_diff_paths(a[index], b[index], path + "/" + str(index), rows)
			return
		rows.append({"path": path, "left": str(a), "right": str(b), "type_left": typeof(a), "type_right": typeof(b)})

	func _select(on: bool) -> void:
		OS.set_environment(FLAG, "1" if on else "0")
		for name: String in FIXED_FLAGS:
			_expect(OS.get_environment(name) == FIXED_FLAGS[name], "fixed validation flag " + name)

	func _load_programs() -> bool:
		# Ordinary outer GUI script parsing does not preload any game source.
		# Only this Node's independent semantic run reaches these loads.
		Track = load("res://scripts/v07_semantic/v07_unified_card_track_core.gd") as Script
		Owner = load("res://scripts/v073_runtime/v073_sample_runtime_owner.gd") as Script
		CurrentOwner = load("res://scripts/v075_runtime/v075_runtime_owner.gd") as Script
		CombatOwner = load("res://scripts/v075/runtime/v075_combat_runtime_owner.gd") as Script
		SharedTrack = load("res://scripts/v074/track/v074_shared_sushi_track_core.gd") as Script
		Port = load("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd") as Script
		ActorCheckpoint = load("res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd") as Script
		BatchPending = load("res://scripts/presentation/v076_batch_combat_maintenance_pending.gd") as Script
		Adapter = load("res://scripts/v075/ai/v075_combat_ai_adapter.gd") as Script
		for program: Script in [Track, Owner, CurrentOwner, CombatOwner, SharedTrack, Port, ActorCheckpoint, BatchPending, Adapter]:
			if program == null:
				push_error("Semantic candidate dependency load failed")
				return false
		return true

	func _sources() -> Dictionary:
		var result: Dictionary = {}
		for program: Script in [Track, Owner, CurrentOwner, CombatOwner, SharedTrack, Port, ActorCheckpoint, BatchPending, Adapter]:
			var path: String = program.resource_path
			result[path] = {"file_sha256": FileAccess.get_sha256(path), "compiled_source_sha256": program.source_code.sha256_text()}
			_expect(result[path]["file_sha256"] == result[path]["compiled_source_sha256"], "loaded/file source exact " + path)
		return result

	func _run() -> void:
		var report_path: String = OS.get_environment("V076_TRACK_COPY_SEMANTIC_REPORT")
		if not report_path.replace("\\", "/").to_lower().begins_with("e:/spacesyndicatedata/evidence/") or FileAccess.file_exists(report_path):
			push_error("Semantic Bench requires a new explicit E evidence report path")
			print("V076_TRACK_COPY_V4_SEMANTIC|status=FAIL|reason=report_path_invalid_or_existing")
			get_tree().quit(1)
			return
		var prior: Dictionary = {FLAG: OS.get_environment(FLAG)}
		for name: String in FIXED_FLAGS:
			prior[name] = OS.get_environment(name)
			OS.set_environment(name, FIXED_FLAGS[name])
		_select(false)
		if not _load_programs():
			for name: String in prior:
				OS.set_environment(name, prior[name])
			print("V076_TRACK_COPY_V4_SEMANTIC|status=FAIL|reason=dependency_load_failed")
			get_tree().quit(1)
			return
		var before_sources: Dictionary = _sources()
		_expect(Track.source_code.contains("static func _canonical_json_fingerprint_owned_local"), "candidate owned-copy helper mounted")
		_expect(Track.source_code.contains(FLAG), "candidate copy-only switch mounted")
		_expect(SharedTrack.get_base_script() == Track, "exact SharedTrack base is mounted Track")
		_fingerprints()
		_lifecycle()
		_transaction_pair("normal_card", false)
		_transaction_pair("commodity_card", false)
		_transaction_pair("normal_card", true)
		_invalid_inputs()
		_ai_pair()
		var after_sources: Dictionary = _sources()
		_same(before_sources, after_sources, "all compiled and FileAccess source hashes unchanged")
		for name: String in prior:
			OS.set_environment(name, prior[name])
		var report: Dictionary = {
			"schema": "V076TrackCopyV4SemanticV1", "status": "PASS" if _failures.is_empty() else "FAIL",
			"checks": _checks, "failures": _failures, "cases": _rows,
			"execution_flags_during_pair": FIXED_FLAGS, "copy_flag": FLAG,
			"source_before": before_sources, "source_after": after_sources,
			"explicitly_skipped_reflection_fields": _skipped, "lifecycle_cues": _cues, "complete_data_differences": _differences, "raw_verified_engine_binding_handles": _binding_proofs,
			"scope": "Current mounted source OFF/ON explicit API component parity; no real-control, GUI, FPS or commercial verdict.",
			"player_count": 8, "compiled_source_fault_injection": "UNTESTED: no Script.source_code mutation permitted",
			"is_pure_data_validation_count": "No runtime counter exists; preserved second validation requires source review.",
			"whole_game": false, "visual_acceptance": false,
		}
		var file: FileAccess = FileAccess.open(report_path, FileAccess.WRITE)
		_expect(file != null, "semantic report opened")
		report["checks"] = _checks
		report["failures"] = _failures
		report["status"] = "PASS" if _failures.is_empty() else "FAIL"
		if file != null:
			file.store_string(JSON.stringify(report, "\t", true))
			file.flush()
			if file.get_error() != OK:
				_expect(false, "semantic report complete write")
			file.close()
		print("V076_TRACK_COPY_V4_SEMANTIC|status=%s|checks=%d|failures=%d|report=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size(), report_path])
		call_deferred("_finish_cleanly", 0 if _failures.is_empty() else 1)

	func _finish_cleanly(code: int) -> void:
		# Let deferred calls unwind, then release the Bench's own script handles
		# and Node before requesting process exit. Do not suppress diagnostics.
		Track = null
		Owner = null
		CurrentOwner = null
		CombatOwner = null
		SharedTrack = null
		Port = null
		ActorCheckpoint = null
		BatchPending = null
		Adapter = null
		var tree: SceneTree = get_tree()
		tree.create_timer(0.1).timeout.connect(tree.quit.bind(code))
		queue_free()

	func _fingerprints() -> void:
		var typed: Dictionary[String, Variant] = {"z": [true, 7], "a": String.chr(0x4e2d)}
		var empty_dict: Dictionary[String, Variant] = {}
		var empty_array: Array[int] = []
		var values: Array = ["", "quote\"slash\\/\n", String.chr(0x4e2d), true, false, 0, -1,
			9223372036854775807, -9223372036854775807 - 1, [], {}, typed, empty_dict, empty_array,
			{"z": [7, false], "a": {"": "leaf"}}, {"seal": "old", "body": {"a": 1}},
			{String.chr(0x10000): "astral", String.chr(0xe000): "bmp", "e" + String.chr(0x301): 3},
			null, [null], 0.0, NAN, INF, Vector2.ZERO, PackedInt32Array([1]), {1: "invalid key"},
			{"bad": RefCounted.new()}, {"seal": null, "body": 1}]
		for depth: int in [1, 8, 32, 64, 65]:
			var nested: Variant = "leaf"
			for index: int in range(depth):
				nested = {"a": nested}
			values.append(nested)
		for index: int in range(values.size()):
			var value: Variant = values[index]
			var before: PackedByteArray = var_to_bytes(value)
			var pure: bool = Track.is_pure_data(value)
			_select(false)
			var old_json: String = Track.canonical_json(value)
			_select(true)
			_expect(Track.canonical_json(value) == old_json, "public canonical_json unchanged %d" % index)
			for omitted: String in ["", "seal", "missing"]:
				_select(false)
				var old: String = Track.fingerprint(value, omitted)
				_select(true)
				var actual: String = Track.fingerprint(value, omitted)
				_expect(old == actual, "fingerprint exact %d/%s" % [index, omitted])
				_expect(not actual.is_empty() if pure else actual.is_empty(), "pure/unsupported still accepted/rejected %d/%s" % [index, omitted])
			if value is Dictionary and pure:
				var sealed: Dictionary = Track.sealed_copy(value, "seal")
				sealed["test.detached.result"] = true
			_expect(var_to_bytes(value) == before, "input and typed metadata immutable %d" % index)
		_rows.append({"case": "fingerprints", "value_count": values.size(), "depths": [1, 8, 32, 64, 65], "omissions": ["", "seal", "missing"]})

	func _lifecycle() -> void:
		var players: Array[String] = []
		for index: int in range(8):
			players.append("player.copyv4.%d" % index)
		var off: RefCounted = Track.new()
		var on: RefCounted = Track.new()
		var config: Dictionary = {"match_instance_id": "match.copyv4.semantic", "local_visible_slot_count": 10}
		_select(false)
		var old: Dictionary = off.call("start_match", players, 900626424, config)
		_select(true)
		var current: Dictionary = on.call("start_match", players, 900626424, config)
		_expect(bool(old.get("accepted", false)), "real eight-seat Track genesis")
		_same(old, current, "Track genesis exact")
		for step: int in range(4):
			_select(false)
			var old_state: Dictionary = off.call("core_authority_v1")
			var old_save: Dictionary = off.call("save_state_v1")
			_select(true)
			_same(old_state, on.call("core_authority_v1"), "full Track authority/RNG step %d" % step)
			_same(old_save, on.call("save_state_v1"), "full Track save step %d" % step)
			for actor: String in players:
				_select(false)
				var view: Dictionary = off.call("player_projection_v1", actor)
				_select(true)
				_same(view, on.call("player_projection_v1", actor), "all-eight complete viewer DTO step %d/%s" % [step, actor])
			_same(old_state, off.call("core_authority_v1"), "OFF projection no authority mutation")
			_same(old_state, on.call("core_authority_v1"), "ON projection no authority mutation")
			if step < 3:
				_select(false)
				var old_intent: Dictionary = off.call("build_intent_v1", "intent.copyv4.%d" % step, "system", Track.ACTION_ADVANCE_TRACK, {"steps": 1})
				var old_receipt: Dictionary = off.call("apply_intent_v1", old_intent)
				_select(true)
				var new_intent: Dictionary = on.call("build_intent_v1", "intent.copyv4.%d" % step, "system", Track.ACTION_ADVANCE_TRACK, {"steps": 1})
				var new_receipt: Dictionary = on.call("apply_intent_v1", new_intent)
				_same(old_intent, new_intent, "advance request/order exact")
				_expect(bool(old_receipt.get("accepted", false)), "real Track advance")
				_same(old_receipt, new_receipt, "advance receipt/RNG exact")

	func _new_owner(current: bool = false, lane: String = "") -> Node:
		_select(false)
		var node: Node = CurrentOwner.new() if current else Owner.new()
		node.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(node)
		if current:
			var combat: Node = CombatOwner.new()
			combat.process_mode = Node.PROCESS_MODE_DISABLED
			add_child(combat)
			_expect(bool(node.call("bind_combat_owner", combat).get("accepted", false)), "real current Combat binding")
			node.set_meta("semantic_combat_node", combat)
			node.connect("deck_lifecycle_presentation_receipt_ready", _capture_cue.bind(lane))
		var started: Dictionary = node.call("start_new_game", 8, 901626424 if current else 900626424, true, false,
			{"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"} if current else {})
		_expect(bool(started.get("accepted", false)), "real exact eight-seat Owner genesis")
		if current:
			_expect(str(node.get("_new_game_transaction_stage")) == "idle" and (node.get("_new_game_transaction") as Dictionary).is_empty(), "initialization transaction fully finalized")
		return node

	func _capture_cue(receipt: Dictionary, lane: String) -> void:
		(_cues[lane] as Array).append(receipt.duplicate(true))

	func _free_owner(node: Node) -> void:
		var combat: Node = node.get_meta("semantic_combat_node") as Node if node.has_meta("semantic_combat_node") else null
		# Final parity snapshots are complete. Use the existing public detach.
		for dbg: RefCounted in (node.get("_dbg_by_player") as Dictionary).values():
			_expect((dbg.get("_commodity_install_compound_scope") as Dictionary).is_empty(), "teardown has no active commodity compound scope")
			var unbound: Dictionary = dbg.call("unbind_unified_track_receipt_authority")
			_expect(unbound.get("reason_code") == "track_receipt_authority_unbound" and unbound.get("bound") == false, "existing public DBG receipt-authority detach")
		(node.get("_track_core") as RefCounted).call("_v076_clear_registration_revalidation")
		node.free()
		if is_instance_valid(combat):
			combat.free()

	func _offer(owner: Node, kind: String) -> Dictionary:
		var track: RefCounted = owner.get("_track_core") as RefCounted
		for actor: String in owner.call("player_ids") as Array:
			if kind == "normal_card" and not bool(owner.call("_normal_card_cash_quote_for_viewer", actor).get("credits_affordable", false)):
				continue
			var projection: Dictionary = track.call("player_projection_v1", actor)
			for item: Dictionary in projection.get("viewer_private_facts", {}).get("own_segment_items", []) as Array:
				if item.get("card_kind") != kind or not bool(item.get("claimable", false)):
					continue
				var identity: Dictionary = track.call("visible_source_identity_v1", actor, str(item.get("instance_id", "")))
				if identity.get("source_kind") == kind and identity.get("segment_owner_id") == actor:
					return {"actor": actor, "source": item["instance_id"]}
		return {}

	func _cash(owner: Node, actor: String) -> RefCounted:
		return (((owner.get("_acquisition_routers") as Dictionary)["cash"].get("_participants_by_actor") as Dictionary)[actor]) as RefCounted

	func _data_tree(value: Variant) -> bool:
		if typeof(value) in [TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID]:
			return false
		if value is Array:
			for child: Variant in value:
				if not _data_tree(child):
					return false
		elif value is Dictionary:
			for key: Variant in value:
				if not _data_tree(key) or not _data_tree(value[key]):
					return false
		return true

	func _fields(object: Object) -> Dictionary:
		var result: Dictionary = {}
		for property: Dictionary in object.get_property_list():
			if (int(property.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
				continue
			var key: String = str(property.get("name", ""))
			var value: Variant = object.get(key)
			if key in DIAGNOSTIC_FIELDS or not _data_tree(value):
				_skipped[object.get_class() + "/" + key] = "timing-only container" if key in DIAGNOSTIC_FIELDS else "object/callable/signal/RID graph; domain checkpoints compared separately"
				continue
			result[key] = value.duplicate(true) if value is Dictionary or value is Array else value
		return result

	func _authority(owner: Node) -> PackedByteArray:
		var track: RefCounted = owner.get("_track_core") as RefCounted
		var port: RefCounted = owner.get("_track_port") as RefCounted
		var result: Dictionary = {"owner_data": _fields(owner), "track": track.call("core_authority_v1"),
			"track_checkpoint": track.call("capture_checkpoint_v1"), "track_data": _fields(track),
			"port_journal": port.call("capture_receipt_journal_v1"), "port_data": _fields(port), "players": {}, "routers": {}}
		var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
		# Engine allocation handles differ between two independent live instances.
		# Validate every stored handle against the actual object, retain raw proof,
		# then compare the same verified domain binding symbol. Rule issuer IDs
		# and every ledger, sequence, tick and authority_id remain unchanged.
		var port_data: Dictionary = result["port_data"]
		_expect(int(port_data["_track_instance_id"]) == track.get_instance_id(), "Port stored Track handle matches actual bound Track")
		_expect(port.get("_track_authority") == track, "Port actual Track object binding exact")
		var proof: Dictionary = {"track_instance_id": port_data["_track_instance_id"], "participant_bindings": (port_data["_participant_bindings"] as Dictionary).duplicate(true)}
		port_data["_track_instance_id"] = "verified.bound.track"
		for role: String in ["cash", "personal_discard", "commodity_slot"]:
			var binding: Dictionary = port_data["_participant_bindings"][role]
			var actual: RefCounted = routers[role] as RefCounted
			_expect(int(binding["instance_id"]) == actual.get_instance_id(), "Port stored participant handle matches actual " + role)
			_expect((port.get("_participants") as Dictionary)[role] == actual, "Port actual participant object binding exact " + role)
			_expect(str(binding["authority_id"]) == str(actual.call("acquisition_authority_id_v1")), "Port participant authority id exact " + role)
			binding["instance_id"] = "verified.bound." + role
		result["_semantic_binding_proof_pending"] = proof
		for role: String in ["cash", "personal_discard", "commodity_slot"]:
			var router: RefCounted = routers[role] as RefCounted
			result["routers"][role] = {"checkpoint": router.call("capture_checkpoint_v1"), "data": _fields(router),
				"bindings": (router.get("_reservation_bindings") as Dictionary).duplicate(true), "sequence": int(router.get("_reservation_sequence"))}
		for actor: String in owner.call("player_ids") as Array:
			result["players"][actor] = {}
			for role: String in ["cash", "personal_discard", "commodity_slot"]:
				var delegate: RefCounted = (routers[role].get("_participants_by_actor") as Dictionary)[actor] as RefCounted
				result["players"][actor][role] = {"checkpoint": delegate.call("capture_checkpoint_v1"), "data": _fields(delegate)}
			var dbg: RefCounted = (owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted
			result["players"][actor]["dbg_full_checkpoint"] = dbg.call("capture_checkpoint_v1")
			result["players"][actor]["dbg_all_data"] = _fields(dbg)
		for field: String in ["_time_authority", "_victory_authority"]:
			var authority: Object = owner.get(field)
			_expect(is_instance_valid(authority), "bound native " + field)
			if is_instance_valid(authority):
				result[field] = _fields(authority)
		var combat: Node = owner.get_meta("semantic_combat_node") as Node if owner.has_meta("semantic_combat_node") else null
		if is_instance_valid(combat):
			result["combat"] = combat.call("_checkpoint_state")
			result["combat_data"] = _fields(combat)
			result["ai_adapter"] = (owner.get("_combat_ai_adapter") as RefCounted).call("debug_snapshot")
			var transaction_id: String = "runtime.new_game.%s.%06d" % ["901626424", int(owner.get("_match_sequence"))]
			var token_input: Dictionary = {"runtime_instance_id": owner.get_instance_id(), "attempt_sequence": owner.get("_new_game_initialization_attempt_sequence"), "transaction_id": transaction_id}
			var actual_token: String = str(result["combat_data"]["_active_initialization_ownership_token"])
			_expect(actual_token == JSON.stringify(token_input).sha256_text().to_lower(), "Combat initialization token exactly binds actual native Owner and attempt")
			proof["initialization_ownership_token"] = actual_token
			proof["token_input"] = token_input
			result["combat_data"]["_active_initialization_ownership_token"] = "verified.owner.initialization." + transaction_id
			var owner_data: Dictionary = result["owner_data"]
			_verify_snapshot_adapter(owner_data["_v076_last_published_projection"], owner, proof)
			for viewer: String in owner_data["_v075_player_snapshot_cache_by_viewer"]:
				var cached: Dictionary = owner_data["_v075_player_snapshot_cache_by_viewer"][viewer]
				if cached.has("snapshot"):
					_verify_snapshot_adapter(cached["snapshot"], owner, proof)
		result.erase("_semantic_binding_proof_pending")
		var owner_handle: String = str(owner.get_instance_id())
		if _initial_binding_by_owner.has(owner_handle):
			_same(_initial_binding_by_owner[owner_handle], proof, "exact engine bindings stable within Owner " + owner_handle)
		else:
			_initial_binding_by_owner[owner_handle] = proof.duplicate(true)
		_binding_proofs.append({"owner_handle": owner_handle, "owner_script": owner.get_script().resource_path, "bindings": proof})
		return var_to_bytes(result)

	func _verify_snapshot_adapter(snapshot: Dictionary, owner: Node, proof: Dictionary) -> void:
		if not snapshot.has("map_player_read_model_identity"):
			return
		var identity: Dictionary = snapshot["map_player_read_model_identity"]
		var viewer: String = str(identity.get("viewer_id", ""))
		var adapters: Dictionary = owner.get("_player_map_adapters") as Dictionary
		var actual: RefCounted = adapters.get(viewer) as RefCounted
		_expect(is_instance_valid(actual), "snapshot has its actual map adapter " + viewer)
		if not is_instance_valid(actual):
			return
		var handle: String = str(identity.get("adapter_instance_id", ""))
		_expect(handle == str(actual.get_instance_id()), "snapshot adapter handle equals actual viewer adapter " + viewer)
		proof["map_adapter/" + viewer] = {"instance_id": handle, "script": actual.get_script().resource_path}
		identity["adapter_instance_id"] = "verified.viewer.map.adapter." + viewer

	func _destination_snapshot(owner: Node) -> PackedByteArray:
		var result: Dictionary = {}
		var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
		for actor: String in owner.call("player_ids") as Array:
			result[actor] = {}
			for role: String in ["cash", "personal_discard", "commodity_slot"]:
				var delegate: RefCounted = (routers[role].get("_participants_by_actor") as Dictionary)[actor] as RefCounted
				result[actor][role] = delegate.call("capture_checkpoint_v1")
		return var_to_bytes(result)

	func _dbg_counts(owner: Node) -> Dictionary:
		var result: Dictionary = {}
		var delegates: Dictionary = owner.get("_dbg_by_player") as Dictionary
		for actor: String in delegates:
			var counts: Dictionary = {}
			var diagnostics: Dictionary = delegates[actor].call("resolution_operation_performance_snapshot")
			for key: String in diagnostics:
				counts[key] = int(diagnostics[key]["count"])
			result[actor] = counts
		return result

	func _dbg_delta(before: Dictionary, after: Dictionary) -> Dictionary:
		var result: Dictionary = {}
		for actor: String in after:
			result[actor] = _delta(before.get(actor, {}), after[actor])
		return result

	func _counts(track: RefCounted) -> Dictionary:
		var result: Dictionary = {}
		var full: Dictionary = track.call("acquisition_operation_performance_snapshot")
		for key: String in full:
			result[key] = int(full[key]["count"])
		return result

	func _delta(before: Dictionary, after: Dictionary) -> Dictionary:
		var result: Dictionary = {}
		for key: String in after:
			result[key] = int(after[key]) - int(before.get(key, 0))
		return result

	func _gates(old: Dictionary, current: Dictionary, accepted: bool, label: String) -> void:
		_same(old, current, "all independent validation counts exact " + label)
		if accepted:
			for key: String in ["track_acquire_prepare_initial_readiness_and_hash", "track_acquire_prepare_repeat_source_guard", "track_acquire_prepare_repeat_readiness"]:
				_expect(int(old.get(key, -1)) == 3 and int(current.get(key, -1)) == 3, "three full validation positions " + label + "/" + key)
			_expect(int(current.get("track_acquire_prepare_scope_reuse", -1)) == 1, "existing registration reuse unchanged " + label)
		_expect(int(current.get("track_acquire_prepare_local_reads", -1)) == 0, "no local reads validation substitution " + label)

	func _transaction_pair(kind: String, fee_failure: bool) -> void:
		var off: Node = _new_owner()
		var on: Node = _new_owner()
		var offer: Dictionary = _offer(off, kind)
		_expect(not offer.is_empty(), "real claimable stock " + kind)
		if offer.is_empty():
			_free_owner(off)
			_free_owner(on)
			return
		var actor: String = str(offer["actor"])
		if fee_failure:
			for owner: Node in [off, on]:
				var participant: RefCounted = _cash(owner, actor)
				var checkpoint: Dictionary = participant.call("capture_checkpoint_v1")
				checkpoint["credits"] = 0
				_expect(bool(participant.call("rollback_v1", checkpoint).get("accepted", false)), "existing valid no-credit checkpoint fixture")
		_same(_authority(off), _authority(on), "all-eight initial transaction checkpoints exact")
		var old_credit: int = int(_cash(off, actor).call("capture_checkpoint_v1").get("credits", -1))
		var old_before: Dictionary = _counts(off.get("_track_core"))
		var old_dbg_before: Dictionary = _dbg_counts(off)
		var new_dbg_before: Dictionary = _dbg_counts(on)
		var new_before: Dictionary = _counts(on.get("_track_core"))
		_select(false)
		var old: Dictionary = off.call("acquire_track_item", actor, offer["source"])
		var old_delta: Dictionary = _delta(old_before, _counts(off.get("_track_core")))
		var old_dbg_delta: Dictionary = _dbg_delta(old_dbg_before, _dbg_counts(off))
		_select(true)
		var current: Dictionary = on.call("acquire_track_item", actor, offer["source"])
		var new_delta: Dictionary = _delta(new_before, _counts(on.get("_track_core")))
		var new_dbg_delta: Dictionary = _dbg_delta(new_dbg_before, _dbg_counts(on))
		_same(old_dbg_delta, new_dbg_delta, "all-eight DBG transaction-window counts exact " + kind)
		_same(old, current, "entire acquisition receipt exact " + kind)
		_expect(bool(current.get("accepted", false)) == not fee_failure, "actual success/fee rejection " + kind)
		_gates(old_delta, new_delta, not fee_failure, kind)
		_same(_authority(off), _authority(on), "all-eight Track/Port/router/deck/cash checkpoints exact " + kind)
		var debit: int = old_credit - int(_cash(on, actor).call("capture_checkpoint_v1").get("credits", -1))
		_expect(debit == (1 if kind == "normal_card" and not fee_failure else 0), "exact original fee " + kind)
		var prior_off: PackedByteArray = _destination_snapshot(off)
		var prior: PackedByteArray = _destination_snapshot(on)
		_same(prior_off, prior, "symmetric pre-repeat destination observations")
		var prior_track: PackedByteArray = var_to_bytes((on.get("_track_core") as RefCounted).call("core_authority_v1"))
		_select(false)
		var old_repeat: Dictionary = off.call("acquire_track_item", actor, offer["source"])
		_select(true)
		var new_repeat: Dictionary = on.call("acquire_track_item", actor, offer["source"])
		_same(old_repeat, new_repeat, "repeat exact rejection/reason " + kind)
		if not fee_failure:
			_expect(not bool(new_repeat.get("accepted", true)), "no duplicate acquisition")
			_same(prior_off, _destination_snapshot(off), "no repeated OFF debit or destination write")
			_same(prior, _destination_snapshot(on), "no repeated debit or destination write")
			_same(prior_track, var_to_bytes((on.get("_track_core") as RefCounted).call("core_authority_v1")), "repeat preserves complete Track authority")
		_same(_authority(off), _authority(on), "repeat complete checkpoints exact")
		_rows.append({"case": "native_acquire", "kind": kind, "fee_failure": fee_failure, "off_counts": old_delta, "on_counts": new_delta, "off_dbg_counts": old_dbg_delta, "on_dbg_counts": new_dbg_delta, "receipt": current})
		_free_owner(off)
		_free_owner(on)

	func _invalid_inputs() -> void:
		for mode: String in ["unknown_actor", "missing_source", "malformed_intent", "unsupported_float", "unsupported_null"]:
			var off: Node = _new_owner()
			var on: Node = _new_owner()
			var actor: String = str((off.call("player_ids") as Array)[0])
			var old: Dictionary
			var current: Dictionary
			var off_track: RefCounted = off.get("_track_core") as RefCounted
			var on_track: RefCounted = on.get("_track_core") as RefCounted
			var before: PackedByteArray = var_to_bytes(off_track.call("core_authority_v1"))
			var invalid: Dictionary = {"bad": 0.5} if mode == "unsupported_float" else ({"bad": null} if mode == "unsupported_null" else {})
			var use_prepare: bool = mode in ["malformed_intent", "unsupported_float", "unsupported_null"]
			_select(false)
			old = off_track.call("prepare_visible_acquisition_v1", invalid) if use_prepare else off.call("acquire_track_item", "actor.unknown" if mode == "unknown_actor" else actor, "source.missing")
			_select(true)
			current = on_track.call("prepare_visible_acquisition_v1", invalid) if use_prepare else on.call("acquire_track_item", "actor.unknown" if mode == "unknown_actor" else actor, "source.missing")
			_expect(not bool(old.get("accepted", true)) and not bool(current.get("accepted", true)), "invalid input rejected " + mode)
			_same(old, current, "exact invalid reason " + mode)
			_same(before, var_to_bytes(off_track.call("core_authority_v1")), "invalid OFF does not mutate Track authority")
			_same(before, var_to_bytes(on_track.call("core_authority_v1")), "invalid ON does not mutate Track authority")
			_same(_authority(off), _authority(on), "invalid complete checkpoints exact " + mode)
			_rows.append({"case": "invalid", "input": mode, "receipt": current})
			_free_owner(off)
			_free_owner(on)

	func _ai_pair() -> void:
		var off: Node = _new_owner(true, "off")
		var on: Node = _new_owner(true, "on")
		_same(_authority(off), _authority(on), "current exact eight-seat native genesis authority")
		var ids: Array = off.call("player_ids") as Array
		_expect(ids.size() == 8, "all eight seats retained")
		for seat: int in range(1, ids.size()):
			var actor: String = str(ids[seat])
			var off_track: RefCounted = off.get("_track_core") as RefCounted
			var on_track: RefCounted = on.get("_track_core") as RefCounted
			var old_before: Dictionary = _counts(off_track)
			var old_dbg_before: Dictionary = _dbg_counts(off)
			var new_dbg_before: Dictionary = _dbg_counts(on)
			var new_before: Dictionary = _counts(on_track)
			_select(false)
			var old: Dictionary = off.call("_auto_acquire_track_item", actor)
			var old_delta: Dictionary = _delta(old_before, _counts(off_track))
			var old_dbg_delta: Dictionary = _dbg_delta(old_dbg_before, _dbg_counts(off))
			_select(true)
			var current: Dictionary = on.call("_auto_acquire_track_item", actor)
			var new_delta: Dictionary = _delta(new_before, _counts(on_track))
			var new_dbg_delta: Dictionary = _dbg_delta(new_dbg_before, _dbg_counts(on))
			_same(old_dbg_delta, new_dbg_delta, "all-eight DBG AI-window counts exact seat %d" % seat)
			var real_purchase: bool = bool(old.get("accepted", false)) and old.has("v075_track_delta")
			_expect(real_purchase and bool(current.get("accepted", false)) and current.has("v075_track_delta"), "non-vacuous real AI acquisition seat %d" % seat)
			_same(old, current, "complete AI choice/policy/source/opportunity/receipt exact seat %d" % seat)
			_gates(old_delta, new_delta, real_purchase, "AI seat %d" % seat)
			_same(_authority(off), _authority(on), "complete all-eight authority/Combat/AI/RNG/cash/order exact seat %d" % seat)
			_same(_cues["off"], _cues["on"], "all lifecycle cue bytes exact seat %d" % seat)
			var supply: Dictionary = current.get("v075_track_delta", {}) as Dictionary
			for key: String in ["supply_cursor_delta_on_acquisition", "supply_instance_sequence_delta_on_acquisition", "supply_rng_draw_delta_on_acquisition", "immediate_authoritative_refill_delta"]:
				_expect(supply.has(key) and int(supply.get(key, -1)) == 0, "no RNG/refill/cursor/sequence mutation " + key)
			_rows.append({"case": "AI", "actor_seat": seat, "off_counts": old_delta, "on_counts": new_delta, "off_dbg_counts": old_dbg_delta, "on_dbg_counts": new_dbg_delta, "receipt": current})
		_free_owner(off)
		_free_owner(on)
