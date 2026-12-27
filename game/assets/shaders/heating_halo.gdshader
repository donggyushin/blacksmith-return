shader_type canvas_item;
render_mode blend_add, unshaded;
// 달아오른 날의 둘레에 번지는 빛. 칼끝(from)에서 앞머리(to)까지의 선에서 멀어질수록 옅어집니다. 자리는 모두 이 사각형 안의 px 입니다.

uniform vec2 area = vec2(560.0, 220.0);
uniform vec2 from = vec2(60.0, 110.0);
uniform vec2 to = vec2(60.0, 110.0);
uniform float power = 0.0;

void fragment() {
	vec2 at = UV * area;
	vec2 way = to - from;
	float along = clamp(dot(at - from, way) / max(dot(way, way), 1.0), 0.0, 1.0);
	float far = length((at - from - way * along) * vec2(1.0, 1.15));
	float glow = exp(-far / 26.0) * 0.55 + exp(-far / 9.0) * 0.35;
	COLOR = vec4(vec3(1.0, 0.48, 0.16) * glow * power * (0.93 + 0.07 * sin(TIME * 9.0)), 1.0);
}
