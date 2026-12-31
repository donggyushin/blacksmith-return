shader_type canvas_item;
#include "res://assets/shaders/sheet.gdshaderinc"
// 그림의 모습 그대로 땅에 드리운 그림자(world/unsheathe.gd). 몸은 한 빛깔로 메우고 가장자리는 조금 풀어집니다. 눕히고 늘이는 것은 노드의 transform 입니다.
uniform vec4 ink : source_color = vec4(0.05, 0.03, 0.13, 0.46);

void fragment() {
	float body = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			body += step(0.5, sheet(TEXTURE, UV + vec2(float(x), float(y)) * 1.5 * TEXTURE_PIXEL_SIZE, TEXTURE_PIXEL_SIZE).a);
		}
	}
	COLOR = vec4(ink.rgb, ink.a * body / 9.0);
}
