class_name StageLayout
extends RefCounted
## 탑 한 층의 판: 왼쪽에서 출발해 구덩이를 뛰어넘고 발판에 올라 졸개를 베며 오른쪽 끝 결투장(문 너머)으로 간다.
## 층과 시드로 정해진다(같은 층·시드 → 같은 판). 좌표는 Battle과 같다: x는 오른쪽, y는 땅(0)에서 위가 -.
##
## 점프 높이 약 53칸, 걸어서 뛰면 약 69칸을 넘는다: 구덩이는 40~60칸, 발판은 땅 위 40칸, 그 위 발판은 80칸.

const START_X: float = 90.0
const ARENA_LEN: float = 1100.0
const PIT_MIN: float = 40.0
const PIT_MAX: float = 60.0
const PLAT_LOW: float = -40.0
const PLAT_HIGH: float = -80.0

var floor_no: int = 1
var length: float = 3000.0
## 결투장 문(이 x를 지나면 문이 닫히고 적 검객이 깨어난다).
var gate_x: float = 0.0
var boss_x: float = 0.0
## [{x0, x1}] 땅이 없는 곳.
var pits: Array[Dictionary] = []
## [{x0, x1, y}] 위에서만 밟히는 발판(y < 0).
var platforms: Array[Dictionary] = []
## [{kind: "grunt"|"wisp", x, y}]
var mobs: Array[Dictionary] = []
## [{x, y}] 줍는 동전.
var coins: Array[Dictionary] = []


static func make(p_floor: int, p_seed: int) -> StageLayout:
	var L: StageLayout = StageLayout.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([p_floor, p_seed])
	L.floor_no = maxi(1, p_floor)
	var f: int = L.floor_no
	L.length = 2400.0 + 320.0 * mini(f, 5)
	L.gate_x = L.length - ARENA_LEN
	L.boss_x = L.length - 260.0
	var run_end: float = L.gate_x - 220.0
	# 구덩이: 360~600칸마다 하나, 층이 오를수록 넓게
	var x: float = 520.0
	while x < run_end - 120.0:
		var w: float = clampf(PIT_MIN + rng.randf_range(0.0, 12.0) + f * 2.0, PIT_MIN, PIT_MAX)
		L.pits.append({"x0": x, "x1": x + w})
		x += w + rng.randf_range(360.0, 600.0)
	# 발판: 구덩이 몇 개 위와 땅 위 몇 곳. 높은 발판 아래엔 낮은 발판을 둔다(밟고 올라가게).
	var spots: Array[float] = []
	for p: Dictionary in L.pits:
		if rng.randf() < 0.6:
			spots.append((float(p["x0"]) + float(p["x1"])) * 0.5)
	var gx: float = 380.0
	while gx < run_end:
		if rng.randf() < 0.45:
			spots.append(gx + rng.randf_range(0.0, 200.0))
		gx += 420.0
	spots.sort()
	var last_x1: float = -1e9
	for cx: float in spots:
		var w: float = rng.randf_range(110.0, 170.0)
		if cx - w * 0.5 < last_x1 + 60.0 or cx + w * 0.5 > run_end:
			continue
		var low: Dictionary = {"x0": cx - w * 0.5, "x1": cx + w * 0.5, "y": PLAT_LOW}
		L.platforms.append(low)
		last_x1 = float(low["x1"])
		var top_y: float = PLAT_LOW
		if rng.randf() < 0.4 and cx + w * 0.5 + 100.0 < run_end:
			var hi: Dictionary = {"x0": cx + w * 0.25, "x1": cx + w * 0.25 + 120.0, "y": PLAT_HIGH}
			L.platforms.append(hi)
			last_x1 = float(hi["x1"])
			low = hi
			top_y = PLAT_HIGH
		for k: int in 3:
			var t: float = (k + 1) / 4.0
			L.coins.append({"x": lerpf(float(low["x0"]), float(low["x1"]), t), "y": top_y - 14.0})
	# 졸개: 층이 오를수록 많고, 떠도는 검이 늘어난다
	var count: int = mini(4 + f, 11)
	var wisp_share: float = clampf(0.2 + f * 0.06, 0.2, 0.5)
	for i: int in count:
		var mx: float = lerpf(560.0, run_end, (i + rng.randf_range(0.2, 0.8)) / count)
		if rng.randf() < wisp_share:
			L.mobs.append({"kind": "wisp", "x": mx, "y": -70.0})
			continue
		# 땅 위(구덩이 아니면) 또는 그 자리 발판 위
		var on: Dictionary = L.platform_at(mx, -1000.0, 0.0)
		if not on.is_empty() and rng.randf() < 0.5:
			L.mobs.append({"kind": "grunt", "x": mx, "y": float(on["y"])})
		else:
			while not L.solid_floor(mx):
				mx += 24.0
			L.mobs.append({"kind": "grunt", "x": mx, "y": 0.0})
	return L


## 땅(y = 0)이 있나(구덩이가 아니면).
func solid_floor(x: float) -> bool:
	for p: Dictionary in pits:
		if x > float(p["x0"]) and x < float(p["x1"]):
			return false
	return true


## y_from → y_to 로 내려오며 밟는 발판(없으면 빈 사전). 제일 위 것.
func platform_at(x: float, y_from: float, y_to: float) -> Dictionary:
	var best: Dictionary = {}
	for p: Dictionary in platforms:
		var py: float = p["y"]
		if x >= float(p["x0"]) and x <= float(p["x1"]) and y_from <= py + 0.01 and y_to >= py:
			if best.is_empty() or py < float(best["y"]):
				best = p
	return best


## 지금 서 있는 곳 아래에 밟을 것이 있나(땅이면 0, 발판이면 그 y, 없으면 NAN).
func support_at(x: float, y: float) -> float:
	for p: Dictionary in platforms:
		if absf(y - float(p["y"])) < 0.5 and x >= float(p["x0"]) and x <= float(p["x1"]):
			return p["y"]
	if absf(y) < 0.5 and solid_floor(x):
		return 0.0
	return NAN


## 졸개가 걷다가 떨어지지 않을 자리인가.
func walkable(x: float, y: float) -> bool:
	return not is_nan(support_at(x, y))


func to_dict() -> Dictionary:
	return {"floor": floor_no, "length": length, "gate_x": gate_x, "pits": pits, "platforms": platforms, "mobs": mobs, "coins": coins}
