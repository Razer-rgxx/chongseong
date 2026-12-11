class_name DefenseHud
extends Control
## 성문 지키기 손잡이(글 대신 그림): 위 가운데 금화·성문 체력, 쉬는 동안 오른쪽 위 ▶(바로 다음 무리, 둘레 = 남은 시간),
## 자리의 +를 누르면 세울 것 6가지 카드(그림·값), 세운 것(몸이나 위의 ↑ 값 단추)을 누르면 강화 카드. 모자란 값은 빨갛게.
## 누른 것은 모아 두었다가 take()로 Battle.step 입력에 넣는다. 여기서 받은 손가락은 이동 막대로 넘기지 않는다.

const CARD: Vector2 = Vector2(104, 120)
const GAP: float = 10.0
const MENU_Y: float = 190.0
const GO_R: float = 44.0

var battle: Battle
var view: DefenseView
var _pending: Dictionary = {}
var _slot: int = -1
var _cards: Array[Dictionary] = []
var _poor: float = 0.0
var _gold_shown: float = 0.0
var _font: Font
var _t: float = 0.0


func setup(b: Battle, v: DefenseView) -> void:
	battle = b
	view = v
	_gold_shown = b.defense.gold(b)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load(UiTheme.FONT_PATH) if ResourceLoader.exists(UiTheme.FONT_PATH) else ThemeDB.fallback_font


func take() -> Dictionary:
	var out: Dictionary = _pending
	_pending = {}
	return out


func poor() -> void:
	_poor = 0.5


func _go_center() -> Vector2:
	return Vector2(size.x - 92.0, 176.0)


func _input(event: InputEvent) -> void:
	if battle == null or battle.over or not (event is InputEventScreenTouch) or not (event as InputEventScreenTouch).pressed:
		return
	var p: Vector2 = (event as InputEventScreenTouch).position
	var d: Defense = battle.defense
	if _slot >= 0:
		for c: Dictionary in _cards:
			if (c["rect"] as Rect2).has_point(p):
				if bool(c["ok"]):
					if String(c["act"]) == "build":
						_pending["build"] = [_slot, String(c["kind"])]
					else:
						_pending["up"] = _slot
				else:
					poor()
				_close()
				get_viewport().set_input_as_handled()
				return
	if d.resting():
		if p.distance_to(_go_center()) <= GO_R + 8.0:
			_pending["go"] = true
			_close()
			get_viewport().set_input_as_handled()
			return
		var lp: Vector2 = view.get_global_transform().affine_inverse() * p
		for i: int in Defense.SLOTS.size():
			if view.hits(i, lp):
				if _slot == i:
					_close()
				else:
					_open(i)
				get_viewport().set_input_as_handled()
				return
	if _slot >= 0:
		# 다른 곳을 누르면 닫는다
		_close()
		get_viewport().set_input_as_handled()


func _open(i: int) -> void:
	_close()
	var d: Defense = battle.defense
	var t: Dictionary = d.towers[i]
	var list: Array[Dictionary] = []
	if t.is_empty():
		for k: String in Defense.ORDER:
			list.append({"act": "build", "kind": k, "lv": 1, "cost": Defense.cost_of(k, 1)})
	else:
		var c: int = d.price(i, "")
		if c < 0:
			return
		list.append({"act": "up", "kind": String(t["kind"]), "lv": int(t["lv"]) + 1, "cost": c})
	_slot = i
	var w: float = list.size() * CARD.x + (list.size() - 1) * GAP
	var x0: float = (size.x - w) * 0.5
	for j: int in list.size():
		var c2: Dictionary = list[j]
		c2["rect"] = Rect2(x0 + j * (CARD.x + GAP), MENU_Y, CARD.x, CARD.y)
		c2["ok"] = d.gold(battle) >= int(c2["cost"])
		_cards.append(c2)


func _close() -> void:
	_slot = -1
	_cards.clear()


func _process(delta: float) -> void:
	_t += delta
	_poor = maxf(0.0, _poor - delta)
	if battle == null:
		return
	var g: int = battle.defense.gold(battle)
	_gold_shown = move_toward(_gold_shown, g, maxf(1.0, absf(g - _gold_shown)) * delta * 8.0)
	if battle.over or (_slot >= 0 and not battle.defense.resting()):
		_close()
	# 값이 바뀌면(금화) 카드 밝기를 다시
	for c: Dictionary in _cards:
		c["ok"] = g >= int(c["cost"])
	queue_redraw()


