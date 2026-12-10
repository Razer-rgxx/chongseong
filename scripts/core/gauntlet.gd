class_name Gauntlet
extends RefCounted
## 검의 시련: 목숨 3개로 적 검객과 결투를 7판 연달아 한다(졸개 없음). 지면 목숨 -1(같은 판 다시), 0이면 끝.
## 이긴 결투 뒤마다 랜덤 카드 3장 중 하나를 고른다:
##   새 기술  방금 이긴 적 검의 기술 하나(대본·대가 그대로)를 이번 시련 동안 내 4·5번째 기술로(최대 2개).
##   기술 강화 내 기술 하나를 1단계 올린다(최대 3단): 1단 위력 +30%, 2단 재사용 대기 -30%, 3단 대가 시간 -40%(단은 쌓인다).
## 판마다 적이 조금 세지고(체력·움직임), 마지막 판은 이번 시련 바이옴의 보스 검.
## 내 검(원래 기술·단련·저장)은 건드리지 않는다: 시련은 검을 베껴 쓰고, 금·다음 판 기절도 시련 안에만 남는다.
## 랜덤은 시련의 시드 rng 하나(바이옴·적 차례·카드·판 시드).

const LIVES: int = 3
const ROUNDS: int = 7
const MAX_EXTRA: int = 2
const MAX_LEVEL: int = 3
const CARDS: int = 3
const POWER_MUL: float = 1.3
const COOL_MUL: float = 0.7
const COST_MUL: float = 0.6
const LEVEL_NOTES: PackedStringArray = ["", "위력 +30%", "재사용 대기 -30%", "대가 시간 -40%"]
## 보상: 이긴 판마다 동전, 7판 다 깨면 더. 이긴 판 2개마다 변경권 조각 1(다 깨면 +1).
const COINS_PER_WIN: int = 12
const CLEAR_COINS: int = 60
const BIOMES: PackedStringArray = ["ice", "ash", "bone"]

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## 시련에서 쓰는 검(내 검을 베낀 것 + 얻은 기술).
var sword: SwordData
var lives: int = LIVES
## 지금 도전하는 판(1~7).
var round_no: int = 1
var wins: int = 0
## 기술마다 강화 단(0~3), sword.skills와 같은 차례.
var levels: Array[int] = []
## 얻은 기술이 온 적 검 이름(4·5번째 기술 차례).
var extra_from: PackedStringArray = []
## 시련 안의 금·다음 판 기절(저장에는 남기지 않는다).
var crack: Array[int] = []
var pending_stun_sec: float = 0.0
var biome: String = "ice"
## 판마다 적 검 파일(7판).
var foe_files: PackedStringArray = []
## 판마다 붙는 판 규칙(ArenaRule id).
var arena_rules: PackedStringArray = []
## 지금 고를 카드들(비었으면 고를 것 없음). 카드 = {kind: "skill"|"up", name, note, ...}
var cards: Array[Dictionary] = []
var over: bool = false
var cleared: bool = false
var _last_foe: SwordData = null


func _init(p_sword: SwordData, p_seed: int, p_crack: Array[int] = []) -> void:
	rng.seed = p_seed
	sword = SwordData.from_dict(p_sword.to_dict())
	for i: int in sword.skills.size():
		levels.append(0)
		crack.append(p_crack[i] if i < p_crack.size() else 0)
	biome = BIOMES[rng.randi_range(0, BIOMES.size() - 1)]
	# 적 검은 겹치지 않게(마지막 판 바이옴 보스 검 빼고)
	var boss: String = String(Biome.BOSS_FILES[biome])
	var pool: PackedStringArray = []
	for f: String in EnemySwords.FILES:
		if f != boss:
			pool.append(f)
	for r: int in ROUNDS - 1:
		var k: int = rng.randi_range(0, pool.size() - 1)
		foe_files.append(pool[k])
		pool.remove_at(k)
	foe_files.append(boss)
	for r: int in ROUNDS - 1:
		arena_rules.append(ArenaRule.pick(rng))
	arena_rules.append("")   # 마지막 판(보스 검)은 판 규칙 없이


## 지금 판의 판 규칙.
func arena_rule() -> String:
	return arena_rules[clampi(round_no, 1, ROUNDS) - 1]


## 이 판 적 검객의 체력·움직임 단계(판마다 조금씩 세진다).
static func foe_hp(p_round: int) -> int:
	return 24 + 4 * (clampi(p_round, 1, ROUNDS) - 1)


static func ai_level(p_round: int) -> int:
	return 2 * clampi(p_round, 1, ROUNDS) - 1


## 강화 배수: 단이 쌓인다(2단이면 1단 효과도).
static func power_mul(level: int) -> float:
	return POWER_MUL if level >= 1 else 1.0


static func cool_mul(level: int) -> float:
	return COOL_MUL if level >= 2 else 1.0


static func cost_mul(level: int) -> float:
	return COST_MUL if level >= 3 else 1.0


## 대본의 위력(상대를 때리는 damage·나를 고치는 heal의 n)에 배수를 건다. 겹친 동작까지. 적어도 1은 오른다.
## 범위 한도는 SkillScript.parse로 다시 자른다(체력 ±10/번).
static func scale_steps(steps: Array, mul: float) -> Array:
	if mul == 1.0:
		return steps
	var out: Array = steps.duplicate(true)
	_scale(out, mul)
	return SkillScript.parse(out)


