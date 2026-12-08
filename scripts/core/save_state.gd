class_name SaveState
extends RefCounted
## user://save.json 에 남는 것: 만든 검, 새김 변경권, 판 밖 대가(다음 판 못 움직임, 하루 횟수, 검의 금),
## 탑 진행(층·최고 층), 동전·변경권 조각·회복약.

const PATH: String = "user://save.json"
const MAX_PENDING_STUN: int = 5
const MAX_CRACK: int = 5

var sword: SwordData = null
## 새김 변경권. 처음 1개(무료)로 시작해 쓰면 0.
var tickets: int = 1
## 다음 판 시작 기절(낱말 숫자 n, 초는 RuleWords.seconds("next_fight_stun", n)).
var pending_stun: int = 0
## 기술마다 금 때문에 줄어든 세기.
var crack: Array[int] = [0, 0, 0]
## 하루 횟수: 날짜가 바뀌면 지운다. limit -1 = 제한 없음.
var daily_date: String = ""
var daily_uses: Array[int] = [0, 0, 0]
var daily_limits: Array[int] = [-1, -1, -1]
var battles: int = 0
var wins: int = 0
var seed_base: int = 0
## 탑: 지금 도전할 층(1부터), 깬 가장 높은 층.
var floor_no: int = 1
var best_floor: int = 0
var coins: int = 0
## 새김 변경권 조각(Tower.SHARDS_PER_TICKET개면 변경권 1장).
var shards: int = 0
var potions: int = 0


func _roll_date(date: String) -> void:
	if date != daily_date:
		daily_date = date
		daily_uses = [0, 0, 0]
		daily_limits = [-1, -1, -1]


func can_use_skill(i: int, date: String) -> bool:
	_roll_date(date)
	return daily_limits[i] < 0 or daily_uses[i] < daily_limits[i]


func uses_left(i: int, date: String) -> int:
	_roll_date(date)
	if daily_limits[i] < 0:
		return -1
	return maxi(0, daily_limits[i] - daily_uses[i])


func note_use(i: int, date: String) -> void:
	_roll_date(date)
	daily_uses[i] += 1


## 이 기술은 오늘 n번까지만(이미 쓴 것 포함).
func add_daily_limit(i: int, n: int, date: String) -> void:
	_roll_date(date)
	daily_limits[i] = n if daily_limits[i] < 0 else mini(daily_limits[i], n)


func add_next_fight_stun(n: int) -> void:
	pending_stun = mini(pending_stun + n, MAX_PENDING_STUN)


func take_pending_stun() -> int:
	var n: int = pending_stun
	pending_stun = 0
	return n


## 검에 금: 이 기술 말고 다른 기술들의 세기 -1.
func add_crack(except_i: int) -> void:
	for j: int in crack.size():
		if j != except_i:
			crack[j] = mini(crack[j] + 1, MAX_CRACK)


## 새 검을 들면 그 검에 걸린 금과 하루 횟수는 지운다(다음 판 못 움직임은 몸에 남는다).
func set_sword(s: SwordData) -> void:
	sword = s
	crack = [0, 0, 0]
	daily_uses = [0, 0, 0]
	daily_limits = [-1, -1, -1]


func to_dict() -> Dictionary:
	return {
		"version": 1,
		"sword": sword.to_dict() if sword != null else null,
		"tickets": tickets,
		"pending_stun": pending_stun,
		"crack": Array(crack),
		"daily_date": daily_date,
		"daily_uses": Array(daily_uses),
		"daily_limits": Array(daily_limits),
		"battles": battles,
		"wins": wins,
		"seed_base": seed_base,
		"floor": floor_no,
		"best_floor": best_floor,
		"coins": coins,
		"shards": shards,
		"potions": potions,
	}


static func _ints3(v: Variant, fallback: int) -> Array[int]:
	var out: Array[int] = [fallback, fallback, fallback]
	if typeof(v) == TYPE_ARRAY:
		var a: Array = v
		for i: int in mini(3, a.size()):
			out[i] = int(a[i])
	return out


static func from_dict(d: Dictionary) -> SaveState:
	var s: SaveState = SaveState.new()
	if typeof(d.get("sword")) == TYPE_DICTIONARY:
		s.sword = SwordData.from_dict(d["sword"])
	s.tickets = maxi(0, int(d.get("tickets", 1)))
	s.pending_stun = clampi(int(d.get("pending_stun", 0)), 0, MAX_PENDING_STUN)
	s.crack = _ints3(d.get("crack"), 0)
	s.daily_date = String(d.get("daily_date", ""))
	s.daily_uses = _ints3(d.get("daily_uses"), 0)
	s.daily_limits = _ints3(d.get("daily_limits"), -1)
	s.battles = int(d.get("battles", 0))
	s.wins = int(d.get("wins", 0))
	s.seed_base = int(d.get("seed_base", 0))
	s.floor_no = maxi(1, int(d.get("floor", 1)))
	s.best_floor = maxi(0, int(d.get("best_floor", 0)))
	s.coins = maxi(0, int(d.get("coins", 0)))
	s.shards = maxi(0, int(d.get("shards", 0)))
	s.potions = maxi(0, int(d.get("potions", 0)))
	return s


func save_to(path: String = PATH) -> bool:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()
	return true


## 파일이 없거나 깨졌으면 새 상태.
static func load_from(path: String = PATH) -> SaveState:
	if not FileAccess.file_exists(path):
		return SaveState.new()
	var txt: String = FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(txt)
	if typeof(data) != TYPE_DICTIONARY:
		return SaveState.new()
	return from_dict(data)
