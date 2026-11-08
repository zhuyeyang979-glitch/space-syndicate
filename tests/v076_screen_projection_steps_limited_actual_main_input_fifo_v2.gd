extends "res://tests/v076_screen_projection_steps_limited_actual_main_input_fifo.gd"
# E-only v2 limited leaf. NOT PARSED / NOT RUN / NOT A PASS.
# Original full draft and limited v1 are immutable.
# Only native adapter instance identity is mapped in detached CROSS-MAIN
# source comparisons after exact native-object proof in every source callback.
# Per-context source->Flow full raw byte equality remains in inherited paired case.
const V2_ADAPTER_SCRIPT := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const V2_NATIVE_IDENTITY_FIELDS := [
	"viewer_id", "adapter_instance_id", "input_generation",
	"projection_fingerprint", "map_fingerprint",
]
const V2_SOURCE_BINDINGS := {
	"res://scripts/ui/v075/v075_sample_game_screen.gd": "B8CE3180ACA0BBB85777545BEE6205F202834945146954B9A5474D6E3673E948",
	"res://scripts/ui/v074/v074_sample_game_screen.gd": "04D0B8E6E47240028A0EE3CAC73BF163B4BCD2C3FE9778E9B216F58B412994B2",
	"res://scripts/v075_runtime/v075_application_flow.gd": "E190DD4DEAD4CBA8A26DEE14A6DC6356BB1D3C8625FAF523CE7D944F60DC3293",
	"res://tests/fixtures/v076_screen_steps_native_authority_capture.gd": "3837E3B7FF766C8C4F8D2AD9CF40895053810DD06B5E003741714ADC452D9ED8",
	"res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "7A56258918F0A53D8FDEC75D063F5F44EC143AE391B3B78D5442F4F517173605",
}

func _source_bindings_ready() -> bool:
	# Explicit current five-source pins; never inherit the old FD460 Screen pin.
	for path: String in V2_SOURCE_BINDINGS:
		if not FileAccess.file_exists(path):
			_expect(false, "required v2 source missing: " + path)
			return false
		var hashing := HashingContext.new()
		hashing.start(HashingContext.HASH_SHA256)
		hashing.update(FileAccess.get_file_as_bytes(path))
		if hashing.finish().hex_encode().to_upper() != str(V2_SOURCE_BINDINGS[path]):
			_expect(false, "exact v2 source binding mismatch: " + path)
			return false
	return true

func _record_source(snapshot: Dictionary, ctx: Dictionary) -> void:
	var identity: Dictionary = snapshot.get("map_player_read_model_identity", {}) as Dictionary
	var viewer: String = str(snapshot.get("viewer_id", ""))
	var owner: Node = ctx["owner"]
	var adapters: Dictionary = owner.get("_player_map_adapters") as Dictionary
	var adapter: Object = adapters.get(viewer) as Object
	_expect(identity.size() == V2_NATIVE_IDENTITY_FIELDS.size(),
		"source native map identity keeps its complete five-field shape")
	for field: String in V2_NATIVE_IDENTITY_FIELDS:
		_expect(identity.has(field), "source identity includes native field " + field)
	_expect(not viewer.is_empty() and str(identity.get("viewer_id", "")) == viewer,
		"source identity belongs to actual native viewer")
	_expect(is_instance_valid(adapter) and adapter.get_script() == V2_ADAPTER_SCRIPT,
		"source uses the actual Owner native map adapter object and script")
	if is_instance_valid(adapter) and adapter.get_script() == V2_ADAPTER_SCRIPT:
		var native_identity: Dictionary = adapter.call("read_model_identity") as Dictionary
		_expect(identity == native_identity, "source complete identity equals actual adapter readonly identity")
		_expect(str(identity.get("adapter_instance_id", "")) == str(adapter.get_instance_id()),
			"source adapter instance ID equals actual native get_instance_id")
		ctx["v2_native_identity_proof_count"] = int(ctx.get("v2_native_identity_proof_count", 0)) + 1
	# Keep all original raw source bytes and detached full snapshots.
	super._record_source(snapshot, ctx)

