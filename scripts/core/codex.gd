class_name Codex
extends RefCounted
## 도감·업적. 판이 끝나면 record()가 그 판의 기록(Battle.history)을 읽어 저장(SaveState.codex·records·achieved)에 남기고,
## 새로 이룬 업적의 보상(동전·새김 변경권)을 준다. 랜덤 없음, 판 기록만 읽는다.

## 도감에 오르는 졸개(Mob.SOLDIERS 종류)와 한 줄 소개.
const SOLDIER_DESC: Dictionary = {
	"spear": "긴 창으로 멀리서 한 번 크게 찌른다. 창을 뒤로 당기는 예고가 길어서, 그때 파고들거나 물러서면 된다.",
	"twin": "빠르게 붙어서 두 번 연달아 벤다. 예고가 짧으니 먼저 베어 끊는 게 낫다.",
	"archer": "거리를 두고 활을 쏜다. 화살은 베면 부러지고, 뛰어넘거나 굴러서 피할 수 있다.",
	"shield": "앞에서 오는 칼과 탄을 방패로 막는다. 휘두를 때 베거나, 뒤로 돌거나, 터뜨려야 한다.",
	"brute": "아주 단단하고 맞아도 멈추지 않는다. 느리지만 몽둥이 한 방이 크고 성문도 크게 부순다.",
	"bomber": "빠르게 달려와 심지에 불을 붙이고 터진다. 불이 붙은 동안 쓰러뜨리면 그만이다.",
	"shaman": "뒤에서 주문을 외워 둘레 졸개의 체력을 채운다. 먼저 쓰러뜨려야 한다.",
}

## 업적: 조건은 check()에서. reward = {"coins": n} 또는 {"tickets": n}.
const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_win", "name": "첫 승리", "desc": "보스 검객을 처음 쓰러뜨린다", "reward": {"coins": 20}},
	{"id": "floor5", "name": "다섯째 층", "desc": "5층을 깬다", "reward": {"coins": 50}},
	{"id": "floor10", "name": "열째 층", "desc": "10층을 깬다", "reward": {"tickets": 1}},
	{"id": "combo5", "name": "다섯 연타", "desc": "한 판에 5 콤보", "reward": {"coins": 30}},
	{"id": "combo10", "name": "열 연타", "desc": "한 판에 10 콤보", "reward": {"coins": 60}},
	{"id": "spin_finish", "name": "회오리 마무리", "desc": "회전 베기로 보스를 마무리한다", "reward": {"coins": 40}},
	{"id": "arrows10", "name": "화살 베는 자", "desc": "화살을 모두 10개 베어 떨어뜨린다", "reward": {"coins": 40}},
	{"id": "soldiers50", "name": "무리 사냥꾼", "desc": "졸개를 모두 50명 쓰러뜨린다", "reward": {"coins": 50}},
	{"id": "no_skill", "name": "칼만으로", "desc": "기술을 한 번도 안 쓰고 층을 깬다", "reward": {"coins": 30}},
	{"id": "close_call", "name": "아슬아슬", "desc": "체력 3 이하로 층을 깬다", "reward": {"coins": 30}},
	{"id": "flawless", "name": "상처 하나 없이", "desc": "한 번도 안 맞고 층을 깬다", "reward": {"coins": 60}},
	{"id": "vault5", "name": "검 수집가", "desc": "검을 5자루 모은다(보관함 포함)", "reward": {"coins": 30}},
	{"id": "growth_max", "name": "다 벼린 검", "desc": "한 검의 단련을 모두 끝까지 올린다", "reward": {"tickets": 1}},
	{"id": "codex_all", "name": "도감 완성", "desc": "도감의 적을 모두 한 번씩 쓰러뜨린다", "reward": {"tickets": 1}},
]
## 콤보: 다음 타가 이 틱 안에 들어가면 이어진다(화면의 콤보 수와 같다).
const COMBO_GAP: int = 60


## 도감 줄: [{id, kind("soldier"|"boss"), name, desc, sprite}] 졸개들 → 보스들(층 차례).
static func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: String in SOLDIER_DESC.keys():
		out.append({"id": "soldier_" + k, "kind": "soldier", "name": String(Mob.SOLDIERS[k]["name"]),
			"desc": String(SOLDIER_DESC[k]), "sprite": "res://assets/swordsman/soldier_%s.png" % k})
	for i: int in EnemySwords.FILES.size():
		var path: String = EnemySwords.FILES[i]
		var s: SwordData = EnemySwords.load_file(path)
		out.append({"id": file_id(path), "kind": "boss", "name": s.name if s != null else "?",
			"desc": s.desc if s != null else "", "sprite": EnemySwords.sprite_of(path)})
	return out


static func boss_id(p_floor: int) -> String:
	return file_id(EnemySwords.file_for_floor(p_floor))


static func file_id(path: String) -> String:
	return "boss_" + path.get_file().get_basename()


static func achievement(id: String) -> Dictionary:
	for a: Dictionary in ACHIEVEMENTS:
		if a["id"] == id:
			return a
	return {}


