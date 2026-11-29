class_name PropKick
extends Node3D
## 들판·무덤·미래·과거·언덕(마을 빼고)의 작은 꾸밈 물건(통·상자·항아리·돌·뼈·잔해 …)이 베기 근처에서 화면에서만 튀거나 넘어진다(docs/hit_juice.md).
## 규칙·막힘 표와 무관하다. 막힘 표에 든 물건은 "kickable" 모임에 넣지 않는다(넣은 것만 움직인다).
## 장면: var pk := PropKick.new(); add_child(pk); pk.setup(rules)  (물건을 다 지은 뒤에)
## 물건 만들기: PropKick.make(parent, &"barrel"|&"crate"|&"jar", 자리, yaw) 또는 아무 Node3D에 PropKick.tag(n, 무게).

const GROUP: StringName = &"kickable"

var _items: Array[Dictionary] = []
var _moving: int = 0


## 물건 하나를 튀길 수 있게 표시한다. mass가 클수록 덜 튄다(1 = 통).
static func tag(n: Node3D, mass: float = 1.0) -> void:
	n.add_to_group(GROUP)
	n.set_meta("kick_mass", mass)


## 통·상자·항아리를 짓는다. Blender 모델(barrel, crate)이 있으면 그것, 없으면 기본 도형.
static func make(parent: Node3D, kind: StringName, at: Vector3, yaw: float) -> Node3D:
	var n: Node3D
	if kind != &"jar" and VillageModels.available(String(kind)):
		n = VillageModels.make(String(kind))
	else:
		n = Node3D.new()
		var mi := MeshInstance3D.new()
		var m := StandardMaterial3D.new()
		m.roughness = 0.9
		if kind == &"crate":
			var b := BoxMesh.new()
			b.size = Vector3(0.7, 0.6, 0.7)
			mi.mesh = b
			mi.position.y = 0.3
			m.albedo_color = Color(0.3, 0.22, 0.14)
		elif kind == &"barrel":
			var c := CylinderMesh.new()
			c.top_radius = 0.32
			c.bottom_radius = 0.3
			c.height = 0.9
			c.radial_segments = 10
			mi.mesh = c
			mi.position.y = 0.45
			m.albedo_color = Color(0.28, 0.2, 0.12)
		else:   # 항아리: 배가 불룩한 몸통 + 좁은 목 + 입술(공처럼 보이지 않게)
			var body := CylinderMesh.new()
			body.top_radius = 0.17
			body.bottom_radius = 0.15
			body.height = 0.32
			body.radial_segments = 12
			mi.mesh = body
			mi.position.y = 0.2
			m.albedo_color = Color(0.3, 0.19, 0.12)
			var belly := SphereMesh.new()
			belly.radius = 0.23
			belly.height = 0.36
			belly.radial_segments = 12
			belly.rings = 6
			var bm := MeshInstance3D.new()
			bm.mesh = belly
			bm.position.y = 0.24
			bm.material_override = m
			n.add_child(bm)
			var neck := CylinderMesh.new()
			neck.top_radius = 0.11
			neck.bottom_radius = 0.08
			neck.height = 0.14
			neck.radial_segments = 10
			var nm := MeshInstance3D.new()
			nm.mesh = neck
			nm.position.y = 0.47
			nm.material_override = m
			n.add_child(nm)
		mi.material_override = m
		n.add_child(mi)
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	tag(n, {&"barrel": 1.3, &"crate": 1.1, &"jar": 0.7}.get(kind, 1.0))
	n.set_meta("kick_made", true)
	if kind != &"crate":
		n.set_meta("kick_round", true)
	return n


## 땅 높이를 알려 주는 함수(x, z) -> float. 있으면 튄 물건이 비탈에서도 제 높이 차이로 내려앉는다.
var height_of: Callable = Callable()
var _rules: Rules = null
var _grid: Dictionary = {}   # Vector2i(8m 칸) -> Array[int] (_items 번호): 근처 것만 검사하려는 공간 해시

const CELL_M: float = 8.0


