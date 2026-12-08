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
		sword_view.rotation = deg_to_rad(_lifted(sword_view.position, float(fr["sword"])))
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


## 긴 칼이 땅을 뚫고 내려가지 않게: 날 끝이 땅 위에 오도록 칼을 앞으로 든 각도(도).
func _lifted(hand: Vector2, ang: float) -> float:
	var tip: Vector2 = sword_view.tip_local()
	var n: int = 0
	while ang > 90.0 and n < 40 and (hand + tip.rotated(deg_to_rad(ang))).y > -2.0:
		ang -= 3.0
		n += 1
	return ang


## 베기 칸 k(0~2, 사이는 이어 붙임)에서 칼끝 자리(오른쪽을 보는 몸 기준, 발밑이 0).
func _slash_tip(k: float) -> Vector2:
	var m: Dictionary = meta()
	var foot: Vector2 = Vector2(float(m["foot"][0]), float(m["foot"][1]))
	var start: int = int(m["anims"]["slash"]["start"])
	var i0: int = clampi(int(floor(k)), 0, 2)
	var i1: int = mini(i0 + 1, 2)
	var f: float = k - i0
	var a: Dictionary = m["frames"][start + i0]
	var b: Dictionary = m["frames"][start + i1]
	var ha: Vector2 = Vector2(float(a["hand"][0]), float(a["hand"][1])) - foot
	var hb: Vector2 = Vector2(float(b["hand"][0]), float(b["hand"][1])) - foot
	var aa: float = _lifted(ha, float(a["sword"]))
	var ab: float = _lifted(hb, float(b["sword"]))
	var hand: Vector2 = ha.lerp(hb, f)
	var p: Vector2 = hand + sword_view.tip_local().rotated(deg_to_rad(lerpf(aa, ab, f)))
	p.y = minf(p.y, -2.0)
	return p


func _draw() -> void:
	if fighter == null:
		return
	# 베기 궤적: 칼끝이 실제로 지나간 길(몸 그림의 베기 칸 사이를 이어서)을 빛 색으로
	if fighter.state == "slash" and fighter.state_t >= 3 and fighter.state_t <= 13:
		var t: int = fighter.state_t
		# 몸 그림 칸과 같은 때: 5틱에 앞으로(칸 1), 8틱에 아래로(칸 2)
		var head: float = clampf((t - 2) / 3.0, 0.0, 1.0) + clampf((t - 5) / 3.0, 0.0, 1.0)
		var tail: float = maxf(0.0, head - 1.1) + clampf((t - 9) / 4.0, 0.0, 1.0) * 0.9
		if head - tail > 0.05:
			var col: Color = SwordPainter.glow_color(fighter.sword.design)
			var pts: PackedVector2Array = []
			for i: int in 17:
				var k: float = lerpf(tail, head, i / 16.0)
				var p: Vector2 = _slash_tip(k)
				pts.append(Vector2(p.x * fighter.face, p.y))
			var fade: float = 1.0 - clampf((t - 9) / 5.0, 0.0, 1.0)
			col.a = 0.85 * fade
			draw_polyline(pts, col, 4.0)
			draw_polyline(pts, Color(1, 1, 1, 0.6 * fade), 2.0)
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
