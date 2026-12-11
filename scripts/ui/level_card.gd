class_name LevelCard
extends CanvasLayer
## 레벨 업·숙련 단 업 연출(글 설명 없음): 어두워지고 → 빛살이 돌고 → 방패가 쾅 내려앉으며 수가 올라가고 → 불꽃이 튀고
## → 보상 카드가 한 장씩 돌며 날아든다. 누르면 다음(숙련) 장면, 다시 누르면 닫힌다.
## 내용은 Level.gain()이 돌려준 것(보상은 이미 저장에 들어가 있다).

const GOLD: Color = Color("f2c14e")
const SKY: Color = Color("8fd3ff")

var _root: Control
var _stage: Control
var _phases: Array[Dictionary] = []
var _ready_tap: bool = false
var _closing: bool = false


## 돌아가는 빛살.
class Rays extends Control:
	var col: Color = Color("f2c14e")
	var spin: float = 0.0

	func _process(delta: float) -> void:
		spin += delta * 0.35
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = size.length()
		for i: int in 14:
			var a: float = spin + TAU * i / 14
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.09) * r, c + Vector2.from_angle(a + 0.09) * r]), Color(col, 0.12))
		for i: int in 5:
			draw_circle(c, 210.0 - i * 34.0, Color(col, 0.05 + i * 0.03))


## 튀는 불꽃.
class Burst extends Control:
	var col: Color = Color("f2c14e")
	var parts: Array[Dictionary] = []

	func fire(n: int) -> void:
		for i: int in n:
			var a: float = randf() * TAU
			parts.append({"p": size * 0.5, "v": Vector2.from_angle(a) * randf_range(260.0, 720.0), "life": randf_range(0.6, 1.2), "t": 0.0, "s": randf_range(3.0, 8.0)})

	func _process(delta: float) -> void:
		for p: Dictionary in parts:
			p["t"] = float(p["t"]) + delta
			p["v"] = (p["v"] as Vector2) * pow(0.12, delta) + Vector2(0, 520.0 * delta)
			p["p"] = (p["p"] as Vector2) + (p["v"] as Vector2) * delta
		parts = parts.filter(func(p: Dictionary) -> bool: return float(p["t"]) < float(p["life"]))
		queue_redraw()

	func _draw() -> void:
		for p: Dictionary in parts:
			var k: float = 1.0 - float(p["t"]) / float(p["life"])
			var s: float = float(p["s"]) * k
			var c: Color = Color.WHITE.lerp(col, 1.0 - k) if k > 0.6 else col
			draw_rect(Rect2((p["p"] as Vector2) - Vector2(s, s) * 0.5, Vector2(s, s)), Color(c, k))


## 오른 게 없으면 아무것도 안 띄운다.
static func pop(parent: Node, r: Dictionary) -> void:
	var c: LevelCard = LevelCard.new()
	var ups: Array = r.get("ups", [])
	var m_ups: Array = r.get("m_ups", [])
	if not ups.is_empty():
		var cards: Array[Dictionary] = []
		var coins: int = 0
		var scrolls: int = 0
		for u: Dictionary in ups:
			coins += int(u["coins"])
			scrolls += int(u["scrolls"])
			if String(u["item"]) != "":
				cards.append(RewardCard.item_card(String(u["item"])))
			if String(u["title"]) != "":
				cards.append({"kind": "title", "name": String(u["title"])})
		cards.append({"kind": "scrolls", "n": scrolls})
		cards.append({"kind": "coins", "n": coins})
		c._phases.append({"from": int(r["lv"]) - ups.size(), "to": int(r["lv"]), "col": GOLD, "head": "레벨 업", "cards": cards, "sword": false})
	if not m_ups.is_empty():
		var cards: Array[Dictionary] = []
		var coins: int = 0
		var scrolls: int = 0
		for u: Dictionary in m_ups:
			coins += int(u["coins"])
			scrolls += int(u["scrolls"])
			if String(u["item"]) != "":
				cards.append(RewardCard.item_card(String(u["item"])))
			if String(u["epithet"]) != "":
				cards.append({"kind": "epithet", "name": String(u["epithet"])})
		cards.append({"kind": "scrolls", "n": scrolls})
		cards.append({"kind": "coins", "n": coins})
		c._phases.append({"from": int(r["m"]) - m_ups.size(), "to": int(r["m"]), "col": SKY, "head": "숙련", "cards": cards, "sword": true})
	if c._phases.is_empty():
		c.free()
		return
	c.layer = 60
	parent.add_child(c)
	c._build()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiTheme.get_theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_input)
	add_child(_root)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	_root.modulate.a = 0.0
	_root.create_tween().tween_property(_root, "modulate:a", 1.0, 0.2)
	_play(_phases.pop_front())


