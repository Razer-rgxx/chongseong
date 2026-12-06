class_name DuelView
extends Node2D
## 싸움 화면. 규칙(Duel)의 상태와 event 신호를 받아 그린다. 규칙은 바꾸지 않는다.
## 손맛 조절 값은 Juice, 칼 깎기는 BladeSkin, 소리는 Sfx.

const MY_REST := Vector2(640, 672)
const MY_LEN := 330.0
const FOE_LEN := 380.0
const SLOT_W := 84.0
const SLOT_GAP := 8.0
const SLOT_Y := 588.0
const SLOT_H := 116.0

var duel: Duel
var data: GameData
var fight_index: int = 0
var fight_count: int = 5
var fight_name: String = ""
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
var edge: Control
var name_label: Label
var stage_label: Label
var turn_label: Label
var hint_label: Label
var bar: Control
var sfx: Sfx

var foe_art: SwordArt
var foe_skin: BladeSkin
var my_art: SwordArt
var my_skin: BladeSkin
var foe_wielder_color: Color = Pal.CLOAK2
var foe_pos: Vector2 = Vector2(640, 250)
var foe_angle: float = 0.0
var foe_push: Vector2 = Vector2.ZERO      ## 베기에 밀린 자리(용수철)
var foe_push_v: Vector2 = Vector2.ZERO
var foe_spin: float = 0.0
var foe_spin_v: float = 0.0
var foe_enter: float = 0.0                ## 다음 상대가 들어오는 중(1 → 0)
var lunge: float = 0.0
var my_pos: Vector2 = MY_REST
var my_angle: float = 0.0
var my_spin: float = 0.0                  ## 튕겨 꺾인 각(용수철)
var my_spin_v: float = 0.0
var my_drop: float = 0.0                  ## 주인이 바뀔 때 칼이 내려갔다 올라옴
var knock: Vector2 = Vector2.ZERO
var shake: float = 0.0
var cam_dir: Vector2 = Vector2.ZERO       ## 방향 있는 흔들림
var cam_amp: float = 0.0
var cam_t: float = 0.0
var foe_flash: float = 0.0
var edge_a: float = 0.0
var edge_col: Color = Pal.HAIR
var omen_flash: float = 0.0
var tell_flash: float = 0.0
var trail_flash: bool = false
var sparks: Array = []
var shards: Array = []
var streaks: Array = []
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
	sfx = Sfx.new()
	add_child(sfx)

	world = Node2D.new()
	add_child(world)
	lanes = _layer(world, _draw_lanes)
	foe_root = Node2D.new()
	world.add_child(foe_root)
	foe_sprite = Sprite2D.new()
	foe_root.add_child(foe_sprite)
	foe_marks = Node2D.new()
	foe_sprite.add_child(foe_marks)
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
	edge = Control.new()
	edge.size = Vector2(1280, 720)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.draw.connect(_draw_edge)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	edge.material = add
	hud.add_child(edge)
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
	hint_label.size = Vector2(300, 100)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(hint_label)
	bar = Control.new()
	bar.size = Vector2(1280, 720)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(_draw_bar)
	hud.add_child(bar)

	my_art = SwordArt.get_art("res://assets/swords/mine_plain.png")
	my_skin = BladeSkin.new(my_art)
	_fit(my_sprite, my_marks, my_art, MY_LEN)
	my_sprite.texture = my_skin.texture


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


## 새 싸움을 시작할 때.
func bind(p_duel: Duel, p_index: int, p_count: int, p_data: GameData) -> void:
	duel = p_duel
	data = p_data
	fight_index = p_index
	fight_count = p_count
	fight_name = data.fights[p_index].name
	duel.event.connect(_on_event)
	_bind_foe()
	var pose := _guard_pose(duel.guard)
	foe_pos = pose[0]
	foe_angle = pose[1]
	foe_enter = 0.0
	sparks.clear()
	shards.clear()
	streaks.clear()
	rings.clear()
	words.clear()
	for c in trails.get_children():
		c.queue_free()
	cur_line = null
	my_skin.sync(duel.blade)


