# CLAUDE.md

이 가지(`drag-duel`)는 새 게임 「드래그 칼싸움」(가제)만 다룬다. 같은 저장소의 다른 가지(`geom-hill` = 검의 언덕, `main` = 옛 기획)의 파일·작업·할 일은 보지도 고치지도 않는다.

- 기획: [README.md](README.md). 그림 기준: [docs/art_style.md](docs/art_style.md).
- 사용자는 한국어로, 짧게 답받는다.
- 2026-12-06 싸움을 턴제로 바꿨다(README "싸움": 내 턴에 정해진 시간(0.3초, 모으면 최대 4초) 동안 마음대로 그어 베기, 상대 턴에 방향 읽고 막기).
- 2026-12-06 "나는 칼이다": 플레이어는 칼, 보상은 새 주인(손), 상처는 칼에 남고 대장간에서 펴거나 새긴다(README).
- 지금 할 일은 **칼 그림 뽑기**다(이어서 주인 손 그림)(사람·배경은 안 뽑는다, 픽셀 아님). 사용자가 SpriteCook 플러그인으로 Claude가 직접 뽑으라고 했다. docs/art_style.md의 "뽑는 순서"대로 기준 그림(`assets/ref/style_ref.png`) 한 장부터 뽑고, 사용자에게 보여 준 뒤 확인받고 다음으로 간다. 특정 게임의 그림을 따라 하지 않는다(특징은 말로만).
- 카드, GIF, 녹화, 다른 게임 코드는 이 일과 상관없다. 시키지 않은 일은 하지 않는다.
- 2026-12-06 사용자: "코드랑 기획부터 먼저". 그림이 없는 자리(손, 남은 칼)는 기본 도형·자리 표시로 채우고 Godot 코드를 먼저 만든다. 그림은 크레딧이 차면 뽑아 바꿔 끼운다.
- 커밋은 이 가지에만 한다.

## 기술 규칙(2026-12-06 첫 판)

- Godot 4.6, 타입 붙인 GDScript, 2D, gl_compatibility, 창 1280x720(canvas_items/keep). 웹에서 되는 기능만 쓴다(`export_presets.cfg` "Web", 스레드 없음, build/web/index.html).
- 폴더: `scenes/`(title, game), `scripts/core/`(규칙), `scripts/ui/`(화면), `scripts/debug/`(표 만들기 `build_data.gd`, 화면 찍기 `shots.gd`), `data/`, `tests/`.
- 규칙은 `scripts/core/`의 노드 없는 RefCounted: `Duel`(턴 상태 기계, 틱마다 `step(DragInput)`), `Run`(상대 다섯, 고르기 `choose`, 대장간 `forge_strike/forge_carve/forge_leave`는 틱 사이에 부른다), `Blade`(상처), `Geo`(판정 기하). 화면은 `Duel.event` 신호와 공개 상태만 읽어 그린다(`DuelView`, `PickView`, `ForgeView`, `OverView`, 묶는 곳 `game.gd`).
- 고정 틱 60Hz(`Tuning.tick_rate`). 랜덤은 `Run.rng` 하나(Duel도 같은 것을 쓴다). 같은 시드와 같은 입력이면 같은 결과(`state_hash()`). 불똥, 흔들림 같은 꾸밈 랜덤은 화면 쪽 `fx_rng`.
- 수치는 코드에 박지 않는다: `data/tuning.tres`(Tuning), `data/foes/*.tres`(FoeData), `data/wielders/*.tres`(WielderData). 처음 값은 `scripts/debug/build_data.gd`가 썼고, 이제는 .tres를 고친다(다시 돌리면 덮어쓴다).
- 테스트: `godot --headless --path . -s tests/run_all.gd`(처음 한 번 `--headless --path . --import`). 규칙을 바꾸면 테스트도 같이 고친다.
- 그림 없는 것(손, keeper 칼)은 `HandArt`, `SwordArt.placeholder()` 도형. 그림이 오면 그 자리만 바꾼다. 상처와 상대 이 빠짐은 `WoundArt`가 코드로 그린다. 팔레트는 `Pal`(docs/art_style.md).
- 화면 글에 가운뎃점(·)을 쓰지 않는다.
