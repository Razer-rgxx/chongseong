class_name SaveState
extends RefCounted
## user://save.json 에 남는 것: 만든 검(들고 있는 검 + 보관함), 새김 변경권, 판 밖 대가(다음 판 못 움직임, 검의 금),
## 탑 진행(층·최고 층), 동전·변경권 조각·회복약.

const PATH: String = "user://save.json"
const MAX_PENDING_STUN: int = 9
const MAX_CRACK: int = 5
## 보관함에 둘 수 있는 검 수.
const VAULT_MAX: int = 50

var sword: SwordData = null
## 보관함: 예전에 새긴 검들. 검마다 금을 같이 둔다(바꿔 들어도 대가가 지워지지 않게).
## 한 칸 = {sword: SwordData, crack}
var vault: Array[Dictionary] = []
## 새김 변경권. 처음 1개(무료)로 시작해 쓰면 0.
var tickets: int = 1
## 다음 판 시작 기절(낱말 숫자 n, 초는 RuleWords.seconds("next_fight_stun", n)).
var pending_stun: int = 0
## 기술마다 금 때문에 줄어든 세기.
var crack: Array[int] = [0, 0, 0]
var battles: int = 0
var wins: int = 0
var seed_base: int = 0
## 탑: 지금 도전할 층(1부터), 깬 가장 높은 층.
var floor_no: int = 1
var best_floor: int = 0
## 끝없는 무리: 쓰러지기 전까지 버틴 가장 많은 무리 수.
var best_waves: int = 0
## 성문 지키기: 성문이 부서지기 전까지 막은 가장 많은 무리 수.
var best_defense: int = 0
## 검의 시련(Gauntlet): 한 번에 이긴 판 수 최고, 7판 다 깬 횟수.
var trial_best: int = 0
var trial_clears: int = 0
## 턴제 결투: 한 번에 이긴 판 수 최고.
var turn_best: int = 0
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
## 꾸미기(Wardrobe): 산 것 {"cape:navy": true, …}, 입은 망토, 모은 이펙트 이름(두루마리), 두루마리를 편 수(rng)
var owned: Dictionary = {}
var cape: String = "violet"
var fx_owned: Array[String] = []
var scroll_draws: int = 0
## 검객 레벨(Level): 레벨(1부터), 이 레벨에서 모은 경험치, 받은 무료 두루마리.
var lv: int = 1
var xp: int = 0
var free_scrolls: int = 0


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


## 새 검을 든다: 들던 검(AI가 새긴 것)은 금과 함께 보관함 맨 앞에 넣고,
## 새 검은 금 없이 시작한다(다음 판 못 움직임은 몸에 남는다).
func set_sword(s: SwordData) -> void:
	if sword != null and sword.from_ai and sword != s:
		vault.push_front(_pack())
	sword = s
	crack = [0, 0, 0]


## 보관함이 꽉 차서 새로 새기면 들던 검을 둘 곳이 없다.
func vault_full() -> bool:
	return sword != null and sword.from_ai and vault.size() >= VAULT_MAX


## 보관함 i번 검을 든다: 들던 검은 그 자리에 들어간다(금은 검마다 그대로).
func equip(i: int) -> bool:
	if i < 0 or i >= vault.size():
		return false
	var e: Dictionary = vault[i]
	vault.remove_at(i)
	if sword != null and sword.from_ai:
		vault.insert(i, _pack())
	sword = e["sword"]
	crack = _ints3(e.get("crack"), 0)
	return true


func _pack() -> Dictionary:
	return {"sword": sword, "crack": Array(crack)}


func to_dict() -> Dictionary:
	return {
		"version": 1,
		"sword": sword.to_dict() if sword != null else null,
		"vault": _vault_dicts(),
		"tickets": tickets,
		"pending_stun": pending_stun,
		"crack": Array(crack),
		"battles": battles,
		"wins": wins,
		"seed_base": seed_base,
		"floor": floor_no,
		"best_floor": best_floor,
		"best_waves": best_waves,
		"best_defense": best_defense,
		"trial_best": trial_best,
		"trial_clears": trial_clears,
		"turn_best": turn_best,
		"coins": coins,
		"shards": shards,
		"potions": potions,
		"codex": codex.duplicate(true),
		"records": records.duplicate(),
		"achieved": achieved.duplicate(),
		"owned": owned.keys(),
		"cape": cape,
		"fx_owned": Array(fx_owned),
		"scroll_draws": scroll_draws,
		"lv": lv,
		"xp": xp,
		"free_scrolls": free_scrolls,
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
			s.vault.append({"sword": SwordData.from_dict(vd["sword"]), "crack": Array(_ints3(vd.get("crack"), 0))})
	s.tickets = maxi(0, int(d.get("tickets", 1)))
	s.pending_stun = clampi(int(d.get("pending_stun", 0)), 0, MAX_PENDING_STUN)
	s.crack = _ints3(d.get("crack"), 0)
	s.battles = int(d.get("battles", 0))
	s.wins = int(d.get("wins", 0))
	s.seed_base = int(d.get("seed_base", 0))
	s.floor_no = maxi(1, int(d.get("floor", 1)))
	s.best_floor = maxi(0, int(d.get("best_floor", 0)))
	s.best_waves = maxi(0, int(d.get("best_waves", 0)))
	s.best_defense = maxi(0, int(d.get("best_defense", 0)))
	s.trial_best = clampi(int(d.get("trial_best", 0)), 0, Gauntlet.ROUNDS)
	s.trial_clears = maxi(0, int(d.get("trial_clears", 0)))
	s.turn_best = maxi(0, int(d.get("turn_best", 0)))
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
	s.lv = clampi(int(d.get("lv", 1)), 1, Level.MAX_LV)
	s.xp = clampi(int(d.get("xp", 0)), 0, Level.need(s.lv) - 1)
	s.free_scrolls = maxi(0, int(d.get("free_scrolls", 0)))
	# 꾸미기: 값을 알 수 있는 것만
	if typeof(d.get("owned")) == TYPE_ARRAY:
		for k: Variant in d["owned"]:
			if typeof(k) == TYPE_STRING and Wardrobe.price(k) >= 0:
				s.owned[k] = true
	s.cape = String(d.get("cape", "violet")) if typeof(d.get("cape")) == TYPE_STRING else "violet"
	if not Wardrobe.owned(s, "cape:" + s.cape):
		s.cape = "violet"
	if typeof(d.get("fx_owned")) == TYPE_ARRAY:
		for nm: Variant in d["fx_owned"]:
			if typeof(nm) == TYPE_STRING and FxCatalog.name_of(FxCatalog.find(nm)) == nm and not s.fx_owned.has(nm) and s.fx_owned.size() < Wardrobe.MAX_OWNED_FX:
				s.fx_owned.append(nm)
	s.scroll_draws = maxi(0, int(d.get("scroll_draws", 0)))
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