## 지금 상대의 칼 그림과 깎기.
func _bind_foe() -> void:
	foe_art = SwordArt.get_art(duel.foe.texture)
	foe_skin = BladeSkin.new(foe_art)
	_fit(foe_sprite, foe_marks, foe_art, FOE_LEN)
	foe_sprite.texture = foe_skin.texture
	var fw := data.wielder(duel.foe.wielder_id) if data != null else null
	foe_wielder_color = fw.color if fw != null else Pal.CLOAK2
	name_label.text = duel.foe.name
	stage_label.text = "%s   싸움 %d / %d" % [fight_name, fight_index + 1, fight_count]
	foe_push = Vector2.ZERO
	foe_push_v = Vector2.ZERO
	foe_spin = 0.0
	foe_spin_v = 0.0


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


## 칼 그림 위 자리(t, side)의 화면 점과 바깥쪽 방향(fxl 좌표).
func _nick_screen(sp: Sprite2D, art: SwordArt, n: Dictionary) -> Array:
	var p := art.edge_point(float(n.t), float(n.side))
	var local := p - Vector2(256, 256) + sp.offset
	var g := sp.to_global(local)
	var out := Vector2(float(n.side), 0.0) if float(n.side) != 0.0 else Vector2(0, -1)
	var gdir := (sp.to_global(local + out * 10.0) - g).normalized()
	return [fxl.to_local(g), gdir]


# ---------- 매 화면 ----------

func _process(delta: float) -> void:
	if duel == null:
		return
	time += delta
	var frozen := hitstop > 0.0
	hitstop = maxf(0.0, hitstop - delta)
	var md := delta * (0.12 if frozen else 1.0)   # 멈춤 동안 꾸밈은 아주 느리게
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
	if not frozen:
		foe_pos = foe_pos.lerp(target[0], k)
		foe_angle = lerp_angle(foe_angle, target[1], k)
		# 용수철: 밀렸다 돌아옴
		foe_push_v += (-Juice.SPRING_K * foe_push - Juice.SPRING_DAMP * foe_push_v) * delta
		foe_push += foe_push_v * delta
		foe_spin_v += (-Juice.SPRING_K * foe_spin - Juice.SPRING_DAMP * foe_spin_v) * delta
		foe_spin += foe_spin_v * delta
		my_spin_v += (-Juice.SPRING_K * my_spin - Juice.SPRING_DAMP * my_spin_v) * delta
		my_spin += my_spin_v * delta
	var lunge_off := Vector2.ZERO
	if lunge > 0.0:
		lunge = maxf(0.0, lunge - delta)
		var lp := sin((1.0 - lunge / 0.18) * PI)
		lunge_off = (duel.tuning.guard_center - foe_pos) * 0.45 * lp
	foe_enter = maxf(0.0, foe_enter - delta * 2.2)
	var enter_off := Vector2(0, -460) * pow(foe_enter, 2.0)
	var fa := foe_angle + foe_spin
	foe_root.position = foe_pos + foe_push + lunge_off + enter_off - _tipdir(fa) * _blade_mid()
	foe_root.rotation = fa
	foe_flash = maxf(0.0, foe_flash - delta)
	foe_sprite.modulate = Color(1, 1, 1).lerp(Color(2.4, 2.2, 2.0), foe_flash / 0.12)
	# 내 칼
	var hand := MY_REST
	var ang := sin(time * 1.3) * 0.03
	if pointer_down and duel.phase != Duel.Phase.WON and duel.phase != Duel.Phase.LOST:
		hand = MY_REST + Vector2((pointer.x - 640.0) * 0.38, minf(0.0, pointer.y - MY_REST.y) * 0.1)
		ang = clampf((pointer - hand).angle() + PI * 0.5, -1.35, 1.35)
	var k2 := 1.0 - exp(-26.0 * delta)
	if not frozen:
		my_pos = my_pos.lerp(hand, k2)
		my_angle = lerp_angle(my_angle, ang, k2)
		knock = knock.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
	my_drop = maxf(0.0, my_drop - delta * 1.8)
	var drop := sin(clampf(my_drop, 0.0, 1.0) * PI) * 300.0
	my_root.position = my_pos + knock + Vector2(0, drop)
	my_root.rotation = my_angle + my_spin
	# 흔들림(긋기 방향으로 한 번 크게, 그다음 잦아듦)
	shake = maxf(0.0, shake - delta * 40.0)
	cam_t += delta
	var cam := cam_dir * cam_amp * exp(-cam_t * 9.0) * cos(cam_t * 48.0)
	world.position = cam + Vector2(fx_rng.randf_range(-shake, shake), fx_rng.randf_range(-shake, shake))
	flash.color.a = maxf(0.0, flash.color.a - delta * 1.6)
	edge_a = maxf(0.0, edge_a - delta * 3.0)
	omen_flash = maxf(0.0, omen_flash - delta)
	tell_flash = maxf(0.0, tell_flash - delta)
	foe_skin.sync(duel.foe_blade)
	my_skin.sync(duel.blade)
	_update_trail()
	_update_fx(md)
	_update_hud()
	lanes.queue_redraw()
	light.queue_redraw()
	fxl.queue_redraw()
	my_marks.queue_redraw()
	foe_hand.queue_redraw()
	my_hand.queue_redraw()
	bar.queue_redraw()
	edge.queue_redraw()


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
		if trail_flash:
			# 맞는 순간 궤적이 밝게 번쩍
			ghost.modulate = Juice.TRAIL_FLASH
			ghost.width *= 1.6
			tw.tween_property(ghost, "modulate", Color(1, 1, 1, 1), Juice.TRAIL_FLASH_TIME)
		tw.tween_property(ghost, "modulate:a", 0.0, 0.3)
		tw.tween_callback(ghost.queue_free)
	trail_flash = false


