extends "res://scripts/experiment.gd"
# ---------------------------------------------------------------------------
# Pokus "Fázy Venuše" (požiadavka ŠPÚ: fázy Venuše, pozorovanie Venuše).
# Vľavo pohľad zhora: Slnko, dráha Venuše a Zem. Vpravo Venuša, ako ju vidíme
# zo Zeme ďalekohľadom – mení sa jej fáza aj zdanlivá veľkosť.
# Posúvač: uhol Venuše na dráhe, 0 = medzi Zemou a Slnkom (dolná konjunkcia),
# 180 = za Slnkom (horná konjunkcia).
# ---------------------------------------------------------------------------

const R_VENUS = 0.723        # polomer dráhy Venuše v astronomických jednotkách
const AU_KM = 149.6          # 1 AU v miliónoch km


func setup_experiment() -> void:
	exp_id = "venusphases"
	kicker_key = "vp_kicker"
	done_key = "vp_done"
	sliders = [{"key": "vp_slider", "min": 0.0, "max": 359.0, "step": 1.0, "value": 120.0}]
	tasks = [
		{"key": "vp_task_1", "ok": func(): return _elong() >= 45.5},
		{"key": "vp_task_2", "ok": func(): return absf(_a() - 180.0) <= 10.0},
		{"key": "vp_task_3", "ok": func(): return _near_inferior()},
	]


func _a() -> float:
	return float(val[0])


func _near_inferior() -> bool:
	var a: float = _a()
	return (a >= 12.0 and a <= 40.0) or (a >= 320.0 and a <= 348.0)


# Polohy v AU: Slnko v (0,0), Zem v (0,1), Venuša na kružnici okolo Slnka.
func _venus() -> Vector2:
	var r: float = deg_to_rad(_a())
	return Vector2(sin(r), cos(r)) * R_VENUS


func _elong() -> float:
	var e: Vector2 = Vector2(0, 1)
	return angle_deg(-e, _venus() - e)


func _lit() -> float:
	var v: Vector2 = _venus()
	var alpha: float = deg_to_rad(angle_deg(-v, Vector2(0, 1) - v))
	return (1.0 + cos(alpha)) * 0.5


func _dist() -> float:
	return (_venus() - Vector2(0, 1)).length()


func status_text() -> String:
	return Game.t("vp_status", {"e": num(_elong()), "k": num(_lit() * 100.0), "d": num(_dist() * AU_KM)})


func _half(v: Control, c: Vector2, r: float, toward: Vector2, color: Color) -> void:
	var base: float = toward.angle()
	var pts = PackedVector2Array()
	for i in 17:
		var a: float = base - PI * 0.5 + PI * float(i) / 16.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	v.draw_colored_polygon(pts, color)


func draw_view(v: Control) -> void:
	# --- pohľad zhora ---
	var s: Vector2 = Vector2(215, 150)
	var k: float = 118.0
	var e: Vector2 = s + Vector2(0, 1) * k
	var vp: Vector2 = s + _venus() * k
	text(v, Vector2(20, 24), Game.t("vp_top"))
	v.draw_arc(s, k, 0.0, TAU, 96, LINE, 1.5)
	v.draw_arc(s, k * R_VENUS, 0.0, TAU, 96, LINE, 1.5)
	dashed(v, e, s, Color(1.0, 0.82, 0.4, 0.6))
	dashed(v, e, vp, Color(0.6, 0.85, 1.0, 0.8))
	var a0: float = (s - e).angle()
	var a1: float = (vp - e).angle()
	var da: float = wrapf(a1 - a0, -PI, PI)
	v.draw_arc(e, 34.0, a0, a0 + da, 24, UI.YELLOW, 2.0)
	sun(v, s, 22.0)
	v.draw_circle(e, 11.0, Color(0.2, 0.45, 0.9))
	text(v, e + Vector2(16, 18), Game.t("vp_earth"), 14, UI.TEXT)
	v.draw_circle(vp, 9.0, DARK)
	_half(v, vp, 9.0, s - vp, Color(0.98, 0.9, 0.7))
	v.draw_arc(vp, 13.0, 0.0, TAU, 24, UI.YELLOW, 2.0)
	text(v, e + Vector2(-140, -8), Game.t("vp_elong", {"e": num(_elong())}), 13, UI.YELLOW)

	# --- Venuša ďalekohľadom ---
	v.draw_line(Vector2(440, 20), Vector2(440, 300), Color(1, 1, 1, 0.1), 1.0)
	text(v, Vector2(650, 24), Game.t("vp_view"), 14, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER, 400.0)
	var c: Vector2 = Vector2(650, 170)
	var rr: float = clampf(26.0 / _dist(), 14.0, 95.0)
	var look: Vector2 = vp - e
	var left: Vector2 = Vector2(look.y, -look.x)
	var right: bool = (s - e).dot(left) <= 0.0
	phase_disc(v, c, rr, _lit(), right, Color(0.98, 0.92, 0.75))
	if _elong() < 7.0:
		v.draw_circle(c, 120.0, Color(1.0, 0.85, 0.4, 0.35))
		text(v, Vector2(650, 300), Game.t("vp_glare"), 14, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 400.0)
	else:
		var side: float = 1.0 if right else -1.0
		text(v, Vector2(650 + side * 160.0, 175), "☀", 22, SUN, HORIZONTAL_ALIGNMENT_CENTER, 40.0)
		text(v, Vector2(650 + side * 160.0, 200), Game.t("vp_sun_side"), 12, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER, 120.0)
