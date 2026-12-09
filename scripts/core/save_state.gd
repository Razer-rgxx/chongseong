class_name SaveState
extends RefCounted
## user://save.json 에 남는 것: 만든 검(들고 있는 검 + 보관함), 새김 변경권, 판 밖 대가(다음 판 못 움직임, 하루 횟수, 검의 금),
## 탑 진행(층·최고 층), 동전·변경권 조각·회복약.

const PATH: String = "user://save.json"
const MAX_PENDING_STUN: int = 5
const MAX_CRACK: int = 5
## 보관함에 둘 수 있는 검 수.
const VAULT_MAX: int = 50

var sword: SwordData = null
## 보관함: 예전에 새긴 검들. 검마다 금·하루 횟수를 같이 둔다(바꿔 들어도 대가가 지워지지 않게).
## 한 칸 = {sword: SwordData, crack, daily_date, daily_uses, daily_limits}
var vault: Array[Dictionary] = []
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
## 끝없는 무리: 쓰러지기 전까지 버틴 가장 많은 무리 수.
var best_waves: int = 0
var coins: int = 0
## 새김 변경권 조각(Tower.SHARDS_PER_TICKET개면 변경권 1장).
var shards: int = 0
var potions: int = 0
## 도감(Codex): {"seen": {id: 0}, "beat": {id: 쓰러뜨린 수}}
var codex: Dictionary = {}
## 쌓이는 기록: best_combo, arrows_cut, soldiers, bosses
var records: Dictionary = {}
## 이룬 업적: id → 이룬 차례(1부터)
var achieved: Dictionary = {}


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


## 새 검을 든다: 들던 검(AI가 새긴 것)은 금·하루 횟수와 함께 보관함 맨 앞에 넣고,
## 새 검은 금·하루 횟수 없이 시작한다(다음 판 못 움직임은 몸에 남는다).
func set_sword(s: SwordData) -> void:
	if sword != null and sword.from_ai and sword != s:
		vault.push_front(_pack())
	sword = s
	crack = [0, 0, 0]
	daily_uses = [0, 0, 0]
	daily_limits = [-1, -1, -1]


## 보관함이 꽉 차서 새로 새기면 들던 검을 둘 곳이 없다.
func vault_full() -> bool:
	return sword != null and sword.from_ai and vault.size() >= VAULT_MAX


## 보관함 i번 검을 든다: 들던 검은 그 자리에 들어간다(금·하루 횟수는 검마다 그대로).
func equip(i: int) -> bool:
	if i < 0 or i >= vault.size():
		return false
	var e: Dictionary = vault[i]
	vault.remove_at(i)
	if sword != null and sword.from_ai:
		vault.insert(i, _pack())
	sword = e["sword"]
	crack = _ints3(e.get("crack"), 0)
	daily_date = String(e.get("daily_date", ""))
	daily_uses = _ints3(e.get("daily_uses"), 0)
	daily_limits = _ints3(e.get("daily_limits"), -1)
	return true


func _pack() -> Dictionary:
	return {"sword": sword, "crack": Array(crack), "daily_date": daily_date,
		"daily_uses": Array(daily_uses), "daily_limits": Array(daily_limits)}


func to_dict() -> Dictionary:
	return {
		"version": 1,
		"sword": sword.to_dict() if sword != null else null,
		"vault": _vault_dicts(),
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
		"best_waves": best_waves,
		"coins": coins,
		"shards": shards,
		"potions": potions,
		"codex": codex.duplicate(true),
		"records": records.duplicate(),
		"achieved": achieved.duplicate(),
	}


func _vault_dicts() -> Array:
	var out: Array = []
	for e: Dictionary in vault:
		var d: Dictionary = e.duplicate()
		d["sword"] = (e["sword"] as SwordData).to_dict()
		out.append(d)
	return out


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
	if typeof(d.get("vault")) == TYPE_ARRAY:
		for v: Variant in d["vault"]:
			if typeof(v) != TYPE_DICTIONARY or typeof(v.get("sword")) != TYPE_DICTIONARY or s.vault.size() >= VAULT_MAX:
				continue
			var vd: Dictionary = v
			s.vault.append({"sword": SwordData.from_dict(vd["sword"]), "crack": Array(_ints3(vd.get("crack"), 0)),
				"daily_date": String(vd.get("daily_date", "")), "daily_uses": Array(_ints3(vd.get("daily_uses"), 0)),
				"daily_limits": Array(_ints3(vd.get("daily_limits"), -1))})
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
	s.best_waves = maxi(0, int(d.get("best_waves", 0)))
	s.coins = maxi(0, int(d.get("coins", 0)))
	s.shards = maxi(0, int(d.get("shards", 0)))
	s.potions = maxi(0, int(d.get("potions", 0)))
	# 도감·기록·업적: 모양이 이상한 것은 버린다
	if typeof(d.get("codex")) == TYPE_DICTIONARY:
		for part: String in ["seen", "beat"]:
			var src: Variant = (d["codex"] as Dictionary).get(part)
			if typeof(src) == TYPE_DICTIONARY:
				var clean: Dictionary = {}
				for k: Variant in src:
					var v: Variant = src[k]
					if typeof(k) == TYPE_STRING and (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT):
						clean[k] = maxi(0, int(v))
				s.codex[part] = clean
	for k: String in ["best_combo", "arrows_cut", "soldiers", "bosses"]:
		var rv: Variant = (d.get("records", {}) as Dictionary).get(k) if typeof(d.get("records")) == TYPE_DICTIONARY else null
		if typeof(rv) == TYPE_INT or typeof(rv) == TYPE_FLOAT:
			s.records[k] = maxi(0, int(rv))
	if typeof(d.get("achieved")) == TYPE_DICTIONARY:
		for k: Variant in d["achieved"]:
			if typeof(k) == TYPE_STRING and not Codex.achievement(k).is_empty():
				s.achieved[k] = int(d["achieved"][k]) if typeof(d["achieved"][k]) in [TYPE_INT, TYPE_FLOAT] else s.achieved.size() + 1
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
