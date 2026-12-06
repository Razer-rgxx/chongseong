class_name Duel
extends RefCounted
## 1:1 칼싸움 한 판의 턴 상태 기계. 노드에 기대지 않는다. 고정 틱(Tuning.tick_rate)마다 step(입력).
## 화면은 event 신호와 공개 상태를 읽어 그린다.

signal event(kind: String, info: Dictionary)

enum Phase { MY_TURN, SLASH, FOE, GAP, WON, LOST }

var tuning: Tuning
var foe: FoeData
var wielder: WielderData
var blade: Blade
var rng: RandomNumberGenerator

var tick: int = 0
var phase: int = Phase.MY_TURN
var gap_until: int = 0
var gap_next: int = Phase.FOE
var foe_hp: int = 0
var owner_hp: int = 0
var stored: float = 0.0          ## 모은 시간(초)
var slash_start: int = 0
var slash_end: int = 0
var guard: int = Geo.UP          ## 상대가 막는 긋기 방향
var last_cut: int = -1
var streak: int = 0
var lost_reason: String = ""     ## broken 부러짐, owner 주인 쓰러짐

# 상대 턴
var atk_dir: int = -1            ## 진짜 방향
var atk_first: int = -1          ## 속임수: 처음 보인 방향
var atk_fake: int = -1           ## 쌍검: 가짜 빛 방향
var atk_heavy: bool = false
var atk_habit: String = ""
var atk_late: bool = false
var omen_start: int = 0
var fill_end: int = 0            ## 빛이 다 차는 틱(리듬의 늦은 박자는 다 찬 뒤 한 박자 더)
var hit_tick: int = 0
var switch_tick: int = -1
var last_atk: int = -1
var strokes: Array[Dictionary] = []

# 끌기
var down_prev: bool = false
var charge_prev: bool = false
var dragging: bool = false
var drag_a: Vector2 = Vector2.ZERO
var drag_t0: int = 0
var drag_pos: Vector2 = Vector2.ZERO


func _init(p_tuning: Tuning, p_foe: FoeData, p_wielder: WielderData, p_blade: Blade, p_rng: RandomNumberGenerator) -> void:
	tuning = p_tuning
	foe = p_foe
	wielder = p_wielder
	blade = p_blade
	rng = p_rng
	foe_hp = foe.hp
	owner_hp = wielder.hp
	guard = foe.guard_start


# ---------- 수치(주인 버릇, 상처, 새김을 합친 값) ----------

func ticks(sec: float) -> int:
	return roundi(sec * tuning.tick_rate)


func slash_base() -> float:
	var t := tuning.base_slash + wielder.base_slash_add - blade.count_plain("bend") * tuning.bend_slash_cut
	return clampf(t, tuning.min_slash, tuning.max_slash)


func max_store() -> float:
	return maxf(0.0, tuning.max_slash - slash_base())


## 다음 베기 시간(초).
func next_slash() -> float:
	return minf(slash_base() + stored, tuning.max_slash)


func damage_mul() -> float:
	var cut := maxf(0.0, 1.0 - blade.count_plain("chip") * tuning.chip_damage_cut)
	return wielder.damage_mul * cut * (1.0 + blade.power_sum("damage_mul"))


func block_slack() -> float:
	return tuning.block_slack + wielder.block_slack_add + blade.power_sum("block_slack")


func parry_window() -> float:
	return tuning.parry_window + wielder.parry_add


func charge_step() -> float:
	return tuning.charge_step + wielder.charge_add + blade.power_sum("charge_step")


func omen_mul() -> float:
	return 1.0 + blade.power_sum("omen_mul")


# ---------- 화면이 읽는 것 ----------

func shown_dir() -> int:
	if switch_tick >= 0 and tick < switch_tick:
		return atk_first
	return atk_dir


func feint_switched() -> bool:
	return switch_tick >= 0 and tick >= switch_tick


func omen_progress() -> float:
	if phase != Phase.FOE:
		return 0.0
	return clampf(float(tick - omen_start) / float(maxi(1, fill_end - omen_start)), 0.0, 1.0)


func slash_left() -> float:
	if phase != Phase.SLASH:
		return 0.0
	return float(slash_end - tick) / tuning.tick_rate


## 공격 방향 d의 길(막으려면 가로질러야 하는 선분).
func lane(d: int) -> PackedVector2Array:
	var v := Geo.dir_vec(d)
	return PackedVector2Array([tuning.guard_center + v * tuning.lane_reach, tuning.guard_center + v * tuning.lane_inner])


