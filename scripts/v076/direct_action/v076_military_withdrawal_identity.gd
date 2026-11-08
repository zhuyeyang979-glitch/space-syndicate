extends RefCounted

# Native mission identity only. No clock, ledger, authority or state mutation.
# Actor and card identity enter only the SHA input; public IDs contain neither.
const SCHEMA := "V076MilitaryDBGWithdrawalIdentityV1"
const PREFIX := "intent.v076.military.withdraw."


static func request_id(submission_id: String, actor_id: String, card_instance_id: String) -> String:
	if submission_id.is_empty() or actor_id.is_empty() or card_instance_id.is_empty():
		return ""
	return PREFIX + JSON.stringify({
		"schema": SCHEMA,
		"submission_id": submission_id,
		"actor_id": actor_id,
		"card_instance_id": card_instance_id,
	}).sha256_text()
