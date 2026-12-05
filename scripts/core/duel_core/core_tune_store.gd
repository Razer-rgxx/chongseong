class_name CoreTuneStore
extends RefCounted
## 시험용 수치 덮어쓰기(F2 창, CoreTuneWindow). user://core_tuning.cfg에 값을 남기고 다음 실행 때 시작할 때 한 번 입힌다.
## 판이 도는 중에는 규칙 코드가 같은 표를 읽으므로 슬라이더가 바로 먹지만, 시드와 입력이 같고 표가 같으면 결과는 같다(결정성 유지).
## 되돌리기는 파일을 지우고 리소스(data/core/*.tres) 값으로 돌린다.

const PATH: String = "user://core_tuning.cfg"

## [속성, 이름, 최소, 최대, 걸음]
const DUEL: Array = [
	["parry_window", "흘리기 틈(초)", 0.05, 0.5, 0.01],
	["fast_wind", "빠른 베기 준비", 0.05, 0.8, 0.01],
	["fast_rec", "빠른 베기 회복", 0.05, 1.0, 0.01],
	["fast_dmg", "빠른 베기 피해", 1.0, 40.0, 1.0],
	["heavy_charge", "무거운 베기 모으기", 0.1, 1.0, 0.01],
	["heavy_wind", "무거운 베기 준비", 0.05, 1.0, 0.01],
	["heavy_rec", "무거운 베기 회복", 0.1, 1.5, 0.01],
	["heavy_dmg", "무거운 베기 피해", 5.0, 80.0, 1.0],
	["stagger", "흘려서 휘청(초)", 0.2, 2.0, 0.01],
	["guard_break_stag", "막기 깨진 휘청", 0.2, 2.0, 0.01],
	["heavy_hit_stag", "무거운 베기 맞은 휘청", 0.1, 2.0, 0.01],
	["heavy_blocked_stag", "내 자세 깨짐 휘청", 0.1, 2.0, 0.01],
	["me_hp", "내 체력", 20.0, 300.0, 1.0],
	["lv_dmg", "칼 +1당 피해", 0.0, 0.3, 0.005],
	["first_gap", "시작 뒤 첫 움직임", 0.2, 4.0, 0.1],
]
const FOE: Array = [
	["hp", "체력", 20.0, 400.0, 1.0],
	["gap_min", "공격 간격 최소", 0.2, 4.0, 0.05],
	["gap_max", "공격 간격 최대", 0.2, 5.0, 0.05],
	["heavy_p", "무거운 베기 확률", 0.0, 1.0, 0.01],
	["feint_p", "속임수 확률", 0.0, 1.0, 0.01],
	["def_p", "막기 확률", 0.0, 1.0, 0.01],
	["parry_p", "흘리기 확률", 0.0, 1.0, 0.01],
	["fast_wind", "빠른 베기 준비", 0.1, 0.8, 0.01],
	["heavy_wind", "무거운 베기 준비", 0.2, 1.5, 0.01],
	["dmg", "주는 피해 배수", 0.2, 3.0, 0.05],
]
const FORGE: Array = [
	["forge_strikes", "망치 수", 1.0, 9.0, 1.0],
	["nick_lo", "이 빠짐 칸 아래", 0.0, 1.0, 0.01],
	["nick_hi", "이 빠짐 칸 위", 0.0, 1.0, 0.01],
	["bend_lo", "휨 칸 아래", 0.0, 1.0, 0.01],
	["bend_hi", "휨 칸 위", 0.0, 1.0, 0.01],
	["crack_lo", "금 칸 아래", 0.0, 1.0, 0.01],
	["crack_hi", "금 칸 위", 0.0, 1.0, 0.01],
	["scar_merge", "상처 합쳐지는 거리", 0.0, 0.3, 0.01],
]


static func _all_tuning() -> Array:
	return DUEL + FORGE


static func apply(d: CoreData) -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	for f in _all_tuning():
		if cf.has_section_key("tuning", f[0]):
			_put(d.tuning, f[0], cf.get_value("tuning", f[0]))
	for foe in d.foes:
		var sec: String = "foe_" + String(foe.id)
		for f in FOE:
			if cf.has_section_key(sec, f[0]):
				_put(foe, f[0], cf.get_value(sec, f[0]))


static func _put(o: Object, prop: String, v: Variant) -> void:
	var cur: Variant = o.get(prop)
	if typeof(cur) == TYPE_INT:
		o.set(prop, int(v))
	elif typeof(cur) == TYPE_FLOAT:
		o.set(prop, float(v))


static func save(d: CoreData) -> void:
	var cf := ConfigFile.new()
	for f in _all_tuning():
		cf.set_value("tuning", f[0], d.tuning.get(f[0]))
	for foe in d.foes:
		for f in FOE:
			cf.set_value("foe_" + String(foe.id), f[0], foe.get(f[0]))
	cf.save(PATH)


## 파일을 지우고 지금 표를 리소스 기본값으로 되돌린다.
static func reset(d: CoreData) -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var fresh := CoreData.load_default(false)
	for f in _all_tuning():
		d.tuning.set(f[0], fresh.tuning.get(f[0]))
	for foe in d.foes:
		var src: CoreFoeData = fresh.foe_by_id(foe.id)
		if src != null:
			for f in FOE:
				foe.set(f[0], src.get(f[0]))
