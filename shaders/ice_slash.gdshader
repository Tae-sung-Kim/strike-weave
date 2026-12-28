shader_type canvas_item;
// 얼음 베기: 호를 따라 각진 결정이 늘어선 초승달. 결정마다 길이가 다르고 한쪽 면은 밝고 한쪽 면은 어둡다(깎인 면).
// progress가 오르면 결정 사이가 벌어지고 바깥으로 밀려나며 깨진다.
// 위치 = 로컬 위치 ÷ radius(중심 0, 호 1), 각도 ÷ half_angle(양 끝 ±1). radius·half_angle·progress·intensity는 SkillEffects가 넣는다.

uniform float radius = 24.0;
uniform float half_angle = 0.5236;
// 0 = 막 휘두름, 1 = 다 깨짐.
uniform float progress = 0.0;
uniform float intensity = 1.0;
// 진하기(무기 강화 단계). 노드 modulate는 이 셰이더에 먹지 않는다.
uniform float opacity = 1.0;
// 결정이 시작하는 반지름과 결정 하나의 각도 폭(라디안).
uniform float band_radius = 0.5;
uniform float shard_angle = 0.17;
uniform vec4 light_color : source_color = vec4(0.95, 1.0, 1.0, 1.0);
uniform vec4 mid_color : source_color = vec4(0.5, 0.85, 1.0, 1.0);
uniform vec4 dark_color : source_color = vec4(0.16, 0.42, 0.8, 1.0);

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
	float cell = a / shard_angle;
	float id = floor(cell);
	// 결정 안에서 가로 위치 -1~1.
	float x = fract(cell) * 2.0 - 1.0;
	float an = clamp((id + 0.5) * shard_angle / half_angle, -1.0, 1.0);
	float taper = 1.0 - an * an;
	float rnd = hash(id + 41.0);
	float push = progress * progress * (0.05 + 0.1 * rnd);
	float inner = band_radius + push - 0.12 * taper * hash(id + 7.0);
	float len = max((1.0 - band_radius) * (0.42 + 0.4 * rnd) * taper, 0.001);
	// 뿌리 0 → 끝 1.
	float t = (r - inner) / len;
	// 가운데가 가장 넓고 양 끝이 뾰족한 결정. 깨질수록 폭이 준다.
	float half_width = min(t * 4.0, (1.0 - t) * 1.35) * (1.0 - 0.6 * progress);
	float shape = step(0.0, t) * step(t, 1.0) * step(abs(x), min(half_width, 0.96));
	vec3 col = x < 0.15 ? mix(light_color.rgb, mid_color.rgb, t) : mix(mid_color.rgb, dark_color.rgb, t);
	// 깎인 면 사이의 밝은 모서리.
	col = mix(col, light_color.rgb, 1.0 - smoothstep(0.05, 0.16, abs(x - 0.15)));
	COLOR = vec4(col * intensity, (shape * 0.95) * opacity);
}
