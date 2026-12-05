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
- 같은 캐릭터를 동작별로 여러 장 뽑지 않는다(일관성이 깨진다). 동작은 코드로 낸다.

## 뽑는 순서

1. **기준 그림 1장**을 먼저 뽑아 `assets/ref/style_ref.png`로 저장한다. 이후 모든 생성에 이 그림을 스타일 참조로 넣는다.
2. 캐릭터는 한 장씩, 같은 프롬프트 틀에 바뀌는 부분만 바꿔 뽑는다.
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

### 캐릭터 프롬프트 틀 (기준 그림을 참조로 같이 넣는다)

```
Use the attached image as the exact art style reference: same line quality,
same flat coloring, same palette, same face style.
Full body character, single figure, 3/4 view facing {LEFT|RIGHT}, standing ready
with a sword held low, feet visible, whole body inside the frame with margin.
{CHARACTER}
Plain flat background in solid #00ff00 (for removal). No text, no logo, no frame.
```

`{CHARACTER}` 자리에 아래 목록의 설명을 넣는다. 플레이어는 RIGHT, 상대는 LEFT.

## 필요한 그림 목록

### 캐릭터 (각 1장, 전신, 서 있는 자세)

| 파일 | 설명({CHARACTER}) |
| --- | --- |
| `assets/chars/player.png` | young swordsman, messy pale straw hair, dark plum high-collared cloak with wine-red buttons, plain steel longsword |
| `assets/chars/novice.png` | hasty young apprentice, short scruffy hair, oversized cloak, small chipped sword, restless eager eyes |
| `assets/chars/warden.png` | rusted old gate warden, dented iron helmet hiding eyes, heavy rust-red stained armor under a cloak, large old sword held upright |
| `assets/chars/frost.png` | frost knight, pale silver hair, cold blue-grey cloak with frost on the hem, thin long sword with a faint cyan glint |
| `assets/chars/hollow.png` | hollow duelist with a cracked porcelain-like mask, tattered cloak, two short blades |
| `assets/chars/keeper.png` | the hill keeper (final opponent), tall, ragged dark cloak, crown of broken swords, greatsword, faint magenta glint in the eyes |

### 배경 (각 1장, 1920×1080, 인물 없음)

| 파일 | 설명 |
| --- | --- |
| `assets/bg/dungeon.png` | dim teal stone dungeon hall, rust-red stains, chains |
| `assets/bg/hill.png` | barren hill at dusk covered with swords stuck in the ground |
| `assets/bg/ruins.png` | broken stone arches, fog, moonlight |
| `assets/bg/summit.png` | hill summit, huge sword stuck in the rock, stormy sky |

배경 프롬프트: 캐릭터 틀에서 인물 줄을 빼고 `Wide background scene, no characters, empty center floor for two duelists, 16:9.`를 넣는다.

### 칼 아이콘 (각 1장, 256×256, 대각선으로 놓인 칼 한 자루)

`assets/swords/<id>.png` 약 20개. 프롬프트: `Single sword icon, diagonal, centered, {SWORD}, solid #00ff00 background.` 칼 이름과 설명은 게임 표가 정해지면 채운다.

## 후처리 (뽑은 뒤 반드시)

`tools/unify.py`(만들 예정)로 모든 그림을 한 번에:
1. `#00ff00` 배경 지우기 → 투명 PNG
2. 위 팔레트로 색 맞추기(가장 가까운 색으로, 디더링 없이)
3. 외곽선 색 `#1b1d2b`로 통일
4. 캐릭터는 발끝 기준으로 같은 높이(예: 900px)로 맞추기

이 단계 덕분에 날짜나 생성 횟수가 달라도 한 게임처럼 보인다.