func _update_fx(delta: float) -> void:
	for s in sparks:
		s.life -= delta
		s.v += Vector2(0, 900) * delta
		s.v *= 1.0 - 2.5 * delta
		s.p += s.v * delta
	sparks = sparks.filter(func(s: Dictionary) -> bool: return s.life > 0.0)
	for s in shards:
		s.life -= delta
		s.v += Vector2(0, 1400) * delta
		s.p += s.v * delta
		s.rot += s.spin * delta
	shards = shards.filter(func(s: Dictionary) -> bool: return s.life > 0.0 and s.p.y < 800.0)
	for s in streaks:
		s.life -= delta
	streaks = streaks.filter(func(s: Dictionary) -> bool: return s.life > 0.0)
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
			var h := "끌어서 베기\n우클릭 또는 Space로 모으기"
			if duel.party.living() > 1:
				h += "\n1~%d 또는 손을 눌러 교대" % duel.party.size()
			hint_label.text = h
		Duel.Phase.SLASH:
			turn_label.text = "베기"
			hint_label.text = "마음대로 그어라\n막는 쪽은 피해서"
		Duel.Phase.FOE:
			turn_label.text = "상대 턴"
			hint_label.text = "빛이 번쩍이면 바로\n그 길을 가로질러 막기"
		Duel.Phase.GAP:
			pass
		Duel.Phase.WON:
			turn_label.text = "이겼다"
			hint_label.text = ""
		Duel.Phase.LOST:
			turn_label.text = "칼이 부러졌다" if duel.lost_reason == "broken" else "주인이 모두 쓰러졌다"
			hint_label.text = ""


# ---------- 사건 ----------

