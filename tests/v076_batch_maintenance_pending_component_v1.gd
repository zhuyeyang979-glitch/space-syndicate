extends "res://tests/v076_pending_actual_main_fifo_paired.gd"
# Authored RuntimeComposition, no screen / screenshot / performance acceptance.
# Same candidate source, default-OFF versus opt-in. No fake plan or ACK.
const _test_composition := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const _test_native_map_adapter := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const _test_flag: String = "SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING"
const _test_bindings := {
 "res://scripts/v074/player/v074_player_map_projection_adapter.gd": "E382C9A54CC2CB91074CA31949D6E941D46F77386B00E86DF2EEDDA262F91391",
 "res://scripts/v075_runtime/v075_runtime_owner.gd": "179C9599FF636DE3FB3B5EC0023BF3ECA5ABB012B34624576B654EA83A29CE8C",
 "res://scripts/v075_runtime/v075_application_flow.gd": "D17A2C028477E0E11B2140FEC69E31F896954B944AC55015FCC3E78D88AA0F83",
 "res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "5FB371F8E3873DF4C7A6D7C544CC65857B1CFA24CF2097F4AB3845414F0CC0D8",
 "res://scripts/v076/chapter/v076_military_chapter_witness.gd": "185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6",
 "res://scripts/v076/chapter/v076_military_chapter_objective.gd": "222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68",
 "res://scripts/v076/chapter/v076_chapter_objective_adapter.gd": "D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058",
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
 flow.connect("projection_changed", func(view: Dictionary) -> void:
  public_view_process_metadata.append(_test_adapter_identity_observation(flow, view, public_views.size()))
  public_views.append(view.duplicate(true))
 )
 var started: Dictionary = intent(flow, "new_game.start", {"player_count": 8, "seed": 900626424,
  "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
 check(bool(started.get("accepted", false)), "real eight-seat composition genesis")
 var owner: Node = flow.get_node("V075RuntimeOwner")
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
 var publication_wait_frames: int = 0
 var original_timer_wait_frames: int = 0
 var elapsed_advance_calls: int = 0
 var deadline: int = Time.get_ticks_usec() + 90_000_000
 while str(owner.call("phase")) not in ["maintenance", "failed", "settled"] and calls < 1600 and Time.get_ticks_usec() < deadline:
  var pending_before: bool = int(flow.get("_v076_ai_pending_tick")) > 0
  var publication_pending_before: bool = bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false))
  var original_timer_pending_before: bool = bool(owner.get("_v076_projection_flush_scheduled")) or bool(owner.get("_projection_emit_pending"))
  var tick_before: int = int(kernel.call("current_tick"))
  var clock_before: int = int(owner.get("_clock_msec"))
  var call_started: int = Time.get_ticks_usec()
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
 var authority: Dictionary = _raw_authority(owner)
 for field: String in ["_v076_last_committed_tick", "_processed_facility_damage_intents", "_facility_effect_commit_witness", "_facility_damage_bridge_state",
  "_facility_effect_attempt_count", "_facility_effect_replay_count", "_facility_effect_duplicate_commit_count", "_facility_effect_identity_collision_count", "_facility_effect_orphan_replay_count",
  "_combat_facility_damage_receipt_count", "_combat_facility_damage_fizzle_count", "_combat_autonomy_completed_batch_id"]:
  authority[field] = _copy(owner.get(field))
 authority["kernel_complete_snapshot"] = complete.get("snapshot", {})
 var metrics: Dictionary = (owner.get("_v076_batch_maintenance") as Callable).call("metrics") as Dictionary
 if enabled:
  check(pending_frames > 0, "opt-in actually yields while owning same committed tick")
  check(int((metrics.get("worker_plan_taken", {}) as Dictionary).get("count", 0)) == 2, "both original damage boundaries use actual owned worker plans")
  for section: String in ["prepare", "autonomy", "publish", "tail"]:
   check(int((metrics.get(section, {}) as Dictionary).get("count", 0)) == 1, "one original " + section + " stage")
  for section: String in ["begin_worker", "ready_join"]:
   check(int((metrics.get(section, {}) as Dictionary).get("count", 0)) == 2, "two original " + section + " stages")
 else:
  check(pending_frames == 0 and metrics.is_empty(), "default-OFF uses original synchronous path without qualifying or worker")
 var fault_observation: Dictionary = {"ai_fault": flow.get("_v076_ai_pending_fault"), "projection_fault": flow.get("_v076_projection_barrier_fault"), "kernel_failure": kernel.get("_world_consumer_failure"), "clear_reason": flow.get("_v076_retained_elapsed_clear_reason"), "publication": flow.call("projection_publication_snapshot"), "pending": flow.call("pending_submission_tick_snapshot"), "human_elapsed_held": flow.get("_v076_decision_held_elapsed_us")}
 var captured: Dictionary = {"enabled": enabled, "fault_observation": fault_observation, "authority": authority, "official_receipts": _final_receipts(receipts),
  "raw_receipts": receipts, "public_views": public_views, "public_view_process_metadata": public_view_process_metadata, "cpu_usec": cpu_usec, "max_cpu_usec": max_cpu_usec,
  "calls": calls, "pending_frames": pending_frames, "publication_wait_frames": publication_wait_frames, "original_timer_wait_frames": original_timer_wait_frames, "elapsed_advance_calls": elapsed_advance_calls, "metrics": metrics, "tick": kernel.call("current_tick")}
 print("V076_BATCH_MAINTENANCE_STAGE_CPU|" + JSON.stringify({"enabled": enabled, "cpu_usec": cpu_usec, "max_cpu_usec": max_cpu_usec, "calls": calls, "pending_frames": pending_frames, "publication_wait_frames": publication_wait_frames, "original_timer_wait_frames": original_timer_wait_frames, "elapsed_advance_calls": elapsed_advance_calls, "metrics": metrics, "tick": kernel.call("current_tick")}))
 flow.queue_free()
 for cleanup_frame: int in range(3):
  await process_frame
 return captured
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
# The sole process-metadata path is the native adapter Object ID. Every raw
# snapshot is retained. No generation, fingerprint, viewer or state field is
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

func _test_exact_public_views_without_adapter_id(raw: Array) -> Array:
 var copied: Array = raw.duplicate(true)
 for row: Variant in copied:
  var identity: Dictionary = (row as Dictionary)["map_player_read_model_identity"] as Dictionary
  identity.erase("adapter_instance_id")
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
  var off_semantic: Array = _test_exact_public_views_without_adapter_id(off_raw)
  var on_semantic: Array = _test_exact_public_views_without_adapter_id(on_raw)
  _test_diff(off_semantic, on_semantic, "public_views_typed_semantic", diff)
  semantic_equal = var_to_bytes(off_semantic) == var_to_bytes(on_semantic)
  check(semantic_equal, "complete typed OFF/ON public view equality except independently proven native process adapter ID")
 else:
  # Failed/unknown ownership never licenses deletion of a field.
  _test_diff(off["public_views"], on["public_views"], "public_views", diff)
  check(raw_equal, "invalid native metadata proof requires original complete public view byte equality")
 return {"definition": "Typed semantic equality plus independently verified scene-local adapter metadata; not whole-byte equality",
  "sole_process_metadata_path": "public_views[i].map_player_read_model_identity.adapter_instance_id",
  "full_raw_views_retained": true, "raw_public_views_byte_equal": raw_equal,
  "typed_semantic_byte_equal": semantic_equal, "metadata_exception_applied": distinct,
  "off_proof": off_proof, "on_proof": on_proof, "metadata_rows": separated_metadata}

func run() -> void:
 for path: String in _test_bindings:
  check(FileAccess.get_file_as_string(path).sha256_text().to_upper() == _test_bindings[path], "exact source binding " + path)
 if not failures.is_empty():
  print("V076_BATCH_MAINTENANCE_PENDING_COMPONENT_V1|status=FAIL|source_binding_invalid")
  quit(1)
  return
 var flags: Array[String] = [_test_flag, "SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER"]
 var saved: Dictionary = {}
 for flag: String in flags:
  saved[flag] = OS.get_environment(flag)
  OS.set_environment(flag, "")
 var off: Dictionary = await _test_one(false)
 var on: Dictionary = await _test_one(true)
 var diff: Array[String] = []
 var public_view_comparison: Dictionary = {"metadata_exception_applied": false}
 if not off.is_empty() and not on.is_empty():
  for field: String in ["authority", "official_receipts", "raw_receipts"]:
   _test_diff(off[field], on[field], field, diff)
   check(var_to_bytes(off[field]) == var_to_bytes(on[field]), "complete typed OFF/ON " + field + " byte equality; no field normalization")
  public_view_comparison = _test_compare_verified_public_views(off, on, diff)
 var output: String = OS.get_environment("V076_BATCH_MAINTENANCE_COMPONENT_OUTPUT_DIR")
 if not output.is_empty():
  DirAccess.make_dir_recursive_absolute(output)
  var file: FileAccess = FileAccess.open(output.path_join("batch-maintenance-parity.json"), FileAccess.WRITE)
  if file != null:
   file.store_string(JSON.stringify({"off": off, "on": on, "public_view_comparison": public_view_comparison, "diff": diff, "failures": failures, "checks": checks}))
   file.close()
 for flag: String in flags:
  OS.set_environment(flag, str(saved[flag]))
 print("V076_BATCH_MAINTENANCE_PENDING_COMPONENT_V1|status=%s|checks=%d|failures=%s|diff=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures), JSON.stringify(diff)])
 quit(0 if failures.is_empty() else 1)
