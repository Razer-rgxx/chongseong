class_name TurretFx
extends Node3D
## 터렛 효과(docs/village_raid.md 3·4단계 팀 약속). 규칙과 무관한 화면 꾸밈이다.
## 받는 위치는 이 노드의 부모 공간(월드) 좌표다: 이 노드는 원점에 둔다. 모든 효과는 짧게 살고 스스로 지운다.
## 꾸밈 랜덤은 자기 _rng만 쓴다. 웹판(Juice.web())은 조각 수를 줄이고 점광원을 끈다.

const ARROW_SPEED: float = 42.0      ## 화살 m/초
const GRAVITY: float = 14.0
const FIRE := Color(1.0, 0.5, 0.15)
const FIRE_HOT := Color(1.0, 0.85, 0.45)
const RUNE := Color(0.5, 0.8, 1.0)
const CYAN := Color(0.15, 0.95, 1.0)
const PINK := Color(1.0, 0.18, 0.72)
const DUST := Color(0.42, 0.36, 0.28)
const RAIL_DROP: float = 0.96        ## 레일 포탑: 받은 from(바닥 + 2.2m)에서 레일 높이로
const COIL_TOP: float = 2.71         ## 전류 코일 코어 높이(TurretArt._tesla_coil)

var _rng := RandomNumberGenerator.new()
## 날아가는 조각: {node, vel, spin, life, max, fade(Material or null)}
var _bits: Array[Dictionary] = []


func _ready() -> void:
	_rng.randomize()


# ================================================================ 받는 함수

## 쏘기: 쇠뇌는 화살, 룬 돌기둥은 번개 줄기, 레일 포탑은 굵은 청록 광선.
func shot(from: Vector3, to: Vector3, id: StringName) -> void:
	match id:
		&"rune_pillar":
			_bolt(from, to, RUNE, 3, 0.22)
			_flash(to, RUNE, 2.5, 0.15)
			_burst(to, RUNE, 6, 3.0, 0.3, 0.05)
		&"rail_turret":
			from += Vector3(0, -RAIL_DROP, 0)   # 받는 from은 다른 쏘는 터렛과 같은 높이라 레일 높이로 내린다
			var flat := Vector3(to.x - from.x, 0, to.z - from.z)
			if flat.length() > 1.0:
				from += flat.normalized() * 0.6
			_beam(from, to)
			_burst(from, CYAN, 5, 3.0, 0.2, 0.03)
			_flash(from, CYAN, 2.0, 0.1)
			_flash(to, CYAN, 3.0, 0.2)
			_ring(to + Vector3(0, 0.05, 0), 0.2, 1.6, CYAN, 0.3)
			_burst(to, CYAN, 10, 5.0, 0.35, 0.05)
		_:
			_arrow(from, to)


## 둘레 태우기: 화로는 불꽃 고리, 용숨은 크고 붉은 불길, 전류 코일은 번개 가지와 청록 고리.
func aura(at: Vector3, reach_m: float, id: StringName) -> void:
	match id:
		&"tesla_coil":
			var top: Vector3 = at + Vector3(0, COIL_TOP, 0)
			for k in _n(5):
				var a: float = _rng.randf() * TAU
				var r: float = _rng.randf_range(0.4, 1.0) * reach_m
				_bolt(top, at + Vector3(cos(a) * r, 0.1, sin(a) * r), PINK if k % 2 == 0 else CYAN, 2, 0.18)
			_ring(at + Vector3(0, 0.08, 0), 0.3, reach_m, CYAN, 0.35)
			_flash(top, PINK, 3.0, 0.2)
		&"dragon_maw":
			_ring(at + Vector3(0, 0.1, 0), 0.4, reach_m, Color(1.0, 0.3, 0.06), 0.55, 0.85)
			_ring(at + Vector3(0, 0.1, 0), 0.2, reach_m * 0.7, FIRE_HOT, 0.45, 0.6)
			_flames(at, reach_m, _n(14), 1.3)
			_flash(at + Vector3(0, 1.4, 0), FIRE, 3.0, 0.35)
		_:
			_ring(at + Vector3(0, 0.08, 0), 0.3, reach_m, FIRE, 0.5, 0.7)
			_flames(at, reach_m, _n(9), 0.9)
			_flash(at + Vector3(0, 1.4, 0), FIRE, 2.0, 0.3)


