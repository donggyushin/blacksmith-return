shader_type canvas_item;
// 바닥에 깔려 흐르는 안개. 땅의 바로 위, 붉은 예고의 밑에 그립니다(world/mist.gd). 옅을 때는 덩이가 드문드문 떠가고, 짙어질수록 사이가 메워집니다.
// 걷힌 정도와 짙기는 성긴 그물의 점에서만 셈하고(vertex), 화면의 점마다는 무늬를 두 번 읽을 뿐이라 큰 화면에서도 가볍습니다.

#include "res://assets/shaders/mist.gdshaderinc"

varying vec2 at;
varying vec2 how;      // 걷는 세기, 짙기

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	how = vec2(mist_lit(at), mist_thick(at));
}

void fragment() {
	vec2 spot = floor(at * 0.5) * 2.0;      // 도트에 맞춰 2px 칸으로
	float big = texture(mist_grain, spot * vec2(0.00074, 0.00104) + TIME * vec2(-0.0105, 0.0018)).r;
	float fine = texture(mist_grain, spot * vec2(0.00142, 0.00205) + vec2(big * 0.05) + TIME * vec2(-0.0175, -0.0034)).g;
	float grain = big * 0.64 + fine * 0.36;
	float open = mist_open(how.x + (grain - 0.5) * 0.34);
	float cover = smoothstep(0.30, 0.92, grain + how.y * 1.7 - 0.72);
	float bank = cover * mix(0.50, 0.97, how.y);
	float wisp = how.y * 0.16 * smoothstep(0.52, 0.95, grain);      // 걷힌 자리에도 발치에 옅게 한 줄기씩 지나갑니다
	COLOR = vec4(mix(mist_deep, mist_pale, smoothstep(0.12, 0.88, grain)), mix(bank, wisp, open));
}
