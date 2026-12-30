shader_type canvas_item;
// 거울 못의 물낯(world/mirror.gd). 땅의 그림에 구워 둔 비친 나무(tools/art/red_forest.py 의 reflect)를 두 px 줄마다 조금씩 밀어 일렁이게 하고,
// 잎이 떨어진 자리에서 고리가 번지며, 볕에 반짝이는 줄이 드문드문 켜집니다.

uniform sampler2D mask : filter_linear;      // 물이 흰 그림. 물가로 갈수록 어둡고, 떠 있는 잎과 물 밖은 검습니다
uniform vec2 from = vec2(0.0);               // 못을 담는 네모의 왼쪽 위와
uniform vec2 room = vec2(1.0);               // 크기(맵의 px)
uniform vec4 rings[4];                       // 번지는 고리: 자리 x, y, 반지름, 세기
varying vec2 at;

float dice(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = from + VERTEX;
}

void fragment() {
	float deep = texture(mask, (at - from) / room).r;
	if (deep < 0.05) {
		COLOR = vec4(0.0);
	} else {
		vec2 cell = floor(at / 2.0);
		float t = floor(TIME * 10.0) / 10.0;
		float sway = 1.7 * sin(cell.y * 0.55 + t * 1.3) + 1.1 * sin(cell.y * 0.21 - t * 0.8 + cell.x * 0.012);
		float gleam = 0.0;
		for (int i = 0; i < 4; i++) {
			if (rings[i].w > 0.0) {
				float far = length((cell * 2.0 - rings[i].xy) * vec2(1.0, 1.8));
				float band = max(0.0, 1.0 - abs(far - rings[i].z) / 5.0) * rings[i].w;
				sway += band * 5.0;
				gleam += band * 0.30;
			}
		}
		vec3 color = textureLod(TEXTURE, UV + vec2(floor(sway * deep + 0.5), 0.0) * TEXTURE_PIXEL_SIZE, 0.0).rgb;
		float line = soft(vec2(cell.x * 0.040 + t * 0.12, cell.y * 0.46 - t * 0.20)) * 0.7 + soft(vec2(cell.x * 0.012, cell.y * 0.05 + t * 0.05) + 9.0) * 0.3;
		gleam += (line > 0.86 ? 0.20 : line > 0.80 ? 0.09 : 0.0) * deep;
		COLOR = vec4(color + vec3(1.0, 0.97, 0.88) * gleam, 1.0);
	}
}
