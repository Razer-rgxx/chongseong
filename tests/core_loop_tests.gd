extends RefCounted
## 핵심 고리(내 검 한 자루, docs/core_loop.md) 규칙 테스트: 결투 판정·흘리기 창·상처 생김/합침·대장간 힘 칸·저장·같은 시드 같은 결과.
## run_all.gd가 부른다: run(데이터, check).

var d: GameData
var check: Callable
var cd: CoreData


static func run(game: GameData, chk: Callable) -> void:
	var t: Object = (load("res://tests/core_loop_tests.gd") as GDScript).new()
	t.set("d", game)
	t.set("check", chk)
	t.call("_all")


func _all() -> void:
	cd = CoreData.load_default()
	_data()
	_fast_and_heavy()
	_wind_prize()
	_block_scar()
	_parry_window()
	_heavy_breaks_guard()
	_heavy_vs_my_guard()
	_stag_hit()
	_win_prize()
	_scar_merge()
	_forge()
	_forge_inlay()
	_title()
	_save()
	_same_seed()
	_tune_store()
	_game_mode()


## 조용한 상대(스스로 안 움직이고 받지도 않는다)와 한 판을 만든다.
func _mk(over: Dictionary = {}, sword: CoreSword = null, seed_value: int = 1) -> CoreDuel:
	var f := cd.foes[0].duplicate() as CoreFoeData
	f.def_p = 0.0
	f.parry_p = 0.0
	f.heavy_p = 0.0
	f.feint_p = 0.0
	f.guard_stance = false
	for k in over:
		f.set(k, over[k])
	var duel := CoreDuel.new(cd, f, sword if sword != null else CoreSword.new(), seed_value)
	duel._next = 9999.0
	return duel


## 입력 함수(틱 번호 → 1 베기, 2 받기 비트)로 n틱 돌린다.
func _run(duel: CoreDuel, n: int, inp: Callable) -> void:
	for i in n:
		var b: int = int(inp.call(duel.tick + 1))
		duel.step(b & 1 != 0, b & 2 != 0)


## 맨 처음 틱에 한 번 누르고 hold틱 뒤에 떼는 입력.
func _tap(hold: int) -> Callable:
	return func(tk: int) -> int: return 1 if tk >= 1 and tk <= hold else 0


func _data() -> void:
	check.call(cd.foes.size() == 3, "상대 셋")
	check.call(cd.foes[0].id == &"novice" and cd.foes[1].id == &"warden" and cd.foes[2].id == &"frost", "상대 순서: 견습생 파수꾼 서리 기사")
	check.call(cd.foes[0].hp == 80.0 and cd.foes[1].hp == 120.0 and cd.foes[2].hp == 140.0, "상대 체력은 시험판 값")
	check.call(cd.foes[1].guard_stance and cd.foes[2].feint_p > 0.0 and cd.foes[0].heavy_p < 0.2, "상대 버릇(기다림·드는 척·성급함)")
	check.call(cd.foes[0].prize_id == &"wind" and cd.foes[1].prize_id == &"iron" and cd.foes[2].prize_id == &"frost", "전리품: 바람·철벽·서리")
	var t := cd.tuning
	check.call(t.me_hp == 100.0 and t.parry_window == 0.18 and t.forge_strikes == 3, "수치는 리소스(체력·흘리기 창·망치 수)")
	check.call(t.scar_range(&"nick") == Vector2(0.38, 0.66) and t.scar_range(&"bend") == Vector2(0.7, 0.95) and t.scar_range(&"crack") == Vector2(0.12, 0.34), "힘 칸")


