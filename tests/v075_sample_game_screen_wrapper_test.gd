extends SceneTree

const ScreenScene := preload(
	"res://scenes/ui/v075/V075SampleGameScreen.tscn"
)
const Bench := preload(
	"res://scripts/tools/v075/v075_combat_player_surface_bench.gd"
)
const ProjectionAdapter := preload(
	"res://scripts/v075/player/v075_combat_projection_adapter.gd"
)
const PresentationIdentity := preload(
	"res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd"
)


class FakeFlow:
	extends Node

	var issued: Array[Dictionary] = []
	var composition_debug: Dictionary = {"runtime": {}}
	var planet_map_view_payload_call_count := 0
	var _sequence := 0

	func issue_intent(
		intent_kind: String,
		parameters: Dictionary = {}
	) -> Dictionary:
		_sequence += 1
		var intent := {
			"schema": "V075ApplicationIntentV1",
			"intent_id": "test.intent.%03d" % _sequence,
			"intent_kind": intent_kind,
			"ruleset_id": "v0.7.5",
			"parameters": parameters.duplicate(true),
		}
		issued.append(intent.duplicate(true))
		return intent

	func debug_snapshot() -> Dictionary:
		return composition_debug.duplicate(true)

	func planet_map_view_payload(
		_selected_card_id: String,
		_selected_region_id: String
	) -> Dictionary:
		planet_map_view_payload_call_count += 1
		return {}


