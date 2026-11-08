extends SceneTree

# Local DBG component regression only, not Main or a real Track purchase.
# Registered mirror-hunter acquisition, allocated card IDs, play, reshuffle and
# refill receipts are actual DBG API results. Presentation/proof envelopes are
# explicitly signed test fixtures derived from actual owner-private DTOs.
# Never modify, rebuild or re-sign a native DBG receipt or authority state.
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const CardRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const DrawEvidence := preload("res://scripts/v076/chapter/v076_military_chapter_objective.gd")
const Fifth := preload("res://scripts/v076/chapter/v076_integrated_chapter_objective.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const LOCAL_ID := "player.fifth.real.draw.fixture"
const MATCH_ID := "match.fifth.real.draw.fixture"
const DEFINITION_ID := "monster.mirror_hunter.technology.rank_1"

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var fixture := _real_dbg_draw_fixture()
	if fixture.is_empty():
		_finish()
		return
	var native := fixture.get("native") as Dictionary
	var presentation := fixture.get("presentation") as Dictionary
	var target_id := str(fixture.get("target_id"))
	var native_before := var_to_bytes(native)
	_expect(native.get("changed_instance_ids") == [], "actual native complete_batch has empty changed_instance_ids after a real refill")
	_expect(DbgCore.validate_receipt(native).is_empty(), "actual untouched native refill receipt validates")
	_expect(DrawEvidence._draw_inputs_valid(presentation, native, MATCH_ID, LOCAL_ID), "existing military draw-input validator accepts actual empty-changed native refill")
	var proof := _draw_proof(presentation, native, target_id)
	_expect(Fifth._monster_draw_proof_valid(proof, MATCH_ID, LOCAL_ID), "fifth accepts unique real ordinary rank1 mirror-hunter DTO row with native changed IDs empty")
	var rows := presentation.get("drawn_card_projections") as Array
	var matching_row: Dictionary = {}
	var other_index := -1
	for index in range(rows.size()):
		var row := rows[index] as Dictionary
		if row.get("instance_id") == target_id:
			matching_row = row
		else:
			other_index = index
	_expect(not matching_row.is_empty() and other_index >= 0, "native refill contains target plus another actually allocated card")
	if matching_row.is_empty() or other_index < 0:
		_finish()
		return
	# Keep the genuine row count at the hand limit, so the generic validator is
	# valid and fifth must reject specifically because its matching row repeats.
	var duplicate := presentation.duplicate(true)
	(duplicate.get("drawn_card_projections") as Array)[other_index] = matching_row.duplicate(true)
	_seal_fixture(duplicate, "receipt_fingerprint")
	_expect(DrawEvidence._draw_inputs_valid(duplicate, native, MATCH_ID, LOCAL_ID), "duplicate-row counterexample still passes generic native receipt/presentation joining")
	_expect(not Fifth._monster_draw_proof_valid(_draw_proof(duplicate, native, target_id), MATCH_ID, LOCAL_ID), "fifth rejects two matching DTO rows even with a sealed fixture envelope")
	var actual_other_id := str((rows[other_index] as Dictionary).get("instance_id"))
	_expect(not Fifth._monster_draw_proof_valid(_draw_proof(presentation, native, actual_other_id), MATCH_ID, LOCAL_ID), "fifth rejects another real drawn card paired with the mirror-hunter definition")
	var wrong_fingerprint := presentation.duplicate(true)
	wrong_fingerprint["source_receipt_fingerprint"] = "0".repeat(64)
	wrong_fingerprint["source_authority_receipt_fingerprint"] = "0".repeat(64)
	_seal_fixture(wrong_fingerprint, "receipt_fingerprint")
	_expect(not DrawEvidence._draw_inputs_valid(wrong_fingerprint, native, MATCH_ID, LOCAL_ID), "generic draw validator rejects a fixture referencing the wrong native fingerprint")
	_expect(not Fifth._monster_draw_proof_valid(_draw_proof(wrong_fingerprint, native, target_id), MATCH_ID, LOCAL_ID), "fifth rejects wrong native fingerprint despite a sealed fixture presentation")
	var wrong_owner := presentation.duplicate(true)
	wrong_owner["owner_player_id"] = "player.fifth.real.draw.rival"
	_seal_fixture(wrong_owner, "receipt_fingerprint")
	_expect(not DrawEvidence._draw_inputs_valid(wrong_owner, native, MATCH_ID, LOCAL_ID), "generic draw validator rejects a different presentation owner")
	_expect(not Fifth._monster_draw_proof_valid(_draw_proof(wrong_owner, native, target_id), MATCH_ID, LOCAL_ID), "fifth rejects another owner's signed fixture presentation")
	_expect(var_to_bytes(native) == native_before, "all proof validations and counterexamples leave the actual native receipt untouched")
	_finish()


func _real_dbg_draw_fixture() -> Dictionary:
	var dbg := DbgCore.new()
	var initialized := dbg.initialize(LOCAL_ID, 75075123)
	_expect(initialized.get("initialized") == true, "real DBG initializes its own native starter deck")
	if initialized.get("initialized") != true:
		return {}
	var definition := CardRegistry.definition(DEFINITION_ID)
	_expect(definition.get("origin_class") == "standard" and definition.get("level") == 1 and definition.get("primary_color") == "technology", "fixture uses the registered ordinary rank1 technology mirror hunter")
	var purchase := dbg.apply_intent(dbg.create_authority_intent(
		"request.fixture.fifth.real.draw.purchase",
		DbgCore.ACTION_ACCEPT_PURCHASE,
		{"purchase_receipt_id": "receipt.fixture.fifth.real.draw.purchase", "card_spec": definition}
	))
	var target_id := str(purchase.get("created_instance_id", ""))
	_expect(purchase.get("success") == true and purchase.get("destination_zone") == "discard" and not target_id.is_empty(), "real registered-card acquisition API allocates the mirror hunter into personal discard")
	_expect(DbgCore.validate_receipt(purchase).is_empty(), "actual acquisition receipt validates without fixture re-signing")
	if purchase.get("success") != true or target_id.is_empty():
		return {}
	var acquired_facts := (dbg.player_projection(LOCAL_ID).get("facts", {}) as Dictionary).duplicate(true)
	_expect(_contains_card(acquired_facts.get("discard", []) as Array, target_id, DEFINITION_ID), "actual local discard DTO contains the API-allocated ordinary card")
	_expect(not _contains_card(acquired_facts.get("hand", []) as Array, target_id, DEFINITION_ID), "native acquisition does not put the card directly in hand")
	_expect(dbg.player_projection("player.fifth.real.draw.rival").is_empty(), "native DBG refuses a rival's private DTO read")
	var reshuffles := 0
	for batch_index in range(1, 13):
		var hand := ((dbg.player_projection(LOCAL_ID).get("facts", {}) as Dictionary).get("hand", []) as Array).duplicate(true)
		for card_index in range(hand.size()):
			var card := hand[card_index] as Dictionary
			var played := dbg.apply_intent(dbg.create_intent(
				"request.fixture.fifth.real.draw.play.%02d.%02d" % [batch_index, card_index],
				LOCAL_ID,
				DbgCore.ACTION_PLAY_CARD,
				{"instance_id": str(card.get("instance_id", ""))},
				"player_explicit"
			))
			_expect(played.get("success") == true, "batch %d plays actual hand card %d via native API" % [batch_index, card_index])
			if played.get("success") != true:
				return {}
		var before_projection := dbg.player_projection(LOCAL_ID)
		var before_facts := (before_projection.get("facts", {}) as Dictionary).duplicate(true)
		var native := dbg.apply_intent(dbg.create_authority_intent(
			"request.fixture.fifth.real.draw.complete.%02d" % batch_index,
			DbgCore.ACTION_COMPLETE_BATCH,
			{}
		))
		var after_projection := dbg.player_projection(LOCAL_ID)
		var after_facts := (after_projection.get("facts", {}) as Dictionary).duplicate(true)
		_expect(native.get("success") == true and DbgCore.validate_receipt(native).is_empty(), "batch %d actually completes and refills through native DBG" % batch_index)
		if native.get("success") != true:
			return {}
		_expect(native.get("source_core_fingerprint") == before_projection.get("core_fingerprint") and native.get("result_core_fingerprint") == after_projection.get("core_fingerprint"), "batch %d native receipt binds actual before/after local projections" % batch_index)
		var drawn_rows := _new_hand_rows(before_facts, after_facts)
		_expect(drawn_rows.size() == int(native.get("refill_count", -1)), "batch %d real local hand difference equals native refill_count" % batch_index)
		_expect(native.get("changed_instance_ids") == [], "batch %d native refill contract reports no changed instance IDs" % batch_index)
		reshuffles += int(native.get("reshuffle_count", 0))
		if _contains_card(drawn_rows, target_id, DEFINITION_ID):
			_expect(reshuffles > 0, "API-acquired discard card reaches hand after an actual native reshuffle")
			var presentation := _draw_presentation(native, drawn_rows, batch_index)
			return {"native": native, "presentation": presentation, "target_id": target_id}
		var maintenance := dbg.apply_intent(dbg.create_intent(
			"request.fixture.fifth.real.draw.end.%02d" % batch_index,
			LOCAL_ID,
			DbgCore.ACTION_END_MAINTENANCE,
			{},
			"player_explicit"
		))
		_expect(maintenance.get("success") == true, "batch %d closes local unbound maintenance via native player API" % batch_index)
		if maintenance.get("success") != true:
			return {}
	_expect(false, "registered mirror hunter must return through native refill within twelve local batches")
	return {}


func _new_hand_rows(before_facts: Dictionary, after_facts: Dictionary) -> Array:
	var previous_ids := {}
	for row_variant in before_facts.get("hand", []) as Array:
		previous_ids[str((row_variant as Dictionary).get("instance_id", ""))] = true
	var drawn: Array = []
	for row_variant in after_facts.get("hand", []) as Array:
		var row := row_variant as Dictionary
		if not previous_ids.has(str(row.get("instance_id", ""))):
			drawn.append(row.duplicate(true))
	return drawn


func _contains_card(rows: Array, card_id: String, definition_id: String) -> bool:
	for row_variant in rows:
		var row := row_variant as Dictionary
		if row.get("instance_id") == card_id and row.get("definition_id") == definition_id:
			return true
	return false


func _draw_presentation(native: Dictionary, drawn_rows: Array, batch_index: int) -> Dictionary:
	var presentation := {
		"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1",
		"accepted": true, "event_kind": "CARD_DRAW", "receipt_scope": "owner_private",
		"privacy_class": "CURRENT_PLAYER", "current_player_authorized": true, "owner_player_id": LOCAL_ID,
		"source_zone": "draw_pile", "target_zone": "hand", "batch_id": "batch.%s.%04d" % [MATCH_ID, batch_index],
		"source_authority_receipt_id": native.get("request_id"),
		"source_receipt_fingerprint": native.get("receipt_fingerprint"),
		"source_authority_receipt_fingerprint": native.get("receipt_fingerprint"),
		"refill_count": native.get("refill_count"), "projection_card_count": drawn_rows.size(),
		"drawn_card_projections": drawn_rows.duplicate(true),
		"fixture_route": "local_dbg_component_api_and_owner_dto_difference_not_Main",
	}
	_seal_fixture(presentation, "receipt_fingerprint")
	return presentation


func _draw_proof(presentation: Dictionary, native: Dictionary, card_id: String) -> Dictionary:
	var proof := {
		"schema": Fifth.DRAW_SCHEMA, "card_instance_id": card_id, "card_definition_id": DEFINITION_ID,
		"drawn_batch_id": presentation.get("batch_id"), "presentation_receipt": presentation.duplicate(true),
		"native_dbg_receipt": native.duplicate(true),
	}
	_seal_fixture(proof, "proof_fingerprint")
	return proof


func _seal_fixture(value: Dictionary, field: String) -> void:
	# Only signed presentation/proof fixture envelopes call this helper.
	value.erase(field)
	value[field] = Identity.canonical_sha256(value)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	for failure in _failures:
		printerr(failure)
	print("V076ChapterFiveRealDbgDraw %s checks=%d failures=%d native_dbg_inputs=actual_api_receipts presentation_inputs=signed_fixture_from_actual_local_dto natural_gameplay=false Main_route=false" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
