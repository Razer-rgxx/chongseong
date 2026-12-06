class_name SwordArt
extends RefCounted
## 칼 그림 하나(512x512로 줄인 텍스처)와 모양 읽기(칼끝, 코등이, 날 가장자리).
## 그림이 없으면 도형으로 자리 표시 칼을 그린다. 좌표는 모두 512 텍스처 픽셀.

const SIZE := 512
const STEP := 4          # 모양을 읽을 때 4픽셀마다

static var _cache := {}

var texture: Texture2D
var image: Image          ## 깎기 전 원본(BladeSkin이 복사해 깎는다)
var top: float = 0.0      ## 칼끝
var bottom: float = 0.0   ## 손잡이 끝
var guard_y: float = 0.0  ## 코등이
var grip_y: float = 0.0   ## 쥐는 자리
var cx: float = 256.0
var rows: Dictionary = {} ## y(STEP 단위) -> Vector2(왼쪽, 오른쪽)


static func get_art(path: String) -> SwordArt:
	if _cache.has(path):
		return _cache[path]
	var a := SwordArt.new()
	var img: Image
	if path != "" and ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		img = tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	else:
		img = placeholder()
	a.image = img
	a.texture = ImageTexture.create_from_image(img)
	a._read(img)
	_cache[path] = a
	return a


func length() -> float:
	return bottom - top


## 날 가장자리(y에서 왼쪽, 오른쪽 x).
func edge(y: float) -> Vector2:
	var k := clampi(int(y / STEP) * STEP, int(top), int(bottom))
	while k >= top:
		if rows.has(k):
			return rows[k]
		k -= STEP
	return Vector2(cx - 8, cx + 8)


## 칼날 위 자리(t, side)의 날 가장자리 점(텍스처 좌표). side 0은 칼끝(가운데).
func edge_point(t: float, side: float) -> Vector2:
	var y := blade_y(t)
	var e := edge(y)
	if side < 0.0:
		return Vector2(e.x, y)
	if side > 0.0:
		return Vector2(e.y, y)
	return Vector2((e.x + e.y) * 0.5, y)


## 칼날 위 비율 t(0 칼끝 ~ 1 코등이)의 y.
func blade_y(t: float) -> float:
	return lerpf(top, guard_y, t)


func _read(img: Image) -> void:
	var small := img.duplicate() as Image
	small.resize(SIZE / STEP, SIZE / STEP, Image.INTERPOLATE_BILINEAR)
	var n := SIZE / STEP
	var first := -1
	var last := -1
	for y in n:
		var l := -1
		var r := -1
		for x in n:
			if small.get_pixel(x, y).a > 0.45:
				if l < 0:
					l = x
				r = x
		if l >= 0:
			rows[y * STEP] = Vector2(l * STEP, r * STEP + STEP)
			if first < 0:
				first = y
			last = y
	top = first * STEP
	bottom = last * STEP + STEP
	# 코등이 = 아래쪽 절반에서 가장 넓은 줄
	var best := 0.0
	guard_y = lerpf(top, bottom, 0.75)
	var y0 := int(lerpf(top, bottom, 0.5) / STEP) * STEP
	for y in range(y0, int(bottom), STEP):
		if rows.has(y):
			var w: float = rows[y].y - rows[y].x
			if w > best:
				best = w
				guard_y = y
	if rows.has(int(guard_y)):
		cx = (rows[int(guard_y)].x + rows[int(guard_y)].y) * 0.5
	grip_y = lerpf(guard_y, bottom, 0.45)


## 그림이 없는 칼(언덕지기): 크고 어두운 대검, 부서진 왕관 코등이, 홈을 따라 옅은 자홍 빛.
static func placeholder() -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := 256
	# 외곽선 먼저, 그 위에 몸
	for pass_i in 2:
		var o := 4 if pass_i == 0 else 0
		var col_blade := Pal.INK if pass_i == 0 else Pal.INK2
		# 날
		for y in range(18 - o, 330):
			var t := clampf(float(y - 18) / 60.0, 0.0, 1.0)
			var hw := int(lerpf(4.0, 38.0, t)) + o
			img.fill_rect(Rect2i(c - hw, y, hw * 2, 1), col_blade)
			if pass_i == 1:
				img.fill_rect(Rect2i(c, y, hw, 1), Pal.CLOAK)   # 그늘 한 면
		# 왕관 코등이(이빨 다섯, 하나는 부러짐)
		var gcol := Pal.INK if pass_i == 0 else Pal.CLOAK2
		img.fill_rect(Rect2i(c - 104 - o, 330 - o, 208 + o * 2, 24 + o * 2), gcol)
		for k in 5:
			var x := c - 96 + k * 48
			var h := 26 if k != 3 else 10
			for yy in h + o:
				var w := int(lerpf(12.0, 2.0, float(yy) / (h + o))) + o
				img.fill_rect(Rect2i(x - w, 330 - yy, w * 2, 1), gcol)
		# 손잡이, 머리
		img.fill_rect(Rect2i(c - 14 - o, 354, 28 + o * 2, 104), Pal.INK if pass_i == 0 else Pal.WINE)
		for yy in range(-22 - o, 22 + o):
			var w := int(sqrt(maxf(0.0, float((22 + o) * (22 + o) - yy * yy))))
			img.fill_rect(Rect2i(c - w, 478 + yy, w * 2, 1), Pal.INK if pass_i == 0 else Pal.CLOAK2)
	# 손잡이 감은 줄
	for y in range(360, 456, 12):
		img.fill_rect(Rect2i(c - 14, y, 28, 3), Pal.INK)
	# 홈(자홍 빛)
	img.fill_rect(Rect2i(c - 2, 70, 4, 250), Color(Pal.MAGENTA, 0.75))
	img.fill_rect(Rect2i(c - 6, 70, 12, 250), Color(Pal.MAGENTA, 0.18))
	return img
