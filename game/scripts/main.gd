extends Node
# ---------------------------------------------------------------------------
# Main – obrazovky hry (verzia 0.2).
#   úvodná obrazovka → mapa Slnečnej sústavy → panel planéty
# Na mape vedie hráča robot Astrom. Keď raketa priletí k planéte, objaví sa
# tlačidlo Preskúmať a otvorí sa jednoduchý panel planéty.
# Verzia 0.3: ak má planéta v JSON kľúč "landing", z panela sa dá pristáť
# na povrchu (scripts/surface.gd) a odštartovať späť do panela.
# ---------------------------------------------------------------------------

const UI = preload("res://scripts/ui.gd")
const SolarSystem = preload("res://scripts/solar_system.gd")
const Astrom = preload("res://scripts/astrom.gd")
const Speech = preload("res://scripts/speech.gd")
const Surface = preload("res://scripts/surface.gd")

var solar
var speech
var surface                        # povrch planéty počas pristátia (surface.gd)
var state: String = "title"        # title | map | planet | surface
var current: String = ""           # id telesa, ktoré hráč skúma
var root: Control
var marker_layer: Control
var panel_layer: Control
var title_layer: Control
var markers: Dictionary = {}       # id telesa -> štítok s menom
var explore: Button                # tlačidlo "Preskúmať" pod raketou
var _intro_done: bool = false
var _zoom_before: float = 1.0       # priblíženie mapy pred otvorením planéty

# záložky v paneli planéty: [kľúč v data/planets/<id>.json, kľúč textu]
const TABS = [["facts", "tab_facts"], ["ideas", "tab_ideas"], ["probes", "tab_probes"], ["quiz", "tab_quiz"]]
var _detail: Dictionary = {}       # obsah otvorenej planéty
var _tabs: Dictionary = {}         # kľúč záložky -> tlačidlo
var _scroll: ScrollContainer
var _page: VBoxContainer           # obsah aktuálnej záložky
var _quiz_i: int = 0               # poradie otázky v kvíze


func _ready() -> void:
	UI.load_fonts()
	solar = SolarSystem.new()
	add_child(solar)
	var layer = CanvasLayer.new()
	add_child(layer)
	root = Control.new()
	UI.full_rect(root, true)
	root.theme = UI.make_theme()
	layer.add_child(root)
	marker_layer = _layer()
	panel_layer = _layer()
	speech = Speech.new()
	root.add_child(speech)
	speech.anchor_top = 1.0
	speech.anchor_bottom = 1.0
	speech.offset_left = 20
	speech.offset_top = -20
	speech.offset_bottom = -20
	speech.grow_vertical = Control.GROW_DIRECTION_BEGIN
	title_layer = _layer()
	_build_markers()
	explore = UI.button("", "primary", 15)
	explore.visible = false
	explore.pressed.connect(_open_planet)
	marker_layer.add_child(explore)
	_show_title()


func _layer() -> Control:
	var c = Control.new()
	UI.full_rect(c, true)
	root.add_child(c)
	return c


# --- úvodná obrazovka ----------------------------------------------------------

func _show_title() -> void:
	state = "title"
	solar.show_title()
	marker_layer.visible = false
	UI.clear(title_layer)
	var box = UI.vbox(14)
	box.position = Vector2(90, 130)
	title_layer.add_child(box)
	var head = UI.hbox(18)
	box.add_child(head)
	head.add_child(Astrom.new())
	var names = UI.vbox(0)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(names)
	names.add_child(UI.label(Game.t("title_kicker"), 16, UI.CYAN, true))
	names.add_child(UI.label(Game.t("title"), 72, UI.TEXT, true))
	var sub = UI.wrap(Game.t("title_sub"), 20, UI.MUTED)
	sub.custom_minimum_size = Vector2(620, 0)
	box.add_child(sub)
	box.add_child(UI.spacer(12))
	var play = UI.button(Game.t("title_play"), "primary", 22)
	play.custom_minimum_size = Vector2(320, 60)
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	play.pressed.connect(_start)
	box.add_child(play)
	var quit = UI.button(Game.t("title_quit"), "ghost", 18)
	quit.custom_minimum_size = Vector2(320, 46)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	quit.pressed.connect(func(): get_tree().quit())
	box.add_child(quit)
	box.add_child(UI.label(Game.t("version"), 14, UI.MUTED))


