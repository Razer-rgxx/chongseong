class_name TurnDuel
extends RefCounted
## 턴제 결투(새 모드): 매 턴 나와 적이 몰래 행동 하나씩 고르고, 두 행동은 동시에 처리된다(적이 무엇을 할지 미리 보이지 않는다).
##   내 행동·적 행동: 베기 · 강베기 · 막기 · 구르기(나만, 두 턴 연달아 못 함) · 숨 고르기 · 기술(센 기술은 먼저 모은다)
## 상성(가위바위보): 막기 > 베기(튕겨내기: 벤 쪽 PARRY_DMG 피해, 자세 +2) · 베기 > 강베기(빠른 베기가 먼저 들어가 강베기가 끊김, 자세 +3)
##       · 강베기 > 막기(막기를 부수고 다 들어감, 막은 쪽 자세 +2). 기술은 막으면 절반. 구르기는 다 피한다.
##       모으는 중에 맞으면 기술이 끊긴다(자세 +3). 자세가 POSTURE_MAX가 되면 무너져 한 턴 쉬고 피해 2배.
## 적은 내 버릇(최근 행동)을 읽어 그걸 이기는 쪽으로 조금 기울지만, 고르는 건 랜덤이다.
## 기술은 세기 시험 값(예전 효과 낱말은 그 숫자)을 턴 효과로 바꾼다: 피해·막기·회복·묶기(턴)·즉시 승리·피하기.
## 대가도 턴으로: 기절 → 쉬는 턴, 베기·기술 금지 → 그 턴 수, 발 묶임 → 구르기 금지, 반동 → 체력.
## 규칙만(노드 없음, 60틱과 무관). 랜덤은 시드 rng 하나(적 의도·대가 고르기).

const TURN_SEC: float = 2.0
const POSTURE_MAX: int = 6
const PARRY_DMG: int = 3
const PARRY_POSTURE: int = 3
const GUARD_POSTURE: int = 2
const BREAK_POSTURE: int = 3
const REST_HEAL: int = 2
const ME_SLASH: int = 3
const ME_HEAVY: int = 4
## 적이 내 버릇을 읽는 최근 행동 수, 버릇 하나당 맞받이 무게
const HABIT_N: int = 4
const HABIT_W: float = 15.0
const ACTS: PackedStringArray = ["slash", "heavy", "guard", "roll", "rest", "skill"]
const ACT_NAMES: Dictionary = {"slash": "베기", "heavy": "강베기", "guard": "막기", "roll": "구르기", "rest": "숨 고르기",
	"skill": "기술", "charge": "모으기", "stunned": "쉼"}


class Duelist:
	extends RefCounted
	var name: String = ""
	var sword: SwordData
	var hp: int = 1
	var max_hp: int = 1
	var slash: int = ME_SLASH
	var heavy: int = 6
	var posture: int = 0
	## 남은 턴: 쉼(기절·무너짐) · 베기·기술 금지 · 구르기 금지 · 기술 재사용
	var stun: int = 0
	var no_attack: int = 0
	var no_move: int = 0
	var cd: Array[int] = []
	## 무너져서 이번 턴 피해 2배
	var broken: bool = false
	## 모으는 기술 {i, left}(없으면 빈 사전)
	var charge: Dictionary = {}
	var last: String = ""
	## 이번 턴 자세가 올랐나(안 오르면 1 내려간다), 이번 턴 모으기가 끊겼나
	var _posture_up: bool = false
	var _cut: bool = false

	func alive() -> bool:
		return hp > 0


var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var me: Duelist = Duelist.new()
var foe: Duelist = Duelist.new()
## 사다리의 몇 번째 판(1부터): 적 세기·의도 숨기기.
var stage: int = 1
var turn: int = 1
var over: bool = false
var won: bool = false
## 적이 이번 턴 할 행동 {act, i}(화면에는 안 보인다. 쉼·모으는 중은 몸으로 보인다).
var intent: Dictionary = {}
## 내 최근 행동(적이 버릇을 읽는다)
var my_recent: Array[String] = []
## 기술 금(사다리 안): 기술마다 피해 -n
var crack: Array[int] = []
## 판 밖 대가: 다음 판 시작 때 쉬는 턴(사다리가 넘겨준다).
var next_stun: int = 0
var history: Array[Dictionary] = []


