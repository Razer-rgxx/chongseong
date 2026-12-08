class_name FighterView
extends Node2D
## 싸움판 위 검객 하나를 그린다: pixelcore로 뽑은 몸 프레임(assets/swordsman) + 손에 든 짜 맞춘 검(SwordSprite).
## 규칙(Fighter)은 읽기만 한다. 이 노드의 (0,0)은 발밑(땅), 오른쪽을 보는 그림을 face로 뒤집는다.

const FRAMES_JSON: String = "res://assets/swordsman/frames.json"
const FPS_IDLE: int = 30
const FPS_WALK: int = 6

static var _meta: Dictionary = {}

var fighter: Fighter
var sword_view: SwordSprite
var _rig: Node2D
var _body: Sprite2D
var _flash: float = 0.0
var _glow: float = 0.0


static func meta() -> Dictionary:
	if _meta.is_empty() and FileAccess.file_exists(FRAMES_JSON):
		var d: Variant = ForgePrompt.parse_json(FileAccess.get_file_as_string(FRAMES_JSON))
		if typeof(d) == TYPE_DICTIONARY:
			_meta = d
	return _meta


func setup(f: Fighter, sheet: Texture2D, engrave: String) -> void:
	fighter = f
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rig = Node2D.new()
	add_child(_rig)
	_body = Sprite2D.new()
	_body.texture = sheet
	_body.centered = false
	_body.region_enabled = true
	var m: Dictionary = meta()
	var cell: int = int(m.get("cell", 96))
	var foot: Array = m.get("foot", [44, 88])
	_body.offset = -Vector2(float(foot[0]), float(foot[1]))
	_body.region_rect = Rect2(0, 0, cell, cell)
	_rig.add_child(_body)
	sword_view = SwordSprite.new()
	sword_view.set_sword(f.sword.design, engrave)
	_rig.add_child(sword_view)
	refresh(0.0)


## 지금 동작에 맞는 프레임 번호.
func frame_index() -> int:
	var m: Dictionary = meta()
	var a: Array = fighter.anim()
	var st: String = a[0]
	var t: int = a[1]
	var anims: Dictionary = m.get("anims", {})
	if st == "drink":
		st = "cast"
	if not anims.has(st):
		st = "idle"
	var info: Dictionary = anims[st]
	var n: int = int(info["count"])
	var k: int = 0
	match st:
		"idle":
			k = (t / FPS_IDLE) % n
		"walk":
			k = (t / FPS_WALK) % n
		"jump":
			k = 0 if fighter.vy < 0.0 else 1
		"roll":
			k = mini(n - 1, t * n / Fighter.ROLL_TICKS)
		"slash":
			k = 0 if t < Fighter.SLASH_HIT_FROM else 1 if t < 8 else 2 if t < 14 else 3
		"windup", "stun":
			k = (t / 10) % n
	return int(info["start"]) + clampi(k, 0, n - 1)


func refresh(delta: float) -> void:
	var m: Dictionary = meta()
	var cell: int = int(m.get("cell", 96))
	var foot: Array = m.get("foot", [44, 88])
	var idx: int = frame_index()
	_body.region_rect = Rect2(idx * cell, 0, cell, cell)
	_rig.scale = Vector2(fighter.face, 1)
	var frames: Array = m.get("frames", [])
	if idx < frames.size():
		var fr: Dictionary = frames[idx]
		var hand: Array = fr["hand"]
		sword_view.position = Vector2(float(hand[0]) - float(foot[0]), float(hand[1]) - float(foot[1]))
		sword_view.rotation = deg_to_rad(float(fr["sword"]))
	# 맞으면 하얗게 번쩍, 기술 준비(예고) 중이면 검이 빛난다
	if fighter.state == "hurt" and fighter.state_t <= 1:
		_flash = 1.0
	_flash = maxf(0.0, _flash - delta * 6.0)
	var target: float = 1.0 if fighter.state == "windup" else 0.0
	_glow = move_toward(_glow, target, delta * 5.0)
	sword_view.glow_boost = _glow
	var blink: bool = fighter.iframe_t > 0 and fighter.state != "roll" and (Engine.get_process_frames() / 4) % 2 == 0
	_rig.modulate = Color(1 + _flash * 3, 1 + _flash * 3, 1 + _flash * 3, 0.55 if blink else 1.0)
	queue_redraw()


func _draw() -> void:
	if fighter == null:
		return
	# 베기 궤적: 칼끝이 지나간 자리에 빛 색 호
	if fighter.state == "slash" and fighter.state_t >= 4 and fighter.state_t <= 11:
		var k: float = float(fighter.state_t - 4) / 7.0
		var col: Color = SwordPainter.glow_color(fighter.sword.design)
		col.a = 0.85 * (1.0 - k)
		var a0: float = -1.9
		var a1: float = -1.9 + 2.5 * minf(1.0, k * 2.0 + 0.3)
		if fighter.face < 0:
			var m0: float = PI - a1
			a1 = PI - a0
			a0 = m0
		draw_arc(Vector2(0, -36), fighter.reach() * 0.95, a0, a1, 16, col, 4.0)
		draw_arc(Vector2(0, -36), fighter.reach() * 0.95 - 5.0, a0, a1, 16, Color(1, 1, 1, col.a * 0.6), 2.0)
	# 막기: 둘레에 얇은 빛 고리
	if fighter.shield_t > 0:
		var c: Color = Color(0.6, 0.85, 1.0, 0.35 + 0.15 * sin(Engine.get_process_frames() * 0.2))
		draw_arc(Vector2(0, -36), 34.0, 0.0, TAU, 24, c, 2.0)
	# 기절: 머리 위에 도는 별
	if fighter.stun_t > 0 and fighter.alive():
		var ph: float = Engine.get_process_frames() * 0.12
		for i: int in 3:
			var a: float = ph + i * TAU / 3.0
			draw_rect(Rect2(Vector2(cos(a) * 10.0 - 1.0, -82.0 + sin(a) * 3.0).floor(), Vector2(3, 3)), Color(1, 0.9, 0.4))
