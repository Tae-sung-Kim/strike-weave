shader_type canvas_item;
render_mode blend_add;
// 불꽃 베기: 부채꼴 면이 아니라 호를 따라 초승달 모양 불 띠(양 끝이 가늘어짐)를 그리고,
// 띠에서 바깥으로 불 혀가 노이즈로 날름거리며 뻗는다(끝은 조각조각 흩어짐). 뿌리(띠)가 가장 뜨겁고(흰·노랑) 끝은 주황 → 빨강.
// 위치 = 로컬 위치 ÷ radius(중심 0, 부채꼴 호 1). 각도는 ÷ half_angle(가운데 0, 양 끝 ±1). 둘 다 SkillEffects가 넣는다.
// 더하기 블렌드라 어두운 바닥에서 스스로 빛난다. COLOR를 직접 정하므로 노드 modulate(사라짐)는 먹지 않는다.

uniform sampler2D noise : repeat_enable, filter_linear;
// 부채꼴 반지름(px)과 반각(라디안).
uniform float radius = 24.0;
uniform float half_angle = 0.5236;
// 불 띠 위치(반지름 비율)와 안쪽 두께. 바깥쪽은 불 혀가 호(1)까지 뻗는다.
uniform float band_radius = 0.6;
uniform float band_inner = 0.16;
// 불 혀 길이: 최소 + 노이즈 몫(띠에서 호까지 거리 비율).
uniform float tongue_min = 0.3;
uniform float tongue_noise = 0.9;
// 불 혀 끝이 조각나는 정도(0 = 안 끊김).
uniform float breakup = 0.4;
// 노이즈 크기(각도 방향, 반지름 방향). 클수록 불 혀가 잘게 갈라진다.
uniform vec2 noise_scale = vec2(1.2, 1.1);
// 불길이 바깥으로 흐르는 속도.
uniform float speed = 1.8;
uniform float intensity = 1.0;
// 진하기(무기 강화 단계). 노드 modulate는 이 셰이더에 먹지 않는다.
uniform float opacity = 1.0;
uniform vec4 core_color : source_color = vec4(1.0, 0.97, 0.75, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.58, 0.12, 1.0);
uniform vec4 outer_color : source_color = vec4(0.75, 0.1, 0.03, 1.0);

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX / radius;
}

void fragment() {
	float r = length(local_pos);
	float a = atan(local_pos.y, local_pos.x);
	float an = clamp(a / half_angle, -1.0, 1.0);
	// 양 끝으로 갈수록 가늘게(초승달).
	float taper = 1.0 - an * an;
	float n1 = texture(noise, vec2(a * noise_scale.x, r * noise_scale.y - TIME * speed)).r;
	float n2 = texture(noise, vec2(a * noise_scale.x * 2.3 + 0.37, r * noise_scale.y * 2.1 - TIME * speed * 1.7)).r;
	float flame = n1 * 0.65 + n2 * 0.35;
	float d = r - band_radius;
	float outer_len = max((1.0 - band_radius) * (tongue_min + tongue_noise * flame) * taper, 0.001);
	float inner_len = max(band_inner * taper, 0.001);
	float len = d >= 0.0 ? outer_len : inner_len;
	float t = abs(d) / len;
	float shape = 1.0 - smoothstep(0.6, 1.0, t);
	// 뿌리(띠)는 1, 불 혀 끝·안쪽 가장자리는 0.
	float heat = clamp(1.0 - t, 0.0, 1.0);
	// 식은 곳(끝)일수록 노이즈 구멍이 나 조각조각 흩어진다.
	shape *= smoothstep(0.0, 0.2, n2 - (1.0 - heat) * breakup);
	vec3 col = mix(outer_color.rgb, mid_color.rgb, smoothstep(0.0, 0.5, heat));
	col = mix(col, core_color.rgb, smoothstep(0.65, 0.95, heat));
	COLOR = vec4(col * intensity, shape * opacity);
}
