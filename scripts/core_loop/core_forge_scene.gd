extends Node3D
## 대장간 장면(핵심 고리, docs/core_loop.md). 내 칼이 모루 위에 크게 누워 있고 받은 상처가 칼에 보인다.
## 상처를 누른 채 아래로 끌었다 놓으면 망치가 내려친다(끈 거리 = 힘, 알맞은 힘 칸이 옆 막대에 보인다). 망치는 forge_strikes번,
## 다 쓰면 담금질. 알맞게 치면 상처가 사라지고 +1(전리품이 있으면 그 자리에 빛나는 무늬로 새긴다). 규칙은 CoreForge.
## Esc·E는 언덕으로. F2는 수치 조절 창.

const SCALE: float = 3.0
const GAUGE_PX: float = 0.32   ## 화면 높이의 이만큼 끌면 힘 1
const PICK_PX: float = 46.0

var data: CoreData
var meta: Meta
var forge: CoreForge
var _env: Environment
var _cam: Camera3D
var _sfx: Sfx
var _sword: SwordModel
var _marks: Node3D
var _hammer: Node3D
var _hammer_light := OmniLight3D.new()
var _fire := OmniLight3D.new()
var _over: Control
var _band: Band
var _fade: ColorRect
var _title: Label
var _drag: int = -1
var _y0: float = 0.0
var _y: float = 0.0
var _hover: int = -1
var _busy: bool = false
var _leaving: bool = false
var _left_ready: bool = false
var _shake: float = 0.0
var _t: float = 0.0
var _glow: float = 0.0
var _rng := RandomNumberGenerator.new()
var _game: GameData


func _ready() -> void:
	GameSettings.ensure()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rng.randomize()
	_game = GameData.load_default()
	data = CoreData.load_default(true)
	meta = Meta.load_or_new()
	forge = CoreForge.new(meta.core_sword, data.tuning)
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.025, 0.02, 0.018)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.5, 0.36, 0.28)
	_env.ambient_light_energy = 0.8
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	_env.glow_hdr_threshold = 1.0
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.12, 0.07, 0.05)
	_env.fog_density = 0.02
	we.environment = _env
	add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_sfx = Sfx.new()
	add_child(_sfx)
	_build_room()
	_build_sword()
	_build_hammer()
	_build_ui()
	_rebuild_marks()
	CoreTuneWindow.attach(_ui_layer, data, "forge")
	_intro()


# ---------------------------------------------------------------- 방과 모루

func _build_room() -> void:
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.09, 0.075, 0.065)
	fm.roughness = 0.95
	floor_mesh.material_override = fm
	add_child(floor_mesh)
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(30, 8, 0.4)
	wall.mesh = bm
	wall.position = Vector3(0, 4.0, -3.2)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.1, 0.085, 0.075)
	wm.roughness = 1.0
	wall.material_override = wm
	add_child(wall)
	# 긴 쇠판과 모루
	var slab := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(5.2, 0.32, 1.0)
	slab.mesh = sm
	slab.position = Vector3(0, 0.78, 0)
	var im := StandardMaterial3D.new()
	im.albedo_color = Color(0.3, 0.27, 0.25)
	im.metallic = 0.25
	im.roughness = 0.6
	slab.material_override = im
	add_child(slab)
	for lx in [-2.0, 2.0]:
		var leg := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(0.7, 0.62, 0.8)
		leg.mesh = lb
		leg.position = Vector3(lx, 0.31, 0)
		leg.material_override = im
		add_child(leg)
	if VillageModels.available("anvil"):
		VillageModels.put(self, "anvil", Vector3(3.9, 0, 0.4), -0.5, 1.0)
	if VillageModels.available("forge_furnace"):
		VillageModels.put(self, "forge_furnace", Vector3(-4.4, 0, -1.6), 0.5, 1.8)
	_fire.light_color = Color(1.0, 0.45, 0.16)
	_fire.light_energy = 4.0
	_fire.omni_range = 11.0
	_fire.position = Vector3(-4.0, 1.4, -0.6)
	add_child(_fire)
	var key := OmniLight3D.new()
	key.light_color = Color(1.0, 0.8, 0.6)
	key.light_energy = 3.2
	key.omni_range = 9.0
	key.position = Vector3(0.0, 3.0, 3.2)
	key.omni_range = 12.0
	add_child(key)
	_hammer_light.light_color = Color(1.0, 0.7, 0.35)
	_hammer_light.light_energy = 0.0
	_hammer_light.omni_range = 4.0
	add_child(_hammer_light)


