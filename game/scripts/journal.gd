extends Control
# ---------------------------------------------------------------------------
# Journal – Vesmírny denník. Zbiera všetko, čo hráč objavil:
# objavy na planétach, sondy, karty Slovenského kútika a odznaky.
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")
const BadgeIcon = preload("res://scripts/badge_icon.gd")
const TABS = ["bodies", "probes", "sk", "badges"]

var _content: VBoxContainer
var _tab_buttons: Dictionary = {}


func _ready() -> void:
	var body = UI.build_modal(self, 900.0, UI.YELLOW)
	var head = UI.hbox(12)
	var title = UI.label(Game.t("journal_title"), 30, UI.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close = UI.button(Game.t("close"), "ghost", 16)
	close.pressed.connect(_close)
	head.add_child(close)
	body.add_child(head)

	var tabs = UI.hbox(8)
	for tab in TABS:
		var b = UI.button(Game.t("journal_tab_" + tab), "ghost", 16)
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(_show_tab.bind(tab))
		tabs.add_child(b)
		_tab_buttons[tab] = b
	body.add_child(tabs)

	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 430)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	_content = UI.vbox(10)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_content)
	_show_tab("bodies")


func _close() -> void:
	closed.emit()


func _show_tab(tab: String) -> void:
	for k in _tab_buttons:
		if k == tab:
			UI.paint(_tab_buttons[k], UI.YELLOW, UI.BG)
		else:
			UI.paint(_tab_buttons[k], Color(1, 1, 1, 0.10), UI.TEXT)
	UI.clear(_content)
	if tab == "bodies":
		_fill_bodies()
	elif tab == "probes":
		_fill_probes()
	elif tab == "sk":
		_fill_sk()
	else:
		_fill_badges()


func _entry(title: String, text: String, accent: Color, known: bool = true, sub: String = "") -> PanelContainer:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.06), 14, Color(0, 0, 0, 0), 0, 14))
	var vb = UI.vbox(4)
	p.add_child(vb)
	vb.add_child(UI.wrap(title, 19, accent if known else UI.MUTED, true))
	if sub != "":
		vb.add_child(UI.wrap(sub, 15, UI.MUTED))
	if text != "":
		vb.add_child(UI.wrap(text, 16, UI.TEXT if known else UI.MUTED))
	return p


func _fill_bodies() -> void:
	for b in Game.bodies:
		var id: String = str(b["id"])
		var head: String = "%s  ·  %d / %d" % [str(b["name"]), Game.body_done_count(id), Game.body_total(id)]
		_content.add_child(UI.label(head, 22, UI.YELLOW, true))
		var facts: Array = b.get("facts", [])
		var any: bool = false
		for i in facts.size():
			if Game.has("fact:%s:%d" % [id, i]):
				any = true
				_content.add_child(_entry(str(facts[i].get("title", "")), str(facts[i].get("text", "")), UI.TEXT))
		if not any:
			_content.add_child(UI.wrap(Game.t("journal_empty_body"), 16, UI.MUTED))


func _fill_probes() -> void:
	for b in Game.bodies:
		if not b.has("probe"):
			continue
		var id: String = str(b["id"])
		var p: Dictionary = b["probe"]
		if Game.has("probe:" + id):
			_content.add_child(_entry(str(p.get("name", "")), str(p.get("text", "")), UI.GREEN, true, str(b["name"])))
		else:
			_content.add_child(_entry("???", Game.t("journal_probe_hidden", {"name": str(b["name"])}), UI.MUTED, false))


func _fill_sk() -> void:
	_content.add_child(UI.tricolor())
	_content.add_child(UI.wrap(Game.t("journal_sk_intro"), 16, UI.MUTED))
	for c in Game.sk_cards:
		if Game.has("sk:" + str(c["id"])):
			_content.add_child(_entry(str(c.get("title", "")), str(c.get("text", "")), UI.CYAN, true, str(c.get("subtitle", ""))))
		else:
			_content.add_child(_entry("???", Game.t("journal_sk_hidden"), UI.MUTED, false))


func _fill_badges() -> void:
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(grid)
	for b in Game.badges:
		var earned: bool = Game.has("badge:" + str(b["id"]))
		var row = UI.hbox(12)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var icon = BadgeIcon.new()
		icon.color = Color(str(b.get("color", "ffd166")))
		icon.earned = earned
		icon.badge_id = str(b["id"])
		icon.custom_minimum_size = Vector2(60, 60)
		row.add_child(icon)
		var vb = UI.vbox(0)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(UI.label(str(b.get("name", "")), 18, UI.TEXT if earned else UI.MUTED, true))
		vb.add_child(UI.wrap(str(b.get("desc", "")), 14, UI.MUTED))
		row.add_child(vb)
		grid.add_child(row)
