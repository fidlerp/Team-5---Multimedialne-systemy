extends HBoxContainer
# ---------------------------------------------------------------------------
# Speech – Astro s bublinou v ľavom dolnom rohu.
#   say([vety], po_skončení)  – rozhovor s tlačidlom "Ďalej"
#   hint(veta)                – krátka rada bez tlačidla
#   clear()                   – schová bublinu
# ---------------------------------------------------------------------------

const UI = preload("res://scripts/ui.gd")
const Astro = preload("res://scripts/astro.gd")

var _lines: Array = []
var _index: int = 0
var _after: Callable = Callable()
var _label: Label
var _next: Button
var _avatar
var _tween: Tween


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avatar = Astro.new()
	_avatar.size_flags_vertical = Control.SIZE_SHRINK_END
	add_child(_avatar)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 20, UI.CYAN, 2, 16))
	panel.custom_minimum_size = Vector2(440, 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_END
	add_child(panel)
	var vb = UI.vbox(6)
	panel.add_child(vb)
	vb.add_child(UI.label(Game.t("robot_name").to_upper(), 13, UI.CYAN, true))
	_label = UI.wrap("", 18)
	vb.add_child(_label)
	_next = UI.button(Game.t("next"), "primary", 16)
	_next.custom_minimum_size = Vector2(0, 40)
	_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next.pressed.connect(_advance)
	vb.add_child(_next)
	visible = false


func say(lines: Array, after: Callable = Callable()) -> void:
	_lines = lines
	_index = 0
	_after = after
	_next.visible = true
	visible = true
	_show_line()


func hint(text: String) -> void:
	_lines = [text]
	_index = 0
	_after = Callable()
	_next.visible = false
	visible = true
	_show_line()


func clear() -> void:
	visible = false


func _show_line() -> void:
	var text: String = str(_lines[_index])
	_label.text = text
	_label.visible_ratio = 0.0
	_avatar.talking = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label, "visible_ratio", 1.0, clampf(text.length() * 0.018, 0.3, 2.2))
	_tween.tween_callback(_stop_talking)


func _stop_talking() -> void:
	_avatar.talking = false


func _advance() -> void:
	# prvé kliknutie len dopíše text, druhé ide ďalej
	if _label.visible_ratio < 1.0:
		if _tween != null and _tween.is_valid():
			_tween.kill()
		_label.visible_ratio = 1.0
		_avatar.talking = false
		return
	_index += 1
	if _index < _lines.size():
		_show_line()
		return
	visible = false
	var cb: Callable = _after
	_after = Callable()
	if cb.is_valid():
		cb.call()
