class_name DuelView
extends Node2D
## 싸움 화면. 규칙(Duel)의 상태와 event 신호를 받아 그린다. 규칙은 바꾸지 않는다.

const MY_REST := Vector2(640, 672)
const MY_LEN := 330.0
const FOE_LEN := 380.0
const NEUTRAL := 0.0

var duel: Duel
var foe_index: int = 0
var foe_count: int = 5
var pointer: Vector2 = MY_REST
var pointer_down: bool = false
var hitstop: float = 0.0
var fx_rng := RandomNumberGenerator.new()   # 꾸밈용(규칙 rng와 따로)

var world: Node2D
var lanes: Node2D
var foe_root: Node2D
var foe_sprite: Sprite2D
var foe_marks: Node2D
var foe_hand: Node2D
var light: Node2D
var my_root: Node2D
var my_sprite: Sprite2D
var my_marks: Node2D
var my_hand: Node2D
var trails: Node2D
var fxl: Node2D
var flash: ColorRect
var name_label: Label
var stage_label: Label
var turn_label: Label
var hint_label: Label
var bar: Control

var foe_art: SwordArt
var my_art: SwordArt
var foe_wielder_color: Color = Pal.CLOAK2
var foe_pos: Vector2 = Vector2(640, 250)
var foe_angle: float = 0.0
var lunge: float = 0.0
var my_pos: Vector2 = MY_REST
var my_angle: float = 0.0
var knock: Vector2 = Vector2.ZERO
var shake: float = 0.0
var foe_flash: float = 0.0
var sparks: Array = []
var rings: Array = []
var words: Array = []
var cur_line: Line2D
var time: float = 0.0


