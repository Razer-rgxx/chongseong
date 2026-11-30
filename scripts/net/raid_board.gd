class_name RaidBoard
extends RefCounted
## 약탈 온라인 인터페이스(docs/village_raid.md). 시험용 LocalRaidBoard(메모리)와 GdSyncRaidBoard(4단계)가 바꿔 낀다.
## 마을 기록(profile): {name, tier, defs(자리 → 터렛 id), vault, power, shield_until}.
## 약탈 기록(entry): {attacker, target, taken, at}. 공격자마다 마지막 한 건만 남는다(GD-Sync 순위표가 그렇다).
## 함수는 GD-Sync처럼 await로 불러도 되게 값을 바로 돌려준다.

func ready() -> bool:
	return false


func why_not() -> String:
	return "온라인 약탈을 쓸 수 없습니다."


func publish(_profile: Dictionary) -> bool:
	return false


## 내 세기 근처의 마을 n개(나와 방패 중인 마을은 뺀다). 가까운 세기부터.
func find(_power: int, _n: int, _me: String, _now: int) -> Array:
	return []


func fetch(_name: String) -> Dictionary:
	return {}


func report(_entry: Dictionary) -> bool:
	return false


## me가 털린 기록들.
func inbox(_me: String) -> Array:
	return []


## 공통: 세기가 가까운 순서로 n개(방패·나 빼고).
static func pick_near(profiles: Array, power: int, n: int, me: String, now: int) -> Array:
	var c: Array = profiles.filter(func(p: Dictionary) -> bool: return str(p.get("name", "")) != me and not RaidLoot.shielded(p, now))
	c.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da: int = absi(int(a.get("power", 0)) - power)
		var db: int = absi(int(b.get("power", 0)) - power)
		return da < db or (da == db and str(a.name) < str(b.name)))
	return c.slice(0, n)