## 함정: 가시는 땅에서 솟았다 들어가고, 지뢰는 터진다.
func stab(at: Vector3, id: StringName) -> void:
	if id == &"mine":
		_ball(at + Vector3(0, 0.4, 0), 0.2, 2.0, PINK, 0.3)
		_ball(at + Vector3(0, 0.4, 0), 0.1, 1.2, Color(1.0, 0.9, 1.0), 0.18)
		_ring(at + Vector3(0, 0.05, 0), 0.3, 3.0, PINK, 0.4)
		_band(at + Vector3(0, 0.02, 0), 0.4, 3.6, 0.05, CYAN, 0.35, 0.9)
		_burst(at, CYAN, 8, 7.0, 0.5, 0.05)
		_debris(at, _black(), _n(8), 6.0, 0.08)
		_dust(at, _n(6), 1.4)
		_flash(at + Vector3(0, 0.6, 0), PINK, 5.0, 0.3)
		return
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var iron := VillageBuilder.plain(Color(0.2, 0.2, 0.21), 0.4, 0.85)
	for k in 9:
		var p := Vector3(_rng.randf_range(-0.65, 0.65), 0, _rng.randf_range(-0.65, 0.65))
		var hh: float = _rng.randf_range(0.55, 0.9)
		var mi := VillageBuilder.cyl(root, 0.0, 0.06, hh, p + Vector3(0, hh * 0.5, 0), iron, 5)
		mi.rotation = Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2))
	root.scale = Vector3(1, 0.05, 1)
	var tw := root.create_tween()
	tw.tween_property(root, "scale:y", 1.0, 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(root, "scale:y", 0.02, 0.25)
	tw.tween_callback(root.queue_free)
	_dust(at, _n(5), 0.9)
	_burst(at + Vector3(0, 0.4, 0), Color(0.5, 0.05, 0.03), 5, 2.5, 0.35, 0.04)


## 칼 터렛: node 안의 "Blade"를 빠르게 한 바퀴 돌리고, 둘레에 베기 원호 빛.
func blade(node: Node3D, at: Vector3, reach_m: float, id: StringName) -> void:
	var b := node.get_node_or_null("Blade") as Node3D if node else null
	var y: float = b.position.y if b else 1.3
	if b:
		var start: float = b.rotation.y
		var tw := b.create_tween()
		tw.tween_property(b, "rotation:y", start - TAU, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var c: Color = Color(1.0, 0.92, 0.78)
	match id:
		&"bronze_wheel": c = Color(1.0, 0.72, 0.35)
		&"cyber_blade": c = CYAN
	if id == &"cyber_blade":   # 칼날 높이의 얇고 날카로운 청록 원호, 바로 위아래 가는 자홍 잔상
		_band(at + Vector3(0, y - 0.03, 0), reach_m * 0.6, reach_m, 0.06, CYAN, 0.26, 0.9)
		_band(at + Vector3(0, y - 0.1, 0), reach_m * 0.5, reach_m * 0.92, 0.2, CYAN, 0.22, 0.25)
		_band(at + Vector3(0, y + 0.07, 0), reach_m * 0.5, reach_m * 0.85, 0.025, PINK, 0.2, 0.8)
		_band(at + Vector3(0, y - 0.12, 0), reach_m * 0.45, reach_m * 0.8, 0.025, PINK, 0.2, 0.6)
		_flat_ring(at + Vector3(0, y, 0), reach_m * 0.6, reach_m, 0.9, CYAN, 0.26, 0.8)   # 위에서 보이는 칼 길
	else:
		_arc(at + Vector3(0, y * (node.scale.y if node else 1.0), 0), reach_m, c, 0.28)
	if id == &"bronze_wheel":
		_arc(at + Vector3(0, y - 0.1, 0), reach_m * 0.8, RUNE, 0.22)
	_burst(at + Vector3(0, y, 0), c, 6, 4.0, 0.3, 0.035, reach_m * 0.6)


## 벽이 맞음: 나무는 부스러기, 뼈는 흰 가루, 레이저는 자홍 불꽃.
func wall_hit(at: Vector3, id: StringName) -> void:
	match id:
		&"laser_wall":
			_burst(at, PINK, 12, 4.0, 0.35, 0.06)
			_ball(at, 0.1, 0.6, PINK, 0.15)
			_flash(at, PINK, 2.5, 0.12)
		&"bone_fence":
			_debris(at, VillageBuilder.plain(Color(0.78, 0.74, 0.64)), _n(5), 3.0, 0.06)
			_dust(at, _n(3), 0.6, Color(0.7, 0.66, 0.58))
		_:
			_debris(at, VillageBuilder.timber(), _n(7), 3.5, 0.1)
			_dust(at, _n(3), 0.6)


## 부서짐: 시대에 맞는 재질의 파편이 흩어지고 먼지가 인다.
func broken(at: Vector3, id: StringName) -> void:
	var m: Material = VillageBuilder.timber()
	var dust := DUST
	if id in [&"rune_pillar", &"dragon_maw", &"bronze_wheel"]:
		m = VillageBuilder.stone()
		dust = Color(0.5, 0.48, 0.45)
	elif id == &"bone_fence":
		m = VillageBuilder.plain(Color(0.78, 0.74, 0.64))
		dust = Color(0.7, 0.66, 0.58)
	elif id in [&"rail_turret", &"tesla_coil", &"mine", &"laser_wall", &"cyber_blade"]:
		m = _black()
		dust = Color(0.2, 0.2, 0.22)
		_burst(at + Vector3(0, 1.0, 0), CYAN, 10, 5.0, 0.5, 0.04)
		_flash(at + Vector3(0, 1.0, 0), CYAN, 3.0, 0.25)
	elif id in [&"brazier"]:
		_burst(at + Vector3(0, 1.2, 0), FIRE, 10, 4.0, 0.6, 0.04)
	_debris(at + Vector3(0, 0.8, 0), m, _n(14), 5.0, 0.16)
	_dust(at, _n(8), 2.0, dust)
	if id in [&"rune_pillar", &"bronze_wheel"]:
		_burst(at + Vector3(0, 1.5, 0), RUNE, 8, 3.0, 0.6, 0.04)


# ================================================================ 조각 굴리기

func _process(delta: float) -> void:
	var i: int = _bits.size() - 1
	while i >= 0:
		var b: Dictionary = _bits[i]
		var n: Node3D = b.node
		b.life = float(b.life) - delta
		if b.life <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_bits.remove_at(i)
			i -= 1
			continue
		var v: Vector3 = b.vel
		v.y -= float(b.grav) * delta
		v *= 1.0 - float(b.drag) * delta
		var p: Vector3 = n.position + v * delta
		if p.y < 0.03 and float(b.grav) > 0.0:   # 땅에 닿으면 구르다 선다
			p.y = 0.03
			v = Vector3(v.x * 0.5, absf(v.y) * 0.25, v.z * 0.5)
		n.position = p
		b.vel = v
		n.rotate(b.axis, float(b.spin) * delta)
		var t: float = float(b.life) / float(b.max)
		if b.grow != 0.0:
			n.scale = Vector3.ONE * (1.0 + float(b.grow) * (1.0 - t))
		var fm := b.fade as StandardMaterial3D
		if fm:
			var c: Color = fm.albedo_color
			c.a = float(b.alpha) * minf(1.0, t * 2.0)
			fm.albedo_color = c
		i -= 1


func _add_bit(n: Node3D, vel: Vector3, life: float, grav: float, fade: StandardMaterial3D = null, grow: float = 0.0, drag: float = 0.0) -> void:
	_bits.append({"node": n, "vel": vel, "life": life, "max": life, "grav": grav, "drag": drag,
		"spin": _rng.randf_range(-12.0, 12.0) if grav > 0.0 else 0.0,
		"axis": (Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) + Vector3(0.01, 0, 0)).normalized(),
		"fade": fade, "alpha": fade.albedo_color.a if fade else 1.0, "grow": grow})


func _n(count: int) -> int:
	return maxi(1, int(count * Juice.WEB_KEEP)) if Juice.web() else count


# ================================================================ 재질

static func _add(c: Color, a: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.r, c.g, c.b, a)
	return m


static func _soft(c: Color, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.r, c.g, c.b, a)
	return m


static func _black() -> Material:
	return VillageBuilder.plain(Color(0.06, 0.065, 0.075), 0.3, 0.85)


func _mesh(m: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	add_child(mi)
	return mi


## 마지막에 alpha를 0으로 내리며 지우는 트윈.
func _fade_out(mi: Node3D, mat: StandardMaterial3D, time: float) -> Tween:
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, time)
	tw.chain().tween_callback(mi.queue_free)
	return tw


# ================================================================ 효과 조각

func _arrow(from: Vector3, to: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = from
	var wood := VillageBuilder.plain(Color(0.35, 0.25, 0.15))
	var shaft := VillageBuilder.cyl(n, 0.018, 0.018, 0.8, Vector3.ZERO, wood, 5)
	shaft.rotation.x = PI * 0.5
	var tip := VillageBuilder.cyl(n, 0.0, 0.04, 0.12, Vector3(0, 0, -0.45), VillageBuilder.plain(Color(0.2, 0.2, 0.2), 0.4, 0.8), 4)
	tip.rotation.x = -PI * 0.5
	for k in 2:
		var f := VillageBuilder.box(n, Vector3(0.002, 0.07, 0.14), Vector3(0, 0, 0.36), VillageBuilder.plain(Color(0.7, 0.68, 0.6)))
		f.rotation.z = k * PI * 0.5
	var trail := _add(Color(1.0, 0.9, 0.7), 0.6)
	VillageBuilder.box(n, Vector3(0.03, 0.03, 1.8), Vector3(0, 0, 1.1), trail)
	if from.distance_to(to) > 0.01:
		n.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	var time: float = maxf(0.05, from.distance_to(to) / ARROW_SPEED)
	var tw := n.create_tween()
	tw.tween_property(n, "position", to, time)
	tw.tween_callback(func() -> void:
		_dust(to, _n(3), 0.4)
		_burst(to, Color(1.0, 0.75, 0.4), 4, 2.5, 0.18, 0.025)
		n.queue_free())


## 번개: 꺾인 줄기 몇 가닥(굵기 r), 잠깐 깜빡이다 사라진다.
func _bolt(from: Vector3, to: Vector3, c: Color, strands: int, time: float) -> void:
	for s in strands:
		var root := Node3D.new()
		add_child(root)
		var mat := _add(c, 0.95 if s == 0 else 0.55)
		var segs: int = 7
		var prev: Vector3 = from
		var dist: float = from.distance_to(to)
		var side := (to - from).cross(Vector3.UP).normalized()
		if side.length() < 0.1:
			side = Vector3.RIGHT
		for k in range(1, segs + 1):
			var t: float = float(k) / segs
			var p: Vector3 = from.lerp(to, t)
			if k < segs:
				var j: float = dist * 0.07 * (1.0 if s == 0 else 1.6)
				p += side * _rng.randf_range(-j, j) + Vector3(0, _rng.randf_range(-j, j), 0)
			var mi := TurretArt._rod(root, prev, p, 0.035 if s == 0 else 0.018, mat, 4)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			prev = p
		if s == 0:   # 빛 번짐 겉
			var glow := _add(c, 0.18)
			var g := TurretArt._rod(root, from, to, 0.16, glow, 6)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tg := root.create_tween()
			tg.tween_property(glow, "albedo_color:a", 0.0, time)
		var tw := root.create_tween()
		tw.tween_property(mat, "albedo_color:a", 0.0, time).set_delay(time * 0.3)
		tw.tween_callback(root.queue_free)


## 레일 광선: 가늘고 흰 심과 청록 겉빛이 번쩍 나타났다가 가늘어지며 사라진다. 둘레를 자홍 나선 고리가 감고, 고리는 퍼지며 흐려진다.
func _beam(from: Vector3, to: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	var core := _add(Color(0.9, 1.0, 1.0), 1.0)
	var outer := _add(CYAN, 0.5)
	var haze := _add(CYAN, 0.14)
	var c := TurretArt._rod(root, from, to, 0.035, core, 8)
	var o := TurretArt._rod(root, from, to, 0.1, outer, 10)
	var h := TurretArt._rod(root, from, to, 0.3, haze, 10)
	for mi in [c, o, h]:
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dir: Vector3 = (to - from).normalized()
	var dist: float = from.distance_to(to)
	var rings: int = clampi(int(dist / 0.9), 2, _n(14))
	var ring_mat := _add(PINK, 0.8)
	for k in rings:   # 나선 고리: 앞으로 갈수록 작고, 조금씩 기운다
		var r := MeshInstance3D.new()
		var t := TorusMesh.new()
		var rr: float = lerpf(0.2, 0.1, float(k) / rings)
		t.inner_radius = rr
		t.outer_radius = rr + 0.018
		t.rings = 20
		t.ring_segments = 4
		r.mesh = t
		r.material_override = ring_mat if k % 2 == 0 else outer
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.position = from + dir * (0.5 + k * dist / rings)
		r.basis = TurretArt._align(dir) * Basis(Vector3.RIGHT, 0.25 * sin(k * 1.7))
		root.add_child(r)
		var tr := r.create_tween()
		tr.tween_property(r, "scale", Vector3(2.2, 1.0, 2.2), 0.3).set_ease(Tween.EASE_OUT)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(c, "scale", Vector3(0.3, 1.0, 0.3), 0.3)
	tw.tween_property(o, "scale", Vector3(0.15, 1.0, 0.15), 0.3)
	tw.tween_property(core, "albedo_color:a", 0.0, 0.32)
	tw.tween_property(outer, "albedo_color:a", 0.0, 0.3)
	tw.tween_property(haze, "albedo_color:a", 0.0, 0.2)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, 0.3)
	tw.chain().tween_callback(root.queue_free)


## 땅 위로 퍼지는 고리(r0 → r1 m): 낮은 빛 띠(낮은 카메라에서도 보이게)와 바닥 납작 고리.
func _ring(at: Vector3, r0: float, r1: float, c: Color, time: float, alpha: float = 0.7) -> void:
	_band(at, r0, r1, 0.35, c, time, alpha)
	var t := TorusMesh.new()
	t.inner_radius = 0.86
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 4
	var mat := _add(c, alpha)
	var mi := _mesh(t, mat, at)
	mi.scale = Vector3(r0, 0.15, r0)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(r1, 0.15, r1), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


## 뚜껑 없는 빛 띠(원통 옆면): 반지름 r0 → r1로 퍼지며 사라진다. at은 띠의 아래.
func _band(at: Vector3, r0: float, r1: float, height: float, c: Color, time: float, alpha: float) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = height
	cm.radial_segments = 40
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	var mat := _add(c, alpha)
	var mi := _mesh(cm, mat, at + Vector3(0, height * 0.5, 0))
	mi.scale = Vector3(r0, 1.0, r0)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(r1, 0.3, r1), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)
	return mi


## 베기 원호: 칼날 높이에서 퍼지는 얇은 빛 띠와 칼날 판(납작한 고리).
func _arc(at: Vector3, reach_m: float, c: Color, time: float) -> void:
	_band(at - Vector3(0, 0.12, 0), reach_m * 0.55, reach_m, 0.24, c, time, 0.75)
	var t := TorusMesh.new()
	t.inner_radius = 0.6
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 3
	var mat := _add(c, 0.5)
	var mi := _mesh(t, mat, at)
	mi.scale = Vector3(reach_m * 0.7, 0.05, reach_m * 0.7)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(reach_m, 0.03, reach_m), time).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


