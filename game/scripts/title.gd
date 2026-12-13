extends Control
# ---------------------------------------------------------------------------
# TitleScreen – úvodná obrazovka a výber rakety.
# Rakety (mená, farby, popisy) sú v data/rockets.json.
# ---------------------------------------------------------------------------

signal start
signal settings
signal credits

const UI = preload("res://scripts/ui.gd")
const Astro = preload("res://scripts/astro.gd")
const Art = preload("res://scripts/art.gd")


func _ready() -> void:
	UI.full_rect(self, true)
	_show_main()


func _show_main() -> void:
	UI.clear(self)
	var m = MarginContainer.new()
	UI.full_rect(m, true)
	m.add_theme_constant_override("margin_left", 90)
	m.add_theme_constant_override("margin_right", 90)
	m.add_theme_constant_override("margin_top", 60)
	m.add_theme_constant_override("margin_bottom", 60)
	add_child(m)
	var col = UI.vbox(12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(col)

	var head = UI.hbox(18)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var robot = Astro.new()
	robot.custom_minimum_size = Vector2(150, 170)
	head.add_child(robot)
	var titles = UI.vbox(0)
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.add_child(UI.label(Game.t("title_kicker"), 15, UI.CYAN, true))
	# vlastné logo od grafika (assets/art/ui/logo.png), inak nápis
	var logo: Texture2D = Art.texture("ui/logo")
	if logo != null:
		var pic = TextureRect.new()
		pic.texture = logo
		pic.custom_minimum_size = Vector2(520, 150)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		titles.add_child(pic)
	else:
		titles.add_child(UI.label(Game.t("title"), 76, UI.TEXT, true))
	head.add_child(titles)
	col.add_child(head)

	var sub = UI.wrap(Game.t("title_sub"), 20, UI.MUTED)
	sub.custom_minimum_size = Vector2(560, 0)
	col.add_child(sub)
	col.add_child(UI.spacer(10))

	var has_game: bool = str(Game.settings.get("rocket", "")) != ""
	var play = UI.button(Game.t("title_continue") if has_game else Game.t("title_play"), "primary", 22)
	play.custom_minimum_size = Vector2(320, 60)
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	play.pressed.connect(_on_play)
	col.add_child(play)
	var teach = UI.button(Game.t("title_settings"), "ghost", 17)
	teach.custom_minimum_size = Vector2(320, 46)
	teach.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	teach.pressed.connect(_on_settings)
	col.add_child(teach)
	var authors = UI.button(Game.t("title_credits"), "ghost", 17)
	authors.custom_minimum_size = Vector2(320, 46)
	authors.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	authors.pressed.connect(_on_credits)
	col.add_child(authors)
	if not OS.has_feature("web"):
		var quit = UI.button(Game.t("title_quit"), "ghost", 17)
		quit.custom_minimum_size = Vector2(320, 46)
		quit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		quit.pressed.connect(_on_quit)
		col.add_child(quit)


func _on_play() -> void:
	if str(Game.settings.get("rocket", "")) == "":
		_show_rockets()
	else:
		start.emit()


func _on_settings() -> void:
	settings.emit()


func _on_credits() -> void:
	credits.emit()


func _on_quit() -> void:
	get_tree().quit()


func _show_rockets() -> void:
	UI.clear(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var body = UI.build_modal(self, 960.0, UI.YELLOW)
	body.add_child(UI.label(Game.t("rocket_kicker"), 14, UI.YELLOW, true))
	body.add_child(UI.label(Game.t("rocket_title"), 32, UI.TEXT, true))
	body.add_child(UI.wrap(Game.t("rocket_text"), 18, UI.MUTED))
	var row = UI.hbox(16)
	body.add_child(row)
	for r in Game.rockets:
		var c: Color = Color(str(r.get("color", "e63946")))
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.06), 18, c, 2, 18))
		row.add_child(card)
		var vb = UI.vbox(10)
		card.add_child(vb)
		var stripe = ColorRect.new()
		stripe.color = c
		stripe.custom_minimum_size = Vector2(0, 8)
		vb.add_child(stripe)
		var rocket_pic: Texture2D = Art.texture("rockets/" + str(r["id"]))
		if rocket_pic != null:
			var rp = TextureRect.new()
			rp.texture = rocket_pic
			rp.custom_minimum_size = Vector2(0, 130)
			rp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			vb.add_child(rp)
		vb.add_child(UI.label(Game.t("rocket_name", {"name": str(r["name"])}), 24, UI.TEXT, true))
		var about = UI.wrap(str(r.get("about", "")), 16, UI.MUTED)
		about.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(about)
		var pick = UI.button(Game.t("rocket_pick"), "primary", 17)
		pick.pressed.connect(_pick.bind(str(r["id"])))
		vb.add_child(pick)


func _pick(id: String) -> void:
	Game.settings["rocket"] = id
	Game.save()
	start.emit()