func _paired_case(enabled: bool) -> Dictionary:
	# All original per-context source->Flow raw bytes, authority, head/FIFO,
	# complete current hand and final widget checks execute first without mapping.
	var result: Dictionary = await super._paired_case(enabled)
	if result.is_empty():
		return result
	var raw_sources: Array = result["sources"] as Array
	var mapped_sources: Array = []
	_expect(raw_sources.size() == PAIRS * 2, "v2 maps exactly the original 24 native source DTOs")
	for raw_source: PackedByteArray in raw_sources:
		mapped_sources.append(_cross_main_native_source_copy(raw_source))
	# Only the cross-Main returned comparison copy changes. Raw per-context
	# source evidence and every raw Source->Flow oracle remain untouched.
	result["sources"] = mapped_sources
	_evidence.append({"case": "v2 cross-Main source identity mapping", "enabled": enabled,
		"source_count": raw_sources.size(),
		"mapped_field": "map_player_read_model_identity.adapter_instance_id",
		"other_native_identity_fields_preserved": [
			"viewer_id", "input_generation", "projection_fingerprint", "map_fingerprint"],
		"per_context_source_to_flow_raw_bytes_preserved": true})
	return result

func _cross_main_native_source_copy(raw_source: PackedByteArray) -> PackedByteArray:
	var decoded: Variant = bytes_to_var(raw_source)
	_expect(decoded is Dictionary, "cross-Main source is a complete detached native DTO")
	if not (decoded is Dictionary):
		return raw_source
	var detached: Dictionary = decoded as Dictionary
	var identity: Dictionary = detached.get("map_player_read_model_identity", {}) as Dictionary
	_expect(identity.size() == V2_NATIVE_IDENTITY_FIELDS.size()
		and identity.has("adapter_instance_id"), "cross-Main source has complete native identity")
	if not identity.has("adapter_instance_id"):
		return raw_source
	var original_identity: Dictionary = identity.duplicate(true)
	identity["adapter_instance_id"] = "__PROVEN_ACTUAL_NATIVE_ADAPTER_INSTANCE__"
	for field: String in V2_NATIVE_IDENTITY_FIELDS:
		if field != "adapter_instance_id":
			_expect(identity.get(field) == original_identity.get(field),
				"cross-Main mapping preserves native identity " + field)
	# Prove no sibling DTO field changed, including every authority/readset.
	var untouched: Dictionary = bytes_to_var(raw_source) as Dictionary
	for field: Variant in untouched:
		if str(field) != "map_player_read_model_identity":
			_expect(detached[field] == untouched[field], "cross-Main mapping preserves complete DTO field " + str(field))
	_expect(detached.size() == untouched.size(), "cross-Main mapping neither removes nor adds DTO fields")
	return var_to_bytes(detached)

func _selection_contract(screen: Node) -> Dictionary:
	var result: Dictionary = super._selection_contract(screen)
	# V073 declares _selected_region_id; current V075 declares both actual
	# facility context fields. Do not invent an absent _selected_slot_id.
	result["_selected_region_id"] = screen.get("_selected_region_id")
	result["_v076_facility_target_context"] = (screen.get("_v076_facility_target_context") as Dictionary).duplicate(true)
	result["_v076_facility_target_generation"] = screen.get("_v076_facility_target_generation")
	return result

