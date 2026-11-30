class_name RaidLoot
extends RefCounted
## 약탈 셈(정적, docs/village_raid.md): 창고 몫, 약탈률, 받는 조각, 마을 세기, 방패.


## 털릴 수 있는 조각.
static func vault(shards: int, rd: RaidData) -> int:
	return clampi(int(float(shards) * rd.vault_share), 0, rd.vault_cap)


## 약탈률(0~1): 부순 터렛·건물 비율과 창고를 부쉈는지. 터렛·건물이 없으면 창고가 전부.
static func rate(total: int, broken: int, vault_broken: bool, rd: RaidData) -> float:
	var v: float = 1.0 if vault_broken else 0.0
	if total <= 0:
		return v
	var t: float = clampf(float(broken) / float(total), 0.0, 1.0)
	return clampf(t * (1.0 - rd.vault_weight) + v * rd.vault_weight, 0.0, 1.0)


## 약탈로 받는 조각.
static func taken(vault_n: int, r: float, rd: RaidData) -> int:
	return int(floorf(float(vault_n) * clampf(r, 0.0, 1.0) * rd.loot_take))


## 마을 세기: 마을 단계 + 터렛 + 창고.
static func power(tier: int, placed: Dictionary, vault_n: int, defs: Dictionary, rd: RaidData) -> int:
	var p: int = tier * rd.power_per_tier + roundi(float(vault_n) * rd.power_per_vault)
	for k in placed:
		var D: TurretData = defs.get(StringName(str(placed[k])))
		if D != null:
			p += D.power
	return p


static func shielded(profile: Dictionary, now: int) -> bool:
	return int(profile.get("shield_until", 0)) > now
