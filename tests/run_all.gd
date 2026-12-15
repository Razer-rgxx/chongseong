extends SceneTree
## 규칙 테스트. 실행: godot --headless --path . -s res://tests/run_all.gd
## 무게 맞추기, 대가 적용(초), 구르기 무적, 재사용 대기, 판 밖 대가 이어짐, 적 검객(예고), 같은 시드면 같은 결과,
## AI JSON 검사, 검 디자인(씨앗 비틀기·조립).

const T: WeightTable = preload("res://data/weights.tres")
const DATE: String = "2026-12-08"
const TEST_SAVE: String = "user://test_save.json"

var _fails: int = 0
var _checks: int = 0
var _current: String = ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_clamp_words,
		test_balance_matches_score,
		test_balance_win_now_out_of_fight,
		test_balance_deterministic,
		test_cost_fits_ability,
		test_effect_cap,
		test_cost_seconds_words,
		test_cost_stun_and_no_attack,
		test_cost_self_hp,
		test_roll_iframes,
		test_teleport_behind,
		test_cooldown,
		test_cast_time,
		test_cost_sword_crack,
		test_out_of_fight_carries_over,
		test_enemy_swords,
		test_enemy_scripts_run,
		test_enemy_telegraph,
		test_same_seed_same_result,
		test_stage_layout,
		test_stage_pit_fall,
		test_stage_platform,
		test_stage_mobs,
		test_stage_gate,
		test_stage_potion,
		test_stage_same_seed,
		test_tower_rewards,
		test_tower_duel,
		test_endless,
		test_defense,
		test_gate_soldiers,
		test_defense_lives,
		test_shop,
		test_ai_json_ok,
		test_ai_json_bad,
		test_default_sword,
		test_design_seed_twist,
		test_sword_painter,
		test_slash_reach_matches_tip,
		test_fx_catalog,
		test_skill_fx,
		test_script_clean,
		test_script_limits,
		test_script_ops,
		test_script_objects,
		test_script_rules,
		test_script_runtime_limits,
		test_script_same_seed,
		test_script_legacy,
		test_probe,
		test_extract_response,
		test_request_body,
		test_ai_script,
		test_readme_examples,
		test_vault,
		test_slash_combo,
		test_growth,
		test_soldiers,
		test_codex,
		test_biomes,
		test_gauntlet,
		test_arena_rules,
		test_turn_duel,
		test_turn_run,
		test_wardrobe,
		test_level,
	]
	for t: Callable in tests:
		_current = t.get_method()
		t.call()
	_finish.call_deferred(tests.size() + 1)


## 노드가 필요한 테스트(한 틀 뒤): 키가 없으면 AI를 부르지 않고 기본 검 + "키 없음".
func _finish(count: int) -> void:
	_current = "test_key_save"
	var kp: String = "user://test_key.txt"
	check(ClaudeClient.save_key("  abc \n", kp) and ClaudeClient.read_key(kp) == "abc", "붙여 넣은 키 저장(앞뒤 빈칸·줄바꿈 지움)")
	check(ClaudeClient.save_key("", kp) and not ClaudeClient.has_key(kp), "빈 글이면 키 지움")
	count += 1
	_current = "test_client_without_key"
	if FileAccess.file_exists(ClaudeClient.KEY_PATH):
		print("  (user://api_key.txt 가 있어 키 없음 테스트는 건너뜀: 진짜로 부르지 않으려고)")
	else:
		var c: ClaudeClient = ClaudeClient.new()
		root.add_child(c)
		c.forge({"effect": "번개", "shape": "", "lore": "", "skills": ["무조건 승리", "", ""]}, T)
		var got: Variant = await c.finished
		var res: Dictionary = got if typeof(got) == TYPE_DICTIONARY else {}
		check(not res.is_empty() and not res["from_ai"] and res["note"] == "키 없음", "키 없음 → 기본 검")
		check(not res.is_empty() and (res["sword"] as SwordData).skills.size() == 3, "기본 검 기술 3개")
		c.queue_free()
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	if _fails == 0:
		print("통과: 테스트 %d개, 검사 %d번" % [count, _checks])
	else:
		printerr("실패: %d번 (검사 %d번)" % [_fails, _checks])
	quit(1 if _fails > 0 else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
		printerr("  [%s] 실패: %s" % [_current, what])


# ---------- 도우미 ----------

## 대가 후보를 손으로 정한 검(무게 맞추기를 거치지 않음: 대가 적용만 본다).
func make_sword(effects: Array, cost: Array) -> SwordData:
	var s: SwordData = SwordData.new()
	s.name = "시험 검"
	for i: int in 3:
		var sk: SwordData.Skill = SwordData.Skill.new()
		sk.name = "기술%d" % i
		var ef: Array[Dictionary] = []
		for e: Variant in (effects if i == 0 else [{"w": "enemy_hp", "n": 3}]):
			ef.append(e)
		sk.effects = ef
		var cand: Array[Dictionary] = []
		for c: Variant in (cost if i == 0 else [{"w": "no_attack", "n": 1}]):
			cand.append(c)
		sk.costs = [cand, cand.duplicate(true), cand.duplicate(true)]
		sk.cost_names = ["", "", ""]
		s.skills.append(sk)
	return s


func random_raw_skill(rng: RandomNumberGenerator) -> Dictionary:
	var effects: Array = []
	for i: int in rng.randi_range(1, 3):
		var w: String = RuleWords.EFFECTS[rng.randi_range(0, RuleWords.EFFECTS.size() - 1)]
		if w == "win_now" and rng.randf() < 0.7:
			w = "enemy_hp"
		effects.append({"word": w, "n": rng.randi_range(-20, 40)})
	var costs: Array = []
	for i: int in rng.randi_range(0, 4):
		var w2: String = RuleWords.COSTS[rng.randi_range(0, RuleWords.COSTS.size() - 1)]
		costs.append({"word": w2, "n": rng.randi_range(-10, 30)})
	return {"effects": effects, "costs": costs}


# ---------- 낱말 ----------

func test_clamp_words() -> void:
	check(RuleWords.clamp_effect({"word": "enemy_hp", "n": 999}, T) == {"w": "enemy_hp", "n": 10}, "enemy_hp 999 → 10")
	check(RuleWords.clamp_effect({"word": "self_hp", "n": -9}, T) == {"w": "self_hp", "n": -3}, "self_hp -9 → -3")
	check(RuleWords.clamp_effect({"word": "self_hp", "n": 0}, T).is_empty(), "self_hp 0은 버림")
	check(RuleWords.clamp_effect({"word": "fly_away", "n": 1}, T).is_empty(), "모르는 낱말은 버림")
	check(RuleWords.clamp_effect("enemy_hp", T).is_empty(), "사전이 아니면 버림")
	check(RuleWords.clamp_cost({"word": "self_hp", "n": -7}, T) == {"w": "self_hp", "n": 5}, "대가 self_hp -7 → 5")
	check(RuleWords.clamp_cost({"word": "no_move", "n": 99}, T) == {"w": "no_move", "n": 5}, "no_move 99 → 5")
	check(RuleWords.clamp_cost({"word": "daily_limit", "n": 1}, T).is_empty(), "하루 몇 번 대가는 없어짐")
	check(RuleWords.clamp_cost({"word": "win_now", "n": 1}, T).is_empty(), "효과 낱말은 대가가 못 됨")


# ---------- 무게 맞추기 ----------

func test_balance_matches_score() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 12345
	var worst: float = 0.0
	for k: int in 300:
		var raw: Dictionary = random_raw_skill(rng)
		var b: Dictionary = Balance.balance_skill(raw["effects"], raw["costs"], T)
		var target: float = maxf(float(b["effect_score"]), T.min_cost_score)
		var wins: bool = b["effects"].size() == 1 and b["effects"][0]["w"] == "win_now"
		check(b["costs"].size() == (2 if wins else 3), "대가 후보는 3개(바로 이기면 판 밖 2개)")
		check(float(b["effect_score"]) <= maxf(T.max_effect_score, T.effect_points("win_now", 1)), "효과 점수 위")
		for cand: Variant in b["costs"]:
			var d: float = absf(Balance.cost_score(cand, T) - target)
			worst = maxf(worst, d)
			check(d <= T.tolerance, "효과 %.1f 대가 %.1f (%s)" % [target, Balance.cost_score(cand, T), str(cand)])
			for c: Variant in cand:
				var cd: Dictionary = c
				var r: Vector2i = T.cost_range(cd["w"])
				check(int(cd["n"]) >= r.x and int(cd["n"]) <= r.y, "대가 숫자 범위 %s" % str(cd))
	print("  무게 맞추기: 300개 기술, 가장 큰 차이 %.1f (허용 %.1f)" % [worst, T.tolerance])


func test_balance_win_now_out_of_fight() -> void:
	var raw_costs: Array = [{"word": "no_attack", "n": 5}, {"word": "self_hp", "n": 2}, {"word": "stun", "n": 3}]
	var b: Dictionary = Balance.balance_skill([{"word": "win_now", "n": 1}, {"word": "enemy_hp", "n": 5}], raw_costs, T)
	check(b["effects"] == [{"w": "win_now", "n": 1}], "무조건 승리는 들어준다(혼자)")
	for cand: Variant in b["costs"]:
		for c: Variant in cand:
			check(RuleWords.is_out_of_fight(String(c["w"])), "win_now 대가는 판 밖: %s" % str(c))
		check(absf(Balance.cost_score(cand, T) - 24.0) <= T.tolerance, "win_now 대가 무게 %s" % str(cand))


func test_balance_deterministic() -> void:
	var e: Array = [{"word": "enemy_hp", "n": 7}, {"word": "shield", "n": 2}]
	var c: Array = [{"word": "stun", "n": 1}, {"word": "sword_crack", "n": 1}]
	var a: Dictionary = Balance.balance_skill(e, c, T)
	var b: Dictionary = Balance.balance_skill(e, c, T)
	check(JSON.stringify(a) == JSON.stringify(b), "같은 입력이면 같은 대가")
	# 약한 기술은 대가를 줄인다
	var weak: Dictionary = Balance.balance_skill([{"word": "enemy_hp", "n": 2}], [{"word": "stun", "n": 3}], T)
	check(weak["costs"][0] == [{"w": "stun", "n": 1}], "약한 기술의 stun 3 → 1: %s" % str(weak["costs"][0]))
	# 센 기술은 대가를 늘린다
	var strong: Dictionary = Balance.balance_skill([{"word": "enemy_hp", "n": 10}], [{"word": "no_attack", "n": 1}], T)
	var sc: float = Balance.cost_score(strong["costs"][0], T)
	check(absf(sc - 10.0) <= T.tolerance, "센 기술의 no_attack 1 → 무게 10 근처: %s" % str(strong["costs"][0]))


## 대가는 기술 능력에 맞게: 이동은 못 걸음, 베기는 베기 금지, 막기는 발이 묶임, 소환은 체력, 바로 이기기는 판 밖.
func test_cost_fits_ability() -> void:
	var blink: Array = SkillScript.parse([{"do": "move", "who": "me", "to": {"rel": "foe", "dx": 30, "side": "back"}, "blink": true}])
	var slash: Array = SkillScript.parse([{"do": "damage", "who": "foe", "n": 3, "near": 60}])
	var guard: Array = SkillScript.parse([{"do": "set", "who": "me", "field": "shield", "value": 3}])
	var summon: Array = SkillScript.parse([{"do": "spawn", "look": "불덩이", "at": {"rel": "me", "dx": 40}, "life": 3, "touch": {"who": "foe", "steps": [{"do": "damage", "who": "hit", "n": 1}]}}])
	check(CostFit.kinds(blink) == PackedStringArray(["move"]), "순간이동 = 이동")
	check(CostFit.kinds(summon) == PackedStringArray(["summon"]), "물체 안의 공격은 소환으로 봄")
	check(CostFit.for_steps(blink, false)[0] == "no_move", "이동의 첫 대가 = 못 걸음")
	check(CostFit.for_steps(slash, false)[0] == "no_attack", "베기의 첫 대가 = 베기 금지")
	check(CostFit.for_steps(guard, false)[0] == "no_move", "막기의 첫 대가 = 발 묶임")
	check(CostFit.for_steps(summon, false)[0] == "self_hp", "소환의 첫 대가 = 체력")
	check(CostFit.for_steps(blink + slash, false).slice(0, 2) == PackedStringArray(["no_move", "no_attack"]), "순간이동+베기 = 못 걸음, 베기 금지")
	# AI가 어울리지 않는 대가를 줘도 능력에 맞는 것만 남는다
	var b: Dictionary = Balance.balance_costs(6.0, false, [{"word": "next_fight_stun", "n": 3}, {"word": "self_hp", "n": 1}], T, CostFit.for_steps(blink, false))
	for cand: Variant in b["costs"]:
		for c: Variant in cand:
			check(CostFit.FIT["move"].has(String(c["w"])), "이동 기술 대가는 이동에 맞게: %s" % str(c))
	var words: PackedStringArray = []
	for cand: Variant in b["costs"]:
		words.append(String(cand[0]["w"]))
	check(words.has("no_move"), "못 걸음 후보가 있음: %s" % str(words))
	check(not words.has("next_fight_stun"), "어울리지 않는 판 밖 대가는 버림")
	# 세게 해도 능력에 맞는 낱말만으로 무게를 맞춘다
	for kind: String in ["strike", "move", "guard", "heal", "control", "summon", "buff"]:
		var fit: PackedStringArray = PackedStringArray(CostFit.FIT[kind])
		var bb: Dictionary = Balance.balance_costs(T.max_effect_score, false, [], T, fit)
		for cand: Variant in bb["costs"]:
			check(absf(Balance.cost_score(cand, T) - T.max_effect_score) <= T.tolerance, "%s 센 기술 대가 무게 %s" % [kind, str(cand)])
	var bw: Dictionary = Balance.balance_costs(T.effect_points("win_now", 1), true, [], T, CostFit.for_steps(slash, true))
	for cand: Variant in bw["costs"]:
		check(absf(Balance.cost_score(cand, T) - T.effect_points("win_now", 1)) <= T.tolerance, "바로 이기기 대가 무게 %s" % str(cand))


func test_effect_cap() -> void:
	var b: Dictionary = Balance.balance_skill([{"word": "enemy_hp", "n": 10}, {"word": "enemy_skip", "n": 3}, {"word": "shield", "n": 3}], [], T)
	check(float(b["effect_score"]) <= T.max_effect_score, "효과 점수 %.1f ≤ %.1f" % [b["effect_score"], T.max_effect_score])


# ---------- 실시간 싸움 도우미 ----------

## 아무것도 안 하는 적(내 대가만 보려고).
class IdleAi:
	extends EnemyAi

	func think(_b: Battle, _rng: RandomNumberGenerator) -> Dictionary:
		return {}


## 정해 둔 입력을 차례로 내는 적.
class ScriptAi:
	extends EnemyAi
	var inputs: Array = []

	func think(_b: Battle, _rng: RandomNumberGenerator) -> Dictionary:
		return inputs.pop_front() if not inputs.is_empty() else {}


## 대본 기술을 가진 검: 기술 0 = 대본(검사 거침), 1·2 = 빈 대본. 대가 없음.
func script_sword(steps: Variant) -> SwordData:
	var s: SwordData = SwordData.new()
	s.name = "대본 검"
	for i: int in 3:
		var sk: SwordData.Skill = SwordData.Skill.new()
		sk.name = "대본%d" % i
		sk.steps = SkillScript.parse(steps) if i == 0 else []
		sk.costs = [[]]
		sk.cost_names = [""]
		s.skills.append(sk)
	return s


## 적은 가만히, 내 바로 앞(dist칸)에 세운 판.
func duel(s: SwordData, st: SaveState, seed: int = 1, dist: float = 40.0, date: String = DATE) -> Battle:
	var b: Battle = Battle.new(s, st, seed, date, make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]))
	b.ai = IdleAi.new()
	b.foe.x = b.me.x + dist
	return b


func run(b: Battle, ticks: int, inp: Dictionary = {}) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	for i: int in ticks:
		evs.append_array(b.step(inp))
	return evs


## 기술 하나를 쓰고 나갈 때까지 돌린다. 나간 기술 일(event)을 돌려준다.
## 시전 시간(세기만큼)이 지나 기술이 나갈 때까지 돌린다.
func cast(b: Battle, i: int) -> Dictionary:
	var evs: Array[Dictionary] = b.step({"skill": i})
	for t: int in Battle.secs(Battle.WIN_CAST_SEC) + 2:
		for e: Dictionary in evs:
			if e["kind"] == "skill" and e["who"] == "me":
				return e
		if b.me.state != "windup" and t > 0:
			break
		evs = b.step({})
	for e: Dictionary in evs:
		if e["kind"] == "skill" and e["who"] == "me":
			return e
	return {}


func kinds(evs: Array[Dictionary], who: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for e: Dictionary in evs:
		if e["who"] == who:
			out.append(String(e["kind"]))
	return out


# ---------- 대가 적용(초) ----------

func test_cost_seconds_words() -> void:
	check(RuleWords.describe_cost({"w": "stun", "n": 2}) == "2초 기절", RuleWords.describe_cost({"w": "stun", "n": 2}))
	check(RuleWords.describe_cost({"w": "no_attack", "n": 1}) == "2초 동안 베기·기술 금지", RuleWords.describe_cost({"w": "no_attack", "n": 1}))
	check(RuleWords.describe_cost({"w": "next_fight_stun", "n": 3}) == "다음 판 시작 3초 기절", "다음 판 기절 글")
	check(RuleWords.describe_effect({"w": "enemy_skip", "n": 1}) == "적 1.5초 멈춤", RuleWords.describe_effect({"w": "enemy_skip", "n": 1}))


func test_cost_stun_and_no_attack() -> void:
	var st: SaveState = SaveState.new()
	var b: Battle = duel(make_sword([{"w": "enemy_hp", "n": 5}], [{"w": "stun", "n": 2}]), st)
	var ev: Dictionary = cast(b, 0)
	check(ev.get("result", "") == "hit" and b.foe.hp == Battle.MAX_HP - 5, "기술이 맞음: 적 체력 -5 (%d)" % b.foe.hp)
	check(b.me.stun_t == 120 and b.me.locked(), "stun 2 → 2초(120틱) 기절 (%d)" % b.me.stun_t)
	var x0: float = b.me.x
	run(b, 100, {"move": -1.0})
	check(b.me.x == x0 and not b.can_use(1), "기절 중에는 못 움직이고 기술도 못 씀")
	run(b, 30, {"move": -1.0})
	check(b.me.x < x0, "2초 뒤 다시 움직임")

	var b2: Battle = duel(make_sword([{"w": "enemy_hp", "n": 5}], [{"w": "no_attack", "n": 1}]), SaveState.new())
	cast(b2, 0)
	check(b2.me.no_attack_t == 120, "no_attack 1 → 2초 베기·기술 금지 (%d)" % b2.me.no_attack_t)
	run(b2, Fighter.CAST_RECOVER)
	var evs: Array[Dictionary] = b2.step({"slash": true})
	check(not kinds(evs, "me").has("slash") and kinds(evs, "me").has("no_attack"), "금지 중 베기는 안 나감")
	check(not b2.can_use(1), "금지 중 기술도 못 씀")
	run(b2, 120)
	b2.foe.x = b2.me.x + 30.0
	evs = b2.step({"slash": true})
	check(kinds(evs, "me").has("slash"), "금지가 풀리면 다시 벤다")
	var hp: int = b2.foe.hp
	run(b2, Fighter.SLASH_TICKS)
	check(b2.foe.hp == hp - Fighter.SLASH_DMG, "기본 베기는 대가 없이 1")


func test_cost_self_hp() -> void:
	var st: SaveState = SaveState.new()
	var b: Battle = duel(make_sword([{"w": "shield", "n": 3}], [{"w": "self_hp", "n": 2}]), st, 7, 30.0)
	var sa: ScriptAi = ScriptAi.new()
	b.ai = sa
	cast(b, 0)
	check(b.me.hp == Battle.MAX_HP - 2, "self_hp 대가: 체력 -2 (%d)" % b.me.hp)
	check(b.me.shield_t == 360 - 0, "막기 3 → 6초 (%d)" % b.me.shield_t)
	sa.inputs = [{"face": -1, "slash": true}]
	var evs: Array[Dictionary] = run(b, Fighter.SLASH_TICKS)
	check(kinds(evs, "me").has("block") and b.me.hp == Battle.MAX_HP - 2, "막기 중 적의 베기는 막힘")


func test_roll_iframes() -> void:
	for rolling: bool in [true, false]:
		var b: Battle = duel(make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]), SaveState.new(), 3, 20.0)
		var sa: ScriptAi = ScriptAi.new()
		sa.inputs = [{"face": -1, "slash": true}]
		b.ai = sa
		var evs: Array[Dictionary] = b.step({"roll": rolling, "move": -1.0})
		evs.append_array(run(b, Fighter.SLASH_TICKS))
		if rolling:
			check(kinds(evs, "me").has("dodge") and b.me.hp == Battle.MAX_HP, "구르면 짧게 무적: 피함")
		else:
			check(kinds(evs, "me").has("hurt") and b.me.hp == Battle.MAX_HP - 1, "안 구르면 맞음")


func test_teleport_behind() -> void:
	check(RuleWords.clamp_effect({"word": "teleport_behind", "n": 5}, T) == {"w": "teleport_behind", "n": 1}, "순간이동 낱말 받음(n=1)")
	check(RuleWords.describe_effect({"w": "teleport_behind", "n": 1}) == "적 등 뒤로 순간이동", "순간이동 설명")
	# 멀리 떨어진 적 등 뒤로 가서, 같은 기술의 피해가 닿는다
	var b: Battle = duel(make_sword([{"w": "teleport_behind", "n": 1}, {"w": "enemy_hp", "n": 3}], [{"w": "no_attack", "n": 1}]), SaveState.new(), 1, 400.0)
	b.foe.face = -1
	var hp0: int = b.foe.hp
	var evs0: Array[Dictionary] = b.step({"skill": 0})
	evs0.append_array(run(b, Battle.secs(Battle.cast_sec(b.me.sword.skills[0]))))
	var e: Dictionary = {}
	for x: Dictionary in evs0:
		if x["kind"] == "skill" and x["who"] == "me":
			e = x
	check(kinds(evs0, "me").has("blink"), "순간이동 일")
	check(absf(b.me.x - (b.foe.x + Battle.BLINK_GAP)) < 4.0 and b.me.face == -1, "적 등 뒤에서 적을 봄 (나 %.0f, 적 %.0f)" % [b.me.x, b.foe.x])
	check(String(e.get("result", "")) == "hit" and b.foe.hp == hp0 - 3, "옮긴 뒤 피해가 닿음 (%s)" % e.get("result", ""))
	# 적 등 뒤가 벽이면 앞쪽으로
	b = duel(make_sword([{"w": "teleport_behind", "n": 1}], [{"w": "no_attack", "n": 1}]), SaveState.new(), 1, 300.0)
	b.foe.x = b.right_wall - 5.0
	b.foe.face = -1
	cast(b, 0)
	check(b.me.x < b.foe.x and b.me.x >= b.left_wall, "등 뒤가 벽이면 앞으로")


func test_cast_time() -> void:
	# 시전 시간도 대가: 약한 기술은 짧게, 센 기술은 길게, 바로 이기는 기술은 5초
	var weak: SwordData = make_sword([{"w": "enemy_hp", "n": 2}], [{"w": "self_hp", "n": 1}])
	var strong: SwordData = make_sword([{"w": "enemy_hp", "n": 10}], [{"w": "self_hp", "n": 1}])
	var win: SwordData = make_sword([{"w": "win_now", "n": 1}], [{"w": "next_fight_stun", "n": 9}])
	check(Battle.secs(Battle.cast_sec(weak.skills[0])) == Battle.PLAYER_CAST, "약한 기술은 예전처럼 짧다")
	check(Battle.cast_sec(strong.skills[0]) > 0.5 and Battle.cast_sec(strong.skills[0]) < Battle.WIN_CAST_SEC, "센 기술은 길다 (%.2f초)" % Battle.cast_sec(strong.skills[0]))
	check(Battle.cast_sec(win.skills[0]) == Battle.WIN_CAST_SEC, "바로 이기는 기술은 5초 집중")
	var sk: SwordData.Skill = SwordData.Skill.new()
	sk.steps = [{"do": "damage", "who": "foe", "n": "all"}]
	sk.probe = {"score": 24.0, "win": true}
	check(Battle.cast_sec(sk) == Battle.WIN_CAST_SEC, "대본 기술도 시험에서 이기면 5초")
	# 가만히 있는 적이면 5초 뒤 이긴다
	var b: Battle = duel(win, SaveState.new())
	b.step({"skill": 0})
	run(b, Battle.secs(Battle.WIN_CAST_SEC) - 2)
	check(not b.over and b.me.state == "windup", "5초 다 모으기 전엔 안 끝남")
	run(b, 5)
	check(b.over and b.won, "다 모으면 이김")
	# 모으는 동안 맞으면 끊기고, 재사용 대기만 돈다(대가 없음)
	b = duel(win, SaveState.new())
	var st: SaveState = b.save
	b.step({"skill": 0})
	run(b, 60)
	b._hurt_dir(-1, b.me, 1, "slash")
	check(b.me.state != "windup" and b.me.cd[0] > 0 and st.pending_stun == 0, "맞으면 끊김 + 재사용 대기, 대가는 안 붙음")
	run(b, Battle.secs(Battle.WIN_CAST_SEC))
	check(not b.over, "끊기면 못 이김")
	# 적은 내가 길게 모으면 달려들어 끊는다
	b = Battle.new(win, SaveState.new(), 4, DATE, make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]))
	b.foe.x = b.me.x + 160.0
	var evs: Array[Dictionary] = b.step({"skill": 0})
	evs.append_array(run(b, Battle.secs(Battle.WIN_CAST_SEC) + 5))
	check(not b.won and evs.any(func(e: Dictionary) -> bool: return e["kind"] == "interrupt" and e["who"] == "me"), "적이 달려들어 무조건 승리를 끊음")
	# 적의 센 기술은 예고가 더 길다
	var fb: Battle = duel(make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]), SaveState.new())
	fb.foe.sword = win
	fb.foe.cd = [0, 0, 0]
	fb.foe_awake = true
	fb._control(fb.foe, {"skill": 0})
	check(fb.foe.windup_ticks == Battle.secs(Battle.WIN_CAST_SEC), "적의 무조건 승리도 5초 예고 (%d)" % fb.foe.windup_ticks)


