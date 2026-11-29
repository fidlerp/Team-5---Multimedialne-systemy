extends RefCounted
# ---------------------------------------------------------------------------
# UI – malá "stavebnica" vzhľadu. Farby, tlačidlá, nadpisy a okná sa tvoria
# tu, aby celá hra vyzerala jednotne. Ak chceš zmeniť farby hry, stačí
# upraviť konštanty nižšie.
# ---------------------------------------------------------------------------

const BG = Color(0.043, 0.063, 0.149)
const PANEL = Color(0.078, 0.106, 0.243, 0.96)
const PANEL_2 = Color(0.118, 0.157, 0.341)
const TEXT = Color(0.945, 0.957, 1.0)
const MUTED = Color(0.663, 0.706, 0.839)
const YELLOW = Color(1.0, 0.82, 0.4)
const CYAN = Color(0.298, 0.788, 0.941)
const GREEN = Color(0.478, 0.898, 0.51)
const RED = Color(1.0, 0.561, 0.639)
const SK_WHITE = Color(1.0, 1.0, 1.0)
const SK_BLUE = Color(0.043, 0.306, 0.635)
const SK_RED = Color(0.933, 0.11, 0.145)

static var regular: Font = null
static var bold: Font = null


static func load_fonts() -> void:
	if ResourceLoader.exists("res://assets/fonts/Inter-Regular.otf"):
		regular = load("res://assets/fonts/Inter-Regular.otf")
	if ResourceLoader.exists("res://assets/fonts/Inter-Bold.otf"):
		bold = load("res://assets/fonts/Inter-Bold.otf")


static func make_theme() -> Theme:
	var th = Theme.new()
	if regular != null:
		th.default_font = regular
	th.default_font_size = 18
	th.set_stylebox("panel", "PanelContainer", box(PANEL, 22, Color(1, 1, 1, 0.12), 1, 22))
	return th


static func box(bg: Color, radius: int = 18, border: Color = Color(0, 0, 0, 0), border_w: int = 0, pad: int = 0) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border_w > 0:
		s.set_border_width_all(border_w)
		s.border_color = border
	if pad > 0:
		s.set_content_margin_all(pad)
	return s


static func label(text: String, font_size: int = 18, color: Color = TEXT, use_bold: bool = false) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if use_bold and bold != null:
		l.add_theme_font_override("font", bold)
	return l


# Text, ktorý sa sám zalamuje do viacerých riadkov.
static func wrap(text: String, font_size: int = 18, color: Color = TEXT, use_bold: bool = false) -> Label:
	var l = label(text, font_size, color, use_bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(120, 0)
	return l


# kind: "primary" (žlté), "ghost" (priehľadné), "good" (zelené), "option" (odpoveď v kvíze)
static func button(text: String, kind: String = "primary", font_size: int = 18) -> Button:
	var b = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 48)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_size)
	if bold != null:
		b.add_theme_font_override("font", bold)
	var bg = YELLOW
	var fg = BG
	if kind == "ghost":
		bg = Color(1, 1, 1, 0.10)
		fg = TEXT
	elif kind == "good":
		bg = GREEN
	elif kind == "option":
		bg = PANEL_2
		fg = TEXT
	paint(b, bg, fg)
	return b


# Prefarbí tlačidlo (všetky jeho stavy naraz).
static func paint(b: Button, bg: Color, fg: Color) -> void:
	var normal = _button_box(bg)
	var hover = _button_box(bg.lightened(0.14))
	var pressed = _button_box(bg.darkened(0.12))
	var off = _button_box(Color(bg.r, bg.g, bg.b, bg.a * 0.45))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.6))


static func _button_box(bg: Color) -> StyleBoxFlat:
	var s = box(bg, 14)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


static func full_rect(c: Control, ignore_mouse: bool = false) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ignore_mouse:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE


static func spacer(h: float = 8.0) -> Control:
	var c = Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func hbox(sep: int = 10) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep: int = 10) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


# Slovenská trikolóra ako tenký pásik (na karty Slovenského kútika).
static func tricolor(h: float = 6.0) -> Control:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	for col in [SK_WHITE, SK_BLUE, SK_RED]:
		var r = ColorRect.new()
		r.color = col
		r.custom_minimum_size = Vector2(90, h)
		v.add_child(r)
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return v


# Postaví okno v strede obrazovky so stmaveným pozadím priamo do "root".
# Vráti VBoxContainer, do ktorého sa pridáva obsah.
static func build_modal(root: Control, width: float = 720.0, border: Color = Color(1, 1, 1, 0.14)) -> VBoxContainer:
	full_rect(root)
	var dim = ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.06, 0.74)
	full_rect(dim)
	root.add_child(dim)
	var center = CenterContainer.new()
	full_rect(center)
	root.add_child(center)
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", box(PANEL, 26, border, 2, 28))
	center.add_child(panel)
	var body = vbox(14)
	panel.add_child(body)
	return body
