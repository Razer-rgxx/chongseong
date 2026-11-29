class_name TplPropKick
extends Node3D
## 꾸밈 물건 튀기기: 베기 근처의 통·상자·항아리·작은 돌이 화면에서만 튀어 날아가 한두 번 튕기고, 미끄러지거나 구르다 선다.
## 물리 엔진을 쓰지 않는다(가볍고, 게임 규칙과 무관). 벽은 blocked(위치) 콜백으로 알려 주면 뚫지 않고 되튄다.
##
## 쓰는 법:
##   var pk := TplPropKick.new(); add_child(pk)
##   pk.height_of = func(x, z): return terrain_height(x, z)      # 없으면 평지
##   pk.blocked = func(p: Vector3): return not nav.is_walkable(p) # 없으면 벽 없음
##   pk.setup(true)                                               # true: 장면의 작은 꾸밈을 자동으로 모은다
##   휘두를 때:  pk.kick(swing_center, reach_m, 0.1)              # 0.1초 뒤(칼이 지나갈 때) 튄다
## 물건을 직접 넣으려면 TplPropKick.tag(node, 무게) 또는 TplPropKick.make(parent, &"barrel", 자리, yaw).

const GROUP: StringName = &"kickable"
const CELL_M: float = 8.0

@export var speed: float = 3.4          ## 튀는 세기(m/초, 무게로 나눈다)
@export var up: float = 2.2             ## 위로 튀는 세기
@export var spin: float = 7.0           ## 앞구르기 빠르기
@export var gravity: float = 18.0       ## 무겁게(둥실 뜨지 않게)
@export var bounce: float = 0.32
@export var bounce_min: float = 1.6     ## 이보다 느리게 닿으면 안 튕긴다
@export var wall: float = 0.3           ## 벽에서 되튀는 몫
@export var friction: float = 5.0
@export var spin_damp: float = 6.0
@export var life: float = 1.6
@export var settle: float = 0.25        ## 쉬는 자세로 돌아가는 초
@export var max_moving: int = 14
@export var reach_pad: float = 1.0
## 자동 모으기 크기(m): 발자국 최대, 높이 범위, 가장 얇은 쪽 최소(판·널빤지는 안 모은다), 한 물건의 메시 수 한도.
@export var scan_xz: float = 1.0
@export var scan_y_min: float = 0.12
@export var scan_y_max: float = 1.6
@export var scan_thin: float = 0.1
@export var scan_parts: int = 14
## 이름에 이 낱말이 들면 모으지 않는다(상호작용 물건·큰 구조물).
@export var skip_words: PackedStringArray = ["chest", "door", "gate", "portal", "npc", "sign", "ground", "terrain", "water", "sky", "grass", "wall", "pillar", "tree", "trunk", "pickup"]

var height_of: Callable = Callable()   ## (x, z) -> float
var blocked: Callable = Callable()     ## (Vector3) -> bool

var _items: Array[Dictionary] = []
var _grid: Dictionary = {}
var _moving: int = 0
var _pending: Array = []


static func tag(n: Node3D, mass: float = 1.0, round_shape: bool = false) -> void:
	n.add_to_group(GROUP)
	n.set_meta("kick_mass", mass)
	if round_shape:
		n.set_meta("kick_round", true)


