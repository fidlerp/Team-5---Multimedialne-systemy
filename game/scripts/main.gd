extends Node3D
# ---------------------------------------------------------------------------
# Main – riadi celú hru: čo je práve na obrazovke a čo sa stane po kliknutí.
#
# Stavy hry (premenná "state") a prechody medzi nimi:
#
#   title ──Hrať──> map ──priblíženie + Preskúmať──> travel ──> body
#                    ^                                           │  │
#                    └──────────── Odletieť na mapu ─────────────┘  │ Pristáť
#                                                                   v
#                               body <──Späť na obežnú dráhu── surface
#
#   title       úvodná obrazovka
#   map         mapa Slnečnej sústavy, hráč riadi raketu (klik a drž)
#   travel      raketa prilieta k planéte, kamera sa približuje
#   body        obežná dráha planéty: úlohy, sonda, pokusy, kvíz
#   landing     pristávanie a štart z povrchu (animácia rakety a stmavenie;
#               štart z povrchu je animovaný od verzie 0.4)
#   surface     chôdza po povrchu (scripts/surface.gd)
#   experiment  beží pokus Deň a noc
#   rings       prelet cez prstence (scripts/ring_flight.gd, verzia 0.4)
#
# Odletieť sa dá kedykoľvek – všetko, čo hráč stihol, je uložené (Game.mark).
# ---------------------------------------------------------------------------

const UI = preload("res://scripts/ui.gd")
const SolarSystem = preload("res://scripts/solar_system.gd")
const Surface = preload("res://scripts/surface.gd")
const Speech = preload("res://scripts/speech.gd")
const Card = preload("res://scripts/card.gd")
const Quiz = preload("res://scripts/quiz.gd")
const TitleScreen = preload("res://scripts/title.gd")
const Journal = preload("res://scripts/journal.gd")
const DayNight = preload("res://scripts/daynight.gd")
const Phases = preload("res://scripts/phases.gd")
const VenusPhases = preload("res://scripts/venus_phases.gd")
const Orbits = preload("res://scripts/orbits.gd")
const PlanetMotion = preload("res://scripts/planet_motion.gd")
const Romer = preload("res://scripts/romer.gd")
const SkyScreen = preload("res://scripts/sky.gd")
const Finale = preload("res://scripts/finale.gd")
const SettingsScreen = preload("res://scripts/settings.gd")
const Compare = preload("res://scripts/compare.gd")
const Credits = preload("res://scripts/credits.gd")
const BadgeIcon = preload("res://scripts/badge_icon.gd")
const Scorebar = preload("res://scripts/scorebar.gd")
const Radar = preload("res://scripts/radar.gd")
const RingFlight = preload("res://scripts/ring_flight.gd")

var solar
var surface                        # povrch planéty (existuje len počas prechádzky)
var ring_flight                    # prelet cez prstence (existuje len počas preletu)
var speech
var state: String = "title"
var current: String = ""

var root: Control
var marker_layer: Control
var hot_layer: Control
var hud: Control
var panel_holder: Control
var screen_layer: Control
var modal_layer: Control
var toast_box: VBoxContainer
var scorebar: Control              # body a hodnosť (vľavo hore)
var fade: ColorRect

var markers: Dictionary = {}       # id telesa -> tlačidlo s menom na mape
var probe_markers: Dictionary = {} # id telesa -> tlačidlo sondy na mape
var prompt: Button                 # "Preskúmať: Mars" pri rakete
var hot_buttons: Array = []        # otázniky pri planéte (len tam, kde sa nedá pristáť)
var beacon_buttons: Array = []     # otázniky nad majákmi na povrchu
var probe_button: Button
var _hud_info: Label
var _final_btn: Button
var _queue: Array = []             # okná, ktoré čakajú na zobrazenie
var _modal_open: bool = false
var _clock: float = 0.0
var _pending_kind: String = ""     # kam letí autopilot po kliknutí na meno
var _pending_id: String = ""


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

	marker_layer = _add_layer()
	hot_layer = _add_layer()
	hud = _add_layer()
	panel_holder = _add_layer()
	var score_layer: Control = _add_layer()
	scorebar = Scorebar.new()
	scorebar.position = Vector2(20, 92)
	score_layer.add_child(scorebar)
	speech = Speech.new()
	root.add_child(speech)
	speech.anchor_left = 0.0
	speech.anchor_right = 0.0
	speech.anchor_top = 1.0
	speech.anchor_bottom = 1.0
	speech.offset_left = 20
	speech.offset_right = 20
	speech.offset_top = -20
	speech.offset_bottom = -20
	speech.grow_vertical = Control.GROW_DIRECTION_BEGIN
	screen_layer = _add_layer()
	modal_layer = _add_layer()
	toast_box = UI.vbox(8)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.offset_top = 16
	toast_box.offset_bottom = 16
	toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(toast_box)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	UI.full_rect(fade, true)
	root.add_child(fade)

	_build_markers()
	_build_hud()
	Game.changed.connect(_refresh)
	Game.badge_earned.connect(_on_badge)
	Game.card_unlocked.connect(_on_card)
	Game.rank_changed.connect(_on_rank)
	solar.arrived.connect(_on_arrived)
	solar.near_changed.connect(_on_near_changed)
	_show_title()


