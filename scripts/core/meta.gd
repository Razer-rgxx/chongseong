class_name Meta
extends RefCounted
## 판과 판 사이에 남는 것: 조각, 검집, 축복, 도감, 기록. user://에 저장한다.
## 대장간·성소의 강화 확률은 판의 규칙(Rules.rng)과 따로 이 rng를 쓴다. 테스트는 시드를 넣어 돌린다.

const SAVE_PATH: String = "user://hill_save.json"

var shards: int = 0
## 검집에 넣은 검의 SwordData.id. -1이면 비었다.
var sheath_id: int = -1
## 들판·무덤에서 쓰러지면 쥔 검을 그 자리에 떨군다(소울류, 2026-11-20 사용자가 정함). {"id": 검 번호, "x", "y": 들판 칸}, 비면 없음.
## 무덤에서 쓰러지면 들판의 무덤 입구 앞에 떨어진다. 줍기 전에 또 쓰러지면 그 검은 lost로 간다.
var dropped: Dictionary = {}
## 잃은 검(번호 문자열 → 1). 검 걸이·북문·검집에서 빠진다. 언덕에서 다시 뽑으면(note_found) 되찾는다.
var lost: Dictionary = {}
## 검마다 쌓이는 기록(2026-11-20: "내 검"이 되게). 번호 문자열 → {"k": 벤 적, "b": 부러진 횟수, "p": 완벽한 뽑기, "r": 처음 뽑은 판 번호}.
var sword_log: Dictionary = {}
var sheath_lv: int = 0
## 가장 높이 올랐던 단계(각인은 처음 닿을 때만 붙는다).
var sheath_peak: int = 0
var sheath_ins: PackedStringArray = PackedStringArray()
## 축복 키 → 단계
var bless: Dictionary = {}
## 뽑아 본(들판에서 얻은 것도) 검: SwordData.id(문자열) → 횟수
var found: Dictionary = {}
## 가장 높이 오른 구역(1부터). 정상을 넘으면 구역 수 + 1.
var best: int = 0
## 언덕 정상의 언덕지기를 한 번이라도 쓰러뜨렸는가(docs/focus.md, 2026-12-03). 저장, 옛 저장은 best가 구역 수를 넘었으면 참.
var hill_won: bool = false
## 판 하나에서 가장 많이 쓰러뜨린 수, 가장 긴 처치 연쇄(2026-11-24).
var best_kills: int = 0
var best_chain: int = 0
## 판이 끝날 때 조각이 몇이었는지(마을의 조각 숫자가 여기서부터 세어 올라간다, 2026-11-24). 저장 안 함, -1은 없음.
static var shards_from: int = -1
var runs: int = 0
## 검 보관집(2026-11-21): 마을 터에 집을 짓고(storage_house), 그 집에서 검집을 단계로 산다(storage_lv).
## 검집 0 없음, 1 검 칸 3, 2 검 칸 4. 언덕 판은 기본 2칸, 들판·무덤은 기본 1칸.
var storage_house: bool = false
## 마을 키우기 재료(2026-11-21): 나무·돌·쇠 수. 들판에서 줍고 언덕 판이 끝나면 받는다. 건물을 지을 때 쓴다.
const MAT_IDS: Array[StringName] = [&"wood", &"stone", &"iron"]
const MAT_NAMES: Dictionary = {&"wood": "나무", &"stone": "돌", &"iron": "쇠"}
var mats: Dictionary = {&"wood": 0, &"stone": 0, &"iron": 0}
## 이번 판 들판에 생긴 재료 자리(FieldLayout.MATS 번호). 판이 끝날 때 새로 뽑는다.
var mat_spots: Array[int] = []
var mat_spots_ready: bool = false
## 지은 마을 건물(2026-11-21 마을 키우기 2단계): id → true.
var built: Dictionary = {}
## 주민(마을 키우기 3단계): {"name", "look", "job"(맡은 건물 id, 없으면 "")}. 집(BuildingData.housing)만큼 산다.
var residents: Array[Dictionary] = []
## 이번 판 포로가 묶인 무리(FieldLayout.PACKS 키)와 이번 판에 풀어 준 무리.
var captive_packs: Array[String] = []
var captives_freed: Array[String] = []
var captives_ready: bool = false
## 마지막으로 알린 마을 단계(마을 키우기 4단계): 지금 단계가 이보다 높으면 마을에 들어올 때 알린다.
var tier_seen: int = 0
## 언덕을 몇 구역부터 오르는지(1부터, 마을 키우기 5단계). 들판의 언덕길에서 고른다.
var start_zone: int = 1
var storage_lv: int = 0
## 언덕에서 쓰러질 때 쥐고 있던 검과 그 판의 기록(docs/sword_hill.md 2번). 새것이 뒤, 최대 FALLEN_MAX.
## {"id": 검 id, "run": 몇 번째 판, "zone": 쓰러진 구역, "kills": 그 판 처치 수, "ghost": [x, y, 얼굴, 휘두름(0·1·2) …] 마지막 몇 초}
var fallen: Array = []
## 다른 영주들의 쓰러진 검(FallenShare가 GD-Sync에서 받아 둔다, 같은 꼴에 "name"). 저장해서 인터넷이 없어도 쓴다.
var others: Array = []
## 마지막으로 올린 내 쓰러진 검("id:run:kills"). 같은 것을 두 번 올리지 않는다.
var shared_key: String = ""
## 머리(2026-11-23, Heads): 가진 머리 id → 1, 쓴 머리(빈 칸이면 안 씀).
var heads: Dictionary = {}
var head: String = ""
## 이번에 떨어진 머리(화면이 알리고 비운다).
var head_drop: String = ""
const FALLEN_MAX: int = 12
## 의뢰판(15단계): 붙은 의뢰(VillageData.quests의 번호) 3장, 맡은 장(-1 없음).
var quest_board: Array[int] = []
var quest_active: int = -1
## 떠돌이 상인의 좌판(물건 id)과 다음 판에 쓸 산 물건. 같은 물건은 한 판에 하나.
var stock: Array[StringName] = []
var pack: Array[StringName] = []
## 주민이 한 말: 주민 id → 들은 줄 번호들.
var heard: Dictionary = {}
## 수련장에서 마을을 떠나면 내려놓는 검(검 걸이에서 고른 SwordData.id, 저장하지 않는다).
var yard_sword: int = -1
## 들판(16단계): 연 유품 상자와 읽은 비석(id → 1), 비석 보상을 받았는지, 지금 떠 있는 흩어진 조각(후보 번호).
var field_found: Dictionary = {}
var lore_read: Dictionary = {}
var lore_paid: bool = false
var glints: Array[int] = []
var glints_ready: bool = false
## 들판 싸움(17단계): 이미 쓰러뜨린 무리 id(→ 1). 판이 끝날 때(record_run)와 들판에 날이 밝을 때(29단계, field.gd) 비운다.
var packs_cleared: Dictionary = {}
## 들판 시계(29단계, 초): 들판을 떠날 때 저장하고 다시 들어오면 이어 간다. 옛 저장은 0(아침). 들판 밖에서는 흐르지 않는다.
var field_clock: float = 0.0
## 들판 날씨(docs/weather.md): 시계처럼 들판을 떠날 때 저장하고 다시 들어오면 이어 간다. 사건 자리는 Rules.weather_spots 그대로({id, kind, at, done}).
var field_weather: StringName = &"clear"
var weather_spots: Array[Dictionary] = []
## 들판 보스(18단계): 이번 판에 무덤 기사를 쓰러뜨렸는지(판이 끝날 때 record_run이 비운다, 쓰러뜨렸으면 들판에 다시 와도 안 선다)와 처음 보상을 받았는지(저장).
var boss_down: bool = false
var boss_first: bool = false
## 곳마다 우두머리(32단계): 처음 보상을 받은 우두머리 id(→ 1, 저장)와 이번 판에 쓰러뜨린 우두머리 id(→ 1, 저장, 판이 끝날 때 record_run이 비운다.
## 쓰러뜨렸으면 들판에 다시 와도 안 선다). 옛 저장은 빈 값으로 읽힌다.
var chiefs_first: Dictionary = {}
var chiefs_down: Dictionary = {}
## 떠도는 사람(34단계): 영입해 마을에 선 사람 id(FieldLayout.WANDERERS), 지금 들판에 선 사람 id(""이면 없음)와 그 자리(WANDERER_SPOTS 번호). 저장, 옛 저장은 비어 있다.
var recruits: Array[String] = []
var wanderer: String = ""
var wanderer_at: int = -1
## 총 든 낯선 사람(docs/stranger.md): 만난 횟수, 다섯 번째 만남을 마쳤는가, 떨군 물건의 자리(FieldLayout.STRANGER_SPOTS 번호, -1이면 없음). 저장.
var stranger_seen: int = 0
var stranger_done: bool = false
var stranger_drop: int = -1
## 타임트래블러 이야기(docs/stranger.md 4단계). 모은 자료 조각 번호들, 봉인 금고를 열었는가, 금고지기를 쓰러뜨려 장치를 받았는가, 시간 고정을 사 두었는가(다음 언덕 판에서 한 번 쓰고 꺼진다). 저장.
var story_shards: Array[int] = []
var vault_open: bool = false
var time_traveller: bool = false
## 미래 2막 「닻 공사」(2026-11-26, StoryNeon): 읽은 기록 단말 번호, 대수확자를 쓰러뜨렸나.
var neon_logs: Array[int] = []
var harvest_down: bool = false
## 미래 구역의 꽂힌 검(2026-11-26): 지금 선 번호들(뽑으면 빠진다)과 굴린 때의 판 수(runs). 판이 늘면 다시 굴린다.
var future_hilts: Array[int] = []
var future_roll_run: int = -1
## 과거 3막 「첫 닻」(2026-11-26, StoryPast): 읽은 기억의 돌, 짐승을 쓰러뜨렸나(= 닻의 손 축복).
var past_memories: Array[int] = []
var anchor_hand: bool = false
## 시대 균열(2026-11-26, docs/rift_raid.md; 규칙은 RiftRaid): 열려 있나, 열린 자리(FieldLayout.RIFT_RAID_SPOTS 번호), 터지기까지 남은 판, 마지막 균열 뒤 지난 판,
## 고치지 않고 연달아 터진 수, 망가진 건물(id → 1), 도망친 주민(이름 → 돌아오기까지 판), 마을에 들어서면 한 번 알릴 소식, 닫은 횟수, 마을 단계를 깎는 수(0~1).
var rr_open: bool = false
var rr_spot: int = 0
var rr_left: int = 0
var rr_since: int = 0
var rr_streak: int = 0
var rr_ruined: Dictionary = {}
var rr_fled: Dictionary = {}
var rr_news: String = ""
var rr_closed: int = 0
var rr_cut: int = 0
## 터진 균열의 마을 방어전이 아직 안 치러졌다(마을에 들어서면 시작, 이기면 지우고 지면 건물이 망가진다. 2026-11-26 방어전).
var rr_breach_pending: bool = false
## 마을 약탈과 터렛(docs/village_raid.md): 자리(글) → 터렛 id, 적용한 털림 기록, 방패 끝(유닉스 초), 기록, 소식.
var raid_defs: Dictionary = {}
var raid_seen: Array = []
var raid_shield_until: int = 0
var raid_wins: int = 0
var raid_taken: int = 0
var raid_lost: int = 0
var raid_news: String = ""
## 관리 명령 `터렛 전부`: 이 세션 동안 모든 터렛이 열리고 값 없이 놓인다(저장 안 함, 시험용).
static var turret_free: bool = false
## 관리 명령 `잠금 풀기`(docs/focus.md): 참이면 핵심에 모으려고 잠근 것(낯선 사람·변경 땅·터렛 자리·온라인 결투)을 모두 연다. 저장 안 함.
static var unlock_all: bool = false
## 닻의 선장의 맹세(기억 넷 + 미래 2막 뒤 선착장에서 받는다). 없으면 봉인 제단이 안 열린다.
var captain_oath: bool = false
## 닻의 선장의 희생(2026-11-26): 흑룡을 쓰러뜨리면 선장이 봉인의 첫 닻이 되어 떠난다(beast_slain이 한 번 켠다). 마을 사람처럼 막을 수 없다.
var captain_gone: bool = false
## 과거 신화 구역(5단계): 다시 벼린 검 번호(문자열) → 1. 검마다 한 번, 검집에서 꺼낸 검의 내구 +PastLayout.REFORGE_DUR.
var reforged: Dictionary = {}
var time_lock: bool = false
## 들판 지도(38단계): 가 본 곳. FieldLayout.SEEN_SIZE 격자의 비트(한 칸 = 들판 SEEN_CELL칸, j * 너비 + i 번째 비트). 저장은 base64, 옛 저장은 아무것도 안 본 상태.
var field_seen: PackedByteArray = PackedByteArray()
## 지하 무덤(19단계): 이번 판에 쓰러뜨린 방 id(→ 1)와 연 관 id(→ 1). 판이 끝날 때(record_run) 비운다. 옛 저장은 빈 값으로 읽힌다.
var crypt_cleared: Dictionary = {}
var crypt_opened: Dictionary = {}
## 결투 기록(21단계, 저장): 같은 PC에서는 1P를 나로 센다. 비긴 결투는 세지 않는다. 옛 저장은 0으로 읽힌다.
var duel_wins: int = 0
## 길라잡이(2026-11-26, scripts/core/guide.gd): 끝난 단계(id → 1), 장면이 센 일(이름 → 횟수), 옛 저장 정리 여부, 추적 줄 접기.
var guide_done: Dictionary = {}
var guide_ev: Dictionary = {}
var guide_init: bool = false
var guide_step: int = 0
var guide_fold: bool = false
var duel_losses: int = 0
## 결투 리그(docs/duel_league.md, 저장): 상태 사전(League.state), 지난 시즌 최고 걸음(시즌 번호 글 → 걸음)과 칭호, 관리자가 넘긴 시즌 수, 마지막 결과, 순위표에서 언덕의 검인가.
var league: Dictionary = {}
var league_titles: Dictionary = {}
var league_offset: int = 0
var league_last: Dictionary = {}
var league_sword: bool = false
## 영주 꾸미기(2026-11-26, docs/cosmetics.md): 가진 항목 id들, 자리(cape·head·slash) → 입은 항목 id. 비면 기본(표의 자리 첫 항목).
var cos_owned: Array[String] = []
var cos_worn: Dictionary = {}
## 이미 알린 항목 id들(마을에 들어설 때 "새 꾸밀 것"을 한 번만 알리고, 창에서 새 표시를 끈다).
var cos_seen: Array[String] = []
## 찾은 꾸미기 비밀 id들(CosSecrets, 저장). 열쇠가 맞는 꾸미기 항목이 열린다.
var cos_secrets: Array[String] = []
## 검의 기억(2026-11-26, docs/sword_memory.md): 검 번호(글) → 쓰임 센 것 {big, night, day, boss, dash, hurt, chain, elite}.
## 벤 적 수는 sword_log의 k(모든 곳 공통). 박은 룬·이름은 검 번호로 따로 둔다.
var sword_memory: Dictionary = {}
## 검 번호 → 박은 룬 키 목록("종류:단계", 자리 수까지).
var sword_runes: Dictionary = {}
var sword_names: Dictionary = {}
## 룬 주머니(2026-11-26 룬 박기): "종류:단계" → 개수. 박은 룬은 주머니에 없다.
var rune_bag: Dictionary = {}
## 검 번호 → 지금까지 열린 자리에 대해 공짜 룬을 받은 수(자리가 열릴 때 한 번씩만 받는다).
var slot_given: Dictionary = {}
## 룬을 박은 적이 있나(길라잡이). 옛 저장에서 보석을 바꿔 준 경우도 1.
var rune_placed: int = 0
## 방금 열린 자리 알림(장면이 take_rune_news로 꺼내 띄운다)과 방금 얻은 룬 키. gem_refund는 옛 보석을 조각으로 바꿔 준 합(저장하지 않는 알림).
var rune_news: Array[String] = []
var last_rune: String = ""
var gem_refund: int = 0
## 화면이 어디서나 읽는 거울: 마지막으로 읽거나 바꾼 Meta의 이름·룬(SwordModel.for_sword, Sword.label이 읽는다).
static var shown_names: Dictionary = {}
static var carvings: Dictionary = {}
## 화면이 어디서나 읽는 입은 꾸미기(LordView가 처음 서면 입는다): 마지막으로 읽거나 바꾼 Meta의 cos_worn.
static var cos_look: Dictionary = {}
static var _rt: RuneTable = null
## 마을 북문에서 고른 검(SwordData.id, 0은 맨손, -1은 안 골랐다)과 들판에서 쓰러져 북문 앞에서 깰 때의 표시.
## 장면을 넘어 이어지는 값이라 static이고 저장하지 않는다.
static var carry_sword: int = -1
## 검 보관집이 있으면 북문에서 고른 나머지 검들(칸 1부터, SwordData.id). carry_sword가 칸 0.
static var carry_more: Array[int] = []
## 결투(21단계)에서 1P와 2P가 든 검(SwordData.id, 0은 맨손). 마을 결투 말뚝에서 고르고 장면을 넘어 이어지는 값이라 static, 저장하지 않는다.
static var duel_picks: Array[int] = [0, 0]
static var wake_at_gate: bool = false
## 쓰러져서 마을·들판에서 깰 때 한 번 띄울 말(떨군 검·잃은 검). 띄우면 비운다.
static var wake_note: String = ""
## 지하 무덤에서 나왔거나 쓰러졌다: 들판의 무덤 입구 앞에서 깬다(장면을 넘어 이어지는 값이라 static, 저장하지 않는다).
static var wake_at_crypt: bool = false
## 녹슨 미래 구역에서 돌아왔다(나왔거나 쓰러졌다): 들판의 갈라진 틈 앞에서 깬다.
static var wake_at_rift: bool = false
## 변경 땅(약탈 4단계)에서 돌아왔다(나왔거나 쓰러졌다): 마을 남쪽 길 끝에서 깬다.
static var wake_at_south: bool = false
## 관리 명령 미래: 들판이 읽고 끄며 바로 녹슨 미래 구역으로 간다.
static var go_future: bool = false
## 관리 명령 `시대 과거`·시대 창에서 과거를 골랐다: 들판이 이어받아 과거로 건넌다.
static var go_past: bool = false
## 관리 명령 `시대 현재`: 미래 구역이면 틈으로 나간다(2026-11-25).
static var go_present: bool = false
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()
	field_seen = Meta.empty_seen()


