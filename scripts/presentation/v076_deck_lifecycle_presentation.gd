extends Control
class_name V076DeckLifecyclePresentation

## Presentation-only owner for the local player's visible draw/discard surface.
## It consumes authority receipts plus the already-authorized private projection.
## It never changes card zones, deck order, RNG, Tick, or any gameplay state.

signal animation_started(receipt_id: String, cue_id: String)
signal animation_finished(receipt_id: String, cue_id: String)

const InteractiveCardFaceScene := preload(
	"res://scenes/ui/v075/V075InteractiveCardFace.tscn"
)
const PublicCardProjection := preload(
	"res://scripts/presentation/v075_card_codex_projection.gd"
)

const PRESENTATION_ASSET_CATALOG: CardIllustrationCatalogResource = preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")

const ACQUIRE_SECONDS := 0.52
const DRAW_SECONDS := 0.42
const DISCARD_SECONDS := 0.44
const SHUFFLE_SECONDS := 0.58
const REDUCED_SECONDS := 0.18
const PROXY_SIZE := Vector2(74.0, 96.0)
const EVIDENCE_LIMIT := 96

@onready var _draw_panel: PanelContainer = %DrawPilePanel
@onready var _discard_panel: PanelContainer = %DiscardPilePanel
@onready var _draw_count: Label = %DrawPileCount
@onready var _discard_count: Label = %DiscardPileCount
@onready var _shuffle_status: Label = %ShuffleStatus
@onready var _recent_event: Label = %RecentDeckEvent
@onready var _status_rows: Control = _recent_event.get_parent_control()
@onready var _wide_deck_width := custom_minimum_size.x
@onready var _wide_status_width := _status_rows.custom_minimum_size.x
@onready var _animation_layer: Control = %DeckAnimationLayer

var _presentation_generation := 0
var _owned_tweens: Dictionary = {}

var _reduced_motion := false
var _instant_test_mode := false
var _seen_receipts: Dictionary = {}
var _active_animations: Dictionary = {}
var _draw_batch_remaining: Dictionary = {}
var _started_draw_batches: Dictionary = {}
var _draw_child_parent: Dictionary = {}
var _pending_maintenance: Dictionary = {}
var _shuffle_after_draw_prefix: Dictionary = {}
var _draw_after_shuffle: Dictionary = {}
var _evidence: Array[Dictionary] = []
var _last_projection: Dictionary = {}
var _last_projection_revision := -1
var _last_added_label := "等待取得卡牌"
var _last_added_name := ""
var _last_added_route := ""
var _last_added_verb_key := ""
var _last_added_destination := ""
var _last_added_card_projection: Dictionary = {}
var _acquire_animation_count := 0
var _shuffle_animation_count := 0
var _draw_animation_count := 0
var _enter_hand_animation_count := 0
var _discard_animation_count := 0
var _duplicate_suppression_count := 0
var _receipt_collision_count := 0
var _missing_source_rect_count := 0
var _target_zone_parity_count := 0
var _target_zone_mismatch_count := 0
var _animation_gameplay_mutation_count := 0
var _animation_rng_draw_delta := 0
var _animation_authority_sequence_delta := 0
var _animation_deck_order_mutation_count := 0
var _animation_card_zone_mutation_count := 0
var _draw_child_finish_count := 0
var _draw_batch_finish_count := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_animation_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_fit_dock_width)
	_fit_dock_width()
	_recent_event.resized.connect(_refresh_labels)
	_refresh_labels()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_labels()


func _fit_dock_width() -> void:
	var compact := get_viewport_rect().size.x <= 1280.0
	custom_minimum_size.x = minf(_wide_deck_width, 428.0) if compact else _wide_deck_width
	_status_rows.custom_minimum_size.x = minf(_wide_status_width, 215.0) if compact else _wide_status_width


func set_motion_policy(reduced_motion: bool, instant_test_mode := false) -> void:
	_reduced_motion = reduced_motion
	# This is callable from tests/fixtures only; no production player Control is
	# connected to it.
	_instant_test_mode = instant_test_mode


func _cancel_owned_motion() -> void:
	# A presentation generation is local cancellation state, never authority time.
	_presentation_generation += 1
	_started_draw_batches.clear()
	_pending_maintenance.clear()
	_shuffle_after_draw_prefix.clear()
	_draw_after_shuffle.clear()
	for tween in _owned_tweens.values():
		if is_instance_valid(tween):
			tween.kill()
	_owned_tweens.clear()


func _exit_tree() -> void:
	_cancel_owned_motion()


