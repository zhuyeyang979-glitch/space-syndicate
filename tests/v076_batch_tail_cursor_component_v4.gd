extends "res://tests/v076_pending_actual_main_fifo_paired.gd"
# Authored RuntimeComposition, no screen / screenshot / performance acceptance.
# Same candidate source, default-OFF versus opt-in. No fake plan or ACK.
const _test_composition := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const _test_native_map_adapter := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const _test_flag: String = "SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING"
const _test_chapter_catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const _test_commodity_wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
var _test_commodity_case: bool = false
var _test_probe_tail_guard: bool = false
var _test_inject_tail_guard_failure: bool = false

const _test_bindings := {
 "res://scripts/v076/economy/v076_commodity_wire.gd": "9B8F943BA6A5AE5C7080CFBB011B570769F753E13E66492E79324C18E015E588",
 "res://scripts/v076/economy/v076_commodity_native_owner_facade.gd": "1CBD031BC69D343ED6B9589AC77F874161AC479B7985A717DFF9B4E112380F37",
 "res://scripts/v076/economy/v076_commodity_install_authority_bridge.gd": "215900C707EFD4BFE5125415102E65E825D8AF0D91C7BD273193E15CB7B568CC",

 "res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "C646D9E3983177D87A7C807736251EB62C0DA4FF0E180422405C74F38FCB9A67",
 "res://scripts/v07_semantic/v07_dbg_deck_core.gd": "81B28C237AE1D6A8F7FA40BC4B84B843D780247F3DAE4EA77D8203937AFA7E8F",
 "res://scripts/v073_runtime/v073_sample_runtime_owner.gd": "1780463BD853F6322E76C4C5A029E42A984CE10A840F206DDCC5B0DDB2202416",
 "res://scripts/v074/player/v074_player_map_projection_adapter.gd": "E382C9A54CC2CB91074CA31949D6E941D46F77386B00E86DF2EEDDA262F91391",
 "res://scripts/v075_runtime/v075_application_flow.gd": "13F3543CA5804619817108532F9F10B49E24F2AE7DCFE697DF099C876AAB6973",
 "res://scripts/v075_runtime/v075_runtime_owner.gd": "C4B18CF2BD1AD77506272C2B900E2709AFEFAE4F4F99B6B9070997C9F5F340B1",
 "res://scripts/v076/chapter/v076_chapter_catalog.gd": "30724BD5DDED81709FAE8892B3F22B295736F4EDA760991124E6C4243455701B",
 "res://scripts/v076/chapter/v076_chapter_objective_adapter.gd": "D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058",
 "res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd": "A496AD01E4F0DE9C0A48BB3C975FA8313CB6A13EA69188C49A22F974ADF0B319",
 "res://scripts/v076/chapter/v076_military_chapter_objective.gd": "222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68",
 "res://scripts/v076/chapter/v076_military_chapter_witness.gd": "185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6",
 "res://scripts/v076/economy/v076_commodity_runtime_core.gd": "59ABB89FFFC7F66CD5BA0BEEDC11F4F6E623DC641CB0AEFDB48C9D1E2B3838EF",
 "res://scripts/v076/simulation/v076_deterministic_kernel.gd": "7E3CE50634DF235338F04C0100D3AA2340D73AEC91EABE2068FE7BE4C5F983C4",
}
func _test_one(enabled: bool) -> Dictionary:
 OS.set_environment(_test_flag, "1" if enabled else "")
 var flow: Node = _test_composition.instantiate()
 flow.process_mode = Node.PROCESS_MODE_DISABLED
 root.add_child(flow)
 await process_frame
 var receipts: Array = _observe(flow)
 var public_views: Array = []
 var public_view_process_metadata: Array[Dictionary] = []
 var commodity_view_process_metadata: Array[Dictionary] = []
 flow.connect("projection_changed", func(view: Dictionary) -> void:
  public_view_process_metadata.append(_test_adapter_identity_observation(flow, view, public_views.size()))
  commodity_view_process_metadata.append(_test_commodity_view_identity_observation(flow, view, public_views.size()))
  public_views.append(view.duplicate(true))
 )
 var parameters: Dictionary = {"player_count": 8, "seed": 900626424,
  "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}
 if _test_commodity_case:
  var contract: Dictionary = _test_chapter_catalog.start_contract(_test_chapter_catalog.FIRST_CHAPTER_ID)
  parameters = (contract.get("game_parameters", {}) as Dictionary).duplicate(true)
  parameters["chapter_start_contract"] = contract
 var owner: Node = flow.get_node("V075RuntimeOwner")
 # Inputs read before actual genesis, not inferred from its produced session.
 var commodity_genesis_inputs: Dictionary = {
  "runtime_instance_id": owner.get_instance_id(),
  "attempt_sequence": int(owner.get("_new_game_initialization_attempt_sequence")) + 1,
  "transaction_id": "runtime.new_game.%s.%06d" % [str(absi(int(parameters.get("seed", 0)))), int(owner.get("_match_sequence")) + 1],
  "seed": int(parameters.get("seed", 0)), "match_sequence": int(owner.get("_match_sequence")) + 1,
 }
 var started: Dictionary = intent(flow, "new_game.start", parameters)
 var commodity_genesis_proof: Dictionary = _test_commodity_native_binding_proof(flow, owner, commodity_genesis_inputs)
 check(bool(started.get("accepted", false)), "actual sealed commodity chapter genesis" if _test_commodity_case else "real eight-seat standard composition genesis")
 var kernel: Node = flow.get_node("V076DeterministicKernel")
 check(owner.get("_v076_projection_port") == flow and owner.get("_v076_time_kernel") == kernel, "actual Owner/Flow/Kernel bindings")
 var snapshot: Dictionary = flow.call("local_snapshot") as Dictionary
 var selected: Dictionary = {}
 for option: Variant in snapshot.get("legal_actions", []) as Array:
  if option is Dictionary and str((option as Dictionary).get("action_domain", "facility")) == "facility":
   selected = option as Dictionary
   break
 check(not selected.is_empty(), "real local Starter binding ensures non-all-PASS resolving path")
 if not bool(started.get("accepted", false)) or selected.is_empty():
  flow.queue_free()
  await process_frame
  return {}
 check(bool(intent(flow, "card.queue", {"card_instance_id": str(selected.get("card_instance_id", "")),
  "target_slot_id": str(selected.get("target_slot_id", ""))}).get("accepted", false)), "official local card queue")
 check(bool(intent(flow, "submission.lock", {}).get("accepted", false)), "official local submission lock")
 check(bool(intent(flow, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)), "official 1x pace")
 var cpu_usec: int = 0
 var max_cpu_usec: int = 0
 var calls: int = 0
 var pending_frames: int = 0
 var observed_tail_pending_frames: int = 0
 var tail_stage_observations: Array[Dictionary] = []
 var tail_probe_done: Dictionary = {}
 var guard_retry_observations: Array[Dictionary] = []
 var publication_wait_frames: int = 0
 var original_timer_wait_frames: int = 0
 var elapsed_advance_calls: int = 0
 var deadline: int = Time.get_ticks_usec() + 90_000_000
 while (str(owner.call("phase")) not in ["maintenance", "failed", "settled"] or int(flow.get("_v076_ai_pending_tick")) > 0) and calls < 1600 and Time.get_ticks_usec() < deadline:
  var pending_before: bool = int(flow.get("_v076_ai_pending_tick")) > 0
  var publication_pending_before: bool = bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false))
  var original_timer_pending_before: bool = bool(owner.get("_v076_projection_flush_scheduled")) or bool(owner.get("_projection_emit_pending"))
  var tick_before: int = int(kernel.call("current_tick"))
  var published_before: int = public_views.size()
  var phase_clock_before: Dictionary = kernel.call("world_phase_snapshot") as Dictionary
  var clock_before: int = int(owner.get("_clock_msec"))
  if pending_before and _test_probe_tail_guard:
   var pending_status: Dictionary = (owner.get("_v076_batch_maintenance") as Callable).call("status") as Dictionary
   var probe_stage: String = str(pending_status.get("stage", ""))
   if probe_stage in ["tail_dbg", "tail_commodity"] and int(pending_status.get("tail_actor_index", 0)) == 1 and not tail_probe_done.has(probe_stage):
    tail_probe_done[probe_stage] = true
    check((owner.get("_player_ids") as Array).size() > 1, "guard failure occurs after one actual committed actor with another still remaining")
    var before_guard_state: PackedByteArray = var_to_bytes(_test_tail_readonly_state(owner))
    var before_guard_clock: PackedByteArray = var_to_bytes(kernel.call("world_phase_snapshot"))
    var guard_public_before: int = public_views.size()
    var save_attempt: Dictionary = intent(flow, "persistence.save", {})
    check(not bool(save_attempt.get("accepted", true)) and str(save_attempt.get("reason_code", "")) == "tick_consumer_pending", "actual save input is rejected by the original pending Tick barrier")
    check(var_to_bytes(_test_tail_readonly_state(owner)) == before_guard_state, "blocked save does not mutate per-seat fees, RNG, GDP or authority")
    var guard_receipts_before: PackedByteArray = var_to_bytes(receipts)
    var helper_before: Dictionary = (owner.get("_v076_batch_maintenance") as Callable).call("metrics") as Dictionary
    var guard_steps: Array[Dictionary] = []
    if _test_inject_tail_guard_failure:
     var original_adapter: Variant = owner.get("_v076_monster_production_adapter")
     check(is_instance_valid(original_adapter) and is_same(original_adapter, flow.get("_v076_production_adapter")), "fault probe starts with the real bound native production adapter")
     owner.set("_v076_monster_production_adapter", null)
     for retry_index: int in range(3):
      # Actual production Flow -> Kernel nonce -> bound original Tick callback.
      # No fake worker, source verdict, plan, authority input or ACK is supplied.
      var nonce_before_block: int = int(flow.get("_v076_ai_pending_nonce"))
      flow.call("_process", 0.0)
      check(int(flow.get("_v076_ai_pending_nonce")) == nonce_before_block + 1, "blocked actual Flow polls and re-pends once per render without spinning the nonce")
      var blocked: Dictionary = (owner.get("_v076_batch_maintenance") as Callable).call("status") as Dictionary
      check(bool(blocked.get("active", false)) and bool(blocked.get("pending", false)) and bool(blocked.get("guard_blocked", false)), "real native source guard retains a blocked owned cursor")
      check(blocked.get("stage") == probe_stage and int(blocked.get("tail_actor_index", -1)) == 1, "source guard cannot restart or replay the already committed actor")
      check(int(flow.get("_v076_ai_pending_tick")) == tick_before and int(kernel.call("current_tick")) == tick_before, "outer Flow and Kernel retain the original pending committed Tick")
      check(var_to_bytes(kernel.call("world_phase_snapshot")) == before_guard_clock and var_to_bytes(_test_tail_readonly_state(owner)) == before_guard_state, "blocked actual resumes keep complete authority, original phase, world/frozen Tick and Owner clock unchanged")
      check(public_views.size() == guard_public_before and var_to_bytes(receipts) == guard_receipts_before, "blocked actual resumes publish no partial authority or duplicate result receipt")
      check(var_to_bytes((owner.get("_v076_batch_maintenance") as Callable).call("metrics")) == var_to_bytes(helper_before), "blocked source guard executes no native tail fragment or actor twice")
      check(str(flow.get("_v076_ai_pending_fault")).is_empty() and str(kernel.get("_world_consumer_failure")).is_empty(), "outer production continuation does not halt or clear a repairable source guard")
      guard_steps.append({"retry": retry_index, "status": blocked, "tick": kernel.call("current_tick"), "nonce": flow.get("_v076_ai_pending_nonce"), "published_view_count": public_views.size()})
     owner.set("_v076_monster_production_adapter", original_adapter)
     check(is_same(owner.get("_v076_monster_production_adapter"), original_adapter), "retry restores the exact original native adapter, not a substitute authority")
    guard_retry_observations.append({"stage": probe_stage, "actor_index": 1, "source_failure_injected": _test_inject_tail_guard_failure, "save_attempt": save_attempt, "blocked_steps": guard_steps})
  var call_started: int = Time.get_ticks_usec()
  if enabled and pending_before:
   # Exactly one original Kernel continuation makes the intermediate actor
   # boundary reproducible for fault injection; its bound Flow callback does
   # the normal ACK, capture and cursor cleanup. No scene/authority is mocked.
   var resumed: Dictionary = kernel.call("resume_pending_tick_consumer", Callable(flow, "_on_v076_tick_committed"), int(flow.get("_v076_ai_pending_tick")), int(flow.get("_v076_ai_pending_nonce"))) as Dictionary
   check(bool(resumed.get("accepted", false)), "actual native Kernel resumes the original bound consumer")
  else:
   flow.call("_process", 0.0 if pending_before or publication_pending_before or original_timer_pending_before else 0.05)
  var elapsed: int = Time.get_ticks_usec() - call_started
  cpu_usec += elapsed
  max_cpu_usec = maxi(max_cpu_usec, elapsed)
  calls += 1
  if publication_pending_before:
   publication_wait_frames += 1
  if original_timer_pending_before:
   original_timer_wait_frames += 1
  if not pending_before and not publication_pending_before and not original_timer_pending_before:
   elapsed_advance_calls += 1
  if pending_before:
   pending_frames += 1
   check(int(kernel.call("current_tick")) == tick_before and int(owner.get("_clock_msec")) == clock_before,
    "pending continuation preserves committed tick and Owner clock")
  if int(flow.get("_v076_ai_pending_tick")) > 0:
   var nonce: int = int(flow.get("_v076_ai_pending_nonce"))
   var status: Dictionary = (owner.get("_v076_batch_maintenance") as Callable).call("status") as Dictionary
   check(nonce > 0 and bool(status.get("active", false)) and int(status.get("tick", -1)) == int(kernel.call("current_tick")), "real Kernel nonce owns same batch cursor")
   if str(status.get("stage", "")).begins_with("tail_"):
    observed_tail_pending_frames += 1
    tail_stage_observations.append({"stage": status.get("stage"), "tick": kernel.call("current_tick"), "clock_msec": owner.get("_clock_msec"), "tick_before": tick_before, "clock_before_msec": clock_before,
     "owner_phase": owner.call("phase"), "published_view_count": public_views.size(), "nonce": nonce})
    check(public_views.size() == published_before, "pending tail does not publish partial per-seat authority state")
    if pending_before:
     check(var_to_bytes(kernel.call("world_phase_snapshot")) == var_to_bytes(phase_clock_before), "pending tail keeps original authoritative world phase and effective tick frozen")
   var rejected_close: Dictionary = (owner.get("_v076_batch_maintenance") as Callable).call("close") as Dictionary
   check(not bool(rejected_close.get("accepted", true)) and bool(((owner.get("_v076_batch_maintenance") as Callable).call("status") as Dictionary).get("active", false)), "raw reflected close cannot discard active cursor")
  if not str(flow.get("_v076_ai_pending_fault")).is_empty() or not str(flow.get("_v076_projection_barrier_fault")).is_empty() or not str(kernel.get("_world_consumer_failure")).is_empty():
   break # Preserve the real fault instead of spending the remaining budget.
  await process_frame
 check(str(owner.call("phase")) == "maintenance", "complete resolving boundary reaches original maintenance phase")
 check(int(flow.get("_v076_ai_pending_tick")) == 0 and not bool(((owner.get("_v076_batch_maintenance") as Callable).call("status") as Dictionary).get("active", true)), "one final ACK clears both owned cursors")
 var drain: int = 0
 while (bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) \
  or bool(owner.get("_v076_projection_flush_scheduled")) or bool(owner.get("_projection_emit_pending"))) and drain < 2000:
  flow.call("_process", 0.0)
  await process_frame
  drain += 1
 check(drain < 2000, "complete FIFO publication drain without advancing new tick")
 var complete: Dictionary = kernel.call("capture_snapshot") as Dictionary
 check(bool(complete.get("accepted", false)), "complete authority export after final ACK")
 var authority: Dictionary = _test_complete_authority(owner)
 for field: String in ["_v076_last_committed_tick", "_processed_facility_damage_intents", "_facility_effect_commit_witness", "_facility_damage_bridge_state",
  "_facility_effect_attempt_count", "_facility_effect_replay_count", "_facility_effect_duplicate_commit_count", "_facility_effect_identity_collision_count", "_facility_effect_orphan_replay_count",
  "_combat_facility_damage_receipt_count", "_combat_facility_damage_fizzle_count", "_combat_autonomy_completed_batch_id"]:
  authority[field] = _copy(owner.get(field))
 authority["kernel_complete_snapshot"] = complete.get("snapshot", {})
 var commodity_terminal_proof: Dictionary = _test_commodity_native_binding_proof(flow, owner, commodity_genesis_inputs)
 var commodity_checkpoint_proof: Dictionary = _test_commodity_checkpoint_proof(authority, commodity_terminal_proof)
 var commodity_metadata: Dictionary = {
  "enabled": _test_commodity_case, "genesis": commodity_genesis_proof, "terminal": commodity_terminal_proof,
  "checkpoint": commodity_checkpoint_proof, "public_views": commodity_view_process_metadata,
 }
 if _test_commodity_case:
  check(bool(commodity_genesis_proof.get("valid", false)) and bool(commodity_terminal_proof.get("valid", false)) and bool(commodity_checkpoint_proof.get("valid", false)), "actual native genesis/terminal formula, all owner bindings and complete checkpoint fingerprint independently verified")
 var metrics: Dictionary = (owner.get("_v076_batch_maintenance") as Callable).call("metrics") as Dictionary
 if enabled:
  check(pending_frames > 0, "opt-in actually yields while owning same committed tick")
  check(observed_tail_pending_frames > 0, "native shared batch tail actually yielded under the original Kernel nonce")
  check(int((metrics.get("tail_dbg_actor", {}) as Dictionary).get("count", 0)) == (owner.get("_player_ids") as Array).size(), "each actual owned DBG complete authority operation occurs exactly once in original seat order")
  check(int((metrics.get("tail_commodity_actor", {}) as Dictionary).get("count", 0)) == ((owner.get("_player_ids") as Array).size() if _test_commodity_case else 0), "each sealed native commodity boundary occurs exactly once; standard mode remains outside commodity candidate")
  for tail_section: String in ["tail_begin", "tail_asset_track", "tail_base_finish", "tail_final_publication"]:
   check(int((metrics.get(tail_section, {}) as Dictionary).get("count", 0)) == 1, "one exact original shared " + tail_section + " operation")
  check(int((metrics.get("worker_plan_taken", {}) as Dictionary).get("count", 0)) == 2, "both original damage boundaries use actual owned worker plans")
  for section: String in ["prepare", "autonomy", "publish", "tail"]:
   check(int((metrics.get(section, {}) as Dictionary).get("count", 0)) == 1, "one original " + section + " stage")
  for section: String in ["begin_worker", "ready_join"]:
   check(int((metrics.get(section, {}) as Dictionary).get("count", 0)) == 2, "two original " + section + " stages")
 else:
  check(pending_frames == 0 and metrics.is_empty(), "default-OFF uses original synchronous path without qualifying or worker")
 if enabled and _test_probe_tail_guard:
  check(tail_probe_done.has("tail_dbg"), "real guard/retry probe ran after one native DBG actor commit")
  if _test_commodity_case:
   check(tail_probe_done.has("tail_commodity"), "real guard/retry probe ran after one native commodity actor commit")
  check(guard_retry_observations.size() == (2 if _test_commodity_case else 1), "all required intermediate guard probes were exercised")
 var fault_observation: Dictionary = {"ai_fault": flow.get("_v076_ai_pending_fault"), "projection_fault": flow.get("_v076_projection_barrier_fault"), "kernel_failure": kernel.get("_world_consumer_failure"), "clear_reason": flow.get("_v076_retained_elapsed_clear_reason"), "publication": flow.call("projection_publication_snapshot"), "pending": flow.call("pending_submission_tick_snapshot"), "human_elapsed_held": flow.get("_v076_decision_held_elapsed_us")}
 var captured: Dictionary = {"enabled": enabled, "fault_observation": fault_observation, "authority": authority, "official_receipts": _final_receipts(receipts),
  "raw_receipts": receipts, "commodity_case": _test_commodity_case, "commodity_process_metadata": commodity_metadata, "guard_probes": guard_retry_observations, "source_failure_injected": _test_inject_tail_guard_failure, "tail_stage_observations": tail_stage_observations, "observed_tail_pending_frames": observed_tail_pending_frames, "public_views": public_views, "public_view_process_metadata": public_view_process_metadata, "cpu_usec": cpu_usec, "max_cpu_usec": max_cpu_usec,
  "calls": calls, "pending_frames": pending_frames, "publication_wait_frames": publication_wait_frames, "original_timer_wait_frames": original_timer_wait_frames, "elapsed_advance_calls": elapsed_advance_calls, "metrics": metrics, "tick": kernel.call("current_tick")}
 print("V076_BATCH_MAINTENANCE_STAGE_CPU|" + JSON.stringify({"enabled": enabled, "cpu_usec": cpu_usec, "max_cpu_usec": max_cpu_usec, "calls": calls, "pending_frames": pending_frames, "publication_wait_frames": publication_wait_frames, "original_timer_wait_frames": original_timer_wait_frames, "elapsed_advance_calls": elapsed_advance_calls, "metrics": metrics, "tick": kernel.call("current_tick")}))
 flow.queue_free()
 for cleanup_frame: int in range(3):
  await process_frame
 return captured
