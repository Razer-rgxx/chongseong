class_name ScriptRunner
extends RefCounted
## 기술 대본 실행기(README 2-2). Battle이 틱마다 부른다. 검사를 거친 대본(SkillScript)만 받고,
## 검객 값·물체·판 규칙만 바꾼다(파일·네트워크·코드 실행 없음). 랜덤은 Battle의 시드 rng만 쓴다.
## Battle을 들고 있지 않는다(서로 붙잡아 새지 않게): 부를 때마다 받는다.

## 한 틱에 실행하는 동작 수(넘으면 다음 틱에 이어서).
const OPS_PER_TICK: int = 120
const RUN_TICKS: int = 600
## 대본 피해를 맞은 뒤 무적(연타가 들어가게 짧게).
const HIT_IFRAMES: int = 8
const TOUCH_AGAIN: int = 30
const OBJ_R: float = 10.0
const CEIL: float = 220.0
const DASH_TICKS: int = 120


class Run:
	extends RefCounted
	var owner: Fighter
	var opp: Fighter
	var it: Obj = null
	var hit: Variant = null
	var crack: int = 0
	var stack: Array = []
	var wake: int = 0
	var start: int = 0
	var last_hit: bool = false
	var done: bool = false


class Obj:
	extends RefCounted
	var id: int = 0
	var owner: Fighter
	var x: float = 0.0
	var y: float = 0.0
	var vx: float = 0.0
	var vy: float = 0.0
	var size: float = 1.0
	var life: float = 180.0
	var hp: int = 0
	var look: int = 0
	var toward: Fighter = null
	var speed: float = 0.0
	var face: int = 1
	var clock: float = 0.0
	var every_ticks: int = 0
	var every_steps: Array = []
	var every_next: float = 0.0
	var touch: Dictionary = {}
	var touched: Dictionary = {}
	var slashed: int = -1
	var gone: bool = false

	func radius() -> float:
		return ScriptRunner.OBJ_R * size

	func to_dict() -> Dictionary:
		return {"id": id, "x": snappedf(x, 0.01), "y": snappedf(y, 0.01), "hp": hp}


var runs: Array[Run] = []
var objects: Array[Obj] = []
## 판 규칙: 이름 → {until, by(Fighter), value, ...}
var rules: Dictionary = {}
var _next_id: int = 1
var _budget: int = OPS_PER_TICK
var _budget_tick: int = -1
var _cache: Dictionary = {}
var _cache_tick: int = -1
## 틱마다: 이 틱에 처음 판정한 결과(기술 일의 result로 쓴다).
var _first: Dictionary = {}


# ---------- 시작·틱 ----------

## 기술 하나를 시작하고 이번 틱 몫을 바로 돈다.
func start(b: Battle, owner: Fighter, steps: Array, crack: int = 0, it: Obj = null, hit: Variant = null) -> Run:
	var r: Run = Run.new()
	r.owner = owner
	r.opp = b.foe if owner == b.me else b.me
	r.it = it
	r.hit = hit
	r.crack = crack
	r.start = b.tick
	r.wake = b.tick
	r.stack = [{"list": steps, "i": 0, "loop": 1, "every": 0}]
	_exec(b, r)
	if not r.done:
		runs.append(r)
	return r


## 이 틱에 a가 b를 처음 판정한 결과("hit"|"miss"|"dodge"|"block"), 없으면 "self".
func first_result(b: Battle, a: Fighter) -> String:
	if _cache_tick != b.tick:
		return "self"
	return String(_first.get(a.get_instance_id(), "self"))


## 싸움 틱 끝에: 값 되돌리기, 규칙 끝내기, 이어지는 대본, 물체.
func tick(b: Battle) -> void:
	for f: Fighter in [b.me, b.foe]:
		f.prune_mods(b.tick)
	for name: String in rules.keys():
		if b.tick >= int(rules[name]["until"]):
			_end_rule(b, name)
	for r: Run in runs.duplicate():
		if r.done:
			continue
		if b.tick - r.start > RUN_TICKS or not r.owner.alive():
			r.done = true
			continue
		if r.wake > b.tick:
			continue
		_exec(b, r)
	runs = runs.filter(func(r: Run) -> bool: return not r.done)
	_objects_step(b)


## 판 전체 시간 흐름·무게(규칙).
func world_time() -> float:
	return float(rules["time"]["value"]) if rules.has("time") else 1.0


