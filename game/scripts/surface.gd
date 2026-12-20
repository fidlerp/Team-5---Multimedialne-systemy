extends Node3D
# ---------------------------------------------------------------------------
# Surface – povrch planéty alebo mesiaca, po ktorom sa dá chodiť.
#
# Povrch je malá GUĽA, nie plochá doska: gravitácia ťahá hráča vždy do jej
# stredu a "hore" je vždy smerom od stredu. Keď hráč ide stále rovno, obíde
# celú guľu a vráti sa k rakete. Na odvrátenej strane od Slnka je noc.
#
# Raketa pristane, hráč vystúpi a hľadá svietiace majáky. Každý maják je jeden
# "objav" z data/bodies.json. Výška skoku závisí od gravitácie telesa.
# Pri štarte (take_off, verzia 0.4) hráč a Astro nastúpia a raketa odletí
# rovnako, ako priletela.
#
# Ovládanie: W / šípka hore = dopredu, S = dozadu, A a D = otáčanie,
#            medzerník = skok, klik na objav = astronaut tam dôjde sám.
#
# Vzhľad povrchu (práca grafika) sa nastavuje v bodies.json v časti "surface":
#   name      meno miesta (napr. "Mesiac", "Titan")
#   gravity   gravitácia oproti Zemi (1.0 = ako na Zemi)
#   ground    farby pôdy            sky   farba oblohy
#   fog       true = hmla           light sila slnečného svetla
#   sun_size  veľkosť Slnka na oblohe (0 = nevidno ho)
#   sky_body  id telesa na oblohe (napr. "jupiter"), sky_size jeho veľkosť
#   rocks     počet kameňov         note  čo povie Astro po pristátí
#   dust_devils  počet prachových vírov (0–5, verzia 0.4), napr. Mars 2
# Vlastná textúra pôdy: assets/art/surfaces/<id>.png
#
# Objav môže mať voliteľný kľúč "show" (verzia 0.4) – čo sa po jeho nájdení
# ukáže na oblohe. "moons" = mesiace telesa z poľa "moons" v bodies.json
# (show_sky). Ak je objav už nájdený, mesiace sú na oblohe hneď po pristátí.
#
# Celý povrch leží hlboko "pod" Slnečnou sústavou (Y = -3000), aby sa obe
# scény navzájom nevideli. Všetky výpočty nižšie sú v miestnych súradniciach,
# kde stred gule je bod (0, 0, 0).
# ---------------------------------------------------------------------------

signal fact_reached(index)
signal landed
signal took_off                  # raketa po štarte zmizla hore (verzia 0.4)
signal antipode_reached
signal sample_collected(index)

const Models = preload("res://scripts/models.gd")
const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const RADIUS = 16.0              # polomer gule, po ktorej sa chodí
const WALK_SPEED = 6.0
const TURN_SPEED = 2.4
const JUMP_SPEED = 6.0
const EARTH_GRAVITY = 16.0
const ROCKET_SCALE = 3.5
const SUN_DIR = Vector3(0.5, 0.42, -0.76)
const DEVIL_PUFFS = 120          # obláčiky v jednom víre (kvôli WebGL najviac 150)
const DEVIL_SPEED = 1.0          # rýchlosť presunu víru po guli
const DEVIL_AVOID = 10.0         # bližšie k rakete vír nepríde

var solar
var body: Dictionary = {}
var spec: Dictionary = {}
var paused: bool = false
var cam: Camera3D
var player: Node3D
var beacons: Array = []          # {node, gem, pillar, dir}

var _up: Vector3 = Vector3.UP                 # kde na guli hráč stojí
var _fwd: Vector3 = Vector3(0, 0, -1)         # kam sa pozerá (dotyčnica gule)
var _alt: float = 0.0                         # výška nad povrchom (skok)
var _vy: float = 0.0
var _on_ground: bool = true
var _landing: bool = true
var _target_dir: Vector3 = Vector3.UP
var _has_target: bool = false
var _jump_request: bool = false
var _inside: Array = []
var _antipode_done: bool = false
var _walk_phase: float = 0.0
var _clock: float = 0.0
var _seed: int = 1
var _robot: Node3D
var _rocket: Node3D
var _flame: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _features: Array = []        # krátery a kopce: {dir, a, cos, crater, h}
var _dome: MeshInstance3D        # obloha s prechodom farieb (len svety s atmosférou)
var _env: Environment
var _ambient: float = 0.4
var _fog_color: Color = Color(0, 0, 0)
var samples: Array = []          # vzorky hornín: {node, dir, taken}
var _rocks: Array = []           # väčšie kamene, cez ktoré sa nedá prejsť: {dir, r}
var _prints: MultiMesh           # stopy v prachu
var _print_count: int = 0
var _print_dist: float = 0.0
var _print_side: float = 1.0
var _dust: CPUParticles3D
var _sky_moons: Node3D = null    # mesiace na oblohe (show_sky "moons")
var _sky_moon_list: Array = []   # {node, angle, speed, elev}
var _devils: Array = []          # prachové víry: {node, dir, head, spin}


func setup(b: Dictionary, solar_ref) -> void:
	body = b
	spec = b.get("surface", {})
	solar = solar_ref


