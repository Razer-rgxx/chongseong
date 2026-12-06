extends SceneTree
## data/*.tres를 만든다(첫 값). 이후 수치는 .tres를 에디터에서 고친다.
## godot --headless --path . -s scripts/debug/build_data.gd

func _init() -> void:
	_save(Tuning.new(), "res://scripts/core/tuning.gd", "Tuning", "res://data/tuning.tres")

	_foe({"id": "novice", "name": "성급한 견습생", "texture": "res://assets/swords/novice.png",
		"hp": 30, "chips": 6, "damage": 1, "guard_start": Geo.UP,
		"habit": "stubborn", "omen_time": 0.5, "omen_jitter": 0.05, "heavy_chance": 0.15, "same_chance": 0.6,
		"wielder_id": "apprentice", "power_name": "성급함", "power_text": "베기 피해 +15%",
		"power_key": "damage_mul", "power_value": 0.15})
	_foe({"id": "warden", "name": "녹슨 파수꾼", "texture": "res://assets/swords/warden.png",
		"hp": 42, "chips": 7, "damage": 2, "guard_start": Geo.LEFT,
		"habit": "rhythm", "omen_time": 0.45, "omen_jitter": 0.0, "heavy_chance": 0.6, "late_chance": 0.3, "beat": 0.18,
		"wielder_id": "smith", "power_name": "녹슨 버팀", "power_text": "막기 판정 +12",
		"power_key": "block_slack", "power_value": 12.0})
	_foe({"id": "frost", "name": "서리 기사", "texture": "res://assets/swords/frost.png",
		"hp": 48, "chips": 8, "damage": 2, "guard_start": Geo.RIGHT,
		"habit": "feint", "omen_time": 0.5, "omen_jitter": 0.04, "heavy_chance": 0.3, "feint_chance": 0.5, "feint_point": 0.4,
		"wielder_id": "old", "power_name": "서리", "power_text": "상대 조짐 +12% 길게",
		"power_key": "omen_mul", "power_value": 0.12})
	_foe({"id": "hollow", "name": "가면 쓴 결투사", "texture": "res://assets/swords/hollow.png",
		"hp": 50, "chips": 8, "damage": 2, "guard_start": Geo.DOWN,
		"habit": "twin", "omen_time": 0.42, "omen_jitter": 0.04, "heavy_chance": 0.25,
		"wielder_id": "duelist", "power_name": "쌍날", "power_text": "모으기 한 칸 +0.15초",
		"power_key": "charge_step", "power_value": 0.15})
	_foe({"id": "keeper", "name": "언덕지기", "texture": "",
		"hp": 70, "chips": 10, "damage": 3, "guard_start": Geo.UP,
		"habit": "keeper", "omen_time": 0.38, "omen_jitter": 0.04, "heavy_chance": 0.5, "same_chance": 0.5,
		"late_chance": 0.3, "beat": 0.16, "feint_chance": 0.5, "feint_point": 0.4,
		"wielder_id": "", "power_name": "언덕의 무게", "power_text": "베기 피해 +25%",
		"power_key": "damage_mul", "power_value": 0.25})

	_wielder({"id": "wanderer", "name": "떠돌이", "desc": "버릇 없는 손\n처음 나를 쥐었다",
		"color": Color("#d9c3a5"), "hp": 5})
	_wielder({"id": "smith", "name": "대장장이", "desc": "베기 피해 +40%\n기본 베기 시간 -0.08초",
		"color": Color("#b89f6a"), "hp": 6, "damage_mul": 1.4, "base_slash_add": -0.08})
	_wielder({"id": "old", "name": "노인", "desc": "튕김 창 +0.04초\n긋기가 흔들린다",
		"color": Color("#7c9a8f"), "hp": 4, "parry_add": 0.04, "wobble": 18.0})
	_wielder({"id": "apprentice", "name": "견습", "desc": "막기 판정이 넓다\n베기 피해 -20%",
		"color": Color("#f2e6cf"), "hp": 5, "block_slack_add": 18.0, "damage_mul": 0.8})
	_wielder({"id": "duelist", "name": "결투사", "desc": "모으기 한 칸 +0.25초",
		"color": Color("#3d3448"), "hp": 5, "charge_add": 0.25})
	_fight("f1", "들머리", ["novice"])
	_fight("f2", "녹슨 문", ["novice", "warden"])
	_fight("f3", "서리 고개", ["warden", "frost"])
	_fight("f4", "가면 무리", ["novice", "frost", "hollow"])
	_fight("f5", "언덕 꼭대기", ["hollow", "keeper"])
	print("data built")
	quit()


func _foe(v: Dictionary) -> void:
	var f := FoeData.new()
	for k in v:
		f.set(k, v[k])
	_save(f, "res://scripts/core/foe_data.gd", "FoeData", "res://data/foes/%s.tres" % v.id)


func _fight(id: String, nm: String, ids: Array) -> void:
	var f := FightData.new()
	f.id = id
	f.name = nm
	f.foe_ids = PackedStringArray(ids)
	_save(f, "res://scripts/core/fight_data.gd", "FightData", "res://data/fights/%s.tres" % id)


func _wielder(v: Dictionary) -> void:
	var w := WielderData.new()
	for k in v:
		w.set(k, v[k])
	_save(w, "res://scripts/core/wielder_data.gd", "WielderData", "res://data/wielders/%s.tres" % v.id)


## 기본값과 같아도 모든 수치를 파일에 적는다(수치는 표에서 읽고 고친다).
func _save(r: Resource, script_path: String, cls: String, path: String) -> void:
	var lines: PackedStringArray = [
		'[gd_resource type="Resource" script_class="%s" format=3]' % cls, "",
		'[ext_resource type="Script" path="%s" id="1"]' % script_path, "",
		"[resource]", 'script = ExtResource("1")']
	for p in r.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.usage & PROPERTY_USAGE_STORAGE:
			lines.append("%s = %s" % [p.name, var_to_str(r.get(p.name))])
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
