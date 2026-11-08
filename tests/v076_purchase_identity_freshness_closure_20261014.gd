extends "res://tests/v076_purchase_projection_queue_contract_20261014.gd"
# E-only review draft: NOT PARSED / NOT RUN / NOT A PASS.
# Retains inherited strict cross-Main comparisons and all five historical FAILs.
# Added tests never delete identity fields or normalize input_generation.
# Real producer reads at every actual publication; one detached adapter replay
# of captured actual input A/B/A is separately classified pure component evidence.
var _closure_checks: int = 0
var _closure_failures: Array[String] = []
var _closure_rows: Array[Dictionary] = []
var _last_identity: Dictionary = {}
var _last_input: Dictionary = {}
var _input_packets: Dictionary = {}
var _post_sequence_done: Dictionary = {}

func _fresh_expect(ok: bool, label: String) -> void:
	_closure_checks += 1
	if not ok:
		_closure_failures.append(label)
	_expect(ok, "identity closure: " + label)

func _record_projection(dto: Dictionary, ctx: Dictionary) -> void:
	super._record_projection(dto, ctx)
	var label: String = str(ctx["label"])
	var owner: Node = ctx["owner"]
	var viewer: String = str(dto.get("viewer_id", ""))
	var identity: Dictionary = (dto.get("map_player_read_model_identity", {}) as Dictionary).duplicate(true)
	var adapter: RefCounted = (owner.get("_player_map_adapters") as Dictionary).get(viewer) as RefCounted
	var native: bool = is_instance_valid(adapter) and adapter.get_script() == NativeMapAdapter
	_fresh_expect(native and identity == (adapter.call("read_model_identity") as Dictionary), label + " every actual publication identity equals whole registered native identity")
	if not native or identity.is_empty():
		return
	var before: PackedByteArray = _authority_bytes(ctx)
	var model: Array = adapter.call("_read_model_values") as Array
	_fresh_expect(model.size() == 3, label + " actual registered producer complete model available")
	if model.size() != 3:
		return
	var public_map: Dictionary = dto.get("map_player_projection", {}) as Dictionary
	_fresh_expect(var_to_bytes(model[0]) == var_to_bytes(public_map), label + " published full map DTO equals registered producer model; no hidden/public equality assumption")
	var fresh: Dictionary = owner.call("read_player_map_target_rail_model", identity, "") as Dictionary
	var expected: Dictionary = {"identity": identity, "region_count": int((model[0] as Dictionary).get("region_count", 0)),
		"entries": (model[0] as Dictionary).get("target_rail_region_entries", []), "region_popups": model[1]}
	_fresh_expect(var_to_bytes(fresh) == var_to_bytes(expected), label + " fresh whole region target gateway equals actual authorized model")
	var selected_ids: Array[String] = []
	for item: Dictionary in (model[0] as Dictionary).get("target_rail_target_entries", []) as Array:
		var card_id: String = str(item.get("card_instance_id", ""))
		if not card_id.is_empty() and not selected_ids.has(card_id):
			selected_ids.append(card_id)
	for card_id: String in selected_ids:
		var entries: Array = []
		for item: Dictionary in (model[0] as Dictionary).get("target_rail_target_entries", []) as Array:
			if str(item.get("card_instance_id", "")) == card_id:
				entries.append(item)
		var expected_selected: Dictionary = {"identity": identity, "region_count": expected["region_count"], "entries": entries, "region_popups": model[1]}
		var selected: Dictionary = owner.call("read_player_map_target_rail_model", identity, card_id) as Dictionary
		_fresh_expect(var_to_bytes(selected) == var_to_bytes(expected_selected), label + " fresh selected-card full target gateway " + card_id)
	var forged_generation: Dictionary = identity.duplicate(true)
	forged_generation["input_generation"] = int(identity.get("input_generation", 0)) + 1
	_fresh_expect((owner.call("read_player_map_target_rail_model", forged_generation, "") as Dictionary).is_empty(), label + " detached wrong-generation request rejected")
	var prior: Dictionary = _last_identity.get(label, {}) as Dictionary
	var prior_result: Dictionary = {}
	if not prior.is_empty():
		prior_result = owner.call("read_player_map_target_rail_model", prior, "") as Dictionary
		if prior != identity:
			_fresh_expect(prior_result.is_empty(), label + " changed producer/input invalidates prior complete identity")
		else:
			# The actual old synchronous path legitimately memo-hits identical input.
			# Publication sequence is NOT an identity field; report reuse explicitly.
			_fresh_expect(var_to_bytes(prior_result) == var_to_bytes(fresh), label + " identical actual identity remains valid on exact-input memo hit")
	var input: PackedByteArray = (adapter.get("_read_memo_input_bytes") as PackedByteArray).duplicate()
	if not input.is_empty():
		if not _input_packets.has(label):
			_input_packets[label] = []
		(_input_packets[label] as Array).append(input)
	_fresh_expect(_authority_bytes(ctx) == before, label + " all actual gateway reads leave full known authority unchanged")
	_closure_rows.append({"lane": label, "case": "actual publication gateway", "identity": identity, "prior_identity": prior.duplicate(true),
		"identity_changed": not prior.is_empty() and prior != identity, "prior_rejected": not prior.is_empty() and prior_result.is_empty(),
		"unchanged_identity_reuse_expected": not prior.is_empty() and prior == identity,
		"fresh_read_nonempty": not fresh.is_empty(), "actual_selected_card_ids": selected_ids, "input_sha256": _sha(input)})
	_last_identity[label] = identity.duplicate(true)
	_last_input[label] = input