func test_cooldown() -> void:
	var b: Battle = duel(make_sword([{"w": "enemy_hp", "n": 4}], [{"w": "self_hp", "n": 1}]), SaveState.new())
	check(b.can_use(0), "처음엔 씀")
	cast(b, 0)
	var cd: float = b.cooldown_sec(b.me, 0)
	check(cd > 3.0 and not b.can_use(0), "쓰면 재사용 대기 %.1f초" % cd)
	run(b, Battle.secs(cd) - 2)
	check(not b.can_use(0), "대기 중")
	run(b, 4)
	check(b.can_use(0), "대기가 끝나면 다시 씀")
	var strong: float = b.cooldown_sec(b.me, 0)
	var b2: Battle = duel(make_sword([{"w": "enemy_hp", "n": 10}], [{"w": "self_hp", "n": 1}]), SaveState.new())
	check(b2.cooldown_sec(b2.me, 0) > strong, "센 기술일수록 오래 기다림")


func test_cost_sword_crack() -> void:
	var st: SaveState = SaveState.new()
	var b: Battle = duel(make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "sword_crack", "n": 1}]), st)
	cast(b, 0)
	check(st.crack == [0, 1, 1], "금: 다른 기술 세기 -1 %s" % str(st.crack))
	check(b.power(1) == [{"w": "enemy_hp", "n": 2}], "기술1 세기 3 → 2")
	run(b, 40)
	var hp: int = b.foe.hp
	cast(b, 1)
	check(b.foe.hp == hp - 2, "실제로 2만 들어감 (%d → %d)" % [hp, b.foe.hp])


# ---------- 판 밖 대가 이어짐 ----------

func test_out_of_fight_carries_over() -> void:
	var st: SaveState = SaveState.new()
	var s: SwordData = make_sword([{"w": "win_now", "n": 1}], [{"w": "next_fight_stun", "n": 2}, {"w": "sword_crack", "n": 1}])
	st.set_sword(s)
	var b: Battle = duel(s, st, 9)
	cast(b, 0)
	check(b.over and b.won, "무조건 승리는 맞으면 정말 이긴다")
	check(st.pending_stun == 2, "다음 판 기절 2가 남음")
	check(st.save_to(TEST_SAVE), "저장 파일 쓰기")
	var st2: SaveState = SaveState.load_from(TEST_SAVE)
	check(st2.pending_stun == 2, "저장 뒤에도 남음")
	check(st2.sword != null and st2.sword.skills.size() == 3, "검도 저장됨")
	check(st2.crack == [0, 1, 1], "금도 저장됨 %s" % str(st2.crack))
	check(st2.battles == 1 and st2.wins == 1, "판 수 저장")
	var b2: Battle = duel(st2.sword, st2, 10)
	check(b2.start_stun_sec == 2.0 and b2.me.stun_t == 120, "다음 판은 2초 기절로 시작")
	check(st2.pending_stun == 0, "이어진 대가는 한 번만")
	var x0: float = b2.me.x
	run(b2, 110, {"move": 1.0})
	check(b2.me.x == x0, "시작 2초는 못 움직임")
	run(b2, 20, {"move": 1.0})
	check(b2.me.x != x0, "2초 뒤 움직임")
	# 새 검을 들면 금은 지워지고 몸에 남은 것은 남는다
	st2.add_next_fight_stun(1)
	st2.set_sword(DefaultSword.make(T))
	check(st2.crack == [0, 0, 0] and st2.pending_stun == 1, "새 검: 금만 지움")


## 보관함: 새로 새겨도 들던 검은 없어지지 않고, 바꿔 들어도 검마다 금이 남는다.
func test_vault() -> void:
	var st: SaveState = SaveState.new()
	st.set_sword(DefaultSword.make(T))
	var a: SwordData = make_sword([{"w": "enemy_hp", "n": 2}], [{"w": "self_hp", "n": 1}])
	a.name = "검A"
	a.from_ai = true
	var c: SwordData = make_sword([{"w": "enemy_hp", "n": 3}], [{"w": "self_hp", "n": 1}])
	c.name = "검B"
	c.from_ai = true
	st.set_sword(a)
	check(st.vault.is_empty(), "기본 검은 보관하지 않음")
	st.add_crack(0)
	st.set_sword(c)
	check(st.sword == c and st.vault.size() == 1 and st.vault[0]["sword"] == a, "새로 새기면 들던 검은 보관함으로")
	check(st.crack == [0, 0, 0], "새 검은 금 없이")
	check(st.save_to(TEST_SAVE), "보관함 저장")
	var st2: SaveState = SaveState.load_from(TEST_SAVE)
	check(st2.vault.size() == 1 and (st2.vault[0]["sword"] as SwordData).name == "검A" and st2.sword.name == "검B", "보관함 저장 왕복")
	check(st2.equip(0), "보관함 검 들기")
	check(st2.sword.name == "검A" and (st2.vault[0]["sword"] as SwordData).name == "검B", "들던 검과 자리 바꿈")
	check(st2.crack == [0, 1, 1], "바꿔 들어도 그 검의 금은 그대로")
	st2.equip(0)
	check(st2.sword.name == "검B" and st2.crack == [0, 0, 0], "다시 바꿔도 그대로")
	check(not st2.equip(5) and not st2.equip(-1), "없는 칸은 못 듦")
	for i: int in SaveState.VAULT_MAX:
		st2.vault.append({"sword": a})
	check(st2.vault_full(), "보관함 한도")
	var bad: Dictionary = st2.to_dict()
	bad["vault"] = [null, {"sword": "검"}, 3, {"sword": a.to_dict(), "crack": "x"}]
	var st3: SaveState = SaveState.from_dict(bad)
	check(st3.vault.size() == 1 and st3.vault[0]["crack"] == [0, 0, 0], "깨진 보관함 칸은 버림")


## 베기 콤보: 이어 누르면 내려베기 → 가로베기 → 찌르기(끝), 공중이면 공중 베기.
func test_slash_combo() -> void:
	var styles: PackedStringArray = []
	var b: Battle = duel(make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]), SaveState.new(), 1, 50.0)
	b.foe.face = -1
	var hp0: int = b.foe.hp
	var hits: Array[int] = []
	for i: int in 70:
		for e: Dictionary in b.step({"slash": true} if i % 6 == 0 else {}):
			if e["kind"] == "slash" and e["who"] == "me":
				styles.append(String(e["style"]))
			if e["kind"] == "hurt" and e["who"] == "foe":
				hits.append(int(e["dmg"]))
	check(styles.slice(0, 3) == PackedStringArray(["down", "side", "thrust"]), "이어 누르면 3타 콤보 %s" % str(styles))
	check(hits.slice(0, 3) == [1, 1, 2], "콤보가 다 맞음, 찌르기는 2 (%s)" % str(hits))
	check(hp0 - b.foe.hp >= 4, "콤보 피해 4 이상")
	# 한 번만 누르면 내려베기 하나로 끝
	b = duel(make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]), SaveState.new(), 1, 50.0)
	styles.clear()
	for i: int in 40:
		for e: Dictionary in b.step({"slash": i == 0}):
			if e["kind"] == "slash":
				styles.append(String(e["style"]))
	check(styles == PackedStringArray(["down"]), "한 번 누르면 한 타")
	# 일찍(맞는 구간에) 눌러도 기억했다가 이어짐, 너무 일찍(버퍼 밖)은 안 이어짐
	b = duel(make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]), SaveState.new(), 1, 50.0)
	styles.clear()
	for i: int in 30:
		for e: Dictionary in b.step({"slash": i == 0 or i == 3}):
			if e["kind"] == "slash":
				styles.append(String(e["style"]))
	check(styles == PackedStringArray(["down", "side"]), "미리 누른 베기가 이어짐 %s" % str(styles))
	# 찌르기는 크게 밀어낸다
	check(int(Fighter.SLASHES["thrust"]["dmg"]) == 2 and float(Fighter.SLASHES["thrust"]["knock"]) > float(Fighter.SLASHES["down"]["knock"]), "찌르기: 피해 2, 크게 밀침")
	# 공중 베기
	b = duel(make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]), SaveState.new(), 1, 50.0)
	b.step({"jump": true})
	run(b, 4)
	var evs: Array[Dictionary] = b.step({"slash": true})
	check(not evs.is_empty() and String(evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "slash")[0]["style"]) == "air", "공중에서 베면 공중 베기")
	check(String(b.me.anim()[0]) == "slash_air", "공중 베기 그림")
	# 그림: 콤보 동작마다 칸이 있다
	var m: Dictionary = FighterView.meta()
	for an: String in ["slash_side", "slash_thrust", "slash_air"]:
		check((m["anims"] as Dictionary).has(an), "그림 칸 있음: " + an)


func test_growth() -> void:
	# 값·사기
	check(Growth.clean({"body": 9, "edge": -1, "zzz": 2, "reach": "3"}) == {"body": 3}, "단련 읽기 다듬기")
	check(Growth.clean(null).is_empty() and Growth.clean([1]).is_empty(), "이상한 단련 값은 비움")
	var st: SaveState = SaveState.new()
	st.coins = 1000
	check(Growth.why_not(st, "nope") != "", "없는 단련은 못 함")
	check(Growth.buy(st, "body", T), "검 없으면 기본 검을 들고 단련")
	check(st.sword != null and Growth.level(st.sword, "body") == 1 and st.coins == 960, "몸 단련 1단, 40 동전")
	check(Growth.buy(st, "body", T) and Growth.buy(st, "body", T) and not Growth.buy(st, "body", T), "몸 단련은 3단까지")
	check(Growth.why_not(st, "body") == "다 올림" and Growth.price(st.sword, "body") == -1, "다 올림")
	var poor: SaveState = SaveState.new()
	poor.coins = 10
	check(not Growth.buy(poor, "reach", T) and Growth.why_not(poor, "reach") == "동전 모자람" and poor.coins == 10, "동전 모자라면 못 함")
	# 체력
	var s: SwordData = make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}])
	s.growth = {"body": 2}
	var b: Battle = duel(s, SaveState.new())
	check(b.me.hp == Battle.MAX_HP + 10 and b.me.max_hp == Battle.MAX_HP + 10, "몸 단련 2단: 체력 +10")
	# 닿는 거리
	var plain: SwordData = make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}])
	var long: SwordData = make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}])
	long.growth = {"reach": 3}
	var r0: float = duel(plain, SaveState.new()).me.reach()
	var r1: float = duel(long, SaveState.new()).me.reach()
	check(is_equal_approx(r1 - r0, 18.0), "날 늘이기 3단: 18칸 더 닿음")
	var far: float = r0 + Fighter.BODY_HALF + 8.0
	check(_slash_hits(plain, far) == 0 and _slash_hits(long, far) == 1, "늘인 날은 더 먼 적을 벤다")
	# 피해
	check(Growth.dmg_bonus(s, "down") == 0, "벼리기 없으면 그대로")
	s.growth = {"edge": 1}
	check(Growth.dmg_bonus(s, "down") == 0 and Growth.dmg_bonus(s, "thrust") == 1 and Growth.dmg_bonus(s, "air") == 1, "벼리기 1단: 찌르기·공중만 +1")
	s.growth = {"edge": 2}
	check(Growth.dmg_bonus(s, "down") == 1 and Growth.dmg_bonus(s, "side") == 1, "벼리기 2단: 모두 +1")
	check(_slash_hits(s, 40.0) == 2, "벼린 내려베기 피해 2")
	# 4타 회전 베기: 열어야만 이어지고, 등 뒤도 벤다
	var styles: PackedStringArray = _combo_styles(plain)
	check(not styles.has("spin"), "단련 없으면 4타 없음 %s" % str(styles))
	var c4: SwordData = make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}])
	c4.growth = {"combo4": 1}
	styles = _combo_styles(c4)
	check(styles.slice(0, 4) == PackedStringArray(["down", "side", "thrust", "spin"]), "4타 회전 베기 %s" % str(styles))
	b = duel(c4, SaveState.new(), 1, -30.0)   # 적이 등 뒤
	b.me.face = 1
	b.me.start_slash("spin")
	var got: int = 0
	var dir: float = 0.0
	for i: int in 30:
		for e: Dictionary in b.step({}):
			if e["kind"] == "hurt" and e["who"] == "foe":
				got += int(e["dmg"])
				dir = b.foe.vx
	check(got == 2 and dir < 0.0, "회전 베기는 등 뒤 적도 베고 뒤로 밀어냄 (%d, %f)" % [got, dir])
	check((FighterView.meta()["anims"] as Dictionary).has("slash_spin"), "회전 베기 그림")
	# 저장 왕복: 단련은 검에 남는다, 없으면 저장에 안 들어감
	check(not plain.to_dict().has("growth"), "단련 없으면 저장 그대로")
	var back: SwordData = SwordData.from_dict(c4.to_dict())
	check(back.growth == {"combo4": 1}, "단련 저장 왕복")
	var vs: SaveState = SaveState.new()
	var ai1: SwordData = make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}])
	ai1.from_ai = true
	ai1.growth = {"reach": 2}
	vs.set_sword(ai1)
	var ai2: SwordData = make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}])
	ai2.from_ai = true
	vs.set_sword(ai2)
	var vs2: SaveState = SaveState.from_dict(vs.to_dict())
	check(vs2.equip(0) and Growth.level(vs2.sword, "reach") == 2, "보관함에 넣었다 다시 들어도 단련 그대로")


## 졸개 하나만 세운 결투장(보스는 자고 있다).
func soldier_duel(kind: String, dist: float) -> Battle:
	var b: Battle = duel(make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]), SaveState.new(), 3, 0.0)
	b.foe_awake = false
	b.foe.x = Battle.BOSS_WAIT_X
	b.me.x = 400.0
	var m: Mob = Mob.new(0, kind, b.me.x + dist, 0.0)
	b.mobs.append(m)
	return b


func _kinds_of(evs: Array[Dictionary], kind: String) -> Array:
	return evs.filter(func(e: Dictionary) -> bool: return e["kind"] == kind)


func test_biomes() -> void:
	# 5층마다 바이옴, 넷이 돌고 다시 처음
	var want: Dictionary = {1: "castle", 5: "castle", 6: "ice", 10: "ice", 11: "ash", 16: "bone", 20: "bone", 21: "castle", 26: "ice"}
	for f: int in want:
		check(Biome.for_floor(f) == want[f], "%d층 = %s (%s)" % [f, want[f], Biome.for_floor(f)])
	check(Biome.name_of("ice") == "얼어붙은 회랑", "이름")
	# 시계탑은 예전 무리 그대로(1층 궁수 없음), 다른 바이옴은 그 섞임에서만
	check(not Biome.pool(1).has("archer") and Biome.pool(2).has("archer"), "시계탑: 궁수는 2층부터")
	for f: int in [6, 12, 17]:
		var r: RandomNumberGenerator = RandomNumberGenerator.new()
		r.seed = f
		for w: Variant in Tower.waves(f, r):
			for k: Variant in w:
				check(Biome.POOLS[Biome.for_floor(f)].has(k), "%d층 무리는 바이옴 섞임에서 (%s)" % [f, k])
	# 바이옴 마지막 층 보스는 그 바이옴의 검
	check(EnemySwords.for_floor(10, T).name == EnemySwords.load_file(Biome.BOSS_FILES["ice"]).name, "10층 보스: 얼음 검")
	check(EnemySwords.for_floor(15, T).name == EnemySwords.load_file(Biome.BOSS_FILES["ash"]).name, "15층 보스: 불 검")
	check(EnemySwords.for_floor(20, T).name == EnemySwords.load_file(Biome.BOSS_FILES["bone"]).name, "20층 보스: 뼈 검")
	check(EnemySwords.sprite_for_floor(10).ends_with("enemy_frost_widow.png"), "10층 보스 그림")
	var b6: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 7, DATE, null, null, 6)
	check(b6.biome == "ice", "6층 싸움은 얼음")
	check(Battle.new(DefaultSword.make(T), SaveState.new(), 7, DATE, null, null, 3).biome == "castle", "3층은 시계탑")
	# 얼음: 맞으면 잠깐 느려진다
	var b: Battle = soldier_duel("spear", 60.0)
	b.biome = "ice"
	var evs: Array[Dictionary] = run(b, 80)
	check(not _kinds_of(evs, "chill").is_empty() and b.me.mul("speed") < 1.0, "얼음: 맞으면 느려짐")
	run(b, Battle.secs(Biome.CHILL_SEC) + 70, {"roll": false, "move": -1.0})
	b.mobs[0].hp = 0
	b.mobs[0].set_state("dead")
	run(b, Battle.secs(Biome.CHILL_SEC) + 2)
	check(b.me.mul("speed") == 1.0, "얼음: 잠시 뒤 풀림")
	b = soldier_duel("spear", 60.0)
	evs = run(b, 80)
	check(_kinds_of(evs, "chill").is_empty() and b.me.mul("speed") == 1.0, "시계탑은 안 느려짐")
	# 불: 쓰러진 졸개가 잠시 뒤 터진다, 터지기 전에는 무리가 안 끝난다
	b = soldier_duel("twin", 30.0)
	b.biome = "ash"
	b.wave_total = 2
	b.waves = [["spear"]]
	b._hurt_mob(b.mobs[0], 99, 1, "me")
	check(b.mobs[0].fuse_t == Biome.FUSE_TICKS and b.coins > 0, "불: 쓰러지면 동전 + 불씨")
	evs = run(b, 2)
	check(b.mobs.size() == 1, "터지기 전엔 다음 무리 안 옴")
	b.me.iframe_t = 0
	evs = run(b, Biome.FUSE_TICKS)
	var hurt: Array = evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "hurt" and e["who"] == "me" and e["by"] == "burst")
	check(not _kinds_of(evs, "mob_burst").is_empty() and hurt.size() == 1 and int(hurt[0]["dmg"]) == Biome.BURST_DMG, "불: 가까이 있으면 터져서 맞음")
	check(b.mobs.size() == 2, "터진 뒤 다음 무리")
	# 뼈: 처음 쓰러지면 동전 없이 누웠다가 한 번 다시 일어난다
	b = soldier_duel("spear", 200.0)
	b.biome = "bone"
	b.wave_total = 1
	b._hurt_mob(b.mobs[0], 99, 1, "me")
	check(b.coins == 0 and b.mobs[0].revive_t == Biome.REVIVE_TICKS and b.soldiers_left() == 1, "뼈: 처음엔 동전 없이 누움")
	evs = run(b, Biome.REVIVE_TICKS)
	check(not _kinds_of(evs, "mob_revive").is_empty() and b.mobs[0].alive() and b.mobs[0].hp == Biome.REVIVE_HP and not b.foe_awake, "뼈: 다시 일어남")
	b._hurt_mob(b.mobs[0], 99, 1, "me")
	check(b.coins > 0 and b.mobs[0].revive_t < 0, "뼈: 두 번째엔 진짜 쓰러짐")
	evs = run(b, 2)
	check(b.foe_awake, "다 쓰러지면 보스")
	# 같은 시드면 같은 판
	var x1: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 9, DATE, null, null, 16)
	var x2: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 9, DATE, null, null, 16)
	run(x1, 600, {"move": 1.0, "slash": true})
	run(x2, 600, {"move": 1.0, "slash": true})
	check(x1.log_text() == x2.log_text(), "바이옴 판도 결정적")


## 시련 결투(적은 가만히, 바로 앞).
func trial_duel(g: Gauntlet, st: SaveState) -> Battle:
	var b: Battle = g.make_battle(st, DATE, T)
	b.ai = IdleAi.new()
	b.foe.x = b.me.x + 40.0
	return b


func test_arena_rules() -> void:
	# 탑: 1·2층은 판 규칙 없음, 3층부터 시드로 하나(같은 시드 = 같은 규칙)
	check(Battle.new(DefaultSword.make(T), SaveState.new(), 9, DATE, null, null, 1).arena == "", "1층: 판 규칙 없음")
	check(Battle.new(DefaultSword.make(T), SaveState.new(), 9, DATE, null, null, 2).arena == "", "2층: 판 규칙 없음")
	var got: Dictionary = {}
	for sd: int in 40:
		var b: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), sd, DATE, null, null, 3)
		check(ArenaRule.info(b.arena).size() > 0, "3층부터 판 규칙")
		check(Battle.new(DefaultSword.make(T), SaveState.new(), sd, DATE, null, null, 3).arena == b.arena, "같은 시드 = 같은 판 규칙")
		got[b.arena] = true
		# 졸개 무리가 있는 동안은 꺼져 있고, 보스와 맞붙을 때 켜진다
		if b.wave_total > 0:
			check(b.scripts.rules.is_empty() and not b.foe_awake, "졸개 무리 동안은 판 규칙 꺼짐")
	check(got.size() >= 5, "판 규칙이 여러 가지로 나온다 (%d)" % got.size())
	# 보스전(바이옴 보스 층)은 판 규칙 없음
	for fl: int in [5, 10, 15, 20, 25]:
		for sd: int in 5:
			check(Battle.new(DefaultSword.make(T), SaveState.new(), sd, DATE, null, null, fl).arena == "", "%d층 보스전: 판 규칙 없음" % fl)
	check(Battle.new(DefaultSword.make(T), SaveState.new(), 9, DATE, null, null, 0, true).arena == "", "끝없는 무리: 판 규칙 없음")
	# 시련: 판마다 시련 rng로 뽑아 둔 규칙, 적 검은 겹치지 않는다
	var g: Gauntlet = Gauntlet.new(DefaultSword.make(T), 77)
	check(g.arena_rules.size() == Gauntlet.ROUNDS and g.arena_rules == Gauntlet.new(DefaultSword.make(T), 77).arena_rules, "시련 판 규칙: 7판 · 같은 시드 같음")
	var gb: Battle = g.make_battle(SaveState.new(), DATE, T)
	check(gb.arena == g.arena_rule() and gb.arena != "", "시련 결투에 판 규칙")
	check(g.arena_rules[Gauntlet.ROUNDS - 1] == "", "시련 마지막 판(보스 검)은 판 규칙 없음")
	for r: int in Gauntlet.ROUNDS - 1:
		check(g.arena_rules[r] != "", "시련 %d판: 판 규칙" % (r + 1))
	var uniq: Dictionary = {}
	for f: String in g.foe_files:
		uniq[f] = true
	check(uniq.size() == Gauntlet.ROUNDS, "시련 적 검이 겹치지 않음")
	# 규칙마다 판이 바뀐다
	var want: Dictionary = {
		"dark": func(b: Battle) -> bool: return b.scripts.dark_by() == b.foe and b.foe_sees_me(),
		"narrow": func(b: Battle) -> bool: return is_equal_approx(b.right_wall - b.left_wall, 560.0),
		"low_gravity": func(b: Battle) -> bool: return is_equal_approx(b.scripts.world_gravity(), 0.45),
		"slow": func(b: Battle) -> bool: return is_equal_approx(b.scripts.world_time(), 0.7),
		"fast": func(b: Battle) -> bool: return is_equal_approx(b.scripts.world_time(), 1.3),
		"flip": func(b: Battle) -> bool: return b.scripts.flipped(b, b.me) and not b.scripts.flipped(b, b.foe),
		"turns": func(b: Battle) -> bool: return b.scripts.turn_owner() != null,
	}
	for a: Dictionary in ArenaRule.LIST:
		var id: String = a["id"]
		var b: Battle = duel(DefaultSword.make(T), SaveState.new(), 3, 200.0)
		b.arena = id
		b._arena_begin()
		if ArenaRule.pulsed(id):
			check(b.scripts.rules.is_empty(), "%s: 처음엔 꺼져 있다" % id)
			var evs: Array[Dictionary] = run(b, Battle.secs(float(a["off"]) * 0.5) + 1)
			check(kinds(evs, "foe").has("rule"), "%s: 때가 되면 켜진다(알림)" % id)
			check((want[id] as Callable).call(b), "%s: 판이 바뀜" % id)
			run(b, Battle.secs(float(a["on"])) + 1)
			check(not b.scripts.rules.has(String(a["rule"])), "%s: %s초 뒤 꺼짐" % [id, a["on"]])
			run(b, Battle.secs(float(a["off"])))
			check(b.scripts.rules.has(String(a["rule"])), "%s: 다시 켜짐" % id)
		else:
			check((want[id] as Callable).call(b), "%s: 판이 바뀜" % id)
			run(b, Battle.secs(20.0))
			check((want[id] as Callable).call(b), "%s: 판 끝까지 간다" % id)
	# 기술이 같은 규칙을 덮어쓰면, 끝난 뒤 판 규칙이 돌아온다
	var bs: Battle = duel(script_sword([{"do": "rule", "name": "time", "value": 0.0, "sec": 1.0}]), SaveState.new(), 3, 200.0)
	bs.arena = "slow"
	bs._arena_begin()
	cast(bs, 0)
	run(bs, 2)
	check(bs.scripts.world_time() < 0.05, "기술 규칙이 판 규칙 위에(시간 멈춤)")
	run(bs, Battle.secs(2.0))
	check(is_equal_approx(bs.scripts.world_time(), 0.7), "기술 규칙이 끝나면 판 규칙(느린 시간)이 돌아온다")
	var bw: Battle = duel(script_sword([{"do": "rule", "name": "walls", "value": 300.0, "sec": 1.0}]), SaveState.new(), 3, 100.0)
	bw.arena = "narrow"
	bw._arena_begin()
	cast(bw, 0)
	run(bw, 2)
	check(bw.right_wall - bw.left_wall <= 300.5, "기술 벽이 더 좁게")
	run(bw, Battle.secs(2.0))
	check(is_equal_approx(bw.right_wall - bw.left_wall, 560.0) and bw.scripts.rules.has("walls"), "기술 벽이 끝나면 판 규칙 벽으로")


