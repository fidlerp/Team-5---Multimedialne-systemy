extends Node3D
# ---------------------------------------------------------------------------
# SolarSystem – 3D model Slnečnej sústavy.
# Všetko (Slnko, planéty, prstence, mesiace, raketa, sonda, hviezdy, kamera)
# sa vytvára kódom podľa súboru data/bodies.json. Netreba žiadne 3D modely.
#
# Veľkosti a vzdialenosti NIE SÚ v skutočnej mierke – inak by planéty nebolo
# vidno. Dajú sa meniť v bodies.json (radius, orbit, period, tilt, rings...).
# ---------------------------------------------------------------------------

signal arrived(id)
signal near_changed(kind, id)     # raketa priletela k planéte/sonde ("" = odletela)

const Models = preload("res://scripts/models.gd")
const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const SHIP_SPEED = 13.0            # rýchlosť rakety na mape
const MAP_ROCKET_SCALE = 2.4       # veľkosť rakety na mape (pri planéte sa zmenší)
const MIN_ZOOM = 0.3
const MAP_LIMIT = 44.0             # ako ďaleko od Slnka sa dá letieť
const OVERVIEW_POS = Vector3(0, 46, 62)
const OVERVIEW_LOOK = Vector3(0, -3, 0)

var cam: Camera3D
var nodes: Dictionary = {}          # id -> {body, pivot, tilt, spin, angle, moons}
var view: String = "title"          # title | overview | focus | daynight
var focus_id: String = ""
var orbit_speed: float = 1.0
var manual_spin: bool = false
var rocket: Node3D
var rocket_at: String = "earth"
var probe: Node3D
var pin: MeshInstance3D

# --- riadenie rakety na mape (ako navigačná mapa v Mass Effect) ---
var map_zoom: float = 1.0           # 1 = celá sústava, 0.3 = najväčšie priblíženie k rakete
var steering: bool = false          # hráč drží tlačidlo myši na mape
var autopilot: Dictionary = {}      # {"kind": "body"/"probe", "id": ...} po kliknutí na meno
var map_probes: Dictionary = {}     # id telesa -> model sondy na mape
var near_kind: String = ""          # pri čom raketa práve je: "body", "probe" alebo ""
var near_id: String = ""
var _ship: Vector3 = Vector3.ZERO   # poloha rakety na mape
var _ship_vel: Vector3 = Vector3.ZERO
var _near_prev: Vector3 = Vector3.ZERO

var _flame: Node3D
var _flying: bool = false
var _fly_from: Vector3 = Vector3.ZERO
var _fly_to: Vector3 = Vector3.ZERO
var _cam_pos: Vector3 = OVERVIEW_POS
var _cam_look: Vector3 = OVERVIEW_LOOK
var _look_now: Vector3 = OVERVIEW_LOOK
var _clock: float = 0.0
var _title_angle: float = 0.0
var _belt: Node3D                   # pás asteroidov medzi Marsom a Jupiterom
var _trail: CPUParticles3D          # iskry za letiacou raketou
var _comet: Node3D                  # kométa na veľmi natiahnutej elipse
var _comet_tail: Node3D
var _comet_angle: float = 0.0

# Kométa na mape (požiadavka ŠPÚ: kométy, eliptické dráhy). Veľká poloos,
# výstrednosť, smer perihélia (stupne) a čas obehu v sekundách hry.
const COMET_A = 27.0
const COMET_E = 0.76
const COMET_PERI = 215.0
const COMET_PERIOD = 150.0


func _ready() -> void:
	_build_environment()
	_build_stars()
	for b in Game.bodies:
		_build_body(b)
	_build_belt()
	_build_comet()
	_build_rocket()
	_build_trail()
	_build_probe()
	_build_pin()
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.05
	cam.far = 800.0
	add_child(cam)
	cam.position = OVERVIEW_POS
	cam.look_at(OVERVIEW_LOOK, Vector3.UP)
	cam.make_current()


# --- stavba scény ------------------------------------------------------------

