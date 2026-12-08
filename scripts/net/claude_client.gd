class_name ClaudeClient
extends Node
## 검 만들기에서 Claude API를 HTTPRequest로 한 번 부른다(싸움 중에는 부르지 않는다).
## 키는 user://api_key.txt 에서만 읽는다(코드·git에 넣지 않는다). 없으면 기본 검 + "키 없음".
## 형식이 틀리면 한 번 더 부르고, 그래도 틀리면 기본 검.
## 웹판: 키가 있으면 브라우저에서 바로 부른다. claude.ai 아티팩트 안이면(다른 주소가 막힘) 키가 없거나
## 바로 부르기가 안 될 때 보는 사람의 Claude 계정(sample 기능, 페이지의 window.sbAI)으로 묻는다.

## {"sword": SwordData, "from_ai": bool, "note": 알릴 말}
signal finished(result: Dictionary)

const KEY_PATH: String = "user://api_key.txt"
const MAX_TRIES: int = 2
const TIMEOUT_SEC: float = 60.0
const SAMPLE_WHY: Dictionary = {
	"not_granted": "Claude 사용을 허락하지 않음", "rate_limited": "Claude 사용량 한도",
	"session_expired": "Claude 다시 로그인 필요", "sampling_disabled": "이 계정은 Claude 못 씀",
	"refused": "Claude가 거절함", "invalid_json": "형식 틀림",
}

var busy: bool = false
var _http: HTTPRequest
var _table: WeightTable
var _cells: Dictionary = {}
var _key: String = ""
var _tries: int = 0
var _sampling: bool = false
var _sample_tried: bool = false


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = TIMEOUT_SEC
	add_child(_http)
	_http.request_completed.connect(_on_completed)
	set_process(false)


static func read_key(path: String = KEY_PATH) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path).strip_edges()


## 게임 안 입력 칸에서 붙여 넣은 키를 user://api_key.txt 에만 저장한다. 빈 글이면 지운다.
static func save_key(key: String, path: String = KEY_PATH) -> bool:
	var k: String = key.strip_edges().replace("\n", "").replace(" ", "")
	if k.is_empty():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return true
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(k)
	f.close()
	return true


static func has_key(path: String = KEY_PATH) -> bool:
	return not read_key(path).is_empty()


## 웹 아티팩트 안에서 보는 사람의 Claude로 새길 수 있나(페이지가 sample 기능을 받았나).
static func sample_ready() -> bool:
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("!!(window.sbAI && window.sbAI.ready)", true))


func forge(cells: Dictionary, table: WeightTable) -> void:
	if busy:
		return
	_table = table
	_cells = cells
	_key = read_key()
	_tries = 0
	_sample_tried = false
	if _key.is_empty():
		if sample_ready():
			busy = true
			_ask_sample()
			return
		_finish_fallback("키 없음")
		return
	busy = true
	_send()


func _send() -> void:
	_tries += 1
	var body: String = JSON.stringify(ForgePrompt.body(_cells))
	var err: Error = _http.request(ForgePrompt.URL, ForgePrompt.headers(_key, OS.has_feature("web")), HTTPClient.METHOD_POST, body)
	if err != OK:
		_retry_or_fallback("요청을 못 보냄")


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_retry_or_fallback("연결 실패")
		return
	if code != 200:
		_retry_or_fallback("서버 응답 %d" % code)
		return
	_take(ForgePrompt.extract(body.get_string_from_utf8()))


## 받은 검 JSON을 검으로. 틀리면 한 번 더.
func _take(data: Variant) -> void:
	var r: Dictionary = SwordSpec.from_ai(data, _table, _cells)
	if not r["ok"]:
		_retry_or_fallback("형식 틀림")
		return
	busy = false
	_sampling = false
	_key = ""
	finished.emit({"sword": r["sword"], "from_ai": true, "note": ""})


func _retry_or_fallback(why: String) -> void:
	if _tries < MAX_TRIES:
		if _sampling:
			_ask_sample()
		else:
			_send()
		return
	# 키로 바로 부르기가 안 되면(아티팩트 안은 다른 주소가 막힘) 보는 사람의 Claude로 한 번 더.
	if not _sampling and not _sample_tried and sample_ready():
		_tries = 0
		_ask_sample()
		return
	_finish_fallback(why)


# ---------- 웹 아티팩트: 페이지의 window.sbAI(sample 기능)에 묻고 결과를 기다린다 ----------

func _ask_sample() -> void:
	_sampling = true
	_sample_tried = true
	_tries += 1
	JavaScriptBridge.eval("window.sbAI.ask(%s)" % JSON.stringify(ForgePrompt.sample_prompt(_cells)), true)
	set_process(true)


func _process(_delta: float) -> void:
	var raw: Variant = JavaScriptBridge.eval("JSON.stringify(window.sbAI.result || null)", true)
	var res: Variant = ForgePrompt.parse_json(String(raw)) if raw is String else null
	if typeof(res) != TYPE_DICTIONARY or not bool((res as Dictionary).get("done", false)):
		return
	set_process(false)
	var r: Dictionary = res
	if bool(r.get("ok", false)):
		_take(ForgePrompt.parse_json(String(r.get("text", ""))))
		return
	var code: String = String(r.get("code", ""))
	var why: String = SAMPLE_WHY.get(code, "Claude 응답 실패")
	if code in ["invalid_json", "upstream_error", "empty_completion"]:
		_retry_or_fallback(why)
	else:
		_tries = MAX_TRIES
		_retry_or_fallback(why)


func _finish_fallback(why: String) -> void:
	busy = false
	_sampling = false
	set_process(false)
	_key = ""
	# 받는 쪽이 신호를 이은 뒤에 오도록 한 틀 미룬다.
	finished.emit.call_deferred({"sword": DefaultSword.make(_table), "from_ai": false, "note": why})
