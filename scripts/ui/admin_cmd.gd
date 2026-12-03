class_name AdminCmd
extends RefCounted
## 관리자 창의 낱말 명령(docs/account.md): "날씨 비", "재료 쇠 50", "머리 망루". 검 콘솔(SwordConsole)이 해석해 command 신호로 보내고
## 장면이 apply로 돌린다. 규칙에 걸리는 일은 Rules의 함수로만 한다. 돌려주는 글은 알림에 띄운다.

const WEATHER_NAMES: Dictionary = {&"clear": "맑음", &"rain": "비", &"fog": "안개", &"storm": "폭풍", &"ash": "잿바람"}
const MAT_ALIAS: Dictionary = {"나무": &"wood", "돌": &"stone", "쇠": &"iron"}
const HEAD_ALIAS: Dictionary = {
	"망루": "chief_tower", "늑대": "chief_grove", "발치": "chief_foot", "방패": "chief_keep", "늪": "chief_marsh",
	"채석": "chief_quarry", "불탄": "chief_hamlet", "까마귀": "chief_pass", "무덤기사": "boss", "무덤주인": "crypt",
}
const NAMES: PackedStringArray = ["날씨", "재료", "머리", "낯선이", "미래", "시대", "이야기", "닻", "첫닻", "기억", "룬", "균열", "방어", "리그", "시즌", "꾸미기", "터렛", "변경", "잠금"]


## 입력 글이 명령이면 {name, args}, 아니면 빈 사전.
static func parse(text: String) -> Dictionary:
	var w: PackedStringArray = text.strip_edges().split(" ", false)
	if w.is_empty() or not NAMES.has(w[0]):
		return {}
	return {"name": w[0], "args": w.slice(1)}


static func weather_of(word: String) -> StringName:
	for k in WEATHER_NAMES:
		if word == String(k) or word == WEATHER_NAMES[k]:
			return k
	return &""