func _build_environment() -> void:
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.024, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.85)
	env.ambient_light_energy = 0.32
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# hviezdne pozadie s Mliečnou cestou (assets/art/ui/space.png)
	var sky: MeshInstance3D = Fx.sky(520.0, 0.85)
	if sky != null:
		sky.rotation_degrees = Vector3(18, 40, 0)
		add_child(sky)
	# Slnko svieti na všetky strany
	var light = OmniLight3D.new()
	light.omni_range = 160.0
	light.omni_attenuation = 0.05
	light.light_energy = 1.6
	light.light_color = Color(1.0, 0.97, 0.9)
	add_child(light)


func _build_stars() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 2024
	var mesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.95, 0.97, 1.0)
	mesh.material = mat
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 900
	for i in mm.instance_count:
		var dir = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		if dir.length() < 0.05:
			dir = Vector3.UP
		dir = dir.normalized()
		var s = rng.randf_range(0.18, 0.6)
		var bs = Basis().scaled(Vector3(s, s, s))
		mm.set_instance_transform(i, Transform3D(bs, dir * rng.randf_range(260.0, 380.0)))
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _build_body(b: Dictionary) -> void:
	var id: String = str(b["id"])
	var r: float = float(b.get("radius", 1.0))
	var pivot = Node3D.new()
	add_child(pivot)
	var tilt = Node3D.new()
	tilt.rotation_degrees = Vector3(0, 0, float(b.get("tilt", 0.0)))
	pivot.add_child(tilt)

	var mesh = SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 64
	mesh.rings = 32
	var spin = MeshInstance3D.new()
	spin.mesh = mesh
	var mat = StandardMaterial3D.new()
	mat.roughness = 0.95
	var tex = make_texture(b)
	if tex != null:
		mat.albedo_texture = tex
	if bool(b.get("star", false)):
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# žiara okolo hviezdy
		var halo = MeshInstance3D.new()
		var hm = SphereMesh.new()
		hm.radius = r * 1.22
		hm.height = r * 2.44
		halo.mesh = hm
		var hmat = StandardMaterial3D.new()
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.albedo_color = Color(1.0, 0.7, 0.2, 0.16)
		halo.material_override = hmat
		pivot.add_child(halo)
		pivot.add_child(Fx.glow(r * 5.5, Color(1.0, 0.78, 0.35)))
	spin.material_override = mat
	# planéty sú rotáciou mierne sploštené (najviac Saturn) – "flatten" v bodies.json
	spin.scale = Vector3(1.0, float(b.get("flatten", 1.0)), 1.0)
	tilt.add_child(spin)

	# oblaky (ak je k planéte obrázok <id>_clouds) a žiara atmosféry
	var cloud_tex: Texture2D = Art.texture("planets/" + id + "_clouds")
	if cloud_tex != null:
		spin.add_child(Fx.clouds(r, cloud_tex))
	if b.has("atmosphere"):
		var atmo: MeshInstance3D = Fx.atmosphere(r, Color(str(b["atmosphere"])), float(b.get("atmosphere_strength", 1.0)))
		atmo.scale = spin.scale
		tilt.add_child(atmo)

	# prstence (Saturn, Urán) – plochý disk s textúrou v rovine rovníka
	var rings: Array = b.get("rings", [])
	if not rings.is_empty():
		tilt.add_child(Fx.rings(r, rings, Art.texture("planets/" + id + "_rings")))

	# mesiace
	var moons: Array = []
	var moon_specs: Array = b.get("moons", [])
	for i in moon_specs.size():
		var ms = moon_specs[i]
		var mm = SphereMesh.new()
		var mr: float = float(ms.get("radius", 0.1))
		mm.radius = mr
		mm.height = mr * 2.0
		mm.radial_segments = 24
		mm.rings = 12
		var mi = MeshInstance3D.new()
		mi.mesh = mm
		var mmat = StandardMaterial3D.new()
		mmat.albedo_color = Color(str(ms.get("color", "bbbbbb")))
		mmat.roughness = 1.0
		# vlastná textúra mesiaca: "texture": "moon" -> assets/art/planets/moon.png
		if ms.has("texture"):
			var mtex: Texture2D = Art.texture("planets/" + str(ms["texture"]))
			if mtex != null:
				mmat.albedo_texture = mtex
				mmat.albedo_color = Color(1, 1, 1)
				mm.radial_segments = 48
				mm.rings = 24
		mi.material_override = mmat
		pivot.add_child(mi)
		moons.append({"node": mi, "dist": float(ms.get("dist", 2.0)), "period": float(ms.get("period", 8.0)), "phase": float(i) * 1.7})

	var dist: float = float(b.get("orbit", 0.0))
	if dist > 0.0:
		_build_orbit_line(dist, float(b.get("ecc", 0.0)), float(b.get("peri", 0.0)), Color(0.6, 0.7, 1.0, 0.22))
	nodes[id] = {
		"body": b, "pivot": pivot, "tilt": tilt, "spin": spin,
		"angle": deg_to_rad(float(b.get("phase", 0.0))), "moons": moons
	}
	_place(id)