## auto: true면 (마을 말고) 장면 전체의 작은 꾸밈 물건을 자동으로 모아 "kickable"에 넣는다(한 프레임 뒤에 한 번 훑는다).
func setup(rules: Rules, auto: bool = true) -> void:
	_rules = rules
	rules.move_started.connect(_on_started)
	rules.move_area.connect(_on_move)
	set_process(false)
	_collect.call_deferred(auto)


func _collect(auto: bool) -> void:
	if not is_inside_tree():
		return
	if auto:
		_scan(get_parent())
	for n in get_tree().get_nodes_in_group(GROUP):
		if n is Node3D and not (n as Node3D).has_meta("kick_seen"):
			(n as Node3D).set_meta("kick_seen", true)
			var gp: Vector3 = (n as Node3D).global_position
			_items.append({"n": n, "home": gp, "rot0": (n as Node3D).rotation, "vel": Vector3.ZERO, "spin": Vector3.ZERO, "t": -1.0})
			var key := Vector2i(floori(gp.x / CELL_M), floori(gp.z / CELL_M))
			if not _grid.has(key):
				_grid[key] = []
			(_grid[key] as Array).append(_items.size() - 1)


## 훑기: 스크립트가 없는 노드만 내려가고, 하위 전체가 작으면(발자국 ≤ SCAN_XZ, 높이 SCAN_Y_MIN~SCAN_Y_MAX, 메시 ≤ SCAN_PARTS) 한 물건으로 본다.
## 불·빛·입자·뼈대·여러개메시(풀)·카메라·영역이 든 것, 이미 모임에 든 것, 막힘 표 위의 것은 뺀다. 큰 구조물·벽·나무·건물은 크기에서 걸러진다.
func _scan(n: Node) -> void:
	for c in n.get_children():
		if c == self or not (c is Node3D) or not (c as Node3D).visible:
			continue
		if c.get_script() != null or c.is_in_group(GROUP) or _skip_name(String(c.name)) or _fixture(c):
			continue
		var acc: Array = [AABB(), 0]   # [합친 상자, 메시 수]
		var ok: bool = _measure(c, acc)
		var box: AABB = acc[0]
		if ok and int(acc[1]) > 0 and box.size.y >= Juice.SCAN_Y_MIN and box.size.y <= Juice.SCAN_Y_MAX \
				and maxf(box.size.x, box.size.z) <= Juice.SCAN_XZ and maxf(box.size.x, box.size.z) >= 0.12 \
				and minf(box.size.y, minf(box.size.x, box.size.z)) >= Juice.SCAN_THIN:   # 얇은 판·널빤지는 안 모은다
			var at: Vector3 = (c as Node3D).global_position
			if _on_blocker(at):
				continue
			tag(c as Node3D, clampf(0.6 + box.size.x * box.size.y * box.size.z * 1.2, 0.7, 3.0))
		elif not ok or int(acc[1]) > 0:
			_scan(c)   # 크거나 안 맞는다: 안으로 내려가 더 작은 것을 찾는다


## 불빛·입자가 바로 달린 작은 꾸밈(횃불·등불·화로)은 통째로 붙박이다. 안으로 내려가 기둥만 떼어 튀기지 않는다(2026-11-29).
## 큰 묶음(장면 뿌리 등)은 아래 메시가 크니 붙박이로 보지 않고 그대로 내려간다.
static func _fixture(n: Node) -> bool:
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
		if k > Juice.SCAN_PARTS:
			return false
	return k > 0 and maxf(box.size.x, box.size.z) <= FIXTURE_XZ and box.size.y <= FIXTURE_Y


const FIXTURE_XZ: float = 3.0
const FIXTURE_Y: float = 6.0


static func _skip_name(nm: String) -> bool:
	var l: String = nm.to_lower()
	if l.begins_with("mat_"):
		return true   # 들판 재료 줍는 자리(E로 줍는다, 상호작용 물건)
	for w in ["chest", "cache", "glint", "altar", "portal", "rift", "terminal", "vault", "gate", "door", "ship", "beacon", "npc", "fixer", "sign", "ground", "terrain", "water", "sky", "grass", "wall", "pillar", "tree", "trunk"]:
		if l.contains(w):
			return true
	return false


