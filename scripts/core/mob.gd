class_name Mob
extends RefCounted
## 길에 있는 졸개(검객이 아니다: 검도 기술도 대가도 없다). 두 가지:
##   grunt 검 그림자 졸개: 땅·발판 위를 걷다가 가까우면 칼을 치켜들고(예고) 벤다.
##   wisp  떠도는 검: 공중에 떠 있다가 가까우면 빛을 모으고(예고) 내게 날아와 찌른다.
## 움직임은 Battle이 고정 틱으로 부르고, 랜덤은 Battle의 rng만 쓴다.

const GRUNT_HP: int = 3
const WISP_HP: int = 2
const GRUNT_SPEED: float = 1.1
const GRUNT_SIGHT: float = 300.0
const GRUNT_REACH: float = 34.0
const GRUNT_WINDUP: int = 26
const GRUNT_SLASH: int = 14
const GRUNT_HIT_FROM: int = 3
const GRUNT_HIT_TO: int = 7
const GRUNT_REST: int = 50
const WISP_SIGHT: float = 380.0
const WISP_STRIKE: float = 170.0
const WISP_WINDUP: int = 32
const WISP_DASH: int = 24
const WISP_DASH_SPEED: float = 5.0
const WISP_REST: int = 60
const DMG: int = 2
const HURT_TICKS: int = 12
const COINS: Dictionary = {"grunt": 3, "wisp": 2}

var id: int = 0
var kind: String = "grunt"
var x: float = 0.0
var y: float = 0.0
var home_y: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
var face: int = -1
var hp: int = 3
## idle, walk, windup, slash, dash, rest, hurt, stun, dead
var state: String = "idle"
var state_t: int = 0
var iframe_t: int = 0
var stun_t: int = 0
var hit_done: bool = false
var rest_t: int = 0


func _init(p_id: int, p_kind: String, p_x: float, p_y: float) -> void:
	id = p_id
	kind = p_kind
	x = p_x
	y = p_y
	home_y = p_y
	hp = WISP_HP if kind == "wisp" else GRUNT_HP


func alive() -> bool:
	return hp > 0


func set_state(s: String) -> void:
	if state != s:
		state = s
		state_t = 0


## 예고 중인가(화면: 칼·눈이 빛난다).
func telegraphing() -> bool:
	return state == "windup"


## 이번 틱에 몸으로 때리는가(베기 구간·돌진 중).
func striking() -> bool:
	if hit_done:
		return false
	if kind == "grunt":
		return state == "slash" and state_t >= GRUNT_HIT_FROM and state_t <= GRUNT_HIT_TO
	return state == "dash"


func to_dict() -> Dictionary:
	return {"id": id, "k": kind, "x": snappedf(x, 0.01), "y": snappedf(y, 0.01), "hp": hp, "s": state}


## 한 틱: 플레이어(나)를 보고 움직인다. layout은 걷다가 떨어지지 않게 하는 데 쓴다.
func think(me: Fighter, layout: StageLayout, rng: RandomNumberGenerator) -> void:
	state_t += 1
	iframe_t = maxi(0, iframe_t - 1)
	if not alive():
		return
	if stun_t > 0:
		stun_t -= 1
		set_state("stun")
		vx = 0.0
		if stun_t == 0:
			set_state("idle")
		return
	if state == "hurt":
		x += vx
		vx *= 0.8
		if state_t >= HURT_TICKS:
			set_state("idle")
		if kind == "grunt" and layout != null and not layout.walkable(x, y):
			x -= vx + signf(vx)
		return
	var dx: float = me.x - x
	var dy: float = me.y - y
	if kind == "grunt":
		_grunt(dx, dy, me, layout, rng)
	else:
		_wisp(dx, dy, me)


func _grunt(dx: float, dy: float, me: Fighter, layout: StageLayout, rng: RandomNumberGenerator) -> void:
	match state:
		"windup":
			if state_t >= GRUNT_WINDUP:
				set_state("slash")
				hit_done = false
			return
		"slash":
			if state_t >= GRUNT_SLASH:
				set_state("rest")
				rest_t = GRUNT_REST + rng.randi_range(0, 20)
			return
		"rest":
			if state_t >= rest_t:
				set_state("idle")
			return
	var sees: bool = me.alive() and absf(dx) < GRUNT_SIGHT and absf(dy) < 60.0
	if not sees:
		# 제자리에서 어슬렁
		if state_t > 90:
			face = -face
			state_t = 0
		var nx: float = x + face * GRUNT_SPEED * 0.5
		if layout == null or layout.walkable(nx, y):
			x = nx
			if state != "walk":
				set_state("walk")
				state_t = 1
		else:
			face = -face
		return
	face = 1 if dx >= 0.0 else -1
	if absf(dx) <= GRUNT_REACH and absf(dy) < 30.0:
		set_state("windup")
		return
	var step_x: float = x + face * GRUNT_SPEED
	if layout == null or layout.walkable(step_x, y):
		x = step_x
		if state != "walk":
			set_state("walk")
	elif state != "idle":
		set_state("idle")


func _wisp(dx: float, dy: float, me: Fighter) -> void:
	match state:
		"windup":
			if state_t >= WISP_WINDUP:
				set_state("dash")
				hit_done = false
				var d: Vector2 = Vector2(dx, dy - 20.0).normalized()
				vx = d.x * WISP_DASH_SPEED
				vy = d.y * WISP_DASH_SPEED
				face = 1 if vx >= 0.0 else -1
			return
		"dash":
			x += vx
			y = minf(y + vy, -6.0)
			if state_t >= WISP_DASH:
				set_state("rest")
				rest_t = WISP_REST
			return
		"rest":
			# 제 높이로 천천히 돌아간다
			y = lerpf(y, home_y, 0.04)
			if state_t >= rest_t:
				set_state("idle")
			return
	var bob: float = sin(state_t * 0.08) * 6.0
	var sees: bool = me.alive() and absf(dx) < WISP_SIGHT
	if not sees:
		y = home_y + bob
		return
	face = 1 if dx >= 0.0 else -1
	if Vector2(dx, dy).length() < WISP_STRIKE:
		set_state("windup")
		return
	x += face * 0.9
	y = lerpf(y, home_y + bob, 0.1)
	if state != "walk":
		set_state("walk")
