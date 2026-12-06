extends Node3D
# ---------------------------------------------------------------------------
# SolarSystem – 3D mapa Slnečnej sústavy (verzia 0.1).
# Slnko v strede, planéty ako jednoduché farebné gule na kruhových dráhach,
# hviezdne pozadie a raketa, ktorú hráč riadi myšou. Veľkosti a vzdialenosti
# nie sú v mierke. Údaje o telesách sú v data/bodies.json.
# ---------------------------------------------------------------------------

const Models = preload("res://scripts/models.gd")
const SHIP_SPEED = 13.0            # rýchlosť rakety
const ROCKET_SCALE = 2.4           # veľkosť rakety na mape
const MIN_ZOOM = 0.3
const MAP_LIMIT = 44.0             # ako ďaleko od Slnka sa dá letieť
const OVERVIEW_POS = Vector3(0, 46, 62)
const OVERVIEW_LOOK = Vector3(0, -3, 0)

var cam: Camera3D
var view: String = "title"         # title | map
var map_zoom: float = 1.0          # 1 = celá sústava, 0.3 = priblížené k rakete
var steering: bool = false         # hráč drží tlačidlo myši
var frozen: bool = false           # pri otvorenom paneli planéty sa sústava zastaví
var _near_id: String = ""          # pri ktorom telese raketa stojí
var _near_prev: Vector3 = Vector3.ZERO
var nodes: Dictionary = {}         # id -> {pivot, body, angle}
var rocket: Node3D
var _flame: Node3D
var _ship: Vector3 = Vector3(11.5, 0, 3)
var _ship_vel: Vector3 = Vector3.ZERO
var _cam_pos: Vector3 = OVERVIEW_POS
var _cam_look: Vector3 = OVERVIEW_LOOK
var _look_now: Vector3 = OVERVIEW_LOOK
var _title_angle: float = 0.0


func _ready() -> void:
	_build_environment()
	_build_stars()
	for b in Game.bodies:
		_build_body(b)
	rocket = Node3D.new()
	add_child(rocket)
	var model: Node3D = Models.rocket(Color(0.9, 0.22, 0.27))
	model.rotation_degrees = Vector3(-90, 0, 0)     # špic dopredu (−Z)
	rocket.add_child(model)
	rocket.scale = Vector3.ONE * ROCKET_SCALE
	rocket.position = Vector3(_ship.x, 1.6, _ship.z)
	_flame = model.get_node_or_null("Flame") as Node3D
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 800.0
	add_child(cam)
	cam.position = OVERVIEW_POS
	cam.look_at(OVERVIEW_LOOK, Vector3.UP)
	cam.make_current()


func _build_environment() -> void:
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.024, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.85)
	env.ambient_light_energy = 0.35
	env.glow_enabled = true
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var light = OmniLight3D.new()         # Slnko svieti na všetky strany
	light.omni_range = 160.0
	light.omni_attenuation = 0.05
	light.light_energy = 1.6
	add_child(light)


