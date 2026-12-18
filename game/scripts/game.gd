extends Node
# ---------------------------------------------------------------------------
# Game – globálny "mozog" hry (autoload, dostupný všade ako Game).
# Načíta obsah zo súborov v priečinku data/, pamätá si postup hráča,
# ukladá ho na disk a udeľuje odznaky.
#
# Postup je jeden slovník "done" s kľúčmi:
#   fact:<teleso>:<index>   prečítaný objav
#   probe:<teleso>          nájdená sonda
#   quiz:<teleso>           dokončený kvíz
#   exp:<pokus>             dokončený pokus (daynight, phases, venusphases, orbits, motion, romer)
#   ring:<teleso>           prelet cez prstence (verzia 0.4, teleso s "ring_flight")
#   con:<súhvezdie>         pospájané súhvezdie
#   sk:<karta>              karta Slovenského kútika
#   badge:<odznak>          získaný odznak
#   final                   záverečná misia
#   walk:antipode           prechádzka na opačnú stranu gule
# Okrem toho sa ukladá, pri ktorej otázke hráč prerušil kvíz (quiz_pos)
# a pri ktorej planéte nechal raketu (settings["at"]).
#
# Testy (verzia 0.4): spustenie s voľbou --test-save (napr. za "--") číta
# a ukladá postup do user://test_save.json, skutočné uloženie hráča sa nemení.
# ---------------------------------------------------------------------------

signal changed
signal badge_earned(badge)
signal card_unlocked(card)
signal points_gained(amount, key)
signal rank_changed(rank)

const Art = preload("res://scripts/art.gd")
const SAVE_PATH = "user://maly_astronom_save.json"
const TEST_SAVE_PATH = "user://test_save.json"   # pri voľbe --test-save
# Body za splnené veci podľa začiatku kľúča (fact:mars:0 -> "fact").
const POINTS = {"fact": 50, "probe": 80, "exp": 100, "ring": 100, "quiz": 150, "con": 60, "sample": 20, "walk": 100, "final": 300}
const SAMPLES_PER_BODY = 6          # vzorky hornín na každom povrchu
# Hodnosti: pri akom podiele z najvyššieho možného počtu bodov sa získajú.
# Mená sú v data/texts.json (rank_0 až rank_5).
const RANK_STEPS = [0.0, 0.06, 0.18, 0.38, 0.62, 0.85]
const SFX_NAMES = ["click", "ok", "no", "badge", "card", "launch"]

var bodies: Array = []
var body_by_id: Dictionary = {}
var sk_cards: Array = []
var sk_by_id: Dictionary = {}
var constellations: Array = []
var badges: Array = []
var rockets: Array = []
var texts: Dictionary = {}
var credits: Dictionary = {}
var quiz_pos: Dictionary = {}     # rozrobené kvízy: kľúč kvízu -> číslo otázky (ukladá sa)

var done: Dictionary = {}
var save_path: String = SAVE_PATH  # kam sa ukladá postup (pri testoch TEST_SAVE_PATH)
var settings: Dictionary = {"rocket": "", "sound": true, "fullscreen": false}

var _sfx: Dictionary = {}
var _players: Array = []
var _next_player: int = 0


func _ready() -> void:
	texts = _load_json("res://data/texts.json", {})
	bodies = _load_json("res://data/bodies.json", [])
	sk_cards = _load_json("res://data/slovakia.json", [])
	constellations = _load_json("res://data/constellations.json", [])
	badges = _load_json("res://data/badges.json", [])
	rockets = _load_json("res://data/rockets.json", [])
	credits = _load_json("res://data/credits.json", {})
	for b in bodies:
		body_by_id[str(b["id"])] = b
	for c in sk_cards:
		sk_by_id[str(c["id"])] = c
	if OS.get_cmdline_user_args().has("--test-save") or OS.get_cmdline_args().has("--test-save"):
		save_path = TEST_SAVE_PATH
		print("Game: testovacie uloženie ", ProjectSettings.globalize_path(save_path))
	_load_save()
	if bool(settings.get("fullscreen", false)):
		apply_window()
	_setup_audio()
	# každé tlačidlo v hre pri stlačení cvakne
	get_tree().node_added.connect(_on_node_added)


# --- texty -----------------------------------------------------------------

# Vráti text podľa kľúča z data/texts.json. Zástupky {takto} nahradí hodnotami.
func t(key: String, args: Dictionary = {}) -> String:
	var s: String = str(texts.get(key, key))
	if args.is_empty():
		return s
	return s.format(args)


# --- postup ----------------------------------------------------------------

func has(key: String) -> bool:
	return done.has(key)


# Zapíše splnenú vec. Vráti true, ak bola nová.
func mark(key: String) -> bool:
	if done.has(key):
		return false
	var rank_before: int = rank_index()
	done[key] = true
	_check_badges()
	save()
	changed.emit()
	var pts: int = points_for(key)
	if pts > 0:
		points_gained.emit(pts, key)
	if rank_index() > rank_before:
		rank_changed.emit(rank_index())
	return true