func _draw() -> void:
	if battle == null:
		return
	var d: Defense = battle.defense
	var cx: float = size.x * 0.5
	# 금화
	var gold_at: Vector2 = Vector2(cx - 70.0, 100.0)
	var shake: float = sin(_t * 70.0) * 4.0 if _poor > 0.0 else 0.0
	_coin(gold_at + Vector2(shake, 0), 14.0)
	var gcol: Color = UiTheme.BAD if _poor > 0.0 else UiTheme.ACCENT
	_text(gold_at + Vector2(22 + shake, 11), "%d" % roundi(_gold_shown), 33, gcol)
	# 성문 체력
	var gx: float = cx + 50.0
	_gate_icon(Vector2(gx, 100.0))
	var k: float = float(d.gate_hp) / float(Defense.GATE_HP)
	draw_rect(Rect2(gx + 20, 93, 120, 14), Color(0.05, 0.04, 0.07, 0.85))
	draw_rect(Rect2(gx + 22, 95, 116 * k, 10), UiTheme.ACCENT if k > 0.33 else UiTheme.BAD)
	# 다시 일어날 수 있는 횟수(하트)
	for h: int in Defense.REVIVES_MAX:
		_heart(Vector2(gx + 162 + h * 26, 100), h < d.revives)
	# 쉬는 동안: ▶ 둘레가 남은 시간
	if d.resting() and not battle.over:
		var gc: Vector2 = _go_center()
		var left: float = float(d.rest_t) / float(Defense.BUILD_TICKS)
		var pulse: float = 1.0 + sin(_t * 5.0) * 0.04
		draw_circle(gc, GO_R * pulse, Color(0.1, 0.09, 0.14, 0.85))
		draw_arc(gc, GO_R * pulse, -PI / 2.0, -PI / 2.0 + TAU * left, 40, UiTheme.ACCENT, 5.0)
		draw_colored_polygon(PackedVector2Array([gc + Vector2(-12, -18), gc + Vector2(20, 0), gc + Vector2(-12, 18)]), UiTheme.ACCENT)
		_text(gc + Vector2(-12, GO_R + 30), "%d" % ceili(float(d.rest_t) / Battle.TICK_HZ), 22, UiTheme.DIM)
	# 카드
	for c: Dictionary in _cards:
		var r: Rect2 = c["rect"]
		var ok: bool = bool(c["ok"])
		draw_rect(r, Color(0.09, 0.08, 0.13, 0.94))
		draw_rect(r, UiTheme.ACCENT if ok else UiTheme.LINE, false, 2.0)
		var tt: Texture2D = DefenseView.tower_tex(String(c["kind"]), int(c["lv"]))
		if tt != null:
			# 세울 것 그림(발밑을 카드 아래쪽에), 카드에 맞게 줄인다
			var sc: float = 1.1
			draw_set_transform(r.position + Vector2(CARD.x * 0.5, 94.0), 0.0, Vector2(sc, sc))
			draw_texture(tt, -DefenseView.FOOT, Color.WHITE if ok else Color(0.45, 0.45, 0.5, 0.8))
			draw_set_transform(Vector2.ZERO)
		if String(c["act"]) == "up":
			for s: int in int(c["lv"]):
				_star(r.position + Vector2(CARD.x * 0.5 - (int(c["lv"]) - 1) * 9.0 + s * 18.0, 14.0))
		# 값: 모자라면 동전·숫자가 빨갛다
		_coin(r.position + Vector2(24, r.size.y - 14), 9.0, ok)
		_text(r.position + Vector2(38, r.size.y - 6), "%d" % int(c["cost"]), 22, UiTheme.ACCENT if ok else UiTheme.BAD)


func _text(at: Vector2, s: String, sz: int, col: Color) -> void:
	draw_string_outline(_font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 6, Color(0.05, 0.03, 0.08))
	draw_string(_font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func _coin(c: Vector2, r: float, ok: bool = true) -> void:
	var hi: Color = Color("e8c170") if ok else UiTheme.BAD
	var lo: Color = hi.darkened(0.35)
	draw_circle(c, r, lo)
	draw_circle(c + Vector2(-1, -1), r * 0.78, hi)
	draw_rect(Rect2(c.x - r * 0.15, c.y - r * 0.45, r * 0.3, r * 0.9), lo)


func _heart(c: Vector2, full: bool) -> void:
	var col: Color = UiTheme.BAD if full else Color(0.3, 0.27, 0.33, 0.8)
	draw_circle(c + Vector2(-4.5, -3), 5.5, col)
	draw_circle(c + Vector2(4.5, -3), 5.5, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -1), c + Vector2(10, -1), c + Vector2(0, 10)]), col)


func _gate_icon(c: Vector2) -> void:
	var gt: Texture2D = DefenseView.tex("gate_0")
	if gt != null:
		draw_set_transform(c, 0.0, Vector2(0.25, 0.25))
		draw_texture(gt, -Vector2(48, 68))
		draw_set_transform(Vector2.ZERO)


func _star(c: Vector2) -> void:
	var pts: PackedVector2Array = []
	for i: int in 10:
		var r: float = 8.0 if i % 2 == 0 else 3.5
		var a: float = -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, UiTheme.ACCENT)