func reset_for_new_game() -> void:
	# Cancel first: an old callback must not finish a new run with a reused ID.
	_cancel_owned_motion()
	_seen_receipts.clear()
	_active_animations.clear()
	_draw_batch_remaining.clear()
	_draw_child_parent.clear()
	_evidence.clear()
	_last_projection = {}
	_last_projection_revision = -1
	_last_added_label = "等待取得卡牌"
	_last_added_name = ""
	_last_added_route = ""
	_last_added_verb_key = ""
	_last_added_destination = ""
	_last_added_card_projection = {}
	_acquire_animation_count = 0
	_shuffle_animation_count = 0
	_draw_animation_count = 0
	_enter_hand_animation_count = 0
	_discard_animation_count = 0
	_duplicate_suppression_count = 0
	_receipt_collision_count = 0
	_missing_source_rect_count = 0
	_target_zone_parity_count = 0
	_target_zone_mismatch_count = 0
	_draw_child_finish_count = 0
	_draw_batch_finish_count = 0
	for child in _animation_layer.get_children().duplicate():
		child.queue_free()
	_refresh_labels()


func apply_private_projection(snapshot: Dictionary) -> void:
	var facts := _private_facts(snapshot)
	if facts.is_empty():
		return
	_last_projection = {
		"draw_pile_count": int(facts.get("draw_pile_count", 0)),
		"discard_count": int(facts.get("discard_count", 0)),
		"hand_count": int(facts.get(
			"hand_count",
			(facts.get("hand", []) as Array).size()
		)),
		"hand": (facts.get("hand", []) as Array).duplicate(true),
		"discard": (facts.get("discard", []) as Array).duplicate(true),
	}
	_last_projection_revision = int(facts.get(
		"revision",
		facts.get("source_revision", _last_projection_revision + 1)
	))
	_refresh_labels()


func consume_acquisition_receipt(
	receipt: Dictionary,
	card_projection: Dictionary,
	source_global_rect: Rect2,
	external_target_global_rect := Rect2()
) -> Dictionary:
	var private_lifecycle := str(receipt.get("event_kind", "")) == "CARD_ACQUIRE"
	var valid_application_receipt := (
		bool(receipt.get("accepted", false))
		and str(receipt.get("intent_kind", "")) == "track.acquire"
	)
	var valid_private_receipt := (
		bool(receipt.get("accepted", false))
		and private_lifecycle
		and str(receipt.get("receipt_scope", "")) == "owner_private"
		and str(receipt.get("schema", ""))
			== "V076OwnerPrivateCardLifecyclePresentationReceiptV1"
		and bool(receipt.get("current_player_authorized", false))
	)
	if not valid_application_receipt and not valid_private_receipt:
		return {"accepted": false, "reason_code": "acquisition_receipt_not_accepted"}
	var receipt_id := str(
		receipt.get("receipt_id", receipt.get("intent_id", ""))
	).strip_edges()
	if receipt_id.is_empty():
		return {"accepted": false, "reason_code": "acquisition_receipt_identity_missing"}
	var ledger := _register_receipt(receipt_id, receipt)
	if not bool(ledger.get("accepted", false)) or bool(ledger.get("replayed", false)):
		return ledger
	if valid_private_receipt:
		var private_card := receipt.get("card_projection", {}) as Dictionary
		if private_card.is_empty() or card_projection.is_empty():
			return {"accepted": false, "reason_code": "acquisition_card_projection_missing"}
		if str(private_card.get("instance_id", "")) != str(card_projection.get("instance_id", "")):
			return {"accepted": false, "reason_code": "acquisition_card_projection_mismatch"}
	var destination := _normalized_zone(str(receipt.get("destination_zone", receipt.get("target_zone", ""))))
	var target_rect := external_target_global_rect
	if not target_rect.has_area():
		target_rect = target_global_rect(destination)
	if not target_rect.has_area():
		_target_zone_mismatch_count += 1
		return {"accepted": false, "reason_code": "acquisition_target_rect_missing"}
	_target_zone_parity_count += 1
	_acquire_animation_count += 1
	var verb_key := "取得"
	var track_lineage: bool = valid_private_receipt and receipt.get("source_zone") == "track" and not str(receipt.get("source_track_instance_id", "")).is_empty()
	var kind := str(receipt.get("card_kind", ""))
	if destination == "discard" and ((valid_application_receipt and kind == "normal_card") or (track_lineage and kind in ["", "normal_card"])):
		verb_key = "购入"
	elif destination == "commodity_inventory" and ((valid_application_receipt and kind == "commodity_card") or (track_lineage and kind in ["", "commodity_card"])):
		verb_key = "领取"
	_last_added_verb_key = verb_key
	_last_added_destination = destination
	_last_added_card_projection = card_projection.duplicate(true)
	_refresh_labels()
	call_deferred(
		"_run_card_motion",
		receipt_id,
		"CARD_ACQUIRE",
		card_projection.duplicate(true),
		source_global_rect,
		target_rect,
		destination,
		_duration(ACQUIRE_SECONDS),
		_presentation_generation
	)
	return {
		"accepted": true,
		"queued": true,
		"receipt_id": receipt_id,
		"cue_id": "CARD_ACQUIRE",
		"target_zone": destination,
	}


