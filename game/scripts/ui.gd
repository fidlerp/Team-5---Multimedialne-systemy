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


# Slovenská vlajka (na karty Slovenského kútika): trikolóra + zjednodušený
# štátny znak (červený štít, biely dvojkríž, modré trojvršie). Bez znaku by
# trikolóra vyzerala ako ruská vlajka. h = výška jedného pruhu.
static func tricolor(h: float = 6.0) -> Control:
	var flag = Control.new()
	flag.custom_minimum_size = Vector2(h * 9.0, h * 6.0)
	flag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	flag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flag.draw.connect(func(): _draw_sk_flag(flag))
	return flag


static func _draw_sk_flag(c: Control) -> void:
	var w: float = c.size.x
	var h: float = c.size.y
	var cols: Array = [SK_WHITE, SK_BLUE, SK_RED]
	for k in 3:
		c.draw_rect(Rect2(0, h * k / 3.0, w, h / 3.0), cols[k])
	# štít: výška 62 % vlajky, stred v tretine šírky
	var sh: float = h * 0.62
	var sw: float = sh * 0.82
	var x0: float = w * 0.3 - sw / 2.0
	var y0: float = h / 2.0 - sh / 2.0
	c.draw_colored_polygon(_shield_pts(x0, y0, sw, sh), SK_WHITE)
	var b: float = maxf(1.0, sh * 0.06)
	var ix: float = x0 + b
	var iy: float = y0 + b
	var iw: float = sw - 2.0 * b
	var ih: float = sh - 2.0 * b
	c.draw_colored_polygon(_shield_pts(ix, iy, iw, ih), SK_RED)
	var hills: PackedVector2Array = _hills_pts(ix, iy, iw, ih)
	if hills.size() >= 3:
		c.draw_colored_polygon(hills, SK_BLUE)
	# dvojkríž
	var cx: float = ix + iw / 2.0
	var bw: float = ih * 0.085
	c.draw_rect(Rect2(cx - bw / 2.0, iy + ih * 0.1, bw, ih * 0.6), SK_WHITE)
	c.draw_rect(Rect2(cx - iw * 0.22, iy + ih * 0.22 - bw / 2.0, iw * 0.44, bw), SK_WHITE)
	c.draw_rect(Rect2(cx - iw * 0.32, iy + ih * 0.42 - bw / 2.0, iw * 0.64, bw), SK_WHITE)


# Spodný okraj štítu v bode x (rovné boky do 55 %, potom oblúk ku špičke).
static func _shield_bottom(x: float, x0: float, y0: float, w: float, h: float) -> float:
	var t: float = clampf((x - (x0 + w / 2.0)) / (w / 2.0), -1.0, 1.0)
	return y0 + h * 0.55 + h * 0.45 * sqrt(1.0 - t * t)


static func _shield_pts(x0: float, y0: float, w: float, h: float) -> PackedVector2Array:
	var pts = PackedVector2Array([Vector2(x0, y0), Vector2(x0 + w, y0)])
	for i in range(21):
		var x: float = x0 + w - w * float(i) / 20.0
		pts.append(Vector2(x, _shield_bottom(x, x0, y0, w, h)))
	return pts


# Trojvršie: horná hrana z troch oblúkov, dolná hrana = okraj štítu.
static func _hills_pts(x0: float, y0: float, w: float, h: float) -> PackedVector2Array:
	var circles: Array = [[0.5, 0.72, 0.24], [0.23, 0.8, 0.22], [0.77, 0.8, 0.22]]
	var top = PackedVector2Array()
	var bottom = PackedVector2Array()
	for i in range(25):
		var x: float = x0 + w * float(i) / 24.0
		var yb: float = _shield_bottom(x, x0, y0, w, h)
		var y: float = yb
		for cc in circles:
			var ccx: float = x0 + w * float(cc[0])
			var ccy: float = y0 + h * float(cc[1])
			var r: float = w * float(cc[2])
			var dx: float = x - ccx
			if absf(dx) < r:
				y = minf(y, ccy - sqrt(r * r - dx * dx))
		if y < yb - 0.5:
			top.append(Vector2(x, y))
			bottom.append(Vector2(x, yb))
	var pts = PackedVector2Array()
	if top.size() < 2:
		return pts
	for p in top:
		pts.append(p)
	for i in range(bottom.size() - 1, -1, -1):
		pts.append(bottom[i])
	return pts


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
