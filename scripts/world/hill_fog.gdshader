shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// 안개 띠(HillDress._fog_band): 싸움터 둘레를 감싸는 낮은 안개 판. 싸움터 위(hole)는 비우고 멀수록 엷어진다.

uniform float strength = 0.6;
uniform vec4 hole = vec4(34.0, 22.0, 40.0, 28.0);   // 가운데 x, z, 반너비, 반깊이(m)
uniform vec3 fog_color : source_color = vec3(0.66, 0.68, 0.7);

varying vec3 wpos;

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
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = abs(wpos.xz - hole.xy) - hole.zw;
	float out_d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	float ring = smoothstep(0.0, 18.0, out_d) * (1.0 - smoothstep(160.0, 330.0, out_d));
	vec2 drift = vec2(TIME * 0.6, TIME * 0.25);
	float n = vnoise((wpos.xz + drift) / 22.0) * 0.65 + vnoise((wpos.xz - drift * 0.7) / 7.0) * 0.35;
	float a = ring * smoothstep(0.3, 0.75, n) * strength;
	// 카메라 가까이에서는 엷게(판이 눈앞을 가리지 않게)
	a *= smoothstep(2.0, 14.0, length(wpos - CAMERA_POSITION_WORLD));
	ALBEDO = fog_color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = clamp(a, 0.0, 0.85);
}
