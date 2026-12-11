class_name DefenseView
extends Node2D
## 성문 지키기 그림(싸움 면, 졸개보다 뒤): 성문, 세울 자리, 세운 것(소환 이펙트 그림), 탄, 벽·성문 체력.
## 규칙은 Defense(scripts/core)가 하고 여기는 그리기만 한다.

const GATE_W: float = 52.0
const GATE_H: float = 96.0
const BOLT_COL: Dictionary = {"turret": Color("ffb04a"), "cannon": Color("c8a070"), "frost": Color("9fe0ff")}

var battle: Battle
var ground_y: float = 300.0
var _views: Array = []
var _keys: Array[String] = []
var _gate_flash: float = 0.0
var _gate_shake: float = 0.0
var _wall_flash: Dictionary = {}
var _t: float = 0.0


func setup(b: Battle, gy: float) -> void:
	battle = b
	ground_y = gy
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i: int in Defense.SLOTS.size():
		_views.append(null)
		_keys.append("")
	for k: String in Defense.ORDER:
		FxSheet.warm(FxCatalog.find(String(Defense.info(k)["look"])))


func gate_hit() -> void:
	_gate_flash = 0.25
	_gate_shake = 0.3


func wall_hit(slot: int) -> void:
	_wall_flash[slot] = 0.2


func refresh(delta: float) -> void:
	_t += delta
	_gate_flash = maxf(0.0, _gate_flash - delta)
	_gate_shake = maxf(0.0, _gate_shake - delta)
	for k: int in _wall_flash.keys():
		_wall_flash[k] = float(_wall_flash[k]) - delta
		if float(_wall_flash[k]) <= 0.0:
			_wall_flash.erase(k)
	var d: Defense = battle.defense
	for i: int in d.towers.size():
		var t: Dictionary = d.towers[i]
		var key: String = "" if t.is_empty() else "%s:%d" % [t["kind"], int(t["lv"])]
		if key == _keys[i]:
			continue
		_keys[i] = key
		if _views[i] != null and is_instance_valid(_views[i]):
			(_views[i] as Node).queue_free()
		_views[i] = null
		if t.is_empty():
			continue
		var fx: FxSheet = FxSheet.new()
		var lv: int = int(t["lv"])
		fx.setup(FxCatalog.find(String(Defense.info(String(t["kind"]))["look"])), 1, 96.0 + 14.0 * (lv - 1))
		fx.forever = true
		fx.position = Vector2(Defense.SLOTS[i], ground_y)
		add_child(fx)
		_views[i] = fx
	queue_redraw()


func _draw() -> void:
	if battle == null:
		return
	var d: Defense = battle.defense
	_draw_gate(d)
	var resting: bool = d.resting()
	for i: int in Defense.SLOTS.size():
		var x: float = Defense.SLOTS[i]
		var t: Dictionary = d.towers[i]
		# 자리: 돌 받침
		var pad: Color = Color(0.55, 0.5, 0.42, 0.9) if t.is_empty() else Color(0.35, 0.32, 0.3, 0.9)
		draw_rect(Rect2(x - 18, ground_y - 3, 36, 5), pad)
		draw_rect(Rect2(x - 14, ground_y - 5, 28, 2), pad.lightened(0.25))
		if t.is_empty():
			if resting:
				_draw_plus(Vector2(x, ground_y - 40.0))
			continue
		var lv: int = int(t["lv"])
		for s: int in lv:
			_draw_star(Vector2(x - (lv - 1) * 5.0 + s * 10.0, ground_y + 9.0))
		if String(t["kind"]) == "wall":
			var mh: int = Defense.max_hp_of(t)
			_bar(Vector2(x - 16, ground_y - 62), 32.0, float(t["hp"]) / float(mh), Color("c8a070"))
			if _wall_flash.has(i):
				draw_rect(Rect2(x - 14, ground_y - 56, 28, 56), Color(1, 1, 1, 0.5))
		elif resting:
			_draw_up(Vector2(x, ground_y - 84.0 - 10.0 * (lv - 1)), d.price(i, "") >= 0)
	for bo: Dictionary in d.bolts:
		var c: Color = BOLT_COL.get(String(bo["kind"]), Color.WHITE)
		var p: Vector2 = Vector2(float(bo["x"]), ground_y + float(bo["y"]))
		var r: float = 4.0 if String(bo["kind"]) == "cannon" else 2.5
		draw_circle(p, r + 2.0, Color(c.r, c.g, c.b, 0.3))
		draw_circle(p, r, c)
		draw_line(p, p - Vector2(float(bo["vx"]), float(bo["vy"])) * 1.6, Color(c.r, c.g, c.b, 0.6), 2.0)


