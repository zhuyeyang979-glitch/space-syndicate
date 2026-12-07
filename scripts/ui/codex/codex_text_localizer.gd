extends RefCounted
class_name CodexTextLocalizer

# Pure presentation-layer localizer for Card Library dynamic strings.
# Leaves source/snapshot DTOs intact and returns original text unchanged in zh locales.

const EXACT_MAP := {
	"全部": "All",
	"全部牌": "All Cards",
	"公共设施": "Facility",
	"怪兽单位": "Monster",
	"军队单位": "Military",
	"商品牌": "Commodity",
	"供需订单": "Supply & Demand",
	"玩家互动": "Interaction",
	"组织升级": "Organization",
	"生命": "Life",
	"能源": "Energy",
	"工业": "Industry",
	"科技": "Tech",
	"商业": "Commerce",
	"航运": "Shipping",
	"通用": "General",
	"工厂": "Factory",
	"市场": "Market",
	"仓库": "Warehouse",
	"孢雾海皇": "Spore Tide Emperor",
	"流星哨兵": "Meteor Sentinel",
	"砂铠陆行兽": "Sand Armor Rover",
	"蓝锋骑士": "Blue Edge Knight",
	"棱刃重甲": "Prism Blade Colossus",
	"镜像猎兵": "Mirror Hunter",
	"行星防卫军": "Planetary Defense Force",
	"制空战斗机": "Air Superiority Fighter",
	"潜航舰队": "Submarine Fleet",
	"起始牌": "Starter",
	"标准牌": "Standard",
	"开局配发": "Starter Grant",
	"轨道获得": "Track Draw",
	"合并升级获得": "Merge Upgrade",
	"公开卡牌定义": "Public card definition",
	"新建设施": "Build Facility",
	"升级自己的设施": "Upgrade Own Facility",
	"修复自己的设施": "Repair Own Facility",
	"部署新怪兽": "Deploy New Monster",
	"刷新现有怪兽": "Refresh Existing Monster",
	"升级现有怪兽": "Upgrade Existing Monster",
	"替换现有怪兽": "Replace Existing Monster",
	"突击区域": "Assault Region",
	"突击怪兽": "Assault Monster",
	"公开浏览；悬停预览，双击看详情。": "Public catalog · Hover to preview, double-click for details.",
	"仅开局配发；不进入轨道。": "Granted at game start only; does not appear on the card track.",
	"仅开局配发": "Granted at game start only",
	"不进入轨道。": "Does not appear on the card track.",
	"可与同合并家族的标准一级牌合并。": "Can merge with a Rank I Standard card of the same merge family.",
	"合并后的标准牌不继承起始牌零资源费用。": "Merged Standard cards do not inherit the Starter zero-asset-cost privilege.",
	"公开定义摘要": "Public Definition Summary",
	"获得方式与当前资源费用。": "Acquisition source and current asset cost.",
	"查看目录归属、类别能力、来源与数值。": "Inspect catalog origin, class actions, source, and stats.",
	"读法：获得方式 → 资源费用 → 类别能力 → 来源 → 数值": "Read order: Source → Asset Cost → Class Actions → Origin → Stats",
	"不根据卡名、类别或文案推测战术用途。": "Does not infer tactical usage from card names, types, or flavor text.",
	"目录归属与类别能力": "Catalog Origin & Class Actions",
	"按当前卡牌定义和类别能力展示。": "Shown from current card definitions and class actions.",
	"目录归属": "Catalog Origin",
	"卡牌在当前目录中的归属。": "How this card is classified in the current catalog.",
	"类别能力": "Class Actions",
	"此类别包含的能力，使用时仍需满足对应行动条件。": "Actions available to this card class; normal play rules still apply.",
	"来源与合并": "Source & Merging",
	"此卡的来源和起始牌合并约束。": "How this card enters play and any starter merge rules.",
	"获得与资源费用": "Source & Asset Cost",
	"获得方式与资源费用分别列出。": "Acquisition source and asset cost are listed separately.",
	"类别能力与数值": "Class Actions & Stats",
	"按当前公开定义展示。": "Shown from current public card definitions.",
	"等级与类别能力": "Rank & Class Actions",
	"实际行动还需满足目标、等级和资源条件。": "Playing still requires legal target, rank, and resource conditions.",
	"目录范围": "Catalog Scope",
	"浏览的是公开定义，不包含对局私有状态。": "Shows public definitions only; no private match state.",
	"行动与公开范围": "Actions & Public Scope",
	"同类型、同主色的标准牌等级": "Standard Ranks (Same Type & Industry)",
	"无额外条件": "No extra conditions",
	"语义信息不可用": "Unavailable",
	"悬停预览｜双击详情": "Hover preview · Double-click details",
	"卡牌等级使用罗马数字。": "Card ranks use Roman numerals.",
	"资料库只展示公开卡面和公开规则，不展示隐藏牌主。": "Shows public card faces and rules only; hidden owners stay private.",
	"同名同级牌可主动合并升级；费用按等级分别展示。": "Matching cards of the same rank can merge upward; costs are shown per rank.",
	"卡牌类别": "Card Category",
	"产业": "Industry",
}