func _on_blocker(at: Vector3) -> bool:
	if _rules == null or _rules.nav == null:
		return false
	return not _rules.nav.free_at(Grid.world_to_cells(at), 0)


## 하위 전체의 상자를 합친다. 크기·수가 넘거나 안 되는 노드가 있으면 false(일찍 그만둔다).
func _measure(n: Node, acc: Array) -> bool:
	if n.get_script() != null:
		return false   # 스크립트가 있는 부품은 움직임·상호작용이 있는 것
	if n is Light3D or n is GPUParticles3D or n is CPUParticles3D or n is Skeleton3D or n is MultiMeshInstance3D or n is Camera3D or n is Area3D or n is CollisionObject3D or n is AnimationPlayer or n is Decal:
		return false
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		var box: AABB = mi.global_transform * mi.get_aabb()
		acc[0] = box if int(acc[1]) == 0 else (acc[0] as AABB).merge(box)
		acc[1] = int(acc[1]) + 1
		var sz: Vector3 = (acc[0] as AABB).size
		if int(acc[1]) > Juice.SCAN_PARTS or maxf(sz.x, sz.z) > Juice.SCAN_XZ or sz.y > Juice.SCAN_Y_MAX:
			return false
	for c in n.get_children():
		if c is Node3D and not _measure(c, acc):
			return false
	return true


## 휘두르기 시작: 칼이 지나가는 순간(늦게 터지면 그 delay, 아니면 동작 시간의 KICK_DELAY_FRAC)까지 기다렸다가 튄다.
## 시작하자마자 튀면 칼보다 물건이 먼저 움직여 어색했다(2026-11-29).
var _pending: Array = []   # [[남은 초, info], ...]


func _on_started(move: StringName, info: Dictionary) -> void:
	var wait: float = float(info.get("delay", 0.0))
	if wait <= 0.0:
		wait = minf(Juice.KICK_DELAY_MAX, float(info.get("time", 0.25)) * Juice.KICK_DELAY_FRAC)
	_pending.append([wait, info])
	set_process(true)


func _on_move(_move: StringName, info: Dictionary) -> void:
	var cell: Vector2 = info.get("at", Vector2.INF)
	if cell == Vector2.INF or _items.is_empty():
		return
	var at: Vector3 = Grid.cells_to_world(cell)
	var reach: float = Grid.cells_to_meters(float(info.get("reach", info.get("radius", 3.0)))) + Juice.KICK_REACH_PAD
	var x0: int = floori((at.x - reach) / CELL_M)
	var x1: int = floori((at.x + reach) / CELL_M)
	var z0: int = floori((at.z - reach) / CELL_M)
	var z1: int = floori((at.z + reach) / CELL_M)
	for gx in range(x0, x1 + 1):
		for gz in range(z0, z1 + 1):
			var lst: Array = _grid.get(Vector2i(gx, gz), [])
			for idx in lst:
				_try_kick(_items[idx], at, reach)


func _try_kick(it: Dictionary, at: Vector3, reach: float) -> void:
	if float(it.t) >= 0.0 or it.has("done") or _moving >= Juice.KICK_MAX_MOVING:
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
	var rng_k: float = (hash(n.get_instance_id()) % 100) / 100.0   # 꾸밈용, 규칙 랜덤 아님
	it.vel = dir * Juice.KICK_SPEED / mass * (0.75 + 0.5 * rng_k) + Vector3(0, Juice.KICK_UP / mass, 0)
	# 나아가는 쪽으로 앞구르기(옆으로 도는 축), 조금 비틀림. 무거울수록 덜 돈다
	it.spin = Vector3(-dir.z, 0.0, dir.x) * -Juice.KICK_SPIN * (0.8 + 0.4 * rng_k) / mass + Vector3(0, (rng_k - 0.5) * 2.0, 0)
	it.bounces = 0
	it.ground = false
	it.t = 0.0
	_moving += 1
	set_process(true)


func _process(delta: float) -> void:
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i][0] = float(_pending[i][0]) - delta
		if float(_pending[i][0]) <= 0.0:
			var info: Dictionary = _pending[i][1]
			_pending.remove_at(i)
			_on_move(&"", info)
	for it in _items:
		if float(it.t) < 0.0 or it.has("done"):
			continue
		var n: Node3D = it.n
		if not is_instance_valid(n):
			it.done = true
			_moving -= 1
			continue
		it.t += delta
		_step_item(it, n, delta)
	if _moving <= 0 and _pending.is_empty():
		_moving = 0
		set_process(false)


