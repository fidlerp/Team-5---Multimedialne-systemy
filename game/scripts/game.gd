extends Node
# ---------------------------------------------------------------------------
# Game – spoločné údaje hry (autoload). Vo verzii 0.1 len načíta texty
# a zoznam telies z priečinka data/.
# ---------------------------------------------------------------------------

var texts: Dictionary = {}
var bodies: Array = []


func _ready() -> void:
	texts = _load_json("res://data/texts.json", {})
	bodies = _load_json("res://data/bodies.json", [])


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
