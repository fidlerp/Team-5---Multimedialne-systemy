extends Control
# Odznak nakreslený kódom: farebný kruh s hviezdou. Zamknutý je sivý.

const Art = preload("res://scripts/art.gd")

var color: Color = Color(1.0, 0.82, 0.4)
var badge_id: String = ""      # ak existuje assets/art/badges/<id>.png, použije sa
var _tex: Texture2D = null
var earned: bool = true


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(64, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if badge_id != "":
		_tex = Art.texture("badges/" + badge_id)


func _draw() -> void:
	if _tex != null:
		var tint: Color = Color(1, 1, 1, 1) if earned else Color(0.35, 0.36, 0.45, 0.7)
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false, tint)
		return
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 - 2.0
	var main: Color = color
	if not earned:
		main = Color(0.35, 0.38, 0.5)
	draw_circle(c, r, main.darkened(0.45))
	draw_circle(c, r * 0.86, main)
	draw_circle(c, r * 0.7, main.darkened(0.18))
	# hviezda z 5 trojuholníkov (cípov) a stredu
	var star: Color = Color(1, 1, 1, 0.95)
	if not earned:
		star = Color(1, 1, 1, 0.25)
	var outer: float = r * 0.5
	var inner: float = r * 0.22
	var core = PackedVector2Array()
	for i in 5:
		var a: float = -PI * 0.5 + TAU * float(i) / 5.0
		var tip: Vector2 = c + Vector2(cos(a), sin(a)) * outer
		var left: Vector2 = c + Vector2(cos(a - TAU / 10.0), sin(a - TAU / 10.0)) * inner
		var right: Vector2 = c + Vector2(cos(a + TAU / 10.0), sin(a + TAU / 10.0)) * inner
		draw_colored_polygon(PackedVector2Array([tip, right, left]), star)
		core.append(right)
	draw_colored_polygon(core, star)
