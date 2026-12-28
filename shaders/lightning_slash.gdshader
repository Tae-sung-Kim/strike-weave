shader_type canvas_item;
render_mode blend_add;
// 번개 베기: 호를 따라 지그재그로 달리는 굵은 줄기 하나와, 거기서 바깥으로 갈라지는 가는 가지들. 모양이 flicker_rate로 툭툭 바뀐다.
// 위치 = 로컬 위치 ÷ radius(중심 0, 호 1), 각도 ÷ half_angle(양 끝 ±1). radius·half_angle·intensity는 SkillEffects가 넣는다.

uniform float radius = 24.0;
uniform float half_angle = 0.5236;
uniform float intensity = 1.0;
// 진하기(무기 강화 단계). 노드 modulate는 이 셰이더에 먹지 않는다.
uniform float opacity = 1.0;
uniform float band_radius = 0.68;
// 지그재그 폭(반지름 비율)과 한 마디의 각도(라디안).
uniform float jag = 0.13;
uniform float jag_angle = 0.14;
uniform float branch_angle = 0.4;
// 줄기 굵기(반지름 비율).
uniform float thickness = 0.028;
uniform float flicker_rate = 18.0;
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 0.92, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.82, 0.2, 1.0);

varying vec2 local_pos;

float hash(float n) {
	return fract(sin(n * 12.9898) * 4375.5453);
}

// 꺾인 선: 정수마다 무작위 값(-1~1)을 곧게 잇는다.
float zigzag(float x, float seed) {
	float i = floor(x);
	return mix(hash(i + seed), hash(i + 1.0 + seed), x - i) * 2.0 - 1.0;
}

void vertex() {
	local_pos = VERTEX / radius;
}

void fragment() {
	float r = length(local_pos);
	float a = atan(local_pos.y, local_pos.x);
	float an = clamp(a / half_angle, -1.0, 1.0);
	float taper = 1.0 - an * an;
	float seed = mod(floor(TIME * flicker_rate), 64.0) * 17.0 + 200.0;
	float path = band_radius + zigzag(a / jag_angle, seed) * jag;
	float d = abs(r - path);
	float glow = exp(-d / (thickness * 2.6)) * 0.7;
	float core = 1.0 - smoothstep(thickness * 0.6, thickness * 1.3, d);
	// 가지: 각도 칸마다 하나씩, 줄기에서 호 바깥까지 비틀리며 뻗는다.
	float cell = floor(a / branch_angle);
	float mid = (cell + 0.3 + 0.4 * hash(cell + seed)) * branch_angle;
	float reach = 1.0 - 0.3 * hash(cell + seed + 9.0);
	float bend = zigzag(r * 9.0, seed + cell * 5.0) * 0.07;
	float bd = abs((a - mid) * r - bend);
	float on_branch = step(path, r) * (1.0 - smoothstep(reach - 0.1, reach, r));
	glow = max(glow, exp(-bd / (thickness * 1.8)) * 0.55 * on_branch);
	core = max(core, (1.0 - smoothstep(thickness * 0.3, thickness * 0.8, bd)) * on_branch);
	float fade = smoothstep(0.0, 0.25, taper) * (1.0 - smoothstep(0.92, 1.0, r));
	vec3 col = glow_color.rgb * glow + core_color.rgb * core;
	COLOR = vec4(col * intensity, (clamp(max(glow, core), 0.0, 1.0) * fade) * opacity);
}