func _test_tail_readonly_state(owner: Node) -> Dictionary:
 # Detached state only; capture_checkpoint has an issued-capability side effect.
 var result: Dictionary = {}
 for field: String in ["_match_id", "_phase", "_batch_number", "_clock_msec", "_player_ids", "_v076_last_committed_tick", "_asset_state", "_asset_balances", "_facility_state", "_facility_slots", "_solar_state", "_region_sunlit", "_public_history", "_projection_emit_coalesced", "_projection_emit_pending", "_v076_commodity_requested_setup", "_v076_commodity_policy", "_v076_commodity_session", "_v076_commodity_facts_revision", "_v076_commodity_world_tick", "_v076_commodity_facts_dirty", "_v076_commodity_reservations", "_v076_commodity_gdp_cache"]:
  result[field] = _copy(owner.get(field))
 result["track_raw_state"] = _copy((owner.get("_track_core") as Object).get("_state"))
 result["kernel_complete_authority_projection"] = (owner.get("_v076_time_kernel") as Object).call("_authority_projection")
 result["combat_full_checkpoint_state"] = (owner.get("_combat_owner") as Object).call("_checkpoint_state")
 result["cash_raw_states"] = {}
 for actor: Variant in owner.get("_cash_by_player") as Dictionary:
  result["cash_raw_states"][actor] = _copy((owner.get("_cash_by_player") as Dictionary)[actor].get("_state"))
 for field: String in ["_processed_facility_damage_intents", "_facility_effect_commit_witness", "_facility_damage_bridge_state", "_facility_effect_attempt_count", "_facility_effect_replay_count", "_facility_effect_duplicate_commit_count", "_facility_effect_identity_collision_count", "_facility_effect_orphan_replay_count", "_combat_facility_damage_receipt_count", "_combat_facility_damage_fizzle_count", "_combat_autonomy_completed_batch_id"]:
  result[field] = _copy(owner.get(field))
 result["dbg_raw_states"] = {}
 for actor: String in owner.get("_player_ids") as Array:
  result["dbg_raw_states"][actor] = _copy((owner.get("_dbg_by_player") as Dictionary)[actor].get("_state"))
 var commodity: Variant = owner.get("_v076_commodity_core")
 if is_instance_valid(commodity):
  result["commodity_full_dto"] = commodity.call("_state_dto")
  result["commodity_inventory"] = (commodity.get("_inventory") as Object).call("capture_state")
 return result

