extends Node3D
# ---------------------------------------------------------------------------
# RingFlight – prelet rakety cez prstence planéty (verzia 0.4, úloha R06).
#
# Funguje pre každé teleso s "rings" a "ring_flight": true v bodies.json
# (teraz Saturn, neskôr napr. Urán). Priebeh je pomalý, aby to deti stihli:
#
#   a) approach  raketa sa zboku blíži k prstencom – z diaľky plný pás
#   b) thin      kamera prejde presne do roviny prstencov – zostane tenká čiara
#   c) inside    raketa preletí vrstvou, okolo letia kúsky ľadu a prach
#   d) end       raketa je na druhej strane, kamera ukáže prstence zospodu
#
# Pri každej fáze pošle signál step_reached(fáza), main.gd podľa neho nechá
# hovoriť robota Astro. Na konci pošle finished – až vtedy sa prelet uloží.
# Ukončiť sa dá kedykoľvek (rieši main.gd, táto scéna sa len zmaže).
#
# Kúsky ľadu sú jeden MultiMeshInstance3D (jedno kreslenie), spolu s prachom
# najviac ICE_COUNT + DUST_COUNT = 1500 kúskov – kvôli WebGL.
# Celá scéna leží ďaleko od Slnečnej sústavy (X = 3000), aby sa nevideli.
# ---------------------------------------------------------------------------

signal step_reached(kind)
signal finished

const Models = preload("res://scripts/models.gd")
const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const PLANET_R = 60.0            # polomer planéty v tejto scéne
const ICE_COUNT = 1200           # kúsky ľadu
const DUST_COUNT = 300           # zrnká sivého prachu
const FIELD = 26.0               # polovičná šírka poľa kúskov okolo miesta preletu
const LAYER = 2.4                # hrúbka vrstvy – len o málo viac ako raketa (asi 1,9)
const ROCKET_SCALE = 1.5
const DRIFT = 0.35               # kúsky pomaly obiehajú (posun poľa za sekundu)

var body: Dictionary = {}
var solar
var cam: Camera3D

var _rocket: Node3D
var _field: Node3D
var _cross: Vector3 = Vector3.ZERO     # miesto preletu na prstenci (miestne súradnice)
var _cam_pos: Vector3
var _cam_look: Vector3
var _look_now: Vector3
var _follow: bool = false              # vo fáze c kamera sleduje raketu


func setup(b: Dictionary, solar_ref) -> void:
	body = b
	solar = solar_ref


func _ready() -> void:
	position = Vector3(3000, 0, 0)
	_build_space()
	_build_planet()
	_build_field()
	_build_rocket()
	_start()


# --- stavba scény ----------------------------------------------------------------

func _build_space() -> void:
	var sun_dir: Vector3 = Vector3(-0.45, 0.55, -0.7).normalized()
	var sun = DirectionalLight3D.new()
	add_child(sun)
	sun.basis = Basis.looking_at(-sun_dir, Vector3.UP)
	sun.light_energy = 1.1
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.05
	cam.far = 2500.0
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.75)
	env.ambient_light_energy = 0.35
	cam.environment = env
	add_child(cam)
	var space: MeshInstance3D = Fx.sky(1800.0, 0.8)
	if space != null:
		add_child(space)


func _build_planet() -> void:
	var id: String = str(body.get("id", ""))
	var tilt = Node3D.new()                 # prstence ležia v rovine Y = 0
	add_child(tilt)
	var mesh = SphereMesh.new()
	mesh.radius = PLANET_R
	mesh.height = PLANET_R * 2.0
	mesh.radial_segments = 64
	mesh.rings = 32
	var planet = MeshInstance3D.new()
	planet.mesh = mesh
	var mat = StandardMaterial3D.new()
	mat.roughness = 0.95
	if solar != null:
		mat.albedo_texture = solar.make_texture(body)
	planet.material_override = mat
	planet.scale = Vector3(1.0, float(body.get("flatten", 1.0)), 1.0)
	tilt.add_child(planet)
	var rings: Array = body.get("rings", [])
	tilt.add_child(Fx.rings(PLANET_R, rings, Art.texture("planets/" + id + "_rings")))
	# prelet vedie najhustejším prstencom (najvyššie "alpha"), v jeho strede
	var best: Dictionary = {}
	for s in rings:
		if best.is_empty() or float(s.get("alpha", 0.7)) > float(best.get("alpha", 0.7)):
			best = s
	var mid: float = 0.5 * (float(best.get("inner", 1.4)) + float(best.get("outer", 2.0)))
	_cross = Vector3(mid * PLANET_R, 0.0, 0.0)


