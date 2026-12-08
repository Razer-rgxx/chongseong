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
const SHADER: String = """shader_type canvas_item;
uniform sampler2D ramp : filter_linear, repeat_disable;
void fragment() {
	vec4 c = COLOR;
	float l = max(max(c.r, c.g), c.b) * 0.65 + dot(c.rgb, vec3(0.299, 0.587, 0.114)) * 0.35;
	COLOR = vec4(texture(ramp, vec2(clamp(l, 0.0, 1.0), 0.5)).rgb, c.a);
}"""

static var _tex: Dictionary = {}
static var _shader: Shader = null

var forever: bool = false
var base: Dictionary = {}
var _spr: Sprite2D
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
	var tex: Texture2D = texture(String(base["key"]))
	_spr.texture = tex
	_n = int(base["frames"])
	var cols: int = int(base["cols"])
	_spr.hframes = cols
	_spr.vframes = int(ceil(float(_n) / cols))
	_spr.offset = -Vector2(float(base["pivot"][0]), float(base["pivot"][1]))
	var k: float = minf(1.0, size_cap / maxf(float(base["w"]), float(base["h"])))
	scale = Vector2(face * k, k)
	_fps = float(base["fps"])
	_loop = bool(base["loop"])
	var dur: float = _n / _fps
	if _loop:
		_life = LOOP_SEC
	else:
		_rate = maxf(1.0, dur / MAX_SEC)
		_life = dur / _rate
	var tint: String = FxCatalog.tint_of(index)
	if tint != "":
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER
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
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("ramp", gt)
		_spr.material = m
	return self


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
	var f: int = int(_t * _fps * _rate)
	if _loop or forever:
		f = f % _n
	else:
		f = mini(f, _n - 1)
	if _spr:
		_spr.frame = f
	if _shot:
		position = _from.lerp(_to, clampf(_t / _travel, 0.0, 1.0))
		if _t >= _travel and not _arrived:
			_arrived = true
			arrived.emit(_to)
	if forever:
		return
	modulate.a = clampf((_life - _t) / FADE, 0.0, 1.0)
	if _t >= _life:
		queue_free()
