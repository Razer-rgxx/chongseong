# 템플릿 (다른 게임에 옮겨 쓰기)

「검의 언덕」에서 만든 것 중 다른 게임에서도 쓸 만한 것을 **이 게임의 코드(Rules·Meta·UiKit·Juice)에 기대지 않게** 다시 쓴 것이다.
폴더째(`templates/`) 다른 Godot 4.6 프로젝트에 복사하면 된다. 클래스 이름은 겹치지 않게 모두 `Tpl`로 시작한다(옮긴 뒤 바꿔도 된다).
`blur_dim.gdshader`·`motion_blur.gdshader`의 경로를 바꾸면 `modal_dim.gd`의 `preload`도 같이 고친다.

- 둘러보기: `templates/demo/demo.tscn`을 열고 F6. 왼쪽 단추로 하나씩 해 본다.
- 확인: `godot --headless --path . -s templates/tests/run_templates.gd` (지금 통과 21)

## 화면(UI) — `ui/`

| 파일 | 무엇 | 한 줄 사용 |
| --- | --- | --- |
| `card_tilt.gd` `TplCardTilt` | 카드에 마우스를 올리면 커서 쪽으로 기울고 살짝 커짐, 아래 빛 받침줄 | `TplCardTilt.attach(card, Color.GOLD)` |
| `modal_dim.gd` `TplModalDim` + `blur_dim.gdshader` | 창 뒤 화면 흐리고 어둡게, 열린 동안 다른 HUD 숨김 | `var d := TplModalDim.make(hud); d.add_child(win); d.open()` |
| `notice_band.gd` `TplNoticeBand` | 엘든 링식 알림 띠, 키 마름모 + 할 일 안내 | `band.show_key("E", "문을 연다")` |
| `area_title.gd` `TplAreaTitle` | 새 곳에 들어서면 큰 이름이 떴다 사라짐 | `TplAreaTitle.make(hud).show_title("채석장")` |
| `button_juice.gd` `TplButtonJuice` | 모든 단추에 올림·누름 손맛(한 번 설치) | `TplButtonJuice.install(get_tree())` |
| `combo_meter.gd` `TplComboMeter` | 처치 연쇄 ×N, 남은 시간 막대, 배수마다 금빛, 소리 반음 오름 `pitch(n)` | `cm.bump(n, "조각 +3", 3.0, 5)` |
| `dialogue_box.gd` `TplDialogueBox` | 영화식 대사 창(위아래 검은 띠, 한 글자씩) | `d.show_line("문지기", "…")` |
| `quest_tracker.gd` `TplQuestTracker` | 제목 한 줄 추적 줄, 두 번 눌러 접기, 경고 줄 | `q.set_title("…")` |
| `compass_band.gd` `TplCompassBand` | 위쪽 방향 띠(목표 쪽 마름모·뒤쪽 쐐기·거리) | `c.set_target(player_pos, goal_pos)` |
| `scene_loader.gd` `TplSceneLoader` | 불러오기 화면(따로 읽기·진행 줄·도움말·그림) | `TplSceneLoader.go(get_tree(), path, "들판")` |

## 손맛 — `feel/`

| 파일 | 무엇 | 한 줄 사용 |
| --- | --- | --- |
| `hit_stop.gd` `TplHitStop` | 멈춤 프레임·마무리 슬로모션(짧게 풀림) | `TplHitStop.hit(get_tree(), 0.05, 0.06)` |
| `hit_light.gd` `TplHitLight` | 맞은 자리 0.1초 점광원(풀 돌려 씀) | `hl.flash(pos, big)` |
| `camera_kick.gd` `TplCameraKick` | 카메라 흔들기·시야각 조임·넓힘 | `ck.shake(0.4); ck.pinch(5)` |
| `prop_kick.gd` `TplPropKick` | 꾸밈 물건이 베기에 튀고 튕기고 구르다 섬(물리 엔진 없음, 벽 콜백) | `pk.kick(center, reach, 0.1)` |
| `motion_blur.gdshader` | 카메라 움직임 모션 블러(가까운 것 제외) + 돌진 방사 번짐 | 카메라 앞 판(QuadMesh)에 입힌다 |

## 입력·네트워크·설정 — `input/`, `net/`, `system/`

| 파일 | 무엇 | 한 줄 사용 |
| --- | --- | --- |
| `input/press_buffer.gd` `TplPressBuffer` | 선입력(씹힘 방지) | `buf.press(0.15) … buf.end_tick(dt, used)` |
| `net/lockstep.gd` `TplLockstep` | 입력만 주고받는 2인 락스텝(겹쳐 보내기·해시로 어긋남 알림) | `ls.push_local(bytes); while ls.ready(): game.step(ls.pop())` |
| `net/net_link.gd` `TplNetLink` · `net/loop_link.gd` `TplLoopLink` | 전송 인터페이스와 한 프로세스 시험용 전송(지연·빠짐 흉내) | `TplLoopLink.pair(seed, 1, 6, 0.3)` |
| `system/settings.gd` `TplSettings` | 소리(버스별)·감도·키 바꾸기 저장(user://settings.cfg) | `TplSettings.actions = […]; TplSettings.ensure()` |
| `system/web_quality.gd` `TplWebQuality` | 웹판만 그래픽 가볍게(해상도·그림자·먼 빛·작은 물건) | `TplWebQuality.apply(self, env, sun)` |

## 주의
- 락스텝은 게임 규칙이 **결정적**이어야 한다(고정 틱, 시드 있는 랜덤 하나, 부동소수 차이가 적게). 실제 전송은 `TplNetLink`를 이어받아 만든다.
- 이 폴더는 「검의 언덕」 게임 코드에서 쓰지 않는다. 내보내기에서는 빠진다(`export_presets.cfg`의 exclude_filter).