var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var screen := ScreenScene.instantiate() as V075SampleGameScreen
	root.add_child(screen)
	await process_frame
	_assert_bound_facility_map_hint(screen)
	var flow := FakeFlow.new()
	flow.set_meta("v075_isolated_preview_flow", true)
	root.add_child(flow)
	var emitted: Array[Dictionary] = []
	var synchronous_military_receipt := {"enabled": false}
	screen.application_intent_requested.connect(
		func(intent: Dictionary) -> void:
			emitted.append(intent.duplicate(true))
			if (
				bool(synchronous_military_receipt.get("enabled", false))
				and str(intent.get("intent_kind", "")) == "combat.mission.select"
			):
				screen.apply_owner_private_receipt({
					"schema": "V076OwnerPrivateMilitaryApplicationReceiptV1",
					"receipt_scope": "owner_private",
					"owner_player_id": "player.local",
					"receipt_id": str(intent.get("intent_id", "")),
					"accepted": false,
					"reason_code": "military_actor_or_runtime_invalid",
				})
	)
	screen.bind_application_flow(
		flow,
		{
			"ruleset_id": "v0.7.5",
			"viewer_player_id": "player.local",
		},
		{
			"combat": {
				"private_skill_intent_kind": "combat.skill.request",
				"military_intent_kind": "combat.mission.select",
			},
		}
	)
	var combat_status := screen.get_node("%Status") as Label
	_expect(
		combat_status != null
		and combat_status.text == screen.tr("等待战斗投影", &"combat_status")
		and not combat_status.text.contains("player."),
		"bound combat status keeps the internal viewer id out of player copy"
	)
	_expect(
		str(screen.call("_final_settlement_public_title", {
			"winner_player_id": "player.secret",
			"standings": [{
				"player_id": "player.secret",
				"display_name": "公开胜者",
			}],
		})) == ("Final results · 公开胜者 wins" if TranslationServer.get_locale().get_slice("_", 0) == "en" else "终局结算 · 公开胜者 获胜"),
		"settlement title resolves the immutable public winner name"
	)
	var private_title_probes: Array[Dictionary] = [
		{
			"winner_player_id": "player.secret",
			"standings": [{"player_id": "player.secret", "display_name": ""}],
		},
		{
			"winner_player_id": "player.secret",
			"standings": [{"player_id": "player.secret"}],
		},
		{
			"winner_player_id": "player.secret",
			"standings": [{
				"player_id": "player.secret",
				"display_name": "player.secret",
			}],
		},
		{
			"winner_player_id": "player.secret",
			"standings": [{
				"player_id": "player.secret",
				"display_name": "player.public_alias",
			}],
		},
		{
			"winner_player_id": "player.secret",
			"standings": [{"player_id": "player.other", "display_name": "AI 1"}],
		},
	]
	for private_title_probe in private_title_probes:
		_expect(
			str(screen.call(
				"_final_settlement_public_title",
				private_title_probe
			)) == ("Final results" if TranslationServer.get_locale().get_slice("_", 0) == "en" else "终局结算"),
			"settlement title falls back without exposing a private player id"
		)

	await _assert_owned_monster_switch()
	await _assert_ranking_player_information()
	await _assert_settled_desk_guidance()

	var authority := Bench.make_authority_snapshot()
	var projection := ProjectionAdapter.new().project_for_viewer(
		authority,
		"player.local"
	)
	var region_military_option: Dictionary = {}
	var monster_military_option: Dictionary = {}
	for option_variant in projection.get("military_task_options", []) as Array:
		var projected_option := option_variant as Dictionary
		if str(projected_option.get("task_kind", "")) == "assault_region":
			region_military_option = projected_option.duplicate(true)
		elif str(projected_option.get("task_kind", "")) == "assault_monster":
			monster_military_option = projected_option.duplicate(true)
	screen.apply_snapshot({
		"ruleset_id": "v0.7.5",
		"phase": "batch_active",
		"match_started": false,
		"combat_player_projection": projection,
	})
	await process_frame
	var debug := screen.combat_debug_snapshot()
	var planet_title := screen.get_node(
		"RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetHudRow/PlanetTitle"
	) as Label
	_expect(
		planet_title.text == "动态星球",
		"production wrapper removes inherited V0.7.4 planet chrome"
	)
	_expect(
		str(screen.acceptance_state.get("ruleset_id", "")) == "v0.7.5",
		"wrapper accepts a V0.7.5 snapshot while preserving the V0.7.4 base"
	)
	_expect(
		int(debug.get("projection_count", 0)) == 1
		and bool(debug.get("application_flow_bound", false))
		and str(debug.get("presentation_source_mode", ""))
			== "isolated_preview",
		"application-flow snapshot reaches the combat surface"
	)
	var surface_debug := debug.get("surface", {}) as Dictionary
	var dock_debug := surface_debug.get("owner_skill_dock", {}) as Dictionary
	_expect(
		int(dock_debug.get("skill_card_count", 0)) == 4
		and int(surface_debug.get("military_task_button_count", 0)) == 2,
		"owner surface keeps four private skills and two military actions"
	)

	# Monster cards must use the combat legal-action projection directly. The
	# inherited map rail is reserved for facility bindings and must not consume
	# a monster mode selection.
	screen.apply_snapshot({
		"ruleset_id": "v0.7.5",
		"phase": "submission",
		"match_started": false,
		"legal_actions": [_monster_mode_binding_fixture()],
		"personal_dbg": {"facts": {"hand": []}},
		"combat_player_projection": projection,
	})
	screen.call("_on_hand_card_activated", {
		"instance_id": "card.monster.local.01",
		"definition_id": "monster.spore_tide_emperor.life.rank_1",
		"card_type": "monster.spore_tide_emperor",
		"primary_color": "life",
	})
	await process_frame
	var mode_choices := screen.get_node(
		"OverlayLayer/RegionPopup/Center/Panel/Rows/RegionPopupTargetChoices"
	) as VBoxContainer
	var first_mode_row := mode_choices.get_child(0) as HBoxContainer
	_expect(
		mode_choices.get_child_count() == 4
		and first_mode_row != null
		and (first_mode_row.get_child(1) as Button).text == "部署新怪兽",
		"monster hand selection exposes four explicit mode rows"
	)
	(first_mode_row.get_child(1) as Button).pressed.emit()
	await process_frame
	var current_action_confirm := screen.find_child(
		"CurrentActionConfirmButton",
		true,
		false
	) as Button
	_expect(
		current_action_confirm != null and not current_action_confirm.disabled,
		"monster mode selection exposes an enabled fixed confirmation button"
	)
	current_action_confirm.pressed.emit()
	await process_frame
	var monster_queue_intent: Dictionary = {}
	if not emitted.is_empty():
		monster_queue_intent = emitted.back().duplicate(true)
	_expect(
		str(monster_queue_intent.get("intent_kind", "")) == "card.queue"
		and str((monster_queue_intent.get("parameters", {}) as Dictionary).get(
			"target_slot_id",
			""
		)) == "combat.monster.deploy_new.region.01",
		"monster mode uses the normal card queue intent without map resolution"
	)
	# FakeFlow emits no authority receipt. Close this exact fixture request with
	# the same rejected presentation DTO shape used by ApplicationFlow, so the
	# production single-flight guard is not bypassed or left artificially open.
	screen.apply_receipt({
		"schema": "V075ApplicationReceiptV1",
		"accepted": false,
		"reason_code": "wrapper_fixture_rejected",
		"intent_id": str(monster_queue_intent.get("intent_id", "")),
		"intent_kind": "card.queue",
		"ruleset_id": "v0.7.5",
	})
	await process_frame
	_expect(
		not bool((screen.combat_debug_snapshot().get(
			"human_playability",
			{}
		) as Dictionary).get("action_submission_pending", true)),
		"matching card-queue fixture receipt clears pending before combat input"
	)

	var surface := screen.find_child(
		"CombatSurface",
		true,
		false
	) as V075CombatPlayerSurface
	var map_view := screen.get_node(
		"RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/"
		+ "PlanetStageViewport/MapHost/PlanetMapView"
	) as Control
	var map_districts: Array = []
	var map_centers := {
		"region.04": Vector2(160.0, 190.0),
		"region.07": Vector2(280.0, 300.0),
		"region.08": Vector2(390.0, 360.0),
		"region.10": Vector2(510.0, 430.0),
		"region.11": Vector2(620.0, 330.0),
		"region.14": Vector2(740.0, 470.0),
	}
	for region_id_variant in map_centers.keys():
		var region_id := str(region_id_variant)
		var center := map_centers.get(region_id) as Vector2
		map_districts.append({
			"region_id": region_id,
			"name": region_id,
			"center": center,
			"polygon": [
				center + Vector2(-30.0, -24.0),
				center + Vector2(30.0, -24.0),
				center + Vector2(30.0, 24.0),
				center + Vector2(-30.0, 24.0),
			],
			"terrain": "land",
			"terrain_class": "land",
			"legal_target": true,
			"products": [],
		})
	var map_palette: Array = []
	for _district in map_districts:
		map_palette.append(Color("#27485f"))
	map_view.call(
		"set_map",
		map_districts,
		1000.0,
		700.0,
		-1,
		map_palette,
		[],
		[],
		[],
		[],
		[],
		[],
		"",
		"all"
	)
	screen.apply_combat_projection(
		projection,
		"monster.tech.local.01"
	)
	await process_frame
	var map_projection_debug := screen.combat_debug_snapshot()
	_expect(
		int(map_projection_debug.get("combat_map_marker_count", 0)) == 2,
		"combat projection places both public monsters on the production map"
	)
	var emitted_before_invalid_identity := emitted.size()
	surface.private_target_selection_requested.emit(
		{
			"source_instance_id": "monster.tech.local.01",
			"skill_definition_id": "skill.tech.prism.l1",
			"target_binding": {
				"target_kind": "monster",
				"target_id": "monster.tech.local.01",
				"target_source_generation": 4,
			},
			"target_contract": {"target_kind": "self_source"},
		}
	)
	var missing_card_binding := region_military_option.duplicate(true)
	missing_card_binding.erase("card_action_binding")
	surface.military_mission_selected.emit(missing_card_binding)
	surface.private_target_selection_requested.emit(
		{
			"source_instance_id": "monster.tech.local.01",
			"source_generation": 3,
			"skill_definition_id": "skill.tech.prism.l1",
			"target_binding": {
				"target_kind": "monster",
				"target_id": "monster.tech.local.01",
				"target_source_generation": 3,
			},
			"target_contract": {"target_kind": "self_source"},
		}
	)
	var stale_monster_option := monster_military_option.duplicate(true)
	stale_monster_option["target_source_generation"] = 1
	surface.military_mission_selected.emit(stale_monster_option)
	await process_frame
	_expect(
		emitted.size() == emitted_before_invalid_identity,
		"missing or stale source/card/target binding produces no canonical submission"
	)
	surface.private_target_selection_requested.emit(
		{
			"source_instance_id": "monster.tech.local.01",
			"source_generation": 4,
			"skill_definition_id": "skill.tech.prism.l1",
			"target_binding": {
				"target_kind": "monster",
				"target_id": "monster.tech.local.01",
				"target_source_generation": 4,
			},
			"target_contract": {"target_kind": "self_source"},
		}
	)
	await process_frame
	var private_submission := (
		emitted[emitted.size() - 1]
		if not emitted.is_empty()
		else {}
	) as Dictionary
	var private_submission_id := str(private_submission.get("intent_id", ""))
	debug = screen.combat_debug_snapshot()
	_expect(
		not private_submission_id.is_empty()
		and bool(debug.get("private_skill_submission_pending", false))
		and not str(screen.get("_private_pending_id")).is_empty(),
		"private skill submission holds one correlated UI lease"
	)
	screen.apply_owner_private_receipt({
		"schema": "V075OwnerPrivateApplicationReceiptV1",
		"receipt_scope": "owner_private",
		"owner_player_id": "player.local",
		"intent_id": private_submission_id + ".wrong",
		"intent_kind": "combat.skill.request",
		"accepted": false,
		"reason_code": "private_skill_actor_or_runtime_invalid",
	})
	await process_frame
	debug = screen.combat_debug_snapshot()
	_expect(
		bool(debug.get("private_skill_submission_pending", false)),
		"wrong owner-private intent id cannot release the skill lease"
	)
	screen.apply_owner_private_receipt({
		"schema": "V075OwnerPrivateApplicationReceiptV1",
		"receipt_scope": "owner_private",
		"owner_player_id": "player.local",
		"intent_id": private_submission_id,
		"intent_kind": "combat.skill.request",
		"accepted": false,
		"reason_code": "private_skill_actor_or_runtime_invalid",
	})
	await process_frame
	debug = screen.combat_debug_snapshot()
	_expect(
		not bool(debug.get("private_skill_submission_pending", true))
		and str(screen.get("_private_pending_id")).is_empty(),
		"matching owner-private receipt releases the skill lease"
	)
	var emitted_before_military := emitted.size()
	surface.military_mission_selected.emit(region_military_option)
	surface.military_mission_selected.emit(region_military_option)
	await process_frame
	debug = screen.combat_debug_snapshot()
	_expect(
		emitted.size() == emitted_before_military + 1,
		"repeated military input cannot enqueue behind its pending lease"
	)
	var private_intent_count := 0
	var military_intent_count := 0
	for intent in emitted:
		match str(intent.get("intent_kind", "")):
			"combat.skill.request":
				private_intent_count += 1
				_expect(
					str(intent.get("combat_channel", "")) ==
						"private_instant_serial",
					"private skill intent uses the private serial channel"
				)
			"combat.mission.select":
				military_intent_count += 1
				_expect(
					str(intent.get("combat_channel", "")) == "private_direct_action",
					"military intent uses the V076 private direct-action channel"
				)
				_expect(
					str((intent.get("parameters", {}) as Dictionary).get(
						"option_id",
						""
					)) == "option.military.region.local",
					"military intent preserves the selected option identity"
				)
	_expect(
		private_intent_count == 1
		and military_intent_count == 1
		and int(debug.get("private_skill_intent_count", 0)) == 1
		and int(debug.get("military_intent_count", 0)) == 1,
		"surface intents are forwarded exactly once"
	)
	var military_submission := emitted[emitted.size() - 1] as Dictionary
	var military_id := str(military_submission.get("intent_id", ""))
	_expect(
		not military_id.is_empty()
		and str(screen.get("_military_pending_id")) == military_id
		and bool(debug.get("military_submission_pending", false))
		and bool((debug.get("human_playability", {}) as Dictionary).get(
			"action_submission_pending", false
		)),
		"military direct action holds one exact correlated UI lease"
	)
	for wrong_receipt in [
		{
			"owner_player_id": "player.other",
			"receipt_id": military_id,
			"intent_kind": "",
		},
		{
			"owner_player_id": "player.local",
			"receipt_id": military_id + ".wrong",
			"intent_kind": "combat.mission.select",
		},
		{
			"owner_player_id": "player.local",
			"receipt_id": military_id,
			"intent_kind": "combat.skill.request",
		},
	]:
		var wrong := wrong_receipt as Dictionary
		screen.apply_owner_private_receipt({
			"schema": "V076OwnerPrivateMilitaryApplicationReceiptV1",
			"receipt_scope": "owner_private",
			"owner_player_id": str(wrong.get("owner_player_id", "")),
			"receipt_id": str(wrong.get("receipt_id", "")),
			"intent_kind": str(wrong.get("intent_kind", "")),
			"accepted": false,
			"reason_code": "military_actor_or_runtime_invalid",
		})
		await process_frame
		_expect(
			str(screen.get("_military_pending_id")) == military_id
			and bool((screen.combat_debug_snapshot().get(
				"human_playability", {}
			) as Dictionary).get("action_submission_pending", false)),
			"wrong military owner, id, or nonempty kind preserves the lease"
		)
	screen.apply_owner_private_receipt({
		"schema": "V076OwnerPrivateMilitaryApplicationReceiptV1",
		"receipt_scope": "owner_private",
		"owner_player_id": "player.local",
		"receipt_id": military_id,
		"accepted": false,
		"reason_code": "military_actor_or_runtime_invalid",
	})
	await process_frame
	_expect(
		str(screen.get("_military_pending_id")).is_empty()
		and not bool((screen.combat_debug_snapshot().get(
			"human_playability", {}
		) as Dictionary).get("action_submission_pending", true)),
		"matching legacy empty-kind military DTO releases the exact lease"
	)

	# A second surface action proves exact transport cancellation.
	surface.military_mission_selected.emit(region_military_option)
	await process_frame
	var cancelled_submission := emitted[emitted.size() - 1] as Dictionary
	var cancelled_id := str(cancelled_submission.get("intent_id", ""))
	screen.apply_receipt({
		"schema": "V076BufferedApplicationInputV1",
		"authority_committed": false,
		"intent_id": cancelled_id,
		"intent_kind": "combat.mission.select",
	})
	screen.apply_receipt({
		"schema": "V076BufferedInputCancellationV1",
		"authority_committed": false,
		"intent_id": cancelled_id,
		"intent_kind": "combat.skill.request",
		"cancelled": true,
		"reason_code": "transport_cancelled",
	})
	_expect(
		str(screen.get("_military_pending_id")) == cancelled_id
		and (screen.get("_v076_buffered_action_context_by_intent") as Dictionary).has(
			cancelled_id
		),
		"wrong cancellation kind preserves the military lease and context"
	)
	screen.apply_receipt({
		"schema": "V076BufferedInputCancellationV1",
		"authority_committed": false,
		"intent_id": cancelled_id,
		"intent_kind": "combat.mission.select",
		"cancelled": true,
		"reason_code": "transport_cancelled",
	})
	await process_frame
	_expect(
		str(screen.get("_military_pending_id")).is_empty()
		and not (screen.get("_v076_buffered_action_context_by_intent") as Dictionary).has(
			cancelled_id
		)
		and not bool((screen.combat_debug_snapshot().get(
			"human_playability", {}
		) as Dictionary).get("action_submission_pending", true)),
		"matching transport cancellation releases only its military lease"
	)

	# A final action completes synchronously inside signal emission. This proves
	# the exact id exists before ApplicationFlow can return its owner-private DTO.
	synchronous_military_receipt["enabled"] = true
	surface.military_mission_selected.emit(region_military_option)
	synchronous_military_receipt["enabled"] = false
	await process_frame
	_expect(
		str(screen.get("_military_pending_id")).is_empty()
		and not bool((screen.combat_debug_snapshot().get(
			"human_playability", {}
		) as Dictionary).get("action_submission_pending", true)),
		"synchronous matching military final cannot strand the UI lease"
	)

	# Scoped cleanup must not release the other private combat lease.
	screen.call("_set_private_pending", true, "wrapper.private.lease")
	screen.set("_military_pending_id", "wrapper.military.lease")
	var lease_contexts := screen.get(
		"_v076_buffered_action_context_by_intent"
	) as Dictionary
	lease_contexts["wrapper.private.lease"] = {}
	lease_contexts["wrapper.military.lease"] = {}
	screen.call("_refresh_action_submission_pending")
	screen.call("_reset_military_pending")
	_expect(
		bool(screen.get("_private_pending"))
		and str(screen.get("_military_pending_id")).is_empty()
		and bool(screen.get("_action_submission_pending"))
		and lease_contexts.has("wrapper.private.lease")
		and not lease_contexts.has("wrapper.military.lease"),
		"military reset is scoped and preserves a coexisting private lease"
	)
	screen.call("_reset_private_pending")

	var receipt := {
		"combat_receipt_id": "wrapper.receipt.001",
		"event_kind": "monster_moved",
		"source_rank": 2,
		"movement_profile": "ground_trample",
		"start_region_id": "region.07",
		"destination_region_id": "region.14",
		"ordered_region_path": [
			"region.07",
			"region.10",
			"region.14",
		],
		"public_summary": "公开路径已结算",
	}
	var receipt_v2 := _v2(receipt, 0)
	var first_result := screen.apply_combat_receipt(receipt_v2)
	var duplicate_result := screen.apply_combat_receipt(
		receipt_v2.duplicate(true)
	)
	var after_receipt := screen.combat_debug_snapshot()
	_expect(
		bool(first_result.get("applied", false))
		and str(duplicate_result.get("reason_code", "")) ==
			"combat_presentation_receipt_duplicate",
		"combat receipt reaches the exact-once presentation consumer"
	)
	_expect(
		int(after_receipt.get("receipt_applied_count", 0)) == 1
		and int(after_receipt.get("receipt_duplicate_count", 0)) == 1
		and int(after_receipt.get("gameplay_mutation_count", -1)) == 0
		and int(after_receipt.get("rng_draw_delta", -1)) == 0,
		"presentation forwarding remains read-only"
	)
	var surface_after_receipt := after_receipt.get("surface", {}) as Dictionary
	_expect(
		bool(surface_after_receipt.get("presentation_asset_key_visible", false))
		and int(surface_after_receipt.get("presentation_animation_count", 0)) == 1,
		"public cue renders an asset key and a presentation pulse"
	)
	_expect(
		int(after_receipt.get("combat_map_trail_count", 0)) == 2
		and int(after_receipt.get("combat_map_callout_count", 0)) >= 1,
		"public movement receipt renders two production map trail segments"
	)
	var presentation_sequence := 1
	for sequence_receipt in [
		{
			"combat_receipt_id": "wrapper.receipt.002",
			"event_kind": "monster_trample_resolved",
			"source_instance_id": "monster.tech.local.01",
			"preferred_industry_color": "technology",
			"region_id": "region.10",
			"distance_milli_arc": 170,
			"region_damage_budget": 6,
			"allocated_damage": 2,
		},
		{
			"combat_receipt_id": "wrapper.receipt.003",
			"event_kind": "military_region_assault",
			"target_region_id": "region.14",
			"region_damage_budget": 12,
			"allocated_damage": 5,
			"military_tier": 2,
		},
		{
			"combat_receipt_id": "wrapper.receipt.004",
			"event_kind": "military_withdrawn",
			"target_region_id": "region.14",
			"military_tier": 2,
		},
	]:
		screen.apply_combat_receipt(
			_v2(sequence_receipt as Dictionary, presentation_sequence)
		)
		presentation_sequence += 1
	await process_frame
	var after_sequence := screen.combat_debug_snapshot()
	var sequence_surface := after_sequence.get("surface", {}) as Dictionary
	var presentation_history: Array = sequence_surface.get("presentation_history", [])
	_expect(
		int(after_sequence.get("combat_map_effect_count", 0)) == 2
		and int(after_sequence.get("combat_map_callout_count", 0)) >= 4,
		"trample, military attack and withdrawal remain visible in map layers"
	)
	_expect(
		int(sequence_surface.get("presentation_history_count", 0)) == 4
		and presentation_history.size() == 4
		and presentation_history[0] == "军队任务完成 · 已撤离并弃置"
		and presentation_history[1] == screen.tr("地区突击 · 共 %d 伤害", &"battle_window") % 5,
		"withdrawal appends to receipt history without erasing the attack cue"
	)

	# The public budget alone cannot supply a hit. A confirmed zero must also remain visible as a miss.
	for unconfirmed: Dictionary in [
		{"combat_receipt_id": "wrapper.receipt.005", "event_kind": "monster_trample_resolved", "region_id": "region.10", "region_damage_budget": 6},
		{"combat_receipt_id": "wrapper.receipt.006", "event_kind": "military_region_assault", "target_region_id": "region.14", "region_damage_budget": 12, "allocated_damage": 0},
	]:
		screen.apply_combat_receipt(_v2(unconfirmed, presentation_sequence))
		presentation_sequence += 1
	await process_frame
	var no_impact := screen.combat_debug_snapshot()
	var no_impact_history: Array = no_impact.surface.presentation_history
	_expect(int(no_impact.combat_map_effect_count) == int(after_sequence.combat_map_effect_count), "Budget-only trample and explicit zero assault add no map impacts")
	_expect(no_impact_history.size() >= 2 and no_impact_history[0] == screen.tr("未造成伤害") and no_impact_history[1] == screen.tr("已通过", &"player_table"), "No-damage and budget-only receipts keep distinct public outcomes")

	screen.apply_snapshot({
		"ruleset_id": "v0.7.5",
		"phase": "final_settlement",
		"match_started": false,
		"combat_player_projection": projection,
	})
	await process_frame
	var intents_before_terminal := private_intent_count + military_intent_count
	surface.private_target_selection_requested.emit(
		{
			"source_instance_id": "monster.tech.local.01",
			"source_generation": 4,
			"skill_definition_id": "skill.tech.prism.l1",
			"target_binding": {
				"target_kind": "monster",
				"target_id": "monster.tech.local.01",
				"target_source_generation": 4,
			},
			"target_contract": {"target_kind": "self_source"},
		}
	)
	await process_frame
	var terminal_debug := screen.combat_debug_snapshot()
	_expect(
		int(terminal_debug.get("private_skill_intent_count", 0)) == 1
		and intents_before_terminal == 2,
		"terminal combat rejects new private requests"
	)

	flow.composition_debug = _valid_runtime_acceptance_source()
	screen.apply_snapshot({
		"ruleset_id": "v0.7.5",
		"phase": "settled",
		"match_started": true,
	})
	await process_frame
	_expect(
		flow.planet_map_view_payload_call_count == 1,
		"settled started snapshot exercises the map payload contract once"
	)
	var runtime_acceptance := screen.acceptance_state.get(
		"runtime_acceptance_debug",
		{}
	) as Dictionary
	var expected_acceptance := _expected_runtime_acceptance_debug()
	_expect(
		runtime_acceptance == expected_acceptance
		and _same_variant_shape(runtime_acceptance, expected_acceptance),
		"settled acceptance debug is an exact closed and strictly typed whitelist"
	)
	_expect(
		not _contains_forbidden_acceptance_key(runtime_acceptance),
		"acceptance whitelist excludes runtime identifiers, receipts and payloads"
	)

	var invalid_sources: Array[Dictionary] = []
	var invalid_dictionary := _valid_runtime_acceptance_source()
	var invalid_dictionary_runtime := (
		invalid_dictionary["runtime"] as Dictionary
	)
	invalid_dictionary_runtime["combat"] = []
	invalid_sources.append({
		"label": "dictionary",
		"source": invalid_dictionary,
	})
	var invalid_string := _valid_runtime_acceptance_source()
	var invalid_string_runtime := invalid_string["runtime"] as Dictionary
	invalid_string_runtime["phase"] = 75
	invalid_sources.append({
		"label": "string",
		"source": invalid_string,
	})
	var invalid_boolean := _valid_runtime_acceptance_source()
	var invalid_boolean_runtime := invalid_boolean["runtime"] as Dictionary
	var invalid_boolean_combat := (
		invalid_boolean_runtime["combat"] as Dictionary
	)
	var invalid_effect_integrity := (
		invalid_boolean_combat["combat_effect_integrity"] as Dictionary
	)
	invalid_effect_integrity["green"] = 1
	invalid_sources.append({
		"label": "boolean",
		"source": invalid_boolean,
	})
	var invalid_string_count := _valid_runtime_acceptance_source()
	var invalid_string_count_runtime := (
		invalid_string_count["runtime"] as Dictionary
	)
	invalid_string_count_runtime["runtime_error_count"] = "0"
	invalid_sources.append({
		"label": "string count",
		"source": invalid_string_count,
	})
	var invalid_float_count := _valid_runtime_acceptance_source()
	var invalid_float_count_runtime := (
		invalid_float_count["runtime"] as Dictionary
	)
	invalid_float_count_runtime["runtime_error_count"] = 0.0
	invalid_sources.append({
		"label": "float count",
		"source": invalid_float_count,
	})
	var invalid_negative_count := _valid_runtime_acceptance_source()
	var invalid_negative_count_runtime := (
		invalid_negative_count["runtime"] as Dictionary
	)
	invalid_negative_count_runtime["nonfinite_count"] = -1
	invalid_sources.append({
		"label": "negative count",
		"source": invalid_negative_count,
	})
	var invalid_missing_count := _valid_runtime_acceptance_source()
	var invalid_missing_count_runtime := (
		invalid_missing_count["runtime"] as Dictionary
	)
	invalid_missing_count_runtime.erase("combat_public_receipt_count")
	invalid_sources.append({
		"label": "missing count",
		"source": invalid_missing_count,
	})
	for invalid_case in invalid_sources:
		flow.composition_debug = (
			invalid_case["source"] as Dictionary
		).duplicate(true)
		var rejected_debug := screen.call(
			"_runtime_acceptance_debug_snapshot"
		) as Dictionary
		_expect(
			rejected_debug.is_empty(),
			"acceptance debug fails closed for %s drift" % invalid_case["label"]
		)

	for node in screen.find_children("*", "AudioStreamPlayer", true, false):
		var player := node as AudioStreamPlayer
		player.stop()
		player.stream = null
	var root_scroll := screen.get_node("RootMargin") as ScrollContainer
	var hand_scroll := root_scroll.get_node(
		"Shell/DockPanel/DockMargin/DockRows/DockBody/HandScroll"
	) as ScrollContainer
	# Scene replacement can detach the old Screen before deferred calls drain.
	screen.call_deferred("_refit_root_viewport_height")
	screen.call_deferred("_fit_hand_cards_to_single_row")
	root.remove_child(screen)
	var detached_y := 12345.0
	root_scroll.position.y = detached_y
	hand_scroll.follow_focus = true
	await process_frame
	_expect(
		root_scroll.position.y == detached_y,
		"deferred viewport refit leaves detached Screen geometry alone"
	)
	_expect(
		hand_scroll.follow_focus,
		"deferred hand refit leaves detached Screen scroll state alone"
	)
	screen.free()
	flow.queue_free()
	await process_frame
	await process_frame
	_finish()


