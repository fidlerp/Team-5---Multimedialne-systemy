extends Node
# ---------------------------------------------------------------------------
# Main – obrazovky hry (verzia 0.1).
#   úvodná obrazovka → mapa Slnečnej sústavy (zatiaľ len Slnko a raketa)
# ---------------------------------------------------------------------------

const UI = preload("res://scripts/ui.gd")
const SolarSystem = preload("res://scripts/solar_system.gd")
const Astrom = preload("res://scripts/astrom.gd")

var solar
var state: String = "title"
var root: Control
var title_layer: Control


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
	title_layer = Control.new()
	UI.full_rect(title_layer, true)
	root.add_child(title_layer)
	_show_title()


# --- úvodná obrazovka ----------------------------------------------------------

func _show_title() -> void:
	state = "title"
	solar.show_title()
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
	state = "map"
	solar.show_map()


# --- mapa ----------------------------------------------------------------------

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