func _init(p_sword: SwordData, p_foe_sword: SwordData, p_seed: int, p_stage: int = 1, p_start_stun: int = 0, p_crack: Array[int] = []) -> void:
	rng.seed = p_seed
	stage = maxi(1, p_stage)
	me.name = "나"
	me.sword = p_sword
	me.max_hp = Battle.MAX_HP + Growth.hp_bonus(p_sword)
	me.hp = me.max_hp
	me.slash = ME_SLASH
	me.heavy = ME_HEAVY
	me.stun = p_start_stun
	foe.name = p_foe_sword.name
	foe.sword = p_foe_sword
	foe.max_hp = foe_hp(stage)
	foe.hp = foe.max_hp
	foe.slash = foe_slash(stage)
	foe.heavy = foe_heavy(stage)
	for s: Duelist in [me, foe]:
		for i: int in s.sword.skills.size():
			s.cd.append(0)
	for i: int in me.sword.skills.size():
		crack.append(p_crack[i] if i < p_crack.size() else 0)
	_plan()


static func foe_hp(p_stage: int) -> int:
	return 20 + 3 * (maxi(1, p_stage) - 1)


static func foe_slash(p_stage: int) -> int:
	return 3 + (maxi(1, p_stage) - 1) / 3


static func foe_heavy(p_stage: int) -> int:
	return 6 + (maxi(1, p_stage) - 1) / 2


## 기술 하나의 턴 효과: {dmg, guard, heal, bind, win, evade, charge, cool}
static func effect_of(sk: SwordData.Skill) -> Dictionary:
	var e: Dictionary = {"dmg": 0, "guard": 0, "heal": 0, "bind": 0, "win": false, "evade": false}
	if sk.legacy():
		for x: Dictionary in sk.effects:
			var n: int = int(x["n"])
			match String(x["w"]):
				"enemy_hp":
					e["dmg"] = int(e["dmg"]) + n
				"self_hp":
					if n > 0:
						e["heal"] = int(e["heal"]) + n
				"shield":
					e["guard"] = int(e["guard"]) + 2 * n
				"enemy_skip":
					e["bind"] = int(e["bind"]) + n
				"win_now":
					e["win"] = true
				"teleport_behind":
					e["evade"] = true
	else:
		var p: Dictionary = sk.probe
		e["dmg"] = maxi(0, roundi(float(p.get("dmg", 0.0))))
		e["guard"] = maxi(0, roundi(float(p.get("guard", 0.0))))
		e["bind"] = maxi(0, roundi(float(p.get("bind", 0.0)) / 1.5))
		e["win"] = bool(p.get("win", false))
	if int(e["dmg"]) == 0 and int(e["guard"]) == 0 and int(e["heal"]) == 0 and int(e["bind"]) == 0 and not bool(e["win"]):
		e["evade"] = true   # 아무 숫자도 없는 기술(움직이기·숨기)은 이번 턴 피하기
	var cast: float = Battle.cast_sec(sk)
	e["charge"] = 2 if bool(e["win"]) else (1 if cast >= 0.6 else 0)
	e["cool"] = clampi(ceili((3.0 + Battle.skill_score(sk) * 0.45) / 3.0), 1, 6)
	return e


## 기술 효과를 짧은 글로(단추·의도 말풍선).
static func effect_text(e: Dictionary) -> String:
	var parts: PackedStringArray = []
	if bool(e["win"]):
		parts.append("즉시 승리")
	if int(e["dmg"]) > 0:
		parts.append("피해 %d" % int(e["dmg"]))
	if int(e["guard"]) > 0:
		parts.append("막기 %d" % int(e["guard"]))
	if int(e["heal"]) > 0:
		parts.append("회복 %d" % int(e["heal"]))
	if int(e["bind"]) > 0:
		parts.append("묶기 %d턴" % int(e["bind"]))
	if bool(e["evade"]):
		parts.append("피하기")
	if int(e["charge"]) > 0:
		parts.append("%d턴 모음" % int(e["charge"]))
	return " · ".join(parts)


func _eff(s: Duelist, i: int) -> Dictionary:
	var e: Dictionary = effect_of(s.sword.skills[i])
	if s == me and i < crack.size() and crack[i] > 0:
		e["dmg"] = maxi(0, int(e["dmg"]) - crack[i])
	return e


## 내가 지금 이 행동을 할 수 있나.
func can(act: String, i: int = -1) -> bool:
	if over or forced() != "":
		return false
	match act:
		"slash", "heavy":
			return me.no_attack == 0
		"guard", "rest":
			return true
		"roll":
			return me.no_move == 0 and me.last != "roll"
		"skill":
			return i >= 0 and i < me.cd.size() and me.cd[i] == 0 and me.no_attack == 0
	return false


## 이번 턴 내가 고를 수 없으면 그 까닭("stunned"·"charge"), 고를 수 있으면 "".
func forced() -> String:
	if me.stun > 0:
		return "stunned"
	if not me.charge.is_empty():
		return "charge"
	return ""


