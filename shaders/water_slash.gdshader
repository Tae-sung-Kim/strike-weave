shader_type canvas_item;
// 물 베기: 호를 따라 밀려 나가는 파도. 안쪽은 투명하고 바깥 물마루로 갈수록 진하며, 끝에 흰 거품과 튀는 물방울이 있다.
// 위치 = 로컬 위치 ÷ radius(중심 0, 호 1), 각도 ÷ half_angle(양 끝 ±1). radius·half_angle·progress·intensity는 SkillEffects가 넣는다.

uniform float radius = 24.0;
uniform float half_angle = 0.5236;
uniform float progress = 0.0;
uniform float intensity = 1.0;
// 진하기(무기 강화 단계). 노드 modulate는 이 셰이더에 먹지 않는다.
uniform float opacity = 1.0;
// 물마루 위치와 물결 두께(반지름 비율).
uniform float crest = 0.8;
uniform float body = 0.4;
uniform vec4 foam_color : source_color = vec4(0.95, 1.0, 1.0, 1.0);
uniform vec4 mid_color : source_color = vec4(0.25, 0.68, 1.0, 1.0);
uniform vec4 deep_color : source_color = vec4(0.06, 0.26, 0.78, 1.0);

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
	float wave = sin(a * 13.0 - TIME * 14.0) * 0.03 + sin(a * 23.0 + TIME * 9.0) * 0.018;
	float top = crest + (0.06 * progress + wave) * taper;
	float thick = max(body * taper, 0.001);
	// 안쪽 0 → 물마루 1.
	float t = (r - (top - thick)) / thick;
	float inside = step(0.0, t) * step(t, 1.0);
	vec3 col = mix(deep_color.rgb, mid_color.rgb, smoothstep(0.1, 0.8, t));
	// 물살 줄무늬.
	float stream = smoothstep(0.72, 0.95, sin(r * 46.0 + sin(a * 7.0) * 2.0 - TIME * 16.0) * 0.5 + 0.5);
	col = mix(col, foam_color.rgb, stream * 0.45 * smoothstep(0.2, 0.7, t));
	float foam = smoothstep(0.8, 0.88, t + 0.05 * sin(a * 31.0 + TIME * 11.0));
	col = mix(col, foam_color.rgb, foam);
	float shape = inside * smoothstep(0.0, 0.45, t);
	// 물마루 밖으로 튀는 물방울.
	float cell = floor(a / 0.13);
	float rnd = hash(cell + 31.0);
	float drop_r = top + 0.03 + (0.05 + 0.16 * rnd) * progress;
	vec2 to_drop = vec2((a - (cell + 0.5) * 0.13) * r, r - drop_r);
	float drop = step(length(to_drop), 0.034 * (1.0 - 0.5 * progress)) * step(0.45, rnd) * step(0.12, taper);
	col = mix(col, foam_color.rgb, drop);
	COLOR = vec4(col * intensity, (max(shape, drop) * 0.92) * opacity);
}
