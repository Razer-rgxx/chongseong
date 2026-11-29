extends SceneTree
## 템플릿 확인(애드온 없이). 프로젝트 맨 위에서: godot --headless --path . -s templates/tests/run_templates.gd
## 규칙이 있는 것(락스텝·선입력·설정 변환·물건 튀기)은 값을 보고, 화면 것은 만들어 몇 프레임 돌려 오류가 없는지만 본다.

var _pass: int = 0
var _fail: int = 0


func check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		printerr("실패: ", what)


func _init() -> void:
	_press_buffer()
	_settings_dict()
	_lockstep(0, 0, 0.0, "지연 없음")
	_lockstep(1, 6, 0.0, "지연·뒤섞임")
	_lockstep(2, 6, 0.3, "지연·30% 빠짐")
	_lockstep_desync()
	await _ui()
	await _props()
	print("템플릿 통과 %d, 실패 %d" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)


func _press_buffer() -> void:
	var b := TplPressBuffer.new()
	b.press(0.1)
	b.end_tick(0.05, false)
	check(b.on(), "선입력: 창 안에서는 남는다")
	b.end_tick(0.06, false)
	check(not b.on(), "선입력: 창이 지나면 사라진다")
	b.press(0.1)
	b.end_tick(0.01, true)
	check(not b.on(), "선입력: 쓰이면 바로 비운다")


func _settings_dict() -> void:
	var k := InputEventKey.new()
	k.physical_keycode = KEY_F
	check(TplSettings.to_dict(TplSettings.event_of(TplSettings.to_dict(k))) == {"key": int(KEY_F)}, "설정: 키 되돌리기")
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_RIGHT
	check(TplSettings.to_dict(m) == {"mouse": int(MOUSE_BUTTON_RIGHT)}, "설정: 마우스 단추")


## 두 자리가 서로 다른 입력을 내고, 양쪽이 같은 틱에 같은 입력 쌍을 받는지 본다.
func _lockstep(dmin: int, dmax: int, loss: float, what: String) -> void:
	var links: Array[TplLoopLink] = TplLoopLink.pair(7, dmin, dmax, loss)
	links[0].find_match()
	links[1].find_match()
	var a := TplLockstep.new(links[0])
	var b := TplLockstep.new(links[1])
	var got: Array = [[], []]
	var ls: Array = [a, b]
	for f in 400:
		for s in 2:
			var mine := PackedByteArray([s, f % 256])
			(ls[s] as TplLockstep).push_local(mine)
		for s in 2:
			links[s].poll(1.0 / 30.0)
			while (ls[s] as TplLockstep).ready():
				got[s].append((ls[s] as TplLockstep).pop())
	var n: int = mini(got[0].size(), got[1].size())
	var same: bool = n > 300
	for i in n:
		same = same and got[0][i] == got[1][i]
	check(same, "락스텝(%s): 양쪽이 같은 입력 쌍 %d틱" % [what, n])
	if n > 10:   # 지연(4틱) 뒤에는 0번 자리의 입력이 0, 1번이 1로 시작한다
		check((got[0][10][0] as PackedByteArray)[0] == 0 and (got[0][10][1] as PackedByteArray)[0] == 1, "락스텝(%s): 자리 순서" % what)


func _lockstep_desync() -> void:
	var links: Array[TplLoopLink] = TplLoopLink.pair(3)
	links[0].find_match()
	links[1].find_match()
	var a := TplLockstep.new(links[0])
	var b := TplLockstep.new(links[1])
	var hit: Array = []
	b.desync.connect(func(t: int) -> void: hit.append(t))
	a.report_hash(30, 111)
	b.report_hash(30, 222)
	links[0].poll(0.0)
	links[1].poll(0.0)
	check(not hit.is_empty(), "락스텝: 해시가 다르면 어긋남을 알린다")


func _ui() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(200, 120)
	layer.add_child(card)
	var tilt := TplCardTilt.attach(card, Color.GOLD)
	var band := TplNoticeBand.make(layer, -100.0, 600.0, 44.0, 18)
	band.show_key("E", "문을 연다")
	var title := TplAreaTitle.make(layer)
	title.show_title("버려진 채석장")
	var combo := TplComboMeter.make(layer)
	var dlg := TplDialogueBox.make(layer)
	dlg.show_line("문지기", "언덕에 오르려거든 검부터 챙기게.")
	var q := TplQuestTracker.make(layer)
	q.set_title("문지기와 이야기하기")
	var compass := TplCompassBand.make(layer)
	var dim := TplModalDim.make(layer)
	TplButtonJuice.install(self)
	var btn := Button.new()
	btn.text = "확인"
	dim.add_child(btn)
	for f in 10:
		await process_frame
	combo.bump(5, "조각 +3", 3.0, 5)
	dim.open()
	tilt.pose(0.8, 1.0)
	await create_timer(1.2).timeout   # 헤드리스는 프레임이 빨라 시간으로 기다린다
	check(dlg.is_showing() and not dlg.is_typing(), "대사: 다 나온다")
	check(TplComboMeter.pitch(14) > 1.99 and TplComboMeter.pitch(2) == 1.0, "연쇄: 반음씩 한 옥타브")
	var folded: Array = []
	q.folded_changed.connect(func(f: bool) -> void: folded.append(f))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.double_click = true
	q._on_input(ev)
	check(q.folded and folded == [true], "추적 줄: 두 번 누르면 접힌다")
	dim.close()
	check(not dim.visible, "흐림 판: 닫힌다")
	compass.clear()
	layer.queue_free()
	await process_frame


func _props() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var cam := Camera3D.new()
	w.add_child(cam)
	var ck := TplCameraKick.new()
	cam.add_child(ck)
	var hl := TplHitLight.new()
	w.add_child(hl)
	var jar := TplPropKick.make(w, &"jar", Vector3(1.0, 0, 0), 0.0)
	var crate := TplPropKick.make(w, &"crate", Vector3(30.0, 0, 0), 0.0)
	var pk := TplPropKick.new()
	pk.blocked = func(p: Vector3) -> bool: return p.x > 2.5   # 오른쪽 벽
	w.add_child(pk)
	pk.setup(false)
	for f in 3:
		await process_frame
	pk.kick(Vector3.ZERO, 2.0, 0.05)
	ck.shake(0.5)
	ck.pinch(5.0)
	hl.flash(Vector3.ZERO, true)
	var max_x: float = 0.0
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2500:
		await process_frame
		max_x = maxf(max_x, jar.global_position.x)
	check(jar.global_position.x > 1.2, "물건 튀기: 가까운 항아리는 바깥으로 튄다")
	check(max_x <= 2.6, "물건 튀기: 벽을 뚫지 않는다")
	check(absf(jar.global_position.y) < 0.01, "물건 튀기: 땅에 내려앉는다")
	check(crate.global_position == Vector3(30.0, 0, 0), "물건 튀기: 먼 것은 그대로")
	check(absf(cam.fov - 75.0) < 0.5, "카메라: 조임이 돌아온다(Camera3D 기본 75도)")
	w.queue_free()
	await process_frame
