class_name SwordPainter
extends RefCounted
## 검 한 자루를 부품 PNG(assets/sword_parts, pixelcore로 그림)에서 짜 맞춘다.
## 순서: 날(+홈) → 폭(가운데 줄 늘이기·빼기) → 길이·날 끝(줄 다시 뽑기) → 새긴 글 → 휨(줄 밀기)
##       → 재질 색(회색 밝기 → 재질 색 줄) → 뒤 장식 · 날 · 손잡이 · 날밑 · 앞 장식 순으로 겹치기.
## 빛나는 칸(홈·새긴 글·표시색)은 따로 빛 그림(glow)에도 적어, SwordSprite가 더해(加) 그린다.
## 부품 칸의 붙는 점은 tools/art/sword_kit.js 위 주석과 같다.

const DIR: String = "res://assets/sword_parts/"
const BLADE_CX: int = 16
const BLADE_ANCHOR_Y: int = 77
const BODY_Y0: int = 34
const BODY_H: int = 40
const BASE_Y0: int = 74
const FULLER_CX: int = 8
const GUARD_ANCHOR: Vector2i = Vector2i(24, 12)
const GRIP_ANCHOR: Vector2i = Vector2i(8, 1)
const ORN_ANCHOR: Vector2i = Vector2i(24, 24)
const BODY_LEN: Array[int] = [22, 30, 40, 50, 62]
const TIP_SCALE: Array[float] = [0.45, 0.7, 1.0, 1.35, 1.75]
const CURVE_PX: float = 3.0
## 손이 쥐는 곳: 날밑 가운데에서 아래로.
const HAND_DY: int = 6
## 장식이 붙는 곳(0 없음), 날 뒤에 그리는 장식.
const ORN_AT: PackedStringArray = ["", "guard", "base", "guard", "guard", "mid", "guard", "guard", "guard", "guard", "mid", "guard"]
const ORN_BEHIND: Array[int] = [5, 6, 10]
const GLYPH_STEP: int = 6

## 재질마다 어두움 → 밝음 6색(쇠, 금, 검정, 뼈, 수정, 핏빛, 청동, 옥, 흑요석, 얼음).
const RAMPS: Array = [
	[Color("1c2028"), Color("3a4250"), Color("66727f"), Color("9eaab6"), Color("d4dee8"), Color("ffffff")],
	[Color("2c1a06"), Color("6c4610"), Color("ae7c22"), Color("dcae40"), Color("f8e494"), Color("fffbe4")],
	[Color("0a090e"), Color("1a1822"), Color("2e2a3a"), Color("4c465c"), Color("7a7294"), Color("b4acd0")],
	[Color("2c2418"), Color("5e5240"), Color("968a6e"), Color("c8bc9c"), Color("ebe2c8"), Color("fffaf0")],
	[Color("1c1244"), Color("343c92"), Color("5480d0"), Color("84c2f2"), Color("c4f0ff"), Color("ffffff")],
	[Color("1c0408"), Color("4c0c16"), Color("861a28"), Color("c03242"), Color("ee6e70"), Color("ffd2d0")],
	[Color("1e1008"), Color("4e2c12"), Color("8a5424"), Color("b87c38"), Color("6fae94"), Color("d8f0dc")],
	[Color("06200e"), Color("14482a"), Color("2a7a4a"), Color("52b07a"), Color("9ee0b8"), Color("e8fff0")],
	[Color("050308"), Color("120c1c"), Color("231a36"), Color("3c2e5c"), Color("8a6cd0"), Color("e6dcff")],
	[Color("123050"), Color("2a5c8a"), Color("5c9cc8"), Color("9cd2ee"), Color("d8f4ff"), Color("ffffff")],
]

const MARK_GLOW: int = 0x00ff00ff
const MARK_GLOW_DIM: int = 0x00a000ff
const MARK_HOLE: int = 0x0000ffff

static var _cache: Dictionary = {}


