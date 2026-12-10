class_name UiTheme
extends RefCounted
## 화면 공통 모양: 갈무리11 픽셀 글꼴(OFL), 어두운 남색 바탕, 납작한 단추.

const FONT_PATH: String = "res://assets/fonts/Galmuri11-ko.ttf"
const BG: Color = Color("1b1d2b")
const PANEL: Color = Color("2c2f45")
const LINE: Color = Color("4f6a6a")
const TEXT: Color = Color("efe9dc")
const DIM: Color = Color("9aa3a8")
const ACCENT: Color = Color("e8c170")
const BAD: Color = Color("d9626b")
const GOOD: Color = Color("7fd1a8")


static var _theme: Theme = null


static func box(fill: Color, border: Color, pad: int = 12) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(3)
	s.set_content_margin_all(pad)
	s.anti_aliasing = false
	return s


static func get_theme() -> Theme:
	if _theme != null:
		return _theme
	var t: Theme = Theme.new()
	# 픽셀 글꼴: 가장자리 흐림 없음(가져오기 설정 .import 에서 끔).
	var f: FontFile = load(FONT_PATH)
	if f != null:
		t.default_font = f
	t.default_font_size = 22
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", Color(DIM, 0.6))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color(DIM, 0.5))
	t.set_color("font_color", "RichTextLabel", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_stylebox("normal", "LineEdit", box(Color("14151f"), LINE, 10))
	t.set_stylebox("focus", "LineEdit", box(Color("14151f"), ACCENT, 10))
	t.set_stylebox("normal", "Button", box(PANEL, LINE, 14))
	t.set_stylebox("hover", "Button", box(Color("383c58"), ACCENT, 14))
	t.set_stylebox("pressed", "Button", box(Color("14151f"), ACCENT, 14))
	t.set_stylebox("disabled", "Button", box(Color("202232"), Color("33364a"), 14))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", box(Color("23253a"), LINE, 16))
	_theme = t
	return t


static func label(text: String, size: int = 22, color: Color = TEXT, wrap: bool = true) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, size: int = 22) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 72)
	return b


## 기술 한 줄 설명: 효과와 대가 후보 3개.
## 기술 한 줄 요약: 예전 기술은 효과 낱말, 대본 기술은 바꾼 점(changed)과 시험 결과.
static func skill_summary(sk: SwordData.Skill) -> String:
	var s: String
	if sk.legacy():
		s = RuleWords.describe_list(sk.effects, false)
	else:
		s = SkillProbe.describe(sk.probe)
		if sk.changed != "":
			s = sk.changed + " · " + s
	# 시전이 길면(0.5초 넘게) 같이 적는다: 그동안 서서 모으고, 맞으면 끊긴다
	var c: float = Battle.cast_sec(sk)
	if c > 0.5:
		s += " · 시전 %s초" % String.num(c, 1).trim_suffix(".0")
	return s


static func skill_lines(sk: SwordData.Skill, crack: int = 0) -> String:
	var s: String = "%s — %s" % [sk.name, skill_summary(sk)]
	if crack > 0:
		s += " (금 -%d)" % crack
	for k: int in sk.costs.size():
		var nm: String = sk.cost_names[k] if k < sk.cost_names.size() else ""
		s += "\n   대가 %d: %s%s" % [k + 1, (nm + ": ") if nm != "" else "", RuleWords.describe_list(sk.costs[k], true)]
	return s
