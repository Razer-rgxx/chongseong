class_name RewardCard
extends Control
## 보상 카드 한 장: 글 대신 그림(동전 자루, 두루마리, 망토 입은 주인공, 빛나는 검, 칭호 깃발) + 수.
## r = {kind: "coins"|"scrolls"|"item"|"title"|"epithet", n, key, name}
## got = 이미 받음(체크), hot = 다음에 받을 것(테두리가 숨쉰다).

const PLAYER_TEX: String = "res://assets/swordsman/player.png"
const KIND_COL: Dictionary = {
	"coins": [Color("5a3d12"), Color("2a1d0c"), Color("f2c14e")],
	"scrolls": [Color("16506a"), Color("0d2633"), Color("7fe3ff")],
	"item": [Color("5b2a7a"), Color("221033"), Color("e3a6ff")],
	"title": [Color("7a2030"), Color("2e0c14"), Color("ff9aa8")],
	"epithet": [Color("1f5a52"), Color("0b2622"), Color("8fffe0")],
}

var r: Dictionary = {}
var got: bool = false
var hot: bool = false
var _t: float = 0.0
var _hue_halo: float = -1.0


static func make(p_r: Dictionary, sz: Vector2, p_got: bool = false, p_hot: bool = false) -> RewardCard:
	var c: RewardCard = RewardCard.new()
	c.r = p_r
	c.got = p_got
	c.hot = p_hot
	c.custom_minimum_size = sz
	c.size = sz
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c._build()
	return c


func _build() -> void:
	var kind: String = r.get("kind", "coins")
	var sz: Vector2 = custom_minimum_size
	var pic_h: float = sz.y * 0.72
	if sz.y < 100.0 and kind in ["coins", "scrolls"]:
		_chip(kind, sz)
		return
	match kind:
		"coins":
			var ic: TextureRect = TextureRect.new()
			ic.texture = StageTerrain.icon("coins")
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.position = Vector2(sz.x * 0.15, sz.y * 0.1)
			ic.size = Vector2(sz.x * 0.7, pic_h * 0.85)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(ic)
		"item":
			var key: String = r.get("key", "")
			if key.begins_with("cape:"):
				_hero(Wardrobe.cape(key.substr(5)), sz, pic_h)
			else:
				var g: Dictionary = Wardrobe.glow(key.substr(5))
				_hue_halo = float(g.get("hue", 200))
				var sw: SwordData = Game.current_sword()
				var d: Dictionary = sw.design.duplicate()
				d["glow_hue"] = int(g.get("hue", 200))
				var card: SwordCard = SwordCard.new()
				card.setup(d, sw.engrave, 2)
				var csz: Vector2 = card.custom_minimum_size
				var k: float = minf(1.0, minf(sz.x * 0.8 / csz.x, pic_h * 0.92 / csz.y))
				card.scale = Vector2(k, k)
				card.position = Vector2((sz.x - csz.x * k) * 0.5, (pic_h - csz.y * k) * 0.5 + 4)
				add_child(card)
		"bond":
			_hero(r.get("cape", {}), sz, pic_h)
	# 아래 띠: 수 또는 이름
	var txt: String = ""
	match kind:
		"coins", "scrolls":
			txt = "×%d" % int(r.get("n", 0))
		_:
			txt = String(r.get("name", ""))
	if kind in ["title", "epithet"]:
		var l: Label = UiTheme.label(txt, 22 if txt.length() <= 4 else 18, Color.WHITE, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if sz.y < 100.0:
			l.position = Vector2(sz.x * 0.08, 0)
			l.size = Vector2(sz.x * 0.84, sz.y)
		else:
			l.position = Vector2(8, sz.y * 0.32)
			l.size = Vector2(sz.x - 16, sz.y * 0.3)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 6)
		add_child(l)
		return
	var lb: Label = UiTheme.label(txt, 26 if kind in ["coins", "scrolls"] else 18, Color.WHITE, false)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb.position = Vector2(0, pic_h)
	lb.size = Vector2(sz.x, sz.y - pic_h)
	lb.clip_text = true
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lb.add_theme_constant_override("outline_size", 6)
	add_child(lb)


