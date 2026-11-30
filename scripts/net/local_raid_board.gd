class_name LocalRaidBoard
extends RaidBoard
## 시험용 약탈 판(메모리). 테스트와 키 없는 실행에서 쓴다.

var villages: Dictionary = {}   ## 이름 → 마을 기록
var logs: Dictionary = {}       ## 공격자 → 마지막 약탈 기록


func ready() -> bool:
	return true


func publish(profile: Dictionary) -> bool:
	villages[str(profile.name)] = profile.duplicate(true)
	return true


func find(power: int, n: int, me: String, now: int) -> Array:
	return RaidBoard.pick_near(villages.values(), power, n, me, now)


func fetch(name: String) -> Dictionary:
	return (villages.get(name, {}) as Dictionary).duplicate(true)


func report(entry: Dictionary) -> bool:
	logs[str(entry.attacker)] = entry.duplicate(true)
	return true


func inbox(me: String) -> Array:
	return logs.values().filter(func(e: Dictionary) -> bool: return str(e.get("target", "")) == me)