func _assert_bound_facility_map_hint(screen: V075SampleGameScreen) -> void:
	var previous: Dictionary = screen.get("_v075_snapshot")
	var pending: bool = screen.get("_action_submission_pending")
	screen.set("_v075_snapshot", {"phase":"submission"})
	screen.set("_action_submission_pending", false)
	var region := "Region 01"
	var wait: String = screen.tr("等待")
	var held: String = screen.call("_facility_planet_hint", "Market", 1, true, true, region)
	_expect(held.contains(region) and held != screen.call("_facility_planet_hint", "Market", 1, true, false, region), "A held target keeps its public region and differs from the ready prompt")
	_expect(screen.call("_facility_planet_hint", "Market", 1, true, true, "") == wait, "A refresh without a bound region has no target to announce")
	screen.set("_action_submission_pending", true)
	_expect(screen.call("_facility_planet_hint", "Market", 1, true, true, region) == wait, "An already submitted action does not offer confirmation")
	screen.set("_action_submission_pending", false)
	screen.set("_v075_snapshot", {"phase":"submission", "submission_locked":true})
	_expect(screen.call("_facility_planet_hint", "Market", 1, true, true, region) == "", "An already locked submission clears the selection prompt")
	screen.set("_v075_snapshot", previous)
	screen.set("_action_submission_pending", pending)


