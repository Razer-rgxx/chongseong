class_name GameData
extends RefCounted
## 표 묶음. 싸움 순서와 주인 목록은 여기 한 곳.

const FOE_IDS: Array[String] = ["novice", "warden", "frost", "hollow", "keeper"]
const FIGHT_IDS: Array[String] = ["f1", "f2", "f3", "f4", "f5"]
const WIELDER_IDS: Array[String] = ["wanderer", "smith", "old", "apprentice", "duelist"]

var tuning: Tuning
var foes: Array[FoeData] = []
var fights: Array[FightData] = []
var wielders: Array[WielderData] = []


static func load_all() -> GameData:
	var g := GameData.new()
	g.tuning = load("res://data/tuning.tres") as Tuning
	for id in FOE_IDS:
		g.foes.append(load("res://data/foes/%s.tres" % id) as FoeData)
	for id in FIGHT_IDS:
		g.fights.append(load("res://data/fights/%s.tres" % id) as FightData)
	for id in WIELDER_IDS:
		g.wielders.append(load("res://data/wielders/%s.tres" % id) as WielderData)
	return g


func foe(id: String) -> FoeData:
	for f in foes:
		if f.id == id:
			return f
	return null


## 싸움 i의 상대 무리(나오는 차례대로).
func fight_foes(i: int) -> Array[FoeData]:
	var out: Array[FoeData] = []
	for id in fights[i].foe_ids:
		out.append(foe(id))
	return out


func wielder(id: String) -> WielderData:
	for w in wielders:
		if w.id == id:
			return w
	return null
