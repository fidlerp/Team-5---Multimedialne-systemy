extends "res://scripts/experiment.gd"
# ---------------------------------------------------------------------------
# Pokus "Pohyb planét" (požiadavka ŠPÚ: konjunkcia, opozícia, elongácia,
# retrográdny pohyb). Vľavo pohľad zhora na Zem a Mars okolo Slnka, vpravo
# pás oblohy so hviezdami, na ktorom vidno, kde Mars vidíme zo Zeme.
# Okolo opozície Zem Mars "predbieha" a Mars na oblohe na čas cúva (slučka).
# Čas 0 = opozícia; Mars sa do rovnakej polohy vráti asi o 780 dní.
# ---------------------------------------------------------------------------

const YEAR_E = 365.25
const YEAR_M = 687.0
const R_M = 1.524            # polomer dráhy Marsu v AU
const INCL = 1.85            # sklon dráhy Marsu v stupňoch (pre tvar slučky)
const SKY_SCALE = 5.5        # pixelov na stupeň na páse oblohy


func setup_experiment() -> void:
	exp_id = "motion"
	kicker_key = "mot_kicker"
	done_key = "mot_done"
	sliders = [{"key": "mot_slider", "min": 0.0, "max": 780.0, "step": 1.0, "value": 690.0}]
	tasks = [
		{"key": "mot_task_1", "ok": func(): return _elong(_day()) >= 175.0},
		{"key": "mot_task_2", "ok": func(): return _retro(_day())},
		{"key": "mot_task_3", "ok": func(): return _elong(_day()) <= 6.0},
	]


func _day() -> float:
	return float(val[0])


func _earth(t: float) -> Vector2:
	var a: float = TAU * t / YEAR_E
	return Vector2(cos(a), sin(a))


func _mars(t: float) -> Vector2:
	var a: float = TAU * t / YEAR_M
	return Vector2(cos(a), sin(a)) * R_M


# Zemepisná dĺžka Marsu na oblohe (v stupňoch) a výška nad ekliptikou.
func _lon(t: float) -> float:
	return rad_to_deg((_mars(t) - _earth(t)).angle())


func _lat(t: float) -> float:
	var z: float = R_M * sin(deg_to_rad(INCL)) * sin(TAU * t / YEAR_M - 0.6)
	return rad_to_deg(atan2(z, (_mars(t) - _earth(t)).length()))


func _elong(t: float) -> float:
	return angle_deg(-_earth(t), _mars(t) - _earth(t))


func _retro(t: float) -> bool:
	return wrapf(_lon(t + 1.0) - _lon(t), -180.0, 180.0) < 0.0


func status_text() -> String:
	var t: float = _day()
	var where: String = ""
	if _elong(t) >= 172.0:
		where = Game.t("mot_opposition")
	elif _elong(t) <= 8.0:
		where = Game.t("mot_conjunction")
	var dir: String = Game.t("mot_retro") if _retro(t) else Game.t("mot_prograde")
	return Game.t("mot_status", {"d": num(t), "e": num(_elong(t)), "dir": dir}) + where


func draw_view(v: Control) -> void:
	var t: float = _day()
	# --- pohľad zhora ---
	var s: Vector2 = Vector2(205, 165)
	var k: float = 86.0
	text(v, Vector2(20, 24), Game.t("mot_top"))
	v.draw_arc(s, k, 0.0, TAU, 96, LINE, 1.5)
	v.draw_arc(s, k * R_M, 0.0, TAU, 96, LINE, 1.5)
	var e: Vector2 = s + _earth(t) * Vector2(1, -1) * k
	var m: Vector2 = s + _mars(t) * Vector2(1, -1) * k
	dashed(v, e, s, Color(1.0, 0.82, 0.4, 0.6))
	var dir: Vector2 = (m - e).normalized()
	v.draw_line(e, e + dir * 260.0, Color(0.95, 0.5, 0.35, 0.5), 1.5)
	sun(v, s, 18.0)
	v.draw_circle(e, 9.0, Color(0.2, 0.45, 0.9))
	text(v, e + Vector2(12, -10), Game.t("vp_earth"), 13, UI.TEXT)
	v.draw_circle(m, 8.0, Color(0.85, 0.35, 0.2))
	text(v, m + Vector2(12, -10), Game.t("mot_mars"), 13, UI.TEXT)
	var a0: float = (s - e).angle()
	var da: float = wrapf((m - e).angle() - a0, -PI, PI)
	v.draw_arc(e, 24.0, a0, a0 + da, 24, UI.YELLOW, 2.0)

	# --- pás oblohy: čo vidíme zo Zeme ---
	var x0: float = 430.0
	var w: float = 410.0
	var cy: float = 175.0
	v.draw_line(Vector2(x0 - 10, 20), Vector2(x0 - 10, 300), Color(1, 1, 1, 0.1), 1.0)
	text(v, Vector2(x0, 24), Game.t("mot_sky"))
	v.draw_rect(Rect2(x0, 50, w, 230), Color(0.05, 0.07, 0.16))
	var center: float = _lon(t)
	var to_x = func(lon: float) -> float:
		return x0 + w * 0.5 - wrapf(lon - center, -180.0, 180.0) * SKY_SCALE
	# hviezdy na pevných miestach oblohy
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	for i in 160:
		var lon: float = rng.randf_range(0.0, 360.0)
		var y: float = rng.randf_range(58.0, 272.0)
		var sz: float = rng.randf_range(0.8, 2.0)
		var x: float = to_x.call(lon)
		if x > x0 and x < x0 + w:
			v.draw_circle(Vector2(x, y), sz, Color(1, 1, 1, 0.55))
	# stopa Marsu za posledných 160 dní
	var prev: Vector2 = Vector2.INF
	var dd: float = 160.0
	while dd >= 0.0:
		var tt: float = t - dd
		var p: Vector2 = Vector2(to_x.call(_lon(tt)), cy - _lat(tt) * 24.0)
		if prev != Vector2.INF and absf(p.x - prev.x) < 100.0 and p.x > x0 and prev.x > x0 and p.x < x0 + w and prev.x < x0 + w:
			var col: Color = Color(1.0, 0.55, 0.3, 0.35 + 0.5 * (1.0 - dd / 160.0))
			v.draw_line(prev, p, col, 2.5)
		prev = p
		dd -= 2.0
	var now: Vector2 = Vector2(x0 + w * 0.5, cy - _lat(t) * 24.0)
	if _elong(t) <= 8.0:
		v.draw_circle(now, 46.0, Color(1.0, 0.85, 0.4, 0.4))
		text(v, Vector2(x0 + w * 0.5, 272), Game.t("mot_glare"), 13, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, w)
	v.draw_circle(now, 7.0, Color(0.95, 0.45, 0.25))
	v.draw_arc(now, 11.0, 0.0, TAU, 24, UI.YELLOW, 2.0)
	text(v, Vector2(x0 + 8, 296), Game.t("mot_east"), 12, UI.MUTED)
	text(v, Vector2(x0 + w - 8, 296), Game.t("mot_west"), 12, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, 200.0)