## 적 행동 고르기(턴 시작에, 몰래). 내 최근 버릇을 이기는 쪽으로 무게가 조금 더 간다:
## 자주 막으면 강베기, 자주 베면 막기, 자주 강베기면 베기. 방금 굴렀으면(이번엔 못 구른다) 강베기.
func _plan() -> void:
	intent = {}
	if over:
		return
	if foe.stun > 0:
		intent = {"act": "stunned"}
		return
	if not foe.charge.is_empty():
		intent = {"act": "skill" if int(foe.charge["left"]) <= 0 else "charge", "i": int(foe.charge["i"])}
		return
	var habit: Dictionary = {}
	for a: String in my_recent:
		habit[a] = int(habit.get(a, 0)) + 1
	var opts: Array[Dictionary] = []
	var w: Array[float] = []
	if foe.no_attack == 0:
		opts.append({"act": "slash"})
		w.append(26.0 + HABIT_W * int(habit.get("heavy", 0)) + HABIT_W * 0.5 * int(habit.get("rest", 0)))
		opts.append({"act": "heavy"})
		w.append(18.0 + stage * 1.5 + HABIT_W * int(habit.get("guard", 0)) + (10.0 if me.last == "roll" else 0.0))
		for i: int in foe.cd.size():
			if foe.cd[i] == 0:
				opts.append({"act": "skill", "i": i})
				w.append(10.0)
	opts.append({"act": "guard"})
	w.append(20.0 + HABIT_W * int(habit.get("slash", 0)))
	if foe.hp * 10 < foe.max_hp * 4:
		opts.append({"act": "rest"})
		w.append(10.0)
	intent = opts[_pick_weighted(w)]
	if intent["act"] == "skill" and int(_eff(foe, int(intent["i"]))["charge"]) > 0:
		intent = {"act": "charge", "i": int(intent["i"]), "start": true}


func _pick_weighted(w: Array[float]) -> int:
	var sum: float = 0.0
	for x: float in w:
		sum += x
	var r: float = rng.randf() * sum
	for i: int in w.size():
		r -= w[i]
		if r <= 0.0:
			return i
	return w.size() - 1


## 의도 한 개를 글로.
func intent_text(it: Dictionary) -> String:
	var a: String = it.get("act", "")
	match a:
		"slash":
			return "베기 %d" % foe.slash
		"heavy":
			return "강베기 %d" % foe.heavy
		"skill":
			var sk: SwordData.Skill = foe.sword.skills[int(it["i"])]
			return "%s — %s" % [sk.name, effect_text(_eff(foe, int(it["i"])))]
		"charge":
			var sk2: SwordData.Skill = foe.sword.skills[int(it["i"])]
			return "모으는 중: %s (치면 끊긴다)" % sk2.name
	return String(ACT_NAMES.get(a, a))


## 한 턴: 내 행동 {act, i}. 쉬거나 모으는 중이면 act는 무시된다. 일어난 일 목록을 돌려준다.
func play(act: String, i: int = -1) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	if over:
		return ev
	var mine: Dictionary = _actual(me, {"act": act, "i": i}, true)
	var theirs: Dictionary = _actual(foe, intent, false)
	ev.append({"who": "me", "kind": "act", "act": mine["act"], "i": int(mine.get("i", -1))})
	ev.append({"who": "foe", "kind": "act", "act": theirs["act"], "i": int(theirs.get("i", -1))})
	for s: Duelist in [me, foe]:
		s._posture_up = false
		s._cut = false
	# 기술 효과(피하기·막기)를 먼저 알아 둔다
	var me_e: Dictionary = _eff(me, int(mine["i"])) if mine["act"] == "skill" else {}
	var foe_e: Dictionary = _eff(foe, int(theirs["i"])) if theirs["act"] == "skill" else {}
	# 동시에: 서로의 공격을 계산하고 함께 넣는다
	var to_foe: Dictionary = _attack(me, mine, me_e, foe, theirs, foe_e)
	var to_me: Dictionary = _attack(foe, theirs, foe_e, me, mine, me_e)
	_apply(me, foe, to_foe, theirs, ev)
	_apply(foe, me, to_me, mine, ev)
	# 회복·숨 고르기
	for pair: Array in [[me, mine, me_e], [foe, theirs, foe_e]]:
		var s: Duelist = pair[0]
		var a: Dictionary = pair[1]
		var e: Dictionary = pair[2]
		if a["act"] == "rest" and s.alive():
			var h: int = mini(REST_HEAL, s.max_hp - s.hp)
			s.hp += h
			s.posture = maxi(0, s.posture - 2)
			for k: int in s.cd.size():
				s.cd[k] = maxi(0, s.cd[k] - 1)
			ev.append({"who": _who(s), "kind": "heal", "n": h})
		if a["act"] == "skill" and int(e.get("heal", 0)) > 0 and s.alive():
			var h2: int = mini(int(e["heal"]), s.max_hp - s.hp)
			s.hp += h2
			ev.append({"who": _who(s), "kind": "heal", "n": h2})
	# 기술을 쓴(또는 모으기 시작한) 쪽: 재사용 대기·대가
	for pair: Array in [[me, mine], [foe, theirs]]:
		var s: Duelist = pair[0]
		var a: Dictionary = pair[1]
		var fresh: bool = (a["act"] == "skill" and not bool(a.get("from_charge", false))) or (a["act"] == "charge" and bool(a.get("start", false)))
		if a["act"] == "skill":
			s.charge = {}
		if fresh:
			s.cd[int(a["i"])] = int(_eff(s, int(a["i"]))["cool"]) + 1
			_pay(s, int(a["i"]), ev)
	_end_turn(mine, theirs, ev)
	history.append_array(ev)
	return ev