func _test_complete_authority(owner: Node) -> Dictionary:
 var result: Dictionary = _raw_authority(owner)
 for field: String in ["_v076_chapter_start_contract", "_v076_commodity_requested_setup", "_v076_commodity_policy", "_v076_commodity_session", "_v076_commodity_facts_revision", "_v076_commodity_world_tick", "_v076_commodity_facts_dirty", "_v076_commodity_reservations", "_v076_commodity_gdp_cache"]:
  result[field] = _copy(owner.get(field))
 var commodity: Variant = owner.get("_v076_commodity_core")
 if is_instance_valid(commodity):
  # Once per final branch, the same actual complete checkpoint API as original.
  var checkpoint: Dictionary = commodity.call("capture_checkpoint", str(owner.get("_v076_commodity_session"))) as Dictionary
  check(bool(checkpoint.get("accepted", false)), "complete native commodity checkpoint captures every owner lock and inventory")
  result["commodity_complete_checkpoint"] = checkpoint
 return result
# Native session is a scene-local rollback capability. Validate the exact
# Owner-genesis formula and every bound port before mapping a detached copy.
func _test_commodity_native_binding_proof(flow: Node, owner: Node, inputs: Dictionary) -> Dictionary:
 var observed: Dictionary = {"enabled": _test_commodity_case, "valid": false, "genesis_inputs": inputs.duplicate(true)}
 if not _test_commodity_case:
  observed["valid"] = str(owner.get("_v076_commodity_session")).is_empty()
  return observed
 var token_inputs: Dictionary = {"runtime_instance_id": inputs["runtime_instance_id"],
  "attempt_sequence": inputs["attempt_sequence"], "transaction_id": inputs["transaction_id"]}
 var expected: String = "commodity.session." + JSON.stringify(token_inputs).sha256_text().to_lower()
 var actual: Variant = owner.get("_v076_commodity_session")
 var core: Variant = owner.get("_v076_commodity_core")
 var facade: Variant = owner.get("_v076_commodity_facade")
 var bridge: Variant = owner.get("_v076_commodity_bridge")
 var native: bool = is_same(owner.get("_v076_projection_port"), flow) and is_same(flow.get("_runtime_owner"), owner) \
  and owner.get_script() == load("res://scripts/v075_runtime/v075_runtime_owner.gd") \
  and int(inputs["runtime_instance_id"]) == owner.get_instance_id() \
  and int(inputs["attempt_sequence"]) == int(owner.get("_new_game_initialization_attempt_sequence")) \
  and int(inputs["match_sequence"]) == int(owner.get("_match_sequence")) \
  and int(inputs["seed"]) == int(owner.get("_seed")) \
  and typeof(actual) == TYPE_STRING and actual == expected \
  and is_instance_valid(core) and core.get_script() == load("res://scripts/v076/economy/v076_commodity_runtime_core.gd") \
  and is_instance_valid(facade) and facade.get_script() == load("res://scripts/v076/economy/v076_commodity_native_owner_facade.gd") \
  and is_instance_valid(bridge) and bridge.get_script() == load("res://scripts/v076/economy/v076_commodity_install_authority_bridge.gd")
 if not native:
  observed["reason"] = "native_genesis_formula_or_owned_ports_not_proven"
  return observed
 var economy_state: Object = core.get("_state") as Object
 var inventory: Object = core.get("_inventory") as Object
 var inventory_state: Dictionary = inventory.call("capture_state") as Dictionary
 var dbg_bindings: Dictionary = {}
 var exact: bool = economy_state != null and economy_state.get("session_id") == expected \
  and inventory_state.get("session_id") == expected and facade.get("_session_id") == expected and bridge.get("_session_id") == expected \
  and is_same(bridge.get("_core"), core) and is_same(bridge.get("_native"), facade)
 for actor: String in owner.get("_player_ids") as Array:
  var dbg: Object = (owner.get("_dbg_by_player") as Dictionary)[actor] as Object
  var binding: Variant = dbg.get("_commodity_install_session_id")
  var same_native: bool = dbg.get_script() == load("res://scripts/v07_semantic/v07_dbg_deck_core.gd") \
   and is_same((facade.get("_ports") as Dictionary).get(actor), dbg)
  dbg_bindings[actor] = {"session_id": binding, "exact_native_port": same_native}
  exact = exact and same_native and typeof(binding) == TYPE_STRING and binding == expected
 observed.merge({"valid": exact, "expected_session_id": expected, "actual_session_id": actual,
  "core_session_id": economy_state.get("session_id"), "inventory_session_id": inventory_state.get("session_id"),
  "facade_session_id": facade.get("_session_id"), "bridge_session_id": bridge.get("_session_id"),
  "dbg_bindings": dbg_bindings, "source_formula_location": "scripts/v075_runtime/v075_runtime_owner.gd:1396,1472,13265",
  "native_owner_instance_id": owner.get_instance_id()}, true)
 return observed