func world_gravity() -> float:
	return float(rules["gravity"]["value"]) if rules.has("gravity") else 1.0


func rule_on(name: String) -> bool:
	return rules.has(name)


## 턴제 규칙이 켜져 있으면 지금 움직이는 쪽(아니면 null).
func turn_owner() -> Fighter:
	return rules["turns"]["turn"] if rules.has("turns") else null


## 조작이 뒤집힌 쪽(규칙을 건 사람의 상대).
func flipped(b: Battle, f: Fighter) -> bool:
	return rules.has("flip") and rules["flip"]["by"] != f


## 어둠을 건 사람(없으면 null).
func dark_by() -> Fighter:
	return rules["dark"]["by"] if rules.has("dark") else null


func objects_of(f: Fighter) -> int:
	var n: int = 0
	for o: Obj in objects:
		if o.owner == f and not o.gone:
			n += 1
	return n


# ---------- 실행 ----------

func _take_budget(b: Battle) -> bool:
	if _budget_tick != b.tick:
		_budget_tick = b.tick
		_budget = OPS_PER_TICK
	if _budget <= 0:
		return false
	_budget -= 1
	return true


func _exec(b: Battle, r: Run) -> void:
	while true:
		if r.stack.is_empty():
			r.done = true
			return
		var fr: Dictionary = r.stack.back()
		var list: Array = fr["list"]
		if int(fr["i"]) >= list.size():
			fr["loop"] = int(fr["loop"]) - 1
			if int(fr["loop"]) > 0:
				fr["i"] = 0
				r.wake = b.tick + maxi(1, int(fr["every"]))
				return
			r.stack.pop_back()
			continue
		if not _take_budget(b):
			r.wake = b.tick + 1
			return
		var st: Dictionary = list[int(fr["i"])]
		fr["i"] = int(fr["i"]) + 1
		_op(b, r, st)
		if r.wake > b.tick or r.done:
			return


func _op(b: Battle, r: Run, st: Dictionary) -> void:
	match String(st["do"]):
		"set", "add":
			for t: Variant in _targets(r, String(st["who"])):
				if t is Fighter:
					if _hostile(b, r, t, float(st.get("near", 0.0))):
						_set_fighter(b, r, t, st)
				elif t is Obj:
					_set_obj(t, st)
		"move":
			for t: Variant in _targets(r, String(st["who"])):
				_move(b, r, t, st)
		"damage":
			for t: Variant in _targets(r, String(st["who"])):
				_damage(b, r, t, st)
		"heal":
			for t: Variant in _targets(r, String(st["who"])):
				var n: int = maxi(0, int(st["n"]) - r.crack)
				if t is Fighter and n > 0 and (t as Fighter).alive():
					var f: Fighter = t
					var before: int = f.hp
					f.hp = mini(f.max_hp, f.hp + n)
					b._ev(f, "heal", {"n": f.hp - before, "hp": f.hp})
				elif t is Obj and (t as Obj).hp > 0:
					(t as Obj).hp = mini(SkillScript.HP_MAX, (t as Obj).hp + n)
		"wait":
			r.wake = b.tick + Battle.secs(float(st["sec"]))
		"repeat":
			r.stack.append({"list": st["steps"], "i": 0, "loop": int(st["times"]), "every": Battle.secs(float(st["every"]))})
		"if":
			var ok: bool = _cond(b, r, st["cond"])
			var list: Array = st["then"] if ok else st["else"]
			if not list.is_empty():
				r.stack.append({"list": list, "i": 0, "loop": 1, "every": 0})
		"spawn":
			_spawn(b, r, st)
		"rule":
			_rule(b, r, st)
		"fx":
			var p: Vector2 = _pos(b, r, st["at"], true)
			b._ev(r.owner, "fx", {"look": _look(r.owner, String(st["look"])), "x": p.x, "y": p.y})
		"say":
			b._ev(r.owner, "say", {"text": String(st["text"])})


func _targets(r: Run, who: String) -> Array:
	match who:
		"me":
			return [r.owner]
		"foe":
			return [r.opp]
		"both":
			return [r.owner, r.opp]
		"it":
			return [r.it] if r.it != null and not r.it.gone else []
		"hit":
			if r.hit is Obj and (r.hit as Obj).gone:
				return []
			return [r.hit] if r.hit != null else []
	return []


