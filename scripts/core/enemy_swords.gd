class_name EnemySwords
extends RefCounted
## 적이 쥐는 검: 다른 플레이어가 만든 검 JSON(SwordData.to_dict 모양). 지금은 개발자가 미리 만든 것.
## 나중에는 서버에서 받는다. 판마다 시드로 하나를 고른다.

const FILES: PackedStringArray = [
	"res://data/enemy_swords/ash_knight.json",
	"res://data/enemy_swords/frost_widow.json",
	"res://data/enemy_swords/bone_choir.json",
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


## 시드로 하나 고른다. 파일이 없거나 깨졌으면 기본 검.
static func pick(p_seed: int, t: WeightTable) -> SwordData:
	var path: String = FILES[posmod(p_seed, FILES.size())]
	var s: SwordData = load_file(path)
	if s == null:
		s = DefaultSword.make(t)
		s.name = "떠돌이의 검"
	return s