## 실제 행동(쉼·모으기는 고른 것보다 먼저).
func _actual(s: Duelist, want: Dictionary, is_me: bool) -> Dictionary:
	if s.stun > 0:
		return {"act": "stunned", "i": -1}
	if not s.charge.is_empty():
		if int(s.charge["left"]) <= 0:
			return {"act": "skill", "i": int(s.charge["i"]), "from_charge": true}
		return {"act": "charge", "i": int(s.charge["i"])}
	var a: String = want.get("act", "guard")
	var i: int = int(want.get("i", -1))
	if is_me and not can(a, i):
		a = "guard"   # 못 하는 행동은 막기로
		i = -1
	if a == "charge":
		return {"act": "charge", "i": i, "start": true}
	if a == "skill":
		var e: Dictionary = _eff(s, i)
		if int(e["charge"]) > 0:
			return {"act": "charge", "i": i, "start": true}
	return {"act": a, "i": i}


## a가 d에게 넣는 것: {n, how, bind, win, parried, halved, missed, crushed(막기 부숨), outsped(강베기가 베기에 끊김)}
func _attack(a: Duelist, aa: Dictionary, ae: Dictionary, d: Duelist, da: Dictionary, de: Dictionary) -> Dictionary:
	var out: Dictionary = {"n": 0, "how": "", "bind": 0, "win": false, "parried": false, "halved": false, "missed": false,
		"crushed": false, "outsped": false}
	var n: int = 0
	match String(aa["act"]):
		"slash":
			n = a.slash
			out["how"] = "slash"
		"heavy":
			n = a.heavy
			out["how"] = "heavy"
		"skill":
			n = int(ae["dmg"])
			out["how"] = "skill"
			out["bind"] = int(ae["bind"])
			out["win"] = bool(ae["win"])
		_:
			return out
	if n <= 0 and int(out["bind"]) == 0 and not bool(out["win"]):
		return out
	# 강베기는 느리다: 상대가 같은 턴에 베면 베기가 먼저 들어가 강베기가 끊긴다
	if out["how"] == "heavy" and da["act"] == "slash":
		out["outsped"] = true
		out["n"] = 0
		return out
	# 피하기: 구르기, 피하기 기술
	if da["act"] == "roll" or (da["act"] == "skill" and bool(de.get("evade", false))):
		out["missed"] = true
		out["n"] = 0
		out["bind"] = 0
		out["win"] = false
		return out
	if da["act"] == "guard":
		if out["how"] == "slash":
			out["parried"] = true
			out["n"] = 0
			return out
		if out["how"] == "heavy":
			out["crushed"] = true   # 강베기는 막기를 부순다: 다 들어간다
		else:
			n = ceili(n / 2.0)
			out["halved"] = true
	if da["act"] == "skill" and int(de.get("guard", 0)) > 0:
		n = maxi(0, n - int(de["guard"]))
	if d.broken:
		n *= 2
	out["n"] = n
	return out


