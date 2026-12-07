shader_type canvas_item;
render_mode blend_add;
// 불꽃 베기: 부채꼴(로컬 위치 ÷ radius = 중심 0, 바깥 호 1)의 바깥 가장자리가 노이즈로 날름거리며 바깥쪽으로 흐른다.
// 더하기 블렌드라 어두운 바닥에서 스스로 빛난다. 날 끝(바깥)이 가장 뜨겁고(노랑·흰), 안쪽으로 주황 → 진한 빨강, 중심 근처는 비운다.
// 사라짐은 노드 modulate가 셰이더 뒤에 곱해지므로 COLOR.a를 또 곱하지 않는다.

uniform sampler2D noise : repeat_enable, filter_linear;
// 부채꼴 반지름(px). SkillEffects가 쓸 때마다 넣는다.
uniform float radius = 24.0;
// 노이즈 크기(각도 방향, 반지름 방향). 클수록 불길이 잘게 갈라진다.
uniform vec2 noise_scale = vec2(0.8, 0.9);
// 불길이 바깥으로 흐르는 속도.
uniform float speed = 1.6;
// 가장자리가 패이는 깊이(0~1, 반지름 비율).
uniform float edge_jag = 0.45;
// 중심 쪽 비우는 범위(반지름 비율).
uniform float inner_fade = 0.3;
// 밝기 배율(더하기 블렌드라 1보다 크면 하얗게 바랜다).
uniform float intensity = 1.0;
uniform vec4 core_color : source_color = vec4(1.0, 0.97, 0.7, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.55, 0.12, 1.0);
uniform vec4 outer_color : source_color = vec4(0.7, 0.08, 0.03, 1.0);

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX / radius;
}

void fragment() {
	float r = length(local_pos);
	float a = atan(local_pos.y, local_pos.x);
	float n = texture(noise, vec2(a * noise_scale.x, r * noise_scale.y - TIME * speed)).r;
	float edge = 1.0 - edge_jag * n;
	float shape = smoothstep(edge, edge - 0.05, r) * smoothstep(inner_fade * n, inner_fade * n + 0.2, r);
	float heat = clamp(r / edge, 0.0, 1.0);
	vec3 col = mix(outer_color.rgb, mid_color.rgb, smoothstep(0.1, 0.55, heat));
	col = mix(col, core_color.rgb, smoothstep(0.75, 0.97, heat));
	COLOR = vec4(col * intensity, shape);
}
