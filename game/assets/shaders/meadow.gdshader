shader_type canvas_item;
// 풀밭을 지나는 바람(ground.gd). 바람의 결이 지나가는 자리의 풀이 한두 점 눕고 끝이 밝아집니다. 땅의 그림을 그 자리에서 조금 옆으로 읽는 것이라, 풀에 구워 둔 작은 들꽃도 함께 흔들립니다.

#include "res://assets/shaders/wind.gdshaderinc"

uniform sampler2D turf : filter_linear;       // 풀이 난 자리(흰 곳). tools/art/journey_ground.py 의 WIND 가 만듭니다

void fragment() {
	if (texture(turf, UV).r > 0.6) {
		vec2 spot = floor(UV / TEXTURE_PIXEL_SIZE);
		float wave = gust(spot, TIME);
		float blade = soft(vec2(spot.x * 0.12 - TIME * 2.2, spot.y * 0.075));      // 포기마다 때가 조금씩 다릅니다
		float lean = floor(wave * (0.7 + 1.9 * blade) + 0.35);
		vec4 c = texture(TEXTURE, UV - vec2(lean, 0.0) * TEXTURE_PIXEL_SIZE);
		c.rgb *= 1.0 + 0.17 * step(0.62, blade * (0.55 + 0.75 * wave)) * wave;
		COLOR = vec4(c.rgb, COLOR.a);
	}
}
