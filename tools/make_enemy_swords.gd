extends SceneTree
## 적 검 JSON 만들기(개발자가 미리 심는 검). AI 형식 그대로 적고, 게임과 같은 검사·무게 맞추기를 거쳐
## SwordData.to_dict 모양으로 data/enemy_swords/ 에 쓴다.
## 실행: godot --headless --path . -s res://tools/make_enemy_swords.gd

const T: WeightTable = preload("res://data/weights.tres")

const SWORDS: Dictionary = {
	"ash_knight": {
		"cells": {"effect": "재가 흩날린다", "shape": "넓은 대검, 뿔 날밑", "lore": "불탄 성의 마지막 기사", "skills": ["재의 일격", "불씨 갑옷", "잿불 회오리"]},
		"ai": {
			"sword": {"name": "잿빛 기사의 대검", "desc": "불탄 성에서 끝까지 서 있던 검.",
				"design": {"blade": 1, "fuller": 3, "guard": 5, "ornament": 2, "grip": 1, "length": 4, "width": 4,
					"curve": 0, "tip": 1, "mat": 2, "hilt_mat": 2, "glow_hue": 20, "aura": 1},
				"fx": {"kind": "burst", "hue": 20}},
			"skills": [
				{"name": "재의 일격", "text": "재를 뿌리며 내려친다.", "effects": [{"word": "enemy_hp", "n": 5}],
					"costs": [{"word": "no_attack", "n": 1, "name": "팔이 무거움"}, {"word": "stun", "n": 1, "name": "숨이 참"}, {"word": "self_hp", "n": 1, "name": "불똥"}]},
				{"name": "불씨 갑옷", "text": "불씨가 몸을 감싼다.", "effects": [{"word": "shield", "n": 2}],
					"costs": [{"word": "no_attack", "n": 2, "name": "갑옷이 무거움"}, {"word": "stun", "n": 1, "name": "열기"}, {"word": "self_hp", "n": 2, "name": "화상"}]},
				{"name": "잿불 회오리", "text": "잿불이 돌며 휩쓴다.", "effects": [{"word": "enemy_hp", "n": 3}, {"word": "enemy_skip", "n": 1}],
					"costs": [{"word": "stun", "n": 2, "name": "어지러움"}, {"word": "no_attack", "n": 2, "name": "검이 달아오름"}, {"word": "self_hp", "n": 2, "name": "그을음"}]},
			],
		},
	},
	"frost_widow": {
		"cells": {"effect": "서리가 내려앉는다", "shape": "가늘고 휜 도, 초승달 날밑, 천 자락", "lore": "얼어붙은 호수의 과부", "skills": ["서리 찌르기", "얼음 숨", "겨울잠"]},
		"ai": {
			"sword": {"name": "서리 과부의 도", "desc": "호수 밑에서 건져 올린 차가운 도.",
				"design": {"blade": 2, "fuller": 1, "guard": 2, "ornament": 4, "grip": 2, "length": 4, "width": 2,
					"curve": 2, "tip": 3, "mat": 4, "hilt_mat": 0, "glow_hue": 195, "aura": 3},
				"fx": {"kind": "rain", "hue": 195}},
			"skills": [
				{"name": "서리 찌르기", "text": "얼음 끝이 파고든다.", "effects": [{"word": "enemy_hp", "n": 4}],
					"costs": [{"word": "no_attack", "n": 1, "name": "손이 곱음"}, {"word": "self_hp", "n": 1, "name": "동상"}, {"word": "stun", "n": 1, "name": "얼어붙음"}]},
				{"name": "얼음 숨", "text": "숨결이 상대를 얼린다.", "effects": [{"word": "enemy_skip", "n": 2}],
					"costs": [{"word": "stun", "n": 2, "name": "숨이 막힘"}, {"word": "no_attack", "n": 2, "name": "검이 얼어붙음"}, {"word": "self_hp", "n": 2, "name": "냉기"}]},
				{"name": "겨울잠", "text": "얼음 속에서 상처를 아문다.", "effects": [{"word": "self_hp", "n": 3}],
					"costs": [{"word": "stun", "n": 2, "name": "깊은 잠"}, {"word": "no_attack", "n": 2, "name": "몸이 굳음"}, {"word": "next_fight_stun", "n": 2, "name": "덜 깸"}]},
			],
		},
	},
	"bone_choir": {
		"cells": {"effect": "뼈가 노래한다", "shape": "뼈 날, 해골 날밑, 떠 있는 조각", "lore": "죽은 성가대의 지휘봉", "skills": ["뼈 가르기", "합창", "마지막 음"]},
		"ai": {
			"sword": {"name": "뼈 성가대의 검", "desc": "휘두를 때마다 낮은 노래가 난다.",
				"design": {"blade": 8, "fuller": 4, "guard": 4, "ornament": 5, "grip": 5, "length": 3, "width": 3,
					"curve": -1, "tip": 2, "mat": 3, "hilt_mat": 3, "glow_hue": 280, "aura": 4},
				"fx": {"kind": "swirl", "hue": 280}},
			"skills": [
				{"name": "뼈 가르기", "text": "마디마다 칼날이 선다.", "effects": [{"word": "enemy_hp", "n": 3}],
					"costs": [{"word": "no_attack", "n": 1, "name": "마디가 풀림"}, {"word": "self_hp", "n": 1, "name": "뼈가 시림"}, {"word": "stun", "n": 1, "name": "노래가 끊김"}]},
				{"name": "합창", "text": "망자들이 함께 막아선다.", "effects": [{"word": "shield", "n": 2}, {"word": "self_hp", "n": 1}],
					"costs": [{"word": "stun", "n": 2, "name": "목이 쉼"}, {"word": "no_attack", "n": 2, "name": "박자를 놓침"}, {"word": "self_hp", "n": 2, "name": "대가의 노래"}]},
				{"name": "마지막 음", "text": "길게 끄는 음이 뼈를 울린다.", "effects": [{"word": "enemy_hp", "n": 7}],
					"costs": [{"word": "stun", "n": 3, "name": "숨이 다함"}, {"word": "self_hp", "n": 3, "name": "뼈가 금 감"}, {"word": "no_attack", "n": 3, "name": "목소리를 잃음"}]},
			],
		},
	},
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/enemy_swords"))
	for key: String in SWORDS:
		var def: Dictionary = SWORDS[key]
		var r: Dictionary = SwordSpec.from_ai(def["ai"], T, def["cells"])
		if not r["ok"]:
			printerr("%s: %s" % [key, r["error"]])
			continue
		var path: String = "res://data/enemy_swords/%s.json" % key
		var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify((r["sword"] as SwordData).to_dict(), "\t"))
		f.close()
		print("썼다: ", path)
	quit()
