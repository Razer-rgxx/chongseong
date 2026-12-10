class_name Fighter
extends RefCounted
## 싸움판 위의 검객 하나(나 또는 적). 모든 시간은 틱(1/60초) 정수, 자리는 월드 칸.
## 움직임·판정은 Battle이 고정 틱으로 돌린다. 여기는 상태와 작은 규칙만.

const BODY_HALF: float = 8.0
const BODY_H: float = 44.0
const WALK: float = 2.0
const JUMP_V: float = -6.2
const GRAVITY: float = 0.36
const ROLL_TICKS: int = 24
const ROLL_IFRAMES: int = 16
const ROLL_SPEED: float = 4.2
const ROLL_COOLDOWN: int = 36
## 기본 베기: 휘두르기 시작 → 맞는 구간 → 끝.
const SLASH_TICKS: int = 20
const SLASH_HIT_FROM: int = 5
const SLASH_HIT_TO: int = 10
const SLASH_DMG: int = 1
## 베기 종류. 땅에서 베기를 이어 누르면 내려베기 → 가로베기 → 찌르기(콤보 끝), 공중이면 공중 베기.
## ticks 전체 · from~to 맞는 구간 · chain 이 틱부터 다음 타로 이어짐 · reach 더 닿는 칸 · h 위아래 판정
## lunge 앞으로 내딛는 빠르기(맞는 구간 끝까지) · knock 맞은 쪽 밀림 · next 다음 타("" = 끝).
const SLASHES: Dictionary = {
	"down": {"ticks": 20, "from": 5, "to": 10, "dmg": 1, "chain": 10, "reach": 0.0, "h": 36.0, "lunge": 0.0, "knock": 2.6, "next": "side"},
	"side": {"ticks": 18, "from": 4, "to": 9, "dmg": 1, "chain": 9, "reach": 6.0, "h": 40.0, "lunge": 1.6, "knock": 2.6, "next": "thrust"},
	"thrust": {"ticks": 26, "from": 6, "to": 11, "dmg": 2, "chain": 14, "reach": 14.0, "h": 30.0, "lunge": 3.4, "knock": 5.0, "next": "spin"},
	## 4타(단련으로 연다): 몸을 돌려 앞뒤를 다 벤다(both).
	"spin": {"ticks": 24, "from": 6, "to": 17, "dmg": 2, "chain": 99, "reach": 4.0, "h": 44.0, "lunge": 0.8, "knock": 4.0, "next": "", "both": true},
	"air": {"ticks": 16, "from": 3, "to": 10, "dmg": 1, "chain": 99, "reach": 0.0, "h": 56.0, "lunge": 0.0, "knock": 2.6, "next": ""},
}
## 베기를 미리 눌러 두면 이만큼(틱) 기억했다가 이어 준다.
const SLASH_BUFFER: int = 12
const HURT_TICKS: int = 14
const HURT_IFRAMES: int = 22
## 베기에 맞았을 때 무적은 짧게(콤보 다음 타가 들어가게).
const SLASH_HURT_IFRAMES: int = 6
const CAST_RECOVER: int = 16
## 베기가 맞는 순간 손(쥐는 점)이 몸 가운데서 앞으로 나간 거리(몸 그림 frames.json 베기 2번째 칸과 맞춤).
const HAND_REACH: float = 27.0

var name: String = ""
var sword: SwordData
var x: float = 0.0
var y: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
## 땅이나 발판을 밟고 있나. y는 땅(0)에서 위가 -.
var grounded: bool = true
## 마지막으로 밟은 단단한 자리(구덩이에 빠지면 여기로 돌아온다).
var safe_x: float = 0.0
var safe_y: float = 0.0
var face: int = 1
var hp: int = 20
var max_hp: int = 20

## idle, walk, jump, roll, slash, windup, cast, drink, hurt, stun, dead
var state: String = "idle"
var state_t: int = 0
var iframe_t: int = 0
var roll_cd: int = 0
var stun_t: int = 0
var no_attack_t: int = 0
var shield_t: int = 0
var cd: Array[int] = [0, 0, 0]
var skill: int = -1
var windup_ticks: int = 0
var slash_hit: bool = false
## 지금 베기 종류(SLASHES 열쇠)와 미리 눌러 둔 베기(남은 틱).
var slash_kind: String = "down"
var slash_buf: int = 0
var skill_hit: bool = false
## 그려진 날 길이(손→날 끝, 칸). 화면이 검 그림에서 재어 넣는다. 없으면(-1) 길이 단계로 어림.
var blade: float = -1.0

