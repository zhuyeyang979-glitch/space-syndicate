extends SceneTree

const SurfaceScene := preload(
	"res://scenes/ui/v076/V076DeckLifecyclePresentation.tscn"
)
const DirectorScript := preload(
	"res://scripts/presentation/v076_presentation_animation_director.gd"
)
const PublicCardProjection := preload(
	"res://scripts/presentation/v075_card_codex_projection.gd"
)
const Definitions := preload(
	"res://scripts/v075/cards/v075_card_definition_registry.gd"
)

var _checks := 0
var _failures: Array[String] = []
var _finished_receipt_ids: Array[String] = []
var _director: Node


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var surface := SurfaceScene.instantiate() as Control
	_expect(surface != null, "deck lifecycle presentation scene instantiates")
	if surface == null:
		_finish()
		return
	surface.position = Vector2(320.0, 620.0)
	surface.size = Vector2(460.0, 38.0)
	root.add_child(surface)
	_director = DirectorScript.new()
	_director.name = "DeckTestPresentationAnimationDirector"
	root.add_child(_director)
	surface.animation_finished.connect(_on_animation_finished)
	await process_frame
	await process_frame
	surface.call("set_motion_policy", false, true)
	var snapshot := {
		"personal_dbg": {
			"facts": {
				"revision": 7,
				"draw_pile_count": 4,
				"discard_count": 1,
				"hand_count": 4,
				"hand": [_card("dbg.local.1")],
				"discard": [_card("dbg.local.discard")],
			}
		}
	}
	surface.call("apply_private_projection", snapshot)
	var initial := surface.call("debug_snapshot") as Dictionary
	_expect(bool(initial.get("draw_pile_visible", false)), "draw pile is a visible production object")
	_expect(bool(initial.get("discard_pile_visible", false)), "discard pile is a visible production object")
	_expect(int(initial.get("draw_pile_count", -1)) == 4, "draw pile count consumes private projection")
	_expect(int(initial.get("discard_count", -1)) == 1, "discard pile count consumes private projection")

	var acquisition := {
		"accepted": true,
		"schema": "V075ApplicationReceiptV1",
		"intent_id": "intent.deck.acquire.1",
		"intent_kind": "track.acquire",
		"destination_zone": "discard",
		"card_kind": "normal_card",
	}
	var acquired := surface.call(
		"consume_acquisition_receipt",
		acquisition,
		_card("dbg.local.new"),
		Rect2(Vector2(120.0, 100.0), Vector2(150.0, 111.0)),
		Rect2()
	) as Dictionary
	_expect(bool(acquired.get("accepted", false)), "accepted purchase queues CARD_ACQUIRE")
	_expect(str(acquired.get("target_zone", "")) == "discard", "purchase animation targets authoritative discard zone")
	await process_frame
	await process_frame
	var after_acquire := surface.call("debug_snapshot") as Dictionary
	_expect(int(after_acquire.get("acquire_animation_count", 0)) == 1, "purchase receipt animates exactly once")
	_expect(int(after_acquire.get("target_zone_parity_count", 0)) == 1, "purchase target Rect matches authority zone")
	var feedback := surface.find_child("RecentDeckEvent", true, false) as Label
	var chinese := TranslationServer.get_locale().get_slice("_", 0) == "zh"
	var expected_factory := "购入 工业·工厂 I → 弃牌堆" if chinese else "Bought Industry Factory I → Discard"
	_expect(feedback != null and feedback.text == expected_factory,
		"purchased definition identity renders its current public name and destination")
	var definition_ids := Definitions.all_definition_ids()
	var max_feedback_width := 0.0
	var projected_count := 0
	var widest := -1.0
	var widest_id := ""
	var widest_name := ""
	if feedback != null:
		print("V076_DECK_ZONES_FIXTURE|area=deck-test|locale=%s|visible=%s|detail=%s" % [
			TranslationServer.get_locale(), feedback.text, expected_factory])
		var font := feedback.get_theme_font("font")
		var font_size := feedback.get_theme_font_size("font_size")
		for definition_id in definition_ids:
			var public_card := PublicCardProjection.project(definition_id)
			if not bool(public_card.get("valid", false)):
				continue
			projected_count += 1
			var card_name := feedback.tr("%s·%s %s", &"deck_zones") % [
				feedback.tr(str(public_card.get("industry_label", "")), &"public_action_feed"),
				feedback.tr(str(public_card.get("family_name", ""))), str(public_card.get("rank_label", ""))]
			var message := ("购入 %s → 弃牌堆" if chinese else "Bought %s → Discard") % card_name
			var full_width := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var shown := message if full_width <= feedback.size.x else card_name
			max_feedback_width = maxf(max_feedback_width, font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
			if full_width > widest:
				widest = full_width
				widest_id = definition_id
				widest_name = card_name
		_expect(max_feedback_width <= feedback.size.x,
			"every current standard and starter card name fits the visible feedback row")
	_expect(projected_count == definition_ids.size() and not definition_ids.is_empty(),
		"feedback width audit covers every current stable definition")
	var replay := surface.call(
		"consume_acquisition_receipt",
		acquisition,
		_card("dbg.local.new"),
		Rect2(Vector2(120.0, 100.0), Vector2(150.0, 111.0)),
		Rect2()
	) as Dictionary
	_expect(bool(replay.get("replayed", false)), "duplicate acquisition receipt is suppressed")

	var shuffle := _deck_receipt("deck.shuffle.1", "DECK_SHUFFLE")
	shuffle["reshuffle_count"] = 1
	_expect(bool((surface.call("consume_deck_lifecycle_receipt", shuffle) as Dictionary).get("accepted", false)), "authority shuffle receipt queues DECK_SHUFFLE")
	var draw := _deck_receipt("deck.draw.1", "CARD_DRAW")
	draw["drawn_card_projections"] = [_card("dbg.local.drawn")]
	draw["drawn_card_count"] = 1
	draw["hand_target_global_rect"] = Rect2(Vector2(680.0, 600.0), Vector2(260.0, 100.0))
	draw["cue_id"] = "CARD_DRAW"
	var queued_draw := _director.call(
		"enqueue_receipt",
		draw.duplicate(true),
		{"current_player_authorized": true}
	) as Dictionary
	_expect(str(queued_draw.get("cue_id", "")) == "CARD_DRAW", "Director queues the parent CARD_DRAW receipt")
	_expect(bool((surface.call("consume_deck_lifecycle_receipt", draw) as Dictionary).get("accepted", false)), "authority draw receipt queues CARD_DRAW")
	var discard := _deck_receipt("deck.discard.1", "CARD_DISCARD")
	discard["card_projection"] = _card("dbg.local.played")
	discard["source_global_rect"] = Rect2(Vector2(600.0, 280.0), Vector2(120.0, 170.0))
	_expect(bool((surface.call("consume_deck_lifecycle_receipt", discard) as Dictionary).get("accepted", false)), "owner-private play receipt queues CARD_DISCARD")
	await process_frame
	await process_frame
	var terminal := surface.call("debug_snapshot") as Dictionary
	_expect(int(terminal.get("shuffle_animation_count", 0)) == 1, "shuffle receipt animation is exact-once")
	_expect(int(terminal.get("draw_animation_count", 0)) == 1, "draw animation covers the drawn card")
	_expect(int(terminal.get("enter_hand_animation_count", 0)) == 1, "draw chains into the hand anchor")
	_expect(int(terminal.get("discard_animation_count", 0)) == 1, "public play chains into discard")
	_expect((terminal.get("evidence", []) as Array).size() >= 4, "start/mid/end Rect evidence is retained")
	_expect(int(terminal.get("receipt_collision_count", -1)) == 0, "receipt identities have no collision")
	_expect(int(terminal.get("animation_gameplay_mutation_count", -1)) == 0, "animation never mutates gameplay")
	_expect(int(terminal.get("animation_rng_draw_delta", -1)) == 0, "animation draws no RNG")
	_expect(int(terminal.get("animation_authority_sequence_delta", -1)) == 0, "animation advances no authority sequence")
	_expect(int(terminal.get("animation_deck_order_mutation_count", -1)) == 0, "animation never changes deck order")
	_expect(int(terminal.get("animation_card_zone_mutation_count", -1)) == 0, "animation never changes card zones")
	_expect(_finished_receipt_ids.count("deck.draw.1") == 1, "draw batch emits the parent receipt exactly once")
	_expect(not _finished_receipt_ids.has("deck.draw.1.00"), "draw child receipt never escapes as a Director completion identity")
	_expect(int(terminal.get("draw_child_finish_count", 0)) == 1 and int(terminal.get("draw_batch_finish_count", 0)) == 1, "draw child completion aggregates into one finished batch")
	_expect(int(terminal.get("active_draw_batch_count", -1)) == 0 and int(terminal.get("active_draw_child_count", -1)) == 0, "draw aggregation ledgers drain")
	var director_terminal := _director.call("animation_debug_snapshot") as Dictionary
	_expect(int(director_terminal.get("queued_cue_count", -1)) == 0 and int(director_terminal.get("finished_cue_count", -1)) == 1, "parent draw completion drains the unique Director queue")
	_expect(not bool(terminal.get("instant_test_mode_production_ui_reachable", true)), "instant mode is not production UI reachable")

	surface.call("reset_for_new_game")
	var unnamed := _card("dbg.local.unnamed")
	unnamed.erase("name")
	var unnamed_acquisition := acquisition.duplicate(true)
	unnamed_acquisition["intent_id"] = "intent.deck.acquire.unnamed"
	_expect(bool((surface.call(
		"consume_acquisition_receipt",
		unnamed_acquisition,
		unnamed,
		Rect2(Vector2(120.0, 100.0), Vector2(150.0, 111.0)),
		Rect2()
	) as Dictionary).get("accepted", false)),
		"missing optional name still accepts a known stable definition")
	_expect(feedback != null and feedback.text == expected_factory
		and not feedback.text.contains("facility.factory.industry.rank_1"),
		"stable definition recovers readable feedback without exposing the machine ID")

	await _assert_localized_destinations(surface, widest_id, widest_name, chinese)
	await _assert_reset_lifecycle(surface)
	await _assert_normal_purchase_centers(surface)
	await _assert_shuffle_backs(surface)
	await _assert_refill_sequence(surface)
	await _assert_refill_sound()

	surface.queue_free()
	_director.queue_free()
	await process_frame
	_finish()


func _assert_normal_purchase_centers(surface: Control) -> void:
	surface.call("reset_for_new_game")
	surface.call("set_motion_policy", false, false)
	var source := Control.new()
	root.add_child(source)
	source.position = Vector2(63.5, 119.25)
	source.size = Vector2(103.0, 117.5)
	var discard := surface.find_child("DiscardPilePanel", true, false) as Control
	var layer := surface.find_child("DeckAnimationLayer", true, false) as Control
	if discard == null or layer == null:
		_expect(false, "normal purchase needs the real discard panel and animation layer")
		source.queue_free()
		return
	var card := _card("dbg.local.motion.center")
	var receipt := _deck_receipt("deck.acquire.center", "CARD_ACQUIRE")
	receipt["schema"] = "V076OwnerPrivateCardLifecyclePresentationReceiptV1"
	receipt["current_player_authorized"] = true
	receipt["target_zone"] = "discard"
	receipt["card_projection"] = card
	var centers := {}
	var proxy_ids := {}
	var capture := func(stage: String) -> void:
		for node in layer.get_children():
			if not node is V075InteractiveCardFace:
				continue
			var proxy := node as V075InteractiveCardFace
			var payload := proxy.payload()
			if payload.get("instance_id") == card.instance_id and payload.get("projection_role") == "owner_private_animation_proxy":
				var face := proxy.card_face()
				if is_instance_valid(face) and face.is_visible_in_tree():
					centers[stage] = face.get_global_transform_with_canvas() * (face.size * 0.5)
					proxy_ids[stage] = proxy.get_instance_id()
	var on_finished := func(id: String, cue: String) -> void:
		if id == receipt.receipt_id and cue == "CARD_ACQUIRE":
			capture.call("landing")
	surface.animation_finished.connect(on_finished)
	var outcome := surface.call("consume_acquisition_receipt", receipt, card, source.get_global_rect()) as Dictionary
	_expect(outcome.get("accepted") == true and outcome.get("receipt_id") == receipt.receipt_id
			and outcome.get("target_zone") == "discard", "centered motion uses the private purchase receipt and discard target")
	# Motion setup is deferred by the surface. The idle queue issues this sample
	# immediately after setup, before the first tween step.
	capture.call_deferred("launch")
	var deadline := Time.get_ticks_msec() + 2500
	while not centers.has("landing") and Time.get_ticks_msec() < deadline:
		await process_frame
	surface.animation_finished.disconnect(on_finished)
	var start := source.get_global_transform_with_canvas() * (source.size * 0.5)
	var end := discard.get_global_transform_with_canvas() * (discard.size * 0.5)
	_expect(centers.has("launch") and centers.has("landing") and proxy_ids.get("launch") == proxy_ids.get("landing"),
		"one live purchased card face is sampled at launch and at its own receipt completion")
	for stage: String in ["launch", "landing"]:
		if centers.has(stage):
			var delta := ((centers[stage] as Vector2) - (start if stage == "launch" else end)).abs()
			_expect(maxf(delta.x, delta.y) <= 1.0, "normal purchase %s face center is within one pixel on both axes, error=%s" % [stage, delta])
	source.queue_free()


func _anonymous_shuffle_back(proxy: Control, expected: Texture2D) -> bool:
	var nodes: Array[Node] = [proxy]
	nodes.append_array(proxy.find_children("*", "", true, false))
	var textures := 0
	for node in nodes:
		if node.has_method("payload") or node.has_method("card_face"):
			return false
		for key in ["instance_id", "card_instance_id", "definition_id", "owner_player_id", "owner_id", "card_projection"]:
			if node.has_meta(key):
				return false
		if node is Control and not (node as Control).tooltip_text.is_empty():
			return false
		if node is Label and not (node as Label).text.is_empty():
			return false
		if node is TextureRect:
			var art := node as TextureRect
			if art.texture != expected or not art.is_visible_in_tree() or not art.get_global_rect().has_area() \
					or (proxy.modulate.a > 0.5 and (art.self_modulate.a < 0.05 or art.modulate.a < 0.05)):
				return false
			textures += 1
	return textures == 1


func _assert_shuffle_backs(surface: Control) -> void:
	var catalog := preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")
	var expected := catalog.resource_for_asset_key(&"card.back.normal") as Texture2D
	_expect(expected != null and expected.resource_path == "res://assets/third_party/commercial/ui/kenney_pattern_pack/card_back_pattern.svg",
		"the registered normal card back resolves to its pattern texture")
	var layer := surface.find_child("DeckAnimationLayer", true, false) as Control
	var pile := surface.find_child("DrawPilePanel", true, false) as Control
	if layer == null or pile == null or expected == null:
		_expect(false, "shuffle test needs the production draw anchor, animation layer and registered back")
		return
	var normal_spread := 0.0
	for reduced: bool in [false, true]:
		surface.call("reset_for_new_game")
		await process_frame
		surface.call("set_motion_policy", reduced, false)
		var mode := "reduced" if reduced else "normal"
		var id := "deck.shuffle.back.%s" % mode
		var receipt := _deck_receipt(id, "DECK_SHUFFLE")
		receipt["reshuffle_count"] = 1
		var launched: Array[Control] = []
		var starts: Array[Vector2] = []
		var ends: Array[Vector2] = []
		var end_rects: Array[Rect2] = []
		var art_checks: Array[bool] = []
		var anchor := pile.get_global_transform_with_canvas() * (pile.size * 0.5)
		var capture_start := func() -> void:
			for child in layer.get_children():
				if child is Control:
					var back := child as Control
					launched.append(back)
					starts.append(back.get_global_transform_with_canvas() * (back.size * 0.5))
		var on_finished := func(finished: String, cue: String) -> void:
			if finished == id and cue == "DECK_SHUFFLE":
				for back in launched:
					if is_instance_valid(back) and back.get_parent() == layer:
						ends.append(back.get_global_transform_with_canvas() * (back.size * 0.5))
						end_rects.append(back.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, back.size))
						art_checks.append(_anonymous_shuffle_back(back, expected))
		surface.animation_finished.connect(on_finished)
		var accepted := surface.call("consume_deck_lifecycle_receipt", receipt) as Dictionary
		_expect(accepted.get("accepted") == true and accepted.get("receipt_id") == id, "%s shuffle receipt accepted" % mode)
		capture_start.call_deferred()
		var seen_while_visible := false
		var deadline := Time.get_ticks_msec() + 2500
		while not _finished_receipt_ids.has(id) and Time.get_ticks_msec() < deadline:
			if not seen_while_visible and launched.size() == 2 and launched[0].modulate.a > 0.5 and launched[1].modulate.a > 0.5:
				seen_while_visible = _anonymous_shuffle_back(launched[0], expected) and _anonymous_shuffle_back(launched[1], expected)
			await process_frame
		surface.animation_finished.disconnect(on_finished)
		_expect(seen_while_visible and art_checks == [true, true], "%s shuffle shows two identical registered card backs without face text or private payload" % mode)
		_expect(starts.size() == 2 and ends.size() == 2 and _finished_receipt_ids.count(id) == 1,
			"%s shuffle returns both live backs and finishes the receipt once" % mode)
		for point: Vector2 in starts + ends:
			_expect(point.distance_to(anchor) <= 1.0, "%s shuffle back meets the draw pile center at launch and completion" % mode)
		var evidence := (surface.call("debug_snapshot") as Dictionary).get("evidence", []) as Array
		_expect(evidence.size() == 1 and evidence[0].get("receipt_id") == id, "%s shuffle records one motion" % mode)
		if evidence.size() == 1:
			var end := evidence[0].get("end_rect", Rect2()) as Rect2
			_expect(end_rects.size() == 2 and end.is_equal_approx(end_rects[0].merge(end_rects[1])),
				"%s shuffle records the actual bounds of both backs at its receipt completion" % mode)
			var start := evidence[0].get("start_rect", Rect2()) as Rect2
			# This union is measured on both live controls at the tween's actual turn-around.
			var split := evidence[0].get("mid_rect", Rect2()) as Rect2
			var spread := split.size.x - start.size.x
			_expect(spread > 0.0 and split.get_center().distance_to(anchor) <= 1.0, "%s shuffle backs separate symmetrically around the draw pile" % mode)
			if reduced:
				_expect(spread < normal_spread, "reduced motion shortens the shuffle spread")
			else:
				normal_spread = spread