func _assert_owned_monster_switch() -> void:
	const FIRST := "monster.tech.local.01"
	const SECOND := "monster.tech.local.02"
	var screen := ScreenScene.instantiate() as V075SampleGameScreen
	root.add_child(screen)
	await process_frame
	var flow := FakeFlow.new()
	flow.set_meta("v075_isolated_preview_flow", true)
	root.add_child(flow)
	screen.bind_application_flow(flow, {"viewer_player_id": "player.local"}, {"combat": {"private_skill_intent_kind": "combat.monster_private_skill.request"}})
	var issued: Array[Dictionary] = []
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void: issued.append(intent.duplicate(true)))
	var adapter := ProjectionAdapter.new()
	var first := adapter.project_for_viewer(Bench.make_authority_snapshot(), "player.local")
	var pair := first.duplicate(true)
	var public_first: Dictionary = {}
	for row in pair["public_monsters"] as Array:
		if (row as Dictionary)["source_instance_id"] == FIRST:
			public_first = row as Dictionary
	var public_second := public_first.duplicate(true)
	public_second.merge({"source_instance_id": SECOND, "source_generation": 6, "hp": 11}, true)
	(pair["public_monsters"] as Array).append(public_second)
	var own_first := pair["own_monster_skill_sources"][0] as Dictionary
	var own_second := own_first.duplicate(true)
	own_second.merge({"source_instance_id": SECOND, "source_generation": 6}, true)
	var skills: Array = []
	for row in own_second["skills"] as Array:
		var skill := row as Dictionary
		if skill["skill_definition_id"] == "skill.tech.prism.l1":
			skill["target_binding"] = {"target_kind": "monster", "target_id": SECOND, "target_source_generation": 6}
			skill["asset_cost_by_color"] = {"technology": 3}
			skills.append(skill)
		elif skill["state"] == "COOLDOWN":
			skills.append(skill)
	own_second["skills"] = skills
	(pair["own_monster_skill_sources"] as Array).append(own_second)
	pair["public_monster_count"] = (pair["public_monsters"] as Array).size()
	pair["own_private_skill_source_count"] = 2
	_expect(adapter.privacy_report(pair).get("valid") == true, "two same-name owned monsters and a rival form a valid private projection")
	screen.apply_snapshot({"ruleset_id": "v0.7.5", "phase": "batch_active", "match_id": "switch.fixture.one", "combat_player_projection": pair})
	await process_frame
	var selector := screen.find_child("OwnedMonsterSelector", true, false) as OptionButton
	_expect(is_instance_valid(selector) and selector.is_visible_in_tree() and selector.item_count == 2 and selector.focus_mode == Control.FOCUS_ALL, "two active owned monsters expose a keyboard-focusable owner-only selector")
	if not is_instance_valid(selector) or selector.item_count != 2:
		screen.queue_free()
		flow.queue_free()
		await process_frame
		return
	var surface := screen.find_child("CombatSurface", true, false) as V075CombatPlayerSurface
	var a_label := selector.get_item_text(0)
	var b_label := selector.get_item_text(1)
	_expect(a_label != b_label and a_label.contains(str(public_first["display_name"])) and b_label.contains(str(public_first["display_name"])) and not b_label.contains("monster."), "same-name same-region choices have distinct player labels without internal IDs")
	_expect(selector.get_item_metadata(0) == {"source_instance_id": FIRST, "source_generation": 4} and selector.get_item_metadata(1) == {"source_instance_id": SECOND, "source_generation": 6}, "owner-only menu carries exact logical identity and lifetime and omits the rival")
	var initial_count := issued.size()
	selector.select(1)
	selector.item_selected.emit(1)
	var selected := surface.debug_snapshot()
	_expect(issued.size() == initial_count and selected.get("selected_source_instance_id") == SECOND and (selected["owner_skill_dock"] as Dictionary).get("source_instance_id") == SECOND and (surface.get_node("%HpLabel") as Label).text.begins_with("HP 11 /"), "switching changes both public status and the private skill subject without using a skill")
	selector.grab_focus()
	selector.get_popup().popup()
	screen.apply_combat_projection(pair.duplicate(true))
	_expect(selector.get_popup().visible and selector.selected == 1 and surface.debug_snapshot().get("selected_source_instance_id") == SECOND, "an unchanged projection retains the open menu and exact selected monster")
	selector.get_popup().hide()
	var dock := surface.get_node("%SkillDock")
	var current_button: Button
	var has_unready := false
	for child in dock.get_node("%SkillCards").get_children():
		var button := child as Button
		if button.get_meta("skill_definition_id") == "skill.tech.prism.l1":
			current_button = button
		elif button.get_meta("skill_state") == "COOLDOWN":
			has_unready = button.disabled
	_expect(is_instance_valid(current_button) and not current_button.disabled and current_button.get_meta("asset_cost_by_color") == {"technology": 3} and has_unready, "second monster renders its own skill cost and disables its cooling skill")
	surface.private_target_selection_requested.emit({"source_instance_id": FIRST, "source_generation": 4, "skill_definition_id": "skill.tech.prism.l1", "target_binding": {"target_kind": "monster", "target_id": FIRST, "target_source_generation": 4}, "target_contract": {"target_kind": "self_source"}})
	_expect(issued.size() == initial_count, "a stale skill row from the previous selection issues nothing")
	if is_instance_valid(current_button):
		current_button.pressed.emit()
	var intent: Dictionary = issued.back() if issued.size() > initial_count else {}
	var parameters := intent.get("parameters", {}) as Dictionary
	_expect(issued.size() == initial_count + 1 and parameters.get("source_instance_id") == SECOND and parameters.get("source_generation") == 6 and (parameters.get("target_binding", {}) as Dictionary).get("target_id") == SECOND, "second monster button submits its actual source and bound target once")
	selector.select(0)
	selector.item_selected.emit(0)
	_expect(selector.selected == 1 and selector.disabled and surface.debug_snapshot().get("selected_source_instance_id") == SECOND and (screen.get_node("%Status") as Label).text.contains(b_label), "pending skill keeps its submitted monster and blocks another selection")
	# The source can leave while its submitted request is in flight.
	screen.apply_combat_projection(first)
	var receipt := {"schema": "V075OwnerPrivateApplicationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": "player.local", "intent_id": "unrelated.skill", "intent_kind": "combat.monster_private_skill.request", "accepted": false, "reason_code": "available_unreserved_assets_insufficient"}
	screen.apply_owner_private_receipt(receipt)
	_expect(selector.disabled and not selector.is_visible_in_tree() and surface.debug_snapshot().get("selected_source_instance_id") == FIRST, "withdrawn source falls back to the remaining owner while an unrelated receipt cannot release the pending skill")
	receipt["intent_id"] = intent.get("intent_id", "")
	screen.apply_owner_private_receipt(receipt)
	_expect(not selector.disabled and (screen.get_node("%Status") as Label).text.contains(b_label) and (screen.get_node("%Status") as Label).text.contains("资产不足"), "matching rejection reports the submitted monster even after it leaves")
	screen.apply_combat_projection(pair)
	_expect(selector.selected == 0, "a removed monster reappearing does not take the selection back")
	selector.select(1)
	selector.item_selected.emit(1)
	var replacement := pair.duplicate(true)
	replacement["public_monsters"][-1]["source_generation"] = 7
	replacement["own_monster_skill_sources"][-1]["source_generation"] = 7
	for row in replacement["own_monster_skill_sources"][-1]["skills"] as Array:
		var binding := (row as Dictionary)["target_binding"] as Dictionary
		if binding.get("target_id") == SECOND:
			binding["target_source_generation"] = 7
	screen.apply_combat_projection(replacement)
	_expect(selector.item_count == 2 and selector.selected == 0 and surface.debug_snapshot().get("selected_source_instance_id") == FIRST, "a replacement generation cannot inherit a chosen monster's selection")
	selector.select(1)
	selector.item_selected.emit(1)
	screen.apply_snapshot({"ruleset_id": "v0.7.5", "phase": "batch_active", "match_id": "switch.fixture.two", "combat_player_projection": replacement})
	_expect(selector.selected == 0 and surface.debug_snapshot().get("selected_source_instance_id") == FIRST, "a new match starts at its own first source even when IDs repeat")
	selector.select(1)
	selector.item_selected.emit(1)
	screen.apply_receipt({"intent_kind": "new_game.start", "accepted": true})
	screen.apply_combat_projection(replacement)
	_expect(selector.selected == 0 and surface.debug_snapshot().get("selected_source_instance_id") == FIRST, "an accepted restart also clears choice if the next snapshot reuses its match key")
	screen.apply_combat_projection(adapter.project_for_viewer(Bench.make_authority_snapshot(), "player.ai.1"))
	_expect(not selector.is_visible_in_tree() and selector.item_count == 0 and (surface.debug_snapshot()["owner_skill_dock"] as Dictionary).get("source_instance_id") == "", "a foreign or cleared projection retains no selector items or private subject")
	screen.apply_combat_projection(pair)
	selector.select(1)
	selector.item_selected.emit(1)
	var pending_button := surface.get_node("%SkillDock").get_node("%SkillCards").get_child(0) as Button
	if pending_button != null and not pending_button.disabled:
		pending_button.pressed.emit()
	var pending_before_rebind := bool(screen.combat_debug_snapshot().get("private_skill_submission_pending"))
	screen.bind_application_flow(flow, {"viewer_player_id": "player.ai.1"}, {"combat": {"private_skill_intent_kind": "combat.monster_private_skill.request"}})
	_expect(pending_before_rebind and not bool(screen.combat_debug_snapshot().get("private_skill_submission_pending")) and selector.item_count == 0 and not (screen.get_node("%Status") as Label).text.contains(b_label), "binding another viewer clears the old private selection and pending subject")
	screen.queue_free()
	flow.queue_free()
	await process_frame


