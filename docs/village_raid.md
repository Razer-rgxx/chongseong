# 마을 약탈과 터렛 (2026-11-30)

> 사용자: "게임이 단편적이다 — 판 하나가 짧고 단순, 장소들이 따로 놂, 큰 목표가 없음.
> 내 마을을 꾸미고, 언덕 가는 길 반대로 나가면 다른 사람의 마을도 찾을 수 있고 약탈도 되며 그걸 지키기 위한 터렛도 있는 느낌."
> 고른 것: 남의 마을 = **진짜 다른 플레이어**, 약탈 = **직접 들어가 싸움**, 방어 = **터렛 배치 + 가끔 습격**.

## 왜

- 언덕·들판·무덤·미래·과거에서 얻은 조각과 재료가 **마을 → 방어 → 약탈 → 다시 마을**로 한 줄에 이어진다.
- 큰 목표: 내 마을을 단단하게 키우고, 더 센 마을을 턴다. 순위(약탈 세기)가 남는다.

## 한 바퀴

1. **터렛 놓기(마을).** 마을 둘레 정해진 자리(`RaidLayout.SLOTS`)에 가서 E → 터렛을 고른다. 값은 조각(+재료). 종류 넷(아래 표).
2. **창고.** 조각의 일부가 "털릴 수 있는 몫"(`Meta.raid_vault()` = 조각 × `vault_share`, 최대 `vault_cap`)이다. 나머지는 안전하다.
3. **올리기.** 마을에 들어서거나 터렛을 바꾸면 내 마을 기록(`RaidProfile`)을 GD-Sync 공개 문서 `raid/village`에 올리고, 약탈 세기 순위표 `raid_power`에 세기를 낸다.
4. **약탈.** 마을 남쪽 길(언덕 길 반대) 끝 표지판 E → 약탈 지도 창: 내 세기 근처의 플레이어 몇을 고른다(방패 중인 마을은 빠짐). 고르면 그 사람의 마을 기록을 받아 **약탈 장면**에서 짓는다: 그 사람의 마을 단계만큼의 집, 그 사람의 터렛(움직이지 않는 적), 창고(부수면 털림).
   - 터렛을 부순 비율 + 창고를 부쉈는지로 **약탈률**(0~100%)이 정해지고, 상대 창고 × 약탈률 × `loot_take`를 조각으로 받는다.
   - 쓰러지면 받은 것 없이 마을로(조각은 안 잃는다).
5. **털린 쪽.** 공격자가 약탈 기록 순위표 `raid_log`에 {대상, 가져간 조각, 시각}을 남긴다(공격자마다 마지막 한 건). 털린 사람은 다음에 마을에 들어설 때 `raid_log`를 훑어 자기 이름이 대상인 새 기록만 조각에서 빼고(`Meta.raid_seen`으로 한 번만), 소식으로 보여 주고, **방패**(`shield_hours`) 동안 약탈 목록에서 빠진다.
6. **습격(컴퓨터).** 판을 끝내고 마을에 돌아올 때 `raid_chance` 확률로 약탈자 무리가 온다(시대 균열 방어전 `RiftRaid.Defense`의 물결을 그대로 쓴다). 내 터렛이 함께 싸운다. 지면 창고 몫의 `raid_lose`를 잃는다.

## 터렛 넷 (`data/turrets/*.tres`, `TurretData`)

| id | 이름 | 내 마을에서(습격 때) | 남의 마을에서(약탈 때) |
| --- | --- | --- | --- |
| `crossbow` | 쇠뇌탑 | 사거리 안 가장 가까운 적을 쏜다 | 활잡이처럼 영주를 쏜다(움직이지 않음, 부술 수 있음) |
| `brazier` | 불 화로 | 둘레의 적을 태운다(지속 피해) | 둘레에 들어온 영주를 태운다 |
| `spikes` | 가시 함정 | 밟은 적을 찌른다 | 밟으면 영주가 찔린다(안 보이다 밟으면 드러남) |
| `palisade` | 목책 | 막힘(적이 돌아간다) | 막힘 + 부술 수 있음 |

수치(값·체력·사거리·피해·간격·반경)는 `TurretData`에만 둔다.

## 규칙 쪽 (기능팀)

- `Turrets`(scripts/core/turrets.gd, RefCounted, Rules 바깥): `Turrets.new(rules, defs, layout)`, 장면이 `rules.step()` 다음에 `step(dt)`. 내 마을 방어 모드만 쓴다(적을 `rules.hurt`로 때린다). 랜덤을 쓰지 않는다(가장 가까운 적, 같으면 id 작은 쪽).
- 남의 마을의 터렛은 `Rules.spawn_pack`의 적(EnemyData `raid_crossbow`·`raid_brazier`·`raid_palisade`·`raid_vault`, `speed` 0)으로 세운다. 가시 함정은 `Turrets`의 약탈 모드가 영주 자리를 보고 `rules._hurt_lord`로 찌른다.
- `RaidLoot`(scripts/core/raid_loot.gd, 정적): 창고 몫, 약탈률, 받는 조각, 털린 손해, 방패.
- `Meta`: `raid_defs`(자리 → 터렛 id), `raid_seen`(적용한 털림 기록), `raid_shield_until`(유닉스 초), `raid_wins`·`raid_taken`(기록), `raid_news`.
- 온라인: `RaidBoard`(인터페이스: `publish(profile)`, `find(power, n)`, `fetch(name)`, `report(target, taken)`, `inbox(me)`) — 시험용 `LocalRaidBoard`(메모리), 실제 `GdSyncRaidBoard`(문서 `raid/village` + 순위표 `raid_power`·`raid_log`). 키가 없으면 "GD-Sync 키가 없습니다".
- 수치: `data/raid.tres`(`RaidData`): `vault_share` 0.2, `vault_cap` 400, `loot_take` 0.8, `shield_hours` 8, `raid_chance` 0.25, `raid_lose` 0.5, 찾는 세기 폭 등.

## 만드는 순서

1. [x] **규칙과 데이터**(2026-11-30): `TurretData`(data/turrets 넷)·`RaidData`(data/raid.tres)·`RaidLayout`(자리 8)·`Turrets`(방어 모드 + 약탈 모드의 가시 함정)·`RaidLoot`·Meta 칸(`raid_*`, `place_turret`·`remove_turret`·`raid_profile`·`apply_raids`·`raid_win`·`raid_defense_lost`)·`RaidBoard`/`LocalRaidBoard`·`tests/raid_tests.gd`.
2. [ ] **내 마을 터렛**(모양팀 → 기능팀): 자리 표시·터렛 네 모양·쏘기/태우기 효과, 마을 E로 놓기·빼기 창, 습격(방어전 물결 + 내 터렛).
3. [ ] **약탈 장면**: 남쪽 길 표지판·약탈 지도 창·남의 마을 짓기(단계·터렛·창고)·약탈률 줄·결과 창.
4. [ ] **온라인 잇기**: `GdSyncRaidBoard`, 올리기·찾기·털림 받기·방패·소식. GD-Sync 관리 화면에서 순위표 `raid_power`·`raid_log`를 만들어야 한다(사용자).

## 정하지 않은 것

- 웹판은 GD-Sync 키가 없어서(GDD 2.14) 약탈 목록이 비어 있다. 습격 방어는 웹에서도 된다.
- 재료(나무·돌·쇠)도 털리게 할지: 처음에는 조각만.
