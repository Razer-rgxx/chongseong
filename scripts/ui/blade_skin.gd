class_name BladeSkin
extends RefCounted
## 상처와 이 나감 자리에서 칼 그림을 실제로 깎아 낸 텍스처. 규칙의 Blade(t, side, size)를 읽어 그린다.
## 깎는 모양의 들쭉날쭉함은 자리에서 정해지는 꾸밈 값이라 규칙 rng를 쓰지 않는다.

var art: SwordArt
var image: Image
var texture: ImageTexture
var applied: Dictionary = {}    ## 깎은 자리 키 -> 개수


func _init(p_art: SwordArt) -> void:
	art = p_art
	image = art.image.duplicate() as Image
	texture = ImageTexture.create_from_image(image)


static func key_of(n: Dictionary) -> String:
	return "%.3f|%d|%.3f" % [n.t, int(n.side), n.size]


static func notch_radius(size: float) -> float:
	return lerpf(Juice.NOTCH_MIN, Juice.NOTCH_MAX, clampf(size, 0.0, 1.0))


## 깎은 자리의 가운데(텍스처 좌표)와 반지름.
func notch_center(n: Dictionary) -> Array:
	var r := notch_radius(n.size)
	var p := art.edge_point(n.t, n.side)
	var side: float = n.side
	if side == 0.0:
		return [p + Vector2(0, -r * 0.25), r]
	# 날 너비의 42%보다 깊게는 안 판다(양쪽에서 파여도 칼이 동강 나 보이지 않게)
	var e := art.edge(p.y)
	var depth := minf(r * 0.7, (e.y - e.x) * 0.42)
	return [p + Vector2(side * (r - depth), 0), r]


## blade의 상처와 이 나감을 맞춘다. 늘어난 것만 깎고, 줄었으면(대장간에서 폄) 처음부터 다시 깎는다.
func sync(blade: Blade) -> bool:
	var want := {}
	var list: Array[Dictionary] = []
	for w in blade.wounds:
		list.append(w)
	for n in blade.nicks:
		list.append(n)
	for n in list:
		var k := key_of(n)
		want[k] = int(want.get(k, 0)) + 1
	var rebuild := false
	for k in applied:
		if int(want.get(k, 0)) < int(applied[k]):
			rebuild = true
			break
	if rebuild:
		image = art.image.duplicate() as Image
		applied = {}
	var changed := rebuild
	var seen := {}
	for n in list:
		var k := key_of(n)
		seen[k] = int(seen.get(k, 0)) + 1
		if int(seen[k]) > int(applied.get(k, 0)):
			_carve(n, int(seen[k]))
			applied[k] = seen[k]
			changed = true
	if changed:
		texture.update(image)
	return changed


func _carve(n: Dictionary, nth: int) -> void:
	var cr := notch_center(n)
	var c: Vector2 = cr[0]
	var r: float = cr[1]
	# 들쭉날쭉한 반지름(꼭짓점 14개)
	var jag := RandomNumberGenerator.new()
	jag.seed = hash(key_of(n)) + nth * 7919
	var verts := 14
	var rad: Array[float] = []
	for i in verts:
		rad.append(r * jag.randf_range(0.6, 1.12))
	var reach := r * 1.12 + Juice.NOTCH_RIM + Juice.NOTCH_SHADE + 1.0
	var x0 := maxi(0, floori(c.x - reach))
	var x1 := mini(image.get_width() - 1, ceili(c.x + reach))
	var y0 := maxi(0, floori(c.y - reach))
	var y1 := mini(image.get_height() - 1, ceili(c.y + reach))
	var fresh := Color(0.93, 0.95, 0.97)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var px := image.get_pixel(x, y)
			if px.a <= 0.01:
				continue
			var d := Vector2(x + 0.5, y + 0.5) - c
			var dist := d.length()
			if dist > reach:
				continue
			var f := fposmod(d.angle(), TAU) / TAU * verts
			var i0 := int(f) % verts
			var edge_r := lerpf(rad[i0], rad[(i0 + 1) % verts], f - floorf(f))
			if dist < edge_r:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
			elif px.a < 0.6:
				continue   # 그림 둘레의 옅은 테는 건드리지 않는다
			elif dist < edge_r + Juice.NOTCH_RIM:
				image.set_pixel(x, y, Color(px.lerp(fresh, 0.7), px.a))
			elif dist < edge_r + Juice.NOTCH_RIM + Juice.NOTCH_SHADE:
				image.set_pixel(x, y, Color(px.darkened(0.35), px.a))