# Kúsky ľadu: väčšina malých, pár stredných, výnimočne balvan. Bielo-modrasté,
# nepravidelné. K tomu trocha sivého prachu.
func _build_field() -> void:
	_field = Node3D.new()
	_field.position = _cross
	add_child(_field)
	var rng = RandomNumberGenerator.new()
	rng.seed = 2017
	var ice = MultiMesh.new()
	ice.transform_format = MultiMesh.TRANSFORM_3D
	ice.use_colors = true
	ice.mesh = _lumpy_mesh(1.0, 41)
	ice.instance_count = ICE_COUNT
	for i in ICE_COUNT:
		var roll: float = rng.randf()
		var size: float = rng.randf_range(0.05, 0.2)
		if roll > 0.98:
			size = rng.randf_range(0.9, 1.7)              # balvan
		elif roll > 0.85:
			size = rng.randf_range(0.25, 0.6)
		var p: Vector3 = Vector3.ZERO
		for attempt in 10:
			p = Vector3(rng.randf_range(-FIELD, FIELD), rng.randf_range(-0.5, 0.5) * LAYER, rng.randf_range(-FIELD, FIELD))
			# veľké kusy nie priamo v ceste rakety
			if size < 0.5 or Vector2(p.x, p.z).length() > 4.0:
				break
		var bs: Basis = Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
		bs = bs * Basis.from_scale(Vector3(size, size * rng.randf_range(0.6, 1.0), size * rng.randf_range(0.7, 1.2)))
		ice.set_instance_transform(i, Transform3D(bs, p))
		var w: float = rng.randf_range(0.82, 1.0)
		ice.set_instance_color(i, Color(w * rng.randf_range(0.86, 0.95), w * rng.randf_range(0.92, 0.98), w))
	var imat = StandardMaterial3D.new()
	imat.vertex_color_use_as_albedo = true
	imat.roughness = 0.55
	imat.emission_enabled = true            # ľad trochu svieti, aby bol vidieť aj v tieni
	imat.emission = Color(0.35, 0.42, 0.55)
	imat.emission_energy_multiplier = 0.35
	var imi = MultiMeshInstance3D.new()
	imi.multimesh = ice
	imi.material_override = imat
	_field.add_child(imi)

	var dust = MultiMesh.new()
	dust.transform_format = MultiMesh.TRANSFORM_3D
	var dm = SphereMesh.new()
	dm.radius = 1.0
	dm.height = 2.0
	dm.radial_segments = 4
	dm.rings = 2
	dust.mesh = dm
	dust.instance_count = DUST_COUNT
	for i in DUST_COUNT:
		var s: float = rng.randf_range(0.02, 0.06)
		var p: Vector3 = Vector3(rng.randf_range(-FIELD, FIELD), rng.randf_range(-0.5, 0.5) * LAYER, rng.randf_range(-FIELD, FIELD))
		dust.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s, s)), p))
	var dmat = StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(0.62, 0.62, 0.66, 0.6)
	var dmi = MultiMeshInstance3D.new()
	dmi.multimesh = dust
	dmi.material_override = dmat
	_field.add_child(dmi)


# Hrboľatý kúsok: guľa, ktorej body posunie šum.
func _lumpy_mesh(r: float, seed_value: int) -> Mesh:
	var sm = SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 8
	sm.rings = 5
	var arrays: Array = sm.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var n = FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = 0.9
	for i in verts.size():
		var d: Vector3 = verts[i].normalized()
		verts[i] = d * r * (1.0 + 0.3 * n.get_noise_3dv(d * 2.0))
		normals[i] = d
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var shaped = ArrayMesh.new()
	shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return shaped


func _build_rocket() -> void:
	_rocket = Models.rocket(Game.rocket_color())
	_rocket.scale = Vector3.ONE * ROCKET_SCALE
	add_child(_rocket)
	var flame: Node3D = _rocket.get_node_or_null("Flame") as Node3D
	if flame != null:
		flame.visible = true


# --- priebeh -------------------------------------------------------------------------

func _start() -> void:
	var c: Vector3 = _cross
	_rocket.position = c + Vector3(-6.0, 30.0, -34.0)
	_aim_rocket(c + Vector3(0, 6, 0) - _rocket.position)
	cam.position = c + Vector3(-70.0, 34.0, -30.0)
	_look_now = c + Vector3(0, 8, -12)
	cam.make_current()
	# a) z diaľky: prstence ako široký plný pás
	_view(c + Vector3(-62.0, 28.0, -26.0), c + Vector3(0, 6, -10))
	var tw = create_tween()
	tw.tween_callback(func() -> void: step_reached.emit("approach"))
	tw.tween_property(_rocket, "position", c + Vector3(0, 6, 0), 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# b) kamera do roviny prstencov: ostane tenká čiara
	tw.tween_callback(func() -> void:
		_aim_rocket(Vector3.DOWN)
		_view(c + Vector3(-48.0, 0.0, -6.0), c + Vector3(0, 2, 0))
		step_reached.emit("thin"))
	tw.tween_interval(6.0)
	# c) prelet vrstvou, kamera tesne pri rakete
	tw.tween_callback(func() -> void:
		_follow = true
		_view(c + Vector3(-7.0, 0.4, 5.0), c)
		step_reached.emit("inside"))
	tw.tween_interval(1.5)
	tw.tween_property(_rocket, "position", c + Vector3(0, -6, 0), 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# d) na druhej strane: prstence zospodu
	tw.tween_callback(func() -> void:
		_follow = false
		_view(c + Vector3(-44.0, -22.0, -14.0), c + Vector3(0, -4, 0))
		step_reached.emit("end"))
	tw.tween_property(_rocket, "position", c + Vector3(0, -14, 6), 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: finished.emit())


func _view(pos: Vector3, look: Vector3) -> void:
	_cam_pos = pos
	_cam_look = look


# Raketa letí nosom dopredu (model má nos hore, v smere +Y).
func _aim_rocket(dir: Vector3) -> void:
	if dir.length() < 0.001:
		return
	var up: Vector3 = dir.normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	_rocket.basis = Basis(side, up, side.cross(up).normalized()).scaled(Vector3.ONE * ROCKET_SCALE)


func _process(delta: float) -> void:
	_field.position.z += DRIFT * delta          # za celý prelet asi 10 jednotiek
	if _follow:
		# kamera ide s raketou nadol, ale pomalšie – vidno, ako vrstva prechádza
		_cam_pos = _cross + Vector3(-7.0, 0.4 + (_rocket.position.y - _cross.y) * 0.35, 5.0)
		_cam_look = _rocket.position
	var k: float = 1.0 - exp(-1.6 * delta)
	cam.position = cam.position.lerp(_cam_pos, k)
	_look_now = _look_now.lerp(_cam_look, k)
	if cam.position.distance_to(_look_now) > 0.05:
		cam.look_at(to_global(_look_now), Vector3.UP)