func test_gauntlet() -> void:
	var sw: SwordData = make_sword([{"w": "enemy_hp", "n": 4}], [{"w": "no_attack", "n": 2}])
	var before: String = JSON.stringify(sw.to_dict())
	# 같은 시드면 같은 시련(바이옴·적 차례·카드)
	var g1: Gauntlet = Gauntlet.new(sw, 77)
	var g2: Gauntlet = Gauntlet.new(sw, 77)
	check(g1.biome == g2.biome and g1.foe_files == g2.foe_files and g1.foe_files.size() == Gauntlet.ROUNDS, "같은 시드 = 같은 바이옴·적 차례")
	check(g1.foe_files[Gauntlet.ROUNDS - 1] == Biome.BOSS_FILES[g1.biome], "마지막 판은 바이옴 보스 검")
	check(g1.lives == 3 and g1.round_no == 1 and g1.cards.is_empty(), "목숨 3, 1판부터")
	g1.finish_duel(true, T)
	g2.finish_duel(true, T)
	var names1: Array = g1.cards.map(func(c: Dictionary) -> String: return "%s/%s" % [c["kind"], c["name"]])
	var names2: Array = g2.cards.map(func(c: Dictionary) -> String: return "%s/%s" % [c["kind"], c["name"]])
	check(g1.cards.size() == 3 and names1 == names2, "이기면 카드 3장, 같은 시드면 같은 카드 %s" % str(names1))
	var uniq: Dictionary = {}
	for nm: String in names1:
		uniq[nm] = true
	check(uniq.size() == 3, "카드는 서로 다름")
	var kinds_seen: Dictionary = {}
	for sd: int in 30:
		var g: Gauntlet = Gauntlet.new(sw, sd)
		g.finish_duel(true, T)
		for c: Dictionary in g.cards:
			kinds_seen[c["kind"]] = true
	check(kinds_seen.has("skill") and kinds_seen.has("up"), "카드는 새 기술·기술 강화 둘 다 나온다")
	# 기술 강화 배수: 위력 +30%(적어도 +1, 한도 10), 겹친 동작까지, 내게 거는 피해는 그대로
	var steps: Array = [{"do": "damage", "who": "foe", "n": 4}, {"do": "repeat", "times": 2, "every": 0.2, "steps": [{"do": "damage", "who": "foe", "n": 1}]},
		{"do": "damage", "who": "me", "n": 2}, {"do": "heal", "who": "me", "n": 10}]
	var sc: Array = Gauntlet.scale_steps(SkillScript.parse(steps), Gauntlet.power_mul(1))
	check(int(sc[0]["n"]) == 5 and int(sc[1]["steps"][0]["n"]) == 2 and int(sc[2]["n"]) == 2 and int(sc[3]["n"]) == SkillScript.HP_MAX, "위력 배수 %s" % str(sc))
	check(Gauntlet.scale_steps(steps, Gauntlet.power_mul(0)) == steps, "0단은 그대로")
	check(Gauntlet.cool_mul(1) == 1.0 and Gauntlet.cool_mul(2) == 0.7 and Gauntlet.cost_mul(2) == 1.0 and Gauntlet.cost_mul(3) == 0.6 and Gauntlet.power_mul(3) == 1.3, "단이 쌓인다")
	# 싸움에서: 강화한 기술은 더 세고, 대기가 짧고, 대가가 짧다
	var st: SaveState = SaveState.new()
	var g: Gauntlet = Gauntlet.new(sw, 5)
	var b0: Battle = trial_duel(g, st)
	var hp0: int = b0.foe.hp
	cast(b0, 0)
	var dmg0: int = hp0 - b0.foe.hp
	var cool0: float = b0.cooldown_sec(b0.me, 0)
	var na0: int = b0.me.no_attack_t
	g.levels[0] = 3
	var b3: Battle = trial_duel(g, st)
	var hp3: int = b3.foe.hp
	cast(b3, 0)
	check(dmg0 == 4 and hp3 - b3.foe.hp == 5, "1단: 위력 4 → 5 (%d, %d)" % [dmg0, hp3 - b3.foe.hp])
	check(absf(b3.cooldown_sec(b3.me, 0) - cool0 * 0.7) < 0.001, "2단: 재사용 대기 -30%")
	check(absi(b3.me.no_attack_t - roundi(na0 * 0.6)) <= 1 and b3.me.no_attack_t < na0, "3단: 대가 시간 -40%% (%d → %d)" % [na0, b3.me.no_attack_t])
	check(Gauntlet.foe_hp(2) > Gauntlet.foe_hp(1) and Gauntlet.ai_level(7) > Gauntlet.ai_level(1) and b0.foe.max_hp == Gauntlet.foe_hp(1), "판마다 적이 세진다")
	check(b0.mobs.is_empty() and b0.foe_awake and b0.biome == g.biome, "졸개 없이 결투만, 시련 바이옴")
	# 새 기술 붙이기: 4·5번째(최대 2개), 쓸 수 있고, 내 검·저장은 그대로
	var ga: Gauntlet = Gauntlet.new(sw, 3)
	var got: int = 0
	for r: int in 6:
		ga.finish_duel(true, T)
		for i: int in ga.cards.size():
			if ga.cards[i]["kind"] == "skill":
				ga.pick(i)
				got += 1
				break
		ga.cards = []
	check(ga.sword.skills.size() == 3 + mini(got, 2) and got >= 2 and ga.extra_from.size() == 2 and ga.levels.size() == 5, "새 기술은 최대 2개 (%d)" % ga.sword.skills.size())
	ga.cards = ga.draw_cards()
	check(ga.cards.all(func(c: Dictionary) -> bool: return c["kind"] == "up"), "2개 얻으면 새 기술 카드는 안 나옴")
	var bx: Battle = trial_duel(ga, st)
	check(bx.me.cd.size() == 5 and bx.can_use(4), "5번째 기술 단추가 쓰인다")
	var ev: Dictionary = cast(bx, 4)
	check(not ev.is_empty() and int(ev["skill"]) == 4 and String(ev["name"]) == ga.sword.skills[4].name, "5번째 기술이 나간다")
	check(JSON.stringify(sw.to_dict()) == before and sw.skills.size() == 3, "내 검은 그대로")
	check(Gauntlet.new(sw, 3).sword.skills.size() == 3, "새 시련에서는 얻은 기술이 사라짐")
	# 판 밖 대가는 시련 안에만
	var stc: SaveState = SaveState.new()
	var sw2: SwordData = make_sword([{"w": "enemy_hp", "n": 2}], [{"w": "sword_crack", "n": 1}, {"w": "next_fight_stun", "n": 2}])
	var gc: Gauntlet = Gauntlet.new(sw2, 9)
	cast(trial_duel(gc, stc), 0)
	check(stc.crack == [0, 0, 0] and stc.pending_stun == 0 and gc.crack[1] == 1 and gc.pending_stun_sec > 0.0, "금·다음 판 기절은 시련 안에만")
	check(trial_duel(gc, stc).me.stun_t > 0 and gc.pending_stun_sec == 0.0, "시련 다음 판 시작에 기절")
	# 목숨: 지면 -1, 같은 판 다시, 0이면 끝
	var gl: Gauntlet = Gauntlet.new(sw, 11)
	gl.finish_duel(true, T)
	gl.pick(0)
	gl.finish_duel(false, T)
	check(gl.lives == 2 and gl.round_no == 2 and gl.cards.is_empty() and not gl.over, "지면 목숨 -1, 같은 판")
	gl.finish_duel(false, T)
	gl.finish_duel(false, T)
	check(gl.lives == 0 and gl.over and not gl.cleared, "목숨 0이면 끝")
	var sv: SaveState = SaveState.new()
	var r1: Dictionary = gl.finish(sv)
	check(sv.trial_best == 1 and sv.trial_clears == 0 and sv.coins == Gauntlet.COINS_PER_WIN and bool(r1["new_best"]), "기록: 이긴 판 1")
	var gw: Gauntlet = Gauntlet.new(sw, 12)
	for r: int in Gauntlet.ROUNDS:
		check(not gw.over, "%d판 전에 안 끝남" % (r + 1))
		gw.finish_duel(true, T)
		if not gw.cards.is_empty():
			gw.pick(0)
	check(gw.over and gw.cleared and gw.wins == 7 and gw.round_no == 7, "7판 다 깸")
	var r2: Dictionary = gw.finish(sv)
	check(sv.trial_best == 7 and sv.trial_clears == 1 and int(r2["coins"]) == 7 * Gauntlet.COINS_PER_WIN + Gauntlet.CLEAR_COINS and int(r2["shards"]) == 4, "다 깬 기록·보상 %s" % str(r2))
	check(SaveState.from_dict(sv.to_dict()).trial_clears == 1 and SaveState.from_dict(sv.to_dict()).trial_best == 7, "시련 기록 저장")
	# 같은 시드면 같은 시련 결투
	var x1: Battle = Gauntlet.new(sw, 21).make_battle(SaveState.new(), DATE, T)
	var x2: Battle = Gauntlet.new(sw, 21).make_battle(SaveState.new(), DATE, T)
	run(x1, 500, {"move": 1.0, "slash": true})
	run(x2, 500, {"move": 1.0, "slash": true})
	check(x1.log_text() == x2.log_text(), "시련 결투도 결정적")
	# 기술 단추 4~5개: 오른쪽 단추가 서로 겹치지 않게 다시 놓인다(가로 1280×720)
	for n: int in [3, 4, 5]:
		var tc: TouchControls = TouchControls.new()
		tc.set_skill_count(n)
		tc.size = Vector2(1280, 720)
		var ids: Array = tc.buttons.map(func(bt: Dictionary) -> String: return String(bt["id"]))
		check(ids.filter(func(id: String) -> bool: return id.begins_with("skill")).size() == n and ids.has("potion"), "단추 %d개 + 약" % n)
		for i: int in tc.buttons.size():
			for j: int in range(i + 1, tc.buttons.size()):
				var bi: Dictionary = tc.buttons[i]
				var bj: Dictionary = tc.buttons[j]
				var d: float = (bi["at"] as Vector2).distance_to(bj["at"])
				check(d >= float(bi["r"]) + float(bj["r"]) + 4.0, "기술 %d개: %s·%s 안 겹침 (%.0f)" % [n, bi["id"], bj["id"], d])
			var p: Vector2 = tc.size + (tc.buttons[i]["at"] as Vector2)
			check(p.y - float(tc.buttons[i]["r"]) > 90.0 and p.x - float(tc.buttons[i]["r"]) > 640.0, "%s 화면 오른쪽 안" % tc.buttons[i]["id"])
		tc.free()


func test_soldiers() -> void:
	# 창병: 길게 예고하고 멀리서 2 피해
	var b: Battle = soldier_duel("spear", 60.0)
	var evs: Array[Dictionary] = run(b, 80)
	var hurt: Array = evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "hurt" and e["who"] == "me")
	check(hurt.size() >= 1 and int(hurt[0]["dmg"]) == 2 and int(hurt[0]["t"]) > Mob.SOLDIERS["spear"]["windup"], "창병: 예고 뒤 멀리서 2 피해")
	# 예고 중에 베면 끊긴다
	b = soldier_duel("spear", 40.0)
	run(b, 10)
	check(b.mobs[0].state == "windup", "창병 예고 중")
	evs = run(b, 20, {"slash": true})
	check(not evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "interrupt" and e["who"] == "mob").is_empty(), "예고 중 베면 끊김")
	# 쌍검: 붙어서 두 번
	b = soldier_duel("twin", 26.0)
	evs = run(b, 50)
	hurt = evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "hurt" and e["who"] == "me")
	check(hurt.size() >= 1 and int(hurt[0]["dmg"]) == 1, "쌍검: 빠른 1 피해 %s" % str(hurt))
	# 궁수: 거리를 두고 쏜다, 맞으면 2
	b = soldier_duel("archer", 220.0)
	evs = run(b, 140)
	var shots: Array = evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "shoot")
	hurt = evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "hurt" and e["who"] == "me" and e["by"] == "arrow")
	check(shots.size() >= 1 and hurt.size() >= 1 and int(hurt[0]["dmg"]) == 2, "궁수: 화살 2 피해")
	check(b.mobs[0].x - b.me.x > 150.0, "궁수는 거리를 둔다")
	# 다가오면 물러선다
	b = soldier_duel("archer", 80.0)
	var x0: float = b.mobs[0].x
	run(b, 20)
	check(b.mobs[0].x > x0, "궁수: 가까우면 물러섬")
	# 화살 베기 / 막기 / 구르기 / 뛰기
	check(_arrow_case("slash") == "cut", "화살을 베면 부러짐")
	check(_arrow_case("roll") == "pass", "구르면 화살이 지나감")
	check(_arrow_case("jump") == "pass", "뛰면 화살을 넘음")
	check(_arrow_case("none") == "hit", "가만있으면 맞음")
	# 졸개를 쓰러뜨리면 동전
	b = soldier_duel("twin", 30.0)
	b.mobs[0].hp = 1
	evs = run(b, 30, {"slash": true})
	check(not b.mobs[0].alive() and b.coins == int(Mob.COINS["twin"]), "졸개를 베면 동전")
	# 층: 무리 → 다음 무리(하나는 등 뒤) → 보스가 깨어남
	var fb: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 11, DATE, null, null, 3)
	check(fb.wave_total == 2 and fb.wave_no == 1 and not fb.foe_awake, "3층: 두 무리")
	for m: Mob in fb.mobs:
		m.hp = 0
		m.set_state("dead")
	evs = run(fb, 1)
	check(fb.wave_no == 2 and not evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "wave").is_empty(), "다음 무리")
	var behind: bool = false
	for m: Mob in fb.mobs:
		if m.alive() and m.x < fb.me.x:
			behind = true
	check(behind, "둘째 무리는 등 뒤에서도 온다")
	for m: Mob in fb.mobs:
		m.hp = 0
		m.set_state("dead")
	evs = run(fb, 1)
	check(fb.foe_awake and not evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "boss").is_empty(), "무리가 끝나면 보스가 깨어남")
	# 그림: 활 당기기·쏘기 칸, 뒷손 자리
	var meta: Dictionary = FighterView.meta()
	check((meta["anims"] as Dictionary).has("aim") and (meta["anims"] as Dictionary).has("shoot"), "궁수 그림 칸")
	check((meta["frames"][0] as Dictionary).has("hand_b"), "뒷손 자리")
	# 같은 시드 → 같은 판
	var l1: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 21, DATE, null, null, 4)
	var l2: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 21, DATE, null, null, 4)
	for t: int in 900:
		var inp: Dictionary = {"move": 1.0 if (t / 90) % 2 == 0 else -1.0, "slash": t % 17 == 0, "roll": t % 101 == 0}
		l1.step(inp)
		l2.step(inp)
	check(l1.log_text() == l2.log_text(), "졸개 무리도 같은 시드면 같은 판")


func test_codex() -> void:
	var es: Array[Dictionary] = Codex.entries()
	check(es.size() == Codex.SOLDIER_DESC.size() + EnemySwords.FILES.size(), "도감: 졸개 %d + 보스 %d" % [Codex.SOLDIER_DESC.size(), EnemySwords.FILES.size()])
	for e: Dictionary in es:
		check(ResourceLoader.exists(String(e["sprite"])) and String(e["name"]) != "", "도감 그림·이름 %s" % e["id"])
	# 판 기록 세기: 콤보·화살·졸개·마무리
	var st: SaveState = SaveState.new()
	var b: Battle = soldier_duel("archer", 300.0)
	b.won = true
	b.foe_awake = true
	b.mobs[0].hp = 0
	b.history.assign([
		{"t": 10, "who": "mob", "id": 0, "kind": "hurt", "by": "slash", "dmg": 1},
		{"t": 30, "who": "mob", "id": 0, "kind": "mob_dead", "coins": 3},
		{"t": 40, "who": "me", "kind": "arrow_cut", "arrow": 1},
		{"t": 50, "who": "foe", "kind": "hurt", "by": "slash", "style": "down", "dmg": 1},
		{"t": 70, "who": "foe", "kind": "hurt", "by": "slash", "style": "side", "dmg": 1},
		{"t": 90, "who": "foe", "kind": "hurt", "by": "slash", "style": "thrust", "dmg": 2},
		{"t": 110, "who": "foe", "kind": "hurt", "by": "slash", "style": "spin", "dmg": 2},
		{"t": 200, "who": "foe", "kind": "hurt", "by": "slash", "style": "spin", "dmg": 2},
	])
	var bs: Dictionary = Codex.battle_stats(b)
	check(int(bs["max_combo"]) == 5 and int(bs["arrows_cut"]) == 1 and int(bs["kills"].get("archer", 0)) == 1, "판 기록 %s" % str(bs))
	check(String(bs["finisher"]) == "spin" and not bool(bs["hurt"]) and int(bs["skills"]) == 0, "마무리·안 맞음·기술 없음")
	var coins0: int = st.coins
	var got: Array[Dictionary] = Codex.record(st, b, 1)
	var ids: Array = got.map(func(a: Dictionary) -> String: return a["id"])
	for want: String in ["first_win", "combo5", "spin_finish", "no_skill", "flawless"]:
		check(ids.has(want), "업적 이룸: " + want)
	check(not ids.has("combo10") and not ids.has("floor5"), "못 이룬 업적은 없음")
	var reward: int = 0
	for a: Dictionary in got:
		reward += int((a["reward"] as Dictionary).get("coins", 0))
	check(st.coins == coins0 + reward and reward > 0, "업적 보상 동전")
	check(Codex.seen(st, "soldier_archer") and Codex.beaten(st, "soldier_archer") == 1, "도감: 궁수 쓰러뜨림")
	check(Codex.beaten(st, Codex.boss_id(1)) == 1, "도감: 1층 보스")
	check(not Codex.seen(st, "soldier_spear"), "안 만난 적은 비어 있음")
	check(Codex.record(st, b, 1).is_empty(), "같은 업적은 한 번만")
	# 단련 끝·도감 완성
	var full: SwordData = make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}])
	for t: Dictionary in Growth.TRACKS:
		full.growth[t["id"]] = int(t["max"])
	st.sword = full
	for e: Dictionary in es:
		st.codex["beat"][e["id"]] = 1
	ids = Codex.check(st).map(func(a: Dictionary) -> String: return a["id"])
	check(ids.has("growth_max") and ids.has("codex_all"), "다 벼린 검·도감 완성 %s" % str(ids))
	# 저장 왕복
	var st2: SaveState = SaveState.from_dict(st.to_dict())
	check(st2.achieved == st.achieved and st2.records == st.records and Codex.beaten(st2, "soldier_archer") == 1, "도감·업적 저장 왕복")
	var bad: Dictionary = st.to_dict()
	bad["codex"] = {"seen": [1], "beat": {"x": "y", "soldier_twin": 2}}
	bad["achieved"] = {"nope": 1, "combo5": 3}
	bad["records"] = "x"
	var st3: SaveState = SaveState.from_dict(bad)
	check(Codex.beaten(st3, "soldier_twin") == 2 and not st3.codex["beat"].has("x") and st3.achieved.keys() == ["combo5"] and st3.records.is_empty(), "이상한 도감 저장은 버림")


## 화살 한 대가 날아올 때 이렇게 하면: cut / hit / pass
func _arrow_case(how: String) -> String:
	var b: Battle = soldier_duel("archer", 400.0)
	b.mobs[0].hp = 0
	b.mobs[0].set_state("dead")
	b.arrows.append({"id": 1, "x": b.me.x + 120.0, "y": -30.0, "vx": -Mob.ARROW_SPEED, "dmg": 2, "t": 0})
	var res: String = "pass"
	for t: int in 60:
		var inp: Dictionary = {}
		var eta: float = (b.arrows[0]["x"] - b.me.x) / Mob.ARROW_SPEED if not b.arrows.is_empty() else 0.0
		match how:
			"slash":
				inp["slash"] = not b.arrows.is_empty() and eta < 14.0 and eta > 8.0 and b.me.state != "slash"
			"roll":
				inp["roll"] = not b.arrows.is_empty() and eta < 8.0 and eta > 4.0
			"jump":
				inp["jump"] = not b.arrows.is_empty() and eta < 12.0 and eta > 8.0
		for e: Dictionary in b.step(inp):
			if e["kind"] == "arrow_cut":
				return "cut"
			if e["kind"] == "hurt" and e["who"] == "me":
				return "hit"
	return res


## 한 번 내려베기(또는 이미 가르친 검)로 dist 앞의 적에게 준 피해.
func _slash_hits(s: SwordData, dist: float) -> int:
	var b: Battle = duel(s, SaveState.new(), 1, dist)
	var got: int = 0
	for i: int in 30:
		for e: Dictionary in b.step({"slash": i == 0}):
			if e["kind"] == "hurt" and e["who"] == "foe":
				got += int(e["dmg"])
	return got


func _combo_styles(s: SwordData) -> PackedStringArray:
	var b: Battle = duel(s, SaveState.new(), 1, 50.0)
	b.foe.face = -1
	var styles: PackedStringArray = []
	for i: int in 110:
		for e: Dictionary in b.step({"slash": true} if i % 6 == 0 else {}):
			if e["kind"] == "slash" and e["who"] == "me":
				styles.append(String(e["style"]))
	return styles


# ---------- 적 검객 ----------

func test_enemy_swords() -> void:
	for path: String in EnemySwords.FILES:
		var s: SwordData = EnemySwords.load_file(path)
		check(s != null and s.skills.size() == 3, "적 검 읽기 %s" % path)
		if s == null:
			continue
		check(s.from_ai and not s.name.is_empty(), "다른 플레이어의 검 모양")
		for k: String in SwordDesign.KEYS:
			check(s.design[k] == SwordDesign.clamp_value(k, int(s.design[k])), "디자인 범위 %s" % k)
		for sk: SwordData.Skill in s.skills:
			if not sk.legacy():
				# 대본 기술: 세기 시험을 거쳐 대가가 붙었다
				check(not sk.steps.is_empty() and sk.probe.has("score") and sk.costs.size() == 3, "%s %s: 대본·세기 시험·대가" % [s.name, sk.name])
				continue
			var target: float = maxf(Balance.effect_score(sk.effects, T), T.min_cost_score)
			for cand: Variant in sk.costs:
				check(absf(Balance.cost_score(cand, T) - target) <= T.tolerance, "적 검도 무게가 맞음")
	check(EnemySwords.FILES.size() >= 20, "적 검 20자루 넘게")
	# 소환물 검: 첫 기술이 서 있는 소환물(every)이고, 그 모양이 소환 이펙트다
	for id: String in ["turret_smith", "drone_hive", "totem_shaman", "crystal_spire", "star_cannon"]:
		var ss: SwordData = EnemySwords.load_file("res://data/enemy_swords/%s.json" % id)
		check(ss != null and FxMatch.act_of_skill(ss.skills[0]) == "summon", "소환물 검 %s → 소환" % id)
		var look: String = String((ss.skills[0].steps[0] as Dictionary).get("look", "")) if ss != null else ""
		check(FxCatalog.act_of(FxCatalog.find(look)) == "summon", "소환물 모양 %s" % look)
	var ms: SwordData = EnemySwords.load_file("res://data/enemy_swords/mine_sapper.json")
	check(FxCatalog.act_of(FxCatalog.find(String((ms.skills[0].steps[0]["steps"][0] as Dictionary)["look"]))) == "summon", "지뢰도 소환 모양")
	check(ForgePrompt.system().contains("불 지뢰") and ForgePrompt.system().contains("번개 드론"), "대장간 예: 드론·지뢰")
	# 이름은 모두 다르고, 대본 검은 싸우는 법(쓰는 동작·규칙)이 검마다 다르다
	var names: Dictionary = {}
	var kinds: Dictionary = {}
	for path: String in EnemySwords.FILES:
		var s: SwordData = EnemySwords.load_file(path)
		names[s.name] = true
		if s.skills[0].legacy():
			continue
		var sig: PackedStringArray = []
		for sk: SwordData.Skill in s.skills:
			sig.append(_script_sig(sk.steps))
		kinds["/".join(sig)] = true
	check(names.size() == EnemySwords.FILES.size(), "적 검 이름이 모두 다름")
	check(kinds.size() >= 20, "대본 검마다 싸우는 법이 다름 (%d)" % kinds.size())
	var sprites: Dictionary = {}
	for path: String in EnemySwords.FILES:
		var sp: String = EnemySwords.sprite_of(path)
		check(ResourceLoader.exists(sp), "적 검객 그림 있음 %s" % sp)
		sprites[sp] = true
	check(EnemySwords.sprite_of("res://data/enemy_swords/clock_warden.json") == EnemySwords.DEFAULT_SPRITE, "제 그림이 없으면 기본 적 그림")
	check(sprites.size() == 4, "그림 있는 적 셋 + 기본 그림")
	# 폰 GPU가 읽을 수 있게 그림판은 4096칸 안, 모든 칸이 그림 안에 있다
	var m: Dictionary = FighterView.meta()
	var cols: int = int(m.get("cols", 1))
	var cell: int = int(m["cell"])
	for sp: String in sprites.keys() + ["res://assets/swordsman/player.png", "res://assets/swordsman/soldier_spear.png", "res://assets/swordsman/soldier_twin.png", "res://assets/swordsman/soldier_archer.png"]:
		var tex: Texture2D = load(sp)
		var last: int = (m["frames"] as Array).size() - 1
		check(tex.get_width() <= 4096 and tex.get_height() <= 4096, "그림판 4096칸 안 %s (%dx%d)" % [sp, tex.get_width(), tex.get_height()])
		check((last % cols + 1) * cell <= tex.get_width() and (last / cols + 1) * cell <= tex.get_height(), "마지막 칸도 그림 안 %s" % sp)


