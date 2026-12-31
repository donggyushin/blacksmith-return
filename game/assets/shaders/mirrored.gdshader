shader_type canvas_item;
#include "res://assets/shaders/sheet.gdshaderinc"
// 거울 못에 비친 사람과, 물에 뜬 낙엽 뗏목(world/mirror.gd). 물이 있는 자리에만 보입니다.

uniform sampler2D mask : filter_linear;
uniform vec2 from = vec2(0.0);
uniform vec2 room = vec2(1.0);
uniform bool twin = true;      // 비친 사람이면 물빛을 띠고 물낯과 함께 일렁입니다
varying vec2 at;
varying vec4 tint;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}

void fragment() {
	float deep = smoothstep(0.03, twin ? 0.12 : 0.55, texture(mask, (at - from) / room).r);
	if (twin) {
		float row = floor(at.y / 2.0);
		float t = floor(TIME * 10.0) / 10.0;
		float sway = 1.7 * sin(row * 0.55 + t * 1.3) + 1.1 * sin(row * 0.21 - t * 0.8);
		vec4 color = sheet(TEXTURE, UV + vec2(floor(sway + 0.5), 0.0) * TEXTURE_PIXEL_SIZE, TEXTURE_PIXEL_SIZE);
		COLOR = vec4(color.rgb * vec3(0.66, 0.72, 0.82) + vec3(0.07, 0.10, 0.12), color.a * deep * tint.a);
	} else {
		COLOR.a *= deep;
	}
}
