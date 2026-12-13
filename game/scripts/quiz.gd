extends Control
# ---------------------------------------------------------------------------
# Quiz – priebežný KVÍZ, nie test.
# Neznámkuje sa a nedá sa "prepadnúť": pri nesprávnej odpovedi dostane hráč
# nápovedu a skúša znova, pri správnej sa zobrazí krátke vysvetlenie.
# Otázky sú v data/bodies.json (pole "quiz" pri každom telese).
# ---------------------------------------------------------------------------

signal closed

const UI = preload("res://scripts/ui.gd")

var title_text: String = ""
var questions: Array = []
var done_key: String = ""      # čo sa má zapísať po dokončení

var _body: VBoxContainer
var _index: int = 0
var _answered: bool = false
var _order: Array = []
var _buttons: Array = []
var _feedback: Label
var _next: Button


func setup(title: String, qs: Array, key: String) -> Control:
	title_text = title
	questions = qs
	done_key = key
	return self


func _ready() -> void:
	_body = UI.build_modal(self, 700.0, UI.CYAN)
	# ak hráč kvíz minule prerušil, pokračuje pri tej istej otázke
	_index = clampi(int(Game.quiz_pos.get(done_key, 0)), 0, maxi(0, questions.size() - 1))
	_show_question()


func _show_question() -> void:
	UI.clear(_body)
	_answered = false
	_buttons = []
	var q: Dictionary = questions[_index]
	var kicker: String = Game.t("quiz_kicker", {"title": title_text, "n": _index + 1, "total": questions.size()})
	_body.add_child(UI.label(kicker.to_upper(), 14, UI.CYAN, true))
	_body.add_child(UI.wrap(str(q.get("q", "")), 26, UI.TEXT, true))
	var options: Array = q.get("options", [])
	_order = range(options.size())
	_order.shuffle()
	for slot in _order.size():
		var k: int = int(_order[slot])
		var b = UI.button(str(options[k]), "option", 19)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 54)
		b.set("autowrap_mode", TextServer.AUTOWRAP_WORD_SMART)
		b.pressed.connect(_pick.bind(k, b))
		_body.add_child(b)
		_buttons.append(b)
	_feedback = UI.wrap(Game.t("quiz_prompt"), 18, UI.MUTED)
	_feedback.custom_minimum_size = Vector2(120, 56)
	_body.add_child(_feedback)
	var row = UI.hbox()
	row.alignment = BoxContainer.ALIGNMENT_END
	var later = UI.button(Game.t("later"), "ghost", 16)
	later.pressed.connect(_leave)
	row.add_child(later)
	var last: bool = _index >= questions.size() - 1
	_next = UI.button(Game.t("quiz_finish") if last else Game.t("quiz_next"), "primary", 18)
	_next.disabled = true
	_next.pressed.connect(_advance)
	row.add_child(_next)
	_body.add_child(row)


func _pick(k: int, b: Button) -> void:
	if _answered:
		return
	var q: Dictionary = questions[_index]
	if k == int(q.get("correct", 0)):
		_answered = true
		UI.paint(b, UI.GREEN, UI.BG)
		for other in _buttons:
			if other != b:
				other.disabled = true
		_feedback.text = Game.t("quiz_right") + " " + str(q.get("explain", ""))
		_feedback.add_theme_color_override("font_color", UI.GREEN)
		_next.disabled = false
		Game.sfx("ok")
	else:
		UI.paint(b, Color(UI.RED.r, UI.RED.g, UI.RED.b, 0.35), UI.TEXT)
		b.disabled = true
		var hint: String = str(q.get("hint", ""))
		_feedback.text = Game.t("quiz_wrong") + " " + hint
		_feedback.add_theme_color_override("font_color", UI.YELLOW)
		Game.sfx("no")


func _leave() -> void:
	closed.emit()


func _advance() -> void:
	_index += 1
	Game.quiz_pos[done_key] = _index
	Game.save()
	if _index < questions.size():
		_show_question()
		return
	Game.quiz_pos.erase(done_key)
	if done_key != "":
		Game.mark(done_key)
	closed.emit()
