// 아레나 바닥: 돌 타일(줄눈, 타일마다 다른 색, 잔 얼룩) + 횃불 자리 따뜻한 빛 웅덩이(일렁임).
// Light2D 없이 셰이더로 흉내 낸다(Compatibility에서 가볍게). 횃불 위치는 ArenaDecor가 lights에 넣어 준다(월드 좌표).
shader_type canvas_item;

uniform float tile_px = 16.0;
uniform vec4 base_color : source_color = vec4(0.13, 0.13, 0.16, 1.0);
uniform vec4 mortar_color : source_color = vec4(0.07, 0.07, 0.09, 1.0);
// 타일마다 밝기 차이, 줄눈 두께(px), 얼룩 양.
uniform float variation = 0.025;
uniform float mortar_px = 1.0;
uniform float speckle = 0.03;
// 횃불 빛: 색, 반지름(px), 세기, 일렁임(반지름 흔들림 비율).
uniform vec4 light_color : source_color = vec4(1.0, 0.55, 0.25, 1.0);
uniform float light_radius = 110.0;
uniform float light_strength = 0.22;
uniform float flicker = 0.08;
// 지역 색조(흰색 = 변화 없음). Arena가 넣는다. 셰이더가 COLOR를 새로 쓰므로 modulate는 먹지 않는다.
uniform vec4 zone_tint : source_color = vec4(1.0);
uniform int light_count = 0;
uniform vec2 lights[8];

// 플레이어 둘레의 옅은 빛(어두운 바닥에서 눈에 띄게)과 불 지형의 불빛. ArenaDepth가 넣는다.
uniform vec2 player_light = vec2(-1000.0);
uniform vec4 player_light_color : source_color = vec4(1.0, 0.86, 0.66, 1.0);
uniform float player_light_radius = 95.0;
uniform float player_light_strength = 0.1;
uniform float glow_radius = 85.0;
uniform float glow_strength = 0.3;
uniform int glow_count = 0;
uniform vec2 glows[4];

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(world);
	// 줄마다 반 칸 어긋난 돌.
	float row = floor(px.y / tile_px);
	vec2 shifted = px + vec2(mod(row, 2.0) * tile_px * 0.5, 0.0);
	vec2 cell = floor(shifted / tile_px);
	vec2 local = mod(shifted, tile_px);
	float mortar = max(step(local.x, mortar_px - 0.5), step(local.y, mortar_px - 0.5));
	vec3 col = base_color.rgb + (hash(cell) - 0.5) * 2.0 * variation;
	col -= step(0.96, hash(px * 0.37 + cell)) * speckle;
	col = mix(col, mortar_color.rgb, mortar);
	col *= zone_tint.rgb;
	float light = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= light_count) {
			break;
		}
		float wobble = 1.0 + flicker * sin(TIME * 9.0 + float(i) * 1.7) * sin(TIME * 5.3 + float(i));
		float k = max(0.0, 1.0 - distance(world, lights[i]) / (light_radius * wobble));
		light += k * k;
	}
	col += light_color.rgb * light_strength * light;
	float glow = 0.0;
	for (int i = 0; i < 4; i++) {
		if (i >= glow_count) {
			break;
		}
		float wobble = 1.0 + flicker * sin(TIME * 7.0 + float(i) * 2.3);
		float k = max(0.0, 1.0 - distance(world, glows[i]) / (glow_radius * wobble));
		glow += k * k;
	}
	col += light_color.rgb * glow_strength * glow;
	float near = max(0.0, 1.0 - distance(world, player_light) / player_light_radius);
	col += player_light_color.rgb * player_light_strength * near * near;
	COLOR = vec4(col, 1.0);
}
