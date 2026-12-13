extends "res://scripts/experiment.gd"
# ---------------------------------------------------------------------------
# Pokus "Pohyb planét" (požiadavka ŠPÚ: konjunkcia, opozícia, elongácia,
# retrográdny pohyb). Vľavo menší pohľad zhora na Zem a Mars okolo Slnka,
# vpravo nočná obloha zo Slovenska s pohľadom na juh (verzia 0.4): obzor,
# hviezdy na pevných miestach a Mars, ktorý pri posúvaní času kreslí stopu.
# Okolo opozície Zem Mars "predbieha" a Mars na oblohe na čas cúva (slučka).
# Čas 0 = opozícia; Mars sa do rovnakej polohy vráti asi o 780 dní.
#
# Smer: pri pohľade na juh je východ vľavo a západ vpravo. Bežne sa Mars
# voči hviezdam posúva na východ (dĺžka rastie) = sprava doľava, pri
# spätnom pohybe (dni −36 až 35 a 744 až 815) zľava doprava.
# Pohľad je namierený pevne na dĺžku SKY_CENTER, kde sú obe opozície
# z posuvníka (deň 0: 0°, deň 780: 48,6°). Hviezdy aj súhvezdie sú
# ilustračné – poloha v modeli nie je skutočná obloha, preto bez mena.
# ---------------------------------------------------------------------------

