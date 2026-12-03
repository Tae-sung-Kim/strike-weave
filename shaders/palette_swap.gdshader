// 팔레트 스왑. 그림에서 source_N과 가까운 색(tolerance 이내)을 target_N으로 바꾼다.
// Compatibility 호환을 위해 uniform 배열 대신 색마다 개별 uniform을 쓴다.
shader_type canvas_item;

uniform vec4 source_1 : source_color = vec4(0.0);
uniform vec4 source_2 : source_color = vec4(0.0);
uniform vec4 source_3 : source_color = vec4(0.0);
uniform vec4 source_4 : source_color = vec4(0.0);
uniform vec4 target_1 : source_color = vec4(0.0);
uniform vec4 target_2 : source_color = vec4(0.0);
uniform vec4 target_3 : source_color = vec4(0.0);
uniform vec4 target_4 : source_color = vec4(0.0);
uniform float tolerance : hint_range(0.0, 0.5) = 0.05;

// 비교는 항상 원래 색(orig)으로 한다. 바뀐 색이 다음 source와 겹쳐 두 번 바뀌는 것을 막는다.
vec3 swap(vec3 orig, vec3 c, vec4 src, vec4 dst) {
	return distance(orig, src.rgb) <= tolerance ? dst.rgb : c;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 c = tex.rgb;
	c = swap(tex.rgb, c, source_1, target_1);
	c = swap(tex.rgb, c, source_2, target_2);
	c = swap(tex.rgb, c, source_3, target_3);
	c = swap(tex.rgb, c, source_4, target_4);
	COLOR = vec4(c, tex.a) * COLOR;
}