func _on_event(kind: String, info: Dictionary) -> void:
	match kind:
		"slash":
			var f: float = info.force
			var sd: Vector2 = (info.b - info.a).normalized()
			hitstop = maxf(hitstop, lerpf(Juice.SLASH_STOP_MIN, Juice.SLASH_STOP_MAX, f))
			_cam(sd, lerpf(Juice.SLASH_SHAKE_MIN, Juice.SLASH_SHAKE_MAX, f))
			foe_push_v += sd * lerpf(Juice.PUSH_SPEED_MIN, Juice.PUSH_SPEED_MAX, f)
			foe_spin_v += signf(sd.cross(info.at - foe_root.position) + 0.001) * Juice.PUSH_SPIN * (0.4 + f)
			foe_flash = 0.12
			trail_flash = true
			streaks.append({"a": info.a, "b": info.b, "life": Juice.TRAIL_FLASH_TIME, "max": Juice.TRAIL_FLASH_TIME, "w": lerpf(Juice.STREAK_W_MIN, Juice.STREAK_W_MAX, f)})
			_sparks(info.at, roundi(lerpf(Juice.SPARKS_MIN, Juice.SPARKS_MAX, f)), [Pal.HAIR, Pal.TEXT, Pal.WINE2, Pal.SKIN], lerpf(480.0, 820.0, f), sd)
			_shards_at(foe_sprite, foe_art, info.foe_nick, roundi(lerpf(Juice.SHARD_COUNT_MIN, Juice.SHARD_COUNT_MAX, f)), sd)
			if f >= Juice.EDGE_FLASH_FORCE:
				edge_a = Juice.EDGE_FLASH_ALPHA * (0.6 + f * 0.4)
				edge_col = Pal.SKIN
			_word("-%d" % info.damage, info.at + Vector2(0, -34), Pal.HAIR, roundi(lerpf(22.0, 34.0, f)))
			sfx.play("clang", lerpf(0.9, 1.15, f) * fx_rng.randf_range(0.95, 1.05), lerpf(-3.0, 2.0, f))
			sfx.play("chip", fx_rng.randf_range(0.9, 1.1), -4.0)
		"deflect":
			var sd: Vector2 = (info.b - info.a).normalized()
			hitstop = maxf(hitstop, Juice.DEFLECT_STOP)
			_cam(-sd, Juice.DEFLECT_SHAKE)
			knock = -sd * Juice.DEFLECT_KNOCK + Vector2(0, 30)
			my_spin_v += -signf(sd.x + 0.001) * Juice.DEFLECT_SPIN * 14.0
			foe_push_v += sd * 120.0
			_sparks(info.at, Juice.DEFLECT_SPARKS, [Pal.STONE, Pal.STONE2, Pal.HAIR2.darkened(0.3)], 260.0, -sd)
			_shards_at(my_sprite, my_art, info.nick, 2, -sd)
			_word("튕겨남", info.at + Vector2(0, -30), Pal.STONE2, 20)
			sfx.play("thud", fx_rng.randf_range(0.9, 1.0))
			sfx.play("clang", 0.62, -9.0)
		"guard":
			_word("막는 쪽을 바꿨다", duel.tuning.foe_center + Vector2(0, -170), Pal.STONE2, 16)
		"charge":
			rings.append({"p": my_pos + _tipdir(my_angle) * MY_LEN * 0.6, "life": 0.5, "max": 0.5, "col": Pal.CYAN, "r": 60.0})
			_word("모음  다음 베기 %.1f초" % info.next, MY_REST + Vector2(0, -330), Pal.CYAN, 18)
		"omen":
			omen_flash = Juice.OMEN_FLASH
			sfx.play("whoosh", 1.0, -6.0)
		"tell":
			tell_flash = Juice.TELL_FLASH
			edge_a = 0.35
			edge_col = Pal.MAGENTA if duel.feint_switched() else Pal.CYAN
			sfx.play("tick", 1.0, 0.0)
		"feint":
			rings.append({"p": duel.tuning.foe_center, "life": 0.3, "max": 0.3, "col": Pal.MAGENTA, "r": 110.0})
			omen_flash = Juice.OMEN_FLASH
			sfx.play("whoosh", 1.2, -4.0)
		"block":
			var w: Dictionary = info.wound
			_sparks(info.at, 22, [Pal.HAIR, Pal.TEXT, Pal.SKIN2], 560.0, Vector2.ZERO)
			_shards_at(my_sprite, my_art, w, 4 + roundi(float(w.size) * 6.0), -Geo.dir_vec(info.dir))
			shake = maxf(shake, 6.0)
			_cam(-Geo.dir_vec(info.dir), 12.0)
			hitstop = maxf(hitstop, 0.08)
			knock = Geo.dir_vec(info.dir) * -28.0
			lunge = 0.18
			_word("막음  %s" % Blade.describe(w), info.at + Vector2(0, -26), Pal.SKIN2, 18)
			sfx.play("clang", 0.8, 0.0)
			sfx.play("chip", 0.85, 0.0)
		"parry":
			_sparks(info.at, 30, [Pal.CYAN, Pal.TEXT, Pal.EYE], 680.0, Vector2.ZERO)
			_shards_at(my_sprite, my_art, info.nick, 2, -Geo.dir_vec(info.dir))
			rings.append({"p": info.at, "life": 0.4, "max": 0.4, "col": Pal.CYAN, "r": 110.0})
			_cam(-Geo.dir_vec(info.dir), 8.0)
			hitstop = maxf(hitstop, 0.12)
			knock = Geo.dir_vec(info.dir) * -18.0
			foe_push_v += -Geo.dir_vec(info.dir) * 700.0
			lunge = 0.18
			edge_a = 0.3
			edge_col = Pal.CYAN
			_word("튕김", info.at + Vector2(0, -26), Pal.CYAN, 26)
			sfx.play("clang", 1.3, 1.0)
		"hit":
			flash.color = Color(Pal.WINE, 0.45)
			shake = maxf(shake, 14.0)
			hitstop = maxf(hitstop, 0.08)
			lunge = 0.18
			_word("맞음  %s -%d" % [duel.wielder.name, info.damage], MY_REST + Vector2(0, -250), Pal.WINE2, 22)
			sfx.play("thud", 0.75, 2.0)
		"swap":
			my_drop = 1.0
			var to: WielderData = duel.party.members[info.to]
			if info.fallen:
				var from: WielderData = duel.party.members[info.from]
				_word("%s 쓰러짐  %s가 이어 쥔다" % [from.name, to.name], MY_REST + Vector2(0, -300), Pal.WINE2, 22)
			else:
				_word("교대  %s" % to.name, MY_REST + Vector2(0, -300), to.color.lightened(0.3), 22)
			sfx.play("whoosh", 0.8, -4.0)
		"foe_next":
			var down: FoeData = duel.foes[info.down]
			_sparks(foe_root.position, 30, [Pal.HAIR, Pal.TEXT], 640.0, Vector2.ZERO)
			hitstop = maxf(hitstop, 0.14)
			shake = maxf(shake, 10.0)
			_bind_foe()
			var pose := _guard_pose(duel.guard)
			foe_pos = pose[0]
			foe_angle = pose[1]
			foe_enter = 1.0
			_word("%s 쓰러짐  다음: %s" % [down.name, duel.foe.name], duel.tuning.foe_center + Vector2(0, 160), Pal.HAIR, 22)
			sfx.play("clang", 0.7, 0.0)
		"won":
			_sparks(duel.tuning.foe_center, 40, [Pal.HAIR, Pal.TEXT], 700.0, Vector2.ZERO)
			shake = maxf(shake, 12.0)
			hitstop = maxf(hitstop, 0.2)
		"lost":
			shake = maxf(shake, 16.0)
			flash.color = Color(Pal.WINE, 0.6)


