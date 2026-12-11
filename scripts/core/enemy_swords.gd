class_name EnemySwords
extends RefCounted
## 적이 쥐는 검: 다른 플레이어가 만든 검 JSON(SwordData.to_dict 모양). 지금은 개발자가 미리 만든 것.
## 나중에는 서버에서 받는다. 탑에서는 층마다 목록 차례로(for_floor), 테스트는 시드로(pick).

const FILES: PackedStringArray = [
	"res://data/enemy_swords/ash_knight.json",
	"res://data/enemy_swords/frost_widow.json",
	"res://data/enemy_swords/bone_choir.json",
	# 대본 기술로 싸우는 법이 다른 검들(그림이 없으면 기본 적 그림)
	"res://data/enemy_swords/clock_warden.json",
	"res://data/enemy_swords/chess_knight.json",
	"res://data/enemy_swords/battery_chief.json",
	"res://data/enemy_swords/shadow_trio.json",
	"res://data/enemy_swords/upside_sky.json",
	"res://data/enemy_swords/closing_arena.json",
	"res://data/enemy_swords/mirror_monk.json",
	"res://data/enemy_swords/blade_rain.json",
	"res://data/enemy_swords/dark_hunter.json",
	"res://data/enemy_swords/swamp_witch.json",
	"res://data/enemy_swords/thunder_chain.json",
	"res://data/enemy_swords/giant_hammer.json",
	"res://data/enemy_swords/wind_dancer.json",
	"res://data/enemy_swords/blood_pact.json",
	"res://data/enemy_swords/star_keeper.json",
	"res://data/enemy_swords/flip_jester.json",
	"res://data/enemy_swords/frost_prison.json",
	"res://data/enemy_swords/soul_puppeteer.json",
	"res://data/enemy_swords/sand_mirage.json",
	"res://data/enemy_swords/slow_bell.json",
	"res://data/enemy_swords/twin_moon.json",
	"res://data/enemy_swords/lava_smith.json",
	"res://data/enemy_swords/root_warden.json",
	# 포탑·드론·토템·지뢰 같은 소환물로 싸우는 검
	"res://data/enemy_swords/turret_smith.json",
	"res://data/enemy_swords/drone_hive.json",
	"res://data/enemy_swords/totem_shaman.json",
	"res://data/enemy_swords/mine_sapper.json",
	"res://data/enemy_swords/crystal_spire.json",
	"res://data/enemy_swords/star_cannon.json",
]


static func load_file(path: String) -> SwordData:
	if not FileAccess.file_exists(path):
		return null
	var data: Variant = ForgePrompt.parse_json(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return null
	var s: SwordData = SwordData.from_dict(data)
	if s.skills.size() != SwordSpec.SKILL_COUNT:
		return null
	return s


## 이 층의 적 검: 목록 차례로(1층 = 첫 검), 끝나면 처음부터 다시(세기는 Tower.foe_hp·EnemyAi.level이 올린다).
## 바이옴 마지막 층(5의 배수)에는 그 바이옴의 검(Biome.boss_file).
static func for_floor(p_floor: int, t: WeightTable) -> SwordData:
	return _load_or_default(file_for_floor(p_floor), t)


static func file_for_floor(p_floor: int) -> String:
	var b: String = Biome.boss_file(p_floor)
	if b != "":
		return b
	return FILES[posmod(maxi(1, p_floor) - 1, FILES.size())]


const DEFAULT_SPRITE: String = "res://assets/swordsman/enemy.png"


## 이 검을 쥔 검객의 그림: assets/swordsman/enemy_<파일 이름>.png, 없으면 기본 적 그림.
static func sprite_of(path: String) -> String:
	var sp: String = "res://assets/swordsman/enemy_%s.png" % path.get_file().get_basename()
	return sp if ResourceLoader.exists(sp) else DEFAULT_SPRITE


## 이 층 적 검객의 그림.
static func sprite_for_floor(p_floor: int) -> String:
	return sprite_of(file_for_floor(p_floor))


## pick(p_seed)로 고른 검을 쥔 검객의 그림.
static func sprite_for_pick(p_seed: int) -> String:
	return sprite_of(FILES[posmod(p_seed, FILES.size())])


## 시드로 하나 고른다. 파일이 없거나 깨졌으면 기본 검.
static func pick(p_seed: int, t: WeightTable) -> SwordData:
	return _load_or_default(FILES[posmod(p_seed, FILES.size())], t)


static func _load_or_default(path: String, t: WeightTable) -> SwordData:
	var s: SwordData = load_file(path)
	if s == null:
		s = DefaultSword.make(t)
		s.name = "떠돌이의 검"
	return s