func _input_and_view_probe(ctx: Dictionary, option: Dictionary) -> void:
	var screen: Control = ctx["screen"]
	var flow: Node = ctx["flow"]
	var before: PackedByteArray = _authority_bytes(ctx)
	var source: PackedByteArray = var_to_bytes(screen.get("_v075_snapshot"))
	var selection: PackedByteArray = var_to_bytes(_selection_contract(screen))
	var message_count: int = (ctx["messages"] as Array).size()
	var hand: Node = screen.get("_hand_rail") as Node
	_expect(hand != null and not hand.get_children().is_empty(), "current actual hand exists")
	if hand != null:
		for child: Node in hand.get_children():
			if not child.has_method("payload") or not child.has_method("debug_snapshot"):
				continue
			var card: Control = child as Control
			var face_state: Dictionary = card.call("debug_snapshot") as Dictionary
			_expect(bool(face_state.get("disabled", false)) and not bool(face_state.get("draggable", true)),
				"current real CardFace disabled and nondraggable")
			_expect(card.call("_get_drag_data", Vector2.ONE) == null, "actual Face drag payload null")
			var payload: Dictionary = card.call("payload") as Dictionary
			screen.call("_on_hand_card_activated", payload)
			screen.call("_on_hand_card_dragged", payload)
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = Vector2.ONE * 4.0
			var face: Control = card.call("card_face") as Control
			if face != null:
				face.call("_gui_input", click)
			click.position = screen.get_global_transform_with_canvas().affine_inverse() * card.get_global_rect().get_center()
			screen.call("_input", click)
			var motion := InputEventMouseMotion.new()
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			motion.position = click.position + Vector2(20.0, 0.0)
			motion.relative = Vector2(20.0, 0.0)
			screen.call("_input", motion)
			click.pressed = false
			var arrangement: Node = screen.get("_central_public_action_arrangement") as Node
			if arrangement != null:
				var drop_rect: Rect2 = arrangement.call("drag_drop_rect")
				if drop_rect.has_area():
					click.position = screen.get_global_transform_with_canvas().affine_inverse() * drop_rect.get_center()
			screen.call("_input", click)
			screen.call("_on_central_card_drop_requested", payload)
	var region_before: String = str(screen.get("_selected_region_id"))
	var context_before: PackedByteArray = var_to_bytes(screen.get("_v076_facility_target_context"))
	screen.call("_handle_region_selection", str(option.get("target_region_id", "")), "planet_map")
	_expect(str(screen.get("_selected_region_id")) == region_before
		and var_to_bytes(screen.get("_v076_facility_target_context")) == context_before,
		"actual held region callback preserves selected region and native view context")
	screen.call("_queue_option_binding", option.duplicate(true), "planet_map")
	_expect(str(screen.get("_selected_region_id")) == region_before
		and var_to_bytes(screen.get("_v076_facility_target_context")) == context_before,
		"actual held queue-option callback preserves selected region and native view context")
	screen.call("_confirm_current_action")
	var confirm: Button = screen.get("_current_action_confirm_button") as Button
	_expect(confirm != null and confirm.disabled, "fixed target confirm disabled while held")
	_expect(var_to_bytes(_selection_contract(screen)) == selection, "manual drag/Face/target/confirm leave selection unchanged")
	_expect((ctx["messages"] as Array).size() == message_count, "held paths emit no gameplay/rejection messages")
	_expect(var_to_bytes(screen.get("_v075_snapshot")) == source and _authority_bytes(ctx) == before,
		"all held input probes preserve complete source DTO and native authority")
	var seq: int = int(flow.call("current_bounded_ui_publication_sequence", screen))
	root.size = Vector2i(1152, 720)
	await _frames(2)
	root.size = VIEWPORT
	await _frames(2)
	_expect(int(flow.call("current_bounded_ui_publication_sequence", screen)) == seq
		and bool((screen.call("screen_projection_steps_snapshot") as Dictionary).get("pending", false)),
		"actual resize cannot complete/cancel held event")
	var modal: Control = (ctx["screen"] as Node).get_node_or_null(
		"OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay") as Control
	_expect(modal != null, "actual authored modal exists")
	if modal != null:
		var previous: bool = modal.visible
		modal.visible = true
		await _frames(1)
		modal.visible = previous
		await _frames(1)
	var coach: Node = screen.get("_coach_marks") as Node
	_expect(coach != null and coach.has_method("restart_from_settings"), "real Coach view API exists")
	if coach != null:
		coach.call("restart_from_settings")
		await _frames(1)
		var close: Button = coach.get_node_or_null("%CoachClose") as Button
		_expect(close != null, "actual CoachClose exists")
		if close != null:
			close.emit_signal("pressed")
		await _frames(3)
	_expect(int(flow.call("current_bounded_ui_publication_sequence", screen)) == seq,
		"modal and Coach close fence never retire current head")
	_expect(_authority_bytes(ctx) == before, "resize/modal/Coach view operations preserve native authority")


