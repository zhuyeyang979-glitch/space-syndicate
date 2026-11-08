extends SceneTree

# Synthetic, detached component fixture. No production Main/scene is instantiated.
# Both owners and every core are independently owned. Original whole-source classes
# provide the projection/roster oracle; this test never reconstructs old roster logic.
const NATIVE_DBG_PATH := "res://scripts/v07_semantic/v07_dbg_deck_core.gd"
const NATIVE_OWNER_PATH := "res://scripts/v075_runtime/v075_runtime_owner.gd"
const CANDIDATE_DBG_SHA := "FE21430BEC58684D0084CAC0851BD749F0DFF8F0FD2A5FDD62CA8DF4D2CD7F76"
const CANDIDATE_OWNER_SHA := "00FB9B378238530CF1078133F44C3C1A7C9B347444094BF05D1C7443E590D634"
const BASELINE_DBG_SHA := "4B42F570208D257ED2110E066CC669B9011C81B9AB410A20AB0C7D74B89C350F"
const BASELINE_OWNER_SHA := "391AD1C6D567822BA4083D0552A2C3FC7883BCCDB1371F6A94A3A28299D2DE23"
const STAGE_FIXTURES := "E:/SpaceSyndicateData/development/20261002/army-projection-hotspot/military-hand-identity-read-001/fixtures"
const INSTALLED_FIXTURES := "res://tests/fixtures/v076_military_hand_identity_read_001"
const MILITARY_TYPE := "military.planetary_defense_force"

var _checks := 0
var _failures: Array[String] = []
var _fixture_dir := ""
var _old_dbg_script: Script
var _new_dbg_script: Script
var _old_owner_script: Script
var _new_owner_script: Script
var _owners: Array[Node] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	if not _preflight():
		_finish()
		return
	var pair := _make_pair()
	if pair.is_empty():
		_finish()
		return
	_check_reads(pair, "four-player mixed hand")
	_check_privacy_and_output_isolation(pair)
	_check_duplicate_uids(pair)
	_check_same_revision_and_malformed(pair)
	_check_metadata(pair)
	_check_fallback("derived_projection_trap.gd", true)
	_check_fallback("unknown_projection_trap.gd", false)
	_check_worker_fallback(pair)
	_check_withdrawal_and_checkpoint()
	_finish()

func _preflight() -> bool:
	_expect(_sha256_file(NATIVE_DBG_PATH) == CANDIDATE_DBG_SHA,
		"canonical Native DBG is the exact deployed candidate; baseline-only/E-only deployment must fail")
	_expect(_sha256_file(NATIVE_OWNER_PATH) == CANDIDATE_OWNER_SHA,
		"canonical Native Owner is the exact deployed candidate")
	_fixture_dir = INSTALLED_FIXTURES if FileAccess.file_exists(INSTALLED_FIXTURES.path_join("baseline_dbg_classless.gd")) else STAGE_FIXTURES
	_expect(_restore_class_sha("baseline_dbg_classless.gd", "V07DbgDeckCore") == BASELINE_DBG_SHA,
		"old entire DBG source restores exact baseline bytes after inserting only class_name")
	_expect(_restore_class_sha("baseline_owner_classless.gd", "V075RuntimeOwner") == BASELINE_OWNER_SHA,
		"old entire Owner source restores exact baseline bytes after inserting only class_name")
	if not _failures.is_empty():
		return false
	_old_dbg_script = load(_fixture_dir.path_join("baseline_dbg_classless.gd")) as Script
	_old_owner_script = load(_fixture_dir.path_join("baseline_owner_classless.gd")) as Script
	_new_dbg_script = load(NATIVE_DBG_PATH) as Script
	_new_owner_script = load(NATIVE_OWNER_PATH) as Script
	_expect(_old_dbg_script != null and _old_owner_script != null and _new_dbg_script != null and _new_owner_script != null,
		"whole-source baseline fixtures and candidate scripts load")
	if not _failures.is_empty():
		return false
	var guard: Callable = _new_dbg_script.call("_make_native_validator_source_guard", false)
	_expect(guard.is_valid() and bool(guard.call()), "candidate normalized source digest and current imported validator sources pass the real source guard")
	return _failures.is_empty()