## 한 판의 기록을 센다: 콤보·벤 화살·쓰러뜨린 졸개(종류별)·쓴 기술·맞았나·마무리 베기.
static func battle_stats(b: Battle) -> Dictionary:
	var st: Dictionary = {"max_combo": 0, "arrows_cut": 0, "kills": {}, "skills": 0, "hurt": false, "finisher": "", "won": b.won, "hp": b.me.hp, "seen": {}}
	var combo: int = 0
	var last: int = -9999
	for e: Dictionary in b.history:
		var k: String = String(e["kind"])
		var who: String = String(e["who"])
		match k:
			"hurt":
				if who == "me":
					st["hurt"] = true
				elif String(e.get("by", "")) == "slash":
					combo = combo + 1 if int(e["t"]) - last <= COMBO_GAP else 1
					last = int(e["t"])
					st["max_combo"] = maxi(int(st["max_combo"]), combo)
					if who == "foe":
						st["finisher"] = String(e.get("style", ""))
				elif who == "foe":
					st["finisher"] = String(e.get("by", ""))
			"arrow_cut":
				st["arrows_cut"] = int(st["arrows_cut"]) + 1
			"mob_dead":
				var id: int = int(e.get("id", -1))
				if id >= 0 and id < b.mobs.size():
					var kind: String = b.mobs[id].kind
					st["kills"][kind] = int(st["kills"].get(kind, 0)) + 1
			"skill":
				if who == "me":
					st["skills"] = int(st["skills"]) + 1
	for m: Mob in b.mobs:
		if m.soldier():
			st["seen"]["soldier_" + m.kind] = true
	return st


## 판이 끝났을 때(Tower.finish 다음에) 부른다. 새로 이룬 업적들을 돌려주고 보상을 넣는다.
static func record(save: SaveState, b: Battle, p_floor: int) -> Array[Dictionary]:
	var st: Dictionary = battle_stats(b)
	var cx: Dictionary = save.codex
	for id: String in st["seen"]:
		_bump(cx, "seen", id, 0)
	for kind: String in st["kills"]:
		_bump(cx, "beat", "soldier_" + kind, int(st["kills"][kind]))
		_bump(cx, "seen", "soldier_" + kind, 0)
	if p_floor > 0 and b.foe_awake:
		_bump(cx, "seen", boss_id(p_floor), 0)
		if b.won:
			_bump(cx, "beat", boss_id(p_floor), 1)
	var rec: Dictionary = save.records
	rec["best_combo"] = maxi(int(rec.get("best_combo", 0)), int(st["max_combo"]))
	rec["arrows_cut"] = int(rec.get("arrows_cut", 0)) + int(st["arrows_cut"])
	var killed: int = 0
	for kind: String in st["kills"]:
		killed += int(st["kills"][kind])
	rec["soldiers"] = int(rec.get("soldiers", 0)) + killed
	if b.won:
		rec["bosses"] = int(rec.get("bosses", 0)) + 1
	return check(save, st)


## 아직 못 이룬 업적 중 이번에 이룬 것: 저장에 날짜 대신 차례 번호로 남기고 보상을 준다.
static func check(save: SaveState, st: Dictionary = {}) -> Array[Dictionary]:
	var got: Array[Dictionary] = []
	for a: Dictionary in ACHIEVEMENTS:
		var id: String = a["id"]
		if save.achieved.has(id) or not _met(save, st, id):
			continue
		save.achieved[id] = save.achieved.size() + 1
		var rw: Dictionary = a["reward"]
		save.coins += int(rw.get("coins", 0))
		save.tickets += int(rw.get("tickets", 0))
		got.append(a)
	return got


static func _met(save: SaveState, st: Dictionary, id: String) -> bool:
	var won: bool = bool(st.get("won", false))
	var rec: Dictionary = save.records
	match id:
		"first_win":
			return int(rec.get("bosses", 0)) >= 1
		"floor5":
			return save.best_floor >= 5
		"floor10":
			return save.best_floor >= 10
		"combo5":
			return int(rec.get("best_combo", 0)) >= 5
		"combo10":
			return int(rec.get("best_combo", 0)) >= 10
		"spin_finish":
			return won and String(st.get("finisher", "")) == "spin"
		"arrows10":
			return int(rec.get("arrows_cut", 0)) >= 10
		"soldiers50":
			return int(rec.get("soldiers", 0)) >= 50
		"no_skill":
			return won and int(st.get("skills", 1)) == 0
		"close_call":
			return won and int(st.get("hp", 99)) <= 3
		"flawless":
			return won and not bool(st.get("hurt", true))
		"vault5":
			return save.vault.size() + (1 if save.sword != null else 0) >= 5
		"growth_max":
			for s: SwordData in [save.sword] + save.vault.map(func(v: Dictionary) -> SwordData: return v["sword"]):
				if s != null and _maxed(s):
					return true
			return false
		"codex_all":
			for e: Dictionary in entries():
				if int((save.codex.get("beat", {}) as Dictionary).get(e["id"], 0)) <= 0:
					return false
			return true
	return false


static func _maxed(s: SwordData) -> bool:
	for t: Dictionary in Growth.TRACKS:
		if Growth.level(s, String(t["id"])) < int(t["max"]):
			return false
	return true


static func _bump(cx: Dictionary, part: String, id: String, n: int) -> void:
	if not cx.has(part):
		cx[part] = {}
	(cx[part] as Dictionary)[id] = int((cx[part] as Dictionary).get(id, 0)) + n


## 도감 화면용: 만났나 / 몇 번 쓰러뜨렸나.
static func seen(save: SaveState, id: String) -> bool:
	return (save.codex.get("seen", {}) as Dictionary).has(id) or beaten(save, id) > 0


static func beaten(save: SaveState, id: String) -> int:
	return int((save.codex.get("beat", {}) as Dictionary).get(id, 0))