func _start() -> void:
	UI.clear(title_layer)
	_enter_map()
	if not _intro_done:
		_intro_done = true
		speech.say([Game.t("intro_1"), Game.t("intro_2"), Game.t("intro_3")], func(): speech.hint(Game.t("map_hint")))
	else:
		speech.hint(Game.t("map_hint"))


# --- mapa ----------------------------------------------------------------------

func _enter_map() -> void:
	state = "map"
	current = ""
	solar.frozen = false
	solar.show_map()
	marker_layer.visible = true
	UI.clear(panel_layer)


func _build_markers() -> void:
	for b in Game.bodies:
		var l = UI.label(str(b["name"]), 15, UI.TEXT, true)
		l.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.10), 10, Color(0, 0, 0, 0), 0, 6))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker_layer.add_child(l)
		markers[str(b["id"])] = l


# Koliesko myši mapu priblíži alebo vzdiali.
func _input(event: InputEvent) -> void:
	if state != "map":
		return
	var wheel: InputEventMouseButton = event as InputEventMouseButton
	if wheel != null and wheel.pressed:
		if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
			solar.zoom_map(-0.08)
		elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			solar.zoom_map(0.08)


# Kým hráč drží ľavé tlačidlo myši, raketa letí za kurzorom.
func _unhandled_input(event: InputEvent) -> void:
	if state != "map":
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		solar.steering = mb.pressed


func _process(_delta: float) -> void:
	if state == "map" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		solar.steering = false
	for id in markers:
		var l: Label = markers[id]
		var p: Vector3 = solar.body_pos(id) + Vector3.UP * (solar.body_radius(id) + 0.7)
		l.visible = solar.on_screen(p)
		l.position = solar.screen_pos(p) - Vector2(l.size.x * 0.5, l.size.y)
	# tlačidlo Preskúmať pod raketou, keď je pri niektorom telese
	var near: String = solar.near_body() if state == "map" else ""
	explore.visible = near != ""
	if near != "":
		explore.text = Game.t("explore", {"name": _body(near)["name"]})
		explore.set_meta("id", near)
		explore.size = explore.get_combined_minimum_size()
		explore.position = solar.screen_pos(solar.ship_pos()) + Vector2(-explore.size.x * 0.5, 34.0)


func _body(id: String) -> Dictionary:
	for b in Game.bodies:
		if str(b["id"]) == id:
			return b
	return {}


# --- panel planéty ---------------------------------------------------------------

func _open_planet() -> void:
	var id: String = str(explore.get_meta("id", ""))
	if id == "":
		return
	current = id
	solar.frozen = true
	solar.steering = false
	# kamera sa priblíži k planéte (raketa stojí pri nej)
	_zoom_before = solar.map_zoom
	solar.map_zoom = solar.MIN_ZOOM
	_show_planet(id)


# Postaví panel planéty (po otvorení aj po návrate z povrchu).
func _show_planet(id: String) -> void:
	state = "planet"
	marker_layer.visible = false
	var b: Dictionary = _body(id)
	UI.clear(panel_layer)

	var leave = UI.button(Game.t("leave"), "primary", 16)
	leave.position = Vector2(20, 20)
	leave.pressed.connect(_leave_planet)
	panel_layer.add_child(leave)

	var panel = PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -450
	panel.offset_right = -20
	panel.offset_top = 20
	panel_layer.add_child(panel)
	var vb = UI.vbox(10)
	panel.add_child(vb)
	vb.add_child(UI.label(str(b.get("kind", "")).to_upper(), 13, UI.CYAN, true))
	vb.add_child(UI.label(str(b["name"]), 36, UI.TEXT, true))
	vb.add_child(UI.wrap(str(b.get("intro", "")), 17, UI.MUTED))
	vb.add_child(UI.spacer(6))
	var detail: Dictionary = Game.planet(id)
	if not detail.is_empty():
		# planéta má podrobný obsah – panel siaha po spodok obrazovky a má záložky
		panel.anchor_bottom = 1.0
		panel.offset_bottom = -20
		if detail.has("landing"):
			var land = UI.button(Game.t("land"), "good", 16)
			land.pressed.connect(_land)
			vb.add_child(land)
		_build_tabs(vb, detail)
		speech.hint(str(b.get("astrom", "")))
		return
	var soon = PanelContainer.new()
	soon.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.06), 14, Color(1, 1, 1, 0.12), 1, 14))
	vb.add_child(soon)
	var sv = UI.vbox(4)
	soon.add_child(sv)
	sv.add_child(UI.label(Game.t("soon_title"), 15, UI.YELLOW, true))
	sv.add_child(UI.wrap(Game.t("soon_text"), 15, UI.MUTED))
	speech.hint(str(b.get("astrom", "")))


