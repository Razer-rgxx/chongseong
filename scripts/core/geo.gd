class_name Geo
extends RefCounted
## 판정용 기하 함수.

const UP := 0
const DOWN := 1
const LEFT := 2
const RIGHT := 3
const DIRS: Array[Vector2] = [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]
const DIR_NAMES: Array[String] = ["위", "아래", "왼쪽", "오른쪽"]


static func dir_vec(d: int) -> Vector2:
	return DIRS[d]


## 긋기 방향을 넷 중 하나로.
static func classify(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return RIGHT if v.x > 0.0 else LEFT
	return DOWN if v.y > 0.0 else UP


static func point_seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


static func seg_seg_dist(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> float:
	if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
		return 0.0
	return minf(minf(point_seg_dist(a, c, d), point_seg_dist(b, c, d)),
		minf(point_seg_dist(c, a, b), point_seg_dist(d, a, b)))


## 두 선이 엇갈린 각의 사인값(0 = 나란함, 1 = 직각).
static func cross_sin(u: Vector2, v: Vector2) -> float:
	var l := u.length() * v.length()
	if l <= 0.0001:
		return 0.0
	return absf(u.cross(v)) / l
