shader_type canvas_item;
// 고르기 창 뒤 화면을 흐리고 어둡게(2026-11-28, 영상의 카드 뒤 배경): 카드에 눈이 모이게.
// 밉맵 없이 세 고리 24번 + 가운데를 섞는 흐림이라 호환 렌더러·웹에서도 돈다. dim은 0(그대로)~1(다 어둡게, 열 때 0에서 올린다).
// 2026-11-30 "배경 흐림 넣어": 흐림 반지름 7 → 16, 가장자리를 더 어둡게(vignette) 해서 가운데 카드로 눈이 모이게.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float radius = 16.0;     // 흐림 반지름(화소)
uniform float dim : hint_range(0.0, 1.0) = 1.0;
uniform float darkness = 0.62;   // dim 1일 때 어둡게 할 몫
uniform float vignette = 0.35;   // 가장자리를 더 어둡게 할 몫

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * radius * dim;
	vec3 sum = texture(screen_tex, SCREEN_UV).rgb;
	float n = 1.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398 + 0.39;
		vec2 d = vec2(cos(a), sin(a));
		sum += texture(screen_tex, SCREEN_UV + d * px * 0.35).rgb;
		sum += texture(screen_tex, SCREEN_UV + vec2(d.x * 1.2, d.y * 0.8) * px * 0.7).rgb;
		sum += texture(screen_tex, SCREEN_UV + vec2(d.x * 1.3, d.y * 0.75) * px).rgb;   // 가로로 조금 더 번지게
		n += 3.0;
	}
	vec3 c = sum / n;
	float r = length((SCREEN_UV - 0.5) * vec2(1.3, 1.0));
	float v = smoothstep(0.25, 0.85, r) * vignette * dim;
	COLOR = vec4(c * (1.0 - darkness * dim) * (1.0 - v), 1.0);
}
