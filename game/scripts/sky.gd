extends Control
# ---------------------------------------------------------------------------
# SkyScreen – Hviezdna obloha: spájanie súhvezdí a vesmírne hádanky.
# Hráč kliká na hviezdy v poradí 1, 2, 3... (ako "spoj bodky"). Keď je obrazec
# hotový, dostane hádanku: ktoré súhvezdie to je?
# Súhvezdia sú v data/constellations.json. Súradnice hviezd sú od 0 do 1
# (x zľava doprava, y zhora nadol).
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")
const VIEW_SIZE = Vector2(620, 370)

var _list: VBoxContainer
var _view: Control
var _info: Label
var _options: HBoxContainer
var _con: Dictionary = {}
var _progress: int = 0            # koľko hviezd je už pospájaných
var _solved: bool = false
var _star_buttons: Array = []
var _bg_stars: Array = []


func _ready() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 77
	for i in 90:
		_bg_stars.append([Vector2(rng.randf() * VIEW_SIZE.x, rng.randf() * VIEW_SIZE.y), rng.randf_range(0.6, 1.6), rng.randf_range(0.25, 0.7)])

	var body = UI.build_modal(self, 940.0, UI.CYAN)
	var head = UI.hbox(12)
	var title = UI.label(Game.t("sky_title"), 30, UI.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close = UI.button(Game.t("close"), "ghost", 16)
	close.pressed.connect(_close)
	head.add_child(close)
	body.add_child(head)

	var row = UI.hbox(18)
	body.add_child(row)
	_list = UI.vbox(8)
	_list.custom_minimum_size = Vector2(230, 0)
	row.add_child(_list)
	_view = Control.new()
	_view.custom_minimum_size = VIEW_SIZE
	_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_view.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_view.clip_contents = true
	_view.draw.connect(_draw_view)
	row.add_child(_view)

	_info = UI.wrap("", 19)
	_info.custom_minimum_size = Vector2(120, 78)
	body.add_child(_info)
	_options = UI.hbox(10)
	_options.custom_minimum_size = Vector2(0, 50)
	body.add_child(_options)

	var first: int = 0
	for i in Game.constellations.size():
		if not Game.has("con:" + str(Game.constellations[i]["id"])):
			first = i
			break
	_select(first)


func _close() -> void:
	closed.emit()


func _build_list() -> void:
	UI.clear(_list)
	_list.add_child(UI.label(Game.t("sky_list"), 14, UI.MUTED, true))
	for i in Game.constellations.size():
		var c: Dictionary = Game.constellations[i]
		var done: bool = Game.has("con:" + str(c["id"]))
		var text: String = ("✓ " + str(c["name"])) if done else Game.t("sky_unknown", {"n": i + 1})
		var b = UI.button(text, "ghost", 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if str(c["id"]) == str(_con.get("id", "")):
			UI.paint(b, UI.CYAN, UI.BG)
		elif done:
			UI.paint(b, Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.16), UI.GREEN)
		b.pressed.connect(_select.bind(i))
		_list.add_child(b)


func _select(i: int) -> void:
	if i < 0 or i >= Game.constellations.size():
		return
	_con = Game.constellations[i]
	_progress = 0
	_solved = false
	_build_list()
	for b in _star_buttons:
		b.queue_free()
	_star_buttons = []
	var stars: Array = _con.get("stars", [])
	for k in stars.size():
		var b = UI.button(str(k + 1), "ghost", 14)
		b.custom_minimum_size = Vector2(40, 40)
		b.size = Vector2(40, 40)
		b.position = _star_pos(k) - Vector2(20, 20)
		b.pressed.connect(_click_star.bind(k))
		_view.add_child(b)
		_star_buttons.append(b)
	UI.clear(_options)
	_info.text = Game.t("sky_connect")
	_info.add_theme_color_override("font_color", UI.TEXT)
	_view.queue_redraw()


func _star_pos(k: int) -> Vector2:
	var s = _con["stars"][k]
	return Vector2(float(s[0]) * VIEW_SIZE.x, float(s[1]) * VIEW_SIZE.y)


func _click_star(k: int) -> void:
	var total: int = _con.get("stars", []).size()
	if _progress >= total:
		return
	if k != _progress:
		_info.text = Game.t("sky_wrong_star", {"n": _progress + 1})
		_info.add_theme_color_override("font_color", UI.YELLOW)
		Game.sfx("no")
		return
	_progress += 1
	UI.paint(_star_buttons[k], Color(UI.YELLOW.r, UI.YELLOW.g, UI.YELLOW.b, 0.9), UI.BG)
	_view.queue_redraw()
	if _progress >= total:
		Game.sfx("ok")
		_show_riddle()
	else:
		_info.text = Game.t("sky_connect")
		_info.add_theme_color_override("font_color", UI.TEXT)


func _show_riddle() -> void:
	for b in _star_buttons:
		b.visible = false
	_info.text = Game.t("sky_riddle") + " " + str(_con.get("riddle", ""))
	_info.add_theme_color_override("font_color", UI.TEXT)
	UI.clear(_options)
	var options: Array = _con.get("options", [])
	for o in options:
		var b = UI.button(str(o), "option", 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_answer.bind(str(o), b))
		_options.add_child(b)


func _answer(option: String, b: Button) -> void:
	if _solved:
		return
	if option != str(_con.get("name", "")):
		UI.paint(b, Color(UI.RED.r, UI.RED.g, UI.RED.b, 0.35), UI.TEXT)
		b.disabled = true
		_info.text = Game.t("sky_wrong_name") + " " + str(_con.get("riddle", ""))
		_info.add_theme_color_override("font_color", UI.YELLOW)
		Game.sfx("no")
		return
	_solved = true
	Game.sfx("ok")
	UI.clear(_options)
	_info.text = str(_con.get("name", "")) + "! " + str(_con.get("fact", ""))
	_info.add_theme_color_override("font_color", UI.GREEN)
	Game.mark("con:" + str(_con["id"]))
	Game.unlock_sk("poloniny")
	_build_list()
	_view.queue_redraw()


func _draw_view() -> void:
	var v: Control = _view
	v.draw_style_box(UI.box(Color(0.02, 0.03, 0.09), 18), Rect2(Vector2.ZERO, VIEW_SIZE))
	for s in _bg_stars:
		v.draw_circle(s[0], float(s[1]), Color(1, 1, 1, float(s[2])))
	if _con.is_empty():
		return
	var stars: Array = _con.get("stars", [])
	var line: Color = Color(UI.YELLOW.r, UI.YELLOW.g, UI.YELLOW.b, 0.9)
	for k in range(1, _progress):
		v.draw_line(_star_pos(k - 1), _star_pos(k), line, 3.0)
	if _progress >= stars.size():
		var extra: Array = _con.get("extra", [])
		for pair in extra:
			v.draw_line(_star_pos(int(pair[0])), _star_pos(int(pair[1])), line, 3.0)
	for k in stars.size():
		var p: Vector2 = _star_pos(k)
		if k < _progress:
			v.draw_circle(p, 11.0, Color(1.0, 0.82, 0.4, 0.3))
			v.draw_circle(p, 6.0, Color(1.0, 0.95, 0.75))
		else:
			v.draw_circle(p, 4.0, Color(1, 1, 1, 0.9))