func chips_lost() -> int:
	var lost := float(foe.hp - maxi(foe_hp, 0)) / float(foe.hp)
	return clampi(floori(lost * foe.chips + 0.0001), 0, foe.chips)


# ---------- 틱 ----------

func step(inp: DragInput) -> void:
	if phase == Phase.WON or phase == Phase.LOST:
		return
	var pressed := inp.down and not down_prev
	var released := (not inp.down) and down_prev
	var charge_hit := inp.charge and not charge_prev
	down_prev = inp.down
	charge_prev = inp.charge
	drag_pos = inp.pos
	match phase:
		Phase.MY_TURN:
			if charge_hit:
				_charge()
			elif pressed:
				_start_slash(inp.pos)
		Phase.SLASH:
			if pressed:
				_drag_begin(inp.pos)
			elif released and dragging:
				_cut(_drag_end(inp.pos))
			if phase == Phase.SLASH and tick >= slash_end - 1:
				_end_slash()
		Phase.FOE:
			if pressed:
				_drag_begin(inp.pos)
			elif released and dragging:
				strokes.append(_drag_end(inp.pos))
			if tick == switch_tick:
				event.emit("feint", {"from": atk_first, "to": atk_dir})
			if tick >= hit_tick:
				_resolve_hit()
		Phase.GAP:
			dragging = false
			if tick >= gap_until:
				_enter(gap_next)
	tick += 1


func _enter(p: int) -> void:
	if p == Phase.FOE:
		_begin_foe()
	else:
		phase = p
		if p == Phase.MY_TURN:
			event.emit("my_turn", {})


func _gap(next: int) -> void:
	phase = Phase.GAP
	gap_next = next
	gap_until = tick + ticks(tuning.turn_gap)
	dragging = false


func _drag_begin(pos: Vector2) -> void:
	dragging = true
	drag_a = pos
	drag_t0 = tick


func _drag_end(pos: Vector2) -> Dictionary:
	dragging = false
	var b := pos
	if wielder.wobble > 0.0:
		b += Vector2(rng.randf_range(-wielder.wobble, wielder.wobble), rng.randf_range(-wielder.wobble, wielder.wobble))
	return {"a": drag_a, "b": b, "t0": drag_t0, "t1": tick, "held": false}


# ---------- 내 턴 ----------

func _charge() -> void:
	stored = minf(stored + charge_step(), max_store())
	event.emit("charge", {"stored": stored, "next": next_slash()})
	_gap(Phase.FOE)


func _start_slash(pos: Vector2) -> void:
	var t := next_slash()
	stored = 0.0
	phase = Phase.SLASH
	slash_start = tick
	slash_end = tick + maxi(1, ticks(t))
	event.emit("slash_start", {"time": t})
	_drag_begin(pos)


func _end_slash() -> void:
	if dragging:
		_cut(_drag_end(drag_pos))
	if phase == Phase.SLASH:
		event.emit("slash_end", {})
		_gap(Phase.FOE)


## 긋기 하나를 판정한다. 맞으면 피해, 막는 방향이면 튕김.
func _cut(s: Dictionary) -> void:
	var a: Vector2 = s.a
	var b: Vector2 = s.b
	var v := b - a
	var length := v.length()
	if length < tuning.min_stroke or Geo.point_seg_dist(tuning.foe_center, a, b) > tuning.foe_radius:
		event.emit("whiff", {"a": a, "b": b})
		return
	var dir := Geo.classify(v)
	var at := Geometry2D.get_closest_point_to_segment(tuning.foe_center, a, b)
	if dir == guard:
		event.emit("deflect", {"dir": dir, "at": at})
	else:
		var secs := maxf(1.0, float(s.t1 - s.t0)) / tuning.tick_rate
		var speed := length / secs
		var dmg := tuning.slash_damage \
			* clampf(length / tuning.len_ref, tuning.len_mul_min, tuning.len_mul_max) \
			* clampf(speed / tuning.speed_ref, tuning.speed_mul_min, tuning.speed_mul_max) \
			* damage_mul()
		var n := maxi(1, roundi(dmg))
		foe_hp -= n
		event.emit("slash", {"damage": n, "dir": dir, "at": at, "a": a, "b": b})
	if dir == last_cut:
		streak += 1
	else:
		streak = 1
		last_cut = dir
	if streak >= tuning.adapt_after and guard != dir:
		guard = dir
		event.emit("guard", {"dir": dir})
	if foe_hp <= 0:
		phase = Phase.WON
		dragging = false
		event.emit("won", {})