func _make_pair() -> Dictionary:
	var old_owner := _old_owner_script.new() as Node
	var new_owner := _new_owner_script.new() as Node
	_owners.append_array([old_owner, new_owner])
	var ids: Array[String] = ["player.fixture.zeta", "player.fixture.alpha", "player.fixture.delta", "player.fixture.beta"]
	var old_cores: Dictionary = {}
	var new_cores: Dictionary = {}
	for index in range(ids.size()):
		var actor := ids[index]
		var old_core := _old_dbg_script.new() as RefCounted
		var new_core := _new_dbg_script.new() as RefCounted
		var old_initialized := old_core.call("initialize", actor, 900626424 + index) as Dictionary
		var new_initialized := new_core.call("initialize", actor, 900626424 + index) as Dictionary
		_expect(bool(old_initialized.get("initialized", false)) and bool(new_initialized.get("initialized", false)), "independent detached cores initialize for " + actor)
		if not _install_detached_mixed_hand(old_core, actor) or not _install_detached_mixed_hand(new_core, actor):
			return {}
		_expect(new_core.get_script() == _new_dbg_script and old_core.get_script() != _new_dbg_script,
			"candidate owns actual Native DBG; old oracle retains its independent old full validator")
		old_cores[actor] = old_core
		new_cores[actor] = new_core
	old_owner.set("_player_ids", ids.duplicate())
	new_owner.set("_player_ids", ids.duplicate())
	old_owner.set("_dbg_by_player", old_cores)
	new_owner.set("_dbg_by_player", new_cores)
	var claims: Dictionary = {}
	for actor in ids:
		var projection := (old_cores[actor] as RefCounted).call("player_projection", actor) as Dictionary
		var hand := (projection.get("facts", {}) as Dictionary).get("hand", []) as Array
		var military := hand[1] as Dictionary
		var uid := int(old_owner.call("v076_military_unit_uid_for_card", str(military.get("instance_id", ""))))
		claims[uid] = {"submission_id": "submission.fixture." + actor}
	old_owner.set("_v076_production_military_submission_by_uid", claims.duplicate(true))
	new_owner.set("_v076_production_military_submission_by_uid", claims.duplicate(true))
	return {"old_owner": old_owner, "new_owner": new_owner, "ids": ids, "old_cores": old_cores, "new_cores": new_cores}

func _install_detached_mixed_hand(core: RefCounted, actor: String) -> bool:
	# Adapted from existing _install_military_card's legal definition and full Save
	# envelope. This synthetic fixture is never injected into an actual Main owner.
	var spec := core.call("standard_card_spec_for_active_profile", "life", MILITARY_TYPE, 1) as Dictionary
	_expect(not spec.is_empty(), "existing registry supplies the complete legal military definition")
	if spec.is_empty():
		return false
	var save := core.call("to_save_data") as Dictionary
	var state := (save.get("state", {}) as Dictionary).duplicate(true)
	var old_hand := state.get("hand", []) as Array
	var draw := (state.get("draw_pile", []) as Array).duplicate(true)
	var hand: Array = [old_hand[0].duplicate(true)]
	for index in range(1, old_hand.size()):
		draw.append(old_hand[index].duplicate(true))
	var sequence := int(state.get("next_instance_sequence", 0))
	for index in range(2):
		var instance_id := "dbg.%s.%06d" % [actor, sequence]
		var card := spec.duplicate(true)
		card["instance_id"] = instance_id
		card["card_instance_id"] = instance_id
		card["card_definition_id"] = str(spec.get("definition_id", ""))
		card["locked"] = index == 1
		hand.append(card)
		sequence += 1
	state["draw_pile"] = draw
	state["hand"] = hand
	state["next_instance_sequence"] = sequence
	_expect(bool(_old_dbg_script.call("_state_valid", state)), "original complete _state_valid accepts synthetic fixture before import")
	_expect(bool(_new_dbg_script.call("_state_valid", state)), "candidate complete _state_valid accepts the same fixture before import")
	save["state"] = state
	save["document_section"] = _old_dbg_script.call("_document_save_section", state)
	save["state_fingerprint"] = _old_dbg_script.call("_fingerprint", state)
	save["core_fingerprint"] = _old_dbg_script.call("_core_fingerprint", state)
	_expect(str(_old_dbg_script.call("validate_save_state", save)).is_empty(), "original complete Save validator accepts the sealed fixture")
	var result := core.call("apply_save_data", save) as Dictionary
	_expect(bool(result.get("applied", false)), "only detached core imports valid mixed military/non-military fixture")
	return bool(result.get("applied", false))

