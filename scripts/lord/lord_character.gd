class_name LordCharacter
extends Node3D
## 영주 모델(Mixamo 기사). assets/characters/lord/paladin.fbx가 있으면 lord_view가 기본 도형 대신 이것을 쓴다.
## 동작은 assets/characters/lord/anims/*.fbx(Mixamo, Without Skin)에서 읽는다. 파일 이름의 낱말로 어떤 동작인지 고른다.
## 같은 Mixamo 뼈대라 동작을 그대로 옮겨 붙일 수 있다. 제자리 동작이 되게 엉덩이의 앞뒤·좌우 이동은 지운다.

const CHAR_PATH: String = "res://assets/characters/lord/paladin.fbx"
## 적마다 따로 받은 Mixamo 캐릭터(24단계). assets/characters/enemies/<적 id>.fbx가 있으면 그 적은 이 모델로 선다.
## 동작은 영주의 것(ANIM_DIR)을 같이 쓴다(같은 Mixamo 뼈대).
const ENEMY_DIR: String = "res://assets/characters/enemies/"
const ANIM_DIR: String = "res://assets/characters/lord/anims/"
const HAND_BONE: String = "mixamorig_RightHand"
## 파일 이름에 이 낱말이 있으면 그 동작으로 쓴다(앞의 것부터 본다). 베기는 _key_for에서 따로 고른다.
const KEYWORDS: Array = [
	# 좌클릭 동작용(MoveMotion이 있으면 쓴다, assets/characters/README.md "동작별로 받으면 좋은 것"). 앞에 둬서 idle·run보다 먼저 본다.
	# slash·attack이 든 이름은 _key_for가 먼저 베기로 읽으니, 받은 파일 이름에서 그 낱말을 빼고 이 낱말을 넣는다.
	["block", "block"], ["parry", "block"], ["stab", "stab"], ["thrust", "stab"], ["spin", "spin"],
	# 걸어 다니는 점프(30단계): hop. jump는 도약 내려찍기 낱말이라 hop을 먼저 본다.
	["hop", "hop"], ["leap", "leap"], ["jump", "leap"], ["draw", "draw"], ["throw", "throw"], ["slam", "slam"], ["dodge", "dodge"],
	["idle", "idle"], ["walk", "walk"], ["run", "run"], ["roll", "roll"], ["impact", "hit"], ["hit", "hit"],
	["death", "death"], ["dying", "death"], ["pull", "pull"],
]
const LOOPING: Array[String] = ["idle", "walk", "run", "pull"]

## 2026-12-03: Mixamo 파일이 없으면(클라우드·웹판·다른 PC) Quaternius CC0 모델(assets/characters_cc0/folk/)로 선다.
## 뼈 이름을 Mixamo 이름으로 바꿔 두어(FOLK_BONES) 뼈에 붙이는 코드(CosmeticRig·EnemyArt·LegFold·PullRig)가 그대로 돈다.
## 동작은 Universal Animation Library(anims.glb)에서 FOLK_ANIMS로 고른다(가져올 때 _Loop 꼬리는 빠진다).
const FOLK_DIR: String = "res://assets/characters_cc0/folk/"
const FOLK_ANIMS: Dictionary = {
	"idle": "Sword_Idle", "walk": "Walk", "run": "Sprint", "roll": "Roll", "hit": "Hit_Chest",
	"death": "Death01", "slash1": "Sword_Attack",
}
const FOLK_BONES: Dictionary = {
	"pelvis": "mixamorig_Hips", "spine_01": "mixamorig_Spine", "spine_02": "mixamorig_Spine1", "spine_03": "mixamorig_Spine2",
	"neck_01": "mixamorig_Neck", "Head": "mixamorig_Head",
	"clavicle_l": "mixamorig_LeftShoulder", "upperarm_l": "mixamorig_LeftArm", "lowerarm_l": "mixamorig_LeftForeArm", "hand_l": "mixamorig_LeftHand",
	"clavicle_r": "mixamorig_RightShoulder", "upperarm_r": "mixamorig_RightArm", "lowerarm_r": "mixamorig_RightForeArm", "hand_r": "mixamorig_RightHand",
	"thigh_l": "mixamorig_LeftUpLeg", "calf_l": "mixamorig_LeftLeg", "foot_l": "mixamorig_LeftFoot", "ball_l": "mixamorig_LeftToeBase",
	"thigh_r": "mixamorig_RightUpLeg", "calf_r": "mixamorig_RightLeg", "foot_r": "mixamorig_RightFoot", "ball_r": "mixamorig_RightToeBase",
}
## 어두운 사실풍: Quaternius의 밝은 옷빛을 낮추고(곱), 살빛.
const FOLK_DIM: Color = Color(0.52, 0.46, 0.44)
const FOLK_SKIN: Color = Color(0.3, 0.235, 0.2)
## Quaternius 뼈대의 root 뼈 쉬는 자세(-90° X). 이것을 단위로 펴서 엉덩이가 Mixamo처럼 뼈대 공간에서 움직이게 한다.
const FOLK_ROOT: String = "root"