static func _scale(steps: Array, mul: float) -> void:
	for s: Variant in steps:
		if typeof(s) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = s
		var op: String = String(d.get("do", ""))
		var who: String = String(d.get("who", ""))
		var hits_foe: bool = op == "damage" and who != "me"
		var heals_me: bool = op == "heal" and who != "foe"
		if (hits_foe or heals_me) and typeof(d.get("n")) in [TYPE_INT, TYPE_FLOAT]:
			var n: int = int(d["n"])
			if n > 0:
				d["n"] = maxi(n + 1, roundi(n * mul))
		for k: String in ["steps", "then", "else"]:
			if typeof(d.get(k)) == TYPE_ARRAY:
				_scale(d[k], mul)
		for k: String in ["every", "touch"]:
			if typeof(d.get(k)) == TYPE_DICTIONARY and typeof((d[k] as Dictionary).get("steps")) == TYPE_ARRAY:
				_scale((d[k] as Dictionary)["steps"], mul)


func level_of(i: int) -> int:
	return levels[i] if i >= 0 and i < levels.size() else 0


## 이 판 적 검(파일이 없거나 깨졌으면 기본 검).
func foe_sword(t: WeightTable) -> SwordData:
	var s: SwordData = EnemySwords.load_file(foe_files[round_no - 1])
	if s == null:
		s = DefaultSword.make(t)
		s.name = "떠돌이의 검"
	return s


func foe_sprite() -> String:
	return EnemySwords.sprite_of(foe_files[round_no - 1])


func is_boss_round() -> bool:
	return round_no == ROUNDS


## 이 판 결투를 만든다(판 시드는 시련 rng에서).
func make_battle(save: SaveState, date: String, t: WeightTable) -> Battle:
	return Battle.new(sword, save, rng.randi(), date, foe_sword(t), null, 0, false, self)


## 결투 하나가 끝남. 이기면 다음 판(카드를 뽑는다), 지면 목숨 -1(같은 판 다시).
func finish_duel(won: bool, t: WeightTable) -> void:
	if over:
		return
	cards = []
	if won:
		_last_foe = foe_sword(t)
		wins += 1
		if wins >= ROUNDS:
			over = true
			cleared = true
			return
		round_no += 1
		cards = draw_cards()
	else:
		lives -= 1
		if lives <= 0:
			over = true


## 카드 3장(서로 다른 것): 방금 이긴 적 검의 기술(아직 2개 안 얻었으면)과 3단이 아닌 내 기술 강화 중에서.
func draw_cards() -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	if _last_foe != null and extra_from.size() < MAX_EXTRA:
		for k: int in _last_foe.skills.size():
			var sk: SwordData.Skill = _last_foe.skills[k]
			if _has_extra(_last_foe.name, sk.name):
				continue
			pool.append({"kind": "skill", "foe": _last_foe.name, "k": k, "name": sk.name, "skill": sk,
				"note": "%s의 기술을 이번 시련 동안 %d번째 기술로" % [_last_foe.name, sword.skills.size() + 1]})
	for i: int in sword.skills.size():
		if levels[i] < MAX_LEVEL:
			pool.append({"kind": "up", "slot": i, "name": sword.skills[i].name, "level": levels[i] + 1,
				"note": LEVEL_NOTES[levels[i] + 1]})
	# 시련 rng로 섞어 앞에서 3장(Array.shuffle은 시드 밖 랜덤이라 쓰지 않는다)
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Dictionary = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool.slice(0, CARDS)


func _has_extra(foe_name: String, skill_name: String) -> bool:
	for i: int in extra_from.size():
		if extra_from[i] == foe_name and sword.skills[3 + i].name == skill_name:
			return true
	return false


## 카드 i번을 고른다.
func pick(i: int) -> bool:
	if i < 0 or i >= cards.size():
		return false
	var c: Dictionary = cards[i]
	if String(c["kind"]) == "skill":
		var sk: SwordData.Skill = SwordData.Skill.from_dict((c["skill"] as SwordData.Skill).to_dict())
		sword.skills.append(sk)
		levels.append(0)
		crack.append(0)
		extra_from.append(String(c["foe"]))
	else:
		var s: int = int(c["slot"])
		levels[s] = mini(levels[s] + 1, MAX_LEVEL)
	cards = []
	return true


## 시련 안 판 밖 대가.
func add_stun_sec(sec: float) -> void:
	pending_stun_sec = minf(pending_stun_sec + sec, RuleWords.seconds("next_fight_stun", SaveState.MAX_PENDING_STUN))


func take_stun_sec() -> float:
	var s: float = pending_stun_sec
	pending_stun_sec = 0.0
	return s


func add_crack(except_i: int) -> void:
	for j: int in crack.size():
		if j != except_i:
			crack[j] = mini(crack[j] + 1, SaveState.MAX_CRACK)


## 시련이 끝났을 때 저장에 넣는다: 기록(이긴 판 수 최고·다 깬 횟수), 동전, 변경권 조각. 돌려주는 것은 화면용.
func finish(save: SaveState) -> Dictionary:
	var out: Dictionary = {"wins": wins, "cleared": cleared, "coins": 0, "shards": 0, "ticket": 0, "new_best": false}
	if wins > save.trial_best:
		save.trial_best = wins
		out["new_best"] = true
	if cleared:
		save.trial_clears += 1
	var coins: int = wins * COINS_PER_WIN + (CLEAR_COINS if cleared else 0)
	save.coins += coins
	out["coins"] = coins
	var sh: int = wins / 2 + (1 if cleared else 0)
	save.shards += sh
	out["shards"] = sh
	while save.shards >= Tower.SHARDS_PER_TICKET:
		save.shards -= Tower.SHARDS_PER_TICKET
		save.tickets += 1
		out["ticket"] = int(out["ticket"]) + 1
	return out
