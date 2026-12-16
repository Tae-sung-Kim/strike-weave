shader_type canvas_item;
// 색약 보정: 화면을 색약 시야(Machado 행렬)로 시뮬레이션해 잃어버리는 색 차이를 구한 뒤, 보이는 다른 채널로 옮겨 준다(Daltonize 방식).
// mode 0 = 끔, 1 = 적색약(protan), 2 = 녹색약(deutan), 3 = 청색약(tritan). 근사 보정이라 색이 조금 달라 보인다.
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform int mode = 0;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	vec3 r0;
	vec3 r1;
	vec3 r2;
	if (mode == 1) {
		r0 = vec3(0.152286, 1.052583, -0.204868);
		r1 = vec3(0.114503, 0.786281, 0.099216);
		r2 = vec3(-0.003882, -0.048116, 1.051998);
	} else if (mode == 2) {
		r0 = vec3(0.367322, 0.860646, -0.227968);
		r1 = vec3(0.280085, 0.672501, 0.047413);
		r2 = vec3(-0.011820, 0.042940, 0.968881);
	} else {
		r0 = vec3(1.255528, -0.076749, -0.178779);
		r1 = vec3(-0.078411, 0.930809, 0.147602);
		r2 = vec3(0.004733, 0.691367, 0.303900);
	}
	vec3 sim = vec3(dot(r0, c), dot(r1, c), dot(r2, c));
	vec3 err = c - sim;
	vec3 shifted;
	if (mode == 3) {
		shifted = vec3(err.r + 0.7 * err.b, err.g + 0.7 * err.b, 0.0);
	} else {
		shifted = vec3(0.0, 0.7 * err.r + err.g, 0.7 * err.r + err.b);
	}
	COLOR = vec4(clamp(c + shifted, 0.0, 1.0), 1.0);
}