# ---------- 기술 대본(ScriptRunner)이 바꾸는 것 ----------
## 배수·보임: 이름 → [[값, 끝나는 틱], ...]. 끝나면 앞의 값(없으면 기본 1)으로 돌아간다.
var mods: Dictionary = {}
var no_move_t: int = 0
## 밀려남(줄어든다).
var push_vx: float = 0.0
## 대본의 move(순간이 아닌 것): 이 x로 달려간다(NAN = 없음).
var dash_x: float = NAN
var dash_speed: float = 6.0
var dash_t: int = 0
## 시간 흐름(쌓인 몫이 1을 넘을 때마다 한 걸음).
var time_acc: float = 0.0
## 이번 틱에 한 걸음도 못 갔나(시간 멈춤·턴제).
var frozen: bool = false


func _init(p_name: String, p_sword: SwordData, p_x: float, p_face: int, p_hp: int) -> void:
	name = p_name
	sword = p_sword
	x = p_x
	safe_x = p_x
	face = p_face
	hp = p_hp
	max_hp = p_hp
	# 기술 수만큼 재사용 대기 칸(검의 시련에서는 4·5번째 기술이 붙는다)
	if p_sword != null and p_sword.skills.size() > cd.size():
		cd.resize(p_sword.skills.size())
		cd.fill(0)


## 칼이 닿는 거리: 몸 가운데 → 베는 순간의 날 끝. 화면에 보이는 칼끝과 같은 자리(단련한 날 길이 포함).
func reach() -> float:
	if blade > 0.0:
		return (HAND_REACH + blade + Growth.reach_bonus(sword)) * mul("size")
	var l: int = int(sword.design.get("length", 3)) if sword else 3
	return (HAND_REACH + default_blade(l) + Growth.reach_bonus(sword)) * mul("size")


## 이 베기 다음에 이어지는 타("" = 끝). 4타 회전 베기는 단련해야 열린다.
func next_slash() -> String:
	var nxt: String = String(slash_spec()["next"])
	if nxt == "spin" and not Growth.has_combo4(sword):
		return ""
	return nxt


## 길이 단계(1~5)로 어림한 날 길이(검 그림이 없을 때, 시험용).
static func default_blade(length: int) -> float:
	return 40.0 + (clampi(length, 1, 5) - 1) * 10.0


func on_ground() -> bool:
	return grounded


func alive() -> bool:
	return hp > 0


## 몸이 묶였나(기절·맞아 비틀거림·죽음).
func locked() -> bool:
	return stun_t > 0 or state == "hurt" or state == "dead"


## 다른 동작 중인가(구르기·베기·기술).
func busy() -> bool:
	return state in ["roll", "slash", "windup", "cast", "drink"]


func can_attack() -> bool:
	return not locked() and not busy() and no_attack_t <= 0


func invulnerable() -> bool:
	return iframe_t > 0


## 배수 값(speed·gravity·time·size·visible). 대본이 안 바꿨으면 1.
func mul(field: String) -> float:
	var list: Array = mods.get(field, [])
	return float(list.back()[0]) if not list.is_empty() else 1.0


func push_mod(field: String, value: float, until: int) -> void:
	if not mods.has(field):
		mods[field] = []
	(mods[field] as Array).append([value, until])


func prune_mods(now: int) -> void:
	for k: String in mods.keys():
		mods[k] = (mods[k] as Array).filter(func(m: Array) -> bool: return int(m[1]) > now)
		if (mods[k] as Array).is_empty():
			mods.erase(k)


func visible() -> bool:
	return mul("visible") >= 0.5


func dashing() -> bool:
	return not is_nan(dash_x)


## 시간 값(틱): stun·shield·invuln·no_move·no_attack.
func timer(field: String) -> int:
	match field:
		"stun":
			return stun_t
		"shield":
			return shield_t
		"invuln":
			return iframe_t
		"no_move":
			return no_move_t
		"no_attack":
			return no_attack_t
	return 0


func set_timer(field: String, ticks: int) -> void:
	match field:
		"stun":
			stun_t = ticks
		"shield":
			shield_t = ticks
		"invuln":
			iframe_t = ticks
		"no_move":
			no_move_t = ticks
		"no_attack":
			no_attack_t = ticks


func set_state(s: String) -> void:
	if state != s:
		state = s
		state_t = 0


func slash_spec() -> Dictionary:
	return SLASHES.get(slash_kind, SLASHES["down"])


## 베기 시작(같은 베기 중이어도 처음부터: 콤보 다음 타).
func start_slash(kind: String) -> void:
	state = "slash"
	state_t = 0
	slash_kind = kind
	slash_hit = false
	slash_buf = 0


## 그림용: 지금 동작 이름과 그 동작 안의 틱.
func anim() -> Array:
	if state == "idle" and stun_t > 0:
		return ["stun", state_t]
	if state == "slash" and slash_kind != "down":
		return ["slash_" + slash_kind, state_t]
	return [state, state_t]


func to_dict() -> Dictionary:
	return {"x": snappedf(x, 0.01), "y": snappedf(y, 0.01), "hp": hp, "s": state, "t": state_t, "stun": stun_t, "cd": cd.duplicate()}
