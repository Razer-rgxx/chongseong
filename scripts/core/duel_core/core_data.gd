class_name CoreData
extends RefCounted
## 핵심 고리의 표 묶음: 수치(CoreTuning)와 상대들(CoreFoeData, order 순서). 규칙과 화면이 같이 읽는다.

const DIR: String = "res://data/core/"

var tuning: CoreTuning
var foes: Array[CoreFoeData] = []


## for_play가 참이면 표를 복사해 쓰고 user://의 덮어쓰기 값(CoreTuneStore)을 시작할 때 한 번 입힌다. 테스트는 거짓(리소스 그대로).
static func load_default(for_play: bool = false) -> CoreData:
	var d := CoreData.new()
	d.tuning = load(DIR + "tuning.tres") as CoreTuning
	if for_play:
		d.tuning = d.tuning.duplicate() as CoreTuning
	var names: PackedStringArray = DirAccess.get_files_at(DIR + "foes/")
	var sorted: Array[String] = []
	for f in names:
		var n: String = f.trim_suffix(".remap")
		if n.ends_with(".tres"):
			sorted.append(n)
	sorted.sort()
	for n in sorted:
		var foe := load(DIR + "foes/" + n) as CoreFoeData
		if foe != null:
			d.foes.append(foe.duplicate() as CoreFoeData if for_play else foe)
	d.foes.sort_custom(func(a: CoreFoeData, b: CoreFoeData) -> bool: return a.order < b.order)
	if for_play:
		CoreTuneStore.apply(d)
	return d


func foe_by_id(id: StringName) -> CoreFoeData:
	for f in foes:
		if f.id == id:
			return f
	return null
