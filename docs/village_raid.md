# 마을 약탈과 터렛 (2026-11-30)

> 사용자: "게임이 단편적이다 — 판 하나가 짧고 단순, 장소들이 따로 놂, 큰 목표가 없음.
> 내 마을을 꾸미고, 언덕 가는 길 반대로 나가면 다른 사람의 마을도 찾을 수 있고 약탈도 되며 그걸 지키기 위한 터렛도 있는 느낌."
> 고른 것: 남의 마을 = **진짜 다른 플레이어**, 약탈 = **직접 들어가 싸움**, 방어 = **터렛 배치 + 가끔 습격**.

## 왜

- 언덕·들판·무덤·미래·과거에서 얻은 조각과 재료가 **마을 → 방어 → 약탈 → 다시 마을**로 한 줄에 이어진다.
- 큰 목표: 내 마을을 단단하게 키우고, 더 센 마을을 턴다. 순위(약탈 세기)가 남는다.

## 한 바퀴 (2026-11-30 다시 고침: 오픈월드, 마크에서 상대 기지 찾듯)

> 사용자: "판이 아니라 오픈월드인데 마크에서 상대 기지 찾는 것처럼." 고른 것: 남은 **마을만** 보인다(돌아다니는 사람은 안 보임), 마을은 **직접 탐험**으로 찾는다(지도 표시 없음).
> 그 전에 정한 것: 접속한 사람의 마을만 선다, 주민(NPC)도 막는다, 조각과 건물이 부서진다, 습격은 사람이 오는 것(컴퓨터 습격 없음), 방어자는 실시간으로 직접 막으러 간다.

1. **터렛 놓기(내 마을).** 마을 둘레 자리(`RaidLayout.SLOTS`)에서 E → 터렛. 값은 조각과 재료.
2. **변경 땅.** 마을 남쪽 길(언덕 길 반대)로 나가면 넓은 오픈월드 **변경 땅**(`scenes/frontier/frontier.tscn`, 들판처럼 걷고 탄다). 들판 무리·재료처럼 그냥 다닐 곳이기도 하다.
3. **마을이 서는 자리.** 접속해 있는(마을·들판·변경 땅에 있는) 플레이어마다 변경 땅의 **정해진 자리**(`FrontierLayout.SITES` 중 이름의 해시로 고른 곳, 겹치면 다음 자리)에 그 사람의 마을(건물·터렛·주민·창고)이 선다. 접속을 끊으면 사라진다. 자리가 늘 같아서 한 번 찾으면 다시 찾아갈 수 있다. 지도 표시는 없고, 멀리서 **연기·불빛·깃발**로 보인다. 방패 중인 마을은 서지 않는다.
4. **약탈 시작.** 남의 마을 경계 안으로 걸어 들어가면 그 사람에게 "누군가 마을에 들어왔다"가 뜨고, `call_time`초 뒤 실시간 싸움이 시작된다(방어자는 제 마을 창고 옆에 선다, 하던 일은 멈춘다).
5. **싸움(`RaidFight`, 결투 락스텝 위).** 방어자 영주·터렛·무기 든 주민 vs 공격자. 공격자는 창고·건물·터렛을 부순다. **정해진 판 시간은 없다.**
   - 공격자가 쓰러지면 **막음**(공격자는 마을 밖 들어온 자리 근처에서 깬다).
   - 창고를 부수면 **털림**(바로 끝).
   - 공격자가 마을 가장자리로 **빠져나가면** 그때까지 부순 만큼.
   - `raid_time`(10분)은 끊긴 싸움을 끝내는 안전 상한뿐.
6. **결과.** 약탈률 × 방어자 창고 몫 × `loot_take`만큼 공격자가 받고 방어자는 잃는다. 부순 건물은 방어자 마을에서 망가진다(시대 균열의 수리). 털린 방어자는 방패(`shield_hours`) 동안 변경 땅에 마을이 안 선다. 도중에 나가면 나간 쪽이 진 것으로 본다.

## 터렛 넷 (`data/turrets/*.tres`, `TurretData`)

| id | 이름 | 방어자 편에서 |  |
| --- | --- | --- | --- |
| `crossbow` | 쇠뇌탑 | 사거리 안 가장 가까운 적을 쏜다 | 활잡이처럼 영주를 쏜다(움직이지 않음, 부술 수 있음) |
| `brazier` | 불 화로 | 둘레의 적을 태운다(지속 피해) | 둘레에 들어온 영주를 태운다 |
| `spikes` | 가시 함정 | 밟은 적을 찌른다 | 밟으면 영주가 찔린다(안 보이다 밟으면 드러남) |
| `palisade` | 목책 | 막힘(적이 돌아간다) | 막힘 + 부술 수 있음 |