func _cam(dir: Vector2, amp: float) -> void:
	if amp >= cam_amp * exp(-cam_t * 9.0):
		cam_dir = dir.normalized()
		cam_amp = amp
		cam_t = 0.0


## bias: 불똥이 쏠리는 쪽(없으면 사방).
func _sparks(at: Vector2, n: int, cols: Array, speed: float, bias: Vector2) -> void:
	for i in n:
		var a := fx_rng.randf_range(0.0, TAU)
		var v := Vector2(cos(a), sin(a))
		if bias != Vector2.ZERO:
			v = (v + bias.normalized() * 1.2).normalized()
		var sp := fx_rng.randf_range(0.3, 1.0) * speed
		var life := fx_rng.randf_range(0.18, 0.45)
		sparks.append({"p": at, "v": v * sp, "life": life, "max": life,
			"col": cols[fx_rng.randi_range(0, cols.size() - 1)]})


## 깎인 자리에서 쇳조각이 튀어 떨어진다.
func _shards_at(sp: Sprite2D, art: SwordArt, n: Dictionary, count: int, push: Vector2) -> void:
	if n.is_empty():
		return
	var at_out := _nick_screen(sp, art, n)
	var at: Vector2 = at_out[0]
	var out: Vector2 = at_out[1]
	var size: float = BladeSkin.notch_radius(float(n.size)) * sp.scale.x
	for i in count:
		var dirv := (out * 1.0 + push.normalized() * 0.6 + Vector2(fx_rng.randf_range(-0.6, 0.6), fx_rng.randf_range(-0.9, 0.1))).normalized()
		var r := fx_rng.randf_range(Juice.SHARD_SIZE.x, Juice.SHARD_SIZE.y) * maxf(size, 10.0) + 2.0
		var pts := PackedVector2Array()
		var m := fx_rng.randi_range(3, 4)
		for j in m:
			var a := TAU * j / m + fx_rng.randf_range(-0.4, 0.4)
			pts.append(Vector2(cos(a), sin(a)) * r * fx_rng.randf_range(0.5, 1.0))
		var life := fx_rng.randf_range(0.7, 1.2)
		shards.append({"p": at + fx_rng.randf_range(-0.5, 0.5) * Vector2(size, size), "v": dirv * fx_rng.randf_range(260.0, 620.0),
			"rot": fx_rng.randf_range(0.0, TAU), "spin": fx_rng.randf_range(-18.0, 18.0), "pts": pts,
			"life": life, "max": life, "col": [Pal.SKIN, Pal.EYE, Pal.STONE2][fx_rng.randi_range(0, 2)]})