## 납작한 빛 고리(안쪽 비율 inner): 반지름 r0 → r1로 퍼지며 사라진다. 위에서 보는 카메라용.
func _flat_ring(at: Vector3, r0: float, r1: float, inner: float, c: Color, time: float, alpha: float) -> void:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 3
	var mat := _add(c, alpha)
	var mi := _mesh(t, mat, at)
	mi.scale = Vector3(r0, 0.02, r0)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(r1, 0.02, r1), time).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


## 부푸는 빛 공.
func _ball(at: Vector3, r0: float, r1: float, c: Color, time: float) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 16
	s.rings = 8
	var mat := _add(c, 0.85)
	var mi := _mesh(s, mat, at)
	mi.scale = Vector3.ONE * r0
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * r1, time).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, time)
	tw.chain().tween_callback(mi.queue_free)


## 불티·불꽃 알갱이: 빛나는 작은 상자가 튄다(중력 약하게).
func _burst(at: Vector3, c: Color, count: int, speed: float, life: float, size: float, spread: float = 0.0) -> void:
	for k in _n(count):
		var mat := _add(c, 1.0)
		var mi := _mesh(_box_mesh(size), mat, at + Vector3(_rng.randf_range(-spread, spread), 0, _rng.randf_range(-spread, spread)))
		var d := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.2, 1.0), _rng.randf_range(-1, 1)).normalized()
		_add_bit(mi, d * speed * _rng.randf_range(0.5, 1.0), life * _rng.randf_range(0.7, 1.2), 4.0, mat, 0.0, 2.0)