func consume_deck_lifecycle_receipt(receipt: Dictionary) -> Dictionary:
	if not bool(receipt.get("accepted", false)) \
			or str(receipt.get("receipt_scope", "")) != "owner_private":
		return {"accepted": false, "reason_code": "deck_receipt_not_accepted"}
	var receipt_id := str(receipt.get("receipt_id", "")).strip_edges()
	if receipt_id.is_empty():
		return {"accepted": false, "reason_code": "deck_receipt_identity_missing"}
	var event_kind := str(receipt.get("event_kind", ""))
	# CARD_ACQUIRE has its own application/private pairing path.  Dispatch it
	# before the generic lifecycle ledger registration so
	# consume_acquisition_receipt() registers the receipt exactly once.
	if event_kind == "CARD_ACQUIRE":
		var card_projection := receipt.get("card_projection", {}) as Dictionary
		var source_rect := _receipt_rect(receipt, "source_global_rect")
		var target_rect := _receipt_rect(receipt, "target_global_rect")
		return consume_acquisition_receipt(
			receipt,
			card_projection,
			source_rect,
			target_rect
		)
	var ledger := _register_receipt(receipt_id, receipt)
	if not bool(ledger.get("accepted", false)) or bool(ledger.get("replayed", false)):
		return ledger
	match event_kind:
		"DECK_SHUFFLE":
			_shuffle_animation_count += 1
			_schedule_maintenance(receipt)
		"CARD_DRAW":
			var cards := receipt.get("drawn_card_projections", []) as Array
			_draw_animation_count += cards.size()
			_enter_hand_animation_count += cards.size()
			_draw_batch_remaining[receipt_id] = cards.size()
			_schedule_maintenance(receipt)
		"CARD_DISCARD":
			_discard_animation_count += 1
			var card := receipt.get("card_projection", {}) as Dictionary
			call_deferred(
				"_run_card_motion",
				receipt_id,
				"CARD_DISCARD",
				card.duplicate(true),
				_receipt_rect(receipt, "source_global_rect"),
				discard_anchor_global_rect(),
				"discard",
				_duration(DISCARD_SECONDS),
				_presentation_generation
			)
		_:
			return {"accepted": false, "reason_code": "deck_receipt_event_unknown"}
	return {"accepted": true, "queued": true, "receipt_id": receipt_id}


func _maintenance_pair_key(receipt: Dictionary) -> String:
	# Only genuine owner maintenance siblings share a drawing sequence.
	if (
		receipt.get("schema") != "V076OwnerPrivateCardLifecyclePresentationReceiptV1"
		or receipt.get("current_player_authorized") != true
		or int(receipt.get("reshuffle_count", 0)) <= 0
	):
		return ""
	var owner_id := str(receipt.get("owner_player_id", ""))
	var batch_id := str(receipt.get("batch_id", ""))
	var source_id := str(receipt.get("source_receipt_id", ""))
	var source_fingerprint := str(receipt.get("source_receipt_fingerprint", ""))
	var sequence := int(receipt.get("source_authority_sequence", -1))
	if (
		owner_id.is_empty() or batch_id.is_empty() or source_id.is_empty()
		or sequence < 0
		or not V075PresentationReceiptIdentityV2.valid_sha256(source_fingerprint)
	):
		return ""
	var is_shuffle: bool = receipt.get("event_kind") == "DECK_SHUFFLE"
	if (
		receipt.get("cue_id") != receipt.get("event_kind")
		or receipt.get("presentation_receipt_id") != receipt.get("receipt_id")
		or int(receipt.get("presentation_ordinal", -1)) != (0 if is_shuffle else 1)
		or receipt.get("source_zone") != ("discard" if is_shuffle else "draw_pile")
		or receipt.get("target_zone") != ("draw_pile" if is_shuffle else "hand")
	):
		return ""
	var original := receipt.duplicate(true)
	original.erase("hand_target_global_rect")
	original.erase("receipt_fingerprint")
	var seal := V075PresentationReceiptIdentityV2.canonical_sha256(original)
	if seal != str(receipt.get("receipt_fingerprint", "")):
		return ""
	return JSON.stringify([
		owner_id, batch_id, str(receipt.get("ruleset_id", "")),
		source_id, source_fingerprint, sequence,
	])


func _schedule_maintenance(receipt: Dictionary) -> void:
	var key := _maintenance_pair_key(receipt)
	if key.is_empty():
		_schedule_single_maintenance(receipt)
		return
	if not _pending_maintenance.has(key):
		_pending_maintenance[key] = []
		call_deferred("_dispatch_maintenance", key, _presentation_generation)
	(_pending_maintenance[key] as Array).append(receipt.duplicate(true))