func _add_layer() -> Control:
	var c = Control.new()
	UI.full_rect(c, true)
	root.add_child(c)
	return c


# Koliesko myši na mape približuje a vzďaľuje (funguje aj nad štítkami).
func _input(event: InputEvent) -> void:
	if state != "map" or _modal_open:
		return
	var wheel: InputEventMouseButton = event as InputEventMouseButton
	if wheel == null or not wheel.pressed:
		return
	if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
		solar.zoom_map(-0.08)
	elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		solar.zoom_map(0.08)


# Kliknutie, ktoré nezachytilo žiadne tlačidlo = kliknutie do vesmíru.
# Kým hráč drží tlačidlo myši, raketa letí za kurzorom.
func _unhandled_input(event: InputEvent) -> void:
	if state != "map" or _modal_open:
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		solar.steering = mb.pressed
		if mb.pressed:
			_pending_kind = ""
			_pending_id = ""
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and (key.keycode == KEY_ENTER or key.keycode == KEY_SPACE):
		_interact()


func _process(delta: float) -> void:
	_clock += delta
	scorebar.visible = state != "title"
	if state == "map":
		if _modal_open or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			solar.steering = false
		for id in markers:
			var b: Button = markers[id]
			var p: Vector3 = solar.body_pos(id) + Vector3.UP * (solar.body_radius(id) + 0.7)
			b.visible = solar.on_screen(p)
			var sp: Vector2 = solar.screen_pos(p)
			b.position = sp - Vector2(b.size.x * 0.5, b.size.y)
		for id in probe_markers:
			var pb: Button = probe_markers[id]
			var pp: Vector3 = solar.object_pos("probe", id)
			# štítky sond sa ukážu až po priblížení alebo keď je raketa nablízku,
			# aby neprekrývali mená planét
			var close: bool = solar.ship_pos().distance_to(Vector3(pp.x, 0.0, pp.z)) < 9.0
			pb.visible = solar.on_screen(pp) and (solar.map_zoom < 0.8 or close)
			pb.position = solar.screen_pos(pp) + Vector2(-pb.size.x * 0.5, 10.0)
		if prompt.visible and solar.near_kind != "":
			var np: Vector3 = solar.object_pos(solar.near_kind, solar.near_id)
			var below: float = 46.0
			if solar.near_kind == "body":
				np -= Vector3.UP * solar.body_radius(solar.near_id)
				below = 26.0
			prompt.position = solar.screen_pos(np) + Vector2(-prompt.size.x * 0.5, below)
	elif state == "body":
		var n: int = hot_buttons.size()
		for i in n:
			var hb: Button = hot_buttons[i]
			var hp: Vector2 = solar.screen_pos(solar.hotspot_pos(i, n))
			hb.position = hp - hb.size * 0.5
			if not Game.has("fact:%s:%d" % [current, i]):
				hb.modulate.a = 0.75 + 0.25 * sin(_clock * 4.0 + float(i))
			else:
				hb.modulate.a = 1.0
		if probe_button != null and probe_button.visible:
			var qp: Vector2 = solar.screen_pos(solar.probe_pos())
			probe_button.position = qp - Vector2(probe_button.size.x * 0.5, probe_button.size.y + 14.0)
	elif state == "surface" and surface != null:
		surface.paused = _modal_open
		for i in beacon_buttons.size():
			var bb: Button = beacon_buttons[i]
			bb.visible = surface.beacon_visible(i)
			var bp: Vector2 = surface.cam.unproject_position(surface.beacon_world(i))
			bb.position = bp - Vector2(bb.size.x * 0.5, bb.size.y)


# --- úvod --------------------------------------------------------------------

func _show_title() -> void:
	state = "title"
	current = ""
	solar.show_title()
	speech.clear()
	hud.visible = false
	marker_layer.visible = false
	_clear_body_ui()
	UI.clear(screen_layer)
	var title = TitleScreen.new()
	screen_layer.add_child(title)
	title.start.connect(_on_start)
	title.settings.connect(_on_settings)
	title.credits.connect(_on_credits)