func _refill_receipts(original_count: int) -> Array[Dictionary]:
	var source := "intent.dbg.complete.player.local.2"
	var cards := [_card("refill.0"), _card("refill.1"), _card("refill.2")]
	var pair: Array[Dictionary] = []
	for cue: String in ["DECK_SHUFFLE", "CARD_DRAW"]:
		var is_draw := cue == "CARD_DRAW"
		var id := "presentation.card_lifecycle.%s" % (cue + source).sha256_text()
		var receipt := _deck_receipt(id, cue)
		receipt.merge({
			"schema":"V076OwnerPrivateCardLifecyclePresentationReceiptV1", "schema_version":1,
			"current_player_authorized":true, "privacy_class":"CURRENT_PLAYER", "cue_id":cue,
			"receipt_kind":"card_draw_receipt" if is_draw else "deck_shuffle_receipt",
			"presentation_receipt_id":id, "presentation_ordinal":1 if is_draw else 0,
			"batch_id":"batch.motion.0002", "source_receipt_id":source, "source_authority_receipt_id":source,
			"source_receipt_fingerprint":source.sha256_text(), "source_authority_receipt_fingerprint":source.sha256_text(),
			"source_authority_sequence":21, "reshuffle_count":1, "refill_count":cards.size(),
			"source_zone":"draw_pile" if is_draw else "discard", "target_zone":"hand" if is_draw else "draw_pile",
			"before_zone_counts":{"draw_pile_count":original_count, "discard_count":8, "hand_count":2},
			"after_zone_counts":{"draw_pile_count":original_count + 5, "discard_count":0, "hand_count":5},
			"draw_pile_count":original_count + 5,
		}, true)
		if is_draw:
			receipt.merge({"drawn_card_count":cards.size(), "projection_card_count":cards.size(), "drawn_card_projections":cards})
		else:
			receipt.merge({"draw_pile_count_before":original_count, "discard_count_before":8})
		receipt["receipt_fingerprint"] = V075PresentationReceiptIdentityV2.canonical_sha256(receipt)
		if is_draw:
			receipt["hand_target_global_rect"] = Rect2(680.0, 570.0, 260.0, 100.0)
		pair.append(receipt)
	return pair