## 칼을 쥔 자리. T자세에서 손바닥 가운데, 칼날은 몸 앞쪽(엄지 쪽)으로 뻗게 스스로 맞춘다.
## 동작을 넣고 칼이 손에서 어긋나 보이면 이 두 값으로 더 맞춘다(쥔 자리 기준, 미터와 도).
@export var grip_offset: Vector3 = Vector3.ZERO
@export var grip_rotation_deg: Vector3 = Vector3.ZERO
@export var blend: float = 0.12

## 읽을 캐릭터 파일. 트리에 넣기 전에 바꾼다(적 모델은 enemy_path).
var char_path: String = CHAR_PATH
## Mixamo 파일이 없을 때 쓸 Quaternius 모델 이름(Male_Ranger, Female_Ranger, Male_Peasant, Female_Peasant). 트리에 넣기 전에 바꾼다.
var folk_model: String = "Male_Ranger"
## 지금 Quaternius 모델로 섰는지(_ready에서 정한다).
var folk: bool = false
## Quaternius 동작(모델마다 같은 뼈대라 한 번만 짓는다): lib, anims, roll.
static var _folk_cache: Dictionary = {}
static var _folk_contact: Dictionary = {}
var _contacts: Dictionary = {}
var anims: Dictionary = {}
## 동작 파일은 한 번만 읽어 모든 캐릭터(영주, 거인 적)가 같이 쓴다.
static var _lib_cache: AnimationLibrary = null
static var _anims_cache: Dictionary = {}
static var _roll_cache: Vector2 = Vector2(-1.0, -1.0)
## 베기 동작마다 칼이 실제로 지나가는 때(초). 손이 가장 빨리 움직이는 때로 찾는다.
static var _contact_cache: Dictionary = {}
## 마지막으로 튼 한 번짜리 동작을 몇 초째부터 틀었는지.
var last_from: float = 0.0
## 구르기 동작에서 실제로 몸이 굴러가는 구간(초). 엉덩이 높이로 찾는다. 못 찾으면 (-1, -1).
var roll_window: Vector2 = Vector2(-1.0, -1.0)
## 점프(hop) 동작에서 발이 땅을 떠나 있는 구간(초). 엉덩이가 선 높이보다 솟은 때로 찾는다. 못 찾으면 (-1, -1).
var hop_window: Vector2 = Vector2(-1.0, -1.0)
static var _hop_cache: Vector2 = Vector2(-1.0, -1.0)
## hop 동작이 없을 때 다리를 코드로 굽힌다(30단계).
var _legs: LegFold = null
var _leg_len: float = -1.0
var _body: Node3D
var _skel: Skeleton3D
## 오브젝트 헤드(ObjectHead): 영주는 &"lord"(검). 비면 원래 머리.
var object_head: StringName = &""
var _player: AnimationPlayer
var _hand := BoneAttachment3D.new()
var _grip := Node3D.new()
var _sword: SwordModel = null
var _speed: float = 1.0
var _frozen: bool = false
var _state: String = ""
var _slash_i: int = 0
## 손의 칼을 보이는지(칼 던지기 동안 숨긴다).
var _sword_visible: bool = true


## 사람 모델을 세울 수 있나(Mixamo 기사 또는 Quaternius CC0).
static func available() -> bool:
	return mixamo() or folk_ok()