## 상대에게 가는 동작이면 맞았는지 본다(이 틱에 한 번만: 같은 기술의 여러 효과는 함께 맞거나 함께 빗나간다).
func _hostile(b: Battle, r: Run, t: Fighter, near: float) -> bool:
	if t == r.owner:
		return true
	var res: String = check(b, r.owner, t, near)
	r.last_hit = res == "hit"
	return res == "hit"


func check(b: Battle, a: Fighter, t: Fighter, near: float) -> String:
	if _cache_tick != b.tick:
		_cache.clear()
		_first.clear()
		_cache_tick = b.tick
	var key: String = "%d>%d@%s" % [a.get_instance_id(), t.get_instance_id(), str(near)]
	if _cache.has(key):
		return _cache[key]
	var res: String = "hit"
	if not t.alive() or (t == b.foe and not b.foe_awake):
		res = "miss"
	elif near > 0.0 and not b._in_reach(a, t, near, Battle.SKILL_HEIGHT):
		res = "miss"
	elif t.invulnerable():
		res = "dodge"
	elif t.shield_t > 0:
		res = "block"
	if res in ["dodge", "block"]:
		b._ev(t, res, {"by": "skill"})
	_cache[key] = res
	if not _first.has(a.get_instance_id()):
		_first[a.get_instance_id()] = res
	return res


## x·vx를 더할 때 "앞" = 내 몸이면 보는 쪽, 상대면 나에게서 멀어지는 쪽(밀어내기).
func _set_fighter(b: Battle, r: Run, f: Fighter, st: Dictionary) -> void:
	var fwd: int = f.face if f == r.owner else (1 if f.x >= r.owner.x else -1)
	var field: String = st["field"]
	var v: float = float(st["value"])
	var add: bool = st["do"] == "add"
	if SkillScript.TIMER_FIELDS.has(field):
		var cap: float = Battle.MAX_STUN_SEC if field == "stun" else (Battle.MAX_NO_ATTACK_SEC if field == "no_attack" else SkillScript.MAX_SEC)
		var cur: int = f.timer(field)
		var ticks: int = Battle.secs(v)
		f.set_timer(field, clampi(cur + ticks if add else maxi(cur, ticks), 0, Battle.secs(cap)))
		return
	if SkillScript.TIMED_FIELDS.has(field):
		var rg: Array = SkillScript.FIGHTER_FIELDS[field]
		var nv: float = clampf(f.mul(field) + v if add else v, float(rg[0]), float(rg[1]))
		var until: int = b.tick + Battle.secs(float(st["sec"])) if st.has("sec") else 1 << 40
		f.push_mod(field, nv, until)
		if field == "gravity" and nv < 0.0:
			f.grounded = false
		return
	match field:
		"x":
			f.x = clampf(f.x + v * fwd if add else v, b.left_wall, b.right_wall)
		"y":
			f.y = clampf(f.y + v if add else v, -CEIL, 0.0)
			if f.y < 0.0:
				f.grounded = false
		"vx":
			f.push_vx = clampf(f.push_vx + v * fwd if add else v * fwd, -12.0, 12.0)
		"vy":
			f.vy = clampf(f.vy + v if add else v, -12.0, 12.0)
			if f.vy < 0.0:
				f.grounded = false
				f.y = minf(f.y, -0.01)
		"face":
			f.face = 1 if v >= 0.0 else -1


func _set_obj(o: Obj, st: Dictionary) -> void:
	var field: String = st["field"]
	var v: float = float(st["value"])
	var add: bool = st["do"] == "add"
	var r: Array = SkillScript.OBJECT_FIELDS[field]
	match field:
		"x":
			o.x = o.x + v if add else v
		"y":
			o.y = o.y + v if add else v
		"vx":
			o.vx = o.vx + v if add else v
		"vy":
			o.vy = o.vy + v if add else v
		"size":
			o.size = clampf(o.size + v if add else v, float(r[0]), float(r[1]))


