extends RefCounted
# ---------------------------------------------------------------------------
# Models – 3D modely rakety a robota Astroma. Hra si model "objedná" a jeho
# vzhľad určuje scéna v priečinku visuals/ (tam pracuje grafik):
#   visuals/rocket.tscn  – špic nahor (+Y), plameň je uzol "Flame"
#   visuals/astrom.tscn  – robot Astrom
# Časti s menom "Tint..." hra prefarbí na farbu rakety.
# ---------------------------------------------------------------------------

const SCENE_DIR = "res://visuals/"


static func _scene(model_name: String) -> Node3D:
	var p: String = SCENE_DIR + model_name + ".tscn"
	if not ResourceLoader.exists(p):
		return Node3D.new()
	return (load(p) as PackedScene).instantiate() as Node3D


static func tint(root: Node3D, color: Color) -> void:
	for n in root.find_children("Tint*", "MeshInstance3D", true, false):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.6
		(n as MeshInstance3D).material_override = mat


static func rocket(color: Color) -> Node3D:
	var m: Node3D = _scene("rocket")
	tint(m, color)
	return m


static func astrom() -> Node3D:
	return _scene("astrom")
