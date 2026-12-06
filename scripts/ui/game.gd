extends Node2D
## 한 판을 돌리는 장면. 입력을 모아 고정 틱(60Hz)마다 Run.step에 넘기고, 단계마다 화면을 바꾼다.

const END_WAIT := 0.9

var data: GameData
var run: Run
var duel_view: DuelView
var pick: PickView
var forge: ForgeView
var over: OverView
var ui: CanvasLayer
var acc: float = 0.0
var wait: float = 0.0
var manual: bool = false       ## 찍기 스크립트가 직접 틱을 줄 때
var down: bool = false
var charge_mouse: bool = false
var charge_key: bool = false
var pending_swap: int = -1     ## 손 아이콘을 누르거나 숫자 키로 고른 교대(다음 틱에 한 번)


func _ready() -> void:
	data = GameData.load_all()
	duel_view = DuelView.new()
	add_child(duel_view)
	ui = CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	pick = PickView.new()
	ui.add_child(pick)
	pick.picked.connect(func(i: int) -> void: run.choose(i))
	forge = ForgeView.new()
	ui.add_child(forge)
	forge.leave.connect(func() -> void: run.forge_leave())
	over = OverView.new()
	ui.add_child(over)
	over.again.connect(func() -> void: start_run())
	over.to_title.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/title.tscn"))
	start_run()


func start_run(seed: int = -1) -> void:
	if seed < 0:
		seed = int(Time.get_unix_time_from_system() * 1000.0) % 2147483647
	run = Run.new(data, seed)
	run.changed.connect(_on_changed)
	_show()


func _on_changed() -> void:
	if run.phase != Run.Phase.DUEL and duel_view.visible:
		wait = END_WAIT   # 마지막 한 방을 보고 넘어간다
	else:
		_show()


func _show() -> void:
	var p := run.phase
	_set_duel_visible(p == Run.Phase.DUEL)
	pick.visible = p == Run.Phase.PICK
	forge.visible = p == Run.Phase.FORGE
	over.visible = p == Run.Phase.OVER
	match p:
		Run.Phase.DUEL:
			duel_view.bind(run.duel, run.fight_index, data.fights.size(), data)
			acc = 0.0
		Run.Phase.PICK:
			pick.show_choices(run)
		Run.Phase.FORGE:
			forge.open(run)
		Run.Phase.OVER:
			over.show_run(run)


func _set_duel_visible(v: bool) -> void:
	duel_view.visible = v
	for c in duel_view.get_children():
		if c is CanvasLayer:
			c.visible = v
	duel_view.set_process(v)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and run.phase == Run.Phase.DUEL and run.duel.phase == Duel.Phase.MY_TURN:
				var slot := duel_view.slot_at(get_global_mouse_position())
				if slot >= 0:
					pending_swap = slot
					return
			down = event.pressed
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			charge_mouse = event.pressed
	elif event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		charge_key = event.pressed
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_5:
		pending_swap = event.keycode - KEY_1


func current_input() -> DragInput:
	var sw := pending_swap
	pending_swap = -1
	return DragInput.make(down, get_global_mouse_position(), charge_mouse or charge_key, sw)


## 찍기, 시험용: 입력 하나로 한 틱.
func feed(inp: DragInput) -> void:
	duel_view.pointer = inp.pos
	duel_view.pointer_down = inp.down
	run.step(inp)


func _process(delta: float) -> void:
	if wait > 0.0:
		wait -= delta
		if wait <= 0.0:
			_show()
		return
	if manual or run.phase != Run.Phase.DUEL:
		return
	var inp := current_input()
	duel_view.pointer = inp.pos
	duel_view.pointer_down = inp.down
	if duel_view.hitstop > 0.0:
		pending_swap = inp.swap   # 멈춤 동안 고른 교대는 남겨 둔다
		return
	var dt := 1.0 / data.tuning.tick_rate
	acc = minf(acc + delta, dt * 6.0)
	while acc >= dt and run.phase == Run.Phase.DUEL:
		run.step(inp)
		inp.swap = -1
		acc -= dt
	if inp.swap >= 0:
		pending_swap = inp.swap
