extends "res://tests/v076_batch_tail_cursor_component_v3.gd"
# New regression, actual Main and original Kernel callback. Not FPS/visual acceptance.
# Root binds selected full sources before copying this E-only candidate to D.
const _macro_flag: String = "SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING"
const _macro_helper_path: String = "res://scripts/presentation/v076_batch_combat_maintenance_pending.gd"
const _macro_bindings := {
 "res://scripts/v075_runtime/v075_runtime_owner.gd": "104CE944D2CA8B4C4EAF7EEA96512540C4AE673A44D6A3C12B27766558BF6A1B",
 "res://scripts/v073_runtime/v073_sample_runtime_owner.gd": "73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB",
 "res://scripts/v075_runtime/v075_application_flow.gd": "3E9BF79456D5A9935BA55899DDF45C5ABF547EDFAF0E1A45BECF71A08CD96EBB",
 "res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "0CC388B5192DD80DB7FD8B25ADA2DD9ED0E976EF14725C8541BED4A4424775E7",
 "res://scripts/v07_semantic/v07_dbg_deck_core.gd": "08085E79E76925E445C842A7A3721BCC837FD7CFA5931CB73803A1A611881E02",
 "res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd": "98D3329EA693E806C9E4D54F93FD5C4A83A927608DD58A169048BE987A2AE93F",
 "res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd": "BE3C401163C0C00C5A0F23EB303AF2AF2D3C5400F99E5A7CF4E8F014E845E869",
 "res://scripts/v076/simulation/v076_deterministic_kernel.gd": "7E3CE50634DF235338F04C0100D3AA2340D73AEC91EABE2068FE7BE4C5F983C4",
 "res://tests/v076_batch_tail_cursor_component_v3.gd": "A5AD6A1BD62CAC96D572BE308D15801BEAA278C9B06952885E60A7988B9AA08A",
 "res://tests/v076_pending_actual_main_fifo_paired.gd": "68993D91E3155C97461F513A550FCB9373A41B1208BCC6DDEB4D01EED5D3686E",
}

func _macro_status(owner: Node) -> Dictionary:
 return (owner.get("_v076_batch_maintenance") as Callable).call("status") as Dictionary

func _macro_metrics(owner: Node) -> Dictionary:
 return (owner.get("_v076_batch_maintenance") as Callable).call("metrics") as Dictionary

func _macro_count(metrics: Dictionary, section: String) -> int:
 return int((metrics.get(section, {}) as Dictionary).get("count", 0))

func _macro_fault_free(flow: Node, kernel: Node) -> bool:
 return str(flow.get("_v076_ai_pending_fault")).is_empty() \
  and str(flow.get("_v076_projection_barrier_fault")).is_empty() \
  and str(kernel.get("_world_consumer_failure")).is_empty()

func _macro_quiet(flow: Node, owner: Node) -> bool:
 return int(flow.get("_v076_ai_pending_tick")) == 0 \
  and not bool(_macro_status(owner).get("active", true)) \
  and not bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", true)) \
  and not bool(owner.get("_v076_projection_flush_scheduled")) \
  and not bool(owner.get("_projection_emit_pending")) \
  and int(owner.get("_v076_macro_projection_flush_tick")) == 0

