extends Control
# ---------------------------------------------------------------------------
# Compare – porovnanie planét podľa veľkosti, vzdialenosti od Slnka a ďalších
# vlastností. Čísla sú skutočné a berú sa z data/bodies.json (časť "real"):
#   diameter  priemer v km          distance  vzdialenosť od Slnka v mil. km
#   day, year, moons                texty do tabuľky
# "flatten" hovorí, ako veľmi je planéta sploštená rotáciou (1 = guľa).
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")
const VIEW_SIZE = Vector2(900, 330)
const TABS = ["size", "distance", "table"]

var _tab: String = "size"
var _view: Control
var _table: GridContainer
var _note: Label
var _tab_buttons: Dictionary = {}
var _planets: Array = []
var _sun: Dictionary = {}


func _ready() -> void:
	for b in Game.bodies:
		if not b.has("real"):
			continue
		if float(b.get("orbit", 0.0)) > 0.0:
			_planets.append(b)
		else:
			_sun = b
	_planets.sort_custom(_by_distance)

	var body = UI.build_modal(self, 960.0, UI.CYAN)
	var head = UI.hbox(12)
	var title = UI.label(Game.t("cmp_title"), 30, UI.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close = UI.button(Game.t("close"), "ghost", 16)
	close.pressed.connect(_close)
	head.add_child(close)
	body.add_child(head)

	var tabs = UI.hbox(8)
	for tab in TABS:
		var tb = UI.button(Game.t("cmp_tab_" + str(tab)), "ghost", 16)
		tb.custom_minimum_size = Vector2(0, 40)
		tb.pressed.connect(_show_tab.bind(str(tab)))
		tabs.add_child(tb)
		_tab_buttons[tab] = tb
	body.add_child(tabs)

	_view = Control.new()
	_view.custom_minimum_size = VIEW_SIZE
	_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_view.clip_contents = true
	_view.draw.connect(_draw_view)
	body.add_child(_view)

	_table = GridContainer.new()
	_table.columns = 6
	_table.add_theme_constant_override("h_separation", 22)
	_table.add_theme_constant_override("v_separation", 8)
	_table.custom_minimum_size = Vector2(0, VIEW_SIZE.y)
	body.add_child(_table)
	_fill_table()

	_note = UI.wrap("", 17, UI.MUTED)
	_note.custom_minimum_size = Vector2(120, 76)
	body.add_child(_note)
	_show_tab("size")


func _by_distance(a, b) -> bool:
	return float(a["real"].get("distance", 0.0)) < float(b["real"].get("distance", 0.0))


func _close() -> void:
	closed.emit()


# Farba telesa – rovnaká ako farba jeho odznaku.
func _color_of(id: String) -> Color:
	for badge in Game.badges:
		if str(badge["id"]) == id:
			return Color(str(badge.get("color", "cccccc")))
	return Color(0.8, 0.8, 0.8)


# 139820 -> "139 820"
func _number(value: float) -> String:
	var digits: String = str(int(round(value)))
	var out: String = ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += " "
		out += digits[i]
	return out


func _show_tab(tab: String) -> void:
	_tab = tab
	for k in _tab_buttons:
		if str(k) == tab:
			UI.paint(_tab_buttons[k], UI.YELLOW, UI.BG)
		else:
			UI.paint(_tab_buttons[k], Color(1, 1, 1, 0.10), UI.TEXT)
	_view.visible = tab != "table"
	_table.visible = tab == "table"
	_note.text = Game.t("cmp_note_" + tab)
	UI.clear(_view)
	if tab == "size":
		_label_sizes()
	elif tab == "distance":
		_label_distances()
	_view.queue_redraw()


func _add_label(text: String, center_x: float, y: float, font_size: int, color: Color) -> void:
	var l = UI.label(text, font_size, color, font_size >= 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(140, 20)
	l.position = Vector2(center_x - 70.0, y)
	_view.add_child(l)


# --- veľkosť -------------------------------------------------------------------

# Koľko pixelov pripadá na 1 km, aby sa najväčšia planéta zmestila.
func _size_scale() -> float:
	var biggest: float = 1.0
	for b in _planets:
		biggest = maxf(biggest, float(b["real"].get("diameter", 1.0)))
	return 168.0 / biggest


# Stredy planét zľava doprava (rovnaké medzery).
func _size_centers() -> Array:
	var k: float = _size_scale()
	var x: float = 96.0
	var centers: Array = []
	for b in _planets:
		var d: float = float(b["real"].get("diameter", 1.0)) * k
		x += 30.0 + d * 0.5
		centers.append(x)
		x += d * 0.5
	return centers


func _label_sizes() -> void:
	var centers: Array = _size_centers()
	for i in _planets.size():
		var b: Dictionary = _planets[i]
		_add_label(str(b["name"]), float(centers[i]), 262.0, 15, UI.TEXT)
		_add_label(_number(float(b["real"].get("diameter", 0.0))) + " km", float(centers[i]), 284.0, 12, UI.MUTED)
	if not _sun.is_empty():
		_add_label(Game.t("cmp_sun"), 44.0, 262.0, 15, UI.YELLOW)


func _label_distances() -> void:
	for i in _planets.size():
		var b: Dictionary = _planets[i]
		var x: float = _distance_x(float(b["real"].get("distance", 0.0)))
		var y: float = 60.0 + 28.0 * float(i % 4)
		if i >= 4:
			y = 196.0 + 26.0 * float(i % 2)
		_add_label(str(b["name"]), x, y, 14, UI.TEXT)
		if i >= 4:
			_add_label(_number(float(b["real"].get("distance", 0.0))) + " mil. km", x, y + 20.0, 12, UI.MUTED)
	_add_label(Game.t("cmp_sun"), 46.0, 196.0, 14, UI.YELLOW)


func _distance_x(distance: float) -> float:
	var farthest: float = 1.0
	for b in _planets:
		farthest = maxf(farthest, float(b["real"].get("distance", 1.0)))
	return 46.0 + distance / farthest * 800.0


func _draw_view() -> void:
	var v: Control = _view
	v.draw_style_box(UI.box(Color(0.03, 0.04, 0.1), 18), Rect2(Vector2.ZERO, VIEW_SIZE))
	if _tab == "size":
		var k: float = _size_scale()
		var base_y: float = 150.0
		# kúsok Slnka v rovnakej mierke
		if not _sun.is_empty():
			var sun_r: float = float(_sun["real"].get("diameter", 1.0)) * k * 0.5
			v.draw_circle(Vector2(84.0 - sun_r, base_y), sun_r, Color(1.0, 0.72, 0.15))
		var centers: Array = _size_centers()
		for i in _planets.size():
			var b: Dictionary = _planets[i]
			var r: float = maxf(float(b["real"].get("diameter", 1.0)) * k * 0.5, 1.5)
			# sploštenie rotáciou: kruh nakreslíme mierne stlačený zhora
			v.draw_set_transform(Vector2(float(centers[i]), base_y), 0.0, Vector2(1.0, float(b.get("flatten", 1.0))))
			v.draw_circle(Vector2.ZERO, r, _color_of(str(b["id"])))
			v.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif _tab == "distance":
		var y: float = 170.0
		v.draw_line(Vector2(46, y), Vector2(880, y), Color(1, 1, 1, 0.25), 2.0)
		v.draw_circle(Vector2(46, y), 12.0, Color(1.0, 0.75, 0.2))
		for i in _planets.size():
			var b: Dictionary = _planets[i]
			var x: float = _distance_x(float(b["real"].get("distance", 0.0)))
			var label_y: float = 60.0 + 28.0 * float(i % 4) + 20.0
			if i >= 4:
				label_y = y + 8.0
			v.draw_line(Vector2(x, y), Vector2(x, label_y), Color(1, 1, 1, 0.2), 1.0)
			v.draw_circle(Vector2(x, y), 6.0 if i >= 4 else 4.0, _color_of(str(b["id"])))


# --- tabuľka -------------------------------------------------------------------

func _fill_table() -> void:
	for key in ["cmp_col_name", "cmp_col_diameter", "cmp_col_distance", "cmp_col_day", "cmp_col_year", "cmp_col_moons"]:
		_table.add_child(UI.label(Game.t(str(key)), 14, UI.CYAN, true))
	var rows: Array = []
	if not _sun.is_empty():
		rows.append(_sun)
	rows.append_array(_planets)
	for b in rows:
		var real: Dictionary = b["real"]
		var distance: float = float(real.get("distance", 0.0))
		_table.add_child(UI.label(str(b["name"]), 17, _color_of(str(b["id"])), true))
		_table.add_child(UI.label(_number(float(real.get("diameter", 0.0))), 16, UI.TEXT))
		_table.add_child(UI.label(_number(distance) if distance > 0.0 else "–", 16, UI.TEXT))
		_table.add_child(UI.label(str(real.get("day", "")), 16, UI.TEXT))
		_table.add_child(UI.label(str(real.get("year", "")), 16, UI.TEXT))
		_table.add_child(UI.label(str(real.get("moons", "")), 16, UI.TEXT))
