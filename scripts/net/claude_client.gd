class_name ClaudeClient
extends Node
## 검 만들기에서 Claude API를 HTTPRequest로 한 번 부른다(싸움 중에는 부르지 않는다).
## 키는 user://api_key.txt 에서만 읽는다(코드·git에 넣지 않는다). 없으면 기본 검 + "키 없음".
## 형식이 틀리면 한 번 더 부르고, 그래도 틀리면 기본 검.

## {"sword": SwordData, "from_ai": bool, "note": 알릴 말}
signal finished(result: Dictionary)

const KEY_PATH: String = "user://api_key.txt"
const MAX_TRIES: int = 2
const TIMEOUT_SEC: float = 60.0

var busy: bool = false
var _http: HTTPRequest
var _table: WeightTable
var _cells: Dictionary = {}
var _key: String = ""
var _tries: int = 0


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = TIMEOUT_SEC
	add_child(_http)
	_http.request_completed.connect(_on_completed)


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


func forge(cells: Dictionary, table: WeightTable) -> void:
	if busy:
		return
	_table = table
	_cells = cells
	_key = read_key()
	if _key.is_empty():
		_finish_fallback("키 없음")
		return
	busy = true
	_tries = 0
	_send()


func _send() -> void:
	_tries += 1
	var body: String = JSON.stringify(ForgePrompt.body(_cells))
	var err: Error = _http.request(ForgePrompt.URL, ForgePrompt.headers(_key), HTTPClient.METHOD_POST, body)
	if err != OK:
		_retry_or_fallback("요청을 못 보냄")


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_retry_or_fallback("연결 실패")
		return
	if code != 200:
		_retry_or_fallback("서버 응답 %d" % code)
		return
	var data: Variant = ForgePrompt.extract(body.get_string_from_utf8())
	var r: Dictionary = SwordSpec.from_ai(data, _table, _cells)
	if not r["ok"]:
		_retry_or_fallback("형식 틀림")
		return
	busy = false
	_key = ""
	finished.emit({"sword": r["sword"], "from_ai": true, "note": ""})


func _retry_or_fallback(why: String) -> void:
	if _tries < MAX_TRIES:
		_send()
		return
	_finish_fallback(why)


func _finish_fallback(why: String) -> void:
	busy = false
	_key = ""
	# 받는 쪽이 신호를 이은 뒤에 오도록 한 틀 미룬다.
	finished.emit.call_deferred({"sword": DefaultSword.make(_table), "from_ai": false, "note": why})
