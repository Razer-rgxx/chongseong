class_name DefaultSword
extends RefCounted
## AI를 못 부르거나 형식이 두 번 틀리면 쓰는 기본 검. 대가도 같은 무게 맞추기를 거친다.

static func make(t: WeightTable) -> SwordData:
	var raw: Dictionary = {
		"sword": {
			"name": "무딘 쇠검",
			"desc": "대장간 구석에서 주운, 이름 없는 검.",
			"design": {"blade": 0, "fuller": 1, "guard": 0, "ornament": 0, "grip": 0, "length": 3, "width": 3,
				"curve": 0, "tip": 2, "mat": 0, "hilt_mat": 0, "glow_hue": 200, "aura": 0},
			"fx": {"kind": "slash", "hue": 200},
		},
		"skills": [
			{"name": "내려베기", "text": "쇳소리와 함께 곧게 내려친다.",
				"effects": [{"word": "enemy_hp", "n": 4}],
				"costs": [{"word": "no_attack", "n": 1, "name": "손목이 저림"},
					{"word": "self_hp", "n": 1, "name": "반동"},
					{"word": "stun", "n": 1, "name": "숨 고르기"}]},
			{"name": "막아서기", "text": "검을 가로로 세워 버틴다.",
				"effects": [{"word": "shield", "n": 2}],
				"costs": [{"word": "no_attack", "n": 2, "name": "몸이 굳음"},
					{"word": "stun", "n": 1, "name": "발이 묶임"},
					{"word": "self_hp", "n": 2, "name": "팔이 뻐근함"}]},
			{"name": "숨 돌리기", "text": "한 걸음 물러나 숨을 고른다.",
				"effects": [{"word": "self_hp", "n": 2}],
				"costs": [{"word": "no_attack", "n": 1, "name": "틈을 내줌"},
					{"word": "stun", "n": 1, "name": "멍해짐"},
					{"word": "next_fight_stun", "n": 1, "name": "피로가 남음"}]},
		],
	}
	var r: Dictionary = SwordSpec.from_ai(raw, t)
	var s: SwordData = r["sword"]
	s.from_ai = false
	return s
