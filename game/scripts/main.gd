extends Node
# ---------------------------------------------------------------------------
# Main – obrazovky hry (verzia 0.2).
#   úvodná obrazovka → mapa Slnečnej sústavy → panel planéty
# Na mape vedie hráča robot Astrom. Keď raketa priletí k planéte, objaví sa
# tlačidlo Preskúmať a otvorí sa jednoduchý panel planéty.
# ---------------------------------------------------------------------------

const UI = preload("res://scripts/ui.gd")
const SolarSystem = preload("res://scripts/solar_system.gd")
const Astrom = preload("res://scripts/astrom.gd")
const Speech = preload("res://scripts/speech.gd")

var solar
var speech
var state: String = "title"        # title | map | planet
var current: String = ""           # id telesa, ktoré hráč skúma
var root: Control
var marker_layer: Control
var panel_layer: Control
var title_layer: Control
var markers: Dictionary = {}       # id telesa -> štítok s menom
var explore: Button                # tlačidlo "Preskúmať" pod raketou
var _intro_done: bool = false
var _zoom_before: float = 1.0       # priblíženie mapy pred otvorením planéty


func _ready() -> void:
	UI.load_fonts()
	solar = SolarSystem.new()
	add_child(solar)
	var layer = CanvasLayer.new()
	add_child(layer)
	root = Control.new()
	UI.full_rect(root, true)
	root.theme = UI.make_theme()
	layer.add_child(root)
	marker_layer = _layer()
	panel_layer = _layer()
	speech = Speech.new()
	root.add_child(speech)
	speech.anchor_top = 1.0
	speech.anchor_bottom = 1.0
	speech.offset_left = 20
	speech.offset_top = -20
	speech.offset_bottom = -20
	speech.grow_vertical = Control.GROW_DIRECTION_BEGIN
	title_layer = _layer()
	_build_markers()
	explore = UI.button("", "primary", 15)
	explore.visible = false
	explore.pressed.connect(_open_planet)
	marker_layer.add_child(explore)
	_show_title()


func _layer() -> Control:
	var c = Control.new()
	UI.full_rect(c, true)
	root.add_child(c)
	return c


# --- úvodná obrazovka ----------------------------------------------------------

func _show_title() -> void:
	state = "title"
	solar.show_title()
	marker_layer.visible = false
	UI.clear(title_layer)
	var box = UI.vbox(14)
	box.position = Vector2(90, 130)
	title_layer.add_child(box)
	var head = UI.hbox(18)
	box.add_child(head)
	head.add_child(Astrom.new())
	var names = UI.vbox(0)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(names)
	names.add_child(UI.label(Game.t("title_kicker"), 16, UI.CYAN, true))
	names.add_child(UI.label(Game.t("title"), 72, UI.TEXT, true))
	var sub = UI.wrap(Game.t("title_sub"), 20, UI.MUTED)
	sub.custom_minimum_size = Vector2(620, 0)
	box.add_child(sub)
	box.add_child(UI.spacer(12))
	var play = UI.button(Game.t("title_play"), "primary", 22)
	play.custom_minimum_size = Vector2(320, 60)
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	play.pressed.connect(_start)
	box.add_child(play)
	var quit = UI.button(Game.t("title_quit"), "ghost", 18)
	quit.custom_minimum_size = Vector2(320, 46)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	quit.pressed.connect(func(): get_tree().quit())
	box.add_child(quit)
	box.add_child(UI.label(Game.t("version"), 14, UI.MUTED))


func _start() -> void:
	UI.clear(title_layer)
	_enter_map()
	if not _intro_done:
		_intro_done = true
		speech.say([Game.t("intro_1"), Game.t("intro_2"), Game.t("intro_3")], func(): speech.hint(Game.t("map_hint")))
	else:
		speech.hint(Game.t("map_hint"))


# --- mapa ----------------------------------------------------------------------

func _enter_map() -> void:
	state = "map"
	current = ""
	solar.frozen = false
	solar.show_map()
	marker_layer.visible = true
	UI.clear(panel_layer)


func _build_markers() -> void:
	for b in Game.bodies:
		var l = UI.label(str(b["name"]), 15, UI.TEXT, true)
		l.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.10), 10, Color(0, 0, 0, 0), 0, 6))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker_layer.add_child(l)
		markers[str(b["id"])] = l


# Koliesko myši mapu priblíži alebo vzdiali.
func _input(event: InputEvent) -> void:
	if state != "map":
		return
	var wheel: InputEventMouseButton = event as InputEventMouseButton
	if wheel != null and wheel.pressed:
		if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
			solar.zoom_map(-0.08)
		elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			solar.zoom_map(0.08)


# Kým hráč drží ľavé tlačidlo myši, raketa letí za kurzorom.
func _unhandled_input(event: InputEvent) -> void:
	if state != "map":
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		solar.steering = mb.pressed


func _process(_delta: float) -> void:
	if state == "map" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		solar.steering = false
	for id in markers:
		var l: Label = markers[id]
		var p: Vector3 = solar.body_pos(id) + Vector3.UP * (solar.body_radius(id) + 0.7)
		l.visible = solar.on_screen(p)
		l.position = solar.screen_pos(p) - Vector2(l.size.x * 0.5, l.size.y)
	# tlačidlo Preskúmať pod raketou, keď je pri niektorom telese
	var near: String = solar.near_body() if state == "map" else ""
	explore.visible = near != ""
	if near != "":
		explore.text = Game.t("explore", {"name": _body(near)["name"]})
		explore.set_meta("id", near)
		explore.size = explore.get_combined_minimum_size()
		explore.position = solar.screen_pos(solar.ship_pos()) + Vector2(-explore.size.x * 0.5, 34.0)


func _body(id: String) -> Dictionary:
	for b in Game.bodies:
		if str(b["id"]) == id:
			return b
	return {}


# --- panel planéty ---------------------------------------------------------------

func _open_planet() -> void:
	var id: String = str(explore.get_meta("id", ""))
	if id == "":
		return
	state = "planet"
	current = id
	solar.frozen = true
	solar.steering = false
	# kamera sa priblíži k planéte (raketa stojí pri nej)
	_zoom_before = solar.map_zoom
	solar.map_zoom = solar.MIN_ZOOM
	marker_layer.visible = false
	var b: Dictionary = _body(id)
	UI.clear(panel_layer)

	var leave = UI.button(Game.t("leave"), "primary", 16)
	leave.position = Vector2(20, 20)
	leave.pressed.connect(_leave_planet)
	panel_layer.add_child(leave)

	var panel = PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -450
	panel.offset_right = -20
	panel.offset_top = 20
	panel_layer.add_child(panel)
	var vb = UI.vbox(10)
	panel.add_child(vb)
	vb.add_child(UI.label(str(b.get("kind", "")).to_upper(), 13, UI.CYAN, true))
	vb.add_child(UI.label(str(b["name"]), 36, UI.TEXT, true))
	vb.add_child(UI.wrap(str(b.get("intro", "")), 17, UI.MUTED))
	vb.add_child(UI.spacer(10))
	var soon = PanelContainer.new()
	soon.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.06), 14, Color(1, 1, 1, 0.12), 1, 14))
	vb.add_child(soon)
	var sv = UI.vbox(4)
	soon.add_child(sv)
	sv.add_child(UI.label(Game.t("soon_title"), 15, UI.YELLOW, true))
	sv.add_child(UI.wrap(Game.t("soon_text"), 15, UI.MUTED))
	speech.hint(str(b.get("astrom", "")))


func _leave_planet() -> void:
	solar.map_zoom = _zoom_before
	_enter_map()
	speech.hint(Game.t("after_leave"))
