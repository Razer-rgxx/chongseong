class_name StageTerrain
extends Node2D
## 탑 한 층의 길을 그린다(배경 위, 검객 아래): 구덩이, 발판, 결투장 문, 길에 놓인 동전.
## 그림은 assets/stage/kit.png(pixelcore). 좌표는 월드 칸, 땅 줄은 ground_y. 규칙(Battle·StageLayout)은 읽기만 한다.

const KIT: String = "res://assets/stage/kit.png"
const LEDGE_L: Rect2 = Rect2(0, 0, 16, 20)
const LEDGE_M: Rect2 = Rect2(16, 0, 32, 20)
const LEDGE_R: Rect2 = Rect2(48, 0, 16, 20)
const PIT_L: Rect2 = Rect2(64, 0, 16, 60)
const PIT_R: Rect2 = Rect2(80, 0, 16, 60)
const GATE: Rect2 = Rect2(100, 0, 44, 160)
const COIN: Rect2 = Rect2(154, 2, 12, 12)
const ICON_IDS: PackedStringArray = ["potion", "charm", "whetstone", "elixir", "ticket", "shard", "coins"]

static var _kit: Texture2D = null

var battle: Battle
var ground_y: float = 300.0
var _gate_drop: float = 0.0


static func kit() -> Texture2D:
	if _kit == null and ResourceLoader.exists(KIT):
		_kit = load(KIT)
	return _kit


## 상점·HUD 그림(24×24).
static func icon(id: String) -> AtlasTexture:
	var a: AtlasTexture = AtlasTexture.new()
	a.atlas = kit()
	var i: int = maxi(0, ICON_IDS.find(id))
	a.region = Rect2(i * 24, 171, 24, 26)
	return a


## 아래 탭 그림(24×24): 0 상점 · 1 가방 · 2 전투 · 3 검 · 4 설정
static func tab_icon(i: int) -> AtlasTexture:
	var a: AtlasTexture = AtlasTexture.new()
	a.atlas = kit()
	a.region = Rect2(i * 24, 201, 24, 26)
	return a


static func coin_icon() -> AtlasTexture:
	var a: AtlasTexture = AtlasTexture.new()
	a.atlas = kit()
	a.region = COIN
	return a


func setup(b: Battle, p_ground_y: float) -> void:
	battle = b
	ground_y = p_ground_y
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if battle != null and battle.gate_closed:
		_gate_drop = minf(1.0, _gate_drop + delta * 4.0)
	queue_redraw()


func _draw() -> void:
	var L: StageLayout = battle.layout if battle != null else null
	var tex: Texture2D = kit()
	if L == null or tex == null:
		return
	# 구덩이: 바닥을 검게 파내고 양쪽에 부서진 가장자리
	for p: Dictionary in L.pits:
		var x0: float = p["x0"]
		var x1: float = p["x1"]
		draw_rect(Rect2(x0, ground_y, x1 - x0, 80.0), Color("050408"))
		for k: int in 6:
			draw_rect(Rect2(x0, ground_y + 6.0 + k * 9.0, x1 - x0, 2.0), Color(0.12, 0.08, 0.16, 0.5 - k * 0.07))
		draw_texture_rect_region(tex, Rect2(x0 - 11.0, ground_y, 16, 60), PIT_L)
		draw_texture_rect_region(tex, Rect2(x1 - 5.0, ground_y, 16, 60), PIT_R)
	# 발판: 왼끝 · 가운데(이어 붙임) · 오른끝, 윗면이 y
	for p: Dictionary in L.platforms:
		var x0: float = p["x0"]
		var x1: float = p["x1"]
		var top: float = ground_y + float(p["y"])
		# 매단 사슬 두 줄
		for cx: float in [x0 + 12.0, x1 - 12.0]:
			var y: float = top - 4.0
			while y > top - 120.0 and y > 0.0:
				draw_rect(Rect2(cx - 1.0, y - 3.0, 2.0, 3.0), Color(0.45, 0.32, 0.18, 0.8))
				y -= 5.0
		draw_texture_rect_region(tex, Rect2(x0, top - 1.0, 16, 20), LEDGE_L)
		var x: float = x0 + 16.0
		while x < x1 - 16.0:
			var w: float = minf(32.0, x1 - 16.0 - x)
			draw_texture_rect_region(tex, Rect2(x, top - 1.0, w, 20), Rect2(LEDGE_M.position, Vector2(w, 20)))
			x += w
		draw_texture_rect_region(tex, Rect2(x1 - 16.0, top - 1.0, 16, 20), LEDGE_R)
	# 결투장 문: 돌 문틀 + 창살(지나면 떨어져 닫힌다)
	var gx: float = L.gate_x
	var frame_col: Color = Color("232233")
	draw_rect(Rect2(gx - 34.0, ground_y - 176.0, 10.0, 176.0), frame_col)
	draw_rect(Rect2(gx + 24.0, ground_y - 176.0, 10.0, 176.0), frame_col)
	draw_rect(Rect2(gx - 40.0, ground_y - 186.0, 80.0, 12.0), Color("2e2c40"))
	draw_rect(Rect2(gx - 40.0, ground_y - 186.0, 80.0, 2.0), Color("5a5872"))
	var bars_y: float = lerpf(ground_y - 160.0 - 132.0, ground_y - 160.0, _gate_drop)
	draw_texture_rect_region(tex, Rect2(gx - 22.0, bars_y, 44, 160), GATE)
	# 길에 놓인 동전: 둥실 뜨며 돈다
	var t: float = Engine.get_process_frames() * 0.08
	for c: Dictionary in battle.pickups:
		if c["taken"]:
			continue
		var cx: float = c["x"]
		var cy: float = ground_y + float(c["y"]) + sin(t + cx * 0.05) * 2.0
		var sx: float = absf(cos(t * 0.7 + cx * 0.03))
		draw_texture_rect_region(tex, Rect2(cx - 6.0 * sx, cy - 6.0, 12.0 * sx, 12.0), COIN)
