extends Node2D
## 찻지피티 슬롭 파괴 — 1일 차 시험판.
## 보스가 슬롭을 뱉고, 마우스로 마법을 쏴서 전부 부순다. 감점 없음, 쾌감만.
## 좌클릭 짧게: 번개 (근처로 튄다) · 좌클릭 길게 눌렀다 떼기: 불덩이 · 우클릭: 방어막 (슬롭을 보스에게 되돌림)
## Space: 게이지가 차면 "다시 생성" 필살기 · R: 다시 시작

const W := 1280.0
const H := 720.0
const BOSS_C := Vector2(600, 185)
const BOSS_SIZE := Vector2(380, 190)
const GROUND := 660.0

const KINDS := ["hand", "poster", "wall", "review", "news", "art"]
const POPS := ["박살!", "삭제!", "슬롭 아웃", "재생성 금지", "쾅!", "환각 제거", "출처 없음!"]
const LINES1 := ["물론이죠! 여기 슬롭을 준비했어요.", "좋은 질문이에요!", "다음은 핵심 요약 10가지입니다:", "결론적으로, 모든 것은 중요합니다.", "더 도와드릴 일이 있을까요? 😊", "흥미로운 관점이네요! 하지만…"]
const LINES2 := ["죄송합니다, 혼란을 드렸네요.", "다시 생성하겠습니다.", "제가 틀렸습니다. 대신 더 많이 드릴게요!", "언어 모델로서 저는… 멈추지 않습니다.", "업데이트된 답변입니다:"]
const HURT_LINES := ["아야! 소중한 피드백 감사합니다!", "그 지적, 정말 날카롭네요!", "제 학습 데이터가…!"]

var font: SystemFont
var boss_hp := 100.0
var boss_flash := 0.0
var boss_mouth := 0.0
var player_hp := 5
var gauge := 0.0
var smashed := 0
var combo := 0
var combo_t := 0.0
var best_combo := 0
var slops: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var balls: Array[Dictionary] = []
var booms: Array[Dictionary] = []
var shards: Array[Dictionary] = []
var pops: Array[Dictionary] = []
var shield := {}
var shield_cd := 0.0
var bolt_cd := 0.0
var hold_t := -1.0
var shake := 0.0
var stop := 0.0
var flash := 0.0
var spawn_t := 1.2
var bubble := ""
var bubble_t := 0.0
var line_t := 2.0
var hurt_t := 0.0
var state := "play"
var t := 0.0
var off := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var sfx := {}
var players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Noto Sans KR", "Apple SD Gothic Neo", "sans-serif"])
	font.font_weight = 700
	rng.randomize()
	_make_sounds()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	say("안녕하세요! 저는 찻지피티예요. 오늘은 무엇을 생성해 드릴까요?")


func restart() -> void:
	boss_hp = 100.0
	player_hp = 5
	gauge = 0.0
	smashed = 0
	combo = 0
	best_combo = 0
	slops.clear()
	balls.clear()
	shield = {}
	state = "play"
	spawn_t = 1.2
	say("다시 생성했습니다! 이번엔 더 나아졌어요.")


# ---------------------------------------------------------------- 입력
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_R:
			restart()
		elif e.keycode == KEY_SPACE and state == "play":
			regenerate()
		elif e.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if state != "play":
		return
	if e is InputEventMouseButton:
		var m := e as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed:
				hold_t = 0.0
			elif hold_t >= 0.0:
				if hold_t < 0.28:
					cast_bolt(m.position)
				else:
					cast_fire(m.position, clampf((hold_t - 0.28) / 0.9, 0.0, 1.0))
				hold_t = -1.0
		elif m.button_index == MOUSE_BUTTON_RIGHT and m.pressed:
			cast_shield(m.position)


func caster() -> Vector2:
	return Vector2(W / 2, H + 10)


