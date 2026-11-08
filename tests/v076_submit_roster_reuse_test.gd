extends SceneTree
const Owner = preload("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd")
const Adapter = preload("res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd")
const NativeRuntime = preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Definitions = preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const Profiles = preload("res://scripts/v076/military/v076_military_unit_profile_catalog_v1.gd")
const ETA = preload("res://scripts/v076/military/v076_military_physical_eta_owner_v1.gd")
var checks := 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--cancel-only"):
		cancellation_entry_cases()
	elif args.has("--retry-only"):
		retry_after_rejection_cases()
	else:
		equivalence_cases()
		qualified_native_cases()
		intake_cases()
		retry_after_rejection_cases()
		cancellation_entry_cases()
		roster_detach_source_cases()
	print("V076_ROSTER_REUSE_TEST|checks=%d|failures=%d" % [checks, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)
func expect(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)

class RosterAuthority extends Node:
	var rows: Array = [{"uid": 41, "owner": 0}]
	var reads := 0
	var index_calls := 0
	var forced_index := -2
	var claims := 0
	var releases := 0
	var reject_claim := false
	func v076_military_roster_snapshot(_hidden: bool = true) -> Array:
		reads += 1
		return rows.duplicate(true)
	func v076_military_unit_index_by_uid(uid: int) -> int:
		index_calls += 1
		if forced_index != -2:
			return forced_index
		var current := v076_military_roster_snapshot(true)
		for i in range(current.size()):
			if int(current[i].get("uid", 0)) == uid:
				return i
		return -1
	func v076_claim_military_submission(_uid: int, _id: String, _card: String, _fp: String) -> Dictionary:
		claims += 1
		return {"accepted": not reject_claim}
	func v076_release_military_submission_claim(_uid: int, _id: String, _reason: String) -> Dictionary:
		releases += 1
		return {"released": true}
class GenericPort extends RefCounted:
	var runtime: RosterAuthority
	var override_index := -2
	var calls: Array = []
	func unit_index_by_uid(uid: int) -> int:
		calls.append("index")
		return override_index if override_index != -2 else runtime.v076_military_unit_index_by_uid(uid)
	func roster_snapshot(hidden: bool = true) -> Array:
		calls.append("roster")
		return runtime.v076_military_roster_snapshot(hidden)
	func claim_submission(uid: int, id: String, card: String, fp: String) -> Dictionary:
		return runtime.v076_claim_military_submission(uid, id, card, fp)
	func release_submission_claim(uid: int, id: String, reason: String) -> Dictionary:
		return runtime.v076_release_military_submission_claim(uid, id, reason)

class DerivedAdapter extends Adapter:
	func unit_index_by_uid(_uid: int) -> int:
		return 99

class SourcePort extends RefCounted:
	var rejected := false
	func validate_authorized_bundle(_bundle: Dictionary) -> Dictionary:
		return {"accepted": not rejected, "bundle_fingerprint": "a".repeat(64),
			"instance_decision_state": {"source_kind": "own_hand", "visibility_scope_id": "actor_private",
				"viewer_ref": {"actor_ref_id": "player.1", "actor_index": 0}, "instance_id": "card.test.1",
				"card_id": "unit.military.air_superiority_fighter.rank_1", "queued": false,
				"locked": false, "cooldown_remaining_microseconds": 0},
			"authorized_envelope_ref": {"envelope_fingerprint": "b".repeat(64)}}
class CatalogPort extends RefCounted:
	func exact_definition(_id: String) -> Dictionary:
		return {"kind": "military_force"}
	func rank(_id: String) -> int:
		return 1
class AssetPort extends RefCounted:
	var commits := 0
	var releases := 0
	var rejected := false
	func commit_reservation(_plan: Dictionary) -> Dictionary:
		commits += 1
		return {"committed": not rejected, "authorized": not rejected, "transaction_id": "reservation.test.1", "revision": 1}
	func release_reservation(_id: String, _reason: String) -> Dictionary:
		releases += 1
		return {"released": true}
class KernelPort extends RefCounted:
	var last_command: Dictionary = {}
	var submitted := 0
	var rejected := false
	func register_domain(_domain: String, _state: Dictionary, _reducer: Variant) -> Dictionary:
		return {"accepted": true}
	func command_tick(_domain: String) -> int:
		return 0
	func submit_command(_command: Dictionary) -> Dictionary:
		last_command = _command.duplicate(true)
		submitted += 1
		return {"accepted": not rejected, "command_sha256": "c".repeat(64)}
class SinkPort extends RefCounted:
	func consume_v076_military_facility_damage_intents(_a: Variant = null) -> Dictionary:
		return {}
	func validate_v076_private_monster_skill_bundle(_a: Variant = null) -> Dictionary:
		return {}
	func consume_v076_private_monster_skill_submission(_a: Variant = null) -> Dictionary:
		return {}
	func consume_v076_military_consequence(_a: Variant = null) -> Dictionary:
		return {}
	func dispatch_military_monster_damage(_a: Variant = null) -> Dictionary:
		return {}

func fixture(native: bool) -> Dictionary:
	var runtime := RosterAuthority.new()
	var unit: Variant = Adapter.new() if native else GenericPort.new()
	if native:
		unit.set("_runtime_owner", runtime)
	else:
		unit.runtime = runtime
	var source := SourcePort.new()
	var assets := AssetPort.new()
	var kernel := KernelPort.new()
	var eta := ETA.new()
	var profile := Profiles.new()
	var sink := SinkPort.new()
	var owner := Owner.new()
	expect(bool(eta.configure(profile).get("accepted", false)), "ETA fixture configures")
	expect(bool(owner.configure_dependencies(kernel, source, CatalogPort.new(), assets, unit,
		profile, eta, sink, sink).get("accepted", false)), "intake fixture configures")
	return {"owner": owner, "unit": unit, "runtime": runtime, "source": source,
		"assets": assets, "kernel": kernel, "eta": eta}
func dispose(f: Dictionary) -> void:
	f.owner.free()
	if f.unit is Node:
		f.unit.free()
	f.eta.free()
	f.runtime.free()
func request(id: String = "submission.test.1") -> Dictionary:
	return {"schema_version": 1, "submission_id": id, "actor_id": "player.1",
		"mission_kind": "ASSAULT_REGION", "military_unit_uid": 41,
		"catalog_card_id": "catalog.test.military", "card_instance_id": "card.test.1",
		"action_slot_id": "slot.test.1", "asset_reservation_plan": {},
		"source_face_id": 0, "target_face_id": 1, "target_region_id": "region.001",
		"target_monster_source_instance_id": "", "target_region_revision": 1,
		"public_targets": [{"facility_id": "factory.test.1", "facility_generation": 1,
			"owner_player_id": "player.2", "region_id": "region.001", "facility_type": "factory",
			"industry_id": "energy", "status": "active"}],
		"source_effect_id": "effect.test.1", "producer_sequence": 1}
func equivalence_cases() -> void:
	var scenarios: Array = [[], [{"uid": 41, "owner": 0}], [{"uid": 9, "owner": 1}, {"uid": 41, "owner": 0}],
		[{"uid": 41, "owner": 1}, {"uid": 41, "owner": 0}], [{"uid": 41, "owner": 0}, {"uid": 41, "owner": 1}]]
	for rows in scenarios:
		var f := fixture(true)
		f.runtime.rows = rows.duplicate(true)
		var expected_index := int(f.runtime.v076_military_unit_index_by_uid(41))
		var expected_rows: Array = f.runtime.v076_military_roster_snapshot(true)
		f.runtime.reads = 0
		f.runtime.index_calls = 0
		var result: Dictionary = f.owner._v076_submit_unit_roster_binding(41)
		expect(result == {"unit_index": expected_index, "roster": expected_rows}, "native equivalent including first UID collision")
		expect(f.runtime.reads == 2 and f.runtime.index_calls == 1, "custom runtime retains original authority lookup")
		f.runtime.rows = [{"uid": 99, "owner": 0}]
		var changed: Dictionary = f.owner._v076_submit_unit_roster_binding(41)
		expect(changed.unit_index == -1 and f.runtime.reads == 4, "next read observes removal without retained cache")
		dispose(f)
	var g := fixture(false)
	g.unit.override_index = 99
	var generic: Dictionary = g.owner._v076_submit_unit_roster_binding(41)
	expect(generic.unit_index == 99 and g.unit.calls == ["index", "roster"], "generic authority index and call order preserved")
	dispose(g)
	var derived := fixture(true)
	derived.unit.free()
	derived.unit = DerivedAdapter.new()
	derived.unit.set("_runtime_owner", derived.runtime)
	derived.owner.set("_military_unit_state_owner", derived.unit)
	var inherited: Dictionary = derived.owner._v076_submit_unit_roster_binding(41)
	expect(inherited.unit_index == 99, "derived native port keeps its override authority API")
	dispose(derived)
	var custom := fixture(true)
	custom.runtime.forced_index = 99
	var custom_result: Dictionary = custom.owner._v076_submit_unit_roster_binding(41)
	expect(custom_result.unit_index == 99, "original adapter with a custom runtime keeps its authority override")
	dispose(custom)
class HandProjection extends RefCounted:
	var hand: Array = []
	var reads := 0
	func player_projection(_viewer: String) -> Dictionary:
		reads += 1
		return {"facts": {"hand": hand.duplicate(true)}}

func qualified_native_cases() -> void:
	var live := NativeRuntime.new()
	var ids: Array[String] = ["player.1", "player.2"]
	live.set("_player_ids", ids)
	var a := HandProjection.new()
	var b := HandProjection.new()
	live.set("_dbg_by_player", {"player.1": a, "player.2": b})
	var port := Adapter.new()
	port.set("_runtime_owner", live)
	var consumer := Owner.new()
	consumer.set("_military_unit_state_owner", port)
	var kind: String = str(Definitions.definition("military.air_superiority_fighter.energy.rank_1").get("card_type", ""))
	expect(Definitions.card_domain(kind) == "military", "qualified fixture uses a real military definition")
	var card := {"instance_id": "card.test.1", "card_type": kind}
	var uid: int = live.v076_military_unit_uid_for_card("card.test.1")
	for mask in [0, 1, 2, 3]:
		a.hand = [card.duplicate(true)] if mask & 1 else []
		b.hand = [card.duplicate(true)] if mask & 2 else []
		var old_index: int = live.v076_military_unit_index_by_uid(uid)
		var old_rows: Array = live.v076_military_roster_snapshot(true)
		a.reads = 0
		b.reads = 0
		var result: Dictionary = consumer._v076_submit_unit_roster_binding(uid)
		expect(result == {"unit_index": old_index, "roster": old_rows}, "actual production roster preserves missing/foreign/UID collision order")
		expect(a.reads == 1 and b.reads == 1, "qualified production path constructs one full roster")
		a.hand = []
		b.hand = []
		var removed: Dictionary = consumer._v076_submit_unit_roster_binding(uid)
		expect(removed.unit_index == -1 and a.reads == 2 and b.reads == 2, "qualified next submission sees source removal")
	a.hand = [card.duplicate(true)]
	b.hand = []
	live.set("_v076_production_military_submission_by_uid", {uid: {"submission_id": "prior.test"}})
	var dispatched: Dictionary = consumer._v076_submit_unit_roster_binding(uid)
	expect(dispatched.roster[0].status == "dispatched", "fresh submit sees changed dispatch status")
	a.hand = []
	b.hand = [card.duplicate(true)]
	var changed_owner: Dictionary = consumer._v076_submit_unit_roster_binding(uid)
	expect(changed_owner.roster[0].owner == 1, "fresh submit sees changed source owner")
	live.free()
	var exited: Dictionary = consumer._v076_submit_unit_roster_binding(uid)
	expect(exited.unit_index == -1 and exited.roster.is_empty(), "freed runtime retains original fail-closed result")
	consumer.free()
	port.free()

func intake_cases() -> void:
	var native_result: Dictionary = {}
	var native_command: Dictionary = {}
	for native in [true, false]:
		for mode in ["source", "missing", "foreign", "collision", "route", "claim", "asset", "mission", "kernel", "success"]:
			var f := fixture(native)
			var r := request()
			match mode:
				"source": f.source.rejected = true
				"missing": f.runtime.rows = []
				"foreign": f.runtime.rows = [{"uid": 41, "owner": 1}]
				"collision": f.runtime.rows = [{"uid": 41, "owner": 1}, {"uid": 41, "owner": 0}]
				"route": r.target_face_id = 999
				"claim": f.runtime.reject_claim = true
				"asset": f.assets.rejected = true
				"mission": r.public_targets.append(r.public_targets[0].duplicate(true))
				"kernel": f.kernel.rejected = true
			var result: Dictionary = f.owner.submit_private_military_direct_action({}, r)
			expect(bool(result.get("accepted", false)) == (mode == "success"), "intake outcome %s/%s: %s" % [native, mode, result])
			if mode in ["source", "missing", "foreign", "collision", "route"]:
				expect(f.runtime.claims == 0 and f.assets.commits == 0 and f.kernel.submitted == 0, "early rejection has no reservations/claims")
			elif mode == "claim":
				expect(f.runtime.claims == 1 and f.assets.commits == 0 and f.kernel.submitted == 0, "claim rejection has no asset or kernel write")
			elif mode == "asset":
				expect(f.runtime.releases == 1 and f.assets.releases == 0 and f.kernel.submitted == 0, "uncommitted asset failure releases only claim")
			elif mode in ["mission", "kernel"]:
				expect(f.runtime.releases == 1 and f.assets.releases == 1, "post-reservation failure rolls both back once")
				expect(f.kernel.submitted == (1 if mode == "kernel" else 0), "kernel reached only after valid lock")
			else:
				if native:
					native_result = result.duplicate(true)
					native_command = f.kernel.last_command.duplicate(true)
				else:
					expect(result == native_result and f.kernel.last_command == native_command, "native/generic accepted result and full command data are equivalent")
				var replay: Dictionary = f.owner.submit_private_military_direct_action({}, r)
				expect(bool(replay.get("duplicate", false)) and f.assets.commits == 1 and f.runtime.claims == 1 and f.kernel.submitted == 1, "duplicate does not recommit")
				var altered := r.duplicate(true)
				altered.target_face_id = 2
				expect(not bool(f.owner.submit_private_military_direct_action({}, altered).get("accepted", true)), "submission ID collision rejects")
				f.runtime.rows = []
				expect(not bool(f.owner.submit_private_military_direct_action({}, request("submission.test.2")).get("accepted", true)) and f.assets.commits == 1, "new submission observes removed source")
			dispose(f)
func retry_after_rejection_cases() -> void:
	for native in [true, false]:
		for mode in ["asset", "kernel"]:
			var branch_checks := checks
			var branch_failures := failures.size()
			var f := fixture(native)
			var r := request("retry.%s.%s" % [native, mode])
			var original_request := r.duplicate(true)
			var id := str(r.submission_id)
			var label := "%s/%s" % [native, mode]
			f.assets.rejected = mode == "asset"
			f.kernel.rejected = mode == "kernel"
			var rejected: Dictionary = f.owner.submit_private_military_direct_action({}, r)
			expect(not bool(rejected.get("accepted", true)) and not bool(rejected.get("duplicate", true)), "first failure is an unaccepted attempt " + label)
			expect(not (f.owner.get("_submission_fingerprint_by_id") as Dictionary).has(id) and not (f.owner.get("_submitted_result_by_id") as Dictionary).has(id), "failed attempt does not bind the request ID " + label)
			expect(f.runtime.claims == 1 and f.assets.commits == 1 and f.kernel.submitted == (1 if mode == "kernel" else 0), "first failure reaches only its intended boundary " + label)
			expect(f.runtime.releases == 1 and f.assets.releases == (1 if mode == "kernel" else 0), "failed attempt releases each acquired claim or reservation once " + label)
			expect(r == original_request, "failed attempt leaves caller request unchanged " + label)
			f.assets.rejected = false
			f.kernel.rejected = false
			var retried: Dictionary = f.owner.submit_private_military_direct_action({}, r)
			expect(bool(retried.get("accepted", false)) and not bool(retried.get("duplicate", true)), "same request ID succeeds as a first acceptance after failure " + label)
			expect(f.runtime.claims == 2 and f.assets.commits == 2 and f.kernel.submitted == (2 if mode == "kernel" else 1), "retry performs exactly one new claim reservation and submission " + label)
			expect(f.runtime.index_calls == 2 and f.runtime.reads == 4, "retry reads fresh roster through the original custom authority order " + label)
			expect((f.owner.get("_submission_fingerprint_by_id") as Dictionary).has(id) and (f.owner.get("_submitted_result_by_id") as Dictionary).has(id), "only the accepted retry binds the request ID " + label)
			var command: Dictionary = f.kernel.last_command.duplicate(true)
			var repeated: Dictionary = f.owner.submit_private_military_direct_action({}, r)
			expect(bool(repeated.get("accepted", false)) and bool(repeated.get("duplicate", false)), "repeat after successful retry is acknowledged as duplicate " + label)
			expect(f.runtime.claims == 2 and f.assets.commits == 2 and f.kernel.submitted == (2 if mode == "kernel" else 1), "repeat cannot acquire another claim reservation or kernel submission " + label)
			expect(f.runtime.releases == 1 and f.assets.releases == (1 if mode == "kernel" else 0) and f.runtime.index_calls == 2 and f.runtime.reads == 4, "repeat neither rolls back the accepted retry nor rebuilds the roster " + label)
			expect(f.kernel.last_command == command and repeated.command_id == retried.command_id and repeated.command_sha256 == retried.command_sha256, "repeat retains the accepted retry command identity " + label)
			expect(r == original_request, "retry and repeat leave caller request unchanged " + label)
			print("V076_ROSTER_RETRY_BRANCH|port=%s|reject=%s|checks=%d|failures=%d" % [
				"original_adapter_custom_runtime" if native else "generic",
				mode, checks - branch_checks, failures.size() - branch_failures])
			dispose(f)

# Gateway qualification only. Worker join/discard remains covered by the existing worker test.
class CancellationSink extends SinkPort:
	var calls: Array = []
	var response := false
	func cancel_v076_military_facility_damage_plan(token: String, lease: Dictionary) -> bool:
		calls.append({"plan_token": token, "lease": lease.duplicate(true)})
		return response

func cancellation_witness(f: Dictionary) -> Array:
	return [
		var_to_bytes(f.owner.presentation_authority_guard_snapshot()),
		var_to_bytes(f.owner.get("_private_damage_context")),
		f.runtime.claims, f.runtime.releases, f.assets.commits, f.assets.releases, f.kernel.submitted]

static func cancel_from_worker(owner: Node, flow: Object) -> bool:
	return bool(owner.call("cancel_pending_completed_submission", flow))

func cancellation_entry_cases() -> void:
	var start_checks := checks
	var start_failures := failures.size()
	var f := fixture(true)
	var flow := Node.new()
	var other := Node.new()
	flow.add_child(f.owner)
	var sink := CancellationSink.new()
	f.owner.set("_facility_damage_intent_owner", sink)
	var initial := cancellation_witness(f)
	expect(not bool(f.owner.cancel_pending_completed_submission(null)), "cancel rejects an invalid Flow caller")
	expect(not bool(f.owner.cancel_pending_completed_submission(other)), "cancel rejects a valid Flow that is not the parent")
	expect(sink.calls.is_empty() and cancellation_witness(f) == initial, "invalid callers cannot mutate authority or reach the cancellation sink")
	expect(bool(f.owner.cancel_pending_completed_submission(flow)) and bool(f.owner.cancel_pending_completed_submission(flow)), "empty context acknowledges repeated cancellation")
	expect(sink.calls.is_empty() and cancellation_witness(f) == initial, "empty context acknowledgement is side-effect free")
	var r := request("submission.cancel.gateway")
	var submitted: Dictionary = f.owner.submit_private_military_direct_action({}, r)
	expect(bool(submitted.get("accepted", false)), "gateway fixture first accepts a real InputOwner military intake")
	var context := {"submission_id": str(r.submission_id), "plan_token": "plan.cancel.gateway",
		"plan_lease": {"flow_instance_id": flow.get_instance_id(), "submission_id": str(r.submission_id)}}
	f.owner.set("_private_damage_context", context.duplicate(true))
	f.owner.set("_private_damage_port_weak", null)
	var pending := cancellation_witness(f)
	expect(not bool(f.owner.cancel_pending_completed_submission(flow)) and cancellation_witness(f) == pending and sink.calls.is_empty(), "pending context without a Flow lease rejects atomically")
	f.owner.set("_private_damage_port_weak", weakref(other))
	expect(not bool(f.owner.cancel_pending_completed_submission(flow)) and cancellation_witness(f) == pending and sink.calls.is_empty(), "pending context bound to another Flow rejects atomically")
	var expired := Node.new()
	f.owner.set("_private_damage_port_weak", weakref(expired))
	expired.free()
	expect(not bool(f.owner.cancel_pending_completed_submission(flow)) and cancellation_witness(f) == pending and sink.calls.is_empty(), "expired Flow weak reference rejects atomically")
	f.owner.set("_private_damage_port_weak", weakref(flow))
	expect(not bool(f.owner.cancel_pending_completed_submission(other)) and not bool(f.owner.cancel_pending_completed_submission(null)) and cancellation_witness(f) == pending and sink.calls.is_empty(), "invalid callers cannot cancel an active bound plan")
	var thread := Thread.new()
	var begun := thread.start(cancel_from_worker.bind(f.owner, flow))
	expect(begun == OK, "cancel gateway thread-guard probe starts")
	if begun == OK:
		var worker_result: Variant = thread.wait_to_finish()
		expect(worker_result == false and cancellation_witness(f) == pending and sink.calls.is_empty(), "non-main-thread cancellation rejects before accessing Flow or forwarding")
	for suffix in ["projection_suffix", "ready_suffix"]:
		var committed := context.duplicate(true)
		committed[suffix] = {}
		f.owner.set("_private_damage_context", committed)
		var committed_witness := cancellation_witness(f)
		expect(not bool(f.owner.cancel_pending_completed_submission(flow)) and cancellation_witness(f) == committed_witness and sink.calls.is_empty(), "committed " + suffix + " cannot be cancelled or restarted")
	f.owner.set("_private_damage_context", context.duplicate(true))
	pending = cancellation_witness(f)
	var forwarded := {"plan_token": context.plan_token, "lease": context.plan_lease}
	expect(not bool(f.owner.cancel_pending_completed_submission(flow)), "gateway returns the cancellation sink rejection")
	expect(sink.calls == [forwarded] and cancellation_witness(f) == pending, "rejected cancellation forwards the exact token and lease without touching authority")
	sink.response = true
	expect(bool(f.owner.cancel_pending_completed_submission(flow)) and bool(f.owner.cancel_pending_completed_submission(flow)), "gateway forwards repeated cancellation and preserves the sink acknowledgement")
	expect(sink.calls == [forwarded, forwarded, forwarded] and cancellation_witness(f) == pending, "repeated cancellation preserves the pending cursor and accepted ROOT identity")
	var duplicate: Dictionary = f.owner.submit_private_military_direct_action({}, r)
	expect(bool(duplicate.get("accepted", false)) and bool(duplicate.get("duplicate", false)) and duplicate.command_id == submitted.command_id and duplicate.command_sha256 == submitted.command_sha256, "same-ID submit after cancellation remains the previously accepted ROOT duplicate")
	expect(cancellation_witness(f) == pending, "same-ID duplicate after cancellation neither refunds nor reconsumes the accepted input")
	f.owner.call("_clear_private_damage_context")
	var cleared := cancellation_witness(f)
	expect(bool(f.owner.cancel_pending_completed_submission(flow)) and bool(f.owner.cancel_pending_completed_submission(flow)) and sink.calls.size() == 3 and cancellation_witness(f) == cleared, "cleared context acknowledges cancellation without a new worker call")
	expect(f.runtime.claims == 1 and f.assets.commits == 1 and f.kernel.submitted == 1 and f.runtime.releases == 0 and f.assets.releases == 0, "cancellation never rolls back or duplicates the already accepted intake")
	print("V076_CANCEL_ENTRY|checks=%d|failures=%d" % [checks - start_checks, failures.size() - start_failures])
	dispose(f)
	flow.free()
	other.free()

# NEXT_5


# Test-local candidate only. No production method, flag, or source binding changes.
func test_local_roster_snapshot(port: Variant, include_hidden: bool = true) -> Array:
	if is_instance_valid(port) and port is Node and port.get_script() == Adapter:
		var runtime: Variant = port.get("_runtime_owner")
		if Thread.is_main_thread() and is_instance_valid(runtime) and runtime is Node \
				and runtime.get_script() == NativeRuntime:
			return runtime.call("v076_military_roster_snapshot", include_hidden) as Array
	return port.call("roster_snapshot", include_hidden) as Array if is_instance_valid(port) else []

class LiveRosterAuthority extends RosterAuthority:
	func v076_military_roster_snapshot(_hidden: bool = true) -> Array:
		reads += 1
		return rows

class DerivedRosterProbe extends Adapter:
	var roster_reads := 0
	func roster_snapshot(hidden: bool = true) -> Array:
		roster_reads += 1
		return super.roster_snapshot(hidden)

func roster_detach_source_cases() -> void:
	var initial_checks := checks
	var initial_failures := failures.size()
	var kind: String = str(Definitions.definition("military.air_superiority_fighter.energy.rank_1").get("card_type", ""))
	expect(Definitions.card_domain(kind) == "military", "detach fixture uses an existing military definition")
	for player_count in range(2, 9):
		var live := NativeRuntime.new()
		var ids: Array[String] = []
		var projections: Dictionary = {}
		var source_hands: Dictionary = {}
		for seat in range(player_count):
			var actor: String = "player.%d" % (seat + 1)
			ids.append(actor)
			var projection := HandProjection.new()
			projection.hand = [
				{"instance_id": "economy.%d" % seat, "card_type": "economic.fixture"},
				{"instance_id": "collision.shared" if seat < 2 else "military.a.%d" % seat, "card_type": kind},
				{"instance_id": "military.b.%d" % seat, "card_type": kind},
			]
			projections[actor] = projection
			source_hands[actor] = projection.hand
		live.set("_player_ids", ids)
		live.set("_dbg_by_player", projections)
		var shared_uid: int = live.v076_military_unit_uid_for_card("collision.shared")
		live.set("_v076_production_military_submission_by_uid", {shared_uid: {"submission_id": "existing.fixture"}})
		var port := Adapter.new()
		port.set("_runtime_owner", live)
		for hidden: bool in [false, true]:
			var before_reads := 0
			for actor: String in ids:
				before_reads += int(projections[actor].reads)
			var old: Array = port.roster_snapshot(hidden)
			var current: Array = test_local_roster_snapshot(port, hidden)
			var after_reads := 0
			for actor: String in ids:
				after_reads += int(projections[actor].reads)
			expect(var_to_bytes(old) == var_to_bytes(current), "complete roster bytes, sort/collision order and dispatch status match %d/%s" % [player_count, hidden])
			expect(current.size() == player_count * 2, "ordinary cards filtered; every military row retained %d/%s" % [player_count, hidden])
			expect(after_reads - before_reads == player_count * 2, "one authoritative read per actor per call %d/%s" % [player_count, hidden])
			var old_bytes := var_to_bytes(old)
			var hand_bytes := var_to_bytes(source_hands)
			if not current.is_empty():
				current[0]["owner"] = -999
				current[0]["status"] = "test-only"
			current.append({"uid": -1, "owner": -1})
			current.clear()
			expect(var_to_bytes(old) == old_bytes, "returned array/row changes do not affect previous snapshot %d/%s" % [player_count, hidden])
			expect(var_to_bytes(source_hands) == hand_bytes, "returned changes do not affect any source hand %d/%s" % [player_count, hidden])
			expect(var_to_bytes(port.roster_snapshot(hidden)) == old_bytes, "next snapshot remains authoritative after returned changes %d/%s" % [player_count, hidden])
		port.free()
		live.free()
	var custom := LiveRosterAuthority.new()
	custom.rows = [{"uid": 41, "owner": 0, "nested": {"values": [1]}}]
	var custom_port := Adapter.new()
	custom_port.set("_runtime_owner", custom)
	var old_custom: Array = custom_port.roster_snapshot(true)
	var new_custom: Array = test_local_roster_snapshot(custom_port, true)
	expect(var_to_bytes(old_custom) == var_to_bytes(new_custom), "custom runtime retains complete original adapter snapshot")
	expect(custom.reads == 2, "custom runtime retains one original call per snapshot")
	new_custom[0]["nested"]["values"][0] = 99
	expect(int(custom.rows[0]["nested"]["values"][0]) == 1, "custom runtime live nested data retains adapter deep-copy isolation")
	expect(int(old_custom[0]["nested"]["values"][0]) == 1, "custom runtime prior snapshot remains isolated")
	custom_port.free()
	custom.free()
	var generic_runtime := LiveRosterAuthority.new()
	generic_runtime.rows = [{"uid": 41, "owner": 0, "nested": {"values": [1]}}]
	var generic := GenericPort.new()
	generic.runtime = generic_runtime
	var old_generic: Array = generic.roster_snapshot(true)
	var new_generic: Array = test_local_roster_snapshot(generic, true)
	expect(var_to_bytes(old_generic) == var_to_bytes(new_generic), "generic port retains original complete result")
	expect(generic.calls == ["roster", "roster"], "generic port retains original API and call order")
	new_generic[0]["nested"]["values"][0] = 77
	expect(int(old_generic[0]["nested"]["values"][0]) == 77 and int(generic_runtime.rows[0]["nested"]["values"][0]) == 77, "generic original alias contract is preserved rather than silently changed")
	generic_runtime.free()
	var derived_live := NativeRuntime.new()
	var derived_a := HandProjection.new()
	var derived_b := HandProjection.new()
	derived_a.hand = [{"instance_id": "derived.military", "card_type": kind}]
	var derived_ids: Array[String] = ["player.1", "player.2"]
	derived_live.set("_player_ids", derived_ids)
	derived_live.set("_dbg_by_player", {"player.1": derived_a, "player.2": derived_b})
	var derived := DerivedRosterProbe.new()
	derived.set("_runtime_owner", derived_live)
	var old_derived: Array = derived.roster_snapshot(true)
	var new_derived: Array = test_local_roster_snapshot(derived, true)
	expect(var_to_bytes(old_derived) == var_to_bytes(new_derived), "derived adapter with native runtime retains original result")
	expect(derived.roster_reads == 2, "derived adapter override is not bypassed by native runtime qualification")
	new_derived.clear()
	expect(old_derived.size() == 1 and derived_a.hand.size() == 1, "derived adapter original isolation remains intact")
	derived.free()
	derived_live.free()
	var unbound := Adapter.new()
	expect(unbound.roster_snapshot(true).is_empty() and test_local_roster_snapshot(unbound, true).is_empty(), "unbound adapter remains fail-closed")
	var expired := RosterAuthority.new()
	unbound.set("_runtime_owner", expired)
	expired.free()
	expect(unbound.roster_snapshot(true).is_empty() and test_local_roster_snapshot(unbound, true).is_empty(), "freed runtime remains fail-closed")
	unbound.free()
	print("V076_ROSTER_DETACH_SOURCE|checks=%d|failures=%d|production_changed=false" % [checks - initial_checks, failures.size() - initial_failures])
