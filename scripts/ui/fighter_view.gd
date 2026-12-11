class_name FighterView
extends Node2D
## 싸움판 위 검객 하나를 그린다: pixelcore로 뽑은 몸 프레임(assets/swordsman) + 손에 든 짜 맞춘 검(SwordSprite).
## 규칙(Fighter)은 읽기만 한다. 이 노드의 (0,0)은 발밑(땅), 오른쪽을 보는 그림을 face로 뒤집는다.

const FRAMES_JSON: String = "res://assets/swordsman/frames.json"
const FPS_IDLE: int = 30
const FPS_WALK: int = 6

static var _meta: Dictionary = {}
static var _cape_shader: Shader = null
## 망토 다시 칠하기(꾸미기): 보라 망토 칸(색상 242~262도, 채도 0.44 넘음)만 새 색상·채도·밝기로.
const CAPE_SHADER: String = """shader_type canvas_item;
uniform float hue = 0.0;
uniform float sat = 1.0;
uniform float val = 1.0;
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}
vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void fragment() {
	vec4 col = texture(TEXTURE, UV);
	vec3 h = rgb2hsv(col.rgb);
	if (col.a > 0.0 && h.x >= 242.0 / 360.0 && h.x <= 262.0 / 360.0 && h.y > 0.44) {
		col.rgb = hsv2rgb(vec3(hue / 360.0, clamp(h.y * sat, 0.0, 1.0), clamp(h.z * val, 0.0, 1.0)));
	}
	COLOR = col * COLOR;
}
"""

var fighter: Fighter
var sword_view: SwordSprite
var _rig: Node2D
var _body: Sprite2D
var _flash: float = 0.0
var _glow: float = 0.0
## 눌림·늘어남(착지하면 눌렸다 펴지고, 뛰어오르면 늘어난다)
var _squash: float = 0.0
var _was_grounded: bool = true
## 잔상: 베기·구르기 중 몇 화면마다 몸 그림을 찍어 두고 흐리게 남긴다 [{rect, pos, face, life}]
var _ghosts: Array[Dictionary] = []
var _ghost_tick: int = 0
## 발 먼지 [{p, v, life, r}]
var _dust: Array[Dictionary] = []
var _last_state_t: int = -1
## 그림판 배율: 주인공 그림은 두 배(192칸)로 더 자세히 구워서 반으로 줄여 그린다. 그림 너비로 알아낸다.
var _k: float = 1.0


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
	_k = sheet_scale(sheet)
	_body.scale = Vector2.ONE / _k
	_body.offset = -Vector2(float(foot[0]), float(foot[1])) * _k
	_body.region_rect = Rect2(0, 0, cell * _k, cell * _k)
	_rig.add_child(_body)
	sword_view = SwordSprite.new()
	sword_view.set_sword(f.sword.design, engrave)
	_rig.add_child(sword_view)
	refresh(0.0)


## 망토 색(Wardrobe.CAPES 한 칸). hue가 0보다 작으면 원래 그대로.
func set_cape(c: Dictionary) -> void:
	if _body == null:
		return
	if c.is_empty() or float(c.get("hue", -1.0)) < 0.0:
		_body.material = null
		return
	if _cape_shader == null:
		_cape_shader = Shader.new()
		_cape_shader.code = CAPE_SHADER
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = _cape_shader
	m.set_shader_parameter("hue", float(c["hue"]))
	m.set_shader_parameter("sat", float(c.get("sat", 1.0)))
	m.set_shader_parameter("val", float(c.get("val", 1.0)))
	_body.material = m


## 그림판이 frames.json 칸보다 몇 배 큰가(1 또는 2).
static func sheet_scale(sheet: Texture2D) -> float:
	var m: Dictionary = meta()
	var base: float = float(int(m.get("cell", 96)) * maxi(1, int(m.get("cols", 11))))
	if sheet == null or base <= 0.0:
		return 1.0
	return maxf(1.0, roundf(float(sheet.get_width()) / base))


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
	_body.region_rect = Rect2((idx % cols) * cell * _k, (idx / cols) * cell * _k, cell * _k, cell * _k)
	if fighter.grounded and not _was_grounded:
		_squash = 1.0
	elif not fighter.grounded and _was_grounded and fighter.vy < 0.0:
		_squash = -0.8
	if fighter.grounded and not _was_grounded:
		_puff(4, 0.8)
	_was_grounded = fighter.grounded
	_trail_fx(delta)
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