func _on_start() -> void:
	UI.clear(screen_layer)
	solar.set_rocket_color(Game.rocket_color())
	# raketa čaká tam, kde ju hráč minule nechal
	var at: String = str(Game.settings.get("at", "earth"))
	solar.place_rocket(at)
	if Game.done.is_empty():
		solar.show_overview()
		var args: Dictionary = {"rocket": Game.rocket_name()}
		speech.say([Game.t("intro_1", args), Game.t("intro_2", args), Game.t("intro_3", args)], _enter_map)
	else:
		_enter_map()


func _on_settings() -> void:
	open_modal(SettingsScreen.new())


func _on_credits() -> void:
	open_modal(Credits.new())


# --- mapa --------------------------------------------------------------------

func _enter_map() -> void:
	state = "map"
	current = ""
	_pending_kind = ""
	_pending_id = ""
	solar.show_overview()
	hud.visible = true
	marker_layer.visible = true
	prompt.visible = false
	_clear_body_ui()
	_refresh()
	speech.hint(_map_hint())


func _map_hint() -> String:
	if Game.all_bodies_complete():
		if Game.has("final"):
			return Game.t("map_hint_done")
		return Game.t("map_hint_final")
	for b in Game.bodies:
		var id: String = str(b["id"])
		if not Game.body_complete(id):
			return Game.t("map_hint", {"name": str(b["name"])})
	return Game.t("map_hint_done")


func _build_markers() -> void:
	for b in Game.bodies:
		var id: String = str(b["id"])
		var btn = UI.button(str(b["name"]), "ghost", 16)
		btn.custom_minimum_size = Vector2(0, 36)
		btn.pressed.connect(_autopilot.bind("body", id))
		marker_layer.add_child(btn)
		markers[id] = btn
		if b.has("probe"):
			var pb = UI.button(Game.t("marker_probe"), "ghost", 12)
			pb.custom_minimum_size = Vector2(0, 24)
			pb.pressed.connect(_autopilot.bind("probe", id))
			marker_layer.add_child(pb)
			probe_markers[id] = pb
	prompt = UI.button("", "primary", 17)
	prompt.custom_minimum_size = Vector2(0, 44)
	prompt.visible = false
	prompt.pressed.connect(_interact)
	marker_layer.add_child(prompt)


func _build_hud() -> void:
	var left = PanelContainer.new()
	left.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 18, Color(1, 1, 1, 0.12), 1, 14))
	left.position = Vector2(20, 20)
	hud.add_child(left)
	var vb = UI.vbox(2)
	left.add_child(vb)
	vb.add_child(UI.label(Game.t("title"), 20, UI.YELLOW, true))
	_hud_info = UI.label("", 15, UI.MUTED)
	vb.add_child(_hud_info)

	var right = UI.hbox(8)
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -20
	right.offset_right = -20
	right.offset_top = 20
	right.offset_bottom = 20
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud.add_child(right)
	var journal = UI.button(Game.t("hud_journal"), "ghost", 15)
	journal.pressed.connect(_open_journal)
	right.add_child(journal)
	var compare = UI.button(Game.t("hud_compare"), "ghost", 15)
	compare.pressed.connect(_open_compare)
	right.add_child(compare)
	var sky = UI.button(Game.t("hud_sky"), "ghost", 15)
	sky.pressed.connect(_open_sky)
	right.add_child(sky)
	_final_btn = UI.button(Game.t("hud_final"), "primary", 15)
	_final_btn.pressed.connect(_open_final)
	right.add_child(_final_btn)
	var menu = UI.button(Game.t("hud_menu"), "ghost", 15)
	menu.pressed.connect(_show_title)
	right.add_child(menu)

	# priblíženie mapy pre tých, čo nemajú koliesko (tablet, touchpad)
	var zoom = UI.vbox(6)
	zoom.anchor_left = 1.0
	zoom.anchor_right = 1.0
	zoom.anchor_top = 1.0
	zoom.anchor_bottom = 1.0
	zoom.offset_left = -20
	zoom.offset_right = -20
	zoom.offset_top = -20
	zoom.offset_bottom = -20
	zoom.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	zoom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud.add_child(zoom)
	var zoom_in = UI.button("+", "ghost", 24)
	zoom_in.custom_minimum_size = Vector2(52, 52)
	zoom_in.pressed.connect(_zoom.bind(-0.15))
	zoom.add_child(zoom_in)
	var zoom_out = UI.button("−", "ghost", 24)
	zoom_out.custom_minimum_size = Vector2(52, 52)
	zoom_out.pressed.connect(_zoom.bind(0.15))
	zoom.add_child(zoom_out)