# Pás asteroidov: stovky malých balvanov medzi dráhou Marsu a Jupitera.
func _build_belt() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 404
	var mesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 5
	mesh.rings = 3
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.56, 0.5)
	mat.roughness = 1.0
	mesh.material = mat
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 520
	for i in mm.instance_count:
		var a: float = rng.randf_range(0.0, TAU)
		var d: float = rng.randf_range(16.0, 17.0)
		var s: float = rng.randf_range(0.035, 0.12)
		var bs: Basis = Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0.0)) * Basis.from_scale(Vector3(s, s * rng.randf_range(0.5, 1.0), s * rng.randf_range(0.6, 1.0)))
		mm.set_instance_transform(i, Transform3D(bs, Vector3(cos(a) * d, rng.randf_range(-0.22, 0.22), sin(a) * d)))
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	_belt = mmi
	add_child(mmi)


# Iskry, ktoré za sebou necháva letiaca raketa.
func _build_trail() -> void:
	_trail = CPUParticles3D.new()
	var puff = SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 6
	puff.rings = 3
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	puff.material = mat
	_trail.mesh = puff
	_trail.amount = 48
	_trail.lifetime = 0.9
	_trail.local_coords = false
	_trail.direction = Vector3.ZERO
	_trail.spread = 180.0
	_trail.gravity = Vector3.ZERO
	_trail.initial_velocity_min = 0.1
	_trail.initial_velocity_max = 0.5
	_trail.scale_amount_min = 0.25
	_trail.scale_amount_max = 0.5
	var ramp = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.9, 0.5, 0.9), Color(1.0, 0.5, 0.15, 0.5), Color(1.0, 0.3, 0.1, 0.0)])
	_trail.color_ramp = ramp
	_trail.emitting = false
	add_child(_trail)


# Obežná dráha ako tenký pás v tvare elipsy so Slnkom v ohnisku.
# Výstrednosť "ecc" a smer perihélia "peri" sú v data/bodies.json
# (skutočné hodnoty – dráhy planét sú elipsy, len málo natiahnuté).
func _build_orbit_line(dist: float, ecc: float, peri: float, color: Color) -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 256
	var w: float = 0.035
	for i in n:
		var t0: float = TAU * float(i) / float(n)
		var t1: float = TAU * float(i + 1) / float(n)
		var p0: Vector3 = orbit_point(dist, ecc, peri, t0)
		var p1: Vector3 = orbit_point(dist, ecc, peri, t1)
		var o0: Vector3 = p0.normalized() * w
		var o1: Vector3 = p1.normalized() * w
		for v in [p0 - o0, p0 + o0, p1 + o1, p0 - o0, p1 + o1, p1 - o1]:
			st.add_vertex(v)
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	mi.material_override = mat
	add_child(mi)


# Bod na elipse so Slnkom v ohnisku: a = veľká poloos, e = výstrednosť,
# peri = smer perihélia v stupňoch, angle = uhol od Slnka (pravá anomália + peri).
func orbit_point(a: float, e: float, peri: float, angle: float) -> Vector3:
	var r: float = a * (1.0 - e * e) / (1.0 + e * cos(angle - deg_to_rad(peri)))
	return Vector3(cos(angle) * r, 0.0, sin(angle) * r)


# O koľko rýchlejšie sa teleso posúva pri danom uhle (2. Keplerov zákon).
func kepler_rate(e: float, peri: float, angle: float) -> float:
	var k: float = 1.0 + e * cos(angle - deg_to_rad(peri))
	return k * k / pow(1.0 - e * e, 1.5)