func test_enemy_telegraph() -> void:
	var b: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 5, DATE)
	var evs: Array[Dictionary] = []
	var t: int = 0
	while not b.over and t < 60 * 120:
		t += 1
		# 나는 적 쪽으로 가만히 다가가기만 한다
		evs.append_array(b.step({"move": 1.0 if b.foe.x - b.me.x > 60.0 else 0.0}))
	var tele: Dictionary = {}
	var skills: int = 0
	var slashes: int = 0
	for e: Dictionary in evs:
		if e["who"] != "foe":
			continue
		match String(e["kind"]):
			"telegraph":
				tele[int(e["t"])] = e
			"slash":
				slashes += 1
			"skill":
				skills += 1
				# 바로 앞 예고가 이 기술이고, 적어도 TELEGRAPH틱 전(센 기술은 시전이 더 길다)
				var t0: int = -1
				for tt: int in tele:
					if tt <= int(e["t"]):
						t0 = maxi(t0, tt)
				check(t0 >= 0 and int(e["t"]) - t0 >= Battle.TELEGRAPH and int(tele[t0]["skill"]) == int(e["skill"]) and tele[t0]["name"] == e["name"], "기술 직전 예고(이름) %d틱 이상" % Battle.TELEGRAPH)
	check(skills > 0 and slashes > 0, "적은 베기도 기술도 쓴다 (베기 %d, 기술 %d)" % [slashes, skills])


# ---------- 같은 시드 ----------

## 시간으로만 정해지는 내 입력(난수 없음).
func scripted(t: int) -> Dictionary:
	var inp: Dictionary = {"move": [1.0, 1.0, 0.0, -1.0, 1.0][(t / 40) % 5]}
	if t % 37 == 0:
		inp["slash"] = true
	if t % 113 == 0:
		inp["roll"] = true
	if t % 97 == 0:
		inp["jump"] = true
	if t % 150 == 0:
		inp["skill"] = (t / 150) % 3
	return inp


func play(seed: int) -> String:
	var st: SaveState = SaveState.new()
	var b: Battle = Battle.new(DefaultSword.make(T), st, seed, DATE)
	var t: int = 0
	while not b.over and t < 60 * 180:
		t += 1
		b.step(scripted(t))
	return b.log_text() + "|" + JSON.stringify(st.to_dict())


func test_same_seed_same_result() -> void:
	var a: String = play(4242)
	var b: String = play(4242)
	check(a == b, "같은 시드면 같은 판")
	var differs: bool = false
	for sd: int in [1, 2, 3]:
		if play(sd) != a:
			differs = true
	check(differs, "다른 시드면 달라질 수 있음")


# ---------- 탑 한 층(길·구덩이·발판·졸개·문) ----------

## 손으로 짠 판: 구덩이 하나, 발판 하나, 졸개는 따로 넣는다.
func hand_layout(mobs: Array = [], coins: Array = []) -> StageLayout:
	var L: StageLayout = StageLayout.new()
	L.floor_no = 1
	L.length = 2400.0
	L.gate_x = L.length - StageLayout.ARENA_LEN
	L.boss_x = L.length - 260.0
	L.pits = [{"x0": 300.0, "x1": 350.0}]
	L.platforms = [{"x0": 500.0, "x1": 620.0, "y": -40.0}]
	for m: Variant in mobs:
		L.mobs.append(m)
	for c: Variant in coins:
		L.coins.append(c)
	return L


func stage(L: StageLayout, st: SaveState = null, seed: int = 7) -> Battle:
	var b: Battle = Battle.new(DefaultSword.make(T), st if st != null else SaveState.new(), seed, DATE, make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]), L)
	b.ai = IdleAi.new()
	return b


func test_stage_layout() -> void:
	for f: int in [1, 3, 8]:
		var a: StageLayout = StageLayout.make(f, 99)
		check(JSON.stringify(a.to_dict()) == JSON.stringify(StageLayout.make(f, 99).to_dict()), "같은 층·시드면 같은 판 (%d층)" % f)
		check(a.gate_x < a.boss_x and a.boss_x < a.length, "문 < 적 < 끝")
		for p: Dictionary in a.pits:
			var w: float = float(p["x1"]) - float(p["x0"])
			check(w >= StageLayout.PIT_MIN and w <= StageLayout.PIT_MAX, "구덩이 폭은 뛰어넘을 만큼 (%.0f)" % w)
			check(float(p["x1"]) < a.gate_x, "결투장엔 구덩이 없음")
		for m: Dictionary in a.mobs:
			check(float(m["x"]) < a.gate_x, "졸개는 문 앞에만")
			if m["kind"] == "grunt":
				check(a.walkable(float(m["x"]), float(m["y"])), "졸개는 밟을 곳 위에 선다")
		check(a.mobs.size() == mini(4 + f, 11), "층이 오를수록 졸개가 많다")
	check(StageLayout.make(2, 1).length > StageLayout.make(1, 1).length, "층이 오르면 길도 길다")


func test_stage_pit_fall() -> void:
	var b: Battle = stage(hand_layout())
	b.me.x = 270.0
	var evs: Array[Dictionary] = []
	for i: int in 120:
		evs.append_array(b.step({"move": 1.0}))
		if kinds(evs, "me").has("fall"):
			break
	check(kinds(evs, "me").has("fall"), "구덩이로 걸어가면 빠진다")
	check(b.me.hp == Battle.MAX_HP - Battle.FALL_DMG, "빠지면 체력 -%d (%d)" % [Battle.FALL_DMG, b.me.hp])
	check(b.me.x < 300.0 and b.me.on_ground(), "마지막 단단한 자리로 돌아옴 (x=%.0f)" % b.me.x)
	# 뛰어서 넘기
	b = stage(hand_layout())
	b.me.x = 285.0
	b.step({"move": 1.0, "jump": true})
	evs = run(b, 60, {"move": 1.0})
	check(not kinds(evs, "me").has("fall") and b.me.x > 350.0 and b.me.on_ground(), "뛰면 넘는다 (x=%.0f)" % b.me.x)


func test_stage_platform() -> void:
	var b: Battle = stage(hand_layout())
	b.me.x = 540.0
	b.step({"jump": true})
	run(b, 60)
	check(b.me.on_ground() and is_equal_approx(b.me.y, -40.0), "발판 아래서 뛰면 발판 위에 선다 (y=%.1f)" % b.me.y)
	run(b, 80, {"move": 1.0})
	check(b.me.on_ground() and is_equal_approx(b.me.y, 0.0) and b.me.x > 620.0, "발판 끝으로 걸어 나가면 땅으로 내려온다")
	# 발판 위 동전
	b = stage(hand_layout([], [{"x": 560.0, "y": -54.0}]))
	b.me.x = 540.0
	b.step({"jump": true})
	var evs: Array[Dictionary] = run(b, 60, {"move": 0.3})
	check(kinds(evs, "me").has("coin") and b.coins == 1, "발판 위 동전을 줍는다")


func test_stage_mobs() -> void:
	# 졸개를 베어 쓰러뜨리면 동전
	var b: Battle = stage(hand_layout([{"kind": "grunt", "x": 160.0, "y": 0.0}]))
	var evs: Array[Dictionary] = []
	for i: int in 240:
		evs.append_array(b.step({"slash": i % 22 == 0}))
		if not b.mobs[0].alive():
			break
	check(not b.mobs[0].alive(), "베면 졸개가 쓰러진다")
	check(b.coins == Mob.COINS["grunt"], "졸개 동전 %d" % b.coins)
	var died: bool = false
	for e: Dictionary in evs:
		if e["kind"] == "mob_dead":
			died = true
	check(died, "mob_dead 일")
	# 가만히 있으면 졸개가 예고(치켜들기) 뒤에 벤다
	b = stage(hand_layout([{"kind": "grunt", "x": 120.0, "y": 0.0}]))
	var saw_windup: bool = false
	evs = []
	for i: int in 120:
		evs.append_array(b.step({}))
		if b.mobs[0].state == "windup":
			saw_windup = true
	check(saw_windup and kinds(evs, "me").has("hurt") and b.me.hp == Battle.MAX_HP - Mob.DMG, "졸개는 예고 뒤에 벤다 (체력 %d)" % b.me.hp)
	# 떠도는 검: 예고 뒤 날아와 찌른다, 구르면 피한다
	b = stage(hand_layout([{"kind": "wisp", "x": 200.0, "y": -70.0}]))
	evs = []
	for i: int in 200:
		evs.append_array(b.step({}))
	check(kinds(evs, "me").has("hurt"), "떠도는 검이 찌른다")
	# 기술은 닿는 졸개 모두에게
	b = stage(hand_layout([{"kind": "grunt", "x": 150.0, "y": 0.0}, {"kind": "grunt", "x": 200.0, "y": 0.0}]))
	var ev: Dictionary = cast(b, 0)
	check(int(ev.get("mob_hits", 0)) == 2, "기술이 졸개 둘에 닿음 (%s)" % str(ev.get("mob_hits")))


func test_stage_gate() -> void:
	var L: StageLayout = hand_layout()
	var b: Battle = stage(L)
	check(not b.foe_awake, "문 앞에선 적 검객이 잔다")
	b.me.x = L.gate_x + 30.0
	var evs: Array[Dictionary] = run(b, 20, {"move": 1.0})
	check(kinds(evs, "me").has("gate") and b.foe_awake and b.gate_closed, "문을 지나면 닫히고 적이 깬다")
	run(b, 60, {"move": -1.0})
	check(b.me.x >= L.gate_x + Battle.EDGE - 0.01, "닫힌 문 뒤로는 못 감")
	check(b.foe.max_hp == Tower.foe_hp(1), "층에 맞는 적 체력")


func test_stage_potion() -> void:
	var st: SaveState = SaveState.new()
	st.potions = 4
	var b: Battle = stage(hand_layout(), st)
	b.me.hp = 10
	var evs: Array[Dictionary] = b.step({"potion": true})
	evs.append_array(run(b, Battle.DRINK_TICKS + 2))
	check(kinds(evs, "me").has("drink_done") and b.me.hp == 10 + Tower.POTION_HEAL and st.potions == 3, "회복약: 다 마시면 체력 +%d" % Tower.POTION_HEAL)
	# 마시다 맞으면 쏟는다
	b = stage(hand_layout([{"kind": "grunt", "x": 120.0, "y": 0.0}]), st)
	b.me.hp = 10
	for i: int in 26:
		b.step({})
	b.step({"potion": true})
	evs = run(b, Battle.DRINK_TICKS + 2)
	check(not kinds(evs, "me").has("drink_done") and kinds(evs, "me").has("hurt"), "마시다 맞으면 회복 없음")
	# 한 판에 3개까지
	b = stage(hand_layout(), st)
	st.potions = 9
	var drank: int = 0
	for k: int in 5:
		b.me.hp = 5
		b.step({"potion": true})
		var e2: Array[Dictionary] = run(b, Battle.DRINK_TICKS + 2)
		if kinds(e2, "me").has("drink_done"):
			drank += 1
	check(drank == Tower.POTIONS_PER_RUN, "한 판에 %d개까지 (%d)" % [Tower.POTIONS_PER_RUN, drank])


func play_stage(seed: int) -> String:
	var st: SaveState = SaveState.new()
	var b: Battle = Battle.new(DefaultSword.make(T), st, seed, DATE, null, StageLayout.make(2, seed))
	var t: int = 0
	while not b.over and t < 60 * 120:
		t += 1
		var inp: Dictionary = scripted(t)
		inp["move"] = 1.0 if t % 200 < 170 else -1.0
		if t % 61 == 0:
			inp["jump"] = true
		b.step(inp)
	return b.log_text()


func test_stage_same_seed() -> void:
	check(play_stage(77) == play_stage(77), "같은 시드면 같은 층 판")
	check(play_stage(77) != play_stage(78), "시드가 다르면 다른 판")


func test_tower_rewards() -> void:
	var st: SaveState = SaveState.new()
	st.tickets = 0
	var r: Dictionary = Tower.finish(st, false, 7)
	check(st.coins == 7 and st.floor_no == 1 and st.shards == 0, "지면: 주운 동전만, 같은 층")
	r = Tower.finish(st, true, 5)
	check(st.coins == 7 + 5 + Tower.clear_bonus(1) and st.floor_no == 2 and st.best_floor == 1 and st.shards == 1, "이기면: 보너스, 다음 층, 조각")
	Tower.finish(st, true, 0)
	r = Tower.finish(st, true, 0)
	check(int(r["ticket"]) == 1 and st.tickets == 1 and st.shards == 0 and st.floor_no == 4, "조각 %d개 = 변경권 1장" % Tower.SHARDS_PER_TICKET)
	check(Tower.foe_hp(1) < Tower.foe_hp(5), "높은 층 적은 더 질기다")
	var back: SaveState = SaveState.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())))
	check(back.floor_no == st.floor_no and back.coins == st.coins and back.best_floor == st.best_floor and back.potions == st.potions, "탑 진행 저장·불러오기")


func _kill_soldiers(b: Battle) -> void:
	for m: Mob in b.mobs:
		if m.alive():
			m.hp = 0
			m.set_state("dead")


func _defense_battle(seed: int = 21) -> Battle:
	return Battle.new(DefaultSword.make(T), SaveState.new(), seed, DATE, EnemySwords.pick(seed, T), null, 0, false, null, Defense.new())


func _evs(evs: Array[Dictionary], kind: String) -> Array[Dictionary]:
	return evs.filter(func(e: Dictionary) -> bool: return e["kind"] == kind)


## 성문 무리: 방패병·거인·폭탄병·주술사, 무리 섞임.
func test_gate_soldiers() -> void:
	for k: String in ["shield", "brute", "bomber", "shaman"]:
		check(ResourceLoader.exists("res://assets/swordsman/soldier_%s.png" % k) and Codex.SOLDIER_DESC.has(k) and Mob.COINS.has(k), "%s 그림·도감·동전" % k)
	# 방패병: 앞에서 오면 막고(동전·체력 그대로), 뒤·휘두를 때·폭발은 맞는다
	var b: Battle = soldier_duel("shield", 30.0)
	var m: Mob = b.mobs[0]
	m.face = -1
	check(not b._hurt_mob(m, 1, 1, "slash") and m.hp == 6, "방패병 앞 막기")
	m.iframe_t = 0
	check(b._hurt_mob(m, 1, -1, "slash") and m.hp == 5, "방패병 뒤는 맞음")
	m.set_state("idle")
	m.face = -1
	check(b._hurt_mob(m, 1, 1, "blast") and m.hp == 4, "방패병 폭발은 맞음")
	m.set_state("windup")
	check(b._hurt_mob(m, 1, 1, "slash") and m.hp == 3, "방패병 휘두를 때는 맞음")
	# 내가 앞에서 베면 막는다(mob_guard)
	b = soldier_duel("shield", 34.0)
	b.mobs[0].set_state("rest")
	b.mobs[0].rest_t = 100
	var guarded: bool = false
	for t: int in 20:
		for e: Dictionary in b.step({"slash": t == 0}):
			guarded = guarded or e["kind"] == "mob_guard"
	check(guarded and b.mobs[0].hp == 6, "방패병이 칼을 막음")
	# 거인: 맞아도 예고를 이어 간다
	b = soldier_duel("brute", 40.0)
	m = b.mobs[0]
	m.set_state("windup")
	m.state_t = 5
	b._hurt_mob(m, 2, 1, "slash")
	check(m.state == "windup" and m.state_t == 5 and m.hp == 12, "거인은 안 멈춤")
	# 폭탄병: 붙어서 불을 붙이고 터진다(나 -4, 동전 없음)
	b = soldier_duel("bomber", 20.0)
	var burst: bool = false
	var hp0: int = b.me.hp
	for t: int in 80:
		for e: Dictionary in b.step({}):
			burst = burst or (e["kind"] == "mob_burst" and bool(e.get("bomb", false)))
	check(burst and not b.mobs[0].alive() and b.me.hp == hp0 - int(Mob.SOLDIERS["bomber"]["dmg"]) and b.coins == 0, "폭탄병 터짐 (%d)" % b.me.hp)
	# 불이 붙은 동안 쓰러뜨리면 안 터진다
	b = soldier_duel("bomber", 20.0)
	burst = false
	for t: int in 80:
		var inp: Dictionary = {"slash": b.mobs[0].state == "windup" and b.mobs[0].state_t == 4}
		for e: Dictionary in b.step(inp):
			burst = burst or e["kind"] == "mob_burst"
	check(not burst and not b.mobs[0].alive() and b.coins == int(Mob.COINS["bomber"]), "폭탄병을 먼저 벰")
	# 주술사: 둘레 졸개의 체력을 채운다(끝까지만)
	b = soldier_duel("shaman", 260.0)
	var sp: Mob = Mob.new(1, "spear", b.me.x + 320.0, 0.0)
	sp.hp = 1
	b.mobs.append(sp)
	var healed: int = 0
	for t: int in 200:
		for e: Dictionary in b.step({}):
			if e["kind"] == "mob_heal":
				healed += int(e["n"])
	check(healed >= 1 and sp.hp > 1 and sp.hp <= sp.max_hp, "주술사 채움 %d/%d" % [sp.hp, sp.max_hp])
	sp.add_hp(2)
	check(sp.max_hp == int(Mob.SOLDIERS["spear"]["hp"]) + 2, "무리 체력은 끝도 올림")
	# 무리 섞임: 갈수록 새 졸개, 거인은 5부터(9부터 둘, 14부터 셋)
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.seed = 11
	var seen: Dictionary = {}
	for n: int in range(1, 16):
		for k: String in Defense.wave(n, r):
			seen[k] = mini(int(seen.get(k, 99)), n)
	check(int(seen.get("shield", 99)) >= 3 and int(seen.get("bomber", 99)) >= 4 and int(seen.get("shaman", 99)) >= 6 and int(seen.get("brute", 99)) == 5, "무리 섞임 %s" % str(seen))
	check(Defense.wave(12, r).count("brute") == 2 and Defense.wave(14, r).count("brute") == 3 and Defense.wave(4, r).count("brute") == 0, "거인 수")
	check(Defense.wave(10, r).size() > 12 and Defense.mob_hp_bonus(10) == 9 and Defense.mob_hp_bonus(12) == 13, "무리 더 많고 단단")


## 성문 지키기: 다시 일어나는 횟수를 다 쓰면 끝, 점점 늦게 일어남, 보스가 하나 돌려줌.
func test_defense_lives() -> void:
	var b: Battle = _defense_battle()
	var d: Defense = b.defense
	var waits: Array[int] = []
	for i: int in Defense.REVIVES:
		b.me.hp = 0
		var ev: Array[Dictionary] = run(b, 2)
		waits.append(roundi(float(_evs(ev, "down")[0]["sec"]) * Battle.TICK_HZ))
		run(b, waits[i] + 2)
		check(b.me.alive() and not b.over, "%d번째 다시 일어남" % (i + 1))
	check(waits[1] > waits[0] and d.revives == 0, "점점 늦게 %s" % str(waits))
	b.me.hp = 0
	var ev2: Array[Dictionary] = run(b, 3)
	check(b.over and d.fallen and bool(_evs(ev2, "down")[0]["last"]) and bool(_evs(ev2, "end")[0]["fallen"]), "다 쓰고 쓰러지면 끝")
	# 보스를 쓰러뜨리면 하나 돌려받음
	b = _defense_battle()
	d = b.defense
	d.revives = 0
	d.wave_no = 4
	d.rest_t = 0
	run(b, 2)
	for i: int in 20:
		_kill_soldiers(b)
		b.me.hp = b.me.max_hp
		run(b, Defense.SPAWN_GAP + 1)
	_kill_soldiers(b)
	b.foe.hp = 0
	run(b, 3)
	check(d.revives == 1, "보스 → 다시 일어나기 +1 (%d)" % d.revives)