func _dispatch_maintenance(key: String, generation: int) -> void:
	if generation != _presentation_generation or not _pending_maintenance.has(key):
		return
	var group := _pending_maintenance[key] as Array
	_pending_maintenance.erase(key)
	if group.size() == 2 and group[0].event_kind != group[1].event_kind:
		var first := group[0] as Dictionary
		var second := group[1] as Dictionary
		var shuffle: Dictionary = first if first.event_kind == "DECK_SHUFFLE" else second
		var draw: Dictionary = second if first.event_kind == "DECK_SHUFFLE" else first
		var cards := draw.get("drawn_card_projections", []) as Array
		var original_pile_count := int(shuffle.get("draw_pile_count_before", -1))
		var shuffle_counts := shuffle.get("before_zone_counts", {}) as Dictionary
		var draw_counts := draw.get("before_zone_counts", {}) as Dictionary
		if (
			original_pile_count >= 0 and original_pile_count < cards.size()
			and original_pile_count == int(shuffle_counts.get("draw_pile_count", -1))
			and original_pile_count == int(draw_counts.get("draw_pile_count", -1))
			and cards.size() == int(draw.get("drawn_card_count", -1))
		):
			var plan := {
				"shuffle": shuffle,
				"draw": draw,
				"original_pile_count": original_pile_count,
				"post_shuffle_draw_count": cards.size() - original_pile_count,
			}
			if original_pile_count == 0:
				_schedule_paired_shuffle(plan)
			else:
				_shuffle_after_draw_prefix[str(draw.receipt_id)] = plan
				_queue_draw_range(draw, 0, original_pile_count, true)
			return
	for receipt: Dictionary in group:
		_schedule_single_maintenance(receipt)


func _schedule_single_maintenance(receipt: Dictionary) -> void:
	var receipt_id := str(receipt.receipt_id)
	if receipt.get("event_kind") == "DECK_SHUFFLE":
		call_deferred(
			"_run_shuffle_motion", receipt_id, receipt.duplicate(true),
			_duration(SHUFFLE_SECONDS), _presentation_generation
		)
		return
	var cards := receipt.get("drawn_card_projections", []) as Array
	if cards.is_empty():
		# The director registers the draw parent after its consumer returns.
		call_deferred("_complete_empty_draw_batch", receipt_id, _presentation_generation)
	else:
		_queue_draw_range(receipt, 0, cards.size())


func _queue_draw_range(
	draw: Dictionary, first: int, limit: int, require_pile_rect := false
) -> void:
	var cards := draw.get("drawn_card_projections", []) as Array
	var draw_id := str(draw.receipt_id)
	var source := draw_anchor_global_rect()
	var target := _receipt_rect(draw, "hand_target_global_rect")
	for index in range(first, limit):
		var child_id := "%s.%02d" % [draw_id, index]
		_draw_child_parent[child_id] = draw_id
		if require_pile_rect and not source.has_area():
			_missing_source_rect_count += 1
			_complete_draw_child(child_id)
			continue
		call_deferred(
			"_run_card_motion", child_id, "CARD_DRAW",
			(cards[index] as Dictionary).duplicate(true), source, target,
			"hand", _duration(DRAW_SECONDS), _presentation_generation
		)


func _schedule_paired_shuffle(plan: Dictionary) -> void:
	var shuffle := plan.shuffle as Dictionary
	_draw_after_shuffle[str(shuffle.receipt_id)] = plan
	_schedule_single_maintenance(shuffle)


func _resume_draw_after_shuffle(shuffle_id: String) -> void:
	if not _draw_after_shuffle.has(shuffle_id):
		return
	var plan := _draw_after_shuffle[shuffle_id] as Dictionary
	_draw_after_shuffle.erase(shuffle_id)
	var draw := plan.draw as Dictionary
	var cards := draw.drawn_card_projections as Array
	_queue_draw_range(draw, int(plan.original_pile_count), cards.size(), true)


func draw_anchor_global_rect() -> Rect2:
	return _draw_panel.get_global_rect() if is_instance_valid(_draw_panel) else Rect2()


func discard_anchor_global_rect() -> Rect2:
	return _discard_panel.get_global_rect() if is_instance_valid(_discard_panel) else Rect2()


func target_global_rect(zone: String) -> Rect2:
	match _normalized_zone(zone):
		"draw_pile":
			return draw_anchor_global_rect()
		"discard":
			return discard_anchor_global_rect()
		"commodity_inventory":
			var commodity_panel := get_tree().root.find_child(
				"CommodityHandPreviewPanel",
				true,
				false
			) as Control
			return commodity_panel.get_global_rect() if is_instance_valid(commodity_panel) else Rect2()
		_:
			return Rect2()


