shader_type canvas_item;
// 시트를 있는 그대로 그립니다(Figure.plain). 인물의 셰이더를 입히지 않는 잔상, 배에 앉은 사람, 손을 떠난 장작처럼 시트의 한 조각을 따로 그리는 데에 씁니다.
#include "res://assets/shaders/sheet.gdshaderinc"

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	COLOR = tint * sheet(TEXTURE, UV, TEXTURE_PIXEL_SIZE);
}
