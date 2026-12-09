class_name WeaponArt
extends RefCounted
## 졸개 무리의 무기 그림(픽셀을 코드로 찍는다): 창병의 긴 창, 궁수의 활, 쌍검의 짧은 칼.
## 돌려주는 것은 SwordPainter.paint와 같은 꼴 {image, hand, tip}: hand = 쥐는 점, 날(창끝·활 윗끝)은 위(-y).

static var _cache: Dictionary = {}

const WOOD: Array[Color] = [Color("3a2412"), Color("6a4422"), Color("9a6634"), Color("c08a50")]
const STEEL: Array[Color] = [Color("2e3640"), Color("6a7884"), Color("aebcc6"), Color("eef6fa")]
const BRONZE: Array[Color] = [Color("5a3a12"), Color("a87030"), Color("e8b060")]
const LEATHER: Color = Color("4a2c18")


static func get_art(kind: String) -> Dictionary:
	if not _cache.has(kind):
		match kind:
			"spear":
				_cache[kind] = _spear()
			"archer":
				_cache[kind] = _bow()
			_:
				_cache[kind] = _dagger()
	return _cache[kind]


## 창: 손에서 앞(위)으로 60칸, 뒤로 30칸. 끝에 잎 모양 날, 날 밑에 청동 고리와 청록 술.
static func _spear() -> Dictionary:
	var w: int = 9
	var h: int = 92
	var hand: Vector2i = Vector2i(4, 60)
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	# 자루
	for y: int in range(16, h):
		var band: int = (y / 6) % 2
		img.set_pixel(3, y, WOOD[0])
		img.set_pixel(4, y, WOOD[2 - band])
		img.set_pixel(5, y, WOOD[1])
	# 날: 잎 모양(가운데 능선이 밝다)
	for y: int in 16:
		var half: int = int(round(sin(PI * clampf(float(y) / 15.0, 0.0, 1.0) * 0.85) * 3.2))
		if y < 2:
			half = 0
		for x: int in range(4 - half, 4 + half + 1):
			var c: Color = STEEL[1]
			if x == 4:
				c = STEEL[3]
			elif x < 4:
				c = STEEL[2]
			if absi(x - 4) == half and half > 0:
				c = STEEL[0]
			img.set_pixel(x, y, c)
	# 청동 고리 + 술
	for x: int in range(2, 7):
		img.set_pixel(x, 16, BRONZE[2])
		img.set_pixel(x, 17, BRONZE[1])
	for k: int in 5:
		img.set_pixel(1 + (k % 2), 18 + k, Color("22a09a"))
		img.set_pixel(6 + (k % 2), 18 + k, Color("0e5a5a"))
	# 자루 끝 청동
	for y: int in range(h - 4, h):
		for x: int in range(3, 6):
			img.set_pixel(x, y, BRONZE[1] if x != 4 else BRONZE[2])
	return {"image": img, "hand": hand, "tip": Vector2i(4, 0)}


## 활: 쥐는 곳이 가운데, 위아래 끝이 뒤(왼쪽)로 휜다. 시위는 화면(MobView)이 손에 맞춰 긋는다.
static func _bow() -> Dictionary:
	var w: int = 14
	var h: int = 58
	var hand: Vector2i = Vector2i(10, 29)
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		var u: float = absf(float(y - hand.y)) / float(hand.y)
		var x: int = int(round(10.0 - u * u * 8.0))
		var thick: int = 2 if u < 0.75 else 1
		for k: int in thick:
			img.set_pixel(clampi(x - k, 0, w - 1), y, WOOD[2 - k])
		img.set_pixel(clampi(x + 1, 0, w - 1), y, WOOD[0])
	# 손잡이 가죽 감개
	for y: int in range(hand.y - 4, hand.y + 5):
		for x: int in range(8, 12):
			img.set_pixel(x, y, LEATHER if (y % 2) == 0 else LEATHER.lightened(0.2))
	# 끝 장식
	for y: int in [0, 1, h - 2, h - 1]:
		img.set_pixel(2, y, BRONZE[2])
		img.set_pixel(3, y, BRONZE[1])
	return {"image": img, "hand": hand, "tip": Vector2i(2, 0), "ends": [Vector2i(2, 1), Vector2i(2, h - 2)]}


## 쌍검: 짧고 살짝 휜 검은 날(두 손에 하나씩).
static func _dagger() -> Dictionary:
	var d: Dictionary = SwordDesign.base()
	d["blade"] = 3
	d["length"] = 1
	d["width"] = 0
	d["curve"] = 2
	d["mat"] = 3
	d["hilt_mat"] = 3
	d["guard"] = 0
	d["glow_hue"] = 350
	d["aura"] = 0
	return SwordPainter.paint(d)