func _leave_planet() -> void:
	solar.map_zoom = _zoom_before
	_enter_map()
	speech.hint(Game.t("after_leave"))


# --- pristátie na povrchu --------------------------------------------------------
# Povrch má vlastnú kameru a prostredie; mapa sa medzitým skryje.

func _land() -> void:
	var landing: Dictionary = Game.planet(current).get("landing", {})
	if landing.is_empty() or surface != null:
		return
	state = "surface"
	UI.clear(panel_layer)
	solar.visible = false
	surface = Surface.new()
	surface.landing = landing
	surface.speech = speech
	surface.ui = panel_layer
	surface.finished.connect(_surface_done)
	add_child(surface)


func _surface_done() -> void:
	var back: String = str(surface.landing.get("back", ""))
	surface.queue_free()
	surface = null
	UI.clear(panel_layer)
	solar.visible = true
	solar.cam.make_current()
	_show_planet(current)
	if back != "":
		speech.hint(back)


# --- záložky planéty: Fakty, Predstavy, Sondy, Kvíz ------------------------------
# Obsah sa číta z data/planets/<id>.json, takže ďalšie planéty stačí doplniť
# ako nový JSON súbor – kód sa meniť nemusí.

func _build_tabs(vb: VBoxContainer, detail: Dictionary) -> void:
	_detail = detail
	_tabs.clear()
	var bar = UI.hbox(6)
	vb.add_child(bar)
	var first: String = ""
	for t in TABS:
		var key: String = t[0]
		if not detail.has(key):
			continue
		if first == "":
			first = key
		var tb = UI.button(Game.t(t[1]), "ghost", 14)
		tb.custom_minimum_size = Vector2(0, 38)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(_show_tab.bind(key))
		bar.add_child(tb)
		_tabs[key] = tb
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 12)
	_scroll.add_child(margin)
	_page = UI.vbox(10)
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(_page)
	if first != "":
		_show_tab(first, false)


func _show_tab(key: String, talk: bool = true) -> void:
	for k in _tabs:
		var tb: Button = _tabs[k]
		if k == key:
			UI.paint(tb, UI.YELLOW, UI.BG)
		else:
			UI.paint(tb, Color(1, 1, 1, 0.10), UI.TEXT)
	UI.clear(_page)
	_scroll.scroll_vertical = 0
	match key:
		"facts":
			_page_facts()
		"ideas":
			_page_ideas()
		"probes":
			_page_probes()
		"quiz":
			_quiz_i = 0
			_page_quiz()
	var lines: Dictionary = _detail.get("astrom", {})
	if talk and lines.has(key):
		speech.hint(str(lines[key]))


# Zaoblená karta; vráti VBox, do ktorého sa pridáva obsah.
func _card(parent: Control, border: Color = Color(1, 1, 1, 0.12)) -> VBoxContainer:
	var p = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.06), 14, border, 1, 12))
	parent.add_child(p)
	var v = UI.vbox(4)
	p.add_child(v)
	return v


func _page_facts() -> void:
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(grid)
	for f in _detail.get("facts", []):
		var v = _card(grid)
		v.add_child(UI.wrap(str(f.get("label", "")).to_upper(), 11, UI.CYAN, true))
		v.add_child(UI.wrap(str(f.get("value", "")), 18, UI.TEXT, true))
		v.add_child(UI.wrap(str(f.get("note", "")), 13, UI.MUTED))
	var hl: String = str(_detail.get("highlight", ""))
	if hl != "":
		var v = _card(_page, UI.YELLOW)
		v.add_child(UI.label(Game.t("fun_fact"), 12, UI.YELLOW, true))
		v.add_child(UI.wrap(hl, 15, UI.TEXT))