static var _re_browser_header: RegEx
static var _re_composition: RegEx
static var _re_page_line: RegEx
static var _re_detail_header: RegEx
static var _re_facility_stats: RegEx
static var _re_warehouse_stats: RegEx
static var _re_monster_stats: RegEx
static var _re_military_stats: RegEx
static var _re_asset_cost: RegEx
static var _re_rank_level: RegEx
static var _re_numbered_step: RegEx
static var _re_display_name: RegEx
static var _re_filter_tooltip: RegEx


static func is_chinese_locale() -> bool:
	return TranslationServer.get_locale().to_lower().begins_with("zh")


static func localize_text(text: String) -> String:
	if text.is_empty() or is_chinese_locale():
		return text
	_ensure_regex()
	if text.contains("\n"):
		var lines := text.split("\n")
		var out_lines: Array[String] = []
		for line in lines:
			out_lines.append(_localize_line(line))
		return "\n".join(out_lines)
	return _localize_line(text)


static func localize_card_face(face: Dictionary) -> Dictionary:
	if face.is_empty() or is_chinese_locale():
		return face
	var out := face.duplicate(true)
	for key in ["name", "cost", "effect", "type"]:
		if out.has(key):
			out[key] = localize_text(str(out.get(key, "")))
	if out.get("keywords", []) is Array:
		var localized_kw: Array = []
		for chip_variant in out.get("keywords", []) as Array:
			if chip_variant is Dictionary:
				var chip := (chip_variant as Dictionary).duplicate(true)
				if chip.has("text"):
					chip["text"] = localize_text(str(chip.get("text", "")))
				if chip.has("tooltip"):
					chip["tooltip"] = localize_text(str(chip.get("tooltip", "")))
				localized_kw.append(chip)
		out["keywords"] = localized_kw
	return out


static func _localize_line(line: String) -> String:
	var trimmed := line.strip_edges()
	if trimmed.is_empty():
		return line
	if EXACT_MAP.has(trimmed):
		return str(EXACT_MAP[trimmed])
	var tr_exact := TranslationServer.translate(trimmed)
	if tr_exact != trimmed:
		return tr_exact

	var step_match := _re_numbered_step.search(trimmed)
	if step_match != null:
		return "%s. %s" % [step_match.get_string(1), _localize_line(step_match.get_string(2))]

	var m := _re_browser_header.search(trimmed)
	if m != null:
		return "Card Library · %s · %s cards · Page %s/%s" % [
			_localize_segment(m.get_string(1)),
			m.get_string(2),
			m.get_string(3),
			m.get_string(4),
		]

	m = _re_composition.search(trimmed)
	if m != null:
		return "%s Standard · %s Starter" % [m.get_string(1), m.get_string(2)]

	m = _re_page_line.search(trimmed)
	if m != null:
		return "Page %s/%s · %s cards · Showing %s–%s" % [
			m.get_string(1),
			m.get_string(2),
			m.get_string(3),
			m.get_string(4),
			m.get_string(5),
		]

	m = _re_detail_header.search(trimmed)
	if m != null:
		return "Card Details · #%s/%s · %s" % [
			m.get_string(1),
			m.get_string(2),
			_localize_segment(m.get_string(3)),
		]

	m = _re_filter_tooltip.search(trimmed)
	if m != null:
		return "%s: %s cards. Click to filter by this type." % [
			_localize_segment(m.get_string(1)),
			m.get_string(2),
		]

	if trimmed.begins_with("悬停预览："):
		return "Preview: %s" % _localize_segment(trimmed.substr(5))

	if trimmed.contains("｜"):
		var parts := trimmed.split("｜")
		var out_parts: Array[String] = []
		for part in parts:
			out_parts.append(_localize_segment(part))
		return " · ".join(out_parts)

	return _localize_segment(trimmed)