func _assert_ranking_player_information() -> void:
	# A separate real Screen keeps these explicit presentation fixtures out of
	# the existing wrapper's combat, privacy and acceptance counters.
	var screen := ScreenScene.instantiate() as V075SampleGameScreen
	root.add_child(screen)
	await process_frame
	var flow := FakeFlow.new()
	flow.set_meta("v075_isolated_preview_flow", true)
	root.add_child(flow)
	screen.bind_application_flow(flow, {"ruleset_id": "v0.7.5", "viewer_player_id": "player.local"}, {})
	var natural_rows: Array[Dictionary] = [
		{"rank": 1, "player_id": "player.ai.1", "display_name": "AI 1", "facility_count": 16, "asset_total": 29, "public_order_index": 1},
		{"rank": 2, "player_id": "player.local", "display_name": "指挥官", "facility_count": 15, "asset_total": 30, "public_order_index": 0},
		{"rank": 3, "player_id": "player.ai.2", "display_name": "AI 2", "facility_count": 12, "asset_total": 21, "public_order_index": 2},
		{"rank": 4, "player_id": "player.ai.3", "display_name": "AI 3", "facility_count": 9, "asset_total": 12, "public_order_index": 3},
	]
	var asset_tie: Array[Dictionary] = [
		{"rank": 1, "player_id": "player.ai.1", "display_name": "公开对手", "facility_count": 5, "asset_total": 30, "public_order_index": 1},
		{"rank": 2, "player_id": "player.local", "display_name": "指挥官", "facility_count": 5, "asset_total": 20, "public_order_index": 0},
	]
	var seat_tie := asset_tie.duplicate(true)
	seat_tie[0]["asset_total"] = 20
	seat_tie[0]["public_order_index"] = 0
	seat_tie[1]["public_order_index"] = 1
	var same_name := asset_tie.duplicate(true)
	for row: Dictionary in same_name:
		row["display_name"] = "同名玩家"
	var raw_alias := asset_tie.duplicate(true)
	raw_alias[0]["display_name"] = "player.ai.1"
	raw_alias[1]["display_name"] = "player.public_alias"
	var absent_local := asset_tie.duplicate(true)
	absent_local[1]["player_id"] = "player.other"
	# A familiar local alias is insufficient to claim that this is the local seat.
	absent_local[1]["display_name"] = "指挥官"
	var alternate_champion := asset_tie.duplicate(true)
	alternate_champion[0]["player_id"] = "player.guest"
	alternate_champion[0]["display_name"] = "巡航员"
	var missing_names := seat_tie.duplicate(true)
	missing_names[0].erase("display_name")
	missing_names[1]["display_name"] = "  PlAyEr.PrIvAtE  "
	var cases: Array[Dictionary] = [
		{"name": "natural_four_seats", "rows": natural_rows, "local_index": 1},
		{"name": "equal_facilities_assets_decide", "rows": asset_tie, "local_index": 1},
		{"name": "equal_facilities_assets_seat_decides", "rows": seat_tie, "local_index": 1},
		{"name": "same_public_alias_distinct_seats", "rows": same_name, "local_index": 1},
		{"name": "raw_id_aliases", "rows": raw_alias, "local_index": 1},
		{"name": "no_matching_local_seat", "rows": absent_local, "local_index": -1},
		{"name": "alternate_local_champion", "rows": alternate_champion, "local_index": 0, "local_id": "player.guest"},
		{"name": "missing_and_mixed_case_alias", "rows": missing_names, "local_index": 1},
	]
	var en := TranslationServer.get_locale().get_slice("_", 0) == "en"
	var long_rows: Array[Dictionary] = []
	var eight_names := ["晨星议会深空观测远征队第七航线联合补给指挥站极昼港特别联络员北辰号远航任务领航长", "关闭", "Red %s", "公开对手", "Sunway", "近星联合观测站", "North Star", "AI 7"]
	for index in range(eight_names.size()):
		long_rows.append({"rank": index + 1, "player_id": "player.local" if index == 6 else "player.fixture.%d" % index,
			"display_name": eight_names[index], "facility_count": 12 - index, "asset_total": 20 - index, "public_order_index": index})
	cases.append({"name": "eight_public_names", "rows": long_rows, "local_index": 6})
	var bound_viewer := "player.local"
	for probe: Dictionary in cases:
		var context := str(probe["name"])
		var rows := probe["rows"] as Array
		var local_id := str(probe.get("local_id", "player.local"))
		if bound_viewer != local_id:
			screen.bind_application_flow(flow, {"ruleset_id": "v0.7.5", "viewer_player_id": local_id}, {})
			bound_viewer = local_id
		var roster: Array[Dictionary] = []
		for row: Dictionary in rows:
			roster.append({"player_id": row["player_id"], "display_name": row.get("display_name", ""),
				"public_order_index": row["public_order_index"], "is_local_player": row["player_id"] == local_id})
		screen.apply_snapshot({"ruleset_id": "v0.7.5", "phase": "settled", "match_started": false,
			"viewer_id": local_id, "local_player_id": local_id, "roster": roster})
		var fixture_id := "ranking.wrapper." + context
		var settlement := {"ruleset_id": "v0.7.5", "settlement_id": fixture_id,
			"winner_player_id": rows[0]["player_id"], "standings": rows}
		# Adversarial extra fields must never become player copy or tooltips.
		settlement["opponent_private_assets"] = {"life": 730031, "energy": 730037}
		settlement["opponent_private_hand"] = ["PRIVATE_HAND_CANARY"]
		settlement["opponent_cash_ledger_cents"] = 730043
		var fingerprint := PresentationIdentity.canonical_sha256(settlement)
		var queued := screen.present_final_settlement_fixture(settlement, fixture_id)
		_expect(bool(queued.get("accepted", false)), context + " uses the explicit real settlement presentation fixture")
		var overlay := screen.get_node("OverlayLayer/SettlementOverlay") as Control
		_expect(overlay.is_visible_in_tree() and is_equal_approx(overlay.modulate.a, 1.0), context + " shows readable standings immediately when confirmation becomes available")
		await process_frame
		var panel := screen.get_node("OverlayLayer/SettlementOverlay/Center/Panel") as Control
		var standings := screen.get_node("%SettlementStandings") as VBoxContainer
		var title := screen.get_node("%SettlementTitle") as Label
		var basis := panel.find_child("SettlementRankingBasisLabel", true, false) as Label
		var summary := panel.find_child("SettlementLocalRankLabel", true, false) as Label
		var basis_text := basis.tr(basis.text) if basis != null else ""
		var expected_basis := "The player with the most facilities wins. Ties go to total assets across all six colors. If still tied, the earlier seat wins." if en else "先比设施数，再比六色总资产，多者优先。两项都相同，按公开座位顺序。"
		_expect(basis != null and basis.is_visible_in_tree() and basis_text == expected_basis,
			context + " states the facilities, total assets and public seat tie-break in order")
		_expect(overlay.visible and standings.get_child_count() == rows.size(),
			context + " keeps every authoritative standing in the real panel")
		var marked_rows: Array[int] = []
		var visible_rows: Array[String] = []
		for index in range(standings.get_child_count()):
			var text := _ranking_public_text(standings.get_child(index))
			visible_rows.append(text)
			if text.contains("Your rank" if en else "本席"):
				marked_rows.append(index)
			if index >= rows.size():
				continue
			var row := rows[index] as Dictionary
			var alias := str(row.get("display_name", "")).strip_edges()
			if alias.is_empty() or alias.to_lower().begins_with("player.") or alias == row["player_id"]:
				var seat_number := int(row["public_order_index"]) + 1
				alias = ("Seat %d" if en else "座位 %d") % seat_number
			var expected_row := ("%d   %s   Facilities %d   Assets %d" if en else "%d   %s   设施 %d   资产 %d") % [int(row["rank"]), alias, int(row["facility_count"]), int(row["asset_total"])]
			_expect(text == expected_row, context + " preserves the exact public name, authoritative rank and both totals")
		var local_index := int(probe["local_index"])
		var summary_text := summary.text if summary != null and summary.is_visible_in_tree() else ""
		if local_index >= 0:
			var expected_rank := int((rows[local_index] as Dictionary)["rank"])
			var expected_summary := ("Your rank · %d" if en else "本席 · 第 %d 名") % expected_rank
			_expect(summary_text == expected_summary, context + " identifies the exact local identity and rank")
			_expect(marked_rows.is_empty() or marked_rows == [local_index],
				context + " never marks a different seat as local even when aliases match")
			var own_label := standings.get_child(local_index) as Label
			_expect(own_label.get_theme_color("font_color") == summary.get_theme_color("font_color"), context + " highlights the actual local row")
		else:
			_expect(marked_rows.is_empty() and summary_text.is_empty() and not summary.visible,
				context + " cannot invent a local rank from a familiar alias")
		var copy := _ranking_public_text(panel)
		for forbidden in ["player.", "PRIVATE_HAND_CANARY", "730031", "730037", "730043",
				"opponent_private_assets", "opponent_private_hand", "opponent_cash_ledger_cents"]:
			_expect(not copy.to_lower().contains(str(forbidden).to_lower()), context + " keeps internal identity and opponent private detail out of visible copy and tooltips: " + forbidden)
		var winner_name := str((rows[0] as Dictionary).get("display_name", "")).strip_edges()
		var expected_title := "Final results" if en else "终局结算"
		if not winner_name.is_empty() and not winner_name.to_lower().begins_with("player."):
			expected_title = ("Final results · %s wins" if en else "终局结算 · %s 获胜") % winner_name
		_expect(title.text == expected_title, context + " renders the expected public winner or neutral title")
		_expect(PresentationIdentity.canonical_sha256(settlement) == fingerprint and flow.issued.is_empty(),
			context + " neither mutates the immutable settlement or source order nor dispatches authority intents")
		var close := screen.get_node("%SettlementClose") as Button
		_expect(close.tr(close.text) == ("Continue to optional feedback" if en else "继续到赛后反馈（可跳过）"), context + " exposes exactly the optional feedback destination")
		if context == "eight_public_names":
			var original_locale := TranslationServer.get_locale()
			var original_rows := standings.get_children()
			var original_count := int((screen.get("_interaction_counts") as Dictionary).get("settlement_presented"))
			var active_receipt := str(screen.get("_final_settlement_active_receipt_id"))
			close.grab_focus()
			TranslationServer.set_locale("zh_Hans" if en else "en")
			await process_frame
			await process_frame
			var switched_title := ("终局结算 · %s 获胜" if en else "Final results · %s wins") % winner_name
			var switched_row := ("2   关闭   设施 11   资产 19" if en else "2   关闭   Facilities 11   Assets 19")
			_expect(title.text == switched_title and summary.text == ("本席 · 第 7 名" if en else "Your rank · 7")
				and (standings.get_child(1) as Label).text == switched_row and basis.tr(basis.text) != basis_text,
				"mounted results refresh their own copy and keep an alias identical to a catalog key")
			_expect(close.has_focus() and standings.get_children() == original_rows
				and int((screen.get("_interaction_counts") as Dictionary).get("settlement_presented")) == original_count
				and str(screen.get("_final_settlement_active_receipt_id")) == active_receipt and flow.issued.is_empty()
				and PresentationIdentity.canonical_sha256(settlement) == fingerprint,
				"locale changes preserve the modal, its one receipt, focus, all rows and the immutable ranking")
			TranslationServer.set_locale(original_locale)
			await process_frame
			await process_frame
			_expect(title.text == expected_title and close.has_focus() and standings.get_children() == original_rows,
				"switching back restores the original visible text on the same controls")
			print("V076_STANDARD_RESULT_SWITCH|locale=%s|rows=%d|title=%s|other_title=%s|focus=%s|presentations=%d" % [original_locale, original_rows.size(), title.text, switched_title, close.has_focus(), original_count])
		print("V076_SETTLEMENT_RANKING_WRAPPER|" + JSON.stringify({"case": context, "locale": TranslationServer.get_locale(),
			"source_fingerprint": fingerprint, "title": title.text, "rows": visible_rows,
			"local_summary": summary_text, "marked_rows": marked_rows,
			"ranking_basis": basis_text, "fixture_class": "PRESENTATION_FIXTURE"}))
		# This explicit fixture closes only its own presentation receipt.
		screen.finish_final_settlement_fixture(fixture_id)
	await _assert_optional_postgame_feedback(screen, natural_rows)
	screen.queue_free()
	flow.queue_free()
	await process_frame


