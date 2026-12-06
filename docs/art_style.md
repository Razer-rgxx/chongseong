# 그림체 기준

**이 파일은 이미지를 뽑는 Claude Code가 읽는 기준이다.** 모든 그림은 여기 규칙을 따른다. 그림체가 섞이면 AI 슬롭처럼 보인다 — 일관성이 제일 중요하다.

## 느낌

손으로 그린 애니풍 일러스트. 어둡고 쓸쓸하고 살짝 지저분한 던전 판타지.

- **선**: 깔끔하지 않고 긁힌 듯한 거친 잉크 선. 머리카락은 삐침 몇 가닥이 흩어진다.
- **색칠**: 단색 면 + 어두운 면 하나. 그러데이션·부드러운 명암·광택 없음.
- **얼굴**: 크림색 평면 피부, 옅은 하늘색 눈에 작은 동공, 반쯤 감긴 지친·멍한 눈.
- **옷**: 몸은 크고 어두운 망토나 높은 깃 외투(단추)로 덮는다. 얼굴·머리만 밝게 → 시선이 얼굴로.
- **포인트 색**: 와인색, 청록·자홍 번쩍임은 아주 작게만.
- **배경**: 탁한 청록 돌벽, 남색 그림자, 녹슨 붉은 얼룩.

## 팔레트 (16색 이내, 뽑은 뒤 이 색으로 맞춘다)

| 쓰임 | 색 |
| --- | --- |
| 어둠, 외곽선 | `#1b1d2b`, `#2c2f45` |
| 돌벽 | `#4f6a6a`, `#7c9a8f` |
| 망토 | `#2a2433`, `#3d3448` |
| 피부 | `#f2e6cf`, `#d9c3a5` |
| 머리 | `#e8d6a0`, `#b89f6a` |
| 눈 | `#a9d8f0` |
| 포인트 붉은색 | `#7a2b3a`, `#b0475a` |
| 마법빛 | `#55e0e0`, `#e055c8` |
| 글자 | `#efe9dc` |

외곽선은 검정이 아니라 `#1b1d2b`.

## 하지 말 것

- 특정 게임·작가 이름을 프롬프트에 쓰거나, 남의 게임 그림을 참조로 넣지 않는다. 특징은 말로 적는다(위 "느낌").
- 3D 렌더, 사실적 질감, 광택, 그러데이션 배경, 반짝이 효과 과다, 글자·로고·워터마크.
- 칼은 한 자루에 한 장. 휘두르기·막기·부딪힘은 코드로 낸다(회전, 기울기, 잔상, 불똥).
- 픽셀 아트가 아니다. 손그림 일러스트 그대로 쓴다.

## 뽑는 순서

1. **기준 그림 1장**을 먼저 뽑아 `assets/ref/style_ref.png`로 저장한다. 이후 모든 생성에 이 그림을 스타일 참조로 넣는다.
2. 칼은 한 자루씩, 같은 프롬프트 틀에 바뀌는 부분만 바꿔 뽑는다.
3. 안 맞는 결과는 버린다. 고치려 하지 말고 다시 뽑는다.
4. 뽑은 그림은 후처리 스크립트(아래)로 하나로 묶는다.

### 기준 그림 프롬프트

```
Hand-drawn anime illustration, rough sketchy ink lines with loose stray strands,
flat cel colors with only one shadow tone, no gradients, no soft shading.
Muted dark palette: deep navy, dusty teal, dark plum cloak, cream skin,
pale straw hair, pale icy-blue eyes with small pupils, tired half-lidded expression.
Small accents only: wine red, cyan and magenta glints.
A young wanderer in a large dark high-collared cloak with buttons, standing in a
dim teal stone dungeon with rust-red stains. Moody, melancholic, slightly messy.
```

### 칼 프롬프트 틀 (기준 그림을 참조로 같이 넣는다)

**그림은 칼만 뽑는다.** 사람·배경·아이콘 그림은 없다. 화면에는 내 칼과 상대 칼만 보인다(README "화면").

```
Use the attached image as the exact art style reference: same rough ink line
quality, same flat coloring with one shadow tone, same muted palette.
A single sword only, no hands, no person. Whole sword inside the frame with margin,
blade pointing straight up, hilt at the bottom, front view.
{SWORD}
Plain flat background in solid #00ff00 (for removal). No text, no logo, no frame.
```

### 기준 그림을 칼로 바꿀 때

기준 그림도 칼 한 자루로 뽑아도 된다. 위 "기준 그림 프롬프트"의 마지막 두 줄(인물·배경)을 빼고 `A single old longsword standing upright, worn leather grip, wine-red pommel gem, plain flat background.`를 넣는다.

## 뽑은 기록

- 2026-12-06 SpriteCook `generate_game_art`(모델 gpt-image-2.5-flare, medium, 1K 1:1, `pixel=false`, 투명 배경, style·theme·colors는 위 팔레트). 기준 그림을 참조로 넣으면 한 장에 +8크레딧이라, 참조 없이 같은 style 글로 맞췄다(결이 잘 맞았다). 사용자가 기준 그림 "괜찮다".
- 뽑음: mine_plain(=기준 그림), novice, warden, frost, hollow. 남음: keeper와 보상 칼(크레딧 충전 뒤).

## 주인 손 (2026-12-06 추가, "나는 칼이다")

칼을 쥔 손만, 손목까지. 같은 style 글, 투명 배경. 주인마다 한 장: 대장장이(굵고 그을린 손, 가죽 팔찌), 노인(마르고 주름진 손, 낡은 붕대), 견습(작고 거친 손, 해진 소매), 결투사(검은 장갑), 상대 쪽 손도 같은 방식.

## 필요한 그림 목록 (칼만)

모두 `assets/swords/<id>.png`, 세로 1024×2048 정도, 칼날이 위, 손잡이가 아래.

| id | 누구 칼 | {SWORD} |
| --- | --- | --- |
| `mine_plain` | 처음 내 칼 | plain worn steel longsword, dark plum leather grip, small wine-red pommel |
| `novice` | 성급한 견습생 | short chipped apprentice sword, cheap wrapped grip, nicks on the edge |
| `warden` | 녹슨 파수꾼 | heavy old rusted broadsword, rust-red stains, thick iron crossguard |
| `frost` | 서리 기사 | thin long sword, pale silver blade with frost on the edge, faint cyan glint |
| `hollow` | 가면 쓴 결투사 | pair of short curved blades crossed, cracked porcelain-white hilts |
| `keeper` | 언덕지기(마지막) | huge dark greatsword, crown-like broken guard, faint magenta glint along the fuller |

여기에 이기면 고르는 보상 칼 약 20자루가 더 붙는다(게임 표가 정해지면 이 표에 이어 적는다). 같은 틀로, `{SWORD}`만 바꿔 뽑는다.

## 후처리 (뽑은 뒤 반드시)

`tools/unify.py`(만들 예정)로 모든 그림을 한 번에:
1. `#00ff00` 배경 지우기 → 투명 PNG
2. 위 팔레트로 색 맞추기(가장 가까운 색으로, 디더링 없이)
3. 외곽선 색 `#1b1d2b`로 통일
4. 칼은 손잡이 끝 기준으로 세우고, 같은 길이 비율로 맞추기

이 단계 덕분에 날짜나 생성 횟수가 달라도 한 게임처럼 보인다.
