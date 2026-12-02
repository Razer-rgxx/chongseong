class_name BiomeLooks
extends RefCounted
## 바이옴(장소)마다의 연출 값 한 곳(docs/biome_fx.md). 규칙과 무관한 화면 값이라 마음대로 맞춰도 규칙은 안 바뀐다.
## 그리는 쪽은 BiomeFx(scripts/world/biome_fx.gd).
##
## 한 바이옴 = {
##   "air":   입자층 배열(아래 "입자층"). 낮층·밤층·늘 켜진 층을 섞어 둔다.
##   "fog":   안개 빛깔(장면 안개의 밝기는 그대로 두고 빛깔만 이쪽으로 fog_mix만큼 옮긴다)
##   "fog_mix": 0~1, "fog_mul": 안개 짙기 배수
##   "bright"/"contrast"/"sat": 색 보정 배수(장면 값에 곱한다)
##   "lo"/"hi": 색 등급(채널마다 곡선의 0·1 끝 값. lo는 그림자를 들어 올리는 빛깔, hi는 밝은 곳의 빛깔)
##   "glow": 빛 번짐 빛깔, "glow_mul": 빛 번짐 세기 배수
##   "edge": 처음 들어설 때 가장자리를 물들이는 빛깔(알파 = 세기)
## }
##
## 입자층 = {
##   "tex": 모양(dot 부드러운 점, ash 들쭉날쭉한 재, spark 뜨거운 점, leaf 잎, feather 깃털, streak 빗줄기, drop 물방울, flake 눈송이,
##          wisp 안개 자락, shard 수정 조각, shaft 빛줄기, mote 흐린 큰 점)
##   "col": 빛깔(알파 포함), "n": 수, "life": 수명(초), "size": 판 크기(m), "scale": 크기 배수 범위(Vector2)
##   "box": 둘레 상자 반 크기(m), "y": 상자 가운데 높이(m), "vel": 처음 속도(m/초, 바람 방향), "spread": 퍼짐(도)
##   "jit": 속도 흩어짐(0~1), "grav": 아래로 당김(m/초², 음수면 떠오름), "turb": 흔들림 세기(0이면 없음, 웹은 끔)
##   "spin": 돌기(도/초), "add": 더하기 섞기(빛나는 것), "when": day·night·all, "pulse": 깜박임 수(반딧불·도깨비불)
##   "fixed": 세워 둔 판(빗줄기·빛줄기: 세로를 지킨다), "heavy": 웹판에서 끈다
## }
## 들판 17, 과거 5, 미래 2, frontier, crypt. 어두운 사실풍: 빛깔은 바래고 알파는 낮게, 화면을 가리지 않게.

const BLEND: float = 2.5             ## 바이옴이 바뀔 때 섞는 초
const BAR_IN: float = 0.6            ## 처음 들어설 때 검은 띠가 들어오는 초
const BAR_HOLD: float = 2.4          ## 머무는 초
const BAR_OUT: float = 0.9           ## 빠지는 초
const BAR_HEIGHT: float = 0.085      ## 띠 높이(화면 높이 비율)
const EDGE_IN: float = 1.0           ## 가장자리 물들임이 오르는 초
const EDGE_HOLD: float = 1.8
const EDGE_OUT: float = 2.2
const WEB_KEEP: float = 0.3          ## 웹판 입자 비율
const NIGHT_DAY_KEEP: float = 0.25   ## 밤에 낮층이 남는 몫(0이면 밤엔 낮층이 아예 꺼진다)
const FADE_TIME: float = 2.5         ## 입자층이 켜지고 꺼지는 초
const SIZE_MUL: float = 1.8          ## 작은 입자(판 1m 아래) 크기 배수(표의 size에 곱한다)
const BOX_MUL: float = 0.75          ## 둘레 상자 배수(작을수록 카메라 둘레가 촘촘하다)
const NEAR_FADE: Vector2 = Vector2(0.6, 2.6)   ## 카메라에서 이 거리(m) 안의 입자는 흐려진다(min 0 ~ max 1)
const CAM_PULL: float = 0.35         ## 입자층 가운데를 영주에서 카메라 쪽으로 당기는 몫

const DEFAULT: StringName = &"road"