func _build_stars() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 2024
	var mesh = SphereMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 900
	for i in mm.instance_count:
		var dir = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		if dir.length() < 0.05:
			dir = Vector3.UP
		var s: float = rng.randf_range(0.2, 0.6)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s, s)), dir.normalized() * rng.randf_range(260.0, 380.0)))
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _material(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func _build_body(b: Dictionary) -> void:
	var r: float = float(b.get("radius", 1.0))
	var pivot = Node3D.new()
	add_child(pivot)
	var sphere = SphereMesh.new()
	sphere.radius = r
	sphere.height = r * 2.0
	var mi = MeshInstance3D.new()
	mi.mesh = sphere
	var star: bool = float(b.get("orbit", 0.0)) <= 0.0
	mi.material_override = _material(Color(str(b.get("color", "888888"))), star)
	pivot.add_child(mi)
	if star:
		var halo = MeshInstance3D.new()
		var hm = SphereMesh.new()
		hm.radius = r * 1.25
		hm.height = r * 2.5
		halo.mesh = hm
		var hmat = _material(Color(1.0, 0.7, 0.2, 0.18), true)
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo.material_override = hmat
		pivot.add_child(halo)
	if bool(b.get("ring", false)):
		var tm = TorusMesh.new()
		tm.inner_radius = r * 1.4
		tm.outer_radius = r * 2.1
		var ring = MeshInstance3D.new()
		ring.mesh = tm
		ring.scale = Vector3(1, 0.04, 1)
		ring.rotation_degrees = Vector3(0, 0, 20)
		ring.material_override = _material(Color(0.85, 0.78, 0.6), true)
		pivot.add_child(ring)
	var dist: float = float(b.get("orbit", 0.0))
	if dist > 0.0:
		var line = TorusMesh.new()
		line.inner_radius = dist - 0.035
		line.outer_radius = dist + 0.035
		line.rings = 128
		line.ring_segments = 4
		var lmi = MeshInstance3D.new()
		lmi.mesh = line
		lmi.scale = Vector3(1, 0.2, 1)
		var lmat = _material(Color(0.6, 0.7, 1.0, 0.22), true)
		lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lmi.material_override = lmat
		add_child(lmi)
	nodes[str(b["id"])] = {"pivot": pivot, "body": b, "angle": deg_to_rad(float(b.get("phase", 0.0)))}
	_place(str(b["id"]))


func _place(id: String) -> void:
	var n: Dictionary = nodes[id]
	var dist: float = float(n["body"].get("orbit", 0.0))
	var a: float = float(n["angle"])
	n["pivot"].position = Vector3(cos(a) * dist, 0.0, sin(a) * dist)


func body_pos(id: String) -> Vector3:
	return nodes[id]["pivot"].position


func body_radius(id: String) -> float:
	return float(nodes[id]["body"].get("radius", 1.0))


func screen_pos(world: Vector3) -> Vector2:
	return cam.unproject_position(world)


func on_screen(world: Vector3) -> bool:
	return not cam.is_position_behind(world)


# Pri ktorom telese je raketa práve dosť blízko ("" = pri žiadnom).
func near_body() -> String:
	var best: String = ""
	var best_gap: float = 0.0
	for id in nodes:
		var p: Vector3 = body_pos(id)
		var gap: float = Vector2(p.x - _ship.x, p.z - _ship.z).length() - (body_radius(id) + 2.4)
		if gap < best_gap:
			best_gap = gap
			best = str(id)
	return best


func ship_pos() -> Vector3:
	return rocket.position


func show_title() -> void:
	view = "title"


func show_map() -> void:
	view = "map"
	steering = false


func zoom_map(step: float) -> void:
	map_zoom = clampf(map_zoom + step, MIN_ZOOM, 1.0)


func _mouse_on_plane() -> Vector3:
	var mp: Vector2 = get_viewport().get_mouse_position()
	var origin: Vector3 = cam.project_ray_origin(mp)
	var dir: Vector3 = cam.project_ray_normal(mp)
	if absf(dir.y) < 0.001:
		return _ship
	var t: float = -origin.y / dir.y
	return _ship if t < 0.0 else origin + dir * t


func _process(delta: float) -> void:
	for id in nodes:
		var n: Dictionary = nodes[id]
		var period: float = float(n["body"].get("period", 0.0))
		if period > 0.0 and not frozen:
			n["angle"] = float(n["angle"]) + delta * 0.4 * TAU / period
			_place(id)
		n["pivot"].rotate_y(delta * 0.3)

	if view == "map":
		if not frozen:
			_update_pilot(delta)
		var zt: float = (1.0 - map_zoom) / (1.0 - MIN_ZOOM)
		_cam_look = OVERVIEW_LOOK * map_zoom + Vector3(_ship.x, 0.0, _ship.z) * zt
		_cam_pos = _cam_look + (OVERVIEW_POS - OVERVIEW_LOOK) * map_zoom
	else:
		_title_angle += delta * 0.04
		_cam_pos = Vector3(sin(_title_angle) * 62.0, 40.0, cos(_title_angle) * 62.0)
		_cam_look = OVERVIEW_LOOK
	var k: float = 1.0 - exp(-2.6 * delta)
	cam.position = cam.position.lerp(_cam_pos, k)
	_look_now = _look_now.lerp(_cam_look, k)
	cam.look_at(_look_now, Vector3.UP)


# Kým hráč drží tlačidlo myši, raketa letí za kurzorom.
func _update_pilot(delta: float) -> void:
	# keď raketa stojí pri planéte, planéta ju unáša so sebou po dráhe
	var near: String = near_body()
	if near != _near_id:
		_near_id = near
		if near != "":
			_near_prev = body_pos(near)
	if near != "":
		var now: Vector3 = body_pos(near)
		if not steering:
			_ship += Vector3(now.x - _near_prev.x, 0.0, now.z - _near_prev.z)
		_near_prev = now
	var desired: Vector3 = Vector3.ZERO
	if steering:
		var goal: Vector3 = _mouse_on_plane()
		var to: Vector3 = Vector3(goal.x - _ship.x, 0.0, goal.z - _ship.z)
		if to.length() > 0.5:
			desired = to.normalized() * SHIP_SPEED * clampf(to.length() / 3.0, 0.25, 1.0)
	_ship_vel = _ship_vel.lerp(desired, 1.0 - exp(-4.0 * delta))
	_ship += _ship_vel * delta
	if _ship.length() > MAP_LIMIT:
		_ship = _ship.normalized() * MAP_LIMIT
	rocket.position = rocket.position.lerp(Vector3(_ship.x, 1.6, _ship.z), 1.0 - exp(-12.0 * delta))
	var flying: bool = _ship_vel.length() > 0.6
	if flying:
		rocket.look_at(rocket.position + _ship_vel.normalized(), Vector3.UP)
	if _flame != null:
		_flame.visible = flying