func _ready() -> void:
	position = Vector3(0, -3000, 0)
	_seed = absi(hash(str(body.get("id", "x")))) % 10000
	_make_terrain()
	_build_light_and_sky()
	_build_ground()
	_build_rocks()
	_build_beacons()
	_build_samples()
	_build_prints()
	_build_dust_devils()
	_build_actors()
	refresh()
	# objavy, ktoré niečo ukazujú na oblohe a hráč ich už našiel
	var facts: Array = body.get("facts", [])
	for i in facts.size():
		var show: String = str(facts[i].get("show", ""))
		if show != "" and Game.has("fact:%s:%d" % [str(body.get("id", "")), i]):
			show_sky(show)
	_start_landing()


# --- pomocná geometria -------------------------------------------------------

# Natočenie telesa stojaceho na guli: os Y mieri od stredu ("hore"),
# predok (-Z) mieri smerom fwd.
func _basis_on(up: Vector3, fwd: Vector3) -> Basis:
	var z: Vector3 = -fwd
	var x: Vector3 = up.cross(z)
	if x.length() < 0.001:
		x = up.cross(Vector3.RIGHT)
	x = x.normalized()
	z = x.cross(up).normalized()
	return Basis(x, up, z)


# Ľubovoľný smer "po povrchu" v danom mieste gule.
func _tangent(up: Vector3) -> Vector3:
	var ref: Vector3 = Vector3(0, 0, -1)
	if absf(up.dot(ref)) > 0.9:
		ref = Vector3.RIGHT
	return (ref - up * up.dot(ref)).normalized()


# --- terén -------------------------------------------------------------------

# --- terén ---------------------------------------------------------------------

# Rozmiestni krátery a kopce. Počet sa dá zmeniť v bodies.json v časti
# "surface": "craters" a "hills". Okolie rakety zostáva rovné.
func _make_terrain() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = _seed + 77
	var airless: bool = Color(str(spec.get("sky", "000000"))).v < 0.15
	var n_craters: int = int(spec.get("craters", 11 if airless else 2))
	var n_hills: int = int(spec.get("hills", 5 if airless else 10))
	for i in n_craters + n_hills:
		var dir = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		if dir.length() < 0.1:
			dir = Vector3(1, 0, 0)
		dir = dir.normalized()
		var crater: bool = i < n_craters
		var a: float = rng.randf_range(0.13, 0.3) if crater else rng.randf_range(0.22, 0.5)
		var h: float = rng.randf_range(0.3, 0.75) if crater else rng.randf_range(0.5, 1.5)
		_features.append({"dir": dir, "a": a, "cos": cos(minf(a * 1.7, PI)), "crater": crater, "h": h})


# Výška terénu nad základnou guľou v danom smere od stredu.
func ground_h(dir: Vector3) -> float:
	var flat: float = smoothstep(0.28, 0.5, acos(clampf(dir.y, -1.0, 1.0)))
	if flat <= 0.0:
		return 0.0
	var h: float = 0.0
	for f in _features:
		var c: float = dir.dot(f["dir"])
		if c < float(f["cos"]):
			continue
		var d: float = acos(clampf(c, -1.0, 1.0)) / float(f["a"])
		var fh: float = float(f["h"])
		if bool(f["crater"]):
			if d < 1.0:
				h += fh * (d * d - 1.0)                              # miska
			h += fh * 0.45 * exp(-pow((d - 1.0) / 0.2, 2.0))          # val okolo
		elif d < 1.0:
			var k: float = cos(d * PI * 0.5)
			h += fh * k * k
	return h * flat


func _ground_colors() -> Array:
	return spec.get("ground", ["777777", "999999", "666666"])


func _ground_texture() -> Texture2D:
	var cols: Array = _ground_colors()
	var offsets = PackedFloat32Array()
	var colors = PackedColorArray()
	for i in cols.size():
		offsets.append(float(i) / float(maxi(1, cols.size() - 1)))
		colors.append(Color(str(cols[i])))
	var grad = Gradient.new()
	grad.offsets = offsets
	grad.colors = colors
	var n = FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = _seed
	n.frequency = 0.02
	n.fractal_octaves = 4
	var nt = NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.noise = n
	nt.color_ramp = grad
	return nt


func _build_ground() -> void:
	var mesh = SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	mesh.radial_segments = 96
	mesh.rings = 48
	mesh.radial_segments = 128
	mesh.rings = 64
	# guľu vytvarujeme podľa kráterov a kopcov (ground_h) a dopočítame normály
	var arrays: Array = mesh.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in verts.size():
		var d: Vector3 = verts[i].normalized()
		var t1: Vector3 = _tangent(d)
		var t2: Vector3 = d.cross(t1)
		var d1: Vector3 = (d + t1 * 0.03).normalized()
		var d2: Vector3 = (d + t2 * 0.03).normalized()
		var p0: Vector3 = d * (RADIUS + ground_h(d))
		var n: Vector3 = (d1 * (RADIUS + ground_h(d1)) - p0).cross(d2 * (RADIUS + ground_h(d2)) - p0).normalized()
		if n.dot(d) < 0.0:
			n = -n
		verts[i] = p0
		normals[i] = n
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var shaped = ArrayMesh.new()
	shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi = MeshInstance3D.new()
	mi.mesh = shaped
	var mat = StandardMaterial3D.new()
	mat.roughness = 1.0
	# vlastná textúra pôdy od grafika, inak vygenerovaná z farieb "ground"
	var tex: Texture2D = Art.texture("surfaces/" + str(body.get("id", "")))
	if tex == null:
		tex = _ground_texture()
		mat.uv1_scale = Vector3(4, 2, 1)
	else:
		# vlastná dlaždica sa premieta z troch strán, aby sa pri póloch
		# nezbiehala; mapa nerovností (<id>_n.png) pridá plastickosť
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.085, 0.085, 0.085)
		var bump: Texture2D = Art.texture("surfaces/" + str(body.get("id", "")) + "_n")
		if bump != null:
			mat.normal_enabled = true
			mat.normal_texture = bump
			mat.normal_scale = 1.2
	mat.albedo_texture = tex
	mi.material_override = mat
	add_child(mi)


