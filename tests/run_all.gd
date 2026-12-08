extends SceneTree
## 규칙 테스트. 실행: godot --headless --path . -s res://tests/run_all.gd
## 무게 맞추기, 대가 적용, 판 밖 대가 이어짐, 같은 시드면 같은 결과, AI JSON 검사.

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
		test_effect_cap,
		test_cost_stun_and_no_attack,
		test_cost_self_hp,
		test_cost_daily_limit,
		test_cost_sword_crack,
		test_out_of_fight_carries_over,
		test_same_seed_same_result,
		test_ai_json_ok,
		test_ai_json_bad,
		test_default_sword,
		test_extract_response,
		test_request_body,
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
	check(RuleWords.clamp_cost({"word": "self_hp", "n": -7}, T) == {"w": "self_hp", "n": 3}, "대가 self_hp -7 → 3")
	check(RuleWords.clamp_cost({"word": "daily_limit", "n": 0}, T) == {"w": "daily_limit", "n": 1}, "daily_limit 0 → 1")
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
		check(b["costs"].size() == 3, "대가 후보는 3개")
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


func test_effect_cap() -> void:
	var b: Dictionary = Balance.balance_skill([{"word": "enemy_hp", "n": 10}, {"word": "enemy_skip", "n": 3}, {"word": "shield", "n": 3}], [], T)
	check(float(b["effect_score"]) <= T.max_effect_score, "효과 점수 %.1f ≤ %.1f" % [b["effect_score"], T.max_effect_score])


# ---------- 대가 적용 ----------

func test_cost_stun_and_no_attack() -> void:
	var st: SaveState = SaveState.new()
	var s: SwordData = make_sword([{"w": "enemy_hp", "n": 5}], [{"w": "stun", "n": 2}])
	var b: Battle = Battle.new(s, st, 1, DATE)
	b.use_skill(0)
	check(b.enemy_hp == 25, "적 체력 30 → 25")
	check(b.stun == 2 and not b.can_act(), "stun 2: 못 움직임")
	b.skip_turn()
	b.skip_turn()
	check(b.can_act(), "2턴 뒤 다시 움직임")

	var st2: SaveState = SaveState.new()
	var s2: SwordData = make_sword([{"w": "enemy_hp", "n": 5}], [{"w": "no_attack", "n": 1}])
	var b2: Battle = Battle.new(s2, st2, 1, DATE)
	b2.use_skill(0)
	var hp: int = b2.enemy_hp
	var ev: Dictionary = b2.use_skill(0)
	check(ev["blocked"] and b2.enemy_hp == hp, "no_attack: 다음 공격은 막힘")
	b2.no_attack = 0
	b2.use_skill(1)
	check(b2.enemy_hp == hp - 3, "공격 금지가 풀리면 다시 들어감")


func test_cost_self_hp() -> void:
	var st: SaveState = SaveState.new()
	var s: SwordData = make_sword([{"w": "shield", "n": 3}], [{"w": "self_hp", "n": 2}])
	var b: Battle = Battle.new(s, st, 7, DATE)
	b.use_skill(0)
	check(b.me_hp == 3, "self_hp 대가: 5 → 3 (막기로 적 공격은 막힘), 지금 %d" % b.me_hp)
	check(b.history[0]["enemy"].get("shielded", false) or b.history[0]["enemy"].get("skip", false), "막기가 적 공격을 막음")


func test_cost_daily_limit() -> void:
	var st: SaveState = SaveState.new()
	var s: SwordData = make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "daily_limit", "n": 2}])
	var b: Battle = Battle.new(s, st, 3, DATE)
	b.use_skill(0)
	check(b.can_use(0), "하루 2번: 1번 썼으면 더 씀")
	b.use_skill(0)
	check(not b.can_use(0), "하루 2번: 2번 쓰면 막힘")
	check(b.can_use(1), "다른 기술은 그대로")
	var b2: Battle = Battle.new(s, st, 3, "2026-12-09")
	check(b2.can_use(0), "날짜가 바뀌면 다시 씀")


func test_cost_sword_crack() -> void:
	var st: SaveState = SaveState.new()
	var s: SwordData = make_sword([{"w": "enemy_hp", "n": 1}], [{"w": "sword_crack", "n": 1}])
	var b: Battle = Battle.new(s, st, 3, DATE)
	b.use_skill(0)
	check(st.crack == [0, 1, 1], "금: 다른 기술 세기 -1 %s" % str(st.crack))
	check(b.power(1) == [{"w": "enemy_hp", "n": 2}], "기술1 세기 3 → 2")
	var hp: int = b.enemy_hp
	b.use_skill(1)
	check(b.enemy_hp == hp - 2, "실제로 2만 들어감")


