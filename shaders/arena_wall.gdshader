// 아레나 벽: 벽돌 무늬(줄마다 반 칸 어긋남, 벽돌마다 다른 색, 위쪽 밝은 줄). 네 벽이 같은 재질을 쓴다(월드 좌표).
shader_type canvas_item;

uniform vec2 brick_px = vec2(16.0, 8.0);
uniform vec4 brick_color : source_color = vec4(0.33, 0.31, 0.36, 1.0);
uniform vec4 mortar_color : source_color = vec4(0.16, 0.15, 0.18, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.45, 0.43, 0.48, 1.0);
uniform float variation = 0.04;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(world);
	float row = floor(px.y / brick_px.y);
	vec2 shifted = px + vec2(mod(row, 2.0) * brick_px.x * 0.5, 0.0);
	vec2 cell = floor(shifted / brick_px);
	vec2 local = mod(shifted, brick_px);
	vec3 col = brick_color.rgb + (hash(cell) - 0.5) * 2.0 * variation;
	col = mix(col, highlight_color.rgb, step(local.y, 1.5) * step(0.5, local.y));
	float mortar = max(step(local.x, 0.5), step(local.y, 0.5));
	col = mix(col, mortar_color.rgb, mortar);
	COLOR = vec4(col, 1.0);
}