func _build_rocks() -> void:
	var count: int = int(spec.get("rocks", 70))
	if count <= 0:
		return
	var rng = RandomNumberGenerator.new()
	rng.seed = _seed + 11
	var mesh = SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 7
	mesh.rings = 4
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(str(_ground_colors()[0])).darkened(0.2)
	mat.roughness = 1.0
	mesh.material = mat
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var dir = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		if dir.length() < 0.1 or dir.normalized().y > 0.93:
			dir = Vector3(1, 0.2, 0.3)       # nie priamo pod raketou
		dir = dir.normalized()
		var s: float = rng.randf_range(0.35, 1.5)
		var bs: Basis = _basis_on(dir, _tangent(dir)) * Basis.from_scale(Vector3(s, s * rng.randf_range(0.5, 0.9), s * rng.randf_range(0.7, 1.2)))
		mm.set_instance_transform(i, Transform3D(bs, dir * (RADIUS + ground_h(dir) + 0.05 * s)))
		if s > 0.8:
			_rocks.append({"dir": dir, "r": 0.5 * s})
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


# --- obloha a svetlo -----------------------------------------------------------

func _build_light_and_sky() -> void:
	var sky: Color = Color(str(spec.get("sky", "000000")))
	var sun_dir: Vector3 = SUN_DIR.normalized()
	# Slnko svieti stále z jedného smeru: na privrátenej strane gule je deň,
	# na odvrátenej noc – presne ako na skutočnej planéte.
	var sun = DirectionalLight3D.new()
	add_child(sun)
	sun.basis = Basis.looking_at(-sun_dir, Vector3.UP)
	sun.light_energy = float(spec.get("light", 1.0))
	# raketa, astronaut a kamene vrhajú tiene
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0

	cam = Camera3D.new()
	cam.fov = 65.0
	cam.near = 0.1
	cam.far = 600.0
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = sky.lerp(Color(1, 1, 1), 0.65)
	env.ambient_light_energy = 0.4
	if bool(spec.get("fog", false)):
		env.fog_enabled = true
		env.fog_light_color = sky
		env.fog_density = 0.012
	cam.environment = env
	_env = env
	_ambient = env.ambient_light_energy
	# svety s atmosférou: obloha s prechodom farieb, žiarou okolo Slnka a nocou
	if sky.v >= 0.15:
		var top: Color = Color(str(spec.get("sky_top", sky.darkened(0.45).to_html(false))))
		var low: Color = Color(str(spec.get("sky_horizon", sky.lightened(0.25).to_html(false))))
		var glow: Color = Color(str(spec.get("sun_glow", "fff0c8")))
		var hidden_sun: bool = float(spec.get("sun_size", 1.0)) <= 0.0
		glow.a = 0.3 if hidden_sun else 0.4
		_dome = Fx.sky_dome(540.0, top, low, sun_dir, glow, 3.0 if hidden_sun else 36.0)
		add_child(_dome)
		_fog_color = low
	add_child(cam)
	cam.position = Vector3(0, RADIUS + 5.0, 18.0)

	# Slnko na oblohe – čím ďalej od neho sme, tým je menšie
	var sun_size: float = float(spec.get("sun_size", 1.0))
	if sun_size > 0.0:
		var sm = SphereMesh.new()
		sm.radius = 8.0 * sun_size
		sm.height = 16.0 * sun_size
		Models.part(sm, Color(1.0, 0.96, 0.75), sun_dir * 380.0, self, true)
		var corona: MeshInstance3D = Fx.glow(8.0 * sun_size * 4.5, Color(1.0, 0.93, 0.7))
		corona.position = sun_dir * 379.0
		add_child(corona)

	# hviezdy vidno len tam, kde nie je hustá atmosféra (čierna obloha)
	if sky.v < 0.15:
		var space: MeshInstance3D = Fx.sky(560.0, 0.9)
		if space != null:
			space.rotation_degrees = Vector3(-30, 110, 0)
			add_child(space)
		var rng = RandomNumberGenerator.new()
		rng.seed = 99
		var star = SphereMesh.new()
		star.radius = 1.0
		star.height = 2.0
		star.radial_segments = 6
		star.rings = 3
		var smat = StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		star.material = smat
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = star
		mm.instance_count = 700
		for i in mm.instance_count:
			var dir = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
			if dir.length() < 0.1:
				dir = Vector3.UP
			var s: float = rng.randf_range(0.3, 0.9)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s, s)), dir.normalized() * 480.0))
		var mmi = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)

	# planéta (alebo Zem) visiaca na oblohe
	var sky_id: String = str(spec.get("sky_body", ""))
	if sky_id != "" and Game.body_by_id.has(sky_id) and solar != null:
		var size: float = float(spec.get("sky_size", 18.0))
		var pm = SphereMesh.new()
		pm.radius = size
		pm.height = size * 2.0
		var planet = MeshInstance3D.new()
		planet.mesh = pm
		var pmat = StandardMaterial3D.new()
		pmat.albedo_texture = solar.make_texture(Game.body_by_id[sky_id])
		pmat.roughness = 1.0
		planet.material_override = pmat
		planet.position = Vector3(-0.5, 0.3, -0.8).normalized() * 320.0
		planet.rotation_degrees = Vector3(0, 40, 12)
		add_child(planet)
		var sky_clouds: Texture2D = Art.texture("planets/" + sky_id + "_clouds")
		if sky_clouds != null:
			planet.add_child(Fx.clouds(size, sky_clouds))
		var sky_rings: Array = Game.body_by_id[sky_id].get("rings", [])
		if not sky_rings.is_empty():
			planet.add_child(Fx.rings(size, sky_rings, Art.texture("planets/" + sky_id + "_rings")))