func _build_comet() -> void:
	_build_orbit_line(COMET_A, COMET_E, COMET_PERI, Color(0.55, 0.85, 1.0, 0.16))
	_comet = Node3D.new()
	add_child(_comet)
	var head = SphereMesh.new()
	head.radius = 0.22
	head.height = 0.44
	Models.part(head, Color(0.92, 0.97, 1.0), Vector3.ZERO, _comet, true)
	_comet.add_child(Fx.glow(2.6, Color(0.55, 0.85, 1.0)))
	_comet_tail = Node3D.new()
	_comet.add_child(_comet_tail)
	# chvost: dva priehľadné kužele, ktoré vždy mieria od Slnka
	for spec in [[0.55, 0.25, Color(0.55, 0.85, 1.0, 0.28)], [0.25, 0.0, Color(0.9, 0.97, 1.0, 0.45)]]:
		var cone = CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = float(spec[0])
		cone.height = 1.0
		cone.radial_segments = 16
		var mi = MeshInstance3D.new()
		mi.mesh = cone
		var mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = spec[2]
		mi.material_override = mat
		mi.rotation_degrees = Vector3(180, 0, 0)       # širší koniec ďalej od hlavy
		mi.position = Vector3(0, 0.5, 0)
		_comet_tail.add_child(mi)
	var label = Label3D.new()
	label.text = Game.t("comet_label")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 64
	label.outline_size = 12
	label.pixel_size = 0.035
	label.modulate = Color(0.75, 0.92, 1.0)
	label.position = Vector3(0, 1.1, 0)
	_comet.add_child(label)
	_comet_angle = deg_to_rad(COMET_PERI + 150.0)
	_place_comet()


func _place_comet() -> void:
	var p: Vector3 = orbit_point(COMET_A, COMET_E, COMET_PERI, _comet_angle)
	_comet.position = p + Vector3(0, 0.3, 0)
	var away: Vector3 = p.normalized()
	var length: float = clampf(60.0 / maxf(p.length(), 1.0), 0.6, 9.0)   # pri Slnku najdlhší
	var side: Vector3 = away.cross(Vector3.UP).normalized()
	_comet_tail.basis = Basis(side, away, side.cross(away)).scaled(Vector3(1.0 + length * 0.12, length, 1.0 + length * 0.12))


# Textúra telesa: najprv skúsi vlastný obrázok od grafika
# (assets/art/planets/<id>.png), inak ju vygeneruje.
func make_texture(b: Dictionary) -> Texture2D:
	var custom: Texture2D = Art.texture("planets/" + str(b.get("id", "")))
	if custom != null:
		return custom
	return _make_texture(b.get("texture", {}))


# Textúry planét sa generujú – netreba žiadne obrázky.
#   "noise"  – škvrnitý povrch (kamenné planéty, Slnko)
#   "bands"  – vodorovné pásy (plynné a ľadové obry)
#   "image"  – vlastný obrázok (mapa Zeme)
func _make_texture(spec: Dictionary) -> Texture2D:
	var type: String = str(spec.get("type", "noise"))
	if type == "image":
		var path: String = str(spec.get("path", ""))
		if ResourceLoader.exists(path):
			var image_tex: Texture2D = load(path)
			return image_tex
		return null
	var cols: Array = spec.get("colors", ["888888", "bbbbbb"])
	var offsets = PackedFloat32Array()
	var colors = PackedColorArray()
	for i in cols.size():
		offsets.append(float(i) / float(maxi(1, cols.size() - 1)))
		colors.append(Color(str(cols[i])))
	var grad = Gradient.new()
	grad.offsets = offsets
	grad.colors = colors
	if type == "bands":
		var gt = GradientTexture2D.new()
		gt.gradient = grad
		gt.width = 16
		gt.height = 256
		gt.fill_from = Vector2(0.5, 0.0)
		gt.fill_to = Vector2(0.5, 1.0)
		return gt
	var noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = int(spec.get("seed", 1))
	noise.frequency = float(spec.get("freq", 0.012))
	noise.fractal_octaves = 4
	var nt = NoiseTexture2D.new()
	nt.width = 512
	nt.height = 256
	nt.seamless = true
	nt.noise = noise
	nt.color_ramp = grad
	return nt


func _part(mesh: Mesh, color: Color, pos: Vector3, parent: Node3D, unshaded: bool = false) -> MeshInstance3D:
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


