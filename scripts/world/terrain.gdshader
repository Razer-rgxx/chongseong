shader_type spatial;
// 언덕의 땅. 풀(forrest_ground_01), 흙(forest_ground_04), 바위(lichen_rock) 사진 질감을 섞는다.
// 싸움터 안은 짓밟힌 흙, 밖은 풀, 가파른 비탈은 바위. 큰 얼룩 잡음으로 반복 무늬를 감춘다.

uniform sampler2D grass_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_r : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_r : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;

// 싸움터 사각형(m): x0, z0, x1, z1
uniform vec4 arena = vec4(0.0, 0.0, 68.0, 44.0);
// 질감 한 장이 덮는 길이(m)
uniform float tile = 3.5;
uniform float rock_tile = 7.0;
uniform vec3 grass_tint : source_color = vec3(0.62, 0.64, 0.56);
uniform vec3 dirt_tint : source_color = vec3(0.5, 0.47, 0.44);
uniform vec3 rock_tint : source_color = vec3(0.6, 0.6, 0.58);

// 구역 꾸밈(HillBuilder.ZONE_DRESS, HillDress.apply_zone이 바꾼다). 규칙과 무관한 그림 값이다.
// 오르는 길: x = path.x + path.y * sin(z * path.z + path.w). 남쪽에서 들어와 북쪽 오르막으로 나간다.
uniform vec4 path = vec4(34.0, 6.0, 0.08, 1.2);
uniform float rut_amt = 1.0;          // 바퀴 자국·흙길 진하기
uniform float moss_amt = 0.4;         // 싸움터 안 이끼 얼룩
uniform float scorch_amt = 1.0;       // 그을린 자리 진하기
uniform float scorch_seed = 0.0;      // 그을린 자리 배치(구역마다 다르게)
uniform float scorch_cell = 11.0;     // 이 크기(m) 칸마다 많아야 하나
uniform float snow_amt = 0.0;         // 평평한 곳 눈 얼룩(0~1)
uniform float snow_line = 900.0;      // 이 높이(m) 위 비탈은 눈
uniform float cold = 0.0;             // 찬빛(색을 빼고 푸르게)
uniform float rocky = 0.0;            // 바위가 드러난 땅(중턱부터)
uniform float damp = 0.0;             // 젖은 땅(어둡고 매끈하게)

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// 위에서 내려다 붙이는 질감(u는 +x, v는 +z)에 맞춘 접선
	TANGENT = normalize(cross(NORMAL, vec3(0.0, 0.0, 1.0)));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

// 같은 질감을 두 번(크기와 방향을 바꿔) 읽어 섞는다. 반복 무늬가 덜 보인다.
vec2 turn(vec2 uv) {
	return mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * uv * 0.43 + vec2(0.31, 0.77);
}
#define TWO(t, uv, k) mix(texture(t, uv), texture(t, turn(uv)), k)