const LOOKS: Dictionary = {
	# ================= 들판 =================
	&"road": {   # 언덕길: 햇빛 속 먼지 티끌과 꽃가루, 밤엔 몇 안 되는 반딧불
		"air": [
			{"tex": &"dot", "col": Color(1.0, 0.9, 0.7, 0.55), "n": 140, "life": 7.0, "size": 0.07, "scale": Vector2(0.6, 1.4), "box": Vector3(16, 4, 16), "y": 3.0, "vel": Vector3(0.25, 0.05, 0.1), "spread": 60.0, "jit": 0.6, "grav": 0.0, "turb": 0.4, "spin": 0.0, "add": false, "when": &"day"},
			{"tex": &"spark", "col": Color(0.85, 1.0, 0.45, 0.9), "n": 26, "life": 6.0, "size": 0.09, "scale": Vector2(0.7, 1.2), "box": Vector3(16, 1.6, 16), "y": 1.4, "vel": Vector3(0.1, 0.05, 0.0), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.6, "spin": 0.0, "add": true, "when": &"night", "pulse": 3},
		],
		"fog": Color(0.62, 0.52, 0.42), "fog_mix": 0.25, "fog_mul": 1.0,
		"bright": 1.0, "contrast": 1.0, "sat": 1.0,
		"lo": Color(0.012, 0.008, 0.004), "hi": Color(1.0, 0.98, 0.94),
		"glow": Color(1.0, 0.85, 0.65), "glow_mul": 1.0,
		"edge": Color(0.55, 0.42, 0.25, 0.28),
	},
	&"old_field": {   # 옛 싸움터: 내려앉는 재와 까마귀 깃털, 잿빛. 밤엔 꺼져 가는 불티
		"air": [
			{"tex": &"ash", "col": Color(0.6, 0.58, 0.56, 0.9), "n": 300, "life": 9.0, "size": 0.09, "scale": Vector2(0.5, 1.5), "box": Vector3(17, 5, 17), "y": 5.0, "vel": Vector3(0.35, -0.35, 0.15), "spread": 25.0, "jit": 0.5, "grav": 0.0, "turb": 0.5, "spin": 90.0, "add": false, "when": &"all"},
			{"tex": &"feather", "col": Color(0.07, 0.065, 0.07, 0.95), "n": 9, "life": 10.0, "size": 0.32, "scale": Vector2(0.7, 1.2), "box": Vector3(15, 4, 15), "y": 6.0, "vel": Vector3(0.4, -0.45, 0.1), "spread": 30.0, "jit": 0.5, "grav": 0.0, "turb": 0.9, "spin": 120.0, "add": false, "when": &"day"},
			{"tex": &"spark", "col": Color(1.0, 0.42, 0.14, 0.85), "n": 34, "life": 4.0, "size": 0.06, "scale": Vector2(0.5, 1.2), "box": Vector3(15, 0.6, 15), "y": 0.6, "vel": Vector3(0.2, 0.5, 0.1), "spread": 40.0, "jit": 0.6, "grav": -0.05, "turb": 0.7, "spin": 0.0, "add": true, "when": &"night", "pulse": 2},
		],
		"fog": Color(0.46, 0.44, 0.43), "fog_mix": 0.6, "fog_mul": 1.25,
		"bright": 0.97, "contrast": 1.06, "sat": 0.72,
		"lo": Color(0.014, 0.012, 0.012), "hi": Color(0.97, 0.95, 0.93),
		"glow": Color(0.95, 0.75, 0.6), "glow_mul": 0.9,
		"edge": Color(0.32, 0.29, 0.28, 0.4),
	},
	&"watchtower": {   # 무너진 망루: 옆으로 쓸리는 찬 먼지와 돌가루
		"air": [
			{"tex": &"dot", "col": Color(0.78, 0.76, 0.72, 0.5), "n": 170, "life": 4.5, "size": 0.06, "scale": Vector2(0.5, 1.3), "box": Vector3(17, 4, 17), "y": 3.0, "vel": Vector3(2.4, 0.1, 0.6), "spread": 12.0, "jit": 0.5, "grav": 0.0, "turb": 0.5, "spin": 0.0, "add": false, "when": &"all"},
			{"tex": &"mote", "col": Color(0.75, 0.74, 0.72, 0.126), "n": 10, "life": 6.0, "size": 3.0, "scale": Vector2(0.7, 1.4), "box": Vector3(14, 0.6, 14), "y": 0.8, "vel": Vector3(2.0, 0.0, 0.5), "spread": 10.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 8.0, "add": false, "when": &"all", "heavy": true},
		],
		"fog": Color(0.5, 0.53, 0.56), "fog_mix": 0.4, "fog_mul": 1.1,
		"bright": 0.99, "contrast": 1.04, "sat": 0.84,
		"lo": Color(0.008, 0.01, 0.014), "hi": Color(0.96, 0.98, 1.0),
		"glow": Color(0.85, 0.9, 1.0), "glow_mul": 0.9,
		"edge": Color(0.36, 0.4, 0.46, 0.3),
	},
	&"brook": {   # 개울가: 물 위 물보라 반짝임과 꽃가루, 밤엔 반딧불
		"air": [
			{"tex": &"spark", "col": Color(0.85, 0.95, 1.0, 0.85), "n": 70, "life": 1.6, "size": 0.05, "scale": Vector2(0.5, 1.3), "box": Vector3(15, 0.5, 15), "y": 0.4, "vel": Vector3(0.1, 0.6, 0.0), "spread": 50.0, "jit": 0.8, "grav": 0.9, "turb": 0.0, "spin": 0.0, "add": true, "when": &"day", "pulse": 1},
			{"tex": &"dot", "col": Color(1.0, 0.96, 0.75, 0.55), "n": 90, "life": 8.0, "size": 0.06, "scale": Vector2(0.6, 1.3), "box": Vector3(16, 3, 16), "y": 2.5, "vel": Vector3(0.2, 0.08, 0.15), "spread": 90.0, "jit": 0.7, "grav": 0.0, "turb": 0.5, "spin": 0.0, "add": false, "when": &"day"},
			{"tex": &"spark", "col": Color(0.78, 1.0, 0.42, 1.0), "n": 70, "life": 7.0, "size": 0.1, "scale": Vector2(0.7, 1.3), "box": Vector3(16, 1.8, 16), "y": 1.5, "vel": Vector3(0.1, 0.06, 0.05), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.8, "spin": 0.0, "add": true, "when": &"night", "pulse": 4},
		],
		"fog": Color(0.48, 0.56, 0.58), "fog_mix": 0.35, "fog_mul": 1.1,
		"bright": 1.01, "contrast": 1.0, "sat": 1.04,
		"lo": Color(0.004, 0.01, 0.014), "hi": Color(0.97, 1.0, 1.0),
		"glow": Color(0.8, 1.0, 0.85), "glow_mul": 1.15,
		"edge": Color(0.3, 0.46, 0.5, 0.3),
	},
	&"grove": {   # 검은 숲 가장자리: 떨어지는 검은 잎과 나무 사이 빛줄기, 밤엔 푸르스름한 홀씨
		"air": [
			{"tex": &"leaf", "col": Color(0.16, 0.15, 0.09, 0.95), "n": 70, "life": 9.0, "size": 0.14, "scale": Vector2(0.6, 1.2), "box": Vector3(16, 4, 16), "y": 6.0, "vel": Vector3(0.3, -0.7, 0.2), "spread": 25.0, "jit": 0.5, "grav": 0.0, "turb": 1.0, "spin": 160.0, "add": false, "when": &"all"},
			{"tex": &"shaft", "col": Color(1.0, 0.86, 0.6, 0.26), "n": 10, "life": 8.0, "size": 1.0, "scale": Vector2(0.8, 1.4), "box": Vector3(13, 0.5, 13), "y": 5.0, "vel": Vector3(0.0, 0.0, 0.0), "spread": 0.0, "jit": 0.0, "grav": 0.0, "turb": 0.0, "spin": 0.0, "add": true, "when": &"day", "fixed": true, "heavy": true},
			{"tex": &"dot", "col": Color(1.0, 0.9, 0.65, 0.4), "n": 60, "life": 8.0, "size": 0.05, "scale": Vector2(0.6, 1.2), "box": Vector3(14, 3, 14), "y": 2.5, "vel": Vector3(0.05, 0.05, 0.05), "spread": 180.0, "jit": 0.7, "grav": 0.0, "turb": 0.4, "spin": 0.0, "add": false, "when": &"day"},
			{"tex": &"spark", "col": Color(0.45, 0.9, 0.85, 0.85), "n": 50, "life": 8.0, "size": 0.07, "scale": Vector2(0.6, 1.2), "box": Vector3(15, 2.5, 15), "y": 2.0, "vel": Vector3(0.0, 0.12, 0.0), "spread": 60.0, "jit": 0.6, "grav": 0.0, "turb": 0.6, "spin": 0.0, "add": true, "when": &"night", "pulse": 2},
		],
		"fog": Color(0.24, 0.3, 0.24), "fog_mix": 0.55, "fog_mul": 1.2,
		"bright": 0.94, "contrast": 1.09, "sat": 0.86,
		"lo": Color(0.004, 0.012, 0.006), "hi": Color(1.0, 0.97, 0.9),
		"glow": Color(1.0, 0.88, 0.62), "glow_mul": 1.2,
		"edge": Color(0.1, 0.18, 0.1, 0.45),
	},
	&"foot": {   # 언덕 발치: 바람에 실린 풀씨 솜털, 밤엔 반딧불 조금
		"air": [
			{"tex": &"mote", "col": Color(0.96, 0.94, 0.86, 0.6), "n": 70, "life": 8.0, "size": 0.12, "scale": Vector2(0.5, 1.1), "box": Vector3(17, 3, 17), "y": 2.5, "vel": Vector3(0.9, 0.12, 0.3), "spread": 25.0, "jit": 0.6, "grav": 0.0, "turb": 0.7, "spin": 30.0, "add": false, "when": &"day"},
			{"tex": &"dot", "col": Color(1.0, 0.9, 0.7, 0.4), "n": 80, "life": 7.0, "size": 0.05, "scale": Vector2(0.6, 1.3), "box": Vector3(16, 4, 16), "y": 3.0, "vel": Vector3(0.4, 0.05, 0.1), "spread": 60.0, "jit": 0.6, "grav": 0.0, "turb": 0.4, "spin": 0.0, "add": false, "when": &"all"},
			{"tex": &"spark", "col": Color(0.9, 1.0, 0.5, 0.9), "n": 22, "life": 6.0, "size": 0.09, "scale": Vector2(0.7, 1.2), "box": Vector3(15, 1.5, 15), "y": 1.3, "vel": Vector3(0.1, 0.05, 0.0), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.7, "spin": 0.0, "add": true, "when": &"night", "pulse": 3},
		],
		"fog": Color(0.6, 0.56, 0.46), "fog_mix": 0.25, "fog_mul": 0.95,
		"bright": 1.02, "contrast": 1.0, "sat": 1.0,
		"lo": Color(0.01, 0.008, 0.004), "hi": Color(1.0, 0.98, 0.92),
		"glow": Color(1.0, 0.9, 0.7), "glow_mul": 1.0,
		"edge": Color(0.5, 0.44, 0.26, 0.26),
	},
	&"keep": {   # 무너진 성채: 무너진 돌에서 떨어지는 회반죽 가루, 찬 안개, 밤엔 희끄무레한 혼불
		"air": [
			{"tex": &"dot", "col": Color(0.8, 0.79, 0.76, 0.5), "n": 120, "life": 6.0, "size": 0.05, "scale": Vector2(0.5, 1.2), "box": Vector3(16, 4, 16), "y": 5.0, "vel": Vector3(0.1, -0.5, 0.05), "spread": 20.0, "jit": 0.5, "grav": 0.0, "turb": 0.3, "spin": 0.0, "add": false, "when": &"all"},
			{"tex": &"wisp", "col": Color(0.72, 0.76, 0.8, 0.126), "n": 12, "life": 10.0, "size": 5.0, "scale": Vector2(0.7, 1.3), "box": Vector3(15, 0.4, 15), "y": 0.7, "vel": Vector3(0.35, 0.0, 0.1), "spread": 30.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 5.0, "add": false, "when": &"all", "heavy": true},
			{"tex": &"spark", "col": Color(0.7, 0.82, 1.0, 0.7), "n": 24, "life": 7.0, "size": 0.1, "scale": Vector2(0.7, 1.3), "box": Vector3(14, 2.0, 14), "y": 1.8, "vel": Vector3(0.0, 0.15, 0.0), "spread": 50.0, "jit": 0.6, "grav": 0.0, "turb": 0.6, "spin": 0.0, "add": true, "when": &"night", "pulse": 2},
		],
		"fog": Color(0.44, 0.48, 0.54), "fog_mix": 0.5, "fog_mul": 1.2,
		"bright": 0.97, "contrast": 1.06, "sat": 0.8,
		"lo": Color(0.006, 0.01, 0.016), "hi": Color(0.95, 0.97, 1.0),
		"glow": Color(0.8, 0.86, 1.0), "glow_mul": 0.9,
		"edge": Color(0.26, 0.3, 0.38, 0.38),
	},
	&"marsh": {   # 안개 늪: 낮게 기는 안개 자락과 날파리, 밤엔 도깨비불
		"air": [
			{"tex": &"wisp", "col": Color(0.82, 0.86, 0.78, 0.42), "n": 32, "life": 12.0, "size": 6.0, "scale": Vector2(0.7, 1.4), "box": Vector3(17, 0.35, 17), "y": 0.6, "vel": Vector3(0.3, 0.0, 0.15), "spread": 40.0, "jit": 0.5, "grav": 0.0, "turb": 0.0, "spin": 4.0, "add": false, "when": &"all"},
			{"tex": &"dot", "col": Color(0.15, 0.15, 0.12, 0.85), "n": 80, "life": 3.0, "size": 0.035, "scale": Vector2(0.6, 1.2), "box": Vector3(14, 1.5, 14), "y": 1.4, "vel": Vector3(0.0, 0.0, 0.0), "spread": 180.0, "jit": 1.0, "grav": 0.0, "turb": 2.5, "spin": 0.0, "add": false, "when": &"day"},
			{"tex": &"spark", "col": Color(0.45, 1.0, 0.75, 1.0), "n": 16, "life": 9.0, "size": 0.22, "scale": Vector2(0.7, 1.3), "box": Vector3(15, 0.9, 15), "y": 1.0, "vel": Vector3(0.05, 0.03, 0.05), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.5, "spin": 0.0, "add": true, "when": &"night", "pulse": 2},
		],
		"fog": Color(0.42, 0.48, 0.4), "fog_mix": 0.55, "fog_mul": 1.15,
		"bright": 0.96, "contrast": 1.03, "sat": 0.8,
		"lo": Color(0.006, 0.014, 0.008), "hi": Color(0.96, 1.0, 0.95),
		"glow": Color(0.65, 1.0, 0.8), "glow_mul": 1.2,
		"edge": Color(0.22, 0.32, 0.24, 0.45),
	},
	&"quarry": {   # 버려진 채석장: 하얗게 일어 맴도는 돌가루와 굴러가는 잔모래
		"air": [
			{"tex": &"dot", "col": Color(0.92, 0.9, 0.84, 0.5), "n": 180, "life": 6.0, "size": 0.06, "scale": Vector2(0.5, 1.4), "box": Vector3(17, 4, 17), "y": 3.0, "vel": Vector3(0.9, 0.15, -0.3), "spread": 50.0, "jit": 0.7, "grav": 0.0, "turb": 0.9, "spin": 0.0, "add": false, "when": &"all"},
			{"tex": &"mote", "col": Color(0.88, 0.85, 0.78, 0.144), "n": 12, "life": 6.0, "size": 3.5, "scale": Vector2(0.6, 1.3), "box": Vector3(14, 0.5, 14), "y": 0.6, "vel": Vector3(1.2, 0.1, -0.3), "spread": 20.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 10.0, "add": false, "when": &"all", "heavy": true},
		],
		"fog": Color(0.66, 0.63, 0.57), "fog_mix": 0.45, "fog_mul": 1.15,
		"bright": 1.03, "contrast": 0.98, "sat": 0.82,
		"lo": Color(0.016, 0.014, 0.01), "hi": Color(1.0, 0.98, 0.94),
		"glow": Color(1.0, 0.95, 0.85), "glow_mul": 1.0,
		"edge": Color(0.6, 0.56, 0.48, 0.3),
	},
	&"hamlet": {   # 불탄 마을: 솟는 불씨와 낮게 깔린 연기, 붉은 빛 번짐
		"air": [
			{"tex": &"spark", "col": Color(1.0, 0.5, 0.16, 0.95), "n": 160, "life": 4.5, "size": 0.08, "scale": Vector2(0.5, 1.3), "box": Vector3(15, 1.0, 15), "y": 0.8, "vel": Vector3(0.35, 0.9, 0.15), "spread": 30.0, "jit": 0.6, "grav": -0.1, "turb": 1.2, "spin": 0.0, "add": true, "when": &"all", "pulse": 2},
			{"tex": &"wisp", "col": Color(0.16, 0.14, 0.13, 0.22), "n": 14, "life": 11.0, "size": 5.5, "scale": Vector2(0.7, 1.4), "box": Vector3(15, 1.0, 15), "y": 1.6, "vel": Vector3(0.4, 0.25, 0.1), "spread": 25.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 6.0, "add": false, "when": &"all", "heavy": true},
			{"tex": &"ash", "col": Color(0.3, 0.28, 0.27, 0.8), "n": 80, "life": 8.0, "size": 0.07, "scale": Vector2(0.5, 1.4), "box": Vector3(16, 4, 16), "y": 4.5, "vel": Vector3(0.3, -0.3, 0.1), "spread": 25.0, "jit": 0.5, "grav": 0.0, "turb": 0.5, "spin": 90.0, "add": false, "when": &"day"},
		],
		"fog": Color(0.4, 0.27, 0.2), "fog_mix": 0.55, "fog_mul": 1.2,
		"bright": 0.97, "contrast": 1.07, "sat": 0.88,
		"lo": Color(0.018, 0.008, 0.004), "hi": Color(1.0, 0.94, 0.86),
		"glow": Color(1.0, 0.55, 0.25), "glow_mul": 1.35,
		"edge": Color(0.5, 0.18, 0.06, 0.42),
	},
	&"pass": {   # 까마귀 고개: 찬 바람에 옆으로 흩날리는 눈발과 까마귀 깃털
		"air": [
			{"tex": &"flake", "col": Color(0.92, 0.95, 1.0, 0.8), "n": 260, "life": 5.0, "size": 0.07, "scale": Vector2(0.5, 1.5), "box": Vector3(17, 5, 17), "y": 4.5, "vel": Vector3(3.2, -0.9, 0.8), "spread": 12.0, "jit": 0.5, "grav": 0.0, "turb": 0.6, "spin": 60.0, "add": false, "when": &"all"},
			{"tex": &"feather", "col": Color(0.06, 0.06, 0.07, 0.95), "n": 6, "life": 7.0, "size": 0.32, "scale": Vector2(0.7, 1.2), "box": Vector3(15, 4, 15), "y": 5.5, "vel": Vector3(2.5, -0.4, 0.6), "spread": 20.0, "jit": 0.5, "grav": 0.0, "turb": 1.0, "spin": 200.0, "add": false, "when": &"day"},
		],
		"fog": Color(0.58, 0.63, 0.7), "fog_mix": 0.55, "fog_mul": 1.25,
		"bright": 1.0, "contrast": 1.04, "sat": 0.74,
		"lo": Color(0.008, 0.012, 0.02), "hi": Color(0.94, 0.97, 1.0),
		"glow": Color(0.8, 0.9, 1.0), "glow_mul": 1.0,
		"edge": Color(0.42, 0.5, 0.62, 0.38),
	},
	&"mine": {   # 옛 갱도: 검은 석탄가루, 등불빛에 뜬 먼지
		"air": [
			{"tex": &"dot", "col": Color(0.12, 0.11, 0.1, 0.85), "n": 150, "life": 7.0, "size": 0.05, "scale": Vector2(0.5, 1.3), "box": Vector3(14, 3, 14), "y": 2.5, "vel": Vector3(0.15, -0.05, 0.05), "spread": 120.0, "jit": 0.7, "grav": 0.0, "turb": 0.5, "spin": 0.0, "add": false, "when": &"all"},
			{"tex": &"dot", "col": Color(1.0, 0.75, 0.45, 0.55), "n": 50, "life": 7.0, "size": 0.05, "scale": Vector2(0.6, 1.2), "box": Vector3(10, 2.5, 10), "y": 2.2, "vel": Vector3(0.05, 0.05, 0.0), "spread": 180.0, "jit": 0.6, "grav": 0.0, "turb": 0.4, "spin": 0.0, "add": true, "when": &"all"},
		],
		"fog": Color(0.3, 0.26, 0.22), "fog_mix": 0.5, "fog_mul": 1.2,
		"bright": 0.95, "contrast": 1.08, "sat": 0.8,
		"lo": Color(0.012, 0.008, 0.004), "hi": Color(1.0, 0.93, 0.84),
		"glow": Color(1.0, 0.7, 0.4), "glow_mul": 1.15,
		"edge": Color(0.16, 0.12, 0.08, 0.5),
	},
	&"aqueduct": {   # 무너진 수도교: 끊긴 물길에서 듣는 물방울과 물안개, 밤엔 푸른 반딧불
		"air": [
			{"tex": &"drop", "col": Color(0.8, 0.88, 0.95, 0.55), "n": 120, "life": 1.4, "size": 0.12, "scale": Vector2(0.6, 1.2), "box": Vector3(14, 2, 14), "y": 7.0, "vel": Vector3(0.0, -6.0, 0.0), "spread": 3.0, "jit": 0.3, "grav": 4.0, "turb": 0.0, "spin": 0.0, "add": false, "when": &"all", "fixed": true},
			{"tex": &"wisp", "col": Color(0.82, 0.88, 0.92, 0.126), "n": 10, "life": 9.0, "size": 4.5, "scale": Vector2(0.7, 1.3), "box": Vector3(14, 0.6, 14), "y": 1.0, "vel": Vector3(0.2, 0.1, 0.1), "spread": 40.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 5.0, "add": false, "when": &"all", "heavy": true},
			{"tex": &"spark", "col": Color(0.55, 0.85, 1.0, 0.9), "n": 36, "life": 7.0, "size": 0.09, "scale": Vector2(0.7, 1.2), "box": Vector3(15, 1.8, 15), "y": 1.5, "vel": Vector3(0.05, 0.05, 0.05), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.7, "spin": 0.0, "add": true, "when": &"night", "pulse": 3},
		],
		"fog": Color(0.5, 0.58, 0.62), "fog_mix": 0.4, "fog_mul": 1.15,
		"bright": 1.0, "contrast": 1.02, "sat": 0.92,
		"lo": Color(0.004, 0.01, 0.016), "hi": Color(0.96, 0.99, 1.0),
		"glow": Color(0.75, 0.9, 1.0), "glow_mul": 1.1,
		"edge": Color(0.3, 0.42, 0.5, 0.32),
	},
	&"giant": {   # 거인의 뼈: 흰 뼛가루가 떠다니고 깃털 몇, 밤엔 창백한 혼불
		"air": [
			{"tex": &"dot", "col": Color(0.95, 0.93, 0.86, 0.5), "n": 130, "life": 9.0, "size": 0.06, "scale": Vector2(0.5, 1.4), "box": Vector3(16, 4, 16), "y": 3.0, "vel": Vector3(0.3, 0.06, 0.1), "spread": 90.0, "jit": 0.6, "grav": 0.0, "turb": 0.6, "spin": 0.0, "add": false, "when": &"all"},
			{"tex": &"feather", "col": Color(0.08, 0.075, 0.08, 0.9), "n": 5, "life": 10.0, "size": 0.3, "scale": Vector2(0.7, 1.2), "box": Vector3(14, 4, 14), "y": 6.0, "vel": Vector3(0.3, -0.4, 0.1), "spread": 30.0, "jit": 0.5, "grav": 0.0, "turb": 0.9, "spin": 120.0, "add": false, "when": &"day"},
			{"tex": &"spark", "col": Color(0.85, 0.9, 1.0, 0.75), "n": 20, "life": 8.0, "size": 0.12, "scale": Vector2(0.7, 1.3), "box": Vector3(14, 2.0, 14), "y": 2.0, "vel": Vector3(0.0, 0.2, 0.0), "spread": 40.0, "jit": 0.6, "grav": 0.0, "turb": 0.5, "spin": 0.0, "add": true, "when": &"night", "pulse": 2},
		],
		"fog": Color(0.6, 0.57, 0.5), "fog_mix": 0.45, "fog_mul": 1.15,
		"bright": 1.0, "contrast": 1.04, "sat": 0.76,
		"lo": Color(0.012, 0.01, 0.008), "hi": Color(0.98, 0.97, 0.94),
		"glow": Color(1.0, 0.95, 0.85), "glow_mul": 1.0,
		"edge": Color(0.5, 0.48, 0.42, 0.32),
	},
	&"windmill": {   # 바람개비 언덕: 센 바람에 날리는 지푸라기 부스러기와 꽃잎
		"air": [
			{"tex": &"leaf", "col": Color(0.78, 0.66, 0.4, 0.85), "n": 60, "life": 4.0, "size": 0.12, "scale": Vector2(0.5, 1.2), "box": Vector3(17, 3, 17), "y": 3.0, "vel": Vector3(3.5, 0.3, 1.0), "spread": 15.0, "jit": 0.5, "grav": 0.0, "turb": 1.0, "spin": 300.0, "add": false, "when": &"all"},
			{"tex": &"leaf", "col": Color(0.86, 0.68, 0.72, 0.8), "n": 18, "life": 5.0, "size": 0.09, "scale": Vector2(0.6, 1.1), "box": Vector3(16, 3, 16), "y": 3.0, "vel": Vector3(3.0, 0.2, 0.9), "spread": 20.0, "jit": 0.5, "grav": 0.0, "turb": 1.0, "spin": 260.0, "add": false, "when": &"day"},
			{"tex": &"spark", "col": Color(0.9, 1.0, 0.5, 0.9), "n": 16, "life": 6.0, "size": 0.09, "scale": Vector2(0.7, 1.2), "box": Vector3(15, 1.5, 15), "y": 1.3, "vel": Vector3(0.4, 0.05, 0.1), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.7, "spin": 0.0, "add": true, "when": &"night", "pulse": 3},
		],
		"fog": Color(0.62, 0.6, 0.52), "fog_mix": 0.25, "fog_mul": 0.9,
		"bright": 1.03, "contrast": 1.0, "sat": 1.02,
		"lo": Color(0.01, 0.008, 0.004), "hi": Color(1.0, 0.98, 0.9),
		"glow": Color(1.0, 0.92, 0.72), "glow_mul": 1.0,
		"edge": Color(0.56, 0.48, 0.26, 0.26),
	},
	&"watermill": {   # 물레방앗간: 물레가 튀기는 물보라와 꽃가루, 밤엔 반딧불
		"air": [
			{"tex": &"spark", "col": Color(0.85, 0.95, 1.0, 0.8), "n": 60, "life": 1.4, "size": 0.05, "scale": Vector2(0.5, 1.3), "box": Vector3(12, 0.6, 12), "y": 0.6, "vel": Vector3(0.2, 0.9, 0.0), "spread": 50.0, "jit": 0.8, "grav": 1.4, "turb": 0.0, "spin": 0.0, "add": true, "when": &"day", "pulse": 1},
			{"tex": &"wisp", "col": Color(0.85, 0.9, 0.92, 0.108), "n": 8, "life": 9.0, "size": 4.0, "scale": Vector2(0.7, 1.3), "box": Vector3(12, 0.5, 12), "y": 0.9, "vel": Vector3(0.2, 0.1, 0.1), "spread": 40.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 5.0, "add": false, "when": &"all", "heavy": true},
			{"tex": &"dot", "col": Color(1.0, 0.96, 0.75, 0.5), "n": 70, "life": 8.0, "size": 0.06, "scale": Vector2(0.6, 1.3), "box": Vector3(15, 3, 15), "y": 2.5, "vel": Vector3(0.2, 0.08, 0.1), "spread": 90.0, "jit": 0.7, "grav": 0.0, "turb": 0.5, "spin": 0.0, "add": false, "when": &"day"},
			{"tex": &"spark", "col": Color(0.78, 1.0, 0.45, 1.0), "n": 50, "life": 7.0, "size": 0.1, "scale": Vector2(0.7, 1.3), "box": Vector3(15, 1.8, 15), "y": 1.5, "vel": Vector3(0.1, 0.06, 0.05), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.8, "spin": 0.0, "add": true, "when": &"night", "pulse": 4},
		],
		"fog": Color(0.5, 0.57, 0.56), "fog_mix": 0.3, "fog_mul": 1.1,
		"bright": 1.01, "contrast": 1.0, "sat": 1.02,
		"lo": Color(0.004, 0.01, 0.012), "hi": Color(0.98, 1.0, 0.98),
		"glow": Color(0.85, 1.0, 0.9), "glow_mul": 1.1,
		"edge": Color(0.3, 0.44, 0.42, 0.3),
	},
	&"ravine": {   # 흔들다리 골짜기: 골짜기에서 솟는 물안개와 바람에 뜬 잎
		"air": [
			{"tex": &"wisp", "col": Color(0.8, 0.84, 0.86, 0.162), "n": 16, "life": 9.0, "size": 5.0, "scale": Vector2(0.7, 1.4), "box": Vector3(15, 1.0, 15), "y": -1.0, "vel": Vector3(0.2, 0.7, 0.1), "spread": 20.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 6.0, "add": false, "when": &"all", "heavy": true},
			{"tex": &"leaf", "col": Color(0.3, 0.32, 0.18, 0.9), "n": 30, "life": 6.0, "size": 0.16, "scale": Vector2(0.6, 1.2), "box": Vector3(15, 2, 15), "y": 0.5, "vel": Vector3(0.8, 1.4, 0.3), "spread": 30.0, "jit": 0.5, "grav": 0.3, "turb": 1.2, "spin": 220.0, "add": false, "when": &"all"},
			{"tex": &"dot", "col": Color(0.9, 0.94, 1.0, 0.45), "n": 90, "life": 5.0, "size": 0.05, "scale": Vector2(0.5, 1.3), "box": Vector3(15, 3, 15), "y": 2.0, "vel": Vector3(0.3, 0.6, 0.1), "spread": 40.0, "jit": 0.6, "grav": 0.0, "turb": 0.5, "spin": 0.0, "add": false, "when": &"all"},
		],
		"fog": Color(0.55, 0.6, 0.62), "fog_mix": 0.45, "fog_mul": 1.25,
		"bright": 1.0, "contrast": 1.03, "sat": 0.88,
		"lo": Color(0.006, 0.01, 0.014), "hi": Color(0.96, 0.99, 1.0),
		"glow": Color(0.85, 0.92, 1.0), "glow_mul": 1.0,
		"edge": Color(0.32, 0.38, 0.42, 0.34),
	},
	# ================= 과거 =================
	&"past_forest": {   # 옛 숲: 금빛 꽃가루와 신화의 빛 홀씨, 밤엔 금빛 반딧불
		"air": [
			{"tex": &"dot", "col": Color(1.0, 0.86, 0.5, 0.65), "n": 140, "life": 9.0, "size": 0.06, "scale": Vector2(0.6, 1.4), "box": Vector3(16, 4, 16), "y": 3.0, "vel": Vector3(0.12, 0.1, 0.06), "spread": 120.0, "jit": 0.7, "grav": 0.0, "turb": 0.6, "spin": 0.0, "add": true, "when": &"all"},
			{"tex": &"shaft", "col": Color(1.0, 0.85, 0.55, 0.12), "n": 6, "life": 9.0, "size": 1.0, "scale": Vector2(0.8, 1.4), "box": Vector3(13, 0.5, 13), "y": 5.0, "vel": Vector3(0.0, 0.0, 0.0), "spread": 0.0, "jit": 0.0, "grav": 0.0, "turb": 0.0, "spin": 0.0, "add": true, "when": &"day", "fixed": true, "heavy": true},
			{"tex": &"spark", "col": Color(1.0, 0.8, 0.35, 1.0), "n": 50, "life": 7.0, "size": 0.1, "scale": Vector2(0.7, 1.3), "box": Vector3(15, 2.0, 15), "y": 1.6, "vel": Vector3(0.05, 0.08, 0.05), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.8, "spin": 0.0, "add": true, "when": &"night", "pulse": 3},
		],
		"fog": Color(0.5, 0.46, 0.32), "fog_mix": 0.3, "fog_mul": 1.0,
		"bright": 1.01, "contrast": 1.02, "sat": 1.04,
		"lo": Color(0.012, 0.008, 0.002), "hi": Color(1.0, 0.97, 0.88),
		"glow": Color(1.0, 0.85, 0.5), "glow_mul": 1.25,
		"edge": Color(0.55, 0.42, 0.16, 0.3),
	},
	&"past_bones": {   # 거인의 뼈 들: 마른 바람에 쓸리는 황토 먼지, 밤엔 창백한 혼불
		"air": [
			{"tex": &"dot", "col": Color(0.9, 0.78, 0.55, 0.5), "n": 200, "life": 5.0, "size": 0.06, "scale": Vector2(0.5, 1.4), "box": Vector3(17, 4, 17), "y": 3.0, "vel": Vector3(2.2, 0.1, 0.5), "spread": 15.0, "jit": 0.5, "grav": 0.0, "turb": 0.6, "spin": 0.0, "add": false, "when": &"all"},
			{"tex": &"mote", "col": Color(0.82, 0.7, 0.5, 0.144), "n": 12, "life": 6.0, "size": 3.5, "scale": Vector2(0.7, 1.4), "box": Vector3(15, 0.5, 15), "y": 0.7, "vel": Vector3(2.2, 0.0, 0.5), "spread": 10.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 8.0, "add": false, "when": &"all", "heavy": true},
			{"tex": &"spark", "col": Color(0.85, 0.92, 1.0, 0.75), "n": 20, "life": 8.0, "size": 0.12, "scale": Vector2(0.7, 1.3), "box": Vector3(14, 2.0, 14), "y": 2.0, "vel": Vector3(0.1, 0.2, 0.0), "spread": 40.0, "jit": 0.6, "grav": 0.0, "turb": 0.5, "spin": 0.0, "add": true, "when": &"night", "pulse": 2},
		],
		"fog": Color(0.6, 0.5, 0.36), "fog_mix": 0.4, "fog_mul": 1.15,
		"bright": 1.02, "contrast": 1.03, "sat": 0.86,
		"lo": Color(0.016, 0.01, 0.004), "hi": Color(1.0, 0.95, 0.85),
		"glow": Color(1.0, 0.88, 0.62), "glow_mul": 1.0,
		"edge": Color(0.55, 0.42, 0.22, 0.32),
	},
	&"past_lake": {   # 수정 호수: 천천히 떠오르며 빛나는 수정 조각과 물안개
		"air": [
			{"tex": &"shard", "col": Color(0.72, 0.85, 1.0, 0.9), "n": 70, "life": 10.0, "size": 0.14, "scale": Vector2(0.5, 1.3), "box": Vector3(16, 3, 16), "y": 2.5, "vel": Vector3(0.0, 0.22, 0.0), "spread": 30.0, "jit": 0.6, "grav": 0.0, "turb": 0.4, "spin": 45.0, "add": true, "when": &"all", "pulse": 2},
			{"tex": &"wisp", "col": Color(0.75, 0.8, 0.92, 0.144), "n": 14, "life": 11.0, "size": 5.0, "scale": Vector2(0.7, 1.4), "box": Vector3(16, 0.4, 16), "y": 0.6, "vel": Vector3(0.2, 0.0, 0.1), "spread": 40.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 4.0, "add": false, "when": &"all", "heavy": true},
			{"tex": &"spark", "col": Color(0.8, 0.65, 1.0, 1.0), "n": 30, "life": 8.0, "size": 0.1, "scale": Vector2(0.7, 1.3), "box": Vector3(15, 2.0, 15), "y": 1.6, "vel": Vector3(0.0, 0.15, 0.0), "spread": 60.0, "jit": 0.6, "grav": 0.0, "turb": 0.6, "spin": 0.0, "add": true, "when": &"night", "pulse": 3},
		],
		"fog": Color(0.4, 0.44, 0.56), "fog_mix": 0.4, "fog_mul": 1.05,
		"bright": 1.0, "contrast": 1.03, "sat": 1.0,
		"lo": Color(0.006, 0.008, 0.02), "hi": Color(0.95, 0.97, 1.0),
		"glow": Color(0.7, 0.8, 1.0), "glow_mul": 1.35,
		"edge": Color(0.3, 0.4, 0.62, 0.36),
	},
	&"past_ember": {   # 잿불 능선: 바닥에서 솟는 불씨와 열기 속 재
		"air": [
			{"tex": &"spark", "col": Color(1.0, 0.45, 0.12, 1.0), "n": 140, "life": 4.0, "size": 0.07, "scale": Vector2(0.5, 1.4), "box": Vector3(16, 1.0, 16), "y": 0.6, "vel": Vector3(0.3, 1.3, 0.1), "spread": 25.0, "jit": 0.6, "grav": -0.15, "turb": 1.4, "spin": 0.0, "add": true, "when": &"all", "pulse": 2},
			{"tex": &"ash", "col": Color(0.26, 0.23, 0.22, 0.8), "n": 120, "life": 8.0, "size": 0.07, "scale": Vector2(0.5, 1.4), "box": Vector3(16, 4, 16), "y": 4.0, "vel": Vector3(0.4, -0.2, 0.1), "spread": 40.0, "jit": 0.5, "grav": 0.0, "turb": 0.7, "spin": 90.0, "add": false, "when": &"all"},
			{"tex": &"mote", "col": Color(1.0, 0.4, 0.12, 0.09), "n": 10, "life": 5.0, "size": 4.0, "scale": Vector2(0.7, 1.3), "box": Vector3(14, 0.4, 14), "y": 0.6, "vel": Vector3(0.1, 0.5, 0.0), "spread": 20.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 0.0, "add": true, "when": &"all", "heavy": true},
		],
		"fog": Color(0.42, 0.2, 0.1), "fog_mix": 0.45, "fog_mul": 1.1,
		"bright": 0.98, "contrast": 1.08, "sat": 1.0,
		"lo": Color(0.02, 0.006, 0.0), "hi": Color(1.0, 0.92, 0.82),
		"glow": Color(1.0, 0.45, 0.15), "glow_mul": 1.45,
		"edge": Color(0.6, 0.16, 0.04, 0.42),
	},
	&"past_dragon": {   # 용의 산맥: 바람에 섞인 재와 눈, 밤엔 날리는 불티
		"air": [
			{"tex": &"flake", "col": Color(0.92, 0.94, 1.0, 0.8), "n": 200, "life": 6.0, "size": 0.07, "scale": Vector2(0.5, 1.5), "box": Vector3(17, 5, 17), "y": 4.5, "vel": Vector3(2.2, -0.8, 0.6), "spread": 15.0, "jit": 0.5, "grav": 0.0, "turb": 0.6, "spin": 60.0, "add": false, "when": &"all"},
			{"tex": &"ash", "col": Color(0.22, 0.2, 0.2, 0.85), "n": 90, "life": 7.0, "size": 0.06, "scale": Vector2(0.5, 1.4), "box": Vector3(17, 5, 17), "y": 4.5, "vel": Vector3(1.8, -0.5, 0.5), "spread": 20.0, "jit": 0.5, "grav": 0.0, "turb": 0.7, "spin": 90.0, "add": false, "when": &"all"},
			{"tex": &"spark", "col": Color(1.0, 0.5, 0.2, 0.9), "n": 30, "life": 4.0, "size": 0.06, "scale": Vector2(0.5, 1.2), "box": Vector3(15, 3, 15), "y": 3.0, "vel": Vector3(2.0, 0.2, 0.5), "spread": 30.0, "jit": 0.6, "grav": 0.0, "turb": 1.0, "spin": 0.0, "add": true, "when": &"night", "pulse": 2},
		],
		"fog": Color(0.36, 0.34, 0.44), "fog_mix": 0.45, "fog_mul": 1.2,
		"bright": 0.98, "contrast": 1.06, "sat": 0.84,
		"lo": Color(0.008, 0.006, 0.018), "hi": Color(0.96, 0.95, 1.0),
		"glow": Color(1.0, 0.7, 0.55), "glow_mul": 1.1,
		"edge": Color(0.3, 0.24, 0.4, 0.4),
	},
	# ================= 미래 =================
	&"future_ruin": {   # 옛 폐허: 녹 먼지와 떨어지는 용접 불똥
		"air": [
			{"tex": &"dot", "col": Color(0.8, 0.5, 0.3, 0.6), "n": 200, "life": 7.0, "size": 0.05, "scale": Vector2(0.5, 1.4), "box": Vector3(16, 4, 16), "y": 3.0, "vel": Vector3(0.6, -0.05, 0.2), "spread": 60.0, "jit": 0.6, "grav": 0.0, "turb": 0.7, "spin": 0.0, "add": false, "when": &"all"},
			{"tex": &"spark", "col": Color(1.0, 0.62, 0.25, 1.0), "n": 70, "life": 1.6, "size": 0.06, "scale": Vector2(0.5, 1.2), "box": Vector3(13, 1.0, 13), "y": 7.0, "vel": Vector3(0.6, 0.5, 0.0), "spread": 70.0, "jit": 0.8, "grav": 7.0, "turb": 0.0, "spin": 0.0, "add": true, "when": &"all"},
			{"tex": &"mote", "col": Color(0.5, 0.3, 0.2, 0.126), "n": 10, "life": 7.0, "size": 3.5, "scale": Vector2(0.7, 1.3), "box": Vector3(14, 0.5, 14), "y": 0.7, "vel": Vector3(0.8, 0.0, 0.2), "spread": 15.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 6.0, "add": false, "when": &"all", "heavy": true},
		],
		"fog": Color(0.42, 0.3, 0.24), "fog_mix": 0.45, "fog_mul": 1.1,
		"bright": 0.98, "contrast": 1.07, "sat": 0.86,
		"lo": Color(0.016, 0.008, 0.004), "hi": Color(1.0, 0.94, 0.86),
		"glow": Color(1.0, 0.6, 0.3), "glow_mul": 1.1,
		"edge": Color(0.45, 0.22, 0.1, 0.4),
	},
	&"future_neon": {   # 네온 시가: 비는 장면(WeatherFx rain)이 늘 내리니 여기는 땅에 튀는 빗방울·하수구 김·네온빛 티끌(청록·자홍)
		"air": [
			{"tex": &"spark", "col": Color(0.75, 0.85, 1.0, 0.7), "n": 160, "life": 0.35, "size": 0.06, "scale": Vector2(0.5, 1.2), "box": Vector3(14, 0.05, 14), "y": 0.08, "vel": Vector3(0.0, 1.2, 0.0), "spread": 50.0, "jit": 0.5, "grav": 6.0, "turb": 0.0, "spin": 0.0, "add": true, "when": &"all"},
			{"tex": &"wisp", "col": Color(0.3, 0.55, 0.62, 0.16), "n": 10, "life": 8.0, "size": 4.0, "scale": Vector2(0.6, 1.2), "box": Vector3(14, 0.3, 14), "y": 0.4, "vel": Vector3(0.1, 0.45, 0.05), "spread": 15.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 4.0, "add": false, "when": &"all", "heavy": true},
			{"tex": &"spark", "col": Color(0.3, 1.0, 0.95, 0.85), "n": 50, "life": 6.0, "size": 0.06, "scale": Vector2(0.5, 1.2), "box": Vector3(15, 3, 15), "y": 2.5, "vel": Vector3(0.1, 0.1, 0.05), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.6, "spin": 0.0, "add": true, "when": &"all", "pulse": 2},
			{"tex": &"spark", "col": Color(1.0, 0.3, 0.85, 0.85), "n": 40, "life": 6.0, "size": 0.06, "scale": Vector2(0.5, 1.2), "box": Vector3(15, 3, 15), "y": 2.5, "vel": Vector3(0.1, 0.1, 0.05), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.6, "spin": 0.0, "add": true, "when": &"all", "pulse": 2},
		],
		"fog": Color(0.2, 0.2, 0.34), "fog_mix": 0.4, "fog_mul": 1.05,
		"bright": 0.98, "contrast": 1.08, "sat": 1.08,
		"lo": Color(0.006, 0.004, 0.022), "hi": Color(0.96, 0.98, 1.0),
		"glow": Color(0.6, 0.8, 1.0), "glow_mul": 1.2,
		"edge": Color(0.2, 0.3, 0.6, 0.4),
	},
	# ================= 그 밖 =================
	&"frontier": {   # 변경 땅: 마른 풀씨와 흙바람, 밤엔 반딧불 몇
		"air": [
			{"tex": &"dot", "col": Color(0.94, 0.86, 0.68, 0.72), "n": 280, "life": 5.0, "size": 0.06, "scale": Vector2(0.5, 1.4), "box": Vector3(17, 3, 17), "y": 2.0, "vel": Vector3(2.0, 0.15, 0.6), "spread": 15.0, "jit": 0.5, "grav": 0.0, "turb": 0.7, "spin": 0.0, "add": false, "when": &"all"},
			{"tex": &"leaf", "col": Color(0.86, 0.76, 0.5, 0.9), "n": 50, "life": 5.0, "size": 0.1, "scale": Vector2(0.5, 1.2), "box": Vector3(16, 2, 16), "y": 1.8, "vel": Vector3(2.4, 0.3, 0.7), "spread": 20.0, "jit": 0.5, "grav": 0.0, "turb": 1.0, "spin": 240.0, "add": false, "when": &"day"},
			{"tex": &"mote", "col": Color(0.8, 0.7, 0.52, 0.22), "n": 12, "life": 6.0, "size": 3.5, "scale": Vector2(0.7, 1.3), "box": Vector3(15, 0.4, 15), "y": 0.6, "vel": Vector3(2.2, 0.0, 0.6), "spread": 10.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 8.0, "add": false, "when": &"all", "heavy": true},
			{"tex": &"spark", "col": Color(0.9, 1.0, 0.5, 0.9), "n": 18, "life": 6.0, "size": 0.09, "scale": Vector2(0.7, 1.2), "box": Vector3(15, 1.5, 15), "y": 1.3, "vel": Vector3(0.2, 0.05, 0.05), "spread": 180.0, "jit": 0.8, "grav": 0.0, "turb": 0.7, "spin": 0.0, "add": true, "when": &"night", "pulse": 3},
		],
		"fog": Color(0.6, 0.5, 0.38), "fog_mix": 0.4, "fog_mul": 1.1,
		"bright": 1.01, "contrast": 1.03, "sat": 0.86,
		"lo": Color(0.016, 0.01, 0.004), "hi": Color(1.0, 0.96, 0.88),
		"glow": Color(1.0, 0.88, 0.62), "glow_mul": 1.0,
		"edge": Color(0.5, 0.38, 0.2, 0.32),
	},
	&"crypt": {   # 지하 무덤: 횃불빛에 뜬 따뜻한 먼지와 천장에서 듣는 물방울
		"air": [
			{"tex": &"dot", "col": Color(1.0, 0.78, 0.5, 0.6), "n": 120, "life": 9.0, "size": 0.045, "scale": Vector2(0.5, 1.4), "box": Vector3(10, 2.5, 10), "y": 2.0, "vel": Vector3(0.05, -0.02, 0.03), "spread": 180.0, "jit": 0.6, "grav": 0.0, "turb": 0.4, "spin": 0.0, "add": true, "when": &"all"},
			{"tex": &"drop", "col": Color(0.7, 0.78, 0.85, 0.6), "n": 22, "life": 1.0, "size": 0.1, "scale": Vector2(0.6, 1.2), "box": Vector3(10, 0.2, 10), "y": 4.0, "vel": Vector3(0.0, -3.0, 0.0), "spread": 0.0, "jit": 0.2, "grav": 6.0, "turb": 0.0, "spin": 0.0, "add": false, "when": &"all", "fixed": true},
			{"tex": &"wisp", "col": Color(0.5, 0.48, 0.45, 0.108), "n": 8, "life": 12.0, "size": 4.0, "scale": Vector2(0.7, 1.3), "box": Vector3(10, 0.3, 10), "y": 0.5, "vel": Vector3(0.1, 0.0, 0.05), "spread": 60.0, "jit": 0.4, "grav": 0.0, "turb": 0.0, "spin": 3.0, "add": false, "when": &"all", "heavy": true},
		],
		"fog": Color(0.05, 0.04, 0.035), "fog_mix": 0.4, "fog_mul": 1.1,
		"bright": 0.98, "contrast": 1.08, "sat": 0.9,
		"lo": Color(0.01, 0.006, 0.002), "hi": Color(1.0, 0.92, 0.8),
		"glow": Color(1.0, 0.62, 0.3), "glow_mul": 1.2,
		"edge": Color(0.3, 0.14, 0.04, 0.45),
	},
}


## 그 id의 표(없으면 기본).
static func get_look(id: StringName) -> Dictionary:
	return LOOKS.get(id, LOOKS[DEFAULT])


## 과거 구역 이름(PastLayout.region_of, 빈 글이면 옛 숲)의 바이옴 id.
static func past_id(region_name: String) -> StringName:
	return PAST_BY_NAME.get(region_name, &"past_forest")


const PAST_BY_NAME: Dictionary = {"거인의 뼈 들": &"past_bones", "수정 호수": &"past_lake", "잿불 능선": &"past_ember", "용의 산맥": &"past_dragon"}


## 미래 구역 자리(칸)의 바이옴 id(FutureLayout.OLD 안이면 옛 폐허).
static func future_id(at: Vector2) -> StringName:
	return &"future_ruin" if FutureLayout.OLD.has_point(at) else &"future_neon"