수치(값·체력·사거리·피해·간격·반경)는 `TurretData`에만 둔다.

## 규칙 쪽 (기능팀)

- `Turrets`(scripts/core/turrets.gd): 장면이 rules.step 다음에 `step(dt)`. 1단계는 적을 때리는 모드였고, 2단계에서 **공격자 영주(그림자 적 `Enemy.seat`)만** 노리게 한다. 랜덤 없음.
- `Guards`(새): 주민 방어병. 마을 주민 수(`Meta.residents`)만큼 방어자 편으로 서서 공격자에게 다가가 벤다. 수치는 `RaidData`.
- 창고·건물 표적은 부술 수 있는 움직이지 않는 표적(`EnemyData` `raid_vault`·`raid_house`, speed 0). 공격자만 때릴 수 있다.
- `RaidLoot`(정적): 창고 몫, 약탈률, 받는 조각, 세기, 방패. 2단계에서 약탈률에 건물 몫을 더한다.
- `Meta`: `raid_defs`·`raid_seen`·`raid_shield_until`·`raid_wins`·`raid_taken`·`raid_lost`·`raid_news`. 결과는 `raid_win`(공격자)·`raid_lose`(방어자: 조각 + 망가짐).
- 온라인: 방 열기·찾기·들어가기는 결투의 `GdSyncLink`를 넓힌 `RaidLink`(꼬리표 `raid`, 방 정보에 마을 기록). 싸움은 결투의 `Lockstep` 그대로. 시험은 `LoopLink`.
- 수치: `data/raid.tres`(`RaidData`).

## 만드는 순서 (2026-11-30 오픈월드로 고침)

