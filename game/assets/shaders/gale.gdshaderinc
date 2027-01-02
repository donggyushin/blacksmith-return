// 바람 그늘(world/gale.gd)의 모양. 눈발(gale.gdshader)과 흰 안개(whiteout.gdshader)가 함께 읽습니다. 값은 gale_view.gd 가 보냅니다.
// 그늘 하나는 변이 많아야 여덟인 볼록한 모양입니다. 바위의 몸과 그 뒤의 빈 자리를 따로 보냅니다.

const int GALE_MOST = 12;             // gale_view.gd 의 MOST
const int GALE_SIDES = 8;             // gale_view.gd 의 SIDES
const float GALE_SQUASH = 0.77;       // Rules.SQUASH

uniform int gale_count = 0;
uniform vec4 gale_round[12];          // 그늘을 감싸는 동그라미: 한가운데 x, y, 반지름, 바람을 막는 몫
uniform vec3 gale_side[96];           // 변마다 바깥을 보는 방향과, 그 방향으로 잰 자리
uniform vec2 gale_from = vec2(0.0);   // 바람이 나오는 자리
uniform vec4 gale_arc = vec4(0.0, 1.0, -2.0, 0.0);      // 부채꼴로 부는 바람: 가는 쪽(바닥), 벌어진 절반의 코사인. -2 면 사방
uniform vec2 gale_size = vec2(1.0);   // 맵의 크기
uniform sampler2D gale_over : filter_linear;      // 이야기의 눈보라가 부는 세기(맵을 줄인 회색 그림)
uniform float gale_any = 0.0;         // 1 이면 그 그림을 보지 않습니다(부르는 바람)

/** at 이 k 번째 그늘의 가장자리에서 얼마나 바깥인지(px). 안쪽이면 음수입니다. */
float gale_out(int k, vec2 at) {
	float far = -1e5;
	for (int i = k * GALE_SIDES; i < (k + 1) * GALE_SIDES; i++) {
		far = max(far, dot(gale_side[i].xy, at) - gale_side[i].z);
	}
	return far;
}

/** 그 자리에 바람이 닿는 세기 0~1. way 는 바람이 가는 쪽(바닥)입니다. */
float gale_reach(vec2 at, vec2 way) {
	float over = mix(textureLod(gale_over, at / gale_size, 0.0).r, 1.0, gale_any);
	return over * (gale_arc.z < -1.5 ? 1.0 : smoothstep(gale_arc.z - 0.03, gale_arc.z + 0.05, dot(way, gale_arc.xy)));
}