## Mixamo 기사 파일이 있나(PC). 있으면 화면은 예전 그대로다.
static func mixamo() -> bool:
	return ResourceLoader.exists(CHAR_PATH)


static func folk_ok() -> bool:
	return ResourceLoader.exists(FOLK_DIR + "Male_Ranger.gltf") and ResourceLoader.exists(FOLK_DIR + "anims.glb")


## Mixamo가 없어 Quaternius로 서는 경우.
static func folk_only() -> bool:
	return not mixamo() and folk_ok()


## 그 적 id의 모델 파일. 없으면 "".
static func enemy_path(id: StringName) -> String:
	var p: String = ENEMY_DIR + str(id) + ".fbx"
	return p if ResourceLoader.exists(p) else ""


func _ready() -> void:
	folk = not ResourceLoader.exists(char_path) and folk_ok()
	var path: String = FOLK_DIR + folk_model + ".gltf" if folk else char_path
	if folk and not ResourceLoader.exists(path):
		path = FOLK_DIR + "Male_Ranger.gltf"
	_body = (load(path) as PackedScene).instantiate()
	_body.rotation.y = PI   # Mixamo 캐릭터는 +Z를 본다. 이 게임의 모델 앞은 -Z다(Quaternius도 같다)
	_skel = _body.find_child("Skeleton3D", true, false) as Skeleton3D
	if folk:
		_folk_rig()
	add_child(_body)
	if object_head == &"lord":
		if not ObjectHead.lord_info.is_empty():
			ObjectHead.attach_info(_skel, ObjectHead.lord_info)   # 쓴 머리(Heads). 안 썼으면 사람 머리 그대로(2026-11-23 사용자: 처음엔 머리 없게)
	elif object_head != &"":
		ObjectHead.attach(_skel, object_head)
	_player = _body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _player == null:
		# 동작 없이 받은 모델: 동작을 붙일 자리를 만든다(동작 길은 모델 뿌리 기준)
		_player = AnimationPlayer.new()
		_player.name = "AnimationPlayer"
		_body.add_child(_player)
		_player.root_node = NodePath("..")
	_load_anims()
	_hand.bone_name = HAND_BONE
	_skel.add_child(_hand)
	_grip.transform = _grip_transform()
	_hand.add_child(_grip)
	_legs = LegFold.new()
	_skel.add_child(_legs)
	_contacts = _folk_contact if folk else _contact_cache
	if _contacts.is_empty():
		_find_contacts()
	play("idle")


## 베기 동작마다 손이 가장 빠른 때(= 칼이 맞는 때)를 찾아 둔다. 규칙은 누르는 순간 베므로
## 화면은 그 순간에 맞춰 동작의 중간부터 튼다(play의 from이 음수일 때).
func _find_contacts() -> void:
	var b: int = _skel.find_bone(HAND_BONE)
	for k in anims:
		var name: String = k
		if not (name.begins_with("slash") or name == "big"):
			continue
		_player.play("lord/" + name, 0.0)
		var L: float = anims[k]
		var prev := Vector3.ZERO
		var best: float = -1.0
		var at: float = 0.0
		var t: float = 0.0
		# 앞쪽 3/4 안에서 찾는다(끝의 되돌아오는 동작은 뺀다)
		while t <= L * 0.75:
			_player.seek(t, true)
			var p: Vector3 = _skel.get_bone_global_pose(b).origin
			if t > 0.0:
				var v: float = (p - prev).length()
				if v > best:
					best = v
					at = t
			prev = p
			t += 1.0 / 30.0
		_contacts[name] = at
	_player.stop()


func contact(name: String) -> float:
	return _contacts.get(name, 0.0)


## 아무 손 뼈(mixamorig_LeftHand 등)에 쥔 자리를 만들어 node를 붙인다(24단계: 적의 활·지팡이).
## 쥔 자리의 Y는 몸 앞쪽, X는 위(T자세 기준)다. 활과 지팡이는 X를 따라 세운다.
func grip_node(bone: String, node: Node3D) -> void:
	var b: int = _skel.find_bone(bone)
	if b < 0:
		return
	var inv: Basis = _skel.get_bone_global_rest(b).basis.orthonormalized().inverse()
	var y: Vector3 = (inv * Vector3(0, 0, 1)).normalized()
	var x: Vector3 = (inv * Vector3(0, 1, 0)).normalized()
	var z: Vector3 = x.cross(y).normalized()
	x = y.cross(z).normalized()
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	_skel.add_child(at)
	var g := Node3D.new()
	g.transform = Transform3D(Basis(x, y, z), Vector3(0, 0.08, 0))
	at.add_child(g)
	g.add_child(node)