## 자리 → 월드 좌표(검객이면 발, chest면 가슴께). 결투장 밖이면 반대쪽으로 뒤집는다(등 뒤가 벽이면 앞).
func _pos(b: Battle, r: Run, p: Dictionary, chest: bool) -> Vector2:
	var base: Variant = null
	match String(p["rel"]):
		"me":
			base = r.owner
		"foe":
			base = r.opp
		"it":
			base = r.it
		"hit":
			base = r.hit
	if base == null:
		base = r.owner
	var bx: float
	var by: float
	var face: int
	if base is Fighter:
		bx = (base as Fighter).x
		by = (base as Fighter).y - (22.0 if chest else 0.0)
		face = (base as Fighter).face
	else:
		bx = (base as Obj).x
		by = (base as Obj).y
		face = (base as Obj).face
	var sgn: int = -face if String(p["side"]) == "back" else face
	var x: float = bx + sgn * float(p["dx"])
	if (x < b.left_wall or x > b.right_wall) and float(p["dx"]) != 0.0:
		x = bx - sgn * float(p["dx"])
	return Vector2(clampf(x, b.left_wall, b.right_wall), clampf(by + float(p["dy"]), -CEIL - 60.0, 0.0))


func _rel_awake(b: Battle, r: Run, p: Dictionary) -> bool:
	return String(p["rel"]) != "foe" or r.opp != b.foe or b.foe_awake


func _move(b: Battle, r: Run, t: Variant, st: Dictionary) -> void:
	if not _rel_awake(b, r, st["to"]):
		return
	if t is Obj:
		var p0: Vector2 = _pos(b, r, st["to"], true)
		(t as Obj).x = p0.x
		(t as Obj).y = p0.y
		return
	var f: Fighter = t
	if not f.alive() or not _hostile(b, r, f, float(st.get("near", 0.0))):
		return
	var p: Vector2 = _pos(b, r, st["to"], false)
	if bool(st["blink"]):
		var from: float = f.x
		f.x = p.x
		f.y = p.y
		f.vx = 0.0
		f.push_vx = 0.0
		f.dash_x = NAN
		if f.y < 0.0:
			f.grounded = false
		if f == r.owner:
			f.face = 1 if r.opp.x >= f.x else -1
			f.iframe_t = maxi(f.iframe_t, Battle.BLINK_IFRAMES)
		b._ev(f, "blink", {"from": from, "to": f.x})
	else:
		f.dash_x = p.x
		f.dash_speed = float(st["speed"])
		f.dash_t = DASH_TICKS


func _damage(b: Battle, r: Run, t: Variant, st: Dictionary) -> void:
	if t is Obj:
		var o: Obj = t
		if o.hp > 0:
			o.hp -= int(st["n"]) if typeof(st["n"]) == TYPE_INT else o.hp
			if o.hp <= 0:
				_remove(b, o, "broken")
		return
	var f: Fighter = t
	if not f.alive():
		return
	var all: bool = typeof(st["n"]) != TYPE_INT
	if f == r.owner:
		# 제 몸에 거는 피해(대가 같은 자해): 판정·비틀거림 없이 체력만
		var n0: int = f.hp if all else int(st["n"])
		f.hp = maxi(0, f.hp - n0)
		b._ev(f, "hp_loss", {"n": n0, "hp": f.hp})
		return
	if not _hostile(b, r, f, float(st.get("near", 0.0))):
		return
	var n: int = f.hp if all else maxi(0, int(st["n"]) - r.crack)
	if n <= 0:
		return
	var dir: int = 1 if f.x >= r.owner.x else -1
	b._hurt_dir(dir, f, n, "skill")
	f.iframe_t = mini(f.iframe_t, HIT_IFRAMES)


func _cond(b: Battle, r: Run, c: Dictionary) -> bool:
	var v: float = 0.0
	match String(c["what"]):
		"dist":
			v = absf(r.opp.x - r.owner.x)
		"my_hp":
			v = r.owner.hp
		"foe_hp":
			v = r.opp.hp
		"rand":
			v = b.rng.randf()
		"hit":
			return r.last_hit == bool(c["is"])
		"foe_facing":
			var facing: bool = (r.owner.x - r.opp.x) * r.opp.face >= 0.0
			return facing == bool(c["is"])
		"foe_near_wall":
			var near_wall: bool = r.opp.x - b.left_wall < 60.0 or b.right_wall - r.opp.x < 60.0
			return near_wall == bool(c["is"])
	if c.has("lt"):
		return v < float(c["lt"])
	return v > float(c["gt"])


func _look(owner: Fighter, name: String) -> int:
	var i: int = FxCatalog.find(name) if name != "" else -1
	return i if i >= 0 else owner.sword.fx_index()