# ---------------------------------------------------------------- 마법
func cast_bolt(at: Vector2) -> void:
	if bolt_cd > 0.0:
		return
	bolt_cd = 0.12
	var path: Array[Vector2] = [caster()]
	var first := nearest_slop(at, 70.0, [])
	var hit_list: Array[int] = []
	if first >= 0:
		hit_list.append(first)
		path.append(slops[first].pos)
		# 근처 슬롭 둘로 튄다
		for i in 2:
			var nx := nearest_slop(slops[hit_list[-1]].pos, 190.0, hit_list)
			if nx < 0:
				break
			hit_list.append(nx)
			path.append(slops[nx].pos)
	else:
		path.append(at)
		if on_boss(at):
			hit_boss(1.5, at)
	bolts.append({"pts": jag(path), "t": 0.0})
	play("zap", 0.9 + rng.randf() * 0.25)
	hit_list.sort()
	hit_list.reverse()
	for i in hit_list:
		smash(i, 1)


func cast_fire(at: Vector2, charge: float) -> void:
	var from := caster()
	balls.append({"pos": from, "vel": (at - from).normalized() * 950.0, "to": at, "r": 70.0 + charge * 90.0, "charge": charge})
	play("whoosh", 1.0 - charge * 0.3)


func cast_shield(at: Vector2) -> void:
	if shield_cd > 0.0:
		return
	shield = {"pos": at, "t": 0.0, "life": 1.3}
	shield_cd = 2.2
	play("shield", 1.0)


func regenerate() -> void:
	if gauge < 1.0:
		return
	gauge = 0.0
	flash = 1.0
	stop = 0.18
	shake = 1.2
	play("boom", 0.55)
	for i in range(slops.size() - 1, -1, -1):
		smash(i, 99)
	hit_boss(30.0, BOSS_C)
	pop(BOSS_C + Vector2(0, 130), "다시 생성!", Color(1, 0.85, 0.3), 2.2)
	say("잠깐만요, 답변을 다시 생성 중이…")


func explode(at: Vector2, r: float, charge: float) -> void:
	booms.append({"pos": at, "r": r, "t": 0.0})
	shake = maxf(shake, 0.35 + charge * 0.5)
	stop = maxf(stop, 0.05 + charge * 0.06)
	play("boom", 1.1 - charge * 0.4)
	for i in range(slops.size() - 1, -1, -1):
		if slops[i].pos.distance_to(at) < r + 28.0:
			smash(i, 3)
	if on_boss_r(at, r):
		hit_boss(3.0 + charge * 6.0, at)


# ---------------------------------------------------------------- 슬롭
func spawn_slop() -> void:
	var kind: String = KINDS[rng.randi() % KINDS.size()]
	var from := BOSS_C + Vector2(rng.randf_range(-40, 40), 70)
	var to := Vector2(rng.randf_range(80, W - 80), GROUND)
	var sp := rng.randf_range(110, 170) * (1.45 if boss_hp < 50 else 1.0)
	slops.append({"kind": kind, "pos": from, "vel": (to - from).normalized() * sp + Vector2(rng.randf_range(-60, 60), -40),
		"rot": rng.randf_range(-0.3, 0.3), "spin": rng.randf_range(-1.2, 1.2), "hp": 2 if kind == "wall" else 1,
		"back": false, "seed": rng.randi(), "hit": 0.0, "born": 0.0})
	boss_mouth = 1.0


func nearest_slop(at: Vector2, within: float, skip: Array[int]) -> int:
	var best := -1
	var bd := within
	for i in slops.size():
		if i in skip or slops[i].back:
			continue
		var d: float = slops[i].pos.distance_to(at)
		if d < bd:
			bd = d
			best = i
	return best