func _zoom(step: float) -> void:
	solar.zoom_map(step)


# Klik na meno planéty alebo sondy: raketa tam doletí sama a hneď ju preskúma.
func _autopilot(kind: String, id: String) -> void:
	if state != "map":
		return
	if solar.near_kind == kind and solar.near_id == id:
		_interact()
		return
	_pending_kind = kind
	_pending_id = id
	solar.autopilot = {"kind": kind, "id": id}


# Raketa priletela k planéte/sonde (alebo od nej odletela).
func _on_near_changed(kind: String, id: String) -> void:
	if state != "map":
		return
	if kind == "":
		prompt.visible = false
		return
	if kind == "body":
		prompt.text = Game.t("prompt_body", {"name": str(Game.body_by_id[id]["name"])})
	else:
		prompt.text = Game.t("prompt_probe")
	prompt.visible = true
	if kind == _pending_kind and id == _pending_id:
		_interact.call_deferred()


# Preskúmať to, pri čom raketa práve stojí.
func _interact() -> void:
	if state != "map" or _modal_open or solar.near_kind == "":
		return
	_pending_kind = ""
	_pending_id = ""
	solar.autopilot = {}
	if solar.near_kind == "body":
		_go_to(solar.near_id)
	else:
		_show_probe(solar.near_id)


func _go_to(id: String) -> void:
	if state != "map" or solar.is_flying():
		return
	state = "travel"
	current = id
	hud.visible = false
	marker_layer.visible = false
	speech.hint(Game.t("travel", {"name": str(Game.body_by_id[id]["name"])}))
	solar.fly_to(id)


# --- pri planéte (obežná dráha) ------------------------------------------------

func _on_arrived(id: String) -> void:
	if state != "travel":
		return
	state = "body"
	current = id
	Game.settings["at"] = id
	Game.save()
	_build_body_ui()
	speech.hint(str(Game.body_by_id[id].get("intro", "")))


func _clear_body_ui() -> void:
	UI.clear(panel_holder)
	UI.clear(hot_layer)
	hot_buttons = []
	beacon_buttons = []
	probe_button = null


func _corner_button(text: String, action: Callable) -> Button:
	var b = UI.button(text, "primary", 16)
	b.position = Vector2(20, 20)
	b.pressed.connect(action)
	hot_layer.add_child(b)
	return b


