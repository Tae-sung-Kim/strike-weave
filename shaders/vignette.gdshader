// 화면 가장자리를 어둡게(비네트). 화면 전체 ColorRect에 쓴다.
shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.02, 1.0);
// 어두워지기 시작하는 거리와 가장 어두운 거리(가운데 0 ~ 모서리 약 0.7), 최대 진하기.
uniform float inner = 0.35;
uniform float outer = 0.8;
uniform float strength = 0.55;
// 가로 보정(화면 가로÷세로 × 둥글기). 640x360 기준.
uniform float aspect = 1.333;

void fragment() {
	vec2 d = UV - 0.5;
	d.x *= aspect;
	float k = smoothstep(inner, outer, length(d) * 1.2);
	COLOR = vec4(tint.rgb, k * strength);
}
