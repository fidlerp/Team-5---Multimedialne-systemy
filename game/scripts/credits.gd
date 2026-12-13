extends Control
# ---------------------------------------------------------------------------
# Credits – obrazovka "Autori". Ukazuje, kto v tíme čo robil, a koľko miest
# v hre už má vlastnú grafiku od grafika. Mená a úlohy sa píšu do súboru
# data/credits.json – netreba meniť kód.
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")


func _ready() -> void:
	var body = UI.build_modal(self, 900.0, UI.YELLOW)
	var head = UI.hbox(12)
	var title = UI.label(Game.t("credits_title"), 30, UI.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close = UI.button(Game.t("close"), "ghost", 16)
	close.pressed.connect(_close)
	head.add_child(close)
	body.add_child(head)

	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	var list = UI.vbox(12)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)

	var team: Array = Game.credits.get("team", [])
	for member in team:
		var p = PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.06), 14, Color(0, 0, 0, 0), 0, 14))
		var vb = UI.vbox(2)
		p.add_child(vb)
		vb.add_child(UI.label(str(member.get("role", "")).to_upper(), 13, UI.CYAN, true))
		vb.add_child(UI.wrap(str(member.get("name", "")), 22, UI.TEXT, true))
		var work: Array = member.get("work", [])
		for w in work:
			vb.add_child(UI.wrap("•  " + str(w), 16, UI.MUTED))
		list.add_child(p)

	# prehľad práce grafika: ktoré miesta už majú vlastný obrázok alebo model
	var slots: Array = Game.art_slots()
	var done_labels: Array = []
	for s in slots:
		if bool(s["done"]):
			done_labels.append(str(s["label"]))
	list.add_child(UI.label(Game.t("credits_art", {"done": done_labels.size(), "total": slots.size()}), 13, UI.YELLOW, true))
	for l in done_labels:
		list.add_child(UI.wrap("✓  " + str(l), 16, UI.GREEN))
	list.add_child(UI.wrap(Game.t("credits_art_hint"), 15, UI.MUTED))

	var tools: Array = Game.credits.get("tools", [])
	if not tools.is_empty():
		list.add_child(UI.label(Game.t("credits_tools"), 13, UI.CYAN, true))
		for tool_name in tools:
			list.add_child(UI.wrap("•  " + str(tool_name), 16, UI.MUTED))


func _close() -> void:
	closed.emit()
