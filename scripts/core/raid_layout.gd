class_name RaidLayout
extends RefCounted
## 마을 터렛 자리(칸, 마을 Rules 좌표). docs/village_raid.md. 3단계(2026-11-30)에서 마을 그림에 맞춰 옮겼다:
## 집·문 앞·길·목책과 겹치지 않게, 북문 양옆, 서쪽 집 사이와 남서 모퉁이, 바깥 터 동쪽 끝(집 터 사이), 남쪽 길 양옆.

const SLOTS: Array[Vector2] = [
	Vector2(13.0, 7.0), Vector2(21.0, 7.0),     # 북문 안 양옆
	Vector2(4.2, 12.7), Vector2(8.5, 20.0),     # 서쪽 집 사이, 남서 모퉁이
	Vector2(48.3, 7.4), Vector2(48.3, 15.0),    # 바깥 터 동쪽 끝
	Vector2(14.4, 16.6), Vector2(19.8, 16.6),   # 남쪽 길 양옆
]
## 약탈 마을 크기(마을 칸). 내 마을(lobby VILLAGE_W × 24)과 같고 RaidVillage.DEFAULT_SIZE와 같다. RaidFight가 가장자리를 본다.
const SIZE: Vector2 = Vector2(50.0, 24.0)
## 약탈 장면에서 창고가 서는 자리(마을 가운데 광장).
const VAULT: Vector2 = Vector2(24.0, 12.0)
## 약탈 장면에서 영주가 들어서는 자리(남쪽 길 끝).
const ENTRY: Vector2 = Vector2(19.0, 21.0)


static func slot_ok(i: int) -> bool:
	return i >= 0 and i < SLOTS.size()
