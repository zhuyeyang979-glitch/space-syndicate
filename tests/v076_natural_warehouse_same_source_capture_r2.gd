extends "res://tests/v076_natural_warehouse_same_source_capture_r1.gd"

# Final precise-clock observer. No product writes or implicit clock guesses.
var _pair_clock_finalized := false

func _goods_lock_and_resolve(purpose: String, require_income: bool) -> bool:
	if not await super._goods_lock_and_resolve(purpose, require_income):
		return false
	if not _pair_saved or _pair_clock_finalized:
		return true
	var path := _capture_root.path_join("warehouse-pair-input.variant")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _goods_fail("real pair input unavailable for exact commit clock")
	var value: Variant = bytes_to_var(file.get_buffer(file.get_length()))
	file.close()
	if not value is Dictionary or value.get("schema") != "v076.real_warehouse_pair_input.v1":
		return _goods_fail("real pair input shape mismatch")
	var payload: Dictionary = value
	var state: RefCounted = _goods_core().get("_state") as RefCounted
	payload["schema"] = "v076.real_warehouse_pair_input.v2"
	payload["actual_commit_current_tick"] = int(state.get("current_tick"))
	payload["actual_commit_world_tick"] = int(state.get("world_tick"))
	payload["actual_commit_kernel_tick"] = int(_runtime.get("_v076_time_kernel").call("current_tick"))
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(var_to_bytes(payload.section))
	payload["actual_start_section_bytes_sha256"] = hash.finish().hex_encode()
	var bytes := var_to_bytes(payload)
	if not _chapter_expect(bytes.size() <= 8388608, "exact-clock pair input remains bounded"):
		return false
	file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return _goods_fail("exact-clock pair input cannot be saved")
	file.store_buffer(bytes)
	file.close()
	_pair_clock_finalized = true
	_cmp_record("exact_actual_post_action_clocks_saved", {
		"schema": payload.schema, "source_current_tick": payload.section.state.current_tick,
		"source_world_tick": payload.section.state.world_tick,
		"actual_commit_current_tick": payload.actual_commit_current_tick,
		"actual_commit_world_tick": payload.actual_commit_world_tick,
		"actual_commit_kernel_tick": payload.actual_commit_kernel_tick,
		"sha256": FileAccess.get_sha256(path), "model_clocks_may_not_be_guessed": true})
	return true