func _build_body_ui() -> void:
	_clear_body_ui()
	if state != "body" or not Game.body_by_id.has(current):
		return
	var b: Dictionary = Game.body_by_id[current]
	var facts: Array = b.get("facts", [])
	var can_land: bool = b.has("surface")

	# odletieť sa dá kedykoľvek – tlačidlo je stále v rohu
	_corner_button(Game.t("leave"), _enter_map)

	# otázniky priamo na telese len tam, kde sa nedá pristáť (Slnko)
	if not can_land:
		for i in facts.size():
			var found: bool = Game.has("fact:%s:%d" % [current, i])
			var hb = UI.button("✓" if found else "?", "good" if found else "primary", 22)
			hb.custom_minimum_size = Vector2(48, 48)
			hb.pressed.connect(_open_fact.bind(i))
			hot_layer.add_child(hb)
			hot_buttons.append(hb)
	if b.has("probe"):
		var got: bool = Game.has("probe:" + current)
		probe_button = UI.button(Game.t("probe_found") if got else Game.t("probe_button"), "good" if got else "ghost", 15)
		probe_button.custom_minimum_size = Vector2(0, 34)
		probe_button.pressed.connect(_show_probe.bind(current))
		hot_layer.add_child(probe_button)

	# panel vpravo
	var panel = PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -450
	panel.offset_right = -20
	panel.offset_top = 20
	panel.offset_bottom = -20
	panel_holder.add_child(panel)
	var sc = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(sc)
	var vb = UI.vbox(8)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(vb)

	vb.add_child(UI.label(str(b.get("kind", "")).to_upper(), 13, UI.CYAN, true))
	vb.add_child(UI.label(str(b["name"]), 36, UI.TEXT, true))
	vb.add_child(UI.wrap(str(b.get("tagline", "")), 17, UI.MUTED))

	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	var stats: Array = b.get("stats", [])
	for st in stats:
		var cell = UI.vbox(0)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(UI.label(str(st[0]), 13, UI.MUTED))
		cell.add_child(UI.label(str(st[1]), 17, UI.TEXT, true))
		grid.add_child(cell)
	vb.add_child(grid)

	var done_n: int = Game.body_done_count(current)
	var total: int = Game.body_total(current)
	vb.add_child(UI.spacer(2))
	vb.add_child(UI.label(Game.t("explored", {"done": done_n, "total": total}), 14, UI.MUTED))
	var bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.max_value = float(maxi(1, total))
	bar.value = float(done_n)
	bar.add_theme_stylebox_override("background", UI.box(Color(1, 1, 1, 0.1), 5))
	bar.add_theme_stylebox_override("fill", UI.box(UI.GREEN, 5))
	vb.add_child(bar)
	vb.add_child(UI.spacer(2))

	if can_land:
		var land = UI.button(Game.t("land", {"name": str(b["surface"].get("name", b["name"]))}), "primary", 18)
		land.custom_minimum_size = Vector2(0, 54)
		land.pressed.connect(_land)
		vb.add_child(land)

	for i in facts.size():
		var known: bool = Game.has("fact:%s:%d" % [current, i])
		if known:
			vb.add_child(_task_row(str(facts[i].get("title", "")), true, true, _open_fact.bind(i)))
		elif can_land:
			vb.add_child(_task_row(Game.t("fact_on_surface", {"n": i + 1}), false, true, _land))
		else:
			vb.add_child(_task_row(Game.t("fact_unknown", {"n": i + 1}), false, true, _open_fact.bind(i)))
	if b.has("probe"):
		var pk: bool = Game.has("probe:" + current)
		var ptext: String = Game.t("probe_row", {"name": str(b["probe"].get("name", ""))}) if pk else Game.t("probe_unknown")
		vb.add_child(_task_row(ptext, pk, true, _show_probe.bind(current)))
	var missions: Array = b.get("missions", [])
	for m in missions:
		var mid: String = str(m)
		vb.add_child(_task_row(Game.t("mission_" + mid), Game.has("exp:" + mid), true, _open_mission.bind(mid)))
	if Game.has_ring_flight(current):
		vb.add_child(_task_row(Game.t("ring_row"), Game.has("ring:" + current), true, _start_ring_flight))
	var quiz: Array = b.get("quiz", [])
	if not quiz.is_empty():
		var ready_for_quiz: bool = Game.facts_done(current)
		var qtext: String = Game.t("quiz_row") if ready_for_quiz else Game.t("quiz_locked")
		vb.add_child(_task_row(qtext, Game.has("quiz:" + current), ready_for_quiz, _open_quiz))

	vb.add_child(UI.spacer(4))
	var journal = UI.button(Game.t("hud_journal"), "ghost", 16)
	journal.pressed.connect(_open_journal)
	vb.add_child(journal)


func _task_row(text: String, done: bool, enabled: bool, action: Callable) -> Button:
	var b = UI.button(("✓  " if done else "•  ") + text, "ghost", 16)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 42)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if done:
		UI.paint(b, Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.16), UI.GREEN)
	b.disabled = not enabled
	b.pressed.connect(action)
	return b


func _open_fact(i: int) -> void:
	if (state != "body" and state != "surface") or _modal_open:
		return
	var b: Dictionary = Game.body_by_id[current]
	var f: Dictionary = b["facts"][i]
	var card = Card.new().setup({
		"kicker": Game.t("fact_kicker", {"name": str(b["name"])}),
		"title": str(f.get("title", "")),
		"text": str(f.get("text", "")),
		"button": Game.t("fact_button"),
		"accent": UI.YELLOW,
		"image": "cards/fact_%s_%d" % [current, i + 1],
	})
	card.closed.connect(Game.mark.bind("fact:%s:%d" % [current, i]))
	# objav s kľúčom "show" ukáže niečo na oblohe povrchu (verzia 0.4);
	# Astro na to upozorní, keď hráč zavrie kartu
	var show: String = str(f.get("show", ""))
	if state == "surface" and surface != null and show != "" and surface.show_sky(show):
		card.closed.connect(_on_sky_shown.bind(show))
	open_modal(card)


func _on_sky_shown(kind: String) -> void:
	if state == "surface":
		speech.hint(Game.t("sky_" + kind, {"name": str(Game.body_by_id[current]["name"])}))