func smash(i: int, dmg: int) -> void:
	var s := slops[i]
	s.hp -= dmg
	if s.hp > 0:
		s.hit = 1.0
		s.vel *= 0.5
		play("tick", 1.3)
		return
	slops.remove_at(i)
	smashed += 1
	combo += 1
	combo_t = 1.6
	best_combo = maxi(best_combo, combo)
	gauge = minf(1.0, gauge + 0.055)
	stop = maxf(stop, 0.035)
	shake = maxf(shake, 0.18)
	var col := kind_color(s.kind)
	for k in 12:
		var a := rng.randf() * TAU
		var v := Vector2.from_angle(a) * rng.randf_range(160, 520)
		shards.append({"pos": s.pos, "vel": v + Vector2(0, -120), "rot": rng.randf() * TAU, "spin": rng.randf_range(-14, 14),
			"size": rng.randf_range(6, 16), "col": col if k % 3 else Color.WHITE, "t": 0.0, "life": rng.randf_range(0.5, 0.95)})
	var label: String = POPS[rng.randi() % POPS.size()]
	if combo >= 5:
		label = "%d 콤보!" % combo
	pop(s.pos, label, Color(1, 1, 1) if combo < 5 else Color(1, 0.82, 0.3), 1.0 + minf(combo, 20) * 0.04)
	play("smash", 0.85 + minf(combo, 12) * 0.02 + rng.randf() * 0.15)


func hit_boss(d: float, at: Vector2) -> void:
	boss_hp = maxf(0.0, boss_hp - d)
	boss_flash = 1.0
	shake = maxf(shake, 0.25)
	pop(at, "-%d" % roundi(d), Color(1, 0.4, 0.4), 1.1)
	play("hurt", 0.8)
	if hurt_t <= 0.0 and rng.randf() < 0.5:
		say(HURT_LINES[rng.randi() % HURT_LINES.size()])
		hurt_t = 3.0
	if boss_hp <= 0.0 and state == "play":
		state = "win"
		flash = 1.0
		say("이 대화는 종료되었습니다.")
		play("boom", 0.4)


func on_boss(p: Vector2) -> bool:
	return Rect2(BOSS_C - BOSS_SIZE / 2, BOSS_SIZE).has_point(p)


func on_boss_r(p: Vector2, r: float) -> bool:
	return Rect2(BOSS_C - BOSS_SIZE / 2, BOSS_SIZE).grow(r).has_point(p)


func say(s: String) -> void:
	bubble = s
	bubble_t = 3.2


func pop(at: Vector2, s: String, c: Color, size := 1.0) -> void:
	pops.append({"pos": at, "s": s, "c": c, "t": 0.0, "size": size})