func _build_sword() -> void:
	var form: FormData = _game.forms[1] if _game.forms.size() > 1 else null
	_sword = SwordModel.make(form, 1, 101, Color(0.8, 0.82, 0.9))
	_sword.scale = Vector3.ONE * SCALE
	_sword.rotation.z = -PI / 2.0
	# 칼날 가운데가 x = 0
	_sword.position = Vector3(-(0.05 + _sword.blade_length * 0.5) * SCALE, 1.0, 0.0)
	add_child(_sword)
	_marks = Node3D.new()
	_sword.add_child(_marks)


func _blade_w() -> float:
	var form: FormData = _game.forms[1] if _game.forms.size() > 1 else null
	return maxf(0.07, form.blade_width if form else 0.08)


## 칼 위치 p(0~1) → 칼 지역 좌표의 y.
func _local_y(p: float) -> float:
	return 0.05 + p * (_sword.blade_length - 0.1)


func _world_at(p: float) -> Vector3:
	return _sword.to_global(Vector3(0, _local_y(p), 0.0))


func _rebuild_marks() -> void:
	for c in _marks.get_children():
		c.queue_free()
	var w: float = _blade_w()
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.02, 0.015, 0.012)
	dark.roughness = 1.0
	var bendm := StandardMaterial3D.new()
	bendm.albedo_color = Color(0.16, 0.12, 0.1)
	bendm.roughness = 0.6
	bendm.metallic = 0.5
	for sc in meta.core_sword.scars:
		var y: float = _local_y(float(sc["p"]))
		match str(sc["k"]):
			"nick":   # 이 빠짐: 날 쪽이 삼각으로 떨어져 나간 홈
				for side in [1.0, -1.0]:
					var m := _box(Vector3(w * 0.5, w * 0.5, w * 3.0), Vector3(side * w * 0.5, y, 0), dark)
					m.rotation.z = side * 0.785
			"bend":   # 휨: 칼 가운데가 눌려 꺾인 어두운 띠 두 줄
				var a := _box(Vector3(w * 1.15, 0.035, w * 0.5), Vector3(0, y + 0.03, 0.0), bendm)
				a.rotation.z = 0.22
				var b := _box(Vector3(w * 1.15, 0.035, w * 0.5), Vector3(0, y - 0.03, 0.0), bendm)
				b.rotation.z = -0.22
			"crack":   # 금: 가는 어두운 갈라진 선
				var pts: Array = [Vector3(-w * 0.45, y + 0.09, 0), Vector3(w * 0.15, y + 0.03, 0), Vector3(-w * 0.2, y - 0.03, 0), Vector3(w * 0.4, y - 0.1, 0)]
				for i in 3:
					var d: Vector3 = pts[i + 1] - pts[i]
					var m := _box(Vector3(w * 0.07, d.length(), w * 3.0), (pts[i] + pts[i + 1]) * 0.5, dark)
					m.rotation.z = atan2(-d.x, d.y)
	for inl in meta.core_sword.inlays:
		var col: Color = Color.html(str(inl["col"]))
		var gm := StandardMaterial3D.new()
		gm.albedo_color = col.darkened(0.15)
		gm.emission_enabled = true
		gm.emission = col
		gm.emission_energy_multiplier = 1.6
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var y: float = _local_y(float(inl["p"]))
		for k in 5:
			var m := _box(Vector3(w * 0.9, 0.012, w * 3.0), Vector3(0, y - 0.07 + k * 0.035, 0), gm)
			m.rotation.z = 0.5 if k % 2 == 0 else -0.5
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 0.8
		l.omni_range = 1.4
		l.position = Vector3(0, y, 0.2)
		_marks.add_child(l)