func _oracle_identity_rows(old_core: RefCounted, actor: String) -> Array:
	# Oracle reads the complete old player_projection, never raw authoritative hand.
	var projection := old_core.call("player_projection", actor) as Dictionary
	var expected: Array = []
	for projected_variant in (projection.get("facts", {}) as Dictionary).get("hand", []) as Array:
		var projected := projected_variant as Dictionary
		expected.append({"instance_id": str(projected.get("instance_id", "")), "card_type": str(projected.get("card_type", ""))})
	return expected

func _check_reads(pair: Dictionary, label: String) -> void:
	var before := _authority_bytes(pair)
	var owner_before := _owner_read_bytes(pair)
	for actor in pair.ids:
		var old_core: RefCounted = pair.old_cores[actor]
		var new_core: RefCounted = pair.new_cores[actor]
		var actual := new_core.call("authoritative_hand_identity_rows_v1", actor) as Array
		_expect(var_to_bytes(actual) == var_to_bytes(_oracle_identity_rows(old_core, actor)), label + ": getter equals complete old projection's consumed fields")
		for row_variant in actual:
			var row := row_variant as Dictionary
			_expect(row.size() == 2 and row.has("instance_id") and row.has("card_type") and row.instance_id is String and row.card_type is String,
				label + ": getter exposes exactly two String fields")
		_expect(var_to_bytes(old_core.call("player_projection", actor)) == var_to_bytes(new_core.call("player_projection", actor)),
			label + ": existing entire player_projection including both hashes stays byte-equal")
	for include_hidden in [true, false]:
		var expected := (pair.old_owner as Node).call("v076_military_roster_snapshot", include_hidden) as Array
		var actual := (pair.new_owner as Node).call("v076_military_roster_snapshot", include_hidden) as Array
		_expect(var_to_bytes(actual) == var_to_bytes(expected), label + ": entire old roster function matches all rows/order/owner/status for hidden=" + str(include_hidden))
	_expect(before == _authority_bytes(pair), label + ": getter/full projections/roster preserve every detached DBG authority byte")
	_expect(owner_before == _owner_read_bytes(pair), label + ": roster reads preserve both Owners player IDs and claims bytes")

func _check_privacy_and_output_isolation(pair: Dictionary) -> void:
	var before := _authority_bytes(pair)
	for actor in pair.ids:
		var old_core: RefCounted = pair.old_cores[actor]
		var new_core: RefCounted = pair.new_cores[actor]
		for wrong in ["", "player.fixture.other", str(actor) + ".wrong"]:
			_expect((old_core.call("player_projection", wrong) as Dictionary).is_empty() and (new_core.call("authoritative_hand_identity_rows_v1", wrong) as Array).is_empty(), "wrong viewer gets no owner-private rows")
		var rows := new_core.call("authoritative_hand_identity_rows_v1", actor) as Array
		var second := new_core.call("authoritative_hand_identity_rows_v1", actor) as Array
		_expect(not is_same(rows, second) and not is_same(rows[0], second[0]), "each getter call owns its Array and row dictionaries")
		(rows[0] as Dictionary)["instance_id"] = "dbg.fixture.output.changed"
		(rows[0] as Dictionary)["card_type"] = "changed"
		rows.append({"instance_id": "extra", "card_type": "extra"})
		_expect(var_to_bytes(new_core.call("authoritative_hand_identity_rows_v1", actor)) == var_to_bytes(_oracle_identity_rows(old_core, actor)), "caller mutation of returned rows does not reach current or later reads")
	_expect(before == _authority_bytes(pair), "privacy/output mutation checks preserve all authority bytes")
	var empty_core := _new_dbg_script.new() as RefCounted
	_expect((empty_core.call("authoritative_hand_identity_rows_v1", "player.fixture.uninitialized") as Array).is_empty(), "uninitialized native core refuses hand read")

