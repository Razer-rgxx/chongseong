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


## 시험 마을 셋(변경 땅 4단계, 키 없이 돌릴 때): 이름·마을 단계·지은 건물·터렛(여러 시대)·주민·창고. 온라인(5단계)에서는 열린 방 목록이 대신한다.
func fill_test(d: GameData) -> void:
	var tests: Array[Dictionary] = [
		{"name": "잿빛 언덕", "tier": 3, "built": ["cottage", "woodcutter", "mason", "longhouse", "tower", "forge"],
			"defs": {"0": "crossbow", "1": "brazier", "6": "palisade", "7": "manual_blade", "3": "spikes"}, "residents": 4, "vault": 380},
		{"name": "북녘 개울", "tier": 1, "built": ["cottage", "wall", "tower"], "defs": {"2": "crossbow", "6": "bone_fence"}, "residents": 2, "vault": 120},
		{"name": "녹슨 탑", "tier": 2, "built": ["cottage", "cottage2", "forge", "stable"],
			"defs": {"0": "rail_turret", "1": "rune_pillar", "6": "tesla_coil", "7": "mine", "4": "cyber_blade"}, "residents": 3, "vault": 240},
	]
	for p in tests:
		p["power"] = RaidLoot.power(int(p.tier), p.defs, int(p.vault), d.turrets, d.raid)
		p["shield_until"] = 0
		publish(p)
