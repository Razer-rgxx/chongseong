class_name Mob
extends RefCounted
## 길에 있는 졸개(검객이 아니다: 검도 기술도 대가도 없다). 두 가지:
##   grunt 검 그림자 졸개: 땅·발판 위를 걷다가 가까우면 칼을 치켜들고(예고) 벤다.
##   wisp  떠도는 검: 공중에 떠 있다가 가까우면 빛을 모으고(예고) 내게 날아와 찌른다.
## 결투장의 졸개 무리(보스 검객 앞에 몰려온다, SOLDIERS):
##   spear  창병: 긴 창으로 멀리서 한 번 크게 찌른다(예고가 길다).
##   twin   쌍검: 빠르게 붙어서 두 번 연달아 벤다.
##   archer 궁수: 거리를 두고 활을 당겼다가(예고) 화살을 쏜다(Battle이 화살을 날린다: fire).
## 성문 무리(성문 지키기에 섞여 온다):
##   shield 방패병: 앞에서 오는 베기·탄은 방패로 막는다(guard). 휘두르는 동안·기절·뒤·폭발은 막지 못한다.
##   brute  거인: 아주 단단하고 맞아도 멈추지 않는다(armor). 느리지만 한 방이 크다(성문·벽에도).
##   bomber 폭탄병: 빠르게 달려와 심지에 불을 붙이고(예고) 터진다(blast, 둘레 모두). 터지기 전에 쓰러뜨리면 그만.
##   shaman 주술사: 거리를 두고 주문을 외워(예고) 둘레 졸개의 체력을 채운다(heal, Battle: fire).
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
const COINS: Dictionary = {"grunt": 3, "wisp": 2, "spear": 3, "twin": 3, "archer": 3, "shield": 4, "brute": 6, "bomber": 2, "shaman": 4}
## 졸개 무리. reach 닿는 거리 · windup 예고 · strike 휘두름 전체 · hits 맞는 구간들 [[from, to], ...]
## keep 궁수가 두려는 거리 [가깝게, 멀게].
const SOLDIERS: Dictionary = {
	"spear": {"name": "창병", "hp": 4, "speed": 1.0, "reach": 96.0, "windup": 32, "strike": 18, "hits": [[4, 10]], "dmg": 2, "knock": 4.5, "rest": 55, "sight": 520.0},
	"twin": {"name": "쌍검", "hp": 3, "speed": 1.7, "reach": 32.0, "windup": 14, "strike": 24, "hits": [[3, 7], [13, 17]], "dmg": 1, "knock": 2.0, "rest": 40, "sight": 520.0},
	"archer": {"name": "궁수", "hp": 3, "speed": 1.2, "reach": 0.0, "windup": 44, "strike": 16, "hits": [], "dmg": 2, "knock": 3.0, "rest": 64, "sight": 700.0, "keep": [170.0, 300.0]},
	"shield": {"name": "방패병", "hp": 6, "speed": 0.8, "reach": 34.0, "windup": 30, "strike": 16, "hits": [[4, 9]], "dmg": 2, "knock": 3.0, "rest": 50, "sight": 520.0, "guard": true},
	"brute": {"name": "거인", "hp": 14, "speed": 0.6, "reach": 50.0, "windup": 48, "strike": 22, "hits": [[6, 12]], "dmg": 4, "knock": 7.0, "rest": 70, "sight": 520.0, "armor": true},
	"bomber": {"name": "폭탄병", "hp": 2, "speed": 2.2, "reach": 28.0, "windup": 40, "strike": 2, "hits": [[1, 1]], "dmg": 4, "knock": 5.0, "rest": 0, "sight": 620.0, "blast": 70.0},
	"shaman": {"name": "주술사", "hp": 4, "speed": 1.0, "reach": 0.0, "windup": 60, "strike": 20, "hits": [], "dmg": 0, "knock": 0.0, "rest": 70, "sight": 700.0, "keep": [200.0, 340.0], "heal": 2, "aura": 200.0},
}
const ARROW_SPEED: float = 5.5

