class_name CostFit
extends RefCounted
## 기술이 하는 일(능력)에 맞는 대가 낱말을 고른다. 대본을 훑어 능력 종류를 찾고, 종류마다 어울리는 대가를 둔다.
## 예: 이동·순간이동 → 못 걸음, 베기·공격 → 베기 금지, 막기 → 발이 묶임, 소환 → 체력을 바침, 즉시 승리 → 판 밖 대가.
## 판 안에서 끝나는 기술은 판 안 대가만 붙인다(적이 쓸 때도 대가가 실제로 걸리게).
## 랜덤을 쓰지 않는다(같은 대본이면 같은 결과).

## 능력 종류 → 어울리는 대가(앞일수록 잘 맞음).
const FIT: Dictionary = {
	"strike": ["no_attack", "self_hp", "stun"],        # 적을 때림: 팔이 저려 한동안 못 벰, 반동
	"move": ["no_move", "stun", "no_attack"],          # 이동·순간이동: 다리가 풀려 못 걸음
	"guard": ["no_move", "no_attack", "stun"],         # 막기·무적: 버티느라 발이 묶임
	"heal": ["stun", "no_move", "no_attack"],          # 회복: 숨 고르느라 멍해짐
	"control": ["stun", "no_attack", "no_move"],       # 적을 묶음·시간·판 규칙: 힘을 써서 내가 기절
	"summon": ["self_hp", "no_attack", "stun"],        # 물체를 부름: 생명력을 바침
	"buff": ["self_hp", "stun", "no_move"],             # 나를 키움·빠르게: 몸에 무리가 감
	"win": ["next_fight_stun", "sword_crack"],          # 바로 이김: 판 밖 대가만
}
## 적에게 걸면 "묶기"가 되는 값.
const BIND_FIELDS: PackedStringArray = ["stun", "no_move", "no_attack", "time", "speed", "gravity", "size", "visible"]
const GUARD_FIELDS: PackedStringArray = ["shield", "invuln"]
const BUFF_FIELDS: PackedStringArray = ["speed", "gravity", "time", "size", "visible"]


## 대본에서 능력 종류를 처음 나온 차례대로 찾는다.
static func kinds(steps: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	_walk(steps, out)
	if out.is_empty():
		out.append("strike")
	return out


static func _add(out: PackedStringArray, k: String) -> void:
	if not out.has(k):
		out.append(k)


static func _hits_foe(who: String) -> bool:
	return who == "foe" or who == "hit" or who == "both"


static func _walk(steps: Array, out: PackedStringArray) -> void:
	for x: Variant in steps:
		if typeof(x) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = x
		var who: String = String(d.get("who", ""))
		match String(d.get("do", "")):
			"damage":
				if str(d.get("n", "")) == "all" and _hits_foe(who):
					_add(out, "win")
				elif _hits_foe(who):
					_add(out, "strike")
			"heal":
				if who == "me" or who == "both":
					_add(out, "heal")
			"move":
				_add(out, "move" if who == "me" or who == "both" else "control")
			"set", "add":
				var f: String = String(d.get("field", ""))
				if who == "me":
					if GUARD_FIELDS.has(f):
						_add(out, "guard")
					elif f == "x" or f == "y" or f == "vx" or f == "vy":
						_add(out, "move")
					elif BUFF_FIELDS.has(f):
						_add(out, "buff")
				elif _hits_foe(who) or who == "it":
					if BIND_FIELDS.has(f) or f == "x" or f == "vx" or f == "y" or f == "vy":
						_add(out, "control")
			"rule":
				_add(out, "control")
			"spawn":
				_add(out, "summon")
		for k: String in ["steps", "then", "else"]:
			if typeof(d.get(k)) == TYPE_ARRAY:
				_walk(d[k], out)
		# 물체(spawn) 안에서 하는 일은 소환에 든다(따로 보지 않는다).


## 능력 종류들 → 대가 낱말(잘 맞는 차례). 종류마다 첫째 낱말부터 번갈아 모은다.
## wins면 판 밖 대가만.
static func words(ks: PackedStringArray, wins: bool) -> PackedStringArray:
	if wins:
		return PackedStringArray(FIT["win"])
	var out: PackedStringArray = []
	for r: int in 3:
		for k: String in ks:
			var lst: Array = FIT.get(k, FIT["strike"])
			if r < lst.size() and not out.has(String(lst[r])):
				out.append(String(lst[r]))
	return out


## 대본 → 어울리는 대가 낱말.
static func for_steps(steps: Array, wins: bool) -> PackedStringArray:
	return words(kinds(steps), wins)
