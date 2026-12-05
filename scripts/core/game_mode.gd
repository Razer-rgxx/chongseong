class_name GameMode
extends RefCounted
## 게임 핵심 고리 스위치(docs/core_loop.md). 여기 한 줄로 켜고 끈다. 지우지 않고 가린다.
## true: 시작 화면 "시작" → 새 언덕(내 검 한 자루: 결투 → 상처 → 대장간 → 새김). 마을·들판·미래·과거·리그·날씨·
##       검 뽑기 언덕(main)·길라잡이로 가는 길은 시작 화면에서 막거나 숨긴다(코드와 장면은 그대로 있다).
## false: 예전 그대로(시작 → 마을).

const CORE_LOOP: bool = true

const HILL: String = "res://scenes/core/core_hill.tscn"
const DUEL: String = "res://scenes/core/core_duel.tscn"
const FORGE: String = "res://scenes/core/core_forge.tscn"
