class_name Turrets
extends RefCounted
## 터렛 규칙(docs/village_raid.md). Rules 바깥의 RefCounted로, 장면이 rules.step() 다음에 step(dt)를 부른다.
## defend: 내 마을 습격 때 내 터렛이 적을 때린다(`Rules.hurt`). raid: 남의 마을에서 가시 함정이 영주를 찌른다
## (쇠뇌탑·화로·목책·창고는 남의 마을에서 움직이지 않는 적으로 세운다, RaidRun).
## 하는 일은 TurretData.act: shoot(가장 가까운 하나, 밀기)·aura(둘레 모두 태움)·trap(밟은 것 찌름)·wall(막힘)·blade(둘레 모두 베고 바깥으로 밂).
## 랜덤을 쓰지 않는다: 가장 가까운 적, 거리가 같으면 id가 작은 쪽.

const DEFEND: StringName = &"defend"
const RAID: StringName = &"raid"

signal fired(t: Dictionary, target: Enemy)   ## 쇠뇌탑이 쐈다(화면: 화살)
signal burned(t: Dictionary)                 ## 화로가 둘레를 태웠다
signal stabbed(t: Dictionary)                ## 함정이 찔렀다(raid면 드러난다)
signal bladed(t: Dictionary)                 ## 칼 터렛이 둘레를 벴다(화면: 칼날 돌기)

const SHOOT: StringName = &"shoot"
const AURA: StringName = &"aura"
const TRAP: StringName = &"trap"
const WALL: StringName = &"wall"
const BLADE: StringName = &"blade"

var rules: Rules
var defs: Dictionary = {}       ## id → TurretData
var mode: StringName = DEFEND
var list: Array[Dictionary] = []   ## {slot, kind, pos, cd, shown}


## placed: 자리(int 또는 글) → 터렛 id. 자리가 없거나 표에 없는 터렛은 건너뛴다.
func _init(p_rules: Rules, p_defs: Dictionary, placed: Dictionary, p_mode: StringName = DEFEND) -> void:
	rules = p_rules
	defs = p_defs
	mode = p_mode
	var slots: Array = placed.keys()
	slots.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for k in slots:
		var i: int = int(k)
		var kind := StringName(str(placed[k]))
		if not RaidLayout.slot_ok(i) or not defs.has(kind):
			continue
		list.append({"slot": i, "kind": kind, "pos": RaidLayout.SLOTS[i], "cd": 0.0, "shown": not (defs[kind] as TurretData).hidden})


func _def(t: Dictionary) -> TurretData:
	return defs[t.kind]


func step(dt: float) -> void:
	for t in list:
		t.cd = maxf(0.0, float(t.cd) - dt)
		if float(t.cd) > 0.0:
			continue
		var D: TurretData = _def(t)
		var act: StringName = act_of(D)
		if act == WALL or D.damage <= 0.0:
			continue
		if mode == RAID:
			if act == TRAP and (t.pos as Vector2).distance_to(rules.lord.pos) <= D.reach:
				rules._hurt_lord(D.damage)
				t.shown = true
				t.cd = D.interval
				stabbed.emit(t)
			continue
		if act == SHOOT:
			var target: Enemy = _nearest(t.pos, D.reach)
			if target != null:
				var dir: Vector2 = (target.pos - (t.pos as Vector2)).normalized()
				rules.hurt(target, D.damage, dir * D.knock, false, false, t.pos)
				t.cd = D.interval
				fired.emit(t, target)
			continue
		# aura·trap·blade: 둘레의 적 모두
		var any: bool = false
		for e in _foes():
			var off: Vector2 = e.pos - (t.pos as Vector2)
			if off.length() > D.reach:
				continue
			var kick: Vector2 = Vector2.ZERO
			if act == BLADE and D.knock > 0.0:
				kick = (off.normalized() if off.length() > 0.001 else Vector2.RIGHT) * D.knock
			rules.hurt(e, D.damage, kick, false, act == AURA, t.pos)
			any = true
		if any:
			t.cd = D.interval
			if act == AURA:
				burned.emit(t)
			elif act == BLADE:
				bladed.emit(t)
			else:
				t.shown = true
				stabbed.emit(t)


## 하는 일. act가 비어 있으면 옛 깃발(blocks·burn·hidden)에서 읽는다.
static func act_of(D: TurretData) -> StringName:
	if D.blocks:
		return WALL
	if D.act != &"":
		return D.act
	if D.burn:
		return AURA
	if D.hidden:
		return TRAP
	return SHOOT


func _foes() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in rules.enemies:
		if not e.dead and e.seat < 0 and (e.data == null or not e.data.still):
			out.append(e)
	return out


func _nearest(at: Vector2, reach: float) -> Enemy:
	var best: Enemy = null
	var bd: float = reach
	for e in _foes():
		var d: float = at.distance_to(e.pos)
		if d < bd or (best != null and is_equal_approx(d, bd) and e.id < best.id):
			best = e
			bd = d
	return best


## 벽(wall) 자리(막힘 원: [자리, 반지름]). 장면이 rules.set_blockers에 더한다.
func blockers() -> Array:
	var out: Array = []
	for t in list:
		var D: TurretData = _def(t)
		if act_of(D) == WALL:
			out.append([t.pos, D.reach])
	return out