func _build_rocket() -> void:
	rocket = Node3D.new()
	add_child(rocket)
	rocket.rotation_degrees = Vector3(90, 0, 0)
	rocket.scale = Vector3.ONE * MAP_ROCKET_SCALE
	set_rocket_color(Game.rocket_color())


# Postaví raketu nanovo vo farbe, ktorú si hráč vybral (model je v models.gd).
# Model má špic nahor (+Y); otočíme ho tak, aby mieril dopredu (-Z) a
# fungovalo rocket.look_at(cieľ).
func set_rocket_color(c: Color) -> void:
	for ch in rocket.get_children():
		rocket.remove_child(ch)
		ch.queue_free()
	var model: Node3D = Models.rocket(c)
	model.rotation_degrees = Vector3(-90, 0, 0)
	rocket.add_child(model)
	_flame = model.get_node_or_null("Flame") as Node3D
	_show_flame(_flying)


func _show_flame(on: bool) -> void:
	if _flame != null and is_instance_valid(_flame):
		_flame.visible = on


func _build_probe() -> void:
	# sonda, ktorá krúži okolo planéty v pohľade zblízka
	probe = Models.probe()
	add_child(probe)
	probe.visible = false
	# sondy voľne letiace na mape – dá sa k nim doletieť raketou
	for b in Game.bodies:
		if not b.has("probe"):
			continue
		var node: Node3D = Models.probe()
		node.scale = Vector3.ONE * 1.8
		add_child(node)
		map_probes[str(b["id"])] = node


# Špendlík na mape Zeme (Slovensko) – používa ho pokus Deň a noc.
func _build_pin() -> void:
	pin = MeshInstance3D.new()
	if not nodes.has("earth"):
		add_child(pin)
		pin.visible = false
		return
	var n = nodes["earth"]
	var b: Dictionary = n["body"]
	var r: float = float(b.get("radius", 1.0))
	var spec: Dictionary = b.get("pin", {"lat": 48.7, "lon": 19.7})
	var sm = SphereMesh.new()
	sm.radius = r * 0.05
	sm.height = r * 0.1
	pin.mesh = sm
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.25, 0.3)
	pin.material_override = mat
	pin.position = _latlon_to_local(float(spec.get("lat", 48.7)), float(spec.get("lon", 19.7))) * r * 1.01
	n["spin"].add_child(pin)
	pin.visible = false


# Prevod zemepisnej šírky a dĺžky na bod na guli (sedí s mapou earth.png,
# ktorá má naľavo 180° z. d. a napravo 180° v. d.).
func _latlon_to_local(lat: float, lon: float) -> Vector3:
	var u: float = (lon + 180.0) / 360.0
	var la: float = deg_to_rad(lat)
	return Vector3(sin(u * TAU) * cos(la), sin(la), cos(u * TAU) * cos(la))


# --- pohyb -------------------------------------------------------------------

func _place(id: String) -> void:
	var n = nodes[id]
	var dist: float = float(n["body"].get("orbit", 0.0))
	var a: float = float(n["angle"])
	n["pivot"].position = orbit_point(dist, float(n["body"].get("ecc", 0.0)), float(n["body"].get("peri", 0.0)), a)


