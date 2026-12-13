extends Control
# ---------------------------------------------------------------------------
# DayNight – pokus "Deň a noc".
# Hráč posúvačom otáča 3D Zemou. Slnko svieti zľava. Červený bod je Slovensko.
# Úloha: otočiť Zem tak, aby bola na Slovensku noc, a potom deň.
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")

var solar                      # nastaví main.gd pred pridaním do scény

var _slider: HSlider
var _status: Label
var _task: Label
var _next: Button
var _pin_label: Label
var _step: int = 0
var _targets: Array = []       # poradie úloh: "night" a "day"


func _ready() -> void:
	UI.full_rect(self, true)
	_pin_label = UI.label(Game.t("dn_pin"), 15, UI.RED, true)
	_pin_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pin_label)
	var sun_label = UI.label(Game.t("dn_sun"), 16, UI.YELLOW, true)
	sun_label.position = Vector2(24, 24)
	add_child(sun_label)

	var panel = PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -390
	panel.offset_right = 390
	panel.offset_top = -20
	panel.offset_bottom = -20
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	var vb = UI.vbox(10)
	panel.add_child(vb)
	vb.add_child(UI.label(Game.t("dn_kicker"), 14, UI.YELLOW, true))
	_task = UI.wrap("", 21, UI.TEXT, true)
	vb.add_child(_task)
	var row = UI.hbox(12)
	row.add_child(UI.label(Game.t("dn_slider"), 16, UI.MUTED))
	_slider = HSlider.new()
	_slider.min_value = 0.0
	_slider.max_value = 360.0
	_slider.step = 1.0
	_slider.custom_minimum_size = Vector2(0, 36)
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_slider)
	vb.add_child(row)
	_status = UI.label("", 22, UI.TEXT, true)
	vb.add_child(_status)
	var buttons = UI.hbox(10)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	var quit = UI.button(Game.t("later"), "ghost", 16)
	quit.pressed.connect(_quit)
	buttons.add_child(quit)
	_next = UI.button(Game.t("next"), "primary", 17)
	_next.pressed.connect(_advance)
	buttons.add_child(_next)
	vb.add_child(buttons)

	solar.start_daynight()
	_slider.value = solar.earth_angle()
	_slider.value_changed.connect(_on_slide)
	if solar.slovakia_light() > 0.0:
		_targets = ["night", "day"]
	else:
		_targets = ["day", "night"]
	_update()


func _process(_delta: float) -> void:
	var p: Vector3 = solar.pin_pos()
	var earth: Vector3 = solar.body_pos("earth")
	var facing: bool = (p - earth).dot(solar.cam.position - earth) > 0.0
	_pin_label.visible = facing and solar.on_screen(p)
	_pin_label.position = solar.screen_pos(p) + Vector2(12, -26)


func _on_slide(value: float) -> void:
	solar.set_earth_angle(value)
	_update()


func _state_now() -> String:
	var light: float = solar.slovakia_light()
	if light > 0.12:
		return "day"
	if light < -0.12:
		return "night"
	return "twilight"


func _update() -> void:
	var now: String = _state_now()
	if now == "day":
		_status.text = Game.t("dn_status_day")
		_status.add_theme_color_override("font_color", UI.YELLOW)
	elif now == "night":
		_status.text = Game.t("dn_status_night")
		_status.add_theme_color_override("font_color", UI.CYAN)
	else:
		_status.text = Game.t("dn_status_twilight")
		_status.add_theme_color_override("font_color", UI.MUTED)
	if _step < _targets.size():
		var target: String = str(_targets[_step])
		_task.text = Game.t("dn_task_" + target)
		_next.disabled = now != target
		_next.text = Game.t("next")
	else:
		_task.text = Game.t("dn_done")
		_next.disabled = false
		_next.text = Game.t("done")


func _advance() -> void:
	if _step < _targets.size():
		_step += 1
		Game.sfx("ok")
		_update()
		return
	Game.mark("exp:daynight")
	closed.emit()


func _quit() -> void:
	closed.emit()
