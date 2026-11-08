extends SceneTree

const DRAWER_SCENE := preload("res://scenes/ui/DistrictSupplyDrawer.tscn")
const TARGET_CARD_ID := "facility.market.technology.rank_1"
const BASE_PRICE := 125

var _checks := 0
var _failures: Array[String] = []


class FakePricing:
	extends CardMarketPricingRuntimeController

	var preview: Dictionary = {}

	func preview_listing(_request: Dictionary) -> Dictionary:
		return preview.duplicate(true)


class FakePurchase:
	extends DistrictPurchaseRuntimeController

	var quote: Dictionary = {}

	func active_quote(_player_index: int, _district_index: int) -> Dictionary:
		return quote.duplicate(true)


class FakeInventory:
	extends CardInventoryRuntimeService

	func preview_receive(_request: Dictionary) -> Dictionary:
		return {"status": CardInventoryRuntimeService.STATUS_READY}

	func ordinary_hand_limit() -> int:
		return 5


class FakeSession:
	extends GameSessionRuntimeController

	func is_finished() -> bool:
		return false


class FakeCatalog:
	extends CardRuntimeCatalogService

	func definition(card_id: String) -> Dictionary:
		return {
			"name": card_id,
			"family_id": "facility.market.technology",
			"rank": 1,
			"kind": "facility",
			"card_type": "facility",
		}

	func family_id(_card_id: String) -> String:
		return "facility.market.technology"

	func rank(_card_id: String) -> int:
		return 1

	func ordered_card_ids() -> Array:
		return []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1600, 960)
	var pricing := FakePricing.new()
	var purchase := FakePurchase.new()
	var inventory := FakeInventory.new()
	var session := FakeSession.new()
	var catalog := FakeCatalog.new()
	var snapshot_service := DistrictSupplySnapshotService.new()
	var query := DistrictSupplyViewerQueryPort.new()
	for node in [pricing, purchase, inventory, session, catalog, snapshot_service, query]:
		root.add_child(node)
	snapshot_service.configure()
	query.configure(
		null,
		null,
		null,
		purchase,
		pricing,
		catalog,
		null,
		snapshot_service,
		inventory,
		session
	)
	pricing.preview = {
		"final_price": BASE_PRICE,
		"availability_kind": "sunlit",
	}
	purchase.quote = _quote(BASE_PRICE, true, "quote-initial")
	var listing := _listing(BASE_PRICE)

	var insufficient_state := query.call(
		"_private_purchase_state",
		listing,
		0,
		0,
		{"cash": BASE_PRICE - 1, "hand": []}
	) as Dictionary
	var expected_detail := "需要¥%d｜现有¥%d｜还差¥1" % [BASE_PRICE, BASE_PRICE - 1]
	_expect(
		str(insufficient_state.get("reason_code", "")) == "cash_insufficient"
			and str(insufficient_state.get("detail", "")) == expected_detail
			and not bool(insufficient_state.get("actionable", true)),
		"insufficient cash uses authoritative price and viewer cash to show the exact shortfall"
	)

	var private_snapshot := snapshot_service.compose(
		_source(insufficient_state, BASE_PRICE, "viewer_private", BASE_PRICE - 1)
	)
	var private_preview: Dictionary = private_snapshot.get("preview", {}) \
		if private_snapshot.get("preview", {}) is Dictionary else {}
	_expect(
		str(private_preview.get("status_tooltip", "")) == expected_detail
			and str(private_preview.get("buy_tooltip", "")).contains(expected_detail)
			and not bool(private_preview.get("buy_enabled", true)),
		"normal drawer projection carries required, available and shortfall text while purchase stays disabled"
	)

	var drawer := DRAWER_SCENE.instantiate() as SpaceSyndicateDistrictSupplyDrawer
	root.add_child(drawer)
	drawer.visible = true
	await process_frame
	drawer.set_supply(private_snapshot)
	await process_frame
	var visible_text := _visible_control_text(drawer)
	_expect(
		visible_text.contains("需要¥%d" % BASE_PRICE)
			and visible_text.contains("现有¥%d" % (BASE_PRICE - 1))
			and visible_text.contains("还差¥1"),
		"visible player UI renders the exact shortfall without requiring developer diagnostics"
	)
	_expect(
		not visible_text.contains("cash_insufficient")
			and not visible_text.contains("reason_code")
			and not visible_text.contains("DEBUG"),
		"visible player UI contains no reason-code or developer text"
	)

	var exact_state := query.call(
		"_private_purchase_state",
		listing,
		0,
		0,
		{"cash": BASE_PRICE, "hand": []}
	) as Dictionary
	_expect(
		str(exact_state.get("reason_code", "")) == "facility_purchase_ready"
			and bool(exact_state.get("actionable", false))
			and not str(exact_state.get("detail", "")).contains("还差"),
		"cash equal to the quote is sufficient and never shows a false shortfall"
	)
	var sufficient_state := query.call(
		"_private_purchase_state",
		listing,
		0,
		0,
		{"cash": BASE_PRICE + 100, "hand": []}
	) as Dictionary
	_expect(
		str(sufficient_state.get("reason_code", "")) == "facility_purchase_ready"
			and bool(sufficient_state.get("actionable", false))
			and not str(sufficient_state.get("detail", "")).contains("还差"),
		"cash above the quote remains sufficient and never shows a false shortfall"
	)

	purchase.quote = _quote(BASE_PRICE, false, "quote-expired")
	var expired_state := query.call(
		"_private_purchase_state",
		listing,
		0,
		0,
		{"cash": BASE_PRICE + 100, "hand": []}
	) as Dictionary
	var expired_snapshot := snapshot_service.compose(
		_source(expired_state, BASE_PRICE, "viewer_private", BASE_PRICE + 100)
	)
	var expired_preview: Dictionary = expired_snapshot.get("preview", {}) \
		if expired_snapshot.get("preview", {}) is Dictionary else {}
	_expect(
		str(expired_state.get("reason_code", "")) == "quote_expired"
			and str(expired_preview.get("primary_action_id", "")) == "district_supply_preview_card"
			and bool(expired_preview.get("buy_enabled", false)),
		"expired quote routes the normal button to explicit quote refresh"
	)

	var refreshed_price := BASE_PRICE + 5
	pricing.preview["final_price"] = refreshed_price
	purchase.quote = _quote(refreshed_price, true, "quote-refreshed")
	var refreshed_state := query.call(
		"_private_purchase_state",
		listing,
		0,
		0,
		{"cash": refreshed_price - 2, "hand": []}
	) as Dictionary
	_expect(
		int(refreshed_state.get("price", -1)) == refreshed_price
			and str(refreshed_state.get("detail", ""))
				== "需要¥%d｜现有¥%d｜还差¥2" % [refreshed_price, refreshed_price - 2],
		"refreshed quote retry replaces both the authoritative price and calculated shortfall"
	)

	var public_state := query.call("_public_purchase_state", listing, 0) as Dictionary
	var public_snapshot := snapshot_service.compose(
		_source(public_state, BASE_PRICE, "public", 0)
	)
	var public_text := JSON.stringify(public_snapshot)
	_expect(
		not public_text.contains("现有¥")
			and not public_text.contains("还差¥")
			and not public_text.contains("cash_insufficient"),
		"public projection does not leak viewer cash or shortfall reason"
	)

	drawer.queue_free()
	for node in [query, snapshot_service, catalog, session, inventory, purchase, pricing]:
		node.queue_free()
	await process_frame
	_finish()


