extends Node3D
# ---------------------------------------------------------------------------
# Surface – pristátie na povrchu planéty (verzia 0.3, Venuša, Merkúr a Mars).
# Vlastná kamera a prostredie, zem s kameňmi a krátermi, predmety pod
# otáznikmi. Raketa zosadne zhora, hráč kliká na otázniky a Astro
# vysvetľuje. Štít lode pomaly klesá; keď sa minie, loď sama
# odštartuje (žiadny trest). Všetky texty a rozmiestnenie otáznikov sú
# v data/planets/<id>.json pod kľúčom "landing". Vzhľad povrchu (farby, hmla,
# svetlo, počet kameňov a kráterov) je v "landing.look" – čo tam chýba,
# zostane ako na Venuši (konštanty nižšie).
#
# Použitie (main.gd): nastav landing, speech a ui, potom add_child().
# Po odštartovaní pošle signál finished.
# ---------------------------------------------------------------------------

signal finished

const UI = preload("res://scripts/ui.gd")
const Models = preload("res://scripts/models.gd")
const ROCKET_SCALE = 1.6
const ROCKET_AT = Vector3(3.3, 0.0, 0.0)
const CAM_POS = Vector3(0.0, 2.2, 9.0)
const CAM_LOOK = Vector3(0.0, 1.8, -6.0)
const START_HEIGHT = 28.0          # odkiaľ raketa zosadá
const SKY = Color(0.45, 0.25, 0.09)
const GROUND = Color(0.2, 0.15, 0.11)
const ROCK = Color(0.3, 0.25, 0.2)

var landing: Dictionary = {}       # obsah "landing" z JSON planéty
var _rock: Color = ROCK            # farba kameňov podľa "look"
var speech                         # bublina Astra (speech.gd)
var ui: Control                    # vrstva, do ktorej sa pridá rozhranie

var cam: Camera3D
var rocket: Node3D
var _flame: Node3D
var _rest_y: float = 0.45 * ROCKET_SCALE   # spodok rakety je 0.45 pod stredom modelu
var _phase: String = "landing"     # landing | explore | takeoff
var _shield: float = 1.0           # 1 = plný štít, 0 = prázdny
var _draining: bool = false
var _warned: bool = false
var _all_said: bool = false
var _time: float = 0.0
var _spots: Array = []             # [{pos, button, label, data}]
var _seen: Dictionary = {}
var _hud: Control
var _bar: ProgressBar
var _fill: StyleBoxFlat
var _count: Label


func _ready() -> void:
	_build_world()
	_build_rocket()
	_build_hud()
	_land()


# --- 3D svet ------------------------------------------------------------------

