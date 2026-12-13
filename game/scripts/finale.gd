extends Control
# ---------------------------------------------------------------------------
# Finale – záverečná misia a diplom.
# 1. Hráč zoradí planéty podľa vzdialenosti od Slnka.
# 2. Zobrazí sa diplom so zhrnutím cesty.
# Zámerne tu NIE JE známka ani počet chýb – je to oslava toho, čo sa hráč
# naučil, nie test.
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")
const BadgeIcon = preload("res://scripts/badge_icon.gd")

var _body: VBoxContainer
var _order: Array = []          # mená planét v správnom poradí
var _placed: int = 0
var _slots: Array = []
var _info: Label
var _next: Button


func _ready() -> void:
	_body = UI.build_modal(self, 920.0, UI.YELLOW)
	var planets: Array = []
	for b in Game.bodies:
		if float(b.get("orbit", 0.0)) > 0.0:
			planets.append(b)
	planets.sort_custom(_by_orbit)
	for b in planets:
		_order.append(str(b["name"]))
	if Game.has("final"):
		_show_diploma()
	else:
		_show_order()


func _by_orbit(a, b) -> bool:
	return float(a.get("orbit", 0.0)) < float(b.get("orbit", 0.0))


func _show_order() -> void:
	UI.clear(_body)
	_placed = 0
	_slots = []
	_body.add_child(UI.label(Game.t("final_kicker"), 14, UI.YELLOW, true))
	_body.add_child(UI.label(Game.t("final_title"), 30, UI.TEXT, true))
	_body.add_child(UI.wrap(Game.t("final_text"), 18, UI.MUTED))

	var slots = GridContainer.new()
	slots.columns = 4
	slots.add_theme_constant_override("h_separation", 10)
	slots.add_theme_constant_override("v_separation", 10)
	_body.add_child(slots)
	for i in _order.size():
		var p = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.06), 12, Color(1, 1, 1, 0.15), 1, 10))
		var l = UI.label("%d.  ?" % (i + 1), 18, UI.MUTED, true)
		p.add_child(l)
		slots.add_child(p)
		_slots.append(l)

	_body.add_child(UI.spacer(4))
	var pool = GridContainer.new()
	pool.columns = 4
	pool.add_theme_constant_override("h_separation", 10)
	pool.add_theme_constant_override("v_separation", 10)
	_body.add_child(pool)
	var shuffled: Array = _order.duplicate()
	shuffled.shuffle()
	for planet in shuffled:
		var b = UI.button(str(planet), "option", 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_pick.bind(str(planet), b))
		pool.add_child(b)

	_info = UI.wrap(Game.t("final_prompt", {"n": 1}), 18, UI.TEXT)
	_info.custom_minimum_size = Vector2(120, 50)
	_body.add_child(_info)
	var row = UI.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_END
	var later = UI.button(Game.t("later"), "ghost", 16)
	later.pressed.connect(_close)
	row.add_child(later)
	_next = UI.button(Game.t("final_show_diploma"), "primary", 17)
	_next.disabled = true
	_next.pressed.connect(_finish)
	row.add_child(_next)
	_body.add_child(row)


func _pick(planet: String, b: Button) -> void:
	if _placed >= _order.size():
		return
	if planet != str(_order[_placed]):
		_info.text = Game.t("final_wrong", {"n": _placed + 1})
		_info.add_theme_color_override("font_color", UI.YELLOW)
		Game.sfx("no")
		return
	var l: Label = _slots[_placed]
	l.text = "%d.  %s" % [_placed + 1, planet]
	l.add_theme_color_override("font_color", UI.GREEN)
	b.disabled = true
	UI.paint(b, Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.3), UI.TEXT)
	_placed += 1
	Game.sfx("ok")
	if _placed >= _order.size():
		_info.text = Game.t("final_ordered")
		_info.add_theme_color_override("font_color", UI.GREEN)
		_next.disabled = false
	else:
		_info.text = Game.t("final_prompt", {"n": _placed + 1})
		_info.add_theme_color_override("font_color", UI.TEXT)


func _finish() -> void:
	Game.mark("final")
	_show_diploma()


func _show_diploma() -> void:
	UI.clear(_body)
	_body.add_child(UI.tricolor())
	_body.add_child(UI.label(Game.t("diploma_kicker"), 14, UI.YELLOW, true))
	_body.add_child(UI.label(Game.t("diploma_title"), 44, UI.YELLOW, true))
	_body.add_child(UI.wrap(Game.t("diploma_text", {"rocket": Game.rocket_name()}), 20))

	var stats = UI.hbox(12)
	_body.add_child(stats)
	var numbers: Array = [
		[Game.count_prefix("fact:"), Game.t("diploma_facts")],
		[Game.count_prefix("probe:"), Game.t("diploma_probes")],
		[Game.count_prefix("con:"), Game.t("diploma_stars")],
		[Game.count_prefix("sk:"), Game.t("diploma_sk")],
		[Game.count_prefix("badge:"), Game.t("diploma_badges")],
	]
	for n in numbers:
		var p = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.07), 14, Color(0, 0, 0, 0), 0, 12))
		var vb = UI.vbox(0)
		p.add_child(vb)
		vb.add_child(UI.label(str(n[0]), 32, UI.CYAN, true))
		vb.add_child(UI.wrap(str(n[1]), 14, UI.MUTED))
		stats.add_child(p)

	var icons = UI.hbox(6)
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	for badge in Game.badges:
		var icon = BadgeIcon.new()
		icon.color = Color(str(badge.get("color", "ffd166")))
		icon.earned = Game.has("badge:" + str(badge["id"]))
		icon.badge_id = str(badge["id"])
		icon.custom_minimum_size = Vector2(46, 46)
		icons.add_child(icon)
	_body.add_child(icons)
	_body.add_child(UI.wrap(Game.t("diploma_note"), 16, UI.MUTED))
	var row = UI.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_END
	var ok = UI.button(Game.t("done"), "primary", 17)
	ok.pressed.connect(_close)
	row.add_child(ok)
	_body.add_child(row)
	Game.sfx("badge")


func _close() -> void:
	closed.emit()
