extends Node
# ---------------------------------------------------------------------------
# Game – spoločné údaje hry (autoload). Vo verzii 0.1 len načíta texty
# a zoznam telies z priečinka data/.
# ---------------------------------------------------------------------------

var texts: Dictionary = {}
var bodies: Array = []
var _planets: Dictionary = {}      # id -> podrobný obsah planéty (načíta sa až pri otvorení)


func _ready() -> void:
	texts = _load_json("res://data/texts.json", {})
	bodies = _load_json("res://data/bodies.json", [])


# Podrobný obsah planéty z data/planets/<id>.json (fakty, predstavy, sondy, kvíz).
# Ak súbor ešte neexistuje, vráti prázdny slovník a panel ukáže "Čoskoro".
func planet(id: String) -> Dictionary:
	if not _planets.has(id):
		var path: String = "res://data/planets/%s.json" % id
		_planets[id] = _load_json(path, {}) if FileAccess.file_exists(path) else {}
	return _planets[id]


# Text podľa kľúča; {meno} sa nahradí hodnotou z args.
func t(key: String, args: Dictionary = {}) -> String:
	var s: String = str(texts.get(key, key))
	for k in args:
		s = s.replace("{" + str(k) + "}", str(args[k]))
	return s


func _load_json(path: String, fallback):
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return fallback
	var data = JSON.parse_string(f.get_as_text())
	return fallback if data == null else data
