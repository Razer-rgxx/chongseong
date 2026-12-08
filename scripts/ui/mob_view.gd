class_name MobView
extends Node2D
## 길의 졸개 하나를 그린다(pixelcore 프레임 assets/stage/mobs.png, 칸 64). 규칙(Mob)은 읽기만 한다.
## 졸개: 이 노드의 (0,0)이 발밑. 떠도는 검: (0,0)이 그림 가운데. 오른쪽을 보는 그림을 face로 뒤집는다.

const SHEET: String = "res://assets/stage/mobs.png"
const CELL: int = 64
const GRUNT_FOOT: Vector2 = Vector2(32, 60)
## 줄마다 동작 → [첫 칸, 칸 수]
const GRUNT: Dictionary = {"idle": [0, 2], "walk": [2, 4], "windup": [6, 2], "slash": [8, 2], "hurt": [10, 1], "dead": [11, 1]}
const WISP: Dictionary = {"idle": [0, 4], "walk": [0, 4], "windup": [4, 2], "dash": [6, 1], "hurt": [7, 1], "dead": [8, 1]}

static var _sheet: Texture2D = null

var mob: Mob
var _spr: Sprite2D
var _flash: float = 0.0


func setup(m: Mob) -> void:
	mob = m
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _sheet == null and ResourceLoader.exists(SHEET):
		_sheet = load(SHEET)
	_spr = Sprite2D.new()
	_spr.texture = _sheet
	_spr.centered = false
	_spr.region_enabled = true
	_spr.offset = -GRUNT_FOOT if m.kind == "grunt" else -Vector2(CELL, CELL) * 0.5
	add_child(_spr)
	refresh(0.0)


func _frame() -> int:
	var table: Dictionary = GRUNT if mob.kind == "grunt" else WISP
	var st: String = mob.state
	if st in ["rest", "stun"]:
		st = "idle"
	if not table.has(st):
		st = "idle"
	var r: Array = table[st]
	var n: int = r[1]
	var k: int = 0
	match st:
		"idle":
			k = (mob.state_t / (8 if mob.kind == "wisp" else 30)) % n
		"walk":
			k = (mob.state_t / 8) % n
		"windup":
			k = mini(n - 1, mob.state_t / 12)
		"slash":
			k = 0 if mob.state_t < Mob.GRUNT_HIT_FROM + 2 else 1
	return int(r[0]) + k


func refresh(delta: float) -> void:
	if mob == null or _spr.texture == null:
		return
	var row: int = 0 if mob.kind == "grunt" else 1
	_spr.region_rect = Rect2(_frame() * CELL, row * CELL, CELL, CELL)
	scale = Vector2(mob.face, 1)
	if mob.state == "hurt" and mob.state_t <= 1:
		_flash = 1.0
	_flash = maxf(0.0, _flash - delta * 6.0)
	var a: float = 1.0
	if mob.state == "dead":
		a = clampf(1.0 - (mob.state_t - 30) / 40.0, 0.0, 1.0)
	modulate = Color(1 + _flash * 3, 1 + _flash * 3, 1 + _flash * 3, a)
	visible = a > 0.0
	queue_redraw()


func _draw() -> void:
	if mob == null or not mob.alive():
		return
	# 예고: 머리 위 붉은 느낌표가 차오른다
	if mob.telegraphing():
		var total: int = Mob.GRUNT_WINDUP if mob.kind == "grunt" else Mob.WISP_WINDUP
		var k: float = clampf(float(mob.state_t) / total, 0.0, 1.0)
		var top: float = -52.0 if mob.kind == "grunt" else -24.0
		var col: Color = Color(1.0, 0.35 + 0.4 * (1.0 - k), 0.3, 0.6 + 0.4 * k)
		draw_rect(Rect2(-1.5, top - 10.0, 3.0, 7.0), col)
		draw_rect(Rect2(-1.5, top - 1.0, 3.0, 3.0), col)
	if mob.stun_t > 0:
		var ph: float = Engine.get_process_frames() * 0.12
		var top2: float = -50.0 if mob.kind == "grunt" else -22.0
		for i: int in 2:
			var a: float = ph + i * PI
			draw_rect(Rect2(Vector2(cos(a) * 7.0 - 1.0, top2 + sin(a) * 2.0).floor(), Vector2(3, 3)), Color(1, 0.9, 0.4))
