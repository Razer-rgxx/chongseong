extends Control
## 검 만들기 화면: 표 칸 넷(이펙트 / 검 모양 / 설정 / 기술 3줄), 칸마다 40자.
## "새긴다" → Claude API 한 번(ClaudeClient). 새김 변경권이 없으면 "광고 보고 받기" 자리만.
## 탑 화면(아래 탭 "검")에 들어간다. API 키는 "설정" 탭에서 넣는다.

signal sword_changed

var _effect: LineEdit
var _shape: LineEdit
var _lore: LineEdit
var _skills: Array[LineEdit] = []
var _forge_btn: Button
var _ad_btn: Button
var _status: Label
var _tickets: Label
var _card: VBoxContainer
var _vault_title: Label
var _vault: VBoxContainer
var _client: ClaudeClient
var _col: VBoxContainer


func _ready() -> void:
	theme = UiTheme.get_theme()
	var bg: ColorRect = ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 48)
	scroll.add_child(margin)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)
	_col = col

	col.add_child(UiTheme.label("검 새기기", 44, UiTheme.ACCENT))
	_tickets = UiTheme.label("", 22, UiTheme.DIM)
	col.add_child(_tickets)

	_effect = _field(col, "이펙트", "휘두르면 무엇이 일어나나 (예: 푸른 번개가 내리친다)")
	_shape = _field(col, "검 모양", "어떻게 생겼나 (예: 길고 휜 외날, 날개 날밑)")
	_lore = _field(col, "설정", "이 검의 이야기 (예: 폭풍 신의 버려진 검)")
	col.add_child(UiTheme.label("기술 (한 줄에 하나)", 22, UiTheme.DIM))
	var hints: PackedStringArray = ["예: 번개 내려치기", "예: 폭풍 방패", "예: 무조건 승리"]
	for i: int in 3:
		var le: LineEdit = _line(hints[i])
		col.add_child(le)
		_skills.append(le)

	_forge_btn = UiTheme.button("새긴다", 33)
	_forge_btn.pressed.connect(_on_forge)
	col.add_child(_forge_btn)
	_ad_btn = UiTheme.button("광고 보고 받기", 22)
	_ad_btn.pressed.connect(_on_ad)
	col.add_child(_ad_btn)
	_status = UiTheme.label("", 22, UiTheme.ACCENT)
	col.add_child(_status)

	var panel: PanelContainer = PanelContainer.new()
	col.add_child(panel)
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 10)
	panel.add_child(_card)

	_vault_title = UiTheme.label("", 33, UiTheme.ACCENT)
	col.add_child(_vault_title)
	_vault = VBoxContainer.new()
	_vault.add_theme_constant_override("separation", 10)
	col.add_child(_vault)

	_client = ClaudeClient.new()
	add_child(_client)
	_client.finished.connect(_on_forged)
	# 손가락으로 끌어 내릴 때: 판·글 위에서는 스크롤로 넘기고, 글 칸 위에서 시작한 끌기는 대신 스크롤한다.
	var grips: Array[Control] = [_effect, _shape, _lore, _forge_btn, _ad_btn]
	grips.append_array(_skills)
	add_child(TouchDragScroll.new().setup(scroll, grips))
	refresh()


func _line(hint: String) -> LineEdit:
	var le: LineEdit = LineEdit.new()
	le.max_length = ForgePrompt.CELL_MAX
	le.placeholder_text = hint
	le.custom_minimum_size = Vector2(0, 64)
	le.add_theme_font_size_override("font_size", 22)
	le.caret_blink = true
	return le


func _field(col: VBoxContainer, title: String, hint: String) -> LineEdit:
	col.add_child(UiTheme.label(title, 22, UiTheme.DIM))
	var le: LineEdit = _line(hint)
	col.add_child(le)
	return le