static func _localize_segment(seg: String) -> String:
	var s := seg.strip_edges()
	if s.is_empty():
		return seg
	if EXACT_MAP.has(s):
		return str(EXACT_MAP[s])
	var tr_exact := TranslationServer.translate(s)
	if tr_exact != s:
		return tr_exact

	var m := _re_facility_stats.search(s)
	if m != null:
		return "Facility Rank %s; Max Durability %s." % [m.get_string(1), m.get_string(2)]

	m = _re_warehouse_stats.search(s)
	if m != null:
		return "Capacity %s; Base Ingress %s; Base Egress %s." % [m.get_string(1), m.get_string(2), m.get_string(3)]

	m = _re_monster_stats.search(s)
	if m != null:
		return "HP %s; Armor %s; Base Attack %s; Detection Range %s hops." % [m.get_string(1), m.get_string(2), m.get_string(3), m.get_string(4)]

	m = _re_military_stats.search(s)
	if m != null:
		return "Region Assault Damage %s; Monster Damage %s." % [m.get_string(1), m.get_string(2)]

	m = _re_asset_cost.search(s)
	if m != null:
		return "Asset Cost: %s %s" % [m.get_string(1), _localize_token(m.get_string(2))]

	m = _re_rank_level.search(s)
	if m != null:
		return "Rank %s" % m.get_string(1)

	if s.begins_with("打出费用："):
		return "Play Cost: %s" % _localize_segment(s.substr(5))

	if s.begins_with("归属："):
		return "Origin: %s" % _localize_segment(s.substr(3))

	if s.begins_with("类别能力："):
		var body := s.substr(5)
		var had_period := body.ends_with("。")
		if had_period:
			body = body.substr(0, body.length() - 1)
		return "Class Actions: %s%s" % [_localize_action_list(body), "." if had_period else ""]

	if s.begins_with("时机："):
		return "Timing: %s" % _localize_segment(s.substr(3))

	if s.begins_with("目标："):
		return "Target: %s" % _localize_segment(s.substr(3))

	if s.contains("；"):
		var clauses := s.split("；")
		var joined := ""
		for clause in clauses:
			var loc := _localize_segment(clause)
			if joined.is_empty():
				joined = loc
			elif joined.ends_with("."):
				joined += " " + loc
			else:
				joined += "; " + loc
		return joined

	m = _re_display_name.search(s)
	if m != null:
		var icon_prefix := m.get_string(1).strip_edges()
		if icon_prefix == "怪":
			icon_prefix = "◈"
		var industry := _localize_token(m.get_string(2))
		var unit_name := _localize_token(m.get_string(3))
		var rank_str := m.get_string(4)
		var origin := _localize_token(m.get_string(5))
		var body := "%s · %s %s · %s" % [industry, unit_name, rank_str, origin]
		return "%s %s" % [icon_prefix, body] if not icon_prefix.is_empty() else body

	if s.contains("、"):
		return _localize_action_list(s)

	if s.contains(" · "):
		var dot_parts := s.split(" · ")
		var out_dots: Array[String] = []
		for part in dot_parts:
			out_dots.append(_localize_token(part))
		return " · ".join(out_dots)

	return s


static func _localize_action_list(text: String) -> String:
	var parts := text.split("、")
	var out: Array[String] = []
	for part in parts:
		out.append(_localize_token(part))
	return ", ".join(out)


static func _localize_token(token: String) -> String:
	var t := token.strip_edges()
	if EXACT_MAP.has(t):
		return str(EXACT_MAP[t])
	return t


static func _ensure_regex() -> void:
	if _re_browser_header != null:
		return
	_re_browser_header = RegEx.new()
	_re_browser_header.compile("^卡牌图鉴｜([^｜]+)｜共(\\d+)张｜第(\\d+)/(\\d+)页$")
	_re_composition = RegEx.new()
	_re_composition.compile("^标准牌\\s*(\\d+)\\s*张\\s*[·•]\\s*起始牌\\s*(\\d+)\\s*张$")
	_re_page_line = RegEx.new()
	_re_page_line.compile("^第(\\d+)/(\\d+)页｜(\\d+)张卡｜本页(\\d+)-(\\d+)$")
	_re_detail_header = RegEx.new()
	_re_detail_header.compile("^卡牌详情｜第(\\d+)/(\\d+)张｜(.+)$")
	_re_facility_stats = RegEx.new()
	_re_facility_stats.compile("^设施等级\\s*(\\d+)；耐久上限\\s*(\\d+)。?$")
	_re_warehouse_stats = RegEx.new()
	_re_warehouse_stats.compile("^容量\\s*(\\d+)；基础入库吞吐\\s*(\\d+)；基础出库吞吐\\s*(\\d+)。?$")
	_re_monster_stats = RegEx.new()
	_re_monster_stats.compile("^生命\\s*(\\d+)；护甲\\s*(\\d+)；基础攻击\\s*(\\d+)；侦测范围\\s*(\\d+)\\s*跳。?$")
	_re_military_stats = RegEx.new()
	_re_military_stats.compile("^区域伤害预算\\s*(\\d+)；对怪兽伤害\\s*(\\d+)。?$")
	_re_asset_cost = RegEx.new()
	_re_asset_cost.compile("^资源费用：(\\d+)\\s*(.+)$")
	_re_rank_level = RegEx.new()
	_re_rank_level.compile("^等级\\s*(\\d+)$")
	_re_numbered_step = RegEx.new()
	_re_numbered_step.compile("^(\\d+)\\.\\s*(.+)$")
	_re_display_name = RegEx.new()
	_re_display_name.compile("^(?:([▣◆◇怪◎✦↔◈])\\s+)?([^·\\s]+)\\s*·\\s*(.+?)\\s+(I|II|III|IV)\\s*·\\s*(起始牌|标准牌)$")
	_re_filter_tooltip = RegEx.new()
	_re_filter_tooltip.compile("^(.+?)：(\\d+)张。点击后只看这一类。$")