func _check_duplicate_uids(pair: Dictionary) -> void:
	var original: Array[String] = pair.ids.duplicate()
	var repeated: Array[String] = original.duplicate()
	repeated.append(original[0])
	(pair.old_owner as Node).set("_player_ids", repeated.duplicate())
	(pair.new_owner as Node).set("_player_ids", repeated.duplicate())
	_check_reads(pair, "duplicate actor produces duplicate UID")
	var rows := (pair.new_owner as Node).call("v076_military_roster_snapshot", true) as Array
	_expect(rows.size() == 10, "fixture exercises two duplicate-UID rows alongside four owners")
	var duplicate_seen := false
	var dispatched_seen := false
	var available_seen := false
	for index in range(rows.size()):
		var row := rows[index] as Dictionary
		dispatched_seen = dispatched_seen or row.get("status") == "dispatched"
		available_seen = available_seen or row.get("status") == "available"
		if index > 0:
			var previous := rows[index - 1] as Dictionary
			_expect(int(previous.uid) <= int(row.uid), "original UID sort order remains non-decreasing")
			duplicate_seen = duplicate_seen or int(previous.uid) == int(row.uid)
	_expect(duplicate_seen and dispatched_seen and available_seen, "actual sorted duplicate UID and both status branches are covered")
	(pair.old_owner as Node).set("_player_ids", original.duplicate())
	(pair.new_owner as Node).set("_player_ids", original.duplicate())

func _check_same_revision_and_malformed(pair: Dictionary) -> void:
	var actor: String = pair.ids[0]
	var old_core: RefCounted = pair.old_cores[actor]
	var new_core: RefCounted = pair.new_cores[actor]
	var clean := (old_core.get("_state") as Dictionary).duplicate(true)
	var revision := int(clean.revision)
	for core in [old_core, new_core]:
		core.call("player_projection", actor)
		(core.get("_state") as Dictionary).get("hand").reverse()
	_expect(int((new_core.get("_state") as Dictionary).revision) == revision, "in-place hand reorder does not bump fixture revision")
	_check_reads(pair, "valid same-revision alias mutation")
	for variant_index in range(5):
		for core in [old_core, new_core]:
			core.set("_state", clean.duplicate(true))
			core.call("player_projection", actor)
			var state := core.get("_state") as Dictionary
			match variant_index:
				0:
					# Corruption is outside hand: getter must still validate whole state.
					var card := (state.draw_pile as Array)[0] as Dictionary
					card["primary_asset_cost"] = int(card.primary_asset_cost) + 99
				1:
					state["hand"] = "malformed"
				2:
					(state.hand as Array)[0] = 17
				3:
					state["extra_untrusted_state_field"] = true
				4:
					var malformed: Array = [{"instance_id": "dbg.fixture.invalid.1", "card_type": MILITARY_TYPE}]
					malformed.make_read_only()
					state["hand"] = malformed
		_expect(not bool(_old_dbg_script.call("_state_valid", old_core.get("_state"))), "original full validator rejects same-revision malformed variant " + str(variant_index))
		_expect(not bool(_new_dbg_script.call("_state_valid", new_core.get("_state"))), "candidate full validator rejects same malformed variant " + str(variant_index))
		_expect((old_core.call("player_projection", actor) as Dictionary).is_empty() and (new_core.call("authoritative_hand_identity_rows_v1", actor) as Array).is_empty(), "whole-state corruption cannot disclose hand via getter")
		_check_reads(pair, "same-revision rejection " + str(variant_index))
	old_core.set("_state", clean.duplicate(true))
	new_core.set("_state", clean.duplicate(true))
	_check_reads(pair, "fresh valid state restored after rejected alias mutations")