func debug_snapshot() -> Dictionary:
	return {
		"schema": "V076DeckLifecyclePresentationDebugV1",
		"presentation_only": true,
		"draw_pile_visible": is_instance_valid(_draw_panel) and _draw_panel.is_visible_in_tree(),
		"discard_pile_visible": is_instance_valid(_discard_panel) and _discard_panel.is_visible_in_tree(),
		"draw_pile_count": int(_last_projection.get("draw_pile_count", 0)),
		"discard_count": int(_last_projection.get("discard_count", 0)),
		"hand_count": int(_last_projection.get("hand_count", 0)),
		"projection_revision": _last_projection_revision,
		"recent_event": _last_added_label,
		"acquire_animation_count": _acquire_animation_count,
		"shuffle_animation_count": _shuffle_animation_count,
		"draw_animation_count": _draw_animation_count,
		"enter_hand_animation_count": _enter_hand_animation_count,
		"discard_animation_count": _discard_animation_count,
		"duplicate_suppression_count": _duplicate_suppression_count,
		"receipt_collision_count": _receipt_collision_count,
		"missing_source_rect_count": _missing_source_rect_count,
		"target_zone_parity_count": _target_zone_parity_count,
		"target_zone_mismatch_count": _target_zone_mismatch_count,
		"active_animation_count": _active_animations.size(),
		"active_draw_batch_count": _draw_batch_remaining.size(),
		"active_draw_child_count": _draw_child_parent.size(),
		"draw_child_finish_count": _draw_child_finish_count,
		"draw_batch_finish_count": _draw_batch_finish_count,
		"evidence": _evidence.duplicate(true),
		"reduced_motion": _reduced_motion,
		"instant_test_mode": _instant_test_mode,
		"instant_test_mode_production_ui_reachable": false,
		"animation_gameplay_mutation_count": _animation_gameplay_mutation_count,
		"animation_rng_draw_delta": _animation_rng_draw_delta,
		"animation_authority_sequence_delta": _animation_authority_sequence_delta,
		"animation_deck_order_mutation_count": _animation_deck_order_mutation_count,
		"animation_card_zone_mutation_count": _animation_card_zone_mutation_count,
	}


func _register_receipt(receipt_id: String, receipt: Dictionary) -> Dictionary:
	var fingerprint_source := receipt.duplicate(true)
	fingerprint_source.erase("source_global_rect")
	fingerprint_source.erase("hand_target_global_rect")
	fingerprint_source.erase("target_global_rect")
	var fingerprint := JSON.stringify(fingerprint_source).sha256_text()
	if _seen_receipts.has(receipt_id):
		if str(_seen_receipts.get(receipt_id, "")) == fingerprint:
			_duplicate_suppression_count += 1
			return {"accepted": true, "replayed": true, "receipt_id": receipt_id}
		_receipt_collision_count += 1
		return {"accepted": false, "reason_code": "deck_receipt_identity_collision"}
	_seen_receipts[receipt_id] = fingerprint
	return {"accepted": true, "replayed": false, "receipt_id": receipt_id}


func _run_card_motion(
	receipt_id: String,
	cue_id: String,
	card_projection: Dictionary,
	source_rect: Rect2,
	target_rect: Rect2,
	target_zone: String,
	duration: float,
	generation: int
) -> void:
	if generation != _presentation_generation:
		return
	if not target_rect.has_area():
		_target_zone_mismatch_count += 1
		if cue_id == "CARD_DRAW":
			_complete_draw_child(receipt_id)
		return
	var proxy := _build_card_proxy(card_projection)
	if proxy == null:
		if cue_id == "CARD_DRAW":
			_complete_draw_child(receipt_id)
		return
	_animation_layer.add_child(proxy)
	proxy.size = PROXY_SIZE
	proxy.pivot_offset = proxy.size * 0.5
	var start_rect := source_rect
	if not start_rect.has_area():
		_missing_source_rect_count += 1
		start_rect = target_rect
	var to_layer := _animation_layer.get_global_transform().affine_inverse()
	var start_position := to_layer * start_rect.get_center() - proxy.pivot_offset
	var end_position := to_layer * target_rect.get_center() - proxy.pivot_offset
	if _reduced_motion:
		start_position = end_position
	proxy.position = start_position
	proxy.scale = Vector2(0.82, 0.82) if not _reduced_motion else Vector2(0.94, 0.94)
	proxy.modulate = Color(1.0, 1.0, 1.0, 0.72 if _reduced_motion else 1.0)
	proxy.rotation = deg_to_rad(-7.0 if not _reduced_motion else 0.0)
	_active_animations[receipt_id] = cue_id
	if cue_id == "CARD_DRAW" and proxy.is_visible_in_tree():
		var parent_id := str(_draw_child_parent.get(receipt_id, ""))
		if not parent_id.is_empty() and not _started_draw_batches.has(parent_id):
			_started_draw_batches[parent_id] = true
			animation_started.emit(parent_id, cue_id)
			if generation != _presentation_generation:
				return
	var row := {
		"receipt_id": receipt_id,
		"cue_id": cue_id,
		"target_zone": target_zone,
		"start_rect": _card_motion_rect(proxy),
		"mid_rect": Rect2(),
		"end_rect": Rect2(),
		"target_rect": target_rect,
		"projection_counts": _last_projection.duplicate(true),
		"duration_ms": int(round(duration * 1000.0)),
		"privacy_class": "OWNER_PRIVATE",
	}
	if duration <= 0.0:
		proxy.position = end_position
		proxy.scale = Vector2(0.44, 0.44)
		proxy.rotation = 0.0
		row["mid_rect"] = _card_motion_rect(proxy)
		_complete_motion(proxy, receipt_id, cue_id, row, generation)
		return
	var midpoint := (start_position + end_position) * 0.5
	if not _reduced_motion:
		midpoint.y -= minf(72.0, absf(end_position.x - start_position.x) * 0.16 + 22.0)
	var tween := create_tween()
	_owned_tweens[receipt_id] = tween
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(proxy, "position", midpoint, duration * 0.48)
	tween.parallel().tween_property(proxy, "scale", Vector2(1.04, 1.04), duration * 0.48)
	tween.parallel().tween_property(proxy, "rotation", deg_to_rad(4.0), duration * 0.48)
	tween.tween_callback(func() -> void:
		if generation == _presentation_generation and is_instance_valid(proxy):
			row["mid_rect"] = _card_motion_rect(proxy)
	)
	tween.tween_property(proxy, "position", end_position, duration * 0.52)
	tween.parallel().tween_property(proxy, "scale", Vector2(0.44, 0.44), duration * 0.52)
	tween.parallel().tween_property(proxy, "rotation", 0.0, duration * 0.52)
	tween.parallel().tween_property(proxy, "modulate", Color(1.0, 1.0, 1.0, 0.12), duration * 0.52)
	tween.tween_callback(_complete_motion.bind(proxy, receipt_id, cue_id, row, generation))


