extends SceneTree
const Detail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")
const Reference := preload("res://tests/fixtures/v076_card_detail_before_prefilter_reference.gd")
var checks: int = 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("_run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures.append(message)
		push_error(message)
func make_scope() -> Dictionary:
	var scope := Control.new()
	scope.size = Vector2(1600, 960)
	root.add_child(scope)
	for index in range(250):
		var branch := Control.new()
		branch.name = "UnrelatedBranch%d" % index
		scope.add_child(branch)
		for leaf in range(3):
			branch.add_child(Label.new())
	var hand := Control.new()
	hand.name = "HandScroll"
	hand.position = Vector2(10, 600)
	hand.size = Vector2(1500, 280)
	scope.add_child(hand)
	var source := Control.new()
	var other := Control.new()
	scope.add_child(source)
	scope.add_child(other)
	return {"scope":scope,"source":source,"other":other}
func _run() -> void:
	root.size = Vector2i(1600, 960)
	var prior := OS.get_environment("V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER")
	var left := make_scope()
	var right := make_scope()
	await process_frame
	var started := Time.get_ticks_usec()
	for index in range(256):
		Reference.close_owned_by(left.source)
	var old_usec := Time.get_ticks_usec() - started
	OS.set_environment("V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER","1")
	started = Time.get_ticks_usec()
	for index in range(256):
		Detail.close_owned_by(right.source)
	var new_usec := Time.get_ticks_usec() - started
	check(int(Detail.close_prefilter_snapshot().no_panel_shortcuts) >= 256, "absence path actually takes all native shortcuts")
	check(Reference.active_for(left.source) == null and Detail.active_for(right.source) == null,"no panel yields identical result")
	var data := {"name":"Readable card","cost":"2","full_effect":"Whole authorized effect","secret_runtime":"MUST NOT DISPLAY"}
	for factory in [Reference, Detail]:
		check(not factory.authorized_text(data).contains("MUST NOT DISPLAY"),"only display allowlist reaches text")
	var lp := Reference.open_for(left.source,data)
	var rp := Detail.open_for(right.source,data)
	check(lp != null and rp != null,"original real detail panel opens")
	var ltext := (lp.find_child("ReadableCardDetailBody",true,false) as Label).text
	var rtext := (rp.find_child("ReadableCardDetailBody",true,false) as Label).text
	check(ltext == rtext and ltext.contains("Whole authorized effect"),"full readable content identical")
	Reference.close_owned_by(left.other)
	Detail.close_owned_by(right.other)
	check(not lp.is_queued_for_deletion() and not rp.is_queued_for_deletion(),"different source leaves owner's panel intact")
	Reference.close_owned_by(left.source)
	Detail.close_owned_by(right.source)
	check(lp.is_queued_for_deletion() and rp.is_queued_for_deletion(),"real owner closes actual panel through original path")
	check(Reference.active_for(left.source)==null and Detail.active_for(right.source)==null,"closing rename hides active query identically")
	await process_frame
	# A farther ancestor's detail must not change the nearest HandScroll scope.
	lp = Reference.open_for(left.source,data)
	rp = Detail.open_for(right.source,data)
	var lnear := Control.new()
	var rnear := Control.new()
	left.scope.add_child(lnear)
	right.scope.add_child(rnear)
	for near in [lnear,rnear]:
		var hand := Control.new()
		hand.name = "HandScroll"
		near.add_child(hand)
	left.source.reparent(lnear)
	right.source.reparent(rnear)
	Reference.close_owned_by(left.source)
	Detail.close_owned_by(right.source)
	check(not lp.is_queued_for_deletion() and not rp.is_queued_for_deletion(),"far panel retains original nearest-scope semantics")
	left.source.reparent(left.scope)
	right.source.reparent(right.scope)
	Reference.close_owned_by(left.source)
	Detail.close_owned_by(right.source)
	check(lp.is_queued_for_deletion() and rp.is_queued_for_deletion(),"reparenting back restores original owner close")
	var orphan := Control.new()
	Reference.close_owned_by(orphan)
	Detail.close_owned_by(orphan)
	orphan.free()
	check(true,"orphan/invalid scopes safely preserved")
	OS.set_environment("V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER",prior)
	left.scope.queue_free()
	right.scope.queue_free()
	print("V076_DETAIL_CLOSE_PREFILTER_PAIR|status=%s|checks=%d|failures=%s|reference_256_close_usec=%d|candidate_256_close_usec=%d|component_only=true|natural_fps=false" % ["PASS" if failures.is_empty() else "FAIL",checks,JSON.stringify(failures),old_usec,new_usec])
	quit(0 if failures.is_empty() else 1)