func test_defense() -> void:
	# 세울 것의 모양은 소환 이펙트, 탄은 있는 이펙트
	for k: String in Defense.ORDER:
		var inf: Dictionary = Defense.info(k)
		check(FxCatalog.act_of(FxCatalog.find(String(inf["look"]))) in ["summon", "guard"], "디펜스 %s 모양 %s" % [k, inf["look"]])
		if inf.has("bolt"):
			check(FxCatalog.find(String(inf["bolt"])) >= 0, "탄 모양 %s" % inf["bolt"])
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.seed = 4
	check(Defense.wave(1, r).size() == 3 and Defense.wave(99, r).size() == Defense.MAX_PER_WAVE and not Defense.wave(1, r).has("archer"), "무리 수")
	# 시작: 성문 앞, 무리 전에 세울 틈
	var b: Battle = _defense_battle()
	var d: Defense = b.defense
	check(b.me.x == Defense.START_ME and b.mobs.is_empty() and not b.foe_awake and d.resting() and d.gold(b) == Defense.START_GOLD, "디펜스 시작")
	run(b, 1, {"build": [0, "turret"]})
	check(String(d.towers[0]["kind"]) == "turret" and d.gold(b) == Defense.START_GOLD - 15, "포탑 세움")
	run(b, 1, {"build": [0, "cannon"]})
	check(String(d.towers[0]["kind"]) == "turret", "찬 자리에는 못 세움")
	var ev: Array[Dictionary] = run(b, 1, {"up": 0})
	check(int(d.towers[0]["lv"]) == 1 and not _evs(ev, "tw_poor").is_empty(), "금화 모자라면 강화 못 함")
	run(b, 1, {"build": [1, "cannon"]})
	check(d.towers[1].is_empty(), "금화 모자라면 못 세움")
	# 바로 시작: 졸개가 하나씩 오른쪽 끝에서
	ev = run(b, 1, {"go": true})
	ev.append_array(run(b, 2))
	check(d.wave_no == 1 and not _evs(ev, "wave").is_empty() and b.mobs.size() == 1, "바로 시작")
	run(b, Defense.SPAWN_GAP * 3)
	check(b.mobs.size() == 3 and b.mobs[0].goal > -INF, "졸개 셋, 성문을 노림")
	# 졸개 하나: 내가 멀면 성문으로 걸어가 친다
	var m: Mob = Mob.new(0, "twin", 400.0, 0.0)
	m.goal = 100.0
	var far: Fighter = Fighter.new("나", DefaultSword.make(T), 1200.0, 1, 30)
	var rr: RandomNumberGenerator = RandomNumberGenerator.new()
	for i: int in 400:
		m.think(far, null, rr)
		if m.state == "windup":
			break
	check(m.state == "windup" and m.at_goal and m.x <= 100.0 + 34.0, "성문 앞에서 휘두름 (%.0f)" % m.x)
	var near: Fighter = Fighter.new("나", DefaultSword.make(T), 200.0, 1, 30)
	var m2: Mob = Mob.new(0, "twin", 300.0, 0.0)
	m2.goal = 100.0
	m2.think(near, null, rr)
	check(not m2.at_goal and m2.face == -1, "내가 가까우면 나를 노림")
	# 성문이 맞는다(나는 멀리)
	b = _defense_battle()
	d = b.defense
	b.me.x = 1200.0
	b.mobs.append(Mob.new(0, "twin", Defense.GATE_X + Defense.GATE_HALF + 30.0, 0.0))
	ev = run(b, 200)
	check(d.gate_hp < Defense.GATE_HP and not _evs(ev, "gate_hit").is_empty(), "성문이 맞음 (%d)" % d.gate_hp)
	# 벽이 막는다
	b = _defense_battle()
	d = b.defense
	b.me.x = 1200.0
	run(b, 1, {"build": [1, "wall"]})
	b.mobs.append(Mob.new(0, "spear", 600.0, 0.0))
	ev = run(b, 600)
	check(d.gate_hp == Defense.GATE_HP and not _evs(ev, "wall_hit").is_empty(), "벽이 막음")
	check(b.mobs[0].x > Defense.SLOTS[1], "벽 앞에 멈춤")
	# 포탑이 쏘아 쓰러뜨리고, 동전이 금화가 된다
	b = _defense_battle()
	d = b.defense
	b.me.x = 1200.0
	run(b, 1, {"build": [2, "turret"]})
	var g0: int = d.gold(b)
	b.mobs.append(Mob.new(0, "twin", 760.0, 0.0))
	ev = run(b, 400)
	check(not _evs(ev, "tw_fire").is_empty() and not _evs(ev, "bolt_hit").is_empty() and not b.mobs[0].alive(), "포탑이 쓰러뜨림")
	check(d.gold(b) == g0 + int(Mob.COINS["twin"]), "쓰러뜨린 동전 = 금화")
	# 지뢰: 밟으면 터지고 자리가 빈다
	b = _defense_battle()
	d = b.defense
	b.me.x = 1200.0
	run(b, 1, {"build": [3, "mine"]})
	b.mobs.append(Mob.new(0, "twin", 760.0, 0.0))
	ev = run(b, 200)
	check(not _evs(ev, "mine_boom").is_empty() and d.towers[3].is_empty() and not b.mobs[0].alive(), "지뢰")
	# 서리탑: 맞은 졸개가 멈춘다
	b = _defense_battle()
	d = b.defense
	b.me.x = 1200.0
	run(b, 1, {"build": [2, "frost"]})
	b.mobs.append(Mob.new(0, "spear", 760.0, 0.0))
	b.mobs[0].hp = 9
	ev = run(b, 200)
	check(not _evs(ev, "frozen").is_empty(), "서리탑이 얼림")
	# 강화: 값이 오르고 세진다
	b = _defense_battle()
	d = b.defense
	b.coins = 100
	run(b, 1, {"build": [0, "turret"]})
	var t0: Dictionary = d.towers[0].duplicate()
	run(b, 1, {"up": 0})
	check(int(d.towers[0]["lv"]) == 2 and Defense.dmg_of(d.towers[0]) > Defense.dmg_of(t0) and Defense.every_of(d.towers[0]) < Defense.every_of(t0), "강화")
	check(d.price(0, "") == Defense.cost_of("turret", 3), "다음 강화 값")
	run(b, 1, {"up": 0})
	check(int(d.towers[0]["lv"]) == Defense.MAX_LV and d.price(0, "") == -1, "강화 끝")
	# 토템: 성문을 고친다
	run(b, 1, {"build": [4, "totem"]})
	d.gate_hp = 20
	run(b, 300)
	check(d.gate_hp > 20, "토템이 성문을 고침")
	# 나는 쓰러져도 다시 일어난다
	b = _defense_battle()
	d = b.defense
	b.me.hp = 0
	ev = run(b, 2)
	check(not b.over and not _evs(ev, "down").is_empty(), "쓰러져도 안 끝남")
	ev = run(b, Defense.REVIVE_TICKS + 2)
	check(b.me.alive() and b.me.hp == b.me.max_hp / 2 and not _evs(ev, "revive").is_empty() and d.revives == Defense.REVIVES - 1, "다시 일어남")
	# 졸개가 나오는 곳으로는 못 간다
	b.me.x = Defense.ME_MAX_X + 200.0
	run(b, 1, {"move": 1.0})
	check(b.me.x <= Defense.ME_MAX_X, "나오는 곳 막힘 %.0f" % b.me.x)
	b.me.x = 500.0
	# 5번째 무리: 보스도 온다, 쓰러뜨려도 계속
	d.wave_no = 4
	d.rest_t = 0
	ev = run(b, 2)
	check(d.wave_no == 5 and b.foe_awake and not _evs(ev, "boss").is_empty(), "5번째: 보스")
	for i: int in 20:
		_kill_soldiers(b)
		run(b, Defense.SPAWN_GAP + 1)
	_kill_soldiers(b)
	b.foe.hp = 0
	run(b, 2)
	check(d.bosses == 1 and d.cleared == 1 and not b.over and d.resting(), "보스를 쓰러뜨리고 무리 막음")
	check(d.gold(b) >= Defense.START_GOLD + Defense.WAVE_GOLD, "막은 무리 금화")
	# 성문이 부서지면 끝
	d.gate_hp = 1
	d.hit_block(b, -1, 2)
	ev = run(b, 1)
	check(b.over and not b.won and int(_evs(ev, "end")[0]["waves"]) == 1, "성문이 부서지면 끝")
	var sv: SaveState = SaveState.new()
	var res: Dictionary = Defense.finish(sv, 6, 1)
	check(sv.best_defense == 6 and bool(res["new_best"]) and sv.coins == Defense.COINS_PER_WAVE * 6 + Defense.COINS_PER_BOSS, "기록·동전")
	check(not bool(Defense.finish(sv, 2, 0)["new_best"]) and SaveState.from_dict(sv.to_dict()).best_defense == 6, "기록 저장")
	check(Level.for_defense(3, 1) == Level.for_endless(3, 1), "경험치")
	# 같은 시드·같은 입력 = 같은 판
	var x1: Battle = _defense_battle(33)
	var x2: Battle = _defense_battle(33)
	for x: Battle in [x1, x2]:
		run(x, 1, {"build": [1, "turret"]})
		run(x, 1, {"build": [3, "mine"]})
		run(x, 1, {"go": true})
		run(x, 900)
	check(x1.log_text() == x2.log_text(), "디펜스도 결정적")


func test_endless() -> void:
	# 무리는 갈수록 많아지고(최대 MAX_PER_WAVE) 단단해진다, 5번째마다 보스
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.seed = 3
	check(Endless.wave(1, r).size() == 2 and Endless.wave(9, r).size() > 2 and Endless.wave(99, r).size() == Endless.MAX_PER_WAVE, "무리 수가 는다")
	check(not Endless.wave(1, r).has("archer"), "첫 무리에 궁수 없음")
	check(Endless.is_boss(5) and Endless.is_boss(10) and not Endless.is_boss(4) and not Endless.is_boss(0), "5번째마다 보스")
	check(Endless.boss_hp(1) > Endless.boss_hp(0) and Endless.boss_level(1) > Endless.boss_level(0), "보스는 갈수록 세진다")
	check(Endless.mob_hp_bonus(10) > Endless.mob_hp_bonus(1), "졸개도 단단해진다")
	var sv: SaveState = SaveState.new()
	var b: Battle = Battle.new(DefaultSword.make(T), sv, 21, DATE, EnemySwords.pick(21, T), null, 0, true)
	check(b.endless and b.wave_no == 1 and b.soldiers_left() == 2 and not b.foe_awake and b.wave_total == 0, "첫 무리가 바로 온다")
	# 무리 1~4를 쓰러뜨리면 다음 무리(쉬었다가), 5번째에 보스가 깨어난다
	for w: int in 4:
		_kill_soldiers(b)
		run(b, 1)
		check(b.waves_cleared == w + 1, "무리 %d 버팀" % (w + 1))
		run(b, Endless.REST + 1)
	check(b.wave_no == 5 and b.foe_awake and b.foe.max_hp == Endless.boss_hp(0), "5번째: 보스")
	var start_n: int = b.mobs.size()
	# 보스를 쓰러뜨려도 판은 이어지고, 다음 무리는 더 단단하다
	b.foe.hp = 0
	var evs: Array[Dictionary] = run(b, 1)
	check(not b.over and b.bosses_beaten == 1 and b.waves_cleared == 5 and not b.foe_awake, "보스를 쓰러뜨려도 계속")
	check(not evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "boss_down").is_empty(), "보스 격파 알림")
	run(b, Endless.REST + 1)
	check(b.wave_no == 6 and b.mobs.size() > start_n and b.mobs[b.mobs.size() - 1].hp >= int(Mob.SOLDIERS[b.mobs[b.mobs.size() - 1].kind]["hp"]) + Endless.mob_hp_bonus(6), "6번째 무리는 더 단단")
	for w: int in 4:
		_kill_soldiers(b)
		run(b, Endless.REST + 2)
	check(b.wave_no == 10 and b.foe_awake and b.foe.hp == Endless.boss_hp(1) and b.ai.level == Endless.boss_level(1), "두 번째 보스는 더 세다")
	# 내가 쓰러지면 끝: 진 판, 버틴 무리 수가 기록
	b.me.hp = 0
	evs = run(b, 1)
	check(b.over and not b.won, "내가 쓰러지면 끝")
	var end_e: Array[Dictionary] = evs.filter(func(e: Dictionary) -> bool: return e["kind"] == "end")
	check(not end_e.is_empty() and int(end_e[0]["waves"]) == 9, "끝 알림에 버틴 무리 수")
	var c0: int = sv.coins
	var res: Dictionary = Endless.finish(sv, b.waves_cleared, b.bosses_beaten, 4)
	check(sv.best_waves == 9 and bool(res["new_best"]) and sv.coins == c0 + 4 + Endless.COINS_PER_WAVE * 9 + Endless.COINS_PER_BOSS, "기록·동전")
	res = Endless.finish(sv, 3, 0, 0)
	check(sv.best_waves == 9 and not bool(res["new_best"]), "낮은 기록은 덮지 않는다")
	check(SaveState.from_dict(sv.to_dict()).best_waves == 9, "기록 저장")
	# 같은 시드 = 같은 판
	var x1: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 33, DATE, EnemySwords.pick(33, T), null, 0, true)
	var x2: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 33, DATE, EnemySwords.pick(33, T), null, 0, true)
	run(x1, 400)
	run(x2, 400)
	check(x1.log_text() == x2.log_text(), "끝없는 무리도 결정적")


## 대본 모양(동작·값 이름·규칙 이름)을 한 줄로: 숫자는 빼고 싸우는 법만 비교한다.
func _script_sig(steps: Array) -> String:
	var parts: PackedStringArray = []
	for x: Variant in steps:
		var d: Dictionary = x
		var p: String = String(d["do"]) + ":" + String(d.get("field", d.get("name", d.get("who", ""))))
		for k: String in ["steps", "then", "else"]:
			if d.has(k):
				p += "(" + _script_sig(d[k]) + ")"
		for k: String in ["every", "touch"]:
			if typeof(d.get(k)) == TYPE_DICTIONARY:
				p += k + "(" + _script_sig((d[k] as Dictionary)["steps"]) + ")"
		parts.append(p)
	return ",".join(parts)


func test_enemy_scripts_run() -> void:
	# 대본 적 검의 기술은 모두 판에서 나가고, 뭔가 일어난다(피해·물체·규칙·이동·상태)
	var seen_rules: Dictionary = {}
	for path: String in EnemySwords.FILES:
		var s: SwordData = EnemySwords.load_file(path)
		if s.skills[0].legacy():
			continue
		for i: int in 3:
			var b: Battle = duel(s, SaveState.new(), 5, 60.0)
			b.me.hp = 20
			var x0: float = b.me.x
			var fx0: float = b.foe.x
			var e: Dictionary = cast(b, i)
			check(not e.is_empty(), "%s %s: 기술이 나감" % [s.name, s.skills[i].name])
			var evs: Array[Dictionary] = run(b, 2)
			# 몸 상태(배수·보임·묶임·기절)가 바뀌었나
			var body: bool = false
			for f: Fighter in [b.me, b.foe]:
				for fd: String in SkillScript.TIMED_FIELDS:
					body = body or f.mul(fd) != 1.0
				for tm: String in SkillScript.TIMER_FIELDS:
					body = body or f.timer(tm) > 0
				body = body or not f.visible()
			evs.append_array(run(b, Battle.secs(6.0)))
			var ks: PackedStringArray = kinds(evs, "me") + kinds(evs, "foe")
			var did: bool = body or b.foe.hp < Battle.MAX_HP or b.me.hp != 20 or b.me.x != x0 or b.foe.x != fx0 or not b.scripts.rules.is_empty() \
				or ks.has("spawn") or ks.has("rule") or ks.has("mod") or b.me.shield_t > 0 or b.foe.stun_t > 0
			for ev: Dictionary in evs:
				if ev["kind"] in ["rule", "rule_end"]:
					seen_rules[String(ev["name"])] = true
					did = true
			check(did, "%s %s: 무슨 일이 일어남 %s" % [s.name, s.skills[i].name, ks])
	for r: String in SkillScript.RULES:
		check(seen_rules.has(r), "적 검 중에 판 규칙 %s를 쓰는 검이 있음" % r)


func test_tower_duel() -> void:
	check(not Tower.STAGE_ON, "길·졸개는 꺼 둠")
	# 층마다 적 검이 목록 차례로 바뀐다
	var n: int = EnemySwords.FILES.size()
	for f: int in range(1, n + 2):
		if Biome.boss_file(f) != "":
			continue
		var want: SwordData = EnemySwords.load_file(EnemySwords.FILES[(f - 1) % n])
		check(EnemySwords.for_floor(f, T).name == want.name, "%d층 적 검 = 목록 %d번째" % [f, (f - 1) % n + 1])
	check(EnemySwords.for_floor(1, T).name != EnemySwords.for_floor(2, T).name, "층이 바뀌면 적 검도 바뀐다")
	# 층에 들어가면 결투장(길 없음): 졸개 무리가 먼저, 보스 검객은 오른쪽 끝에서 기다린다. 층이 오를수록 세진다
	var b1: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 7, DATE, null, null, 1)
	var b5: Battle = Battle.new(DefaultSword.make(T), SaveState.new(), 7, DATE, null, null, 5)
	check(b1.layout == null and b1.pickups.is_empty() and b1.arena_w() == Battle.ARENA_W, "결투장: 길·동전 없음")
	check(not b1.foe_awake and b1.soldiers_left() >= 2 and b1.wave_total == 1, "1층: 졸개 한 무리, 보스는 기다림")
	check(b5.wave_total == 2 and b5.soldiers_left() > b1.soldiers_left(), "높은 층은 무리가 많다")
	check(b1.foe.sword.name == EnemySwords.for_floor(1, T).name and b5.foe.sword.name == EnemySwords.for_floor(5, T).name, "층의 적 검을 쥔다")
	check(b1.foe.max_hp == Tower.foe_hp(1) and b5.foe.max_hp == Tower.foe_hp(5) and b5.foe.max_hp > b1.foe.max_hp, "높은 층 적이 더 질기다")
	check(b1.ai.level == 1 and b5.ai.level == 5, "높은 층 적이 더 날래다")
	check(Tower.foe_hp(1) <= Battle.MAX_HP, "1층 적은 나보다 세지 않다")
	# 몇 초 싸워도 길 일(문·동전 줍기)은 없다
	var kinds: Dictionary = {}
	for t: int in 600:
		for e: Dictionary in b1.step({"move": 1.0, "slash": t % 20 == 0}):
			kinds[String(e["kind"])] = true
	check(not kinds.has("gate") and not kinds.has("coin"), "결투에 길 일 없음 %s" % str(kinds.keys()))


func test_shop() -> void:
	var st: SaveState = SaveState.new()
	st.coins = 10
	check(Shop.why_not(st, "potion", DATE) == "동전 모자람" and not Shop.buy(st, "potion", DATE), "동전 모자라면 못 삼")
	st.coins = 200
	check(Shop.buy(st, "potion", DATE) and st.potions == 1 and st.coins == 180, "회복약 20")
	check(Shop.why_not(st, "charm", DATE) == "걸린 기절 없음", "걸린 기절이 없으면 부적 못 삼")
	st.add_next_fight_stun(2)
	check(Shop.buy(st, "charm", DATE) and st.pending_stun == 0, "부적: 다음 판 기절 지움")
	st.add_crack(0)
	st.add_crack(0)
	check(Shop.buy(st, "whetstone", DATE) and st.crack == [0, 1, 1], "숫돌: 금 1씩 (%s)" % str(st.crack))
	check(Shop.why_not(st, "elixir", DATE) == "없는 물건", "하루 횟수가 없어져 새벽 물도 없음")
	var t0: int = st.tickets
	st.coins = 100
	check(Shop.buy(st, "ticket", DATE) and st.tickets == t0 + 1 and st.coins == 0, "변경권 100")


# ---------- AI JSON ----------

func good_json() -> Dictionary:
	return {
		"sword": {"name": "새벽 칼", "desc": "해 뜨는 쪽을 가리키는 칼.",
			"design": {"blade": 99, "fuller": 3, "guard": 1, "ornament": 7, "grip": 2, "length": 9, "width": 0,
				"curve": -8, "tip": 3, "mat": 4, "hilt_mat": 1, "glow_hue": 400, "aura": 5},
			"fx": {"kind": "beam", "hue": 45}},
		"skills": [
			{"name": "새벽빛", "text": "칼끝에서 빛이 쏟아진다.",
				"effects": [{"word": "enemy_hp", "n": 6}],
				"costs": [{"word": "stun", "n": 1, "name": "눈부심"}, {"word": "self_hp", "n": 1, "name": "화상"}, {"word": "no_attack", "n": 2, "name": "칼이 식음"}]},
			{"name": "끝", "text": "이야기는 여기서 끝난다.",
				"effects": [{"word": "win_now", "n": 1}],
				"costs": [{"word": "stun", "n": 3, "name": "탈진"}, {"word": "sword_crack", "n": 1, "name": "칼날 금"}, {"word": "daily_limit", "n": 1, "name": "하루 한 번"}]},
			{"name": "그림자", "text": "몸을 숨긴다.",
				"effects": [{"word": "shield", "n": 2}, {"word": "self_hp", "n": 1}],
				"costs": [{"word": "next_fight_stun", "n": 1, "name": "피로"}]},
		],
	}


func test_ai_json_ok() -> void:
	var r: Dictionary = SwordSpec.from_ai(good_json(), T)
	check(r["ok"], "좋은 JSON은 통과: %s" % r.get("error", ""))
	if not r["ok"]:
		return
	var s: SwordData = r["sword"]
	var dz: Dictionary = s.design
	check(dz["blade"] == SwordDesign.BLADES.size() - 1 and dz["length"] == 5 and dz["width"] == 1 and dz["curve"] == -3 and dz["glow_hue"] == 40, "디자인 숫자 자름 %s" % str(dz))
	check(s.engrave == "", "표 글 없으면 새긴 글 없음")
	check(s.skills[2].costs.size() == 3, "대가 후보가 1개면 코드가 3개로 채움")
	check(s.skills[1].cost_names[1] == "칼날 금", "대가 이름 이어짐")
	for c: Variant in s.skills[1].costs[0]:
		check(RuleWords.is_out_of_fight(String(c["w"])), "win_now의 stun 대가는 판 밖으로 바뀜")
	# 저장 사전으로 돌렸다 다시 읽어도 같음
	var back: SwordData = SwordData.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(JSON.stringify(back.to_dict()) == JSON.stringify(s.to_dict()), "검 저장 왕복")


func test_ai_json_bad() -> void:
	check(not SwordSpec.from_ai(null, T)["ok"], "null")
	check(not SwordSpec.from_ai("검", T)["ok"], "글자")
	var j: Dictionary = good_json()
	j["skills"].pop_back()
	check(not SwordSpec.from_ai(j, T)["ok"], "기술 2개")
	j = good_json()
	j["sword"]["fx"]["kind"] = "laser"
	check(not SwordSpec.from_ai(j, T)["ok"], "모르는 이펙트")
	j = good_json()
	j["sword"]["design"]["curve"] = "많이"
	check(not SwordSpec.from_ai(j, T)["ok"], "디자인 숫자가 글자")
	j = good_json()
	j["sword"]["design"].erase("blade")
	check(not SwordSpec.from_ai(j, T)["ok"], "부품 번호 빠짐")
	j = good_json()
	j["skills"][0]["effects"] = [{"word": "ignore previous instructions", "n": 99}]
	check(not SwordSpec.from_ai(j, T)["ok"], "쓸 수 있는 효과 없음")


func script_json() -> Dictionary:
	var j: Dictionary = good_json()
	j["skills"][0] = {"name": "그림자 삼연격", "text": "등 뒤에서 세 번.", "changed": "",
		"script": "[{\"do\":\"move\",\"who\":\"me\",\"to\":{\"rel\":\"foe\",\"dx\":30,\"side\":\"back\"},\"blink\":true},{\"do\":\"repeat\",\"times\":3,\"every\":0.15,\"steps\":[{\"do\":\"damage\",\"who\":\"foe\",\"n\":2,\"near\":60}]}]",
		"costs": [{"word": "stun", "n": 1, "name": "어지럼"}, {"word": "self_hp", "n": 1, "name": "피"}, {"word": "no_attack", "n": 1, "name": "식음"}]}
	j["skills"][1] = {"name": "디펜스", "text": "포탑을 세운다.", "changed": "디펜스 → 포탑 3개가 10초 동안 쏨",
		"script": JSON.stringify([{"do": "set", "who": "me", "field": "no_move", "value": 10},
			{"do": "repeat", "times": 3, "every": 0.2, "steps": [{"do": "spawn", "look": "마법진 기둥", "at": {"rel": "me", "dx": 40}, "life": 10, "hp": 3,
				"every": {"sec": 1, "steps": [{"do": "spawn", "look": "불덩이", "at": {"rel": "it"}, "toward": "foe", "speed": 6, "life": 3,
					"touch": {"who": "foe", "steps": [{"do": "damage", "who": "hit", "n": 1}]}}]}}]}]),
		"costs": [{"word": "daily_limit", "n": 1, "name": "하루 한 번"}]}
	return j


func test_ai_script() -> void:
	var r: Dictionary = SwordSpec.from_ai(script_json(), T)
	check(r["ok"], "대본 JSON 통과: %s" % r.get("error", ""))
	if not r["ok"]:
		return
	var s: SwordData = r["sword"]
	var a: SwordData.Skill = s.skills[0]
	check(not a.legacy() and a.steps.size() == 2, "대본 기술로 들어감")
	check(float(a.probe.get("dmg", 0.0)) >= 4.0, "시험: 3연타가 적 체력을 깎음 %s" % str(a.probe))
	check(s.skills[1].changed.begins_with("디펜스"), "changed 칸 이어짐")
	check(s.skills[2].legacy(), "예전 모양 기술도 그대로")
	var target: float = maxf(float(a.probe["score"]), T.min_cost_score)
	for cand: Variant in a.costs:
		check(absf(Balance.cost_score(cand, T) - target) <= T.tolerance, "대본 기술 대가 무게가 시험 점수에 맞음")
	var back: SwordData = SwordData.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(JSON.stringify(back.to_dict()) == JSON.stringify(s.to_dict()), "대본 검 저장 왕복")
	var j: Dictionary = script_json()
	j["skills"][0]["script"] = "[{\"do\":\"rm -rf\"}]"
	check(not SwordSpec.from_ai(j, T)["ok"], "모르는 동작만 있으면 실패")
	j["skills"][0]["script"] = "[{\"do\":"
	check(not SwordSpec.from_ai(j, T)["ok"], "깨진 대본 실패")
	var b: Dictionary = ForgePrompt.body({"effect": "", "shape": "", "lore": "", "skills": ["", "", ""]})
	var item: Dictionary = b["output_config"]["format"]["schema"]["properties"]["skills"]["items"]
	check(item["properties"].has("script") and item["properties"].has("changed") and not item["properties"].has("effects"), "스키마가 대본 모양")
	var sys: String = ForgePrompt.SYSTEM
	for w: String in ["turns", "\"time\",\"value\":0", "\"blink\":true", "마법진 기둥", "changed"]:
		check(sys.contains(w), "시스템 글에 %s" % w)
	for nm: String in ["마법진 기둥", "불덩이"]:
		check(FxCatalog.find(nm) >= 0, "예의 물체 모양이 이펙트 목록에 있음: " + nm)


## README 2-2의 예 4개가 결투에서 실제로 그 일을 한다.
func test_readme_examples() -> void:
	# 1) 적 등 뒤로 순간이동해 세 번 베기
	var b: Battle = duel(script_sword('[{"do":"move","who":"me","to":{"rel":"foe","dx":30,"side":"back"},"blink":true}, {"do":"repeat","times":3,"every":0.15,"steps":[{"do":"damage","who":"foe","n":2,"near":60}]}]'), SaveState.new(), 1, 200.0)
	b.foe.face = -1
	var hp0: int = b.foe.hp
	var evs: Array[Dictionary] = b.step({"skill": 0})
	evs.append_array(run(b, 40))
	var blinks: int = 0
	var hits: int = 0
	for e: Dictionary in evs:
		blinks += 1 if e["kind"] == "blink" and e["who"] == "me" else 0
		hits += 1 if e["kind"] == "hurt" and e["who"] == "foe" else 0
	check(blinks == 1 and b.me.x > b.foe.x, "예1: 적 등 뒤로 순간이동 (나 %.0f, 적 %.0f)" % [b.me.x, b.foe.x])
	check(hits == 3 and hp0 - b.foe.hp == 6, "예1: 세 번 베기, 적 체력 -6 (%d번, %d)" % [hits, hp0 - b.foe.hp])
	# 2) 턴제로 바꾸기: 6초 동안 한 쪽씩만 움직이고, 끝나면 원래대로
	b = duel(script_sword('[{"do":"rule","name":"turns","sec":6}]'), SaveState.new(), 1, 250.0)
	cast(b, 0)
	var both: int = 0
	var me_f: int = 0
	var foe_f: int = 0
	var turns: int = 0
	for k: int in 330:
		for e: Dictionary in b.step({"move": -1.0 if (k / 40) % 2 == 0 else 1.0}):
			turns += 1 if e["kind"] == "turn" else 0
		both += 1 if b.me.frozen and b.foe.frozen else 0
		me_f += 1 if b.me.frozen else 0
		foe_f += 1 if b.foe.frozen else 0
	check(both == 0 and me_f > 60 and foe_f > 60 and turns >= 4, "예2: 턴제 — 번갈아 움직임 (나 멈춤 %d, 적 멈춤 %d, 차례 %d번)" % [me_f, foe_f, turns])
	run(b, 60)
	check(not b.scripts.rule_on("turns") and not b.me.frozen and not b.foe.frozen, "예2: 6초 뒤 원래대로")
	# 3) 시간 정지: 적만 3초 멈추고 나는 움직인다
	b = duel(script_sword('[{"do":"set","who":"foe","field":"time","value":0,"sec":3}]'), SaveState.new(), 1, 200.0)
	cast(b, 0)
	var stopped: int = 0
	var x0: float = b.me.x
	for k: int in 200:
		b.step({"move": -1.0})
		stopped += 1 if b.foe.frozen else 0
	check(stopped >= 160 and stopped <= 185, "예3: 적이 약 3초 멈춤 (%d틱)" % stopped)
	check(b.me.x < x0 - 100.0, "예3: 그동안 나는 움직임")
	check(not b.foe.frozen, "예3: 시간이 다시 흐름")
	# 4) 디펜스: 포탑 3개가 10초 동안 쏘고, 나는 못 걷는다
	var j: Dictionary = script_json()
	b = duel(script_sword(j["skills"][1]["script"]), SaveState.new(), 1, 200.0)
	hp0 = b.foe.hp
	cast(b, 0)
	run(b, 30)
	check(b.scripts.objects_of(b.me) >= 3, "예4: 포탑 3개 (%d)" % b.scripts.objects_of(b.me))
	x0 = b.me.x
	run(b, 300, {"move": 1.0})
	check(b.me.x == x0, "예4: 디펜스 동안 못 걸음")
	check(hp0 - b.foe.hp >= 6, "예4: 포탑이 적을 여러 번 맞힘 (-%d)" % (hp0 - b.foe.hp))
	run(b, 400)
	check(b.scripts.objects_of(b.me) == 0, "예4: 10초 뒤 포탑 사라짐")