## 잔상·먼지 갱신(베기 중 몸 그림을 찍어 둔다, 내디딜 때 먼지).
func _trail_fx(delta: float) -> void:
	var swinging: bool = fighter.state == "slash" or fighter.state == "roll"
	_ghost_tick += 1
	if swinging and _ghost_tick % 3 == 0 and _body != null:
		_ghosts.append({"rect": _body.region_rect, "pos": position, "face": fighter.face, "life": 1.0})
		if _ghosts.size() > 6:
			_ghosts.pop_front()
	for g: Dictionary in _ghosts:
		g["life"] = float(g["life"]) - delta * 4.5
	_ghosts = _ghosts.filter(func(g: Dictionary) -> bool: return float(g["life"]) > 0.0)
	# 베기 시작(내디딤)·찌르기·회전 베기에서 발밑 먼지
	if fighter.state == "slash" and fighter.on_ground():
		var sp: Dictionary = fighter.slash_spec()
		if fighter.state_t != _last_state_t and fighter.state_t == int(sp["from"]):
			_puff(3 if float(sp["lunge"]) < 1.0 else 6, 1.0)
	_last_state_t = fighter.state_t
	for d: Dictionary in _dust:
		d["p"] = Vector2(d["p"]) + Vector2(d["v"]) * delta * 60.0
		d["v"] = Vector2(d["v"]) * 0.9 + Vector2(0, -0.02)
		d["life"] = float(d["life"]) - delta * 2.2
	_dust = _dust.filter(func(d: Dictionary) -> bool: return float(d["life"]) > 0.0)


func _puff(n: int, power: float) -> void:
	for i: int in n:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var k: float = float(i / 2 + 1)
		_dust.append({"p": Vector2(side * (3.0 + k * 2.0), -1.0), "v": Vector2(side * (0.6 + k * 0.35) * power, -0.25 * k), "life": 1.0, "r": 2.0 + k * 0.6})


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


## 베기 tk틱 때 손 자리(검기 안쪽 끝).
func _slash_hand(tk: float, anim_name: String) -> Vector2:
	var m: Dictionary = meta()
	var foot: Vector2 = Vector2(float(m["foot"][0]), float(m["foot"][1]))
	var info: Dictionary = m["anims"].get(anim_name, m["anims"]["slash"])
	var n: int = int(info["count"])
	var pos: float = clampf(tk / maxf(1.0, float(info.get("step", 2))), 0.0, n - 1.0)
	var i0: int = int(pos)
	var a: Dictionary = m["frames"][int(info["start"]) + i0]
	var b: Dictionary = m["frames"][int(info["start"]) + mini(i0 + 1, n - 1)]
	return Vector2(float(a["hand"][0]), float(a["hand"][1])).lerp(Vector2(float(b["hand"][0]), float(b["hand"][1])), pos - i0) - foot


func _draw() -> void:
	if fighter == null:
		return
	# 잔상: 칼 빛 색으로 물든 흐린 몸
	if not _ghosts.is_empty() and _body != null and _body.texture != null:
		var gc: Color = SwordPainter.glow_color(fighter.sword.design)
		var foot0: Array = meta().get("foot", [44, 88])
		for g: Dictionary in _ghosts:
			var off: Vector2 = Vector2(g["pos"]) - position
			draw_set_transform(off, 0.0, Vector2(float(g["face"]), 1.0))
			var r: Rect2 = g["rect"]
			draw_texture_rect_region(_body.texture, Rect2(-Vector2(float(foot0[0]), float(foot0[1])), r.size / _k), r, Color(gc.r, gc.g, gc.b, 0.32 * float(g["life"])))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 발 먼지
	for d: Dictionary in _dust:
		var dp: Vector2 = Vector2(d["p"])
		draw_circle(Vector2(dp.x * fighter.face, dp.y).round(), float(d["r"]) * (1.2 - float(d["life"]) * 0.4), Color(0.75, 0.7, 0.62, 0.45 * float(d["life"])))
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
			# 검기: 칼끝 길(바깥)과 칼 중간 길(안쪽) 사이를 채운 초승달. 꼬리는 투명, 머리는 밝게.
			var outer: PackedVector2Array = []
			var inner: PackedVector2Array = []
			var cols: PackedColorArray = []
			var fade: float = 1.0 - clampf((t - hit_to) / 4.0, 0.0, 1.0)
			var thrust: bool = fighter.slash_kind == "thrust"
			for i: int in 21:
				var u: float = i / 20.0
				var tk: float = lerpf(tail, head, u)
				var p: Vector2 = _slash_tip(tk, an)
				var hd: Vector2 = _slash_hand(tk, an)
				var q: Vector2 = hd.lerp(p, 0.82 if thrust else 0.42)
				outer.append(Vector2(p.x * fighter.face, p.y))
				inner.append(Vector2(q.x * fighter.face, q.y + (2.0 if thrust else 0.0)))
				cols.append(Color(col.r, col.g, col.b, 0.75 * fade * u * u))
			var clear: Color = Color(col.r, col.g, col.b, 0.0)
			for i: int in 20:
				draw_primitive(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1], inner[i]]),
					PackedColorArray([cols[i], cols[i + 1], clear, clear]), PackedVector2Array())
			var wide: float = 7.0 if fighter.slash_kind in ["thrust", "spin"] else 5.0
			col.a = 0.85 * fade
			draw_polyline(outer, col, wide * 0.6)
			draw_polyline(outer, Color(1, 1, 1, 0.75 * fade), 2.0)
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