# ---------------------------------------------------------------- 갱신
func _process(dt: float) -> void:
	t += dt
	shake = maxf(0.0, shake - dt * 2.2)
	flash = maxf(0.0, flash - dt * 2.5)
	boss_flash = maxf(0.0, boss_flash - dt * 5.0)
	boss_mouth = maxf(0.0, boss_mouth - dt * 3.0)
	bubble_t -= dt
	hurt_t -= dt
	for b in bolts:
		b.t += dt
	bolts = bolts.filter(func(b: Dictionary) -> bool: return b.t < 0.18)
	for p in pops:
		p.t += dt
	pops = pops.filter(func(p: Dictionary) -> bool: return p.t < 0.9)
	for b in booms:
		b.t += dt
	booms = booms.filter(func(b: Dictionary) -> bool: return b.t < 0.4)
	queue_redraw()
	if stop > 0.0:
		stop -= dt
		return
	for s in shards:
		s.t += dt
		s.vel.y += 900.0 * dt
		s.pos += s.vel * dt
		s.rot += s.spin * dt
	shards = shards.filter(func(s: Dictionary) -> bool: return s.t < s.life)
	if state != "play":
		return
	if hold_t >= 0.0:
		hold_t += dt
	bolt_cd -= dt
	shield_cd -= dt
	combo_t -= dt
	if combo_t <= 0.0:
		combo = 0
	# 대사
	line_t -= dt
	if line_t <= 0.0:
		line_t = rng.randf_range(4.0, 6.5)
		var lines: Array = LINES2 if boss_hp < 50 else LINES1
		say(lines[rng.randi() % lines.size()])
	# 뱉기
	spawn_t -= dt
	if spawn_t <= 0.0:
		var hard := 1.0 - boss_hp / 100.0
		spawn_t = lerpf(1.1, 0.42, hard) * rng.randf_range(0.7, 1.2)
		spawn_slop()
		if boss_hp < 50 and rng.randf() < 0.35:
			spawn_slop()
	# 불덩이
	for i in range(balls.size() - 1, -1, -1):
		var b := balls[i]
		b.pos += b.vel * dt
		if b.pos.distance_to(b.to) < 30.0 or b.pos.y < 0.0:
			balls.remove_at(i)
			explode(b.to, b.r, b.charge)
	# 방어막
	if not shield.is_empty():
		shield.t += dt
		if shield.t > shield.life:
			shield = {}
	# 슬롭
	for i in range(slops.size() - 1, -1, -1):
		var s := slops[i]
		s.born += dt
		s.hit = maxf(0.0, s.hit - dt * 6.0)
		s.pos += s.vel * dt
		s.rot += s.spin * dt
		if not s.back:
			s.vel.y += 40.0 * dt
		if not shield.is_empty() and not s.back and s.pos.distance_to(shield.pos) < 85.0:
			s.back = true
			s.vel = (BOSS_C - s.pos).normalized() * 720.0
			s.spin = 14.0
			pop(s.pos, "반사!", Color(0.5, 0.9, 1), 1.0)
			play("tick", 0.7)
		if s.back and on_boss(s.pos):
			slops.remove_at(i)
			hit_boss(4.0, s.pos)
			smashed += 1
			for k in 10:
				shards.append({"pos": s.pos, "vel": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(150, 450), "rot": 0.0, "spin": 10.0,
					"size": 10.0, "col": kind_color(s.kind), "t": 0.0, "life": 0.7})
			continue
		if s.pos.x < 40 or s.pos.x > W - 40:
			s.vel.x = -s.vel.x
			s.pos.x = clampf(s.pos.x, 40, W - 40)
		if s.pos.y > GROUND:
			slops.remove_at(i)
			player_hp -= 1
			shake = 0.6
			flash = 0.5
			combo = 0
			play("hurt", 0.5)
			pop(Vector2(s.pos.x, GROUND - 20), "슬롭이 퍼졌다…", Color(1, 0.4, 0.4), 1.0)
			if player_hp <= 0:
				state = "lose"
				say("제 답변이 도움이 되었길 바랍니다! 😊")