static func load_or_new(path: String = SAVE_PATH) -> Meta:
	var m := Meta.new()
	if not FileAccess.file_exists(path):
		return m
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		m.from_dict(d)
	return m


## 기록을 모두 지운다(설정 창의 "기록 모두 지우기", 2026-11-23). 저장 파일을 지우고 장면 사이에 넘기던 값도 비운다.
## 설정(user://settings.cfg: 소리·감도·키)은 그대로 둔다. 다음에 읽으면 처음 시작한 기록(Meta.new)이다.
static func wipe(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	carry_sword = -1
	carry_more = []
	cos_look = {}
	duel_picks = [0, 0]
	wake_at_gate = false
	wake_note = ""
	wake_at_crypt = false
	wake_at_rift = false
	wake_at_south = false
	shards_from = -1


func save(path: String = SAVE_PATH) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict(), "\t"))


func to_dict() -> Dictionary:
	return {"shards": shards, "sheath_id": sheath_id, "sheath_lv": sheath_lv, "sheath_peak": sheath_peak, "sheath_ins": Array(sheath_ins), "bless": bless, "found": found, "best": best, "hill_zones": Meta.hill_zones(), "hill_won": hill_won, "best_kills": best_kills, "best_chain": best_chain, "runs": runs, "mats": {"wood": mat(&"wood"), "stone": mat(&"stone"), "iron": mat(&"iron")}, "mat_spots": Array(mat_spots), "mat_spots_ready": mat_spots_ready, "built": built.keys().map(func(k): return String(k)), "residents": residents.map(func(r): return {"name": r.name, "look": String(r.look), "job": String(r.job)}), "captive_packs": captive_packs, "captives_freed": captives_freed, "captives_ready": captives_ready, "tier_seen": tier_seen, "start_zone": start_zone, "storage_house": storage_house, "storage_lv": storage_lv, "quest_board": quest_board, "quest_active": quest_active, "stock": Array(stock), "pack": Array(pack), "heard": heard, "field_found": field_found, "lore_read": lore_read, "lore_paid": lore_paid, "glints": glints, "glints_ready": glints_ready, "packs_cleared": packs_cleared, "field_clock": field_clock, "field_weather": String(field_weather), "weather_spots": weather_spots.map(func(sp): return [sp.id, String(sp.kind), sp.at.x, sp.at.y, sp.done]), "boss_down": boss_down, "boss_first": boss_first, "chiefs_first": chiefs_first, "chiefs_down": chiefs_down, "recruits": recruits, "wanderer": wanderer, "wanderer_at": wanderer_at, "crypt_cleared": crypt_cleared, "crypt_opened": crypt_opened, "duel_wins": duel_wins, "duel_losses": duel_losses, "league": league, "league_titles": league_titles, "league_offset": league_offset, "league_last": league_last, "league_sword": league_sword, "dropped": dropped, "lost": lost, "sword_log": sword_log, "fallen": fallen, "others": others, "shared_key": shared_key, "field_seen": Marshalls.raw_to_base64(field_seen), "heads": heads.keys(), "head": head, "stranger_seen": stranger_seen, "stranger_done": stranger_done, "stranger_drop": stranger_drop, "story_shards": Array(story_shards), "vault_open": vault_open, "time_traveller": time_traveller, "neon_logs": Array(neon_logs), "harvest_down": harvest_down, "future_hilts": Array(future_hilts), "future_roll_run": future_roll_run, "past_memories": Array(past_memories), "anchor_hand": anchor_hand, "captain_oath": captain_oath, "captain_gone": captain_gone, "time_lock": time_lock, "reforged": reforged, "guide_done": guide_done, "guide_ev": guide_ev, "guide_step": guide_step, "guide_fold": guide_fold, "sword_memory": sword_memory, "sword_runes": sword_runes, "sword_names": sword_names, "rune_bag": rune_bag, "slot_given": slot_given, "rune_placed": rune_placed, "rr_open": rr_open, "rr_spot": rr_spot, "rr_left": rr_left, "rr_since": rr_since, "rr_streak": rr_streak, "rr_ruined": rr_ruined.keys().map(func(k): return String(k)), "rr_fled": rr_fled, "rr_news": rr_news, "rr_closed": rr_closed, "rr_cut": rr_cut, "rr_breach_pending": rr_breach_pending, "cos_owned": cos_owned, "cos_worn": cos_worn, "cos_seen": cos_seen, "cos_secrets": cos_secrets, "raid_defs": raid_defs, "raid_seen": raid_seen, "raid_shield_until": raid_shield_until, "raid_wins": raid_wins, "raid_taken": raid_taken, "raid_lost": raid_lost, "raid_news": raid_news}


