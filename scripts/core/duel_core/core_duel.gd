class_name CoreDuel
extends RefCounted
## 1:1 결투 규칙(핵심 고리, docs/core_loop.md). 시험판(hill/index.html)의 결투를 30Hz 틱으로 옮겼다. 노드에 기대지 않는다.
## 빠른 베기(짧게)·무거운 베기(길게 눌렀다 떼기)·받기(누르고 있기: 몸은 안전, 내 칼에 상처)·흘리기(맞기 직전 parry_window
## 안에 받기를 누름: 상대 휘청, 상처 없음)·무거운 베기는 받기를 깸·휘청이는 상대 맞히기.
## 랜덤은 시드 하나의 RandomNumberGenerator(rng)만 쓴다. 같은 시드와 같은 입력이면 결과가 같다(state_hash).
## 화면은 step(공격 누름, 받기 누름)을 틱마다 부르고 신호와 me·foe 상태를 읽어 그린다.

const TICK_RATE: int = 30
const IDLE: StringName = &"idle"
const CHARGE: StringName = &"charge"
const WIND: StringName = &"wind"
const REC: StringName = &"rec"
const STAG: StringName = &"stag"

## by_me: 그 일을 한 쪽이 나. 휘두르기 시작(드는 척이면 feint).
signal swung(by_me: bool, heavy: bool, feint: bool)
## 흘리기가 먹었다. by_me가 참이면 내가 흘렸고 상대가 휘청인다.
signal parried(by_me: bool)
## 받았다. by_me가 참이면 내가 받았다(내 칼에 상처).
signal blocked(by_me: bool, heavy: bool)
## 받기가 깨졌다(무거운 베기). by_me가 참이면 내 받기가 깨졌다.
signal guard_broken(by_me: bool)
## 맞았다. by_me가 참이면 내가 때렸다. was_stag: 휘청이는 상대를 맞혔다.
signal hit(by_me: bool, heavy: bool, dmg: float, was_stag: bool)
## 내 칼에 상처가 생겼다(result: added·merged·full).
signal scarred(result: Dictionary)
signal ended(win: bool)


class Fighter extends RefCounted:
	var hp: float = 100.0
	var max_hp: float = 100.0
	var st: StringName = &"idle"
	var t: float = 0.0
	var heavy: bool = false      ## 지금 하는 행동이 무거운 베기인지
	var wind: float = 0.0        ## 들어 올리는 시간
	var feint: bool = false
	var guard: bool = false
	var guard_at: float = -9.0
	var stag: float = 0.0        ## 남은 휘청임
	var flash: float = 0.0

	func _init(h: float) -> void:
		hp = h
		max_hp = h


var data: CoreData
var t: CoreTuning
var foe_data: CoreFoeData
var sword: CoreSword
var rng := RandomNumberGenerator.new()
var me: Fighter
var foe: Fighter
var time: float = 0.0
var tick: int = 0
var over: bool = false
var win: bool = false
var blocks: int = 0
var parries: int = 0
var _next: float = 0.0
var _charging: bool = false
var _prev_atk: bool = false
var _prev_blk: bool = false
## 상대가 내 빠른 베기를 보고 정한 받기: [{"at": 시간, "on": 참이면 받기 켬, 거짓이면 끔}]
var _events: Array[Dictionary] = []


func _init(p_data: CoreData, p_foe: CoreFoeData, p_sword: CoreSword, seed_value: int) -> void:
	data = p_data
	t = p_data.tuning
	foe_data = p_foe
	sword = p_sword
	rng.seed = seed_value
	me = Fighter.new(t.me_hp)
	foe = Fighter.new(p_foe.hp)
	foe.guard = p_foe.guard_stance
	_next = t.first_gap


func dt() -> float:
	return 1.0 / float(TICK_RATE)


## 한 틱. atk: 베기 단추를 누르고 있나, blk: 받기 단추를 누르고 있나.
func step(atk: bool, blk: bool) -> void:
	if over:
		return
	tick += 1
	var d: float = dt()
	time += d
	_run_events()
	if blk and not _prev_blk:
		_block_down()
	if not blk and _prev_blk:
		me.guard = false
	if atk and not _prev_atk:
		_atk_down()
	if not atk and _prev_atk:
		_atk_up()
	_prev_atk = atk
	_prev_blk = blk
	_foe_think(d)
	_step_ent(me, d, true)
	if not over:
		_step_ent(foe, d, false)


## 내 쪽 눌린 정도(0~1): 무거운 베기까지 얼마나 모였나. 화면이 들어 올리는 빛에 쓴다.
func charge_amount() -> float:
	if me.st != CHARGE:
		return 0.0
	return clampf(me.t / t.heavy_charge, 0.0, 1.0)


func _block_down() -> void:
	if over:
		return
	if me.st == IDLE or me.st == CHARGE:
		_charging = false
		me.st = IDLE
		me.guard = true
		me.guard_at = time


func _atk_down() -> void:
	if over or me.st != IDLE or me.guard:
		return
	_charging = true
	me.st = CHARGE
	me.t = 0.0


func _atk_up() -> void:
	if not _charging:
		return
	_charging = false
	if me.st != CHARGE:
		return
	var heavy: bool = me.t >= t.heavy_charge
	var w: float = t.heavy_wind if heavy else t.fast_wind * (t.wind_fast_mult if sword.has_inlay(&"wind") else 1.0)
	_start_act(me, heavy, w, false, true)
	if not heavy:
		_foe_react(w)