func _spawn(b: Battle, r: Run, st: Dictionary) -> void:
	if objects_of(r.owner) >= SkillScript.MAX_OBJECTS:
		return
	var at: Dictionary = st["at"]
	if not _rel_awake(b, r, at):
		return
	var o: Obj = Obj.new()
	o.id = _next_id
	_next_id += 1
	o.owner = r.owner
	var p: Vector2 = _pos(b, r, at, true)
	o.x = p.x
	o.y = p.y
	o.face = r.owner.face
	o.vx = float(st["vx"]) * o.face
	o.vy = float(st["vy"])
	if o.vx != 0.0:
		o.face = 1 if o.vx > 0.0 else -1
	o.size = float(st["size"])
	o.life = Battle.secs(float(st["life"]))
	o.hp = int(st["hp"])
	o.look = _look(r.owner, String(st["look"]))
	if st.has("toward"):
		o.toward = r.owner if st["toward"] == "me" else r.opp
		o.speed = float(st["speed"])
	if st.has("every"):
		o.every_ticks = maxi(1, Battle.secs(float(st["every"]["sec"])))
		o.every_steps = st["every"]["steps"]
		o.every_next = o.every_ticks
	if st.has("touch"):
		o.touch = st["touch"]
	objects.append(o)
	b._ev(r.owner, "spawn", {"id": o.id, "look": o.look, "x": o.x, "y": o.y})


func _remove(b: Battle, o: Obj, why: String) -> void:
	if o.gone:
		return
	o.gone = true
	b._ev(o.owner, "obj_gone", {"id": o.id, "why": why, "x": o.x, "y": o.y})


func _objects_step(b: Battle) -> void:
	var tf: float = world_time()
	for o: Obj in objects.duplicate():
		if o.gone:
			continue
		o.clock += tf
		o.life -= tf
		if o.life <= 0.0 or not o.owner.alive():
			_remove(b, o, "life")
			continue
		if o.toward != null and o.toward.alive():
			var d: Vector2 = Vector2(o.toward.x, o.toward.y - 22.0) - Vector2(o.x, o.y)
			if d.length() > 0.5:
				var v: Vector2 = d.normalized() * o.speed
				o.vx = v.x
				o.vy = v.y
		o.x += o.vx * tf
		o.y += o.vy * tf
		if absf(o.vx) > 0.01:
			o.face = 1 if o.vx > 0.0 else -1
		if o.x < -40.0 or o.x > b.arena_w() + 40.0 or o.y < -CEIL - 200.0 or o.y > 60.0:
			_remove(b, o, "out")
			continue
		if o.every_ticks > 0 and o.clock >= o.every_next:
			o.every_next += o.every_ticks
			var rr: Run = start(b, o.owner, o.every_steps, 0, o)
			rr.start = b.tick
		if not o.touch.is_empty():
			_touch(b, o)
	objects = objects.filter(func(o: Obj) -> bool: return not o.gone)


func _touch(b: Battle, o: Obj) -> void:
	var opp: Fighter = b.foe if o.owner == b.me else b.me
	var who: String = o.touch["who"]
	var list: Array = [opp] if who == "foe" else ([o.owner] if who == "me" else [o.owner, opp])
	for f: Fighter in list:
		if not f.alive() or (f == b.foe and not b.foe_awake):
			continue
		var r: float = o.radius()
		if absf(f.x - o.x) > r + Fighter.BODY_HALF or o.y < f.y - Fighter.BODY_H - r or o.y > f.y + r:
			continue
		if int(o.touched.get(f.get_instance_id(), -1)) > b.tick:
			continue
		if f != o.owner and f.invulnerable():
			continue   # 구르면 지나간다
		o.touched[f.get_instance_id()] = b.tick + TOUCH_AGAIN
		start(b, o.owner, o.touch["steps"], 0, o, f)
		if bool(o.touch["once"]):
			_remove(b, o, "touch")
			return


## 베기에 닿은 상대 물체(체력 있는 것)는 1씩 깎인다. 한 번 휘두르는 동안 한 번.
func slash_objects(b: Battle, a: Fighter) -> void:
	var slash_id: int = b.tick - a.state_t
	for o: Obj in objects:
		if o.gone or o.owner == a or o.hp <= 0 or o.slashed == slash_id:
			continue
		var dx: float = (o.x - a.x) * a.face
		if dx >= -Fighter.BODY_HALF - o.radius() and dx <= a.reach() + o.radius() and absf(o.y - (a.y - 22.0)) < 36.0 + o.radius():
			o.slashed = slash_id
			o.hp -= 1
			b._ev(a, "obj_hit", {"id": o.id, "x": o.x, "y": o.y})
			if o.hp <= 0:
				_remove(b, o, "broken")