func _build_world() -> void:
	var look: Dictionary = landing.get("look", {})
	var sky: Color = _color(look, "sky", SKY)
	var ground_c: Color = _color(look, "ground", GROUND)
	_rock = _color(look, "rock", ROCK)
	var fog: float = float(look.get("fog", 0.018))

	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _color(look, "ambient", Color(1.0, 0.62, 0.3))
	env.ambient_light_energy = float(look.get("ambient_energy", 0.55))
	env.fog_enabled = fog > 0.0
	env.fog_light_color = sky
	env.fog_density = fog
	env.glow_enabled = bool(look.get("glow", false))
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 400.0
	cam.environment = env
	add_child(cam)
	cam.position = CAM_POS
	cam.look_at(CAM_LOOK, Vector3.UP)
	cam.make_current()

	# Slnko: na Venuši slabé svetlo cez oblaky, na Merkúre ostré s tieňmi
	var sun = DirectionalLight3D.new()
	sun.light_color = _color(look, "sun_color", Color(1.0, 0.72, 0.42))
	sun.light_energy = float(look.get("sun_energy", 0.7))
	sun.shadow_enabled = bool(look.get("shadows", false))
	sun.rotation_degrees = Vector3(-55, 25, 0)
	add_child(sun)

	var ground = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(600, 600)
	ground.mesh = pm
	ground.material_override = _material(ground_c)
	add_child(ground)

	# kamene (na Venuši ploché zvyšky stuhnutej lávy ako na fotkách Venery 9)
	var rng = RandomNumberGenerator.new()
	rng.seed = 1975
	for i in int(look.get("slabs", 90)):
		var p = Vector3(rng.randf_range(-34, 34), 0.0, rng.randf_range(-45, 6))
		if p.distance_to(ROCKET_AT) < 2.2:
			continue
		var r: float = rng.randf_range(0.3, 1.4)
		_slab(p, r, rng.randf_range(0.08, 0.25), rng.randf_range(0.5, 1.0), rng.randf() * TAU, _rock.darkened(rng.randf_range(0.0, 0.35)))

	# náhodné krátery (Merkúr)
	for i in int(look.get("craters", 0)):
		var c = Vector3(rng.randf_range(-45, 45), 0.0, rng.randf_range(-90, -4))
		if c.distance_to(ROCKET_AT) < 8.0 or (absf(c.x) < 6.0 and c.z > -12.0):
			continue
		_crater(c, rng.randf_range(1.0, 6.5), ground_c)

	# nízke kopce na obzore
	if bool(look.get("hills", true)):
		_cone(Vector3(45, 0, -110), 7.0, 40.0, 4.0, ground_c.lightened(0.05))
		_cone(Vector3(80, 0, -70), 5.0, 30.0, 3.0, ground_c.lightened(0.05))

	for s in landing.get("spots", []):
		_build_prop(s)
		# svetlo svieti zo smeru, kde je na oblohe nakreslené Slnko
		if str(s.get("prop", "")) == "sun":
			var from: Vector3 = _vec(s.get("pos", []))
			sun.look_at_from_position(from, Vector3.ZERO, Vector3.UP)


func _color(d: Dictionary, key: String, fallback: Color) -> Color:
	return Color(str(d[key])) if d.has(key) else fallback


func _material(color: Color) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	return mat