## 손 뼈 기준으로 칼을 쥔 자리와 방향. 쥔 자리의 Y가 칼날, X가 날이 선 쪽이다.
func _grip_transform() -> Transform3D:
	var b: int = _skel.find_bone(HAND_BONE)
	var inv: Basis = _skel.get_bone_global_rest(b).basis.orthonormalized().inverse()
	var y: Vector3 = (inv * Vector3(0, 0, 1)).normalized()   # T자세에서 몸 앞쪽
	var x: Vector3 = (inv * Vector3(0, 1, 0)).normalized()   # 위아래
	var z: Vector3 = x.cross(y).normalized()
	x = y.cross(z).normalized()
	var at: Vector3 = Vector3(0, 0.08, 0) + inv * Vector3(0, -0.025, 0)   # 손가락 쪽으로 조금, 손바닥 아래로 조금
	var t := Transform3D(Basis(x, y, z), at)
	return t * Transform3D(Basis.from_euler(grip_rotation_deg * PI / 180.0), grip_offset)


## 동작 파일을 읽어 이 캐릭터의 AnimationPlayer에 붙인다.
func _load_anims() -> void:
	if folk:
		_load_folk_anims()
		return
	if _lib_cache:
		anims = _anims_cache
		roll_window = _roll_cache
		hop_window = _hop_cache
		_player.add_animation_library("lord", _lib_cache)
		return
	var lib := AnimationLibrary.new()
	if DirAccess.dir_exists_absolute(ANIM_DIR):
		var files: Array[String] = []
		for f in ResourceLoader.list_directory(ANIM_DIR):
			if f.to_lower().ends_with(".fbx"):
				files.append(f)
		files.sort()
		for f in files:
			var key: String = _key_for(f.get_basename().to_lower())
			if key == "":
				continue
			var a := _first_animation(load(ANIM_DIR + f) as PackedScene)
			if a == null:
				continue
			a = a.duplicate(true)
			if key == "roll":
				roll_window = _low_window(a)
			if key == "hop":
				hop_window = _high_window(a)
				_flatten_rise(a)   # 솟는 높이는 규칙(LordState.air_height)이 정한다: 동작의 엉덩이 솟음은 지운다
			_in_place(a)
			a.loop_mode = Animation.LOOP_LINEAR if LOOPING.has(key) else Animation.LOOP_NONE
			if key == "slash":
				var n: int = 1
				while lib.has_animation("slash%d" % n):
					n += 1
				key = "slash%d" % n
			if not lib.has_animation(key):
				lib.add_animation(key, a)
				anims[key] = a.length
	_player.add_animation_library("lord", lib)
	_lib_cache = lib
	_anims_cache = anims
	_roll_cache = roll_window
	_hop_cache = hop_window


## Quaternius 몸을 Mixamo 뼈대처럼 만든다: 뼈 이름을 바꾸고(스킨의 이름도), root 뼈를 펴고, 맨살 몸을 붙이고, 옷빛을 낮춘다.
func _folk_rig() -> void:
	if _skel == null:
		return
	_add_folk_skin()
	var root: int = _skel.find_bone(FOLK_ROOT)
	if root >= 0:
		var R: Transform3D = _skel.get_bone_rest(root)
		for i in _skel.get_bone_count():
			if _skel.get_bone_parent(i) == root:
				_skel.set_bone_rest(i, R * _skel.get_bone_rest(i))
		_skel.set_bone_rest(root, Transform3D.IDENTITY)
	for i in _skel.get_bone_count():
		var n: String = _skel.get_bone_name(i)
		if FOLK_BONES.has(n):
			_skel.set_bone_name(i, FOLK_BONES[n])
	_skel.reset_bone_poses()
	for node in _body.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.skin != null:
			var sk := mi.skin.duplicate() as Skin
			for b in sk.get_bind_count():
				var bn: String = String(sk.get_bind_name(b))
				if FOLK_BONES.has(bn):
					sk.set_bind_name(b, FOLK_BONES[bn])
			mi.skin = sk
		if mi.material_override != null:
			continue
		for si in mi.mesh.get_surface_count():
			var src := mi.get_active_material(si) as BaseMaterial3D
			if src == null:
				continue
			var d := src.duplicate() as BaseMaterial3D
			d.albedo_color = src.albedo_color * FOLK_DIM
			d.roughness = maxf(d.roughness, 0.8)
			d.metallic = 0.0
			mi.set_surface_override_material(si, d)