func _word(text: String, at: Vector2, col: Color, size: int) -> void:
	words.append({"text": text, "p": at, "life": 0.9, "max": 0.9, "col": col, "size": size})


# ---------- 그리기 ----------

## 상대 턴: 막아야 할 길. 빛이 가리키는 길은 밝게, 맞기 직전엔 번쩍.
func _draw_lanes() -> void:
	if duel == null or duel.phase != Duel.Phase.FOE:
		return
	for d in 4:
		var l := duel.lane(d)
		lanes.draw_line(l[0], l[1], Color(Pal.STONE2, 0.08), 2.0)
	var p := duel.omen_progress()
	var col := Pal.MAGENTA if duel.feint_switched() else Pal.CYAN
	var shown: Array[int] = [duel.shown_dir()]
	if duel.atk_fake >= 0:
		shown.append(duel.atk_fake)
	for d in shown:
		var l := duel.lane(d)
		var v := Geo.dir_vec(d)
		var perp := Vector2(-v.y, v.x)
		var a := 0.12 + 0.35 * p
		lanes.draw_line(l[0], l[1], Color(col, a * 0.22), 26.0)
		lanes.draw_line(l[0], l[1], Color(col, a), 4.0)
		# 막는 자리 표시(길을 가로지르는 짧은 줄)
		var m := (l[0] + l[1]) * 0.5
		lanes.draw_line(m - perp * 50.0, m + perp * 50.0, Color(Pal.TEXT, a * 0.6), 3.0)
	if tell_flash > 0.0:
		var l := duel.lane(duel.atk_dir if duel.atk_fake < 0 else duel.shown_dir())
		var ta := tell_flash / Juice.TELL_FLASH
		var m := (l[0] + l[1]) * 0.5
		lanes.draw_circle(m, 70.0 * (1.3 - ta * 0.3), Color(col, 0.3 * ta))
		lanes.draw_line(l[0], l[1], Color(col, 0.55 * ta), 40.0)
		lanes.draw_line(l[0], l[1], Color(Pal.TEXT, ta), 10.0)
		lanes.draw_circle(l[0], 16.0 * ta + 4.0, Color(Pal.TEXT, ta))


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
	if omen_flash > 0.0:
		var a := omen_flash / Juice.OMEN_FLASH
		var c := duel.tuning.foe_center
		light.draw_circle(c, 120.0 * (1.2 - a * 0.4), Color(col, 0.22 * a))
		light.draw_circle(c, 46.0, Color(Pal.TEXT, 0.55 * a))


func _beam(d: int, p: float, col: Color, heavy: bool, alpha: float) -> void:
	var v := Geo.dir_vec(d)
	var a := duel.tuning.foe_center + v * 30.0
	var b := a + v * (30.0 + 150.0 * p)
	var w := (1.6 if heavy else 1.0) * Juice.BEAM_W
	light.draw_line(a, b, Color(col, 0.16 * alpha), 30.0 * w)
	light.draw_circle(a, 15.0 * w, Color(col, 0.16 * alpha))
	light.draw_line(a, b, Color(col, 0.42 * alpha), 14.0 * w)
	light.draw_circle(a, 7.0 * w, Color(col, 0.4 * alpha))
	light.draw_line(a, b, Color(col.lightened(0.6), 1.0 * alpha), 4.5 * w)
	light.draw_circle(b, (7.0 + 9.0 * p) * w, Color(col, 0.45 * alpha))
	light.draw_circle(b, (3.0 + 4.0 * p) * w, Color(Pal.TEXT, 0.95 * alpha))
	# 화살촉(오는 쪽)
	var perp := Vector2(-v.y, v.x)
	var tip := b + v * 26.0 * w
	light.draw_colored_polygon(PackedVector2Array([tip, b + perp * 14.0 * w, b - perp * 14.0 * w]), Color(col.lightened(0.4), 0.9 * alpha))


func _draw_foe_hand() -> void:
	if duel != null and duel.foe.habit == "twin":
		return   # 쌍검은 손 그림 자리가 둘이라 아직 안 그린다
	HandArt.draw(foe_hand, Vector2.ZERO, 0.42, foe_wielder_color)


