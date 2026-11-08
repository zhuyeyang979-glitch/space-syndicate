extends SceneTree
# E-only draft. Requires the two candidates at authored res:// paths.
# No engine run by this author. Compare complete quiescent script data and all
# native checkpoints, with explicit diagnostic-only exclusions.
const Owner := preload("res://scripts/v073_runtime/v073_sample_runtime_owner.gd")
const Track := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const DBG := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
var checks := 0
var failures: Array[String] = []

class CrossActorCash extends RefCounted:
	var base: RefCounted
	var victim: RefCounted
	func _init(cash: RefCounted, other_dbg: RefCounted) -> void:
		base = cash
		victim = other_dbg
	func acquisition_authority_id_v1() -> String:
		return str(base.call("acquisition_authority_id_v1"))
	func capture_checkpoint_v1() -> Dictionary:
		return base.call("capture_checkpoint_v1") as Dictionary
	func prepare_acquisition_v1(request: Dictionary) -> Dictionary:
		var other: Dictionary = victim.get("_state") as Dictionary
		other["revision"] = int(other.get("revision", 0)) + 1
		var receipt: Dictionary = base.call("prepare_acquisition_v1", request)
		receipt["accepted"] = false
		receipt["reason_code"] = "injected_cross_actor_prepare_reject"
		receipt["receipt_fingerprint"] = Track.fingerprint(receipt, "receipt_fingerprint")
		return receipt
	func commit_prepared_acquisition_v1(id: String, receipt: Dictionary) -> Dictionary:
		return base.call("commit_prepared_acquisition_v1", id, receipt) as Dictionary
	func abort_prepared_acquisition_v1(id: String, reason: String) -> Dictionary:
		return base.call("abort_prepared_acquisition_v1", id, reason) as Dictionary
	func rollback_v1(checkpoint: Dictionary) -> Dictionary:
		return base.call("rollback_v1", checkpoint) as Dictionary

class DerivedCash extends Owner.CashParticipant:
	func _init(actor_id: String) -> void:
		super(actor_id)

func _init() -> void:
	call_deferred("_run")
func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)
func _new_owner() -> Node:
	var owner: Node = Owner.new()
	var started: Dictionary = owner.call("start_new_game", 8, 900626424, false, false, {})
	check(bool(started.get("accepted", false)), "native eight-seat Owner genesis")
	return owner
