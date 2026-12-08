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
const HURT_TICKS: int = 14
const HURT_IFRAMES: int = 22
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
var skill_hit: bool = false
## 그려진 날 길이(손→날 끝, 칸). 화면이 검 그림에서 재어 넣는다. 없으면(-1) 길이 단계로 어림.
var blade: float = -1.0


func _init(p_name: String, p_sword: SwordData, p_x: float, p_face: int, p_hp: int) -> void:
	name = p_name
	sword = p_sword
	x = p_x
	safe_x = p_x
	face = p_face
	hp = p_hp
	max_hp = p_hp


## 칼이 닿는 거리: 몸 가운데 → 베는 순간의 날 끝. 화면에 보이는 칼끝과 같은 자리.
func reach() -> float:
	if blade > 0.0:
		return HAND_REACH + blade
	var l: int = int(sword.design.get("length", 3)) if sword else 3
	return HAND_REACH + default_blade(l)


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


func set_state(s: String) -> void:
	if state != s:
		state = s
		state_t = 0


## 그림용: 지금 동작 이름과 그 동작 안의 틱.
func anim() -> Array:
	if state == "idle" and stun_t > 0:
		return ["stun", state_t]
	return [state, state_t]


func to_dict() -> Dictionary:
	return {"x": snappedf(x, 0.01), "y": snappedf(y, 0.01), "hp": hp, "s": state, "t": state_t, "stun": stun_t, "cd": cd.duplicate()}