func _draw_my_hand() -> void:
	var col := Pal.SKIN2
	if duel != null:
		col = duel.wielder.color
	HandArt.draw(my_hand, Vector2.ZERO, 0.62, col)


func _draw_my_marks() -> void:
	if duel == null:
		return
	WoundArt.draw_wounds(my_marks, my_art, duel.blade.wounds, 1.4)


func _draw_fx() -> void:
	for s in streaks:
		# 가운데가 굵고 끝이 가는 번쩍
		var a: float = s.life / s.max
		var sa: Vector2 = s.a
		var sb: Vector2 = s.b
		var n := (sb - sa).orthogonal().normalized()
		var m := sa.lerp(sb, 0.62)
		var w: float = s.w * (0.6 + 0.4 * a)
		fxl.draw_colored_polygon(PackedVector2Array([sa, m + n * w * 2.4, sb, m - n * w * 2.4]), Color(Pal.HAIR, 0.35 * a))
		fxl.draw_colored_polygon(PackedVector2Array([sa, m + n * w, sb, m - n * w]), Color(Pal.TEXT, a))
	for s in sparks:
		var a: float = s.life / s.max
		var v: Vector2 = s.v
		fxl.draw_line(s.p, s.p - v * 0.03, Color(s.col, a), 3.0)
	for s in shards:
		var a: float = clampf(s.life / s.max * 2.0, 0.0, 1.0)
		var pts := PackedVector2Array()
		for q in s.pts:
			pts.append(s.p + (q as Vector2).rotated(s.rot))
		fxl.draw_colored_polygon(pts, Color(s.col, a))
		var outline := pts.duplicate()
		outline.append(pts[0])
		fxl.draw_polyline(outline, Color(Pal.INK, a), 1.5)
	for r in rings:
		var a: float = r.life / r.max
		fxl.draw_arc(r.p, r.r * (1.0 - a * 0.7), 0.0, TAU, 40, Color(r.col, a), 4.0)
	var f := Pal.font()
	for w in words:
		var a: float = minf(1.0, w.life / w.max * 2.0)
		var pos: Vector2 = w.p + Vector2(-260, 0)
		fxl.draw_string_outline(f, pos, w.text, HORIZONTAL_ALIGNMENT_CENTER, 520, w.size, 6, Color(Pal.INK, a))
		fxl.draw_string(f, pos, w.text, HORIZONTAL_ALIGNMENT_CENTER, 520, w.size, Color(w.col, a))


## 강한 베기: 화면 가장자리가 살짝 번쩍.
func _draw_edge() -> void:
	if edge_a <= 0.0:
		return
	var w := 1280.0
	var h := 720.0
	var t := 110.0
	var c0 := Color(edge_col, edge_a)
	var c1 := Color(edge_col, 0.0)
	edge.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(t, t), Vector2(t, h - t), Vector2(0, h)]), PackedColorArray([c0, c1, c1, c0]))
	edge.draw_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w, h), Vector2(w - t, h - t), Vector2(w - t, t)]), PackedColorArray([c0, c0, c1, c1]))
	edge.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - t, t), Vector2(t, t)]), PackedColorArray([c0, c0, c1, c1]))
	edge.draw_polygon(PackedVector2Array([Vector2(0, h), Vector2(t, h - t), Vector2(w - t, h - t), Vector2(w, h)]), PackedColorArray([c0, c1, c1, c0]))


## 주인 칸 i(오른쪽 아래 줄).
func slot_rect(i: int) -> Rect2:
	var n := duel.party.size() if duel != null else 1
	var x := 1240.0 - (n - i) * (SLOT_W + SLOT_GAP) + SLOT_GAP
	return Rect2(x, SLOT_Y, SLOT_W, SLOT_H)


func slot_at(p: Vector2) -> int:
	if duel == null:
		return -1
	for i in duel.party.size():
		if slot_rect(i).has_point(p):
			return i
	return -1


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
	_text(Vector2(x, y - 12), label, 18, Pal.TEXT)
	_draw_party()
	_draw_foe_queue()