func _check_metadata(pair: Dictionary) -> void:
	var actor: String = pair.ids[1]
	var old_core: RefCounted = pair.old_cores[actor]
	var new_core: RefCounted = pair.new_cores[actor]
	var clean := (old_core.get("_state") as Dictionary).duplicate(true)
	for variant_index in range(4):
		for core in [old_core, new_core]:
			var state := clean.duplicate(true)
			match variant_index:
				0:
					for card_variant in state.hand:
						(card_variant as Dictionary).make_read_only()
					(state.hand as Array).make_read_only()
					state.make_read_only()
				1:
					var typed_hand: Array[Dictionary] = []
					for card_variant in state.hand:
						var typed_card: Dictionary[String, Variant] = {}
						typed_card.assign(card_variant as Dictionary)
						typed_hand.append(typed_card)
					state["hand"] = typed_hand
				2:
					# Empty Object-typed metadata is accepted by the original pure-data
					# validator but deliberately ineligible for ready/receipt memo bytes.
					var empty_object_metadata: Array[Object] = []
					state["commodity_inventory"] = empty_object_metadata
				3:
					var card := (state.hand as Array)[1] as Dictionary
					card["instance_id"] = StringName(str(card.instance_id))
					card["card_instance_id"] = card.instance_id
			core.set("_state", state)
		_expect(bool(_old_dbg_script.call("_state_valid", old_core.get("_state"))), "original full validator accepts valid metadata variant " + str(variant_index))
		_expect(bool(_new_dbg_script.call("_state_valid", new_core.get("_state"))), "candidate full validator accepts identical metadata variant " + str(variant_index))
		if variant_index == 2 or variant_index == 3:
			_expect(not bool(_new_dbg_script.call("_native_receipt_memo_metadata_eligible", new_core.get("_state"))), "unsupported metadata uses original validator fallback, never a trusted ready flag")
		_check_reads(pair, "read-only/typed/StringName metadata " + str(variant_index))
	old_core.set("_state", clean.duplicate(true))
	new_core.set("_state", clean.duplicate(true))

func _check_fallback(filename: String, derived: bool) -> void:
	var fixture_script := load(_fixture_dir.path_join(filename)) as Script
	_expect(fixture_script != null, "fallback fixture loads: " + filename)
	if fixture_script == null:
		return
	var old_owner := _old_owner_script.new() as Node
	var new_owner := _new_owner_script.new() as Node
	_owners.append_array([old_owner, new_owner])
	var old_core := fixture_script.new() as RefCounted
	var new_core := fixture_script.new() as RefCounted
	var actor := "player.fixture.unknown"
	if derived:
		actor = "player.fixture.derived"
		old_core.call("initialize", actor, 900626424)
		new_core.call("initialize", actor, 900626424)
		_expect(_install_detached_mixed_hand(old_core, actor) and _install_detached_mixed_hand(new_core, actor), "derived authorities use independently valid detached states")
	var ids: Array[String] = [actor, "player.fixture.missing", "player.fixture.null"]
	old_owner.set("_player_ids", ids.duplicate())
	new_owner.set("_player_ids", ids.duplicate())
	old_owner.set("_dbg_by_player", {actor: old_core, "player.fixture.null": null})
	new_owner.set("_dbg_by_player", {actor: new_core, "player.fixture.null": null})
	old_core.set("projection_calls", 0)
	new_core.set("projection_calls", 0)
	var expected := old_owner.call("v076_military_roster_snapshot", true) as Array
	var actual := new_owner.call("v076_military_roster_snapshot", true) as Array
	_expect(var_to_bytes(actual) == var_to_bytes(expected) and not actual.is_empty(), "unknown/derived projection override and absent/null owners retain old whole roster fallback: " + filename)
	_expect(int(old_core.get("projection_calls")) == 1 and int(new_core.get("projection_calls")) == 1 and int(old_core.get("identity_calls")) == 0 and int(new_core.get("identity_calls")) == 0,
		"unknown/derived getter traps are never called; original projection override is called once")

func _check_worker_fallback(pair: Dictionary) -> void:
	var before := _authority_bytes(pair)
	var owner_before := _owner_read_bytes(pair)
	var worker := Thread.new()
	var error := worker.start(_worker_read.bind(pair))
	_expect(error == OK, "detached off-main-thread read worker starts")
	if error != OK:
		return
	var result := worker.wait_to_finish() as Dictionary
	_expect(bool(result.get("off_main_thread", false)) and bool(result.get("roster_equal", false)) and bool(result.get("getter_equal", false)), "off-main-thread roster retains old full-projection path and getter retains complete validation")
	_expect(before == _authority_bytes(pair), "worker fallback does not alter detached DBG authorities")
	_expect(owner_before == _owner_read_bytes(pair), "worker roster fallback preserves both Owners player IDs and claims bytes")