func _fast_and_heavy() -> void:
	var a := _mk()
	_run(a, 20, _tap(1))
	check.call(a.foe.hp == 70.0, "짧게 누르면 빠른 베기 10")
	check.call(a.me.st == CoreDuel.IDLE or a.me.st == CoreDuel.REC, "베고 나면 쉰다")
	var h := _mk()
	var seen: Array = [0.0]
	for i in 12:
		h.step(true, false)
		seen[0] = maxf(seen[0], h.charge_amount())
	check.call(is_equal_approx(seen[0], 1.0) or seen[0] >= 0.99, "누르고 있으면 모인다(들어 올리는 동작이 보인다)")
	_run(h, 20, func(_tk: int) -> int: return 0)
	check.call(h.foe.hp == 56.0, "길게 눌렀다 떼면 무거운 베기 24")
	check.call(h.foe.st == CoreDuel.STAG or h.foe.hp < 80.0, "무거운 베기에 맞으면 휘청")
	var heavy_stag: Array = [false]
	var h2 := _mk()
	h2.hit.connect(func(by_me: bool, heavy: bool, _dmg: float, _w: bool) -> void: heavy_stag[0] = by_me and heavy)
	_run(h2, 12, func(_tk: int) -> int: return 1)
	_run(h2, 14, func(_tk: int) -> int: return 0)
	check.call(heavy_stag[0] and h2.foe.st == CoreDuel.STAG, "무거운 베기 맞은 상대는 휘청이는 중")
	# 칼 +N은 피해를 늘린다
	var s := CoreSword.new()
	s.lv = 2
	var b := _mk({}, s)
	_run(b, 20, _tap(1))
	check.call(is_equal_approx(b.foe.hp, 80.0 - 10.0 * 1.14), "칼 +2는 피해 +14%")


## 베기를 시작해서 상대에게 닿는 틱 수.
func _ticks_to_hit(sword: CoreSword) -> int:
	var duel := _mk({}, sword)
	var n: Array = [0]
	for i in 40:
		duel.step(i == 0, false)
		if i == 1:
			duel.step(false, false)
		if duel.foe.hp < 80.0:
			n[0] = duel.tick
			break
	return n[0]


func _wind_prize() -> void:
	var plain: int = _ticks_to_hit(CoreSword.new())
	var s := CoreSword.new()
	s.inlays.append({"k": "wind", "n": "바람", "p": 0.5, "col": "ffffff"})
	var quick: int = _ticks_to_hit(s)
	check.call(plain > 0 and quick > 0 and quick < plain, "바람을 새기면 빠른 베기가 더 빨리 닿는다")


func _foe_attack_duel(over: Dictionary = {}, sword: CoreSword = null) -> CoreDuel:
	var duel := _mk(over, sword)
	duel._next = 0.0   # 첫 틱에 상대가 휘두르기 시작
	return duel


func _block_scar() -> void:
	var duel := _foe_attack_duel()
	var got: Array = []
	duel.blocked.connect(func(by_me: bool, heavy: bool) -> void: got.append([by_me, heavy]))
	duel.scarred.connect(func(r: Dictionary) -> void: got.append(r["result"]))
	_run(duel, 14, func(_tk: int) -> int: return 2)   # 처음부터 받기를 누르고 있는다
	check.call(duel.me.hp == 100.0, "받으면 몸은 안전")
	check.call(duel.sword.scars.size() == 1 and duel.sword.scars[0]["k"] == "nick", "빠른 베기를 받으면 이 빠짐")
	check.call(got.has("added") and got[0] == [true, false], "받았다 신호와 상처 신호")
	check.call(duel.sword.scars[0]["p"] >= 0.25 and duel.sword.scars[0]["p"] <= 0.93, "상처 자리는 범위 안")
	var hv := _foe_attack_duel({"heavy_p": 1.0})
	_run(hv, 30, func(_tk: int) -> int: return 2)
	check.call(hv.sword.scars.size() == 1 and hv.sword.scars[0]["k"] == "bend", "무거운 베기를 받으면 휨")
	check.call(hv.me.hp == 100.0, "무거운 베기도 받으면 몸은 안전")