func _macro_phase_authority(owner: Node) -> Dictionary:
 # Detached raw values: no capability-issuing checkpoints inside partial Tick.
 var values: Dictionary = _test_tail_readonly_state(owner)
 for field: String in ["_seed", "_opened_at_msec", "_submission_deadline_msec", "_hidden_order", "_submission_identity_sequence",
  "_queued_by_player", "_locked_by_player", "_maintenance_done", "_public_progress_points", "_final_settlement",
  "_victory_qualification_latched", "_victory_settlement_pending", "_victory_qualification_source_revision", "_victory_qualification_batch_number",
  "_runtime_error_count", "_invalid_action_count", "_invalid_action_reasons", "_nonfinite_count", "_hidden_info_violation_count", "_dual_authority_count",
  "_combat_monster_purchase_count", "_combat_first_monster_purchase_batch", "_combat_military_purchase_count", "_combat_first_military_purchase_batch",
  "_v075_acquisition_opportunities", "_v075_acquisition_last_domain", "_v075_acquisition_facility_count", "_v075_acquisition_monster_count",
  "_v075_acquisition_military_count", "_v075_acquisition_facility_since_combat", "_v075_acquisition_last_combat_opportunity", "_v075_acquisition_deferred_count",
  "_v075_acquisition_hook_count", "_v075_acquisition_rejection_count", "_v075_acquisition_no_mutation_violation_count",
  "_v076_deck_lifecycle_lineage_failure_count", "_v076_deck_lifecycle_receipt_count", "_v076_deck_lifecycle_receipt_ids", "_v076_deck_lifecycle_duplicate_count", "_v076_deck_lifecycle_collision_count",
  "_v075_ai_public_action_by_actor", "_v075_ai_observation_count_by_actor", "_v075_ai_observation_witness_by_actor", "_v075_ai_observation_witness_sequence", "_v075_ai_public_action_sequence",
  "_combat_ai_private_skill_count", "_combat_ai_military_region_count", "_combat_ai_military_monster_count", "_combat_ai_invalid_target_count"]:
  values[field] = _copy(owner.get(field))
 return values

func _macro_drive_once(flow: Node, owner: Node, kernel: Node, permit_elapsed: bool) -> Dictionary:
 var pending_tick: int = int(flow.get("_v076_ai_pending_tick"))
 var before_tick: int = int(kernel.call("current_tick"))
 var before_clock: int = int(owner.get("_clock_msec"))
 if pending_tick > 0:
  # Actual native nonce and bound consumer, never a reflective Owner commit/fake ACK.
  var resumed: Dictionary = kernel.call("resume_pending_tick_consumer", Callable(flow, "_on_v076_tick_committed"),
   pending_tick, int(flow.get("_v076_ai_pending_nonce"))) as Dictionary
  check(bool(resumed.get("accepted", false)), "native Kernel resumes original bound consumer")
  check(int(kernel.call("current_tick")) == before_tick and int(owner.get("_clock_msec")) == before_clock,
   "continuation keeps committed Tick and decision clock")
 else:
  var blocked: bool = not _macro_quiet(flow, owner)
  flow.call("_process", 0.05 if permit_elapsed and not blocked else 0.0)
 return {"tick_before": before_tick, "clock_before": before_clock, "pending_before": pending_tick > 0,
  "tick": kernel.call("current_tick"), "clock": owner.get("_clock_msec"), "status": _macro_status(owner)}

func _macro_until_quiet_phase(flow: Node, owner: Node, kernel: Node, phase_name: String, batch: int, trace: Array) -> bool:
 var stop_usec: int = Time.get_ticks_usec() + 120_000_000
 var calls: int = 0
 while calls < 1600 and Time.get_ticks_usec() < stop_usec:
  if str(owner.call("phase")) == phase_name and int(owner.get("_batch_number")) == batch and _macro_quiet(flow, owner):
   return true
  if str(owner.call("phase")) in ["failed", "settled", "terminal_draining"] or not _macro_fault_free(flow, kernel):
   return false
  var row: Dictionary = _macro_drive_once(flow, owner, kernel, true)
  if bool(row["pending_before"]) or bool((row["status"] as Dictionary).get("active", false)):
   trace.append(row)
  calls += 1
  await process_frame
 return false

