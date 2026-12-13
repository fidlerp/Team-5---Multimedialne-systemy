extends Control
# ---------------------------------------------------------------------------
# SettingsScreen – okno Nastavenia (z úvodnej obrazovky).
# Zvuk, celá obrazovka a vymazanie postupu. Vymazanie treba potvrdiť druhým
# kliknutím, aby sa nedalo spustiť omylom.
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")

var _body: VBoxContainer
var _confirm_reset: bool = false
var _reset_done: bool = false


func _ready() -> void:
	_body = UI.build_modal(self, 620.0, UI.CYAN)
	_build()


func _build() -> void:
	UI.clear(_body)
	var head = UI.hbox(12)
	var title = UI.label(Game.t("settings_title"), 30, UI.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close = UI.button(Game.t("close"), "ghost", 16)
	close.pressed.connect(_close)
	head.add_child(close)
	_body.add_child(head)

	var sound_on: bool = bool(Game.settings.get("sound", true))
	_body.add_child(_row(Game.t("settings_sound"), Game.t("settings_on") if sound_on else Game.t("settings_off"), sound_on, _toggle.bind("sound", true)))
	var status: String = Game.sound_status()
	if status == "muted" or status == "no_files":
		_body.add_child(UI.wrap(Game.t("settings_sound_" + status), 15, UI.YELLOW))
	var full: bool = bool(Game.settings.get("fullscreen", false))
	_body.add_child(_row(Game.t("settings_fullscreen"), Game.t("settings_on") if full else Game.t("settings_off"), full, _toggle.bind("fullscreen", false)))

	_body.add_child(UI.spacer(6))
	_body.add_child(UI.label(Game.t("settings_progress"), 13, UI.CYAN, true))
	var info: String = Game.t("settings_reset_done") if _reset_done else Game.t("settings_reset_info", {"done": Game.bodies_complete(), "total": Game.bodies.size(), "badges": Game.count_prefix("badge:")})
	_body.add_child(UI.wrap(info, 17, UI.MUTED))
	var reset = UI.button(Game.t("settings_reset_confirm") if _confirm_reset else Game.t("settings_reset"), "ghost", 17)
	if _confirm_reset:
		UI.paint(reset, UI.RED, UI.BG)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(_reset)
	_body.add_child(reset)


# Riadok "názov ........ [Zapnuté]".
func _row(text: String, value: String, on: bool, action: Callable) -> HBoxContainer:
	var row = UI.hbox(12)
	var l = UI.label(text, 20, UI.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b = UI.button(value, "good" if on else "ghost", 17)
	b.custom_minimum_size = Vector2(150, 48)
	b.pressed.connect(action)
	row.add_child(b)
	return row


func _toggle(key: String, default_value: bool) -> void:
	Game.settings[key] = not bool(Game.settings.get(key, default_value))
	Game.save()
	if key == "fullscreen":
		Game.apply_window()
	if key == "sound":
		Game.sfx("ok")      # skúšobný tón po zapnutí
	_confirm_reset = false
	_build()


func _reset() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_reset_done = false
		_build()
		return
	_confirm_reset = false
	_reset_done = true
	Game.reset_progress()
	_build()


func _close() -> void:
	closed.emit()