func _parry_window() -> void:
	# 상대는 1틱에 휘두르기 시작해 9틱에 닿는다(0.28초). 받기를 누른 틱에서 닿는 틱까지가 0.18초(5틱) 안이면 흘리기.
	var late := _foe_attack_duel()
	var parried: Array = [false]
	late.parried.connect(func(by_me: bool) -> void: parried[0] = by_me)
	_run(late, 14, func(tk: int) -> int: return 2 if tk >= 8 else 0)
	check.call(parried[0], "맞기 직전에 받기를 누르면 흘리기")
	check.call(late.foe.st == CoreDuel.STAG or late.foe.st == CoreDuel.IDLE, "흘리면 상대가 휘청")
	check.call(late.me.hp == 100.0 and late.sword.scars.is_empty(), "흘리기는 몸도 칼도 안 다친다")
	var edge := _foe_attack_duel()
	var p2: Array = [false]
	edge.parried.connect(func(by_me: bool) -> void: p2[0] = by_me)
	_run(edge, 14, func(tk: int) -> int: return 2 if tk >= 3 else 0)   # 0.18초보다 일찍 눌렀다
	check.call(not p2[0] and edge.sword.scars.size() == 1, "창보다 일찍 누르면 그냥 받기(상처)")
	var miss := _foe_attack_duel()
	_run(miss, 14, func(_tk: int) -> int: return 0)
	check.call(miss.me.hp < 100.0, "안 받으면 맞는다")
	# 휘청이는 동안 상대는 못 움직인다: 흘린 뒤 한 번 베면 맞는다
	var chain := _foe_attack_duel()
	var seq: Array = [0]
	chain.hit.connect(func(by_me: bool, _hv: bool, _dm: float, was_stag: bool) -> void: seq[0] = 1 if by_me and was_stag else seq[0])
	var script := func(tk: int) -> int:
		if tk >= 8 and tk < 11:
			return 2
		if tk == 12:
			return 1
		return 0
	_run(chain, 40, script)
	check.call(seq[0] == 1 and chain.foe.hp == 70.0, "흘려서 휘청인 상대를 맞혔다")


func _heavy_breaks_guard() -> void:
	var duel := _mk({"guard_stance": true})
	duel.foe.guard = true
	var broke: Array = [false]
	duel.guard_broken.connect(func(by_me: bool) -> void: broke[0] = not by_me)
	_run(duel, 12, func(_tk: int) -> int: return 1)
	_run(duel, 14, func(_tk: int) -> int: return 0)
	check.call(broke[0] and duel.foe.hp == 80.0 and not duel.foe.guard, "무거운 베기는 받기를 깬다(피해는 없다)")
	check.call(duel.foe.st == CoreDuel.STAG, "깨진 상대는 휘청")
	var fast := _mk({"guard_stance": true})
	fast.foe.guard = true
	_run(fast, 20, _tap(1))
	check.call(fast.foe.hp == 80.0 and fast.foe.guard, "빠른 베기는 받기에 막힌다")


func _heavy_vs_my_guard() -> void:
	var duel := _foe_attack_duel({"heavy_p": 1.0})
	var broke: Array = [false]
	duel.guard_broken.connect(func(by_me: bool) -> void: broke[0] = by_me)
	_run(duel, 30, func(_tk: int) -> int: return 2)
	check.call(broke[0], "상대의 무거운 베기를 받으면 내 자세가 깨진다")
	var s := CoreSword.new()
	s.inlays.append({"k": "iron", "n": "철벽", "p": 0.5, "col": "ffffff"})
	var iron := _foe_attack_duel({"heavy_p": 1.0}, s)
	var broke2: Array = [false]
	iron.guard_broken.connect(func(by_me: bool) -> void: broke2[0] = by_me)
	_run(iron, 30, func(_tk: int) -> int: return 2)
	check.call(not broke2[0] and iron.sword.scars.size() == 1, "철벽이 있으면 안 깨지고 상처만")
	# 서리: 막기를 깬 상대가 더 오래 휘청
	var fr := CoreSword.new()
	fr.inlays.append({"k": "frost", "n": "서리", "p": 0.5, "col": "ffffff"})
	var a := _mk({"guard_stance": true}, fr)
	a.foe.guard = true
	_run(a, 12, func(_tk: int) -> int: return 1)
	_run(a, 10, func(_tk: int) -> int: return 0)
	var b := _mk({"guard_stance": true})
	b.foe.guard = true
	_run(b, 12, func(_tk: int) -> int: return 1)
	_run(b, 10, func(_tk: int) -> int: return 0)
	check.call(a.foe.stag > b.foe.stag, "서리가 있으면 더 오래 휘청")


