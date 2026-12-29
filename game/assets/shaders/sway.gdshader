shader_type canvas_item;
// 바람에 눕는 긴 풀과 꽃(ground.gd). 밑동은 그대로 있고 위로 갈수록 바람이 부는 쪽으로 기웁니다.

#include "res://assets/shaders/wind.gdshaderinc"

uniform float bend = 8.0;        // 맨 위가 눕는 만큼(px)

void vertex() {
	vec2 foot = MODEL_MATRIX[3].xy;
	float beat = 0.5 + 0.5 * sin(TIME * (2.1 + dice(foot) * 1.3) + foot.x * 0.021);
	VERTEX.x += round((1.0 - UV.y) * bend * (gust(foot, TIME) * (0.70 + 0.30 * beat) + 0.16 * beat));
}