func _box(size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = at
	mi.material_override = m
	_marks.add_child(mi)
	return mi


func _build_hammer() -> void:
	_hammer = Node3D.new()
	add_child(_hammer)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.3, 0.3, 0.33)
	iron.metallic = 0.85
	iron.roughness = 0.4
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.25, 0.16, 0.09)
	wood.roughness = 0.9
	var head := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(0.7, 0.4, 0.4)
	head.mesh = hb
	head.material_override = iron
	_hammer.add_child(head)
	var handle := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.07
	cm.height = 2.2
	handle.mesh = cm
	handle.material_override = wood
	handle.position = Vector3(0.0, 1.2, 0.0)
	handle.rotation.z = 0.0
	_hammer.add_child(handle)
	_hammer.rotation.z = -0.5
	_hammer.visible = false


# ---------------------------------------------------------------- 화면 글자

var _ui_layer: CanvasLayer


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(root)
	UiKit.vignette(root)
	_over = Control.new()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	root.add_child(_over)
	_title = CoreStage.sword_title(root, meta.core_sword.title())
	_band = Band.make(root, -90.0, 700.0, 54.0, 24)
	_fade = CoreStage.fade_in(root, 0.8)


func _intro() -> void:
	if meta.core_sword.scars.is_empty():
		_band.show_for("칠 상처가 없다. 싸우고 오면 받은 자리에 상처가 생긴다", 4.0)
		_ready_leave()
	else:
		_band.show_for("상처를 누른 채 아래로 끌었다 놓는다", 4.0)


func _ready_leave() -> void:
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree() and not _leaving:
		_left_ready = true
		_band.show_key("E", "언덕으로")


# ---------------------------------------------------------------- 입력

func _power() -> float:
	return clampf((_y - _y0) / (float(get_viewport().get_visible_rect().size.y) * GAUGE_PX), 0.0, 1.0)


func _screen_of(p: float) -> Vector2:
	return _cam.unproject_position(_world_at(p))


func _pick(pos: Vector2) -> int:
	var best: int = -1
	var bd: float = PICK_PX
	for i in meta.core_sword.scars.size():
		var d: float = pos.distance_to(_screen_of(float(meta.core_sword.scars[i]["p"])))
		if d < bd:
			bd = d
			best = i
	return best


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed and not _busy and not forge.done():
			var i: int = _pick(mb.position)
			if i >= 0:
				_drag = i
				_y0 = mb.position.y
				_y = mb.position.y
				_hammer.visible = true
				_hover = i
		elif not mb.pressed and _drag >= 0:
			_release()
	var mm := event as InputEventMouseMotion
	if mm != null:
		if _drag >= 0:
			_y = mm.position.y
		else:
			_hover = _pick(mm.position)
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo:
		if k.physical_keycode == KEY_ESCAPE or (k.physical_keycode == KEY_E and (_left_ready or meta.core_sword.scars.is_empty() or forge.done())):
			_leave()


func _leave() -> void:
	if _leaving or _busy:
		return
	_leaving = true
	meta.save()
	CoreStage.go(self, _fade, GameMode.HILL)


func _release() -> void:
	var i: int = _drag
	_drag = -1
	var pw: float = _power()
	if i < 0 or i >= meta.core_sword.scars.size() or pw < data.tuning.forge_min_power:
		_hammer.visible = false
		return
	var p: float = float(meta.core_sword.scars[i]["p"])
	var target: Vector3 = _world_at(p)
	var res: Dictionary = forge.strike(i, pw)
	_busy = true
	var rest: Vector3 = target + Vector3(0.0, 0.25 + pw * 1.4, 0.0)
	_hammer.global_position = rest
	var tw := create_tween()
	tw.tween_property(_hammer, "global_position", target + Vector3(0, 0.22, 0.05), 0.07).set_ease(Tween.EASE_IN)
	tw.tween_callback(_on_impact.bind(res, target, pw))
	tw.tween_interval(0.25)
	tw.tween_property(_hammer, "global_position", target + Vector3(0.6, 1.8, 0.2), 0.3)
	tw.tween_callback(_after_strike.bind(res))


