extends RefCounted
# ---------------------------------------------------------------------------
# Models – most medzi logikou (programátor) a vzhľadom (grafik).
#
# Skripty hry si tu len "objednajú" model: Models.rocket(farba). Ako model
# vyzerá, určuje grafik. Hľadá sa v tomto poradí:
#   1. vlastný model z Blenderu:  assets/art/models/rocket.glb
#   2. scéna upravená v Godote:   visuals/rocket.tscn   <- tu pracuje grafik
#   3. núdzový model z kódu nižšie (len keby scéna chýbala)
#
# Časti, ktorých meno sa začína na "Tint" (napr. TintNose), hra prefarbí na
# farbu rakety, ktorú si vybral hráč. Ostatné farby určuje grafik v scéne.
#
# Pravidlá pre vlastné modely (aby sedeli do hry):
#   raketa     – špic mieri nahor (+Y), výška asi 1,2 jednotky, stred v strede
#   astronaut  – stojí na zemi (nohy v Y = 0), pozerá smerom -Z, výška asi 1,8
#   astro     – stred v strede hlavy, pozerá smerom -Z, veľkosť asi 0,8
# ---------------------------------------------------------------------------

const Art = preload("res://scripts/art.gd")


const SCENE_DIR = "res://visuals/"


# Nájde model od grafika (Blender alebo scéna z priečinka visuals/).
static func _from_artist(model_name: String) -> Node3D:
	var custom: Node3D = Art.model(model_name)
	if custom != null:
		return custom
	var p: String = SCENE_DIR + model_name + ".tscn"
	if not ResourceLoader.exists(p):
		return null
	var scene: PackedScene = load(p) as PackedScene
	if scene == null:
		return null
	var n: Node3D = scene.instantiate() as Node3D
	return n


# Prefarbí všetky časti s menom "Tint..." na danú farbu.
static func tint(root: Node3D, color: Color) -> void:
	for n in root.find_children("Tint*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi == null:
			continue
		var mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.6
		mi.material_override = mat


static func part(mesh: Mesh, color: Color, pos: Vector3, parent: Node3D, unshaded: bool = false) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var m = CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	return m


static func _sphere(radius: float) -> SphereMesh:
	var m = SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	return m


static func _box(size: Vector3) -> BoxMesh:
	var m = BoxMesh.new()
	m.size = size
	return m


# Raketa. Plameň je uzol s menom "Flame" (hra ho zapína pri lete).
static func rocket(color: Color) -> Node3D:
	var custom: Node3D = _from_artist("rocket")
	if custom != null:
		tint(custom, color)
		return custom
	var model = Node3D.new()
	part(_cylinder(0.16, 0.16, 0.8), Color(0.95, 0.96, 1.0), Vector3.ZERO, model)
	part(_cylinder(0.0, 0.16, 0.36), color, Vector3(0, 0.58, 0), model)
	for i in 3:
		var holder = Node3D.new()
		holder.rotation_degrees = Vector3(0, 120.0 * i, 0)
		model.add_child(holder)
		part(_box(Vector3(0.03, 0.3, 0.26)), color, Vector3(0, -0.3, 0.2), holder)
	part(_sphere(0.07), Color(0.3, 0.79, 0.94), Vector3(0.13, 0.15, 0), model, true)
	var flame = part(_cylinder(0.11, 0.0, 0.45), Color(1.0, 0.65, 0.1), Vector3(0, -0.62, 0), model, true)
	flame.name = "Flame"
	flame.visible = false
	return model


# Astronaut(ka) v skafandri – cez tmavé sklo prilby nevidno, kto je vnútri,
# takže si v ňom každý hráč predstaví seba. Nohy "LegL" a "LegR" sa pri
# chôdzi hýbu.
static func astronaut(color: Color) -> Node3D:
	var custom: Node3D = _from_artist("astronaut")
	if custom != null:
		tint(custom, color)
		return custom
	var model = Node3D.new()
	var white = Color(0.94, 0.95, 0.98)
	for side in [-1.0, 1.0]:
		var hip = Node3D.new()
		hip.name = "LegL" if float(side) < 0.0 else "LegR"
		hip.position = Vector3(0.17 * float(side), 0.72, 0)
		model.add_child(hip)
		part(_cylinder(0.13, 0.13, 0.7), white, Vector3(0, -0.35, 0), hip)
		part(_box(Vector3(0.26, 0.12, 0.36)), color, Vector3(0, -0.68, -0.04), hip)
		part(_cylinder(0.09, 0.09, 0.6), white, Vector3(0.42 * float(side), 1.12, 0), model)
		part(_sphere(0.1), color, Vector3(0.42 * float(side), 0.8, 0), model)
	var torso = CapsuleMesh.new()
	torso.radius = 0.32
	torso.height = 0.95
	part(torso, white, Vector3(0, 1.12, 0), model)
	part(_box(Vector3(0.46, 0.6, 0.22)), Color(0.75, 0.78, 0.86), Vector3(0, 1.18, 0.32), model)
	part(_box(Vector3(0.3, 0.12, 0.05)), color, Vector3(0, 1.22, -0.3), model)
	part(_sphere(0.31), white, Vector3(0, 1.74, 0), model)
	part(_sphere(0.23), Color(0.12, 0.14, 0.22), Vector3(0, 1.75, -0.13), model)
	return model


# Astro v 3D – vznáša sa vedľa hráča na povrchu planét.
static func astro() -> Node3D:
	var custom: Node3D = _from_artist("astro")
	if custom != null:
		return custom
	var model = Node3D.new()
	var light = Color(0.86, 0.9, 1.0)
	var dark = Color(0.62, 0.68, 0.86)
	var glow = Color(0.298, 0.788, 0.941)
	part(_box(Vector3(0.62, 0.46, 0.44)), light, Vector3.ZERO, model)
	part(_box(Vector3(0.5, 0.3, 0.04)), Color(0.06, 0.09, 0.2), Vector3(0, 0, -0.22), model)
	part(_sphere(0.055), glow, Vector3(-0.12, 0.03, -0.25), model, true)
	part(_sphere(0.055), glow, Vector3(0.12, 0.03, -0.25), model, true)
	part(_cylinder(0.015, 0.015, 0.18), dark, Vector3(0, 0.32, 0), model)
	part(_sphere(0.05), Color(1.0, 0.82, 0.4), Vector3(0, 0.43, 0), model, true)
	part(_sphere(0.07), dark, Vector3(-0.34, 0, 0), model)
	part(_sphere(0.07), dark, Vector3(0.34, 0, 0), model)
	part(_box(Vector3(0.36, 0.2, 0.28)), dark, Vector3(0, -0.36, 0), model)
	part(_cylinder(0.1, 0.0, 0.16), glow, Vector3(0, -0.56, 0), model, true)
	return model


# Vesmírna sonda (na mape aj pri planéte).
static func probe() -> Node3D:
	var custom: Node3D = _from_artist("probe")
	if custom != null:
		return custom
	var model = Node3D.new()
	part(_box(Vector3(0.14, 0.14, 0.14)), Color(0.9, 0.75, 0.3), Vector3.ZERO, model)
	part(_box(Vector3(0.34, 0.012, 0.13)), Color(0.2, 0.35, 0.85), Vector3(-0.26, 0, 0), model)
	part(_box(Vector3(0.34, 0.012, 0.13)), Color(0.2, 0.35, 0.85), Vector3(0.26, 0, 0), model)
	part(_cylinder(0.1, 0.02, 0.06), Color(0.95, 0.95, 0.95), Vector3(0, 0.1, 0), model)
	return model