func from_dict(d: Dictionary) -> void:
	shards = int(d.get("shards", 0))
	sheath_id = int(d.get("sheath_id", -1))
	var dr: Variant = d.get("dropped", {})
	dropped = {}
	if dr is Dictionary and (dr as Dictionary).has("id"):
		dropped = {"id": int(dr["id"]), "x": float(dr.get("x", 0.0)), "y": float(dr.get("y", 0.0))}
	sword_log = {}
	var sl: Variant = d.get("sword_log", {})
	if sl is Dictionary:
		for k in sl:
			var e: Variant = sl[k]
			if e is Dictionary:
				sword_log[str(k)] = {"k": int(e.get("k", 0)), "b": int(e.get("b", 0)), "p": int(e.get("p", 0)), "r": int(e.get("r", 0))}
	fallen = []
	var fa: Variant = d.get("fallen", [])
	if fa is Array:
		for e in fa:
			if e is Dictionary and int(e.get("id", 0)) > 0:
				var g: Array = []
				for v in e.get("ghost", []):
					g.append(float(v))
				fallen.append({"id": int(e["id"]), "run": int(e.get("run", 0)), "zone": int(e.get("zone", 0)), "kills": int(e.get("kills", 0)), "ghost": g})
	others = []
	var ot: Variant = d.get("others", [])
	if ot is Array:
		for e in ot:
			if e is Dictionary and int(e.get("id", 0)) > 0:
				var og: Array = []
				for v in e.get("ghost", []):
					og.append(float(v))
				others.append({"id": int(e["id"]), "run": 0, "zone": int(e.get("zone", 0)), "kills": int(e.get("kills", 0)), "ghost": og, "name": str(e.get("name", ""))})
	shared_key = str(d.get("shared_key", ""))
	heads = {}
	for k in d.get("heads", []):
		heads[str(k)] = 1
	head = str(d.get("head", ""))
	if not heads.has(head):
		head = ""
	lost = {}
	var lo: Variant = d.get("lost", {})
	if lo is Dictionary:
		for k in lo:
			lost[str(k)] = 1
	sheath_lv = int(d.get("sheath_lv", 0))
	sheath_peak = int(d.get("sheath_peak", 0))
	sheath_ins = PackedStringArray(d.get("sheath_ins", []))
	bless = {}
	var b: Dictionary = d.get("bless", {})
	for k in b:
		bless[k] = int(b[k])
	found = {}
	var f: Dictionary = d.get("found", {})
	for k in f:
		found[str(k)] = int(f[k])
	best = int(d.get("best", 0))
	# 구역 수가 바뀐 저장(2026-12-03 10구역 → 6구역): 옛 구역 수로 이김을 보고, 최고 기록을 새 구역 수로 줄인다
	var old_zones: int = int(d.get("hill_zones", 10))
	var now_zones: int = Meta.hill_zones()
	hill_won = bool(d.get("hill_won", false)) or best > old_zones
	if old_zones != now_zones and old_zones > 0:
		best = now_zones + 1 if best > old_zones else mini(now_zones, ceili(float(best) * now_zones / old_zones))
	hill_won = hill_won or best > now_zones
	best_kills = int(d.get("best_kills", 0))
	best_chain = int(d.get("best_chain", 0))
	runs = int(d.get("runs", 0))
	storage_lv = clampi(int(d.get("storage_lv", 0)), 0, 2)
	storage_house = bool(d.get("storage_house", storage_lv > 0))
	var md: Dictionary = d.get("mats", {})
	for id in MAT_IDS:
		mats[id] = maxi(0, int(md.get(String(id), 0)))
	mat_spots = []
	for i in d.get("mat_spots", []):
		if int(i) >= 0 and int(i) < FieldLayout.MATS.size():
			mat_spots.append(int(i))
	mat_spots_ready = bool(d.get("mat_spots_ready", false))
	built = {}
	for k in d.get("built", []):
		built[StringName(str(k))] = true
	residents = []
	for r in d.get("residents", []):
		if r is Dictionary:
			residents.append({"name": str(r.get("name", "")), "look": StringName(str(r.get("look", "peasant"))), "job": StringName(str(r.get("job", "")))})
	captive_packs = []
	for k in d.get("captive_packs", []):
		if FieldLayout.PACKS.has(str(k)):
			captive_packs.append(str(k))
	captives_freed = []
	for k in d.get("captives_freed", []):
		captives_freed.append(str(k))
	captives_ready = bool(d.get("captives_ready", false))
	tier_seen = int(d.get("tier_seen", 0))
	start_zone = maxi(1, int(d.get("start_zone", 1)))   # 대장간에서 사던 때의 저장은 집이 이미 있는 것으로
	quest_board = []
	for q in d.get("quest_board", []):
		quest_board.append(int(q))
	quest_active = int(d.get("quest_active", -1))
	stock = []
	for g in d.get("stock", []):
		stock.append(StringName(g))
	pack = []
	for g in d.get("pack", []):
		pack.append(StringName(g))
	heard = {}
	var hd: Dictionary = d.get("heard", {})
	for k in hd:
		var arr: Array = []
		for v in hd[k]:
			arr.append(int(v))
		heard[str(k)] = arr
	field_found = {}
	for k in d.get("field_found", {}):
		field_found[str(k)] = 1
	lore_read = {}
	for k in d.get("lore_read", {}):
		lore_read[str(k)] = 1
	lore_paid = bool(d.get("lore_paid", false))
	glints = []
	for g in d.get("glints", []):
		glints.append(int(g))
	glints_ready = bool(d.get("glints_ready", false))
	packs_cleared = {}
	for k in d.get("packs_cleared", {}):
		packs_cleared[str(k)] = 1
	field_clock = clampf(float(d.get("field_clock", 0.0)), 0.0, FieldLayout.FIELD_DAY + FieldLayout.FIELD_NIGHT)
	field_weather = StringName(str(d.get("field_weather", "clear")))
	if not FieldLayout.WEATHERS.has(field_weather):
		field_weather = &"clear"
	weather_spots = []
	for a in d.get("weather_spots", []):
		if a is Array and a.size() == 5 and FieldLayout.WX_POOLS.has(StringName(str(a[1]))):
			weather_spots.append({"id": int(a[0]), "kind": StringName(str(a[1])), "at": Vector2(float(a[2]), float(a[3])), "done": bool(a[4])})
	boss_down = bool(d.get("boss_down", false))
	boss_first = bool(d.get("boss_first", false))
	chiefs_first = {}
	for k in d.get("chiefs_first", {}):
		chiefs_first[str(k)] = 1
	chiefs_down = {}
	for k in d.get("chiefs_down", {}):
		chiefs_down[str(k)] = 1
	recruits = []
	for k in d.get("recruits", []):
		if FieldLayout.WANDERERS.has(str(k)) and not recruits.has(str(k)):
			recruits.append(str(k))
	wanderer = str(d.get("wanderer", ""))
	wanderer_at = int(d.get("wanderer_at", -1))
	if not FieldLayout.WANDERERS.has(wanderer) or recruits.has(wanderer) or wanderer_at < 0 or wanderer_at >= FieldLayout.WANDERER_SPOTS.size():
		wanderer = ""
		wanderer_at = -1
	stranger_seen = maxi(0, int(d.get("stranger_seen", 0)))
	stranger_done = bool(d.get("stranger_done", false))
	stranger_drop = int(d.get("stranger_drop", -1))
	story_shards = []
	for k in d.get("story_shards", []):
		var si: int = int(k)
		if si >= 0 and si < Story.SHARDS.size() and not story_shards.has(si):
			story_shards.append(si)
	vault_open = bool(d.get("vault_open", false)) and story_shards.size() >= Story.SHARDS.size()
	time_traveller = bool(d.get("time_traveller", false))
	neon_logs = []
	for k in d.get("neon_logs", []):
		var li: int = int(k)
		if li >= 0 and li < StoryNeon.LOGS.size() and not neon_logs.has(li):
			neon_logs.append(li)
	harvest_down = bool(d.get("harvest_down", false)) and time_traveller
	future_hilts = []
	for k in d.get("future_hilts", []):
		if CyberSwords.is_cyber(int(k)):
			future_hilts.append(int(k))
	future_roll_run = int(d.get("future_roll_run", -1))
	past_memories = []
	for k in d.get("past_memories", []):
		var pi: int = int(k)
		if pi >= 0 and pi < StoryPast.MEMORIES.size() and not past_memories.has(pi):
			past_memories.append(pi)
	anchor_hand = bool(d.get("anchor_hand", false)) and harvest_down
	captain_oath = (bool(d.get("captain_oath", false)) and harvest_down) or anchor_hand
	captain_gone = bool(d.get("captain_gone", false)) and anchor_hand   # 옛 저장(선장이 남은 채 축복만 있음)은 그대로 둔다
	time_lock = bool(d.get("time_lock", false))
	reforged = {}
	for k in d.get("reforged", {}):
		reforged[str(k)] = 1
	if stranger_drop < 0 or stranger_drop >= FieldLayout.STRANGER_SPOTS.size() or stranger_done:
		stranger_drop = -1
	crypt_cleared = {}
	for k in d.get("crypt_cleared", {}):
		crypt_cleared[str(k)] = 1
	crypt_opened = {}
	for k in d.get("crypt_opened", {}):
		crypt_opened[str(k)] = 1
	RiftRaid.from_dict(self, d)
	guide_init = d.has("guide_done")   # 길라잡이가 없던 옛 저장은 처음 읽을 때 이미 이룬 것을 보상 없이 끝낸다
	guide_done = {}
	for k in d.get("guide_done", {}):
		var gk: String = "rune_socket" if str(k) == "gem_socket" else str(k)   # 보석 박기 → 룬 박기(2026-11-26)
		if Guide.index_of(gk) >= 0:
			guide_done[gk] = 1
	guide_ev = {}
	var gev: Variant = d.get("guide_ev", {})
	if gev is Dictionary:
		for k in gev:
			guide_ev[str(k)] = maxi(0, int(gev[k]))
	guide_step = int(d.get("guide_step", 0))
	guide_fold = bool(d.get("guide_fold", false))
	duel_wins = int(d.get("duel_wins", 0))
	duel_losses = int(d.get("duel_losses", 0))
	league = {}
	var lg: Variant = d.get("league", {})
	if lg is Dictionary:
		league = (lg as Dictionary).duplicate()
	league_titles = {}
	var lt: Variant = d.get("league_titles", {})
	if lt is Dictionary:
		for k in lt:
			league_titles[str(k)] = int(lt[k])
	league_offset = int(d.get("league_offset", 0))
	cos_owned = []
	var co: Variant = d.get("cos_owned", [])
	if co is Array:
		for k in co:
			if k is String and not cos_owned.has(k) and Cosmetics.table().item(StringName(k)) != null:
				cos_owned.append(k)
	cos_worn = Cosmetics.clean(d.get("cos_worn", {}))   # 옛 저장은 빈 사전 = 모두 기본
	raid_defs = {}
	var rdf: Variant = d.get("raid_defs", {})
	if rdf is Dictionary:
		for k in rdf:
			if str(k).is_valid_int() and RaidLayout.slot_ok(int(str(k))):
				raid_defs[str(k)] = str(rdf[k])
	raid_seen = []
	var rsn: Variant = d.get("raid_seen", [])
	if rsn is Array:
		for k in rsn:
			raid_seen.append(str(k))
	raid_shield_until = int(d.get("raid_shield_until", 0))
	raid_wins = int(d.get("raid_wins", 0))
	raid_taken = int(d.get("raid_taken", 0))
	raid_lost = int(d.get("raid_lost", 0))
	raid_news = str(d.get("raid_news", ""))
	cos_secrets = []
	var csc: Variant = d.get("cos_secrets", [])
	if csc is Array:
		for k in csc:
			if k is String and not cos_secrets.has(k) and CosSecrets.known(k):
				cos_secrets.append(k)
	cos_seen = []
	var cs: Variant = d.get("cos_seen", [])
	if cs is Array:
		for k in cs:
			if k is String and not cos_seen.has(k):
				cos_seen.append(k)
	league_last = {}
	var ll: Variant = d.get("league_last", {})
	if ll is Dictionary:
		league_last = (ll as Dictionary).duplicate()
	league_sword = bool(d.get("league_sword", false))
	_load_carve(d)
	field_seen = Meta.empty_seen()
	var fs: Variant = d.get("field_seen", "")
	if fs is String and fs != "":
		var raw: PackedByteArray = Marshalls.base64_to_raw(fs)
		if raw.size() == field_seen.size():   # 격자 크기가 다르면(모르는 모양) 안 본 것으로
			field_seen = raw


## 결투가 끝났다(winner: 0은 1P가 이김, 1은 2P가 이김, 그 밖은 비김). 1P를 나로 센다.
## 길라잡이가 셀 일 하나를 적는다(장면이 부른다. 규칙은 바꾸지 않는다).
func guide_note(ev: String, n: int = 1) -> void:
	guide_ev[ev] = int(guide_ev.get(ev, 0)) + n


func record_duel(winner: int) -> void:
	if winner == 0:
		duel_wins += 1
	elif winner == 1:
		duel_losses += 1


func note_found(id: int) -> void:
	found[str(id)] = int(found.get(str(id), 0)) + 1
	lost.erase(str(id))   # 잃었던 검을 다시 뽑으면 되찾는다


# ---------------------------------------------------------------- 검의 기록 (2026-11-20)

func _log(id: int) -> Dictionary:
	var k: String = str(id)
	if not sword_log.has(k):
		sword_log[k] = {"k": 0, "b": 0, "p": 0, "r": runs + 1}
	return sword_log[k]


## 뽑았다(처음이면 몇 번째 판에 뽑았는지 남는다). perfect: 완벽한 뽑기였다.
func log_pull(id: int, perfect: bool) -> void:
	if id <= 0:
		return
	var e := _log(id)
	if perfect:
		e["p"] = int(e["p"]) + 1


## 이 검으로 적을 쓰러뜨렸다(언덕·들판·무덤).
## 벤 적을 세고, 이번에 새 기억 단계(MEMORY)를 넘었으면 그 단계 번호(1~)를 돌려준다(아니면 0).
func log_kill(id: int) -> int:
	if id <= 0:
		return 0
	var e := _log(id)
	var before: int = memory_tier(id)
	e["k"] = int(e["k"]) + 1
	var after: int = memory_tier(id)
	sync_runes(id)   # 룬 자리가 열렸으면 새긴다
	return after if after > before else 0


# ---------------------------------------------------------------- 검의 기억 (2026-11-20 사용자: "1000~10000마리 잡으면 ○○와의 추억이 담긴 검, ○○의 검의 사념")

## 한 검으로 벤 적 수에 따라 검이 이름을 얻는다. [벤 적, 이름 꼴({n} = 검 이름, {과} 등은 조사), 그 검으로 벨 때 피해 배수].
## 피해 배수는 그 검을 쥐고 나갈 때(판·들판·무덤 시작) Rules.memory로 넘어간다(판 도중에 넘으면 다음부터).
const MEMORY: Array = [
	[1000, "손에 익은 {n}", 1.02],
	[2500, "{n}{과}의 추억이 담긴 검", 1.04],
	[5000, "{n}의 검의 사념", 1.06],
	[7500, "이름을 부르면 대답하는 {n}", 1.08],
	[10000, "{n}, 영주의 반쪽", 1.10],
]


## 지금 기억 단계(0 = 아직 없음, 1~5).
func memory_tier(id: int) -> int:
	var k: int = kills_of(id)
	var t: int = 0
	for i in MEMORY.size():
		if k >= int(MEMORY[i][0]):
			t = i + 1
	return t


## 기억 단계가 있으면 그 이름, 없으면 검 이름 그대로.
func memory_title(d: SwordData, id: int = -1) -> String:
	if d == null:
		return "?"
	var t: int = memory_tier(id if id > 0 else d.id)
	if t == 0:
		return shown_name(d)
	var n: String = shown_name(d)
	return String(MEMORY[t - 1][1]).replace("{n}", n).replace("{과}", josa(n, "과", "와"))


## 다음 단계까지 남은 적 수(마지막 단계면 0).
func memory_next(id: int) -> int:
	var t: int = memory_tier(id)
	return 0 if t >= MEMORY.size() else int(MEMORY[t][0]) - kills_of(id)


## 검 번호 → 피해 배수(기억이 있는 검만). Rules.memory에 넣는다.
func memory_table() -> Dictionary:
	var out: Dictionary = {}
	for k in sword_log:
		var t: int = memory_tier(int(k))
		if t > 0:
			out[int(k)] = float(MEMORY[t - 1][2])
	return out


## 받침이 있으면 with_final, 없으면 without(예: josa("검", "과", "와") = "과"). 한글이 아니면 without.
static func josa(word: String, with_final: String, without: String) -> String:
	if word.is_empty():
		return without
	var c: int = word.unicode_at(word.length() - 1)
	if c < 0xAC00 or c > 0xD7A3:
		return without
	return with_final if (c - 0xAC00) % 28 != 0 else without


func log_break(id: int) -> void:
	if id > 0:
		var e := _log(id)
		e["b"] = int(e["b"]) + 1


func kills_of(id: int) -> int:
	return int(sword_log.get(str(id), {}).get("k", 0))


## 기록 한 줄("벤 적 120 · 부러짐 3 · 완벽한 뽑기 2 · 7번째 판에 처음 뽑음"). 기록이 없으면 "".
func log_line(id: int) -> String:
	if not sword_log.has(str(id)):
		return ""
	var e: Dictionary = sword_log[str(id)]
	var parts: Array[String] = ["벤 적 %d" % int(e["k"])]
	if int(e["b"]) > 0:
		parts.append("부러짐 %d" % int(e["b"]))
	if int(e["p"]) > 0:
		parts.append("완벽한 뽑기 %d" % int(e["p"]))
	if int(e["r"]) > 0:
		parts.append("%d번째 판에 처음 뽑음" % int(e["r"]))
	return " · ".join(parts)


# ---------------------------------------------------------------- 검의 기억: 룬 박기·이름 (2026-11-26, docs/sword_memory.md)

const USE_KINDS: PackedStringArray = ["big", "night", "day", "boss", "dash", "hurt", "chain", "elite"]


## 수치 표(data/runes.tres). 처음 한 번만 읽는다.
static func rt() -> RuneTable:
	if _rt == null:
		_rt = load("res://data/runes.tres") as RuneTable if ResourceLoader.exists("res://data/runes.tres") else RuneTable.new()
	return _rt


func _load_carve(d: Dictionary) -> void:
	sword_memory = {}
	sword_runes = {}
	sword_names = {}
	rune_bag = {}
	slot_given = {}
	gem_refund = 0
	rune_placed = maxi(0, int(d.get("rune_placed", 0)))
	var T: RuneTable = rt()
	var sm: Variant = d.get("sword_memory", {})
	if sm is Dictionary:
		for k in sm:
			if sm[k] is Dictionary:
				var e: Dictionary = {}
				for u in USE_KINDS:
					e[u] = maxi(0, int((sm[k] as Dictionary).get(u, 0)))
				sword_memory[str(k)] = e
	var cap: int = T.slot_kills.size()
	var sr: Variant = d.get("sword_runes", {})
	if sr is Dictionary:
		for k in sr:
			if sr[k] is Array:
				var list: Array = []
				for x in sr[k]:
					var key: String = T.norm(str(x))   # 옛 저장의 자동 룬("keen")은 1단계로 박힌 채 남는다
					if T.valid_rune(key):
						list.append(key)
				sword_runes[str(k)] = list.slice(0, cap)
	var sn: Variant = d.get("sword_names", {})
	if sn is Dictionary:
		for k in sn:
			var nm: String = clean_name(str(sn[k]))
			if nm != "":
				sword_names[str(k)] = nm
	var rb: Variant = d.get("rune_bag", {})
	if rb is Dictionary:
		for k in rb:
			var key: String = T.norm(str(k))
			if T.valid_rune(key) and int(rb[k]) > 0:
				rune_bag[key] = int(rune_bag.get(key, 0)) + int(rb[k])
	var sg: Variant = d.get("slot_given", {})
	if sg is Dictionary:
		for k in sg:
			slot_given[str(k)] = clampi(int(sg[k]), 0, cap)
	for k in sword_runes:   # 이미 새겨진 옛 룬은 받은 것으로 센다(공짜 룬을 또 주지 않는다)
		slot_given[k] = clampi(maxi(int(slot_given.get(k, 0)), (sword_runes[k] as Array).size()), 0, cap)
	_convert_gems(d)
	cos_sync()   # 조건이 찬 꾸미기를 가진 것으로(옛 저장도 한 번에)
	_mirror()