## 줄 아래에 띄울 설명.
static func describe(cmd: Dictionary) -> String:
	var a: PackedStringArray = cmd.args
	match cmd.name:
		"날씨":
			if a.size() >= 1 and weather_of(a[0]) != &"":
				return "Enter: 날씨를 %s(으)로 (들판에서만)" % WEATHER_NAMES[weather_of(a[0])]
			return "날씨 맑음 · 비 · 안개 · 폭풍 · 잿바람 (들판에서만)"
		"재료":
			if a.size() >= 1 and MAT_ALIAS.has(a[0]):
				return "Enter: %s %+d" % [a[0], int(a[1]) if a.size() > 1 and a[1].is_valid_int() else 50]
			return "재료 나무 · 돌 · 쇠 [수, 기본 50]"
		"낯선이":
			return "낯선이 횟수 (4면 다음이 다섯 번째, 0이면 처음부터, 들판에서만 바로 선다)"
		"미래":
			return "미래 (낯선이 이야기를 마친 것으로 하고 다음 들판 방문부터 틈이 선다. 들판에서 바로 든다)"
		"시대":
			return "시대 현재 · 미래 · 과거 (타임트래블러 없이도 건넌다. 들판과 미래·과거 구역에서)"
		"이야기":
			return "이야기 0~4 (0 처음, 1 조각 하나, 2 조각 셋, 3 금고 엶, 4 장치를 받음)"
		"닻":
			return "닻 0~6 (미래 2막: 0 처음, 1~5 기록을 그만큼 읽음, 6 대수확자를 쓰러뜨림. 1 이상이면 1막도 마친 것으로)"
		"첫닻":
			return "첫닻 0~6 (과거 3막: 0 처음, 1~4 기억의 돌을 그만큼 읽음, 5 아라 선장의 맹세까지(미래 2막도 마친 것으로), 6 흑룡을 쓰러뜨린 뒤 = 선장이 남긴 손, 선장은 떠남. 장면은 5로 맞추고 봉인 제단에서 흑룡을 쓰러뜨려야 본다)"
		"기억":
			return "기억 검번호 벤적수 (예: 기억 1 1000 = 그 검의 벤 적을 1000으로 하고 룬 자리 셋을 연다. 자리마다 가장 많이 쓴 종류의 룬이 주머니에 든다. 이름도 지을 수 있다)"
		"룬":
			return "룬 예리|밤|낮|사냥|바람|불굴|연쇄|정예 1~3 (룬 주머니에 하나 넣는다. 대장간 E의 룬 박기 탭에서 박는다. keen night day hunt wind grit chain elite도 된다)"
		"균열":
			return "균열 열기 · 닫기 · 터짐 (열기: 들판에 균열을 연다 / 닫기: 보상 없이 닫는다 / 터짐: 지금 터뜨린다 = 다음에 마을에 들어서면 방어전. 수리는 마을 건물 E)"
		"리그":
			return "리그 녹쇠|청동|은|금|백금|금강|승천|불멸 1~3 RR(0~100) · 리그 언덕의검 · 리그 처음 (랭크 상태를 바로 정한다. 배치는 마친 것으로 한다)"
		"꾸미기":
			return "꾸미기 전부 · 꾸미기 처음 (전부: 망토·머리·베기 빛 항목을 모두 가진 것으로 / 처음: 가진 것과 입은 것을 처음으로). 마을 거울 창에서 입는다"
		"시즌":
			return "시즌 다음 (시즌 번호를 하나 올린다: 지난 시즌 최고 티어가 칭호로 남고 3단계 내려간다)"
		"변경":
			return "변경 (마을 남쪽 변경 땅으로 바로 간다. 쥔 검은 검집의 검)"
		"잠금":
			return "잠금 풀기  잠금 되돌리기 (풀기: 이 실행 동안 낯선 사람, 변경 땅, 터렛 자리, 온라인 결투의 잠금을 모두 연다, 저장 안 함 / 되돌리기: 다시 잠근다)"
		"터렛":
			return "터렛 전부 · 터렛 끔 (전부: 이 세션 동안 모든 시대의 터렛이 열리고 값 없이 놓인다, 시험용 / 끔: 되돌림). 마을 터렛 자리 E"
		"방어":
			return "방어 승리 · 패배 (터진 균열의 마을 방어전을 바로 끝낸다: 승리는 보상, 패배는 건물이 망가진다)"
		"머리":
			if a.size() >= 1 and HEAD_ALIAS.has(a[0]):
				return "Enter: %s의 머리 하나" % a[0]
			return "머리 " + " · ".join(HEAD_ALIAS.keys())
	return ""


