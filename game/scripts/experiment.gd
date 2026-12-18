extends Control
# ---------------------------------------------------------------------------
# Experiment – spoločný základ 2D pokusov (Fázy Venuše, Elipsa a kométa,
# Pohyb planét, Rømer). Okno má hore úlohu, v strede obrázok, pod ním
# posúvače a riadok so stavom. Hráč plní úlohy postupne; keď je úloha
# splnená, odomkne sa tlačidlo Ďalej.
# Verzia 0.4: text úlohy má stálu výšku a posúva sa, aby okno nebolo
# vyššie ako obrazovka (tlačidlá vždy viditeľné, aj pri malom okne).
#
# Konkrétny pokus (napr. venus_phases.gd) len vyplní:
#   exp_id, kicker_key, done_key  – kľúče textov v data/texts.json
#   tasks    – [{"key": text úlohy, "ok": Callable, ktorý vráti true}]
#   sliders  – [{"key": popis, "min", "max", "step", "value"}]
# a prepíše draw_view(v) a status_text().
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")
const VIEW_SIZE = Vector2(860, 320)
const TASK_LINES = 2                # výška textu úlohy v riadkoch, dlhší text sa posúva
const SUN = Color(1.0, 0.8, 0.25)
const LIT = Color(0.95, 0.94, 0.86)
const DARK = Color(0.15, 0.17, 0.25)
const LINE = Color(1, 1, 1, 0.22)

var exp_id: String = ""
var kicker_key: String = ""
var done_key: String = ""
var sk_card: String = ""            # karta Slovenského kútika na odomknutie (nepovinné)
var tasks: Array = []
var sliders: Array = []
var val: Array = []                 # aktuálne hodnoty posúvačov

var _view: Control
var _task: Label
var _task_scroll: ScrollContainer
var _status: Label
var _next: Button
var _step: int = 0
var _font: Font


# Prepíše konkrétny pokus.
func setup_experiment() -> void:
	pass


func draw_view(_v: Control) -> void:
	pass


func status_text() -> String:
	return ""


func _ready() -> void:
	setup_experiment()
	_font = UI.bold if UI.bold != null else ThemeDB.fallback_font
	var body = UI.build_modal(self, 920.0, UI.CYAN)
	body.add_child(UI.label(Game.t(kicker_key), 14, UI.CYAN, true))
	# text úlohy má stálu výšku a dlhší text (napr. záver pokusu) sa posúva,
	# aby sa okno nezväčšilo a tlačidlá ostali na obrazovke aj pri malom okne
	_task_scroll = ScrollContainer.new()
	_task_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_task_scroll)
	_task = UI.wrap("", 21, UI.TEXT, true)
	_task_scroll.add_child(_task)
	_task_scroll.custom_minimum_size = Vector2(0, TASK_LINES * _task.get_line_height() + 2)

	_view = Control.new()
	_view.custom_minimum_size = VIEW_SIZE
	_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_view.clip_contents = true
	_view.draw.connect(_paint_view)
	body.add_child(_view)

	for i in sliders.size():
		var s: Dictionary = sliders[i]
		val.append(float(s.get("value", 0.0)))
		var row = UI.hbox(12)
		var l = UI.label(Game.t(str(s["key"])), 16, UI.MUTED)
		l.custom_minimum_size = Vector2(250, 0)
		row.add_child(l)
		var sl = HSlider.new()
		sl.min_value = float(s.get("min", 0.0))
		sl.max_value = float(s.get("max", 100.0))
		sl.step = float(s.get("step", 1.0))
		sl.value = val[i]
		sl.custom_minimum_size = Vector2(0, 36)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.value_changed.connect(_on_slide.bind(i))
		row.add_child(sl)
		body.add_child(row)

	_status = UI.wrap("", 18, UI.YELLOW, true)
	body.add_child(_status)
	var buttons = UI.hbox(10)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	var quit = UI.button(Game.t("later"), "ghost", 16)
	quit.pressed.connect(_quit)
	buttons.add_child(quit)
	_next = UI.button(Game.t("next"), "primary", 17)
	_next.pressed.connect(_advance)
	buttons.add_child(_next)
	body.add_child(buttons)
	_update()


