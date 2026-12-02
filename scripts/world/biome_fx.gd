class_name BiomeFx
extends Node3D
## 바이옴 연출(docs/biome_fx.md): 그 땅의 공기(입자층), 빛과 색(안개·색 보정·빛 번짐), 처음 들어설 때의 검은 띠와 가장자리 물들임.
## 규칙과 무관한 화면만이다(Rules·state_hash 안 바뀜). 꾸밈 랜덤은 GPU 입자의 자체 시드뿐이다. 값은 BiomeLooks 한 곳.
##
## 쓰는 법(장면): fx = BiomeFx.attach(self, camera, env) → 바이옴이 바뀌면 fx.set_biome(id, 처음인가) → _process에서 fx.update(delta, 영주 위치, 밤 0~1).
##
## ---- 환경 값 섞기(장면이 이미 바꾸는 값을 덮어쓰지 않는다) ----
## 장면(field.gd의 낮밤·날씨·늪 안개, past.gd의 땅빛)은 env 값을 처음부터 다시 쓰기도 하고(field) 지금 값에서 lerp하기도 한다(past).
## 둘 다 맞게 하려고 한 프레임을 세 토막으로 나눈다.
##  1. 앞(_Pre 노드, process_priority·process_physics_priority = -1000): env 값이 지난 프레임에 BiomeFx가 쓴 값(_written) 그대로면
##     장면 값(_base)으로 되돌려 놓는다. 그래서 장면은 늘 BiomeFx가 얹기 전의 제 값을 보고 다시 쓰거나 lerp한다.
##  2. 장면이 평소대로 _physics_process·_process에서 값을 쓴다(쓰지 않아도 된다).
##  3. 뒤(BiomeFx._process, process_priority = 1000): 지금 env 값을 장면 값(_base)으로 읽고, 그 위에 바이옴 값을 곱하거나 섞어 쓴다(_written).
##     안개 짙기·색 보정(밝기·대비·채도)·빛 번짐 세기는 곱하고, 안개 빛깔은 장면 안개의 밝기를 지킨 채 빛깔만 fog_mix만큼 바이옴 쪽으로 옮긴다.
## 바이옴이 바뀌면 이 바이옴 값(_cur)을 BiomeLooks.BLEND(2.5초)에 걸쳐 새 표 쪽으로 옮긴다.
## BiomeFx가 혼자 갖는 값: adjustment_color_correction(색 등급 곡선, lo/hi)과 glow_map(빛 번짐 빛깔). 장면은 이 둘을 쓰지 않는다.
## 웹판(Juice.web())은 입자 수를 BiomeLooks.WEB_KEEP로 줄이고 흔들림·큰 판(heavy)·빛 번짐 빛깔을 끈다.

const KEYS_F: Array[StringName] = [&"fog_density", &"adjustment_brightness", &"adjustment_contrast", &"adjustment_saturation", &"glow_intensity"]
const KEY_FOG: StringName = &"fog_light_color"

var _cam: Camera3D
var _env: Environment
var _id: StringName = &""
var _focus: Vector3 = Vector3.ZERO
var _has_focus: bool = false
var _night: float = 0.0
var _web: bool = false

var _from: Dictionary = {}     ## 섞기 시작할 때의 바이옴 값
var _to: Dictionary = {}       ## 목표 바이옴 값
var _cur: Dictionary = {}      ## 지금 얹는 값
var _blend_t: float = 1.0      ## 0~1

var _layers: Array[Dictionary] = []   ## {node, mat, col, when, id, w}
var _base: Dictionary = {}
var _written: Dictionary = {}
var _grade: Gradient
var _grade_tex: GradientTexture1D
var _glow_img: Image
var _glow_tex: ImageTexture

var _ui: CanvasLayer
var _bar_top: ColorRect
var _bar_bot: ColorRect
var _edge: ColorRect
var _edge_mat: ShaderMaterial
var _intro_t: float = -1.0