func _assert_refill_sequence(surface: Control) -> void:
	var layer := surface.find_child("DeckAnimationLayer", true, false) as Control
	if layer == null:
		_expect(false, "refill sequence needs the production animation layer")
		return
	# Both orders can arrive within the same presentation tick. The second case
	# starts with an empty pile, so there is no pre-shuffle group to wait for.
	for reversed_order: bool in [false, true]:
		surface.call("reset_for_new_game")
		await process_frame
		surface.call("set_motion_policy", reversed_order, false)
		var original_count := 0 if reversed_order else 2
		var pair := _refill_receipts(original_count)
		var order := [pair[1], pair[0]] if reversed_order else [pair[0], pair[1]]
		var finish_start := _finished_receipt_ids.size()
		if not reversed_order:
			for receipt in order:
				surface.call("consume_deck_lifecycle_receipt", receipt)
			var started_by := Time.get_ticks_msec() + 1000
			while layer.get_child_count() == 0 and Time.get_ticks_msec() < started_by:
				await process_frame
			_expect(layer.get_child_count() > 0, "real refill motion is active before session reset")
			surface.call("reset_for_new_game")
			await process_frame
		for receipt in order:
			var accepted := surface.call("consume_deck_lifecycle_receipt", receipt) as Dictionary
			var replay := surface.call("consume_deck_lifecycle_receipt", receipt.duplicate(true)) as Dictionary
			_expect(accepted.get("accepted") == true and replay.get("replayed") == true, "each refill parent starts once and suppresses a replay")
		var phases: Array[String] = []
		var faces := {}
		var unique_faces := true
		var deadline := Time.get_ticks_msec() + 3500
		while Time.get_ticks_msec() < deadline and _finished_receipt_ids.size() < finish_start + 2:
			var visible_groups := {}
			var backs := 0
			for child in layer.get_children():
				if not child is Control or child.is_queued_for_deletion() or not (child as Control).is_visible_in_tree():
					continue
				if child is V075InteractiveCardFace:
					var face := child as V075InteractiveCardFace
					var id := str(face.payload().get("instance_id", ""))
					unique_faces = unique_faces and faces.get(id, face.get_instance_id()) == face.get_instance_id()
					faces[id] = face.get_instance_id()
					var index := ["refill.0", "refill.1", "refill.2"].find(id)
					visible_groups["unknown" if index < 0 else ("old" if index < original_count else "restored")] = true
				else:
					backs += 1
			if backs > 0:
				visible_groups["shuffle" if backs == 2 else "unexpected back count"] = true
			if not visible_groups.is_empty():
				var phase := ",".join(PackedStringArray(visible_groups.keys()))
				if phases.is_empty() or phase != phases.back():
					phases.append(phase)
			await process_frame
		var expected := ["shuffle", "restored"] if reversed_order else ["old", "shuffle", "restored"]
		_expect(phases == expected and unique_faces and faces.size() == 3, "only the matching refill group is live at each step (%s)" % [phases])
		_expect(_finished_receipt_ids.slice(finish_start) == [pair[0].receipt_id, pair[1].receipt_id],
			"the shuffle and draw parents each complete once in visual order, including after reset and replay")
		var state := surface.call("debug_snapshot") as Dictionary
		_expect(state.get("draw_child_finish_count") == 3 and state.get("active_draw_batch_count") == 0 and state.get("active_animation_count") == 0,
			"each drawn card finishes once and the paired animation drains")

	# A sealed receipt with a missing sibling must still work through its usual entry point.
	for receipt in _refill_receipts(2):
		surface.call("reset_for_new_game")
		surface.call("set_motion_policy", false, true)
		var finish_start := _finished_receipt_ids.size()
		surface.call("consume_deck_lifecycle_receipt", receipt)
		var deadline := Time.get_ticks_msec() + 1000
		while _finished_receipt_ids.size() == finish_start and Time.get_ticks_msec() < deadline:
			await process_frame
		_expect(_finished_receipt_ids.slice(finish_start) == [receipt.receipt_id], "unpaired %s completes independently" % receipt.event_kind)