func _test_commodity_view_identity_observation(flow: Node, view: Dictionary, index: int) -> Dictionary:
 var observed: Dictionary = {"row_index": index, "valid": false, "enabled": _test_commodity_case}
 if not _test_commodity_case:
  observed["valid"] = true
  return observed
 var owner: Node = flow.get_node_or_null("V075RuntimeOwner")
 var economy: Variant = view.get("commodity_economy")
 if owner == null or not is_same(owner.get("_v076_projection_port"), flow) or not is_same(flow.get("_runtime_owner"), owner) \
  or owner.get_script() != load("res://scripts/v075_runtime/v075_runtime_owner.gd") or not economy is Dictionary:
  return observed
 var session_value: Variant = (economy as Dictionary).get("session_id")
 var actual: Variant = owner.get("_v076_commodity_session")
 observed.merge({"valid": typeof(session_value) == TYPE_STRING and not str(session_value).is_empty() and session_value == actual,
  "snapshot_session_id": session_value, "native_session_id": actual, "native_owner_instance_id": owner.get_instance_id()}, true)
 return observed

func _test_commodity_checkpoint_proof(authority: Dictionary, binding_proof: Dictionary) -> Dictionary:
 var observed: Dictionary = {"valid": false}
 if not _test_commodity_case:
  observed["valid"] = true
  return observed
 var returned: Variant = authority.get("commodity_complete_checkpoint")
 if not bool(binding_proof.get("valid", false)) or not returned is Dictionary:
  return observed
 var checkpoint: Variant = (returned as Dictionary).get("checkpoint")
 var fingerprint: Variant = (returned as Dictionary).get("fingerprint")
 if not checkpoint is Dictionary or typeof(fingerprint) != TYPE_STRING:
  return observed
 var payload: Dictionary = checkpoint as Dictionary
 var session: String = str(binding_proof.get("expected_session_id", ""))
 var calculated: String = _test_commodity_wire.fingerprint(payload)
 var valid: bool = not calculated.is_empty() and calculated == fingerprint and payload.get("session_id") == session \
  and (payload.get("state", {}) as Dictionary).get("session_id") == session \
  and (payload.get("inventory", {}) as Dictionary).get("session_id") == session \
  and authority.get("_v076_commodity_session") == session
 observed.merge({"valid": valid, "native_complete_fingerprint": fingerprint, "independently_calculated_fingerprint": calculated,
  "unchanged_complete_checkpoint_fields": payload.keys(), "session_id": session}, true)
 return observed