# ---------- 상대 턴 ----------

func _begin_foe() -> void:
	phase = Phase.FOE
	strokes.clear()
	dragging = false
	var habit := foe.habit
	if habit == "keeper":
		habit = ["stubborn", "rhythm", "feint", "twin"][rng.randi_range(0, 3)]
	atk_habit = habit
	var d := rng.randi_range(0, 3)
	if habit == "stubborn" and last_atk >= 0 and rng.randf() < foe.same_chance:
		d = last_atk
	atk_dir = d
	atk_first = d
	atk_fake = -1
	switch_tick = -1
	atk_late = false
	var omen := foe.omen_time * omen_mul()
	if habit != "rhythm" and foe.omen_jitter > 0.0:
		omen += rng.randf_range(-foe.omen_jitter, foe.omen_jitter)
	var fill := maxi(2, ticks(omen))
	var extra := 0
	if habit == "rhythm" and rng.randf() < foe.late_chance:
		atk_late = true
		extra = ticks(foe.beat)
	omen_start = tick
	fill_end = tick + fill
	hit_tick = fill_end + extra
	if habit == "feint" and rng.randf() < foe.feint_chance:
		atk_first = (d + 1 + rng.randi_range(0, 2)) % 4
		switch_tick = tick + maxi(1, roundi(fill * foe.feint_point))
	if habit == "twin":
		atk_fake = (d + 1 + rng.randi_range(0, 2)) % 4
	atk_heavy = rng.randf() < foe.heavy_chance
	last_atk = d
	event.emit("omen", {"dir": shown_dir(), "fake": atk_fake, "heavy": atk_heavy, "habit": habit})


## 이 긋기가 방향 d의 공격 길을 가로막나.
func blocks(s: Dictionary, d: int) -> bool:
	var a: Vector2 = s.a
	var b: Vector2 = s.b
	if a.distance_to(b) < tuning.min_stroke * 0.5:
		return false
	var l := lane(d)
	if Geo.cross_sin(b - a, l[1] - l[0]) < sin(deg_to_rad(tuning.block_min_angle)):
		return false
	return Geo.seg_seg_dist(a, b, l[0], l[1]) <= block_slack()


func _resolve_hit() -> void:
	var cands: Array[Dictionary] = []
	var hold := ticks(tuning.block_hold)
	for s in strokes:
		if s.t1 >= hit_tick - hold:
			cands.append(s)
	if dragging:
		cands.append({"a": drag_a, "b": drag_pos, "t0": drag_t0, "t1": tick, "held": true})
	var result := "hit"
	var parry_from := hit_tick - ticks(parry_window())
	for s in cands:
		if blocks(s, atk_dir):
			if not s.held and s.t1 >= parry_from:
				result = "parry"
				break
			result = "block"
	strokes.clear()
	dragging = false
	var at := tuning.guard_center + Geo.dir_vec(atk_dir) * (tuning.lane_reach * 0.5)
	match result:
		"parry":
			stored = minf(stored + tuning.parry_charge, max_store())
			event.emit("parry", {"dir": atk_dir, "at": at, "stored": stored})
		"block":
			var w := blade.take(Blade.spot_of(atk_dir), "bend" if atk_heavy else "chip")
			event.emit("block", {"dir": atk_dir, "at": at, "wound": w})
			if blade.broken(tuning.crack_limit):
				_lose("broken")
				return
		_:
			var dmg := roundi(foe.damage * (tuning.heavy_mul if atk_heavy else 1.0))
			owner_hp -= dmg
			event.emit("hit", {"dir": atk_dir, "damage": dmg})
			if owner_hp <= 0:
				_lose("owner")
				return
	_gap(Phase.MY_TURN)


func _lose(reason: String) -> void:
	phase = Phase.LOST
	lost_reason = reason
	event.emit("lost", {"reason": reason})


func state_hash() -> int:
	return hash([tick, phase, gap_until, gap_next, foe_hp, owner_hp, snappedf(stored, 0.0001), slash_end,
		guard, last_cut, streak, atk_dir, atk_first, atk_fake, atk_heavy, atk_late, hit_tick, switch_tick,
		last_atk, strokes.size(), dragging, drag_a, rng.state, blade.snapshot(), lost_reason])