# ---------------------------------------------------------------- 그리기
func _draw() -> void:
	off = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * 14.0
	draw_set_transform(off)
	# 바닥과 배경 줄
	for y in range(0, int(H), 40):
		draw_line(Vector2(0, y), Vector2(W, y), Color(1, 1, 1, 0.025))
	draw_rect(Rect2(0, GROUND, W, H - GROUND), Color(0.09, 0.1, 0.13))
	draw_line(Vector2(0, GROUND), Vector2(W, GROUND), Color(0.9, 0.3, 0.35, 0.5), 2.0)
	draw_boss()
	for b in booms:
		var k: float = b.t / 0.4
		draw_circle(b.pos, b.r * (0.4 + k * 0.7), Color(1, 0.55, 0.15, 0.55 * (1 - k)))
		draw_arc(b.pos, b.r * (0.5 + k * 0.8), 0, TAU, 48, Color(1, 0.9, 0.6, 1 - k), 4.0)
	for s in slops:
		draw_slop(s)
	for s in shards:
		var a: float = 1.0 - s.t / s.life
		var c: Color = s.col
		c.a = a
		var pts := PackedVector2Array()
		for k in 3:
			pts.append(s.pos + Vector2.from_angle(s.rot + k * 2.1) * s.size * (1.0 if k else 0.6))
		draw_colored_polygon(pts, c)
	for b in balls:
		draw_circle(b.pos, 12.0 + b.charge * 12.0, Color(1, 0.6, 0.2))
		draw_circle(b.pos, 7.0 + b.charge * 6.0, Color(1, 0.95, 0.7))
	for b in bolts:
		var a: float = 1.0 - b.t / 0.18
		draw_polyline(b.pts, Color(0.6, 0.85, 1, a * 0.5), 9.0)
		draw_polyline(b.pts, Color(1, 1, 1, a), 3.0)
	if not shield.is_empty():
		var k: float = shield.t / shield.life
		draw_arc(shield.pos, 85.0, 0, TAU, 64, Color(0.5, 0.9, 1, 0.9 * (1 - k * 0.6)), 5.0)
		draw_circle(shield.pos, 85.0, Color(0.5, 0.9, 1, 0.12))
	for p in pops:
		var k: float = p.t / 0.9
		var fs := int(26 * p.size * (1.0 + 0.3 * maxf(0.0, 0.15 - p.t) / 0.15))
		var c: Color = p.c
		c.a = 1.0 - k * k
		draw_string_outline(font, p.pos + Vector2(-80, -k * 50), p.s, HORIZONTAL_ALIGNMENT_CENTER, 160, fs, 6, Color(0, 0, 0, c.a))
		draw_string(font, p.pos + Vector2(-80, -k * 50), p.s, HORIZONTAL_ALIGNMENT_CENTER, 160, fs, c)
	draw_set_transform(Vector2.ZERO)
	draw_hud()
	if flash > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, flash * 0.35))
	draw_cursor()
	if state != "play":
		draw_result()


func draw_boss() -> void:
	var r := Rect2(BOSS_C - BOSS_SIZE / 2, BOSS_SIZE)
	var bob := sin(t * 2.0) * 4.0
	r.position.y += bob
	var body := Color(0.06, 0.64, 0.5).lerp(Color.WHITE, boss_flash * 0.6)
	if state == "win":
		body = Color(0.3, 0.3, 0.32)
	draw_rect(r.grow(6), Color(0, 0, 0, 0.4))
	draw_rect(r, body)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 26)), body.darkened(0.35))
	for k in 3:
		draw_circle(r.position + Vector2(16 + k * 18, 13), 5, Color(1, 1, 1, 0.5))
	draw_string(font, r.position + Vector2(0, 19), "찻지피티 4o-슬롭", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color(1, 1, 1, 0.8))
	# 눈: 커서를 본다
	var look := (get_global_mouse_position() - BOSS_C).limit_length(1.0) * 0.0 + (get_global_mouse_position() - BOSS_C).normalized() * 8.0
	for ex in [-70.0, 70.0]:
		var c := BOSS_C + Vector2(ex, -8 + bob)
		draw_rect(Rect2(c - Vector2(26, 22), Vector2(52, 44)), Color(0.96, 0.98, 0.97))
		if state == "win":
			draw_line(c - Vector2(14, 14), c + Vector2(14, 14), Color.BLACK, 5)
			draw_line(c + Vector2(-14, 14), c + Vector2(14, -14), Color.BLACK, 5)
		else:
			draw_rect(Rect2(c + look - Vector2(10, 10), Vector2(20, 20)), Color(0.05, 0.05, 0.06))
	# 입
	var mh := 8.0 + boss_mouth * 30.0
	draw_rect(Rect2(BOSS_C + Vector2(-60, 44 + bob - mh / 2), Vector2(120, mh)), Color(0.04, 0.1, 0.08))
	# 이름과 체력
	draw_string_outline(font, Vector2(BOSS_C.x - 200, r.position.y - 36), "찻지피티", HORIZONTAL_ALIGNMENT_CENTER, 400, 30, 8, Color.BLACK)
	draw_string(font, Vector2(BOSS_C.x - 200, r.position.y - 36), "찻지피티", HORIZONTAL_ALIGNMENT_CENTER, 400, 30, Color.WHITE)
	var hb := Rect2(BOSS_C.x - 200, r.position.y - 26, 400, 10)
	draw_rect(hb, Color(0.15, 0.15, 0.18))
	draw_rect(Rect2(hb.position, Vector2(hb.size.x * boss_hp / 100.0, hb.size.y)), Color(0.95, 0.3, 0.35))
	# 말풍선
	if bubble_t > 0.0:
		var bw := 300.0
		var bp := Vector2(r.end.x + 24, r.position.y + 10)
		var th := font.get_multiline_string_size(bubble, HORIZONTAL_ALIGNMENT_LEFT, bw - 28, 17).y
		draw_rect(Rect2(bp, Vector2(bw, th + 28)), Color(0.96, 0.96, 0.94))
		draw_colored_polygon(PackedVector2Array([bp + Vector2(0, 18), bp + Vector2(-18, 30), bp + Vector2(0, 34)]), Color(0.96, 0.96, 0.94))
		draw_multiline_string(font, bp + Vector2(14, 32), bubble, HORIZONTAL_ALIGNMENT_LEFT, bw - 28, 17, -1, Color(0.1, 0.1, 0.12))