func _rule(b: Battle, r: Run, st: Dictionary) -> void:
	var name: String = st["name"]
	var until: int = b.tick + Battle.secs(float(st["sec"]))
	_put_rule(b, name, until, r.owner, r.opp, st.get("value", null), (r.owner.x + r.opp.x) * 0.5)
	b._ev(r.owner, "rule", {"name": name, "sec": float(st["sec"])})


## 판 규칙 하나를 건다(기술 대본·판 규칙 ArenaRule 둘 다). by = 건 사람(어둠·뒤집힘은 그 상대가 받는다), first = 턴제 첫 차례.
## 판 규칙(arena) 위에 덮어쓰면 그것을 prev로 들고 있다가 끝날 때 되돌린다.
func _put_rule(b: Battle, name: String, until: int, by: Fighter, first: Fighter, value: Variant, mid: float, arena: bool = false) -> void:
	var prev: Dictionary = rules.get(name, {})
	var rd: Dictionary = {"until": until, "by": by}
	if arena:
		rd["arena"] = true
	elif bool(prev.get("arena", false)):
		rd["prev"] = prev
	elif prev.has("prev"):
		rd["prev"] = prev["prev"]
	if value != null:
		rd["value"] = float(value)
	match name:
		"turns":
			rd["turn"] = first
			rd["turn_t"] = 0
			rd["was_busy"] = false
		"walls":
			if prev.is_empty():
				rd["old"] = [b.left_wall, b.right_wall]
			else:
				rd["old"] = prev["old"]
			var w: float = float(rd["value"])
			var lo: float = float(rd["old"][0])
			var hi: float = float(rd["old"][1])
			var left: float = clampf(mid - w * 0.5, lo, maxf(lo, hi - w))
			b.left_wall = left
			b.right_wall = minf(hi, left + w)
			for f: Fighter in [b.me, b.foe]:
				f.x = clampf(f.x, b.left_wall, b.right_wall)
	rules[name] = rd


## 판 규칙(ArenaRule): 적이 건 것으로 친다(어둠·뒤집힘은 나만 받는다). sec < 0이면 판이 끝날 때까지.
func set_arena(b: Battle, a: Dictionary, sec: float) -> void:
	var until: int = b.tick + (Battle.secs(sec) if sec >= 0.0 else 1 << 30)
	var name: String = a["rule"]
	if rules.has(name):
		return   # 기술 규칙이 걸려 있으면 다음 차례에
	_put_rule(b, name, until, b.foe, b.me, a.get("value", null), b.arena_w() * 0.5, true)
	if sec >= 0.0:
		b._ev(b.foe, "rule", {"name": name, "sec": sec, "arena": true})


func _end_rule(b: Battle, name: String) -> void:
	var rd: Dictionary = rules[name]
	rules.erase(name)
	if name == "walls":
		b.left_wall = float(rd["old"][0])
		b.right_wall = float(rd["old"][1])
	b._ev(rd["by"], "rule_end", {"name": name})
	# 기술 규칙 밑에 깔려 있던 판 규칙이 아직 남았으면 되돌린다
	var prev: Dictionary = rd.get("prev", {})
	if not prev.is_empty() and int(prev["until"]) > b.tick:
		if name == "walls":
			var mid: float = b.arena_w() * 0.5
			_put_rule(b, name, int(prev["until"]), prev["by"], b.me, prev.get("value", null), mid, true)
		else:
			rules[name] = prev
			if name == "turns":
				prev["turn"] = b.me
				prev["turn_t"] = 0


## 턴제: 지금 쪽이 한 동작(베기·기술·구르기·뛰기·마시기)을 끝내거나 1초가 지나면 넘긴다.
func turn_tick(b: Battle) -> void:
	if not rules.has("turns"):
		return
	var rd: Dictionary = rules["turns"]
	var f: Fighter = rd["turn"]
	var busy: bool = f.busy() or f.state == "jump"
	rd["turn_t"] = int(rd["turn_t"]) + 1
	if (bool(rd["was_busy"]) and not busy) or int(rd["turn_t"]) >= Battle.TICK_HZ:
		rd["turn"] = b.foe if f == b.me else b.me
		rd["turn_t"] = 0
		rd["was_busy"] = false
		b._ev(rd["turn"], "turn")
	else:
		rd["was_busy"] = busy