1. [x] **규칙과 데이터**(2026-11-30): 터렛 넷·`RaidData`·자리 8·`Turrets`·`RaidLoot`·Meta 칸·`RaidBoard`/`LocalRaidBoard`·테스트.
2. [x] **약탈 싸움 규칙**(2026-11-30): `RaidFight`(Rules 결투 위: 자리 0 방어자·1 공격자, 창고·건물·터렛·주민 방어병, 터렛·방어병이 `_duel_hurt`로 공격자를 때림, 방어자 다시 일어섬). 오픈월드로 고침: 공격자는 들어온 자리에서 시작(`start(검, 검, 들어온 자리)`), 끝은 쓰러짐·창고·**빠져나감**(`exit_margin`, 가장자리에서 들어오자마자는 안 셈), `raid_time`은 안전 상한. `Rules.raid`가 있으면 결투식 판 끝내기를 건너뛰고 `state_hash`에 약탈 상태. `Meta.raid_lose`·`raid_win`. 테스트 27(락스텝 같음, 진짜 휘두르기 포함). 목책은 아직 부술 표적뿐.
3. [x] **내 마을 터렛**(2026-11-30, 모양팀 → 기능팀): 모양팀이 14종 모양(`TurretArt`)·효과(`TurretFx`)·빈 자리 표시·무기 든 주민(`NpcModel.arm`). 기능팀: `TurretData.era`·`act`·`full_name()`과 새 10종 표(`data/turrets/4_manual_blade` … `13_cyber_blade`), `Turrets`·`RaidFight`가 act로 돈다(blade는 둘레 모두를 한 번에 베고 바깥으로 민다, 신호 `bladed`, 약탈 싸움은 `turret_fired`, shoot·blade는 공격자를 민다, 살아 있는 벽 `RaidFight.wall_blockers()`), `Meta.turret_unlocked`(과거 `past_open()`, 미래 `rift_open()`, `place_turret`이 확인), `RaidLayout.SIZE`(50×24)로 가장자리. 마을(lobby.gd): 자리 8을 집·문 앞·길·목책에서 비키게 옮겼다(북문 안 양옆, 서쪽 집 사이·남서 모퉁이, 바깥 터 동쪽 끝, 남쪽 길 양옆), 빈 자리는 표시·놓인 자리는 터렛, 다가가면 Band, E로 고르기 창(`LobbyHud.open_turret`: 열린 것만 시대별, 이름·값·하는 일, 놓기 / 놓인 자리는 빼기). 벽은 반지름만큼, 서 있는 터렛은 몸(0.55칸)만큼 마을 막힘에 들고 함정은 안 막는다. 균열 방어전(`lobby._start_defense`)에서 `Turrets`(defend)가 rules.step 다음에 돌고 `TurretFx`가 그리며, 일하는 주민은 숨지 않고 창·방패를 든다(모양만). 관리 `터렛 전부`·`터렛 끔`(그 세션 동안 잠금·값 없이 놓기). 그림 `scripts/debug/shots/shot_village_turrets.gd`.
4. [x] **변경 땅**(2026-11-30, 모양팀 → 기능팀): 모양팀이 땅·꾸밈(`FrontierBuilder`)·남의 마을 모양(`RaidVillage`, 연기·불빛·깃발·부서짐). 기능팀: `FrontierLayout`(scripts/frontier/frontier_layout.gd: 크기 200×160, 입구·`START`·`EXIT_AT`, 마을 자리 8 `SITES`(개울 비킴, 입구에서 가깝고 먼 곳), 이름 해시(djb2) `site_for`(찬 자리면 다음), 무리 넷 `PACKS`(id `fr_`, `spawn_pack(id, def)`, 보상은 들판처럼 `field_clear`), 마을 막힘 `village_blockers`(목책·남쪽 틈·안쪽 목책 문·집·창고·터렛 몸), 방어자 검 `defender_sword`). 흐름 `FrontierRaid`(scripts/core, 노드 없음: `place`(이름 순, 나·방패 빼고) → `watch`(목책 안 = 남쪽 틈으로만, `call_time` 뒤 참, 나가면 취소) → `begin`(변경 땅 Rules.rng에서 시드, 새 Rules 위 `RaidFight`, Grid는 마을 크기, 준비 시간 없음) → `step`(방어자 빈 입력, 공격자 막힘 밀기) → `ended`·`back_to`(막히면 남쪽 틈 밖 `WAKE_OUT`, 체력 `WAKE_HP`)). `RaidFight.target_broken`을 실제로 낸다. 장면 `frontier.gd`: 땅·마을(함정 숨김)·막힘·무리·카메라·HUD, 약탈 중에는 마을 원점 뿌리(`_raid_root`) 아래에 두 영주·방어병(사냥꾼 몸 + `arm`)·판정 효과·`TurretFx`, 부서지면 `RaidVillage.set_broken`, 창고 체력 막대, 끝나면 `Meta.raid_win`·`board.report`·털렸으면 방패(`publish`). 마을 남쪽 길 끝(`lobby.south_at`) E → `LobbyHud.open_field_pick(true)` → `frontier_go`, 돌아오면 `Meta.wake_at_south`. 시험 마을 셋 `LocalRaidBoard.fill_test`. 관리 `변경`. 재료 줍기는 없음(들판 표에 묶여 있어 뺌). 테스트 47, 그림 `scripts/debug/shots/shot_frontier_play.gd`.
5. [ ] **온라인 잇기**: 접속하면 내 마을 기록을 GD-Sync 방(꼬리표 `raid`)으로 열고, 변경 땅에 들어가면 열린 방 목록으로 마을을 세운다. 경계에 들어가면 그 방에 들어가 방어자를 부르고 락스텝 `RaidFight`. 방어자 쪽은 제 마을 장면에서 같은 싸움을 돈다. 결과 반영·방패·소식.

## 터렛 시대별 목록 (2026-11-30 사용자: "터렛 종류를 많이, [미래] 사이버 칼 터렛, [현재(대체 낱말)] 수동 칼 터렛(이름만 수동)처럼")

"현재"의 대체 낱말은 **당대**. 이름 앞에 시대 꼬리 `[과거]`·`[당대]`·`[미래]`를 붙인다(`TurretData.era`: `past`·`now`·`future`, 이름은 `TurretData.full_name()`).
과거 터렛은 `Meta.past_open()`, 미래 터렛은 `Meta.rift_open()` 뒤에만 고르기 창에 뜬다(잠긴 것은 보이지 않는다). 하는 일(`TurretData.act`)은 다섯 가지뿐이다.

| act | 하는 일 |
| --- | --- |
| `shoot` | 사거리 안 가장 가까운 하나를 쏜다(밀기 `knock`) |
| `aura` | 둘레 모두를 태운다(지속 피해, `burn`) |
| `trap` | 숨어 있다가 밟은 것을 찌른다(`hidden`) |
| `wall` | 막힘(`blocks`, 반지름 `reach`), 부술 수 있다 |
| `blade` | 둘레 모두를 한 번에 베고 바깥으로 민다(`knock`), 화면은 칼날이 돈다 |