# --- čo ukazujú objavy na oblohe (kľúč "show", verzia 0.4) ----------------------

# Ukáže na oblohe to, čo patrí k objavu. Vráti true, ak sa niečo nové ukázalo
# (vtedy na to Astro upozorní). Zatiaľ pozná len "moons".
func show_sky(kind: String) -> bool:
	if kind == "moons":
		return _show_moons()
	return false


# Mesiace telesa z poľa "moons" sa objavia nízko nad obzorom pred hráčom
# a pomaly sa posúvajú – rýchlejšie tie s kratšou dobou obehu ("period").
# Malé mesiace (radius < 0.08, napr. Phobos a Deimos) sú hrboľaté,
# veľké (Mesiac, mesiace Jupitera) sú guľaté.
func _show_moons() -> bool:
	var moons: Array = body.get("moons", [])
	if _sky_moons != null or moons.is_empty():
		return false
	_sky_moons = Node3D.new()
	add_child(_sky_moons)
	_sky_moons.basis = _basis_on(_up, _fwd)
	for i in moons.size():
		var m: Dictionary = moons[i]
		var r: float = clampf(float(m.get("radius", 0.05)) * 110.0, 3.0, 14.0)
		var lumpy: bool = float(m.get("radius", 0.05)) < 0.08
		var mi = MeshInstance3D.new()
		mi.mesh = _moon_mesh(r, lumpy, _seed + 17 * i)
		var mat = StandardMaterial3D.new()
		var c: Color = Color(str(m.get("color", "999999")))
		mat.albedo_color = c
		mat.roughness = 1.0
		mat.emission_enabled = true          # aby boli vidieť aj v tieni
		mat.emission = c
		mat.emission_energy_multiplier = 0.2
		mi.material_override = mat
		mi.rotation = Vector3(0.7 * i, 1.3 * i, 0.4)
		_sky_moons.add_child(mi)
		_sky_moon_list.append({
			"node": mi,
			"angle": -0.35 + 0.3 * float(i),
			"speed": 0.12 / maxf(1.0, float(m.get("period", 8))),
			"elev": deg_to_rad(14.0 + 7.0 * float(i)),
		})
	_place_sky_moons(0.0)
	return true


func _moon_mesh(r: float, lumpy: bool, seed_value: int) -> Mesh:
	var sm = SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	if not lumpy:
		return sm
	# hrboľatý tvar "zemiaka": body gule posunieme podľa šumu
	var arrays: Array = sm.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var n = FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = 0.35 / r
	for i in verts.size():
		var d: Vector3 = verts[i].normalized()
		var k: float = 1.0 + 0.28 * n.get_noise_3dv(d * r)
		verts[i] = Vector3(d.x * 1.3, d.y * 0.85, d.z) * r * k
		normals[i] = d
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var shaped = ArrayMesh.new()
	shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return shaped


func _place_sky_moons(delta: float) -> void:
	for mm in _sky_moon_list:
		mm["angle"] = float(mm["angle"]) + float(mm["speed"]) * delta
		var a: float = float(mm["angle"])
		var e: float = float(mm["elev"])
		var node: Node3D = mm["node"]
		node.position = Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e)) * 260.0
		node.rotate_y(delta * 0.1)


# --- majáky s objavmi ----------------------------------------------------------

func _build_beacons() -> void:
	var facts: Array = body.get("facts", [])
	# čím vyššie číslo objavu, tým ďalej od rakety (od 52° až po 150° od nej).
	# Pri 4 objavoch je krok 36° ako doteraz; pri viacerých (napr. Mars so 7,
	# verzia 0.4) sa krok zmenší, aby sa majáky nezhlukli pri odvrátenej strane.
	var step: float = minf(36.0, 98.0 / float(maxi(1, facts.size() - 1)))
	for i in facts.size():
		var polar: float = deg_to_rad(minf(52.0 + step * float(i), 150.0))
		var az: float = -1.2 + 2.4 * float(i)
		var dir: Vector3 = Vector3(sin(polar) * cos(az), cos(polar), sin(polar) * sin(az)).normalized()
		var node = Node3D.new()
		add_child(node)
		node.transform = Transform3D(_basis_on(dir, _tangent(dir)), dir * (RADIUS + ground_h(dir)))
		var pm = CylinderMesh.new()
		pm.top_radius = 0.3
		pm.bottom_radius = 0.3
		pm.height = 6.0
		var pillar = Models.part(pm, Color(1, 1, 1), Vector3(0, 3.0, 0), node, true)
		pillar.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var gm = BoxMesh.new()
		gm.size = Vector3(0.8, 0.8, 0.8)
		var gem = Models.part(gm, Color(1, 1, 1), Vector3(0, 2.2, 0), node, true)
		gem.rotation_degrees = Vector3(45, 0, 45)
		beacons.append({"node": node, "gem": gem, "pillar": pillar, "dir": dir})
		_inside.append(false)
		# kameň tesne pri majáku by zavadzal – nech sa cez neho dá prejsť
		for r in _rocks:
			if dir.dot(r["dir"]) > cos(3.0 / RADIUS):
				r["r"] = 0.0