## 명령을 돌린다. rules는 없을 수 있다(마을). 결과 글을 돌려준다.
static func apply(cmd: Dictionary, rules: Rules, meta: Meta) -> String:
	var a: PackedStringArray = cmd.args
	match cmd.name:
		"날씨":
			var k: StringName = weather_of(a[0]) if a.size() >= 1 else &""
			if k == &"":
				return "날씨 이름을 확인하세요."
			if rules == null or not rules.set_weather(k):
				return "날씨는 들판에서만 바꿀 수 있습니다."
			return "관리: 날씨 %s" % WEATHER_NAMES[k]
		"재료":
			if a.is_empty() or not MAT_ALIAS.has(a[0]) or meta == null:
				return "재료 이름을 확인하세요."
			var n: int = int(a[1]) if a.size() > 1 and a[1].is_valid_int() else 50
			meta.add_mat(MAT_ALIAS[a[0]], n)
			meta.save()
			return "관리: %s %+d" % [a[0], n]
		"낯선이":
			if meta == null or a.is_empty() or not a[0].is_valid_int():
				return "낯선이 횟수(0~)를 적으세요."
			meta.stranger_seen = maxi(0, int(a[0]))
			if meta.stranger_seen == 0:
				meta.stranger_done = false
				meta.stranger_drop = -1
			meta.save()
			Stranger.force = rules != null and rules.field and not meta.stranger_done
			return "관리: 낯선이 만난 횟수 %d%s" % [meta.stranger_seen, " (들판이면 바로 선다)" if Stranger.force else ""]
		"미래":
			if meta == null:
				return "저장 자료가 없습니다."
			meta.stranger_done = true
			meta.stranger_drop = -1
			meta.note_found(Stranger.SWORD)
			meta.save()
			if rules != null and rules.field:
				Meta.go_future = true
			return "관리: 녹슨 미래로 간다" if Meta.go_future else "관리: 낯선이 이야기를 마쳤다(사이버 카타나 도감). 들판에 가면 틈이 선다."
		"시대":
			if a.is_empty() or not ["현재", "미래", "과거"].has(a[0]):
				return "시대 현재, 미래, 과거 중 하나를 적으세요."
			if rules == null or not rules.field:
				return "시대는 들판과 미래·과거 구역에서만 건널 수 있습니다."
			if a[0] == "미래":
				if meta != null and not meta.rift_open():
					meta.stranger_done = true
					meta.stranger_drop = -1
					meta.note_found(Stranger.SWORD)
					meta.save()
				if rules.era == Rules.ERA_FUTURE:
					return "이미 미래입니다."
				Meta.go_future = true
				return "관리: 미래로 건넌다"
			if a[0] == "과거":
				if rules.era == Rules.ERA_PAST:
					return "이미 과거입니다."
				Meta.go_past = true
				return "관리: 과거로 건넌다 (최초의 대장간)"
			if rules.era == &"":
				return "이미 현재입니다."
			Meta.go_present = true
			return "관리: 현재로 돌아간다"
		"이야기":
			if meta == null or a.is_empty() or not a[0].is_valid_int():
				return "이야기 0~4를 적으세요."
			meta.set_story(int(a[0]))
			meta.save()
			return "관리: 이야기 %d (조각 %d/3%s%s)" % [meta.story(), meta.story_shards.size(), ", 금고 열림" if meta.vault_open else "", ", 타임트래블러" if meta.time_traveller else ""]
		"기억":
			if meta == null or a.size() < 2 or not a[0].is_valid_int() or not a[1].is_valid_int():
				return "기억 검번호 벤적수를 적으세요."
			var got: Array[String] = meta.set_memory(int(a[0]), int(a[1]))
			meta.save()
			return "관리: 검 %d 벤 적 %d · 룬 자리 %d개%s" % [int(a[0]), int(a[1]), meta.rune_slots(int(a[0])), (" (주머니에 " + ", ".join(got.map(func(k: String) -> String: return Meta.rt().rune_name(k))) + ")") if not got.is_empty() else ""]
		"룬":
			if meta == null or a.size() < 2 or not a[1].is_valid_int():
				return "룬 종류와 단계(1~3)를 적으세요."
			var type: String = ""
			for k in Meta.rt().runes:
				var nm: String = String(Meta.rt().runes[k].name)
				if a[0] == String(k) or a[0] == nm or nm.begins_with(a[0]):
					type = String(k)
			var key: String = "%s:%d" % [type, int(a[1])]
			if type == "" or not meta.rune_add(key):
				return "룬 종류(예리 밤 낮 사냥 바람 불굴 연쇄 정예)와 단계 1~3을 확인하세요."
			meta.save()
			return "관리: %s을(를) 룬 주머니에 넣었다" % Meta.rt().rune_name(key)
		"닻":
			if meta == null or a.is_empty() or not a[0].is_valid_int():
				return "닻 0~6을 적으세요."
			var n: int = clampi(int(a[0]), 0, StoryNeon.LOGS.size() + 1)
			meta.neon_logs.clear()
			for i in mini(n, StoryNeon.LOGS.size()):
				meta.neon_logs.append(i)
			if n >= 1:
				meta.set_story(4)
			meta.harvest_down = n > StoryNeon.LOGS.size()
			meta.save()
			return "관리: 닻 공사 기록 %d/%d%s (다음에 미래 구역에 들면 맞춰 선다)" % [meta.neon_logs.size(), StoryNeon.LOGS.size(), ", 대수확자 쓰러뜨림" if meta.harvest_down else ""]
		"첫닻":
			if meta == null or a.is_empty() or not a[0].is_valid_int():
				return "첫닻 0~6을 적으세요."
			var full: int = StoryPast.MEMORIES.size()
			var m: int = clampi(int(a[0]), 0, full + 2)
			meta.past_memories.clear()
			for i in mini(m, full):
				meta.past_memories.append(i)
			meta.captain_oath = m > full
			meta.anchor_hand = m > full + 1
			meta.captain_gone = meta.anchor_hand
			if meta.captain_oath:
				meta.set_story(4)
				meta.harvest_down = true
			meta.save()
			return "관리: 첫 닻 기억 %d/%d%s%s (다음에 과거에 들면 맞춰 선다)" % [meta.past_memories.size(), full, ", 선장의 맹세" if meta.captain_oath else "", ", 선장이 남긴 손(선장은 떠남)" if meta.anchor_hand else ""]
		"균열":
			if meta == null or a.is_empty() or not ["열기", "닫기", "터짐"].has(a[0]):
				return "균열 열기, 닫기, 터짐 중 하나를 적으세요."
			var gd: GameData = rules.data if rules != null else GameData.load_default()
			var text: String = ""
			match a[0]:
				"열기":
					RiftRaid.admin_force = true
					text = "관리: 균열을 열었다(들판 %d번 자리, %d판 안에 닫아야 한다)" % [meta.rr_spot, meta.rr_left] if RiftRaid.open(meta, gd.meta) else "이미 균열이 열려 있습니다."
				"닫기":
					meta.rr_open = false
					meta.rr_left = 0
					text = "관리: 균열을 닫았다(보상 없음)"
				"터짐":
					RiftRaid.admin_force = true   # 3막 전이어도 방어전이 서게
					RiftRaid.breach(meta)
					text = "관리: 균열이 터졌다. 마을에서 치면 바로, 밖에서 치면 마을에 들어설 때 방어전이 선다(`방어 승리`·`방어 패배`로 바로 끝낼 수 있다)."
			meta.save()
			return text
		"리그", "시즌":
			var lt: String = league_cmd(a, meta) if cmd.name == "리그" else season_cmd(a, meta)
			if meta != null:
				meta.save()
			return lt
		"꾸미기":
			if meta == null or a.is_empty() or not ["전부", "처음"].has(a[0]):
				return "꾸미기 전부, 처음 중 하나를 적으세요."
			if a[0] == "전부":
				var n: int = meta.cos_unlock_all()
				meta.cos_mark_seen()
				meta.save()
				return "관리: 꾸미기 %d개를 더 열었다 (모두 %d개). 마을 거울에서 입는다" % [n, meta.cos_owned.size()]
			meta.cos_owned.clear()
			meta.cos_worn.clear()
			meta.cos_seen.clear()
			meta.cos_secrets.clear()
			meta.cos_look = meta.cos_worn
			meta.cos_sync()
			meta.save()
			return "관리: 꾸미기를 처음으로 돌렸다(조건이 찬 것은 다시 열린다)"
		"변경":
			var tree := Engine.get_main_loop() as SceneTree
			if tree == null:
				return "장면을 바꿀 수 없습니다."
			tree.paused = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			SceneLoader.go(tree, FrontierLayout.SCENE)
			return "관리: 변경 땅으로 간다"
		"잠금":
			if a.is_empty() or not ["풀기", "되돌리기"].has(a[0]):
				return "잠금 풀기, 되돌리기 중 하나를 적으세요."
			Meta.unlock_all = a[0] == "풀기"
			return "관리: 잠금을 모두 풀었다(이 실행 동안)" if Meta.unlock_all else "관리: 잠금을 되돌렸다(언덕을 이기기 전이거나 키가 없으면 다시 잠긴다)"
		"터렛":
			if a.is_empty() or not ["전부", "끔"].has(a[0]):
				return "터렛 전부, 끔 중 하나를 적으세요."
			Meta.turret_free = a[0] == "전부"
			return "관리: 터렛 시험 놓기 켬(모든 시대, 값 없음)" if Meta.turret_free else "관리: 터렛 시험 놓기 끔"
		"방어":
			if meta == null or a.is_empty() or not ["승리", "패배"].has(a[0]):
				return "방어 승리, 패배 중 하나를 적으세요."
			var gd2: GameData = rules.data if rules != null else GameData.load_default()
			if not meta.rr_breach_pending:
				return "방어를 기다리는 터진 균열이 없습니다(`균열 터짐`으로 먼저 터뜨리세요)."
			var t2: String = ""
			if a[0] == "승리":
				var w: Dictionary = RiftRaid.defense_win(meta, gd2)
				t2 = "관리: 방어전 승리(조각 %d개%s)" % [w.shards, ", 룬 " + Meta.rt().rune_name(String(w.rune)) if w.rune != "" else ""]
			else:
				var l: Dictionary = RiftRaid.defense_lose(meta, gd2)
				t2 = "관리: 방어전 패배(망가진 건물 %d채%s). 마을에 가면 소식이 뜬다." % [l.hit.size(), ", 마을이 한 단계 내려앉음" if l.dropped else ""]
			meta.save()
			return t2
		"머리":
			if a.is_empty() or not HEAD_ALIAS.has(a[0]) or meta == null:
				return "머리 이름을 확인하세요."
			var id: String = "%s|%08x" % [HEAD_ALIAS[a[0]], randi()]   # 관리용이라 규칙 난수와 무관하다
			meta.add_head(id)
			meta.save()
			return "관리: %s의 머리를 받았다." % a[0]
	return ""


