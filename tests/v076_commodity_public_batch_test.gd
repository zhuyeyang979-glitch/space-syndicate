extends SceneTree

const Candidate := preload("res://tests/fixtures/v075_commodity_public_batch_candidate.gd")
const Reference := preload("res://tests/fixtures/v075_commodity_public_batch_reference.gd")
const Facility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")

var _checks: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_builder_contract()
	_test_frozen_batch_order_and_privacy()
	_test_duplicate_and_capacity_rejection()
	_test_corruption_and_target_revalidation_boundary()
	_test_legacy_byte_equivalence()
	print("V076_COMMODITY_PUBLIC_BATCH_TEST|status=%s|passed=%d|total=%d|component_only=true|natural_gameplay=false|native_consume_proven=false|details=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)


func _test_builder_contract() -> void:
	var slot: Dictionary = _occupied("factory", "life", "player.one")
	var binding: Dictionary = _binding(slot, "player.one", "production", "commodity.private.one")
	var action: Dictionary = _build(binding)
	_expect(not action.is_empty(), "production Native9/Facility11 bound ordinary action builds")
	_expect(action.size() == 9 and action.get("action_domain") == "commodity" and action.get("commodity_action_mode") == "commodity.production", "builder nine closed fields and declared mode")
	_expect(action.get("target_slot_id") == slot.get("slot_id"), "target slot explicitly frozen")
	var before: PackedByteArray = var_to_bytes(action)
	(binding.get("card") as Dictionary)["commodity_id"] = "external.changed"
	_expect(var_to_bytes(action) == before, "builder detached from input card/facility dictionaries")
	var market: Dictionary = _occupied("market", "life", "player.one")
	var demand: Dictionary = _build(_binding(market, "player.one", "demand", "commodity.private.demand"))
	_expect(not demand.is_empty() and demand.get("commodity_action_mode") == "commodity.demand", "market demand is a distinct legal mode")
	var compound: Dictionary = _binding(slot, "player.one", "production", "commodity.private.compound")
	var compound_card: Dictionary = compound.get("card", {}) as Dictionary
	compound_card["level"] = 2
	compound_card["source_track_instance_ids"] = ["track.private.a", "track.private.b"]
	compound_card["claim_receipt_ids"] = ["claim.private.a", "claim.private.b"]
	_expect(not _build(compound).is_empty(), "compound level2 may preserve rank1 commodity id while carrying Native lineage2")
	var bad: Array[Dictionary] = []
	var pristine: Dictionary = action.get("commodity_install_binding", {}) as Dictionary
	for field: String in ["card", "facility"]:
		var extra: Dictionary = pristine.duplicate(true)
		(extra[field] as Dictionary)["debug_private_extra"] = "private.provenance"
		bad.append(extra)
	for key: String in ["owner_id", "card", "facility", "mode"]:
		var missing: Dictionary = pristine.duplicate(true)
		missing.erase(key)
		bad.append(missing)
	for change: Dictionary in [
		{"locked": true}, {"locked": 0}, {"level": 0}, {"level": 4}, {"level": 1.0},
		{"available_from_batch_id": 0}, {"available_from_batch_id": 1.0},
		{"owner_player_id": "player.two"}, {"primary_color": "unknown"},
		{"source_track_instance_ids": []}, {"claim_receipt_ids": ["duplicate", "duplicate"]},
	]:
		var altered: Dictionary = pristine.duplicate(true)
		for key: Variant in change:
			(altered.get("card") as Dictionary)[key] = change.get(key)
		bad.append(altered)
	for change: Dictionary in [
		{"owner_id": "player.two"}, {"facility_type": "market"}, {"industry_id": "energy"},
		{"facility_generation": -1}, {"slot_generation": 0.0}, {"rank": 0}, {"region_revision": -1},
	]:
		var altered: Dictionary = pristine.duplicate(true)
		for key: Variant in change:
			(altered.get("facility") as Dictionary)[key] = change.get(key)
		bad.append(altered)
	for index: int in range(bad.size()):
		_expect(_build(bad[index]).is_empty(), "closed ownership/type/mode/lineage rejection %d" % index)
	for cost: Dictionary in [
		{"life": 0}, {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0, "any": 1},
		{"life": 0.0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0, "any": 0},
	]:
		_expect(Candidate.build_commodity_install_action("action.invalid.cost", "player.one", 0, pristine, "commodity.reserve.test", cost).is_empty(), "zero-install-cost profile rejects missing/nonzero/float fees")
	_expect(Candidate.build_commodity_install_action("action.invalid.index", "player.one", 5, pristine, "commodity.reserve.test", _zero_cost()).is_empty(), "sixth local action is forbidden")
	_expect(Candidate.build_commodity_install_action("action.invalid.actor", "player.two", 0, pristine, "commodity.reserve.test", _zero_cost()).is_empty(), "action actor cannot relabel Native ownership")
	_expect(Candidate.build_commodity_install_action("action.invalid.reserve", "player.one", 0, pristine, "", _zero_cost()).is_empty(), "missing actual reserve identity rejected")


func _test_frozen_batch_order_and_privacy() -> void:
	var slot: Dictionary = _occupied("factory", "life", "player.one")
	var slot_two: Dictionary = _occupied("market", "energy", "player.two", "region.two")
	var own: Dictionary = _build(_binding(slot, "player.one", "production", "commodity.private.one"))
	var rival: Dictionary = _build(_binding(slot_two, "player.two", "demand", "commodity.private.two"), "action.commodity.two", "commodity.reserve.two", 0)
	var monster: Dictionary = _combat("monster", "player.one", 1)
	var state: Dictionary = _lock([own, monster], [rival], [slot, slot_two], "batch.commodity.privacy")
	_expect(not state.is_empty() and bool(Candidate.validation_report(state).get("valid", false)), "mixed commodity+combat batch locks and full report validates")
	if state.is_empty():
		return
	var queue: Array = state.get("authority_queue", []) as Array
	_expect(queue.size() == 3 and (queue[0] as Dictionary).get("actor_id") == "player.two" and (queue[1] as Dictionary).get("actor_id") == "player.one" and (queue[2] as Dictionary).get("action_domain") == "monster", "commodity obeys existing hidden order and layered ordinary queue")
	var frozen: PackedByteArray = var_to_bytes(state)
	(own.get("commodity_install_binding") as Dictionary)["mode"] = "demand"
	_expect(var_to_bytes(state) == frozen, "locked queues detach input mutable binding")
	var public_before: Dictionary = Candidate.public_projection(state)
	var queue_model: Dictionary = Candidate.player_queue_read_model(state, "player.one")
	var own_view: Dictionary = Candidate.player_projection(state, "player.one")
	_expect(bool(Candidate.player_queue_read_model_validation_report(queue_model, 10).get("valid", false)), "new commodity scalar domain remains valid in bounded queue DTO")
	for view: Dictionary in [public_before, queue_model, own_view]:
		var text: String = JSON.stringify(view)
		_expect(not text.contains("commodity.private.two") and not text.contains("commodity.reserve.two"), "public and local views never reveal rival commodity instance/reserve")
	var public_text: String = JSON.stringify(public_before)
	_expect(not public_text.contains("claim.private") and not public_text.contains("track.private") and not public_text.contains("commodity.private.one"), "public projection has no private Native lineage or own instance")
	_expect(JSON.stringify(own_view).contains("commodity.private.one"), "owner-only frozen queue may show own Native binding")
	for index: int in range(3):
		var strict: Dictionary = Candidate.resolve_next(state)
		var fast: Dictionary = Candidate.resolve_next_authority_owned(state)
		_expect(var_to_bytes(strict) == var_to_bytes(fast), "strict/Owner custody same state/receipt/cursor %d" % index)
		_expect(bool(strict.get("accepted", false)), "mixed resolution %d accepted" % index)
		if not bool(strict.get("accepted", false)):
			return
		var receipt: Dictionary = strict.get("receipt", {}) as Dictionary
		if index < 2:
			_expect(receipt.get("outcome_id") == "commodity_action_pending" and receipt.get("reason_code") == "commodity_action_ready_for_authority", "commodity receipt marks only pending delegate, no economic success")
			_expect(receipt.get("normal_card_destination") == "commodity_install_authority" and receipt.get("action_slot_refunded") == false, "commodity is not ordinary DBG discard and does not refund ordinary slot")
			_expect(receipt.get("action_binding") == (queue[index] as Dictionary).get("action"), "authority-private receipt preserves exact frozen reservation/source/mode/fee binding")
		state = strict.get("state", {}) as Dictionary
		_expect(bool(Candidate.validation_report(state).get("valid", false)), "full resulting commodity ledger state validates %d" % index)
		var public_after: String = JSON.stringify(Candidate.public_projection(state))
		_expect(not public_after.contains("commodity.private") and not public_after.contains("commodity.reserve"), "each resolved public projection retains anonymous privacy")
	_expect((state.get("processed_action_ids") as Dictionary).size() == 3 and (state.get("resolution_receipts") as Array).size() == 3, "each ordinary entry journals exactly one receipt")
	var before_repeat: PackedByteArray = var_to_bytes(state)
	var repeat: Dictionary = Candidate.resolve_next(state)
	_expect(not bool(repeat.get("accepted", true)) and repeat.get("reason_code") == "public_action_batch_resolved" and var_to_bytes(state) == before_repeat, "finished batch cannot schedule second Native commit or mutate ledger")


func _test_duplicate_and_capacity_rejection() -> void:
	var slot: Dictionary = _occupied("factory", "life", "player.one")
	var binding: Dictionary = _binding(slot, "player.one", "production", "commodity.private.one")
	var first: Dictionary = _build(binding)
	var same_card: Dictionary = _build(binding, "action.commodity.duplicate", "commodity.reserve.second", 1)
	_expect(_lock([first, same_card], [], [slot], "batch.duplicate.card").is_empty(), "one Native commodity cannot occupy two ordinary slots")
	var other: Dictionary = binding.duplicate(true)
	(other.get("card") as Dictionary)["instance_id"] = "commodity.private.other"
	var same_reserve: Dictionary = _build(other, "action.commodity.duplicate.reserve", "commodity.reserve.test", 1)
	_expect(_lock([first, same_reserve], [], [slot], "batch.duplicate.reserve").is_empty(), "one Bridge reservation cannot back two actions")
	var five: Array = []
	for index: int in range(5):
		var unique: Dictionary = binding.duplicate(true)
		(unique.get("card") as Dictionary)["instance_id"] = "commodity.private.%d" % index
		five.append(_build(unique, "action.commodity.%d" % index, "commodity.reserve.%d" % index, index))
	_expect(not _lock(five, [], [slot], "batch.capacity.five").is_empty(), "five commodity actions share ordinary budget lawfully")
	five.append(_combat("monster", "player.one", 5))
	_expect(_lock(five, [], [slot], "batch.capacity.six").is_empty(), "mixed sixth action rejected even if commodity hand is separate")
	var wrong_slot: Dictionary = slot.duplicate(true)
	wrong_slot["facility_generation"] = int(wrong_slot.get("facility_generation")) + 1
	_expect(_lock([first], [], [wrong_slot], "batch.changed.target").is_empty(), "lock rejects prebound target version changes")
	var closed_extra: Dictionary = first.duplicate(true)
	closed_extra["public_owner_guess"] = "player.one"
	_expect(_lock([closed_extra], [], [slot], "batch.extra.action").is_empty(), "new-domain lock rejects unknown action field")


func _test_corruption_and_target_revalidation_boundary() -> void:
	var slot: Dictionary = _occupied("factory", "life", "player.one")
	var action: Dictionary = _build(_binding(slot, "player.one", "production", "commodity.private.one"))
	var clean: Dictionary = _lock([action], [], [slot], "batch.commodity.tamper")
	_expect(not clean.is_empty(), "tamper baseline locks")
	if clean.is_empty():
		return
	var changed: Dictionary = clean.duplicate(true)
	var queue: Array = changed.get("authority_queue", []) as Array
	((queue[0] as Dictionary).get("action") as Dictionary)["commodity_reservation_id"] = "commodity.reserve.other"
	_expect_invalid(Candidate._seal(changed), "resealed queued reservation no longer matches frozen local binding")
	changed = clean.duplicate(true)
	var public_rows: Array = changed.get("anonymous_global_queue", []) as Array
	(public_rows[0] as Dictionary)["source_card_instance_id"] = "commodity.private.one"
	_expect_invalid(Candidate._seal(changed), "resealed public Native identity addition rejected")
	changed = clean.duplicate(true)
	public_rows = changed.get("anonymous_global_queue", []) as Array
	(public_rows[0] as Dictionary)["public_reason_code"] = "commodity.private.one"
	_expect_invalid(Candidate._seal(changed), "public reason cannot smuggle Native instance")
	changed = clean.duplicate(true)
	queue = changed.get("authority_queue", []) as Array
	queue.clear()
	(changed.get("anonymous_global_queue") as Array).clear()
	changed["status"] = "resolved"
	_expect_invalid(Candidate._seal(changed), "dropping frozen commodity action cannot pass resealed full batch report")
	var replacement: Dictionary = _occupied("factory", "life", "player.two")
	replacement["facility_id"] = "facility.changed.owner"
	replacement["facility_generation"] = int(slot.get("facility_generation")) + 1
	var invalidated: Dictionary = Candidate.replace_facility_slots(clean, [replacement])
	_expect(not invalidated.is_empty() and bool(Candidate.validation_report(invalidated).get("valid", false)), "post-lock target changes retain valid immutable batch evidence")
	if not invalidated.is_empty():
		var delegated: Dictionary = Candidate.resolve_next(invalidated)
		_expect(bool(delegated.get("accepted", false)) and (delegated.get("receipt") as Dictionary).get("outcome_id") == "commodity_action_pending", "batch authority cannot assert installation success after target change")
		var captured: Dictionary = ((delegated.get("receipt") as Dictionary).get("action_binding") as Dictionary).get("commodity_install_binding") as Dictionary
		_expect(captured.get("facility") == (action.get("commodity_install_binding") as Dictionary).get("facility"), "target change never substitutes old committed facility or mode")


func _test_legacy_byte_equivalence() -> void:
	var slot: Dictionary = Facility.build_empty_slot("region.legacy", 0, "factory", "life", 0)
	var facility_action: Dictionary = Facility.build_new_action("action.legacy.factory", "card.legacy.factory", "player.one", 0, slot, _zero_assets(), "standard", 1)
	var monster: Dictionary = _combat("monster", "player.one", 1)
	var military: Dictionary = _combat("military", "player.two", 0)
	var queues: Dictionary = {"player.one": [facility_action, monster], "player.two": [military]}
	var current: Dictionary = Candidate.lock_batch("batch.legacy.equivalence", ["player.one", "player.two"], ["player.two", "player.one"], queues, [slot])
	var old: Dictionary = Reference.lock_batch("batch.legacy.equivalence", ["player.one", "player.two"], ["player.two", "player.one"], queues, [slot])
	_expect(not old.is_empty() and var_to_bytes(current) == var_to_bytes(old), "legacy mixed lock full state and fingerprint exactly unchanged")
	if old.is_empty():
		return
	for index: int in range(4):
		_expect(var_to_bytes(Candidate.validation_report(current)) == var_to_bytes(Reference.validation_report(old)), "legacy full report exact %d" % index)
		_expect(var_to_bytes(Candidate.public_projection(current)) == var_to_bytes(Reference.public_projection(old)), "legacy public projection exact %d" % index)
		for viewer: String in ["player.one", "player.two", "player.unknown"]:
			_expect(var_to_bytes(Candidate.player_projection(current, viewer)) == var_to_bytes(Reference.player_projection(old, viewer)), "legacy full owner projection exact %d/%s" % [index, viewer])
			_expect(var_to_bytes(Candidate.player_queue_read_model(current, viewer)) == var_to_bytes(Reference.player_queue_read_model(old, viewer)), "legacy bounded queue exact %d/%s" % [index, viewer])
		var next: Dictionary = Candidate.resolve_next(current)
		var original: Dictionary = Reference.resolve_next(old)
		_expect(var_to_bytes(next) == var_to_bytes(original), "legacy strict transition/receipt/final rejection exact %d" % index)
		_expect(var_to_bytes(Candidate.resolve_next_authority_owned(current)) == var_to_bytes(Reference.resolve_next_authority_owned(old)), "legacy owned transition exact %d" % index)
		if bool(next.get("accepted", false)):
			current = next.get("state", {}) as Dictionary
			old = original.get("state", {}) as Dictionary
	var corrupted: Dictionary = current.duplicate(true)
	corrupted["processed_action_ids"] = {}
	corrupted = Candidate._seal(corrupted)
	_expect(var_to_bytes(Candidate.validation_report(corrupted)) == var_to_bytes(Reference.validation_report(corrupted)), "legacy ledger corruption reason/error order unchanged")
	_expect(var_to_bytes(Candidate.resolve_next_authority_owned(corrupted)) == var_to_bytes(Reference.resolve_next_authority_owned(corrupted)), "legacy owned corrupted ledger rejection unchanged")


func _expect_invalid(state: Dictionary, label: String) -> void:
	_expect(not bool(Candidate.validation_report(state).get("valid", true)), label + " full strict reject")
	_expect(not bool(Candidate.resolve_next_authority_owned(state).get("accepted", true)), label + " authority owned reject")
	_expect(Candidate.public_projection(state).is_empty() and Candidate.player_queue_read_model(state, "player.one").is_empty(), label + " public readers reject")


func _occupied(kind: String, color: String, owner: String, region: String = "region.one") -> Dictionary:
	return Facility.build_occupied_slot(region, 0, kind, color, 0, "facility.%s.%s.%s" % [owner, kind, color], 1, owner, 1, 0, 0)


func _binding(slot: Dictionary, owner: String, mode: String, instance: String) -> Dictionary:
	var facility: Dictionary = {}
	for field: String in Candidate.COMMODITY_FACILITY_FIELDS:
		facility[field] = slot.get(field)
	return {"owner_id": owner, "mode": mode, "facility": facility, "card": {
		"instance_id": instance, "owner_player_id": owner, "commodity_id": "commodity.%s.rank1" % str(slot.get("industry_id")),
		"primary_color": slot.get("industry_id"), "level": 1, "locked": false, "available_from_batch_id": 1,
		"source_track_instance_ids": ["track.private.%s" % instance], "claim_receipt_ids": ["claim.private.%s" % instance],
	}}


func _build(binding: Dictionary, action_id: String = "action.commodity.test", reserve: String = "commodity.reserve.test", index: int = 0) -> Dictionary:
	return Candidate.build_commodity_install_action(action_id, str(binding.get("owner_id", "")), index, binding, reserve, _zero_cost())


func _combat(domain: String, owner: String, index: int) -> Dictionary:
	return {"action_id": "action.%s.%s.%d" % [domain, owner, index], "actor_id": owner, "local_action_index": index, "action_domain": domain, "source_card_instance_id": "card.%s.%s" % [domain, owner], "combat_binding": {"legacy": true}}


func _lock(own: Array, rival: Array, slots: Array, batch: String) -> Dictionary:
	return Candidate.lock_batch(batch, ["player.one", "player.two"], ["player.two", "player.one"], {"player.one": own, "player.two": rival}, slots)


func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}


func _zero_cost() -> Dictionary:
	var result: Dictionary = _zero_assets()
	result["any"] = 0
	return result


func _expect(value: bool, label: String) -> void:
	_checks += 1
	if not value:
		_failures.append(label)