## 장면에 붙이고 돌려준다. camera는 입자층이 따라갈 곳(update가 focus를 주기 전까지), env는 장면의 Environment.
static func attach(scene: Node3D, camera: Camera3D, env: Environment) -> BiomeFx:
	var f := BiomeFx.new()
	f.name = "BiomeFx"
	f._cam = camera
	f._env = env
	f._web = Juice.web()
	f.process_priority = 1000
	scene.add_child(f)
	var pre := _Pre.new()
	pre.fx = f
	pre.name = "BiomeFxPre"
	pre.process_priority = -1000
	pre.process_physics_priority = -1000
	scene.add_child(pre)
	f._build()
	return f


## 앞 토막: 장면이 값을 쓰기 전에 BiomeFx가 얹은 값을 걷는다.
class _Pre extends Node:
	var fx: BiomeFx

	func _physics_process(_d: float) -> void:
		if is_instance_valid(fx):
			fx._restore()

	func _process(_d: float) -> void:
		if is_instance_valid(fx):
			fx._restore()


func _build() -> void:
	_grade = Gradient.new()
	_grade.offsets = PackedFloat32Array([0.0, 1.0])
	_grade.colors = PackedColorArray([Color.BLACK, Color.WHITE])
	_grade_tex = GradientTexture1D.new()
	_grade_tex.width = 128
	_grade_tex.gradient = _grade
	_glow_img = Image.create(2, 2, false, Image.FORMAT_RGB8)
	_glow_img.fill(Color.WHITE)
	_glow_tex = ImageTexture.create_from_image(_glow_img)
	if _env:
		_env.adjustment_enabled = true
		_env.adjustment_color_correction = _grade_tex
		if not _web:
			_env.glow_map = _glow_tex
			_env.glow_map_strength = 0.0
	_build_ui()


# ======================= 약속 =======================

## 바이옴을 바꾼다. first면 처음 들어선 연출(검은 띠·가장자리 물들임)까지. 같은 바이옴이면 first일 때만 연출을 다시 튼다.
func set_biome(id: StringName, first: bool) -> void:
	if not BiomeLooks.LOOKS.has(id):
		push_warning("BiomeFx: 모르는 바이옴 %s" % id)
		id = BiomeLooks.DEFAULT
	if first:
		_play_intro(BiomeLooks.get_look(id))
	if id == _id:
		return
	var fresh: bool = _id == &""
	_id = id
	var L: Dictionary = BiomeLooks.get_look(id)
	_to = _numeric(L)
	_from = _cur.duplicate() if not _cur.is_empty() else _to.duplicate()
	_blend_t = 1.0 if fresh else 0.0
	if fresh:
		_cur = _to.duplicate()
	_spawn_layers(id, L, fresh)
	_update_maps()


## 장면 _process에서. focus = 영주 월드 위치, night 0(낮)~1(밤).
func update(_delta: float, focus: Vector3, night: float) -> void:
	_focus = focus
	_has_focus = true
	_night = clampf(night, 0.0, 1.0)


## 섞기와 입자 켜짐을 바로 끝낸다(갤러리·장면 처음 열 때).
func snap() -> void:
	_blend_t = 1.0
	_cur = _to.duplicate()
	for L in _layers:
		L.w = _layer_target(L)
		_apply_layer(L)
	_update_maps()


func biome() -> StringName:
	return _id


# ======================= 입자층 =======================

func _spawn_layers(id: StringName, L: Dictionary, fresh: bool) -> void:
	for spec in L.get("air", []):
		if _web and spec.get("heavy", false):
			continue
		var p := _make_layer(spec)
		var rec := {"node": p, "mat": p.draw_pass_1.surface_get_material(0), "col": spec.col, "when": spec.get("when", &"all"), "id": id, "w": 0.0}
		if fresh:
			rec.w = _layer_target(rec)
		_layers.append(rec)
		_apply_layer(rec)