## 통·상자·항아리를 기본 도형으로 짓는다(모델이 있으면 그것을 tag()하면 된다).
static func make(parent: Node3D, kind: StringName, at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	var m := StandardMaterial3D.new()
	m.roughness = 0.9
	m.albedo_color = Color(0.3, 0.21, 0.13)
	var add := func(mesh: Mesh, y: float) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position.y = y
		mi.material_override = m
		n.add_child(mi)
	match kind:
		&"crate":
			var b := BoxMesh.new()
			b.size = Vector3(0.7, 0.6, 0.7)
			add.call(b, 0.3)
		&"barrel":
			var c := CylinderMesh.new()
			c.top_radius = 0.32
			c.bottom_radius = 0.3
			c.height = 0.9
			add.call(c, 0.45)
		_:
			var body := SphereMesh.new()
			body.radius = 0.23
			body.height = 0.4
			add.call(body, 0.22)
			var neck := CylinderMesh.new()
			neck.top_radius = 0.11
			neck.bottom_radius = 0.08
			neck.height = 0.14
			add.call(neck, 0.46)
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	tag(n, {&"barrel": 1.3, &"crate": 1.1}.get(kind, 0.7), kind != &"crate")
	return n


func setup(auto: bool = true) -> void:
	set_process(false)
	_collect.call_deferred(auto)


## at 둘레 reach(m) 안의 물건을 delay초 뒤에 튀긴다(바깥쪽으로).
func kick(at: Vector3, reach: float, delay: float = 0.0) -> void:
	_pending.append([delay, at, reach + reach_pad])
	set_process(true)


func _collect(auto: bool) -> void:
	if not is_inside_tree():
		return
	if auto:
		_scan(get_parent())
	for n in get_tree().get_nodes_in_group(GROUP):
		if n is Node3D and not (n as Node3D).has_meta("kick_seen"):
			var n3 := n as Node3D
			n3.set_meta("kick_seen", true)
			var gp: Vector3 = n3.global_position
			_items.append({"n": n3, "home": gp, "rot0": n3.rotation, "vel": Vector3.ZERO, "spin": Vector3.ZERO, "t": -1.0})
			var key := Vector2i(floori(gp.x / CELL_M), floori(gp.z / CELL_M))
			if not _grid.has(key):
				_grid[key] = []
			(_grid[key] as Array).append(_items.size() - 1)


func _scan(n: Node) -> void:
	for c in n.get_children():
		if c == self or not (c is Node3D) or not (c as Node3D).visible:
			continue
		if c.get_script() != null or c.is_in_group(GROUP) or _skip_name(String(c.name)) or _fixture(c):
			continue
		var acc: Array = [AABB(), 0]
		var ok: bool = _measure(c, acc)
		var box: AABB = acc[0]
		var foot: float = maxf(box.size.x, box.size.z)
		if ok and int(acc[1]) > 0 and box.size.y >= scan_y_min and box.size.y <= scan_y_max and foot <= scan_xz and foot >= 0.12 \
				and minf(box.size.y, minf(box.size.x, box.size.z)) >= scan_thin:
			var at: Vector3 = (c as Node3D).global_position
			if blocked.is_valid() and bool(blocked.call(at)):
				continue   # 막힘 위의 것은 길을 막는 물건이다
			tag(c as Node3D, clampf(0.6 + box.size.x * box.size.y * box.size.z * 1.2, 0.7, 3.0))
		elif not ok or int(acc[1]) > 0:
			_scan(c)


func _skip_name(nm: String) -> bool:
	var l: String = nm.to_lower()
	for w in skip_words:
		if l.contains(w):
			return true
	return false


## 불빛·입자가 바로 달린 작은 꾸밈(횃불·등불)은 통째로 붙박이다(기둥만 떼어 튀기지 않는다).
func _fixture(n: Node) -> bool:
	var lit: bool = false
	for c in n.get_children():
		if c is Light3D or c is GPUParticles3D or c is CPUParticles3D:
			lit = true
			break
	if not lit:
		return false
	var box := AABB()
	var k: int = 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if k == 0 else box.merge(b)
		k += 1
		if k > scan_parts:
			return false
	return k > 0 and maxf(box.size.x, box.size.z) <= 3.0 and box.size.y <= 6.0


func _measure(n: Node, acc: Array) -> bool:
	if n.get_script() != null:
		return false
	if n is Light3D or n is GPUParticles3D or n is CPUParticles3D or n is Skeleton3D or n is MultiMeshInstance3D or n is Camera3D or n is Area3D or n is CollisionObject3D or n is AnimationPlayer or n is Decal:
		return false
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		var box: AABB = mi.global_transform * mi.get_aabb()
		acc[0] = box if int(acc[1]) == 0 else (acc[0] as AABB).merge(box)
		acc[1] = int(acc[1]) + 1
		var sz: Vector3 = (acc[0] as AABB).size
		if int(acc[1]) > scan_parts or maxf(sz.x, sz.z) > scan_xz or sz.y > scan_y_max:
			return false
	for c in n.get_children():
		if c is Node3D and not _measure(c, acc):
			return false
	return true


func _do_kick(at: Vector3, reach: float) -> void:
	var x0: int = floori((at.x - reach) / CELL_M)
	var x1: int = floori((at.x + reach) / CELL_M)
	var z0: int = floori((at.z - reach) / CELL_M)
	var z1: int = floori((at.z + reach) / CELL_M)
	for gx in range(x0, x1 + 1):
		for gz in range(z0, z1 + 1):
			for idx in _grid.get(Vector2i(gx, gz), []):
				_try(_items[idx], at, reach)


func _try(it: Dictionary, at: Vector3, reach: float) -> void:
	if float(it.t) >= 0.0 or it.has("done") or _moving >= max_moving:
		return
	var n: Node3D = it.n
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	var d: Vector3 = n.global_position - at
	d.y = 0.0
	if d.length() > reach:
		return
	var dir: Vector3 = d.normalized() if d.length() > 0.05 else Vector3(0, 0, -1)
	var mass: float = float(n.get_meta("kick_mass", 1.0))
	var r: float = float(hash(n.get_instance_id()) % 100) / 100.0
	it.vel = dir * speed / mass * (0.75 + 0.5 * r) + Vector3(0, up / mass, 0)
	it.spin = Vector3(-dir.z, 0.0, dir.x) * -spin * (0.8 + 0.4 * r) / mass + Vector3(0, (r - 0.5) * 2.0, 0)
	it.bounces = 0
	it.ground = false
	it.t = 0.0
	_moving += 1


func _process(delta: float) -> void:
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i][0] = float(_pending[i][0]) - delta
		if float(_pending[i][0]) <= 0.0:
			var p: Array = _pending[i]
			_pending.remove_at(i)
			_do_kick(p[1], p[2])
	for it in _items:
		if float(it.t) < 0.0 or it.has("done"):
			continue
		var n: Node3D = it.n
		if not is_instance_valid(n):
			it.done = true
			_moving -= 1
			continue
		it.t += delta
		_step(it, n, delta)
	if _moving <= 0 and _pending.is_empty():
		_moving = 0
		set_process(false)


