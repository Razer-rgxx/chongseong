extends SceneTree
## 빌드 쌓기 화면(docs/hill_build.md) 확인 그림: 갈래 줄 BuildBar(여러 상태), 새김 고르기 창 MarkPick, BuildFx 효과 열 가지와 모음 한 장.
## 돌리기: DISPLAY=:99 godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 30 -s scripts/debug/shots/shot_build.gd -- <폴더>
## 그림: <폴더>/bar.png, pick.png, fx_<이름>.png, fx_sheet.png

var out: String = "/tmp/claude-0/-home-user/ea9f9447-8ad2-5dcf-b2ec-41d2c31bfd4e/scratchpad/build/"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(out)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out + name + ".png")
	print("shot ", out + name + ".png")
	return img


func _bg(ui: Control) -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/loading/hill.jpg") as Texture2D
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ui.add_child(bg)


func _run() -> void:
	await _frames(2)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = load("res://assets/ui/theme.tres") as Theme
	layer.add_child(ui)
	_bg(ui)
	var night := ColorRect.new()   # 언덕 밤처럼 어둡게(가장자리 빛이 보이게)
	night.color = Color(0, 0, 0.02, 0.55)
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(night)

	# ---- 1. 갈래 줄: 왼쪽 열은 상태 넷, 아래 가운데는 검 카드 위에 놓인 모습
	var states: Array[Dictionary] = [
		{},
		{&"edge": 1, &"blood": 2, &"element": 0, &"wind": 3, &"iron": 0, &"hunt": 1},
		{&"edge": 4, &"blood": 2, &"element": 5, &"wind": 1, &"iron": 2, &"hunt": 0},
		{&"edge": 6, &"blood": 6, &"element": 6, &"wind": 6, &"iron": 6, &"hunt": 6},
	]
	var bars: Array[BuildBar] = []
	for i in states.size():
		var b := BuildBar.new()
		b.position = Vector2(24, 40 + i * 74)
		ui.add_child(b)
		b.set_counts(states[i])
		bars.append(b)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.style(Color(0.95, 0.78, 0.35), 2))
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size = Vector2(380, 0)
	r.add_theme_font_size_override("normal_font_size", 15)
	r.add_theme_font_size_override("bold_font_size", 18)
	r.text = "[b]1  들불의 장검[/b]  전설\n칼날 날카로움  원소 잿불\n내구 34 / 40"
	card.add_child(r)
	card.position = Vector2(450, 600)
	ui.add_child(card)
	var live := BuildBar.new()
	live.position = Vector2(450, 600 - 50 - 10)
	ui.add_child(live)
	live.set_counts(states[2])
	await _frames(3)
	live.pose_flash(&"element", 0.8)
	bars[2].pose_flash(&"edge", 0.0)
	await _frames(1)
	await _shot("bar")
	live.pose_flash(&"element", 0.0)
	await _frames(2)
	await _shot("bar_calm")
	for b in bars:
		b.queue_free()
	card.queue_free()
	live.queue_free()

	# ---- 2. 새김 고르기 창
	var pick := MarkPick.new()
	ui.add_child(pick)
	var opts: Array[Dictionary] = [
		{"key": &"wide_edge", "name": "넓은 날", "text": "베기 범위가 15% 넓어진다.", "school": &"edge", "from": 3, "to": 4, "unlock_text": "검기가 두 갈래로 날아간다"},
		{"key": &"ember", "name": "잿불", "text": "맞힌 적에게 불을 붙인다.", "school": &"element", "from": 2, "to": 3, "unlock_text": ""},
		{"key": &"leech", "name": "피 마시기", "text": "벨 때마다 체력을 조금 되찾는다.", "school": &"blood", "from": 1, "to": 2, "unlock_text": "쓰러뜨리면 체력 2"},
	]
	pick.open(opts)
	await _frames(12)
	pick.pose_hover(0, 0.7)
	await _frames(1)
	await _shot("pick")
	var got: Array = []
	pick.picked.connect(func(i: int) -> void: got.append(i))
	pick.pick(2)
	await _frames(20)
	print("picked ", got, " open ", pick.is_open())
	pick.queue_free()
	layer.queue_free()

	# ---- 3. 효과
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.055, 0.065)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.25, 0.25, 0.3)
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color(0.06, 0.065, 0.08)
	env.environment.fog_density = 0.02
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	sun.light_energy = 0.5
	sun.light_color = Color(0.7, 0.75, 0.9)
	w.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.2, 0.17, 0.13)
	gm.roughness = 1.0
	ground.material_override = gm
	w.add_child(ground)
	var dummies: Array[Vector3] = [Vector3(-3.5, 0, -1.5), Vector3(0.5, 0, -3.0), Vector3(3.8, 0, -0.5), Vector3(-0.5, 0, 1.5)]
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.16, 0.15, 0.15)
	for p in dummies:
		var d := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.35
		cm.height = 1.8
		d.mesh = cm
		d.material_override = dm
		d.position = p + Vector3(0, 0.9, 0)
		w.add_child(d)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 4.2, 8.0), Vector3(0, 0.9, -0.8))
	var fx := BuildFx.new()
	w.add_child(fx)
	await _frames(3)

	var sheet := Image.create(1280, 540, false, Image.FORMAT_RGBA8)
	sheet.fill(Color.BLACK)
	var cells: Array[String] = []
	var lord := Vector3(-0.5, 0, 4.0)
	var plan: Array = [["slash_wave", 5], ["blood_burst", 4], ["burn", 7], ["burn_burst", 4], ["chain_bolt", 1],
		["dash_cut", 3], ["shock", 5], ["stun_ring", 8], ["ghost_cut", 6], ["tier_flash", 6]]
	for item in plan:
		var nm: String = item[0]
		_play(fx, nm, lord, dummies)
		if nm == "burn":   # 붙어 타는 동안 호출 쪽이 반복한다
			for k in 3:
				await _frames(2)
				for p in dummies:
					fx.burn(p)
		await _frames(int(item[1]))
		var img := await _shot("fx_" + nm)
		var i: int = cells.size()
		img.resize(320, 180, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(img, Rect2i(0, 0, 320, 180), Vector2i((i % 4) * 320, (i / 4) * 180))
		cells.append(nm)
		await _frames(40)   # 다 사라지게
	print("left children ", fx.get_child_count())
	sheet.save_png(out + "fx_sheet.png")
	quit()


func _play(fx: BuildFx, nm: String, lord: Vector3, dummies: Array[Vector3]) -> void:
	match nm:
		"slash_wave":
			fx.slash_wave(lord, Vector3(0, 0, -1), false)
			fx.slash_wave(lord + Vector3(2.5, 0, 0), Vector3(0.3, 0, -1), true)
		"blood_burst":
			fx.blood_burst(dummies[1])
		"burn":
			for p in dummies:
				fx.burn(p)
		"burn_burst":
			fx.burn_burst(dummies[1])
		"chain_bolt":
			fx.chain_bolt(PackedVector3Array([lord, dummies[0], dummies[1], dummies[2]]))
		"dash_cut":
			fx.dash_cut(Vector3(-5, 0, 2.5), Vector3(4.5, 0, 0.5))
		"shock":
			fx.shock(dummies[3], 4.0)
		"stun_ring":
			fx.stun_ring(dummies[3], 4.0)
		"ghost_cut":
			fx.ghost_cut(dummies[1], Vector3(0, 0, -1))
		"tier_flash":
			fx.tier_flash(&"hunt", dummies[3])
