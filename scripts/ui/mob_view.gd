class_name MobView
extends Node2D
## 길의 졸개 하나를 그린다(pixelcore 프레임 assets/stage/mobs.png, 칸 64). 규칙(Mob)은 읽기만 한다.
## 졸개: 이 노드의 (0,0)이 발밑. 떠도는 검: (0,0)이 그림 가운데. 오른쪽을 보는 그림을 face로 뒤집는다.
## 졸개 무리(창병·쌍검·궁수): 검객과 같은 몸 프레임(assets/swordsman/soldier_<종류>.png, frames.json)에
## 손 자리마다 무기 그림(WeaponArt)을 든다. 궁수는 시위를 뒷손까지 당기고 화살을 메긴다.
## 성문 무리(방패병·거인·폭탄병·주술사)는 손에 든 것까지 몸 그림에 같이 구웠다(따로 들지 않는다). 거인은 크게 그린다.

const SHEET: String = "res://assets/stage/mobs.png"
const CELL: int = 64
const GRUNT_FOOT: Vector2 = Vector2(32, 60)
## 줄마다 동작 → [첫 칸, 칸 수]
const GRUNT: Dictionary = {"idle": [0, 2], "walk": [2, 4], "windup": [6, 2], "slash": [8, 2], "hurt": [10, 1], "dead": [11, 1]}
const WISP: Dictionary = {"idle": [0, 4], "walk": [0, 4], "windup": [4, 2], "dash": [6, 1], "hurt": [7, 1], "dead": [8, 1]}
## 손에 든 것을 몸과 같이 구운 졸개
const BAKED: Array[String] = ["shield", "brute", "bomber", "shaman"]
## 크기(거인)
const SIZE: Dictionary = {"brute": 1.35}

static var _sheet: Texture2D = null

var mob: Mob
## 바이옴 색(BiomeLook.tint).
var tint: Color = Color(1, 1, 1)
var _spr: Sprite2D
var _flash: float = 0.0
var _soldier: bool = false
var _weapon: Sprite2D
var _off: Sprite2D
var _art: Dictionary = {}
## 지금 칸의 손 자리·각도(그리기용, 발밑 기준)
var _hand: Vector2 = Vector2.ZERO
var _hand_b: Vector2 = Vector2.ZERO
var _ang: float = 0.0


func setup(m: Mob) -> void:
	mob = m
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_soldier = m.soldier()
	if _soldier:
		_setup_soldier()
		return
	if _sheet == null and ResourceLoader.exists(SHEET):
		_sheet = load(SHEET)
	_spr = Sprite2D.new()
	_spr.texture = _sheet
	_spr.centered = false
	_spr.region_enabled = true
	_spr.offset = -GRUNT_FOOT if m.kind == "grunt" else -Vector2(CELL, CELL) * 0.5
	add_child(_spr)
	refresh(0.0)


func _setup_soldier() -> void:
	var path: String = "res://assets/swordsman/soldier_%s.png" % mob.kind
	var m: Dictionary = FighterView.meta()
	var foot: Array = m.get("foot", [44, 88])
	_spr = Sprite2D.new()
	_spr.texture = load(path) if ResourceLoader.exists(path) else null
	_spr.centered = false
	_spr.region_enabled = true
	_spr.offset = -Vector2(float(foot[0]), float(foot[1]))
	add_child(_spr)
	if not mob.kind in BAKED:
		_art = WeaponArt.get_art(mob.kind)
		_weapon = _weapon_sprite()
		if mob.kind == "twin":
			_off = _weapon_sprite()
			add_child(_off)
			move_child(_off, 0)
		add_child(_weapon)
	refresh(0.0)


func _weapon_sprite() -> Sprite2D:
	var w: Sprite2D = Sprite2D.new()
	w.texture = ImageTexture.create_from_image(_art["image"])
	w.centered = false
	w.offset = -Vector2(_art["hand"])
	return w


## 가슴 높이(불똥·글 자리).
func chest_y() -> float:
	if _soldier:
		return -30.0 * float(SIZE.get(mob.kind, 1.0))
	return -14.0 if mob.kind == "grunt" else 0.0


