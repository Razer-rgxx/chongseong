class_name DefenseView
extends Node2D
## 성문 지키기 그림(싸움 면, 졸개보다 뒤): 성문, 세울 자리, 세운 것, 탄, 벽·성문 체력.
## 규칙은 Defense(scripts/core)가 하고 여기는 그리기만 한다.

const BOLT_COL: Dictionary = {"turret": Color("ffb04a"), "cannon": Color("c8a070"), "frost": Color("9fe0ff")}
## 그림은 pixelcore로 구운 것(tools/art/defense_kit.js → slice_defense.py). 세울 것 칸 64×96 발밑 (32, 94), 성문 96×136 발밑 (48, 134).
const DIR: String = "res://assets/defense/"
const FOOT: Vector2 = Vector2(32, 94)
const GATE_FOOT: Vector2 = Vector2(48, 134)

var battle: Battle
var ground_y: float = 300.0
var _gate_flash: float = 0.0
var _gate_shake: float = 0.0
var _wall_flash: Dictionary = {}
var _kick: Dictionary = {}
var _glow: Dictionary = {}
var _t: float = 0.0
static var _tex: Dictionary = {}
static var _top: Dictionary = {}
var _font: Font


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var path: String = DIR + name + ".png"
		_tex[name] = load(path) if ResourceLoader.exists(path) else null
	return _tex[name]


## 세운 것 그림(종류·단)
static func tower_tex(kind: String, lv: int) -> Texture2D:
	return tex("%s_%d" % [kind, clampi(lv, 1, Defense.MAX_LV)])


func setup(b: Battle, gy: float) -> void:
	battle = b
	ground_y = gy
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font = load(UiTheme.FONT_PATH) if ResourceLoader.exists(UiTheme.FONT_PATH) else ThemeDB.fallback_font


## 세운 것 그림의 높이(발밑에서 꼭대기까지, 빈 칸 빼고).
static func tower_height(kind: String, lv: int) -> float:
	var key: String = "%s_%d" % [kind, lv]
	if not _top.has(key):
		var t: Texture2D = tower_tex(kind, lv)
		var h: float = 60.0
		if t != null:
			var used: Rect2i = t.get_image().get_used_rect()
			h = FOOT.y - float(used.position.y)
		_top[key] = h
	return float(_top[key])


## 강화 단추(세운 것 위, 세상 좌표): 가운데·크기.
const PILL: Vector2 = Vector2(78, 30)


func pill_center(i: int) -> Vector2:
	var t: Dictionary = battle.defense.towers[i]
	return Vector2(Defense.SLOTS[i], ground_y - tower_height(String(t["kind"]), int(t["lv"])) - 24.0)


func gate_hit() -> void:
	_gate_flash = 0.25
	_gate_shake = 0.3


func wall_hit(slot: int) -> void:
	_wall_flash[slot] = 0.2


## 쏠 때 뒤로 밀렸다 돌아온다
func fire(slot: int) -> void:
	_kick[slot] = 0.18


## 토템이 고칠 때 반짝
func glow(slot: int) -> void:
	_glow[slot] = 0.5


func refresh(delta: float) -> void:
	_t += delta
	_gate_flash = maxf(0.0, _gate_flash - delta)
	_gate_shake = maxf(0.0, _gate_shake - delta)
	for dict: Dictionary in [_wall_flash, _kick, _glow]:
		for k: int in dict.keys():
			dict[k] = float(dict[k]) - delta
			if float(dict[k]) <= 0.0:
				dict.erase(k)
	queue_redraw()


func _draw() -> void:
	if battle == null:
		return
	var d: Defense = battle.defense
	_draw_gate(d)
	_draw_spawn_zone()
	var resting: bool = d.resting()
	for i: int in Defense.SLOTS.size():
		var x: float = Defense.SLOTS[i]
		var t: Dictionary = d.towers[i]
		if t.is_empty():
			var pad: Color = Color(0.55, 0.5, 0.42, 0.9)
			draw_rect(Rect2(x - 18, ground_y - 3, 36, 5), pad)
			draw_rect(Rect2(x - 14, ground_y - 5, 28, 2), pad.lightened(0.25))
			if resting:
				_draw_plus(Vector2(x, ground_y - 40.0))
			continue
		var lv: int = int(t["lv"])
		var kind: String = String(t["kind"])
		var tx: Texture2D = tower_tex(kind, lv)
		var back: float = float(_kick.get(i, 0.0)) / 0.18 * 4.0
		if tx != null:
			var at: Vector2 = Vector2(x - back, ground_y) - FOOT
			draw_texture(tx, at)
			if _wall_flash.has(i):
				draw_texture(tx, at, Color(3, 3, 3, float(_wall_flash[i]) * 4.0))
			if _glow.has(i):
				draw_texture(tx, at, Color(1.6, 2.6, 1.6, float(_glow[i])))
		for s: int in lv:
			_draw_star(Vector2(x - (lv - 1) * 5.0 + s * 10.0, ground_y + 9.0))
		if kind == "wall":
			var mh: int = Defense.max_hp_of(t)
			_bar(Vector2(x - 16, ground_y - tower_height(kind, lv) - 7.0), 32.0, float(t["hp"]) / float(mh), Color("c8a070"))
		if resting and d.price(i, "") >= 0:
			_draw_pill(i, d.price(i, ""), d.gold(battle) >= d.price(i, ""))
	for bo: Dictionary in d.bolts:
		var p: Vector2 = Vector2(float(bo["x"]), ground_y + float(bo["y"]))
		var bt: Texture2D = tex("bolt_" + String(bo["kind"]))
		if bt == null:
			continue
		draw_set_transform(p, atan2(float(bo["vy"]), float(bo["vx"])))
		draw_texture(bt, Vector2(-8, -8))
		draw_set_transform(Vector2.ZERO)


