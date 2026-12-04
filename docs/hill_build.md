# 언덕 빌드 쌓기 (2026-12-03)

> 사용자: 언덕이 재미없는 이유는 "싸움이 단조로움(가장 큼), 판이 너무 김, 보상이 안 느껴짐". 고칠 방향은 "빌드 쌓기"(뽑은 검의 각인·능력이 서로 이어져 판마다 다른 조합이 완성된다).

## 한 줄

각인 36종을 **여섯 갈래**로 묶는다. 같은 갈래가 2·4·6개 모이면 **싸우는 방식이 바뀌는 효과**가 켜진다. 판 안에서만 쌓이고 판이 끝나면 사라진다.

## 갈래와 효과 (수치는 `data/build.tres` BuildData)

| 갈래 | id | 각인 | 2 | 4 | 6 |
| --- | --- | --- | --- | --- | --- |
| 칼날 | `edge` | edge, long_edge, wide_edge, pierce, crowd_cut, heavy | 세 번째 베기마다 검기가 앞으로 날아간다 | 검기가 두 갈래 | 베기 범위 +30%, 검기가 꿰뚫는다 |
| 피 | `blood` | bleed, leech, blood_price, execute, last_blow, frenzy | 쓰러뜨리면 체력 2 | 체력 절반 아래면 피해 +25% | 쓰러뜨린 적이 피로 터져 둘레를 친다 |
| 원소 | `element` | ember, frost, lightning, dawn, finisher, giant_slayer | 맞힌 적이 3초 탄다 | 타던 적이 쓰러지면 터진다 | 다섯 번째 베기마다 번개가 셋을 잇는다 |
| 바람 | `wind` | light, swift_feet, dash_cut, afterimage, quick_swap, light_hand | 구르기 쉬는 시간 −30% | 구르며 지난 자리를 벤다 | 구른 뒤 1초 안 다음 베기가 치명 |
| 쇠 | `iron` | sturdy, parry, thorns, endure, shove, whetstone | 반격하면 충격파 | 받는 피해 −20% | 반격하면 둘레 모두 기절 |
| 사냥 | `hunt` | hunt, first_strike, backstab, wraith_slayer, luck, crude | 쓰러뜨리면 다음 베기 +50% | 정예·우두머리에게 피해 +30% | 연쇄 3마다 분신이 한 번 벤다 |

- 셈: **쥔 두 칸 검의 각인** + **영주 새김**(아래). 같은 각인이 겹쳐도 하나씩 센다.
- 화면: 왼쪽 아래 검 카드 위에 갈래 여섯 칸(아이콘 + 숫자, 2·4·6에 눈금). 켜질 때 그 갈래 빛으로 화면 가장자리가 한 번 번쩍.

## 영주 새김 (보상이 느껴지게)

- 밤(정산)을 이길 때마다 **새김 고르기**: 각인 셋 중 하나를 영주 몸에 새긴다(판 동안, 검이 부러져도 남음, 최대 6).
- 셋은 지금 모은 갈래 쪽으로 조금 기운다(같은 갈래 하나는 꼭 나온다). 고르기 창은 각 카드에 "이걸 고르면 칼날 3 → 4: 검기가 두 갈래"처럼 **다음에 켜질 것**을 보여 준다.
- 글에는 가운뎃점(·)을 쓰지 않는다(사용자 2026-12-03).

## 판 길이

- 10구역 → **6구역**: 기슭, 비탈, 바위턱, 안개 띠, 칼바람 마루, 정상(언덕지기). `RunData.zone_names`와 구역 표를 6줄로.
- 한 판 목표 15~20분.

## 팀 약속

- 기능팀: `BuildData`(`data/build.tres`: 갈래 id·이름·색·각인 목록·단계별 수치), `Build`(scripts/core/build.gd, 노드 없음: `counts(rules) -> Dictionary`, `tier(school) -> int`(0/2/4/6 중 켜진 단계), 효과 훅은 `Powers`가 부르는 자리에), `Rules.lord_marks: Array[StringName]`(새김), `Rules.mark_offer: Array`(고르기 대기, 틈 사이 함수 `choose_mark(i)`), 신호 `build_tier_up(school, tier)`, `mark_offered(options)`. 검기·폭발·번개·분신은 기존 `Rules.projectiles`·`Rules.effect`로. 결정성·`state_hash` 포함. 테스트.
- 모양팀: 갈래 아이콘 6개(`assets/ui/build/<id>.svg`), 갈래 줄 HUD 위젯 `BuildBar`(scripts/ui/build_bar.gd: `set_counts(dict)`, `flash(school, tier)`), 새김 고르기 창 `MarkPick`(scripts/ui/mark_pick.gd: `open(options: Array[Dictionary])`, 신호 `picked(i)`, 각 옵션 {key, name, text, school, from, to, unlock_text}), 효과 그림 `BuildFx`(scripts/world/build_fx.gd: `slash_wave(from, dir, pierce)`, `blood_burst(at)`, `burn(at)`, `burn_burst(at)`, `chain_bolt(points)`, `dash_cut(from, to)`, `shock(at, r)`, `stun_ring(at, r)`, `ghost_cut(at, dir)`, `tier_flash(school)`), 갤러리 `scripts/debug/shots/shot_build.gd`.

## 기능팀이 정한 것 (2026-12-03)