func _start_act(e: Fighter, heavy: bool, w: float, feint: bool, by_me: bool) -> void:
	e.st = WIND
	e.t = 0.0
	e.heavy = heavy
	e.wind = w
	e.feint = feint
	swung.emit(by_me, heavy, feint)


## 상대가 내 빠른 베기에 반응: 받기 또는 흘리기(받기를 맞기 직전에 누른다).
func _foe_react(w: float) -> void:
	if foe.st != IDLE:
		return
	if rng.randf() > foe_data.def_p:
		return
	var parry: bool = rng.randf() < foe_data.parry_p
	var lead: float = (rng.randf() * t.react_parry_lead_range + t.react_parry_lead_min) if parry else w * t.react_lead_frac
	_events.append({"at": time + maxf(0.0, w - lead), "on": true})
	_events.append({"at": time + w + t.react_hold, "on": false})


func _run_events() -> void:
	var i: int = 0
	while i < _events.size():
		var ev: Dictionary = _events[i]
		if float(ev["at"]) <= time:
			_events.remove_at(i)
			if bool(ev["on"]):
				if foe.st == IDLE:
					foe.guard = true
					foe.guard_at = time
			elif not foe_data.guard_stance:
				foe.guard = false
		else:
			i += 1


func _foe_think(d: float) -> void:
	if foe.st != IDLE:
		return
	_next -= d
	if _next > 0.0:
		return
	_next = foe_data.gap_min + rng.randf() * (foe_data.gap_max - foe_data.gap_min)
	if foe_data.guard_stance:
		foe.guard = false
	var heavy: bool = rng.randf() < foe_data.heavy_p
	if heavy and rng.randf() < foe_data.feint_p:
		_start_act(foe, true, foe_data.heavy_wind * t.feint_wind_mult, true, false)
		return
	_start_act(foe, heavy, foe_data.heavy_wind if heavy else foe_data.fast_wind, false, false)


func _step_ent(e: Fighter, d: float, is_me: bool) -> void:
	e.flash = maxf(0.0, e.flash - d * 4.0)
	if e.st == CHARGE:
		e.t += d
		return
	if e.st == STAG:
		e.stag -= d
		if e.stag <= 0.0:
			e.st = IDLE
			if not is_me and foe_data.guard_stance:
				e.guard = true
		return
	if e.st == WIND:
		e.t += d
		if e.t >= e.wind:
			if e.feint:
				_start_act(e, false, foe_data.fast_wind * t.feint_fast_mult, false, false)   # 드는 척하다 빠르게
				return
			_resolve(e, foe if is_me else me, e.heavy, is_me)
			if over:
				return
			e.st = STAG if e.st == STAG else REC
			e.t = 0.0
		return
	if e.st == REC:
		e.t += d
		var r: float = t.heavy_rec if e.heavy else t.fast_rec
		if e.t >= r:
			e.st = IDLE
			if not is_me and foe_data.guard_stance:
				e.guard = true


func _resolve(att: Fighter, def: Fighter, heavy: bool, is_me: bool) -> void:
	# 흘리기: 맞기 직전 parry_window 안에 받기를 눌렀다
	if def.guard and (time - def.guard_at) <= t.parry_window:
		att.st = STAG
		att.stag = t.stagger
		if not is_me:
			parries += 1
		parried.emit(not is_me)
		return
	if def.guard:
		if not is_me:
			# 상대가 내 받기를 쳤다: 몸은 안전, 내 칼에 상처
			blocks += 1
			blocked.emit(true, heavy)
			scarred.emit(sword.add_scar(rng, t, &"bend" if heavy else &"nick"))
			if heavy and not sword.has_inlay(&"iron"):
				def.st = STAG
				def.stag = t.heavy_blocked_stag
				def.guard = false
				guard_broken.emit(true)
		elif heavy:
			def.st = STAG
			def.stag = t.guard_break_stag_frost if sword.has_inlay(&"frost") else t.guard_break_stag
			def.guard = false
			guard_broken.emit(false)
		else:
			blocked.emit(false, false)
		return
	var was_stag: bool = def.st == STAG
	var mult: float = (1.0 + float(sword.lv) * t.lv_dmg) if is_me else foe_data.dmg
	var dmg: float = (t.heavy_dmg if heavy else t.fast_dmg) * mult
	def.hp -= dmg
	def.flash = 1.0
	if is_me and heavy:
		def.st = STAG
		def.stag = t.heavy_hit_stag_frost if sword.has_inlay(&"frost") else t.heavy_hit_stag
	hit.emit(is_me, heavy, dmg, was_stag)
	if def.hp <= 0.0:
		_end(is_me)


func _end(i_won: bool) -> void:
	if over:
		return
	over = true
	win = i_won
	if i_won:
		sword.win_against(foe_data)
	ended.emit(i_won)


## 같은 시드·같은 입력이면 같은 값(테스트용 요약).
func state_hash() -> int:
	return hash([tick, snappedf(time, 0.0001), me.hp, foe.hp, String(me.st), String(foe.st), me.guard, foe.guard, sword.scars, sword.lv, rng.state, over, win])