func _dispose(ctx: Dictionary) -> void:
	# Baseline result and raw stream have already been captured by super._lane.
	# Separate lawful queue/remove probes do not replace that strict comparison.
	var label: String = str(ctx.get("label", ""))
	var owner: Node = ctx.get("owner") as Node
	var kernel: Node = ctx.get("kernel") as Node
	if is_instance_valid(owner) and is_instance_valid(kernel) and not _post_sequence_done.has(label) and str(owner.call("phase")) == "submission":
		_post_sequence_done[label] = true
		await _lawful_queue_remove_probe(ctx)
		_replay_actual_input_aba(label)
	await super._dispose(ctx)

func _lawful_queue_remove_probe(ctx: Dictionary) -> void:
	var label: String = str(ctx["label"])
	var owner: Node = ctx["owner"]
	var actor: String = str(owner.call("local_player_id"))
	var option: Dictionary = {}
	for candidate: Dictionary in owner.call("legal_card_actions", actor) as Array:
		if str(candidate.get("action_domain", "facility")) == "facility" and not str(candidate.get("card_instance_id", "")).is_empty() and not str(candidate.get("target_slot_id", "")).is_empty():
			option = candidate.duplicate(true)
			break
	if option.is_empty():
		_closure_rows.append({"lane": label, "case": "lawful queue/remove", "status": "UNTESTED", "reason": "No current lawful facility option; no card/resources injected"})
		return
	var before: PackedByteArray = _authority_bytes(ctx)
	var queued: Dictionary = _intent(ctx, "card.queue", {"card_instance_id": str(option["card_instance_id"]), "target_slot_id": str(option["target_slot_id"])})
	_fresh_expect(bool(queued.get("accepted", false)), label + " separate actual lawful queue reaches state B")
	if not bool(queued.get("accepted", false)):
		await _drain(ctx, "separate lawful queue denial")
		return
	await _drain(ctx, "separate actual state B")
	var rows: Array = (owner.get("_queued_by_player") as Dictionary).get(actor, []) as Array
	var action_id: String = ""
	for row: Dictionary in rows:
		if str(row.get("card_instance_id", "")) == str(option["card_instance_id"]):
			action_id = str(row.get("action_id", ""))
			break
	_fresh_expect(not action_id.is_empty(), label + " actual native queue action identifier found")
	if action_id.is_empty():
		return
	var removed: Dictionary = _intent(ctx, "queue.remove", {"action_id": action_id})
	_fresh_expect(bool(removed.get("accepted", false)), label + " lawful existing queue.remove restores card availability")
	await _drain(ctx, "separate actual state after removal")
	_fresh_expect(int((ctx["kernel"] as Node).call("current_tick")) == 0, label + " queue/remove does not advance world tick")
	var after: PackedByteArray = _authority_bytes(ctx)
	# Authority may contain legitimate revisions/audits; never pretend A' is
	# byte-exact gameplay A or adjust those fields to manufacture equality.
	_write_bytes(label + ".lawful-queue-remove.before.authority.bin", before)
	_write_bytes(label + ".lawful-queue-remove.after.authority.bin", after)
	_closure_rows.append({"lane": label, "case": "separate lawful queue/remove", "status": "PASS" if bool(removed.get("accepted", false)) else "FAIL",
		"queue_receipt": queued.duplicate(true), "remove_receipt": removed.duplicate(true), "source_option": option,
		"before_sha256": _sha(before), "after_sha256": _sha(after), "raw_authority_equal": before == after,
		"coverage": "Real native state B then native removal state A'; exact A/B/A below is detached read-only replay, not authority rewind"})