- 데이터: `BuildData`(scripts/core/data/build_data.gd, `data/build.tres`). 갈래 id·이름·색·각인 key(data/inscriptions의 한국어 key)·단계 글·모든 수치. 효과 피해 배수(`…_mult`)는 쥔 검의 한 번 휘두르기 피해(`Powers.stats().dmg`)에 곱한다.
- 규칙: `Build`(scripts/core/build.gd, 노드 없음, `Rules.build`). `Build.counts(rules)`(갈래 id → 수), `Build.tier(rules, school)`. 효과 자리는 `Powers`(stats·swing_damage·strike·after_strike·on_kill·lord_damage·dash_cooldown·on_dash·dash_tick·tick·enemy_tick)와 `Moves`(attack 뒤 `on_swing`, parried 뒤 `on_counter`).
- 켜는 곳: `Rules.build_default`(static, main·hill_sim·테스트가 켠다, `events_default`처럼)와 `Build.active`(결투·들판·마을 허수아비·약탈이면 꺼짐). 그래서 들판·무덤·미래·과거·결투·약탈에는 빌드가 없다.
- 새김: 갈래 셈에만 든다(각인의 효과 자체는 붙지 않는다). 셋 중 하나는 지금 가장 많은 갈래(모두 0이면 rng로 한 갈래), 나머지 둘은 36 중 겹치지 않게. 자리는 섞는다. 최대 6이면 건너뛴다.
- 흐름: 밤을 이기면 `_end_night`가 `mark_offer`를 채우고 `mark_offered`(낮으로 바뀌고 틱은 멈춘다) → `choose_mark(i)` → `_offer_path`(갈림길). 정상 밤을 이기면 판이 끝나므로 새김 없음.
- 칼날 검기: `Moves.shoot_wave` → `Rules.projectiles`의 종류 `build_wave`(내구·큰 베기 아님, `Projectile.pierce`가 false면 처음 맞힌 적에서 사라진다). MoveFx는 그리지 않고 BuildFx가 그린다.
- 원소 화상: 적 상태 `Enemy.scorch_t`·`scorch_dps`(state_hash에 듦). 기존 불(`Enemy.burn`, 불씨 각인)과 따로다.
- 6구역: `RunData.zone_names` 6, `zone_luck` 6. 적 세기 표(`zone_hp`·`zone_damage`·`attack_tokens`·새 적 확률)는 10단계 그대로 두고 언덕 구역 → 세기 단계를 `RunData.zone_power` [0, 2, 4, 6, 8, 9]로 고른다(`Rules.power_zone`, 들판·결투는 구역 수 그대로). 들판·무덤 무리가 구역 수를 세기로 쓰고 있어서 표를 줄이지 않았다.
- 조각·재료: 구역이 줄어 `MetaData.per_zone` 10 → 18, 재료 구역당 나무·돌 2 → 4, 쇠 1 → 2(정상까지의 합이 예전과 비슷). 마을 단계의 시작 구역 `tier_start_zone` [1, 3, 5, 7] → [1, 2, 3, 4].
- 옛 저장: `hill_zones`가 없는 저장은 10구역 기록으로 보고 최고 기록이 10을 넘었으면 이긴 것, 아니면 기록을 6/10로 줄인다(올림). 새 저장은 `hill_zones`를 적는다.

### 화면 신호

| 신호 | 언제 | 정보 |
| --- | --- | --- |
| `build_changed(counts)` | 갈래 수가 바뀔 때(틱 처음, 새김) | 갈래 id(String) → 수 |
| `build_tier_up(school, tier)` | 단계가 오를 때 | 갈래 id, 2·4·6 |
| `mark_offered(options)` | 밤을 이긴 뒤 | MarkPick 옵션 그대로 {key, name, text, school, from, to, unlock_text} |

### effect 표 (`Rules.effect(kind, at, info)`, at은 칸)

| kind | 갈래·단계 | at | info | 그림 |
| --- | --- | --- | --- | --- |
| `build_wave` | 칼날 2·4·6 | 쏜 자리(영주) | dir(Vector2), pierce, dist(칸), time(초) | `BuildFx.slash_wave` |
| `build_burn` | 원소 2 | 타는 적 | (없음), 0.25초마다 | `BuildFx.burn` |
| `build_blast` | 원소 4 | 쓰러진 적 | radius(칸) | `BuildFx.burn_burst` |
| `build_bolt` | 원소 6 | 영주 | points(PackedVector2Array, 영주 → 적들) | `BuildFx.chain_bolt` |
| `build_blood` | 피 6 | 쓰러진 적 | radius | `BuildFx.blood_burst` |
| `build_dash_cut` | 바람 4 | 구르기 시작 | to(끝 자리) | `BuildFx.dash_cut` |
| `build_crit` | 바람 6 | 영주 | (없음) | 화면 번쩍 |
| `build_shock` | 쇠 2 | 영주 | radius | `BuildFx.shock` |
| `build_stun` | 쇠 6 | 영주 | radius, time | `BuildFx.stun_ring` |
| `build_ghost` | 사냥 6 | 베인 적 | dir(Vector2) | `BuildFx.ghost_cut` |

## 한 일

- 2026-12-03 모양팀: 갈래 아이콘 6, `BuildBar`, `MarkPick`, `BuildFx`, 갤러리 `shot_build`.
- 2026-12-03 기능팀: `BuildData`·`Build`·`Rules.lord_marks`/`mark_offer`/`choose_mark`, 여섯 갈래 × 3단계 효과, 새김 고르기, 6구역(`zone_power`), Hud(검 카드 위 갈래 줄, 새김 창)와 main 연결, `tests/build_tests.gd`, hill_sim 봇이 새김을 고른다.