func _on_impact(res: Dictionary, at: Vector3, pw: float) -> void:
	_sfx.play(&"anvil", at, -8.0 + 8.0 * pw, 1.2 - 0.3 * pw)
	_sfx.play(&"hit", at, -4.0 + 6.0 * pw, 1.3)
	_shake = 0.15 + pw * 0.7
	_hammer_light.global_position = at + Vector3(0, 0.4, 0.4)
	_hammer_light.light_energy = 3.0 + pw * 6.0
	_glow = 1.0
	_sparks(at, pw)
	_rebuild_marks()
	_title.text = meta.core_sword.title()
	meta.save()
	var kind: String = str(res.get("kind", "none"))
	match kind:
		"fixed":
			_band.show_for("폈다 · +%d" % meta.core_sword.lv, 1.6)
		"inlaid":
			var inl: Dictionary = res["inlay"]
			_band.show_for("%s을 새겼다 · +%d" % [inl["n"], meta.core_sword.lv] if _has_batchim(str(inl["n"])) else "%s를 새겼다 · +%d" % [inl["n"], meta.core_sword.lv], 2.0)
			_title.modulate = Color.html(str(inl["col"])).lerp(Color.WHITE, 0.3)
			create_tween().tween_property(_title, "modulate", Color.WHITE, 1.2)
		"worse":
			_band.show_for("너무 셌다 · 날이 휘었다", 1.6)
		"spread":
			_band.show_for("너무 셌다 · 금이 번졌다", 1.6)
		"weak":
			_band.show_for("약하다", 1.2)


static func _has_batchim(s: String) -> bool:
	if s == "":
		return false
	var c: int = s.unicode_at(s.length() - 1)
	return c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0


func _after_strike(_res: Dictionary) -> void:
	_busy = false
	_hammer.visible = false
	if forge.done():
		_quench()
	elif meta.core_sword.scars.is_empty():
		_band.show_for("상처가 없다", 1.5)
		_ready_leave()


func _quench() -> void:
	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return
	_sfx.play(&"swish_big", Vector3(0, 1.2, 0), 0.0, 0.5)
	var steam := CPUParticles3D.new()
	steam.amount = 40
	steam.lifetime = 1.8
	steam.one_shot = true
	steam.explosiveness = 0.6
	steam.position = Vector3(0, 1.1, 0.2)
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = Vector3(1.6, 0.05, 0.1)
	steam.direction = Vector3(0, 1, 0.2)
	steam.spread = 25.0
	steam.gravity = Vector3(0, 0.6, 0)
	steam.initial_velocity_min = 0.3
	steam.initial_velocity_max = 0.9
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.7, 0.68, 0.66, 0.16)
	m.albedo_texture = CoreForgeSoft.dot()
	q.material = m
	steam.mesh = q
	add_child(steam)
	steam.emitting = true
	get_tree().create_timer(3.0).timeout.connect(steam.queue_free)
	_band.show_for("담금질", 1.6)
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree() and not _leaving:
		_left_ready = true
		_band.show_key("E", "언덕으로")


func _sparks(at: Vector3, pw: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = int(12 + pw * 60)
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 1.0
	p.position = at + Vector3(0, 0.1, 0.1)
	p.direction = Vector3(0, 1, 0.4)
	p.spread = 70.0
	p.gravity = Vector3(0, -9, 0)
	p.initial_velocity_min = 2.0 + pw * 2.0
	p.initial_velocity_max = 4.0 + pw * 6.0
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.04)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.6, 0.8, 0.3)
	q.material = m
	p.mesh = q
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


# ---------------------------------------------------------------- 매 화면

