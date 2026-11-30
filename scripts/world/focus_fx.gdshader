shader_type canvas_item;
// 화면 집중(2026-11-30 사용자): 가장자리가 어두워지며 조여 들고, 만화식 집중선이 한 점(center)으로 모인다.
// amount 0이면 아무것도 안 그린다. 선은 step_t가 바뀔 때마다 새로 흩어져 떨린다.

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec2 center = vec2(0.5, 0.5);
uniform float aspect = 1.777;
uniform float step_t = 0.0;
uniform float lines = 90.0;
uniform vec4 line_color : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform vec4 dark_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

float hash(float n) { return fract(sin(n * 12.9898 + 78.233) * 43758.5453); }

void fragment() {
	if (amount <= 0.001) {
		discard;
	}
	vec2 d = SCREEN_UV - center;
	d.x *= aspect;
	float r = length(d);
	float ang = atan(d.y, d.x) / 6.2831853 + 0.5;
	// 1. 조여 드는 어둠: 집중할수록 안쪽 원이 작아진다
	float inner = mix(0.9, 0.22, amount);
	float vig = smoothstep(inner, inner + 0.5, r) * amount;
	// 2. 집중선: 각도를 칸으로 나눠 칸마다 있거나 없거나, 굵기도 칸마다
	float cell = floor(ang * lines);
	float f = fract(ang * lines);
	float h = hash(cell + step_t * 7.13);
	float on = step(0.55, h);
	float w = mix(0.08, 0.32, hash(cell * 3.1 + step_t));
	float thin = smoothstep(0.5 - w, 0.5, f) * (1.0 - smoothstep(0.5, 0.5 + w, f));
	float start = mix(0.75, 0.32, amount) + hash(cell + step_t * 3.7) * 0.12;   // 선이 시작하는 거리(안쪽 끝이 들쭉날쭉)
	float reach = smoothstep(start, start + 0.18, r);
	float ln = on * thin * reach * amount;
	float a = max(vig * 0.94, ln * 0.85);
	vec3 col = mix(dark_color.rgb, line_color.rgb, ln / max(a, 0.001) * 0.85);
	COLOR = vec4(col, a);
}