| 파일 | id | 이름 | act |
| --- | --- | --- | --- |
| 0 | `crossbow` | [당대] 쇠뇌탑 | shoot |
| 1 | `brazier` | [당대] 불 화로 | aura |
| 2 | `spikes` | [당대] 가시 함정 | trap |
| 3 | `palisade` | [당대] 목책 | wall |
| 4 | `manual_blade` | [당대] 수동 칼 터렛 (이름만 수동, 저절로 돈다) | blade |
| 5 | `rune_pillar` | [과거] 룬 돌기둥 (번개를 쏜다) | shoot |
| 6 | `dragon_maw` | [과거] 용숨 화구 | aura |
| 7 | `bone_fence` | [과거] 거인 뼈 울타리 | wall |
| 8 | `bronze_wheel` | [과거] 청동 칼 바퀴 | blade |
| 9 | `rail_turret` | [미래] 레일 포탑 (멀리, 느리게, 세게) | shoot |
| 10 | `tesla_coil` | [미래] 전류 코일 | aura |
| 11 | `mine` | [미래] 압력 지뢰 | trap |
| 12 | `laser_wall` | [미래] 레이저 장벽 | wall |
| 13 | `cyber_blade` | [미래] 사이버 칼 터렛 | blade |

## 3·4단계 팀 약속 (2026-11-30)

- 터렛 모양: `TurretArt.build(id: StringName) -> Node3D` (scripts/lobby/turret_art.gd, 모양팀). 원점 = 바닥 가운데, 높이 +Y, 1칸 = 2m. 숨은 함정은 `TurretArt.set_shown(node, bool)`.
- 터렛 효과: `TurretFx` (scripts/world/turret_fx.gd, 모양팀, Node3D). `shot(from: Vector3, to: Vector3, id)`, `aura(at: Vector3, reach_m: float, id)`, `stab(at: Vector3, id)`, `blade(node: Node3D, at: Vector3, reach_m: float, id)`(칼날 돌기), `wall_hit(at: Vector3, id)`, `broken(at: Vector3, id)`.
- 자리 표시: `TurretArt.slot_marker() -> Node3D`(빈 자리, E 안내는 `Band`), 갤러리 `scripts/debug/shots/shot_turrets.gd`.
- 무기 든 주민: `NpcModel`에 `arm(on: bool)`(창·방패를 쥔다, 모양팀). 약탈·방어 때만 켠다.
- 변경 땅(4단계): 장면 `scenes/frontier/frontier.tscn`(`frontier.gd`, 기능팀), 자리·수치 `FrontierLayout`(scripts/frontier/frontier_layout.gd, 기능팀: 크기, 마을 입구, `SITES`, 무리, 재료), 땅·꾸밈 `FrontierBuilder`(scripts/frontier/frontier_builder.gd, 모양팀: `build(root, size, sites, entry)`, 높이 `walk_height(cells)`, 자리 높이 `site_y(i)`, 막힘 원 `circles`), 남의 마을 짓기 `RaidVillage`(scripts/frontier/raid_village.gd, 모양팀: `build(profile, d) -> Node3D`, 놓기 `position = (site.x*2, site_y(i), site.y*2)`, 원점 = 마을 칸 (0,0), 건물은 `BuildingData.plot`, 터렛은 `RaidLayout.SLOTS`에 TurretArt, 창고는 `RaidLayout.VAULT`, 멀리서 보이는 연기·불빛·깃발 `beacon` 노드 포함, 부서짐 `RaidVillage.set_broken(node, kind, id)`).
- 마을 크기: 약탈 마을은 `RaidLayout.SIZE`(Vector2, 마을 칸). 변경 땅 안에서 그 자리에서 싸운다(장면을 바꾸지 않음): 마을 칸 = 변경 땅 칸 − 자리 원점. `RaidFight`는 `Grid.size` 대신 `RaidLayout.SIZE`로 가장자리를 본다.
- 시험 마을: `LocalRaidBoard`에 가짜 마을 기록 셋(이름·건물·터렛·주민·창고)을 넣고, 방어자 영주는 가만히 선다(온라인 5단계에서 사람이 됨).

## 고친 것 (2026-12-01)

- 약탈 중 카메라가 목책·집 뒤에 걸려 영주가 가려졌다 → `camera_rig`의 가림 처리(`occluders_rects`, 몸통 높이에서 카메라까지의 선이 높이 `occluder_height` 아래로 막힘을 지나면 그 앞으로 당기고, 풀리면 천천히 물러남). 변경 땅이 마을의 목책·집 막힘을 넘긴다(작은 터렛 원은 안 셈). 그림 `shot_frontier_play.gd`(`frontier_raid_wall.png`).

## 정하지 않은 것

- 웹판은 GD-Sync 키가 없어서(GDD 2.14) 약탈 목록이 비어 있다. 습격 방어는 웹에서도 된다.
- 재료(나무·돌·쇠)도 털리게 할지: 처음에는 조각만.