## 옷 모델에는 머리와 맨살이 없다: 동작 팩의 마네킹 몸을 같은 뼈대에 붙이고 살빛을 입힌다(NpcModel._add_skin과 같은 방법).
func _add_folk_skin() -> void:
	var src := (load(FOLK_DIR + "anims.glb") as PackedScene).instantiate()
	var man := src.find_child("Mannequin", true, false) as MeshInstance3D
	if man:
		man.get_parent().remove_child(man)
		man.owner = null
		_skel.add_child(man)
		man.skeleton = NodePath("..")
		man.mesh = _head_only(man.mesh)   # 옷에 팔·손 살이 이미 있다: 머리와 목만 남겨 옷 밖으로 비치지 않게
		var m := StandardMaterial3D.new()
		m.albedo_color = FOLK_SKIN
		m.roughness = 0.85
		man.material_override = m
	src.free()


## 마네킹 몸에서 머리와 목(쉬는 자세에서 FOLK_NECK_Y 위, 어깨 안쪽)만 남긴 메시. 스킨 정보는 그대로 둔다.
static var _head_mesh: ArrayMesh = null
const FOLK_NECK_Y: float = 1.43


static func _head_only(src: Mesh) -> Mesh:
	if _head_mesh != null:
		return _head_mesh
	if src == null:
		return src
	var am := ArrayMesh.new()
	for si in src.get_surface_count():
		var a: Array = src.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		if v.is_empty() or idx.is_empty():
			continue
		var keep := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var ok: bool = true
			for j in 3:
				var p: Vector3 = v[idx[t + j]]
				if p.y < FOLK_NECK_Y or absf(p.x) > 0.17:
					ok = false
					break
			if ok:
				keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if keep.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = keep
		var flags: int = src.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	_head_mesh = am if am.get_surface_count() > 0 else null
	return _head_mesh if _head_mesh != null else src


## Quaternius 동작을 Mixamo 이름의 뼈로 옮겨 "lord" 동작 묶음을 짓는다(한 번만).
func _load_folk_anims() -> void:
	if _folk_cache.is_empty():
		var lib := AnimationLibrary.new()
		var lens: Dictionary = {}
		var roll := Vector2(-1.0, -1.0)
		var src := (load(FOLK_DIR + "anims.glb") as PackedScene).instantiate()
		var ap := src.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var R: Basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))   # root 뼈의 쉬는 자세(_folk_rig이 편 것)
		var sk := src.find_child("Skeleton3D", true, false) as Skeleton3D
		if sk and sk.find_bone(FOLK_ROOT) >= 0:
			R = sk.get_bone_rest(sk.find_bone(FOLK_ROOT)).basis
		for key in FOLK_ANIMS:
			if ap == null or not ap.has_animation(FOLK_ANIMS[key]):
				continue
			var a := ap.get_animation(FOLK_ANIMS[key]).duplicate(true) as Animation
			_folk_retarget(a, R)
			if key == "roll":
				roll = _low_window(a)
			_in_place(a)
			a.loop_mode = Animation.LOOP_LINEAR if LOOPING.has(key) else Animation.LOOP_NONE
			lib.add_animation(key, a)
			lens[key] = a.length
		src.free()
		_folk_cache = {"lib": lib, "anims": lens, "roll": roll}
	anims = _folk_cache.anims
	roll_window = _folk_cache.roll
	hop_window = Vector2(-1.0, -1.0)
	_player.add_animation_library("lord", _folk_cache.lib)