## 단단한 파편: 받은 재질의 상자 조각이 무겁게 튀어 굴러 선다.
func _debris(at: Vector3, m: Material, count: int, speed: float, size: float) -> void:
	for k in count:
		var sz := Vector3(_rng.randf_range(0.6, 1.6), _rng.randf_range(0.4, 1.2), _rng.randf_range(0.6, 1.8)) * size
		var bm := BoxMesh.new()
		bm.size = sz
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = m
		mi.position = at + Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.2, 0.4), _rng.randf_range(-0.3, 0.3))
		add_child(mi)
		var d := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.4, 1.4), _rng.randf_range(-1, 1)).normalized()
		_add_bit(mi, d * speed * _rng.randf_range(0.4, 1.0), _rng.randf_range(1.0, 1.6), GRAVITY)


## 먼지: 흐린 공이 퍼지며 오른다.
func _dust(at: Vector3, count: int, size: float, c: Color = DUST) -> void:
	for k in count:
		var mat := _soft(c, 0.26)
		var s := SphereMesh.new()
		s.radius = size * _rng.randf_range(0.25, 0.45)
		s.height = s.radius * 2.0
		s.radial_segments = 8
		s.rings = 4
		var mi := _mesh(s, mat, at + Vector3(_rng.randf_range(-0.4, 0.4), 0.2, _rng.randf_range(-0.4, 0.4)) * size)
		var d := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.2, 0.7), _rng.randf_range(-1, 1)).normalized()
		_add_bit(mi, d * _rng.randf_range(0.5, 1.6), _rng.randf_range(0.6, 1.0), 0.0, mat, 1.2, 2.5)


