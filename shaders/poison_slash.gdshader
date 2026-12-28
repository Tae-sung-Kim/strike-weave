shader_type canvas_item;
// 독 베기: 울퉁불퉁한 끈적한 띠에서 바깥으로 독이 방울져 늘어진다(progress가 오를수록 길게). 띠 안에는 거품이 떠 있다.
// 위치 = 로컬 위치 ÷ radius(중심 0, 호 1), 각도 ÷ half_angle(양 끝 ±1). radius·half_angle·progress·intensity는 SkillEffects가 넣는다.

uniform float radius = 24.0;
uniform float half_angle = 0.5236;
uniform float progress = 0.0;
uniform float intensity = 1.0;
// 진하기(무기 강화 단계). 노드 modulate는 이 셰이더에 먹지 않는다.
uniform float opacity = 1.0;
uniform float band_radius = 0.58;
uniform float band_width = 0.17;
// 늘어지는 줄기 하나의 각도 폭(라디안).
uniform float drip_angle = 0.21;
uniform vec4 light_color : source_color = vec4(0.88, 1.0, 0.42, 1.0);
uniform vec4 mid_color : source_color = vec4(0.42, 0.78, 0.14, 1.0);
uniform vec4 dark_color : source_color = vec4(0.13, 0.32, 0.1, 1.0);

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
	float lump = sin(a * 17.0 + TIME * 3.0) * 0.022 + sin(a * 29.0 - TIME * 4.0) * 0.014;
	float width = max(band_width * taper, 0.001);
	float d = (abs(r - band_radius) - lump * taper) / width;
	// 띠에서 늘어지는 줄기와 끝 방울.
	float cell = floor(a / drip_angle);
	float mid_a = (cell + 0.5) * drip_angle;
	float mid_an = clamp(mid_a / half_angle, -1.0, 1.0);
	float rnd = hash(cell + 19.0);
	float reach = band_radius + (0.14 + 0.26 * rnd) * (0.45 + 0.55 * progress) * (1.0 - mid_an * mid_an);
	float x = abs(a - mid_a) * r;
	float stem = step(band_radius, r) * step(r, reach) * step(x, mix(0.075, 0.026, smoothstep(band_radius, reach, r)));
	float blob = length(vec2(x, r - reach)) / (0.05 + 0.02 * rnd);
	float drop = step(blob, 1.0) * step(0.05, 1.0 - mid_an * mid_an);
	float shape = max(max(step(d, 1.0), stem), drop);
	vec3 col = mix(mid_color.rgb, dark_color.rgb, smoothstep(0.1, 0.95, d) * (1.0 - max(stem, drop)));
	// 바깥 쪽 윤기.
	col = mix(col, light_color.rgb, (1.0 - smoothstep(0.0, 0.12, abs(r - band_radius - width * 0.45))) * taper * 0.75);
	col = mix(col, light_color.rgb, drop * step(blob, 0.5));
	// 거품.
	vec2 g = vec2(a * 5.5, r * 7.0 - TIME * 0.8);
	vec2 f = fract(g) - 0.5;
	float b = length(f) / (0.16 + 0.22 * hash(floor(g.x) + floor(g.y) * 37.0));
	col = mix(col, light_color.rgb, step(b, 1.0) * step(0.62, b) * step(d, 0.9));
	COLOR = vec4(col * intensity, (shape * 0.92) * opacity);
}