func _ready() -> void:
	fx_rng.seed = 12345
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Pal.backdrop())

	world = Node2D.new()
	add_child(world)
	lanes = _layer(world, _draw_lanes)
	foe_root = Node2D.new()
	world.add_child(foe_root)
	foe_sprite = Sprite2D.new()
	foe_root.add_child(foe_sprite)
	foe_marks = Node2D.new()
	foe_sprite.add_child(foe_marks)
	foe_marks.draw.connect(_draw_foe_marks)
	foe_hand = _layer(foe_root, _draw_foe_hand)
	light = _layer(world, _draw_light)
	my_root = Node2D.new()
	world.add_child(my_root)
	my_sprite = Sprite2D.new()
	my_root.add_child(my_sprite)
	my_marks = Node2D.new()
	my_sprite.add_child(my_marks)
	my_marks.draw.connect(_draw_my_marks)
	my_hand = _layer(my_root, _draw_my_hand)
	trails = Node2D.new()
	world.add_child(trails)
	fxl = _layer(world, _draw_fx)

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 2
	add_child(hud_layer)
	var hud := Control.new()
	hud.size = Vector2(1280, 720)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud)
	flash = ColorRect.new()
	flash.color = Color(Pal.WINE, 0.0)
	flash.size = Vector2(1280, 720)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)
	name_label = Pal.label("", 30, Pal.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	name_label.position = Vector2(0, 14)
	name_label.size = Vector2(1280, 40)
	hud.add_child(name_label)
	stage_label = Pal.label("", 15, Pal.STONE2, HORIZONTAL_ALIGNMENT_CENTER)
	stage_label.position = Vector2(0, 54)
	stage_label.size = Vector2(1280, 24)
	hud.add_child(stage_label)
	turn_label = Pal.label("", 28, Pal.HAIR)
	turn_label.position = Vector2(48, 300)
	hud.add_child(turn_label)
	hint_label = Pal.label("", 16, Pal.STONE2)
	hint_label.position = Vector2(48, 342)
	hint_label.size = Vector2(300, 80)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(hint_label)
	bar = Control.new()
	bar.size = Vector2(1280, 720)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(_draw_bar)
	hud.add_child(bar)

	my_art = SwordArt.get_art("res://assets/swords/mine_plain.png")
	_fit(my_sprite, my_marks, my_art, MY_LEN)


func _layer(parent: Node, fn: Callable) -> Node2D:
	var n := Node2D.new()
	parent.add_child(n)
	n.draw.connect(fn)
	return n


func _fit(sp: Sprite2D, marks: Node2D, art: SwordArt, length: float) -> void:
	sp.texture = art.texture
	sp.centered = true
	sp.scale = Vector2.ONE * (length / art.length())
	sp.offset = Vector2(256.0 - art.cx, 256.0 - art.grip_y)
	marks.position = sp.offset


## 새 상대와 싸움을 시작할 때.
func bind(p_duel: Duel, p_index: int, p_count: int, foe_wielder: WielderData) -> void:
	duel = p_duel
	foe_index = p_index
	foe_count = p_count
	duel.event.connect(_on_event)
	foe_art = SwordArt.get_art(duel.foe.texture)
	_fit(foe_sprite, foe_marks, foe_art, FOE_LEN)
	foe_wielder_color = foe_wielder.color if foe_wielder != null else Pal.CLOAK2
	var pose := _guard_pose(duel.guard)
	foe_pos = pose[0]
	foe_angle = pose[1]
	name_label.text = duel.foe.name
	stage_label.text = "%d / %d" % [foe_index + 1, foe_count]
	sparks.clear()
	rings.clear()
	words.clear()
	for c in trails.get_children():
		c.queue_free()
	cur_line = null


# ---------- 자세 ----------

func _tipdir(a: float) -> Vector2:
	return Vector2(sin(a), -cos(a))


## 상대가 막는 방향마다 칼 자세(칼날 가운데, 기울기).
func _guard_pose(g: int) -> Array:
	var c := duel.tuning.foe_center
	match g:
		Geo.UP:
			return [c + Vector2(0, -40), PI * 0.5 * 0.92]
		Geo.DOWN:
			return [c + Vector2(0, 60), -PI * 0.5 * 0.92]
		Geo.LEFT:
			return [c + Vector2(-30, 0), -0.38]
		_:
			return [c + Vector2(30, 0), 0.38]


func _attack_pose(d: int) -> Array:
	var c := duel.tuning.foe_center
	var v := Geo.dir_vec(d)
	var a := 0.0
	match d:
		Geo.DOWN:
			a = PI * 0.82
		Geo.LEFT:
			a = -PI * 0.5 * 0.8
		Geo.RIGHT:
			a = PI * 0.5 * 0.8
	return [c + v * 70.0, a]


func _blade_mid() -> float:
	return (foe_art.grip_y - (foe_art.top + foe_art.guard_y) * 0.5) * foe_sprite.scale.x


# ---------- 매 화면 ----------

func _process(delta: float) -> void:
	if duel == null:
		return
	time += delta
	hitstop = maxf(0.0, hitstop - delta)
	var k := 1.0 - exp(-12.0 * delta)
	# 상대 칼
	var target: Array = _guard_pose(duel.guard)
	if duel.phase == Duel.Phase.FOE:
		var p := smoothstep(0.0, 1.0, duel.omen_progress())
		var att: Array
		if duel.atk_fake >= 0:
			att = [duel.tuning.foe_center + Vector2(0, -30), sin(time * 9.0) * 0.12]
		else:
			att = _attack_pose(duel.shown_dir())
		target = [target[0].lerp(att[0], p), lerp_angle(target[1], att[1], p * 0.95)]
		if duel.omen_progress() >= 1.0:
			target[0] += Vector2(fx_rng.randf_range(-2, 2), fx_rng.randf_range(-2, 2))
	foe_pos = foe_pos.lerp(target[0], k)
	foe_angle = lerp_angle(foe_angle, target[1], k)
	var lunge_off := Vector2.ZERO
	if lunge > 0.0:
		lunge = maxf(0.0, lunge - delta)
		var lp := sin((1.0 - lunge / 0.18) * PI)
		lunge_off = (duel.tuning.guard_center - foe_pos) * 0.45 * lp
	foe_root.position = foe_pos + lunge_off - _tipdir(foe_angle) * _blade_mid()
	foe_root.rotation = foe_angle
	foe_flash = maxf(0.0, foe_flash - delta)
	foe_sprite.modulate = Color(1, 1, 1).lerp(Color(2.2, 2.0, 1.8), foe_flash / 0.12)
	# 내 칼
	var hand := MY_REST
	var ang := sin(time * 1.3) * 0.03
	if pointer_down and duel.phase != Duel.Phase.WON and duel.phase != Duel.Phase.LOST:
		hand = MY_REST + Vector2((pointer.x - 640.0) * 0.38, minf(0.0, pointer.y - MY_REST.y) * 0.1)
		ang = clampf((pointer - hand).angle() + PI * 0.5, -1.35, 1.35)
	var k2 := 1.0 - exp(-26.0 * delta)
	my_pos = my_pos.lerp(hand, k2)
	my_angle = lerp_angle(my_angle, ang, k2)
	knock = knock.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
	my_root.position = my_pos + knock
	my_root.rotation = my_angle
	# 흔들림
	shake = maxf(0.0, shake - delta * 40.0)
	world.position = Vector2(fx_rng.randf_range(-shake, shake), fx_rng.randf_range(-shake, shake))
	flash.color.a = maxf(0.0, flash.color.a - delta * 1.6)
	_update_trail()
	_update_fx(delta)
	_update_hud()
	lanes.queue_redraw()
	light.queue_redraw()
	fxl.queue_redraw()
	foe_marks.queue_redraw()
	my_marks.queue_redraw()
	bar.queue_redraw()


func _update_trail() -> void:
	if duel.dragging:
		if cur_line == null:
			cur_line = Line2D.new()
			cur_line.width = 13.0
			var wc := Curve.new()
			wc.add_point(Vector2(0, 0.15))
			wc.add_point(Vector2(1, 1))
			cur_line.width_curve = wc
			var g := Gradient.new()
			var col := Pal.TEXT if duel.phase == Duel.Phase.SLASH else Pal.EYE
			g.set_color(0, Color(col, 0.0))
			g.set_color(1, Color(col, 0.95))
			cur_line.gradient = g
			cur_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
			cur_line.end_cap_mode = Line2D.LINE_CAP_ROUND
			cur_line.joint_mode = Line2D.LINE_JOINT_ROUND
			trails.add_child(cur_line)
			cur_line.add_point(duel.drag_a)
		var last := cur_line.get_point_position(cur_line.get_point_count() - 1)
		if last.distance_to(duel.drag_pos) > 3.0:
			cur_line.add_point(duel.drag_pos)
	elif cur_line != null:
		var ghost := cur_line
		cur_line = null
		var tw := ghost.create_tween()
		tw.tween_property(ghost, "modulate:a", 0.0, 0.35)
		tw.tween_callback(ghost.queue_free)


func _update_fx(delta: float) -> void:
	for s in sparks:
		s.life -= delta
		s.v += Vector2(0, 900) * delta
		s.v *= 1.0 - 2.5 * delta
		s.p += s.v * delta
	sparks = sparks.filter(func(s: Dictionary) -> bool: return s.life > 0.0)
	for r in rings:
		r.life -= delta
	rings = rings.filter(func(r: Dictionary) -> bool: return r.life > 0.0)
	for w in words:
		w.life -= delta
		w.p.y -= 34.0 * delta
	words = words.filter(func(w: Dictionary) -> bool: return w.life > 0.0)


func _update_hud() -> void:
	match duel.phase:
		Duel.Phase.MY_TURN:
			turn_label.text = "내 턴"
			hint_label.text = "끌어서 베기\n우클릭 또는 Space로 모으기"
		Duel.Phase.SLASH:
			turn_label.text = "베기"
			hint_label.text = "마음대로 그어라\n막는 쪽은 피해서"
		Duel.Phase.FOE:
			turn_label.text = "상대 턴"
			hint_label.text = "빛이 오는 길을\n가로질러 막기"
		Duel.Phase.WON:
			turn_label.text = "이겼다"
			hint_label.text = ""
		Duel.Phase.LOST:
			turn_label.text = "칼이 부러졌다" if duel.lost_reason == "broken" else "주인이 쓰러졌다"
			hint_label.text = ""


# ---------- 사건 ----------

func _on_event(kind: String, info: Dictionary) -> void:
	match kind:
		"slash":
			_sparks(info.at, 18, [Pal.HAIR, Pal.TEXT, Pal.WINE2], 520.0)
			shake = maxf(shake, 7.0)
			hitstop = maxf(hitstop, 0.05)
			foe_flash = 0.12
			_word("-%d" % info.damage, info.at + Vector2(0, -30), Pal.HAIR, 22)
		"deflect":
			_sparks(info.at, 14, [Pal.STONE2, Pal.EYE, Pal.TEXT], 420.0)
			shake = maxf(shake, 5.0)
			hitstop = maxf(hitstop, 0.06)
			knock = Vector2(0, 26)
			_word("튕겨남", info.at + Vector2(0, -30), Pal.STONE2, 20)
		"guard":
			_word("막는 쪽을 바꿨다", duel.tuning.foe_center + Vector2(0, -170), Pal.STONE2, 16)
		"charge":
			rings.append({"p": my_pos + _tipdir(my_angle) * MY_LEN * 0.6, "life": 0.5, "max": 0.5, "col": Pal.CYAN, "r": 60.0})
			_word("모음  다음 베기 %.1f초" % info.next, MY_REST + Vector2(0, -330), Pal.CYAN, 18)
		"feint":
			rings.append({"p": duel.tuning.foe_center, "life": 0.35, "max": 0.35, "col": Pal.MAGENTA, "r": 90.0})
		"block":
			_sparks(info.at, 22, [Pal.HAIR, Pal.TEXT, Pal.SKIN2], 560.0)
			shake = maxf(shake, 10.0)
			hitstop = maxf(hitstop, 0.09)
			knock = Geo.dir_vec(info.dir) * -28.0
			lunge = 0.18
			_word("막음  %s" % Blade.describe(info.wound), info.at + Vector2(0, -26), Pal.SKIN2, 18)
		"parry":
			_sparks(info.at, 30, [Pal.CYAN, Pal.TEXT, Pal.EYE], 680.0)
			rings.append({"p": info.at, "life": 0.4, "max": 0.4, "col": Pal.CYAN, "r": 110.0})
			shake = maxf(shake, 6.0)
			hitstop = maxf(hitstop, 0.12)
			knock = Geo.dir_vec(info.dir) * -18.0
			lunge = 0.18
			_word("튕김", info.at + Vector2(0, -26), Pal.CYAN, 26)
		"hit":
			flash.color = Color(Pal.WINE, 0.45)
			shake = maxf(shake, 14.0)
			hitstop = maxf(hitstop, 0.08)
			lunge = 0.18
			_word("맞음  주인 -%d" % info.damage, MY_REST + Vector2(0, -250), Pal.WINE2, 22)
		"won":
			_sparks(duel.tuning.foe_center, 40, [Pal.HAIR, Pal.TEXT], 700.0)
			shake = maxf(shake, 12.0)
			hitstop = maxf(hitstop, 0.2)
		"lost":
			shake = maxf(shake, 16.0)
			flash.color = Color(Pal.WINE, 0.6)


func _sparks(at: Vector2, n: int, cols: Array, speed: float) -> void:
	for i in n:
		var a := fx_rng.randf_range(0.0, TAU)
		var sp := fx_rng.randf_range(0.3, 1.0) * speed
		var life := fx_rng.randf_range(0.18, 0.45)
		sparks.append({"p": at, "v": Vector2(cos(a), sin(a)) * sp, "life": life, "max": life,
			"col": cols[fx_rng.randi_range(0, cols.size() - 1)]})


func _word(text: String, at: Vector2, col: Color, size: int) -> void:
	words.append({"text": text, "p": at, "life": 0.9, "max": 0.9, "col": col, "size": size})


# ---------- 그리기 ----------

func _draw_lanes() -> void:
	if duel == null or duel.phase != Duel.Phase.FOE:
		return
	for d in 4:
		var l := duel.lane(d)
		lanes.draw_line(l[0], l[1], Color(Pal.STONE2, 0.09), 2.0)
		lanes.draw_circle(l[0], 3.0, Color(Pal.STONE2, 0.12))


func _draw_light() -> void:
	if duel == null or duel.phase != Duel.Phase.FOE:
		return
	var p := duel.omen_progress()
	var col := Pal.MAGENTA if duel.feint_switched() else Pal.CYAN
	var pulse := 1.0
	if p >= 1.0:
		pulse = 0.75 + 0.25 * sin(time * 30.0)   # 다 찼는데 아직 안 침(늦은 박자)
	_beam(duel.shown_dir(), p, col, duel.atk_heavy, pulse)
	if duel.atk_fake >= 0:
		var flick := 0.55 + 0.45 * sin(time * 38.0)
		_beam(duel.atk_fake, p, Pal.CYAN, duel.atk_heavy, flick * pulse)


func _beam(d: int, p: float, col: Color, heavy: bool, alpha: float) -> void:
	var v := Geo.dir_vec(d)
	var a := duel.tuning.foe_center + v * 30.0
	var b := a + v * (20.0 + 140.0 * p)
	var w := 1.6 if heavy else 1.0
	light.draw_line(a, b, Color(col, 0.13 * alpha), 30.0 * w)
	light.draw_circle(a, 15.0 * w, Color(col, 0.13 * alpha))
	light.draw_line(a, b, Color(col, 0.35 * alpha), 14.0 * w)
	light.draw_circle(a, 7.0 * w, Color(col, 0.35 * alpha))
	light.draw_line(a, b, Color(col.lightened(0.5), 0.95 * alpha), 4.5 * w)
	light.draw_circle(b, (7.0 + 8.0 * p) * w, Color(col, 0.35 * alpha))
	light.draw_circle(b, (3.0 + 3.0 * p) * w, Color(Pal.TEXT, 0.9 * alpha))


func _draw_foe_hand() -> void:
	if duel != null and duel.foe.habit == "twin":
		return   # 쌍검은 손 그림 자리가 둘이라 아직 안 그린다
	HandArt.draw(foe_hand, Vector2.ZERO, 0.42, foe_wielder_color)


func _draw_my_hand() -> void:
	var col := Pal.SKIN2
	if duel != null:
		col = duel.wielder.color
	HandArt.draw(my_hand, Vector2.ZERO, 0.62, col)


func _draw_foe_marks() -> void:
	if duel == null:
		return
	var n := duel.chips_lost()
	for i in n:
		var t := 0.12 + 0.72 * (float(i) + 0.5) / duel.foe.chips
		var y := foe_art.blade_y(t)
		var e := foe_art.edge(y)
		var side := -1.0 if i % 2 == 0 else 1.0
		WoundArt.notch(foe_marks, Vector2(e.x if side < 0.0 else e.y, y), side, 13.0)


func _draw_my_marks() -> void:
	if duel == null:
		return
	WoundArt.draw_wounds(my_marks, my_art, duel.blade.wounds, 1.4)


func _draw_fx() -> void:
	for s in sparks:
		var a: float = s.life / s.max
		var v: Vector2 = s.v
		fxl.draw_line(s.p, s.p - v * 0.03, Color(s.col, a), 3.0)
	for r in rings:
		var a: float = r.life / r.max
		fxl.draw_arc(r.p, r.r * (1.0 - a * 0.7), 0.0, TAU, 40, Color(r.col, a), 4.0)
	var f := Pal.font()
	for w in words:
		var a: float = minf(1.0, w.life / w.max * 2.0)
		var pos: Vector2 = w.p + Vector2(-200, 0)
		fxl.draw_string_outline(f, pos, w.text, HORIZONTAL_ALIGNMENT_CENTER, 400, w.size, 6, Color(Pal.INK, a))
		fxl.draw_string(f, pos, w.text, HORIZONTAL_ALIGNMENT_CENTER, 400, w.size, Color(w.col, a))


func _draw_bar() -> void:
	if duel == null:
		return
	var t := duel.tuning
	var f := Pal.font()
	var x := 48.0
	var y := 664.0
	var w := 330.0
	var full := t.max_slash
	bar.draw_rect(Rect2(x - 3, y - 3, w + 6, 20), Pal.INK)
	bar.draw_rect(Rect2(x, y, w, 14), Pal.INK2)
	var label: String
	if duel.phase == Duel.Phase.SLASH:
		var total := float(duel.slash_end - duel.slash_start) / t.tick_rate
		bar.draw_rect(Rect2(x, y, w * total / full, 14), Color(Pal.STONE, 0.6))
		bar.draw_rect(Rect2(x, y, w * duel.slash_left() / full, 14), Pal.CYAN)
		label = "베기  %.1f초" % duel.slash_left()
	else:
		bar.draw_rect(Rect2(x, y, w * duel.slash_base() / full, 14), Pal.STONE2)
		bar.draw_rect(Rect2(x + w * duel.slash_base() / full, y, w * duel.stored / full, 14), Pal.CYAN)
		label = "다음 베기  %.1f초" % duel.next_slash()
	var step := 0.5
	var s := step
	while s < full - 0.01:
		bar.draw_line(Vector2(x + w * s / full, y), Vector2(x + w * s / full, y + 14), Color(Pal.INK, 0.8), 1.0)
		s += step
	bar.draw_string_outline(f, Vector2(x, y - 12), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Pal.INK)
	bar.draw_string(f, Vector2(x, y - 12), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Pal.TEXT)
	# 주인
	var name := duel.wielder.name
	var rx := 1232.0
	bar.draw_string_outline(f, Vector2(rx - 300, y - 12), name, HORIZONTAL_ALIGNMENT_RIGHT, 300, 20, 5, Pal.INK)
	bar.draw_string(f, Vector2(rx - 300, y - 12), name, HORIZONTAL_ALIGNMENT_RIGHT, 300, 20, duel.wielder.color.lightened(0.2))
	for i in duel.wielder.hp:
		var cx := rx - 10.0 - i * 24.0
		var col := Pal.WINE2 if i < duel.owner_hp else Pal.INK2
		bar.draw_rect(Rect2(cx - 8, y - 1, 16, 16), Pal.INK)
		bar.draw_rect(Rect2(cx - 6, y + 1, 12, 12), col)