## 졸개 무리: 지금 상태 → [몸 동작 이름, 그 동작 안의 틱]. 예고·휘두름 길이가 몸 동작과 달라 늘이고 줄인다.
func _soldier_anim() -> Array:
	var sp: Dictionary = mob.spec()
	var t: float = mob.state_t
	var k: float = clampf(t / maxf(1.0, float(sp["windup"])), 0.0, 1.0)
	match mob.state:
		"windup":
			match mob.kind:
				"spear":
					return ["slash_thrust", k * 5.0]
				"twin", "shield", "brute":
					return ["slash", k * 4.0]
				"bomber", "shaman":
					return ["windup", t]
				_:
					return ["aim", k * 44.0]
		"slash":
			match mob.kind:
				"spear":
					return ["slash_thrust", 5.0 + t * 21.0 / float(sp["strike"])]
				"twin":
					return ["slash", 4.0 + t * 16.0 / 12.0] if t < 12.0 else ["slash_side", (t - 12.0) * 18.0 / 12.0]
				"shield", "brute":
					return ["slash", 4.0 + t * 16.0 / float(sp["strike"])]
				"bomber", "shaman":
					return ["cast", t]
				_:
					return ["shoot", t]
		"walk":
			return ["walk", t]
		"hurt":
			return ["hurt", t]
		"dead":
			return ["dead", t]
		"stun":
			return ["stun", t]
	return ["idle", t]


func _soldier_refresh() -> void:
	var m: Dictionary = FighterView.meta()
	var a: Array = _soldier_anim()
	var anims: Dictionary = m.get("anims", {})
	var info: Dictionary = anims.get(String(a[0]), anims.get("idle", {}))
	if info.is_empty():
		return
	var n: int = int(info["count"])
	var pos: float = float(a[1]) / maxf(1.0, float(info.get("step", 6)))
	pos = fposmod(pos, float(n)) if bool(info.get("loop", false)) else clampf(pos, 0.0, n - 1.0)
	var i0: int = int(pos)
	var i1: int = (i0 + 1) % n if bool(info.get("loop", false)) else mini(i0 + 1, n - 1)
	var f: float = pos - i0
	var idx: int = int(info["start"]) + i0
	var cell: int = int(m.get("cell", 96))
	var cols: int = maxi(1, int(m.get("cols", 11)))
	_spr.region_rect = Rect2((idx % cols) * cell, (idx / cols) * cell, cell, cell)
	var frames: Array = m.get("frames", [])
	if idx >= frames.size():
		return
	var fa: Dictionary = frames[idx]
	var fb: Dictionary = frames[int(info["start"]) + i1]
	var foot: Vector2 = Vector2(float(m["foot"][0]), float(m["foot"][1]))
	_hand = Vector2(float(fa["hand"][0]), float(fa["hand"][1])).lerp(Vector2(float(fb["hand"][0]), float(fb["hand"][1])), f * 0.35) - foot
	_ang = lerpf(float(fa["sword"]), float(fb["sword"]), f)
	var hb: Array = fa.get("hand_b", fa["hand"])
	_hand_b = Vector2(float(hb[0]), float(hb[1])) - foot
	if _weapon == null:
		return
	_weapon.position = _hand
	_weapon.rotation = deg_to_rad(_ang)
	if _off != null:
		_off.position = _hand_b
		_off.rotation = deg_to_rad(float(fa.get("sword_b", 90.0)))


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
	if _soldier:
		_soldier_refresh()
	else:
		var row: int = 0 if mob.kind == "grunt" else 1
		_spr.region_rect = Rect2(_frame() * CELL, row * CELL, CELL, CELL)
	var sz: float = float(SIZE.get(mob.kind, 1.0))
	scale = Vector2(mob.face * sz, sz)
	if mob.state == "hurt" and mob.state_t <= 1:
		_flash = 1.0
	_flash = maxf(0.0, _flash - delta * 6.0)
	var a: float = 1.0
	var c: Color = tint
	if mob.revive_t > 0:
		# 뼈: 누워 있다가 일어나기 전 푸르게 깜빡
		a = 0.7
		if mob.revive_t < 30 and (mob.revive_t / 4) % 2 == 0:
			c = Color(0.6, 1.4, 0.8)
	elif mob.fuse_t > 0:
		# 불: 터지기 전 붉게 깜빡(점점 빨리)
		var per: int = 3 if mob.fuse_t < 20 else 6
		if (mob.fuse_t / per) % 2 == 0:
			c = Color(2.2, 1.0, 0.5)
	elif mob.kind == "bomber" and mob.state == "windup":
		# 폭탄병: 심지가 타는 동안 주황으로 깜빡(점점 빨리)
		var left: int = int(mob.spec()["windup"]) - mob.state_t
		if (left / (3 if left < 15 else 6)) % 2 == 0:
			c = Color(2.2, 1.2, 0.5)
	elif mob.kind == "shaman" and mob.state == "windup":
		c = Color(c.r * 0.8, c.g * (1.0 + 0.6 * float(mob.state_t) / 60.0), c.b * 0.8)
	elif mob.state == "dead":
		a = clampf(1.0 - (mob.state_t - 30) / 40.0, 0.0, 1.0)
	modulate = Color(c.r + _flash * 3, c.g + _flash * 3, c.b + _flash * 3, a)
	visible = a > 0.0
	queue_redraw()


