extends Control
# ---------------------------------------------------------------------------
# Radar – malá mapa okolia na povrchu planéty (vpravo dole).
# Hráč je v strede a pozerá nahor. Žltá = objav, zelená = nájdený objav,
# modrá = vzorka horniny, biela = raketa. Čo je za obzorom, ostáva na okraji.
# ---------------------------------------------------------------------------

const UI = preload("res://scripts/ui.gd")

var surface = null


func _ready() -> void:
	custom_minimum_size = Vector2(156, 156)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _spot(dir: Vector3, radius: float) -> Vector2:
	var up: Vector3 = surface.player_up()
	var fwd: Vector3 = surface.player_forward()
	var right: Vector3 = fwd.cross(up)
	var ang: float = acos(clampf(dir.dot(up), -1.0, 1.0))
	var flat: Vector3 = dir - up * dir.dot(up)
	if flat.length() < 0.0001:
		return Vector2.ZERO
	flat = flat.normalized()
	return Vector2(flat.dot(right), -flat.dot(fwd)) * minf(ang / 1.9, 1.0) * radius


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 - 3.0
	draw_circle(c, r, Color(UI.PANEL.r, UI.PANEL.g, UI.PANEL.b, 0.9))
	draw_arc(c, r, 0.0, TAU, 64, Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.8), 2.0, true)
	draw_arc(c, r * 0.5, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 1.0, true)
	draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(1, 1, 1, 0.08))
	draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(1, 1, 1, 0.08))
	if surface == null or not is_instance_valid(surface):
		return
	var id: String = str(surface.body.get("id", ""))
	for s in surface.samples:
		if not bool(s["taken"]):
			draw_circle(c + _spot(s["dir"], r - 8.0), 4.0, UI.CYAN)
	for i in surface.beacons.size():
		var found: bool = Game.has("fact:%s:%d" % [id, i])
		var p: Vector2 = c + _spot(surface.beacons[i]["dir"], r - 8.0)
		draw_circle(p, 7.0, UI.BG)
		draw_circle(p, 5.5, UI.GREEN if found else UI.YELLOW)
	var rp: Vector2 = c + _spot(Vector3.UP, r - 8.0)
	draw_rect(Rect2(rp - Vector2(5, 5), Vector2(10, 10)), Color(1, 1, 1))
	draw_rect(Rect2(rp - Vector2(5, 5), Vector2(10, 10)), UI.BG, false, 1.5)
	# hráč: šípka v strede
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 7), c + Vector2(0, 3), c + Vector2(-6, 7)]), Color(1, 1, 1))
