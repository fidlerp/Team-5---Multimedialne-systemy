extends "res://scripts/experiment.gd"
# ---------------------------------------------------------------------------
# Pokus "Elipsa a kométa" (požiadavky ŠPÚ: obežné dráhy, kométy).
# Hráč mení výstrednosť elipsy a polohu telesa na dráhe. Slnko je v jednom
# ohnisku, vyznačené je druhé ohnisko, veľká poloos, perihélium a afélium.
# Pri veľkej výstrednosti letí po dráhe kométa: v perihéliu je najrýchlejšia
# a jej chvost, vždy odvrátený od Slnka, je najdlhší.
# Pohyb zodpovedá 2. Keplerovmu zákonu (rieši sa Keplerova rovnica).
# ---------------------------------------------------------------------------

const A_PX = 150.0           # veľká poloos v pixeloch
const COMET_E = 0.6          # od tejto výstrednosti je na dráhe kométa


func setup_experiment() -> void:
	exp_id = "orbits"
	kicker_key = "orb_kicker"
	done_key = "orb_done"
	sk_card = "pajdusakova"
	sliders = [
		{"key": "orb_slider_e", "min": 0.0, "max": 0.9, "step": 0.01, "value": 0.3},
		{"key": "orb_slider_t", "min": 0.0, "max": 100.0, "step": 0.5, "value": 25.0},
	]
	tasks = [
		{"key": "orb_task_1", "ok": func(): return _e() <= 0.02},
		{"key": "orb_task_2", "ok": func(): return _e() >= 0.7},
		{"key": "orb_task_3", "ok": func(): return _e() >= COMET_E and (_t() <= 3.0 or _t() >= 97.0)},
		{"key": "orb_task_4", "ok": func(): return _e() >= COMET_E and absf(_t() - 50.0) <= 3.0},
	]


func _e() -> float:
	return float(val[0])


func _t() -> float:
	return float(val[1])


# Excentrická anomália E z Keplerovej rovnice M = E − e·sin E.
func _ecc_anomaly() -> float:
	var m: float = TAU * _t() / 100.0
	var ea: float = m
	for i in 12:
		ea -= (ea - _e() * sin(ea) - m) / (1.0 - _e() * cos(ea))
	return ea


# Vzdialenosť od Slnka v násobkoch veľkej poloosi.
func _r() -> float:
	return 1.0 - _e() * cos(_ecc_anomaly())


# Rýchlosť v násobkoch rýchlosti na kružnici s rovnakou veľkou poloosou.
func _speed() -> float:
	return sqrt(maxf(2.0 / _r() - 1.0, 0.0))


func status_text() -> String:
	return Game.t("orb_status", {"e": num(_e(), 2), "r": num(_r(), 2), "v": num(_speed(), 1)})