# Karta sondy – otvára sa z mapy (raketa pri sonde) aj z obežnej dráhy.
func _show_probe(id: String) -> void:
	if _modal_open or not Game.body_by_id.has(id):
		return
	var b: Dictionary = Game.body_by_id[id]
	if not b.has("probe"):
		return
	var p: Dictionary = b["probe"]
	var card = Card.new().setup({
		"kicker": Game.t("probe_kicker"),
		"title": str(p.get("name", "")),
		"text": str(p.get("text", "")),
		"button": Game.t("fact_button"),
		"accent": UI.GREEN,
		"flag": bool(p.get("sk", false)),
		"image": "cards/probe_" + id,
	})
	card.closed.connect(Game.mark.bind("probe:" + id))
	open_modal(card)


func _open_quiz() -> void:
	if state != "body":
		return
	var b: Dictionary = Game.body_by_id[current]
	var quiz = Quiz.new().setup(str(b["name"]), b.get("quiz", []), "quiz:" + current)
	quiz.closed.connect(_after_quiz.bind(current))
	open_modal(quiz)


func _after_quiz(id: String) -> void:
	if not Game.has("quiz:" + id):
		return
	var cards: Array = Game.body_by_id[id].get("sk", [])
	for c in cards:
		Game.unlock_sk(str(c))


func _open_mission(mid: String) -> void:
	if state != "body":
		return
	if mid == "daynight":
		state = "experiment"
		_clear_body_ui()
		speech.clear()
		var dn = DayNight.new()
		dn.solar = solar
		panel_holder.add_child(dn)
		dn.closed.connect(_end_daynight)
	elif mid == "phases":
		open_modal(Phases.new())
	elif mid == "venusphases":
		open_modal(VenusPhases.new())
	elif mid == "orbits":
		open_modal(Orbits.new())
	elif mid == "motion":
		open_modal(PlanetMotion.new())
	elif mid == "romer":
		open_modal(Romer.new())


func _end_daynight() -> void:
	solar.stop_daynight()
	state = "body"
	_build_body_ui()
	speech.hint(Game.t("after_experiment"))


# --- prelet cez prstence (verzia 0.4, úloha R06) --------------------------------
# Scéna je v scripts/ring_flight.gd. Uloží sa až na konci (ring:<teleso>);
# tlačidlom v rohu sa dá prelet kedykoľvek ukončiť bez uloženia.

func _start_ring_flight() -> void:
	if state != "body" or _modal_open or not Game.has_ring_flight(current):
		return
	state = "rings"
	_clear_body_ui()
	speech.clear()
	Game.sfx("launch")
	_fade_to(1.0, _ring_begin)


func _ring_begin() -> void:
	ring_flight = RingFlight.new()
	ring_flight.setup(Game.body_by_id[current], solar)
	add_child(ring_flight)
	ring_flight.step_reached.connect(_on_ring_step)
	ring_flight.finished.connect(_on_ring_finished)
	_corner_button(Game.t("ring_quit"), _end_ring_flight)
	_fade_to(0.0, _fade_done)


func _on_ring_step(kind: String) -> void:
	if state != "rings":
		return
	if kind == "approach":
		speech.hint(Game.t("ring_approach", {"name": str(Game.body_by_id[current]["name"])}))
	elif kind == "thin":
		speech.hint(Game.t("ring_thin"))
	elif kind == "inside":
		speech.hint(Game.t("ring_inside"))


func _on_ring_finished() -> void:
	if state != "rings":
		return
	Game.mark("ring:" + current)
	speech.say([Game.t("ring_end_1_" + current), Game.t("ring_end_2_" + current)], _end_ring_flight)


func _end_ring_flight() -> void:
	if state != "rings":
		return
	state = "landing"
	_clear_body_ui()
	speech.clear()
	_fade_to(1.0, _ring_cleanup)


func _ring_cleanup() -> void:
	if ring_flight != null:
		ring_flight.queue_free()
		ring_flight = null
	solar.cam.make_current()
	state = "body"
	_build_body_ui()
	speech.hint(Game.t("ring_after"))
	_fade_to(0.0, _fade_done)


# --- pristátie a povrch --------------------------------------------------------

func _fade_to(alpha: float, then: Callable) -> void:
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw = create_tween()
	tw.tween_property(fade, "color:a", alpha, 0.45)
	tw.tween_callback(then)


func _fade_done() -> void:
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _land() -> void:
	if state != "body" or not Game.body_by_id[current].has("surface"):
		return
	state = "landing"
	_clear_body_ui()
	speech.clear()
	Game.sfx("launch")
	_fade_to(1.0, _start_surface)