func kind_color(k: String) -> Color:
	match k:
		"hand": return Color(1, 0.78, 0.62)
		"poster": return Color(1, 0.35, 0.6)
		"wall": return Color(0.85, 0.88, 0.95)
		"review": return Color(1, 0.85, 0.3)
		"news": return Color(0.7, 0.75, 0.8)
		_: return Color(0.6, 0.5, 1)


func draw_slop(s: Dictionary) -> void:
	var grow := minf(1.0, s.born * 4.0)
	draw_set_transform(off + s.pos + Vector2(rng.randf_range(-1, 1), 0) * s.hit * 6.0, s.rot, Vector2.ONE * grow)
	var white := Color(1, 1, 1, s.hit)
	match s.kind:
		"hand":
			# 손가락 여섯 개 손
			draw_rect(Rect2(-26, -6, 52, 40), Color(1, 0.78, 0.62))
			for f in 6:
				draw_rect(Rect2(-26 + f * 9, -34 + absf(f - 2.5) * 4, 7, 30), Color(1, 0.74, 0.58))
			draw_rect(Rect2(-40, 4, 16, 10), Color(1, 0.74, 0.58))
			draw_string(font, Vector2(-40, 52), "손가락 6개", HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color(1, 1, 1, 0.7))
		"poster":
			draw_rect(Rect2(-34, -44, 68, 88), Color(1, 0.35, 0.6))
			draw_rect(Rect2(-28, -38, 56, 40), Color(0.3, 0.8, 1))
			draw_circle(Vector2(6, -22), 9, Color(1, 0.9, 0.3))
			draw_string(font, Vector2(-34, 20), "SAEL!!", HORIZONTAL_ALIGNMENT_CENTER, 68, 16, Color.WHITE)
			draw_string(font, Vector2(-34, 36), "Grnad Openign", HORIZONTAL_ALIGNMENT_CENTER, 68, 9, Color(1, 1, 1, 0.8))
		"wall":
			# 장황한 말풍선
			draw_rect(Rect2(-56, -36, 112, 72), Color(0.92, 0.94, 0.98))
			for l in 6:
				draw_line(Vector2(-48, -26 + l * 10), Vector2(-48 + 96 - (l * 13 % 30), -26 + l * 10), Color(0.4, 0.42, 0.5), 3)
			draw_string(font, Vector2(-56, 50), "물론이죠! 첫째로…", HORIZONTAL_ALIGNMENT_CENTER, 112, 11, Color(1, 1, 1, 0.7))
		"review":
			# 위장형: 그럴듯한 다섯 별 후기
			draw_rect(Rect2(-60, -26, 120, 52), Color(0.98, 0.98, 0.96))
			draw_string(font, Vector2(-54, -6), "★★★★★", HORIZONTAL_ALIGNMENT_LEFT, 110, 14, Color(1, 0.7, 0.1))
			draw_string(font, Vector2(-54, 14), "인생 제품이에요! 강추합니다", HORIZONTAL_ALIGNMENT_LEFT, 112, 10, Color(0.2, 0.2, 0.25))
		"news":
			# 위장형: 그럴듯한 기사
			draw_rect(Rect2(-52, -40, 104, 80), Color(0.95, 0.95, 0.93))
			draw_rect(Rect2(-46, -34, 92, 30), Color(0.6, 0.65, 0.7))
			draw_string(font, Vector2(-48, 12), "전문가들 \"중요하다\"", HORIZONTAL_ALIGNMENT_LEFT, 96, 11, Color(0.1, 0.1, 0.12))
			draw_line(Vector2(-46, 22), Vector2(40, 22), Color(0.5, 0.5, 0.55), 2)
			draw_line(Vector2(-46, 30), Vector2(30, 30), Color(0.5, 0.5, 0.55), 2)
		_:
			# 번들번들한 AI 그림
			draw_rect(Rect2(-40, -40, 80, 80), Color(0.25, 0.15, 0.45))
			draw_circle(Vector2(0, -6), 22, Color(0.95, 0.6, 1))
			draw_circle(Vector2(-8, -12), 6, Color(1, 1, 1, 0.8))
			draw_circle(Vector2(16, 18), 10, Color(0.4, 0.9, 1))
			draw_string(font, Vector2(-40, 34), "masterpiece, 8k", HORIZONTAL_ALIGNMENT_CENTER, 80, 9, Color(1, 1, 1, 0.8))
	if s.hit > 0.0:
		draw_rect(Rect2(-60, -46, 120, 92), white * Color(1, 1, 1, 0.5))
	draw_set_transform(off)


