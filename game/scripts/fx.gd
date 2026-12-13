extends RefCounted
# ---------------------------------------------------------------------------
# Fx – vizuálne efekty: žiara atmosféry, žiara Slnka, oblaky, prstence
# s textúrou a hviezdne pozadie. Skripty hry si ich tu len "objednajú".
#
# Vzhľad sa dá meniť bez programovania:
#   assets/art/ui/space.png               hviezdne pozadie (2048 x 1024)
#   assets/art/planets/<id>_rings.png     prstence (zľava vnútorný okraj)
#   assets/art/planets/<id>_clouds.png    oblaky (priehľadné pozadie)
#   "atmosphere": "66aaff" v data/bodies.json – farba žiary okolo planéty
# Ak obrázok chýba, efekt sa vynechá alebo sa nakreslí jednoducho z kódu.
# ---------------------------------------------------------------------------

const Art = preload("res://scripts/art.gd")

# Žiara na okraji planéty. Slnko je v strede sveta (0, 0, 0), preto je žiara
# na dennej strane silnejšia ako na nočnej.
const ATMO_SHADER = """
shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.4, 0.65, 1.0, 1.0);
uniform float edge = 0.45;
uniform float strength = 1.0;
varying float lit;
void vertex() {
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 center = MODEL_MATRIX[3].xyz;
	lit = dot(wn, normalize(-center));
}
void fragment() {
	float d = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float f = pow(clamp(d / edge, 0.0, 1.0), 2.5);
	float day = mix(0.18, 1.0, smoothstep(-0.35, 0.45, lit));
	ALBEDO = tint.rgb * strength * day;
	ALPHA = f;
}
"""

static var _atmo_shader: Shader = null


static func atmosphere(radius: float, color: Color, strength: float = 1.0, thickness: float = 1.14) -> MeshInstance3D:
	if _atmo_shader == null:
		_atmo_shader = Shader.new()
		_atmo_shader.code = ATMO_SHADER
	var mesh = SphereMesh.new()
	mesh.radius = radius * thickness
	mesh.height = radius * thickness * 2.0
	mesh.radial_segments = 64
	mesh.rings = 32
	var mat = ShaderMaterial.new()
	mat.shader = _atmo_shader
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("edge", sqrt(1.0 - 1.0 / (thickness * thickness)))
	mat.set_shader_parameter("strength", strength)
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	return mi


# Mäkká žiara otočená vždy ku kamere (koróna Slnka).
static func glow(size: float, color: Color) -> MeshInstance3D:
	var grad = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.22, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(color.r, color.g, color.b, 1.0), Color(color.r, color.g, color.b, 0.55),
		Color(color.r, color.g * 0.8, color.b * 0.6, 0.16), Color(color.r, color.g * 0.6, color.b * 0.4, 0.0)])
	var tex = GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var quad = QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = tex
	mat.disable_fog = true
	var mi = MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	return mi


# Vrstva oblakov tesne nad povrchom planéty.
static func clouds(radius: float, tex: Texture2D) -> MeshInstance3D:
	var mesh = SphereMesh.new()
	mesh.radius = radius * 1.02
	mesh.height = radius * 2.04
	mesh.radial_segments = 64
	mesh.rings = 32
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = tex
	mat.roughness = 1.0
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	return mi


