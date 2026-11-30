# 손맛 꾸밈 (2026-11-28)

화면 연출만이다. `Rules`·규칙 상태·`state_hash`는 안 바뀌고, 랜덤은 화면 쪽 것을 쓴다. **조절 상수와 색 역할은 모두 `scripts/world/juice.gd`(`Juice`) 한 곳.** 웹판(`WebQuality.on()`)은 점광원을 아예 만들지 않고 알갱이를 `WEB_KEEP`(50%)로 줄이며 가장자리 안개를 안 만든다.

| # | 무엇 | 어디 |
| --- | --- | --- |
| 1 | 맞은 자리 점광원(0.1초, 풀 `HIT_LIGHT_POOL`개 돌려 씀) | `HitFx.hit_light`(blood/wisp/sparks가 부름) |
| 2 | 멈춤 프레임(`HOLD_TIME`) 동안 피·조각을 `HOLD_SPEED`로 붙잡았다 풂 | `HitFx._hold` |
| 3 | 꾸밈 통·상자·항아리·작은 돌이 베기(`move_started`/`move_area`) 근처에서 튀고 넘어짐. "kickable" 모임에 넣은 것만(막힘 표의 것은 안 넣음) | `PropKick`, 무덤 `CryptBuilder._props`·들판 불탄 마을 `FieldBuilder`·작은 돌 `_scatter` |
| 4 | 큰 베기·쓰러뜨림 때 화각을 좁혔다 돌아옴(흔들기·`fov_kick`과 따로) | `camera_rig.pinch`, `HitFx.struck`가 부름 |
| 5 | 갑옷 적(방패·우두머리·보스·무덤 기사·금고지기)과 발검 반격(칼 부딪힘)에 주황 불꽃과 쇳조각 | `HitFx.sparks`, `Juice.armored` |
| 6 | 체력이 깎일수록 몸이 아주 약하게 어둡고 붉게(`WOUND_MAX` 0.22) | `EnemyView._paint` |
| 7 | 환경광을 더 어둡게(`AMBIENT_*_MUL`), 불빛은 따뜻하고 둥글게(`TORCH_ATTEN`·`TORCH_ENERGY_MUL`) | main `_set_light`, field `_blend`, crypt, `LordView.torch`, 무덤 횃불 |
| 8 | 언덕 싸움터 가장자리 낮은 안개 | `EdgeFog`(main `_build_world`) |
| 9 | 색 역할: 영주 놋쇠·흰빛, 적 눈 차가운 파랑(정예·보스만 금빛), 때리기 직전 눈이 붉게, 위험 자국 붉은색 | `Juice` 색 상수, `EnemyArt.EYE_COLORS`·`EnemyView`·`EnemyFx.RED` |
| 10 | 쿼터뷰(V)일 때만 영주 발밑 옅은 고리 | `QuarterRing`(main·field·crypt) |

그림: `scripts/debug/shots/shot_juice.gd -- before|after [hill crypt quarter field]`(`--fixed-fps 30`, 한 장면에 몇 분) → `/home/claude/shots/juice_*.png`.

## 2026-11-28 보강
- 화각 조임: 목표로 빠르게 들어가고(`FOV_PINCH_ATTACK`) 0.05초 머문 뒤 `FOV_PINCH_DECAY`로 돌아온다. 큰 베기 5도, 마무리 6.5도. 미래·과거·마을 방어전도 `HitFx.struck`를 부른다.
- 피 붙잡기: 멈춤 프레임이 없어도 최소 `HOLD_MIN`(0.06초).
- 물건 튀기: `PropKick.setup`이 한 프레임 뒤 장면을 훑어(`_scan`) 작은 꾸밈(발자국 `SCAN_XZ`, 높이 `SCAN_Y_MIN~MAX`)을 모은다. 스크립트·빛·입자·뼈대·막힘 표 위의 것과 큰 것은 뺀다. 언덕·들판·무덤·미래·과거에 붙는다(마을 아님). 8m 칸 공간 해시로 근처만 검사, 튄 뒤 `height_of`로 비탈에 내려앉는다.
- 체력 젖음: 재질을 바꾸지 않고 몸 메시마다 `material_overlay`(어두운 핏빛, 체력 90% 아래부터, 0이면 `WOUND_ALPHA`)를 얹어 Mixamo·셰이더·도형을 모두 덮는다.
- 빛: 환경광 `AMBIENT_*_MUL` 더 낮게, 횃불 반경 `TORCH_RANGE_MUL`·세기 `TORCH_ENERGY_MUL` 키움. 가장자리 안개는 장막 둘(안쪽 `EDGE_FOG_INSET`), 높이 7m.