func _macro_probe_partial(flow: Node, owner: Node, kernel: Node, rows: Array, views: Array, stream: Array, inject: bool) -> Dictionary:
 var source: GDScript = load(_macro_helper_path) as GDScript
 var original_source: String = source.source_code
 var before_state: PackedByteArray = var_to_bytes(_macro_phase_authority(owner))
 var before_phase: PackedByteArray = var_to_bytes(kernel.call("world_phase_snapshot"))
 var before_tick: int = int(kernel.call("current_tick"))
 var before_clock: int = int(owner.get("_clock_msec"))
 var before_metrics: PackedByteArray = var_to_bytes(_macro_metrics(owner))
 var before_views: PackedByteArray = var_to_bytes(views)
 var stage: String = str(_macro_status(owner).get("stage", ""))
 # Same official save rejection in reference and mismatch schedules.
 var saved: Dictionary = intent(flow, "persistence.save", {})
 check(not bool(saved.get("accepted", true)) and str(saved.get("reason_code", "")) == "tick_consumer_pending",
  "partial macro rejects official save")
 check(var_to_bytes(_macro_phase_authority(owner)) == before_state, "rejected partial save keeps authority")
 var before_rows: PackedByteArray = var_to_bytes(rows)
 var before_stream: PackedByteArray = var_to_bytes(stream)
 var probes: Array = []
 if inject:
  # In-memory source-only fault. No reload, binding replacement, disk edit or trusted verdict.
  source.source_code = original_source + "\n# regression-only in-memory source mismatch\n"
  check(source.source_code != original_source and is_same(source, load(_macro_helper_path)),
   "source text changes with unchanged actual script identity")
  for attempt: int in range(3):
   var old_nonce: int = int(flow.get("_v076_ai_pending_nonce"))
   flow.call("_process", 0.0)
   var status: Dictionary = _macro_status(owner)
   check(int(flow.get("_v076_ai_pending_nonce")) == old_nonce + 1, "repairable mismatch polls once")
   check(bool(status.get("active", false)) and bool(status.get("guard_blocked", false)) and str(status.get("stage", "")) == stage,
    "source mismatch freezes macro cursor without replay or sync fallback")
   check(int(kernel.call("current_tick")) == before_tick and int(owner.get("_clock_msec")) == before_clock
    and int(flow.get("_v076_ai_pending_tick")) == before_tick, "mismatch cannot ACK or advance Tick")
   check(var_to_bytes(_macro_phase_authority(owner)) == before_state and var_to_bytes(kernel.call("world_phase_snapshot")) == before_phase,
    "blocked source keeps complete fees DBG assets GDP phase and authority")
   check(var_to_bytes(rows) == before_rows and var_to_bytes(views) == before_views and var_to_bytes(stream) == before_stream,
    "blocked source adds no receipt or projection")
   check(var_to_bytes(_macro_metrics(owner)) == before_metrics and _macro_fault_free(flow, kernel),
    "blocked source executes no native piece and creates no permanent fault")
   probes.append({"attempt": attempt, "status": status, "tick": before_tick, "nonce": flow.get("_v076_ai_pending_nonce")})
   await process_frame
  source.source_code = original_source
  check(source.source_code == original_source, "restore exact original source without replacement or reload")
 # Original Timer entry itself; no manufactured scheduled/pending flag.
 # This proves callback hold, not natural Timer delivery if scheduled was false.
 var timer_state: PackedByteArray = var_to_bytes(_macro_phase_authority(owner))
 var timer_rows: PackedByteArray = var_to_bytes(rows)
 var timer_views: PackedByteArray = var_to_bytes(views)
 var timer_stream: PackedByteArray = var_to_bytes(stream)
 var scheduled_before: bool = bool(owner.get("_v076_projection_flush_scheduled"))
 owner.call("_flush_v076_coalesced_projection")
 check(var_to_bytes(_macro_phase_authority(owner)) == timer_state, "original partial flush cannot mutate authority")
 check(var_to_bytes(rows) == timer_rows and var_to_bytes(views) == timer_views and var_to_bytes(stream) == timer_stream,
  "original Timer callback cannot add partial projection")
 check(int(owner.get("_v076_macro_projection_flush_tick")) == before_tick and bool(_macro_status(owner).get("active", false)),
  "held Timer is fenced to original owned Tick")
 return {"stage": stage, "tick": before_tick, "save_receipt": saved, "source_mismatch": inject, "blocked_resumes": probes,
  "scheduled_before_callback": scheduled_before, "natural_timer_delivery_claimed": false,
  "timer_scheduled": owner.get("_v076_projection_flush_scheduled"), "projection_emit_pending": owner.get("_projection_emit_pending")}

