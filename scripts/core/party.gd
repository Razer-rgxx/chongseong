class_name Party
extends RefCounted
## 나(칼)를 쥘 주인들의 무리. 싸움에는 active 한 명만 나가고, 쓰러지면 다음 주인이 나를 이어 쥔다.

var members: Array[WielderData] = []
var hp: Array[int] = []
var active: int = 0


static func of(list: Array[WielderData]) -> Party:
	var p := Party.new()
	for w in list:
		p.add(w)
	return p


func size() -> int:
	return members.size()


func add(w: WielderData) -> void:
	members.append(w)
	hp.append(w.hp)


func has(w: WielderData) -> bool:
	return members.has(w)


func member() -> WielderData:
	return members[active]


func alive(i: int) -> bool:
	return i >= 0 and i < hp.size() and hp[i] > 0


func living() -> int:
	var n := 0
	for i in hp.size():
		if hp[i] > 0:
			n += 1
	return n


## active 다음으로 살아 있는 주인(없으면 -1).
func next_alive() -> int:
	for k in range(1, members.size() + 1):
		var i := (active + k) % members.size()
		if alive(i) and i != active:
			return i
	return -1


func first_alive() -> int:
	for i in hp.size():
		if hp[i] > 0:
			return i
	return -1


func heal_all() -> void:
	for i in members.size():
		hp[i] = members[i].hp


func names() -> Array[String]:
	var out: Array[String] = []
	for w in members:
		out.append(w.name)
	return out


func snapshot() -> Array:
	var ids: Array = []
	for w in members:
		ids.append(w.id)
	return [ids, hp.duplicate(), active]