func _page_ideas() -> void:
	for it in _detail.get("ideas", []):
		var v = _card(_page)
		v.add_child(UI.label(str(it.get("when", "")).to_upper(), 11, UI.MUTED, true))
		v.add_child(UI.label(Game.t("ideas_then"), 12, UI.YELLOW, true))
		v.add_child(UI.wrap(str(it.get("then", "")), 15, UI.TEXT))
		v.add_child(UI.spacer(4))
		v.add_child(UI.label(Game.t("ideas_now"), 12, UI.CYAN, true))
		v.add_child(UI.wrap(str(it.get("now", "")), 15, UI.TEXT))
		var how: String = str(it.get("how", ""))
		if how != "":
			v.add_child(UI.wrap("→ " + how, 13, UI.MUTED))


func _page_probes() -> void:
	for p in _detail.get("probes", []):
		var future: bool = bool(p.get("future", false))
		var row = UI.hbox(12)
		_page.add_child(row)
		var year = UI.wrap(str(p.get("year", "")), 15, UI.MUTED if future else UI.YELLOW, true)
		year.custom_minimum_size = Vector2(92, 0)
		year.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		row.add_child(year)
		var v = UI.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(UI.wrap(str(p.get("name", "")), 17, UI.TEXT, true))
		var meta: String = str(p.get("who", "")) + " · " + str(p.get("type", ""))
		if future:
			meta += " · " + Game.t("probe_future")
		v.add_child(UI.wrap(meta, 13, UI.CYAN))
		v.add_child(UI.wrap(str(p.get("text", "")), 14, UI.MUTED))


# Kvíz bez známok (CLAUDE.md, bod 1): pri nesprávnej odpovedi Astrom dá
# nápovedu a hráč skúša znova; po správnej sa ukáže vysvetlenie.
func _page_quiz() -> void:
	UI.clear(_page)
	var qs: Array = _detail.get("quiz", [])
	if _quiz_i >= qs.size():
		var v = _card(_page, UI.GREEN)
		v.add_child(UI.wrap(str(_detail.get("quiz_done", Game.t("quiz_done"))), 17, UI.TEXT, true))
		var again = UI.button(Game.t("quiz_again"), "ghost", 15)
		again.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		again.pressed.connect(_quiz_restart)
		_page.add_child(again)
		return
	var q: Dictionary = qs[_quiz_i]
	_page.add_child(UI.label(Game.t("quiz_progress", {"n": _quiz_i + 1, "total": qs.size()}), 12, UI.CYAN, true))
	_page.add_child(UI.wrap(str(q.get("q", "")), 19, UI.TEXT, true))
	var buttons: Array = []
	var opts: Array = q.get("options", [])
	for i in opts.size():
		var ob = UI.button(str(opts[i]), "option", 16)
		ob.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ob.pressed.connect(_quiz_answer.bind(i, buttons))
		buttons.append(ob)
		_page.add_child(ob)


func _quiz_answer(choice: int, buttons: Array) -> void:
	var q: Dictionary = _detail["quiz"][_quiz_i]
	var right: int = int(q.get("answer", 0))
	var picked: Button = buttons[choice]
	if choice != right:
		# nesprávna odpoveď sa netrestá – zafarbí sa, Astrom poradí a skúša sa znova
		UI.paint(picked, UI.RED, UI.BG)
		picked.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hint: String = str(q.get("hint", ""))
		speech.hint(Game.t("quiz_try_again") + (" " + hint if hint != "" else ""))
		return
	for ob in buttons:
		var b: Button = ob
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.paint(picked, UI.GREEN, UI.BG)
	var v = _card(_page, UI.GREEN)
	v.add_child(UI.label(Game.t("quiz_right"), 16, UI.GREEN, true))
	v.add_child(UI.wrap(str(q.get("explain", "")), 15, UI.TEXT))
	var nxt = UI.button(Game.t("quiz_next"), "primary", 15)
	nxt.size_flags_horizontal = Control.SIZE_SHRINK_END
	nxt.pressed.connect(_quiz_next)
	_page.add_child(nxt)
	_reveal(nxt)


func _quiz_next() -> void:
	_quiz_i += 1
	_scroll.scroll_vertical = 0
	_page_quiz()


func _quiz_restart() -> void:
	_quiz_i = 0
	_page_quiz()


# Posunie zoznam tak, aby bol prvok viditeľný (až keď sa prepočíta rozloženie).
func _reveal(c: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(c) and is_instance_valid(_scroll):
		_scroll.ensure_control_visible(c)