func _assert_refill_sound() -> void:
	# Use the production Screen so the test exercises its Director and audio wiring.
	for old_count: int in [2, 0]:
		var screen := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn").instantiate() as V075SampleGameScreen
		root.add_child(screen)
		# An isolated Screen has no hand snapshot to size its real landing rail.
		var hand := screen.find_child("HandRail", true, false) as Control
		hand.custom_minimum_size = hand.custom_minimum_size.max(Vector2(110.0, 80.0))
		await process_frame
		await process_frame
		var director := screen.get_node("V076PresentationAnimationDirector")
		var deck := screen.find_child("V076DeckLifecyclePresentation", true, false) as Control
		var layer := deck.find_child("DeckAnimationLayer", true, false)
		var service := screen.get_node("CommercialAudioPresentationHost/CommercialAudioPresentationService") as CommercialAudioPresentationService
		var pair := _refill_receipts(old_count)
		var sounds: Array[String] = []
		var plays: Array[String] = []
		var finishes: Array[String] = []
		director.sound_cue_requested.connect(func(sound: String, cue: Dictionary) -> void:
			var faces: Array[String] = []
			var backs := 0
			for node in layer.get_children():
				if node.is_queued_for_deletion():
					continue
				if node is V075InteractiveCardFace:
					faces.append(str((node as V075InteractiveCardFace).payload().get("instance_id", "")))
				else:
					backs += 1
			sounds.append(str(cue.get("receipt_id", "")))
			if sounds.size() <= 2:
				if sound == "DECK_SHUFFLE_SFX":
					_expect(backs == 2 and faces.is_empty(), "shuffle sound starts with both anonymous backs and no flying face")
				else:
					_expect(sound == "CARD_DRAW_SFX" and faces.has("refill.0") and backs == 0,
						"the draw parent sounds once with its first real card")
		)
		service.event_played.connect(func(event: String, asset: StringName) -> void:
			if event not in ["card.select", "card.merge"]:
				return
			var index := int(service.debug_snapshot().get("last_voice_index", -1))
			var voice := service.get_node_or_null("SfxPlayer" if index == 0 else "SfxVoice%d" % (index + 1)) as AudioStreamPlayer
			var file := "card_merge.ogg" if event == "card.merge" else "card_select.ogg"
			_expect(str(asset) == "audio.%s" % event and voice != null and voice.playing and voice.bus == &"SFX"
				and voice.stream != null and voice.stream.resource_path.get_file() == file,
				"the registered refill stream is playing on its actual SFX voice for %s" % event)
			plays.append(event)
		)
		deck.animation_finished.connect(func(id: String, _cue: String) -> void: finishes.append(id))
		for receipt in pair:
			screen.apply_deck_lifecycle_receipt(receipt)
			screen.apply_deck_lifecycle_receipt(receipt.duplicate(true))
		_expect(sounds.is_empty() and plays.is_empty(), "registering both refill parents and replaying them has no audible side effect")
		var deadline := Time.get_ticks_msec() + 4000
		while finishes.size() < 2 and Time.get_ticks_msec() < deadline:
			await process_frame
		var parent_order := [pair[1].receipt_id, pair[0].receipt_id] if old_count > 0 else [pair[0].receipt_id, pair[1].receipt_id]
		var event_order := ["card.select", "card.merge"] if old_count > 0 else ["card.merge", "card.select"]
		_expect(sounds == parent_order and plays == event_order and finishes == [pair[0].receipt_id, pair[1].receipt_id],
			"registered refill receipts each sound and finish exactly once, including replay and the post-shuffle group")
		if old_count == 0:
			var muted := _deck_receipt("sound.disabled.draw", "CARD_DRAW")
			muted["cue_id"] = "CARD_DRAW"
			muted["drawn_card_projections"] = [_card("sound.disabled.card")]
			service.audio_enabled = false
			screen.apply_deck_lifecycle_receipt(muted)
			deadline = Time.get_ticks_msec() + 2000
			while not finishes.has(muted.receipt_id) and Time.get_ticks_msec() < deadline:
				await process_frame
			_expect(finishes.has(muted.receipt_id) and sounds.size() == 3 and sounds.back() == muted.receipt_id and plays == event_order
				and service.debug_snapshot().get("last_failure_reason") == "audio_disabled",
				"disabled SFX suppresses playback while its real draw finishes")
			if director.has_method("release_deck_sound"):
				var pending := _deck_receipt("sound.cancelled.draw", "CARD_DRAW")
				pending["cue_id"] = "CARD_DRAW"
				var registered := director.call("enqueue_receipt", pending, {"current_player_authorized":true}, true) as Dictionary
				director.call("clear_presentation_queue")
				_expect(not registered.is_empty() and director.call("release_deck_sound", pending.receipt_id, "CARD_DRAW") == false
					and sounds.size() == 3, "clearing a queued parent cancels its pending sound")
		screen.queue_free()
		await process_frame


