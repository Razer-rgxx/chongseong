class_name FxSheet
extends Node2D
## 이펙트 하나 틀기: pixelfx로 구운 시트(assets/fx/<key>.png)를 칸마다 넘긴다. 색을 바꾼 이펙트는 밝기 → 색 줄(셰이더).
## 이 노드의 (0,0)이 이펙트의 기준점(pixelfx origin). 방향 있는 이펙트는 오른쪽을 보고, face로 뒤집는다.
## 한 번 터지는 것은 최대 MAX_SEC 안에 끝나게 빨리 틀고, 되풀이하는 것은 LOOP_SEC 동안 틀고 사라진다.

signal arrived(at: Vector2)

const DIR: String = "res://assets/fx/"
const MAX_SEC: float = 1.6
const LOOP_SEC: float = 1.3
const FADE: float = 0.25
const MAX_SIZE: float = 300.0
const SHOT_SPEED: float = 520.0
## 모든 이펙트가 쓰는 셰이더: 색 줄(다시 칠하기) · 위쪽/가장자리 서서히 지우기 · 어두운 바탕 지우기(catalog의 top·edge·key).
## 칸 안 좌표 = UV × 칸 수 − 지금 칸.
const SHADER: String = """shader_type canvas_item;
%s
uniform sampler2D ramp : filter_linear, repeat_disable;
uniform bool use_ramp = false;
uniform vec2 grid = vec2(1.0);
uniform vec2 cell = vec2(0.0);
uniform float top = 0.0;
uniform float edge = 0.0;
uniform float key = 0.0;
uniform float bright = 1.0;
void fragment() {
	vec4 c = COLOR;
	vec2 q = clamp(UV * grid - cell, 0.0, 1.0);
	float m = 1.0;
	if (top > 0.0) { m *= smoothstep(top * 0.4, top, q.y); }
	if (edge > 0.0) { m *= smoothstep(0.0, edge, q.x) * smoothstep(0.0, edge, 1.0 - q.x) * smoothstep(0.0, edge * 0.4, 1.0 - q.y); }
	float hi = max(max(c.r, c.g), c.b);
	if (key > 0.0) { m *= smoothstep(key * 0.4, key, hi); }
	vec3 rgb = c.rgb;
	if (use_ramp) {
		float l = hi * 0.65 + dot(c.rgb, vec3(0.299, 0.587, 0.114)) * 0.35;
		rgb = texture(ramp, vec2(clamp(l, 0.0, 1.0), 0.5)).rgb;
	}
	COLOR = vec4(rgb * bright, c.a * m);
}"""
## 겹친: 둘째 그림이 늦게 나오는 시간(초)과 자리·크기
const DOUBLE_DELAY: float = 0.16
const DOUBLE_AT: Vector2 = Vector2(-30, -10)
const DOUBLE_SCALE: float = 0.8
const FADE_IN: float = 0.15

static var _tex: Dictionary = {}
static var _shaders: Dictionary = {}

var forever: bool = false
var base: Dictionary = {}
var _spr: Sprite2D
var _spr2: Sprite2D = null
var _t: float = 0.0
var _rate: float = 1.0
var _life: float = 1.0
var _n: int = 1
var _fps: float = 15.0
var _loop: bool = false
var _shot: bool = false
var _from: Vector2
var _to: Vector2
var _travel: float = 0.0
var _arrived: bool = false


static func texture(key: String) -> Texture2D:
	if not _tex.has(key):
		var p: String = DIR + key + ".png"
		_tex[key] = load(p) if ResourceLoader.exists(p) else null
	return _tex[key]


## 싸움 전에 미리 읽어 둔다(처음 쓸 때 멈칫하지 않게).
static func warm(index: int) -> void:
	var b: Dictionary = FxCatalog.base_of(index)
	if not b.is_empty():
		texture(String(b["key"]))


## 기준점이 그림 아래쪽이면 발밑에 놓는 이펙트(땅에서 솟는 것), 아니면 가슴께.
static func grounded(index: int) -> bool:
	var b: Dictionary = FxCatalog.base_of(index)
	return not b.is_empty() and float(b["pivot"][1]) >= float(b["h"]) * 0.78


