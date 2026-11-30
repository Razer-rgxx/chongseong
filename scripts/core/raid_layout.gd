class_name RaidLayout
extends RefCounted
## 마을 터렛 자리(칸, 마을 Rules 좌표). docs/village_raid.md. 2단계(화면)에서 마을 그림에 맞춰 옮길 수 있다.
## 북문(언덕·들판 쪽)과 서·동 가장자리, 남쪽 길(약탈 길) 둘레.

const SLOTS: Array[Vector2] = [
	Vector2(13.0, 7.0), Vector2(21.0, 7.0),     # 북문 양옆
	Vector2(5.0, 9.5), Vector2(5.0, 16.0),      # 서쪽
	Vector2(44.0, 9.0), Vector2(44.0, 14.5),    # 동쪽
	Vector2(14.0, 19.0), Vector2(24.0, 19.0),   # 남쪽 길
]
## 약탈 장면에서 창고가 서는 자리(마을 가운데 광장).
const VAULT: Vector2 = Vector2(24.0, 12.0)
## 약탈 장면에서 영주가 들어서는 자리(남쪽 길 끝).
const ENTRY: Vector2 = Vector2(19.0, 21.0)


static func slot_ok(i: int) -> bool:
	return i >= 0 and i < SLOTS.size()
