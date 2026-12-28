shader_type canvas_item;
// 땅 베기: 호를 따라 솟는 각진 바위 조각 두 줄과 흙먼지. progress가 오르면 조각이 바깥으로 튀며 작아진다.
// 위치 = 로컬 위치 ÷ radius(중심 0, 호 1), 각도 ÷ half_angle(양 끝 ±1). radius·half_angle·progress·intensity는 SkillEffects가 넣는다.

uniform float radius = 24.0;
uniform float half_angle = 0.5236;
uniform float progress = 0.0;
uniform float intensity = 1.0;
// 진하기(무기 강화 단계). 노드 modulate는 이 셰이더에 먹지 않는다.
uniform float opacity = 1.0;
// 바위가 시작하는 반지름, 한 줄 높이, 조각 하나의 각도 폭(라디안).
uniform float band_radius = 0.48;
uniform float row_height = 0.23;
uniform float rock_angle = 0.25;
uniform vec4 light_color : source_color = vec4(0.95, 0.78, 0.5, 1.0);
uniform vec4 mid_color : source_color = vec4(0.66, 0.44, 0.22, 1.0);
uniform vec4 dark_color : source_color = vec4(0.3, 0.17, 0.08, 1.0);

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
	float pr = r - progress * progress * 0.1;
	float row = floor((pr - band_radius) / row_height);
	float shift = row * 0.5;
	float cell = floor(a / rock_angle + shift);
	float id = cell + row * 57.0;
	float rnd = hash(id + 13.0);
	vec2 q = vec2(fract(a / rock_angle + shift), fract((pr - band_radius) / row_height)) * 2.0 - 1.0;
	float center_an = clamp((cell - shift + 0.5) * rock_angle / half_angle, -1.0, 1.0);
	float grow = (1.0 - center_an * center_an) * (0.72 + 0.4 * rnd) * (1.0 - 0.45 * progress);
	q /= max(grow, 0.001);
	// 비스듬히 잘린 육각 바위.
	float edge = max(abs(q.x + q.y * (rnd - 0.5) * 0.5), abs(q.y) * 0.75 + abs(q.x) * 0.5);
	float rock = step(edge, 0.92) * step(0.0, row) * step(row, 1.0);
	vec3 col = mix(light_color.rgb, mid_color.rgb, smoothstep(-0.7, 0.2, q.x - q.y * 0.8));
	col = mix(col, dark_color.rgb, smoothstep(0.25, 0.4, q.x - q.y * 0.8));
	col = mix(col, dark_color.rgb * 0.6, smoothstep(0.76, 0.84, edge));
	// 바위 뒤 흙먼지.
	float dust = smoothstep(0.35, 0.6, r) * (1.0 - smoothstep(0.8, 1.0, r)) * taper * 0.45;
	col = mix(mid_color.rgb, col, rock);
	COLOR = vec4(col * intensity, (max(rock, dust)) * opacity);
}