func _process(delta: float) -> void:
	_t += delta
	_fire.light_energy = 3.0 + 0.7 * sin(_t * 8.0) * sin(_t * 2.7)
	_hammer_light.light_energy = maxf(0.0, _hammer_light.light_energy - delta * 20.0)
	_glow = maxf(0.0, _glow - delta * 2.0)
	_shake *= exp(-delta * 8.0)
	if _drag >= 0 and not _busy:
		var p: float = float(meta.core_sword.scars[_drag]["p"]) if _drag < meta.core_sword.scars.size() else 0.5
		var target: Vector3 = _world_at(p)
		_hammer.global_position = target + Vector3(0.0, 0.3 + _power() * 1.4, 0.05)
	var shake := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * _shake * 0.06
	_cam.position = Vector3(0.0, 1.9, 3.9) + shake
	_cam.look_at(Vector3(0.0, 1.05, 0.0), Vector3.UP)
	_band_hint()
	_over.queue_redraw()


func _band_hint() -> void:
	if _busy or _leaving or _left_ready:
		return
	var i: int = _drag if _drag >= 0 else _hover
	if i >= 0 and i < meta.core_sword.scars.size():
		var kind := StringName(meta.core_sword.scars[i]["k"])
		var hint: String = {&"bend": "세게", &"nick": "알맞게", &"crack": "살살"}.get(kind, "")
		_band.show_key("", "%s · %s" % [CoreTuning.scar_name(kind), hint])
	elif _band != null and forge.left > 0 and not meta.core_sword.scars.is_empty():
		pass


func _draw_over() -> void:
	var vp: Vector2 = _over.size
	# 남은 망치: 오른쪽 위 마름모
	for i in data.tuning.forge_strikes:
		var c := Vector2(vp.x - 40.0 - i * 24.0, 40.0)
		var on: bool = i < forge.left
		var pts := PackedVector2Array([c + Vector2(0, -8), c + Vector2(7, 0), c + Vector2(0, 8), c + Vector2(-7, 0)])
		_over.draw_colored_polygon(pts, Color(0.85, 0.68, 0.38, 0.95) if on else Color(0.1, 0.08, 0.06, 0.8))
		_over.draw_polyline(pts + PackedVector2Array([pts[0]]), UiKit.LINE, 1.2)
	if forge.done():
		return
	for i in meta.core_sword.scars.size():
		var sc: Dictionary = meta.core_sword.scars[i]
		var c := _screen_of(float(sc["p"]))
		var sel: bool = i == _drag
		var hov: bool = i == _hover and _drag < 0
		var pulse: float = 0.5 + 0.5 * sin(_t * 3.0 + i)
		var col := Color(UiKit.TITLE, 0.45 + 0.4 * pulse + (0.3 if (sel or hov) else 0.0))
		_over.draw_arc(c, 22.0 + (4.0 if sel else 0.0), 0.0, TAU, 32, col, 1.6)
		_over.draw_circle(c, 2.5, col)
	# 끄는 동안: 힘 막대(알맞은 칸)
	if _drag >= 0 and _drag < meta.core_sword.scars.size():
		var sc: Dictionary = meta.core_sword.scars[_drag]
		var r: Vector2 = data.tuning.scar_range(StringName(sc["k"]))
		var c := _screen_of(float(sc["p"]))
		var bx: float = minf(vp.x - 40.0, c.x + 70.0)
		var top: float = c.y - 120.0
		var hh: float = 220.0
		_over.draw_rect(Rect2(bx, top, 12.0, hh), Color(0.05, 0.04, 0.03, 0.85))
		_over.draw_rect(Rect2(bx, top + hh * (1.0 - r.y), 12.0, hh * (r.y - r.x)), Color(0.78, 0.64, 0.36, 0.55))
		_over.draw_rect(Rect2(bx - 4.0, top + hh * (1.0 - _power()) - 1.5, 20.0, 3.0), Color(1.0, 0.55, 0.2))
		_over.draw_rect(Rect2(bx, top, 12.0, hh), Color(UiKit.LINE, 0.6), false, 1.0)
