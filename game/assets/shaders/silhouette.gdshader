shader_type canvas_item;
#include "res://assets/shaders/sheet.gdshaderinc"
// 불빛을 등진 그림자(여관의 새벽 꿈). 몸은 어둡게 메우고, 빛이 오는 쪽의 가장자리 2px 만 불빛으로 물들입니다.
uniform vec4 dark : source_color = vec4(0.055, 0.026, 0.026, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.62, 0.27, 1.0);
uniform vec2 toward = vec2(1.0, -0.6);
uniform float lit = 0.0;

void fragment() {
	float here = sheet(TEXTURE, UV, TEXTURE_PIXEL_SIZE).a;
	float next = min(sheet(TEXTURE, UV + vec2(toward.x, 0.0) * TEXTURE_PIXEL_SIZE * 2.0, TEXTURE_PIXEL_SIZE).a, sheet(TEXTURE, UV + vec2(0.0, toward.y) * TEXTURE_PIXEL_SIZE * 2.0, TEXTURE_PIXEL_SIZE).a);
	vec3 body = dark.rgb * (0.35 + 0.65 * lit);
	COLOR = vec4(mix(body, rim.rgb, (1.0 - step(0.5, next)) * lit), step(0.5, here));
}
