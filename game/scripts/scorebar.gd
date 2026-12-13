extends PanelContainer
# ---------------------------------------------------------------------------
# Scorebar – ukazovateľ bodov a hodnosti (vľavo hore počas hry).
# Body sa počítajú z toho, čo hráč splnil (Game.score()), takže fungujú aj so
# starším uloženým postupom. Koľko bodov je za čo, určuje Game.POINTS.
# ---------------------------------------------------------------------------

const UI = preload("res://scripts/ui.gd")
const BadgeIcon = preload("res://scripts/badge_icon.gd")

var _shown: float = 0.0
var _num: Label
var _rank: Label
var _next: Label
var _bar: ProgressBar


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UI.box(UI.PANEL, 18, Color(UI.YELLOW.r, UI.YELLOW.g, UI.YELLOW.b, 0.55), 2, 12))
	var row = UI.hbox(12)
	add_child(row)
	var icon = BadgeIcon.new()
	icon.color = UI.YELLOW
	icon.custom_minimum_size = Vector2(46, 46)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col = UI.vbox(2)
	row.add_child(col)
	var top = UI.hbox(8)
	col.add_child(top)
	_num = UI.label("0", 26, UI.YELLOW, true)
	top.add_child(_num)
	var unit = UI.label(Game.t("score_unit"), 14, UI.MUTED)
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(unit)
	_rank = UI.label("", 14, UI.CYAN, true)
	col.add_child(_rank)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.custom_minimum_size = Vector2(210, 8)
	_bar.add_theme_stylebox_override("background", UI.box(Color(1, 1, 1, 0.12), 4))
	_bar.add_theme_stylebox_override("fill", UI.box(UI.CYAN, 4))
	col.add_child(_bar)
	_next = UI.label("", 12, UI.MUTED)
	col.add_child(_next)
	_shown = float(Game.score())
	Game.changed.connect(_sync)
	Game.points_gained.connect(_on_points)
	_sync()


func _sync() -> void:
	var i: int = Game.rank_index()
	_rank.text = Game.t("score_rank", {"rank": Game.rank_name(i)})
	_bar.value = Game.rank_progress()
	var need: int = Game.rank_next_at() - Game.score()
	if need > 0:
		_next.text = Game.t("score_next", {"n": need, "rank": Game.rank_name(i + 1)})
	else:
		_next.text = Game.t("score_top")
	if float(Game.score()) < _shown:
		_shown = float(Game.score())       # postup bol vymazaný


func _process(delta: float) -> void:
	var goal: float = float(Game.score())
	if _shown < goal:
		_shown = minf(goal, _shown + maxf(40.0, (goal - _shown) * 4.0) * delta)
	_num.text = str(int(round(_shown)))


# Nové body: číslo "+50" vyletí nahor a ukazovateľ poskočí.
func _on_points(amount: int, _key: String) -> void:
	var pop = UI.label("+%d" % amount, 28, UI.YELLOW, true)
	pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_parent().add_child(pop)
	pop.position = position + Vector2(size.x + 12.0, 14.0)
	var tw = pop.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pop, "position:y", pop.position.y - 46.0, 1.3)
	tw.tween_property(pop, "modulate:a", 0.0, 1.3).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(pop.queue_free)
	pivot_offset = size * 0.5
	var pulse = create_tween()
	pulse.tween_property(self, "scale", Vector2(1.1, 1.1), 0.12)
	pulse.tween_property(self, "scale", Vector2.ONE, 0.25)