# --- vzorky hornín, stopy a prach ------------------------------------------------

# Svietiace kryštály rozmiestnené po povrchu. Kto k nim dôjde, zoberie ich
# (body navyše). Farbu určuje "sample_color" v bodies.json.
func _build_samples() -> void:
	var id: String = str(body.get("id", ""))
	var rng = RandomNumberGenerator.new()
	rng.seed = _seed + 303
	var color: Color = Color(str(spec.get("sample_color", "6fe3ff")))
	var mesh = SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 4
	mesh.rings = 1
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.2
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mesh.material = mat
	for i in Game.SAMPLES_PER_BODY:
		var dir: Vector3 = Vector3.UP
		for attempt in 30:
			var polar: float = rng.randf_range(0.6, 2.9)
			var az: float = rng.randf_range(0.0, TAU)
			dir = Vector3(sin(polar) * cos(az), cos(polar), sin(polar) * sin(az))
			var ok_spot: bool = true
			for b in beacons:
				if dir.dot(b["dir"]) > cos(0.3):
					ok_spot = false
			for s in samples:
				if dir.dot(s["dir"]) > cos(0.4):
					ok_spot = false
			if ok_spot:
				break
		var taken: bool = Game.has("sample:%s:%d" % [id, i])
		var node: Node3D = null
		if not taken:
			node = Node3D.new()
			add_child(node)
			node.transform = Transform3D(_basis_on(dir, _tangent(dir)), dir * (RADIUS + ground_h(dir) + 1.0))
			var gem = MeshInstance3D.new()
			gem.mesh = mesh
			gem.scale = Vector3(0.55, 0.95, 0.55)
			gem.name = "Gem"
			node.add_child(gem)
			node.add_child(Fx.glow(2.6, color))
		samples.append({"node": node, "dir": dir, "taken": taken})
		for r in _rocks:
			if dir.dot(r["dir"]) > cos(2.0 / RADIUS):
				r["r"] = 0.0


func _build_prints() -> void:
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.2, 0.02, 0.36)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0, 0, 0, 0.32)
	mesh.material = mat
	_prints = MultiMesh.new()
	_prints.transform_format = MultiMesh.TRANSFORM_3D
	_prints.mesh = mesh
	_prints.instance_count = 240
	_prints.visible_instance_count = 0
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = _prints
	mmi.custom_aabb = AABB(Vector3(-24, -24, -24), Vector3(48, 48, 48))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# prach, ktorý zvíri raketa pri dosadnutí
	_dust = CPUParticles3D.new()
	var puff = SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 8
	puff.rings = 4
	var pmat = StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.vertex_color_use_as_albedo = true
	puff.material = pmat
	_dust.mesh = puff
	_dust.emitting = false
	_dust.one_shot = true
	_dust.amount = 70
	_dust.lifetime = 1.8
	_dust.explosiveness = 0.85
	_dust.direction = Vector3.UP
	_dust.spread = 88.0
	_dust.flatness = 0.75
	_dust.gravity = Vector3(0, -1.2, 0)
	_dust.initial_velocity_min = 3.0
	_dust.initial_velocity_max = 8.0
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.5
	var dust_color: Color = Color(str(_ground_colors()[1])).lightened(0.25)
	var ramp = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 1.0])
	ramp.colors = PackedColorArray([Color(dust_color.r, dust_color.g, dust_color.b, 0.7), Color(dust_color.r, dust_color.g, dust_color.b, 0.0)])
	_dust.color_ramp = ramp
	_dust.position = Vector3(0, RADIUS + 0.3, 0)
	add_child(_dust)


# --- prachové víry (verzia 0.4) ----------------------------------------------------