func _test_commodity_mapping_proven(branch: Dictionary) -> bool:
 if not bool(branch.get("commodity_case", false)):
  return true
 var proof: Dictionary = branch.get("commodity_process_metadata", {}) as Dictionary
 if not bool((proof.get("genesis", {}) as Dictionary).get("valid", false)) \
  or not bool((proof.get("terminal", {}) as Dictionary).get("valid", false)) \
  or not bool((proof.get("checkpoint", {}) as Dictionary).get("valid", false)):
  return false
 var session: String = str((proof["genesis"] as Dictionary)["expected_session_id"])
 if (proof["terminal"] as Dictionary).get("expected_session_id") != session:
  return false
 var views: Array = branch.get("public_views", []) as Array
 var rows: Array = proof.get("public_views", []) as Array
 if rows.size() != views.size():
  return false
 for index: int in range(rows.size()):
  var row: Dictionary = rows[index] as Dictionary
  if not bool(row.get("valid", false)) or int(row.get("row_index", -1)) != index \
   or row.get("snapshot_session_id") != session or row.get("native_session_id") != session \
   or row.get("native_owner_instance_id") != (proof["genesis"] as Dictionary).get("native_owner_instance_id"):
   return false
 return true

func _test_authority_in_proven_session(branch: Dictionary, target_session: String) -> Dictionary:
 var raw: Dictionary = branch["authority"] as Dictionary
 if not bool(branch.get("commodity_case", false)):
  return raw
 check(_test_commodity_mapping_proven(branch), "only independently proven native scene capability paths may map across fresh scenes")
 if not _test_commodity_mapping_proven(branch):
  return raw # Failed proof never licenses a field deletion or guessed replacement.
 var copied: Dictionary = raw.duplicate(true)
 var payload: Dictionary = (copied["commodity_complete_checkpoint"] as Dictionary)["checkpoint"] as Dictionary
 copied["_v076_commodity_session"] = target_session
 payload["session_id"] = target_session
 (payload["state"] as Dictionary)["session_id"] = target_session
 (payload["inventory"] as Dictionary)["session_id"] = target_session
 (copied["commodity_complete_checkpoint"] as Dictionary)["fingerprint"] = _test_commodity_wire.fingerprint(payload)
 return copied