## 작은 칸: 왼쪽 그림, 오른쪽 수.
func _chip(kind: String, sz: Vector2) -> void:
	if kind == "coins":
		var ic: TextureRect = TextureRect.new()
		ic.texture = StageTerrain.icon("coins")
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.position = Vector2(4, sz.y * 0.15)
		ic.size = Vector2(sz.x * 0.42, sz.y * 0.7)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(ic)
	var lb: Label = UiTheme.label("×%d" % int(r.get("n", 0)), 20 if sz.x < 90.0 else 24, Color.WHITE, false)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb.position = Vector2(0, 0)
	lb.size = Vector2(sz.x - 8, sz.y)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lb.add_theme_constant_override("outline_size", 6)
	add_child(lb)


## 망토를 입은 주인공(멈춘 그림).
func _hero(cape: Dictionary, sz: Vector2, pic_h: float) -> void:
	var f: Fighter = Fighter.new("나", Game.current_sword(), 0.0, 1, 30)
	var v: FighterView = FighterView.new()
	v.setup(f, load(PLAYER_TEX), "")
	v.set_cape(cape)
	var k: float = pic_h / 118.0
	v.scale = Vector2(k, k)
	v.position = Vector2(sz.x * 0.52, pic_h - 4)
	add_child(v)


func _process(delta: float) -> void:
	if hot:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var kind: String = r.get("kind", "coins")
	var cols: Array = KIND_COL.get("item" if kind == "bond" else kind, KIND_COL["coins"])
	var sz: Vector2 = size
	var top: Color = cols[0]
	var bot: Color = cols[1]
	# 세로 그러데이션 + 가운데 빛
	var n: int = 12
	for i: int in n:
		var y0: float = sz.y * i / n
		draw_rect(Rect2(0, y0, sz.x, sz.y / n + 1), top.lerp(bot, float(i) / (n - 1)))
	var glow_c: Color = cols[2]
	if _hue_halo >= 0.0:
		glow_c = Color.from_hsv(_hue_halo / 360.0, 0.7, 1.0)
	for i: int in 6:
		draw_circle(Vector2(sz.x * 0.5, sz.y * 0.38), sz.x * (0.5 - i * 0.07), Color(glow_c, 0.05 + i * 0.025))
	var chip: bool = sz.y < 100.0 and kind in ["coins", "scrolls"]
	match kind:
		"scrolls":
			if chip:
				_draw_scroll(Vector2(sz.x * 0.28, sz.y * 0.5), minf(sz.x * 0.46, sz.y * 1.0), glow_c)
			else:
				_draw_scroll(Vector2(sz.x * 0.5, sz.y * 0.38), sz.x * 0.62, glow_c)
		"title", "epithet":
			_draw_banner(sz, glow_c)
	# 아래 띠
	if not kind in ["title", "epithet"] and not chip:
		draw_rect(Rect2(0, sz.y * 0.72, sz.x, sz.y * 0.28), Color(0, 0, 0, 0.35))
	# 테두리
	var bc: Color = glow_c
	var bw: float = 3.0
	if hot:
		bw = 4.0 + 2.0 * (0.5 + 0.5 * sin(_t * 5.0))
		bc = Color.WHITE.lerp(glow_c, 0.4)
	draw_rect(Rect2(Vector2.ONE * bw * 0.5, sz - Vector2.ONE * bw), bc, false, bw)
	if got:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.45))
		var k: float = 0.6 if sz.y < 100.0 else 1.0
		var c: Vector2 = Vector2(14, 14) if sz.y < 100.0 else Vector2(sz.x - 24, 24)
		draw_circle(c, 17 * k, Color("3ecf6e"))
		draw_polyline(PackedVector2Array([c + Vector2(-8, 0) * k, c + Vector2(-2, 7) * k, c + Vector2(9, -7) * k]), Color.WHITE, 4.0 * k)