# Priesvitné krútiace sa stĺpy prachu. Obláčiky stúpajú z krúžku pri zemi
# a rozširujú sa do lievika; celý vír sa točí okolo svojej osi, takže prach
# krúži. Víry sa pomaly presúvajú po guli a vyhýbajú sa rakete.
# CPUParticles3D (nie GPUParticles3D) kvôli rendereru GL Compatibility a WebGL.
func _build_dust_devils() -> void:
	var count: int = clampi(int(spec.get("dust_devils", 0)), 0, 5)
	if count <= 0:
		return
	var rng = RandomNumberGenerator.new()
	rng.seed = _seed + 505
	var puff = SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 6
	puff.rings = 3
	var pmat = StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.vertex_color_use_as_albedo = true
	puff.material = pmat
	var dust: Color = Color(str(_ground_colors()[1])).lightened(0.2)
	var ramp = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color(dust.r, dust.g, dust.b, 0.0), Color(dust.r, dust.g, dust.b, 0.42), Color(dust.r, dust.g, dust.b, 0.0)])
	var grow = Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.6))
	for i in count:
		# začni ďaleko od rakety (raketa stojí na "severnom póle" gule)
		var dir: Vector3 = Vector3.DOWN
		for attempt in 20:
			dir = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 0.5), rng.randf_range(-1.0, 1.0))
			if dir.length() > 0.1:
				break
		dir = dir.normalized()
		var node = Node3D.new()
		add_child(node)
		var p = CPUParticles3D.new()
		p.mesh = puff
		p.amount = mini(DEVIL_PUFFS, 150)
		p.lifetime = 3.2
		p.local_coords = true           # prach sa točí spolu s vírom
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = 0.9
		p.emission_ring_inner_radius = 0.4
		p.emission_ring_height = 0.2
		p.direction = Vector3.UP
		p.spread = 6.0
		p.gravity = Vector3(0, 0.4, 0)
		p.initial_velocity_min = 2.4
		p.initial_velocity_max = 3.4
		p.radial_accel_min = 0.3      # lievik: hore je vír širší
		p.radial_accel_max = 0.8
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.4
		p.scale_amount_curve = grow
		p.color_ramp = ramp
		node.add_child(p)
		_devils.append({"node": node, "dir": dir, "head": _tangent(dir), "spin": rng.randf_range(0.0, TAU)})
	_move_dust_devils(0.0)


func _move_dust_devils(delta: float) -> void:
	for i in _devils.size():
		var d: Dictionary = _devils[i]
		var dir: Vector3 = d["dir"]
		var head: Vector3 = d["head"]
		# pomaly mení smer, akoby ho niesol vietor
		head = head.rotated(dir, sin(_clock * 0.3 + float(i) * 2.1) * 0.5 * delta)
		# pri rakete odbočí preč od nej
		if dir.dot(Vector3.UP) > cos(DEVIL_AVOID / RADIUS):
			var away: Vector3 = Vector3.DOWN - dir * dir.dot(Vector3.DOWN)
			if away.length() > 0.001:
				head = head.lerp(away.normalized(), 1.0 - exp(-2.5 * delta))
		head = (head - dir * dir.dot(head)).normalized()
		if delta > 0.0:
			var axis: Vector3 = dir.cross(head).normalized()
			var ang: float = DEVIL_SPEED * delta / RADIUS
			dir = dir.rotated(axis, ang).normalized()
			head = head.rotated(axis, ang)
			head = (head - dir * dir.dot(head)).normalized()
		d["dir"] = dir
		d["head"] = head
		d["spin"] = float(d["spin"]) + 2.6 * delta
		var node: Node3D = d["node"]
		node.transform = Transform3D(_basis_on(dir, head) * Basis(Vector3.UP, float(d["spin"])), dir * (RADIUS + ground_h(dir)))


func _puff() -> void:
	_dust.restart()
	_dust.emitting = true


# Kde hráč stojí a kam sa pozerá (pre radar).
func player_up() -> Vector3:
	return _up


func player_forward() -> Vector3:
	return _fwd


# Prefarbí majáky: žltý = ešte nenájdený objav, zelený = už je v denníku.
func refresh() -> void:
	var id: String = str(body.get("id", ""))
	for i in beacons.size():
		var found: bool = Game.has("fact:%s:%d" % [id, i])
		var c: Color = Color(0.48, 0.9, 0.51) if found else Color(1.0, 0.82, 0.4)
		beacons[i]["gem"].material_override.albedo_color = c
		beacons[i]["pillar"].material_override.albedo_color = Color(c.r, c.g, c.b, 0.3)


func beacon_count() -> int:
	return beacons.size()


# Bod nad majákom vo svete (na umiestnenie otáznika na obrazovke).
func beacon_world(i: int) -> Vector3:
	var dir: Vector3 = beacons[i]["dir"]
	return to_global(dir * (RADIUS + 4.4))


# Je maják vidieť, alebo je schovaný za obzorom gule?
func beacon_visible(i: int) -> bool:
	var dir: Vector3 = beacons[i]["dir"]
	var p: Vector3 = dir * (RADIUS + 4.4)
	var c: Vector3 = cam.position
	var d: Vector3 = p - c
	var t: float = clampf(-c.dot(d) / maxf(d.length_squared(), 0.001), 0.0, 1.0)
	var closest: Vector3 = c + d * t
	if closest.length() < RADIUS * 0.98:
		return false
	return not cam.is_position_behind(to_global(p))


func walk_to(i: int) -> void:
	if i < 0 or i >= beacons.size():
		return
	_target_dir = beacons[i]["dir"]
	_has_target = true
	_inside[i] = false


func jump() -> void:
	_jump_request = true


func gravity() -> float:
	return float(spec.get("gravity", 1.0))


# --- postavy -------------------------------------------------------------------