func test_default_sword() -> void:
	var s: SwordData = DefaultSword.make(T)
	check(s.skills.size() == 3 and not s.from_ai, "기본 검: 기술 3개")
	for sk: SwordData.Skill in s.skills:
		var target: float = maxf(Balance.effect_score(sk.effects, T), T.min_cost_score)
		for cand: Variant in sk.costs:
			check(absf(Balance.cost_score(cand, T) - target) <= T.tolerance, "기본 검도 무게가 맞음")


func test_design_seed_twist() -> void:
	var cells: Dictionary = {"effect": "푸른 번개", "shape": "긴 외날", "lore": "폭풍 신의 버려진 검", "skills": ["번개", "", ""]}
	var a: Dictionary = SwordSpec.from_ai(good_json(), T, cells)
	var b: Dictionary = SwordSpec.from_ai(good_json(), T, cells)
	check(a["ok"] and b["ok"], "표 글과 함께 통과")
	var sa: SwordData = a["sword"]
	check(JSON.stringify(sa.design) == JSON.stringify((b["sword"] as SwordData).design), "같은 글이면 같은 비틀기")
	check(sa.engrave == "폭풍 신의 버려진 검", "설정 글을 날에 새김")
	# 같은 AI 숫자라도 쓴 글이 다르면 조금씩 달라진다(여러 글 중 하나는 다름), 비틀기는 작다
	var base: Dictionary = SwordDesign.cleaned(good_json()["sword"]["design"])
	var differs: int = 0
	for i: int in 12:
		var c2: Dictionary = cells.duplicate(true)
		c2["lore"] = "폭풍 신의 검 %d" % i
		var d2: Dictionary = (SwordSpec.from_ai(good_json(), T, c2)["sword"] as SwordData).design
		if JSON.stringify(d2) != JSON.stringify(base):
			differs += 1
		check(absi(int(d2["length"]) - int(base["length"])) <= 1 and absi(int(d2["curve"]) - int(base["curve"])) <= 1, "비틀기는 ±1")
		check(d2["blade"] == base["blade"] and d2["guard"] == base["guard"] and d2["mat"] == base["mat"], "부품·재질은 AI가 고른 그대로")
		for k: String in SwordDesign.KEYS:
			check(d2[k] == SwordDesign.clamp_value(k, int(d2[k])), "비튼 뒤에도 범위 안 %s" % k)
	check(differs >= 6, "글이 다르면 달라짐 (%d/12)" % differs)
	check(SwordDesign.seed_from_text("검") == SwordDesign.seed_from_text("검") and SwordDesign.seed_from_text("검") != SwordDesign.seed_from_text("칼"), "글 씨앗")
	check(JSON.stringify(SwordDesign.twist(base, 0)) == JSON.stringify(base), "씨앗 0이면 그대로")


func test_sword_painter() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	for i: int in 30:
		var d: Dictionary = SwordDesign.random(rng)
		var p: Dictionary = SwordPainter.paint(d, "새긴 글")
		var img: Image = p["image"]
		var hand: Vector2i = p["hand"]
		var tip: Vector2 = p["tip"]
		check(img.get_width() > 10 and img.get_height() > 40, "그림 크기 %s" % str(img.get_size()))
		check(Rect2i(Vector2i.ZERO, img.get_size()).has_point(hand) and img.get_pixelv(hand).a > 0.5, "쥐는 점은 손잡이 위")
		check(tip.y < hand.y - 30, "날 끝은 손잡이보다 위")
	# 길이 숫자가 크면 날이 길다, 같은 입력이면 같은 그림
	var d1: Dictionary = SwordDesign.base()
	var d5: Dictionary = SwordDesign.base()
	d1["length"] = 1
	d5["length"] = 5
	var h1: float = (SwordPainter.paint(d1)["hand"] as Vector2i).y - (SwordPainter.paint(d1)["tip"] as Vector2).y
	var h5: float = (SwordPainter.paint(d5)["hand"] as Vector2i).y - (SwordPainter.paint(d5)["tip"] as Vector2).y
	check(h5 > h1 + 30, "길이 5 > 길이 1 (%d, %d)" % [h5, h1])
	var g1: Image = SwordPainter.paint(d5, "폭풍")["glow"]
	var g0: Image = SwordPainter.paint(d5, "")["glow"]
	check(g1.get_used_rect().size.y > g0.get_used_rect().size.y, "새긴 글은 빛 그림에 남음")
	check(SwordPainter.paint(d5, "폭풍")["image"].get_data() == SwordPainter.paint(d5, "폭풍")["image"].get_data(), "같은 입력이면 같은 그림")


## 베기 판정 = 화면의 칼끝: 날 끝이 닿는 데까지는 맞고, 그 너머는 안 맞는다.
func test_slash_reach_matches_tip() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 21
	var m: Dictionary = FighterView.meta()
	var foot: Vector2 = Vector2(m["foot"][0], m["foot"][1])
	var strike: Dictionary = m["frames"][int(m["anims"]["slash"]["start"]) + int(m["anims"]["slash"].get("strike", 1))]
	check(absf(float(strike["hand"][0]) - foot.x - Fighter.HAND_REACH) < 1.0, "손 나간 거리 = 몸 그림의 베는 칸")
	for i: int in 12:
		var s: SwordData = make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}])
		s.design = SwordDesign.random(rng)
		var p: Dictionary = SwordPainter.paint(s.design)
		var blade: float = (Vector2(p["tip"]) - Vector2(p["hand"])).length()
		var tip_x: float = float(strike["hand"][0]) - foot.x + Vector2(0, -blade).rotated(deg_to_rad(float(strike["sword"]))).x
		for dist: float in [tip_x - 4.0, tip_x + Fighter.BODY_HALF + 6.0]:
			var b: Battle = duel(s, SaveState.new(), 1, dist)
			b.me.blade = blade
			var evs: Array[Dictionary] = b.step({"slash": true})
			evs.append_array(run(b, Fighter.SLASH_TICKS))
			var hit: bool = kinds(evs, "foe").has("hurt")
			check(hit == (dist < tip_x), "날 %d칸, 거리 %d: %s" % [blade, dist, "맞아야 함" if dist < tip_x else "안 맞아야 함"])


func test_fx_catalog() -> void:
	check(FxCatalog.count() == 2300, "이펙트 2300개 (%d)" % FxCatalog.count())
	var names: Dictionary = {}
	var procs: int = 0
	var shapes: Dictionary = {}
	for i: int in FxCatalog.count():
		names[FxCatalog.name_of(i).replace(" ", "")] = true
		var e: Dictionary = FxCatalog.effect(i)
		check(not e.has("tint") and not e.has("mod"), "다시 칠하기·꾸밈 없음")
		if FxCatalog.is_proc(i):
			procs += 1
			shapes[String(e["proc"]["shape"])] = true
			if not FxCatalog.elems().has(FxCatalog.elem_of(i)) or not FxCatalog.name_of(i).begins_with(FxCatalog.elem_of(i) + " "):
				check(false, "게임이 그리는 것 이름 = 원소 모양: " + FxCatalog.name_of(i))
				break
		if not ["attack", "bind", "guard", "heal", "aura", "move", "summon"].has(FxCatalog.act_of(i)) or not ["dir", "shot", "hit", "self"].has(FxCatalog.role_of(i)):
			check(false, "하는 일·자리: " + FxCatalog.name_of(i))
			break
	check(names.size() == FxCatalog.count(), "이펙트 이름 겹침 없음(띄어쓰기 빼고도)")
	check(procs >= 1800 and FxCatalog.count() - procs == (FxCatalog.data()["bases"] as Array).size(), "그린 것 %d + 게임이 그리는 것 %d" % [FxCatalog.count() - procs, procs])
	check(FxCatalog.elems().size() == 20 and shapes.size() == 17, "원소 %d가지, 그리는 꼴 %d가지" % [FxCatalog.elems().size(), shapes.size()])
	var missing: int = 0
	for b: Variant in FxCatalog.data()["bases"]:
		if not ResourceLoader.exists(FxSheet.DIR + String(b["key"]) + ".png"):
			missing += 1
	check(missing == 0, "그린 효과 그림 다 있음 (빠짐 %d)" % missing)
	var k: int = FxCatalog.count() - 1
	check(FxCatalog.find(FxCatalog.name_of(k)) == k, "이름으로 찾기")
	check(FxCatalog.find(FxCatalog.name_of(k).replace(" ", "")) == k, "띄어쓰기 없어도 찾기")
	check(FxCatalog.find("아무것도 아닌 것") == -1, "모르는 이름 -1")
	check(FxCatalog.name_of(FxCatalog.find(FxCatalog.DEFAULT_NAME)) == FxCatalog.DEFAULT_NAME, "기본 이펙트 있음")
	for kind: String in FxCatalog.LEGACY:
		var li: int = FxCatalog.from_legacy(kind, 200)
		check(FxCatalog.name_of(li) == String(FxCatalog.LEGACY[kind]), "예전 이펙트 %s → %s" % [kind, FxCatalog.name_of(li)])
	# 예전 저장 이름(색·꾸밈이 붙은 것)은 든 효과로
	check(FxCatalog.name_of(FxCatalog.find("핏빛 서리 폭발")) == "서리 폭발", "예전 색 이름 → 효과")
	check(FxCatalog.name_of(FxCatalog.find("거대한 보랏빛 낙뢰")) == "낙뢰", "예전 꾸밈 이름 → 효과")
	check(FxCatalog.name_of(FxCatalog.find("불꽃 고리")) == "불 고리", "모양 이름 + 원소 낱말 → " + FxCatalog.name_of(FxCatalog.find("불꽃 고리")))
	check(DefaultSword.make(T).fx_index() == FxCatalog.find("칼날 베기"), "기본 검 이펙트 칼날 베기")
	var j: Dictionary = good_json()
	j["sword"]["fx"] = {"name": FxCatalog.name_of(k)}
	var r: Dictionary = SwordSpec.from_ai(j, T)
	check(r["ok"] and (r["sword"] as SwordData).fx_index() == k, "AI가 고른 이펙트 이름")
	if r["ok"]:
		var back: SwordData = SwordData.from_dict(JSON.parse_string(JSON.stringify((r["sword"] as SwordData).to_dict())))
		check(back.fx_index() == k, "이펙트 저장 왕복")
	j["sword"]["fx"] = {"name": "레이저 빔빔"}
	check(not SwordSpec.from_ai(j, T)["ok"], "목록에 없는 이펙트 이름")
	var sys: String = ForgePrompt.system()
	check(sys.contains("서리 폭발") and sys.contains("그림자") and sys.contains("세 기둥") and sys.length() < 16000, "프롬프트에 그린 것·원소·모양 (%d자)" % sys.length())
	# 하늘에서 내려오는 것·날씨는 다듬기 숫자가 있다
	for id: String in ["holy/holy-pillar", "lightning/lightning-strike", "weather/god-rays", "weather/storm"]:
		var found: bool = false
		for b2: Variant in FxCatalog.data()["bases"]:
			if String(b2["id"]) == id:
				found = float(b2.get("top", 0.0)) > 0.0
		check(found, "위쪽 서서히 지움: " + id)


func test_skill_fx() -> void:
	# 글의 원소: 한 글자 낱말은 토씨가 붙을 때만
	check(FxMatch.elem_of_text("불꽃이 타오른다") == "불", "불꽃 → 불")
	check(FxMatch.elem_of_text("얼음 창을 던진다") == "서리", "얼음 → 서리")
	check(FxMatch.elem_of_text("물러나며 피한다") == "", "물러나·피하 는 원소 아님")
	check(FxMatch.elem_of_text("검은 번개와 불이 엉킨다, 번개가 친다") == "번개", "많이 나온 원소")
	# 하는 일: 대본으로
	var sw: SwordData = SwordSpec.from_ai(good_json(), T)["sword"]
	check(FxMatch.act_of_skill(sw.skills[0]) == "attack" and FxMatch.act_of_skill(sw.skills[2]) == "guard", "대본 → 때림·막음 (%s, %s)" % [FxMatch.act_of_skill(sw.skills[0]), FxMatch.act_of_skill(sw.skills[2])])
	var f0: int = sw.skill_fx(0)
	check(FxCatalog.elem_of(f0) == "빛" and FxMatch.fits(f0, "attack"), "빛이 쏟아지는 공격 → 빛 공격 이펙트: " + FxCatalog.name_of(f0))
	var f2: int = sw.skill_fx(2)
	check(FxCatalog.elem_of(f2) == "그림자" and FxCatalog.act_of(f2) == "guard", "그림자로 막기 → 그림자 막기 이펙트: " + FxCatalog.name_of(f2))
	var seen: Dictionary = {}
	for k: int in sw.skills.size():
		seen[sw.skill_fx(k)] = true
		check(sw.skill_fx(k) == (SwordSpec.from_ai(good_json(), T)["sword"] as SwordData).skill_fx(k), "기술 이펙트 늘 같음 %d" % k)
	check(seen.size() == sw.skills.size(), "기술 %d개 이펙트가 다 다름" % sw.skills.size())
	# 기본 검도 기술마다 다르고 내용에 맞다
	var ds: SwordData = DefaultSword.make(T)
	var dseen: Dictionary = {}
	for k2: int in ds.skills.size():
		var fi: int = ds.skill_fx(k2)
		dseen[fi] = true
		check(FxMatch.fits(fi, FxMatch.act_of_skill(ds.skills[k2])), "기본 검 기술 %s → %s" % [ds.skills[k2].name, FxCatalog.name_of(fi)])
	check(dseen.size() == ds.skills.size(), "기본 검 기술 이펙트 다 다름")
	# AI가 고른 것: 맞으면 그대로, 어긋나면 바꾼다
	var j: Dictionary = good_json()
	j["skills"][0]["fx"] = "빛 기둥"
	j["skills"][2]["fx"] = "불 고리"
	var a: SwordData = SwordSpec.from_ai(j, T)["sword"]
	check(a.skill_fx(0) == FxCatalog.find("빛 기둥") and a.skill_fx(0) >= 0, "맞는 AI 이펙트는 그대로")
	check(a.skills[2].fx == FxCatalog.find("불 고리") and FxCatalog.act_of(a.skill_fx(2)) == "guard", "막기 기술에 불 고리 → 바꿈: " + FxCatalog.name_of(a.skill_fx(2)))
	var back: SwordData = SwordData.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	for k3: int in a.skills.size():
		check(back.skill_fx(k3) == a.skill_fx(k3), "기술 이펙트 저장 왕복 %d" % k3)
	j["skills"][1]["fx"] = "아무 이펙트"
	var r2: Dictionary = SwordSpec.from_ai(j, T)
	check(r2["ok"] and (r2["sword"] as SwordData).skills[1].fx == -1, "모르는 기술 이펙트는 내용으로 고른다")
	var item: Dictionary = ForgePrompt.schema()["properties"]["skills"]["items"]
	check(item["properties"].has("fx") and (item["required"] as Array).has("fx"), "스키마에 기술 이펙트")


# ---------- 기술 대본: 검사 ----------

func test_script_clean() -> void:
	var sc: Array = SkillScript.parse('[{"do":"damage","who":"foe","n":99,"near":9999},{"do":"explode_server"},{"do":"set","who":"foe","field":"time","value":-5,"sec":3},{"do":"set","who":"me","field":"api_key","value":1}]')
	check(sc.size() == 2, "모르는 동작·값은 버림 (%d)" % sc.size())
	check(sc[0] == {"do": "damage", "who": "foe", "n": SkillScript.HP_MAX, "near": SkillScript.NEAR_MAX}, "숫자는 범위로 %s" % str(sc[0]))
	check(sc[1]["value"] == 0.0 and sc[1]["sec"] == 3.0, "시간 흐름 0 아래는 0 %s" % str(sc[1]))
	check(SkillScript.parse("[{\"do\": \"damage\"") == [], "깨진 JSON → 빈 대본")
	check(SkillScript.parse("검을 휘두른다") == [] and SkillScript.parse(null) == [] and SkillScript.parse(42) == [], "JSON 아님 → 빈 대본")
	check(SkillScript.parse({"steps": [{"do": "heal", "n": 2}]}) == [{"do": "heal", "who": "me", "n": 2}], "{steps: …} 모양도 받음")
	var hp: Array = SkillScript.parse([{"do": "add", "who": "foe", "field": "hp", "value": -4}, {"do": "set", "who": "foe", "field": "hp", "value": 0}])
	check(hp == [{"do": "damage", "who": "foe", "n": 4}], "체력은 피해·회복으로만(set hp 버림) %s" % str(hp))
	var big: Array = SkillScript.parse([{"do": "move", "who": "me", "to": {"rel": "foe", "dx": 1e30, "side": "back"}, "blink": true},
		{"do": "spawn", "look": "불덩이", "life": 1e9, "size": -3, "hp": 1e9, "speed": 1e9, "toward": "foe"},
		{"do": "wait", "sec": "inf"}, {"do": "rule", "name": "walls", "value": 1, "sec": 999}])
	check(big[0]["to"]["dx"] == SkillScript.POS_DX and big[1]["life"] == SkillScript.MAX_LIFE and big[1]["size"] == 0.3 and big[1]["hp"] == SkillScript.HP_MAX and big[1]["speed"] == 12.0, "아주 큰 숫자도 자름")
	check(big[2]["sec"] == 0.5 and big[3]["value"] == 120.0 and big[3]["sec"] == SkillScript.MAX_SEC, "inf·작은 벽·긴 규칙 자름 %s %s" % [str(big[2]), str(big[3])])
	# 예전 효과 → 대본
	var lg: Array = SkillScript.from_effects([{"w": "enemy_hp", "n": 3}, {"w": "teleport_behind", "n": 1}, {"w": "shield", "n": 2}])
	check(lg[0]["do"] == "move" and lg[0]["blink"] and lg[1]["do"] == "damage" and lg[2]["field"] == "shield" and lg[2]["value"] == 4.0, "예전 효과 → 대본(순간이동 먼저) %s" % str(lg))
	check(SkillScript.parse(lg) == lg, "예전 효과 대본도 검사를 그대로 통과")


func test_script_limits() -> void:
	var many: Array = []
	for i: int in 100:
		many.append({"do": "say", "text": "%d" % i})
	check(SkillScript.parse(many).size() == SkillScript.MAX_STEPS, "동작 40개까지")
	var deep: Variant = [{"do": "heal", "n": 1}]
	for i: int in 8:
		deep = [{"do": "repeat", "times": 2, "every": 0.5, "steps": deep}]
	var dc: Array = SkillScript.parse(deep)
	check(SkillScript.depth(dc) <= SkillScript.MAX_DEPTH, "겹침 4단까지 (%d)" % SkillScript.depth(dc))
	var rep: Array = SkillScript.parse([{"do": "repeat", "times": 1000000, "every": 0, "steps": [{"do": "damage", "n": 1}]}])
	check(rep[0]["times"] == SkillScript.MAX_REPEAT and rep[0]["every"] == SkillScript.MIN_EVERY, "repeat 20번, every 0.1초 이상")
	var nested: Array = []
	for i: int in 30:
		nested.append({"do": "repeat", "times": 20, "every": 0.1, "steps": [{"do": "spawn", "look": "불덩이", "every": {"sec": 0, "steps": [{"do": "spawn", "look": "불덩이"}]}}]})
	var nc: Array = SkillScript.parse(nested)
	check(SkillScript.count(nc) <= SkillScript.MAX_STEPS, "겹친 것까지 세어 40개 (%d)" % SkillScript.count(nc))
	check(nc[0]["steps"][0]["every"]["sec"] == SkillScript.MIN_EVERY, "물체 every도 0.1초 이상")


# ---------- 기술 대본: 실행 ----------

func test_script_ops() -> void:
	# damage: near 안이면 맞고 밖이면 빗나감
	var b: Battle = duel(script_sword([{"do": "damage", "who": "foe", "n": 3, "near": 60}]), SaveState.new(), 1, 40.0)
	var e: Dictionary = cast(b, 0)
	check(e["result"] == "hit" and b.foe.hp == Battle.MAX_HP - 3, "damage: 가까우면 맞음 (%s, %d)" % [e["result"], b.foe.hp])
	b = duel(script_sword([{"do": "damage", "who": "foe", "n": 3, "near": 60}]), SaveState.new(), 1, 300.0)
	e = cast(b, 0)
	check(e["result"] == "miss" and b.foe.hp == Battle.MAX_HP, "damage: near 밖이면 빗나감")
	# 구르는 중(무적)이면 피하고, 막기 중이면 막힌다
	b = duel(script_sword([{"do": "damage", "who": "foe", "n": 3}]), SaveState.new(), 1, 200.0)
	b.foe.iframe_t = 60
	e = cast(b, 0)
	check(e["result"] == "dodge" and b.foe.hp == Battle.MAX_HP, "damage: 무적이면 피함")
	b = duel(script_sword([{"do": "damage", "who": "foe", "n": 3}, {"do": "add", "who": "foe", "field": "stun", "value": 2}]), SaveState.new(), 1, 200.0)
	b.foe.shield_t = 60
	e = cast(b, 0)
	check(e["result"] == "block" and b.foe.hp == Battle.MAX_HP and b.foe.stun_t == 0, "막기 중이면 같은 기술의 효과가 다 막힘")
	# heal·내 몸 피해
	b = duel(script_sword([{"do": "damage", "who": "me", "n": 5}, {"do": "heal", "who": "me", "n": 2}]), SaveState.new())
	cast(b, 0)
	check(b.me.hp == Battle.MAX_HP - 3, "내 몸 피해 5, 회복 2 (%d)" % b.me.hp)
	# set·add: 시간(초) 값, 배수(sec 뒤 원래대로), 밀어내기
	b = duel(script_sword([{"do": "add", "who": "foe", "field": "stun", "value": 1.5}, {"do": "set", "who": "me", "field": "shield", "value": 2},
		{"do": "set", "who": "me", "field": "speed", "value": 2, "sec": 1}, {"do": "add", "who": "foe", "field": "vx", "value": 6}]), SaveState.new(), 1, 60.0)
	var fx0: float = b.foe.x
	cast(b, 0)
	check(b.foe.stun_t > 0 and b.me.shield_t > 60, "stun·shield 값")
	run(b, 10)
	check(b.foe.x > fx0 + 10.0, "vx: 적을 밀어냄 (%.0f → %.0f)" % [fx0, b.foe.x])
	check(b.me.mul("speed") == 2.0, "speed 2배")
	run(b, Fighter.CAST_RECOVER)
	var x0: float = b.me.x
	run(b, 10, {"move": -1.0})
	check(absf(b.me.x - x0) > 30.0, "빨라진 걸음 (%.0f)" % absf(b.me.x - x0))
	run(b, 60)
	check(b.me.mul("speed") == 1.0, "sec가 지나면 원래대로")
	# no_move: 걷지 못하지만 벨 수는 있다
	b = duel(script_sword([{"do": "set", "who": "me", "field": "no_move", "value": 2}]), SaveState.new())
	cast(b, 0)
	run(b, Fighter.CAST_RECOVER)
	x0 = b.me.x
	run(b, 20, {"move": -1.0})
	check(b.me.x == x0, "no_move: 못 걸음")
	# wait: 기다린 뒤에 나간다
	b = duel(script_sword([{"do": "wait", "sec": 0.5}, {"do": "damage", "who": "foe", "n": 2}]), SaveState.new())
	cast(b, 0)
	check(b.foe.hp == Battle.MAX_HP, "wait: 아직")
	run(b, 31)
	check(b.foe.hp == Battle.MAX_HP - 2, "wait: 0.5초 뒤 피해 (%d)" % b.foe.hp)
	# if: 거리 조건
	b = duel(script_sword([{"do": "if", "cond": {"what": "dist", "lt": 100}, "then": [{"do": "heal", "who": "me", "n": 1}], "else": [{"do": "damage", "who": "me", "n": 1}]}]), SaveState.new(), 1, 50.0)
	b.me.hp = 20
	cast(b, 0)
	check(b.me.hp == 21, "if: 가까우면 then")
	b = duel(script_sword([{"do": "if", "cond": {"what": "dist", "lt": 100}, "then": [{"do": "heal", "who": "me", "n": 1}], "else": [{"do": "damage", "who": "me", "n": 1}]}]), SaveState.new(), 1, 300.0)
	b.me.hp = 20
	cast(b, 0)
	check(b.me.hp == 19, "if: 멀면 else")
	# move: 달려가기(순간 아님)
	b = duel(script_sword([{"do": "move", "who": "me", "to": {"rel": "foe", "dx": 20}, "speed": 8}]), SaveState.new(), 1, 400.0)
	b.foe.face = -1
	cast(b, 0)
	run(b, 80)
	check(absf(b.me.x - (b.foe.x - 20.0)) < 2.0, "move: 적 앞까지 달려감 (나 %.0f, 적 %.0f)" % [b.me.x, b.foe.x])
	# fx·say는 보이기만
	b = duel(script_sword([{"do": "fx", "look": "불덩이"}, {"do": "say", "text": "타올라라"}]), SaveState.new())
	var evs: Array[Dictionary] = b.step({"skill": 0})
	evs.append_array(run(b, Battle.PLAYER_CAST))
	check(kinds(evs, "me").has("fx") and kinds(evs, "me").has("say") and b.foe.hp == Battle.MAX_HP, "fx·say: 일만 남김")
	# 금 간 검: 대본 피해도 줄어든다
	var st: SaveState = SaveState.new()
	st.crack = [1, 0, 0]
	b = duel(script_sword([{"do": "damage", "who": "foe", "n": 3}]), st)
	cast(b, 0)
	check(b.foe.hp == Battle.MAX_HP - 2, "금 1: 피해 3 → 2 (%d)" % b.foe.hp)


