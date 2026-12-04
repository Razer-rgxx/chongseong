extends RefCounted
## 핵심에 모으기 테스트(docs/focus.md): 언덕을 이겼는가(Meta.hill_cleared), 낯선 사람 잠금, 길라잡이 숨김, Meta.unlock_all.
## run_all.gd가 부른다: run(데이터, check).

var d: GameData
var check: Callable


static func run(game: GameData, chk: Callable) -> void:
	var t: Object = (load("res://tests/focus_tests.gd") as GDScript).new()
	t.set("d", game)
	t.set("check", chk)
	t.call("_all")


func _all() -> void:
	Meta.unlock_all = false
	_cleared()
	_stranger()
	_guide()
	Meta.unlock_all = false


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _cleared() -> void:
	var m := Meta.new()
	check.call(not m.hill_cleared(), "핵심: 새 저장은 언덕을 이긴 적이 없다")
	var r := Rules.new(d, 3, m)
	r.zone = r.zone_count() - 2
	var got: Dictionary = m.record_run(r, d.meta)
	check.call(not m.hill_cleared() and not got.has("first_win"), "핵심: 진 판은 이긴 것으로 안 센다")
	var r2 := Rules.new(d, 4, m)
	r2.zone = r2.zone_count() - 1
	r2.won = true
	got = m.record_run(r2, d.meta)
	check.call(m.hill_cleared() and m.hill_won and bool(got.get("first_win", false)), "핵심: 이긴 판이면 hill_won이 켜지고 처음 이김을 알린다")
	check.call(not bool(m.record_run(r2, d.meta).get("first_win", true)), "핵심: 두 번째 이김은 처음이 아니다")
	var path: String = "user://test_focus_save.json"
	m.save(path)
	var m2 := Meta.load_or_new(path)
	check.call(m2.hill_won and m2.hill_cleared(), "핵심: hill_won은 저장하고 읽어도 그대로")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var old := Meta.new()
	old.from_dict({"best": 11, "runs": 9})
	check.call(old.hill_cleared() and old.best == Meta.hill_zones() + 1, "핵심: 옛 10구역 저장은 최고 기록이 정상(10)을 넘었으면 이긴 것으로 본다")
	var old2 := Meta.new()
	old2.from_dict({"best": 10, "runs": 9})
	check.call(not old2.hill_cleared() and old2.best == Meta.hill_zones(), "핵심: 옛 저장에서 정상 구역까지 갔어도 못 이겼으면 아니다(기록은 새 정상 구역)")
	var old3 := Meta.new()
	old3.from_dict({"best": 7, "runs": 9})
	check.call(not old3.hill_cleared() and old3.best == 5, "핵심: 옛 저장 7구역은 6구역 판의 5구역으로 줄인다 (%d)" % old3.best)
	var new1 := Meta.new()
	new1.from_dict({"best": Meta.hill_zones() + 1, "hill_zones": Meta.hill_zones(), "runs": 9})
	check.call(new1.hill_cleared(), "핵심: 새 저장은 정상을 넘었으면 이긴 것")
	check.call(Meta.hill_zones() == d.run.zone_names.size(), "핵심: 구역 수는 RunData의 구역 이름 수")


func _stranger() -> void:
	var far := Vector2(2, 2)
	var m := Meta.new()
	check.call(not m.stranger_open(), "핵심: 언덕을 이기기 전에는 낯선 사람이 잠겨 있다")
	var shown: int = 0
	for i in 60:
		if not Stranger.roll(_rng(i), 0, false, -1, &"clear", far, false, m.stranger_open()).is_empty():
			shown += 1
	check.call(shown == 0, "핵심: 잠긴 동안 낯선 사람은 한 번도 안 선다")
	var a := _rng(5)
	Stranger.roll(a, 0, false, -1, &"clear", far, false, false)
	var b := _rng(5)
	b.randf()
	check.call(a.state == b.state, "핵심: 잠겨 있어도 굴림은 난수 한 번(결정성 그대로)")
	check.call(not Stranger.roll(_rng(1), 0, false, -1, &"clear", far, true, false).is_empty(), "핵심: 관리 명령(낯선이)은 잠금을 무시한다")
	var seen := Meta.new()
	seen.stranger_seen = 2
	var done := Meta.new()
	done.stranger_done = true
	check.call(seen.stranger_open() and done.stranger_open() and done.rift_open(), "핵심: 이미 만났거나 마친 저장은 그대로 열려 있다")
	var won := Meta.new()
	won.hill_won = true
	check.call(won.stranger_open(), "핵심: 언덕을 이기면 낯선 사람이 열린다")
	Meta.unlock_all = true
	check.call(m.stranger_open() and Meta.online_open(), "핵심: 잠금 풀기면 낯선 사람과 온라인 것이 모두 열린다")
	Meta.unlock_all = false
	check.call(not m.stranger_open(), "핵심: 잠금 되돌리기면 다시 잠긴다")


func _guide() -> void:
	var i: int = Guide.index_of("stranger")
	var h: int = Guide.index_of("hill_top")
	check.call(h >= 0 and h < i and Guide.reward_text(h) != "", "핵심: 길라잡이에 언덕 정상 단계가 낯선 사람 앞에 있다")
	var m := Meta.new()
	check.call(not Guide.shown(i, m) and Guide.hint_for(i, "field", m) == "", "핵심: 잠긴 동안 낯선 사람 단계는 목록·방향에 없다")
	check.call(Guide.shown(h, m) and Guide.count(h, m) == 0, "핵심: 언덕 정상 단계는 처음부터 보이고 0")
	m.stranger_seen = 1
	check.call(Guide.shown(i, m), "핵심: 이미 만난 저장은 낯선 사람 단계가 보인다")
	var w := Meta.new()
	w.hill_won = true
	check.call(Guide.shown(i, w) and Guide.met(h, w) and Guide.legacy_ok(h, w), "핵심: 이기면 언덕 정상 단계가 끝나고 낯선 사람 단계가 열린다")
	var u := Meta.new()
	Meta.unlock_all = true
	check.call(Guide.shown(i, u), "핵심: 잠금 풀기면 길라잡이에도 낯선 사람이 보인다")
	Meta.unlock_all = false
	var g := Meta.new()
	g.guide_init = true
	var before: int = Guide.shown_count(g)
	Guide.sync(g)
	g.hill_won = true
	var got: Array[int] = Guide.sync(g)
	check.call(got.has(h) and Guide.shown_count(g) == before + 1, "핵심: 이긴 뒤 정리하면 언덕 정상 단계가 끝나고 쪽수에 낯선 사람이 든다")