func _start_surface() -> void:
	surface = Surface.new()
	surface.setup(Game.body_by_id[current], solar)
	add_child(surface)
	surface.fact_reached.connect(_open_fact)
	surface.landed.connect(_on_landed)
	surface.took_off.connect(_on_took_off)
	surface.antipode_reached.connect(_on_antipode)
	surface.sample_collected.connect(_on_sample)
	_fade_to(0.0, _fade_done)


func _on_landed() -> void:
	state = "surface"
	_build_surface_ui()
	speech.hint(str(Game.body_by_id[current]["surface"].get("note", "")))


func _on_sample(i: int) -> void:
	Game.sfx("ok")
	Game.mark("sample:%s:%d" % [current, i])
	_toast(Game.t("toast_sample"), UI.CYAN)


func _on_antipode() -> void:
	speech.hint(Game.t("antipode"))
	Game.mark("walk:antipode")


# Štart z povrchu (verzia 0.4): najprv animácia v surface.gd, po signáli
# took_off stmavne obrazovka. Počas štartu je UI preč a kliky blokuje
# (zatiaľ priehľadná) vrstva fade.
func _take_off() -> void:
	if state != "surface" or surface == null:
		return
	state = "landing"
	_clear_body_ui()
	speech.clear()
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	surface.take_off()


func _on_took_off() -> void:
	_fade_to(1.0, _end_surface)


func _end_surface() -> void:
	if surface != null:
		surface.queue_free()
		surface = null
	solar.cam.make_current()
	state = "body"
	_build_body_ui()
	speech.hint(Game.t("after_takeoff"))
	_fade_to(0.0, _fade_done)


func _build_surface_ui() -> void:
	_clear_body_ui()
	if state != "surface" or surface == null:
		return
	var b: Dictionary = Game.body_by_id[current]
	var s: Dictionary = b["surface"]
	var facts: Array = b.get("facts", [])
	_corner_button(Game.t("takeoff"), _take_off)

	# otázniky nad majákmi – klik pošle astronauta k majáku
	for i in surface.beacon_count():
		var found: bool = Game.has("fact:%s:%d" % [current, i])
		var bb = UI.button("✓" if found else "?", "good" if found else "primary", 20)
		bb.custom_minimum_size = Vector2(42, 42)
		bb.pressed.connect(_walk_to.bind(i))
		hot_layer.add_child(bb)
		beacon_buttons.append(bb)

	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 18, Color(1, 1, 1, 0.12), 1, 14))
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -340
	panel.offset_right = -20
	panel.offset_top = 20
	panel.offset_bottom = 20
	panel_holder.add_child(panel)
	var vb = UI.vbox(6)
	panel.add_child(vb)
	vb.add_child(UI.label(Game.t("surface_kicker"), 13, UI.CYAN, true))
	vb.add_child(UI.label(str(s.get("name", b["name"])), 28, UI.TEXT, true))
	var percent: int = int(round(float(s.get("gravity", 1.0)) * 100.0))
	vb.add_child(UI.label(Game.t("surface_gravity", {"g": percent}), 15, UI.YELLOW, true))
	vb.add_child(UI.wrap(Game.t("surface_controls"), 14, UI.MUTED))
	# pri viac ako 5 objavoch (napr. Mars, verzia 0.4) sú riadky nižšie
	# a zoznam sa posúva, aby panel neprekryl radar vpravo dole
	var compact: bool = facts.size() > 5
	var rows: VBoxContainer = vb
	if compact:
		var sc = ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size = Vector2(0, 5 * 34)
		rows = UI.vbox(4)
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(rows)
		vb.add_child(sc)
	for i in facts.size():
		var known: bool = Game.has("fact:%s:%d" % [current, i])
		var text: String = Game.t("surface_beacon_found", {"title": str(facts[i].get("title", ""))}) if known else Game.t("surface_beacon", {"n": i + 1})
		var row = UI.button(text, "ghost", 14 if compact else 15)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.custom_minimum_size = Vector2(0, 30 if compact else 38)
		row.clip_text = true
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if known:
			UI.paint(row, Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.16), UI.GREEN)
		row.pressed.connect(_walk_to.bind(i))
		rows.add_child(row)
	var jump = UI.button(Game.t("jump"), "ghost", 16)
	jump.pressed.connect(_jump)
	vb.add_child(jump)
	var got: int = Game.count_prefix("sample:%s:" % current)
	vb.add_child(UI.label(Game.t("surface_samples", {"n": got, "total": Game.SAMPLES_PER_BODY}), 14, UI.CYAN, true))
	vb.add_child(UI.wrap(Game.t("surface_radar"), 12, UI.MUTED))

	# radar vpravo dole
	var radar = Radar.new()
	radar.surface = surface
	radar.anchor_left = 1.0
	radar.anchor_right = 1.0
	radar.anchor_top = 1.0
	radar.anchor_bottom = 1.0
	radar.offset_left = -176
	radar.offset_right = -20
	radar.offset_top = -176
	radar.offset_bottom = -20
	panel_holder.add_child(radar)


