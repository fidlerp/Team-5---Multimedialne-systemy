extends RefCounted
# ---------------------------------------------------------------------------
# Art – vlastná grafika od grafika/grafičky.
#
# Hra si všetko vie nakresliť sama (kódom). Ak ale v priečinku assets/art/
# nájde obrázok so správnym menom, použije ho namiesto kresby z kódu.
# Grafik teda nemusí programovať: stačí uložiť súbor na správne miesto.
# Zoznam všetkých miest je v súbore GRAFIKA.md.
#
#   Art.texture("planets/mars")   -> assets/art/planets/mars.png (alebo .jpg...)
#   Art.model("rocket")           -> assets/art/models/rocket.glb
# ---------------------------------------------------------------------------

const DIR = "res://assets/art/"
const IMAGE_EXT = [".png", ".jpg", ".jpeg", ".webp", ".svg"]
const MODEL_EXT = [".glb", ".gltf", ".tscn"]


# Cesta k obrázku pre dané miesto, alebo "" ak ho grafik ešte nedodal.
static func find(slot: String) -> String:
	for e in IMAGE_EXT:
		var p: String = DIR + slot + str(e)
		if ResourceLoader.exists(p):
			return p
	return ""


static func texture(slot: String) -> Texture2D:
	var p: String = find(slot)
	if p == "":
		return null
	var t: Texture2D = load(p) as Texture2D
	return t


static func find_model(model_name: String) -> String:
	for e in MODEL_EXT:
		var p: String = DIR + "models/" + model_name + str(e)
		if ResourceLoader.exists(p):
			return p
	return ""


# Vlastný 3D model (napr. z Blenderu), alebo null.
static func model(model_name: String) -> Node3D:
	var p: String = find_model(model_name)
	if p == "":
		return null
	var scene: PackedScene = load(p) as PackedScene
	if scene == null:
		return null
	var n: Node3D = scene.instantiate() as Node3D
	return n
