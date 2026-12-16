# CLAUDE.md

이 가지(`shh-giant`)는 Godot 4.6 협동 게임 「쉿, 거인」(가제)이다. 다른 가지(geom-hill, sentence-battle 등)와 기록이 이어지지 않는 고아 가지이니 건드리지 않는다. 기획은 `docs/plan_v0.pdf`, 진행은 README.md의 계획. 답·문서·주석은 한국어로 짧게 쓴다.

## 규칙

- Godot 4.6, 타입을 붙인 GDScript만 쓴다.
- **규칙 판정은 호스트 한 곳만.** 각자 PC는 자기 몸과 자기 마이크만 책임진다. 거인 손의 예고·연출·맞았는지는 각자 PC가 하고, 호스트는 "어디를 친다"만 알린다(다음 단계).
- **동기화는 셋뿐이다:** 몸 위치(STATE), 소음 숫자(NOISE: 단계·위치), 공유 상태(SHARED: 호스트가 0.1초마다). 넷째를 늘리려면 먼저 이 문서에 이유를 쓴다.
- 수치는 `scripts/core/tuning.gd` 한 곳에 상수로 둔다(코드에 숫자를 박지 않는다). 새 수치도 여기.
- 규칙(마이크 단계, 스태미나, 낙하, 패킷)은 노드 없는 RefCounted 정적 함수로 쓰고 `tests/`에서 시험한다. 규칙을 바꾸면 테스트도 같이 고친다.
- **통과 기준 전엔 새 기능 금지**(기획서 리스크 표): 친구 3명과 30분 해보고 "한 판 더"가 나오기 전에는 v0.1 범위 밖 기능(잠 게이지, 거인 손, 운반 등)을 넣지 않는다. 지금 단계는 README "다음 단계" 순서만 따른다.
- 네트워크는 GD-Sync(`addons/GD-Sync`, 소스 그대로 두고 고치지 않는다)와 ENet 로컬 대체 경로 둘이 같은 `NetTransport` 인터페이스 뒤에 있다. 키는 git에 올리지 않고 `user://gdsync_keys.cfg`에서 읽는다. 플러그인은 autoload로 두지 않고 처음 쓸 때 `/root/GDSync`로 올린다.
- 마이크는 음량(RMS)만 잰다. 음성은 디스코드.
- 가짜 마이크 키(`Tuning.FAKE_MIC_KEYS`)는 개발용이다. 출시 전에 false.
- 그래픽은 상자로 만든다. 에셋은 `CREDITS.md`에 적는다(지금은 없음).

## 확인

- 테스트: `godot --headless --path . -s tests/run_all.gd`
- 헤드리스 시작 확인: `godot --headless --path . --quit-after 3` (스크립트 오류가 없어야 한다)
- 두 창 시험: docs/test_local.md. 사진: `scripts/debug/shot_giant.gd`(Xvfb + gl_compatibility).
- 클라우드에는 GD-Sync 키가 없어 실제 접속은 PC에서 확인한다.

## 폴더

```
scripts/core/   규칙(Tuning, MicLevels, Stamina, FallRules)
scripts/net/    패킷(NetCodec), 전송(NetTransport, GdSyncTransport, EnetTransport, NetRelay), 방 약속(NetSession)
scripts/mic/    Mic(마이크·가짜 키·보정)
scripts/player/ ShhPlayer(이동·등반), Controls
scripts/world/  GiantLevel(상자 거인), RemoteBody(다른 사람)
scripts/ui/     LobbyUi, Hud
scripts/main.gd 시작점(로비 → 방 → 게임), scripts/game.gd 한 판 화면
tests/          규칙 테스트
```