func _card(instance_id: String) -> Dictionary:
	return {
		"instance_id": instance_id,
		"definition_id": "facility.factory.industry.rank_1",
		"card_definition_id": "facility.factory.industry.rank_1",
		"name": "轨道工厂",
		"card_kind": "normal_card",
		"card_type": "factory",
		"primary_color": "industry",
		"level": 1,
		"short_effect": "在目标地区建设工厂",
	}


func _deck_receipt(receipt_id: String, event_kind: String) -> Dictionary:
	return {
		"schema": "V076OwnerPrivateDeckLifecycleReceiptV1",
		"accepted": true,
		"receipt_scope": "owner_private",
		"receipt_id": receipt_id,
		"event_kind": event_kind,
		"owner_player_id": "player.local",
		"source_authority_receipt_id": "authority.%s" % receipt_id,
		"source_authority_receipt_fingerprint": receipt_id.sha256_text(),
		"draw_pile_count": 3,
		"discard_count": 0,
		"hand_count": 5,
	}


func _on_animation_finished(receipt_id: String, _cue_id: String) -> void:
	_finished_receipt_ids.append(receipt_id)
	if is_instance_valid(_director):
		_director.call("finish_receipt", receipt_id)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error(message)


func _finish() -> void:
	print("V076_DECK_LIFECYCLE_PRESENTATION_TEST|status=%s|passed=%d|total=%d|failures=%s" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks - _failures.size(),
		_checks,
		JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)


