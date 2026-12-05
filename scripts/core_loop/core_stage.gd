class_name CoreStage
extends RefCounted
## 핵심 고리 세 장면(언덕·결투·대장간)이 같이 쓰는 꾸밈 도구: 환경·해·위 이름 줄·화면 암전.
## 글자는 엘든 링식(UiKit·Band)이고 세계(3D)에는 띄우지 않는다.

const ARENA: Vector3 = Vector3(34.0, 0.0, 22.0)   ## 언덕 꼭대기 평평한 자리 가운데(34×22칸 = 68×44m)


static func environment() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.05, 0.05)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.55, 0.5)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.95
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color(0.5, 0.38, 0.32)
	e.fog_density = 0.007
	e.fog_aerial_perspective = 0.75
	e.fog_sky_affect = 0.25
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 0.82
	return e


## 해 질 녘 언덕(시작 화면과 같은 빛).
static func dusk(env: Environment, sun: DirectionalLight3D, night: float = 0.42) -> void:
	if HillBuilder.sky_material:
		HillBuilder.sky_material.set_shader_parameter("night", night)
		HillBuilder.sky_material.set_shader_parameter("tint", Color(1.0, 0.6, 0.42))
		HillBuilder.sky_material.set_shader_parameter("day_energy", 0.62)
	sun.rotation_degrees = Vector3(-14.0, 200.0, 0.0)
	sun.light_color = Color(1.0, 0.68, 0.48)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	env.ambient_light_energy = 0.6
	env.fog_light_color = Color(0.2, 0.13, 0.11)
	env.fog_density = 0.011
	env.fog_aerial_perspective = 0.45
	env.adjustment_saturation = 0.82


## 위 가운데에 칼 이름(예: "서리의 내 검 +2")과 그 밑에 가는 줄. 돌려주는 Label로 이름을 바꾼다.
static func sword_title(root: Control, text: String) -> Label:
	var l := UiKit.label(text, 26, UiKit.TITLE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.soft_shadow(l, 0.7)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	l.offset_top = 18.0
	l.offset_left = -300.0
	l.offset_right = 300.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	var r := UiKit.rule(360, UiKit.LINE, 0.7)
	r.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	r.offset_top = 54.0
	r.offset_left = -180.0
	r.offset_right = 180.0
	root.add_child(r)
	return l


## 화면 전체를 덮는 검정(밝아지며 시작). 장면을 떠날 때 fade_out.
static func fade_in(root: Control, secs: float = 0.8) -> ColorRect:
	var f := ColorRect.new()
	f.color = Color.BLACK
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(f)
	var tw := root.create_tween()
	tw.tween_property(f, "color:a", 0.0, secs)
	return f


static func go(node: Node, fade: ColorRect, path: String) -> void:
	var tw := node.create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.45)
	tw.tween_callback(func() -> void: SceneLoader.go(node.get_tree(), path))


## 모델 전체에 어둡게 덮는 겹침(이긴 검).
static func darken(n: Node, amount: float = 0.6) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.02, 0.025, amount)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay(n, m)


static func _overlay(n: Node, m: Material) -> void:
	var mi := n as MeshInstance3D
	if mi != null:
		mi.material_overlay = m
	for c in n.get_children():
		_overlay(c, m)
