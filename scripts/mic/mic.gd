class_name Mic
extends Node
## 마이크 음량(RMS)만 잰다. 말소리는 보내지 않는다(음성은 디스코드).
## AudioStreamMicrophone을 소리 끈 버스에 틀고 AudioEffectCapture로 샘플을 읽는다(audio/driver/enable_input 필요).
## Tuning.FAKE_MIC_KEYS가 켜져 있으면 진짜 마이크 대신 1/2/3 키(속삭임/보통/큰 소리)를 쓴다.

signal calibrated(baseline: float)   # -1이면 실패

var level: float = 0.0          # 잠깐 붙잡아 두며 내려오는 음량
var baseline: float = 0.0       # 보정 기준값(0이면 보정 안 됨)
var fake: bool = Tuning.FAKE_MIC_KEYS
var available: bool = false     # 진짜 마이크가 돌고 있나

var _capture: AudioEffectCapture = null
var _player: AudioStreamPlayer = null
var _calib: bool = false
var _calib_t: float = 0.0
var _samples: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	baseline = MicLevels.load_baseline()
	if fake and baseline <= 0.0:
		baseline = Tuning.FAKE_BASE
	if not fake:
		_start_real()


func use_real_mic() -> void:
	fake = false
	if not available:
		_start_real()


func _start_real() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var idx: int = AudioServer.get_bus_index(Tuning.MIC_BUS)
	if idx == -1:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, Tuning.MIC_BUS)
		AudioServer.set_bus_mute(idx, true)   # 내 목소리가 스피커로 나오지 않게
		AudioServer.add_bus_effect(idx, AudioEffectCapture.new())
	_capture = AudioServer.get_bus_effect(idx, 0) as AudioEffectCapture
	if _capture == null:
		return
	_player = AudioStreamPlayer.new()
	_player.stream = AudioStreamMicrophone.new()
	_player.bus = Tuning.MIC_BUS
	add_child(_player)
	_player.play()
	available = true


## 가짜 키가 눌린 단계의 음량. 안 눌렸으면 0.
static func fake_level() -> float:
	if Input.is_physical_key_pressed(KEY_3):
		return Tuning.FAKE_BASE * Tuning.FAKE_RATIO_LOUD
	if Input.is_physical_key_pressed(KEY_2):
		return Tuning.FAKE_BASE * Tuning.FAKE_RATIO_NORMAL
	if Input.is_physical_key_pressed(KEY_1):
		return Tuning.FAKE_BASE * Tuning.FAKE_RATIO_WHISPER
	return 0.0


func _process(dt: float) -> void:
	var raw: float = 0.0
	if fake:
		raw = fake_level()
	elif _capture != null:
		var n: int = _capture.get_frames_available()
		if n > 0:
			raw = MicLevels.rms(_capture.get_buffer(n))
	# 올라갈 땐 바로, 내려갈 땐 천천히
	level = maxf(raw, level * exp(-dt / Tuning.MIC_SMOOTH))
	if _calib:
		_calib_t += dt
		_samples.append(level)
		if _calib_t >= Tuning.CALIB_SECONDS:
			_finish_calibration()


func current_level() -> int:
	return MicLevels.classify(level, baseline)


func ratio() -> float:
	return level / baseline if baseline > 0.0 else 0.0


func start_calibration() -> void:
	_calib = true
	_calib_t = 0.0
	_samples = PackedFloat32Array()


func calibrating() -> bool:
	return _calib


func calib_progress() -> float:
	return clampf(_calib_t / Tuning.CALIB_SECONDS, 0.0, 1.0)


func _finish_calibration() -> void:
	_calib = false
	var b: float = MicLevels.calibrate(_samples)
	if b > 0.0:
		baseline = b
		MicLevels.save_baseline(b)
	calibrated.emit(b)