func _hit_wall(p: Vector3) -> bool:
	return blocked.is_valid() and bool(blocked.call(p))


func _step(it: Dictionary, n: Node3D, delta: float) -> void:
	var v: Vector3 = it.vel
	var p: Vector3 = n.global_position
	var home: Vector3 = it.home
	if not bool(it.ground):
		v.y -= gravity * delta
	var np: Vector3 = p + Vector3(v.x, 0.0, v.z) * delta
	if _hit_wall(np):
		if not _hit_wall(Vector3(np.x, p.y, p.z)):
			v.z = -v.z * wall
			np = Vector3(np.x, p.y, p.z)
		elif not _hit_wall(Vector3(p.x, p.y, np.z)):
			v.x = -v.x * wall
			np = Vector3(p.x, p.y, np.z)
		else:
			v.x = -v.x * wall
			v.z = -v.z * wall
			np = p
	var gy: float = home.y
	if height_of.is_valid():
		gy = home.y + float(height_of.call(np.x, np.z)) - float(height_of.call(home.x, home.z))
	np.y = p.y + v.y * delta
	var sp: Vector3 = it.spin
	if not bool(it.ground):
		if np.y <= gy and float(it.t) > 0.03:
			np.y = gy
			if -v.y > bounce_min and int(it.bounces) < 2:
				v.y = -v.y * bounce
				v.x *= 0.6
				v.z *= 0.6
				sp *= 0.55
				it.bounces = int(it.bounces) + 1
			else:
				v.y = 0.0
				it.ground = true
	else:
		np.y = gy
		var k: float = exp(-friction * delta)
		v.x *= k
		v.z *= k
		sp *= exp(-spin_damp * delta)
		if Vector2(v.x, v.z).length() < 0.12 or float(it.t) > life:
			n.global_position = np
			_settle(it, n)
			return
	n.global_position = np
	n.rotation += sp * delta
	it.vel = v
	it.spin = sp
	if float(it.t) > life + 0.5:
		_settle(it, n)


func _settle(it: Dictionary, n: Node3D) -> void:
	var r0: Vector3 = it.get("rot0", Vector3.ZERO)
	var rest := Vector3(r0.x, n.rotation.y, r0.z)
	if bool(n.get_meta("kick_round", false)):   # 둥근 것은 옆으로 눕거나 바로 선다
		var lie: bool = absf(wrapf(n.rotation.x, -PI, PI)) > PI / 4.0 or absf(wrapf(n.rotation.z, -PI, PI)) > PI / 4.0
		rest = Vector3(0.0, n.rotation.y, PI / 2.0 if lie else 0.0)
	rest.x = n.rotation.x + wrapf(rest.x - n.rotation.x, -PI, PI)
	rest.z = n.rotation.z + wrapf(rest.z - n.rotation.z, -PI, PI)
	n.create_tween().tween_property(n, "rotation", rest, settle).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	it.done = true
	_moving -= 1