func _assert_settled_desk_guidance() -> void:
	# Controlled projection input exercises the production presentation queue on a fresh screen.
	var screen := ScreenScene.instantiate() as V075SampleGameScreen
	root.add_child(screen)
	var flow := FakeFlow.new()
	flow.set_meta("v075_isolated_preview_flow", true)
	root.add_child(flow)
	await process_frame
	screen.bind_application_flow(flow, {"ruleset_id": "v0.7.5", "viewer_player_id": "player.local"}, {})
	var title := screen.get_node("%CurrentActionTitle") as Label
	var details := screen.get_node("%CurrentActionDetails") as Label
	var reason := screen.get_node("%CurrentActionReason") as Label
	var scroll := screen.get_node("%CurrentActionDetailsScroll") as ScrollContainer
	var confirm := screen.get_node("%CurrentActionConfirmButton") as Button
	var cancel := screen.get_node("%CurrentActionCancelButton") as Button
	var menu := screen.get_node("%CommercialMenuButton") as Button
	var overlay := screen.get_node("%SettlementOverlay") as Control
	var panel := overlay.get_node("Center/Panel") as Control
	var form := screen.get_node("V073PlaytestQuestionnaire") as V073PlaytestQuestionnaire
	var feedback: Array[Dictionary] = []
	screen.playtest_feedback_submitted.connect(func(values: Dictionary) -> void: feedback.append(values))
	var settlement := {
		"ruleset_id": "v0.7.5", "settlement_id": "desk.wrapper.completed_feedback",
		"winner_player_id": "player.local", "standings": [
			{"rank": 1, "player_id": "player.local", "display_name": "指挥官",
				"facility_count": 9, "asset_total": 18, "public_order_index": 0},
		],
	}
	for stage: String in ["opening", "settled", "next_opening"]:
		var ended := stage == "settled"
		screen.apply_snapshot({
			"ruleset_id": "v0.7.5", "phase": "settled" if ended else "submission",
			"match_id": "fixture.desk.2" if stage == "next_opening" else "fixture.desk.1",
			"match_started": true, "viewer_id": "player.local", "local_player_id": "player.local",
			"final_settlement": settlement.duplicate(true) if ended else {},
			"legal_actions": [] if ended else [_monster_mode_binding_fixture()],
		})
		await process_frame
		if not ended:
			var en_desk := TranslationServer.get_locale().get_slice("_", 0) == "en"
			var expected_title := "Choose a card" if en_desk else "当前行动 · 请选择卡牌"
			var expected_details := "From the supply, press H for your hand. Shift+F10 opens card details.\nSelect a card in your hand. Release the card over “Drag a card here”." if en_desk else "在牌轨按 H 到手牌，Shift+F10 看全文。\n点击手牌选择行动。 拖牌时，在「拖到这里出牌」处松手。"
			_expect(title.is_visible_in_tree() and title.tr(title.text) == expected_title
				and details.is_visible_in_tree() and details.text == expected_details and confirm.disabled,
				stage + " active submission still invites a card selection before confirmation")
			continue
		screen.present_final_settlement(settlement)
		var until := Time.get_ticks_msec() + 15000
		while Time.get_ticks_msec() < until and (
			not overlay.is_visible_in_tree() or overlay.modulate.a < 0.99 or not panel.scale.is_equal_approx(Vector2.ONE)
		):
			await process_frame
		var shown := overlay.is_visible_in_tree() and overlay.modulate.a >= 0.99 and panel.scale.is_equal_approx(Vector2.ONE)
		var bridge := screen.card_table_presentation_debug_snapshot()
		_expect(shown and bridge.get("pending_final_settlement_present_count") == 1,
			"the production presentation queue displays the controlled settlement exactly once")
		if not shown:
			break
		(screen.get_node("%SettlementClose") as Button).pressed.emit()
		_expect(form.is_presented() and not overlay.is_visible_in_tree(), "the result action opens the real questionnaire")
		(form.get_node("%QuestionnaireSubmit") as Button).pressed.emit()
		await process_frame
		_expect(feedback.size() == 1 and not form.is_presented() and not overlay.is_visible_in_tree(),
			"one feedback submission returns to the uncovered settled desk")
		_expect(title.text.contains("结束"), "the settled action title identifies the finished game")
		_expect(details.is_visible_in_tree() and details.text.contains("结束") and details.text.contains("菜单")
			and details.text.contains("下一局"), "visible settled guidance explains the finished game and next menu action")
		_expect(menu.is_visible_in_tree() and not menu.disabled and menu.text.contains("菜单"),
			"the referenced desk menu is visible and enabled")
		_expect(confirm.disabled and cancel.disabled, "settled desk has no enabled action confirmation or cancellation")
		var public_copy: Array[String] = [title.text, details.text, details.tooltip_text, scroll.tooltip_text]
		if reason.is_visible_in_tree():
			public_copy.append(reason.text)
		var copy := " ".join(public_copy)
		_expect(not copy.contains("请选择卡牌") and not copy.contains("点击手牌")
			and not copy.contains("拖到这里出牌") and not copy.contains("完整费用与目标"),
			"settled desk removes live card and drag instructions from labels and tooltips")
	screen.queue_free()
	flow.queue_free()
	await process_frame