## 말린 두루마리: 양피지 몸통 + 양 끝 말린 대 + 가운데 빛나는 무늬.
func _draw_scroll(c: Vector2, w: float, glow_c: Color) -> void:
	var h: float = w * 0.62
	var body: Rect2 = Rect2(c - Vector2(w * 0.42, h * 0.5), Vector2(w * 0.84, h))
	draw_rect(body, Color("e8d6a8"))
	draw_rect(Rect2(body.position + Vector2(0, h * 0.82), Vector2(body.size.x, h * 0.18)), Color("c9b07a"))
	for sx: float in [-1.0, 1.0]:
		var x: float = c.x + sx * w * 0.46
		draw_rect(Rect2(x - w * 0.06, c.y - h * 0.62, w * 0.12, h * 1.24), Color("8a5a2b"))
		draw_rect(Rect2(x - w * 0.06, c.y - h * 0.62, w * 0.04, h * 1.24), Color("b07a40"))
		draw_rect(Rect2(x - w * 0.08, c.y - h * 0.7, w * 0.16, h * 0.1), Color("d9a23a"))
		draw_rect(Rect2(x - w * 0.08, c.y + h * 0.6, w * 0.16, h * 0.1), Color("d9a23a"))
	draw_circle(c, h * 0.3, Color(glow_c, 0.35))
	draw_arc(c, h * 0.24, 0, TAU, 24, glow_c, 3.0)
	for i: int in 4:
		var a: float = TAU * i / 4 + PI / 4
		draw_line(c + Vector2.from_angle(a) * h * 0.08, c + Vector2.from_angle(a) * h * 0.2, glow_c, 3.0)


## 칭호 깃발: 끝이 갈라진 띠 두 겹.
func _draw_banner(sz: Vector2, glow_c: Color) -> void:
	var compact: bool = sz.y < 100.0
	var y: float = sz.y * (0.42 if compact else 0.47)
	var hh: float = sz.y * (0.3 if compact else 0.17)
	var l: float = 6.0
	var rr: float = sz.x - 6.0
	var back: Color = glow_c.darkened(0.55)
	for sx: float in [0.0, 1.0]:
		var x0: float = l if sx == 0.0 else rr - sz.x * 0.2
		var x1: float = x0 + sz.x * 0.2
		var notch: float = x0 + sz.x * 0.06 if sx == 0.0 else x1 - sz.x * 0.06
		var pts: PackedVector2Array = [Vector2(x0, y - hh * 0.6), Vector2(x1, y - hh * 0.6), Vector2(x1, y + hh * 1.3), Vector2(x0, y + hh * 1.3)]
		pts.insert(3 if sx == 0.0 else 2, Vector2(notch, y + hh * 0.35))
		draw_colored_polygon(pts, back)
	draw_rect(Rect2(l + sz.x * 0.1, y - hh, rr - l - sz.x * 0.2, hh * 2.0), glow_c.darkened(0.25))
	draw_rect(Rect2(l + sz.x * 0.1, y - hh, rr - l - sz.x * 0.2, hh * 0.35), Color(1, 1, 1, 0.18))
	# 위 별 셋
	if compact:
		return
	for i: int in 3:
		var p: Vector2 = Vector2(sz.x * (0.3 + 0.2 * i), sz.y * 0.17 - (8.0 if i == 1 else 0.0))
		_star(p, 11.0 if i == 1 else 8.0, glow_c.lightened(0.3))


func _star(c: Vector2, rad: float, col: Color) -> void:
	var pts: PackedVector2Array = []
	for i: int in 10:
		var a: float = -PI / 2 + TAU * i / 10
		pts.append(c + Vector2.from_angle(a) * (rad if i % 2 == 0 else rad * 0.45))
	draw_colored_polygon(pts, col)


## 한 판 보상(Level.level_reward)을 카드 목록으로: 꾸미기 > 칭호 > 두루마리 > 동전 순.
static func level_cards(rw: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if String(rw.get("item", "")) != "":
		out.append(item_card(String(rw["item"])))
	if String(rw.get("title", "")) != "":
		out.append({"kind": "title", "name": String(rw["title"])})
	out.append({"kind": "scrolls", "n": int(rw.get("scrolls", 0))})
	out.append({"kind": "coins", "n": int(rw.get("coins", 0))})
	return out


static func mastery_cards(rw: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if String(rw.get("item", "")) != "":
		out.append(item_card(String(rw["item"])))
	if String(rw.get("epithet", "")) != "":
		out.append({"kind": "epithet", "name": String(rw["epithet"])})
	out.append({"kind": "scrolls", "n": int(rw.get("scrolls", 0))})
	out.append({"kind": "coins", "n": int(rw.get("coins", 0))})
	return out


static func item_card(key: String) -> Dictionary:
	if key == Level.BOND_CAPE:
		var c: Dictionary = Wardrobe.cape("bond").duplicate()
		if Game.state.sword != null:
			c["hue"] = float(int(Game.state.sword.design.get("glow_hue", 200)))
		return {"kind": "bond", "key": key, "name": "한몸", "cape": c}
	return {"kind": "item", "key": key, "name": String(Wardrobe.item(key).get("name", ""))}
