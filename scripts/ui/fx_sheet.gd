class_name FxSheet
extends Node2D
## 이펙트 하나 틀기. 그린 것은 pixelfx로 구운 시트(assets/fx/<key>.png)를 칸마다 넘기고, 게임이 그리는 것은 FxProc가 그린다.
## 이 노드의 (0,0)이 이펙트의 기준점(pixelfx origin, FxProc는 발밑 또는 가운데). 방향 있는 이펙트는 오른쪽을 보고, face로 뒤집는다.
## 한 번 터지는 것은 최대 MAX_SEC 안에 끝나게 빨리 틀고, 되풀이하는 것은 LOOP_SEC 동안 틀고 사라진다.

signal arrived(at: Vector2)

const DIR: String = "res://assets/fx/"
const MAX_SEC: float = 1.6
const LOOP_SEC: float = 1.3
const FADE: float = 0.25
const FADE_IN: float = 0.15
const MAX_SIZE: float = 300.0
const SHOT_SPEED: float = 520.0
## 그린 시트의 셰이더: 위쪽/가장자리 서서히 지우기 · 어두운 바탕 지우기(catalog의 top·edge·dark). 칸 안 좌표 = UV × 칸 수 − 지금 칸.
const SHADER: String = """shader_type canvas_item;
uniform vec2 grid = vec2(1.0);
uniform vec2 cell = vec2(0.0);
uniform float top = 0.0;
uniform float edge = 0.0;
uniform float key = 0.0;
void fragment() {
	vec4 c = COLOR;
	vec2 q = clamp(UV * grid - cell, 0.0, 1.0);
	float m = 1.0;
	if (top > 0.0) { m *= smoothstep(top * 0.4, top, q.y); }
	if (edge > 0.0) { m *= smoothstep(0.0, edge, q.x) * smoothstep(0.0, edge, 1.0 - q.x) * smoothstep(0.0, edge * 0.4, 1.0 - q.y); }
	if (key > 0.0) { m *= smoothstep(key * 0.4, key, max(max(c.r, c.g), c.b)); }
	COLOR = vec4(c.rgb, c.a * m);
}"""

static var _tex: Dictionary = {}
static var _shader: Shader = null

var forever: bool = false
var base: Dictionary = {}
var _spr: Sprite2D = null
var _proc: FxProc = null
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
	if b.has("key"):
		texture(String(b["key"]))


## 기준점이 그림 아래쪽이면 발밑에 놓는 이펙트(땅에서 솟는 것), 아니면 가슴께.
static func grounded(index: int) -> bool:
	var b: Dictionary = FxCatalog.base_of(index)
	return not b.is_empty() and float(b["pivot"][1]) >= float(b["h"]) * 0.78


func setup(index: int, face: int = 1, size_cap: float = MAX_SIZE) -> FxSheet:
	base = FxCatalog.base_of(index)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if base.is_empty():
		_life = 0.0
		return self
	var k: float = minf(1.0, size_cap / maxf(float(base["w"]), float(base["h"])))
	scale = Vector2(face * k, k)
	if base.has("proc"):
		_proc = FxProc.new().setup(base["proc"], base["elem"], int(base["seed"]))
		add_child(_proc)
		_loop = String(base["role"]) == "shot"
		_life = LOOP_SEC if _loop else _proc.dur
		return self
	_spr = Sprite2D.new()
	_spr.centered = false
	add_child(_spr)
	_n = int(base["frames"])
	var cols: int = int(base["cols"])
	var rows: int = int(ceil(float(_n) / cols))
	_spr.texture = texture(String(base["key"]))
	_spr.hframes = cols
	_spr.vframes = rows
	_spr.offset = -Vector2(float(base["pivot"][0]), float(base["pivot"][1]))
	_fps = float(base["fps"])
	_loop = bool(base["loop"])
	var dur: float = _n / _fps
	if _loop:
		_life = LOOP_SEC
	else:
		_rate = maxf(1.0, dur / MAX_SEC)
		_life = dur / _rate
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("grid", Vector2(cols, rows))
	m.set_shader_parameter("top", float(base.get("top", 0.0)))
	m.set_shader_parameter("edge", float(base.get("edge", 0.0)))
	m.set_shader_parameter("key", float(base.get("dark", 0.0)))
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
	if _proc:
		_proc.t = _t
	if _spr:
		var f: int = int(_t * _fps * _rate)
		if _loop or forever:
			f = f % _n
		else:
			f = mini(f, _n - 1)
		if _spr.frame != f:
			_spr.frame = f
			(_spr.material as ShaderMaterial).set_shader_parameter("cell", Vector2(f % _spr.hframes, f / _spr.hframes))
	if _shot:
		position = _from.lerp(_to, clampf(_t / _travel, 0.0, 1.0))
		if _t >= _travel and not _arrived:
			_arrived = true
			arrived.emit(_to)
	var a: float = clampf(_t / FADE_IN, 0.0, 1.0) if (_loop or forever) and _spr else 1.0
	if forever:
		modulate.a = a
		return
	modulate.a = minf(a, clampf((_life - _t) / FADE, 0.0, 1.0))
	if _t >= _life:
		queue_free()