func _card_motion_rect(proxy: Control) -> Rect2:
	return proxy.get_global_transform() * Rect2(Vector2.ZERO, proxy.size)


func _run_shuffle_motion(
	receipt_id: String,
	receipt: Dictionary,
	duration: float,
	generation: int
) -> void:
	if generation != _presentation_generation:
		return
	var target := draw_anchor_global_rect()
	if not target.has_area():
		_target_zone_mismatch_count += 1
		if _draw_after_shuffle.has(receipt_id):
			# Retire the paired director receipt without inventing visible motion.
			animation_finished.emit(receipt_id, "DECK_SHUFFLE")
			if generation != _presentation_generation:
				return
			_resume_draw_after_shuffle(receipt_id)
		return
	_active_animations[receipt_id] = "DECK_SHUFFLE"
	_refresh_labels()
	var left := _build_card_back_proxy()
	var right := _build_card_back_proxy()
	_animation_layer.add_child(left)
	_animation_layer.add_child(right)
	for proxy in [left, right]:
		proxy.size = PROXY_SIZE
		proxy.pivot_offset = PROXY_SIZE * 0.5
		proxy.global_position = target.get_center() - PROXY_SIZE * 0.5
	if left.is_visible_in_tree() and right.is_visible_in_tree():
		animation_started.emit(receipt_id, "DECK_SHUFFLE")
		if generation != _presentation_generation:
			return
	var row := {
		"receipt_id": receipt_id,
		"cue_id": "DECK_SHUFFLE",
		"target_zone": "draw_pile",
		"start_rect": left.get_global_rect(),
		"mid_rect": Rect2(),
		"end_rect": Rect2(),
		"target_rect": target,
		"projection_counts": _last_projection.duplicate(true),
		"authority_receipt": receipt.duplicate(true),
		"duration_ms": int(round(duration * 1000.0)),
		"privacy_class": "OWNER_PRIVATE_CARD_BACK_ONLY",
	}
	if duration <= 0.0:
		row["mid_rect"] = _card_motion_rect(left).merge(_card_motion_rect(right))
		_finish_shuffle(left, right, receipt_id, row, generation)
		return
	var spread := 22.0 if not _reduced_motion else 5.0
	var tween := create_tween()
	_owned_tweens[receipt_id] = tween
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(left, "position:x", left.position.x - spread, duration * 0.32)
	tween.parallel().tween_property(right, "position:x", right.position.x + spread, duration * 0.32)
	tween.tween_callback(func() -> void:
		if generation == _presentation_generation and is_instance_valid(left) and is_instance_valid(right):
			row["mid_rect"] = left.get_global_rect().merge(right.get_global_rect())
	)
	tween.tween_property(left, "position:x", left.position.x, duration * 0.34)
	tween.parallel().tween_property(right, "position:x", right.position.x, duration * 0.34)
	tween.tween_property(left, "modulate:a", 0.0, duration * 0.34)
	tween.parallel().tween_property(right, "modulate:a", 0.0, duration * 0.34)
	tween.tween_callback(func() -> void:
		if generation != _presentation_generation:
			return
		_finish_shuffle(left, right, receipt_id, row, generation)
	)