func _macro_capture(enabled: bool, probe_partial: bool = false, inject_source: bool = false, early_finish: bool = false) -> Dictionary:
 OS.set_environment(_macro_flag, "1" if enabled else "")
 var main: Node = MainScene.instantiate()
 var flow: Node = main.get_node("V075RuntimeComposition")
 flow.process_mode = Node.PROCESS_MODE_DISABLED
 root.add_child(main)
 for frame: int in range(4):
  await process_frame
 var receipts: Array = _observe(flow)
 var public_views: Array = []
 var public_view_process_metadata: Array[Dictionary] = []
 var stream: Array = []
 for signal_name: String in RECEIPT_CHANNELS:
  var channel: String = str(RECEIPT_CHANNELS[signal_name])
  flow.connect(signal_name, func(row: Dictionary) -> void: stream.append({"channel": channel, "payload": row.duplicate(true)}))
 flow.connect("projection_changed", func(view: Dictionary) -> void:
  public_view_process_metadata.append(_test_adapter_identity_observation(flow, view, public_views.size()))
  stream.append({"channel": "projection", "view_index": public_views.size(), "payload": view.duplicate(true)})
  public_views.append(view.duplicate(true))
 )
 var started: Dictionary = intent(flow, "new_game.start", {"player_count": 8, "seed": 900626424, "map_seed": 900626424,
  "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
 check(bool(started.get("accepted", false)), "official eight-seat actual Main genesis")
 for frame: int in range(4):
  await process_frame
 var screen: Node = main.get_node("V075GameScreen")
 for node: Node in main.find_children("CoachSkipAll", "Button", true, false):
  var button: Button = node as Button
  if button.is_visible_in_tree() and not button.disabled:
   button.emit_signal("pressed")
 for frame: int in range(6):
  await process_frame
 check(not bool(screen.get("_coach_pacing_gate_active")), "official coach skip releases gate")
 var menu: Node = main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
 check(menu != null and menu.has_method("close_to_table"), "authored Main menu lifecycle")
 if menu != null and menu.has_method("close_to_table"):
  check(bool(menu.call("close_to_table")), "official menu closes to active table")
 check(bool(intent(flow, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)), "official 1x pace")
 for frame: int in range(3):
  await process_frame
 var owner: Node = flow.get_node("V075RuntimeOwner")
 var kernel: Node = flow.get_node("V076DeterministicKernel")
 check(owner.get_script().resource_path == "res://scripts/v075_runtime/v075_runtime_owner.gd" and owner.get("_v076_projection_port") == flow
  and owner.get("_v076_time_kernel") == kernel and owner.get_parent() == flow and kernel.get_parent() == flow,
  "authored Main native Owner Flow Kernel bindings")
 check(int(kernel.call("current_tick")) == 0 and int(flow.get("_effective_playtest_pace_multiplier")) == 1
  and flow.process_mode == Node.PROCESS_MODE_DISABLED, "pristine clock controlled real 1x Main")
 var tick_connections: Array[Dictionary] = kernel.get_signal_connection_list("tick_committed")
 check(tick_connections.size() == 1 and tick_connections[0].get("callable") == Callable(flow, "_on_v076_tick_committed")
  and int(tick_connections[0].get("flags", -1)) == 0, "one synchronous native tick consumer")
 var trace: Array = []
 var phase_authority: Dictionary = {"initial_submission": _macro_phase_authority(owner)}
 var initial_batch: int = int(owner.get("_batch_number"))
 var selected: Dictionary = {}
 for option: Variant in (flow.call("local_snapshot") as Dictionary).get("legal_actions", []) as Array:
  if option is Dictionary and str((option as Dictionary).get("action_domain", "facility")) == "facility":
   selected = (option as Dictionary).duplicate(true)
   break
 check(not selected.is_empty(), "existing legal Starter avoids all PASS")
 if not bool(started.get("accepted", false)) or selected.is_empty():
  main.queue_free()
  await process_frame
  return {}
 check(bool(intent(flow, "card.queue", {"card_instance_id": str(selected.get("card_instance_id", "")),
  "target_slot_id": str(selected.get("target_slot_id", ""))}).get("accepted", false)), "official Starter queue")
 check(bool(intent(flow, "submission.lock", {}).get("accepted", false)), "official submission lock")
 var maintenance_ready: bool = await _macro_until_quiet_phase(flow, owner, kernel, "maintenance", initial_batch, trace)
 check(maintenance_ready, "original resolving boundary and FIFO reach maintenance")
 var metrics_before: Dictionary = _macro_metrics(owner)
 var boundary_clock: Dictionary = kernel.call("world_phase_snapshot") as Dictionary
 var deadline_tick: int = int((boundary_clock.get("phase", {}) as Dictionary).get("deadline_tick", -1))
 check(deadline_tick > int(kernel.call("current_tick")), "actual maintenance deadline remains future")
 check(not bool((owner.get("_maintenance_done") as Dictionary).get(str(owner.call("local_player_id")), true)),
  "local human keeps actual maintenance open for expiry")
 phase_authority["maintenance"] = _macro_phase_authority(owner)
 var probes: Array = []
 var macro_trace: Array = []
 var seen_stages: Dictionary = {}
 var probed: bool = false
 var completed: bool = false
 if maintenance_ready and early_finish:
  var ended: Dictionary = intent(flow, "maintenance.finish", {})
  check(bool(ended.get("accepted", false)), "official early finish remains supported")
 var stop_usec: int = Time.get_ticks_usec() + 120_000_000
 var drive_calls: int = 0
 while maintenance_ready and drive_calls < 1800 and Time.get_ticks_usec() < stop_usec:
  if str(owner.call("phase")) == "submission" and int(owner.get("_batch_number")) == initial_batch + 1 and _macro_quiet(flow, owner):
   completed = true
   break
  if str(owner.call("phase")) in ["failed", "settled", "terminal_draining"] or not _macro_fault_free(flow, kernel):
   break
  var status: Dictionary = _macro_status(owner)
  var stage: String = str(status.get("stage", ""))
  if stage.begins_with("macro_"):
   seen_stages[stage] = true
  if enabled and probe_partial and not probed and stage == "macro_begin_actor" \
   and _macro_count(_macro_metrics(owner), "macro_begin_actor") - _macro_count(metrics_before, "macro_begin_actor") == 1:
   probes.append(await _macro_probe_partial(flow, owner, kernel, receipts, public_views, stream, inject_source))
   probed = true
  var result: Dictionary = _macro_drive_once(flow, owner, kernel, true)
  if stage.begins_with("macro_") or str((result["status"] as Dictionary).get("stage", "")).begins_with("macro_"):
   macro_trace.append(result)
  drive_calls += 1
  await process_frame
 check(completed, "natural completion reaches next submission after ACK and publication drain")
 check(_macro_fault_free(flow, kernel), "no native consumer projection or Flow fault")
 check(int(owner.get("_batch_number")) == initial_batch + 1, "next batch opens once")
 check(int(kernel.call("current_tick")) < deadline_tick if early_finish else int(kernel.call("current_tick")) == deadline_tick,
  "early finish precedes expiry; natural completion stays in original deadline Tick")
 check(_macro_quiet(flow, owner), "cursors FIFO original Timer finish before human input")
 phase_authority["next_submission"] = _macro_phase_authority(owner)
 var complete: Dictionary = kernel.call("capture_snapshot") as Dictionary
 check(bool(complete.get("accepted", false)), "complete Kernel export only after ACK")
 var authority: Dictionary = _test_complete_authority(owner)
 for field: String in ["_v076_last_committed_tick", "_processed_facility_damage_intents", "_facility_effect_commit_witness", "_facility_damage_bridge_state",
  "_facility_effect_attempt_count", "_facility_effect_replay_count", "_facility_effect_duplicate_commit_count", "_facility_effect_identity_collision_count", "_facility_effect_orphan_replay_count",
  "_combat_facility_damage_receipt_count", "_combat_facility_damage_fizzle_count", "_combat_autonomy_completed_batch_id"]:
  authority[field] = _copy(owner.get(field))
 authority["kernel_complete_snapshot"] = complete.get("snapshot", {})
 var metrics: Dictionary = _macro_metrics(owner)
 var deltas: Dictionary = {}
 for section: String in ["macro", "macro_expiry_actor", "macro_finish_boundary", "macro_begin_prepare", "macro_begin_actor", "macro_base_publication", "macro_combat_begin_and_publication"]:
  deltas[section] = _macro_count(metrics, section) - _macro_count(metrics_before, section)
 if enabled and not early_finish:
  check(deltas["macro"] == 1 and deltas["macro_expiry_actor"] == 8 and deltas["macro_begin_actor"] == 8,
   "one macro has exactly one ordered expiry and initialization step per seat")
  for section: String in ["macro_finish_boundary", "macro_begin_prepare", "macro_base_publication", "macro_combat_begin_and_publication"]:
   check(deltas[section] == 1, "one original " + section + " piece")
  for stage: String in ["macro_expiry", "macro_finalize", "macro_begin_prepare", "macro_begin_actor", "macro_base_finish", "macro_combat_finish"]:
   check(seen_stages.has(stage), "actual pending scope observed " + stage)
  if probe_partial:
   check(probed, "partial probe ran after one committed native begin seat")
 else:
  check(deltas["macro"] == 0 and macro_trace.is_empty(), "OFF or early finish retains sync macro path; no performance claim")
 print("V076_MACRO_ACTUAL_MAIN_BRANCH|" + JSON.stringify({"enabled": enabled, "probe": probe_partial, "mismatch": inject_source,
  "early_finish": early_finish, "completed": completed, "tick": kernel.call("current_tick"), "deadline_tick": deadline_tick,
  "drive_calls": drive_calls, "macro_deltas": deltas, "receipts": receipts.size(), "views": public_views.size(), "stream": stream.size()}))
 var captured: Dictionary = {"enabled": enabled, "phase_authority": phase_authority, "authority": authority,
  "official_receipts": _final_receipts(receipts), "raw_receipts": receipts, "public_views": public_views,
  "public_view_process_metadata": public_view_process_metadata, "delivered_stream": stream, "probes": probes,
  "macro_trace": macro_trace, "resolving_trace": trace, "macro_deltas": deltas, "metrics": metrics,
  "deadline_tick": deadline_tick, "tick": kernel.call("current_tick"), "early_finish": early_finish}
 main.queue_free()
 for frame: int in range(4):
  await process_frame
 return captured

func _macro_compare(a: Dictionary, b: Dictionary, label: String, diff: Array[String]) -> Dictionary:
 if a.is_empty() or b.is_empty():
  check(false, label + " both real branches return evidence")
  return {}
 for field: String in ["phase_authority", "authority", "official_receipts", "raw_receipts"]:
  _test_diff(a[field], b[field], label + "." + field, diff)
  check(var_to_bytes(a[field]) == var_to_bytes(b[field]), label + " complete typed " + field + " equality without normalization")
 var views_proof: Dictionary = _test_compare_verified_public_views(a, b, diff)
 var stream_equal: bool = false
 if bool(views_proof.get("metadata_exception_applied", false)):
  var stream_a: Array = (a["delivered_stream"] as Array).duplicate(true)
  var stream_b: Array = (b["delivered_stream"] as Array).duplicate(true)
  for branch: Array in [stream_a, stream_b]:
   for row: Dictionary in branch:
    if str(row.get("channel", "")) == "projection":
     var identity: Dictionary = (row["payload"] as Dictionary)["map_player_read_model_identity"] as Dictionary
     identity.erase("adapter_instance_id")
  _test_diff(stream_a, stream_b, label + ".delivered_stream", diff)
  stream_equal = var_to_bytes(stream_a) == var_to_bytes(stream_b)
 else:
  _test_diff(a["delivered_stream"], b["delivered_stream"], label + ".delivered_stream", diff)
  stream_equal = var_to_bytes(a["delivered_stream"]) == var_to_bytes(b["delivered_stream"])
 check(stream_equal, label + " complete cross-channel receipt projection FIFO equality; only independently proven adapter ID exception")
 return {"views": views_proof, "delivered_stream_typed_equal": stream_equal}

func _macro_lossless_export_branch(branch: Dictionary) -> Dictionary:
 # All original snapshot/authority fields stay complete. Payloads are stored
 # once; references require complete typed decode equality before admission.
 var exported: Dictionary = branch.duplicate(false)
 var encoded: Array = []
 var decoded: Array = []
 var raw_views: Array = branch.get("public_views", []) as Array
 var raw_receipts: Array = branch.get("raw_receipts", []) as Array
 var receipt_cursor: int = 0
 for raw_row: Dictionary in branch.get("delivered_stream", []) as Array:
  var row: Dictionary = raw_row.duplicate(false)
  var collection: String = ""
  var index: int = -1
  if str(raw_row.get("channel", "")) == "projection":
   var view_index: int = int(raw_row.get("view_index", -1))
   if view_index >= 0 and view_index < raw_views.size() and var_to_bytes(raw_row.get("payload")) == var_to_bytes(raw_views[view_index]):
    collection = "public_views"
    index = view_index
  else:
   for receipt_index: int in range(receipt_cursor, raw_receipts.size()):
    var receipt_row: Dictionary = raw_receipts[receipt_index] as Dictionary
    if receipt_row.get("channel") == raw_row.get("channel") and var_to_bytes(receipt_row.get("receipt")) == var_to_bytes(raw_row.get("payload")):
     collection = "raw_receipts"
     index = receipt_index
     receipt_cursor = receipt_index + 1
     break
  if index >= 0:
   row.erase("payload")
   row["payload_ref"] = {"collection": collection, "index": index}
   var restored: Dictionary = row.duplicate(false)
   restored.erase("payload_ref")
   restored["payload"] = raw_views[index] if collection == "public_views" else (raw_receipts[index] as Dictionary)["receipt"]
   check(var_to_bytes(restored) == var_to_bytes(raw_row), "lossless FIFO reference preserves every typed field")
   decoded.append(restored)
  else:
   # Unknown shape stays complete rather than being silently filtered.
   decoded.append(raw_row)
  encoded.append(row)
 check(var_to_bytes(decoded) == var_to_bytes(branch.get("delivered_stream", [])), "typed FIFO decode equals complete original stream")
 exported["delivered_stream"] = encoded
 exported["stream_storage_codec"] = "V076LosslessTypedPayloadReferencesV1"
 return exported

func _macro_evidence_export(result: Dictionary) -> Dictionary:
 var exported: Dictionary = result.duplicate(false)
 var exported_cases: Array = []
 for raw_case: Dictionary in result.get("cases", []) as Array:
  var encoded_case: Dictionary = raw_case.duplicate(false)
  for key: String in ["off", "on", "reference", "restored"]:
   if raw_case.get(key) is Dictionary and (raw_case[key] as Dictionary).has("delivered_stream"):
    encoded_case[key] = _macro_lossless_export_branch(raw_case[key] as Dictionary)
  exported_cases.append(encoded_case)
 exported["cases"] = exported_cases
 exported["storage_codec"] = "V076LosslessTypedPayloadReferencesV1"
 return exported

func _macro_evidence_summary(result: Dictionary) -> Dictionary:
 var summaries: Array = []
 for test_case: Dictionary in result.get("cases", []) as Array:
  var summary: Dictionary = {"case": test_case.get("case", "")}
  for key: String in ["off", "on", "reference", "restored"]:
   var branch: Dictionary = test_case.get(key, {}) as Dictionary
   if branch.is_empty():
    continue
   summary[key] = {"tick": branch.get("tick", -1), "deadline_tick": branch.get("deadline_tick", -1),
    "raw_receipts": (branch.get("raw_receipts", []) as Array).size(), "public_views": (branch.get("public_views", []) as Array).size(),
    "delivered_stream": (branch.get("delivered_stream", []) as Array).size(), "macro_deltas": branch.get("macro_deltas", {}),
    "complete_authority_typed_sha256": _macro_raw_typed_sha256(var_to_bytes(branch.get("authority", {})))}
  summary["comparison"] = test_case.get("comparison", {})
  summaries.append(summary)
 return {"schema": "V076MacroActualMainSummaryV2", "checks": checks, "failures": failures,
  "diff": result.get("diff", []), "cases": summaries, "test_scope": result.get("test_scope", ""),
  "raw_typed_artifact": "macro-actual-main-regression.typed.bin",
  "raw_typed_codec": "V076LosslessTypedPayloadReferencesV1",
  "terminal_fullround_covered": result.get("terminal_fullround_covered", false),
  "natural_timer_delivery_covered": result.get("natural_timer_delivery_covered", false)}

func run() -> void:
 for path: String in _macro_bindings:
  check(FileAccess.get_file_as_string(path).sha256_text().to_upper() == _macro_bindings[path], "selected complete source binding " + path)
 if not failures.is_empty():
  print("V076_MACRO_PENDING_ACTUAL_MAIN_PAIRED_V2|status=FAIL|source_binding_invalid|failures=" + JSON.stringify(failures))
  quit(1)
  return
 var flags: Array[String] = [_macro_flag, "SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING",
  "SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_RECEIPT_DRAIN_PENDING", "SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE"]
 var saved: Dictionary = {}
 for flag: String in flags:
  saved[flag] = OS.get_environment(flag)
  OS.set_environment(flag, "")
 var requested: String = OS.get_environment("V076_MACRO_REGRESSION_CASES")
 if requested.is_empty():
  requested = "normal"
 var cases: Array = []
 var diff: Array[String] = []
 if "normal" in requested.split(","):
  var off: Dictionary = await _macro_capture(false)
  var on: Dictionary = await _macro_capture(true)
  cases.append({"case": "normal", "off": off, "on": on, "comparison": _macro_compare(off, on, "normal", diff)})
 if "guard" in requested.split(","):
  var reference: Dictionary = await _macro_capture(true, true, false)
  var restored: Dictionary = await _macro_capture(true, true, true)
  cases.append({"case": "source_mismatch_restore_and_original_timer_callback", "reference": reference, "restored": restored,
   "comparison": _macro_compare(reference, restored, "guard_restore", diff)})
 if "early" in requested.split(","):
  var off_early: Dictionary = await _macro_capture(false, false, false, true)
  var on_early: Dictionary = await _macro_capture(true, false, false, true)
  cases.append({"case": "manual_early_finish_sync_compatibility", "off": off_early, "on": on_early,
   "comparison": _macro_compare(off_early, on_early, "early_sync", diff)})
 check(not cases.is_empty(), "at least one real regression case executed")
 var result: Dictionary = {"schema": "V076MacroActualMainRegressionV1", "test_scope": "actual Main component parity, not visual or FPS acceptance",
  "cases": cases, "checks": checks, "failures": failures, "diff": diff, "terminal_fullround_covered": false, "natural_timer_delivery_covered": false}
 var output: String = OS.get_environment("V076_MACRO_REGRESSION_OUTPUT_DIR")
 if not output.is_empty():
  check(output.replace("/", "\\").to_upper().begins_with("E:\\"), "evidence is restricted to E")
  if output.replace("/", "\\").to_upper().begins_with("E:\\"):
   var evidence_export: Dictionary = _macro_evidence_export(result)
   evidence_export["checks"] = checks
   result["checks"] = checks
   DirAccess.make_dir_recursive_absolute(output)
   var file: FileAccess = FileAccess.open(output.path_join("macro-actual-main-regression.json"), FileAccess.WRITE)
   if file != null:
    file.store_string(JSON.stringify(_macro_evidence_summary(result)))
    file.close()
   var typed_file: FileAccess = FileAccess.open(output.path_join("macro-actual-main-regression.typed.bin"), FileAccess.WRITE)
   if typed_file != null:
    typed_file.store_var(evidence_export)
    typed_file.close()
 for flag: String in flags:
  OS.set_environment(flag, str(saved[flag]))
 print("V076_MACRO_PENDING_ACTUAL_MAIN_PAIRED_V2|status=%s|checks=%d|failures=%s|diff=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures), JSON.stringify(diff)])
 quit(0 if failures.is_empty() else 1)


func _macro_raw_typed_sha256(bytes: PackedByteArray) -> String:
 var context := HashingContext.new()
 var started: Error = context.start(HashingContext.HASH_SHA256)
 if started != OK:
  return ""
 var updated: Error = context.update(bytes)
 if updated != OK:
  return ""
 return context.finish().hex_encode()