func _test_diff(a: Variant, b: Variant, path: String, out: Array[String]) -> void:
 if out.size() >= 64:
  return
 if typeof(a) != typeof(b):
  out.append(path + " TYPE")
 elif a is Dictionary:
  for k: Variant in a:
   if not b.has(k):
    out.append(path + "." + str(k) + " MISSING")
   else:
    _test_diff(a[k], b[k], path + "." + str(k), out)
  for k: Variant in b:
   if not a.has(k):
    out.append(path + "." + str(k) + " EXTRA")
 elif a is Array:
  if a.size() != b.size():
   out.append(path + " LENGTH " + str(a.size()) + " -> " + str(b.size()))
  for i: int in range(mini(a.size(), b.size())):
   _test_diff(a[i], b[i], path + "[" + str(i) + "]", out)
 elif a != b:
  out.append(path + " " + str(a).left(120) + " -> " + str(b).left(120))
# Process metadata includes proven native adapter Object ID and commodity scene capability. Every raw
# snapshot is retained. Only the commodity full-checkpoint fingerprint is re-derived after a proven session mapping; no generation, viewer or gameplay field is
# omitted, normalized or accepted through this metadata exception.
func _test_adapter_identity_observation(flow: Node, view: Dictionary, index: int) -> Dictionary:
 var observed: Dictionary = {"row_index": index, "valid": false}
 var owner: Node = flow.get_node_or_null("V075RuntimeOwner")
 if owner == null or not is_same(owner.get("_v076_projection_port"), flow):
  observed["reason"] = "actual_owner_port_missing"
  return observed
 var identity_value: Variant = view.get("map_player_read_model_identity")
 var viewer_value: Variant = view.get("viewer_id")
 var adapters_value: Variant = owner.get("_player_map_adapters")
 if not (identity_value is Dictionary) or typeof(viewer_value) != TYPE_STRING or not (adapters_value is Dictionary):
  observed["reason"] = "native_identity_shape_missing"
  return observed
 var identity: Dictionary = identity_value as Dictionary
 var required: Array[String] = ["viewer_id", "adapter_instance_id", "input_generation", "projection_fingerprint", "map_fingerprint"]
 if identity.size() != required.size():
  observed["reason"] = "native_identity_fields_changed"
  return observed
 for key: Variant in identity:
  if typeof(key) != TYPE_STRING or not required.has(key):
   observed["reason"] = "native_identity_fields_changed"
   return observed
 if typeof(identity.get("adapter_instance_id")) != TYPE_STRING or typeof(identity.get("viewer_id")) != TYPE_STRING \
  or identity.get("viewer_id") != viewer_value:
  observed["reason"] = "native_identity_type_or_viewer_changed"
  return observed
 var adapter: Variant = (adapters_value as Dictionary).get(viewer_value)
 if not (adapter is RefCounted) or not is_instance_valid(adapter) or adapter.get_script() != _test_native_map_adapter:
  observed["reason"] = "unknown_or_unbound_adapter"
  return observed
 var native_id: String = str(adapter.get_instance_id())
 observed["viewer_id"] = viewer_value
 observed["snapshot_adapter_instance_id"] = identity["adapter_instance_id"]
 observed["native_adapter_instance_id"] = native_id
 observed["native_script_path"] = "res://scripts/v074/player/v074_player_map_projection_adapter.gd"
 observed["exact_native_script"] = true
 observed["valid"] = identity["adapter_instance_id"] == native_id
 if not bool(observed["valid"]):
  observed["reason"] = "snapshot_id_not_actual_bound_native_id"
 return observed

