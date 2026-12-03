class_name HiltView
extends Node3D
## 땅에 꽂힌 검 하나. 뽑는 동안 흔들리며 조금씩 올라온다. 모델이 들어오면 _build()만 바꾸면 된다.
## 조짐(14단계)은 OmenArt가 입힌다: 처음엔 겉 조짐, 점쟁이를 쓰면(Rules.omens_revealed) main이 show_omen()을 불러 참된 조짐으로.

@export var rise: float = 0.55
@export var jitter: float = 0.035

var hilt: Hilt
var rules: Rules
var _sword := Node3D.new()
var _hole := MeshInstance3D.new()
## 화면 흔들림 전용. 게임 규칙의 랜덤(Rules.rng)과 따로 둔다.
var _rng := RandomNumberGenerator.new()
var _omen_cleared: bool = false
## 멀리서 보이는 희미한 빛기둥(2026-12-03 플레이테스트: 언덕이 텅 빈 평지로 보이고 꽂힌 검이 안 보였다).
## 가까이(BEAM_NEAR m 안)는 사라지고 멀수록 진해진다. 뽑히면 꺼진다. 규칙과 무관한 꾸밈.
const BEAM_NEAR: float = 9.0
const BEAM_FAR: float = 26.0
const BEAM_ALPHA: float = 0.2
var _beam: MeshInstance3D = null
var _beam_mat: StandardMaterial3D = null


func setup(r: Rules, h: Hilt) -> void:
	rules = r
	hilt = h


func _ready() -> void:
	position = Grid.cells_to_world(hilt.pos)
	_build()
	_sword.rotation.z = hilt.tilt
	_sword.rotation.y = hilt.tilt * 3.0
	add_child(_sword)
	# 칼이 박힌 자리의 흙 둔덕(땅 질감을 어둡게)
	var mound := SphereMesh.new()
	mound.radius = 0.32
	mound.height = 0.16
	mound.radial_segments = 12
	mound.rings = 4
	_hole.mesh = mound
	_hole.material_override = _dirt()
	_hole.position.y = -0.02
	_hole.scale = Vector3(1.0, 1.0, 0.85)
	_hole.rotation.y = float(hilt.id) * 1.7
	add_child(_hole)
	if hilt.sword == null and hilt.owner.is_empty():
		OmenArt.apply(self, hilt.seen_omen())
	_build_beam()


func _build_beam() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0.5, 1.0)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 8
	tex.height = 64
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.no_depth_test = false
	_beam_mat.albedo_texture = tex
	_beam_mat.albedo_color = Color(1.0, 0.82, 0.55, 0.0)
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 7.0)
	_beam = MeshInstance3D.new()
	_beam.mesh = q
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position.y = 3.5
	add_child(_beam)


func _update_beam() -> void:
	if _beam == null:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	var on: bool = not hilt.gone and rules.phase == Rules.Phase.DAY and cam != null
	var a: float = 0.0
	if on:
		var d: float = cam.global_position.distance_to(global_position)
		a = smoothstep(BEAM_NEAR, BEAM_FAR, d) * BEAM_ALPHA
	_beam.visible = a > 0.004
	_beam_mat.albedo_color.a = a


## 지금 보일 조짐(Hilt.seen_omen)을 다시 입힌다. 저주받은 손잡이의 검은 칠은 그대로 둔다.
func show_omen() -> void:
	if hilt.gone:
		return
	var cursed: bool = _cursed_paint()
	if cursed:
		EventArt.uncurse_hilt(self)
	OmenArt.apply(self, hilt.seen_omen())
	if cursed:
		EventArt.curse_hilt(self)


func _cursed_paint() -> bool:
	for mi in find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("pre_curse"):
			return true
	return false


func _process(_delta: float) -> void:
	_update_beam()
	if hilt.gone:
		_sword.visible = false
		if not _omen_cleared:
			_omen_cleared = true
			OmenArt.clear(self)
		return
	if rules.pull_hilt == hilt:
		var k: float = clampf(rules.pull_t / rules.pull_duration(), 0.0, 1.0)
		var j: float = jitter * (1.0 + rules.pull_steps * 1.2)
		_sword.position = Vector3(_rng.randf_range(-j, j), k * rise, _rng.randf_range(-j, j))
	else:
		_sword.position = Vector3.ZERO


## 뽑기 전에는 무엇인지 모르니 모두 흔함(녹슨 쇠)의 모습으로, 형태와 생김새만 자리마다 다르게.
## 칼날이 땅에 박히도록 뒤집어 세운다(코등이가 무릎 높이).
func _build() -> void:
	var forms: Array[FormData] = rules.data.forms
	var known: SwordData = hilt.sword.data if hilt.sword else (rules.data.sword_by_id(int(hilt.owner.get("id", 0))) if not hilt.owner.is_empty() else null)
	var m: SwordModel
	if known:
		# 꽂아 둔 검·주인 있는 검: 무엇인지 안다(그 검의 모습과 등급 색)
		m = SwordModel.make(forms[known.form], known.grade, known.id, rules.data.grades.colors[known.grade])
	else:
		m = SwordModel.make(forms[hilt.id % forms.size()], 0, hilt.id * 31 + 7, Color.WHITE)
	m.rotation.x = PI
	m.position.y = 0.55 + m.grip_length * 0.3
	_sword.add_child(m)


static var _dirt_mat: StandardMaterial3D = null


static func _dirt() -> StandardMaterial3D:
	if _dirt_mat:
		return _dirt_mat
	var m := StandardMaterial3D.new()
	var base: String = "res://assets/hill/forest_ground_04/forest_ground_04"
	if ResourceLoader.exists(base + "_diff.jpg"):
		m.albedo_texture = load(base + "_diff.jpg")
		m.albedo_color = Color(0.32, 0.29, 0.26)
		m.normal_enabled = true
		m.normal_texture = load(base + "_nor_gl.jpg")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / 1.5
	else:
		m.albedo_color = Color(0.1, 0.08, 0.06)
	m.roughness = 1.0
	_dirt_mat = m
	return m


static func _box(size: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	return mi


static func _mat(c: Color, metal: float = 0.0, rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m