func _bar(at: Vector2, w: float, k: float, c: Color) -> void:
	draw_rect(Rect2(at, Vector2(w, 4)), Color(0.05, 0.04, 0.07, 0.85))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2((w - 2) * clampf(k, 0.0, 1.0), 2)), c)


## 성문: 체력에 따라 멀쩡·금 감·부서짐 그림. 맞으면 흔들리고 붉게 번쩍.
func _draw_gate(d: Defense) -> void:
	var x: float = Defense.GATE_X + (sin(_t * 80.0) * 2.0 if _gate_shake > 0.0 else 0.0)
	var k: float = float(d.gate_hp) / float(Defense.GATE_HP)
	var st: int = 0 if k > 0.66 else (1 if k > 0.25 else 2)
	var gt: Texture2D = tex("gate_%d" % st)
	var at: Vector2 = Vector2(x, ground_y) - GATE_FOOT
	if gt != null:
		draw_texture(gt, at)
		if _gate_flash > 0.0:
			draw_texture(gt, at, Color(3, 1.2, 1, _gate_flash * 2.5))
	_bar(Vector2(x - 30, at.y - 12), 60.0, k, Color("e8c170") if k > 0.33 else Color("d9626b"))


func _draw_plus(c: Vector2) -> void:
	var bob: float = sin(_t * 4.0) * 2.0
	c.y += bob
	draw_circle(c, 13.0, Color(0.1, 0.09, 0.14, 0.8))
	draw_arc(c, 13.0, 0.0, TAU, 24, Color("e8c170"), 2.0)
	draw_rect(Rect2(c.x - 6, c.y - 1.5, 12, 3), Color("e8c170"))
	draw_rect(Rect2(c.x - 1.5, c.y - 6, 3, 12), Color("e8c170"))


## 졸개가 나오는 곳(나는 못 들어간다): 붉은 그늘과 점선.
func _draw_spawn_zone() -> void:
	var x0: float = Defense.ME_MAX_X + 14.0
	var x1: float = battle.right_wall + Battle.EDGE
	draw_rect(Rect2(x0, ground_y - 260.0, x1 - x0, 262.0), Color(0.45, 0.02, 0.05, 0.16))
	var y: float = ground_y - 250.0
	while y < ground_y:
		draw_rect(Rect2(x0 - 1.0, y, 3.0, 10.0), Color(0.95, 0.25, 0.25, 0.55))
		y += 18.0


## 강화 단추: ↑ + 동전 + 값. 금화가 모자라면 테두리·값이 빨갛다.
func _draw_pill(i: int, cost: int, ok: bool) -> void:
	var c: Vector2 = pill_center(i) + Vector2(0, sin(_t * 4.0 + i) * 2.0)
	var r: Rect2 = Rect2(c - PILL * 0.5, PILL)
	var edge: Color = Color("7fd1a8") if ok else UiTheme.BAD
	draw_rect(r, Color(0.07, 0.06, 0.1, 0.9))
	draw_rect(r, edge, false, 2.0)
	# ↑
	var a: Vector2 = r.position + Vector2(13, 15)
	draw_colored_polygon(PackedVector2Array([a + Vector2(0, -9), a + Vector2(8, 0), a + Vector2(3, 0), a + Vector2(3, 8), a + Vector2(-3, 8), a + Vector2(-3, 0), a + Vector2(-8, 0)]), edge)
	# 동전 + 값
	var cc: Vector2 = r.position + Vector2(33, 15)
	var cc_col: Color = Color("e8c170") if ok else UiTheme.BAD
	draw_circle(cc, 7.0, cc_col.darkened(0.35))
	draw_circle(cc + Vector2(-0.5, -0.5), 5.4, cc_col)
	var txt: String = "%d" % cost
	draw_string_outline(_font, r.position + Vector2(43, 22), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0.05, 0.03, 0.08))
	draw_string(_font, r.position + Vector2(43, 22), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("e8c170") if ok else UiTheme.BAD)


func _draw_star(c: Vector2) -> void:
	var pts: PackedVector2Array = []
	for i: int in 10:
		var r: float = 4.0 if i % 2 == 0 else 1.8
		var a: float = -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, Color("e8c170"))


## 자리 i의 화면 위 누를 곳(세상 좌표): 비었으면 +, 세웠으면 강화 단추.
func tap_point(i: int) -> Vector2:
	var t: Dictionary = battle.defense.towers[i]
	if t.is_empty():
		return Vector2(Defense.SLOTS[i], ground_y - 40.0)
	return pill_center(i)


## 자리 i를 눌렀는가(세상 좌표 p): +·강화 단추 둘레, 또는 세운 것 몸.
func hits(i: int, p: Vector2) -> bool:
	if p.distance_to(tap_point(i)) <= 40.0:
		return true
	var t: Dictionary = battle.defense.towers[i]
	if t.is_empty():
		return false
	var h: float = tower_height(String(t["kind"]), int(t["lv"]))
	return Rect2(Defense.SLOTS[i] - 30.0, ground_y - h, 60.0, h + 8.0).has_point(p)