func _test_branch_adapter_metadata(branch: Dictionary, label: String) -> Dictionary:
 var views: Array = branch["public_views"] as Array
 var proofs: Array = branch["public_view_process_metadata"] as Array
 var complete: bool = proofs.size() == views.size() and not views.is_empty()
 var all_native: bool = complete
 var stable: bool = complete
 var native_id: String = ""
 for index: int in range(mini(proofs.size(), views.size())):
  var proof: Dictionary = proofs[index] as Dictionary
  var identity: Dictionary = (views[index] as Dictionary).get("map_player_read_model_identity", {}) as Dictionary
  var valid: bool = bool(proof.get("valid", false)) and bool(proof.get("exact_native_script", false)) \
   and int(proof.get("row_index", -1)) == index and typeof(proof.get("snapshot_adapter_instance_id")) == TYPE_STRING \
   and proof.get("snapshot_adapter_instance_id") == identity.get("adapter_instance_id") \
   and proof.get("snapshot_adapter_instance_id") == proof.get("native_adapter_instance_id")
  all_native = all_native and valid
  var row_id: String = str(proof.get("native_adapter_instance_id", ""))
  if index == 0:
   native_id = row_id
  stable = stable and not native_id.is_empty() and row_id == native_id
 check(complete, label + " process identity proof covers every complete raw public view")
 check(all_native, label + " every snapshot adapter ID equals its actual owned native adapter ID")
 check(stable, label + " native adapter instance is stable within this original scene")
 return {"valid": complete and all_native and stable, "row_count": views.size(), "proof_count": proofs.size(),
  "native_adapter_instance_id": native_id, "stable_within_scene": stable}

func _test_exact_public_views_without_adapter_id(branch: Dictionary, target_session: String) -> Array:
 var copied: Array = (branch["public_views"] as Array).duplicate(true)
 var map_session: bool = bool(branch.get("commodity_case", false)) and _test_commodity_mapping_proven(branch)
 for row: Variant in copied:
  var identity: Dictionary = (row as Dictionary)["map_player_read_model_identity"] as Dictionary
  identity.erase("adapter_instance_id")
  if map_session:
   ((row as Dictionary)["commodity_economy"] as Dictionary)["session_id"] = target_session
 return copied

func _test_compare_verified_public_views(off: Dictionary, on: Dictionary, diff: Array[String]) -> Dictionary:
 var off_proof: Dictionary = _test_branch_adapter_metadata(off, "OFF")
 var on_proof: Dictionary = _test_branch_adapter_metadata(on, "ON")
 var distinct: bool = bool(off_proof.get("valid", false)) and bool(on_proof.get("valid", false)) \
  and off_proof["native_adapter_instance_id"] != on_proof["native_adapter_instance_id"]
 check(distinct, "two separately instantiated native scenes have genuinely different adapter IDs")
 var raw_equal: bool = var_to_bytes(off["public_views"]) == var_to_bytes(on["public_views"])
 var semantic_equal: bool = false
 var separated_metadata: Array[Dictionary] = []
 if distinct:
  var off_raw: Array = off["public_views"] as Array
  var on_raw: Array = on["public_views"] as Array
  check(off_raw.size() == on_raw.size(), "OFF/ON complete public view event counts match")
  for index: int in range(mini(off_raw.size(), on_raw.size())):
   separated_metadata.append({"row_index": index,
    "off_adapter_instance_id": (off_raw[index] as Dictionary)["map_player_read_model_identity"]["adapter_instance_id"],
    "on_adapter_instance_id": (on_raw[index] as Dictionary)["map_player_read_model_identity"]["adapter_instance_id"]})
  var target_session: String = str((off["authority"] as Dictionary).get("_v076_commodity_session", ""))
  var native_session_proven: bool = _test_commodity_mapping_proven(off) and _test_commodity_mapping_proven(on)
  check(native_session_proven, "commodity view session exception requires native formula, actual ports and every emitted raw view proof")
  var off_semantic: Array = _test_exact_public_views_without_adapter_id(off, target_session)
  var on_semantic: Array = _test_exact_public_views_without_adapter_id(on, target_session)
  _test_diff(off_semantic, on_semantic, "public_views_typed_semantic", diff)
  semantic_equal = var_to_bytes(off_semantic) == var_to_bytes(on_semantic)
  check(semantic_equal, "complete typed public view semantic equality except independently proven native adapter and commodity scene capability paths")
 else:
  # Failed/unknown ownership never licenses deletion of a field.
  _test_diff(off["public_views"], on["public_views"], "public_views", diff)
  check(raw_equal, "invalid native metadata proof requires original complete public view byte equality")
 return {"definition": "Typed semantic equality plus independently verified native scene-local adapter/session metadata; not whole-byte equality",
  "allowed_process_metadata_paths": ["public_views[i].map_player_read_model_identity.adapter_instance_id", "public_views[i].commodity_economy.session_id (commodity case only, verified native genesis capability)"],
  "commodity_session_matched_view_count": (off["public_views"] as Array).size() if bool(off.get("commodity_case", false)) and _test_commodity_mapping_proven(off) and _test_commodity_mapping_proven(on) else 0,
  "full_raw_views_retained": true, "raw_public_views_byte_equal": raw_equal,
  "typed_semantic_byte_equal": semantic_equal, "metadata_exception_applied": distinct,
  "off_proof": off_proof, "on_proof": on_proof, "metadata_rows": separated_metadata}