# --- body a hodnosti -------------------------------------------------------

func points_for(key: String) -> int:
	return int(POINTS.get(key.get_slice(":", 0), 0))


func score() -> int:
	var total: int = 0
	for k in done:
		total += points_for(str(k))
	return total


# Najvyšší možný počet bodov (všetko v hre splnené).
func max_score() -> int:
	var total: int = int(POINTS["walk"]) + int(POINTS["final"]) + constellations.size() * int(POINTS["con"])
	for b in bodies:
		for k in body_keys(str(b["id"])):
			total += points_for(str(k))
		if b.has("surface"):
			total += SAMPLES_PER_BODY * int(POINTS["sample"])
	return total


func _rank_at(i: int) -> int:
	return int(round(float(RANK_STEPS[i]) * float(max_score()) / 10.0)) * 10


func rank_index() -> int:
	var s: int = score()
	var idx: int = 0
	for i in RANK_STEPS.size():
		if s >= _rank_at(i):
			idx = i
	return idx


func rank_name(i: int) -> String:
	return t("rank_%d" % clampi(i, 0, RANK_STEPS.size() - 1))


# Koľko bodov treba na ďalšiu hodnosť (alebo súčasný počet, ak je už najvyššia).
func rank_next_at() -> int:
	var i: int = rank_index()
	if i >= RANK_STEPS.size() - 1:
		return score()
	return _rank_at(i + 1)


# Postup k ďalšej hodnosti, 0 až 1.
func rank_progress() -> float:
	var i: int = rank_index()
	if i >= RANK_STEPS.size() - 1:
		return 1.0
	var lo: float = float(_rank_at(i))
	var hi: float = float(_rank_at(i + 1))
	return clampf((float(score()) - lo) / maxf(hi - lo, 1.0), 0.0, 1.0)


func count_prefix(prefix: String) -> int:
	var n: int = 0
	for k in done:
		if str(k).begins_with(prefix):
			n += 1
	return n


# Všetky kľúče, ktoré treba splniť, aby bolo teleso "preskúmané".
func body_keys(id: String) -> Array:
	var keys: Array = []
	if not body_by_id.has(id):
		return keys
	var b: Dictionary = body_by_id[id]
	var facts: Array = b.get("facts", [])
	for i in facts.size():
		keys.append("fact:%s:%d" % [id, i])
	if b.has("probe"):
		keys.append("probe:" + id)
	var missions: Array = b.get("missions", [])
	for m in missions:
		keys.append("exp:" + str(m))
	if has_ring_flight(id):
		keys.append("ring:" + id)
	var quiz: Array = b.get("quiz", [])
	if not quiz.is_empty():
		keys.append("quiz:" + id)
	return keys


# Dá sa pri telese preletieť prstencami? (verzia 0.4: "ring_flight": true a "rings")
func has_ring_flight(id: String) -> bool:
	if not body_by_id.has(id):
		return false
	var b: Dictionary = body_by_id[id]
	return bool(b.get("ring_flight", false)) and not (b.get("rings", []) as Array).is_empty()


func body_done_count(id: String) -> int:
	var n: int = 0
	for k in body_keys(id):
		if done.has(k):
			n += 1
	return n


func body_total(id: String) -> int:
	return body_keys(id).size()


func body_complete(id: String) -> bool:
	return body_done_count(id) >= body_total(id)


func facts_done(id: String) -> bool:
	if not body_by_id.has(id):
		return false
	var facts: Array = body_by_id[id].get("facts", [])
	for i in facts.size():
		if not done.has("fact:%s:%d" % [id, i]):
			return false
	return true


func bodies_complete() -> int:
	var n: int = 0
	for b in bodies:
		if body_complete(str(b["id"])):
			n += 1
	return n


func all_bodies_complete() -> bool:
	return bodies_complete() >= bodies.size()


func final_unlocked() -> bool:
	return all_bodies_complete()


func unlock_sk(id: String) -> void:
	if not sk_by_id.has(id):
		return
	if mark("sk:" + id):
		card_unlocked.emit(sk_by_id[id])


func rocket_name() -> String:
	var id: String = str(settings.get("rocket", ""))
	for r in rockets:
		if str(r["id"]) == id:
			return str(r["name"])
	return ""


func rocket_color() -> Color:
	var id: String = str(settings.get("rocket", ""))
	for r in rockets:
		if str(r["id"]) == id:
			return Color(str(r.get("color", "e63946")))
	return Color("e63946")


func _check_badges() -> void:
	for b in badges:
		var key: String = "badge:" + str(b["id"])
		if done.has(key):
			continue
		if _rule_ok(b.get("rule", {})):
			done[key] = true
			badge_earned.emit(b)


