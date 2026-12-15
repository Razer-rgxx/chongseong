class_name Region
extends RefCounted
## 용병 의뢰판의 지역: 싸움 방식마다 한 지역(규칙은 그대로, 그림·이름만 다르다).
## stars 어려움(의뢰서 별), bg 싸움판 배경(assets/arena/<bg>_far·near.png, 없으면 바이옴 홀).

const LIST: Array[Dictionary] = [
	{"mode": "trial", "name": "서리재 지역", "what": "검의 시련", "stars": 4, "bg": ""},
	{"mode": "tower", "name": "검바위 지역", "what": "검의 탑", "stars": 2, "bg": ""},
	{"mode": "endless", "name": "검은벌 지역", "what": "끝없는 무리", "stars": 3, "bg": ""},
	{"mode": "turn", "name": "구지가하 지역", "what": "턴제 결투", "stars": 3, "bg": "gujigaha"},
	{"mode": "defense", "name": "모리내 지역", "what": "성문 지키기", "stars": 4, "bg": "morinae"},
]


static func of(mode: String) -> Dictionary:
	for r: Dictionary in LIST:
		if String(r["mode"]) == mode:
			return r
	return LIST[1]


static func bg_of(mode: String) -> String:
	return String(of(mode)["bg"])


static func poster(mode: String) -> String:
	return "res://assets/quest/poster_%s.png" % mode