func _apply(a: Duelist, d: Duelist, hit: Dictionary, da: Dictionary, ev: Array[Dictionary]) -> void:
	var who: String = _who(d)
	if bool(hit["missed"]):
		ev.append({"who": who, "kind": "miss", "how": hit["how"]})
		return
	if bool(hit["parried"]):
		a.hp = maxi(0, a.hp - PARRY_DMG)
		_posture(a, PARRY_POSTURE, ev)
		ev.append({"who": who, "kind": "parry", "n": PARRY_DMG})
		return
	if bool(hit["outsped"]):
		_posture(a, BREAK_POSTURE, ev)
		ev.append({"who": _who(a), "kind": "outsped"})
		return
	if hit["how"] == "":
		return
	var n: int = int(hit["n"])
	if n > 0:
		d.hp = maxi(0, d.hp - n)
		ev.append({"who": who, "kind": "hit", "n": n, "how": hit["how"], "halved": hit["halved"], "crushed": hit["crushed"], "broken": d.broken})
	if bool(hit["crushed"]):
		ev.append({"who": who, "kind": "crush"})
	if bool(hit["halved"]) or bool(hit["crushed"]):
		_posture(d, GUARD_POSTURE, ev)
	if int(hit["bind"]) > 0 and d.alive():
		d.stun = maxi(d.stun, int(hit["bind"]) + 1)
		ev.append({"who": who, "kind": "bind", "n": int(hit["bind"])})
	if bool(hit["win"]):
		d.hp = 0
		ev.append({"who": who, "kind": "win_now"})
	# 모으는 중에 맞으면 끊긴다
	if (n > 0 or bool(hit["win"])) and da["act"] == "charge" and d.alive():
		d.charge = {}
		d._cut = true
		_posture(d, BREAK_POSTURE, ev)
		ev.append({"who": who, "kind": "interrupt"})


func _posture(s: Duelist, n: int, ev: Array[Dictionary]) -> void:
	s._posture_up = true
	s.posture += n
	if s.posture >= POSTURE_MAX and s.alive():
		s.posture = 0
		s.broken = true
		s.stun = maxi(s.stun, 2)
		s.charge = {}
		ev.append({"who": _who(s), "kind": "break"})


## 기술 대가: 후보 중 하나(rng). 기절 → 쉬는 턴, 금지 → 그 턴 수, 반동 → 체력, 판 밖 대가 → 다음 판·금.
func _pay(s: Duelist, i: int, ev: Array[Dictionary]) -> void:
	var sk: SwordData.Skill = s.sword.skills[i]
	if sk.costs.is_empty():
		return
	var cand: Array = sk.costs[rng.randi_range(0, sk.costs.size() - 1)]
	for c: Dictionary in cand:
		var w: String = c["w"]
		var n: int = int(c["n"])
		var turns: int = maxi(1, ceili(RuleWords.seconds(w, n) / TURN_SEC))
		match w:
			"stun":
				s.stun = maxi(s.stun, turns + 1)
			"no_attack":
				s.no_attack = maxi(s.no_attack, turns + 1)
			"no_move":
				s.no_move = maxi(s.no_move, turns + 1)
			"self_hp":
				s.hp = maxi(0, s.hp - n)
			"next_fight_stun":
				if s == me:
					next_stun += turns
			"sword_crack":
				if s == me and i < crack.size():
					crack[i] += n
		ev.append({"who": _who(s), "kind": "cost", "w": w, "n": n, "text": RuleWords.describe_cost(c)})


## 턴 끝: 남은 턴 줄이기, 자세 내려가기, 모으기 진행, 승패, 다음 의도.
func _end_turn(mine: Dictionary, theirs: Dictionary, ev: Array[Dictionary]) -> void:
	for pair: Array in [[me, mine], [foe, theirs]]:
		var s: Duelist = pair[0]
		var a: Dictionary = pair[1]
		if a["act"] == "charge" and s.alive() and not s._cut and not s.broken:
			if bool(a.get("start", false)):
				s.charge = {"i": int(a["i"]), "left": int(_eff(s, int(a["i"]))["charge"]) - 1}
			elif not s.charge.is_empty():
				s.charge["left"] = int(s.charge["left"]) - 1
		if a["act"] == "stunned":
			s.broken = false
		if s.stun > 0:
			s.stun -= 1
		s.no_attack = maxi(0, s.no_attack - 1)
		s.no_move = maxi(0, s.no_move - 1)
		for k: int in s.cd.size():
			s.cd[k] = maxi(0, s.cd[k] - 1)
		if not s._posture_up:
			s.posture = maxi(0, s.posture - 1)
		s.last = String(a["act"])
	if String(mine["act"]) in ["slash", "heavy", "guard", "roll", "rest", "skill"]:
		my_recent.append(String(mine["act"]))
		if my_recent.size() > HABIT_N:
			my_recent.remove_at(0)
	if not me.alive() or not foe.alive():
		over = true
		won = foe.hp <= 0 and me.alive()
		ev.append({"who": "me", "kind": "end", "won": won})
		return
	turn += 1
	_plan()


func _who(s: Duelist) -> String:
	return "me" if s == me else "foe"