## 옛 저장의 보석(주머니 gem_bag, 박은 것 sword_gems)은 사라졌다: 사던 값(buy_cost)대로 조각으로 바꿔 준다(룬 박기 결정: 조각).
## 보석 키는 "종류:단계"라 단계만 본다(옛 보석 6종의 값이 같았다). 한 번 읽으면 저장에서 빠지므로 두 번 바뀌지 않는다.
func _convert_gems(d: Dictionary) -> void:
	var T: RuneTable = rt()
	var keys: Array = []
	var gb: Variant = d.get("gem_bag", {})
	if gb is Dictionary:
		for k in gb:
			for i in maxi(0, int(gb[k])):
				keys.append(str(k))
	var sg: Variant = d.get("sword_gems", {})
	if sg is Dictionary:
		for k in sg:
			if sg[k] is Array:
				keys.append_array(sg[k])
	var sum: int = 0
	for k in keys:
		var p: PackedStringArray = str(k).split(":")
		if p.size() == 2 and p[1].is_valid_int() and int(p[1]) >= 1 and int(p[1]) <= T.buy_cost.size():
			sum += int(T.buy_cost[int(p[1]) - 1])
	if sum > 0:
		shards += sum
		gem_refund = sum
		rune_placed = maxi(rune_placed, 1)


## 화면용 거울을 이 Meta의 것으로 맞춘다.
func _mirror() -> void:
	shown_names = sword_names
	cos_look = cos_worn
	var c: Dictionary = {}
	for k in sword_runes:
		c[k] = {"runes": sword_runes[k]}
	carvings = c


## 화면에 쓸 검 이름: 지은 이름이 있으면 그것, 없으면 원래 이름.
static func shown_name(d: SwordData) -> String:
	if d == null:
		return "?"
	return String(shown_names.get(str(d.id), d.display_name))