func _pure_fields(object: Object) -> Dictionary:
	var result: Dictionary = {}
	for property: Dictionary in object.get_property_list():
		if (int(property.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var key: String = str(property.get("name", ""))
		# Performance/source witness storage is process-local diagnostic data.
		if "performance" in key or key in ["_v076_native_actor_checkpoint_capture_count", "_v076_full_checkpoint_capture_count"]:
			continue
		var value: Variant = object.get(key)
		if Track.is_pure_data(value):
			result[key] = value.duplicate(true) if value is Dictionary or value is Array else value
	return result
func _authority(owner: Node, include_port: bool = true) -> Dictionary:
	var result: Dictionary = {"owner": _pure_fields(owner), "dbg": {}, "cash": {}, "routers": {}}
	var track: RefCounted = owner.get("_track_core") as RefCounted
	result["track"] = track.call("capture_checkpoint_v1")
	result["track_private_data"] = _pure_fields(track)
	for actor: String in owner.get("_player_ids"):
		var dbg: RefCounted = (owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted
		var cash: RefCounted = (owner.get("_cash_by_player") as Dictionary)[actor] as RefCounted
		result["dbg"][actor] = {"checkpoint": dbg.call("capture_checkpoint_v1"), "all_private_data": _pure_fields(dbg)}
		result["cash"][actor] = cash.call("capture_checkpoint_v1")
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		var router: RefCounted = (owner.get("_acquisition_routers") as Dictionary)[role] as RefCounted
		result["routers"][role] = router.call("capture_checkpoint_v1")
	if include_port:
		result["port"] = _pure_fields(owner.get("_track_port") as RefCounted)
		result["port_receipt_journal"] = (owner.get("_track_port") as RefCounted).call("capture_receipt_journal_v1")
	return result
func _visible(owner: Node, kind: String) -> Dictionary:
	var track: RefCounted = owner.get("_track_core") as RefCounted
	for actor: String in owner.get("_player_ids"):
		var projection: Dictionary = track.call("player_projection_v1", actor)
		for item: Dictionary in (projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []):
			if str(item.get("card_kind", "")) == kind and bool(item.get("claimable", false)):
				return {"actor": actor, "item": item.duplicate(true)}
	return {}
func _intent(owner: Node, visible: Dictionary, suffix: String) -> Dictionary:
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var actor: String = str(visible["actor"])
	var item: Dictionary = visible["item"]
	var source: Dictionary = track.call("visible_source_identity_v1", actor, str(item["instance_id"]))
	var routers: Dictionary = owner.get("_acquisition_routers")
	var commodity: bool = str(item["card_kind"]) == "commodity_card"
	var inventory: RefCounted = routers["commodity_slot" if commodity else "personal_discard"] as RefCounted
	var cash: RefCounted = routers["cash"] as RefCounted
	var authorization: Dictionary = Track.seal_viewer_segment_authorization_v1({
		"schema_version": Track.SCHEMA_VERSION, "capability_id": "capability.scope." + suffix,
		"authorization_id": "authorization.scope." + suffix,
		"authorization_authority_id": owner.call("_runtime_track_authorization_authority_id"),
		"authorized_actor_id": actor, "authorized_source_identity_id": source["source_identity_id"],
		"authorized_source_instance_id": source["source_instance_id"], "authorized_segment_owner_id": actor,
		"source_track_revision": source["source_track_revision"],
		"inventory_authority_id": inventory.call("acquisition_authority_id_v1"),
		"cash_authority_id": "authority.none" if commodity else cash.call("acquisition_authority_id_v1"),
	})
	return track.call("build_visible_acquisition_intent_v1", "request.scope." + suffix, actor,
		Track.ACTION_CLAIM_VISIBLE_COMMODITY if commodity else Track.ACTION_PURCHASE_VISIBLE_NORMAL_CARD, source, authorization) as Dictionary
func _paired(enabled: bool) -> Dictionary:
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_ACTOR_CHECKPOINT", "1" if enabled else "")
	var owner: Node = _new_owner()
	var port: RefCounted = owner.get("_track_port") as RefCounted
	var rows: Array = []
	for kind: String in ["normal_card", "commodity_card"]:
		var visible: Dictionary = _visible(owner, kind)
		check(not visible.is_empty(), "non-vacuous visible " + kind)
		if visible.is_empty():
			continue
		var prepared: Dictionary = port.call("prepare_v1", _intent(owner, visible, kind + ".abort"))
		check(bool(prepared.get("accepted", false)), kind + " prepare before explicit abort")
		var aborted: Dictionary = port.call("abort_v1", str(prepared.get("transaction_id", "")), "scope.test.abort")
		check(bool(aborted.get("accepted", false)), kind + " complete rollback")
		rows.append({"prepared": prepared, "aborted": aborted, "authority": _authority(owner)})
		var committed: Dictionary = owner.call("acquire_track_item", str(visible["actor"]), str((visible["item"] as Dictionary)["instance_id"]))
		check(bool(committed.get("accepted", false)), kind + " native complete acquisition")
		rows.append({"receipt": committed, "authority": _authority(owner)})
	var diagnostic: Dictionary = port.call("debug_native_checkpoint_scope_v1")
	check(int(diagnostic.get("native_actor_capture_count", 0)) > 0 if enabled else int(diagnostic.get("native_actor_capture_count", -1)) == 0, "explicit selected lane usage")
	owner.free()
	return {"rows": rows, "diagnostic": diagnostic}
func _negative_cross_actor() -> void:
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_ACTOR_CHECKPOINT", "1")
	var owner: Node = _new_owner()
	var visible: Dictionary = _visible(owner, "normal_card")
	check(not visible.is_empty(), "cross-actor normal fixture")
	if visible.is_empty():
		owner.free()
		return
	var actor: String = str(visible["actor"])
	var victim_actor: String = ""
	for other: String in owner.get("_player_ids"):
		if other != actor:
			victim_actor = other
			break
	var routers: Dictionary = owner.get("_acquisition_routers")
	var cash_router: RefCounted = routers["cash"] as RefCounted
	var delegates: Dictionary = cash_router.get("_participants_by_actor")
	var old_cash: RefCounted = delegates[actor] as RefCounted
	delegates[actor] = CrossActorCash.new(old_cash, (owner.get("_dbg_by_player") as Dictionary)[victim_actor])
	var before: Dictionary = _authority(owner, false)
	var port: RefCounted = owner.get("_track_port") as RefCounted
	var rejected: Dictionary = port.call("prepare_v1", _intent(owner, visible, "cross.actor"))
	check(not bool(rejected.get("accepted", true)), "malicious unknown delegate rejects")
	check(_authority(owner, false) == before, "complete Owner, ALL DBG/RNG/router checkpoints restored after cross-actor mutation")
	var diagnostic: Dictionary = port.call("debug_native_checkpoint_scope_v1")
	check(int(diagnostic["native_actor_capture_count"]) == 0 and int(diagnostic["full_capture_count"]) == 1, "unknown delegate forces full checkpoint rollback")
	delegates[actor] = DerivedCash.new(actor)
	check(not bool(cash_router.call("can_capture_native_actor_checkpoint_v1", actor, routers, owner.get("_track_core"), owner.get("_track_port"))), "derived delegate rejected by compiled identity")
	delegates[actor] = old_cash
	cash_router.set("_native_actor_checkpoint_source_gate", func() -> bool: return false)
	check(bool(cash_router.call("can_capture_native_actor_checkpoint_v1", actor, routers, owner.get("_track_core"), owner.get("_track_port"))), "Object.set cannot inject gate Callable; setter rebuilds approved factory")
	cash_router.set("_native_actor_checkpoint_source_gate", Callable())
	check(bool(cash_router.call("can_capture_native_actor_checkpoint_v1", actor, routers, owner.get("_track_core"), owner.get("_track_port"))), "invalid Callable reflection rebuilds without invalidcall")
	owner.free()
func _negative_aliases() -> void:
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_ACTOR_CHECKPOINT", "1")
	for target: String in ["cash", "dbg"]:
		var owner: Node = _new_owner()
		var visible: Dictionary = _visible(owner, "normal_card")
		check(not visible.is_empty(), target + " alias fixture")
		if visible.is_empty():
			owner.free()
			continue
		var actor: String = str(visible["actor"])
		var rival: String = ""
		for other: String in owner.get("_player_ids"):
			if other != actor:
				rival = other
				break
		var port: RefCounted = owner.get("_track_port") as RefCounted
		var current: RefCounted
		if target == "cash":
			current = (owner.get("_cash_by_player") as Dictionary)[actor] as RefCounted
			var other_cash: RefCounted = (owner.get("_cash_by_player") as Dictionary)[rival] as RefCounted
			other_cash.set("_reservations", current.get("_reservations"))
		else:
			current = (owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted
			var other_dbg: RefCounted = (owner.get("_dbg_by_player") as Dictionary)[rival] as RefCounted
			(other_dbg.get("_state") as Dictionary)["discard"] = (current.get("_state") as Dictionary)["discard"]
		var before: Dictionary = _authority(owner, false)
		var routers: Dictionary = owner.get("_acquisition_routers")
		var gate_router: RefCounted = routers["cash"] as RefCounted
		gate_router.set("_native_actor_checkpoint_source_gate", func() -> bool: return true)
		check(not bool(gate_router.call("can_capture_native_actor_checkpoint_v1", actor, routers, owner.get("_track_core"), port)), target + " alias rejects even after injected true Callable")
		var prepared: Dictionary = port.call("prepare_v1", _intent(owner, visible, "alias." + target))
		check(bool(prepared.get("accepted", false)), target + " alias retains original full prepare")
		if target == "cash":
			(current.get("_reservations") as Dictionary)["injected.alias"] = {"test": true}
		else:
			((current.get("_state") as Dictionary)["discard"] as Array).append({"injected_alias": true})
		var aborted: Dictionary = port.call("abort_v1", str(prepared.get("transaction_id", "")), "alias.test.abort")
		check(bool(aborted.get("accepted", false)) and _authority(owner, false) == before, target + " shared mutable graph full rollback restores every actor")
		var diagnostic: Dictionary = port.call("debug_native_checkpoint_scope_v1")
		check(int(diagnostic["native_actor_capture_count"]) == 0 and int(diagnostic["full_capture_count"]) == 1, target + " alias forces full fallback")
		owner.free()
func _run() -> void:
	var previous: String = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_ACTOR_CHECKPOINT")
	var original: Dictionary = _paired(false)
	var selected: Dictionary = _paired(true)
	var pair_diffs: Array[String] = []
	_pair_diff(original["rows"], selected["rows"], "rows", pair_diffs)
	print("V076_ACTOR_CHECKPOINT_PAIR_DIFF|" + JSON.stringify(pair_diffs))
	var out_path := OS.get_environment("V076_COMBAT_CAPTURE_ROOT").path_join("full-actor-checkpoint-pair.json")
	var out_file := FileAccess.open(out_path, FileAccess.WRITE)
	if out_file != null:
		out_file.store_string(JSON.stringify({"original": original, "selected": selected, "diffs": pair_diffs}, "", true))
		out_file.close()
	check(original["rows"] == selected["rows"], "exact complete quiescent Owner/checkpoint/RNG/fees/receipt equality")
	_negative_cross_actor()
	_negative_aliases()
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_ACTOR_CHECKPOINT", previous)
	print("V076_NATIVE_ACTOR_CHECKPOINT_PAIRED ", JSON.stringify({"checks": checks, "failures": failures, "selected_diagnostic": selected["diagnostic"]}))
	print("V076_NATIVE_ACTOR_CHECKPOINT_PAIRED|status=%s|checks=%d" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)

func _pair_diff(a: Variant, b: Variant, path: String, out: Array[String]) -> void:
	if out.size() >= 80:
		return
	if typeof(a) != typeof(b):
		out.append(path + " TYPE " + str(typeof(a)) + " -> " + str(typeof(b)))
		return
	if a is Dictionary:
		for k: Variant in a.keys():
			if not b.has(k):
				out.append(path + "." + str(k) + " MISSING")
			else:
				_pair_diff(a[k], b[k], path + "." + str(k), out)
		for k: Variant in b.keys():
			if not a.has(k):
				out.append(path + "." + str(k) + " EXTRA")
	elif a is Array:
		if a.size() != b.size():
			out.append(path + " SIZE " + str(a.size()) + " -> " + str(b.size()))
		for i: int in range(mini(a.size(), b.size())):
			_pair_diff(a[i], b[i], path + "[" + str(i) + "]", out)
	elif a != b:
		out.append(path + " " + str(a).left(120) + " -> " + str(b).left(120))