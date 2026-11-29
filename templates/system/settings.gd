class_name TplSettings
extends RefCounted
## 설정 저장: 소리 크기(버스별), 마우스 감도, 키 바꾸기. user://settings.cfg(ConfigFile). 자동 로드 없이 ensure()를 부르면 처음 한 번 읽고 적용한다.
## 키는 행동마다 첫 입력 하나만 바꾼다(예비 키는 그대로). 같은 입력을 쓰던 다른 행동은 기본값으로 돌린다.
##
## 쓰는 법:
##   TplSettings.actions = [["attack", "공격"], ["dash", "구르기"]]   # 설정 창에 보일 행동
##   TplSettings.ensure()                                            # 첫 장면 _ready에서
##   TplSettings.set_volume("Master", 0.6);  TplSettings.mouse()
##   키 바꾸기 창:  다음 입력 ev를 받아 TplSettings.bind("attack", ev),  보이는 글은 TplSettings.label_of("attack")

const PATH: String = "user://settings.cfg"

static var actions: Array = []
static var volumes: Dictionary = {"Master": 0.8}   ## 버스 이름 → 0~1
static var mouse_k: float = 1.0
static var extra: Dictionary = {}                  ## 게임마다 더 저장할 값(이름 → 값)
static var keys: Dictionary = {}
static var _loaded: bool = false
static var _defaults: Dictionary = {}


static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	for a in actions:
		var evs := InputMap.action_get_events(a[0])
		if not evs.is_empty():
			_defaults[a[0]] = evs[0]
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		var v: Variant = cf.get_value("sound", "volumes", volumes)
		if v is Dictionary:
			for k in v:
				volumes[k] = clampf(float(v[k]), 0.0, 1.0)
		mouse_k = clampf(float(cf.get_value("mouse", "sensitivity", mouse_k)), 0.2, 3.0)
		var e: Variant = cf.get_value("game", "extra", {})
		if e is Dictionary:
			extra.merge(e, true)
		var km: Variant = cf.get_value("keys", "map", {})
		if km is Dictionary:
			keys = km
	apply()


static func mouse() -> float:
	ensure()
	return mouse_k


static func set_volume(bus_name: String, v: float) -> void:
	volumes[bus_name] = clampf(v, 0.0, 1.0)
	apply()
	save()


static func apply() -> void:
	for bus_name in volumes:
		var bus: int = AudioServer.get_bus_index(bus_name)
		if bus < 0:
			continue
		var v: float = float(volumes[bus_name])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(bus, v <= 0.001)
	for a in actions:
		var name: String = a[0]
		var want: InputEvent = event_of(keys[name]) if keys.has(name) else _defaults.get(name)
		if want == null or not InputMap.has_action(name):
			continue
		var rest := InputMap.action_get_events(name)
		if not rest.is_empty():
			rest.remove_at(0)
		InputMap.action_erase_events(name)
		InputMap.action_add_event(name, want)
		for e in rest:
			if to_dict(e) != to_dict(want):
				InputMap.action_add_event(name, e)


static func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("sound", "volumes", volumes)
	cf.set_value("mouse", "sensitivity", mouse_k)
	cf.set_value("game", "extra", extra)
	cf.set_value("keys", "map", keys)
	cf.save(PATH)


static func reset() -> void:
	for k in volumes:
		volumes[k] = 0.8
	mouse_k = 1.0
	keys = {}
	apply()
	save()


static func bind(action: String, ev: InputEvent) -> void:
	var d := to_dict(ev)
	if d.is_empty():
		return
	for a in actions:
		if a[0] != action and keys.get(a[0], {}) == d:
			keys.erase(a[0])
	keys[action] = d
	apply()
	save()


static func to_dict(ev: InputEvent) -> Dictionary:
	var k := ev as InputEventKey
	if k:
		return {"key": int(k.physical_keycode if k.physical_keycode != 0 else k.keycode)}
	var m := ev as InputEventMouseButton
	if m:
		return {"mouse": int(m.button_index)}
	var j := ev as InputEventJoypadButton
	if j:
		return {"pad": int(j.button_index)}
	return {}


static func event_of(d: Dictionary) -> InputEvent:
	if d.has("key"):
		var k := InputEventKey.new()
		k.physical_keycode = int(d["key"]) as Key
		return k
	if d.has("mouse"):
		var m := InputEventMouseButton.new()
		m.button_index = int(d["mouse"]) as MouseButton
		return m
	if d.has("pad"):
		var j := InputEventJoypadButton.new()
		j.button_index = int(d["pad"]) as JoyButton
		return j
	return null


static func label_of(action: String) -> String:
	var evs := InputMap.action_get_events(action)
	if evs.is_empty():
		return "-"
	var ev: InputEvent = evs[0]
	var k := ev as InputEventKey
	if k:
		return OS.get_keycode_string(k.physical_keycode if k.physical_keycode != 0 else k.keycode)
	var m := ev as InputEventMouseButton
	if m:
		match m.button_index:
			MOUSE_BUTTON_LEFT: return "마우스 왼쪽"
			MOUSE_BUTTON_RIGHT: return "마우스 오른쪽"
			MOUSE_BUTTON_MIDDLE: return "마우스 가운데"
		return "마우스 %d" % m.button_index
	var j := ev as InputEventJoypadButton
	if j:
		return "패드 %d" % j.button_index
	return "?"