func setup(index: int, face: int = 1, size_cap: float = MAX_SIZE) -> FxSheet:
	base = FxCatalog.base_of(index)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr = Sprite2D.new()
	_spr.centered = false
	add_child(_spr)
	if base.is_empty():
		_life = 0.0
		return self
	var mod: Dictionary = FxCatalog.mod_spec(index)
	var tex: Texture2D = texture(String(base["key"]))
	_n = int(base["frames"])
	var cols: int = int(base["cols"])
	var rows: int = int(ceil(float(_n) / cols))
	_frame_setup(_spr, tex, cols, rows)
	var grow: float = float(mod.get("size", 1.0))
	var k: float = minf(1.0, size_cap / maxf(float(base["w"]), float(base["h"]))) * grow
	scale = Vector2(face * k, k)
	_fps = float(base["fps"])
	_loop = bool(base["loop"])
	var dur: float = _n / _fps
	if _loop:
		_life = LOOP_SEC
	else:
		_rate = maxf(1.0, dur / MAX_SEC)
		_life = dur / _rate
	var fast: float = float(mod.get("speed", 1.0))
	_rate *= fast
	if not _loop:
		_life /= fast
	var m: ShaderMaterial = _material(index, cols, rows, bool(mod.get("add", false)))
	_spr.material = m
	if bool(mod.get("double", false)):
		_spr2 = Sprite2D.new()
		_spr2.centered = false
		_frame_setup(_spr2, tex, cols, rows)
		_spr2.position = DOUBLE_AT
		_spr2.scale = Vector2(DOUBLE_SCALE, DOUBLE_SCALE)
		_spr2.material = m.duplicate()
		_spr2.visible = false
		add_child(_spr2)
		move_child(_spr2, 0)
		if not _loop:
			_life += DOUBLE_DELAY
	return self


func _frame_setup(spr: Sprite2D, tex: Texture2D, cols: int, rows: int) -> void:
	spr.texture = tex
	spr.hframes = cols
	spr.vframes = rows
	spr.offset = -Vector2(float(base["pivot"][0]), float(base["pivot"][1]))


## 셰이더 재료: 색 줄(색을 바꾼 것만) · 다듬기 숫자 · 번쩍이면 더하기 섞기.
func _material(index: int, cols: int, rows: int, add: bool) -> ShaderMaterial:
	var mode: String = "render_mode blend_add;" if add else ""
	if not _shaders.has(mode):
		var sh: Shader = Shader.new()
		sh.code = SHADER % mode
		_shaders[mode] = sh
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = _shaders[mode]
	m.set_shader_parameter("grid", Vector2(cols, rows))
	m.set_shader_parameter("top", float(base.get("top", 0.0)))
	m.set_shader_parameter("edge", float(base.get("edge", 0.0)))
	m.set_shader_parameter("key", float(base.get("dark", 0.0)))
	m.set_shader_parameter("bright", 1.25 if add else 1.0)
	var tint: String = FxCatalog.tint_of(index)
	if tint != "":
		var g: Gradient = Gradient.new()
		var cols_c: PackedColorArray = FxCatalog.ramp(tint)
		var offs: PackedFloat32Array = []
		for i: int in cols_c.size():
			offs.append(float(i) / maxf(1.0, cols_c.size() - 1))
		g.offsets = offs
		g.colors = cols_c
		var gt: GradientTexture1D = GradientTexture1D.new()
		gt.gradient = g
		gt.width = 64
		m.set_shader_parameter("ramp", gt)
		m.set_shader_parameter("use_ramp", true)
	return m


## 날아가는 이펙트: from에서 to로 날아가 닿으면 arrived를 알리고 사라진다(그림은 오른쪽을 본다).
func shoot(from: Vector2, to: Vector2) -> void:
	_shot = true
	_from = from
	_to = to
	position = from
	_travel = maxf(0.12, from.distance_to(to) / SHOT_SPEED)
	_life = _travel + 0.08
	var k: float = absf(scale.y)
	scale = Vector2(k, k)
	rotation = (to - from).angle()


func _process(delta: float) -> void:
	_t += delta
	if _spr:
		_show(_spr, _t)
	if _spr2:
		_spr2.visible = _t >= DOUBLE_DELAY
		if _spr2.visible:
			_show(_spr2, _t - DOUBLE_DELAY)
	if _shot:
		position = _from.lerp(_to, clampf(_t / _travel, 0.0, 1.0))
		if _t >= _travel and not _arrived:
			_arrived = true
			arrived.emit(_to)
	var a: float = clampf(_t / FADE_IN, 0.0, 1.0) if _loop or forever else 1.0
	if forever:
		modulate.a = a
		return
	modulate.a = minf(a, clampf((_life - _t) / FADE, 0.0, 1.0))
	if _t >= _life:
		queue_free()


## t초째 칸을 보이고, 셰이더에 지금 칸 자리를 알린다.
func _show(spr: Sprite2D, t: float) -> void:
	var f: int = int(t * _fps * _rate)
	if _loop or forever:
		f = f % _n
	else:
		f = mini(f, _n - 1)
	if spr.frame != f or t <= 0.0:
		spr.frame = f
		var m: ShaderMaterial = spr.material as ShaderMaterial
		if m:
			m.set_shader_parameter("cell", Vector2(f % spr.hframes, f / spr.hframes))