func _draw() -> void:
	if mob == null or not mob.alive():
		return
	if _soldier and mob.kind == "archer":
		_draw_bowstring()
	# 예고: 머리 위 붉은 느낌표가 차오른다
	if mob.telegraphing():
		var total: int = Mob.GRUNT_WINDUP if mob.kind == "grunt" else Mob.WISP_WINDUP
		if _soldier:
			total = int(mob.spec()["windup"])
		var k: float = clampf(float(mob.state_t) / total, 0.0, 1.0)
		var top: float = -52.0 if mob.kind == "grunt" else -24.0
		if _soldier:
			top = -80.0
		var col: Color = Color(1.0, 0.35 + 0.4 * (1.0 - k), 0.3, 0.6 + 0.4 * k)
		draw_rect(Rect2(-1.5, top - 10.0, 3.0, 7.0), col)
		draw_rect(Rect2(-1.5, top - 1.0, 3.0, 3.0), col)
	if mob.stun_t > 0:
		var ph: float = Engine.get_process_frames() * 0.12
		var top2: float = -50.0 if mob.kind == "grunt" else (-78.0 if _soldier else -22.0)
		for i: int in 2:
			var a: float = ph + i * PI
			draw_rect(Rect2(Vector2(cos(a) * 7.0 - 1.0, top2 + sin(a) * 2.0).floor(), Vector2(3, 3)), Color(1, 0.9, 0.4))


## 궁수의 시위: 당기는 동안은 뒷손까지 꺾이고 화살이 메겨진다.
func _draw_bowstring() -> void:
	var ends: Array = _art.get("ends", [])
	if ends.size() < 2:
		return
	var hand: Vector2 = Vector2(_art["hand"])
	var r: float = deg_to_rad(_ang)
	var top: Vector2 = _hand + (Vector2(ends[0]) - hand).rotated(r)
	var bot: Vector2 = _hand + (Vector2(ends[1]) - hand).rotated(r)
	var col: Color = Color(0.9, 0.88, 0.8, 0.9)
	if mob.state == "windup" and mob.alive():
		var pull: Vector2 = _hand_b
		draw_line(top, pull, col, 1.0)
		draw_line(pull, bot, col, 1.0)
		# 메긴 화살: 뒷손에서 활 앞까지
		var tipp: Vector2 = _hand + Vector2(8, 0)
		draw_line(pull, tipp, Color("c8a070"), 1.0)
		draw_rect(Rect2(tipp - Vector2(0, 1), Vector2(3, 3)), Color("dfe6ea"))
	else:
		draw_line(top, bot, col, 1.0)