## 길의 뼈 이름을 Mixamo 이름으로 바꾸고, 엉덩이(root 뼈의 자식) 길은 펴 둔 root 자세만큼 돌려 뼈대 공간 값으로 만든다.
static func _folk_retarget(a: Animation, R: Basis) -> void:
	var q: Quaternion = R.get_rotation_quaternion()
	for t in range(a.get_track_count() - 1, -1, -1):
		var path: String = str(a.track_get_path(t))
		var at: int = path.rfind(":")
		if at < 0:
			continue
		var bone: String = path.substr(at + 1)
		if bone == FOLK_ROOT:
			a.remove_track(t)
			continue
		if FOLK_BONES.has(bone):
			a.track_set_path(t, NodePath(path.substr(0, at + 1) + str(FOLK_BONES[bone])))
		if bone != "pelvis":
			continue
		for k in a.track_get_key_count(t):
			match a.track_get_type(t):
				Animation.TYPE_POSITION_3D:
					a.track_set_key_value(t, k, R * (a.track_get_key_value(t, k) as Vector3))
				Animation.TYPE_ROTATION_3D:
					a.track_set_key_value(t, k, (q * (a.track_get_key_value(t, k) as Quaternion)).normalized())


static func _key_for(name: String) -> String:
	if name.contains("slash") or name.contains("attack"):
		return "big" if name.contains("great") else "slash"
	for kw in KEYWORDS:
		if name.contains(kw[0]):
			return kw[1]
	return ""


static func _first_animation(ps: PackedScene) -> Animation:
	if ps == null:
		return null
	var n := ps.instantiate()
	var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var a: Animation = null
	if ap and not ap.get_animation_list().is_empty():
		a = ap.get_animation(ap.get_animation_list()[0])
	n.free()
	return a


## 엉덩이가 선 높이의 75%보다 낮은 구간(앞뒤로 조금 넉넉히). 구르기의 도움닫기와 일어서기를 잘라 낸다.
static func _low_window(a: Animation) -> Vector2:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D or not str(a.track_get_path(t)).ends_with("mixamorig_Hips"):
			continue
		var stand: float = (a.track_get_key_value(t, 0) as Vector3).y
		var first: float = -1.0
		var last: float = -1.0
		for k in a.track_get_key_count(t):
			if (a.track_get_key_value(t, k) as Vector3).y < stand * 0.75:
				var time: float = a.track_get_key_time(t, k)
				if first < 0.0:
					first = time
				last = time
		if first >= 0.0:
			return Vector2(maxf(0.0, first - 0.15), minf(a.length, last + 0.1))
	return Vector2(-1.0, -1.0)


## 엉덩이가 선 높이보다 조금(3%) 솟은 구간 = 발이 땅을 떠난 구간(hop). 못 찾으면 (-1, -1).
static func _high_window(a: Animation) -> Vector2:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D or not str(a.track_get_path(t)).ends_with("mixamorig_Hips"):
			continue
		var stand: float = (a.track_get_key_value(t, 0) as Vector3).y
		var first: float = -1.0
		var last: float = -1.0
		for k in a.track_get_key_count(t):
			if (a.track_get_key_value(t, k) as Vector3).y > stand * 1.03:
				var time: float = a.track_get_key_time(t, k)
				if first < 0.0:
					first = time
				last = time
		if first >= 0.0 and last > first:
			return Vector2(first, last)
	return Vector2(-1.0, -1.0)


## 엉덩이가 선 높이보다 솟는 것을 지운다(웅크려 낮아지는 것은 둔다).
static func _flatten_rise(a: Animation) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D or not str(a.track_get_path(t)).ends_with("mixamorig_Hips"):
			continue
		var stand: float = (a.track_get_key_value(t, 0) as Vector3).y
		for k in a.track_get_key_count(t):
			var v: Vector3 = a.track_get_key_value(t, k)
			if v.y > stand:
				a.track_set_key_value(t, k, Vector3(v.x, stand, v.z))


## 엉덩이가 앞뒤·좌우로 움직이는 것을 지워 제자리 동작으로 만든다(위아래는 둔다).
static func _in_place(a: Animation) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D or not str(a.track_get_path(t)).ends_with("mixamorig_Hips"):
			continue
		var first: Vector3 = a.track_get_key_value(t, 0)
		for k in a.track_get_key_count(t):
			var v: Vector3 = a.track_get_key_value(t, k)
			a.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))