func _mesh(mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _material(color)
	mi.position = pos
	add_child(mi)
	return mi


# Plochý kameň: nízky mnohouholník, trochu natiahnutý do strany.
func _slab(p: Vector3, r: float, h: float, stretch: float, turn: float, color: Color) -> void:
	var m = CylinderMesh.new()
	m.radial_segments = 7
	m.rings = 1
	m.top_radius = r * 0.85
	m.bottom_radius = r
	m.height = h
	var mi = _mesh(m, color, p + Vector3(0, h * 0.5, 0))
	mi.scale = Vector3(1.0, 1.0, stretch)
	mi.rotation.y = turn


# Kráter: nízky val dookola a o niečo tmavšie dno.
func _crater(p: Vector3, r: float, color: Color) -> void:
	var rim = TorusMesh.new()
	rim.inner_radius = r
	rim.outer_radius = r * 1.3
	rim.rings = 32
	rim.ring_segments = 8
	var mi = _mesh(rim, color.lightened(0.08), p)
	mi.scale = Vector3(1.0, 0.35, 1.0)
	var bottom = CylinderMesh.new()
	bottom.top_radius = r
	bottom.bottom_radius = r
	bottom.height = 0.02
	bottom.radial_segments = 32
	_mesh(bottom, color.darkened(0.25), p + Vector3(0, 0.01, 0))


func _cone(base: Vector3, h: float, r_bottom: float, r_top: float, color: Color) -> void:
	var m = CylinderMesh.new()
	m.radial_segments = 24
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = h
	_mesh(m, color, base + Vector3(0, h * 0.5, 0))


# Predmet pod otáznikom (stojí na zemi pod jeho pozíciou).
func _build_prop(s: Dictionary) -> void:
	var p: Vector3 = _vec(s.get("pos", []))
	var base = Vector3(p.x, 0.0, p.z)
	match str(s.get("prop", "")):
		"rock":
			_slab(base, 1.5, 0.35, 0.7, 0.4, _rock)
		"crater":
			_crater(base, float(s.get("size", 3.0)), _rock)
		"ice":
			# malý kráter s bielou škvrnou v tieni veľkého balvana
			_crater(base, 1.8, _rock)
			var patch = CylinderMesh.new()
			patch.top_radius = 1.0
			patch.bottom_radius = 1.0
			patch.height = 0.04
			patch.radial_segments = 20
			_mesh(patch, Color(0.86, 0.92, 1.0), base + Vector3(0, 0.03, 0))
			var boulder = SphereMesh.new()
			boulder.radius = 1.1
			boulder.height = 2.2
			var bm = _mesh(boulder, _rock.darkened(0.1), base + Vector3(-1.9, 0.6, -1.6))
			bm.scale = Vector3(1.3, 1.0, 1.0)
		"rover":
			_rover(base)
		"pebbles":
			# oblé kamienky obrúsené vodou (Curiosity, 2012)
			var prng = RandomNumberGenerator.new()
			prng.seed = 2012
			for k in 16:
				var off = Vector3(prng.randf_range(-1.2, 1.2), 0.0, prng.randf_range(-0.8, 0.8))
				var pr: float = prng.randf_range(0.07, 0.17)
				var peb = SphereMesh.new()
				peb.radius = pr
				peb.height = pr * 1.2
				peb.radial_segments = 10
				peb.rings = 5
				_mesh(peb, _rock.lightened(prng.randf_range(0.0, 0.25)), base + off + Vector3(0, pr * 0.4, 0))
		"sun":
			# Slnko na oblohe – svietiaca guľa so žiarou okolo
			var r: float = float(s.get("size", 8.0))
			var ball = SphereMesh.new()
			ball.radius = r
			ball.height = r * 2.0
			var bmat = StandardMaterial3D.new()
			bmat.albedo_color = Color(0, 0, 0)
			bmat.emission_enabled = true
			bmat.emission = Color(1.0, 0.96, 0.85)
			bmat.emission_energy_multiplier = 3.0
			var ball_i = MeshInstance3D.new()
			ball_i.mesh = ball
			ball_i.material_override = bmat
			ball_i.position = p
			ball_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # stojí presne v smere svetla
			add_child(ball_i)
			var halo = SphereMesh.new()
			halo.radius = r * 1.6
			halo.height = r * 3.2
			var hmat = StandardMaterial3D.new()
			hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hmat.albedo_color = Color(1.0, 0.92, 0.7, 0.18)
			var halo_i = MeshInstance3D.new()
			halo_i.mesh = halo
			halo_i.material_override = hmat
			halo_i.position = p
			halo_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(halo_i)
		"volcano":
			var h: float = maxf(p.y - 3.0, 6.0)
			_cone(base, h, h * 2.4, h * 0.18, Color(0.17, 0.12, 0.09))
		"thermometer":
			var pole = CylinderMesh.new()
			pole.top_radius = 0.03
			pole.bottom_radius = 0.03
			pole.height = 1.2
			_mesh(pole, Color(0.6, 0.6, 0.65), base + Vector3(0, 0.6, 0))
			var tube = CylinderMesh.new()
			tube.top_radius = 0.06
			tube.bottom_radius = 0.06
			tube.height = 0.6
			_mesh(tube, Color(0.95, 0.95, 1.0), base + Vector3(0.1, 1.15, 0))
			var bulb = SphereMesh.new()
			bulb.radius = 0.1
			bulb.height = 0.2
			_mesh(bulb, Color(0.9, 0.15, 0.1), base + Vector3(0.1, 0.85, 0))
		"gauge":
			var post = CylinderMesh.new()
			post.top_radius = 0.04
			post.bottom_radius = 0.04
			post.height = 1.3
			_mesh(post, Color(0.6, 0.6, 0.65), base + Vector3(0, 0.65, 0))
			var face = CylinderMesh.new()
			face.top_radius = 0.28
			face.bottom_radius = 0.28
			face.height = 0.06
			var fm = _mesh(face, Color(0.95, 0.95, 1.0), base + Vector3(0, 1.45, 0))
			fm.rotation_degrees = Vector3(90, 0, 0)    # ciferník otočený ku kamere
			var needle = BoxMesh.new()
			needle.size = Vector3(0.03, 0.22, 0.02)
			var nm = _mesh(needle, Color(0.9, 0.15, 0.1), base + Vector3(0.06, 1.48, 0.05))
			nm.rotation_degrees = Vector3(0, 0, -50)   # ručička skoro na konci stupnice


# Rover s plochým telom, šiestimi kolesami a stožiarom s kamerou (ako Curiosity a Perseverance).
func _rover(p: Vector3) -> void:
	var white = Color(0.88, 0.88, 0.85)
	var grey = Color(0.35, 0.35, 0.38)
	var body = BoxMesh.new()
	body.size = Vector3(1.7, 0.45, 1.1)
	_mesh(body, white, p + Vector3(0, 0.8, 0))
	for wx in [-0.7, 0.0, 0.7]:
		for wz in [-0.62, 0.62]:
			var wheel = CylinderMesh.new()
			wheel.top_radius = 0.22
			wheel.bottom_radius = 0.22
			wheel.height = 0.16
			wheel.radial_segments = 14
			var wm = _mesh(wheel, grey, p + Vector3(wx, 0.22, wz))
			wm.rotation_degrees = Vector3(90, 0, 0)
	var mast = CylinderMesh.new()
	mast.top_radius = 0.05
	mast.bottom_radius = 0.05
	mast.height = 1.0
	_mesh(mast, white, p + Vector3(0.55, 1.5, 0.3))
	var head = BoxMesh.new()
	head.size = Vector3(0.22, 0.2, 0.36)
	_mesh(head, white, p + Vector3(0.55, 2.05, 0.3))
	var arm = BoxMesh.new()
	arm.size = Vector3(0.7, 0.08, 0.08)
	_mesh(arm, grey, p + Vector3(1.15, 0.75, 0.0))


func _vec(a) -> Vector3:
	if a is Array and a.size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3.ZERO


func _build_rocket() -> void:
	rocket = Models.rocket(Color(0.9, 0.22, 0.27))     # špic nahor (+Y)
	rocket.scale = Vector3.ONE * ROCKET_SCALE
	rocket.position = ROCKET_AT + Vector3(0, START_HEIGHT, 0)
	add_child(rocket)
	_flame = rocket.get_node_or_null("Flame") as Node3D


# --- rozhranie: štít lode, Odštartovať, otázniky -----------------------------

func _build_hud() -> void:
	_hud = Control.new()
	UI.full_rect(_hud, true)
	_hud.visible = false
	ui.add_child(_hud)

	for s in landing.get("spots", []):
		var b = UI.button("?", "primary", 22)
		b.custom_minimum_size = Vector2(46, 46)
		b.pressed.connect(_on_spot.bind(_spots.size()))
		_hud.add_child(b)
		var l = UI.label(str(s.get("title", "")), 14, UI.TEXT, true)
		l.add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0.45), 10, Color(0, 0, 0, 0), 0, 6))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.visible = false
		_hud.add_child(l)
		_spots.append({"pos": _vec(s.get("pos", [])), "button": b, "label": l, "data": s})

	var launch = UI.button(Game.t("launch"), "primary", 16)
	launch.position = Vector2(20, 20)
	launch.pressed.connect(_take_off.bind(false))
	_hud.add_child(launch)

	var panel = PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -300
	panel.offset_right = -20
	panel.offset_top = 20
	_hud.add_child(panel)
	var vb = UI.vbox(8)
	panel.add_child(vb)
	vb.add_child(UI.label(Game.t("shield"), 13, UI.CYAN, true))
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.value = 1.0
	_bar.custom_minimum_size = Vector2(0, 18)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_stylebox_override("background", UI.box(Color(1, 1, 1, 0.12), 9))
	_fill = UI.box(UI.CYAN, 9)
	_bar.add_theme_stylebox_override("fill", _fill)
	vb.add_child(_bar)
	_count = UI.label("", 14, UI.MUTED)
	vb.add_child(_count)
	_update_count()