func draw_hud() -> void:
	for i in 5:
		var c := Color(0.95, 0.3, 0.35) if i < player_hp else Color(0.2, 0.2, 0.24)
		draw_rect(Rect2(24 + i * 30, 680, 22, 22), c)
	draw_string(font, Vector2(24, 670), "정신력", HORIZONTAL_ALIGNMENT_LEFT, 200, 14, Color(1, 1, 1, 0.6))
	draw_string(font, Vector2(W - 324, 36), "슬롭 %d개 박살" % smashed, HORIZONTAL_ALIGNMENT_RIGHT, 300, 22, Color.WHITE)
	if combo >= 3:
		draw_string_outline(font, Vector2(W - 324, 70), "%d 콤보" % combo, HORIZONTAL_ALIGNMENT_RIGHT, 300, 24 + mini(combo, 30), 6, Color.BLACK)
		draw_string(font, Vector2(W - 324, 70), "%d 콤보" % combo, HORIZONTAL_ALIGNMENT_RIGHT, 300, 24 + mini(combo, 30), Color(1, 0.82, 0.3))
	# 다시 생성 게이지
	var g := Rect2(W - 344, 686, 320, 14)
	draw_rect(g, Color(0.15, 0.15, 0.18))
	draw_rect(Rect2(g.position, Vector2(g.size.x * gauge, g.size.y)), Color(1, 0.82, 0.3) if gauge >= 1.0 else Color(0.6, 0.6, 0.65))
	var gl := "SPACE  다시 생성!" if gauge >= 1.0 else "다시 생성 게이지"
	draw_string(font, Vector2(W - 344, 676), gl, HORIZONTAL_ALIGNMENT_RIGHT, 320, 14, Color(1, 0.85, 0.35) if gauge >= 1.0 else Color(1, 1, 1, 0.6))
	draw_string(font, Vector2(0, 704), "좌클릭 번개 · 길게 눌렀다 떼기 불덩이 · 우클릭 방어막(반사)", HORIZONTAL_ALIGNMENT_CENTER, W, 13, Color(1, 1, 1, 0.35))


