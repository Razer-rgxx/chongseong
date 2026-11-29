class_name TplHitStop
extends RefCounted
## 멈춤 프레임과 마무리 슬로모션: 시간을 잠깐 늦췄다가 한 번에 돌아오지 않고 짧게 풀린다(Engine.time_scale).
## 다른 것이 이미 시간을 바꿔 두었으면 건드리지 않는다. 고정 틱 규칙이면 틱 수는 그대로라 결과가 같다.
##
## 쓰는 법:  TplHitStop.hit(get_tree(), 0.05, 0.06)    # 맞힘: 거의 멈춤 0.06초
##          TplHitStop.hit(get_tree(), 0.25, 0.5)     # 보스 마무리: 4배 느리게 0.5초

static var _token: int = 0


## scale: 시간 배수(0.25 = 네 배 느리게), secs: 실제 초, release: 1로 푸는 데 걸리는 실제 초.
static func hit(tree: SceneTree, scale: float, secs: float, release: float = 0.18) -> void:
	if tree == null or (Engine.time_scale < 0.999 and _token == 0):
		return
	_token += 1
	var mine: int = _token
	Engine.time_scale = clampf(scale, 0.02, 1.0)
	tree.create_timer(secs, true, false, true).timeout.connect(func() -> void:
		if mine != _token:
			return
		var steps: int = 6
		for i in steps:
			await tree.create_timer(release / steps, true, false, true).timeout
			if mine != _token:
				return
			Engine.time_scale = lerpf(scale, 1.0, float(i + 1) / steps)
		Engine.time_scale = 1.0
		_token = 0)