func _replay_actual_input_aba(label: String) -> void:
	var packets: Array = _input_packets.get(label, []) as Array
	var a: PackedByteArray = PackedByteArray()
	var b: PackedByteArray = PackedByteArray()
	for packet: PackedByteArray in packets:
		if a.is_empty():
			a = packet.duplicate()
		elif packet != a:
			b = packet.duplicate()
			break
	if a.is_empty() or b.is_empty():
		_closure_rows.append({"lane": label, "case": "captured actual input A/B/A replay", "status": "UNTESTED", "reason": "No two different actual valid producer inputs captured; no fixture fields invented"})
		return
	var decoded_a: Variant = bytes_to_var(a)
	var decoded_b: Variant = bytes_to_var(b)
	_fresh_expect(decoded_a is Array and (decoded_a as Array).size() == 5 and decoded_b is Array and (decoded_b as Array).size() == 5, label + " actual input packets retain native exact shape")
	if not (decoded_a is Array) or not (decoded_b is Array) or (decoded_a as Array).size() != 5 or (decoded_b as Array).size() != 5:
		return
	var adapter: RefCounted = NativeMapAdapter.new()
	var pa: Dictionary = _adapt_actual_packet(adapter, decoded_a as Array)
	var ia: Dictionary = adapter.call("read_model_identity") as Dictionary
	var pa_hit: Dictionary = _adapt_actual_packet(adapter, decoded_a as Array)
	var ia_hit: Dictionary = adapter.call("read_model_identity") as Dictionary
	_fresh_expect(not pa.is_empty() and var_to_bytes(pa_hit) == var_to_bytes(pa) and ia_hit == ia, label + " detached exact native-input memo hit retains whole output and identity")
	var pb: Dictionary = _adapt_actual_packet(adapter, decoded_b as Array)
	var ib: Dictionary = adapter.call("read_model_identity") as Dictionary
	_fresh_expect(not pb.is_empty() and ib != ia and (adapter.call("read_target_rail_model", ia, "") as Dictionary).is_empty(), label + " captured actual input B invalidates old A identity")
	var pa_again: Dictionary = _adapt_actual_packet(adapter, decoded_a as Array)
	var ia_again: Dictionary = adapter.call("read_model_identity") as Dictionary
	_fresh_expect(var_to_bytes(pa_again) == var_to_bytes(pa) and ia_again != ia, label + " A/B/A restores full projection while producer-local generation advances")
	_fresh_expect((adapter.call("read_target_rail_model", ia, "") as Dictionary).is_empty() and not (adapter.call("read_target_rail_model", ia_again, "") as Dictionary).is_empty(), label + " A/B/A old A rejected and new A whole identity usable")
	_write_bytes(label + ".actual-input-A.bin", a)
	_write_bytes(label + ".actual-input-B.bin", b)
	_closure_rows.append({"lane": label, "case": "captured actual input A/B/A replay", "evidence_class": "pure native adapter replay only, no producer registration or authority mutation",
		"actual_A_sha256": _sha(a), "actual_B_sha256": _sha(b), "identity_A": ia, "identity_A_memo": ia_hit, "identity_B": ib, "identity_A_again": ia_again})

func _adapt_actual_packet(adapter: RefCounted, input: Array) -> Dictionary:
	return adapter.call("adapt", str(input[0]), input[1] as Dictionary, input[2] as Array, input[3] as Array) as Dictionary

func _finish() -> void:
	var report: Dictionary = {"schema": "V076PurchaseActualProducerFreshnessClosureDraft20261014", "status": "PASS" if _closure_failures.is_empty() else "FAIL",
		"inherited_strict_contract_status": "FAIL" if not _failures.is_empty() else "PASS", "inherited_strict_assertions_preserved": true,
		"added_checks": _closure_checks, "added_failures": _closure_failures, "actual_publication_and_replay_rows": _closure_rows,
		"publication_reuse_semantics": "Same exact registered identity is legitimately reusable; different registered identity must reject previous lease",
		"original_raw_failure_count_preserved_in_base_report": true,
		"UNTESTED": ["Bounded actual worker fallback: no natural fallback observed; no forced Core/worker/authority failure", "Unknown producer fallback", "Cross-session save/resume", "Natural GUI target selection and physical frame pacing"]}
	var file: FileAccess = FileAccess.open(_root_path.path_join("purchase-identity-freshness-added.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t", true))
	else:
		_fresh_expect(false, "E-only closure report write failed")
	await super._finish()