func _reset_receipt(receipt_id: String, event_kind: String, empty_draw := false) -> Dictionary:
	var receipt := _deck_receipt(receipt_id, event_kind)
	receipt["card_projection"] = _card("reset.card")
	receipt["drawn_card_projections"] = [] if empty_draw else [_card("reset.draw.0"), _card("reset.draw.1")]
	receipt["source_global_rect"] = Rect2(120.0, 100.0, 74.0, 96.0)
	receipt["hand_target_global_rect"] = Rect2(680.0, 600.0, 260.0, 100.0)
	return receipt


func _queue_reset_receipt(surface: Control, receipt: Dictionary) -> Dictionary:
	if str(receipt.get("event_kind", "")) == "CARD_ACQUIRE":
		var acquisition := receipt.duplicate(true)
		acquisition["intent_kind"] = "track.acquire"
		acquisition["destination_zone"] = "discard"
		return surface.call("consume_acquisition_receipt", acquisition, _card("reset.card"), Rect2(120.0, 100.0, 74.0, 96.0), Rect2()) as Dictionary
	return surface.call("consume_deck_lifecycle_receipt", receipt) as Dictionary


func _assert_localized_destinations(surface: Control, stable_id: String, widest_name: String, chinese: bool) -> void:
	var recent := surface.get_node("%RecentDeckEvent") as Label
	var status := surface.get_node("%ShuffleStatus") as Label
	var route := "购入 → 弃牌堆" if chinese else "Bought → Discard"
	var scenarios := [
		{"id": stable_id, "name": widest_name, "zone": "discard", "receipt": "normal_card"},
		{"id": "commodity.titanium_shell_clam.rank_1", "name": "钛壳贝" if chinese else "Titanium Shell Clam", "zone": "commodity_inventory", "receipt": "commodity_card"}]
	for scenario: Dictionary in scenarios:
		var commodity: bool = scenario.zone == "commodity_inventory"
		if commodity:
			route = "领取 → 商品库存" if chinese else "Claimed → Inventory"
		var full: String = (("领取 %s → 商品库存" if chinese else "Claimed %s → Inventory") if commodity else ("购入 %s → 弃牌堆" if chinese else "Bought %s → Discard")) % scenario.name
		var card := {"instance_id": "test.intake." + str(scenario.id), "definition_id": scenario.id,
			"name": "SECRET_UNUSED_NAME", "card_definition_id": scenario.id}
		var receipt := {"accepted": true, "intent_id": "intent.intake." + str(scenario.id), "intent_kind": "track.acquire",
			"card_kind": scenario.receipt, "destination_zone": scenario.zone}
		var from := Rect2(40, 40, 90, 70)
		var to := Rect2(90, 140, 50, 60)
		var result: Dictionary = surface.call("consume_acquisition_receipt", receipt, card, from, to)
		await process_frame
		var fits_full := recent.get_theme_font("font").get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, recent.get_theme_font_size("font_size")).x <= recent.size.x
		var expected_status := "牌库就绪" if chinese else "Deck ready"
		_expect(result.get("accepted") == true and result.get("target_zone") == scenario.zone and recent.tooltip_text == full
			and recent.text == (full if fits_full else str(scenario.name)) and status.text == (expected_status if fits_full else expected_status + " · " + route),
			"accepted personal intake exposes the full authorized name, operation and authoritative destination on visible labels")
		for label: Label in [recent, status]:
			var width := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
			_expect(label.is_visible_in_tree() and width <= label.size.x and label.get_line_count() == label.get_visible_line_count() and not label.text.contains("SECRET_") and not label.text.contains(str(scenario.id)),
				"both original HUD rows fit and contain only public display terms")
		var stable_text := recent.text
		var private_copy := {"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1", "accepted": true,
			"event_kind": "CARD_ACQUIRE", "receipt_scope": "owner_private", "current_player_authorized": false, "receipt_id": "private." + str(scenario.id)}
		var denied: Dictionary = surface.call("consume_acquisition_receipt", private_copy, card, from, to)
		_expect(denied.get("accepted") != true and recent.text == stable_text, "unauthorized lifecycle receipts cannot change the latest local intake")
	var item := _card("dbg.local.other.intake")
	var unrelated := {"accepted": true, "schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1",
		"event_kind": "CARD_ACQUIRE", "receipt_scope": "owner_private", "current_player_authorized": true,
		"receipt_id": "test.other.intake", "source_zone": "other", "target_zone": "discard", "card_projection": item}
	var other: Dictionary = surface.call("consume_acquisition_receipt", unrelated, item, Rect2(10,10,50,50), Rect2(70,70,50,50))
	_expect(other.get("accepted") == true and recent.text == ("取得 工业·工厂 I → 弃牌堆" if chinese else "Acquired Industry Factory I → Discard"),
		"a valid intake from outside the track does not claim a purchase")
	surface.call("reset_for_new_game")
	await process_frame