func _update_count() -> void:
	_count.text = Game.t("spots_seen", {"n": _seen.size(), "total": _spots.size()})


func _on_spot(i: int) -> void:
	if _phase != "explore":
		return
	_draining = true
	var sp: Dictionary = _spots[i]
	if not _seen.has(i):
		_seen[i] = true
		UI.paint(sp["button"], UI.GREEN, UI.BG)
		sp["label"].visible = true
		_update_count()
	var lines: Array = sp["data"].get("text", [])
	speech.say(lines, _after_spot)


func _after_spot() -> void:
	if _seen.size() == _spots.size() and not _all_said and _phase == "explore":
		_all_said = true
		speech.hint(str(landing.get("all_done", "")))


# --- pristátie a štart ----------------------------------------------------------

func _land() -> void:
	_phase = "landing"
	speech.clear()
	if _flame != null:
		_flame.visible = true
	var tw = create_tween()
	tw.tween_property(rocket, "position:y", _rest_y, 4.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_landed)


func _landed() -> void:
	if _flame != null:
		_flame.visible = false
	_phase = "explore"
	_hud.visible = true
	speech.say(landing.get("intro", []), _start_shield)


func _start_shield() -> void:
	_draining = true


# auto = štít sa minul a loď štartuje sama
func _take_off(auto: bool) -> void:
	if _phase != "explore":
		return
	_phase = "takeoff"
	_hud.visible = false
	if auto:
		speech.hint(str(landing.get("empty", "")))
	else:
		speech.clear()
	var tw = create_tween()
	tw.tween_interval(3.0 if auto else 0.3)
	tw.tween_callback(_flame_on)
	tw.tween_interval(0.6)
	tw.tween_property(rocket, "position:y", START_HEIGHT + 12.0, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(finished.emit)


func _flame_on() -> void:
	if _flame != null:
		_flame.visible = true


func _process(delta: float) -> void:
	_time += delta
	# kamera sa pri pristátí a štarte díva za raketou, inak sa jemne pohupuje
	var follow: float = clampf((rocket.position.y - _rest_y) / 14.0, 0.0, 1.0) * 0.7
	var look: Vector3 = CAM_LOOK.lerp(rocket.position + Vector3(0, 1.0, 0), follow)
	cam.position = CAM_POS + Vector3(sin(_time * 0.3) * 0.15, sin(_time * 0.5) * 0.05, 0.0)
	cam.look_at(look, Vector3.UP)
	if _flame != null and _flame.visible:
		_flame.scale = Vector3(1.0, randf_range(0.85, 1.25), 1.0)

	if _phase != "explore":
		return
	for i in _spots.size():
		var sp: Dictionary = _spots[i]
		var b: Button = sp["button"]
		var l: Label = sp["label"]
		var p: Vector3 = sp["pos"]
		var vis: bool = not cam.is_position_behind(p)
		b.visible = vis
		l.visible = vis and _seen.has(i)
		if vis:
			var c: Vector2 = cam.unproject_position(p) + Vector2(0.0, sin(_time * 2.5 + i) * 4.0)
			b.size = b.get_combined_minimum_size()
			b.position = c - b.size * 0.5
			l.size = l.get_combined_minimum_size()
			l.position = c + Vector2(-l.size.x * 0.5, b.size.y * 0.5 + 6.0)

	if _draining:
		_shield = maxf(_shield - delta / maxf(float(landing.get("duration", 150.0)), 1.0), 0.0)
		_bar.value = _shield
		if not _warned and _shield <= float(landing.get("warn_at", 0.2)):
			_warned = true
			_fill.bg_color = UI.YELLOW
			speech.hint(str(landing.get("warn", "")))
		if _shield <= 0.0:
			_take_off(true)
