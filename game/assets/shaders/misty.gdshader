shader_type canvas_item;
// 안개 속에 선 나무와 바위, 풀(world/mist.gd). 그림을 통째로, 발이 놓인 자리의 짙기만큼 안개 빛깔로 물들입니다. 그래서 멀리 선 나무일수록 옅은 형체로만 보입니다.
// 안개는 낮게 깔리므로 밑동은 더 묻히고 우듬지는 덜 묻힙니다. 물건의 발밑에 까는 둥근 그림자(prop.gd 의 _draw)도 이것으로 그리고, 안개에 묻힌 만큼 옅어집니다.

#include "res://assets/shaders/wind.gdshaderinc"
#include "res://assets/shaders/mist.gdshaderinc"

const float CROWN = 0.50;      // 우듬지가 묻히는 만큼(밑동에 견주어)

uniform float bend = 0.0;      // 바람에 맨 위가 눕는 만큼(px. sway.gdshader 와 같음). 0 이면 눕지 않습니다
varying flat float haze;
varying flat vec4 tint;
varying vec2 at;
varying float high;

void vertex() {
	vec2 foot = MODEL_MATRIX[3].xy;
	if (bend > 0.0) {
		float beat = 0.5 + 0.5 * sin(TIME * (2.1 + dice(foot) * 1.3) + foot.x * 0.021);
		VERTEX.x += round((1.0 - UV.y) * bend * (gust(foot, TIME) * (0.70 + 0.30 * beat) + 0.16 * beat));
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	high = foot.y - at.y;
	haze = mist_hides(foot);
	tint = COLOR;
}

void fragment() {
	if (haze > 0.004 && COLOR.a > 0.0) {      // 그림의 빈 데는 셈하지 않습니다
		if (tint.r < 0.1) {      // 발밑의 그림자
			COLOR.a *= 1.0 - haze;
		} else {
			float knot = texture(mist_grain, vec2(at.x, at.y + high * 0.4) * vec2(0.00074, 0.00104) + TIME * vec2(-0.0105, 0.0018)).r;
			float much = haze * mix(1.0, CROWN, smoothstep(30.0, 400.0, high + (knot - 0.5) * 160.0));
			COLOR.rgb = mix(COLOR.rgb, mix(mist_deep, mist_pale, smoothstep(0.12, 0.88, knot)), much * 0.97);
		}
	}
}
