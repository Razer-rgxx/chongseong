class_name CoreFighter
extends Node3D
## 결투하는 사람 한 명의 몸(화면만). 영주 기사 모델(Mixamo, 있으면)이나 기본 도형 몸에 칼을 쥐여 주고,
## 규칙의 상태(CoreDuel.Fighter)에서 자세를 그린다: 쉬기·모으기(칼이 위로 올라가며 빛남)·휘두르기·받기·휘청임.
## 기사 모델이 없으면 칼을 어깨 축(_pivot)에서 코드로 돌린다. 몸은 앞이 -Z.

const LORD_MODEL: PackedScene = preload("res://scenes/lord/lord_model.tscn")

var tint: Color = Color(0.4, 0.4, 0.45)
var sword: SwordModel
var glow := OmniLight3D.new()
var _pivot := Node3D.new()
var _body: Node3D
var _character: LordCharacter = null
var _flash_mat: StandardMaterial3D
var _lean: float = 0.0
var _heavy_glow: float = 0.0
var _last_state: StringName = &""


## form/grade/seed: 쥐는 칼, body_color: 몸 색, glow_color: 들어 올릴 때 칼 빛, cape: 망토 색.
func setup(form: FormData, grade: int, seed_value: int, sword_col: Color, body_color: Color, glow_color: Color, cape: Color, dark: bool) -> void:
	tint = body_color
	if LordCharacter.available():
		_character = LordCharacter.new()
		add_child(_character)
		_character.rotation.y = PI   # 모델 앞이 +Z라 -Z로 돌린다
		_character.recolor(body_color.lerp(Color.WHITE, 0.35) if not dark else body_color)
		_character.play("idle")
		_body = _character
	else:
		_body = LORD_MODEL.instantiate() as Node3D
		add_child(_body)
		for n in ["Hand", "Crown"]:
			var c := _body.get_node_or_null(n) as Node3D
			if c != null:
				c.visible = false
		var bm := StandardMaterial3D.new()
		bm.albedo_color = body_color
		bm.roughness = 0.7
		(_body.get_node("Body") as MeshInstance3D).set_surface_override_material(0, bm)
		var cm := StandardMaterial3D.new()
		cm.albedo_color = cape
		cm.roughness = 0.9
		(_body.get_node("Cape") as MeshInstance3D).set_surface_override_material(0, cm)
		_flash_mat = bm
		# 투구 대신 어두운 머리(기본 도형)
		var head := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.44
		head.mesh = sm
		head.material_override = bm
		head.position = Vector3(0.0, 1.68, 0.0)
		add_child(head)
	sword = SwordModel.make(form, grade, seed_value, sword_col)
	if _character != null:
		_character.hold(sword)
	else:
		_pivot.position = Vector3(0.28, 1.15, -0.2)
		add_child(_pivot)
		sword.rotation.x = -PI / 2.0   # 칼날 +Y → -Z
		sword.position = Vector3(0.0, 0.0, 0.0)
		_pivot.add_child(sword)
	glow.light_color = glow_color
	glow.light_energy = 0.0
	glow.omni_range = 3.5
	glow.shadow_enabled = false
	glow.position = Vector3(0.0, 1.5, -1.0)
	add_child(glow)
	pose(null, 0.0, 0.0)


## 규칙 상태에서 자세를 그린다. s가 null이면 서 있기. charge: 모인 정도 0~1. t_wind: 휘두르기 진행 0~1.
func pose(s: CoreDuel.Fighter, charge: float, delta: float) -> void:
	var px: float = 0.25    # 칼 끝이 위로 든 정도(라디안, +가 위)
	var py: float = -0.5    # 몸 앞쪽으로 모으는 각
	var lean: float = 0.0
	var gl: float = 0.0
	var state: StringName = &"idle"
	if s != null:
		state = s.st
		if s.guard and state != CoreDuel.STAG:
			px = 1.45
			py = 0.0
			state = &"guard"
		elif s.st == CoreDuel.CHARGE:
			px = lerpf(0.25, 2.45, ease(charge, 0.6))
			py = lerpf(-0.5, -0.1, charge)
			gl = charge
		elif s.st == CoreDuel.WIND:
			var u: float = clampf(s.t / maxf(0.001, s.wind), 0.0, 1.0)
			var top: float = 2.45 if s.heavy else 1.5
			if s.feint:
				px = top
				py = -0.1
				gl = 1.0
			else:
				px = lerpf(top, -0.9, u * u)
				py = lerpf(-0.1, 0.5, u)
				gl = (1.0 - u) if s.heavy else 0.0
				if s.heavy:
					gl = clampf(1.2 - u, 0.0, 1.0)
		elif s.st == CoreDuel.REC:
			px = -0.6
			py = 0.5
			lean = 0.12
		elif s.st == CoreDuel.STAG:
			px = -0.9
			py = 0.9
			lean = -0.4
	_lean = lerpf(_lean, lean, clampf(delta * 14.0, 0.0, 1.0)) if delta > 0.0 else lean
	_heavy_glow = lerpf(_heavy_glow, gl, clampf(delta * 18.0, 0.0, 1.0)) if delta > 0.0 else gl
	if _character == null:
		_pivot.rotation = Vector3(px, py, 0.0) if delta <= 0.0 else _pivot.rotation.lerp(Vector3(px, py, 0.0), clampf(delta * 22.0, 0.0, 1.0))
		_body.rotation.x = _lean
	elif state != _last_state:
		_last_state = state
		match state:
			&"guard":
				_character.play("block")
			CoreDuel.WIND:
				_character.play("big" if (s != null and s.heavy) else "slash", 1.4)
			CoreDuel.STAG:
				_character.play("hit")
			_:
				if state == CoreDuel.IDLE:
					_character.play("idle")
	glow.light_energy = _heavy_glow * 2.2
	# 칼이 빛난다: 칼 둘레의 등급 빛 외에 들어 올릴 때 점광원이 칼 쪽을 비춘다
	if s != null and _flash_mat != null:
		_flash_mat.emission_enabled = s.flash > 0.0
		_flash_mat.emission = Color(1.0, 0.45, 0.35)
		_flash_mat.emission_energy_multiplier = s.flash * 1.5


func chest() -> Vector3:
	return global_position + Vector3(0, 1.3, 0)


func blade_tip() -> Vector3:
	return sword.global_transform * Vector3(0, sword.blade_length, 0)