func _text(p: Vector2, s: String, size: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var f := Pal.font()
	bar.draw_string_outline(f, p, s, align, width, size, 5, Pal.INK)
	bar.draw_string(f, p, s, align, width, size, col)


## 내 주인 무리: 손 아이콘 줄 + 체력. 나가 있는 주인은 밝게, 쓰러진 주인은 어둡게.
func _draw_party() -> void:
	var pt := duel.party
	var my_turn := duel.phase == Duel.Phase.MY_TURN
	_text(Vector2(slot_rect(0).position.x, SLOT_Y - 10), "주인 무리", 15, Pal.STONE2)
	for i in pt.size():
		var r := slot_rect(i)
		var m := pt.members[i]
		var active := i == pt.active
		var alive := pt.alive(i)
		var frame := Pal.HAIR if active else (Color(Pal.CYAN, 0.8) if my_turn and alive else Color(Pal.STONE, 0.7))
		bar.draw_rect(r, Color(Pal.INK, 0.75))
		bar.draw_rect(r, frame, false, 3.0 if active else 1.5)
		var col := m.color if alive else m.color.darkened(0.6)
		HandArt.draw(bar, r.position + Vector2(r.size.x * 0.5, 34), 0.26, col)
		if not alive:
			bar.draw_line(r.position + Vector2(10, 10), r.end - Vector2(10, 38), Pal.WINE2, 4.0)
			bar.draw_line(Vector2(r.end.x - 10, r.position.y + 10), Vector2(r.position.x + 10, r.end.y - 38), Pal.WINE2, 4.0)
		_text(r.position + Vector2(6, 18), str(i + 1), 15, Pal.HAIR if active else Pal.STONE2)
		_text(Vector2(r.position.x, r.end.y - 22), m.name, 14, Pal.TEXT if alive else Pal.STONE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		# 체력 칸
		var n := m.hp
		var pw := minf(12.0, (r.size.x - 12.0) / n - 2.0)
		var x0 := r.position.x + (r.size.x - n * (pw + 2.0)) * 0.5
		for k in n:
			var c := Pal.WINE2 if k < pt.hp[i] else Pal.INK2
			bar.draw_rect(Rect2(x0 + k * (pw + 2.0), r.end.y - 14, pw, 8), c)


## 상대 무리: 위 오른쪽에 나올 차례대로 작은 칼. 지금 상대 체력은 이름 아래 막대.
func _draw_foe_queue() -> void:
	var n := duel.foes.size()
	var x1 := 1236.0
	var y := 20.0
	var cw := 66.0
	if n > 1:
		_text(Vector2(x1 - n * cw, y + 12), "상대 무리", 15, Pal.STONE2)
	for i in n:
		var fd := duel.foes[i]
		var r := Rect2(x1 - (n - i) * cw, y + 20, cw - 6, 92)
		var cur := i == duel.foe_i
		var beaten := i < duel.foe_i
		bar.draw_rect(r, Color(Pal.INK, 0.7))
		bar.draw_rect(r, Pal.HAIR if cur else Color(Pal.STONE, 0.6), false, 3.0 if cur else 1.5)
		var art := SwordArt.get_art(fd.texture)
		var sc := 80.0 / art.length()
		var mod := Color(1, 1, 1, 1) if not beaten else Color(0.35, 0.35, 0.4, 0.8)
		bar.draw_set_transform(r.get_center() + Vector2(0, -4), 0.0, Vector2(sc, sc))
		bar.draw_texture(art.texture, -Vector2(art.cx, (art.top + art.bottom) * 0.5), mod)
		bar.draw_set_transform(Vector2.ZERO)
		if beaten:
			bar.draw_line(r.position + Vector2(6, 6), r.end - Vector2(6, 6), Pal.WINE2, 3.0)
		var hpv := 1.0 if i > duel.foe_i else (0.0 if beaten else float(maxi(duel.foe_hp, 0)) / fd.hp)
		bar.draw_rect(Rect2(r.position.x + 4, r.end.y - 9, (r.size.x - 8) * hpv, 5), Pal.HAIR2)
	# 지금 상대 체력 막대
	var bw := 360.0
	var bx := 640.0 - bw * 0.5
	var by := 84.0
	bar.draw_rect(Rect2(bx - 3, by - 3, bw + 6, 14), Pal.INK)
	bar.draw_rect(Rect2(bx, by, bw, 8), Pal.INK2)
	bar.draw_rect(Rect2(bx, by, bw * float(maxi(duel.foe_hp, 0)) / duel.foe.hp, 8), Pal.HAIR2)
	if duel.foes_left() > 0:
		_text(Vector2(bx, by + 30), "뒤에 %d명" % duel.foes_left(), 14, Pal.STONE2, HORIZONTAL_ALIGNMENT_CENTER, bw)