void fragment() {
	vec2 uv = wpos.xz / tile;
	float m1 = texture(macro, wpos.xz / 70.0).r;
	float m2 = texture(macro, wpos.xz / 17.0 + vec2(0.37, 0.11)).r;
	float k = smoothstep(0.35, 0.65, m2);

	// 싸움터 밖으로의 거리(안이면 음수)
	vec2 q = max(arena.xy - wpos.xz, wpos.xz - arena.zw);
	float out_d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	float dirt_w = smoothstep(3.5, -2.5, out_d + (m2 - 0.5) * 7.0);
	// 싸움터 안에도 풀이 남은 자리, 밖에도 흙이 드러난 자리
	dirt_w = clamp(dirt_w - smoothstep(0.74, 0.88, m2) * 0.35 * step(out_d, 0.0), 0.0, 1.0);
	dirt_w = max(dirt_w, smoothstep(0.6, 0.75, m1) * 0.7 * step(0.0, out_d));

	float steep = 1.0 - clamp(wnrm.y, 0.0, 1.0);
	float rock_w = smoothstep(0.2, 0.42, steep + (m2 - 0.5) * 0.18);
	// 구역이 높을수록 바위가 드러난다(싸움터 안은 덜)
	float m4 = texture(macro, wpos.xz / 31.0 + vec2(0.13, 0.57)).r;
	rock_w = max(rock_w, smoothstep(1.0 - rocky, 1.12 - rocky, m4 * 0.7 + m2 * 0.4) * mix(0.55, 1.0, step(0.0, out_d)));

	vec3 ga = TWO(grass_a, uv, k).rgb * grass_tint;
	vec3 da = TWO(dirt_a, uv * 0.9, k).rgb * dirt_tint;
	vec3 gn = TWO(grass_n, uv, k).rgb;
	vec3 dn = TWO(dirt_n, uv * 0.9, k).rgb;
	float gr = TWO(grass_r, uv, k).r;
	float dr = TWO(dirt_r, uv * 0.9, k).r;

	// 바위는 세 방향에서 비춰 붙인다(비탈에서 늘어나지 않게)
	vec3 bw = pow(abs(wnrm), vec3(6.0));
	bw /= (bw.x + bw.y + bw.z);
	vec3 ra = (texture(rock_a, wpos.zy / rock_tile).rgb * bw.x
		+ texture(rock_a, wpos.xz / rock_tile).rgb * bw.y
		+ texture(rock_a, wpos.xy / rock_tile).rgb * bw.z) * rock_tint;
	vec3 rn = texture(rock_n, wpos.xz / rock_tile).rgb;

	vec3 alb = mix(ga, da, dirt_w);
	vec3 nm = mix(gn, dn, dirt_w);
	float rough = mix(gr, dr, dirt_w);
	alb = mix(alb, ra, rock_w);
	nm = mix(nm, mix(rn, vec3(0.5, 0.5, 1.0), bw.x + bw.z), rock_w);
	rough = mix(rough, 0.85, rock_w);

	// 오르는 흙길과 두 줄 바퀴 자국(싸움터 안과 북쪽 오르막)
	float pcx = path.x + path.y * sin(wpos.z * path.z + path.w);
	float pd = abs(wpos.x - pcx);
	float on_path = smoothstep(2.4, 1.3, pd + (m2 - 0.5) * 1.6) * rut_amt * (1.0 - rock_w);
	alb = mix(alb, da * vec3(1.08, 1.04, 1.0), on_path * 0.8);
	rough = mix(rough, 0.95, on_path * 0.5);
	float m3 = texture(macro, wpos.xz / 6.0 + vec2(0.71, 0.29)).r;
	float rut = smoothstep(0.24, 0.05, abs(pd - 0.78 + (m3 - 0.5) * 0.25)) * on_path * smoothstep(0.25, 0.5, m3);
	alb *= 1.0 - rut * 0.24;
	nm = mix(nm, vec3(0.5, 0.5, 1.0), rut * 0.6);
	rough = mix(rough, 0.6, rut * damp);

	// 이끼 얼룩: 싸움터 안 가장자리 쪽, 큰 잡음이 높은 자리
	float inner = clamp(-out_d, 0.0, 40.0);
	float moss = smoothstep(0.58, 0.74, m1 * 0.7 + m2 * 0.45) * moss_amt * (1.0 - on_path) * smoothstep(-6.0, 0.0, out_d + 2.0 - inner * 0.08);
	alb = mix(alb, ga * vec3(0.62, 0.78, 0.48), moss * 0.75);

	// 그을린 자리: 숯빛 가운데, 잿빛 테
	float burn = 0.0;
	float ash = 0.0;
	vec2 cell = floor(wpos.xz / scorch_cell);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cc = cell + vec2(float(i), float(j));
			vec3 h = fract(sin(vec3(dot(cc, vec2(127.1, 311.7)), dot(cc, vec2(269.5, 183.3)), dot(cc, vec2(419.2, 371.9))) + scorch_seed) * 43758.5453);
			if (h.z > 0.42) { continue; }
			vec2 sc = (cc + 0.2 + h.xy * 0.6) * scorch_cell;
			float rad = 1.6 + 2.4 * fract(h.z * 7.13);
			float d = length(wpos.xz - sc) / rad + (m3 - 0.5) * 0.45;
			burn = max(burn, smoothstep(1.0, 0.3, d));
			ash = max(ash, smoothstep(1.3, 0.95, d) * smoothstep(0.6, 0.95, d));
		}
	}
	// 싸움터 안과 가장자리에만
	float near = smoothstep(8.0, 2.0, out_d);
	burn *= near;
	ash *= near;
	burn *= scorch_amt;
	ash *= scorch_amt;
	alb = mix(alb, vec3(0.035, 0.03, 0.028), burn * 0.85);
	alb = mix(alb, vec3(0.3, 0.29, 0.27), ash * 0.35);
	rough = mix(rough, 1.0, burn);

	// 젖은 땅
	alb *= 1.0 - damp * 0.18;
	rough = mix(rough, rough * 0.7, damp);

	// 큰 얼룩: 밝기를 조금씩 흔든다
	alb *= 0.86 + 0.24 * m1;

	// 눈: 높은 비탈과(높이) 평평한 곳의 얼룩(잡음). 가파르면 바위가 드러난다.
	float flat_n = smoothstep(0.55, 0.85, wnrm.y);
	float hi = smoothstep(snow_line - 8.0, snow_line + 14.0, wpos.y + (m1 - 0.5) * 30.0);
	float patch = smoothstep(1.0 - snow_amt, 1.0 - snow_amt + 0.12, m1 * 0.45 + m2 * 0.35 + m3 * 0.3) * (1.0 - on_path * 0.7);
	patch *= mix(0.55, 1.0, step(0.0, out_d));   // 싸움터 안은 짓밟혀 덜 쌓였다
	float snow = clamp(max(hi * mix(0.35, 1.0, flat_n), patch * flat_n), 0.0, 1.0);
	vec3 snow_c = vec3(0.56, 0.58, 0.62) * (0.85 + 0.2 * m3);
	alb = mix(alb, snow_c, snow);
	nm = mix(nm, vec3(0.5, 0.5, 1.0), snow * 0.7);
	rough = mix(rough, 0.72, snow);

	// 찬빛: 색을 빼고 조금 푸르게
	float l = dot(alb, vec3(0.299, 0.587, 0.114));
	alb = mix(alb, vec3(l) * vec3(0.92, 0.97, 1.08), cold * 0.6);

	ALBEDO = alb;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = clamp(rough, 0.55, 1.0);
	SPECULAR = 0.35;
}
