shader_type canvas_item;
render_mode blend_mul, unshaded;
#include "res://assets/shaders/sheet.gdshaderinc"
// 낮은 햇살에 땅으로 길게 눕는 사람의 그림자(long_shade.gd). 몸이 있는 자리만 그늘의 빛깔을 곱합니다. 빛깔은 그리는 쪽의 색이고, 그 투명도가 진하기입니다.

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	COLOR = vec4(mix(vec3(1.0), tint.rgb, tint.a * step(0.5, sheet(TEXTURE, UV, TEXTURE_PIXEL_SIZE).a)), 1.0);
}