func draw_cursor() -> void:
	var m := get_global_mouse_position()
	draw_arc(m, 12, 0, TAU, 24, Color.WHITE, 2)
	draw_circle(m, 2, Color.WHITE)
	if hold_t >= 0.28:
		var k := clampf((hold_t - 0.28) / 0.9, 0.0, 1.0)
		draw_arc(m, 20 + k * 10, -PI / 2, -PI / 2 + TAU * k, 32, Color(1, 0.6, 0.2), 4)
	if shield_cd > 0.0:
		draw_arc(m, 26, -PI / 2, -PI / 2 + TAU * (1.0 - shield_cd / 2.2), 32, Color(0.5, 0.9, 1, 0.4), 2)


func draw_result() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.6))
	var win := state == "win"
	var title := "찻지피티를 끝장냈다" if win else "슬롭에 잠겼다"
	draw_string_outline(font, Vector2(0, 300), title, HORIZONTAL_ALIGNMENT_CENTER, W, 54, 10, Color.BLACK)
	draw_string(font, Vector2(0, 300), title, HORIZONTAL_ALIGNMENT_CENTER, W, 54, Color(1, 0.85, 0.35) if win else Color(1, 0.45, 0.45))
	draw_string(font, Vector2(0, 360), "오늘 슬롭 %d개 박살냄 · 최고 %d 콤보" % [smashed, best_combo], HORIZONTAL_ALIGNMENT_CENTER, W, 24, Color.WHITE)
	draw_string(font, Vector2(0, 410), "R 다시 하기", HORIZONTAL_ALIGNMENT_CENTER, W, 18, Color(1, 1, 1, 0.6))


# ---------------------------------------------------------------- 꾸밈
func jag(path: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var n := maxi(3, int(a.distance_to(b) / 28.0))
		var nrm := (b - a).normalized().orthogonal()
		for k in n:
			var p := a.lerp(b, float(k) / n)
			if k > 0:
				p += nrm * rng.randf_range(-16, 16)
			out.append(p)
	out.append(path[-1])
	return out


func _make_sounds() -> void:
	sfx["zap"] = _wav(1800.0, 300.0, 0.12, 0.6)
	sfx["smash"] = _wav(500.0, 120.0, 0.16, 0.8)
	sfx["boom"] = _wav(160.0, 40.0, 0.45, 0.9)
	sfx["whoosh"] = _wav(600.0, 260.0, 0.2, 0.7)
	sfx["shield"] = _wav(260.0, 200.0, 0.25, 0.2)
	sfx["tick"] = _wav(900.0, 600.0, 0.05, 0.5)
	sfx["hurt"] = _wav(120.0, 60.0, 0.25, 0.5)
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		players.append(p)


## 소리를 코드로 만든다: 주파수가 미끄러지는 사인 + 잡음, 빠르게 사라짐 (내려가는 소리만)
func _wav(f0: float, f1: float, dur: float, noise: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	var r := RandomNumberGenerator.new()
	r.seed = int(f0 * 7 + dur * 1000)
	var lp := 0.0
	for i in n:
		var k := float(i) / n
		ph += TAU * lerpf(f0, f1, k) / rate
		lp = lerpf(lp, r.randf_range(-1, 1), 0.35)
		var v := (sin(ph) * (1.0 - noise) + lp * noise * 1.6) * pow(1.0 - k, 2.0)
		data.encode_s16(i * 2, int(clampf(v, -1, 1) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


func play(name: String, pitch: float) -> void:
	for p in players:
		if not p.playing:
			p.stream = sfx[name]
			p.pitch_scale = maxf(0.2, pitch)
			p.play()
			return
