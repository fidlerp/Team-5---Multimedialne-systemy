extends Control
# ---------------------------------------------------------------------------
# Astrom – palubný robot. Je nakreslený kódom (žiadny obrázok), takže sa dá
# ľahko prefarbiť. Astrom je zámerne rodovo neutrálny: hovorí v prítomnom čase
# a nepoužíva tvary typu "bol som / bola som".
# ---------------------------------------------------------------------------

const Art = preload("res://scripts/art.gd")   # vlastný obrázok robota (nepovinný)
const BODY = Color(0.86, 0.9, 1.0)
const BODY_DARK = Color(0.62, 0.68, 0.86)
const SCREEN = Color(0.06, 0.09, 0.2)
const GLOW = Color(0.298, 0.788, 0.941)
const ANTENNA = Color(1.0, 0.82, 0.4)

var talking: bool = false
var _t: float = 0.0
var _head: StyleBoxFlat
var _face: StyleBoxFlat
var _torso: StyleBoxFlat
var _tex: Texture2D = null     # vlastný obrázok robota: assets/art/ui/astrom.png


func _ready() -> void:
	custom_minimum_size = Vector2(112, 128)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head = _box(BODY, 20)
	_face = _box(SCREEN, 14)
	_torso = _box(BODY_DARK, 12)
	_tex = Art.texture("ui/astrom")


func _box(c: Color, radius: int) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	return s


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if _tex != null:
		var bob: float = sin(_t * 2.0) * 4.0
		draw_texture_rect(_tex, Rect2(Vector2(0, bob), size), false)
		return
	var s: float = minf(size.x / 112.0, size.y / 128.0)
	var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.46 + sin(_t * 2.0) * 4.0 * s)
	# telo
	draw_style_box(_torso, Rect2(c + Vector2(-26, 30) * s, Vector2(52, 28) * s))
	draw_circle(c + Vector2(0, 44) * s, 5.0 * s, GLOW)
	# anténa
	draw_line(c + Vector2(0, -34) * s, c + Vector2(0, -50) * s, BODY_DARK, 3.0 * s)
	var pulse: float = 0.75 + 0.25 * sin(_t * 4.0)
	draw_circle(c + Vector2(0, -53) * s, 6.0 * s, Color(ANTENNA.r, ANTENNA.g, ANTENNA.b, pulse))
	# uši
	draw_circle(c + Vector2(-45, 0) * s, 8.0 * s, BODY_DARK)
	draw_circle(c + Vector2(45, 0) * s, 8.0 * s, BODY_DARK)
	# hlava a obrazovka
	draw_style_box(_head, Rect2(c + Vector2(-42, -34) * s, Vector2(84, 66) * s))
	draw_style_box(_face, Rect2(c + Vector2(-34, -24) * s, Vector2(68, 44) * s))
	# oči (občas žmurknú)
	var blink: bool = fmod(_t, 3.7) < 0.13
	for x in [-15.0, 15.0]:
		var e: Vector2 = c + Vector2(float(x), -8.0) * s
		if blink:
			draw_line(e + Vector2(-6, 0) * s, e + Vector2(6, 0) * s, GLOW, 3.0 * s)
		else:
			draw_circle(e, 7.0 * s, GLOW)
			draw_circle(e + Vector2(2, -2) * s, 2.2 * s, Color(1, 1, 1))
	# ústa – pri rozprávaní sa hýbu
	var m: Vector2 = c + Vector2(0, 6) * s
	if talking:
		var open: float = 2.0 + 3.0 * absf(sin(_t * 11.0))
		draw_rect(Rect2(m + Vector2(-7, 2 - open * 0.5) * s, Vector2(14, open) * s), GLOW)
	else:
		draw_arc(m, 8.0 * s, 0.15 * PI, 0.85 * PI, 12, GLOW, 2.5 * s)