const YEAR_E = 365.25
const YEAR_M = 687.0
const R_M = 1.524            # polomer dráhy Marsu v AU
const INCL = 1.85            # sklon dráhy Marsu v stupňoch (pre tvar slučky)
const SKY_CENTER = 24.0      # dĺžka (°) v strede nočného pohľadu
const SKY_SCALE = 7.6        # pixelov na stupeň na nočnej oblohe
const LAT_SCALE = 24.0       # pixelov na stupeň vo výške (slučka je zväčšená)
const TRAIL_DAYS = 200.0     # ako dlho dozadu kreslí Mars stopu
# ilustračné súhvezdie: [dĺžka °, výška obrazu px], čiary medzi hviezdami
const CON_STARS = [[44.0, 88.0], [38.0, 80.0], [31.0, 85.0], [27.0, 99.0], [34.0, 106.0], [41.0, 102.0], [8.0, 92.0], [2.0, 82.0], [-5.0, 95.0]]
const CON_LINES = [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 0], [6, 7], [7, 8]]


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
	# --- pohľad zhora (menší, vľavo) ---
	var s: Vector2 = Vector2(128, 182)
	var k: float = 52.0
	text(v, Vector2(16, 24), Game.t("mot_top"), 13)
	v.draw_arc(s, k, 0.0, TAU, 96, LINE, 1.5)
	v.draw_arc(s, k * R_M, 0.0, TAU, 96, LINE, 1.5)
	var e: Vector2 = s + _earth(t) * Vector2(1, -1) * k
	var m: Vector2 = s + _mars(t) * Vector2(1, -1) * k
	dashed(v, e, s, Color(1.0, 0.82, 0.4, 0.6))
	var dir: Vector2 = (m - e).normalized()
	v.draw_line(e, e + dir * 100.0, Color(0.95, 0.5, 0.35, 0.5), 1.5)
	sun(v, s, 12.0)
	v.draw_circle(e, 7.0, Color(0.2, 0.45, 0.9))
	text(v, e + Vector2(-16, 24), Game.t("vp_earth"), 12, UI.TEXT)      # pod Zemou, aby sa neprekrýval s Marsom
	v.draw_circle(m, 6.0, Color(0.85, 0.35, 0.2))
	text(v, m + Vector2(10, -8), Game.t("mot_mars"), 12, UI.TEXT)
	var a0: float = (s - e).angle()
	var da: float = wrapf((m - e).angle() - a0, -PI, PI)
	v.draw_arc(e, 18.0, a0, a0 + da, 24, UI.YELLOW, 2.0)

	# --- nočná obloha zo Slovenska, pohľad na juh ---
	var x0: float = 270.0
	var w: float = 576.0
	var top: float = 36.0
	var bottom: float = 308.0
	var cy: float = 145.0                      # výška ekliptiky na obrázku (slučka 111–231 px)
	var xc: float = x0 + w * 0.5
	v.draw_line(Vector2(x0 - 8, 20), Vector2(x0 - 8, 300), Color(1, 1, 1, 0.1), 1.0)
	text(v, Vector2(x0, 24), Game.t("mot_sky"), 13)
	# tmavá obloha, pri obzore trochu svetlejšia
	var sky_top: Color = Color(0.015, 0.02, 0.07)
	var sky_low: Color = Color(0.07, 0.09, 0.2)
	v.draw_polygon(PackedVector2Array([Vector2(x0, top), Vector2(x0 + w, top), Vector2(x0 + w, bottom), Vector2(x0, bottom)]),
		PackedColorArray([sky_top, sky_top, sky_low, sky_low]))
	# pevná časť oblohy: východ vľavo, západ vpravo
	var to_x = func(lon: float) -> float:
		return xc - wrapf(lon - SKY_CENTER, -180.0, 180.0) * SKY_SCALE
	var inside = func(p: Vector2) -> bool:
		return p.x > x0 + 2.0 and p.x < x0 + w - 2.0
	# hviezdy na pevných miestach
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	for i in 150:
		var hp: Vector2 = Vector2(to_x.call(rng.randf_range(SKY_CENTER - 40.0, SKY_CENTER + 40.0)), rng.randf_range(top + 8.0, 250.0))
		var sz: float = rng.randf_range(0.7, 1.8)
		if inside.call(hp):
			v.draw_circle(hp, sz, Color(1, 1, 1, rng.randf_range(0.35, 0.7)))
	# ilustračné súhvezdie – jasnejšie hviezdy spojené čiarami
	var cs: Array = []
	for st in CON_STARS:
		cs.append(Vector2(to_x.call(float(st[0])), float(st[1])))
	for ln in CON_LINES:
		v.draw_line(cs[ln[0]], cs[ln[1]], Color(0.6, 0.75, 1.0, 0.3), 1.2)
	for p in cs:
		v.draw_circle(p, 2.4, Color(0.92, 0.95, 1.0, 0.95))
	# stopa Marsu za posledných TRAIL_DAYS dní
	var prev: Vector2 = Vector2.INF
	var dd: float = TRAIL_DAYS
	while dd >= 0.0:
		var tt: float = t - dd
		var p: Vector2 = Vector2(to_x.call(_lon(tt)), cy - _lat(tt) * LAT_SCALE)
		if prev != Vector2.INF and absf(p.x - prev.x) < 100.0 and inside.call(p) and inside.call(prev):
			var col: Color = Color(1.0, 0.55, 0.3, 0.25 + 0.6 * (1.0 - dd / TRAIL_DAYS))
			v.draw_line(prev, p, col, 2.5)
		prev = p
		dd -= 2.0
	var now: Vector2 = Vector2(to_x.call(_lon(t)), cy - _lat(t) * LAT_SCALE)
	if inside.call(now):
		v.draw_circle(now, 6.0, Color(0.95, 0.35, 0.22))
		v.draw_arc(now, 10.0, 0.0, TAU, 24, UI.YELLOW, 2.0)
	elif _elong(t) > 8.0:
		# Mars je mimo pohľadu – šípka na tej strane, kde ho treba hľadať
		if now.x < x0:
			text(v, Vector2(x0 + 8, cy + 4), Game.t("mot_off_left"), 13, UI.YELLOW)
		else:
			text(v, Vector2(x0 + w - 8, cy + 4), Game.t("mot_off_right"), 13, UI.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT, 300.0)
	if _elong(t) <= 8.0:
		text(v, Vector2(xc, cy + 4), Game.t("mot_glare"), 13, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, w - 20.0)
	# pri spätnom pohybe prirovnanie s predbiehaním auta
	if _retro(t):
		text(v, Vector2(x0 + 10, top + 18), Game.t("mot_compare"), 13, UI.YELLOW, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0)

	# obzor: silueta krajiny s kopcami a stromami
	var land: PackedVector2Array = PackedVector2Array()
	land.append(Vector2(x0, bottom))
	var n: int = 48
	for i in n + 1:
		var x: float = x0 + w * float(i) / float(n)
		var y: float = 272.0 - 9.0 * sin(float(i) * 0.33 + 0.8) - 5.0 * sin(float(i) * 0.91)
		land.append(Vector2(x, y))
	land.append(Vector2(x0 + w, bottom))
	var ground: Color = Color(0.012, 0.016, 0.03)
	v.draw_colored_polygon(land, ground)
	for tx in [0.09, 0.14, 0.62, 0.67, 0.71, 0.9]:
		var bx: float = x0 + w * float(tx)
		var by: float = 274.0
		v.draw_colored_polygon(PackedVector2Array([Vector2(bx - 6, by), Vector2(bx, by - 20), Vector2(bx + 6, by)]), ground)
	text(v, Vector2(xc, 298), Game.t("mot_south"), 14, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 40.0)
	text(v, Vector2(x0 + 8, 298), Game.t("mot_east"), 12, UI.MUTED)
	text(v, Vector2(x0 + w - 8, 298), Game.t("mot_west"), 12, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, 200.0)