func _worker_read(pair: Dictionary) -> Dictionary:
	var expected := (pair.old_owner as Node).call("v076_military_roster_snapshot", true) as Array
	var actual := (pair.new_owner as Node).call("v076_military_roster_snapshot", true) as Array
	var equal := true
	for actor in pair.ids:
		equal = equal and var_to_bytes((pair.new_cores[actor] as RefCounted).call("authoritative_hand_identity_rows_v1", actor)) == var_to_bytes(_oracle_identity_rows(pair.old_cores[actor], actor))
	return {"off_main_thread": not Thread.is_main_thread(), "roster_equal": var_to_bytes(actual) == var_to_bytes(expected), "getter_equal": equal}

func _check_withdrawal_and_checkpoint() -> void:
	var pair := _make_pair()
	if pair.is_empty():
		return
	var rows := (pair.old_owner as Node).call("v076_military_roster_snapshot", true) as Array
	var selected_index := -1
	for index in range(rows.size()):
		if (rows[index] as Dictionary).get("status") == "dispatched":
			selected_index = index
			break
	_expect(selected_index >= 0, "withdrawal fixture has an unlocked, dispatched native card")
	if selected_index < 0:
		return
	var row := rows[selected_index] as Dictionary
	var actor := str(row.actor_id)
	var old_core: RefCounted = pair.old_cores[actor]
	var new_core: RefCounted = pair.new_cores[actor]
	var before := _authority_bytes(pair)
	var old_checkpoint := old_core.call("capture_checkpoint") as Dictionary
	var new_checkpoint := new_core.call("capture_checkpoint") as Dictionary
	_expect(var_to_bytes(old_checkpoint) == var_to_bytes(new_checkpoint), "real current checkpoint capture matches complete baseline bytes")
	var request_id := "intent.v076.military.withdraw.%s" % str(row.card_instance_id)
	var args := {"instance_id": str(row.card_instance_id)}
	var claims_before := ((pair.old_owner as Node).get("_v076_production_military_submission_by_uid") as Dictionary).duplicate(true)
	var action: String = _new_dbg_script.get_script_constant_map().get("ACTION_PLAY_CARD")
	var old_intent := old_core.call("create_intent", request_id, actor, action, args) as Dictionary
	var new_intent := new_core.call("create_intent", request_id, actor, action, args) as Dictionary
	_expect(var_to_bytes(old_intent) == var_to_bytes(new_intent), "actual native withdrawal intent and all source/fingerprint fields match bytes")
	_expect(before == _authority_bytes(pair), "checkpoint capture and intent creation leave all authority bytes unchanged")
	var old_removed := bool((pair.old_owner as Node).call("v076_remove_military_unit", selected_index, "fixture"))
	var new_removed := bool((pair.new_owner as Node).call("v076_remove_military_unit", selected_index, "fixture"))
	_expect(old_removed and new_removed, "both entire Owner implementations withdraw through native create_intent/apply_intent")
	var expected_claims := claims_before.duplicate(true)
	expected_claims.erase(int(row.uid))
	var old_claims := (pair.old_owner as Node).get("_v076_production_military_submission_by_uid") as Dictionary
	var new_claims := (pair.new_owner as Node).get("_v076_production_military_submission_by_uid") as Dictionary
	_expect(var_to_bytes(old_claims) == var_to_bytes(new_claims) and var_to_bytes(new_claims) == var_to_bytes(expected_claims), "withdrawal removes exactly the target UID claim and preserves complete matching claims bytes")
	var old_state := old_core.get("_state") as Dictionary
	var new_state := new_core.get("_state") as Dictionary
	var old_receipt := (old_state.receipt_journal as Dictionary).get(request_id, {}) as Dictionary
	var new_receipt := (new_state.receipt_journal as Dictionary).get(request_id, {}) as Dictionary
	_expect(not old_receipt.is_empty() and var_to_bytes(old_receipt) == var_to_bytes(new_receipt), "complete native withdrawal receipt bytes match; no receipt wrapper/sanitization")
	_expect(var_to_bytes(old_state) == var_to_bytes(new_state) and bool(_old_dbg_script.call("_state_valid", old_state)) and bool(_new_dbg_script.call("_state_valid", new_state)), "withdrawal final authority bytes and full invariants match")
	for other in pair.ids:
		if other != actor:
			_expect(before["old:" + other] == var_to_bytes((pair.old_cores[other] as RefCounted).get("_state")) and before["new:" + other] == var_to_bytes((pair.new_cores[other] as RefCounted).get("_state")), "withdrawal does not alter another player's authority")
	_check_reads(pair, "post-withdraw roster and lookup")
	_expect(int((pair.old_owner as Node).call("v076_military_unit_index_by_uid", int(row.uid))) == -1 and int((pair.new_owner as Node).call("v076_military_unit_index_by_uid", int(row.uid))) == -1, "withdrawn UID lookup stays absent on both full owners")
	var old_rollback := old_core.call("rollback_to_checkpoint", old_checkpoint) as Dictionary
	var new_rollback := new_core.call("rollback_to_checkpoint", new_checkpoint) as Dictionary
	_expect(bool(old_rollback.get("rolled_back", false)) and var_to_bytes(old_rollback) == var_to_bytes(new_rollback), "actual current checkpoint rollback raw result matches baseline bytes")
	_expect(before == _authority_bytes(pair), "checkpoint rollback restores exact pre-withdraw authority bytes")
	var current := _authority_bytes(pair)
	for kind in ["checkpoint", "save"]:
		var old_payload := old_checkpoint.duplicate(true) if kind == "checkpoint" else old_core.call("to_save_data") as Dictionary
		var new_payload := new_checkpoint.duplicate(true) if kind == "checkpoint" else new_core.call("to_save_data") as Dictionary
		old_payload["state_version"] = int(old_payload.state_version) - 1
		new_payload["state_version"] = int(new_payload.state_version) - 1
		var old_result := old_core.call("rollback_to_checkpoint", old_payload) as Dictionary if kind == "checkpoint" else old_core.call("apply_save_data", old_payload) as Dictionary
		var new_result := new_core.call("rollback_to_checkpoint", new_payload) as Dictionary if kind == "checkpoint" else new_core.call("apply_save_data", new_payload) as Dictionary
		_expect(var_to_bytes(old_result) == var_to_bytes(new_result) and not bool(old_result.get("rolled_back", old_result.get("applied", true))), "older outer STATE_VERSION retains the original " + kind + " schema rejection")
	_expect(current == _authority_bytes(pair), "old-version checkpoint/Save rejections preserve exact current authority bytes")
	for invalid_index in [-1, rows.size() + 10]:
		_expect(not bool((pair.old_owner as Node).call("v076_remove_military_unit", invalid_index, "fixture")) and not bool((pair.new_owner as Node).call("v076_remove_military_unit", invalid_index, "fixture")), "out-of-range withdrawal preserves original false result")
	_expect(current == _authority_bytes(pair), "invalid withdrawal indexes leave all authorities unchanged")