func _make_layer(s: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var n: int = int(s.n)
	if _web:
		n = maxi(1, int(round(n * BiomeLooks.WEB_KEEP)))
	p.amount = n
	p.lifetime = float(s.life)
	p.preprocess = float(s.life)
	p.randomness = 0.3
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0, float(s.y), 0)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = (s.box as Vector3) * BiomeLooks.BOX_MUL
	var v: Vector3 = s.vel
	var sp: float = v.length()
	m.direction = v / sp if sp > 0.001 else Vector3.UP
	m.spread = float(s.spread)
	var jit: float = float(s.jit)
	m.initial_velocity_min = sp * (1.0 - jit)
	m.initial_velocity_max = sp * (1.0 + jit)
	m.gravity = Vector3(0, -float(s.grav), 0)
	m.scale_min = (s.scale as Vector2).x
	m.scale_max = (s.scale as Vector2).y
	var spin: float = float(s.spin)
	if spin >= 20.0 and not s.get("fixed", false):   # 안개 판(느린 돌기)은 눕힌 채로 둔다: 돌리면 세로 기둥이 된다
		m.angle_min = -180.0
		m.angle_max = 180.0
		m.angular_velocity_min = -spin
		m.angular_velocity_max = spin
	var turb: float = float(s.turb)
	if turb > 0.0 and not _web:
		m.turbulence_enabled = true
		m.turbulence_noise_strength = 1.0
		m.turbulence_noise_scale = 4.0
		m.turbulence_noise_speed_random = 0.4
		m.turbulence_influence_min = 0.03 * turb
		m.turbulence_influence_max = 0.09 * turb
	var ramp := Gradient.new()
	var pulse: int = int(s.get("pulse", 0))
	if pulse <= 1:
		ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.78, 1.0])
		ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	else:
		var offs := PackedFloat32Array([0.0])
		var cols := PackedColorArray([Color(1, 1, 1, 0)])
		for i in pulse:
			var a: float = (i + 0.5) / pulse
			var b: float = (i + 1.0) / pulse
			offs.append(a)
			cols.append(Color(1, 1, 1, 1))
			if i < pulse - 1:
				offs.append(b)
				cols.append(Color(1, 1, 1, 0.15))
		offs.append(1.0)
		cols.append(Color(1, 1, 1, 0))
		ramp.offsets = offs
		ramp.colors = cols
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	m.color_ramp = rt
	p.process_material = m
	var q := QuadMesh.new()
	var kind: StringName = s.tex
	q.size = ASPECT.get(kind, Vector2.ONE) * float(s.size) * (BiomeLooks.SIZE_MUL if float(s.size) < 1.0 else 1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _tex(kind)
	mat.albedo_color = s.col
	mat.disable_receive_shadows = true
	mat.no_depth_test = false
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA   # 카메라 코앞의 흐린 덩어리가 화면을 가리지 않게
	mat.distance_fade_min_distance = BiomeLooks.NEAR_FADE.x
	mat.distance_fade_max_distance = BiomeLooks.NEAR_FADE.y
	if s.get("fixed", false):
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.billboard_keep_scale = true
	else:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if s.get("add", false):
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if float(s.size) >= 2.0:
		mat.proximity_fade_enabled = not _web   # 큰 안개 판이 땅·벽과 만나는 곳이 칼같이 잘리지 않게
		mat.proximity_fade_distance = 1.5
	q.material = mat
	p.draw_pass_1 = q
	add_child(p)
	return p


const ASPECT: Dictionary = {
	&"streak": Vector2(0.03, 1.0), &"drop": Vector2(0.22, 1.0), &"shaft": Vector2(1.8, 14.0),
	&"feather": Vector2(0.5, 1.0), &"leaf": Vector2(1.0, 0.6), &"wisp": Vector2(1.0, 0.45), &"shard": Vector2(0.6, 1.0),
}


func _layer_target(L: Dictionary) -> float:
	if L.id != _id:
		return 0.0
	match L.when:
		&"day":
			return lerpf(1.0, BiomeLooks.NIGHT_DAY_KEEP, _night)
		&"night":
			return _night
	return 1.0


func _apply_layer(L: Dictionary) -> void:
	var c: Color = L.col
	(L.mat as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, c.a * L.w)
	var p: GPUParticles3D = L.node
	var on: bool = L.w > 0.002
	if p.emitting != on:
		p.emitting = on
	p.amount_ratio = clampf(L.w * 1.5, 0.05, 1.0)


func _tick_layers(delta: float) -> void:
	var step: float = delta / BiomeLooks.FADE_TIME
	var gone: Array[Dictionary] = []
	for L in _layers:
		var t: float = _layer_target(L)
		var w: float = move_toward(float(L.w), t, step)
		if not is_equal_approx(w, float(L.w)):
			L.w = w
			_apply_layer(L)
		if L.id != _id and w <= 0.0:
			gone.append(L)
	for L in gone:
		(L.node as Node).queue_free()
		_layers.erase(L)


# ======================= 입자 모양(코드로 만든 작은 텍스처) =======================

static var _texes: Dictionary = {}


static func _tex(kind: StringName) -> Texture2D:
	if _texes.has(kind):
		return _texes[kind]
	var n: int = 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.06
	for y in n:
		for x in n:
			var u: float = (x + 0.5) / n * 2.0 - 1.0
			var v: float = (y + 0.5) / n * 2.0 - 1.0
			var r: float = sqrt(u * u + v * v)
			var a: float = 0.0
			var lum: float = 1.0
			match kind:
				&"dot":
					a = pow(clampf(1.0 - r, 0.0, 1.0), 1.8)
				&"mote":
					a = pow(clampf(1.0 - r, 0.0, 1.0), 2.5) * (0.7 + 0.3 * noise.get_noise_2d(x * 2.0, y * 2.0))
				&"spark":
					a = clampf(pow(clampf(1.0 - r, 0.0, 1.0), 3.0) + exp(-r * r * 40.0), 0.0, 1.0)
					lum = 1.0
				&"flake":
					a = smoothstep(0.85, 0.45, r)
				&"ash":
					# 가장자리가 들쭉날쭉한 재 조각: 잡음으로 테두리를 깎고 속은 조금 얼룩
					var edge: float = 0.62 + 0.3 * noise.get_noise_2d(x * 3.0 + 40.0, y * 3.0)
					a = smoothstep(edge, edge - 0.18, r * (1.0 + 0.35 * absf(u)))
					lum = 0.8 + 0.2 * noise.get_noise_2d(x * 5.0, y * 5.0 + 9.0)
				&"wisp":
					var nn: float = noise.get_noise_2d(x * 1.3, y * 2.6) * 0.5 + 0.5
					var fall: float = clampf(1.0 - sqrt(u * u + v * v * 3.2), 0.0, 1.0)
					a = clampf(pow(fall, 1.4) * (0.35 + 0.9 * nn), 0.0, 1.0)
				&"streak", &"drop":
					var w: float = clampf(1.0 - absf(u) * 1.2, 0.0, 1.0)
					var lenf: float = smoothstep(-1.0, -0.4, v) * smoothstep(1.0, 0.6, v) if kind == &"streak" else smoothstep(-1.0, 0.2, v) * smoothstep(1.0, 0.75, v)
					a = w * w * lenf
				&"shaft":
					var w2: float = pow(clampf(1.0 - absf(u), 0.0, 1.0), 2.0)
					a = w2 * smoothstep(-1.0, -0.3, v) * smoothstep(1.0, 0.2, v)
				&"leaf":
					# 끝이 뾰족한 잎(가로로 길다): 폭이 사인꼴로 줄고, 가운데 잎맥과 짧은 꼭지
					var uu: float = u / 0.92
					var hw: float = 0.4 * pow(clampf(sin(PI * (uu + 1.0) * 0.5), 0.0, 1.0), 0.85) * (1.0 - 0.2 * uu)
					a = smoothstep(hw, hw - 0.07, absf(v)) if absf(uu) < 1.0 else 0.0
					var stem: float = (1.0 - smoothstep(0.015, 0.045, absf(v))) * (1.0 if u < -0.9 else 0.0)
					a = maxf(a, stem)
					lum = 0.8 + 0.25 * (1.0 - smoothstep(0.0, 0.04, absf(v))) + 0.1 * u
				&"feather":
					# 깃대와 비스듬한 깃가지, 끝이 성기다
					var span: float = (1.0 - absf(v)) * 0.75 + 0.1
					var vane: float = smoothstep(span, span - 0.15, absf(u))
					var barbs: float = 0.75 + 0.25 * sin((v + absf(u) * 0.8) * 46.0)
					var shaft2: float = 1.0 - smoothstep(0.02, 0.06, absf(u))
					a = clampf(vane * barbs * smoothstep(1.0, 0.7, v) + shaft2 * smoothstep(1.0, 0.9, absf(v)), 0.0, 1.0)
					lum = 0.9 + 0.3 * shaft2
				&"shard":
					var d: float = absf(u) / 0.55 + absf(v)
					a = smoothstep(1.0, 0.86, d)
					lum = 0.65 + 0.35 * clampf(1.0 - absf(u - v * 0.3) * 2.2, 0.0, 1.0) + exp(-r * r * 20.0) * 0.4
			img.set_pixel(x, y, Color(lum, lum, lum, clampf(a, 0.0, 1.0)))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_texes[kind] = t
	return t


# ======================= 빛과 색 =======================

func _numeric(L: Dictionary) -> Dictionary:
	return {
		"fog": L.fog, "fog_mix": float(L.fog_mix), "fog_mul": float(L.fog_mul),
		"bright": float(L.bright), "contrast": float(L.contrast), "sat": float(L.sat),
		"lo": L.lo, "hi": L.hi, "glow": L.glow, "glow_mul": float(L.glow_mul),
	}


func _tick_blend(delta: float) -> bool:
	if _blend_t >= 1.0:
		return false
	_blend_t = minf(1.0, _blend_t + delta / BiomeLooks.BLEND)
	var k: float = smoothstep(0.0, 1.0, _blend_t)
	for key in _to:
		var a = _from[key]
		var b = _to[key]
		if a is Color:
			_cur[key] = (a as Color).lerp(b, k)
		else:
			_cur[key] = lerpf(float(a), float(b), k)
	return true


func _update_maps() -> void:
	if _cur.is_empty():
		return
	var lo: Color = _cur.lo
	var hi: Color = _cur.hi
	_grade.colors = PackedColorArray([Color(lo.r, lo.g, lo.b), Color(hi.r, hi.g, hi.b)])
	if not _web:
		_glow_img.fill(_cur.glow)
		_glow_tex.update(_glow_img)


## 앞 토막(_Pre): 지난 프레임에 쓴 값이 그대로면 장면 값으로 되돌린다.
func _restore() -> void:
	if _env == null or _written.is_empty():
		return
	for key in _written:
		if _env.get(key) == _written[key]:
			_env.set(key, _base[key])


## 뒤 토막: 지금 env 값을 장면 값으로 보고 바이옴 값을 얹는다.
func _apply_env() -> void:
	if _env == null or _cur.is_empty():
		return
	for key in KEYS_F:
		_base[key] = _env.get(key)
	_base[KEY_FOG] = _env.fog_light_color
	var base_fog: Color = _base[KEY_FOG]
	var want: Color = _cur.fog
	var lb: float = base_fog.get_luminance()
	var lw: float = maxf(want.get_luminance(), 0.001)
	var tinted: Color = Color(want.r * lb / lw, want.g * lb / lw, want.b * lb / lw)
	_env.fog_light_color = base_fog.lerp(tinted, float(_cur.fog_mix))
	_env.fog_density = float(_base.fog_density) * float(_cur.fog_mul)
	_env.adjustment_brightness = float(_base.adjustment_brightness) * float(_cur.bright)
	_env.adjustment_contrast = float(_base.adjustment_contrast) * float(_cur.contrast)
	_env.adjustment_saturation = float(_base.adjustment_saturation) * float(_cur.sat)
	_env.glow_intensity = float(_base.glow_intensity) * float(_cur.glow_mul)
	if not _web:
		_env.glow_map_strength = 0.55
	for key in KEYS_F:
		_written[key] = _env.get(key)
	_written[KEY_FOG] = _env.fog_light_color


func _process(delta: float) -> void:
	# 입자층의 가운데: 영주와 카메라 사이(카메라 쪽으로 CAM_PULL만큼). 높이는 영주 발.
	var at: Vector3 = _focus
	if _cam:
		var c: Vector3 = _cam.global_position
		if not _has_focus:
			at = Vector3(c.x, 0.0, c.z)
		else:
			at = Vector3(lerpf(_focus.x, c.x, BiomeLooks.CAM_PULL), _focus.y, lerpf(_focus.z, c.z, BiomeLooks.CAM_PULL))
	global_position = at
	if _tick_blend(delta):
		_update_maps()
	_tick_layers(delta)
	_apply_env()
	_tick_intro(delta)


func _exit_tree() -> void:
	# 장면이 바뀌면 env는 장면과 같이 사라지지만, 같은 env를 다시 쓰는 경우를 위해 걷어 둔다
	_restore()


# ======================= 처음 들어설 때 =======================

const EDGE_SHADER: String = """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.4, 0.3, 0.2, 0.3);
uniform float amount = 0.0;
void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.0, 0.78);
	float e = smoothstep(0.26, 0.72, length(d) * 1.25);
	COLOR = vec4(tint.rgb, tint.a * amount * e * e);
}
"""


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 0   # HUD(1 이상) 아래: 띠가 체력 줄·안내를 가리지 않는다
	_ui.name = "BiomeIntro"
	add_child(_ui)
	_edge = ColorRect.new()
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = EDGE_SHADER
	_edge_mat.shader = sh
	_edge.material = _edge_mat
	_edge.visible = false
	_ui.add_child(_edge)
	_bar_top = _bar(true)
	_bar_bot = _bar(false)


func _bar(top: bool) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Color(0, 0, 0, 1)
	r.anchor_left = 0.0
	r.anchor_right = 1.0
	r.anchor_top = 0.0 if top else 1.0
	r.anchor_bottom = 0.0 if top else 1.0
	r.visible = false
	_ui.add_child(r)
	return r


func _play_intro(L: Dictionary) -> void:
	_intro_t = 0.0
	_edge_mat.set_shader_parameter("tint", L.edge)
	_edge_mat.set_shader_parameter("amount", 0.0)
	_edge.visible = true
	_bar_top.visible = true
	_bar_bot.visible = true
	_place_bars(0.0)


func _place_bars(k: float) -> void:
	var h: float = get_viewport().get_visible_rect().size.y * BiomeLooks.BAR_HEIGHT * k
	_bar_top.offset_top = 0.0
	_bar_top.offset_bottom = h
	_bar_bot.offset_top = -h
	_bar_bot.offset_bottom = 0.0


func _tick_intro(delta: float) -> void:
	if _intro_t < 0.0:
		return
	_intro_t += delta
	var t: float = _intro_t
	var i: float = BiomeLooks.BAR_IN
	var h: float = BiomeLooks.BAR_HOLD
	var o: float = BiomeLooks.BAR_OUT
	var bk: float
	if t < i:
		bk = _ease_out(t / i)
	elif t < i + h:
		bk = 1.0
	else:
		bk = 1.0 - _ease_in(clampf((t - i - h) / o, 0.0, 1.0))
	_place_bars(bk)
	var ei: float = BiomeLooks.EDGE_IN
	var eh: float = BiomeLooks.EDGE_HOLD
	var eo: float = BiomeLooks.EDGE_OUT
	var ek: float
	if t < ei:
		ek = smoothstep(0.0, 1.0, t / ei)
	elif t < ei + eh:
		ek = 1.0
	else:
		ek = 1.0 - smoothstep(0.0, 1.0, clampf((t - ei - eh) / eo, 0.0, 1.0))
	_edge_mat.set_shader_parameter("amount", ek)
	if t >= maxf(i + h + o, ei + eh + eo):
		_intro_t = -1.0
		_edge.visible = false
		_bar_top.visible = false
		_bar_bot.visible = false


static func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


static func _ease_in(x: float) -> float:
	return x * x * x
