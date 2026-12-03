shader_type spatial;
render_mode cull_disabled;
// 언덕 둘레의 해진 깃발(HillDress._banner). 아래 끝이 들쭉날쭉 찢기고 구멍이 났다. 바람에 조금 흔들린다.
// UV.y: 0 = 위(가로대), 1 = 아래 끝.

uniform vec3 cloth : source_color = vec3(0.28, 0.06, 0.05);
uniform float seed = 0.0;
uniform float wind = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float hang = UV.y;
	float t = TIME * 1.4 + seed * 6.28;
	VERTEX.z += sin(t + UV.y * 3.0 + UV.x * 2.2) * 0.13 * hang * wind;
	VERTEX.x += sin(t * 0.7 + UV.y * 2.0) * 0.04 * hang * wind;
}

void fragment() {
	float n = vnoise(UV * vec2(7.0, 11.0) + seed * 13.0);
	float n2 = vnoise(UV * vec2(23.0, 31.0) + seed * 5.0);
	float edge = 0.62 + 0.3 * vnoise(vec2(UV.x * 8.0 + seed * 7.0, seed * 3.0));
	if (UV.y > edge) {
		discard;
	}
	if (n * 0.7 + n2 * 0.4 > 0.86 && UV.y > 0.18) {
		discard;
	}
	vec3 c = cloth * (0.6 + 0.55 * n) * mix(1.0, 0.5, UV.y);
	float stripe = step(abs(UV.x - 0.5), 0.08);
	c = mix(c, vec3(0.32, 0.27, 0.17), stripe * 0.55);
	c *= 0.75 + 0.35 * n2;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	BACKLIGHT = c * 0.4;
}
