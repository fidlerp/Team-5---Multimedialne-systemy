extends Control
# ---------------------------------------------------------------------------
# Card – jednoduché okno s kartou (objav, sonda, karta Slovenského kútika,
# oznam). Naplní sa cez setup({...}) a po zavretí vyšle signál "closed".
#
# Kľúče slovníka: kicker, title, subtitle, text, note, button, accent (Color),
# flag (true = slovenská trikolóra), image (miesto pre ilustráciu od grafika,
# napr. "cards/sk_bella" -> assets/art/cards/sk_bella.png).
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")
const Art = preload("res://scripts/art.gd")

var data: Dictionary = {}


func setup(d: Dictionary) -> Control:
	data = d
	return self


func _ready() -> void:
	var accent: Color = data.get("accent", UI.YELLOW)
	var body = UI.build_modal(self, 660.0, accent)
	var tex: Texture2D = null
	if data.has("image"):
		tex = Art.texture(str(data["image"]))
	# vlajka nad kartou len vtedy, keď karta nemá ilustráciu (tá má vlajku v sebe)
	if bool(data.get("flag", false)) and tex == null:
		body.add_child(UI.tricolor())
	if tex != null:
		var pic = TextureRect.new()
		pic.texture = tex
		pic.custom_minimum_size = Vector2(0, 220)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		body.add_child(pic)
	if data.has("kicker"):
		body.add_child(UI.label(str(data["kicker"]).to_upper(), 14, accent, true))
	body.add_child(UI.wrap(str(data.get("title", "")), 30, UI.TEXT, true))
	if data.has("subtitle"):
		body.add_child(UI.wrap(str(data["subtitle"]), 18, accent))
	body.add_child(UI.wrap(str(data.get("text", "")), 20))
	if data.has("note"):
		var note_box = PanelContainer.new()
		note_box.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.07), 14, Color(0, 0, 0, 0), 0, 14))
		note_box.add_child(UI.wrap(str(data["note"]), 17, UI.MUTED))
		body.add_child(note_box)
	var row = UI.hbox()
	row.alignment = BoxContainer.ALIGNMENT_END
	var ok = UI.button(str(data.get("button", Game.t("ok"))), "primary", 18)
	ok.pressed.connect(_close)
	row.add_child(ok)
	body.add_child(row)
	Game.sfx("card")


func _close() -> void:
	closed.emit()