## 관리 `리그 <티어> <단계> <RR>`: 배치를 마친 것으로 하고 걸음과 RR을 바로 정한다. `리그 언덕의검`, `리그 처음`도 된다.
static func league_cmd(a: PackedStringArray, meta: Meta) -> String:
	if meta == null or a.is_empty():
		return "리그 티어 단계 RR 처럼 적으세요 (예: 리그 불멸 3 40)."
	var ld: LeagueData = League.data()
	var st: Dictionary = League.state(meta)
	if a[0] == "처음":
		meta.league = {}
		meta.league_last = {}
		meta.league_sword = false
		return "관리: 리그 기록을 처음으로 되돌렸다(배치부터)."
	if a[0] == "언덕의검" or a[0] == ld.top_name.replace(" ", ""):
		st.step = League.MAX_STEP
		st.rr = maxi(int(st.rr), 0)
		st.games = maxi(int(st.games), ld.placement_games)
		st.peak = League.MAX_STEP
		meta.league_sword = true
		return "관리: 언덕의 검(불멸 3, 표시만. 온라인 순위표 위쪽 %d명에 들면 저절로 켜진다)." % ld.top_n
	var tier: int = ld.tier_names.find(a[0])
	if tier < 0:
		return "티어는 %s 중 하나입니다." % " · ".join(ld.tier_names)
	var div: int = clampi(int(a[1]) if a.size() > 1 and a[1].is_valid_int() else 1, 1, ld.divisions)
	var rr: int = maxi(0, int(a[2]) if a.size() > 2 and a[2].is_valid_int() else 0)
	st.step = tier * ld.divisions + div - 1
	st.rr = rr if st.step >= League.MAX_STEP else mini(rr, ld.rr_max)
	st.games = maxi(int(st.games), ld.placement_games)
	st.peak = maxi(int(st.peak), int(st.step))
	st.mmr = League.nominal(int(st.step), ld)
	st.shield = true
	meta.league_sword = false
	return "관리: 리그 %s · RR %d (순위표에는 올리지 않는 계정이면 로컬에만)" % [League.step_name(int(st.step), ld), int(st.rr)]


## 관리 `시즌 다음`: 시즌을 하나 올려 칭호와 부드러운 내려앉음을 바로 본다.
static func season_cmd(a: PackedStringArray, meta: Meta) -> String:
	if meta == null or a.is_empty() or a[0] != "다음":
		return "시즌 다음 으로 적으세요."
	League.sync_season(meta, League.season_now(meta))   # 날짜로 바뀐 것을 먼저 맞춘다
	meta.league_offset += 1
	var r: Dictionary = League.sync_season(meta, League.season_now(meta))
	var t: String = "" if int(r.title) < 0 else ", 칭호 「S%d %s」" % [int(League.state(meta).season) - 1, League.step_name(int(r.title))]
	return "관리: 시즌 %d 시작 (%s → %s%s)" % [League.season_now(meta), League.step_name(int(r["from"])), League.step_name(int(r.to)), t]