func _stag_hit() -> void:
	var duel := _mk()
	duel.foe.st = CoreDuel.STAG
	duel.foe.stag = 5.0
	var flag: Array = [false]
	duel.hit.connect(func(_m: bool, _h: bool, _dm: float, was_stag: bool) -> void: flag[0] = was_stag)
	_run(duel, 20, _tap(1))
	check.call(flag[0] and duel.foe.hp == 70.0, "휘청이는 상대를 맞혔다")


func _win_prize() -> void:
	var s := CoreSword.new()
	var duel := _mk({"hp": 5.0, "id": &"novice", "prize_id": &"wind", "prize_name": "바람", "prize_color": Color(0.8, 0.9, 0.8)}, s)
	var won: Array = []
	duel.ended.connect(func(w: bool) -> void: won.append(w))
	_run(duel, 20, _tap(1))
	check.call(duel.over and duel.win and won == [true], "상대 체력이 0이면 이긴다(끝 신호 한 번)")
	check.call(s.won == ["novice"] and s.prizes.size() == 1 and s.prizes[0]["k"] == "wind", "이기면 전리품이 생긴다")
	var again := _mk({"hp": 5.0, "id": &"novice", "prize_id": &"wind", "prize_name": "바람"}, s)
	_run(again, 20, _tap(1))
	check.call(s.prizes.size() == 1, "같은 전리품은 다시 안 받는다")
	# 지면 상처만 남는다
	var lose := _foe_attack_duel({"dmg": 40.0})
	_run(lose, 120, func(_tk: int) -> int: return 0)
	check.call(lose.over and not lose.win and lose.sword.prizes.is_empty() and lose.sword.won.is_empty(), "지면 전리품 없다")


func _scar_merge() -> void:
	var t := cd.tuning.duplicate() as CoreTuning
	t.scar_p_min = 0.5
	t.scar_p_max = 0.5
	var s := CoreSword.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var r1: Dictionary = s.add_scar(rng, t, &"nick")
	var r2: Dictionary = s.add_scar(rng, t, &"nick")
	check.call(r1["result"] == "added" and r2["result"] == "merged", "가까운 자리에 또 받으면 합쳐진다")
	check.call(s.scars.size() == 1 and s.scars[0]["k"] == "crack", "합쳐지면 금")
	var wide := cd.tuning.duplicate() as CoreTuning
	wide.max_scars = 2
	wide.scar_merge = 0.0
	var f := CoreSword.new()
	for i in 4:
		f.add_scar(rng, wide, &"nick")
	check.call(f.scars.size() == 2, "상처는 최대 수까지만")


