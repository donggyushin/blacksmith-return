shader_type canvas_item;
#include "res://assets/shaders/sheet.gdshaderinc"
// 큰 몸 뒤에 가려진 사람이 비치는 모습(Figure.peek). 그늘진 제 모습이 옅게 보이고 둘레에 밝은 선이 있어, 몸 위에 올라선 것이 아니라 뒤에 있는 것으로 보입니다.
// 큰 몸의 그림이 덮은 자리에서만 그립니다. 엔진의 clip_children 은 담은 시트를 그냥 읽어 몸에 구멍이 나므로, 여기서 큰 몸의 시트를 함께 읽습니다.
uniform sampler2D body : filter_nearest;      // 가려진 사람의 시트
uniform sampler2D big : filter_nearest;       // 큰 몸의 시트
uniform vec2 big_size = vec2(256.0);
uniform vec4 big_cell = vec4(0.0, 0.0, 256.0, 256.0);      // 큰 몸이 지금 그린 칸 [왼쪽, 위, 너비, 높이]
uniform vec2 to_x = vec2(1.0, 0.0);           // 이 그림의 점을 큰 몸의 시트의 점으로 옮기는 셈
uniform vec2 to_y = vec2(0.0, 1.0);
uniform vec2 to_at = vec2(0.0);
uniform vec4 shade : source_color = vec4(0.13, 0.10, 0.17, 1.0);
uniform vec4 edge : source_color = vec4(1.0, 0.95, 0.80, 1.0);

varying vec4 tint;
varying vec2 at;

void vertex() {
	tint = COLOR;
	at = to_x * VERTEX.x + to_y * VERTEX.y + to_at;
}

void fragment() {
	vec2 in_cell = at - big_cell.xy;
	float over = 0.0;
	if (min(in_cell.x, in_cell.y) >= 0.0 && in_cell.x < big_cell.z && in_cell.y < big_cell.w) {
		over = step(0.5, sheet(big, at / big_size, 1.0 / big_size).a);
	}
	vec4 here = sheet(body, UV, TEXTURE_PIXEL_SIZE);
	float beside = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 off = i < 2 ? vec2(float(i) * 4.0 - 2.0, 0.0) : vec2(0.0, float(i) * 4.0 - 10.0);
		beside = max(beside, sheet(body, UV + off * TEXTURE_PIXEL_SIZE, TEXTURE_PIXEL_SIZE).a);
	}
	COLOR = here.a > 0.5 ? vec4(mix(here.rgb, shade.rgb, 0.45), 0.5) : vec4(edge.rgb, step(0.5, beside) * 0.8);
	COLOR.a *= over * tint.a;
}
