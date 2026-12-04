# 언덕 빌드 쌓기 (2026-12-03, 2026-12-04 멈춤)

> 2026-12-04 사용자가 멈추라고 했다. 모양팀이 만든 화면(아이콘·`BuildBar`·`MarkPick`·`BuildFx`·`shot_build`)은 남아 있고 어디에도 연결하지 않았다. 기능팀 규칙(6구역 포함)은 되돌렸다(커밋 9c7addf·5d9f93c를 되돌림).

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