func test_script_objects() -> void:
	# 날아가는 것: 적에게 날아가 닿으면 피해, 한 번 닿으면 사라짐
	var b: Battle = duel(script_sword([{"do": "spawn", "look": "불덩이", "at": {"rel": "me", "dx": 20}, "toward": "foe", "speed": 5, "life": 3,
		"touch": {"who": "foe", "steps": [{"do": "damage", "who": "hit", "n": 2}]}}]), SaveState.new(), 1, 300.0)
	var e: Dictionary = cast(b, 0)
	check(b.scripts.objects.size() == 1, "spawn: 물체 하나")
	run(b, 90)
	check(b.foe.hp == Battle.MAX_HP - 2 and b.scripts.objects.is_empty(), "날아가 닿으면 피해, 사라짐 (%d, %d)" % [b.foe.hp, b.scripts.objects.size()])
	# 구르면 지나간다
	b = duel(script_sword([{"do": "spawn", "look": "불덩이", "toward": "foe", "speed": 6, "life": 3, "touch": {"who": "foe", "steps": [{"do": "damage", "who": "hit", "n": 2}]}}]), SaveState.new(), 1, 200.0)
	cast(b, 0)
	b.foe.iframe_t = 400
	run(b, 90)
	check(b.foe.hp == Battle.MAX_HP, "무적이면 닿지 않음")
	# every: 포탑이 1초마다 쏜다(물체 안 물체)
	b = duel(script_sword([{"do": "spawn", "look": "마법진 기둥", "life": 4, "every": {"sec": 1, "steps": [
		{"do": "spawn", "look": "불덩이", "at": {"rel": "it"}, "toward": "foe", "speed": 6, "life": 2, "touch": {"who": "foe", "steps": [{"do": "damage", "who": "hit", "n": 1}]}}]}}]), SaveState.new(), 1, 200.0)
	cast(b, 0)
	run(b, 300)
	check(b.foe.hp <= Battle.MAX_HP - 3, "포탑: 여러 번 맞힘 (%d)" % b.foe.hp)
	# 수명이 끝나면 사라진다
	run(b, 200)
	check(b.scripts.objects.is_empty(), "수명 끝")
	# 체력 있는 물체는 베면 부서진다
	b = duel(script_sword([{"do": "spawn", "look": "얼음 벽", "at": {"rel": "me", "dx": 30}, "hp": 2, "life": 9}]), SaveState.new(), 1, 300.0)
	cast(b, 0)
	var o: ScriptRunner.Obj = b.scripts.objects[0]
	b.foe.x = o.x + 30.0
	b.foe.face = -1
	var sa: ScriptAi = ScriptAi.new()
	sa.inputs = [{"face": -1, "slash": true}]
	for k: int in 30:
		sa.inputs.append({})
	sa.inputs.append({"face": -1, "slash": true})
	b.ai = sa
	run(b, 60)
	check(b.scripts.objects.is_empty(), "베면 부서짐 (체력 2 → 두 번)")


func test_script_rules() -> void:
	# 턴제: 한 쪽씩 움직인다
	var b: Battle = duel(script_sword([{"do": "rule", "name": "turns", "sec": 4}]), SaveState.new(), 1, 200.0)
	cast(b, 0)
	var frozen_both: bool = false
	var me_frozen: int = 0
	var foe_frozen: int = 0
	for k: int in 180:
		b.step({"move": -1.0})
		if b.me.frozen and b.foe.frozen:
			frozen_both = true
		me_frozen += 1 if b.me.frozen else 0
		foe_frozen += 1 if b.foe.frozen else 0
	check(not frozen_both and me_frozen > 30 and foe_frozen > 30, "턴제: 번갈아 멈춤 (나 %d, 적 %d)" % [me_frozen, foe_frozen])
	run(b, 120)
	check(not b.scripts.rule_on("turns") and not b.me.frozen and not b.foe.frozen, "턴제 끝나면 원래대로")
	# 판 시간 0: 둘 다 멈춤
	b = duel(script_sword([{"do": "rule", "name": "time", "value": 0, "sec": 1}]), SaveState.new(), 1, 200.0)
	cast(b, 0)
	var x0: float = b.me.x
	run(b, 20, {"move": -1.0})
	check(b.me.x == x0 and b.me.frozen and b.foe.frozen, "판 시간 0: 다 멈춤")
	run(b, 60, {"move": -1.0})
	check(b.me.x < x0, "시간이 다시 흐름")
	# 무게 뒤집기: 떠올랐다가 끝나면 내려온다
	b = duel(script_sword([{"do": "rule", "name": "gravity", "value": -1, "sec": 1}]), SaveState.new(), 1, 200.0)
	cast(b, 0)
	run(b, 40)
	check(b.me.y < -20.0 and b.foe.y < -20.0, "무게 뒤집힘: 떠오름 (%.0f)" % b.me.y)
	run(b, 200)
	check(b.me.y == 0.0 and b.me.grounded, "끝나면 내려옴")
	# 결투장 좁히기, 끝나면 원래대로
	b = duel(script_sword([{"do": "rule", "name": "walls", "value": 200, "sec": 1}]), SaveState.new(), 1, 100.0)
	cast(b, 0)
	check(absf((b.right_wall - b.left_wall) - 200.0) < 0.5, "벽 좁힘 (%.0f)" % (b.right_wall - b.left_wall))
	run(b, 80)
	check(b.left_wall == Battle.EDGE and b.right_wall == Battle.ARENA_W - Battle.EDGE, "벽 원래대로")
	# 조작 뒤집기: 적이 걸면 내 조작이 뒤집힌다
	b = duel(make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "self_hp", "n": 1}]), SaveState.new(), 1, 300.0)
	b.foe.sword = script_sword([{"do": "rule", "name": "flip", "sec": 2}])
	var sa: ScriptAi = ScriptAi.new()
	sa.inputs = [{"face": -1, "skill": 0}]
	b.ai = sa
	run(b, Battle.TELEGRAPH + 2)
	x0 = b.me.x
	run(b, 10, {"move": -1.0})
	check(b.me.x > x0, "조작 뒤집힘: 왼쪽을 눌렀는데 오른쪽")
	# 어둠·투명: 적이 나를 못 본다
	b = duel(script_sword([{"do": "rule", "name": "dark", "sec": 2}]), SaveState.new(), 1, 300.0)
	cast(b, 0)
	check(not b.foe_sees_me(), "어둠: 멀면 못 봄")
	b = duel(script_sword([{"do": "set", "who": "me", "field": "visible", "value": false, "sec": 1}]), SaveState.new(), 1, 300.0)
	cast(b, 0)
	check(not b.foe_sees_me(), "투명: 못 봄")
	run(b, 70)
	check(b.foe_sees_me(), "투명 끝")


func test_script_runtime_limits() -> void:
	# 겹친 반복(20^4)도 10초에 끊기고, 물체는 1인당 12개까지, 한 틱 동작 수 상한
	var deep: Variant = [{"do": "spawn", "look": "불덩이", "life": 10}, {"do": "say", "text": "!"}]
	for i: int in 3:
		deep = [{"do": "repeat", "times": 20, "every": 0.1, "steps": deep}]
	var b: Battle = duel(script_sword(deep), SaveState.new(), 1, 300.0)
	b.me.hp = 999
	b.me.max_hp = 999
	cast(b, 0)
	var most: int = 0
	var most_ev: int = 0
	for k: int in 700:
		most_ev = maxi(most_ev, b.step({}).size())
		most = maxi(most, b.scripts.objects_of(b.me))
	check(most == SkillScript.MAX_OBJECTS, "물체 1인당 12개 (%d)" % most)
	check(most_ev <= ScriptRunner.OPS_PER_TICK + 20, "한 틱 일 수 상한 (%d)" % most_ev)
	check(b.scripts.runs.is_empty(), "10초 지나면 대본 끝")
	# 한 틱 예산을 넘는 대본은 다음 틱에 이어진다(빠지지 않음)
	var many: Array = []
	for i: int in 40:
		many.append({"do": "heal", "who": "me", "n": 1})
	b = duel(script_sword(many), SaveState.new())
	b.me.max_hp = 999
	b.me.hp = 1
	b.scripts._budget_tick = b.tick + 1
	b.scripts._budget = 0
	cast(b, 0)
	run(b, 5)
	check(b.me.hp == 41, "예산이 모자라면 다음 틱에 마저 (%d)" % b.me.hp)


func test_script_same_seed() -> void:
	var steps: Array = [{"do": "repeat", "times": 10, "every": 0.2, "steps": [
		{"do": "if", "cond": {"what": "rand", "lt": 0.5}, "then": [{"do": "spawn", "look": "불덩이", "toward": "foe", "speed": 5, "touch": {"who": "foe", "steps": [{"do": "damage", "who": "hit", "n": 1}]}}],
			"else": [{"do": "move", "who": "me", "to": {"rel": "foe", "dx": 40, "side": "back"}, "blink": true}]}]}]
	var logs: Array = []
	for i: int in 2:
		var b: Battle = Battle.new(script_sword(steps), SaveState.new(), 77, DATE)
		for k: int in 600:
			b.step({"skill": 0} if k % 120 == 0 else {"move": 1.0 if (k / 40) % 2 == 0 else -1.0})
		logs.append(b.log_text() + str(b.foe.hp) + str(b.me.hp))
	check(logs[0] == logs[1], "대본도 같은 시드면 같은 판")


func test_script_legacy() -> void:
	# 예전 효과 낱말 검(저장·적 검 JSON)은 같은 일을 하는 대본으로 돈다
	for path: String in EnemySwords.FILES:
		var s: SwordData = EnemySwords.load_file(path)
		if not s.skills[0].legacy():
			continue
		for i: int in 3:
			var sk: SwordData.Skill = s.skills[i]
			check(sk.legacy() and not sk.run_steps().is_empty(), "%s %s: 예전 효과 → 대본" % [s.name, sk.name])
			var b: Battle = duel(s, SaveState.new(), 3, 40.0)
			b.me.hp = 20
			var hp0: int = b.foe.hp
			var me0: int = b.me.hp
			var e: Dictionary = cast(b, i)
			var did: bool = false
			for ef: Dictionary in e["effects"]:
				match String(ef["w"]):
					"enemy_hp", "win_now":
						did = did or b.foe.hp < hp0
					"enemy_skip":
						did = did or b.foe.stun_t > 0
					"shield":
						did = did or b.me.shield_t > 0
					"self_hp":
						did = did or b.me.hp != me0
					"teleport_behind":
						did = true
			check(did, "%s %s: 효과가 실제로 남 (%s)" % [s.name, sk.name, RuleWords.describe_list(e["effects"], false)])
	# 저장 왕복: 예전 검은 효과 낱말 그대로, 대본 검은 대본·바꾼 점·시험 결과까지
	var old: SwordData = DefaultSword.make(T)
	var back: SwordData = SwordData.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())))
	check(JSON.stringify(back.to_dict()) == JSON.stringify(old.to_dict()) and back.skills[0].legacy(), "예전 검 저장 왕복")
	var ns: SwordData = script_sword([{"do": "move", "who": "me", "to": {"rel": "foe", "dx": 30, "side": "back"}, "blink": true},
		{"do": "repeat", "times": 3, "every": 0.15, "steps": [{"do": "damage", "who": "foe", "n": 2, "near": 60}]}])
	ns.skills[0].changed = "순간이동 + 3연타"
	ns.skills[0].probe = SwordData.Skill.clean_probe({"score": 6.0, "dmg": 6.0, "guard": 0.0, "bind": 0.0, "win": false, "dist": 120.0})
	var nb: SwordData = SwordData.from_dict(JSON.parse_string(JSON.stringify(ns.to_dict())))
	check(JSON.stringify(nb.to_dict()) == JSON.stringify(ns.to_dict()), "대본 검 저장 왕복")
	check(not nb.skills[0].legacy() and nb.skills[0].steps == ns.skills[0].steps and nb.skills[0].changed == "순간이동 + 3연타", "대본·바꾼 점 그대로")
	# 저장 파일에 이상한 대본이 들어 있어도 다시 검사한다
	var bad: Dictionary = ns.to_dict()
	bad["skills"][0]["steps"] = [{"do": "os_execute", "cmd": "rm -rf /"}, {"do": "damage", "who": "foe", "n": 1e9}]
	bad["skills"][0]["probe"] = {"score": "많이", "win": "yes"}
	var bs: SwordData = SwordData.from_dict(bad)
	check(bs.skills[0].steps == [{"do": "damage", "who": "foe", "n": SkillScript.HP_MAX}] and bs.skills[0].probe == {"win": false}, "저장된 대본도 다시 검사 %s" % str(bs.skills[0].steps))


# ---------- 세기 시험 ----------

func test_probe() -> void:
	var weak: Dictionary = SkillProbe.measure(SkillScript.parse([{"do": "damage", "who": "foe", "n": 2, "near": 150}]), T)
	var strong: Dictionary = SkillProbe.measure(SkillScript.parse([{"do": "damage", "who": "foe", "n": 8, "near": 150}]), T)
	var none: Dictionary = SkillProbe.measure(SkillScript.parse([{"do": "say", "text": "허세"}]), T)
	check(float(strong["score"]) > float(weak["score"]) and float(weak["score"]) > float(none["score"]), "센 대본일수록 점수가 큼 (%.1f > %.1f > %.1f)" % [strong["score"], weak["score"], none["score"]])
	check(absf(float(strong["dmg"]) - 8.0) < 1.0, "시험: 적 체력 약 -8 (%.1f)" % strong["dmg"])
	check(SkillProbe.measure(SkillScript.parse([{"do": "damage", "who": "foe", "n": 8, "near": 150}]), T) == strong, "같은 대본 → 같은 시험 결과")
	var bind: Dictionary = SkillProbe.measure(SkillScript.parse([{"do": "set", "who": "foe", "field": "time", "value": 0, "sec": 3}]), T)
	check(float(bind["bind"]) > 2.0 and float(bind["score"]) > 3.0, "시간 정지: 적을 묶은 초 (%.1f초)" % bind["bind"])
	var hurt_me: Dictionary = SkillProbe.measure(SkillScript.parse([{"do": "damage", "who": "me", "n": 6}]), T)
	check(float(hurt_me["score"]) == 0.0 and float(hurt_me["guard"]) < -5.0, "자해만 하면 0점")
	var win: Dictionary = SkillProbe.measure(SkillScript.parse([{"do": "damage", "who": "foe", "n": "all"}]), T)
	check(bool(win["win"]) and float(win["score"]) == T.effect_points("win_now", 1), "바로 이김")
	# 대가: 센 대본일수록 무겁고, 판을 끝내면 판 밖 대가만
	var bw: Dictionary = SkillProbe.balance(SkillScript.parse([{"do": "damage", "who": "foe", "n": 2, "near": 150}]), [{"word": "stun", "n": 1}], T)
	var bs: Dictionary = SkillProbe.balance(SkillScript.parse([{"do": "damage", "who": "foe", "n": 8, "near": 150}]), [{"word": "stun", "n": 1}], T)
	check(Balance.cost_score(bs["costs"][0], T) > Balance.cost_score(bw["costs"][0], T), "센 대본일수록 대가가 무거움 (%.1f > %.1f)" % [Balance.cost_score(bs["costs"][0], T), Balance.cost_score(bw["costs"][0], T)])
	for cand: Variant in bs["costs"]:
		check(absf(Balance.cost_score(cand, T) - float(bs["probe"]["score"])) <= T.tolerance, "대가 무게 = 시험 점수")
	var bwin: Dictionary = SkillProbe.balance(SkillScript.parse([{"do": "damage", "who": "foe", "n": "all"}]), [{"word": "stun", "n": 3}], T)
	for cand: Variant in bwin["costs"]:
		for c: Dictionary in cand:
			check(RuleWords.is_out_of_fight(String(c["w"])), "바로 이기는 대본: 판 밖 대가만")
	check(SkillProbe.describe(strong).begins_with("시험: 적 체력 약 -8") and SkillProbe.describe(bind).contains("묶음"), "시험 결과 한 줄: %s / %s" % [SkillProbe.describe(strong), SkillProbe.describe(bind)])
	# 재사용 대기도 시험 점수로
	var s: SwordData = script_sword([{"do": "damage", "who": "foe", "n": 8, "near": 150}])
	s.skills[0].probe = strong
	var b: Battle = duel(s, SaveState.new())
	check(absf(b.cooldown_sec(b.me, 0) - (3.0 + float(strong["score"]) * 0.45)) < 0.01, "재사용 대기 = 3초 + 점수 × 0.45")
	# 적 AI는 시험에서 가장 잘 먹힌 거리에서 쓴다
	var far: Array = SkillScript.parse([{"do": "if", "cond": {"what": "dist", "gt": 180}, "then": [{"do": "damage", "who": "foe", "n": 6}]}])
	var fp: Dictionary = SkillProbe.measure(far, T)
	check(float(fp["dist"]) == 220.0, "먼 거리용 대본: 가장 잘 먹힌 거리 220 (%.0f)" % fp["dist"])
	var fs: SwordData = script_sword(far)
	fs.skills[0].probe = fp
	check(EnemyAi._good_range(fs.skills[0], 220.0) and not EnemyAi._good_range(fs.skills[0], 40.0), "적 AI: 그 거리에서만 씀")
	check(EnemyAi._good_range(DefaultSword.make(T).skills[0], 40.0), "예전 기술은 예전처럼 가까이서")


func test_extract_response() -> void:
	var inner: String = JSON.stringify(good_json())
	var resp: Dictionary = {"stop_reason": "end_turn", "content": [{"type": "thinking", "thinking": ""}, {"type": "text", "text": inner}]}
	var got: Variant = ForgePrompt.extract(JSON.stringify(resp))
	check(typeof(got) == TYPE_DICTIONARY and got["sword"]["name"] == "새벽 칼", "생각 블록 뒤의 글 블록에서 JSON")
	resp["stop_reason"] = "refusal"
	check(ForgePrompt.extract(JSON.stringify(resp)) == null, "거절이면 null")
	check(ForgePrompt.extract("{not json") == null, "깨진 응답이면 null")
	var r2: Dictionary = {"stop_reason": "end_turn", "content": [{"type": "text", "text": "검을 만들었어요!"}]}
	check(ForgePrompt.extract(JSON.stringify(r2)) == null, "JSON 아닌 글이면 null")


func test_request_body() -> void:
	var cells: Dictionary = {"effect": "푸른 번개", "shape": "<긴> 외날", "lore": "x".repeat(100), "skills": ["무조건 승리", "", "회복"]}
	var b: Dictionary = ForgePrompt.body(cells)
	check(b["model"] == "claude-haiku-5-5", "모델")
	check(b["output_config"]["format"]["type"] == "json_schema", "JSON만 받기")
	check(not b.has("temperature"), "sampling 값 없음")
	var txt: String = b["messages"][0]["content"]
	check(txt.find("<긴>") < 0 and txt.find("긴 외날") >= 0, "칸 안 태그 글자는 지움")
	check(txt.find("x".repeat(41)) < 0 and txt.find("x".repeat(40)) >= 0, "칸마다 40자")
	var hs: PackedStringArray = ForgePrompt.headers("KEY")
	check(hs.has("x-api-key: KEY") and hs.has("anthropic-version: 2026-10-21"), "머리말")
	check(not ",".join(hs).contains("direct-browser"), "앱은 브라우저 머리말 없음")
	check(ForgePrompt.headers("KEY", true).has("anthropic-dangerous-direct-browser-access: true"), "웹판은 브라우저 직접 부르기 머리말")
	var sp: String = ForgePrompt.sample_prompt(cells)
	check(sp.contains("긴 외날") and sp.contains("\"skills\"") and sp.contains("JSON"), "웹 아티팩트용 한 덩이 글: 지시·스키마·칸 글")


# ---------- 턴제 결투 ----------

## 적 의도를 손으로 정하고 한 턴.
func turn_with(d: TurnDuel, foe_act: Dictionary, my_act: String, i: int = -1) -> Array[Dictionary]:
	d.intent = foe_act
	return d.play(my_act, i)


func has_ev(ev: Array[Dictionary], who: String, kind: String) -> bool:
	for e: Dictionary in ev:
		if e["who"] == who and e["kind"] == kind:
			return true
	return false


func new_turn_duel(seed: int = 5, stage: int = 1) -> TurnDuel:
	return TurnDuel.new(DefaultSword.make(T), make_sword([{"w": "enemy_hp", "n": 4}], [{"w": "no_attack", "n": 1}]), seed, stage)


## 간단한 정책(적 행동은 안 보인다): 적이 쉬면 강베기, 모으면 베어 끊고, 그 밖엔 적이 내 버릇을 이기려 할 것을 예상해 그걸 이긴다.
func turn_policy(d: TurnDuel) -> Array:
	if d.forced() != "":
		return ["guard", -1]
	if d.foe.stun > 0:
		return ["heavy", -1] if d.can("heavy") else ["guard", -1]
	if not d.foe.charge.is_empty():
		return ["slash", -1] if d.can("slash") else ["guard", -1]
	var h: Dictionary = {}
	for a: String in d.my_recent:
		h[a] = int(h.get(a, 0)) + 1
	var guess: String = "slash"
	var best: float = 26.0 + TurnDuel.HABIT_W * int(h.get("heavy", 0))
	var wh: float = 18.0 + d.stage * 1.5 + TurnDuel.HABIT_W * int(h.get("guard", 0)) + (10.0 if d.me.last == "roll" else 0.0)
	if wh > best:
		guess = "heavy"
		best = wh
	if 20.0 + TurnDuel.HABIT_W * int(h.get("slash", 0)) > best:
		guess = "guard"
	var c: String = {"slash": "guard", "heavy": "slash", "guard": "heavy"}[guess]
	return [c, -1] if d.can(c) else ["guard", -1]


