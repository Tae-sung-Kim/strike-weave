shader_type canvas_item;
render_mode blend_add;
// 바람 베기: 서로 다른 반지름의 가는 바람 줄기 여섯이 호를 따라 앞뒤로 어긋나며 흐른다. 양 끝이 뾰족하고 가운데가 밝다.
// 위치 = 로컬 위치 ÷ radius(중심 0, 호 1), 각도 ÷ half_angle(양 끝 ±1). radius·half_angle·progress·intensity는 SkillEffects가 넣는다.

uniform float radius = 24.0;
uniform float half_angle = 0.5236;
uniform float progress = 0.0;
uniform float intensity = 1.0;
// 진하기(무기 강화 단계). 노드 modulate는 이 셰이더에 먹지 않는다.
uniform float opacity = 1.0;
// 가장 안쪽 줄기 반지름과 줄기 사이 간격, 줄기 굵기(반지름 비율).
uniform float band_radius = 0.42;
uniform float gap = 0.105;
uniform float thickness = 0.03;
uniform vec4 core_color : source_color = vec4(0.95, 1.0, 0.97, 1.0);
uniform vec4 glow_color : source_color = vec4(0.25, 0.9, 0.6, 1.0);

varying vec2 local_pos;

float hash(float n) {
	return fract(sin(n * 12.9898) * 4375.5453);
}

void vertex() {
	local_pos = VERTEX / radius;
}

void fragment() {
	float r = length(local_pos);
	float a = atan(local_pos.y, local_pos.x);
	float an = clamp(a / half_angle, -1.0, 1.0);
	float taper = 1.0 - an * an;
	vec3 col = vec3(0.0);
	float alpha = 0.0;
	for (int i = 0; i < 6; i++) {
		float n = float(i);
		float rnd = hash(n + 3.0);
		// 줄기마다 놓인 자리와 길이가 다르고, 휘두를수록 앞으로 흐른다.
		float center = (rnd - 0.5) * 0.9 + (progress - 0.4) * (0.35 + 0.5 * hash(n + 11.0));
		float span = 0.55 + 0.45 * hash(n + 23.0);
		float u = clamp((an - center) / span, -1.0, 1.0);
		float line_taper = (1.0 - u * u) * smoothstep(0.0, 0.2, taper);
		float path = band_radius + gap * n + 0.05 * sin(a * 2.6 + n * 1.9 + progress * 2.0);
		float d = abs(r - path) / max(thickness * line_taper, 0.0005);
		float core = (1.0 - smoothstep(0.5, 1.0, d)) * line_taper;
		float glow = exp(-d * 0.7) * 0.55 * line_taper;
		col = max(col, core_color.rgb * core + glow_color.rgb * glow);
		alpha = max(alpha, max(core, glow));
	}
	alpha *= 1.0 - smoothstep(0.96, 1.0, r);
	COLOR = vec4(col * intensity, alpha * opacity);
}
