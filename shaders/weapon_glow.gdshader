// 무기 빛. glow_amount 0 = 원래 색. 날 전체가 은은하게 밝아지고, 밝은 띠가 손잡이 → 끝으로 쓸고 지나간다.
// Polygon2D는 텍스처·UV가 없어 vertex()의 로컬 좌표(x = 무기 길이 방향)로 위치를 잰다.
shader_type canvas_item;

uniform float glow_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0);
// 초당 지나가는 횟수.
uniform float sweep_speed = 0.67;
// 띠 반폭(날 길이 비율).
uniform float sweep_width = 0.15;
// 은은한 밝기(띠 밖).
uniform float base_glow = 0.1;
// 날이 시작·끝나는 로컬 x.
uniform float blade_start = 9.0;
uniform float blade_end = 28.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	float t = clamp((local_pos.x - blade_start) / (blade_end - blade_start), 0.0, 1.0);
	// 띠가 날 밖(-0.2 ~ 1.2)까지 움직여 양 끝에서 자연스럽게 나타나고 사라진다.
	float center = fract(TIME * sweep_speed) * 1.4 - 0.2;
	float band = (1.0 - smoothstep(0.0, sweep_width, abs(t - center))) * step(blade_start, local_pos.x);
	vec3 rgb = base.rgb + glow_color.rgb * glow_amount * (base_glow + band);
	COLOR = vec4(min(rgb, vec3(1.0)), base.a);
}