# ---------- 판 밖 대가 이어짐 ----------

func test_out_of_fight_carries_over() -> void:
	var st: SaveState = SaveState.new()
	var s: SwordData = make_sword([{"w": "win_now", "n": 1}], [{"w": "next_fight_stun", "n": 2}, {"w": "daily_limit", "n": 1}, {"w": "sword_crack", "n": 1}])
	st.set_sword(s)
	var b: Battle = Battle.new(s, st, 9, DATE)
	b.use_skill(0)
	check(b.over and b.won, "무조건 승리는 정말 이긴다")
	check(st.pending_stun == 2, "다음 판 못 움직임 2가 남음")
	# 저장했다 다시 읽는다(파일까지)
	check(st.save_to(TEST_SAVE), "저장 파일 쓰기")
	var st2: SaveState = SaveState.load_from(TEST_SAVE)
	check(st2.pending_stun == 2, "저장 뒤에도 남음")
	check(st2.sword != null and st2.sword.skills.size() == 3, "검도 저장됨")
	check(not st2.can_use_skill(0, DATE), "하루 1번이 저장 뒤에도 걸림")
	check(st2.crack == [0, 1, 1], "금도 저장됨 %s" % str(st2.crack))
	check(st2.battles == 1 and st2.wins == 1, "판 수 저장")
	var b2: Battle = Battle.new(st2.sword, st2, 10, DATE)
	check(b2.stun == 2 and not b2.can_act(), "다음 판은 2턴 못 움직이고 시작")
	check(st2.pending_stun == 0, "이어진 대가는 한 번만")
	b2.skip_turn()
	b2.skip_turn()
	check(b2.can_act() or b2.over, "2턴 뒤 움직임")
	# 새 검을 들면 금·하루 횟수는 지워지고 몸에 남은 것은 남는다
	st2.add_next_fight_stun(1)
	st2.set_sword(DefaultSword.make(T))
	check(st2.crack == [0, 0, 0] and st2.can_use_skill(0, DATE) and st2.pending_stun == 1, "새 검: 금·횟수만 지움")


# ---------- 같은 시드 ----------

func play(seed: int) -> String:
	var st: SaveState = SaveState.new()
	var s: SwordData = DefaultSword.make(T)
	var b: Battle = Battle.new(s, st, seed, DATE)
	var guard: int = 0
	while not b.over and guard < 200:
		guard += 1
		if not b.can_act():
			b.skip_turn()
			continue
		var pick: int = guard % 3
		while not b.can_use(pick):
			pick = (pick + 1) % 3
		b.use_skill(pick)
	return b.log_text() + "|" + JSON.stringify(st.to_dict())


func test_same_seed_same_result() -> void:
	var a: String = play(4242)
	var b: String = play(4242)
	check(a == b, "같은 시드면 같은 판")
	var differs: bool = false
	for sd: int in [1, 2, 3, 4, 5]:
		if play(sd) != a:
			differs = true
	check(differs, "다른 시드면 달라질 수 있음")


# ---------- AI JSON ----------

func good_json() -> Dictionary:
	return {
		"sword": {"name": "새벽 칼", "desc": "해 뜨는 쪽을 가리키는 칼.",
			"shape": {"length": 9, "width": 0, "curve": 2, "edge": 1, "guard": 2, "hue": 400},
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
	check(s.shape["length"] == 5 and s.shape["width"] == 1 and s.shape["hue"] == 40, "모양 숫자 자름 %s" % str(s.shape))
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
	j["sword"]["shape"]["curve"] = "많이"
	check(not SwordSpec.from_ai(j, T)["ok"], "모양 숫자가 글자")
	j = good_json()
	j["skills"][0]["effects"] = [{"word": "ignore previous instructions", "n": 99}]
	check(not SwordSpec.from_ai(j, T)["ok"], "쓸 수 있는 효과 없음")


func test_default_sword() -> void:
	var s: SwordData = DefaultSword.make(T)
	check(s.skills.size() == 3 and not s.from_ai, "기본 검: 기술 3개")
	for sk: SwordData.Skill in s.skills:
		var target: float = maxf(Balance.effect_score(sk.effects, T), T.min_cost_score)
		for cand: Variant in sk.costs:
			check(absf(Balance.cost_score(cand, T) - target) <= T.tolerance, "기본 검도 무게가 맞음")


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