## 이름에 쓸 수 있는 글자만 남긴다(한글 음절, 영문, 숫자, 공백). 던파 글꼴이 이 글자를 다 가졌다(상자로 안 보인다). 앞뒤 공백을 자르고 name_max자까지.
static func clean_name(raw: String) -> String:
	var out: String = ""
	for i in raw.length():
		var c: int = raw.unicode_at(i)
		if (c >= 0xAC00 and c <= 0xD7A3) or (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 32:
			out += raw[i]
	return out.strip_edges().left(rt().name_max)


func use_note(id: int, kind: String, n: int = 1) -> void:
	if id <= 0 or not USE_KINDS.has(kind):
		return
	var k: String = str(id)
	if not sword_memory.has(k):
		var e: Dictionary = {}
		for u in USE_KINDS:
			e[u] = 0
		sword_memory[k] = e
	sword_memory[k][kind] = int(sword_memory[k][kind]) + n


func use_of(id: int, kind: String) -> int:
	return int(sword_memory.get(str(id), {}).get(kind, 0))


## ---- 영주 꾸미기(docs/cosmetics.md). 모양만 바꾼다. 능력치와 규칙에는 닿지 않는다.

## 이 항목을 가졌나(처음부터 주는 것은 늘 가진 것).
func cos_has(id: StringName) -> bool:
	var it: CosmeticItem = Cosmetics.table().item(id)
	return it != null and (it.unlock == &"free" or cos_owned.has(String(id)))


## 가진 것으로 넣는다. 새로 넣었으면 true(표에 없거나 이미 있으면 false).
func cos_unlock(id: StringName) -> bool:
	if Cosmetics.table().item(id) == null or cos_owned.has(String(id)):
		return false
	cos_owned.append(String(id))
	return true


## 꾸미기 비밀을 찾았다고 적는다. 새로 열린 항목 id들을 돌려준다(이미 찾았거나 모르는 비밀이면 빈 배열). 저장은 부른 쪽이 한다.
func cos_discover(id: String) -> Array[String]:
	if not CosSecrets.known(id) or cos_secrets.has(id):
		return []
	cos_secrets.append(id)
	return cos_sync()


## 조각으로 산다. 값(need)이 모자라거나 조각으로 사는 것이 아니거나 이미 있으면 false.
func cos_buy(id: StringName) -> bool:
	var it: CosmeticItem = Cosmetics.table().item(id)
	if it == null or it.unlock != &"shards" or cos_has(id) or shards < it.need:
		return false
	shards -= it.need
	return cos_unlock(id)


## 입은 항목 id(안 골랐으면 그 자리의 기본).
func cos_worn_id(slot: StringName) -> StringName:
	return StringName(cos_worn.get(String(slot), String(Cosmetics.table().default_of(slot))))


## 입는다. 가진 것만. 기본으로 돌아가면 칸을 지운다. 기본이 아닌 것을 입으면 길라잡이에 센다.
func cos_wear(id: StringName) -> bool:
	var it: CosmeticItem = Cosmetics.table().item(id)
	if it == null or not cos_has(id):
		return false
	if id == Cosmetics.table().default_of(it.slot):
		cos_worn.erase(String(it.slot))
	else:
		cos_worn[String(it.slot)] = String(id)
		guide_note("mirror")
	cos_look = cos_worn
	return true


## 조건이 찬 항목을 가진 것으로 넣는다(처음부터 주는 것 포함). 새로 얻은 id들을 돌려준다.
func cos_sync() -> Array[String]:
	var got: Array[String] = []
	for it in Cosmetics.table().items:
		if it.unlock != &"shards" and Cosmetics.met(it, self) and cos_unlock(it.id) and it.unlock != &"free":
			got.append(String(it.id))
	return got


## 가졌지만 아직 알리지 않은 항목(처음부터 주는 것은 빼고).
func cos_fresh() -> Array[String]:
	var out: Array[String] = []
	for id in cos_owned:
		var it: CosmeticItem = Cosmetics.table().item(StringName(id))
		if it != null and it.unlock != &"free" and not cos_seen.has(id):
			out.append(id)
	return out


func cos_mark_seen(id: String = "") -> void:
	for k in cos_fresh():
		if id == "" or k == id:
			cos_seen.append(k)


## 관리 명령 `꾸미기 전부`: 표의 모든 항목을 가진 것으로.
func cos_unlock_all() -> int:
	var n: int = 0
	for it in Cosmetics.table().items:
		if cos_unlock(it.id):
			n += 1
	return n


## 열린 룬 자리 수(그 검으로 벤 적 수로).
func rune_slots(id: int) -> int:
	var k: int = kills_of(id)
	var n: int = 0
	for t in rt().slot_kills:
		if k >= t:
			n += 1
	return n


func runes_of(id: int) -> Array:
	return sword_runes.get(str(id), [])


## 자리가 열릴 때 주는 룬의 종류: 그 검의 쓰임 중 가장 많이 센 것의 룬(같으면 표 순서, 쓰임이 없으면 표 순서). 결정적이다.
func pick_rune(id: int) -> String:
	var best: String = ""
	var best_n: int = -1
	for key in rt().rune_order:
		var n: int = use_of(id, String(rt().runes[key].counter))
		if n > best_n:
			best_n = n
			best = key
	return best


## 새로 열린 자리마다 그 검의 가장 많이 쓴 종류의 1단계 룬 하나를 주머니에 준다(자리당 한 번). 받은 룬 키들을 돌려준다(알림은 rune_news에도 쌓인다).
## 룬은 저절로 새겨지지 않는다: 어디에 박을지는 사용자가 고른다.
func sync_runes(id: int) -> Array[String]:
	var out: Array[String] = []
	if id <= 0:
		return out
	var k: String = str(id)
	var given: int = int(slot_given.get(k, 0))
	while given < rune_slots(id):
		var key: String = pick_rune(id) + ":1"
		rune_add(key)
		given += 1
		out.append(key)
		last_rune = key
		rune_news.append("%d|%s" % [id, key])
	slot_given[k] = given
	return out


func take_rune_news(game: GameData) -> String:
	if rune_news.is_empty():
		return ""
	var p: PackedStringArray = rune_news[0].split("|")
	rune_news.remove_at(0)
	var d: SwordData = game.sword_by_id(int(p[0]))
	var nm: String = shown_name(d) if d else "검"
	return "%s의 룬 자리가 열렸다. %s을(를) 받았다" % [nm, rt().rune_name(p[1])]


## 룬 주머니에 넣는다.
func rune_add(key: String, n: int = 1) -> bool:
	key = rt().norm(key)
	if not rt().valid_rune(key) or n <= 0:
		return false
	rune_bag[key] = int(rune_bag.get(key, 0)) + n
	return true


## 룬을 박는다. 자리가 없거나 주머니에 없으면 거절하고 이유를 돌려준다("ok", "full", "none", "bad", "ruined").
func socket_rune(id: int, key: String) -> String:
	if rr_ruined.has(&"forge"):   # 풀무간이 균열에 망가졌다: 고치기 전에는 못 박는다
		return "ruined"
	key = rt().norm(key)
	if not rt().valid_rune(key):
		return "bad"
	if int(rune_bag.get(key, 0)) <= 0:
		return "none"
	if runes_of(id).size() >= rune_slots(id):
		return "full"
	var k: String = str(id)
	if not sword_runes.has(k):
		sword_runes[k] = []
	sword_runes[k].append(key)
	rune_bag[key] = int(rune_bag[key]) - 1
	if int(rune_bag[key]) <= 0:
		rune_bag.erase(key)
	rune_placed += 1
	_mirror()
	return "ok"


## 박은 룬을 뺀다(조각 값). 룬은 주머니로 돌아온다. "ok", "poor", "bad", "ruined".
func unsocket_rune(id: int, idx: int) -> String:
	if rr_ruined.has(&"forge"):
		return "ruined"
	var list: Array = runes_of(id)
	if idx < 0 or idx >= list.size():
		return "bad"
	var key: String = String(list[idx])
	var fee: int = int(rt().remove_fee[rt().tier_of(key) - 1])
	if shards < fee:
		return "poor"
	shards -= fee
	list.remove_at(idx)
	rune_add(key)
	_mirror()
	return "ok"


## 조각으로 룬을 산다. "ok", "poor", "bad".
func buy_rune(type: String, tier: int) -> String:
	var key: String = "%s:%d" % [type, tier]
	if not rt().valid_rune(key):
		return "bad"
	var cost: int = int(rt().buy_cost[tier - 1])
	if shards < cost:
		return "poor"
	shards -= cost
	rune_add(key)
	return "ok"


## 드롭 굴림(Meta.rng): 보스는 drop_boss, 상자는 drop_cache 확률로 룬 하나가 주머니에 든다. 얻은 키를 돌려준다(없으면 "").
func roll_rune(boss: bool) -> String:
	var T: RuneTable = rt()
	if rng.randf() >= (T.drop_boss if boss else T.drop_cache):
		last_rune = ""
		return ""
	var type: String = String(T.rune_order[rng.randi() % T.rune_order.size()])
	var w: PackedFloat32Array = T.tier_weights_boss if boss else T.tier_weights_cache
	var x: float = rng.randf()
	var tier: int = w.size()
	var acc: float = 0.0
	for i in w.size():
		acc += w[i]
		if x < acc:
			tier = i + 1
			break
	var key: String = "%s:%d" % [type, tier]
	rune_add(key)
	last_rune = key
	return key


## 이름을 지을 수 있는가: 룬 자리가 name_runes개 열렸거나(벤 적 1000) 무한 등급(마지막 등급).
func can_name(d: SwordData, grades: GradeTable) -> bool:
	if d == null:
		return false
	return rune_slots(d.id) >= rt().name_runes or d.grade >= grades.names.size() - 1


## 이름을 짓는다(빈 글이면 이름을 지운다). "ok", "locked", "empty"(쓸 수 있는 글자가 하나도 없음).
func set_sword_name(d: SwordData, raw: String, grades: GradeTable) -> String:
	if not can_name(d, grades):
		return "locked"
	var nm: String = clean_name(raw)
	if raw.strip_edges() != "" and nm == "":
		return "empty"
	if nm == "":
		sword_names.erase(str(d.id))
	else:
		sword_names[str(d.id)] = nm
	_mirror()
	return "ok"


## 그 검의 수치 합(박은 룬): {dmg, night, boss, crit, speed, guard, tough, knock, shard, power}. 없으면 빈 사전.
func carve_stats(id: int) -> Dictionary:
	return _sum(runes_of(id))


## 같은 합을 화면 거울(마지막으로 읽은 Meta)에서. Rules·Sword가 쓴다.
static func carve_of(id: int) -> Dictionary:
	var c: Variant = carvings.get(str(id))
	if c == null:
		return {}
	return _sum(c.runes)


static func _sum(runes: Array) -> Dictionary:
	var out: Dictionary = {}
	var T: RuneTable = rt()
	for key in runes:
		var st: String = T.stat_of_rune(String(key))
		out[st] = float(out.get(st, 0.0)) + T.rune_value(String(key))
	return out


## 관리 명령 `기억 검번호 수`: 그 검으로 벤 적 수를 정하고 룬을 새긴다.
func set_memory(id: int, kills: int) -> Array[String]:
	var e := _log(id)
	e["k"] = maxi(0, kills)
	return sync_runes(id)


# ---------------------------------------------------------------- 떨군 검 (2026-11-20)

## 쓰러졌다: 먼저 떨군 검이 있으면 그것은 잃고(lost), 쥔 검(id > 0)을 at에 떨군다. 잃은 검 번호를 돌려준다(없으면 -1).
## 검집의 검을 잃으면 검집이 비고 fix_sheath가 다음 좋은 검을 넣는다(검집 강화·각인은 검집에 남는다).
func drop_sword(game: GameData, id: int, at: Vector2) -> int:
	var gone: int = -1
	if not dropped.is_empty():
		gone = int(dropped["id"])
		lost[str(gone)] = 1
		dropped = {}
		if sheath_id == gone:
			sheath_id = -1
			fix_sheath(game)
	if id > 0:
		dropped = {"id": id, "x": at.x, "y": at.y}
	return gone


## 떨군 검을 주웠다. 주운 검 번호(없으면 -1).
func pick_dropped() -> int:
	var id: int = dropped_id()
	dropped = {}
	return id


func dropped_id() -> int:
	return int(dropped["id"]) if not dropped.is_empty() else -1


func dropped_at() -> Vector2:
	return Vector2(float(dropped.get("x", 0.0)), float(dropped.get("y", 0.0)))


## 지금 쥐고 나갈 수 있는 검인가(잃지도, 떨구지도 않았다).
func usable(id: int) -> bool:
	return id > 0 and not lost.has(str(id)) and id != dropped_id()


func has_found(id: int) -> bool:
	return found.has(str(id))


func bless_level(key: String) -> int:
	return int(bless.get(key, 0))


## 축복이 판에 주는 값.
func bless_value(md: MetaData, key: String) -> float:
	var i: int = md.bless_keys.find(key)
	return 0.0 if i < 0 else md.bless_step[i] * bless_level(key)


# ---------------------------------------------------------------- 검집

## 검집에 넣을 수 있는 검(찾아 본 전설 이상, 오픈월드 한정 검도), 높은 등급부터.
func sheath_candidates(game: GameData) -> Array[int]:
	var out: Array[int] = []
	for s in game.swords:
		if s.grade >= game.meta.sheath_min_grade and has_found(s.id) and not lost.has(str(s.id)):
			out.append(s.id)
	out.sort_custom(func(a: int, b: int) -> bool:
		var ga: int = game.sword_by_id(a).grade
		var gb: int = game.sword_by_id(b).grade
		return ga > gb or (ga == gb and a < b))
	return out


## 검집에 든 검이 자격을 잃었으면 비우고, 비었으면 가장 좋은 것을 넣는다.
func fix_sheath(game: GameData) -> void:
	var c := sheath_candidates(game)
	if sheath_id >= 0 and not c.has(sheath_id):
		sheath_id = -1
	if sheath_id < 0 and not c.is_empty():
		sheath_id = c[0]


## 망치질 값. 떠돌이 대장장이를 영입했으면(34단계) RECRUIT_FORGE배.
func sheath_cost(md: MetaData) -> int:
	return roundi(md.sheath_cost * (sheath_lv + 1) * (FieldLayout.RECRUIT_FORGE if has_recruit("smith") else 1.0))


func sheath_rate(md: MetaData) -> float:
	return md.sheath_rates[mini(sheath_lv, md.sheath_rates.size() - 1)]


## 망치를 내리친 결과. ok, dropped, ins(새로 붙은 각인, 없으면 "").
func forge_sheath(game: GameData) -> Dictionary:
	var md := game.meta
	var r := {"ok": false, "dropped": false, "ins": "", "paid": false}
	if sheath_lv >= md.sheath_max or shards < sheath_cost(md):
		return r
	shards -= sheath_cost(md)
	r.paid = true
	guide_note("spend")
	var before: int = sheath_lv
	if rng.randf() * 100.0 < sheath_rate(md):
		sheath_lv += 1
		r.ok = true
		if md.sheath_ins_levels.has(sheath_lv) and sheath_lv > sheath_peak:
			var keys: Array = game.inscriptions.keys().filter(func(k: String) -> bool: return not sheath_ins.has(k))
			keys.sort()
			if not keys.is_empty():
				r.ins = keys[rng.randi_range(0, keys.size() - 1)]
				sheath_ins.append(r.ins)
		sheath_peak = maxi(sheath_peak, sheath_lv)
	elif before >= md.sheath_drop_from:
		sheath_lv -= 1
		r.dropped = true
	return r


## 검집에 든 검을 판에 들고 갈 모습으로 만든다. 없으면 null.
func sheath_sword(game: GameData) -> Sword:
	if sheath_id < 0:
		return null
	var d := game.sword_by_id(sheath_id)
	if d == null or d.grade < game.meta.sheath_min_grade or not has_found(sheath_id):
		return null
	var s := Sword.new(d, game)
	s.apply_sheath(sheath_lv, sheath_ins, game)
	if reforged.has(str(sheath_id)) and s.breakable():   # 과거에서 다시 벼린 검(5단계)
		s.max_durability = roundf(s.max_durability * (1.0 + PastLayout.REFORGE_DUR))
		s.durability = s.max_durability
	return s


# ---------------------------------------------------------------- 축복

## 축복 값. 길 잃은 순례자를 영입했으면(34단계) RECRUIT_BLESS배.
func bless_cost(md: MetaData, key: String) -> int:
	return roundi(md.bless_cost * (bless_level(key) + 1) * (FieldLayout.RECRUIT_BLESS if has_recruit("pilgrim") else 1.0))


func bless_rate(md: MetaData, key: String) -> float:
	return md.bless_rates[mini(bless_level(key), md.bless_rates.size() - 1)]


func bless_full(md: MetaData, key: String) -> bool:
	var i: int = md.bless_keys.find(key)
	return i < 0 or bless_level(key) >= md.bless_max[i]


## 축복은 실패해도 내려가지 않는다.
func forge_bless(md: MetaData, key: String) -> Dictionary:
	var r := {"ok": false, "paid": false}
	if bless_full(md, key) or shards < bless_cost(md, key):
		return r
	shards -= bless_cost(md, key)
	r.paid = true
	guide_note("spend")
	if rng.randf() * 100.0 < bless_rate(md, key):
		bless[key] = bless_level(key) + 1
		r.ok = true
	return r


# ---------------------------------------------------------------- 판이 끝나면

## 판에서 얻은 조각을 항목별로 센다.
static func run_shards(rules: Rules, md: MetaData) -> Dictionary:
	var broken: int = 0
	var melted: int = 0
	for g in rules.broken_by_grade.size():
		broken += rules.broken_by_grade[g] * md.broken[g]
		melted += rules.melted_by_grade[g] * md.melt[g]
	var r := {
		"kills": floori(float(rules.kills) / md.kills_per_shard),
		"zone": (rules.zone - rules.start_zone) * md.per_zone + (md.win_bonus if rules.won else 0),   # 넘긴 구역만(깊은 곳부터 오르면 건너뛴 구역은 안 센다)
		"broken": broken,
		"elite": rules.elites_killed * md.elite,
		"melt": melted,
		"goal": rules.goal_shards,
		"path": rules.path_shards,
		"chain": rules.chain_paid,
		"carve": floori(rules.carve_shard),
	}
	r["total"] = r.kills + r.zone + r.broken + r.elite + r.melt + r.goal + r.path + r.chain + r.carve
	return r


func record_run(rules: Rules, md: MetaData) -> Dictionary:
	var r := run_shards(rules, md)
	shards += r.total
	r["mats"] = run_mats(rules, md)
	var made: Dictionary = village_made(rules.data)   # 마을 건물이 모아 둔 것도 같이(끝 화면에 한 줄로 합친다)
	for id in r.mats:
		r.mats[id] = int(r.mats[id]) + int(made[id])
		add_mat(id, int(r.mats[id]))
	# 의뢰: 맡은 것을 이루었으면 조각을 주고, 판이 끝날 때마다 안 맡은 것 하나를 바꾼다
	r["quest_done"] = false
	r["quest_reward"] = 0
	r["quest_text"] = ""
	var V := rules.data.village
	if quest_active >= 0 and quest_active < quest_board.size():
		var q: QuestData = V.quests[quest_board[quest_active]]
		r.quest_text = quest_text(q)
		if quest_count(q, rules.run_stats) >= q.n:
			r.quest_done = true
			r.quest_reward = q.reward
			shards += q.reward
			r.total += q.reward
			quest_board[quest_active] = _pick_quest(V, rules.data, true)
			quest_active = -1
	refresh_board(rules.data)
	refresh_stock(rules.data)
	roll_glints()
	roll_mat_spots()
	roll_captives()
	packs_cleared = {}
	boss_down = false
	chiefs_down = {}
	crypt_cleared = {}
	crypt_opened = {}
	# 새 기록(2026-11-24): 끝 화면이 "새 기록"을 붙인다
	var reached: int = rules.zone_count() + 1 if rules.won else rules.zone + 1
	r["new_best"] = reached > best and runs > 0
	r["new_kills"] = rules.kills > best_kills and best_kills > 0
	r["new_chain"] = rules.chain_best > best_chain and best_chain > 0
	best_kills = maxi(best_kills, rules.kills)
	best_chain = maxi(best_chain, rules.chain_best)
	best = maxi(best, reached)
	if rules.won:
		r["first_win"] = not hill_won
		hill_won = true
	runs += 1
	r["rift"] = RiftRaid.after_run(self, rules.data)   # 시대 균열: 열리거나 터진다(RiftRaid)
	return r


# ---------------------------------------------------------------- 들판 (docs/village.md 16.2)

## 유품 상자를 연다. 처음이면 조각을 받고 그 수를, 이미 열었으면 0을 돌려준다.
func field_open(id: String, amount: int) -> int:
	if field_found.has(id):
		return 0
	field_found[id] = 1
	shards += amount
	roll_rune(false)   # 상자에서 가끔 룬이 나온다(검의 기억)
	return amount


## 들판 싸움(17단계): 적 하나를 쓰러뜨렸다. 받은 조각 수를 돌려준다.
func field_kill() -> int:
	shards += FieldLayout.PACK_KILL_SHARDS
	return FieldLayout.PACK_KILL_SHARDS


## 무리를 다 쓰러뜨렸다. 처음이면 조각(PACK_CLEAR_MIN~MAX, Meta.rng, 늙은 사냥꾼을 영입했으면 RECRUIT_HUNT배)을 받고 그 수를, 이미 쓰러뜨린 무리면 0을 돌려준다.
func field_clear(id: String) -> int:
	if packs_cleared.has(id):
		return 0
	packs_cleared[id] = 1
	var n: int = rng.randi_range(FieldLayout.PACK_CLEAR_MIN, FieldLayout.PACK_CLEAR_MAX)
	if has_recruit("hunter"):   # 34단계: 늙은 사냥꾼이 거둔다
		n = roundi(n * FieldLayout.RECRUIT_HUNT)
	shards += n
	return n


## 들판 보스(18단계): 무덤 기사를 쓰러뜨렸다. 처음이면 조각 BOSS_FIRST_SHARDS, 다음부터 BOSS_SHARDS를 받고, 운 부적이 pack에 든다(이미 있으면 그대로).
## {shards, first, charm}을 돌려준다(charm은 새로 들었는지).
func boss_defeat() -> Dictionary:
	var first: bool = not boss_first
	var n: int = FieldLayout.BOSS_FIRST_SHARDS if first else FieldLayout.BOSS_SHARDS
	shards += n
	boss_first = true
	boss_down = true
	_drop_head("boss")
	var charm: bool = not pack.has(FieldLayout.BOSS_CHARM)
	if charm:
		pack.append(FieldLayout.BOSS_CHARM)
	return {"shards": n, "first": first, "charm": charm, "rune": roll_rune(true)}


## 곳마다 우두머리(32단계)를 쓰러뜨렸다. 처음이면 조각 CHIEF_FIRST_SHARDS와 그 곳의 오픈월드 한정 검(도감에 든다),
## 다음부터 CHIEF_SHARDS. {shards, first, sword(새로 얻은 검 id, 없으면 0)}을 돌려준다. 모르는 id면 shards 0.
func chief_defeat(id: String) -> Dictionary:
	var r := {"shards": 0, "first": false, "sword": 0}
	if not FieldLayout.CHIEFS.has(id):
		return r
	r.first = not chiefs_first.has(id)
	r.shards = FieldLayout.CHIEF_FIRST_SHARDS if r.first else FieldLayout.CHIEF_SHARDS
	shards += r.shards
	chiefs_first[id] = 1
	chiefs_down[id] = 1
	_drop_head(id)
	if r.first:
		r.sword = int(FieldLayout.CHIEFS[id].sword)
		note_found(r.sword)
	r["rune"] = roll_rune(true)
	return r


# ---------------------------------------------------------------- 들판 지도 (38단계)

## 아무것도 안 본 밝힘 격자(비트 SEEN_SIZE.x × SEEN_SIZE.y개, 모두 0).
static func empty_seen() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(ceili(FieldLayout.SEEN_SIZE.x * FieldLayout.SEEN_SIZE.y / 8.0))
	b.fill(0)
	return b


## 밝힘 격자 칸 (i, j)를 봤는가. 격자 밖은 false.
func seen_cell(i: int, j: int) -> bool:
	if i < 0 or j < 0 or i >= FieldLayout.SEEN_SIZE.x or j >= FieldLayout.SEEN_SIZE.y:
		return false
	var k: int = j * FieldLayout.SEEN_SIZE.x + i
	return field_seen[k >> 3] & (1 << (k & 7)) != 0


## 들판 칸 c가 든 밝힘 칸을 봤는가.
func seen_at(c: Vector2) -> bool:
	return seen_cell(floori(c.x / FieldLayout.SEEN_CELL), floori(c.y / FieldLayout.SEEN_CELL))


## 영주가 at(들판 칸)에 있다: 둘레 radius칸 원에 닿는 밝힘 칸을 모두 밝힌다. 새로 밝힌 칸 수를 돌려준다(0이면 바뀐 것 없음).
func see_field(at: Vector2, radius: float = FieldLayout.SEEN_RADIUS) -> int:
	var C: float = float(FieldLayout.SEEN_CELL)
	var i0: int = maxi(0, floori((at.x - radius) / C))
	var i1: int = mini(FieldLayout.SEEN_SIZE.x - 1, floori((at.x + radius) / C))
	var j0: int = maxi(0, floori((at.y - radius) / C))
	var j1: int = mini(FieldLayout.SEEN_SIZE.y - 1, floori((at.y + radius) / C))
	var n: int = 0
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var near := Vector2(clampf(at.x, i * C, (i + 1) * C), clampf(at.y, j * C, (j + 1) * C))   # 칸에서 영주에게 가장 가까운 점
			if near.distance_to(at) > radius:
				continue
			var k: int = j * FieldLayout.SEEN_SIZE.x + i
			var bit: int = 1 << (k & 7)
			if field_seen[k >> 3] & bit == 0:
				field_seen[k >> 3] |= bit
				n += 1
	return n


## 본 밝힘 칸 수(지도 머리에 "가 본 곳 n%").
func seen_count() -> int:
	var n: int = 0
	for k in FieldLayout.SEEN_SIZE.x * FieldLayout.SEEN_SIZE.y:
		if field_seen[k >> 3] & (1 << (k & 7)) != 0:
			n += 1
	return n


# ---------------------------------------------------------------- 떠도는 사람과 영입 (34단계)

func has_recruit(id: String) -> bool:
	return recruits.has(id)


## 떠돌이 약초꾼을 영입했으면 판 시작·들판의 최대 체력에 더하는 값(Rules.bonus_hp).
func recruit_hp() -> float:
	return FieldLayout.RECRUIT_HP if has_recruit("gatherer") else 0.0


## 들판에 설 사람을 새로 정한다(들판 새벽마다): 아직 영입하지 않은 사람 중 하나와 후보 자리 하나(Meta.rng). 다 영입했으면 아무도 없다.
func place_wanderer() -> void:
	var pool: Array[String] = []
	for id in FieldLayout.WANDERERS:
		if not recruits.has(id):
			pool.append(id)
	if pool.is_empty():
		wanderer = ""
		wanderer_at = -1
		return
	wanderer = pool[rng.randi_range(0, pool.size() - 1)]
	wanderer_at = rng.randi_range(0, FieldLayout.WANDERER_SPOTS.size() - 1)


## 들판에 들어올 때: 서 있는 사람이 없으면 세운다.
func ensure_wanderer() -> void:
	if wanderer == "":
		place_wanderer()


## 지금 선 사람의 조건이 몇까지 찼는지 [지금, 필요]. 없으면 [0, 1].
func wanderer_count(game: GameData) -> Array[int]:
	if wanderer == "":
		return [0, 1]
	var W: Dictionary = FieldLayout.WANDERERS[wanderer]
	var need: int = int(W.n)
	var have: int = 0
	match String(W.cond):
		"shards":
			have = shards
		"field_sword":
			for i in game.field_swords:
				have += 1 if has_found(game.swords[i].id) else 0
		"pack":
			have = 1 if wanderer_at >= 0 and packs_cleared.has(String(FieldLayout.WANDERER_SPOTS[wanderer_at].pack)) else 0
		"stones":
			for k in FieldLayout.STONES:
				have += 1 if lore_read.has(k) else 0
		"chiefs":
			have = chiefs_first.size()
	return [have, need]


## 지금 선 사람을 데려갈 수 있는지(조건이 맞음).
func wanderer_ready(game: GameData) -> bool:
	var c: Array[int] = wanderer_count(game)
	return wanderer != "" and c[0] >= c[1]


## 조건의 진행을 띠에 붙일 한 줄(예: "읽은 비석 3 / 5").
func wanderer_progress(game: GameData) -> String:
	if wanderer == "":
		return ""
	var c: Array[int] = wanderer_count(game)
	match String(FieldLayout.WANDERERS[wanderer].cond):
		"shards":
			return "가진 조각 %d / %d" % [c[0], c[1]]
		"field_sword":
			return "들판의 검 %d / %d" % [mini(c[0], c[1]), c[1]]
		"pack":
			var at: Vector2 = FieldLayout.PACKS[String(FieldLayout.WANDERER_SPOTS[wanderer_at].pack)].at
			return "%s의 무리 %d / %d" % [FieldLayout.AREA_NAMES[FieldLayout.area_at(at)], c[0], c[1]]
		"stones":
			return "읽은 비석 %d / %d" % [c[0], c[1]]
		"chiefs":
			return "쓰러뜨린 우두머리 %d / %d" % [mini(c[0], c[1]), c[1]]
	return ""


## 지금 선 사람을 데려간다(조건이 맞을 때만). 약초꾼은 조각을 내고, 기사는 오픈월드 한정 검(RECRUIT_SWORD)을 준다.
## {ok, id, paid(낸 조각), sword(받은 검 id, 없으면 0)}을 돌려준다. 데려가면 들판에는 아무도 없다(다음 새벽에 다른 사람).
func recruit(game: GameData) -> Dictionary:
	var r := {"ok": false, "id": wanderer, "paid": 0, "sword": 0}
	if not wanderer_ready(game):
		return r
	var W: Dictionary = FieldLayout.WANDERERS[wanderer]
	if String(W.cond) == "shards":
		r.paid = int(W.n)
		shards -= r.paid
	if wanderer == "knight":
		r.sword = FieldLayout.RECRUIT_SWORD
		note_found(r.sword)
	recruits.append(wanderer)
	r.ok = true
	wanderer = ""
	wanderer_at = -1
	return r


## 들판에 갈라진 틈이 서는가: 사이버 카타나를 얻어 낯선 사람 이야기를 마친 뒤부터.
func rift_open() -> bool:
	return stranger_done


# ---------------------------------------------------------------- 핵심에 모으기 (docs/focus.md)

static var _zones: int = -1


## 언덕의 구역 수(정상 = 이 구역). data/run.tres의 구역 이름 수.
static func hill_zones() -> int:
	if _zones < 0:
		var rd := load(GameData.DIR + "run.tres") as RunData
		_zones = rd.zone_names.size() if rd != null else 10
	return _zones


## 언덕을 한 번이라도 이겼는가(게임의 첫 목표).
func hill_cleared() -> bool:
	return hill_won or best > Meta.hill_zones()


## 낯선 사람이 들판에 서도 되는가: 언덕을 이긴 뒤. 이미 만났거나 마친 저장은 그대로 연다.
func stranger_open() -> bool:
	return unlock_all or hill_cleared() or stranger_seen > 0 or stranger_done or stranger_drop >= 0 or rift_open()


## 온라인 것(변경 땅 남쪽 길·터렛 자리·약탈·온라인 결투)이 열리는가: 온라인 키가 있을 때.
static func online_open() -> bool:
	return unlock_all or Account.available()


## 녹슨 미래 구역의 단말(E): 다음 언덕 판의 손잡이 조짐을 모두 보여 주는 쪽지(&"note")를 Meta.pack에 넣는다. 이미 들어 있으면 false.
func future_terminal() -> bool:
	if pack.has(FutureLayout.NOTE):
		return false
	pack.append(FutureLayout.NOTE)
	return true


## 미래 구역의 숨겨진 상자(한 번만): 조각 수를 돌려준다. 이미 열었으면 0.
func future_cache() -> int:
	return field_open(FutureLayout.CACHE_ID, FutureLayout.CACHE_SHARDS)


## 낯선 사람을 만났다(횟수를 돌려준다).
func see_stranger() -> int:
	stranger_seen += 1
	return stranger_seen


## 낯선 사람의 물건을 주웠다: 사이버 카타나를 도감에 넣고 이야기를 마친다. 한 번만 참.
func take_stranger_sword() -> bool:
	if stranger_done or stranger_drop < 0:
		return false
	stranger_done = true
	stranger_drop = -1
	note_found(Stranger.SWORD)
	return true


## 타임트래블러 이야기(docs/stranger.md 4단계). 0 처음, 1 조각을 하나 이상 모음, 2 조각 셋(금고를 열 수 있다), 3 금고를 엶, 4 금고지기를 쓰러뜨려 장치를 받음.
func story() -> int:
	if time_traveller:
		return 4
	if vault_open:
		return 3
	if story_shards.size() >= Story.SHARDS.size():
		return 2
	return 1 if not story_shards.is_empty() else 0


## 자료 조각 i를 줍는다(한 번만 참, 저장은 부른 쪽이).
func take_shard(i: int) -> bool:
	if i < 0 or i >= Story.SHARDS.size() or story_shards.has(i):
		return false
	story_shards.append(i)
	return true


## 봉인 금고: 조각 셋이 다 있고 아직 안 열었을 때만 열린다.
func open_vault() -> bool:
	if vault_open or story_shards.size() < Story.SHARDS.size():
		return false
	vault_open = true
	return true


## 금고지기를 쓰러뜨렸다: 금고를 열었을 때만, 타임트래블러를 한 번만 준다.
func guardian_slain() -> bool:
	if not vault_open or time_traveller:
		return false
	time_traveller = true
	return true


## 미래 구역에 설 꽂힌 검 번호들: 마지막으로 굴린 뒤 언덕 판을 하나라도 마쳤으면(runs가 늘었으면) 새로 굴리고, 아니면 남은 것 그대로.
## 대수확자를 쓰러뜨렸으면 더 좋은 운(CyberSwords.FUTURE_LUCK_FREED). 저장은 부른 쪽이.
func future_set(rules: Rules) -> Array[int]:
	if future_roll_run != runs:
		future_hilts = CyberSwords.roll_future(rules, CyberSwords.FUTURE_LUCK_FREED if harvest_down else CyberSwords.FUTURE_LUCK)
		future_roll_run = runs
	return future_hilts.duplicate()


## 미래의 꽂힌 검 하나를 뽑았다: 다음 판까지 다시 안 선다.
func take_future_hilt(id: int) -> void:
	future_hilts.erase(id)


## 과거 3막: 기억의 돌 i를 읽는다(처음이면 참, 저장은 부른 쪽이).
func read_memory(i: int) -> bool:
	if i < 0 or i >= StoryPast.MEMORIES.size() or past_memories.has(i):
		return false
	past_memories.append(i)
	return true


## 닻의 선장이 맹세를 받는다: 기억 넷 + 미래 2막(대수확자)을 마쳤고 아직 안 받았을 때만 참(저장은 부른 쪽이).
func swear_oath() -> bool:
	if captain_oath or past_memories.size() < StoryPast.MEMORIES.size() or not harvest_down:
		return false
	captain_oath = true
	return true


## 용의 산맥 둥지의 보물 더미: 조각 PastLayout.HOARD_SHARDS개를 한 번만.
func dragon_hoard() -> int:
	return field_open(PastLayout.HOARD_ID, PastLayout.HOARD_SHARDS)


## 흑룡을 깨울 수 있는가: 기억 넷 + 미래 2막(대수확자) + 선장의 맹세, 아직 안 쓰러뜨렸다.
func beast_ready() -> bool:
	return past_memories.size() >= StoryPast.MEMORIES.size() and harvest_down and captain_oath and not anchor_hand


## 흑룡을 쓰러뜨렸다: 깨울 수 있었을 때만 한 번, 선장이 남긴 손(anchor_hand)과 조각. 선장은 이때 떠난다(captain_gone).
func beast_slain() -> bool:
	if not beast_ready():
		return false
	anchor_hand = true
	captain_gone = true
	shards += StoryPast.REWARD_SHARDS
	return true


## 미래 2막: 기록 단말 i를 읽는다(처음이면 참, 저장은 부른 쪽이).
func read_log(i: int) -> bool:
	if i < 0 or i >= StoryNeon.LOGS.size() or neon_logs.has(i):
		return false
	neon_logs.append(i)
	return true


## 대수확자를 깨울 수 있는가: 기록을 다 읽고, 1막(타임트래블러)을 마쳤고, 아직 안 쓰러뜨렸다.
func harvester_ready() -> bool:
	return neon_logs.size() >= StoryNeon.LOGS.size() and time_traveller and not harvest_down


## 대수확자를 쓰러뜨렸다: 깨울 수 있었을 때만 한 번, 조각 StoryNeon.REWARD_SHARDS.
func harvester_slain() -> bool:
	if not harvester_ready():
		return false
	harvest_down = true
	shards += StoryNeon.REWARD_SHARDS
	return true


## 과거로 건널 수 있는가: 타임트래블러를 가졌으면 연다(정한 것: 낯선 사람이 첫 대장간을 가리킨다. 따로 물건을 두지 않았다).
func past_open() -> bool:
	return time_traveller


## 과거의 첫 대장간 제단: 조각 PastLayout.REFORGE_COST개로 검집의 검을 다시 벼린다. {why: ok|none|done|poor, id}.
func reforge(game: GameData) -> Dictionary:
	var d := game.sword_by_id(sheath_id) if sheath_id >= 0 else null
	if d == null or not has_found(sheath_id):
		return {"why": "none", "id": -1}
	if reforged.has(str(sheath_id)):
		return {"why": "done", "id": sheath_id}
	if shards < PastLayout.REFORGE_COST:
		return {"why": "poor", "id": sheath_id}
	shards -= PastLayout.REFORGE_COST
	reforged[str(sheath_id)] = 1
	return {"why": "ok", "id": sheath_id}


## 과거의 성스러운 숲 함(한 번만): 조각 수를 돌려준다. 이미 열었으면 0.
func past_cache() -> int:
	return field_open(PastLayout.CACHE_ID, PastLayout.CACHE_SHARDS)


## 시대를 오갈 수 있는가(타임트래블러를 가졌고 싸움 중이 아닐 때). in_combat은 TimeTravel.in_combat(rules).
func can_travel(rules: Rules) -> bool:
	return time_traveller and not TimeTravel.in_combat(rules)


## 미래 전용 "시간 고정" 단말: 조각 TIME_LOCK_COST개로 다음 언덕 판 첫 손잡이의 조짐을 3으로 고정한다. 이미 사 두었거나 조각이 모자라면 false.
func buy_time_lock() -> bool:
	if time_lock or shards < Story.TIME_LOCK_COST:
		return false
	shards -= Story.TIME_LOCK_COST
	time_lock = true
	return true


## 관리 명령 `이야기 n`(0~4): 진행을 n으로 맞춘다.
func set_story(n: int) -> void:
	n = clampi(n, 0, 4)
	story_shards = []
	vault_open = n >= 3
	time_traveller = n >= 4
	if n >= 1:
		stranger_done = true
		stranger_drop = -1
		note_found(Stranger.SWORD)
	for i in (Story.SHARDS.size() if n >= 2 else (1 if n == 1 else 0)):
		story_shards.append(i)


## 지하 무덤(19단계): 방을 쓰러뜨렸다(저장된다. 쓰러져도 남는다).
func crypt_clear(id: String) -> void:
	crypt_cleared[id] = 1
	if id == "boss":
		_drop_head("crypt")


## 돌 관을 연다. 그 방을 쓰러뜨렸고 아직 안 열었을 때만 받는다. 일반 관은 조각 CRYPT_COFFIN_MIN~MAX(Meta.rng),
## 마지막 방의 큰 관은 조각 CRYPT_BIG_SHARDS와 운 부적(Meta.pack, 이미 있으면 겹치지 않는다).
## 31단계: 큰 관을 처음 열면(도감에 아직 없으면) 오픈월드 한정 검 CryptLayout.BIG_COFFIN_SWORD를 도감(found, note_found)에 넣는다.
## 그 검 파일이 없으면 조용히 건너뛴다(33단계 전).
## {shards, charm, sword(얻은 검 번호, 없으면 -1)}을 돌려준다(못 열면 shards 0).
func crypt_open(id: String) -> Dictionary:
	var r := {"shards": 0, "charm": false, "sword": -1}
	if not crypt_cleared.has(id) or crypt_opened.has(id) or not CryptLayout.ROOMS.has(StringName(id)):
		return r
	crypt_opened[id] = 1
	var n: int
	if bool(CryptLayout.ROOMS[StringName(id)].get("big", false)):
		n = CryptLayout.BIG_SHARDS
		if not pack.has(CryptLayout.BIG_CHARM):
			pack.append(CryptLayout.BIG_CHARM)
			r.charm = true
		if not has_found(CryptLayout.BIG_COFFIN_SWORD) and CryptLayout.big_coffin_sword_path() != "":
			note_found(CryptLayout.BIG_COFFIN_SWORD)
			r.sword = CryptLayout.BIG_COFFIN_SWORD
	else:
		n = rng.randi_range(CryptLayout.COFFIN_MIN, CryptLayout.COFFIN_MAX)
	shards += n
	r.shards = n
	r["rune"] = roll_rune(false)
	return r


## 흩어진 조각 자리를 새로 뽑는다(판이 끝날 때마다).
func roll_glints() -> void:
	var pool: Array[int] = []
	for i in FieldLayout.GLINTS.size():
		pool.append(i)
	glints = []
	for _k in mini(FieldLayout.GLINT_ACTIVE, pool.size()):
		var j: int = rng.randi() % pool.size()
		glints.append(pool[j])
		pool.remove_at(j)
	glints.sort()
	glints_ready = true


func ensure_glints() -> void:
	if not glints_ready:
		roll_glints()


## 흩어진 조각을 줍는다. 줍은 수(2~5)를 돌려주고 없는 자리면 0.
func take_glint(i: int) -> int:
	var at: int = glints.find(i)
	if at < 0:
		return 0
	glints.remove_at(at)
	var n: int = rng.randi_range(FieldLayout.GLINT_MIN, FieldLayout.GLINT_MAX)
	shards += n
	return n


## 비석을 읽는다. 모든 비석(FieldLayout.STONES 전부, 20단계에서 7개)을 다 읽은 그 순간에만 보상 조각 수를, 아니면 0을 돌려준다(한 번뿐:
## 옛 저장에서 여섯 개를 읽고 이미 받은 사람(lore_paid)은 일곱 번째를 읽어도 다시 받지 않는다).
func read_stone(id: String) -> int:
	lore_read[id] = 1
	var all: bool = true
	for k in FieldLayout.STONES:
		all = all and lore_read.has(k)
	if not lore_paid and all:
		lore_paid = true
		shards += FieldLayout.LORE_REWARD
		return FieldLayout.LORE_REWARD
	return 0


# ---------------------------------------------------------------- 날씨 사건 (docs/weather.md)

## 날씨 사건 보상을 준다(조각, 종류에 따라 재료도). 규칙이 한 번만 쓰게 한 자리(Rules.use_weather_spot)에서만 부른다. {shards, mat, mat_n}.
func weather_reward(kind: StringName) -> Dictionary:
	var R: Dictionary = FieldLayout.WX_REWARD[kind]
	var n: int = rng.randi_range((R.shards as Vector2i).x, (R.shards as Vector2i).y)
	shards += n
	var out := {"shards": n, "mat": R.mat, "mat_n": 0}
	if R.mat != &"":
		out.mat_n = rng.randi_range((R.mat_n as Vector2i).x, (R.mat_n as Vector2i).y)
		add_mat(R.mat, int(out.mat_n))
	return out


## 잿바람이 불면 쓰지 않은 철 자리가 WX_ASH_IRON곳 더 선다. 더한 자리 번호를 돌려준다.
func ash_iron() -> Array[int]:
	var pool: Array[int] = []
	for i in FieldLayout.MATS.size():
		if FieldLayout.MATS[i][1] == &"iron" and not mat_spots.has(i):
			pool.append(i)
	var out: Array[int] = []
	for _k in mini(FieldLayout.WX_ASH_IRON, pool.size()):
		var j: int = rng.randi() % pool.size()
		out.append(pool[j])
		mat_spots.append(pool[j])
		pool.remove_at(j)
	mat_spots.sort()
	return out


# ---------------------------------------------------------------- 의뢰판 (docs/village.md 15.1)

## 이번 판의 stats에서 그 의뢰가 센 값.
static func quest_count(q: QuestData, st: Dictionary) -> int:
	match q.kind:
		&"kill":
			return int(st.get("kills", 0))
		&"kill_kind":
			return int(st.get("kills_by_kind", {}).get(q.target, 0))
		&"zones":
			return int(st.get("zones", 0))
		&"elites":
			return int(st.get("elites", 0))
		&"pull_grade":
			var n: int = 0
			var arr: Array = st.get("pulled_by_grade", [])
			for g in range(q.grade, arr.size()):
				n += int(arr[g])
			return n
		&"perfect":
			return int(st.get("perfect", 0))
		&"goal":
			return int(st.get("goals_done", {}).get(q.target, 0))
		&"events":
			return int(st.get("events_used", 0))
	return 0


## 의뢰 한 줄의 말.
static func quest_text(q: QuestData) -> String:
	match q.kind:
		&"kill":
			return "한 판에 적 %d마리 쓰러뜨리기" % q.n
		&"kill_kind":
			return "한 판에 %s %d마리 쓰러뜨리기" % [KIND_NAMES.get(q.target, str(q.target)), q.n]
		&"zones":
			return "한 판에 %d구역 넘기" % q.n
		&"elites":
			return "한 판에 정예 %d 쓰러뜨리기" % q.n
		&"pull_grade":
			return "한 판에 %s 이상 %d자루 뽑기" % [GRADE_NAMES[clampi(q.grade, 0, 5)], q.n]
		&"perfect":
			return "한 판에 모두 제대로 당기기 %d번" % q.n
		&"goal":
			return "한 판에 %s 목표 %d번 이루기" % [GOAL_NAMES.get(q.target, str(q.target)), q.n]
		&"events":
			return "한 판에 낮 사건 %d번 쓰기" % q.n
	return ""


const KIND_NAMES: Dictionary = {&"wraith": "망령", &"wolf": "늑대", &"giant": "거인", &"archer": "활잡이", &"shield": "방패병", &"charger": "돌격병", &"bomber": "자폭병", &"caller": "부르는 자"}
const GOAL_NAMES: Dictionary = {&"hunt": "사냥", &"defend": "봉화 지키기", &"siege": "포위"}
const GRADE_NAMES: PackedStringArray = ["흔함", "귀함", "전설", "신화", "초월", "무한"]


## 붙일 수 있는 의뢰(가장 높이 오른 구역이 모자라지 않고, 판에 안 붙은 종류).
func _pick_quest(V: VillageData, game: GameData, replacing: bool = false) -> int:
	var used_kinds: Array = []
	for i in quest_board:
		if i >= 0:
			used_kinds.append(_kind_key(V.quests[i]))
	var open: Array[int] = []
	var open_any: Array[int] = []
	for i in V.quests.size():
		var q := V.quests[i]
		if best < q.min_best or quest_board.has(i):
			continue
		open_any.append(i)
		if not used_kinds.has(_kind_key(q)):
			open.append(i)
	var pool: Array[int] = open if not open.is_empty() else open_any
	if pool.is_empty():
		return 0
	return pool[rng.randi_range(0, pool.size() - 1)]


static func _kind_key(q: QuestData) -> String:
	return "%s:%s" % [q.kind, q.target if q.kind == &"kill_kind" or q.kind == &"goal" else ""]


## 의뢰판을 채운다(처음, 또는 저장에 없을 때).
func fill_board(game: GameData) -> void:
	var V := game.village
	quest_board = quest_board.filter(func(i: int) -> bool: return i >= 0 and i < V.quests.size())
	if quest_active >= quest_board.size():
		quest_active = -1
	while quest_board.size() < V.board_size:
		quest_board.append(_pick_quest(V, game))


## 판이 끝날 때마다 안 맡은 것 하나를 바꾼다.
func refresh_board(game: GameData) -> void:
	fill_board(game)
	var free: Array[int] = []
	for i in quest_board.size():
		if i != quest_active:
			free.append(i)
	if free.is_empty():
		return
	var k: int = free[rng.randi_range(0, free.size() - 1)]
	var old: int = quest_board[k]
	quest_board[k] = -1
	var n: int = _pick_quest(game.village, game)
	quest_board[k] = n if n != old or game.village.quests.size() < 4 else old


func take_quest(i: int) -> bool:
	if quest_active >= 0 or i < 0 or i >= quest_board.size():
		return false
	quest_active = i
	guide_note("quest")
	return true


## 의뢰를 내려놓는다(맡은 것만).
func drop_quest() -> void:
	quest_active = -1


# ---------------------------------------------------------------- 떠돌이 상인 (15.4)

func refresh_stock(game: GameData) -> void:
	var V := game.village
	var ids: Array[StringName] = []
	for g in V.goods:
		ids.append(g.id)
	stock = []
	while stock.size() < mini(V.stock_size, ids.size()):
		var k: int = rng.randi_range(0, ids.size() - 1)
		stock.append(ids[k])
		ids.remove_at(k)


func fill_stock(game: GameData) -> void:
	stock = stock.filter(func(g: StringName) -> bool: return game.village.goods_by_id(g) != null)
	if stock.is_empty():
		refresh_stock(game)


## 물건을 산다. 같은 물건은 한 판에 하나, 조각이 모자라면 못 산다. 이유("" 이면 샀다).
func buy(game: GameData, id: StringName) -> String:
	var g := game.village.goods_by_id(id)
	if g == null or not stock.has(id):
		return "그런 물건은 없다"
	if pack.has(id):
		return "이미 샀다"
	if shards < g.price:
		return "조각이 모자란다"
	shards -= g.price
	pack.append(id)
	return ""


# ---------------------------------------------------------------- 주민 (15.3)

func cond_ok(cond: String, n: int, game: GameData) -> bool:
	match cond:
		"":
			return true
		"runs":
			return runs >= n
		"best":
			return best >= n
		"legend":
			for s in game.swords:
				if s.grade >= 2 and has_found(s.id):
					return true
			return false
		"top":
			return best > game.run.zone_names.size()
		"quest":
			return quest_active >= 0
	return false


## 그 주민의 다음 말: 조건이 맞는 줄 중 아직 안 들은 것부터, 다 들었으면 처음부터 다시. 줄 번호를 돌려준다(-1이면 말이 없다).
func next_line(game: GameData, id: StringName) -> int:
	var v := game.village.villager(id)
	if v == null:
		return -1
	var ok: Array[int] = []
	for i in v.lines.size():
		if cond_ok(v.cond[i], v.cond_n[i], game):
			ok.append(i)
	if ok.is_empty():
		return -1
	var heard_i: Array = heard.get(str(id), [])
	for i in ok:
		if not heard_i.has(i):
			return i
	return ok[0]


## 말을 건다: 오늘 할 말 한 줄들(안 들은 줄이면 그 줄 하나 + 이어지는 안 들은 줄이 없으면 끝). 듣는다고 기록한다.
func talk(game: GameData, id: StringName) -> Array[String]:
	var v := game.village.villager(id)
	var out: Array[String] = []
	var i: int = next_line(game, id)
	if i < 0:
		return out
	out.append(v.lines[i])
	var h: Array = heard.get(str(id), [])
	if not h.has(i):
		h.append(i)
	heard[str(id)] = h
	# 다음 줄이 안 들은 줄이면 이어서 한 번 더(2~4줄 이야기)
	var j: int = next_line(game, id)
	while j >= 0 and not h.has(j) and out.size() < 3:
		out.append(v.lines[j])
		h.append(j)
		j = next_line(game, id)
	return out


# ---------------------------------------------------------------- 수련장 검 걸이 (15.2)

## 걸이에서 고를 수 있는 검: 검집의 검과 도감에서 찾은 검(찾은 것 중 낮은 등급 판).
func yard_swords(game: GameData) -> Array[int]:
	var out: Array[int] = []
	if sheath_id >= 0:
		out.append(sheath_id)
	var ids: Array[int] = []
	for s in game.swords:
		if has_found(s.id) and not out.has(s.id):
			ids.append(s.id)
	ids.sort_custom(func(a: int, b: int) -> bool:
		var ga: int = game.sword_by_id(a).grade
		var gb: int = game.sword_by_id(b).grade
		return ga > gb or (ga == gb and a < b))
	out.append_array(ids)
	var ok: Array[int] = []
	for i in out:
		if usable(i):   # 잃은 검·떨군 검은 걸 수 없다
			ok.append(i)
	return ok


## 수련장에서 쥘 검(검집의 검이면 검집 강화를 입는다). 없으면 null(맨손). 부러지지 않는다.
func yard_sword_made(game: GameData) -> Sword:
	return unbreakable_sword(game, yard_sword)


## id의 검(검집의 검이면 검집 강화를 입는다). 0 이하나 모르는 id면 null(맨손). 부러지지 않는다. 수련장과 들판이 쓴다.
func unbreakable_sword(game: GameData, id: int) -> Sword:
	if id <= 0:
		return null
	var d := game.sword_by_id(id)
	if d == null:
		return null
	var s := Sword.new(d, game)
	if id == sheath_id:
		s.apply_sheath(sheath_lv, sheath_ins, game)
	s.max_durability = -1.0
	s.durability = -1.0
	return s


## 언덕에서 쓰러졌다: 쥐고 있던 검과 그 판의 기록을 남긴다(오래된 것부터 밀려난다).
func add_fallen(rec: Dictionary) -> void:
	if int(rec.get("id", 0)) <= 0:
		return
	fallen.append(rec)
	while fallen.size() > FALLEN_MAX:
		fallen.remove_at(0)


## 주인 있는 검의 한 줄 기록: "N판 전의 영주 · 어디서 쓰러짐 · 이 판에 몇 마리".
static func fallen_line(rec: Dictionary, runs_now: int, zone_names: PackedStringArray) -> String:
	var ago: int = maxi(1, runs_now - int(rec.get("run", 0)))
	var z: int = clampi(int(rec.get("zone", 0)), 0, maxi(0, zone_names.size() - 1))
	var where: String = zone_names[z] if not zone_names.is_empty() else "언덕"
	if str(rec.get("name", "")) != "":
		return "다른 영주 %s · %s에서 쓰러짐 · 그 판에 %d마리" % [rec.name, where, int(rec.get("kills", 0))]
	return "%d판 전의 영주 · %s에서 쓰러짐 · 그 판에 %d마리" % [ago, where, int(rec.get("kills", 0))]


## 언덕 판의 검 칸 수(기본 2, 검 보관집 3~4).
func hill_slots() -> int:
	return 2 + storage_lv


## 들판·무덤의 검 칸 수(기본 1, 검 보관집 3~4).
func field_slots() -> int:
	return 1 if storage_lv == 0 else 2 + storage_lv


# ---------------------------------------------------------------- 재료(마을 키우기 1단계)

func mat(id: StringName) -> int:
	return int(mats.get(id, 0))


func add_mat(id: StringName, n: int) -> void:
	mats[id] = maxi(0, mat(id) + n)


## cost: 재료 → 수. 다 있으면 true.
func can_pay(cost: Dictionary) -> bool:
	for id in cost:
		if mat(id) < int(cost[id]):
			return false
	return true


## 재료를 낸다. 모자라면 아무것도 안 내고 false.
func pay(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	for id in cost:
		add_mat(id, -int(cost[id]))
	return true


## 들판 재료 자리를 새로 뽑는다(판이 끝날 때마다): 재료마다 MAT_ACTIVE곳.
func roll_mat_spots() -> void:
	mat_spots = []
	for id in MAT_IDS:
		var pool: Array[int] = []
		for i in FieldLayout.MATS.size():
			if FieldLayout.MATS[i][1] == id:
				pool.append(i)
		for _k in mini(FieldLayout.MAT_ACTIVE, pool.size()):
			var j: int = rng.randi() % pool.size()
			mat_spots.append(pool[j])
			pool.remove_at(j)
	mat_spots.sort()
	mat_spots_ready = true


func ensure_mat_spots() -> void:
	if not mat_spots_ready:
		roll_mat_spots()


## 재료 자리에서 거둔다. [재료, 수]를 돌려주고 없는 자리면 [&"", 0].
func take_mat(i: int) -> Array:
	var at: int = mat_spots.find(i)
	if at < 0:
		return [&"", 0]
	mat_spots.remove_at(at)
	var id: StringName = FieldLayout.MATS[i][1]
	var y: Vector2i = FieldLayout.MAT_YIELD[id]
	var n: int = rng.randi_range(y.x, y.y)
	add_mat(id, n)
	return [id, n]


# ---------------------------------------------------------------- 마을 건물(마을 키우기 2단계)

func has_built(id: StringName) -> bool:
	return built.has(id)


## 지었고 균열에 망가지지 않아 쓸 수 있나(시대 균열). 기능(받침터 H, 풀무간, 망루 길, 일터)은 이것으로 본다.
func in_use(id: StringName) -> bool:
	return built.has(id) and not rr_ruined.has(id)


## 건물을 짓는다(재료를 낸다). 이미 있거나 모자라면 false.
func build(b: BuildingData, d: GameData = null) -> bool:
	if b == null or has_built(b.id) or (d != null and not tier_allows(b, d)) or not pay(b.cost()):
		return false
	built[b.id] = true
	return true


## 지은 건물들이 언덕 판마다 모아 두는 재료(일꾼 몫 포함).
func village_made(d: GameData) -> Dictionary:
	var r := {&"wood": 0, &"stone": 0, &"iron": 0}
	for b in d.buildings:
		if in_use(b.id):
			var m: Dictionary = b.made_with(workers_at(b.id))
			for id in r:
				r[id] += int(m[id])
	return r


# ---------------------------------------------------------------- 마을 단계(마을 키우기 4단계)

## 지은 건물 수(검 보관집 포함).
func building_count() -> int:
	return built.size() + (1 if storage_house else 0)


## 지금 마을 단계(0 개척지 … 3 성읍): 건물 수·사는 사람 수가 차야 하고, 성읍은 돌담도.
func village_tier(d: GameData) -> int:
	var md := d.meta
	var t: int = 0
	for i in range(1, md.tier_names.size()):
		var ok: bool = building_count() >= md.tier_buildings[i] and residents.size() >= md.tier_residents[i]
		if i == md.tier_names.size() - 1:
			ok = ok and has_built(&"wall")
		if not ok:
			break
		t = i
	return maxi(0, t - rr_cut)   # 균열이 연달아 터졌으면 하나 낮게(RiftRaid, 건물을 다 고치면 돌아온다)


## 다음 단계까지 모자란 것: {"tier", "buildings", "residents", "wall"(필요하고 아직 없으면 true)}. 끝 단계면 빈 사전.
func next_tier_need(d: GameData) -> Dictionary:
	var md := d.meta
	var t: int = village_tier(d) + 1
	if t >= md.tier_names.size():
		return {}
	return {"tier": t, "buildings": maxi(0, md.tier_buildings[t] - building_count()), "residents": maxi(0, md.tier_residents[t] - residents.size()),
		"wall": t == md.tier_names.size() - 1 and not has_built(&"wall")}


## 고를 수 있는 시작 구역(1부터): 1과 단계마다 열린 구역(MetaData.tier_start_zone).
func start_zones(d: GameData) -> Array[int]:
	var out: Array[int] = []
	for i in village_tier(d) + 1:
		var z: int = d.meta.tier_start_zone[i]
		if not out.has(z):
			out.append(z)
	return out


## 풀무간이 벼려 주는 검의 등급(풀무간이 없으면 -1).
func forge_grade(d: GameData) -> int:
	return d.meta.tier_forge_grade[village_tier(d)] if in_use(&"forge") else -1


## 이 건물을 지금 지을 수 있는 단계인지.
func tier_allows(b: BuildingData, d: GameData) -> bool:
	return village_tier(d) >= b.min_tier


# ---------------------------------------------------------------- 주민(마을 키우기 3단계)

## 살 수 있는 주민 수(지은 집들의 housing 합).
func housing(d: GameData) -> int:
	var n: int = 0
	for b in d.buildings:
		if has_built(b.id):
			n += b.housing
	return n


func has_room(d: GameData) -> bool:
	return residents.size() < housing(d)


## 그 건물에서 일하는 주민 수.
func workers_at(id: StringName) -> int:
	var n: int = 0
	for r in residents:
		n += 1 if r.job == id and not rr_fled.has(r.name) else 0
	return n


## 주민 i에게 일을 맡긴다(id ""이면 쉰다). 지은 일터이고 자리가 남았을 때만.
func set_job(i: int, id: StringName, d: GameData) -> bool:
	if i < 0 or i >= residents.size():
		return false
	if id != &"":
		var b: BuildingData = d.building(id)
		if b == null or not in_use(id) or b.workers <= 0:
			return false
		if residents[i].job != id and workers_at(id) >= b.workers:
			return false
	residents[i].job = id
	return true


## 새 주민(이름은 아직 없는 것 중, 생김새는 돌려 가며).
func _new_resident() -> Dictionary:
	var pool: Array[String] = []
	for n in FieldLayout.RESIDENT_NAMES:
		if not residents.any(func(r): return r.name == n):
			pool.append(n)
	var name: String = pool[rng.randi() % pool.size()] if not pool.is_empty() else "이름 없는 이"
	return {"name": name, "look": FieldLayout.RESIDENT_LOOKS[residents.size() % FieldLayout.RESIDENT_LOOKS.size()], "job": &""}


## 이번 판 포로가 묶일 무리를 새로 뽑는다(판이 끝날 때마다).
func roll_captives() -> void:
	var pool: Array[String] = []
	for k in FieldLayout.PACKS:
		pool.append(str(k))
	captive_packs = []
	for _k in mini(FieldLayout.CAPTIVES, pool.size()):
		var j: int = rng.randi() % pool.size()
		captive_packs.append(pool[j])
		pool.remove_at(j)
	captives_freed = []
	captives_ready = true


func ensure_captives() -> void:
	if not captives_ready:
		roll_captives()


## 이 무리의 포로가 지금 묶여 있는지(무리를 쓰러뜨렸고 아직 안 풀어 줌).
func captive_waiting(pack: String) -> bool:
	return captive_packs.has(pack) and packs_cleared.has(pack) and not captives_freed.has(pack)


## 포로를 풀어 준다: 집이 남았으면 주민이 되어 새 주민을 돌려준다(없으면 빈 사전).
func free_captive(pack: String, d: GameData) -> Dictionary:
	if not captive_waiting(pack) or not has_room(d):
		return {}
	var r := _new_resident()
	residents.append(r)
	captives_freed.append(pack)
	return r


## 언덕 판에서 받는 재료: 넘긴 구역마다 나무·돌·쇠, 정예마다 쇠, 이기면 쇠 더.
static func run_mats(rules: Rules, md: MetaData) -> Dictionary:
	var z: int = rules.zone - rules.start_zone   # 넘긴 구역만
	return {
		&"wood": z * md.run_wood_per_zone,
		&"stone": z * md.run_stone_per_zone,
		&"iron": z * md.run_iron_per_zone + rules.elites_killed * md.run_iron_per_elite + (md.run_iron_win if rules.won else 0),
	}


## 검 보관집을 짓는 값(조각). 이미 지었으면 -1.
func house_cost(md: MetaData) -> int:
	return -1 if storage_house else md.storage_house_cost


## 검 보관집을 짓는다. 된 일이면 true(조각이 모자라거나 이미 있으면 false).
func build_house(md: MetaData) -> bool:
	var c: int = house_cost(md)
	if c < 0 or shards < c:
		return false
	shards -= c
	storage_house = true
	return true


## 다음 단계 검집 값(조각). 다 샀으면 -1. 집이 없어도 값은 알려 준다(사기는 buy_sheath가 막는다).
func storage_cost(md: MetaData) -> int:
	return md.storage_costs[storage_lv] if storage_lv < md.storage_costs.size() else -1


## 보관집에서 다음 단계 검집을 산다. 된 일이면 true(집이 없거나 조각이 모자라거나 끝이면 false).
func buy_sheath(md: MetaData) -> bool:
	var c: int = storage_cost(md)
	if not storage_house or c < 0 or shards < c:
		return false
	shards -= c
	storage_lv += 1
	return true


## 머리(Heads): 하나를 얻는다. 처음이면 참.
func add_head(id: String) -> bool:
	if id == "" or heads.has(id):
		return false
	heads[id] = 1
	return true


## 우두머리를 쓰러뜨렸다: Heads.DROP 확률로 그 머리 하나(빛·장식·바탕은 씨앗마다 다르다).
func _drop_head(chief: String) -> void:
	var id: String = Heads.roll(chief, rng)
	if id != "" and add_head(id):
		head_drop = id


# ---------------------------------------------------------------- 마을 약탈과 터렛(docs/village_raid.md)

## 터렛을 자리에 놓는다(조각과 재료를 낸다). 자리가 차 있거나 모자라면 false.
## free: 값을 내지 않고 잠금도 안 본다(관리 명령 `터렛 전부`의 시험 놓기).
func place_turret(slot: int, td: TurretData, rd: RaidData, free: bool = false) -> bool:
	if td == null or not RaidLayout.slot_ok(slot) or raid_defs.has(str(slot)) or raid_defs.size() >= rd.max_turrets:
		return false
	if free or turret_free:
		raid_defs[str(slot)] = String(td.id)
		return true
	if not turret_unlocked(td) or shards < td.cost_shards or not can_pay(td.cost_mats):
		return false
	pay(td.cost_mats)
	shards -= td.cost_shards
	raid_defs[str(slot)] = String(td.id)
	return true


## 터렛의 시대가 열렸는가: 당대는 늘, 과거는 past_open(), 미래는 rift_open() 뒤.
func turret_unlocked(td: TurretData) -> bool:
	if td == null:
		return false
	if turret_free:
		return true
	match td.era:
		&"past": return past_open()
		&"future": return rift_open()
	return true


## 터렛을 뺀다(조각 일부를 돌려받는다).
func remove_turret(slot: int, d: GameData) -> bool:
	var k: String = str(slot)
	if not raid_defs.has(k):
		return false
	var td: TurretData = d.turrets.get(StringName(raid_defs[k]))
	raid_defs.erase(k)
	if td != null and not turret_free:
		shards += int(float(td.cost_shards) * d.raid.remove_refund)
	return true


## 털릴 수 있는 조각.
func raid_vault(rd: RaidData) -> int:
	return RaidLoot.vault(shards, rd)


## 올릴 내 마을 기록.
func raid_profile(d: GameData, name: String) -> Dictionary:
	var v: int = raid_vault(d.raid)
	var t: int = village_tier(d)
	var b: Array = built.keys().map(func(k: Variant) -> String: return String(k))
	b.sort()
	return {"name": name, "tier": t, "defs": raid_defs.duplicate(), "vault": v, "power": RaidLoot.power(t, raid_defs, v, d.turrets, d.raid), "shield_until": raid_shield_until, "built": b, "residents": residents.size()}


## 털린 기록을 받아 조각에서 뺀다(같은 기록은 한 번만). 뺀 조각 합을 돌려준다.
func apply_raids(entries: Array, me: String, rd: RaidData) -> int:
	var lost_now: int = 0
	var sorted: Array = entries.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("at", 0)) < int(b.get("at", 0)))
	for e in sorted:
		if str(e.get("target", "")) != me:
			continue
		var key: String = "%s@%d" % [str(e.get("attacker", "")), int(e.get("at", 0))]
		if raid_seen.has(key):
			continue
		raid_seen.append(key)
		var n: int = mini(int(e.get("taken", 0)), raid_vault(rd))
		shards -= n
		lost_now += n
		raid_lost += n
		raid_shield_until = maxi(raid_shield_until, int(e.get("at", 0)) + roundi(rd.shield_hours * 3600.0))
		raid_news = "%s이(가) 마을을 털어 조각 %d개를 가져갔다" % [str(e.get("attacker", "누군가")), n]
	while raid_seen.size() > 200:
		raid_seen.pop_front()
	return lost_now


## 실시간 약탈에서 털렸다(방어자 쪽, RaidFight.result): 조각을 잃고(창고 몫까지) 부서진 건물은 망가진다(시대 균열과 같은 수리).
## now: 방패가 시작되는 때(유닉스 초). 잃은 조각을 돌려준다.
func raid_lose(result: Dictionary, rd: RaidData, attacker: String, now: int) -> int:
	if bool(result.get("defended", true)):
		raid_news = "%s의 약탈을 막아 냈다" % attacker
		return 0
	var n: int = mini(int(result.get("taken", 0)), raid_vault(rd))
	shards -= n
	raid_lost += n
	var hs: Array = result.get("houses", [])
	for h in hs:
		if built.has(StringName(str(h))):
			rr_ruined[StringName(str(h))] = true
	raid_shield_until = maxi(raid_shield_until, now + roundi(rd.shield_hours * 3600.0))
	raid_news = "%s이(가) 마을을 털어 조각 %d개를 가져가고 건물 %d채를 부쉈다" % [attacker, n, hs.size()]
	return n


## 약탈을 마쳤다: 받은 조각을 더한다.
func raid_win(n: int) -> void:
	shards += maxi(0, n)
	raid_taken += maxi(0, n)
	if n > 0:
		raid_wins += 1