static func part(file: String) -> Image:
	if _cache.has(file):
		return _cache[file]
	var img: Image = null
	var path: String = DIR + file + ".png"
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		img = tex.get_image()
	if img == null:
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	_cache[file] = img
	return img


static func glow_color(d: Dictionary) -> Color:
	return Color.from_hsv(float(int(d["glow_hue"])) / 360.0, 0.72, 1.0)


static func _solid(img: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return false
	var c: Color = img.get_pixel(x, y)
	if c.a < 0.5:
		return false
	return c.r + c.g + c.b > 0.27 or c.to_rgba32() == MARK_HOLE


## 먹선·가장자리가 아닌 날 안쪽 칸.
static func _inner(img: Image, x: int, y: int) -> bool:
	return _solid(img, x, y) and _solid(img, x - 1, y) and _solid(img, x + 1, y)


static func _row_empty(img: Image, y: int) -> bool:
	for x: int in img.get_width():
		if img.get_pixel(x, y).a > 0.01:
			return false
	return true


## 날 + 홈(날 몸통 줄에 겹친다).
static func _blade_raw(d: Dictionary) -> Image:
	var b: Image = part("blade_%d" % d["blade"]).duplicate()
	if int(d["fuller"]) > 0:
		var f: Image = part("fuller_%d" % d["fuller"])
		for j: int in mini(BODY_H, f.get_height()):
			for fx: int in f.get_width():
				var c: Color = f.get_pixel(fx, j)
				if c.a < 0.5:
					continue
				var x: int = fx - FULLER_CX + BLADE_CX
				var y: int = BODY_Y0 + j
				if _inner(b, x, y):
					b.set_pixel(x, y, c)
	return b


## 폭: 가운데 등줄 옆 줄을 빼거나(1, 2) 겹쳐 넣는다(4, 5). 3이면 그대로.
static func _widen(src: Image, width: int, cx: int) -> Dictionary:
	var drop: Array[int] = []
	var dup: Array[int] = []
	match width:
		1: drop = [cx - 1, cx + 1]
		2: drop = [cx - 1]
		4: dup = [cx - 1, cx + 1]
		5: dup = [cx - 2, cx - 1, cx + 1, cx + 2]
	var cols: Array[int] = []
	for x: int in src.get_width():
		if drop.has(x):
			continue
		cols.append(x)
		if dup.has(x):
			cols.append(x)
	var out: Image = Image.create(cols.size(), src.get_height(), false, Image.FORMAT_RGBA8)
	for i: int in cols.size():
		out.blit_rect(src, Rect2i(cols[i], 0, 1, src.get_height()), Vector2i(i, 0))
	return {"img": out, "cx": cols.find(cx)}


## 길이(몸통 줄 수)와 날 끝(끝 줄 수)을 줄 단위로 다시 뽑는다.
static func _stretch(src: Image, length: int, tip: int) -> Dictionary:
	var w: int = src.get_width()
	var top: int = 0
	while top < BODY_Y0 - 1 and _row_empty(src, top):
		top += 1
	var tip_n: int = BODY_Y0 - top
	var new_tip: int = maxi(2, roundi(tip_n * TIP_SCALE[tip]))
	var body_n: int = BODY_LEN[length - 1]
	var base_n: int = src.get_height() - BASE_Y0
	var h: int = new_tip + body_n + base_n
	var out: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		var sy: int
		if y < new_tip:
			sy = top + mini(tip_n - 1, int(float(y) * tip_n / new_tip))
		elif y < new_tip + body_n:
			sy = BODY_Y0 + mini(BODY_H - 1, int(float(y - new_tip) * BODY_H / body_n))
		else:
			sy = BASE_Y0 + (y - new_tip - body_n)
		out.blit_rect(src, Rect2i(0, sy, w, 1), Vector2i(0, y))
	return {"img": out, "body0": new_tip, "body1": new_tip + body_n, "anchor": new_tip + body_n + (BLADE_ANCHOR_Y - BASE_Y0)}


## 글자 하나 → 3×4 새김 무늬(12비트). 가운데 세로획은 늘 있다.
static func glyph_bits(ch: String) -> int:
	var h: int = SwordDesign.seed_from_text(ch)
	var bits: int = (h & 0xfff) & ((h >> 12) | 0x492)
	return bits | (1 << 4) | (1 << 7)


## 새긴 글: 홈을 따라 아래에서 위로 글자마다 3×4 빛 무늬.
static func _engrave(img: Image, text: String, cx: int, body0: int, body1: int) -> void:
	var chars: PackedStringArray = []
	for i: int in text.length():
		var ch: String = text[i]
		if ch.strip_edges().is_empty():
			continue
		chars.append(ch)
	if chars.is_empty():
		return
	var y: int = body1 - 3 - 3
	var i: int = 0
	while y >= body0 + 2:
		var bits: int = glyph_bits(chars[i % chars.size()])
		for r: int in 4:
			for c: int in 3:
				if bits & (1 << (r * 3 + c)) == 0:
					continue
				var px: int = cx - 1 + c
				var py: int = y + r
				if _inner(img, px, py) and img.get_pixel(px, py).to_rgba32() != MARK_HOLE:
					img.set_pixel(px, py, Color8(0, 255, 0))
		y -= GLYPH_STEP
		i += 1


static func _shift(curve: int, r: int, anchor: int) -> int:
	var t: float = clampf(float(r) / float(maxi(1, anchor)), 0.0, 1.0)
	return roundi(curve * CURVE_PX * t * t)


## 휨: 위로 갈수록(뿌리에서 멀수록) 줄을 옆으로 민다.
static func _bend(src: Image, curve: int, anchor: int) -> Dictionary:
	var pad: int = absi(curve) * int(CURVE_PX) + 1
	var w: int = src.get_width()
	var h: int = src.get_height()
	var out: Image = Image.create(w + pad * 2, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		out.blit_rect(src, Rect2i(0, y, w, 1), Vector2i(pad + _shift(curve, anchor - y, anchor), y))
	return {"img": out, "pad": pad}


## 재질 색: 회색은 밝기로 재질 색 줄에서 고르고, 초록 보석은 빛 색으로 돌리고, 표시색은 빛·구멍으로.
## 빛나는 칸은 glow 그림의 at 자리에도 적는다.
static func recolor(img: Image, mat: int, glow: Color, glow_img: Image, at: Vector2i) -> Image:
	var out: Image = img.duplicate()
	var ramp: Array = RAMPS[clampi(mat, 0, RAMPS.size() - 1)]
	for y: int in out.get_height():
		for x: int in out.get_width():
			var c: Color = out.get_pixel(x, y)
			if c.a < 0.01:
				continue
			var v: int = c.to_rgba32()
			if v == MARK_GLOW or v == MARK_GLOW_DIM:
				var strong: bool = v == MARK_GLOW
				out.set_pixel(x, y, glow if strong else glow.darkened(0.3))
				_glow_put(glow_img, at + Vector2i(x, y), glow, 1.0 if strong else 0.55)
				continue
			if v == MARK_HOLE:
				out.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var mx: float = maxf(c.r, maxf(c.g, c.b))
			var mn: float = minf(c.r, minf(c.g, c.b))
			if mx - mn < 0.07:
				var l: float = (c.r + c.g + c.b) / 3.0
				if l < 0.085:
					continue
				var idx: int = clampi(roundi((l - 0.1) / 0.8 * 5.0), 0, 5)
				var nc: Color = ramp[idx]
				if mat == 4 or mat == 9:
					nc.a = 0.9 if mat == 4 else 0.84
				out.set_pixel(x, y, nc)
			elif c.g > c.r + 0.2 and c.g > c.b + 0.12:
				out.set_pixel(x, y, Color.from_hsv(glow.h, clampf(c.s, 0.4, 0.95), c.v, c.a))
	return out


static func _glow_put(glow_img: Image, p: Vector2i, col: Color, k: float) -> void:
	if glow_img == null:
		return
	var w: int = glow_img.get_width()
	var h: int = glow_img.get_height()
	for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var q: Vector2i = p + d
		if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
			continue
		var a: float = k * (1.0 if d == Vector2i.ZERO else 0.35)
		var old: Color = glow_img.get_pixelv(q)
		if old.a < a:
			glow_img.set_pixelv(q, Color(col.r, col.g, col.b, a))


static func _blend(dst: Image, src: Image, at: Vector2i) -> void:
	dst.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at)


## 검 한 자루. 돌려주는 것: image(그림), glow(빛 그림), hand(쥐는 점), tip(날 끝), spine(뿌리→끝 점들),
## half(날 반 폭), size. 좌표는 모두 그림 안 칸.
static func paint(design: Dictionary, engrave: String = "") -> Dictionary:
	var d: Dictionary = SwordDesign.cleaned(design)
	var wid: Dictionary = _widen(_blade_raw(d), int(d["width"]), BLADE_CX)
	var st: Dictionary = _stretch(wid["img"], int(d["length"]), int(d["tip"]))
	var strip: Image = st["img"]
	_engrave(strip, engrave, int(wid["cx"]), int(st["body0"]), int(st["body1"]))
	var anchor: int = st["anchor"]
	var bent: Dictionary = _bend(strip, int(d["curve"]), anchor)
	var blade: Image = bent["img"]
	var bcx: int = int(wid["cx"]) + int(bent["pad"])
	var curve: int = d["curve"]

	# 날밑 가운데 O = (0,0) 기준 자리
	var pieces: Array[Dictionary] = []
	var orn: int = d["ornament"]
	var orn_at: Vector2i = Vector2i.ZERO
	if orn > 0:
		match ORN_AT[orn]:
			"base": orn_at = Vector2i(0, -5)
			"mid":
				var r: int = int(anchor / 2.0)
				orn_at = Vector2i(_shift(curve, r, anchor), -r)
	var hilt: int = d["hilt_mat"]
	var mat: int = d["mat"]
	if orn > 0 and ORN_BEHIND.has(orn):
		pieces.append({"img": part("ornament_%d" % orn), "at": orn_at - ORN_ANCHOR, "mat": hilt})
	pieces.append({"img": blade, "at": Vector2i(-bcx, -anchor), "mat": mat})
	pieces.append({"img": part("grip_%d" % d["grip"]), "at": Vector2i(0, 1) - GRIP_ANCHOR, "mat": hilt})
	pieces.append({"img": part("guard_%d" % d["guard"]), "at": -GUARD_ANCHOR, "mat": hilt})
	if orn > 0 and not ORN_BEHIND.has(orn):
		pieces.append({"img": part("ornament_%d" % orn), "at": orn_at - ORN_ANCHOR, "mat": hilt})

	var bounds: Rect2i = Rect2i(0, 0, 1, 1)
	for p: Dictionary in pieces:
		bounds = bounds.merge(Rect2i(p["at"], (p["img"] as Image).get_size()))
	var o: Vector2i = -bounds.position
	var image: Image = Image.create(bounds.size.x, bounds.size.y, false, Image.FORMAT_RGBA8)
	var glow_img: Image = Image.create(bounds.size.x, bounds.size.y, false, Image.FORMAT_RGBA8)
	var gc: Color = glow_color(d)
	for p: Dictionary in pieces:
		var at: Vector2i = o + (p["at"] as Vector2i)
		_blend(image, recolor(p["img"], int(p["mat"]), gc, glow_img, at), at)

	var spine: PackedVector2Array = []
	for k: int in 9:
		var r: int = roundi(anchor * k / 8.0)
		spine.append(Vector2(o + Vector2i(_shift(curve, r, anchor), -r)))
	return {
		"image": image, "glow": glow_img, "hand": o + Vector2i(0, HAND_DY), "guard": o,
		"tip": spine[spine.size() - 1], "spine": spine, "half": 2 + int(d["width"]),
		"size": bounds.size, "glow_color": gc, "aura": int(d["aura"]),
	}