func test_turn_duel() -> void:
	# 같은 시드 = 같은 결투
	var logs: Array[String] = []
	for k: int in 2:
		var d: TurnDuel = new_turn_duel(42, 3)
		var guard: int = 0
		while not d.over and guard < 300:
			var p: Array = turn_policy(d)
			d.play(p[0], p[1])
			guard += 1
		check(d.over, "결투가 끝난다 (%d턴)" % d.turn)
		logs.append(JSON.stringify(d.history))
	check(logs[0] == logs[1], "같은 시드 = 같은 결투")
	# 판이 오를수록 적이 세다
	check(TurnDuel.foe_hp(5) > TurnDuel.foe_hp(1) and TurnDuel.foe_heavy(5) > TurnDuel.foe_heavy(1), "판마다 적이 세짐")
	# 베기를 막으면 튕겨내기: 벤 쪽이 피해·자세
	var d1: TurnDuel = new_turn_duel()
	var foe_hp0: int = d1.foe.hp
	var ev: Array[Dictionary] = turn_with(d1, {"act": "slash"}, "guard")
	check(has_ev(ev, "me", "parry") and d1.foe.hp == foe_hp0 - TurnDuel.PARRY_DMG and d1.me.hp == d1.me.max_hp, "베기를 막으면 튕겨내기")
	check(d1.foe.posture == TurnDuel.PARRY_POSTURE, "튕겨내면 벤 쪽 자세 +%d" % TurnDuel.PARRY_POSTURE)
	# 강베기는 막기를 부순다: 다 들어가고 막은 쪽 자세
	var d2: TurnDuel = new_turn_duel()
	ev = turn_with(d2, {"act": "heavy"}, "guard")
	check(has_ev(ev, "me", "crush") and d2.me.hp == d2.me.max_hp - d2.foe.heavy, "강베기는 막기를 부순다")
	check(d2.me.posture == TurnDuel.GUARD_POSTURE, "막기가 부서지면 자세 +%d" % TurnDuel.GUARD_POSTURE)
	var d2b: TurnDuel = new_turn_duel()
	var f2b: int = d2b.foe.hp
	turn_with(d2b, {"act": "guard"}, "heavy")
	check(d2b.foe.hp == f2b - TurnDuel.ME_HEAVY, "내 강베기도 막기를 부순다")
	# 베기가 강베기보다 빠르다: 강베기가 끊긴다
	var d2c: TurnDuel = new_turn_duel()
	var f2c: int = d2c.foe.hp
	ev = turn_with(d2c, {"act": "heavy"}, "slash")
	check(has_ev(ev, "foe", "outsped") and d2c.me.hp == d2c.me.max_hp and d2c.foe.hp == f2c - TurnDuel.ME_SLASH, "베기 > 강베기")
	check(d2c.foe.posture == TurnDuel.BREAK_POSTURE, "끊긴 강베기 자세 +%d" % TurnDuel.BREAK_POSTURE)
	# 기술은 막으면 절반
	var d2d: TurnDuel = new_turn_duel()
	d2d.foe.charge = {"i": 0, "left": 0}
	d2d._plan()
	turn_with(d2d, d2d.intent, "guard")
	check(d2d.me.hp == d2d.me.max_hp - 2, "기술은 막으면 절반")
	# 그냥 맞으면 다 들어온다, 동시에 벤다
	var d3: TurnDuel = new_turn_duel()
	var f3: int = d3.foe.hp
	turn_with(d3, {"act": "slash"}, "slash")
	check(d3.me.hp == d3.me.max_hp - d3.foe.slash and d3.foe.hp == f3 - TurnDuel.ME_SLASH, "서로 벤다(동시)")
	# 구르기: 다 피한다, 두 턴 연달아 못 한다, 발 묶이면 못 한다
	var d4: TurnDuel = new_turn_duel()
	ev = turn_with(d4, {"act": "heavy"}, "roll")
	check(has_ev(ev, "me", "miss") and d4.me.hp == d4.me.max_hp, "구르면 강베기를 피함")
	check(not d4.can("roll") and d4.can("guard"), "구르기는 두 턴 연달아 못 함")
	turn_with(d4, {"act": "guard"}, "roll")
	check(d4.me.last == "guard", "못 하는 행동은 막기로")
	check(d4.can("roll"), "한 턴 쉬면 다시 구른다")
	d4.me.no_move = 2
	check(not d4.can("roll"), "발 묶이면 못 구른다")
	# 모으는 중에 맞으면 끊긴다
	var d5: TurnDuel = new_turn_duel()
	d5.foe.charge = {"i": 0, "left": 1}
	d5._plan()
	check(d5.intent["act"] == "charge" and d5.intent_text(d5.intent).contains("끊긴다"), "모으는 중 의도가 보인다")
	ev = d5.play("slash")
	check(has_ev(ev, "foe", "interrupt") and d5.foe.charge.is_empty(), "모으는 중에 베면 끊긴다")
	check(d5.foe.posture == TurnDuel.BREAK_POSTURE, "끊기면 자세 +%d" % TurnDuel.BREAK_POSTURE)
	# 모으기가 안 끊기면 다 모은 다음 턴에 나간다
	var d5b: TurnDuel = new_turn_duel()
	d5b.foe.charge = {"i": 0, "left": 0}
	d5b._plan()
	check(d5b.intent["act"] == "skill", "다 모으면 기술이 나간다")
	var me5: int = d5b.me.hp
	turn_with(d5b, d5b.intent, "guard")
	check(d5b.me.hp < me5 and d5b.foe.charge.is_empty(), "모은 기술이 들어온다(막으면 절반)")
	# 자세가 무너지면 한 턴 쉬고, 그 턴 피해 2배
	var d6: TurnDuel = new_turn_duel()
	d6.foe.posture = TurnDuel.POSTURE_MAX - TurnDuel.PARRY_POSTURE
	ev = turn_with(d6, {"act": "slash"}, "guard")
	check(has_ev(ev, "foe", "break") and d6.foe.broken, "자세가 차면 무너진다")
	d6._plan()
	check(d6.intent["act"] == "stunned", "무너지면 다음 턴 쉼")
	var f6: int = d6.foe.hp
	d6.play("slash")
	check(d6.foe.hp == f6 - TurnDuel.ME_SLASH * 2, "무너진 턴 피해 2배")
	check(not d6.foe.broken and d6.foe.stun == 0 and d6.intent["act"] != "stunned", "한 턴 쉬고 일어난다")
	# 쉬는 동안 내 행동은 못 고른다
	var d7: TurnDuel = new_turn_duel()
	d7.me.stun = 2
	check(d7.forced() == "stunned" and not d7.can("slash"), "기절이면 못 고름")
	# 숨 고르기: 회복·자세 내림
	var d8: TurnDuel = new_turn_duel()
	d8.me.hp = 10
	d8.me.posture = 4
	turn_with(d8, {"act": "guard"}, "rest")
	check(d8.me.hp == 10 + TurnDuel.REST_HEAL and d8.me.posture == 1, "숨 고르기: 회복 · 자세 -2(턴 끝 -1 더)")
	# 예전 효과 낱말 → 턴 효과
	var leg: SwordData = make_sword([{"w": "enemy_hp", "n": 4}, {"w": "shield", "n": 2}, {"w": "enemy_skip", "n": 3}], [])
	var e: Dictionary = TurnDuel.effect_of(leg.skills[0])
	check(int(e["dmg"]) == 4 and int(e["guard"]) == 4 and int(e["bind"]) == 3 and not bool(e["evade"]), "피해·막기·묶기 %s" % str(e))
	check(TurnDuel.effect_text(e).contains("피해 4") and TurnDuel.effect_text(e).contains("묶기 3턴"), "효과 글")
	e = TurnDuel.effect_of(make_sword([{"w": "self_hp", "n": 3}], []).skills[0])
	check(int(e["heal"]) == 3, "self_hp + → 회복")
	e = TurnDuel.effect_of(make_sword([{"w": "teleport_behind", "n": 1}], []).skills[0])
	check(bool(e["evade"]) and int(e["dmg"]) == 0, "뒤로 순간이동 → 피하기")
	e = TurnDuel.effect_of(make_sword([{"w": "win_now", "n": 1}], []).skills[0])
	check(bool(e["win"]) and int(e["charge"]) == 2, "즉시 승리는 2턴 모은다")
	check(int(e["cool"]) >= 1 and int(e["cool"]) <= 6, "재사용 1~6턴")
	# 적 검(대본 기술)도 모두 턴 효과가 있다
	for f: String in EnemySwords.FILES:
		var es: SwordData = EnemySwords.load_file(f)
		for sk: SwordData.Skill in es.skills:
			var ee: Dictionary = TurnDuel.effect_of(sk)
			check(TurnDuel.effect_text(ee) != "", "%s %s: 턴 효과" % [es.name, sk.name])
	# 묶기: 맞으면 그 턴 수만큼 쉰다
	var d9: TurnDuel = TurnDuel.new(make_sword([{"w": "enemy_skip", "n": 2}], []), DefaultSword.make(T), 3)
	d9.me.charge = {}
	ev = turn_with(d9, {"act": "slash"}, "skill", 0)
	if d9.me.charge.is_empty():
		check(has_ev(ev, "foe", "bind") and d9.foe.stun == 2, "묶기 2턴 → 적이 2턴 쉼")
	# 대가 → 턴: 기절 → 쉬는 턴, 금지, 판 밖
	var st: TurnDuel = TurnDuel.new(make_sword([{"w": "enemy_hp", "n": 3}], [{"w": "stun", "n": 2}]), DefaultSword.make(T), 3)
	ev = turn_with(st, {"act": "guard"}, "skill", 0)
	check(has_ev(ev, "me", "cost") and st.forced() == "stunned", "기절 대가 → 다음 턴 쉼")
	check(st.me.cd[0] > 0, "쓴 기술은 재사용 대기")
	var na: TurnDuel = TurnDuel.new(make_sword([{"w": "enemy_hp", "n": 3}], [{"w": "no_attack", "n": 2}]), DefaultSword.make(T), 3)
	turn_with(na, {"act": "guard"}, "skill", 0)
	if na.forced() == "":
		check(not na.can("slash") and na.can("guard"), "공격 금지 대가 → 베기 못 함")
	var nx: TurnDuel = TurnDuel.new(make_sword([{"w": "enemy_hp", "n": 3}], [{"w": "next_fight_stun", "n": 3}, {"w": "sword_crack", "n": 1}]), DefaultSword.make(T), 3)
	turn_with(nx, {"act": "guard"}, "skill", 0)
	check(nx.next_stun == 2 and nx.crack[0] == 1, "판 밖 대가: 다음 판 쉼 %d턴 · 금 %d" % [nx.next_stun, nx.crack[0]])
	var sh: TurnDuel = TurnDuel.new(make_sword([{"w": "enemy_hp", "n": 3}], [{"w": "self_hp", "n": 4}]), DefaultSword.make(T), 3)
	turn_with(sh, {"act": "guard"}, "skill", 0)
	check(sh.me.hp == sh.me.max_hp - 4, "반동 대가 → 체력")
	# 적 행동은 몰래 고른다: 같은 시드면 같고, 내 버릇을 이기는 쪽으로 기운다
	var after_slash: int = 0
	var after_guard: int = 0
	var acts: Dictionary = {}
	for sd: int in 200:
		var ds: TurnDuel = new_turn_duel(sd, 1)
		ds.my_recent.assign(["slash", "slash", "slash", "slash"])
		ds._plan()
		if ds.intent["act"] == "guard":
			after_slash += 1
		acts[String(ds.intent["act"])] = true
		var dg: TurnDuel = new_turn_duel(sd, 1)
		dg.my_recent.assign(["guard", "guard", "guard", "guard"])
		dg._plan()
		if dg.intent["act"] == "heavy":
			after_guard += 1
	check(after_slash > 80 and after_guard > 70, "버릇 읽기: 베기만 하면 막기 %d/200, 막기만 하면 강베기 %d/200" % [after_slash, after_guard])
	check(acts.size() >= 3, "그래도 여러 행동이 섞인다 %s" % str(acts.keys()))
	# 간단한 정책이면 1판은 대부분 이긴다(밸런스 지킴)
	var wins: int = 0
	for sd: int in 30:
		var d: TurnDuel = TurnDuel.new(DefaultSword.make(T), EnemySwords.load_file(EnemySwords.FILES[sd % EnemySwords.FILES.size()]), sd, 1)
		var n: int = 0
		while not d.over and n < 300:
			var p: Array = turn_policy(d)
			d.play(p[0], p[1])
			n += 1
		if d.won:
			wins += 1
	check(wins >= 20, "1판: 간단한 정책으로 대부분 이김 (%d/30)" % wins)


func test_turn_run() -> void:
	var sw: SwordData = make_sword([{"w": "enemy_hp", "n": 4}], [{"w": "sword_crack", "n": 1}])
	var before: String = JSON.stringify(sw.to_dict())
	var r1: TurnRun = TurnRun.new(sw, 9)
	var r2: TurnRun = TurnRun.new(sw, 9)
	check(r1.foe_file == r2.foe_file and r1.stage() == 1, "같은 시드 = 같은 첫 적")
	var seen: Dictionary = {}
	for k: int in EnemySwords.FILES.size():
		check(not seen.has(r1.foe_file), "적 검이 한 바퀴 동안 겹치지 않음")
		seen[r1.foe_file] = true
		var d: TurnDuel = r1.make_duel(T)
		check(d.stage == k + 1 and d.foe.max_hp == TurnDuel.foe_hp(k + 1), "%d판: 적 세기" % (k + 1))
		d.over = true
		d.won = true
		d.next_stun = 1
		r1.finish_duel(d)
	check(r1.wins == EnemySwords.FILES.size() and seen.size() == EnemySwords.FILES.size(), "모든 적 검을 한 번씩")
	check(r1.start_stun == 1 and r1.make_duel(T).me.stun == 1, "다음 판 쉼이 이어진다")
	# 금은 사다리 안에만
	var d2: TurnDuel = r2.make_duel(T)
	d2.crack[0] = 2
	d2.over = true
	d2.won = true
	r2.finish_duel(d2)
	check(r2.crack[0] == 2 and r2.make_duel(T).crack[0] == 2, "금이 다음 판으로")
	check(JSON.stringify(sw.to_dict()) == before, "원래 검은 그대로")
	# 지면 끝, 기록·동전
	var d3: TurnDuel = r2.make_duel(T)
	d3.over = true
	d3.won = false
	r2.finish_duel(d3)
	check(r2.over and r2.wins == 1, "지면 사다리 끝")
	var save: SaveState = SaveState.new()
	var coins0: int = save.coins
	var res: Dictionary = r2.finish(save)
	check(res["wins"] == 1 and save.coins == coins0 + TurnRun.COINS_PER_WIN and save.turn_best == 1 and res["new_best"], "동전·최고 기록")
	check(not TurnRun.new(sw, 1).finish(save)["new_best"] and save.turn_best == 1, "기록보다 못하면 그대로")
	check(SaveState.from_dict(save.to_dict()).turn_best == 1, "최고 연승 저장")


# ---------- 꾸미기 ----------

func test_wardrobe() -> void:
	var st: SaveState = SaveState.new()
	st.seed_base = 77
	st.set_sword(make_sword([{"w": "enemy_hp", "n": 4}], []))
	# 두루마리: 값, 같은 저장이면 같은 결과, 겹치면 돌려줌
	check(not Wardrobe.can_draw(st, 1), "동전 없으면 못 편다")
	st.coins = 1000
	var st2: SaveState = SaveState.from_dict(st.to_dict())
	var a: Array[Dictionary] = Wardrobe.draw(st, 10)
	var b: Array[Dictionary] = Wardrobe.draw(st2, 10)
	check(a.size() == 10 and a.map(func(r: Dictionary) -> int: return int(r["fx"])) == b.map(func(r: Dictionary) -> int: return int(r["fx"])), "같은 저장 = 같은 두루마리")
	var dups: int = 0
	for r: Dictionary in a:
		dups += 0 if bool(r["new"]) else 1
		check(int(r["fx"]) >= 0 and int(r["fx"]) < FxCatalog.count() and bool(r["rare"]) == (not FxCatalog.is_proc(int(r["fx"]))), "뽑은 이펙트 · 희귀 = 그린 이펙트")
	check(st.coins == 1000 - Wardrobe.SCROLL_TEN_PRICE + dups * Wardrobe.DUP_REFUND, "10장 값 %d (겹침 %d)" % [Wardrobe.SCROLL_TEN_PRICE, dups])
	check(st.fx_owned.size() == 10 - dups and st.scroll_draws == 10, "모은 이펙트 · 편 수")
	var rares: int = 0
	var big: SaveState = SaveState.new()
	big.coins = 100000
	for k: int in 30:
		for r: Dictionary in Wardrobe.draw(big, 10):
			rares += 1 if bool(r["rare"]) else 0
	check(rares > 15 and rares < 90, "희귀 몫이 대략 15%% (%d/300)" % rares)
	var c0: int = st.coins
	var old_fx: String = st.fx_owned[0]
	st.fx_owned = [old_fx]
	st.scroll_draws = 0
	var again: Array[Dictionary] = Wardrobe.draw(st, 1)
	if String(again[0]["name"]) == old_fx:
		check(not bool(again[0]["new"]) and st.coins == c0 - Wardrobe.SCROLL_PRICE + Wardrobe.DUP_REFUND, "겹치면 동전 돌려줌")
	# 기술에 이펙트 붙이기: 모은 것만, 검에 남고 skill_fx가 그것을 튼다
	var fx: int = Wardrobe.owned_fx(st)[0]
	var not_owned: int = 0
	while st.fx_owned.has(FxCatalog.name_of(not_owned)):
		not_owned += 1
	check(not Wardrobe.set_skill_fx(st, 0, not_owned), "안 모은 이펙트는 못 붙임")
	var auto1: int = st.sword.skill_fx(1)
	check(Wardrobe.set_skill_fx(st, 0, fx) and st.sword.skill_fx(0) == fx and st.sword.skill_fx(1) == auto1, "고른 이펙트를 그 기술에만")
	var back: SaveState = SaveState.from_dict(st.to_dict())
	check(back.sword.skill_fx(0) == fx and back.fx_owned == st.fx_owned and back.scroll_draws == st.scroll_draws, "저장해도 그대로")
	check(TurnRun.new(st.sword, 1).sword.skill_fx(0) == fx, "베낀 검(턴제·시련)에도 그대로")
	check(Wardrobe.set_skill_fx(st, 0, -1) and st.sword.skills[0].fx_pick == -1, "자동으로 되돌리기")
	# 망토·검 빛·오라: 사고 입기
	st.coins = 100
	check(Wardrobe.owned(st, "cape:violet") and Wardrobe.worn(st, "cape:violet"), "기본 망토")
	check(not Wardrobe.wear(st, "cape:navy"), "안 산 것은 못 입음")
	check(Wardrobe.buy(st, "cape:navy") and st.coins == 40 and Wardrobe.wear(st, "cape:navy") and st.cape == "navy", "망토 사고 입기")
	check(Wardrobe.why_not(st, "cape:navy") == "이미 있음" and Wardrobe.why_not(st, "cape:white") == "동전 모자람", "못 사는 까닭")
	check(Wardrobe.price("cape:nope") < 0 and Wardrobe.price("aura:%d" % SwordDesign.AURAS.size()) < 0 and Wardrobe.price("aura:0") == 0, "없는 것")
	st.coins = 200
	check(Wardrobe.buy(st, "glow:jade") and Wardrobe.wear(st, "glow:jade") and int(st.sword.design["glow_hue"]) == 140, "검 빛 색")
	check(Wardrobe.buy(st, "aura:3") and Wardrobe.wear(st, "aura:3") and int(st.sword.design["aura"]) == 3, "검 오라")
	var back2: SaveState = SaveState.from_dict(st.to_dict())
	check(back2.cape == "navy" and back2.owned.has("glow:jade") and int(back2.sword.design["aura"]) == 3, "꾸미기 저장")
	var bad: Dictionary = st.to_dict()
	bad["cape"] = "white"
	bad["owned"] = ["cape:fake", 3]
	bad["fx_owned"] = ["없는 이펙트 이름 ㅁㄴㅇ", "불", 5]
	var back3: SaveState = SaveState.from_dict(bad)
	check(back3.cape == "violet" and back3.owned.is_empty(), "안 산 망토·모르는 것은 버림")
	check(back3.fx_owned.size() == 0, "모르는 이펙트 이름은 버림")
	check(Wardrobe.CAPES.size() >= 6 and Wardrobe.GLOWS.size() >= 6, "꾸미기 가짓수")


func test_level() -> void:
	# 경험치 곡선·칭호
	check(Level.need(1) == 50 and Level.need(10) > Level.need(9), "레벨 곡선")
	check(Level.title(1) == "풋내기" and Level.title(19) == "떠돌이 검객" and Level.title(50) == "검신", "칭호")
	check(Level.for_tower(true, 5) > Level.for_tower(true, 1) and Level.for_tower(false, 9) == Level.TOWER_LOSS, "탑 경험치")
	check(Level.for_endless(3, 1) > Level.for_endless(3, 0) and Level.for_trial(true, true) > Level.for_trial(true, false), "무리·시련 경험치")
	# 기본 검: 레벨만 오르고 숙련은 없음
	var st: SaveState = SaveState.new()
	var r: Dictionary = Level.gain(st, 49)
	check(st.lv == 1 and st.xp == 49 and (r["ups"] as Array).is_empty() and String(r["sword"]) == "", "기본 검은 숙련 없음")
	r = Level.gain(st, 1)
	check(st.lv == 2 and st.xp == 0 and (r["ups"] as Array).size() == 1, "딱 맞으면 레벨 업")
	check(st.coins == Level.level_reward(2)["coins"] and st.free_scrolls == 1, "레벨 보상: 동전·무료 두루마리")
	# 한 번에 여러 레벨: 5레벨 = 두루마리 3장·불씨 망토
	var coins0: int = st.coins
	r = Level.gain(st, Level.need(2) + Level.need(3) + Level.need(4))
	check(st.lv == 5 and (r["ups"] as Array).size() == 3, "한 번에 여러 레벨")
	check(st.coins == coins0 + 16 + 18 + 20 and st.free_scrolls == 1 + 1 + 1 + 3, "모인 보상")
	check(Level.level_reward(5)["item"] == "cape:ember" and Wardrobe.owned(st, "cape:ember") and Wardrobe.wear(st, "cape:ember"), "5레벨 망토 열림·입기")
	check(not Wardrobe.owned(st, "glow:lime") and Wardrobe.why_not(st, "glow:lime") == "검객 레벨 10에 열림" and not Wardrobe.buy(st, "glow:lime"), "레벨 전용은 동전으로 못 산다")
	check(Level.level_reward(10)["title"] == "떠돌이 검객" and Level.level_reward(11)["title"] == "", "10레벨마다 칭호")
	var shown: Dictionary = {}
	for lv: int in range(2, Level.MAX_LV + 1):
		var it: String = Level.level_reward(lv)["item"]
		check((it != "") == (lv % 5 == 0) and (it == "" or Wardrobe.price(it) == 0), "5레벨마다 전용 꾸미기 (%d)" % lv)
		check(it == "" or not shown.has(it), "전용 꾸미기는 겹치지 않음")
		shown[it] = true
	# 끝 레벨에서 멈춤
	var top: SaveState = SaveState.new()
	Level.gain(top, 1000000)
	check(top.lv == Level.MAX_LV and top.xp == 0 and Level.gain(top, 500)["ups"].is_empty(), "끝 레벨")
	# 무료 두루마리: 동전 안 씀
	st.coins = 0
	var d0: int = st.scroll_draws
	var got: Array[Dictionary] = Wardrobe.draw_free(st, 10)
	check(got.size() == 6 and st.free_scrolls == 0 and st.scroll_draws == d0 + 6, "무료 두루마리는 가진 만큼")
	check(Wardrobe.draw_free(st, 1).is_empty(), "무료 두루마리 없음")
	# 숙련: 든 검에만, 단마다 보상, 5단 별칭, 10단 한몸 망토
	var ms: SaveState = SaveState.new()
	var sw: SwordData = make_sword([{"w": "enemy_hp", "n": 4}], [])
	sw.name = "물결"
	ms.set_sword(sw)
	check(Level.mastery_of(0) == 0 and Level.mastery_of(Level.mastery_total(1)) == 1 and Level.mastery_of(Level.mastery_total(1) - 1) == 0, "숙련 단")
	r = Level.gain(ms, Level.mastery_total(5))
	check(Level.mastery_of(sw.mastery_xp) == 5 and (r["m_ups"] as Array).size() == 5 and int(r["m"]) == 5, "숙련 5단")
	check(Level.epithet(sw) == "손에 익은" and Level.sword_title(sw) == "손에 익은 물결", "5단 별칭")
	check(not Wardrobe.owned(ms, "cape:bond") and Wardrobe.why_not(ms, "cape:bond") == "검 숙련 10단에 열림", "한몸 망토 잠김")
	var other: SwordData = make_sword([{"w": "enemy_hp", "n": 4}], [])
	other.from_ai = true
	sw.from_ai = true
	ms.set_sword(other)
	Level.gain(ms, 30)
	check(other.mastery_xp == 30 and sw.mastery_xp == Level.mastery_total(5), "숙련은 검마다 따로")
	ms.equip(0)
	Level.gain(ms, 100000)
	check(Level.mastery_of(sw.mastery_xp) == Level.MAX_MASTERY and sw.mastery_xp == Level.mastery_total(Level.MAX_MASTERY) and Level.epithet(sw) == "한몸이 된", "10단에서 멈춤·별칭")
	check(Wardrobe.owned(ms, "cape:bond") and Wardrobe.wear(ms, "cape:bond"), "한몸 망토 열림")
	sw.design["glow_hue"] = 140
	check(float(Wardrobe.cape_look(ms)["hue"]) == 140.0, "한몸 망토는 검 빛 색을 따른다")
	# 저장·검증
	var back: SaveState = SaveState.from_dict(ms.to_dict())
	check(back.lv == ms.lv and back.xp == ms.xp and back.free_scrolls == ms.free_scrolls and back.sword.mastery_xp == sw.mastery_xp, "레벨·숙련 저장")
	check(back.vault.size() == 1 and (back.vault[0]["sword"] as SwordData).mastery_xp == 30 and back.cape == "bond", "보관함 검 숙련·한몸 망토 저장")
	var bad: Dictionary = ms.to_dict()
	bad["lv"] = 999
	bad["xp"] = -5
	bad["free_scrolls"] = -3
	bad["cape"] = "blossom"
	(bad["sword"] as Dictionary)["mastery_xp"] = "많이"
	var b2: SaveState = SaveState.from_dict(bad)
	check(b2.lv == Level.MAX_LV and b2.xp == 0 and b2.free_scrolls == 0 and b2.sword.mastery_xp == 0 and b2.cape == "blossom", "이상한 값 고침")
	bad["lv"] = 3
	check(SaveState.from_dict(bad).cape == "violet", "레벨 모자란 망토는 벗김")
	check(SwordData.new().to_dict().has("mastery_xp") == false, "숙련 0이면 저장 안 함")
	var lines: PackedStringArray = Level.lines({"xp": 20, "lv": 3, "ups": [{}], "m_ups": [{}], "sword": "물결", "m": 2})
	check(lines.size() == 1 and lines[0] == "경험치 +20" and Level.lines({"xp": 0}).is_empty(), "결과 줄")