func draw_view(v: Control) -> void:
	var e: float = _e()
	var c: Vector2 = Vector2(300, 170)
	var a: float = A_PX
	var b: float = a * sqrt(1.0 - e * e)
	var f1: Vector2 = c + Vector2(a * e, 0)
	var f2: Vector2 = c - Vector2(a * e, 0)
	var peri: Vector2 = c + Vector2(a, 0)
	var aph: Vector2 = c - Vector2(a, 0)

	# elipsa a veľká poloos
	var pts = PackedVector2Array()
	for i in 129:
		var t: float = TAU * float(i) / 128.0
		pts.append(c + Vector2(cos(t) * a, sin(t) * b))
	v.draw_polyline(pts, Color(1, 1, 1, 0.45), 2.0, true)
	dashed(v, aph, peri, Color(1, 1, 1, 0.18))
	v.draw_line(c, peri + Vector2(0, -0.5), UI.CYAN, 2.0)
	text(v, Vector2((c.x + peri.x) * 0.5, c.y - 10), Game.t("orb_axis"), 13, UI.CYAN, HORIZONTAL_ALIGNMENT_CENTER, 160.0)
	v.draw_circle(c, 3.0, Color(1, 1, 1, 0.5))
	text(v, c + Vector2(0, 22), Game.t("orb_center"), 12, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER, 80.0)

	# ohniská
	sun(v, f1, 12.0)
	text(v, f1 + Vector2(0, 40), Game.t("orb_sun"), 13, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 140.0)
	if e > 0.02:
		v.draw_line(f2 + Vector2(-6, -6), f2 + Vector2(6, 6), UI.TEXT, 2.0)
		v.draw_line(f2 + Vector2(-6, 6), f2 + Vector2(6, -6), UI.TEXT, 2.0)
		text(v, f2 + Vector2(0, 40), Game.t("orb_focus2"), 13, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 140.0)
	v.draw_circle(peri, 4.0, UI.GREEN)
	text(v, peri + Vector2(10, -10), Game.t("orb_peri"), 13, UI.GREEN)
	v.draw_circle(aph, 4.0, UI.RED)
	text(v, aph + Vector2(-10, -10), Game.t("orb_aph"), 13, UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, 120.0)

	# teleso na dráhe (x = a·cos E, y = b·sin E od stredu)
	var ea: float = _ecc_anomaly()
	var p: Vector2 = c + Vector2(cos(ea) * a, -sin(ea) * b)
	var comet: bool = e >= COMET_E
	if comet:
		var away: Vector2 = (p - f1).normalized()
		var length: float = clampf(20.0 / pow(_r(), 1.5), 0.0, 170.0)
		if length > 10.0:
			var side: Vector2 = Vector2(-away.y, away.x)
			var tail = PackedVector2Array([p + side * 4.0, p + away * length + side * length * 0.22, p + away * length - side * length * 0.22, p - side * 4.0])
			v.draw_colored_polygon(tail, Color(0.6, 0.85, 1.0, 0.35))
			v.draw_line(p, p + away * length * 0.8, Color(0.85, 0.95, 1.0, 0.6), 2.0)
		v.draw_circle(p, 9.0, Color(0.6, 0.85, 1.0, 0.35))
		v.draw_circle(p, 5.0, Color(0.95, 0.98, 1.0))
	else:
		v.draw_circle(p, 9.0, Color(0.25, 0.55, 0.95))
	v.draw_arc(p, 13.0, 0.0, TAU, 24, UI.YELLOW, 2.0)

	# panel vpravo: čo je na dráhe a ako rýchlo letí
	var x0: float = 560.0
	v.draw_line(Vector2(x0 - 20, 20), Vector2(x0 - 20, 300), Color(1, 1, 1, 0.1), 1.0)
	text(v, Vector2(x0, 40), Game.t("orb_comet") if comet else Game.t("orb_planet"), 17, UI.TEXT)
	text(v, Vector2(x0, 84), Game.t("orb_speed"), 13, UI.MUTED)
	var vmax: float = sqrt((1.0 + e) / (1.0 - e)) if e < 0.999 else 4.0
	var w: float = 260.0 * clampf(_speed() / maxf(vmax, 1.0), 0.03, 1.0)
	v.draw_rect(Rect2(x0, 94, 260, 16), Color(1, 1, 1, 0.1))
	v.draw_rect(Rect2(x0, 94, w, 16), UI.YELLOW)
	text(v, Vector2(x0, 140), Game.t("orb_ratio", {"x": num((1.0 + e) / maxf(1.0 - e, 0.01), 1)}), 13, UI.MUTED, HORIZONTAL_ALIGNMENT_LEFT, 280.0)
	if comet:
		text(v, Vector2(x0, 180), Game.t("orb_tail"), 13, Color(0.6, 0.85, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 280.0)
	text(v, Vector2(x0, 290), Game.t("orb_note"), 12, UI.MUTED, HORIZONTAL_ALIGNMENT_LEFT, 280.0)