func _assert_optional_postgame_feedback(screen: V075SampleGameScreen, rows: Array[Dictionary]) -> void:
	var form := screen.get_node("V073PlaytestQuestionnaire") as V073PlaytestQuestionnaire
	var close_button := screen.get_node("%SettlementClose") as Button
	var skip := form.get_node("%QuestionnaireSkip") as Button
	var submit := form.get_node("%QuestionnaireSubmit") as Button
	var feedback: Array[Dictionary] = []
	screen.playtest_feedback_submitted.connect(func(values: Dictionary) -> void: feedback.append(values))
	screen.playtest_feedback_skipped.connect(func() -> void: feedback.append({}))

	var receipt_id := "feedback.wrapper.optional"
	var queued := screen.present_final_settlement_fixture({
		"ruleset_id": "v0.7.5", "winner_player_id": rows[0]["player_id"], "standings": rows,
	}, receipt_id)
	_expect(bool(queued.get("accepted")) and close_button.is_visible_in_tree(), "settlement exposes its feedback action")
	var en_feedback := TranslationServer.get_locale().get_slice("_", 0) == "en"
	_expect(close_button.tr(close_button.text) == ("Continue to optional feedback" if en_feedback else "继续到赛后反馈（可跳过）")
		and skip.tr(skip.text) == ("Skip feedback" if en_feedback else "跳过反馈"),
		"settlement action describes the next optional feedback step")
	close_button.pressed.emit()
	_expect(form.is_presented() and skip.is_visible_in_tree() and not skip.disabled,
		"acknowledgement opens the questionnaire with an available skip action")
	var legend := form.find_child("Subtitle", true, false) as Label
	_expect(legend != null and legend.is_visible_in_tree() and legend.text.contains("1 = 非常不同意")
		and legend.text.contains("7 = 非常同意"), "the visible scale runs from disagreement to agreement")
	skip.pressed.emit()
	_expect(not form.is_presented() and feedback == [{}], "skipping closes feedback without a submission")
	screen.finish_final_settlement_fixture(receipt_id)

	var wait_prompt: Label
	var wait_slider: HSlider
	for label: Label in form.get_node("%ScaleQuestions").find_children("*", "Label", true, false):
		if label.text.contains("结算") and label.text.contains("等待"):
			wait_prompt = label
			var sliders := label.get_parent().find_children("*", "HSlider", true, false)
			if sliders.size() == 1:
				wait_slider = sliders[0] as HSlider
			break
	_expect(wait_prompt != null and wait_prompt.text == "我能接受本局的结算等待时间",
		"agreement with the wait question means that the wait is acceptable")
	_expect(wait_slider != null and wait_slider.min_value == 1 and wait_slider.max_value == 7
		and wait_slider.step == 1, "wait acceptability offers all seven integer ratings")
	if wait_slider == null:
		return
	for score: int in [1, 7]:
		_expect(form.present_after_final_settlement("feedback.wrapper.%d" % score), "a new settlement can collect feedback")
		wait_slider.value = score
		var before := feedback.size()
		submit.pressed.emit()
		_expect(not form.is_presented() and feedback.size() == before + 1
			and feedback.back().get("resolution_wait_acceptable") == score,
			"submitting %d keeps that endpoint under the existing wait acceptability key" % score)

		_expect(_optional_rating_values(feedback.back()) == {"resolution_wait_acceptable": score},
			"one edited scale exports only its authoritative key for score %d" % score)
	await _assert_optional_ratings_and_drafts(form, wait_slider, feedback)


func _optional_rating_values(feedback: Dictionary) -> Dictionary:
	var ratings := {}
	for question in V073PlaytestQuestionnaire.SCALE_QUESTIONS:
		var key := str(question[0])
		if feedback.has(key):
			ratings[key] = feedback[key]
	return ratings


func _unanswered_labels(form: V073PlaytestQuestionnaire) -> int:
	var count := 0
	for row: Node in form.get_node("%ScaleQuestions").get_children():
		for label: Label in row.find_children("*", "Label", true, false):
			if label.is_visible_in_tree() and label.text == "未作答":
				count += 1
				break
	return count


func _feedback_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = pressed
		root.push_input(key, true)
		await process_frame


func _assert_optional_ratings_and_drafts(form: V073PlaytestQuestionnaire, wait_slider: HSlider, feedback: Array[Dictionary]) -> void:
	var questions := V073PlaytestQuestionnaire.SCALE_QUESTIONS.size()
	var submit := form.get_node("%QuestionnaireSubmit") as Button
	var skip := form.get_node("%QuestionnaireSkip") as Button
	var scroll := form.get_node("%QuestionScroll") as ScrollContainer
	var text_boxes: Array[TextEdit] = [
		form.get_node("%MostFun"), form.get_node("%MostConfusing"),
		form.get_node("%MostFrustrating"), form.get_node("%RuleChange"),
	]
	var length_field := form.get_node("%ExpectedLength") as LineEdit

	_expect(form.present_after_final_settlement("feedback.wrapper.browse"),
		"a different settlement opens a fresh response on the same screen")
	_expect(int(wait_slider.value) == 4 and _unanswered_labels(form) == questions,
		"all visible scale rows explicitly show unanswered when a new response opens")
	text_boxes[0].text = "text without a rating"
	scroll.ensure_control_visible(wait_slider)
	wait_slider.grab_focus()
	await process_frame
	_expect(root.gui_get_focus_owner() == wait_slider, "the focused slider is the one used to browse")
	await _feedback_key(KEY_TAB)
	_expect(root.gui_get_focus_owner() != wait_slider and _unanswered_labels(form) == questions,
		"tabbing away and browsing the form leaves all scale questions unanswered")
	submit.pressed.emit()
	_expect(feedback.back().get("most_fun_moment") == "text without a rating"
		and _optional_rating_values(feedback.back()).is_empty(),
		"text-only submission preserves feedback without creating neutral scores")

	var draft_id := "feedback.wrapper.active-draft"
	_expect(form.present_after_final_settlement(draft_id), "another settlement opens its own draft")
	for box: TextEdit in text_boxes:
		box.text = "draft " + str(box.name)
	length_field.text = "45 minutes"
	scroll.ensure_control_visible(wait_slider)
	wait_slider.grab_focus()
	await process_frame
	await _feedback_key(KEY_RIGHT)
	_expect(int(wait_slider.value) == 5, "real keyboard input changes only the focused scale")
	_expect(not form.present_after_final_settlement(draft_id) and form.is_presented()
		and int(wait_slider.value) == 5 and _unanswered_labels(form) == questions - 1
		and text_boxes[0].text == "draft MostFun" and length_field.text == "45 minutes",
		"duplicate delivery keeps the active draft and answered scale")
	await _feedback_key(KEY_LEFT)
	var wait_row := wait_slider.get_parent().get_parent()
	var visible_four := false
	for label: Label in wait_row.find_children("*", "Label", true, false):
		visible_four = visible_four or (label.is_visible_in_tree() and label.text == "4")
	_expect(int(wait_slider.value) == 4 and visible_four and _unanswered_labels(form) == questions - 1,
		"choosing the middle score after an adjustment visibly records a neutral answer")
	submit.pressed.emit()
	_expect(_optional_rating_values(feedback.back()) == {"resolution_wait_acceptable": 4},
		"only the explicitly chosen neutral rating is saved")

	_expect(form.present_after_final_settlement("feedback.wrapper.fresh-after-draft"),
		"the same screen opens a different settlement after submitting")
	var drafts_empty := length_field.text.is_empty()
	for box: TextEdit in text_boxes:
		drafts_empty = drafts_empty and box.text.is_empty()
	_expect(drafts_empty and _unanswered_labels(form) == questions and int(wait_slider.value) == 4,
		"new settlement clears all five free-text fields and all rating answers")
	wait_slider.value = 7
	var before := feedback.size()
	skip.pressed.emit()
	_expect(not form.is_presented() and feedback.size() == before + 1 and feedback.back().is_empty(),
		"whole-form skip remains separate from a submission even after an edit")


func _ranking_public_text(node: Node) -> String:
	var parts: Array[String] = []
	if node is Control and (node as Control).is_visible_in_tree():
		if node is Label:
			parts.append((node as Label).text)
		if not (node as Control).tooltip_text.is_empty():
			parts.append((node as Control).tooltip_text)
	for child: Node in node.get_children():
		var text := _ranking_public_text(child)
		if not text.is_empty():
			parts.append(text)
	return " ".join(parts)