func _process(delta: float) -> void:
	_clock += delta
	for id in nodes:
		var n = nodes[id]
		var b = n["body"]
		var period: float = float(b.get("period", 0.0))
		if period > 0.0 and orbit_speed > 0.0:
			var ecc: float = float(b.get("ecc", 0.0))
			var rate: float = kepler_rate(ecc, float(b.get("peri", 0.0)), float(n["angle"]))
			n["angle"] = float(n["angle"]) + delta * orbit_speed * TAU / period * rate
			_place(id)
		if not (manual_spin and id == "earth"):
			n["spin"].rotate_y(delta * float(b.get("spin", 0.3)))
		for m in n["moons"]:
			var ma: float = _clock * TAU / float(m["period"]) + float(m["phase"])
			m["node"].position = Vector3(cos(ma), 0.12 * sin(ma * 0.7), sin(ma)) * float(m["dist"])

	var on_map: bool = view == "overview" or view == "title"
	_belt.rotate_y(delta * 0.012 * orbit_speed)
	_comet_angle += delta * maxf(orbit_speed, 0.4) * TAU / COMET_PERIOD * kepler_rate(COMET_E, COMET_PERI, _comet_angle)
	_place_comet()
	_trail.position = rocket.position
	_trail.emitting = _flying or (view == "overview" and _ship_vel.length() > 2.0)
	var probe_index: int = 0
	for pid in map_probes:
		var pn: Node3D = map_probes[pid]
		pn.visible = on_map
		var pang: float = _clock * 0.22 + float(probe_index) * 1.3
		pn.position = body_pos(pid) + Vector3(cos(pang), 0.0, sin(pang)) * (body_radius(pid) + 2.6) + Vector3(0, 0.5, 0)
		pn.rotate_y(delta * 0.6)
		probe_index += 1

	if not _flying:
		if view == "overview":
			_update_pilot(delta)
		elif nodes.has(rocket_at):
			if view == "focus" or view == "daynight":
				rocket.position = _park_focus(rocket_at)
			else:
				rocket.position = _park_overview(rocket_at)

	if probe.visible and nodes.has(focus_id):
		var pr: float = body_radius(focus_id)
		var pa: float = _clock * 0.45
		probe.position = body_pos(focus_id) + Vector3(cos(pa), 0.35 * sin(pa + 1.0), sin(pa)) * pr * 1.6
		probe.rotate_y(delta * 0.8)

	if view == "overview":
		# priblíženie mapy: čím bližšie, tým viac kamera sleduje raketu
		var zt: float = (1.0 - map_zoom) / (1.0 - MIN_ZOOM)
		var center: Vector3 = Vector3(_ship.x, 0.0, _ship.z) * zt
		_cam_look = OVERVIEW_LOOK * map_zoom + center
		_cam_pos = _cam_look + (OVERVIEW_POS - OVERVIEW_LOOK) * map_zoom

	if view == "title":
		_title_angle += delta * 0.04
		_cam_pos = Vector3(sin(_title_angle) * 62.0, 40.0, cos(_title_angle) * 62.0)
		_cam_look = OVERVIEW_LOOK

	var k: float = 1.0 - exp(-2.6 * delta)
	cam.position = cam.position.lerp(_cam_pos, k)
	_look_now = _look_now.lerp(_cam_look, k)
	if cam.position.distance_to(_look_now) > 0.05:
		cam.look_at(_look_now, Vector3.UP)


# --- pomocné údaje pre UI ----------------------------------------------------

func body_pos(id: String) -> Vector3:
	if not nodes.has(id):
		return Vector3.ZERO
	return nodes[id]["pivot"].position


func body_radius(id: String) -> float:
	if not nodes.has(id):
		return 1.0
	return float(nodes[id]["body"].get("radius", 1.0))


# Kde na obrazovke leží bod z 3D sveta.
func screen_pos(world: Vector3) -> Vector2:
	return cam.unproject_position(world)


func on_screen(world: Vector3) -> bool:
	return not cam.is_position_behind(world)


# Miesto i-teho otáznika (z n) na privrátenej strane planéty.
func hotspot_pos(i: int, n: int) -> Vector3:
	var r: float = body_radius(focus_id)
	var cb: Basis = cam.global_transform.basis
	var a: float = TAU * float(i) / float(maxi(1, n)) + PI * 0.5
	return body_pos(focus_id) + (cb.x * cos(a) + cb.y * sin(a)) * r * 0.55 + cb.z * r * 0.85


func probe_pos() -> Vector3:
	return probe.position


func is_flying() -> bool:
	return _flying


# --- kamera a let ------------------------------------------------------------

func show_title() -> void:
	view = "title"
	focus_id = ""
	orbit_speed = 1.0
	probe.visible = false


func show_overview() -> void:
	view = "overview"
	focus_id = ""
	orbit_speed = 0.4
	_ship = Vector3(rocket.position.x, 0.0, rocket.position.z)
	_ship_vel = Vector3.ZERO
	steering = false
	autopilot = {}
	near_kind = ""
	near_id = ""
	manual_spin = false
	pin.visible = false
	probe.visible = false
	_cam_pos = OVERVIEW_POS
	_cam_look = OVERVIEW_LOOK
	var tw = create_tween()
	tw.tween_property(rocket, "scale", Vector3.ONE * MAP_ROCKET_SCALE, 0.8)


