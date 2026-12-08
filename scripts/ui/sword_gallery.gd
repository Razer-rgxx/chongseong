extends Control
## 확인용: 랜덤 검 20자루를 한 화면에 늘어놓는다(부품·숫자·새긴 글·오라). 화면을 누르면 다시 뽑는다.

const COUNT: int = 20
const COLS: int = 5
const PX: int = 2
const WORDS: PackedStringArray = ["폭풍", "달빛", "버려진 신", "피의 맹세", "서리 왕관", "불꽃", "잿빛 날개", "검은 별", "뼈의 노래", "새벽"]

var seed_value: int = 1
var _grid: GridContainer
var _title: Label


func _ready() -> void:
	theme = UiTheme.get_theme()
	var bg: ColorRect = ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col: VBoxContainer = VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	_title = UiTheme.label("", 22, UiTheme.ACCENT, false)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	_grid = GridContainer.new()
	_grid.columns = COLS
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 0)
	_grid.add_theme_constant_override("v_separation", 0)
	col.add_child(_grid)
	build()


func build() -> void:
	for c: Node in _grid.get_children():
		c.queue_free()
	_title.text = "검 갤러리 · 씨앗 %d · 눌러서 다시" % seed_value
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in COUNT:
		var design: Dictionary = SwordDesign.random(rng)
		var text: String = WORDS[rng.randi() % WORDS.size()] + WORDS[rng.randi() % WORDS.size()]
		design = SwordDesign.twist(design, SwordDesign.seed_from_text(text))
		var cell: VBoxContainer = VBoxContainer.new()
		cell.custom_minimum_size = Vector2(720.0 / COLS, 290)
		cell.alignment = BoxContainer.ALIGNMENT_END
		_grid.add_child(cell)
		var card: SwordCard = SwordCard.new()
		card.setup(design, text, PX)
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.add_child(card)
		var lb: Label = UiTheme.label("%s\n%s" % [SwordDesign.BLADES[design["blade"]], SwordDesign.MATERIALS[design["mat"]] + "·" + SwordDesign.AURAS[design["aura"]]], 11, UiTheme.DIM, false)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(lb)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		seed_value += 1
		build()