## 불길: 둘레 곳곳에서 솟아 오르다 사라지는 빛 원뿔.
func _flames(at: Vector3, reach_m: float, count: int, height: float) -> void:
	for k in count:
		var a: float = _rng.randf() * TAU
		var r: float = sqrt(_rng.randf()) * reach_m
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = _rng.randf_range(0.15, 0.3)
		cm.height = height * _rng.randf_range(0.6, 1.1)
		cm.radial_segments = 6
		cm.rings = 1
		var c: Color = FIRE.lerp(FIRE_HOT, _rng.randf() * 0.6)
		var mat := _add(c, 0.85)
		var mi := _mesh(cm, mat, at + Vector3(cos(a) * r, cm.height * 0.5, sin(a) * r))
		mi.scale = Vector3(1, 0.1, 1)
		var tw := mi.create_tween()
		var life: float = _rng.randf_range(0.3, 0.55)
		tw.tween_property(mi, "scale", Vector3(1, 1, 1), life * 0.3).set_delay(_rng.randf() * 0.12)
		tw.parallel().tween_property(mi, "position:y", mi.position.y + 0.4, life)
		tw.tween_property(mat, "albedo_color:a", 0.0, life * 0.7)
		tw.tween_callback(mi.queue_free)
	_burst(at + Vector3(0, 0.3, 0), FIRE_HOT, count / 2, 3.0, 0.6, 0.04, reach_m * 0.7)


## 점광원 번쩍(웹판은 없음).
func _flash(at: Vector3, c: Color, energy: float, time: float) -> void:
	if Juice.web():
		return
	var o := OmniLight3D.new()
	o.light_color = c
	o.light_energy = energy
	o.omni_range = 5.0
	o.shadow_enabled = false
	o.position = at
	add_child(o)
	var tw := o.create_tween()
	tw.tween_property(o, "light_energy", 0.0, time)
	tw.tween_callback(o.queue_free)


static var _boxes: Dictionary = {}


static func _box_mesh(size: float) -> BoxMesh:
	if not _boxes.has(size):
		var b := BoxMesh.new()
		b.size = Vector3.ONE * size
		_boxes[size] = b
	return _boxes[size]
