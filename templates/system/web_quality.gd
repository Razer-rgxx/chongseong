class_name TplWebQuality
extends RefCounted
## 웹판(약한 노트북·크롬북)에서만 그래픽을 가볍게 한다. PC판은 아무것도 바뀌지 않는다.
## 장면 _ready 끝에서 apply를 부르면 지금 있는 것과 나중에 생기는 빛·물건까지 잡는다. 렉이 남으면 scale부터 낮춘다.
##
## 쓰는 법:  TplWebQuality.apply(self, $WorldEnvironment.environment, $Sun)

static var scale_3d: float = 0.5         ## 3D 해상도 배율(글자·창은 그대로 또렷)
static var sun_shadow: bool = false      ## 해 그림자(장면을 한 번 더 그려 가장 비싸다)
static var shadow_distance: float = 45.0
static var light_fade: float = 28.0      ## 이보다 먼 작은 빛(m)은 사라진다
static var small_size: float = 5.0       ## 이보다 작은 물건(대각선 m)은
static var small_far: float = 70.0       ## 이만큼 멀면 그리지 않는다
static var force: bool = false           ## PC에서 웹 설정을 재 볼 때만 켠다

static var _hooked: bool = false


static func on() -> bool:
	return force or OS.has_feature("web")


static func apply(root: Node, env: Environment = null, sun: DirectionalLight3D = null) -> void:
	if not on():
		return
	var vp: Viewport = root.get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale_3d
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	if sun:
		sun.shadow_enabled = sun_shadow
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = minf(sun.directional_shadow_max_distance, shadow_distance)
	if env:
		env.glow_enabled = false
		env.ssao_enabled = false
		env.ssr_enabled = false
		env.sdfgi_enabled = false
	_walk(root)
	if not _hooked:
		_hooked = true
		root.get_tree().node_added.connect(_added)


static func _walk(n: Node) -> void:
	_added(n)
	for c in n.get_children():
		_walk(c)


static func _added(n: Node) -> void:
	if n is OmniLight3D or n is SpotLight3D:
		var l := n as Light3D
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = light_fade
		l.distance_fade_length = 8.0
	elif n is DirectionalLight3D:
		(n as Light3D).shadow_enabled = sun_shadow and (n as Light3D).shadow_enabled
	elif n is GeometryInstance3D and not n is MultiMeshInstance3D:
		_cull_small.call_deferred(n)


static func _cull_small(n: Node) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	var g := n as GeometryInstance3D
	var box: AABB = g.get_aabb()
	var size: float = (box.size * g.global_transform.basis.get_scale()).length()
	if size <= 0.0 or size > small_size:
		return
	g.visibility_range_end = small_far if g.visibility_range_end <= 0.0 else minf(g.visibility_range_end, small_far)