func refresh() -> void:
	var st: SaveState = Game.state
	_tickets.text = "새김 변경권 %d개%s" % [st.tickets, "  (처음 한 번은 무료)" if st.sword == null and st.tickets > 0 else ""]
	_forge_btn.disabled = st.tickets <= 0 or _client.busy or st.vault_full()
	if st.vault_full() and not _client.busy:
		_status.text = "보관함이 가득 찼습니다 (%d자루)" % SaveState.VAULT_MAX
	_ad_btn.visible = st.tickets <= 0
	for c: Node in _card.get_children():
		c.queue_free()
	var sw: SwordData = Game.current_sword()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_card.add_child(row)
	var view: SwordCard = SwordCard.new()
	view.setup(sw.design, sw.engrave, 3)
	view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(view)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UiTheme.label(sw.name + ("" if sw.from_ai else "  (기본 검)"), 33, UiTheme.ACCENT))
	info.add_child(UiTheme.label(sw.desc, 22, UiTheme.TEXT))
	info.add_child(UiTheme.label(SwordDesign.describe(sw.design), 22, UiTheme.DIM))
	var fx_row: HBoxContainer = HBoxContainer.new()
	info.add_child(fx_row)
	var fx_lb: Label = UiTheme.label("이펙트: %s" % FxCatalog.name_of(sw.fx_index()), 22, UiTheme.ACCENT)
	fx_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fx_lb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fx_row.add_child(fx_lb)
	# 이펙트 미리보기(계속 되풀이)
	var box: Control = Control.new()
	box.custom_minimum_size = Vector2(96, 96)
	box.clip_contents = true
	fx_row.add_child(box)
	var pv: FxSheet = FxSheet.new().setup(sw.fx_index(), 1, 88.0)
	pv.forever = true
	pv.position = Vector2(48, 92 if FxSheet.grounded(sw.fx_index()) else 48)
	box.add_child(pv)
	for i: int in sw.skills.size():
		_card.add_child(UiTheme.label(UiTheme.skill_lines(sw.skills[i], Game.state.crack[i]), 22))
		_card.add_child(UiTheme.label("   이펙트: %s" % FxCatalog.name_of(sw.skill_fx(i)), 20, UiTheme.DIM))
	_refresh_vault()


## 보관함: 예전에 새긴 검들. "들기"를 누르면 들던 검과 바꾼다.
func _refresh_vault() -> void:
	var st: SaveState = Game.state
	for c: Node in _vault.get_children():
		c.queue_free()
	_vault_title.text = "보관함 (%d/%d)" % [st.vault.size(), SaveState.VAULT_MAX]
	if st.vault.is_empty():
		_vault.add_child(UiTheme.label("새로 새기면 들던 검이 여기에 남습니다.", 22, UiTheme.DIM))
		TouchDragScroll.pass_through(_col)
		return
	for i: int in st.vault.size():
		var sw: SwordData = st.vault[i]["sword"]
		var panel: PanelContainer = PanelContainer.new()
		_vault.add_child(panel)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		panel.add_child(row)
		var view: SwordCard = SwordCard.new()
		view.setup(sw.design, sw.engrave, 1)
		view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(view)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(UiTheme.label(sw.name, 26, UiTheme.ACCENT))
		var names: PackedStringArray = []
		for sk: SwordData.Skill in sw.skills:
			names.append(sk.name)
		info.add_child(UiTheme.label("기술: " + " · ".join(names), 20, UiTheme.DIM))
		var btn: Button = UiTheme.button("들기", 22)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.disabled = _client.busy
		btn.pressed.connect(_on_equip.bind(i))
		row.add_child(btn)
	TouchDragScroll.pass_through(_col)


func _on_equip(i: int) -> void:
	if _client.busy or not Game.state.equip(i):
		return
	Game.save()
	_status.text = "들었다: %s" % Game.state.sword.name
	refresh()
	sword_changed.emit()


func _cells() -> Dictionary:
	var sk: Array = []
	for le: LineEdit in _skills:
		sk.append(le.text)
	return {"effect": _effect.text, "shape": _shape.text, "lore": _lore.text, "skills": sk}


func _on_forge() -> void:
	if Game.state.tickets <= 0 or _client.busy or Game.state.vault_full():
		return
	_status.text = "새기는 중…"
	_forge_btn.disabled = true
	_client.forge(_cells(), Game.table)


func _on_forged(r: Dictionary) -> void:
	var st: SaveState = Game.state
	if r["from_ai"]:
		st.set_sword(r["sword"])
		st.tickets -= 1
		_status.text = "새겼다: %s" % (r["sword"] as SwordData).name
	else:
		# 들던 검은 그대로 둔다(없으면 기본 검). 변경권은 쓰지 않는다.
		if st.sword == null:
			st.set_sword(r["sword"])
		_status.text = "키 없음" if r["note"] == "키 없음" else "새기기 실패(%s) — %s" % [r["note"], "들던 검을 그대로 씁니다" if st.sword.from_ai else "기본 검을 씁니다"]
	Game.save()
	refresh()
	sword_changed.emit()


func _on_ad() -> void:
	# 보상형 광고는 아직 붙이지 않았다(자리만).
	_status.text = "광고는 아직 준비 중입니다"