func _play(ph: Dictionary) -> void:
	_ready_tap = false
	if _stage != null:
		_stage.queue_free()
	var vp: Vector2 = _root.get_viewport_rect().size
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.size = vp
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)
	var col: Color = ph["col"]
	var cy: float = vp.y * 0.33
	# 빛살
	var rays: Rays = Rays.new()
	rays.col = col
	rays.size = Vector2(vp.x, vp.x)
	rays.position = Vector2(0, cy - vp.x * 0.5)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.modulate.a = 0.0
	_stage.add_child(rays)
	rays.create_tween().tween_property(rays, "modulate:a", 1.0, 0.5).set_delay(0.25)
	# 숙련이면 방패 뒤에 검
	if bool(ph["sword"]):
		var sw: SwordData = Game.current_sword()
		var card: SwordCard = SwordCard.new()
		card.setup(sw.design, sw.engrave, 6)
		var csz: Vector2 = card.custom_minimum_size
		card.pivot_offset = csz * 0.5
		card.position = Vector2(vp.x * 0.5, cy) - csz * 0.5
		card.rotation = PI / 4
		card.modulate.a = 0.0
		_stage.add_child(card)
		var tw0: Tween = card.create_tween().set_parallel(true)
		tw0.tween_property(card, "modulate:a", 1.0, 0.3).set_delay(0.1)
		tw0.tween_property(card, "rotation", -PI / 4, 0.5).set_delay(0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 방패: 크게 떨어져 내려앉고(흔들림) 수가 하나씩 오른다
	var badge: LevelBadge = LevelBadge.make(int(ph["from"]), 190.0, col)
	badge.position = Vector2(vp.x * 0.5, cy) - badge.size * 0.5
	badge.scale = Vector2(3.0, 3.0)
	badge.modulate.a = 0.0
	_stage.add_child(badge)
	var burst: Burst = Burst.new()
	burst.col = col
	burst.size = Vector2(vp.x, vp.x)
	burst.position = Vector2(0, cy - vp.x * 0.5)
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(burst)
	var tw: Tween = badge.create_tween()
	tw.tween_property(badge, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(badge, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		burst.fire(46)
		_shake(10.0))
	var from: int = ph["from"]
	var to: int = ph["to"]
	for v: int in range(from + 1, to + 1):
		tw.tween_interval(0.16 if v > from + 1 else 0.08)
		tw.tween_callback(func() -> void:
			badge.n = v
			badge.scale = Vector2(1.3, 1.3)
			if v == to:
				burst.fire(30))
		tw.tween_property(badge, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 머리 글(레벨 업 / 숙련): 쾅 찍힌다
	var head: Label = UiTheme.label(String(ph["head"]), 72, col.lightened(0.2), false)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	head.add_theme_constant_override("outline_size", 14)
	head.size = Vector2(vp.x, 100)
	head.position = Vector2(0, cy - 230)
	head.pivot_offset = head.size * 0.5
	head.scale = Vector2(0.2, 0.2)
	head.modulate.a = 0.0
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(head)
	var th: Tween = head.create_tween()
	th.tween_interval(0.3)
	th.tween_property(head, "modulate:a", 1.0, 0.05)
	th.parallel().tween_property(head, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 보상 카드: 아래에서 날아들며 세로축으로 한 바퀴
	var cards: Array = ph["cards"]
	var per_row: int = mini(cards.size(), 3)
	var cw: float = 172.0
	var ch: float = 214.0
	var gap: float = 20.0
	var start_t: float = 0.45 + 0.24 * maxi(0, to - from)
	for i: int in cards.size():
		var row_i: int = i / per_row
		var in_row: int = mini(per_row, cards.size() - row_i * per_row)
		var k: int = i % per_row
		var x: float = vp.x * 0.5 + (k - (in_row - 1) * 0.5) * (cw + gap)
		var y: float = cy + 180.0 + row_i * (ch + gap)
		var rc: RewardCard = RewardCard.make(cards[i], Vector2(cw, ch), false, false)
		rc.pivot_offset = Vector2(cw, ch) * 0.5
		var home: Vector2 = Vector2(x - cw * 0.5, y)
		rc.position = home + Vector2(0, 420)
		rc.modulate.a = 0.0
		rc.scale = Vector2(0.0, 1.0)
		_stage.add_child(rc)
		var tc: Tween = rc.create_tween()
		tc.tween_interval(start_t + i * 0.14)
		tc.tween_property(rc, "modulate:a", 1.0, 0.06)
		tc.parallel().tween_property(rc, "position", home, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tc.parallel().tween_method(func(t: float) -> void: rc.scale = Vector2(cos(t * TAU), 1.0) * (0.8 + 0.2 * t), 0.0, 1.0, 0.45)
		tc.tween_callback(func() -> void: rc.scale = Vector2.ONE)
	var t_end: float = start_t + cards.size() * 0.14 + 0.45
	_root.create_tween().tween_callback(func() -> void: _ready_tap = true).set_delay(minf(t_end, 1.6))


func _shake(px: float) -> void:
	var tw: Tween = _stage.create_tween()
	for i: int in 5:
		tw.tween_property(_stage, "position", Vector2(randf_range(-px, px), randf_range(-px, px)) * (1.0 - i / 5.0), 0.035)
	tw.tween_property(_stage, "position", Vector2.ZERO, 0.04)


func _on_input(e: InputEvent) -> void:
	var pressed: bool = (e is InputEventMouseButton and (e as InputEventMouseButton).pressed) or (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed)
	if not pressed:
		return
	_root.accept_event()
	if _closing or not _ready_tap:
		return
	if not _phases.is_empty():
		_play(_phases.pop_front())
		return
	_closing = true
	var tw: Tween = _root.create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.18)
	tw.tween_callback(queue_free)