func _build_actors() -> void:
	_rocket = Models.rocket(Game.rocket_color())
	_rocket.scale = Vector3.ONE * ROCKET_SCALE
	add_child(_rocket)
	_flame = _rocket.get_node_or_null("Flame") as Node3D
	player = Models.astronaut(Game.rocket_color())
	add_child(player)
	_up = Vector3(0.2, 1.0, 0.14).normalized()
	_fwd = _tangent(_up)
	player.transform = Transform3D(_basis_on(_up, _fwd), _up * RADIUS)
	player.visible = false
	_leg_l = player.get_node_or_null("LegL") as Node3D
	_leg_r = player.get_node_or_null("LegR") as Node3D
	_arm_l = player.get_node_or_null("ArmL") as Node3D
	_arm_r = player.get_node_or_null("ArmR") as Node3D
	_robot = Models.astro()
	add_child(_robot)
	_robot.position = _up * (RADIUS + 2.3)
	_robot.visible = false


func _start_landing() -> void:
	var ground: float = RADIUS + 0.47 * ROCKET_SCALE
	_rocket.position = Vector3(0, ground + 40.0, 0)
	if _flame != null:
		_flame.visible = true
	cam.make_current()
	var tw = create_tween()
	tw.tween_property(_rocket, "position:y", ground, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_callback(_puff).set_delay(2.3)
	tw.tween_interval(0.4)
	tw.tween_callback(_landing_done)


func _landing_done() -> void:
	_landing = false
	if _flame != null:
		_flame.visible = false
	player.visible = true
	_robot.visible = true
	Game.sfx("ok")
	landed.emit()


# Štart z povrchu – zrkadlo pristátia (verzia 0.4). Astronaut a Astro
# "nastúpia" (zmenšia sa a zmiznú pri rakete), kamera prejde do pohľadu ako
# pri pristátí, raketa zvíri prach a stúpa 3 s o 40 jednotiek. Potom pošle
# signál took_off. Počas štartu sa nedá chodiť (_landing = true).
func take_off() -> void:
	if _landing:
		return
	_landing = true
	_has_target = false
	_jump_request = false
	var base: Vector3 = Vector3(0, RADIUS + 0.5, 0)      # pätka rakety
	var board = create_tween().set_parallel(true)
	for actor in [player, _robot]:
		var a: Node3D = actor
		# kto stojí blízko, dôjde k rakete; kto je ďaleko, zmizne na mieste
		var goal: Vector3 = base if a.position.distance_to(base) < 10.0 else a.position
		board.tween_property(a, "position", goal, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		board.tween_property(a, "scale", a.scale * 0.05, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	board.chain().tween_callback(_hide_crew)
	board.chain().tween_interval(0.5)                    # kamera sa presunie k rakete
	board.chain().tween_callback(_ignite)
	board.chain().tween_property(_rocket, "position:y", _rocket.position.y + 40.0, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	board.chain().tween_callback(func() -> void: took_off.emit())


func _hide_crew() -> void:
	player.visible = false
	_robot.visible = false


func _ignite() -> void:
	if _flame != null:
		_flame.visible = true
	_puff()
	Game.sfx("launch")


# --- pohyb ---------------------------------------------------------------------

# Obloha s atmosférou: obzor je tam, kde ho vidí hráč, a na odvrátenej strane
# od Slnka sa zotmie (stmavne obloha, hmla aj rozptýlené svetlo).
func _update_sky(up: Vector3) -> void:
	if _dome == null:
		return
	var day: float = smoothstep(-0.3, 0.2, up.dot(SUN_DIR.normalized()))
	var mat: ShaderMaterial = _dome.material_override as ShaderMaterial
	mat.set_shader_parameter("up_dir", up)
	mat.set_shader_parameter("day", day)
	var k: float = lerpf(0.12, 1.0, day)
	_env.ambient_light_energy = _ambient * lerpf(0.35, 1.0, day)
	_env.fog_light_color = Color(_fog_color.r * k, _fog_color.g * k, _fog_color.b * k)


func _process(delta: float) -> void:
	_clock += delta
	for b in beacons:
		b["gem"].rotate_y(delta * 1.5)

	_update_sky(Vector3.UP if _landing else _up)
	_place_sky_moons(delta)
	_move_dust_devils(delta)
	for s in samples:
		if s["node"] != null and not bool(s["taken"]):
			var gem: Node3D = s["node"].get_node("Gem")
			gem.rotate_y(delta * 2.0)
			gem.position.y = 0.25 * sin(_clock * 2.5 + float(s["dir"].x) * 9.0)
	if _landing:
		cam.position = cam.position.lerp(Vector3(0, RADIUS + 5.0, 18.0), 1.0 - exp(-3.0 * delta))
		cam.look_at(to_global(_rocket.position + Vector3(0, 1.0, 0)), Vector3.UP)
		return

	var turn: float = 0.0
	var move: float = 0.0
	if not paused:
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			turn += 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			turn -= 1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			move += 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			move -= 0.6
		if Input.is_physical_key_pressed(KEY_SPACE):
			_jump_request = true
		if turn != 0.0 or move != 0.0:
			_has_target = false
		elif _has_target:
			# automatická chôdza k vybranému majáku najkratšou cestou po guli
			var to_target: Vector3 = _target_dir - _up * _up.dot(_target_dir)
			if to_target.length() < 0.001 or _up.dot(_target_dir) > cos(1.5 / RADIUS):
				_has_target = false
			else:
				_fwd = _fwd.lerp(to_target.normalized(), 1.0 - exp(-6.0 * delta))
				move = 1.0
	else:
		_jump_request = false

	if turn != 0.0:
		_fwd = _fwd.rotated(_up, turn * TURN_SPEED * delta)
	# smer pohľadu musí vždy ležať "na povrchu" (kolmo na smer hore)
	_fwd = _fwd - _up * _up.dot(_fwd)
	if _fwd.length() < 0.001:
		_fwd = _tangent(_up)
	_fwd = _fwd.normalized()
	if move != 0.0:
		# krok po guli = pootočenie okolo jej stredu
		var axis: Vector3 = _up.cross(_fwd).normalized()
		var angle: float = move * WALK_SPEED * delta / RADIUS
		_up = _up.rotated(axis, angle).normalized()
		_fwd = _fwd.rotated(axis, angle).normalized()
		# väčšie kamene treba obísť alebo preskočiť
		if _alt < 0.7:
			for r in _rocks:
				var rr: float = float(r["r"])
				if rr <= 0.0:
					continue
				var lim: float = (rr * 0.9 + 0.3) / RADIUS
				var rd: Vector3 = r["dir"]
				if _up.dot(rd) > cos(lim):
					var push: Vector3 = rd.cross(_up)
					if push.length() < 0.0001:
						push = rd.cross(_fwd)
					_up = rd.rotated(push.normalized(), lim).normalized()
					if _has_target:
						_up = _up.rotated(rd, 1.5 * delta).normalized()     # autopilot kameň obíde
					_fwd = (_fwd - _up * _up.dot(_fwd)).normalized()
		# stopy v prachu
		if _on_ground:
			_print_dist += absf(move) * WALK_SPEED * delta
			if _print_dist > 0.8:
				_print_dist = 0.0
				_print_side = -_print_side
				var side: Vector3 = _fwd.cross(_up) * 0.17 * _print_side
				var at: Vector3 = _up * (RADIUS + ground_h(_up) + 0.03) + side
				_prints.set_instance_transform(_print_count % _prints.instance_count, Transform3D(_basis_on(_up, _fwd), at))
				_print_count += 1
				_prints.visible_instance_count = mini(_print_count, _prints.instance_count)

	# skok a pád: gravitácia ťahá do stredu gule; čím je slabšia, tým vyšší skok
	if _on_ground:
		_alt = 0.0
		if _jump_request:
			_vy = JUMP_SPEED
			_on_ground = false
	else:
		_vy -= EARTH_GRAVITY * maxf(gravity(), 0.12) * delta
		_alt += _vy * delta
		if _alt <= 0.0:
			_alt = 0.0
			_vy = 0.0
			_on_ground = true
	_jump_request = false

	var bs: Basis = _basis_on(_up, _fwd)
	var floor_h: float = ground_h(_up)
	var pos: Vector3 = _up * (RADIUS + floor_h + _alt)
	player.transform = Transform3D(bs, pos)

	# kývanie nôh pri chôdzi
	if move != 0.0 and _on_ground:
		_walk_phase += delta * 9.0
	else:
		_walk_phase = lerpf(_walk_phase, 0.0, 1.0 - exp(-8.0 * delta))
	if _leg_l != null and _leg_r != null:
		_leg_l.rotation.x = sin(_walk_phase) * 0.6
		_leg_r.rotation.x = -sin(_walk_phase) * 0.6
	# ruky sa kývu opačne ako nohy
	if _arm_l != null and _arm_r != null:
		_arm_l.rotation.x = -sin(_walk_phase) * 0.45
		_arm_r.rotation.x = sin(_walk_phase) * 0.45

	# Astro letí vedľa hráča
	var right: Vector3 = _fwd.cross(_up)
	var robot_goal: Vector3 = pos + _up * (2.3 + 0.2 * sin(_clock * 2.2)) + right * 1.7 - _fwd * 0.4
	_robot.transform = Transform3D(bs, _robot.position.lerp(robot_goal, 1.0 - exp(-3.0 * delta)))

	if not paused:
		# zobral hráč vzorku horniny?
		for i in samples.size():
			var smp: Dictionary = samples[i]
			if not bool(smp["taken"]) and _alt < 2.5 and _up.dot(smp["dir"]) > cos(1.4 / RADIUS):
				smp["taken"] = true
				var gone: Node3D = smp["node"]
				var tw = create_tween()
				tw.tween_property(gone, "scale", Vector3.ZERO, 0.3)
				tw.tween_callback(gone.queue_free)
				sample_collected.emit(i)
		# došiel hráč k niektorému majáku?
		for i in beacons.size():
			var bd: Vector3 = beacons[i]["dir"]
			var dist: float = acos(clampf(_up.dot(bd), -1.0, 1.0)) * RADIUS
			if dist < 2.0 and not bool(_inside[i]):
				_inside[i] = true
				_has_target = false
				fact_reached.emit(i)
			elif dist > 3.5:
				_inside[i] = false
		# opačná strana gule od rakety
		if not _antipode_done and _up.y < -0.93:
			_antipode_done = true
			antipode_reached.emit()

	# kamera ide za hráčom a je natočená podľa jeho "hore"
	var cam_goal: Vector3 = _up * (RADIUS + floor_h + _alt * 0.5 + 3.4) - _fwd * 9.5
	cam.position = cam.position.lerp(cam_goal, 1.0 - exp(-5.0 * delta))
	var look: Vector3 = pos + _up * 2.6
	if cam.position.distance_to(look) > 0.1:
		cam.look_at(to_global(look), _up)