# Prstence ako plochý disk s textúrou. "specs" sú pásy z bodies.json
# ({inner, outer, color, alpha}); ak grafik dodá vlastný pásik, použije sa ten.
static func rings(radius: float, specs: Array, custom: Texture2D) -> MeshInstance3D:
	var lo: float = 1e9
	var hi: float = 0.0
	for s in specs:
		lo = minf(lo, float(s.get("inner", 1.4)))
		hi = maxf(hi, float(s.get("outer", 2.0)))
	var tex: Texture2D = custom
	if tex == null:
		var img = Image.create(256, 4, false, Image.FORMAT_RGBA8)
		for x in 256:
			var rho: float = lo + (hi - lo) * (float(x) + 0.5) / 256.0
			var c = Color(0, 0, 0, 0)
			for s in specs:
				if rho >= float(s.get("inner", 1.4)) and rho <= float(s.get("outer", 2.0)):
					c = Color(str(s.get("color", "dddddd")))
					c.a = float(s.get("alpha", 0.7)) * (0.8 + 0.2 * sin(rho * 140.0))
			for y in 4:
				img.set_pixel(x, y, c)
		tex = ImageTexture.create_from_image(img)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 160
	for i in n:
		var a0: float = TAU * float(i) / float(n)
		var a1: float = TAU * float(i + 1) / float(n)
		var d0 = Vector3(cos(a0), 0.0, sin(a0))
		var d1 = Vector3(cos(a1), 0.0, sin(a1))
		var quad: Array = [[d0 * lo, 0.0], [d0 * hi, 1.0], [d1 * hi, 1.0], [d0 * lo, 0.0], [d1 * hi, 1.0], [d1 * lo, 0.0]]
		for v in quad:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(float(v[1]), 0.5))
			st.add_vertex(v[0] * radius)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = tex
	mat.texture_repeat = false
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


# Hviezdne pozadie: veľká guľa s obrázkom na vnútornej strane.
# Vráti null, ak obrázok assets/art/ui/space.png chýba.
static func sky(radius: float, brightness: float = 1.0) -> MeshInstance3D:
	var tex: Texture2D = Art.texture("ui/space")
	if tex == null:
		return null
	var mesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 48
	mesh.rings = 24
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_FRONT
	mat.albedo_texture = tex
	mat.albedo_color = Color(brightness, brightness, brightness)
	mat.disable_fog = true
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	return mi


# Obloha s prechodom farieb pre svety s atmosférou (Venuša, Mars, Titan).
# Pri obzore je svetlejšia, v zenite tmavšia, okolo Slnka žiari a na nočnej
# strane stmavne. Hra jej každú snímku povie, kde má hráč "hore" (up_dir)
# a koľko je dňa (day).
const DOME_SHADER = """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;
uniform vec3 up_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec4 zenith : source_color = vec4(0.2, 0.3, 0.6, 1.0);
uniform vec4 horizon : source_color = vec4(0.7, 0.8, 1.0, 1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.95, 0.8, 0.6);
uniform float glow_power = 30.0;
uniform float day = 1.0;
uniform sampler2D haze : repeat_enable;
varying vec3 dir;
void vertex() {
	dir = VERTEX;
}
void fragment() {
	vec3 d = normalize(dir);
	float h = dot(d, up_dir);
	vec3 col = mix(horizon.rgb, zenith.rgb, smoothstep(-0.05, 0.75, h));
	float n = texture(haze, vec2(atan(d.z, d.x) / 6.28318 * 2.0, d.y * 1.2)).r;
	col = mix(col, horizon.rgb * 1.12, smoothstep(0.45, 0.8, n) * 0.4);
	float s = max(dot(d, sun_dir), 0.0);
	col += glow.rgb * glow.a * (pow(s, glow_power) + 0.3 * pow(s, 4.0));
	ALBEDO = col * mix(0.12, 1.0, day);
}
"""


static func sky_dome(radius: float, zenith: Color, horizon: Color, sun_dir: Vector3, glow_color: Color, glow_power: float) -> MeshInstance3D:
	var shader = Shader.new()
	shader.code = DOME_SHADER
	var noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.008
	noise.fractal_octaves = 4
	var haze = NoiseTexture2D.new()
	haze.width = 256
	haze.height = 256
	haze.seamless = true
	haze.noise = noise
	var mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("zenith", zenith)
	mat.set_shader_parameter("horizon", horizon)
	mat.set_shader_parameter("sun_dir", sun_dir)
	mat.set_shader_parameter("glow", glow_color)
	mat.set_shader_parameter("glow_power", glow_power)
	mat.set_shader_parameter("haze", haze)
	var mesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 48
	mesh.rings = 24
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	return mi