## 날기 → 한두 번 튕김 → 땅에서 미끄러지며(둥근 것은 구르며) 멈춤 → 쉬는 자세. 벽·막힘(규칙의 막힘 표)은 뚫지 않고 튕겨 나온다.
func _step_item(it: Dictionary, n: Node3D, delta: float) -> void:
	var v: Vector3 = it.vel
	var p: Vector3 = n.global_position
	var home: Vector3 = it.home
	if not bool(it.ground):
		v.y -= Juice.KICK_GRAVITY * delta
	# 옆으로 움직이되 막힘에 들어가면 그 축으로 되튄다
	var np: Vector3 = p + Vector3(v.x, 0.0, v.z) * delta
	if _blocked(np):
		if not _blocked(Vector3(np.x, p.y, p.z)):
			v.z = -v.z * Juice.KICK_WALL
			np = Vector3(np.x, p.y, p.z)
		elif not _blocked(Vector3(p.x, p.y, np.z)):
			v.x = -v.x * Juice.KICK_WALL
			np = Vector3(p.x, p.y, np.z)
		else:
			v.x = -v.x * Juice.KICK_WALL
			v.z = -v.z * Juice.KICK_WALL
			np = p
	var gy: float = home.y
	if height_of.is_valid():
		gy = home.y + float(height_of.call(np.x, np.z)) - float(height_of.call(home.x, home.z))
	np.y = p.y + v.y * delta
	var spin: Vector3 = it.spin
	if not bool(it.ground):
		if np.y <= gy and float(it.t) > 0.03:
			np.y = gy
			if -v.y > Juice.KICK_BOUNCE_MIN and int(it.bounces) < 2:
				v.y = -v.y * Juice.KICK_BOUNCE
				v.x *= 0.6
				v.z *= 0.6
				spin *= 0.55
				it.bounces = int(it.bounces) + 1
			else:
				v.y = 0.0
				it.ground = true
	else:
		np.y = gy
		var k: float = exp(-Juice.KICK_FRICTION * delta)
		v.x *= k
		v.z *= k
		spin *= exp(-Juice.KICK_SPIN_DAMP * delta)
		var hs: float = Vector2(v.x, v.z).length()
		if hs < 0.12 or float(it.t) > Juice.KICK_LIFE:
			n.global_position = np
			_settle(it, n)
			return
	n.global_position = np
	n.rotation += spin * delta
	it.vel = v
	it.spin = spin
	if float(it.t) > Juice.KICK_LIFE + 0.5:
		_settle(it, n)


func _blocked(w: Vector3) -> bool:
	if _rules == null or _rules.nav == null:
		return false
	return not _rules.nav.free_at(Grid.world_to_cells(w), 0)


## 쉬는 자세: 통·항아리는 옆으로 눕거나 바로 서고, 나머지는 원래 기울기로(세워진 판이 되지 않게). 짧게 돌려 놓는다.
func _settle(it: Dictionary, n: Node3D) -> void:
	var r0: Vector3 = it.get("rot0", Vector3.ZERO)
	var rest := Vector3(r0.x, n.rotation.y, r0.z)
	if bool(n.get_meta("kick_round", false)):
		var lie: bool = absf(wrapf(n.rotation.x, -PI, PI)) > PI / 4.0 or absf(wrapf(n.rotation.z, -PI, PI)) > PI / 4.0
		rest = Vector3(0.0, n.rotation.y, PI / 2.0 if lie else 0.0)
	# 가장 가까운 같은 각으로(한 바퀴 돌아가지 않게)
	rest.x = n.rotation.x + wrapf(rest.x - n.rotation.x, -PI, PI)
	rest.z = n.rotation.z + wrapf(rest.z - n.rotation.z, -PI, PI)
	var tw := n.create_tween()
	tw.tween_property(n, "rotation", rest, Juice.KICK_SETTLE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	it.done = true
	_moving -= 1