func _walk_to(i: int) -> void:
	if state == "surface" and surface != null:
		surface.walk_to(i)


func _jump() -> void:
	if state == "surface" and surface != null:
		surface.jump()


# --- okná --------------------------------------------------------------------

func open_modal(node: Control) -> void:
	_modal_open = true
	modal_layer.add_child(node)
	node.connect("closed", _on_modal_closed.bind(node))


func _on_modal_closed(node: Control) -> void:
	node.queue_free()
	_modal_open = false
	_pump.call_deferred()


func _pump() -> void:
	if _modal_open or _queue.is_empty():
		return
	open_modal(_queue.pop_front())


func _open_journal() -> void:
	open_modal(Journal.new())


func _open_compare() -> void:
	open_modal(Compare.new())


func _open_sky() -> void:
	open_modal(SkyScreen.new())


func _open_final() -> void:
	if Game.final_unlocked():
		open_modal(Finale.new())
	else:
		speech.hint(Game.t("final_locked", {"done": Game.bodies_complete(), "total": Game.bodies.size()}))


# --- reakcie na postup -------------------------------------------------------

func _refresh() -> void:
	_hud_info.text = Game.t("hud_info", {
		"rocket": Game.rocket_name(),
		"done": Game.bodies_complete(),
		"total": Game.bodies.size(),
		"badges": Game.count_prefix("badge:"),
	})
	if Game.final_unlocked():
		_final_btn.text = Game.t("hud_final")
		UI.paint(_final_btn, UI.YELLOW, UI.BG)
	else:
		_final_btn.text = Game.t("hud_final_locked", {"done": Game.bodies_complete(), "total": Game.bodies.size()})
		UI.paint(_final_btn, Color(1, 1, 1, 0.10), UI.MUTED)
	for id in markers:
		var b: Button = markers[id]
		var title: String = str(Game.body_by_id[id]["name"])
		if Game.body_complete(id):
			b.text = "✓ " + title
			UI.paint(b, Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.22), UI.GREEN)
		else:
			b.text = title
			UI.paint(b, Color(1, 1, 1, 0.10), UI.TEXT)
	for id in probe_markers:
		var pb: Button = probe_markers[id]
		if Game.has("probe:" + str(id)):
			pb.text = Game.t("marker_probe_found")
			UI.paint(pb, Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.22), UI.GREEN)
		else:
			pb.text = Game.t("marker_probe")
			UI.paint(pb, Color(1, 1, 1, 0.10), UI.MUTED)
	if state == "body":
		_build_body_ui()
	elif state == "surface":
		if surface != null:
			surface.refresh()
		_build_surface_ui()
	elif state == "title":
		# postup sa mohol vymazať v Nastaveniach – obnov úvodnú obrazovku
		_show_title.call_deferred()


func _on_badge(badge: Dictionary) -> void:
	Game.sfx("badge")
	_toast(Game.t("toast_badge", {"name": str(badge.get("name", ""))}), Color(str(badge.get("color", "ffd166"))), str(badge.get("id", "")))


func _on_rank(rank: int) -> void:
	Game.sfx("badge")
	_toast(Game.t("toast_rank", {"rank": Game.rank_name(rank)}), UI.YELLOW)


func _on_card(card: Dictionary) -> void:
	var c = Card.new().setup({
		"flag": true,
		"kicker": Game.t("sk_kicker"),
		"title": str(card.get("title", "")),
		"subtitle": str(card.get("subtitle", "")),
		"text": str(card.get("text", "")),
		"note": Game.t("sk_think") + " " + str(card.get("question", "")),
		"button": Game.t("sk_button"),
		"accent": UI.CYAN,
		"image": "cards/sk_" + str(card.get("id", "")),
	})
	_queue.append(c)
	_pump.call_deferred()


func _toast(text: String, color: Color, badge_id: String = "") -> void:
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 18, color, 2, 12))
	var h = UI.hbox(12)
	p.add_child(h)
	var icon = BadgeIcon.new()
	icon.color = color
	icon.badge_id = badge_id
	icon.custom_minimum_size = Vector2(40, 40)
	h.add_child(icon)
	var l = UI.label(text, 18, UI.TEXT, true)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	toast_box.add_child(p)
	p.modulate.a = 0.0
	var tw = p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)
