class_name ForgeView
extends Control
## 대장간: 상처를 눌러 끌면 힘이 실리고, 놓으면 망치. 힘 칸 안이면 펴지고 세면 나빠진다.
## 이긴 상대의 힘을 상처에 새길 수도 있다.

signal leave

const ORIGIN := Vector2(230, 330)
const LENGTH := 780.0
const METER := Rect2(1090, 170, 34, 360)
const PULL := 300.0

var run: Run
var art: SwordArt
var sel: int = -1
var pulling: bool = false
var force: float = 0.0
var pointer: Vector2 = Vector2.ZERO
var swing: float = 0.0       ## 망치가 내려오는 꾸밈
var swing_at: Vector2 = Vector2.ZERO
var sparks: Array = []
var fx_rng := RandomNumberGenerator.new()

var canvas: Control
var info: Label
var msg: Label
var count: Label
var carve_btn: Button
var leave_btn: Button
var owner_label: Label


func _ready() -> void:
	size = Vector2(1280, 720)
	add_child(Pal.backdrop())
	art = SwordArt.get_art("res://assets/swords/mine_plain.png")
	var t := Pal.label("대장간", 34, Pal.HAIR, HORIZONTAL_ALIGNMENT_CENTER)
	t.position = Vector2(0, 30)
	t.size = Vector2(1280, 50)
	add_child(t)
	owner_label = Pal.label("", 17, Pal.STONE2, HORIZONTAL_ALIGNMENT_CENTER)
	owner_label.position = Vector2(0, 82)
	owner_label.size = Vector2(1280, 28)
	add_child(owner_label)
	canvas = Control.new()
	canvas.size = Vector2(1280, 720)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_canvas)
	add_child(canvas)
	info = Pal.label("", 20, Pal.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	info.position = Vector2(0, 470)
	info.size = Vector2(1000, 30)
	add_child(info)
	msg = Pal.label("", 18, Pal.HAIR2, HORIZONTAL_ALIGNMENT_CENTER)
	msg.position = Vector2(0, 505)
	msg.size = Vector2(1000, 30)
	add_child(msg)
	count = Pal.label("", 17, Pal.STONE2)
	count.position = Vector2(1060, 545)
	add_child(count)
	var help := Pal.label("상처를 눌러 끌면 힘이 실린다. 놓으면 망치가 떨어진다.", 16, Pal.STONE2, HORIZONTAL_ALIGNMENT_CENTER)
	help.position = Vector2(0, 130)
	help.size = Vector2(1000, 26)
	add_child(help)
	carve_btn = Pal.button("", 18)
	carve_btn.position = Vector2(220, 610)
	carve_btn.size = Vector2(520, 54)
	carve_btn.pressed.connect(_on_carve)
	add_child(carve_btn)
	leave_btn = Pal.button("", 18)
	leave_btn.position = Vector2(760, 610)
	leave_btn.size = Vector2(300, 54)
	leave_btn.pressed.connect(func() -> void: leave.emit())
	add_child(leave_btn)


func open(p_run: Run) -> void:
	run = p_run
	sel = 0 if not run.blade.wounds.is_empty() else -1
	pulling = false
	force = 0.0
	msg.text = ""
	sparks.clear()
	owner_label.text = "새 주인: %s" % run.wielder.name
	_refresh()


func _scale() -> float:
	return LENGTH / art.length()


## 텍스처 좌표 → 화면.
func to_screen(p: Vector2) -> Vector2:
	return ORIGIN + (p - Vector2(art.cx, art.grip_y)).rotated(PI * 0.5) * _scale()


func wound_screen(i: int) -> Vector2:
	var seen := {}
	for j in run.blade.wounds.size():
		var w: Dictionary = run.blade.wounds[j]
		var k: int = seen.get(w.spot, 0)
		seen[w.spot] = k + 1
		if j == i:
			var sp := WoundArt.spot_pos(art, w.spot, k)
			var p: Vector2 = sp[0]
			var e := art.edge(p.y)
			return to_screen(Vector2(lerpf(p.x, (e.x + e.y) * 0.5, 0.4), p.y))
	return Vector2.ZERO


func _refresh() -> void:
	var f := run.foe()
	count.text = "망치 %d번" % run.forge_strikes_left
	if sel >= 0 and sel < run.blade.wounds.size():
		var w: Dictionary = run.blade.wounds[sel]
		info.text = Blade.describe(w)
		carve_btn.disabled = run.forge_carves_left <= 0 or w.power != ""
	else:
		info.text = "상처가 없다" if run.blade.wounds.is_empty() else "상처를 고른다"
		carve_btn.disabled = true
	carve_btn.text = "새기기: %s (%s)" % [f.power_name, f.power_text]
	if run.forge_carves_left <= 0:
		carve_btn.text = "새김은 한 번뿐"
	var next := run.data.foes[run.foe_index + 1].name if run.foe_index + 1 < run.data.foes.size() else ""
	leave_btn.text = "떠나기  다음: %s" % next
	canvas.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if run == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = event.position
		if event.pressed:
			var best := -1
			var bd := 40.0
			for i in run.blade.wounds.size():
				var d := wound_screen(i).distance_to(pointer)
				if d < bd:
					bd = d
					best = i
			if best >= 0:
				sel = best
				pulling = run.forge_strikes_left > 0
				force = 0.0
				_refresh()
		elif pulling:
			pulling = false
			_strike()
	elif event is InputEventMouseMotion:
		pointer = event.position
		if pulling and sel >= 0:
			force = clampf(wound_screen(sel).distance_to(pointer) / PULL, 0.0, 1.0)
			canvas.queue_redraw()


func set_pull(i: int, f: float) -> void:
	sel = i
	pulling = true
	force = f
	_refresh()


func _strike() -> void:
	var at := wound_screen(sel)
	var r := run.forge_strike(sel, force)
	match r:
		"fixed":
			msg.text = "펴졌다"
			msg.add_theme_color_override("font_color", Pal.CYAN)
		"worse":
			msg.text = "너무 셌다. 더 나빠졌다"
			msg.add_theme_color_override("font_color", Pal.WINE2)
		"weak":
			msg.text = "약했다. 그대로다"
			msg.add_theme_color_override("font_color", Pal.STONE2)
		_:
			return
	swing = 0.2
	swing_at = at
	for i in 20:
		var a := fx_rng.randf_range(PI * 1.1, PI * 1.9)
		var life := fx_rng.randf_range(0.2, 0.5)
		sparks.append({"p": at, "v": Vector2(cos(a), sin(a)) * fx_rng.randf_range(150, 520), "life": life, "max": life})
	if r == "fixed":
		sel = 0 if not run.blade.wounds.is_empty() else -1
	force = 0.0
	_refresh()


func _on_carve() -> void:
	if sel >= 0 and run.forge_carve(sel):
		msg.text = "%s을 새겼다" % run.foe().power_name
		msg.add_theme_color_override("font_color", Pal.CYAN)
		_refresh()


func _process(delta: float) -> void:
	if swing > 0.0 or not sparks.is_empty() or pulling:
		swing = maxf(0.0, swing - delta)
		for s in sparks:
			s.life -= delta
			s.v += Vector2(0, 900) * delta
			s.p += s.v * delta
		sparks = sparks.filter(func(s: Dictionary) -> bool: return s.life > 0.0)
		canvas.queue_redraw()


func _draw_canvas() -> void:
	if run == null:
		return
	var s := _scale()
	# 모루
	canvas.draw_rect(Rect2(170, 372, 760, 30), Pal.INK)
	canvas.draw_rect(Rect2(176, 376, 748, 22), Pal.INK2)
	canvas.draw_rect(Rect2(420, 400, 260, 46), Pal.INK)
	# 칼(누운 채)
	canvas.draw_set_transform(ORIGIN, PI * 0.5, Vector2(s, s))
	canvas.draw_texture(art.texture, -Vector2(art.cx, art.grip_y))
	WoundArt.draw_wounds(canvas, art, run.blade.wounds, 1.0, Vector2(256, 256) - Vector2(art.cx, art.grip_y))
	canvas.draw_set_transform(Vector2.ZERO)
	# 고른 상처 표시
	for i in run.blade.wounds.size():
		var p := wound_screen(i)
		var c := Pal.CYAN if i == sel else Color(Pal.TEXT, 0.35)
		canvas.draw_arc(p, 26.0, 0.0, TAU, 32, c, 2.5 if i == sel else 1.5)
	# 끌기 줄과 망치
	if sel >= 0 and sel < run.blade.wounds.size():
		var p := wound_screen(sel)
		if pulling:
			canvas.draw_line(p, pointer, Color(Pal.HAIR, 0.5), 2.0)
		var lift := 40.0 + force * 150.0
		if swing > 0.0:
			lift = 40.0 * (swing / 0.2)
			p = swing_at
		_hammer(p + Vector2(0, -lift), -0.25 - force * 0.6 if swing <= 0.0 else -0.1)
	# 힘 막대
	var m := METER
	canvas.draw_rect(m.grow(3), Pal.INK)
	canvas.draw_rect(m, Pal.INK2)
	if sel >= 0 and sel < run.blade.wounds.size():
		var b := run.band(sel)
		var y0 := m.end.y - m.size.y * b.y
		var y1 := m.end.y - m.size.y * b.x
		canvas.draw_rect(Rect2(m.position.x, y0, m.size.x, y1 - y0), Color(Pal.STONE2, 0.75))
		canvas.draw_rect(Rect2(m.position.x, y0, m.size.x, y1 - y0), Pal.CYAN, false, 2.0)
		var fy := m.end.y - m.size.y * force
		canvas.draw_rect(Rect2(m.position.x + 6, fy, m.size.x - 12, m.end.y - fy), Color(Pal.HAIR, 0.55))
		canvas.draw_line(Vector2(m.position.x - 10, fy), Vector2(m.end.x + 10, fy), Pal.HAIR, 3.0)
	var f := Pal.font()
	canvas.draw_string(f, Vector2(m.position.x - 40, m.position.y - 14), "힘", HORIZONTAL_ALIGNMENT_CENTER, 114, 18, Pal.STONE2)
	for sp in sparks:
		canvas.draw_line(sp.p, sp.p - sp.v * 0.03, Color(Pal.HAIR, sp.life / sp.max), 3.0)


func _hammer(at: Vector2, rot: float) -> void:
	canvas.draw_set_transform(at, rot, Vector2.ONE)
	canvas.draw_rect(Rect2(-6, -8, 12, 150), Pal.INK)
	canvas.draw_rect(Rect2(-3, -6, 6, 146), Pal.HAIR2.darkened(0.3))
	canvas.draw_rect(Rect2(-40, -34, 80, 40), Pal.INK)
	canvas.draw_rect(Rect2(-36, -30, 72, 32), Pal.STONE)
	canvas.draw_rect(Rect2(-36, -14, 72, 16), Pal.INK2)
	canvas.draw_set_transform(Vector2.ZERO)