func _finish_shuffle(
	left: Control, right: Control, receipt_id: String, row: Dictionary, generation: int
) -> void:
	if generation != _presentation_generation:
		return
	row["end_rect"] = _card_motion_rect(left).merge(_card_motion_rect(right))
	_owned_tweens.erase(receipt_id)
	left.queue_free()
	right.queue_free()
	_active_animations.erase(receipt_id)
	_append_evidence(row)
	_refresh_labels()
	animation_finished.emit(receipt_id, "DECK_SHUFFLE")
	if generation != _presentation_generation:
		return
	if _draw_after_shuffle.has(receipt_id):
		left.hide()
		right.hide()
		_resume_draw_after_shuffle(receipt_id)


func _complete_motion(
	proxy: Control,
	receipt_id: String,
	cue_id: String,
	row: Dictionary,
	generation: int
) -> void:
	if generation != _presentation_generation:
		return
	_owned_tweens.erase(receipt_id)
	if is_instance_valid(proxy):
		row["end_rect"] = _card_motion_rect(proxy)
		if cue_id == "CARD_DRAW" and _shuffle_after_draw_prefix.has(_draw_child_parent.get(receipt_id)):
			proxy.hide()
		proxy.queue_free()
	_active_animations.erase(receipt_id)
	_append_evidence(row)
	if cue_id == "CARD_DRAW":
		_complete_draw_child(receipt_id)
		return
	animation_finished.emit(receipt_id, cue_id)


func _complete_draw_child(child_receipt_id: String) -> void:
	if not _draw_child_parent.has(child_receipt_id):
		return
	var parent_receipt_id := str(_draw_child_parent.get(
		child_receipt_id, ""
	))
	_draw_child_parent.erase(child_receipt_id)
	_draw_child_finish_count += 1
	if not _draw_batch_remaining.has(parent_receipt_id):
		return
	var remaining := maxi(
		0,
		int(_draw_batch_remaining.get(parent_receipt_id, 0)) - 1
	)
	if remaining > 0:
		_draw_batch_remaining[parent_receipt_id] = remaining
		var plan := _shuffle_after_draw_prefix.get(parent_receipt_id, {}) as Dictionary
		if not plan.is_empty() and remaining == int(plan.post_shuffle_draw_count):
			_shuffle_after_draw_prefix.erase(parent_receipt_id)
			_schedule_paired_shuffle(plan)
		return
	_draw_batch_remaining.erase(parent_receipt_id)
	_started_draw_batches.erase(parent_receipt_id)
	_draw_batch_finish_count += 1
	animation_finished.emit(parent_receipt_id, "CARD_DRAW")


func _complete_empty_draw_batch(parent_receipt_id: String, generation: int) -> void:
	if generation != _presentation_generation:
		return
	if not _draw_batch_remaining.has(parent_receipt_id):
		return
	if int(_draw_batch_remaining.get(parent_receipt_id, -1)) != 0:
		return
	_draw_batch_remaining.erase(parent_receipt_id)
	_draw_batch_finish_count += 1
	animation_finished.emit(parent_receipt_id, "CARD_DRAW")


func _append_evidence(row: Dictionary) -> void:
	_evidence.append(row.duplicate(true))
	while _evidence.size() > EVIDENCE_LIMIT:
		_evidence.pop_front()


func _build_card_proxy(card_projection: Dictionary) -> Control:
	var card := InteractiveCardFaceScene.instantiate() as Control
	if card == null or not card.has_method("configure"):
		return _build_card_back_proxy()
	var payload := card_projection.duplicate(true)
	payload["projection_role"] = "owner_private_animation_proxy"
	var fallback_transfer := tr("区域转移", &"deck_zones")
	var presentation := {
		"name": _card_label(card_projection, true),
		"effect": str(card_projection.get(
			"short_effect",
			card_projection.get("effect", fallback_transfer)
		)),
		"type": tr(str(card_projection.get("card_type", "卡牌")), &"deck_zones"),
		"rank": "L%d" % maxi(1, int(card_projection.get("level", 1))),
		"cost": str(card_projection.get("cost", "")),
		"kind": str(card_projection.get("card_kind", "normal_card")),
		"route": str(card_projection.get("primary_color", "")),
		"accent": Color("#7ee7c6"),
		"presentation": "transition_proxy",
		"summary": str(card_projection.get("short_effect", fallback_transfer)),
		"disabled": true,
		"keywords_authoritative": true,
		"keywords": [],
		"illustration_key": str(card_projection.get("illustration_key", "")),
		"card_frame_key": str(card_projection.get("card_frame_key", "card.frame.standard")),
		"tooltip": "",
	}
	card.call("configure", payload, presentation, false)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.z_index = 220
	return card