func has(state: String) -> bool:
	return anims.has(state)


## 상태를 바꾼다. 없는 동작이면 비슷한 것으로, 그것도 없으면 팔을 내린 서 있는 자세.
## 실제로 튼 동작의 이름을 돌려준다(없으면 ""). from은 한 번 트는 동작을 몇 초째부터 틀지.
## from이 음수면 베기 동작에서 칼이 맞는 때보다 그만큼(초) 앞에서부터 튼다.
func play(state: String, speed: float = 1.0, from: float = 0.0) -> String:
	var name: String = state
	if state == "slash" or state == "big":
		var slashes: Array[String] = []
		for k in anims:
			if str(k).begins_with("slash"):
				slashes.append(k)
		slashes.sort()
		if state == "big" and has("big"):
			name = "big"
		elif not slashes.is_empty():
			name = slashes[_slash_i % slashes.size()]
			_slash_i += 1
		else:
			name = "idle"
	elif not has(state):
		name = "run" if state == "roll" and has("run") else "idle"
	if not has(name):
		_stand()
		return ""
	_speed = speed
	if name == _state and _player.is_playing() and LOOPING.has(name):
		_player.speed_scale = 0.0 if _frozen else speed
		return name
	_state = name
	_player.speed_scale = 0.0 if _frozen else speed
	_player.play("lord/" + name, blend)
	if not LOOPING.has(name):
		var start: float = from
		if from < 0.0:
			start = maxf(0.0, contact(name) + from)
		last_from = minf(start, length(name) * 0.9)
		_player.seek(last_from, true)
	return name


func length(state: String) -> float:
	return anims.get(state, 0.0)


## 동작 파일이 아직 없을 때: T자세 대신 팔을 내린 자세로 세운다.
func _stand() -> void:
	if _state == "_stand":
		return
	_state = "_stand"
	_player.stop()
	_skel.reset_bone_poses()
	# 어깨 아래에서 몸 앞쪽 축(Z)으로 팔을 돌려 내린다. 뼈대 공간에서 돌린 뒤 뼈의 자리로 옮긴다
	for side in [["mixamorig_LeftArm", -1.0], ["mixamorig_RightArm", 1.0]]:
		var b: int = _skel.find_bone(side[0])
		if b < 0:
			continue
		var pg: Basis = _skel.get_bone_global_rest(_skel.get_bone_parent(b)).basis.orthonormalized()
		var turn := Basis(Vector3(0, 0, 1), side[1] * deg_to_rad(72.0))
		var rest: Basis = _skel.get_bone_rest(b).basis.orthonormalized()
		_skel.set_bone_pose_rotation(b, (pg.inverse() * turn * pg * rest).get_rotation_quaternion())


## 칼날의 손잡이 쪽 끝과 끝(세계 좌표). 칼을 들고 있지 않으면 빈 배열.
func blade_points() -> Array[Vector3]:
	return _sword.blade_points() if _sword else ([] as Array[Vector3])


## 손에 쥔 칼을 바꾼다(SwordModel: 형태·등급·번호로 모양이 정해진다). 손잡이 가운데쯤을 쥔다.
func set_sword(s: Sword, grades: GradeTable) -> void:
	if _sword:
		_sword.queue_free()
		_sword = null
	if s == null:
		return
	_sword = SwordModel.for_sword(s, grades)
	_sword.position = Vector3(0, _sword.grip_length * 0.4, 0)
	_sword.visible = _sword_visible
	_grip.add_child(_sword)


## 지금 쥔 칼 모델(없으면 null). 글리치 연출이 곁에 사본을 단다.
func sword_model() -> SwordModel:
	return _sword


## 손의 칼을 숨기거나 다시 보인다(칼 던지기: 던지는 순간 숨기고, 던진 칼이 돌아오면 보인다). 칼을 바꿔 쥐어도 이어진다.
func set_sword_visible(on: bool) -> void:
	_sword_visible = on
	if _sword:
		_sword.visible = on


