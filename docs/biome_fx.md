# 바이옴 연출 (2026-12-02)

> 사용자: "바이옴마다 연출 고퀄리티로."

규칙과 무관한 화면만이다(Rules·state_hash 안 바뀜). 꾸밈 랜덤은 자체 RandomNumberGenerator.

## 무엇

바이옴(장소)마다 세 가지가 바뀐다.

1. **공기**: 카메라 둘레에 그 땅의 입자(먼지·꽃가루·낙엽·불씨·재·반딧불·안개 자락·물보라·수정 반짝임·비·네온 티끌…). 밤이면 다른 짝(반딧불 등)으로.
2. **빛과 색**: 환경 안개 색·짙기, 색 보정(밝기·대비·채도), 빛 번짐 색을 그 땅의 표로 2.5초에 걸쳐 섞는다(장면이 이미 섞는 낮밤·날씨·늪 안개 위에 곱하듯 얹는다, 덮어쓰지 않는다).
3. **처음 들어설 때**: 위아래 검은 띠(레터박스)가 0.6초에 들어왔다 2.4초 뒤 빠지고, 가장자리가 그 땅 색으로 살짝 물들었다 풀린다. 이름은 기존 `AreaTitle`이 띄운다(글자를 더 만들지 않는다). 시간은 느려지지 않는다.

## 바이옴 id

- 들판: `FieldLayout.AREA_NAMES`의 키 전부(road, old_field, watchtower, brook, grove, foot, keep, marsh, quarry, hamlet, pass, mine, aqueduct, giant, windmill, watermill, ravine)
- 과거: `past_forest`(옛 숲, 시작), `past_bones`(거인의 뼈 들), `past_lake`(수정 호수), `past_ember`(잿불 능선), `past_dragon`(용의 산맥) — `PastLayout.REGIONS` 순서대로 0~3
- 미래: `future_ruin`(옛 폐허 `FutureLayout.OLD`), `future_neon`(네온 시가)
- 변경 땅 `frontier`, 지하 무덤 `crypt`

## 팀 약속

- 모양팀: `BiomeFx`(scripts/world/biome_fx.gd, `extends Node3D`)
  - `static attach(scene: Node3D, camera: Camera3D, env: Environment) -> BiomeFx` (장면에 붙이고 돌려준다)
  - `set_biome(id: StringName, first: bool)` — first면 처음 들어선 연출까지
  - `update(delta: float, focus: Vector3, night: float)` — 장면 `_process`에서. focus = 영주 월드 위치, night 0~1
  - 바이옴마다의 값은 `BiomeLooks`(scripts/world/biome_looks.gd, static const 표) 한 곳
  - 웹판(`Juice.web()`)이면 입자 수를 줄이고 무거운 것은 끈다
  - 갤러리 `scripts/debug/shots/shot_biomes.gd`
- 기능팀: field.gd(`_area`가 바뀔 때), past.gd(`_region`), future.gd(옛 폐허/네온), frontier.gd, crypt.gd에서 `attach`·`set_biome`·`update`를 부른다. 처음인지는 장면이 이미 세는 것(`_shown` 등)을 쓴다.

## 연결(기능팀, 2026-12-02)

- 다섯 장면 모두 `_ready` 끝 `WebQuality.apply` 바로 뒤에 `_biome = BiomeFx.attach(self, _camera, env)`.
- 들판(field.gd): `_area`가 바뀔 때 `set_biome(area, not _shown.has(area))`(첫 지역도 여기서, 검은 띠는 `_shown`과 같이 그 방문에 처음 보는 지역만), `update(delta, _lord.position, FieldLayout.night_amount(field_clock))`. 늪 안개·날씨·낮밤은 그대로 장면이 쓰고 BiomeFx가 그 위에 얹는다.
- 과거(past.gd): `_region`이 바뀔 때 `BiomeLooks.past_id(_region)`. 검은 띠는 정적 `_biome_seen`으로 그 바이옴을 처음 볼 때만(판 사이에도 한 번).
- 미래(future.gd): `future_id(lord.pos)`가 바뀔 때만 set_biome(띠 없이). 띠는 장면 첫 진입 한 번(`_titled`와 같이).
- 변경 땅(frontier.gd)·지하 무덤(crypt.gd): `frontier`·`crypt` 하나, 띠는 첫 진입 한 번(`_titled`). 변경 땅은 약탈 중에도 frontier 그대로, focus는 카메라 목표(공격자 몸).
- 밤 값은 들판만 시계에서, 다른 장면은 0.
- 표 조정: 검은 숲 빛줄기(알파 0.13 → 0.26, 7 → 10개), 늪 안개 자락(0.32 → 0.42, 26 → 32), 변경 땅 먼지(0.6 → 0.72, 220 → 280, 바닥 흙바람 0.16 → 0.22).