func _build_card_back_proxy() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 220
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#263445")
	style.border_color = Color("#68b5d6")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	var pattern := TextureRect.new()
	pattern.texture = PRESENTATION_ASSET_CATALOG.resource_for_asset_key(&"card.back.normal") as Texture2D
	pattern.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pattern.stretch_mode = TextureRect.STRETCH_TILE
	pattern.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	pattern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(pattern)
	return panel


func _refresh_labels() -> void:
	if is_instance_valid(_draw_count):
		_draw_count.text = tr("抽牌堆 %d", &"deck_zones") % int(_last_projection.get("draw_pile_count", 0))
	if is_instance_valid(_discard_count):
		_discard_count.text = tr("弃牌堆 %d", &"deck_zones") % int(_last_projection.get("discard_count", 0))
	if not is_instance_valid(_recent_event) or not is_instance_valid(_shuffle_status):
		return
	if not _last_added_verb_key.is_empty() and not _last_added_card_projection.is_empty():
		var verb := tr(_last_added_verb_key, &"deck_zones")
		var zone := tr(_zone_label(_last_added_destination), &"deck_zones")
		_last_added_name = _card_label(_last_added_card_projection, true)
		_last_added_route = tr("%s → %s", &"deck_zones") % [verb, zone]
		_last_added_label = tr("%s %s → %s", &"deck_zones") % [verb, _last_added_name, zone]
	var shuffle := tr("洗牌中", &"deck_zones") if "DECK_SHUFFLE" in _active_animations.values() else tr("牌库就绪", &"deck_zones")
	var message := tr("等待取得卡牌", &"deck_zones") if _last_added_name.is_empty() else _last_added_label
	var font := _recent_event.get_theme_font("font")
	var width := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, _recent_event.get_theme_font_size("font_size")).x
	var split := not _last_added_name.is_empty() and _recent_event.size.x > 0.0 and width > _recent_event.size.x
	_shuffle_status.text = tr("%s · %s", &"deck_zones") % [shuffle, _last_added_route] if split else shuffle
	_recent_event.text = _last_added_name if split else message
	_recent_event.tooltip_text = message


func _private_facts(snapshot: Dictionary) -> Dictionary:
	return (
		(snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {})
		as Dictionary
	)


func _normalized_zone(zone: String) -> String:
	var value := zone.to_lower()
	return {
		"personal_discard": "discard",
		"discard_pile": "discard",
		"deck": "draw_pile",
		"player_deck": "draw_pile",
	}.get(value, value) as String


func _zone_label(zone: String) -> String:
	return {
		"draw_pile": "抽牌堆",
		"discard": "弃牌堆",
		"hand": "手牌",
		"commodity_inventory": "商品库存",
	}.get(_normalized_zone(zone), "个人牌区") as String


func _card_label(card: Dictionary, received_name := false) -> String:
	var card_definition_id := str(card.get("card_definition_id", "")).strip_edges()
	var definition_id := str(card.get("definition_id", "")).strip_edges()
	if not card_definition_id.is_empty() and not definition_id.is_empty() \
			and card_definition_id != definition_id:
		return tr("卡牌身份待核对", &"deck_zones") if received_name else "卡牌身份待核对"
	var stable_id := card_definition_id if not card_definition_id.is_empty() else definition_id
	if not stable_id.is_empty():
		var public_card := PublicCardProjection.project(stable_id)
		if bool(public_card.get("valid", false)):
			if received_name:
				return tr("%s·%s %s", &"deck_zones") % [
					tr(str(public_card.get("industry_label", "")), &"public_action_feed"),
					tr(str(public_card.get("family_name", ""))), str(public_card.get("rank_label", "")),
				]
			return "%s·%s %s" % [
				str(public_card.get("industry_label", "")),
				str(public_card.get("family_name", "")),
				str(public_card.get("rank_label", "")),
			]
	if received_name:
		if stable_id in PRESENTATION_ASSET_CATALOG.ranked_active_commodity_card_ids():
			var family := stable_id.get_slice(".rank_", 0)
			var index := PRESENTATION_ASSET_CATALOG.active_commodity_family_ids.find(family)
			if index >= 0 and index < PRESENTATION_ASSET_CATALOG.active_commodity_ids.size():
				return tr(PRESENTATION_ASSET_CATALOG.active_commodity_ids[index], &"deck_zones")
		return tr("卡牌", &"deck_zones")
	for field_name in ["name", "title", "card_name"]:
		var value := str(card.get(field_name, "")).strip_edges()
		if not value.is_empty():
			return value
	return "卡牌"


func _duration(full_seconds: float) -> float:
	if _instant_test_mode:
		return 0.0
	return REDUCED_SECONDS if _reduced_motion else full_seconds


func _receipt_rect(receipt: Dictionary, field_name: String) -> Rect2:
	var value: Variant = receipt.get(field_name, Rect2())
	return value as Rect2 if value is Rect2 else Rect2()