var id: int = 0
var kind: String = "grunt"
var x: float = 0.0
var y: float = 0.0
var home_y: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
var face: int = -1
var hp: int = 3
## 채울 수 있는 끝(주술사). 무리 체력 덧셈도 같이 올린다(add_hp).
var max_hp: int = 3
## idle, walk, windup, slash, dash, rest, hurt, stun, dead
var state: String = "idle"
var state_t: int = 0
var iframe_t: int = 0
var stun_t: int = 0
var hit_done: bool = false
var rest_t: int = 0
## 궁수: 이번 틱에 화살을 놓았다(Battle이 읽고 끈다).
var fire: bool = false
## 결투장 벽(Battle이 넣는다): 궁수가 벽에 몰리면 물러서지 않고 쏜다.
var wall_l: float = -INF
var wall_r: float = INF
## 바이옴 버릇(Biome): 터지기까지 남은 틱(burst)·다시 일어나기까지 남은 틱(revive). 없으면 -1.
var fuse_t: int = -1
var revive_t: int = -1
var revived: bool = false
## 성문 지키기(Defense): 가는 곳(막는 것의 앞면 x, 없으면 -INF)과 그 자리(-1 = 성문).
## 내가 AGGRO 안에 없으면 나 대신 그곳을 친다. at_goal = 이번 휘두름은 막는 것을 친다.
var goal: float = -INF
var goal_slot: int = -1
var at_goal: bool = false


func _init(p_id: int, p_kind: String, p_x: float, p_y: float) -> void:
	id = p_id
	kind = p_kind
	x = p_x
	y = p_y
	home_y = p_y
	hp = WISP_HP if kind == "wisp" else GRUNT_HP
	if SOLDIERS.has(kind):
		hp = int(SOLDIERS[kind]["hp"])
	max_hp = hp


## 무리가 단단해진다(체력과 끝을 같이).
func add_hp(n: int) -> void:
	hp += n
	max_hp += n


## 방패병: 이쪽(dir = 맞아서 밀리는 쪽)에서 온 것을 막는가. 앞(보는 쪽)에서 오면 dir == -face.
## 휘두르는 중·기절 중에는 막지 못한다.
func guards(dir: int) -> bool:
	if not bool(spec().get("guard", false)) or not alive():
		return false
	if state == "windup" or state == "slash" or stun_t > 0:
		return false
	return dir == -face


func soldier() -> bool:
	return SOLDIERS.has(kind)


func spec() -> Dictionary:
	return SOLDIERS.get(kind, {})


func alive() -> bool:
	return hp > 0


## 쓰러졌지만 아직 끝나지 않았다(터지기 전·다시 일어나기 전): 무리가 끝난 걸로 치지 않는다.
func pending() -> bool:
	return fuse_t > 0 or revive_t > 0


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
	if soldier():
		if state != "slash":
			return false
		for w: Array in spec()["hits"]:
			if state_t >= int(w[0]) and state_t <= int(w[1]):
				return true
		return false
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
	elif soldier():
		_soldier(dx, dy, me, rng)
	else:
		_wisp(dx, dy, me)


## 졸개 무리: 다가가서(궁수는 거리를 두고) 예고 → 휘두름(궁수는 쏨) → 쉼.
func _soldier(dx: float, dy: float, me: Fighter, rng: RandomNumberGenerator) -> void:
	var sp: Dictionary = spec()
	match state:
		"windup":
			if state_t >= int(sp["windup"]):
				set_state("slash")
				hit_done = false
				if sp.has("keep"):
					fire = true
			return
		"slash":
			# 쌍검: 두 번째 맞는 구간 앞에서 다시 맞을 수 있게
			var hits: Array = sp["hits"]
			if hits.size() > 1 and state_t == int(hits[1][0]):
				hit_done = false
			if state_t >= int(sp["strike"]):
				set_state("rest")
				rest_t = int(sp["rest"]) + rng.randi_range(0, 24)
			return
		"rest":
			if state_t >= rest_t:
				set_state("idle")
			return
	at_goal = false
	if goal > -INF and (not me.alive() or absf(dx) > Defense.AGGRO or absf(dy) >= 60.0):
		# 성문 지키기: 나 대신 막는 것으로 간다
		at_goal = true
		dx = goal - x
		dy = 0.0
	elif not me.alive() or absf(dx) > float(sp["sight"]):
		if state != "idle":
			set_state("idle")
		return
	face = 1 if dx >= 0.0 else -1
	var dist: float = absf(dx)
	var move: float = 0.0
	if sp.has("keep"):
		var keep: Array = sp["keep"]
		var back_x: float = x - face * 20.0
		if dist < float(keep[0]) and back_x > wall_l and back_x < wall_r:
			move = -face
		elif dist > float(keep[1]):
			move = face
		elif absf(dy) < 60.0 or dist < float(keep[0]):
			set_state("windup")
			return
	else:
		if dist <= float(sp["reach"]) and absf(dy) < 40.0:
			set_state("windup")
			return
		move = face
	x += move * float(sp["speed"])
	if move != 0.0:
		if state != "walk":
			set_state("walk")
		# 궁수가 물러설 때도 나를 본다
	elif state != "idle":
		set_state("idle")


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