## 손에 아무 모델이나 쥐게 한다(적 거인의 칼). 손잡이 가운데쯤을 쥔다.
func hold(model: SwordModel) -> void:
	model.position = Vector3(0, model.grip_length * 0.4, 0)
	_grip.add_child(model)


## 뼈에 붙인다(적의 빛나는 눈 같은 것). 뼈 이름은 mixamorig_Head처럼.
func attach(bone: String, node: Node3D) -> void:
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	_skel.add_child(at)
	at.add_child(node)


## 그 뼈가 있나.
func has_bone(bone: String) -> bool:
	return _skel != null and _skel.find_bone(bone) >= 0


## 뼈의 쉬는 자세(뼈대 좌표, 미터). 뼈가 없으면 단위 변환.
func bone_rest(bone: String) -> Transform3D:
	if _skel == null:
		return Transform3D.IDENTITY
	var b: int = _skel.find_bone(bone)
	return _skel.get_bone_global_rest(b) if b >= 0 else Transform3D.IDENTITY


## 적으로 쓸 때: 갑옷 색에 mul을 곱하고 glow로 은은하게 빛나게 한다. 바꾼 재질들을 돌려준다(맞을 때 번쩍임에 쓴다).
func recolor(mul: Color, glow: Color = Color.BLACK, glow_energy: float = 0.0) -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	for node in _body.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null:
				continue
			var m := src.duplicate() as StandardMaterial3D
			m.albedo_color = src.albedo_color * mul
			# 어두운 밤에도 윤곽이 보이게 가장자리를 밝힌다
			m.rim_enabled = true
			m.rim = 0.7
			m.rim_tint = 0.2
			if glow_energy > 0.0:
				m.emission_enabled = true
				m.emission = glow
				m.emission_energy_multiplier = glow_energy
			mi.set_surface_override_material(i, m)
			out.append(m)
	return out


## 점프(30단계): hop 동작이 없으면 다리를 코드로 굽힌다(LegFold). tuck = 공중에서 접기, bend = 선 채로 무릎 굽힘(0~1),
## gather = 공중에서 두 다리를 몸 밑으로 모으기(0~1).
func set_legs(tuck: float, bend: float, gather: float = 0.0) -> void:
	if _legs:
		_legs.tuck = tuck
		_legs.bend = bend
		_legs.gather = gather


## 39단계 말 위: 앉은 다리(LegFold.ride, 0~1). 동작은 서 있기 그대로 두고 다리만 코드로 굽힌다.
func set_ride(k: float) -> void:
	if _legs:
		_legs.ride = k


## 39단계 말 위: 선 자세에서 엉덩이(골반 아래)가 땅에서 얼마나 높은가(m). 안장 높이에서 이만큼 빼면 앉는 높이다.
func seat_drop() -> float:
	return _leg_length() + 0.02


## 무릎을 bend만큼 굽혔을 때 엉덩이가 내려가는 높이(m, 발이 땅에 붙어 있게 LordView가 몸을 이만큼 내린다).
func bend_drop(bend: float) -> float:
	if bend <= 0.0:
		return 0.0
	return _leg_length() * (1.0 - cos(LegFold.BEND_THIGH * bend))



## 허벅지 + 정강이 길이(m, 이 노드 기준). 쉬는 자세에서 한 번 잰다. 뼈가 없으면 0.85.
func _leg_length() -> float:
	if _leg_len >= 0.0:
		return _leg_len
	_leg_len = 0.85
	var ids: Array[int] = []
	for n in LegFold.LEGS[0]:
		ids.append(_skel.find_bone(n))
	if ids.has(-1) or not is_inside_tree():
		return _leg_len
	var to_me: Transform3D = global_transform.affine_inverse() * _skel.global_transform
	var a: Vector3 = to_me * _skel.get_bone_global_rest(ids[0]).origin
	var b: Vector3 = to_me * _skel.get_bone_global_rest(ids[1]).origin
	var c: Vector3 = to_me * _skel.get_bone_global_rest(ids[2]).origin
	_leg_len = a.distance_to(b) + b.distance_to(c)
	return _leg_len


## 히트스톱 동안 동작을 멈춘다.
func set_frozen(on: bool) -> void:
	if on == _frozen:
		return
	_frozen = on
	_player.speed_scale = 0.0 if on else _speed