func _bar(at: Vector2, w: float, k: float, c: Color) -> void:
	draw_rect(Rect2(at, Vector2(w, 4)), Color(0.05, 0.04, 0.07, 0.85))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2((w - 2) * clampf(k, 0.0, 1.0), 2)), c)


## 성문: 돌 탑 둘 사이 나무 문. 체력이 줄면 금이 가고, 맞으면 번쩍.
func _draw_gate(d: Defense) -> void:
	var x: float = Defense.GATE_X + (sin(_t * 80.0) * 2.0 if _gate_shake > 0.0 else 0.0)
	var gy: float = ground_y
	var stone: Color = Color("6b6577")
	var dark: Color = Color("3c3846")
	var k: float = float(d.gate_hp) / float(Defense.GATE_HP)
	# 탑 둘
	for side: float in [-1.0, 1.0]:
		var tx: float = x + side * (GATE_W * 0.5 + 6.0) - 9.0
		draw_rect(Rect2(tx, gy - GATE_H - 18, 18, GATE_H + 18), stone)
		draw_rect(Rect2(tx, gy - GATE_H - 18, 18, 3), stone.lightened(0.2))
		for b: int in 3:
			draw_rect(Rect2(tx + b * 7 - 1, gy - GATE_H - 26, 5, 8), stone)
		for row: int in 6:
			draw_line(Vector2(tx, gy - 16 * row - 8), Vector2(tx + 18, gy - 16 * row - 8), dark, 1.0)
	# 아치 문
	var top: float = gy - GATE_H
	draw_rect(Rect2(x - GATE_W * 0.5, top, GATE_W, GATE_H), stone)
	var door: Rect2 = Rect2(x - GATE_W * 0.5 + 6, top + 14, GATE_W - 12, GATE_H - 14)
	draw_rect(door, Color("7a4a2a") if d.gate_hp > 0 else Color("2a1a12"))
	draw_circle(Vector2(x, top + 14), (GATE_W - 12) * 0.5, Color("7a4a2a") if d.gate_hp > 0 else Color("2a1a12"))
	for i: int in 4:
		var px: float = door.position.x + 4 + i * (door.size.x - 8) / 3.0
		draw_line(Vector2(px, door.position.y - 6), Vector2(px, gy), Color("5a3420"), 1.0)
	for yy: float in [top + 34, top + 70]:
		draw_rect(Rect2(door.position.x, yy, door.size.x, 4), Color("3a3a44"))
	# 금
	if k < 0.66:
		draw_polyline(PackedVector2Array([Vector2(x - 8, top + 20), Vector2(x - 2, top + 40), Vector2(x - 10, top + 58)]), Color("1a0e08"), 2.0)
	if k < 0.33:
		draw_polyline(PackedVector2Array([Vector2(x + 10, top + 30), Vector2(x + 3, top + 55), Vector2(x + 12, top + 80)]), Color("1a0e08"), 2.0)
	if _gate_flash > 0.0:
		draw_rect(Rect2(x - GATE_W * 0.5, top, GATE_W, GATE_H), Color(1, 0.4, 0.3, _gate_flash * 2.0))
	_bar(Vector2(x - 30, top - 34), 60.0, k, Color("e8c170") if k > 0.33 else Color("d9626b"))


func _draw_plus(c: Vector2) -> void:
	var bob: float = sin(_t * 4.0) * 2.0
	c.y += bob
	draw_circle(c, 13.0, Color(0.1, 0.09, 0.14, 0.8))
	draw_arc(c, 13.0, 0.0, TAU, 24, Color("e8c170"), 2.0)
	draw_rect(Rect2(c.x - 6, c.y - 1.5, 12, 3), Color("e8c170"))
	draw_rect(Rect2(c.x - 1.5, c.y - 6, 3, 12), Color("e8c170"))


func _draw_up(c: Vector2, ok: bool) -> void:
	if not ok:
		return
	var col: Color = Color("7fd1a8")
	c.y += sin(_t * 4.0) * 2.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 1), c + Vector2(3, 1), c + Vector2(3, 7), c + Vector2(-3, 7), c + Vector2(-3, 1), c + Vector2(-7, 1)]), col)


func _draw_star(c: Vector2) -> void:
	var pts: PackedVector2Array = []
	for i: int in 10:
		var r: float = 4.0 if i % 2 == 0 else 1.8
		var a: float = -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, Color("e8c170"))


## 자리 i의 화면 위 누를 곳(세상 좌표): 비었으면 +, 세웠으면 그 위.
func tap_point(i: int) -> Vector2:
	var t: Dictionary = battle.defense.towers[i]
	if t.is_empty():
		return Vector2(Defense.SLOTS[i], ground_y - 40.0)
	return Vector2(Defense.SLOTS[i], ground_y - 80.0)