func run() -> void:
 for path: String in _test_bindings:
  check(FileAccess.get_file_as_string(path).sha256_text().to_upper() == _test_bindings[path], "exact source binding " + path)
 if not failures.is_empty():
  print("V076_BATCH_TAIL_CURSOR_COMPONENT_V4|status=FAIL|source_binding_invalid")
  quit(1)
  return
 var flags: Array[String] = [_test_flag, "SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER"]
 var saved: Dictionary = {}
 for flag: String in flags:
  saved[flag] = OS.get_environment(flag)
  OS.set_environment(flag, "")
 var cases: Array[Dictionary] = []
 var diff: Array[String] = []
 for commodity_case: bool in [false, true]:
  _test_commodity_case = commodity_case
  var off: Dictionary = await _test_one(false)
  var on: Dictionary = await _test_one(true)
  var public_view_comparison: Dictionary = {"metadata_exception_applied": false}
  if not off.is_empty() and not on.is_empty():
   for field: String in ["authority", "official_receipts", "raw_receipts"]:
    var compared: Variant = _test_authority_in_proven_session(on, str((off["authority"] as Dictionary).get("_v076_commodity_session", ""))) if field == "authority" else on[field]
    _test_diff(off[field], compared, ("commodity" if commodity_case else "standard") + "." + field, diff)
    check(var_to_bytes(off[field]) == var_to_bytes(compared), "complete typed OFF/ON " + field + " semantic equality; only independently proven native scene session and recomputed complete checkpoint fingerprint may map")
   public_view_comparison = _test_compare_verified_public_views(off, on, diff)
  _test_probe_tail_guard = true
  _test_inject_tail_guard_failure = false
  var guard_reference: Dictionary = await _test_one(true)
  _test_inject_tail_guard_failure = true
  var guard_retry: Dictionary = await _test_one(true)
  _test_probe_tail_guard = false
  _test_inject_tail_guard_failure = false
  var guard_public_comparison: Dictionary = {"metadata_exception_applied": false}
  if not guard_reference.is_empty() and not guard_retry.is_empty():
   for field: String in ["authority", "official_receipts", "raw_receipts"]:
    var compared: Variant = _test_authority_in_proven_session(guard_retry, str((guard_reference["authority"] as Dictionary).get("_v076_commodity_session", ""))) if field == "authority" else guard_retry[field]
    _test_diff(guard_reference[field], compared, ("commodity" if commodity_case else "standard") + ".guard_retry." + field, diff)
    check(var_to_bytes(guard_reference[field]) == var_to_bytes(compared), "complete typed native guard retry " + field + " semantic equality, including every actual barrier rejection receipt in original order")
   if not off.is_empty():
    check(var_to_bytes(off["authority"]) == var_to_bytes(_test_authority_in_proven_session(guard_retry, str((off["authority"] as Dictionary).get("_v076_commodity_session", "")))), "blocked source retries and rejected save retain full original authority/RNG/fees/GDP/Kernel final result in its proven native session")
   guard_public_comparison = _test_compare_verified_public_views(guard_reference, guard_retry, diff)
  cases.append({"verified_authority_session_mapping_paths": ["authority._v076_commodity_session", "authority.commodity_complete_checkpoint.checkpoint.session_id", "authority.commodity_complete_checkpoint.checkpoint.state.session_id", "authority.commodity_complete_checkpoint.checkpoint.inventory.session_id"], "verified_session_authority_match_count": 4 if commodity_case else 0, "derived_checkpoint_fingerprint_recomputed_count": 1 if commodity_case else 0, "commodity_case": commodity_case, "off": off, "on": on, "public_view_comparison": public_view_comparison, "guard_reference": guard_reference, "guard_retry": guard_retry, "guard_public_comparison": guard_public_comparison})
 var output: String = OS.get_environment("V076_BATCH_MAINTENANCE_COMPONENT_OUTPUT_DIR")
 if not output.is_empty():
  DirAccess.make_dir_recursive_absolute(output)
  var file: FileAccess = FileAccess.open(output.path_join("batch-tail-cursor-parity.json"), FileAccess.WRITE)
  if file != null:
   file.store_string(JSON.stringify({"cases": cases, "diff": diff, "failures": failures, "checks": checks}))
   file.close()
 for flag: String in flags:
  OS.set_environment(flag, str(saved[flag]))
 print("V076_BATCH_TAIL_CURSOR_COMPONENT_V4|status=%s|checks=%d|failures=%s|diff=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures), JSON.stringify(diff)])
 quit(0 if failures.is_empty() else 1)