func _focus_axes(id: String) -> Array:
	var p: Vector3 = body_pos(id)
	var to_sun: Vector3 = Vector3(0.35, 0.0, 1.0).normalized()
	if p.length() > 0.01:
		to_sun = (-p).normalized()
	var side: Vector3 = to_sun.cross(Vector3.UP).normalized()
	return [p, to_sun, side]


func _set_focus_cam(id: String) -> void:
	var ax: Array = _focus_axes(id)
	var p: Vector3 = ax[0]
	var to_sun: Vector3 = ax[1]
	var side: Vector3 = ax[2]
	var r: float = body_radius(id) * float(nodes[id]["body"].get("cam", 1.0))
	# kamera stojí medzi Slnkom a planétou (vidíme osvetlenú stranu), trochu
	# bokom a zhora; planéta je posunutá doľava, vpravo je panel s úlohami
	_cam_pos = p + to_sun * r * 3.2 + side * r * 2.0 + Vector3.UP * r * 1.2
	var fwd: Vector3 = (p - _cam_pos).normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	_cam_look = p + right * r * 1.0


# Postaví raketu k danému telesu (pri pokračovaní v uloženej hre).
func place_rocket(id: String) -> void:
	if not nodes.has(id):
		return
	rocket_at = id
	rocket.position = _park_overview(id)


func _park_overview(id: String) -> Vector3:
	var r: float = body_radius(id)
	return body_pos(id) + Vector3(r * 0.8 + 1.2, r * 0.9 + 1.2, 0.0)


func _park_focus(id: String) -> Vector3:
	var p: Vector3 = body_pos(id)
	var r: float = body_radius(id)
	var fwd: Vector3 = (_cam_look - _cam_pos).normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var up: Vector3 = right.cross(fwd).normalized()
	return p + up * r * 1.2 + right * r * 0.85