func _assert_reset_lifecycle(surface: Control) -> void:
	for kind in ["CARD_ACQUIRE", "CARD_DISCARD", "DECK_SHUFFLE", "CARD_DRAW", "EMPTY_DRAW"]:
		surface.call("reset_for_new_game")
		surface.call("set_motion_policy", false, true)
		var receipt_id := "reset.reused.%s" % kind
		var receipt := _reset_receipt(receipt_id, "CARD_DRAW" if kind == "EMPTY_DRAW" else kind, kind == "EMPTY_DRAW")
		var count_before := _finished_receipt_ids.count(receipt_id)
		_expect(bool(_queue_reset_receipt(surface, receipt).get("accepted", false)), "%s old motion queues" % kind)
		_director.call("clear_presentation_queue")
		surface.call("reset_for_new_game")
		surface.call("reset_for_new_game")
		await process_frame
		await process_frame
		var state := surface.call("debug_snapshot") as Dictionary
		_expect(_finished_receipt_ids.count(receipt_id) == count_before, "%s reset suppresses old completion" % kind)
		_expect((state.get("evidence", []) as Array).is_empty(), "%s reset keeps old evidence empty" % kind)
		_expect(int(state.get("active_animation_count", -1)) == 0 and int(state.get("active_draw_batch_count", -1)) == 0 and int(state.get("active_draw_child_count", -1)) == 0, "%s reset clears all motion ledgers" % kind)
		_expect(bool(_queue_reset_receipt(surface, receipt).get("accepted", false)), "%s new run accepts reused identity" % kind)
		await process_frame
		await process_frame
		_expect(_finished_receipt_ids.count(receipt_id) == count_before + 1, "%s reused identity completes only in new run" % kind)
	# A stale empty-draw callback must not finish a newly registered batch with the same ID.
	surface.call("reset_for_new_game")
	var shared := "reset.empty.reused"
	var shared_before := _finished_receipt_ids.count(shared)
	_queue_reset_receipt(surface, _reset_receipt(shared, "CARD_DRAW", true))
	surface.call("reset_for_new_game")
	surface.call("set_motion_policy", false, false)
	_queue_reset_receipt(surface, _reset_receipt(shared, "CARD_DRAW", false))
	await process_frame
	_expect(_finished_receipt_ids.count(shared) == shared_before, "old empty callback cannot finish new nonempty draw")
	await create_timer(0.8).timeout
	_expect(_finished_receipt_ids.count(shared) == shared_before + 1, "new nonempty draw finishes exactly once")
	# Cancel real in-flight tweens, not only instant test callbacks.
	surface.call("reset_for_new_game")
	var finished_before := _finished_receipt_ids.size()
	for kind in ["CARD_ACQUIRE", "CARD_DISCARD", "DECK_SHUFFLE", "CARD_DRAW"]:
		_queue_reset_receipt(surface, _reset_receipt("reset.running.%s" % kind, kind))
	await process_frame
	await create_timer(0.08).timeout
	var active := surface.call("debug_snapshot") as Dictionary
	_expect(int(active.get("active_animation_count", 0)) >= 4, "real motion started before reset")
	surface.call("reset_for_new_game")
	await create_timer(0.8).timeout
	var after := surface.call("debug_snapshot") as Dictionary
	_expect(_finished_receipt_ids.size() == finished_before, "killed real tweens emit no old completion")
	_expect((after.get("evidence", []) as Array).is_empty(), "killed real tweens append no old evidence")
	_expect(int(after.get("active_animation_count", -1)) == 0, "real animation ledger drains on reset")
	_queue_reset_receipt(surface, _reset_receipt("reset.fresh.discard", "CARD_DISCARD"))
	await create_timer(0.8).timeout
	_expect(_finished_receipt_ids.count("reset.fresh.discard") == 1, "fresh real animation after reset completes once")
	var disposable := SurfaceScene.instantiate() as Control
	root.add_child(disposable)
	disposable.animation_finished.connect(_on_animation_finished)
	await process_frame
	_queue_reset_receipt(disposable, _reset_receipt("reset.exit.shuffle", "DECK_SHUFFLE"))
	await process_frame
	disposable.queue_free()
	await create_timer(0.8).timeout
	_expect(not _finished_receipt_ids.has("reset.exit.shuffle"), "exit tree cancels owned motion without completion")
