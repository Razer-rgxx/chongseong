class_name GameData
extends RefCounted
## 표 묶음. 상대 순서와 주인 목록은 여기 한 곳.

const FOE_IDS: Array[String] = ["novice", "warden", "frost", "hollow", "keeper"]
const WIELDER_IDS: Array[String] = ["wanderer", "smith", "old", "apprentice", "duelist"]

var tuning: Tuning
var foes: Array[FoeData] = []
var wielders: Array[WielderData] = []


static func load_all() -> GameData:
	var g := GameData.new()
	g.tuning = load("res://data/tuning.tres") as Tuning
	for id in FOE_IDS:
		g.foes.append(load("res://data/foes/%s.tres" % id) as FoeData)
	for id in WIELDER_IDS:
		g.wielders.append(load("res://data/wielders/%s.tres" % id) as WielderData)
	return g


func wielder(id: String) -> WielderData:
	for w in wielders:
		if w.id == id:
			return w
	return null
