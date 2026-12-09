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
## 눌림·늘어남(착지하면 눌렸다 펴지고, 뛰어오르면 늘어난다)
var _squash: float = 0.0
var _was_grounded: bool = true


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
	return int(_frame_pos()[0])


## 지금 칸, 다음 칸, 둘 사이(0~1). 몸 그림은 지금 칸, 검은 두 칸 사이를 이어 매 화면 부드럽게 움직인다.
## 칸마다 틱 수(step)와 되풀이 여부(loop)는 frames.json에 있다.
func _frame_pos() -> Array:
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
	var start: int = int(info["start"])
	var step: float = maxf(1.0, float(info.get("step", 6)))
	var loop: bool = bool(info.get("loop", false))
	var pos: float
	match st:
		"jump":
			# 오를 때 앞 칸, 떨어질 때 뒤 칸(속도로)
			pos = clampf((fighter.vy - Fighter.JUMP_V) / (-2.0 * Fighter.JUMP_V) * (n - 1), 0.0, n - 1.0)
		"roll":
			pos = float(t) * n / Fighter.ROLL_TICKS
		_:
			pos = float(t) / step
	var k: int
	var k2: int
	var f: float
	if loop:
		pos = fposmod(pos, float(n))
		k = int(pos)
		k2 = (k + 1) % n
		f = pos - k
	else:
		pos = clampf(pos, 0.0, n - 1.0)
		k = int(pos)
		k2 = mini(k + 1, n - 1)
		f = pos - k
	return [start + k, start + k2, f]


func refresh(delta: float) -> void:
	var m: Dictionary = meta()
	var cell: int = int(m.get("cell", 96))
	var foot: Array = m.get("foot", [44, 88])
	var fp: Array = _frame_pos()
	var idx: int = fp[0]
	var cols: int = maxi(1, int(m.get("cols", 1 << 20)))
	_body.region_rect = Rect2((idx % cols) * cell, (idx / cols) * cell, cell, cell)
	if fighter.grounded and not _was_grounded:
		_squash = 1.0
	elif not fighter.grounded and _was_grounded and fighter.vy < 0.0:
		_squash = -0.8
	_was_grounded = fighter.grounded
	_squash = move_toward(_squash, 0.0, delta * 7.0)
	var sq: float = _squash * 0.1
	_rig.scale = Vector2(fighter.face * (1.0 + sq), 1.0 - sq)
	var frames: Array = m.get("frames", [])
	if idx < frames.size() and int(fp[1]) < frames.size():
		var fa: Dictionary = frames[idx]
		var fb: Dictionary = frames[int(fp[1])]
		var ft: float = fp[2]
		var ft_hand: float = ft if fb["anim"] == fa["anim"] else 0.0
		# 몸 그림은 칸 단위라 손은 지금 칸 가까이 두고(그린 손에서 떨어지지 않게), 칼 각도는 다음 칸으로 이어 돈다
		var hand: Vector2 = Vector2(float(fa["hand"][0]), float(fa["hand"][1])).lerp(Vector2(float(fb["hand"][0]), float(fb["hand"][1])), ft_hand * 0.35)
		var ang: float = lerpf(float(fa["sword"]), float(fb["sword"]), ft_hand)
		# 가로베기: 칼이 안쪽(화면 안)을 볼 때 짧게 보인다
		var sl: float = lerpf(float(fa.get("slen", 1.0)), float(fb.get("slen", 1.0)), ft_hand)
		sword_view.position = hand - Vector2(float(foot[0]), float(foot[1]))
		sword_view.scale = Vector2(1.0, sl * _reach_mul())
		sword_view.rotation = deg_to_rad(_lifted(sword_view.position, ang))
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


## 베기(anim 그림 이름) tk틱 때 칼끝 자리(오른쪽을 보는 몸 기준, 발밑이 0). 칸 사이는 이어 붙인다.
## 단련(날 늘이기)만큼 칼을 길게 그린다: 규칙의 닿는 거리와 보이는 칼끝을 맞춘다.
func _reach_mul() -> float:
	var bonus: float = Growth.reach_bonus(fighter.sword) if fighter else 0.0
	var len: float = sword_view.tip_local().length()
	return 1.0 if bonus <= 0.0 or len < 1.0 else (len + bonus) / len


func _slash_tip(tk: float, anim_name: String = "slash") -> Vector2:
	var m: Dictionary = meta()
	var foot: Vector2 = Vector2(float(m["foot"][0]), float(m["foot"][1]))
	var info: Dictionary = m["anims"].get(anim_name, m["anims"]["slash"])
	var n: int = int(info["count"])
	var pos: float = clampf(tk / maxf(1.0, float(info.get("step", 2))), 0.0, n - 1.0)
	var i0: int = int(pos)
	var i1: int = mini(i0 + 1, n - 1)
	var f: float = pos - i0
	var a: Dictionary = m["frames"][int(info["start"]) + i0]
	var b: Dictionary = m["frames"][int(info["start"]) + i1]
	var ha: Vector2 = Vector2(float(a["hand"][0]), float(a["hand"][1])) - foot
	var hb: Vector2 = Vector2(float(b["hand"][0]), float(b["hand"][1])) - foot
	var aa: float = _lifted(ha, float(a["sword"]))
	var ab: float = _lifted(hb, float(b["sword"]))
	var sl: float = lerpf(float(a.get("slen", 1.0)), float(b.get("slen", 1.0)), f)
	var p: Vector2 = ha.lerp(hb, f) + (sword_view.tip_local() * Vector2(1.0, sl * _reach_mul())).rotated(deg_to_rad(lerpf(aa, ab, f)))
	if fighter.on_ground():
		p.y = minf(p.y, -2.0)
	return p


func _draw() -> void:
	if fighter == null:
		return
	# 베기 궤적: 칼끝이 실제로 지나간 길(몸 그림의 베기 칸 사이를 이어서)을 빛 색으로
	if fighter.state == "slash":
		var sp: Dictionary = fighter.slash_spec()
		var hit_from: float = float(sp["from"]) - 1.0
		var hit_to: float = float(sp["to"])
		var t: float = fighter.state_t
		# 칼끝이 지나간 길: 머리는 지금 틱(맞는 끝까지), 꼬리는 4틱 뒤따른다. 찌르기는 곧은 빛줄기.
		var head: float = minf(t, hit_to)
		var tail: float = clampf(t - 4.0, hit_from, hit_to)
		if t >= hit_from and t <= hit_to + 4.0 and head - tail > 0.3:
			var an: String = String(fighter.anim()[0])
			var col: Color = SwordPainter.glow_color(fighter.sword.design)
			var pts: PackedVector2Array = []
			for i: int in 21:
				var p: Vector2 = _slash_tip(lerpf(tail, head, i / 20.0), an)
				pts.append(Vector2(p.x * fighter.face, p.y))
			var fade: float = 1.0 - clampf((t - hit_to) / 4.0, 0.0, 1.0)
			var wide: float = 7.0 if fighter.slash_kind in ["thrust", "spin"] else 5.0
			col.a = 0.85 * fade
			draw_polyline(pts, col, wide)
			draw_polyline(pts, Color(1, 1, 1, 0.65 * fade), 2.0)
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