func _on_slide(value: float, i: int) -> void:
	val[i] = value
	_update()


func _update() -> void:
	_status.text = status_text()
	var old_text: String = _task.text
	if _step < tasks.size():
		_task.text = Game.t(str(tasks[_step]["key"]))
		var ok: Callable = tasks[_step]["ok"]
		_next.disabled = not bool(ok.call())
		_next.text = Game.t("next")
	else:
		_task.text = Game.t(done_key)
		_next.disabled = false
		_next.text = Game.t("done")
	if _task.text != old_text:
		_task_scroll.scroll_vertical = 0      # nový text sa číta od začiatku
	_view.queue_redraw()


func _advance() -> void:
	if _step < tasks.size():
		_step += 1
		Game.sfx("ok")
		_update()
		return
	Game.mark("exp:" + exp_id)
	if sk_card != "":
		Game.unlock_sk(sk_card)
	closed.emit()


func _quit() -> void:
	closed.emit()


func _paint_view() -> void:
	_view.draw_style_box(UI.box(Color(0.03, 0.04, 0.1), 18), Rect2(Vector2.ZERO, VIEW_SIZE))
	draw_view(_view)


# --- pomôcky na kreslenie ------------------------------------------------------

func text(v: Control, pos: Vector2, s: String, size: int = 14, color: Color = UI.MUTED, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	# pos je pri zarovnaní na stred stred textu, pri zarovnaní doprava jeho pravý koniec
	var x: float = pos.x
	if align != HORIZONTAL_ALIGNMENT_LEFT and width < 0.0:
		width = 260.0
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= width * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= width
	v.draw_multiline_string(_font, Vector2(x, pos.y), s, align, width, size, -1, color)


func sun(v: Control, c: Vector2, r: float) -> void:
	v.draw_circle(c, r * 1.35, Color(1.0, 0.75, 0.2, 0.18))
	v.draw_circle(c, r, SUN)


func dashed(v: Control, a: Vector2, b: Vector2, color: Color, width: float = 1.5, dash: float = 6.0) -> void:
	var d: Vector2 = b - a
	var n: int = int(d.length() / (dash * 2.0))
	for i in n + 1:
		var t0: float = float(i) * dash * 2.0 / maxf(d.length(), 0.001)
		var t1: float = minf(t0 + dash / maxf(d.length(), 0.001), 1.0)
		if t0 < 1.0:
			v.draw_line(a + d * t0, a + d * t1, color, width)


# Teleso osvetlené zo smeru "to_sun" a videné zo smeru "to_viewer" (2D pohľad
# zhora). Na obrázku "ako ho vidíme" stačí poznať fázový uhol a stranu.
# lit_fraction 0 = nov, 1 = spln; right = osvetlená je pravá strana.
func phase_disc(v: Control, c: Vector2, r: float, lit_fraction: float, right: bool, lit: Color = LIT) -> void:
	v.draw_circle(c, r, DARK)
	var k: float = clampf(lit_fraction, 0.0, 1.0)
	var e: float = acos(clampf(1.0 - 2.0 * k, -1.0, 1.0))      # 0 = nov, PI = spln
	var slices: int = maxi(24, int(r))
	var h: float = 2.0 * r / float(slices)
	for i in slices:
		var yy: float = -r + (float(i) + 0.5) * h
		var half: float = sqrt(maxf(0.0, r * r - yy * yy))
		var x0: float = half * cos(e)
		var x1: float = half
		if not right:
			var t: float = x0
			x0 = -x1
			x1 = -t
		if x1 - x0 > 0.4:
			v.draw_rect(Rect2(c.x + x0, c.y + yy - h * 0.5, x1 - x0, h + 0.6), lit)
	v.draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 1.2)


# Uhol medzi dvoma smermi v stupňoch (0 až 180).
func angle_deg(a: Vector2, b: Vector2) -> float:
	return rad_to_deg(acos(clampf(a.normalized().dot(b.normalized()), -1.0, 1.0)))


func num(x: float, decimals: int = 0) -> String:
	if decimals <= 0:
		return str(int(round(x)))
	return (("%." + str(decimals) + "f") % x).replace(".", ",")