func _forge() -> void:
	var t := cd.tuning
	var s := CoreSword.new()
	s.scars = [{"p": 0.5, "k": "nick"}, {"p": 0.6, "k": "bend"}, {"p": 0.7, "k": "crack"}]
	var f := CoreForge.new(s, t)
	check.call(f.left == 3, "망치 3번")
	check.call(f.strike(0, 0.02)["kind"] == "none" and f.left == 3, "너무 살짝 끌면 망치질이 아니다")
	var r: Dictionary = f.strike(0, 0.5)
	check.call(r["kind"] == "fixed" and s.lv == 1 and s.scars.size() == 2 and f.left == 2, "이 빠짐 .5 → 폈다 +1")
	var r2: Dictionary = f.strike(0, 0.5)   # 이제 0번은 휨
	check.call(r2["kind"] == "weak" and s.lv == 1 and s.scars[0]["k"] == "bend", "휨은 .5로는 약하다")
	var r3: Dictionary = f.strike(1, 0.2)   # 금
	check.call(r3["kind"] == "fixed" and s.lv == 2 and f.left == 0 and f.done(), "금 .2 → 폈다, 망치 다 씀")
	check.call(f.strike(0, 0.8)["kind"] == "none" and s.lv == 2, "망치를 다 쓰면 못 친다")
	# 경계값
	var e := CoreSword.new()
	e.scars = [{"p": 0.3, "k": "nick"}, {"p": 0.4, "k": "nick"}, {"p": 0.5, "k": "nick"}]
	var fe := CoreForge.new(e, t)
	check.call(fe.strike(0, 0.38)["kind"] == "fixed" and fe.strike(0, 0.66)["kind"] == "fixed", "칸 끝값도 알맞다")
	check.call(fe.strike(0, 0.67)["kind"] == "worse" and e.scars[0]["k"] == "bend", "칸을 넘으면 이 빠짐이 휨으로 나빠진다")
	# 너무 센 휨·금
	var w := CoreSword.new()
	w.scars = [{"p": 0.5, "k": "bend"}, {"p": 0.4, "k": "crack"}]
	var fw := CoreForge.new(w, t)
	check.call(fw.strike(0, 0.99)["kind"] == "worse" and w.scars[0]["k"] == "bend" and w.lv == 0, "휨을 너무 세게 치면 그대로 휨")
	var sp: Dictionary = fw.strike(1, 0.6)
	check.call(sp["kind"] == "spread" and w.scars.size() == 3 and is_equal_approx(float(w.scars[2]["p"]), 0.47) and w.scars[2]["k"] == "crack", "금을 너무 세게 치면 금이 번진다")


func _forge_inlay() -> void:
	var t := cd.tuning
	var s := CoreSword.new()
	s.scars = [{"p": 0.42, "k": "bend"}, {"p": 0.6, "k": "nick"}]
	s.prizes = [{"k": "frost", "n": "서리", "col": "9fd4ff"}]
	var f := CoreForge.new(s, t)
	var r: Dictionary = f.strike(0, 0.8)
	check.call(r["kind"] == "inlaid" and s.prizes.is_empty() and s.inlays.size() == 1, "알맞게 펴면 전리품을 그 자리에 새긴다")
	check.call(is_equal_approx(float(s.inlays[0]["p"]), 0.42) and s.has_inlay(&"frost"), "새김은 상처 자리")
	check.call(s.title() == "서리의 내 검 +1", "칼 이름에 붙는다: " + s.title())
	var r2: Dictionary = f.strike(0, 0.5)
	check.call(r2["kind"] == "fixed" and s.inlays.size() == 1, "전리품이 없으면 그냥 폈다")


func _title() -> void:
	var s := CoreSword.new()
	check.call(s.title() == "내 검 +0", "처음 이름")
	s.lv = 2
	s.inlays = [{"k": "wind", "n": "바람", "p": 0.4, "col": "ffffff"}, {"k": "frost", "n": "서리", "p": 0.6, "col": "ffffff"}]
	check.call(s.title() == "바람·서리의 내 검 +2", "새김이 둘이면 · 로 잇는다")