func _rule_ok(rule: Dictionary) -> bool:
	var type: String = str(rule.get("type", ""))
	if type == "body":
		return body_complete(str(rule.get("id", "")))
	if type == "key":
		return done.has(str(rule.get("key", "")))
	if type == "count":
		return count_prefix(str(rule.get("prefix", "?"))) >= int(rule.get("n", 1))
	return false


# --- vlastná grafika ---------------------------------------------------------

# Zoznam všetkých miest, kam môže grafik dodať vlastný obrázok alebo model.
# Každá položka: {"slot": cesta bez prípony, "label": popis, "done": bool}
func art_slots() -> Array:
	var out: Array = []
	out.append(_slot("ui/logo", "Logo hry na úvodnej obrazovke"))
	out.append(_slot("ui/astro", "Robot Astro (portrét)"))
	for b in bodies:
		var id: String = str(b["id"])
		var title: String = str(b["name"])
		out.append(_slot("planets/" + id, "Textúra: " + title))
		if b.has("surface"):
			out.append(_slot("surfaces/" + id, "Pôda: " + str(b["surface"].get("name", title))))
		if b.has("probe"):
			out.append(_slot("cards/probe_" + id, "Ilustrácia sondy: " + str(b["probe"].get("name", ""))))
		var facts: Array = b.get("facts", [])
		for i in facts.size():
			out.append(_slot("cards/fact_%s_%d" % [id, i + 1], "Ilustrácia objavu: " + str(facts[i].get("title", ""))))
	for c in sk_cards:
		out.append(_slot("cards/sk_" + str(c["id"]), "Slovenský kútik: " + str(c.get("title", ""))))
	for b in badges:
		out.append(_slot("badges/" + str(b["id"]), "Odznak: " + str(b.get("name", ""))))
	for r in rockets:
		out.append(_slot("rockets/" + str(r["id"]), "Obrázok rakety " + str(r.get("name", ""))))
	for m in [["rocket", "3D model rakety"], ["astronaut", "3D model astronauta"], ["astro", "3D model Astra"]]:
		out.append({"slot": "models/" + str(m[0]), "label": str(m[1]), "done": Art.find_model(str(m[0])) != ""})
	return out


func _slot(slot: String, label: String) -> Dictionary:
	return {"slot": slot, "label": label, "done": Art.find(slot) != ""}


# --- okno hry ----------------------------------------------------------------

# Prepne hru na celú obrazovku alebo späť do okna podľa nastavenia.
func apply_window() -> void:
	var full: bool = bool(settings.get("fullscreen", false))
	var is_full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full and not is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not full and is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)


# Kláves F11 prepína celú obrazovku kdekoľvek v hre.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F11:
		settings["fullscreen"] = not bool(settings.get("fullscreen", false))
		save()
		apply_window()


# --- ukladanie -------------------------------------------------------------

func save() -> void:
	var f = FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"done": done, "settings": settings, "quiz_pos": quiz_pos}))
	f.close()


func reset_progress() -> void:
	done = {}
	quiz_pos = {}
	settings["at"] = "earth"
	settings["rocket"] = ""
	save()
	changed.emit()


func _load_save() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var data = _load_json(save_path, {})
	if typeof(data) != TYPE_DICTIONARY:
		return
	var d = data.get("done", {})
	if typeof(d) == TYPE_DICTIONARY:
		done = d
	var q = data.get("quiz_pos", {})
	if typeof(q) == TYPE_DICTIONARY:
		quiz_pos = q
	var s = data.get("settings", {})
	if typeof(s) == TYPE_DICTIONARY:
		for k in s:
			settings[k] = s[k]


func _load_json(path: String, fallback):
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Neviem otvoriť súbor: " + path)
		return fallback
	var text: String = f.get_as_text()
	f.close()
	var json = JSON.new()
	var err = json.parse(text)
	if err != OK:
		push_error("Chyba v súbore %s na riadku %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return fallback
	return json.data


# --- zvuk ------------------------------------------------------------------

func _setup_audio() -> void:
	for n in SFX_NAMES:
		var path: String = "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			_sfx[n] = load(path)
	for i in 4:
		var p = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func _on_node_added(node: Node) -> void:
	var btn: BaseButton = node as BaseButton
	if btn != null:
		btn.pressed.connect(sfx.bind("click"))


# Prečo (ne)počuť zvuk: "ok", "off" (vypnutý v Nastaveniach), "muted" (stlmený
# mimo hry, napr. ikonou reproduktora v editore Godot) alebo "no_files"
# (zvukové súbory sa nenačítali – pomôže Project > Reload Current Project).
func sound_status() -> String:
	if not bool(settings.get("sound", true)):
		return "off"
	if _sfx.is_empty():
		return "no_files"
	if AudioServer.is_bus_mute(0) or AudioServer.get_bus_volume_db(0) < -50.0:
		return "muted"
	return "ok"


func sfx(sound: String) -> void:
	if not bool(settings.get("sound", true)):
		return
	if not _sfx.has(sound) or _players.is_empty():
		return
	var p = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _sfx[sound]
	p.volume_db = -6.0
	p.play()
