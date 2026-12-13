extends Control
# ---------------------------------------------------------------------------
# Phases – pokus "Fázy Mesiaca".
# Vľavo je pohľad zhora: Slnko svieti zľava, Mesiac obieha okolo Zeme.
# Vpravo je Mesiac tak, ako ho vidíme zo Zeme. Hráč posúva Mesiac po dráhe
# a hľadá spln, nov a prvú štvrť.
#
# "Uhol" = o koľko stupňov je Mesiac na svojej dráhe ďalej od Slnka:
#   0 = nov, 90 = prvá štvrť, 180 = spln, 270 = posledná štvrť
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")
const VIEW_SIZE = Vector2(840, 300)
const LIT = Color(0.95, 0.94, 0.86)
const DARK = Color(0.15, 0.17, 0.25)
const TASKS = [{"angle": 180.0, "key": "ph_task_full"}, {"angle": 0.0, "key": "ph_task_new"}, {"angle": 90.0, "key": "ph_task_quarter"}]

var _view: Control
var _slider: HSlider
var _task: Label
var _status: Label
var _next: Button
var _angle: float = 40.0
var _step: int = 0


func _ready() -> void:
	var body = UI.build_modal(self, 900.0, UI.CYAN)
	body.add_child(UI.label(Game.t("ph_kicker"), 14, UI.CYAN, true))
	_task = UI.wrap("", 22, UI.TEXT, true)
	body.add_child(_task)

	_view = Control.new()
	_view.custom_minimum_size = VIEW_SIZE
	_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_view.clip_contents = true
	_view.draw.connect(_draw_view)
	body.add_child(_view)
	var l1 = UI.label(Game.t("ph_label_top"), 14, UI.MUTED)
	l1.position = Vector2(150, 0)
	_view.add_child(l1)
	var l2 = UI.label(Game.t("ph_label_earth"), 14, UI.MUTED)
	l2.position = Vector2(570, 0)
	_view.add_child(l2)

	var row = UI.hbox(12)
	row.add_child(UI.label(Game.t("ph_slider"), 16, UI.MUTED))
	_slider = HSlider.new()
	_slider.min_value = 0.0
	_slider.max_value = 359.0
	_slider.step = 1.0
	_slider.value = _angle
	_slider.custom_minimum_size = Vector2(0, 36)
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.value_changed.connect(_on_slide)
	row.add_child(_slider)
	body.add_child(row)

	_status = UI.label("", 20, UI.YELLOW, true)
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


func _on_slide(value: float) -> void:
	_angle = value
	_update()


func _phase_name(angle: float) -> String:
	var names: Array = ["ph_new", "ph_wax_crescent", "ph_first", "ph_wax_gibbous", "ph_full", "ph_wane_gibbous", "ph_last", "ph_wane_crescent"]
	var index: int = int(floor(fposmod(angle + 22.5, 360.0) / 45.0)) % 8
	return Game.t(str(names[index]))


func _update() -> void:
	_status.text = Game.t("ph_status", {"phase": _phase_name(_angle)})
	if _step < TASKS.size():
		var task: Dictionary = TASKS[_step]
		_task.text = Game.t(str(task["key"]))
		var diff: float = absf(fposmod(_angle - float(task["angle"]) + 180.0, 360.0) - 180.0)
		_next.disabled = diff > 14.0
		_next.text = Game.t("next")
	else:
		_task.text = Game.t("ph_done")
		_next.disabled = false
		_next.text = Game.t("done")
	_view.queue_redraw()


func _advance() -> void:
	if _step < TASKS.size():
		_step += 1
		Game.sfx("ok")
		_update()
		return
	Game.mark("exp:phases")
	Game.unlock_sk("cernan")
	closed.emit()


func _quit() -> void:
	closed.emit()


# Polkruh privrátený k Slnku (doľava).
func _lit_half(center: Vector2, r: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in 17:
		var a: float = PI * 0.5 + PI * float(i) / 16.0
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts


func _draw_view() -> void:
	var v: Control = _view
	v.draw_style_box(UI.box(Color(0.03, 0.04, 0.1), 18), Rect2(Vector2.ZERO, VIEW_SIZE))

	# --- pohľad zhora ---
	var sun: Vector2 = Vector2(-30, 160)
	v.draw_circle(sun, 92.0, Color(1.0, 0.75, 0.2, 0.25))
	v.draw_circle(sun, 78.0, Color(1.0, 0.8, 0.25))
	for i in 5:
		var y: float = 70.0 + 45.0 * float(i)
		v.draw_line(Vector2(70, y), Vector2(120, y), Color(1.0, 0.82, 0.4, 0.5), 2.0)
		v.draw_line(Vector2(120, y), Vector2(110, y - 5), Color(1.0, 0.82, 0.4, 0.5), 2.0)
		v.draw_line(Vector2(120, y), Vector2(110, y + 5), Color(1.0, 0.82, 0.4, 0.5), 2.0)
	var earth: Vector2 = Vector2(300, 160)
	var orbit_r: float = 105.0
	v.draw_arc(earth, orbit_r, 0.0, TAU, 64, Color(1, 1, 1, 0.22), 1.5)
	v.draw_circle(earth, 26.0, Color(0.08, 0.2, 0.45))
	v.draw_colored_polygon(_lit_half(earth, 26.0), Color(0.3, 0.6, 0.95))
	var ang: float = deg_to_rad(180.0 + _angle)
	var moon: Vector2 = earth + Vector2(cos(ang), -sin(ang)) * orbit_r
	v.draw_circle(moon, 14.0, DARK)
	v.draw_colored_polygon(_lit_half(moon, 14.0), LIT)
	v.draw_arc(moon, 18.0, 0.0, TAU, 32, UI.YELLOW, 2.0)

	# --- Mesiac, ako ho vidíme zo Zeme ---
	var c: Vector2 = Vector2(650, 165)
	var big: float = 92.0
	v.draw_circle(c, big, DARK)
	var e: float = deg_to_rad(_angle)
	var slices: int = 92
	var h: float = 2.0 * big / float(slices)
	for i in slices:
		var yy: float = -big + (float(i) + 0.5) * h
		var half: float = sqrt(maxf(0.0, big * big - yy * yy))
		var x0: float = 0.0
		var x1: float = 0.0
		if _angle <= 180.0:
			# dorastá: svieti pravá strana
			x0 = half * cos(e)
			x1 = half
		else:
			# cúva: svieti ľavá strana
			x0 = -half
			x1 = -half * cos(e)
		if x1 - x0 > 0.5:
			v.draw_rect(Rect2(c.x + x0, c.y + yy - h * 0.5, x1 - x0, h + 0.6), LIT)
	v.draw_arc(c, big, 0.0, TAU, 64, Color(1, 1, 1, 0.25), 1.5)
