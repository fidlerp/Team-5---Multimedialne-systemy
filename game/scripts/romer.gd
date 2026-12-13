extends "res://scripts/experiment.gd"
# ---------------------------------------------------------------------------
# Pokus "Rømer a rýchlosť svetla" (požiadavka ŠPÚ: Jupiter a jeho mesiace).
# Zem obieha Slnko, Jupiter je počas jedného roka takmer na mieste. Keď je
# Zem od Jupitera ďalej, svetlo letí dlhšie a zatmenie mesiaca Io vidíme
# neskôr. Vzdialenosti počíta skutočne (Jupiter 5,2 AU), obrázok nie je
# v mierke.
# ---------------------------------------------------------------------------

const R_J = 5.2              # vzdialenosť Jupitera od Slnka v AU
const LIGHT_MIN = 8.317      # koľko minút letí svetlo 1 AU


func setup_experiment() -> void:
	exp_id = "romer"
	kicker_key = "rom_kicker"
	done_key = "rom_done"
	sliders = [{"key": "rom_slider", "min": 0.0, "max": 365.0, "step": 1.0, "value": 90.0}]
	tasks = [
		{"key": "rom_task_1", "ok": func(): return _dist() <= 4.25},
		{"key": "rom_task_2", "ok": func(): return _dist() >= 6.15},
	]


func _earth() -> Vector2:
	var a: float = TAU * float(val[0]) / 365.0
	return Vector2(cos(a), sin(a))


func _dist() -> float:
	return (Vector2(R_J, 0) - _earth()).length()


func status_text() -> String:
	var minutes: float = _dist() * LIGHT_MIN
	var late: float = (_dist() - (R_J - 1.0)) * LIGHT_MIN
	return Game.t("rom_status", {"m": num(minutes), "l": num(late)})


func draw_view(v: Control) -> void:
	var s: Vector2 = Vector2(170, 165)
	var k: float = 92.0
	var j: Vector2 = Vector2(700, 165)
	text(v, Vector2(20, 24), Game.t("rom_top"))
	v.draw_arc(s, k, 0.0, TAU, 96, LINE, 1.5)
	var e: Vector2 = s + _earth() * Vector2(1, -1) * k
	# svetlo z Jupitera k Zemi
	dashed(v, j, e, Color(1.0, 0.9, 0.55, 0.75), 2.0, 7.0)
	sun(v, s, 22.0)
	v.draw_circle(e, 10.0, Color(0.2, 0.45, 0.9))
	text(v, e + Vector2(14, -12), Game.t("vp_earth"), 13, UI.TEXT)
	# Jupiter, jeho tieň a mesiac Io
	var shadow = PackedVector2Array([j + Vector2(0, -26), j + Vector2(150, -18), j + Vector2(150, 18), j + Vector2(0, 26)])
	v.draw_colored_polygon(shadow, Color(0, 0, 0, 0.55))
	v.draw_circle(j, 26.0, Color(0.85, 0.7, 0.5))
	for i in 3:
		v.draw_line(j + Vector2(-24, -10 + 10 * i), j + Vector2(24, -10 + 10 * i), Color(0.65, 0.45, 0.3), 3.0)
	v.draw_arc(j, 62.0, 0.0, TAU, 64, LINE, 1.2)
	var io: Vector2 = j + Vector2(62, 0)
	v.draw_circle(io, 7.0, Color(0.2, 0.2, 0.25))
	v.draw_arc(io, 11.0, 0.0, TAU, 24, UI.YELLOW, 1.5)
	text(v, io + Vector2(14, 22), Game.t("rom_io"), 13, UI.TEXT)
	text(v, j + Vector2(0, 50), Game.t("rom_jupiter"), 13, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	text(v, Vector2(600, 296), Game.t("rom_scale"), 12, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER, 300.0)
	# ručičky "stopiek" – o koľko minút neskôr vidíme zatmenie
	var c: Vector2 = Vector2(430, 80)
	var late: float = (_dist() - (R_J - 1.0)) * LIGHT_MIN
	v.draw_circle(c, 36.0, Color(0.1, 0.13, 0.25))
	v.draw_arc(c, 36.0, 0.0, TAU, 48, UI.YELLOW, 2.0)
	v.draw_line(c, c + Vector2(sin(late / 20.0 * TAU), -cos(late / 20.0 * TAU)) * 28.0, UI.YELLOW, 3.0)
	text(v, c + Vector2(0, 56), Game.t("rom_clock", {"l": num(late)}), 13, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 200.0)