func _valid_runtime_acceptance_source() -> Dictionary:
	return {
		"schema": "V075RuntimeCompositionDebugV1",
		"ruleset_id": "v0.7.5",
		"last_receipt": {"visibility_scope": "actor_private"},
		"runtime": {
			"ruleset_id": "v0.7.5",
			"phase": "settled",
			"match_id": "private.match.001",
			"combat": {
				"monster_card_mode_counts": {
					"DEPLOY_NEW": 2,
					"REFRESH_EXISTING": 3,
					"UPGRADE_EXISTING": 4,
					"REPLACE_EXISTING": 5,
					"source_instance_id": "private.source.001",
				},
				"monster_private_skill_commit_count": 6,
				"monster_trample_region_receipt_count": 7,
				"military_region_assault_count": 8,
				"military_monster_assault_count": 9,
				"runtime_error_count": 0,
				"combat_duplicate_effect_count": 0,
				"combat_effect_integrity": {
					"green": true,
					"violation_count": 0,
					"validation_state": {"private": true},
				},
				"combat_receipt_integrity": {
					"green": true,
					"last_receipt": {"private": true},
				},
				"private_payload": {"owner_player_id": "player.local"},
			},
			"facility_combat_damage_receipt_count": 10,
			"facility_effect_integrity": {
				"green": true,
				"owner_player_id": "player.local",
			},
			"combat_presentation": {
				"applied_receipt_count": 11,
				"duplicate_receipt_count": 0,
				"collision_receipt_count": 0,
				"rejected_receipt_count": 12,
				"presentation_gameplay_mutation_count": 0,
				"presentation_rng_draw_delta": 0,
				"last_cue": {"public_payload": {"damage_amount": 3}},
			},
			"combat_public_receipt_count": 11,
			"final_settlement_count": 1,
			"duplicate_settlement_count": 0,
			"final_settlement_public_log_count": 1,
			"final_settlement_presentation_count": 1,
			"runtime_error_count": 0,
			"hidden_info_violation_count": 0,
			"combat_telemetry": {
				"schema": "V075CombatTelemetryServiceDebugV1",
				"ruleset_id": "v0.7.5",
				"hidden_input_field_count": 13,
				"opponent_skill_definition_input_count": 0,
				"opponent_skill_target_input_count": 0,
				"opponent_skill_cooldown_input_count": 0,
				"instant_sequence_input_count": 0,
				"warehouse_private_stock_input_count": 0,
				"ai_private_plan_input_count": 0,
				"stored_hidden_field_count": 0,
				"gameplay_owner_count": 0,
				"rng_owner_count": 0,
				"world_mutation_count": 0,
				"last_event": {"private_payload": {"hidden": true}},
			},
			"combat_telemetry_hidden_field_count": 0,
			"combat_telemetry_gameplay_owner_count": 0,
			"combat_telemetry_rng_owner_count": 0,
			"combat_telemetry_world_mutation_count": 0,
			"invalid_action_count": 0,
			"ai_combat_invalid_target_count": 0,
			"nonfinite_count": 0,
			"last_receipt": {"visibility_scope": "actor_private"},
		},
	}


func _v2(raw_receipt: Dictionary, sequence: int) -> Dictionary:
	var source_id := str(raw_receipt.get("combat_receipt_id", ""))
	return PresentationIdentity.build_public(
		source_id,
		PresentationIdentity.source_fingerprint(source_id, raw_receipt),
		sequence,
		str(raw_receipt.get("event_kind", "")),
		0,
		"v0.7.5",
		"session.sample.game.screen.wrapper.test",
		raw_receipt
	)


func _monster_mode_binding_fixture() -> Dictionary:
	return {
		"schema_version": "1.0.0",
		"contract_id": "v075.ai.combat_action_candidate.v1",
		"variant_type": "MonsterCardCandidate",
		"actor_id": "player.local",
		"actor_player_id": "player.local",
		"card_instance_id": "card.monster.local.01",
		"card_definition_id": "monster.spore_tide_emperor.life.rank_1",
		"card_generation": 7,
		"card_rank": 1,
		"primary_color": "life",
		"primary_asset_cost": 2,
		"action_domain": "monster",
		"action_kind": "monster_card",
		"monster_card_mode": "DEPLOY_NEW",
		"target_region_id": "region.01",
		"target_source_instance_id": "",
		"expected_hp_revision": -1,
		"expected_region_revision": 1,
		"expected_world_revision": 3,
		"candidate_id": "candidate.monster.local.binding",
		"option_id": "option.monster.local.binding",
		"target_slot_id": "combat.monster.deploy_new.region.01",
		"candidate_fingerprint": "candidate-seal",
		"public_information_fingerprint": "public-seal",
		"private_information_fingerprint": "private-seal",
		"score": 0,
		"priority_features": {"score": 0},
		"enabled": true,
		"legality_reason": "current_legal_action",
		"asset_cost": {"life": 2},
		"card_action_binding": Bench.make_card_action_binding_fixture(
			"player.local",
			"card.monster.local.01",
			"monster.spore_tide_emperor.life.rank_1",
			7
		),
		"target_binding": {
			"target_region_id": "region.01",
			"expected_region_revision": 1,
		},
		"mode_prebound": true,
		"target_bound": true,
		"runtime_reselection_allowed": false,
		"runtime_mode_conversion_allowed": false,
		"prebound_monster_action": {
			"bound_state_revision": 3,
			"action_fingerprint": "action-seal",
			"monster_card_mode": "DEPLOY_NEW",
			"target_region_id": "region.01",
			"target_source_generation": 0,
			"expected_hp_revision": -1,
			"expected_region_revision": 1,
			"definition_snapshot": {"rank": 1},
			"mode_auto_conversion_allowed": false,
		},
	}


func _expected_runtime_acceptance_debug() -> Dictionary:
	return {
		"schema": "V075RuntimeAcceptanceDebugV1",
		"ruleset_id": "v0.7.5",
		"phase": "settled",
		"combat": {
			"monster_card_mode_counts": {
				"DEPLOY_NEW": 2,
				"REFRESH_EXISTING": 3,
				"UPGRADE_EXISTING": 4,
				"REPLACE_EXISTING": 5,
			},
			"monster_private_skill_commit_count": 6,
			"monster_trample_region_receipt_count": 7,
			"military_region_assault_count": 8,
			"military_monster_assault_count": 9,
			"runtime_error_count": 0,
			"combat_duplicate_effect_count": 0,
			"combat_effect_integrity": {
				"green": true,
				"violation_count": 0,
			},
			"combat_receipt_integrity": {"green": true},
		},
		"facility_combat_damage_receipt_count": 10,
		"facility_effect_integrity": {"green": true},
		"combat_presentation": {
			"applied_receipt_count": 11,
			"duplicate_receipt_count": 0,
			"collision_receipt_count": 0,
			"rejected_receipt_count": 12,
			"presentation_gameplay_mutation_count": 0,
			"presentation_rng_draw_delta": 0,
		},
		"combat_public_receipt_count": 11,
		"final_settlement_count": 1,
		"duplicate_settlement_count": 0,
		"final_settlement_public_log_count": 1,
		"final_settlement_presentation_count": 1,
		"runtime_error_count": 0,
		"hidden_info_violation_count": 0,
		"combat_telemetry": {
			"schema": "V075CombatTelemetryServiceDebugV1",
			"ruleset_id": "v0.7.5",
			"hidden_input_field_count": 13,
			"opponent_skill_definition_input_count": 0,
			"opponent_skill_target_input_count": 0,
			"opponent_skill_cooldown_input_count": 0,
			"instant_sequence_input_count": 0,
			"warehouse_private_stock_input_count": 0,
			"ai_private_plan_input_count": 0,
			"stored_hidden_field_count": 0,
			"gameplay_owner_count": 0,
			"rng_owner_count": 0,
			"world_mutation_count": 0,
		},
		"combat_telemetry_hidden_field_count": 0,
		"combat_telemetry_gameplay_owner_count": 0,
		"combat_telemetry_rng_owner_count": 0,
		"combat_telemetry_world_mutation_count": 0,
		"invalid_action_count": 0,
		"ai_combat_invalid_target_count": 0,
		"nonfinite_count": 0,
	}


func _same_variant_shape(actual: Variant, expected: Variant) -> bool:
	if typeof(actual) != typeof(expected):
		return false
	if actual is Dictionary:
		var actual_dictionary := actual as Dictionary
		var expected_dictionary := expected as Dictionary
		if actual_dictionary.size() != expected_dictionary.size():
			return false
		for key_variant in expected_dictionary:
			if (
				not actual_dictionary.has(key_variant)
				or not _same_variant_shape(
					actual_dictionary[key_variant],
					expected_dictionary[key_variant]
				)
			):
				return false
	elif actual is Array:
		var actual_array := actual as Array
		var expected_array := expected as Array
		if actual_array.size() != expected_array.size():
			return false
		for index in range(expected_array.size()):
			if not _same_variant_shape(
				actual_array[index],
				expected_array[index]
			):
				return false
	return true


func _contains_forbidden_acceptance_key(value: Variant) -> bool:
	if value is Dictionary:
		var dictionary := value as Dictionary
		for key_variant in dictionary:
			if key_variant in [
				"match_id",
				"session_id",
				"intent_id",
				"request_id",
				"source_instance_id",
				"owner_player_id",
				"last_receipt",
				"last_cue",
				"last_event",
				"private_payload",
				"public_payload",
				"validation_state",
			]:
				return true
			if _contains_forbidden_acceptance_key(dictionary[key_variant]):
				return true
	elif value is Array:
		for item in (value as Array):
			if _contains_forbidden_acceptance_key(item):
				return true
	return false


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _finish() -> void:
	print(
		"V075_SAMPLE_GAME_SCREEN_WRAPPER_TEST|status=%s|passed=%d|total=%d|failures=%s"
		% [
			"PASS" if _failures.is_empty() else "FAIL",
			_checks - _failures.size(),
			_checks,
			JSON.stringify(_failures),
		]
	)
	quit(0 if _failures.is_empty() else 1)
