shader_type canvas_item;
// 날에만 검 빛깔을 입힌다. 밝은 칸일수록 색이 진하게(빛나는 날), 어두운 칸은 거의 그대로.
uniform vec4 tint : source_color = vec4(0.6, 0.85, 1.0, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float k = smoothstep(0.35, 0.95, l) * 0.75;
	COLOR = vec4(mix(c.rgb, c.rgb * tint.rgb * 1.25, k), c.a);
}