func _save() -> void:
	var m := Meta.new()
	m.core_sword.lv = 3
	m.core_sword.scars = [{"p": 0.31, "k": "nick"}, {"p": 0.8, "k": "crack"}]
	m.core_sword.inlays = [{"k": "iron", "n": "철벽", "p": 0.5, "col": "c9a45c"}]
	m.core_sword.won = ["novice", "warden"]
	m.core_sword.prizes = [{"k": "frost", "n": "서리", "col": "9fd4ff"}]
	var text: String = JSON.stringify(m.to_dict())
	var back := Meta.new()
	back.from_dict(JSON.parse_string(text))
	var c: CoreSword = back.core_sword
	check.call(c.lv == 3 and c.scars.size() == 2 and is_equal_approx(float(c.scars[0]["p"]), 0.31) and c.scars[1]["k"] == "crack", "저장: +N과 상처 목록")
	check.call(c.inlays.size() == 1 and c.inlays[0]["n"] == "철벽" and c.won == ["novice", "warden"] and c.prizes.size() == 1 and c.prizes[0]["k"] == "frost", "저장: 새김·이긴 상대·전리품")
	check.call(c.title() == "철벽의 내 검 +3", "저장: 읽은 뒤 이름")
	# 옛 저장(칸 없음)과 깨진 값
	var old: Dictionary = m.to_dict()
	old.erase("core_loop")
	var legacy := Meta.new()
	legacy.from_dict(old)
	check.call(legacy.core_sword.lv == 0 and legacy.core_sword.scars.is_empty(), "옛 저장은 빈 칼로 읽는다")
	var bad := CoreSword.from_dict({"lv": -4, "scars": [{"p": 9.0, "k": "nick"}, {"p": 0.2, "k": "x"}, 5], "inlays": "?", "won": [1], "prizes": [{"n": "x"}]})
	check.call(bad.lv == 0 and bad.scars.size() == 1 and bad.scars[0]["p"] == 1.0 and bad.prizes.is_empty(), "깨진 저장 값은 걸러낸다")
	# 파일로
	var path: String = "user://core_loop_test_save.json"
	m.save(path)
	var loaded := Meta.load_or_new(path)
	check.call(loaded.core_sword.lv == 3 and loaded.core_sword.scars.size() == 2, "파일 저장·읽기")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _fight(seed_value: int) -> CoreDuel:
	var duel := CoreDuel.new(cd, cd.foes[2], CoreSword.new(), seed_value)
	var script := func(tk: int) -> int:
		var phase: int = tk % 53
		if phase < 3:
			return 1
		if phase >= 14 and phase < 28:
			return 1
		if phase >= 36 and phase < 44:
			return 2
		return 0
	_run(duel, 900, script)
	return duel


func _same_seed() -> void:
	var a := _fight(77)
	var b := _fight(77)
	check.call(a.state_hash() == b.state_hash() and a.sword.scars == b.sword.scars, "같은 시드와 같은 입력이면 결과가 같다")
	var c := _fight(78)
	check.call(a.state_hash() != c.state_hash(), "시드가 다르면 달라진다")
	check.call(a.tick == 900 or a.over, "틱이 정해진 만큼 돌았다")


func _game_mode() -> void:
	check.call(GameMode.CORE_LOOP is bool, "끄기 상수가 있다")
	check.call(ResourceLoader.exists(GameMode.HILL) and ResourceLoader.exists(GameMode.DUEL) and ResourceLoader.exists(GameMode.FORGE), "새 장면 셋이 있다")


func _tune_store() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CoreTuneStore.PATH))
	var a := CoreData.load_default(true)
	check.call(a.tuning != cd.tuning and a.tuning.parry_window == 0.18, "놀이용 표는 복사본(기본값 그대로)")
	a.tuning.parry_window = 0.3
	a.foes[1].def_p = 0.2
	CoreTuneStore.save(a)
	var b := CoreData.load_default(true)
	check.call(is_equal_approx(b.tuning.parry_window, 0.3) and is_equal_approx(b.foes[1].def_p, 0.2), "저장한 덮어쓰기가 다음에 적용된다")
	check.call(CoreData.load_default(false).tuning.parry_window == 0.18, "리소스 자체는 안 바뀐다")
	CoreTuneStore.reset(b)
	check.call(b.tuning.parry_window == 0.18 and b.foes[1].def_p == 0.95 and not FileAccess.file_exists(CoreTuneStore.PATH), "되돌리기는 리소스 값으로")
	check.call(CoreData.load_default(true).tuning.parry_window == 0.18, "되돌린 뒤 다음 실행도 기본값")