func _quote(price: int, active: bool, quote_id: String) -> Dictionary:
	return {
		"quote_id": quote_id,
		"card_id": TARGET_CARD_ID,
		"supply_revision": "rack-r1",
		"quote_active": active,
		"eligible": true,
		"availability_kind": "sunlit",
		"final_price": price,
	}


func _listing(price: int) -> Dictionary:
	return {
		"card_id": TARGET_CARD_ID,
		"supply_revision": "rack-r1",
		"price_cash": price,
		"card": {
			"name": TARGET_CARD_ID,
			"display_name": "技术设施 I",
			"family_id": "facility.market.technology",
			"rank": 1,
			"kind": "facility",
			"card_type": "facility",
		},
	}


func _source(state: Dictionary, price: int, scope: String, cash: int) -> Dictionary:
	var card := {
		"card_id": TARGET_CARD_ID,
		"card_name": TARGET_CARD_ID,
		"display_name": "技术设施 I",
		"primary_type_label": "设施",
		"kind": "facility",
		"facility_kind": "technology",
		"industry_id": "technology",
		"price": int(state.get("price", price)),
		"theme_color": "#38bdf8ff",
		"strategy_route": "科技",
		"key_rule_facts": ["区域市场"],
		"effect_text": "提升科技基础设施。",
		"detail_tooltip": "技术设施卡。",
		"purchase_state": state.duplicate(true),
	}
	var source := {
		"district_index": 0,
		"district_name": "日照区",
		"player_index": 0,
		"subject_player_index": 0,
		"viewer_player_index": 0,
		"visibility_scope": scope,
		"viewer_authorized": scope == "viewer_private",
		"selected_card_name": TARGET_CARD_ID,
		"availability_kind": "sunlit",
		"availability_text": "日照可购买",
		"local_product_names": [],
		"cards": [card],
	}
	if scope == "viewer_private":
		source.merge({
			"player_cash": cash,
			"counted_hand_size": 0,
			"hand_limit": 5,
			"can_buy": true,
			"purchase_window": {},
		}, true)
	return source


func _visible_control_text(root_control: Control) -> String:
	var rows: Array[String] = []
	for node in root_control.find_children("*", "Label", true, false):
		var label := node as Label
		if label != null and _locally_visible_to_root(label, root_control) and not label.text.is_empty():
			rows.append(label.text)
	for node in root_control.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and _locally_visible_to_root(button, root_control) and not button.text.is_empty():
			rows.append(button.text)
	return "\n".join(rows)


func _locally_visible_to_root(item: CanvasItem, root_control: Control) -> bool:
	var current: Node = item
	while current != null:
		if current is CanvasItem and not (current as CanvasItem).visible:
			return false
		if current == root_control:
			return true
		current = current.get_parent()
	return false


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error("DISTRICT_SUPPLY_MARKET_FEEDBACK_PROJECTION_TEST_FAIL|%s" % message)


func _finish() -> void:
	var status := "PASS" if _failures.is_empty() else "FAIL"
	print(
		"DISTRICT_SUPPLY_MARKET_FEEDBACK_PROJECTION_TEST|status=%s|checks=%d|failures=%d"
		% [status, _checks, _failures.size()]
	)
	quit(0 if _failures.is_empty() else 1)