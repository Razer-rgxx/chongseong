extends Node3D
## 템플릿 둘러보기: F6으로 이 장면을 돌리면 단추로 하나씩 해 본다(카드 기울기·띠·곳 이름·연쇄·대사·추적 줄·흐림 창·물건 튀기·멈춤 프레임·카메라).

var _band: TplNoticeBand
var _title: TplAreaTitle
var _combo: TplComboMeter
var _dlg: TplDialogueBox
var _quest: TplQuestTracker
var _dim: TplModalDim
var _pk: TplPropKick
var _ck: TplCameraKick
var _hl: TplHitLight
var _n: int = 0
var _lines: Array = [["문지기", "언덕에 오르려거든 검부터 챙기게."], ["문지기", "검은 벨수록 닳는다. 부러지기 전에 바꿔 쥐게.", true]]
var _li: int = 0


func _ready() -> void:
	TplButtonJuice.install(get_tree())
	_world()
	var hud := CanvasLayer.new()
	add_child(hud)
	_band = TplNoticeBand.make(hud, -90.0, 620.0, 44.0, 17)
	_title = TplAreaTitle.make(hud)
	_combo = TplComboMeter.make(hud)
	_dlg = TplDialogueBox.make(hud)
	_quest = TplQuestTracker.make(hud)
	_quest.set_title("통을 베어 보기")
	var panel := VBoxContainer.new()
	panel.position = Vector2(20, 20)
	panel.add_theme_constant_override("separation", 6)
	hud.add_child(panel)
	for b in [["띠 알림", _on_band], ["곳 이름", func() -> void: _title.show_title("버려진 채석장")], ["연쇄 +1", _on_combo],
			["대사", _on_dialogue], ["카드 창(흐림)", _on_cards], ["베기(물건 튀기·빛·멈춤)", _on_slash], ["추적 줄 끝냄", func() -> void: _quest.done_flash()]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.pressed.connect(b[1])
		panel.add_child(btn)
	_dim = TplModalDim.make(hud)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	center.add_child(row)
	for i in 3:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 16)
		row.add_child(col)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(220, 150)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.028, 0.025, 0.96)
		sb.border_color = [Color(0.55, 0.6, 0.7), Color(0.98, 0.78, 0.3), Color(0.4, 0.6, 0.95)][i]
		sb.set_border_width_all(2)
		sb.set_content_margin_all(14)
		card.add_theme_stylebox_override("panel", sb)
		var l := Label.new()
		l.text = ["흔한 장검", "전설 · 들불", "귀한 세검"][i]
		card.add_child(l)
		col.add_child(card)
		TplCardTilt.attach(card, [Color(0.55, 0.6, 0.7), Color(0.98, 0.78, 0.3), Color(0.4, 0.6, 0.95)][i])
		var pick := Button.new()
		pick.text = "고르기"
		pick.pressed.connect(func() -> void: _dim.close())
		col.add_child(pick)


func _world() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.05, 0.06)
	env.environment.ambient_light_color = Color(0.3, 0.3, 0.35)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 0.6
	add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	floor_mi.mesh = pm
	add_child(floor_mi)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 4.5, 7.5)
	cam.rotation_degrees = Vector3(-30, 0, 0)
	add_child(cam)
	_ck = TplCameraKick.new()
	cam.add_child(_ck)
	_hl = TplHitLight.new()
	add_child(_hl)
	for i in 7:
		var a: float = i * TAU / 7.0
		TplPropKick.make(self, [&"barrel", &"crate", &"jar"][i % 3], Vector3(cos(a), 0, sin(a)) * 1.6, a)
	_pk = TplPropKick.new()
	add_child(_pk)
	_pk.setup(false)


func _on_band() -> void:
	_band.show_for("문지기와 이야기하기 완료  ·  조각 5", 2.4)


func _on_combo() -> void:
	_n += 1
	_combo.bump(_n, "조각 +3" if _n % 5 == 0 else "", 3.0, 5)


func _on_dialogue() -> void:
	if _dlg.is_typing():
		_dlg.finish_typing()
		return
	if _li >= _lines.size():
		_dlg.hide_box()
		_li = 0
		return
	var ln: Array = _lines[_li]
	_dlg.show_line(ln[0], ln[1], ln.size() > 2)
	_li += 1


func _on_cards() -> void:
	_dim.open()


func _on_slash() -> void:
	_pk.kick(Vector3.ZERO, 2.0, 0.08)
	_hl.flash(Vector3(0, 0.5, 0), true)
	_ck.shake(0.35)
	_ck.pinch(5.0)
	TplHitStop.hit(get_tree(), 0.05, 0.07)