func _owner_read_bytes(pair: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for side in ["old", "new"]:
		var owner: Node = pair[side + "_owner"]
		result[side] = var_to_bytes({
			"player_ids": owner.get("_player_ids"),
			"claims": owner.get("_v076_production_military_submission_by_uid"),
		})
	return result

func _authority_bytes(pair: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for actor in pair.ids:
		result["old:" + actor] = var_to_bytes((pair.old_cores[actor] as RefCounted).get("_state"))
		result["new:" + actor] = var_to_bytes((pair.new_cores[actor] as RefCounted).get("_state"))
	return result

func _sha256_file(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "missing"
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(FileAccess.get_file_as_bytes(path))
	return context.finish().hex_encode().to_upper()

func _restore_class_sha(filename: String, class_name_value: String) -> String:
	var path := _fixture_dir.path_join(filename)
	if not FileAccess.file_exists(path):
		return "missing"
	var source := FileAccess.get_file_as_string(path)
	var newline := "\r\n" if source.contains("\r\n") else "\n"
	var insert_at := source.find(newline) + newline.length()
	if insert_at < newline.length():
		return "malformed"
	return source.insert(insert_at, "class_name " + class_name_value + newline).sha256_text().to_upper()

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error("MILITARY_HAND_PAIR_FAIL|" + message)

func _finish() -> void:
	for owner in _owners:
		if is_instance_valid(owner):
			owner.free()
	_owners.clear()
	print("MILITARY_HAND_PAIR_SUMMARY|" + JSON.stringify({"checks": _checks, "failures": _failures.size(), "fixture": "synthetic-detached-not-natural", "candidate_dbg_sha256": CANDIDATE_DBG_SHA, "candidate_owner_sha256": CANDIDATE_OWNER_SHA}))
	quit(0 if _failures.is_empty() else 1)