- 2026-11-29: 자동 모으기가 불빛·입자가 바로 달린 작은 꾸밈(횃불·등불)을 통째로 건너뛴다(`PropKick._fixture`). 전에는 무덤 횃불 기둥만 떨어져 날아가고 불은 제자리에 남았다. 그림 `scripts/debug/shots/gif_prop_kick.gd`(낮 들판).
- 2026-11-29 "튀는 게 이상하다": 들판 재료 줍는 자리(`mat_*`, 상호작용)가 꾸밈으로 잡혀 큰 바위·얇은 판이 튀던 것을 뺐다. 자동 모으기는 발자국 1m 이하(`SCAN_XZ`), 가장 얇은 쪽 0.1m 이상(`SCAN_THIN`)만. 내려앉을 때 원래 기울기로 돌아오고(판이 세워진 채 멈추던 것 고침) 통·항아리만 옆으로 눕는다(`kick_round`, `KICK_SETTLE` 0.15초).
- 2026-11-29 "어색해": 칼이 지나가는 때(동작 시간의 `KICK_DELAY_FRAC`, 늦게 터지면 그 delay)에 튀고, 덜 멀리(`KICK_SPEED` 3.4)·무겁게(`KICK_GRAVITY` 18) 날아 한두 번 튕긴 뒤(`KICK_BOUNCE`) 땅에서 미끄러지고 구르다 선다(`KICK_FRICTION`). 막힘 표(담·벽)는 뚫지 않고 되튄다(`KICK_WALL`). 항아리 기본 도형을 공에서 몸통·목 모양으로.
- 2026-11-30 "카메라 기울기, 카드 빛 받침줄·배경 흐림, 티 안 나게 다가가는데 때리는 손맛": (같은 날 넣었던 만화식 집중선 `FocusFx`는 "구리다"로 뺐다.)
  - **카메라 타격 반동**(`camera_rig.impact`, `Juice` "11. 카메라 타격 반동"): 맞힐 때마다 맞은 쪽으로 몇 도 기울고(`CAM_TILT_DEG` 2.4도), 0.3m쯤 다가가고(`CAM_PUSH`, 쿼터뷰는 ×`CAM_PUSH_QUARTER`), 맞은 쪽으로 살짝 밀린다(`CAM_JOLT` 0.09m). 셋 다 임계 감쇠 용수철이라 약 0.05~0.07초에 꼭대기를 찍고 튕기지 않고 감속하며 돌아온다(다가감은 확대로 안 보이고 타격으로만 느껴지게 빠르게). 세기: 보통 타격 0.35, 큰 베기 1, 쓰러뜨림 1.5(`HitFx.kill_impact`를 장면마다 `rules.enemy_died`에 잇는다, 허수아비 빼고; 화각 조임 `FOV_PINCH_FINISH`도 여기서).
  - **카드 빛 받침줄**(`CardTilt._draw`): 더하기 섞기로 어두운 배경에서도 빛나게, 넓은 번짐·밝은 심·양 끝 반짝임·아래로 옅어지는 빛 웅덩이.
  - **배경 흐림**(`assets/ui/blur_dim.gdshader`): 반지름 7 → 16화소, 세 고리, 가장자리 어둡게. 고르기 창에 더해 갈림길 지도(`PathMap`)에도.
- 2026-11-30 "슬로모션·빨개지는 게 너무 티남, 큰 공격 화각 조임은 티가 아예 안 남": 마무리 슬로모션 0.25배 0.55초 → 0.6배 0.3초(`LordData.finish_slow*`), 풀릴 때 0.24초 부드럽게(`SlowMo`). 체력 젖음 진하기 0.62 → 0.2, 60% 아래부터(`WOUND_*`). 화각 조임은 반대로 키움: 큰 베기 5 → 9도, 마무리 6.5 → 11도, 머무름 0.09초(`FOV_PINCH_*`).
- 2026-11-30 사용자 "니 맘대로 말고 다른 게임 수치를 분석해 최대한 똑같이". 찾은 참고값(검색 결과 요약, 원문 사이트는 클라우드에서 못 엶):
  - 멈춤 프레임: 가벼운 2~4프레임(33~67ms)·무거운 8~12프레임(GameDesignerX), 하데스 약 4프레임(VibeDex, 확인 안 됨), 격투 약·중·강 9/11/13프레임(critpoints). → 우리 0.07초·0.14초는 범위 안이라 그대로.
  - 화각 조임: FOV 펀치 최대 ±4도, 25ms에 들어감(개발 예시 하나). → `FOV_PINCH_BIG`·`FINISH` 4도, 들어감 시간 상수 25ms.
  - 카메라 기울기: 흔들림 최대 롤 1.5도(개발 예시)~5.7도(Godot 레시피), 트라우마 제곱(Eiserloh GDC 2016). → 우리 2.4·3.6도는 범위 안.
  - 마무리 슬로모션: 소울류·몬헌은 안 씀. 쓰는 예시는 0.2배 약 1초. 사용자가 0.2배 1초를 고름(2026-11-30, `LordData.finish_slow` 0.2·`finish_slow_time` 1.0).
  - 맞으면 붉어짐: 참고는 흰 번쩍임 0.05~0.1초가 흔하고 몸을 붉게 물들이는 예시는 못 찾음.