func fly_to(id: String) -> void:
	if not nodes.has(id) or _flying:
		return
	orbit_speed = 0.0
	focus_id = id
	view = "focus"
	_set_focus_cam(id)
	_fly_from = rocket.position
	_fly_to = _park_focus(id)
	_flying = true
	_show_flame(true)
	rocket_at = id
	probe.visible = false
	Game.sfx("launch")
	var target_scale: float = body_radius(id) * 0.45
	var tw = create_tween()
	tw.tween_method(_fly_step, 0.0, 1.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(rocket, "scale", Vector3.ONE * target_scale, 2.4)
	tw.tween_callback(_fly_done)


func _fly_step(t: float) -> void:
	var p: Vector3 = _fly_from.lerp(_fly_to, t)
	p.y += sin(t * PI) * 2.5
	var dir: Vector3 = p - rocket.position
	rocket.position = p
	if dir.length() > 0.001 and absf(dir.normalized().dot(Vector3.UP)) < 0.97:
		rocket.look_at(rocket.position + dir, Vector3.UP)


func _fly_done() -> void:
	_flying = false
	_show_flame(false)
	rocket.rotation_degrees = Vector3(90, 0, 0)
	probe.visible = nodes[focus_id]["body"].has("probe")
	arrived.emit(focus_id)


# --- riadenie rakety na mape -------------------------------------------------

# Priblíženie mapy kolieskom myši alebo tlačidlami + a −.
func zoom_map(step: float) -> void:
	map_zoom = clampf(map_zoom + step, MIN_ZOOM, 1.0)


func ship_pos() -> Vector3:
	return _ship


# Kde je planéta alebo sonda, ku ktorej sa dá priletieť.
func object_pos(kind: String, id: String) -> Vector3:
	if kind == "probe" and map_probes.has(id):
		return map_probes[id].position
	return body_pos(id)


# Bod na rovine obežných dráh, na ktorý ukazuje kurzor myši.
func _mouse_on_plane() -> Vector3:
	var mp: Vector2 = get_viewport().get_mouse_position()
	var origin: Vector3 = cam.project_ray_origin(mp)
	var dir: Vector3 = cam.project_ray_normal(mp)
	if absf(dir.y) < 0.001:
		return _ship
	var t: float = -origin.y / dir.y
	if t < 0.0:
		return _ship
	return origin + dir * t


func _update_pilot(delta: float) -> void:
	# keď raketa stojí pri planéte, unáša ju planéta so sebou po dráhe
	if near_kind != "":
		var now: Vector3 = object_pos(near_kind, near_id)
		if not steering and autopilot.is_empty():
			_ship += Vector3(now.x - _near_prev.x, 0.0, now.z - _near_prev.z)
		_near_prev = now

	var goal: Vector3 = _ship
	var has_goal: bool = false
	if steering:
		autopilot = {}
		goal = _mouse_on_plane()
		has_goal = true
	elif not autopilot.is_empty():
		var kind: String = str(autopilot.get("kind", "body"))
		var id: String = str(autopilot.get("id", ""))
		goal = object_pos(kind, id)
		has_goal = true
		var stop: float = 1.2
		if kind == "body":
			stop = body_radius(id) + 1.4
		if Vector2(goal.x - _ship.x, goal.z - _ship.z).length() < stop:
			autopilot = {}
			has_goal = false

	var to: Vector3 = Vector3(goal.x - _ship.x, 0.0, goal.z - _ship.z)
	var desired: Vector3 = Vector3.ZERO
	if has_goal and to.length() > 0.5:
		desired = to.normalized() * SHIP_SPEED * clampf(to.length() / 3.0, 0.25, 1.0)
	_ship_vel = _ship_vel.lerp(desired, 1.0 - exp(-4.0 * delta))
	_ship += _ship_vel * delta
	if _ship.length() > MAP_LIMIT:
		_ship = _ship.normalized() * MAP_LIMIT
	rocket.position = rocket.position.lerp(Vector3(_ship.x, 1.6, _ship.z), 1.0 - exp(-12.0 * delta))
	if _ship_vel.length() > 0.6:
		rocket.look_at(rocket.position + _ship_vel.normalized(), Vector3.UP)
		_show_flame(true)
	else:
		_show_flame(false)
	_update_near()


# Zistí, či je raketa dosť blízko pri nejakej planéte alebo sonde.
func _update_near() -> void:
	var best_kind: String = ""
	var best_id: String = ""
	var best: float = 0.0
	for id in nodes:
		var bp: Vector3 = body_pos(id)
		var gap: float = Vector2(bp.x - _ship.x, bp.z - _ship.z).length() - (body_radius(id) + 2.4)
		if gap < best:
			best = gap
			best_kind = "body"
			best_id = str(id)
	for id in map_probes:
		var pp: Vector3 = map_probes[id].position
		var gap2: float = Vector2(pp.x - _ship.x, pp.z - _ship.z).length() - 2.2
		if gap2 < 0.0 and (best_kind != "body" or gap2 < best):
			best = gap2
			best_kind = "probe"
			best_id = str(id)
	if best_kind != near_kind or best_id != near_id:
		near_kind = best_kind
		near_id = best_id
		if near_kind != "":
			_near_prev = object_pos(near_kind, near_id)
		near_changed.emit(near_kind, near_id)


# --- pokus Deň a noc ---------------------------------------------------------

func start_daynight() -> void:
	if not nodes.has("earth"):
		return
	view = "daynight"
	manual_spin = true
	pin.visible = true
	probe.visible = false
	var ax: Array = _focus_axes("earth")
	var p: Vector3 = ax[0]
	var side: Vector3 = ax[2]
	var r: float = body_radius("earth")
	# pohľad zboku: vľavo svieti Slnko, vpravo je tieň
	_cam_pos = p - side * r * 4.4 + Vector3.UP * r * 0.9
	_cam_look = p - Vector3.UP * r * 0.75


func stop_daynight() -> void:
	manual_spin = false
	pin.visible = false
	view = "focus"
	focus_id = "earth"
	_set_focus_cam("earth")
	probe.visible = nodes["earth"]["body"].has("probe")


func earth_angle() -> float:
	return fposmod(rad_to_deg(nodes["earth"]["spin"].rotation.y), 360.0)


func set_earth_angle(deg: float) -> void:
	nodes["earth"]["spin"].rotation.y = deg_to_rad(deg)


# Kladné číslo = na Slovensku je deň, záporné = noc.
func slovakia_light() -> float:
	var ax: Array = _focus_axes("earth")
	var p: Vector3 = ax[0]
	var to_sun: Vector3 = ax[1]
	var d: Vector3 = (pin.global_position - p).normalized()
	return d.dot(to_sun)


func pin_pos() -> Vector3:
	return pin.global_position
