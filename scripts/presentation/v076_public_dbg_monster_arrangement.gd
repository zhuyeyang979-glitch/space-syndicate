extends RefCounted

# Display classification over an existing native queue binding. This never
# creates a command, reads live authority, changes a target, or mutates input.
static func allows(action: Dictionary, locked: bool = false) -> bool:
	if action.get("action_domain") != "monster" or action.get("private_direct_action", false) != false:
		return false
	var binding_value: Variant = action.get("card_action_binding")
	if not (binding_value is Dictionary):
		return false
	var binding: Dictionary = binding_value as Dictionary
	var card_value: Variant = action.get("source_card_instance_id" if locked else "card_instance_id")
	var definition_value: Variant = action.get("source_card_definition_id" if locked else "card_definition_id")
	var actor_value: Variant = action.get("actor_id")
	if typeof(card_value) != TYPE_STRING or (card_value as String).is_empty() \
			or typeof(definition_value) != TYPE_STRING or (definition_value as String).is_empty() \
			or typeof(actor_value) != TYPE_STRING or (actor_value as String).is_empty():
		return false
	# This schema belongs to normal personal DBG cards. Bound skills and the
	# Stage4 private military input Owner have different source contracts.
	return binding.get("schema_id") == "v07.personal_dbg.authoritative_card_action_binding.v1" \
		and typeof(binding.get("schema_version")) == TYPE_INT and binding.get("schema_version") == 1 \
		and binding.get("authority_domain_id") == "v07.personal_dbg" \
		and binding.get("authoritative_zone") == "committed_escrow" \
		and binding.get("expected_action_lifecycle") == "v075.combat.queue_resolve_personal_discard" \
		and binding.get("card_instance_id") == card_value \
		and binding.get("card_definition_id") == definition_value \
		and binding.get("owner_player_id") == actor_value \
		and typeof(binding.get("zone_revision")) == TYPE_INT and int(binding.get("zone_revision")) > 0 \
		and (locked or action.get("authority_zone") == "committed_escrow")


static func queued(queue_value: Variant) -> bool:
	if not (queue_value is Array):
		return false
	for action_value in queue_value as Array:
		if action_value is Dictionary and allows(action_value as Dictionary):
			return true
	return false


static func row(entry: Dictionary) -> bool:
	# Recognize the existing output shape of an admitted ordinary card. No
	# private binding, card ID, or definition is added to a rival's public row.
	return entry.get("action_domain") == "monster" \
		and entry.get("public_batch_entry") == true \
		and entry.get("public_card_face_projection") == true \
		and entry.get("projection_role") in ["public_pending_card", "public_batch_card", "public_card_receipt"] \
		and entry.get("authority_zone") in ["pending_public_submission", "public_batch"] \
		and entry.get("card_face_mode") in ["face", "back"] \
		and typeof(entry.get("presentation_correlation_id")) == TYPE_STRING \
		and str(entry.get("presentation_correlation_id")).begins_with("public.card.") \
		and entry.get("private_direct_action", false) == false
