shader_type canvas_item;
render_mode unshaded;
// 바람에 실려 달리는 눈발(world/gale_view.gd). 눈송이마다 세상의 한 점을 지나가는 줄이고, 바람을 따라 길게 늘어났다가 바람이 멎으면 허공에 뜬 점이 됩니다. 들숨에는 거꾸로 흐릅니다.
// 무늬(tile)가 되풀이되어 늘 화면을 채우고, 자리는 세상에 붙어 있어 카메라가 움직여도 미끄러지지 않습니다.
// 바위의 몸과 바람 그늘 안에서는 그리지 않습니다. 그 가장자리에서는 더 밝아, 숨을 자리가 눈발이 빈 모양으로 보입니다.

#include "res://assets/shaders/gale.gdshaderinc"

uniform vec2 from;                 // 보이는 맵의 왼쪽 위
uniform vec2 tile = vec2(2800.0, 2000.0);
uniform vec2 rim = vec2(420.0, 320.0);      // 화면 밖으로 더 채우는 만큼
uniform float run = 0.0;           // 눈발이 지금까지 흘러온 거리. 들숨에는 줄어듭니다
uniform float speed = 0.0;         // 지금의 빠르기(px/초). 들숨에는 음수
uniform float much = 0.0;          // 눈발의 짙기 0~1
uniform float shiver = 0.0;        // 곧 내쉴 낌새 0~1
uniform float t = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.55, 0.64, 0.88, 1.0);      // 줄의 아랫면. 하얀 땅 위에서도 보입니다

varying flat vec4 line;            // 줄의 한가운데와 가는 쪽(화면)
varying flat vec4 body;            // 길이의 절반, 굵기의 절반, 진하기, 머리가 앞인지(1, -1)
varying flat vec2 near;            // 살펴볼 그늘 둘. 없으면 -1
varying vec2 at;

void vertex() {
	vec4 one = INSTANCE_CUSTOM;    // 자리(0~1 둘), 갈래, 차례
	bool front = one.z > 0.955;    // 화면 앞을 스치는 크고 옅은 눈발
	float fast = 0.72 + 0.62 * fract(one.w * 31.7);
	float far = 520.0 + 320.0 * fract(one.w * 17.3);      // 나타나 스러질 때까지 흘러가는 거리
	float gone = run * fast / far + one.w * 7.0;
	float turn = floor(gone);
	float part = gone - turn;
	vec2 seat = fract(one.xy + turn * vec2(0.618034, 0.754877)) * tile;
	seat = from - rim + mod(seat - from + rim, tile);
	vec2 off = (seat - gale_from) / vec2(1.0, GALE_SQUASH);
	vec2 way = off / max(length(off), 1.0);
	vec2 dir = way * vec2(1.0, GALE_SQUASH);
	vec2 mid = seat + dir * (part - 0.5) * far;
	dir = normalize(dir);
	// 떠 있는 눈은 천천히 흔들리고, 낌새에는 잘게 떱니다
	float still = 1.0 - smoothstep(60.0, 420.0, abs(speed));
	mid += still * vec2(5.0 * sin(t * 1.3 + one.w * 43.0), 7.0 * sin(t * 1.7 + one.w * 71.0) + 3.0 * shiver * sin(t * 61.0 + one.w * 97.0));
	float strength = gale_reach(mid, way);
	// 부르는 바람은 코앞에서 나옵니다. 눈발이 한 점에 모여 별처럼 보이지 않게, 나오는 자리의 바로 곁과 그 너머는 비워 둡니다
	strength *= mix(1.0, smoothstep(50.0, 170.0, dot((mid - gale_from) / vec2(1.0, GALE_SQUASH), way)), gale_any);
	// 바람의 결: 눈발이 뭉텅이로 몰려옵니다
	float clump = 0.45 + 1.1 * (0.5 + 0.5 * sin(dot(mid, vec2(dir.y, -dir.x)) * 0.013 + 2.2 * sin((dot(mid, dir) - run) * 0.0031) + 1.7));
	float luck = fract(one.w * 13.7 + one.x * 5.1);
	float seen = smoothstep(luck, luck + 0.12, much * strength * mix(1.0, clump, 1.0 - still) * 1.12);
	seen *= smoothstep(0.0, 0.16, part) * (1.0 - smoothstep(0.84, 1.0, part));
	float long_ = (front ? 12.0 : 3.0) + abs(speed) * (front ? 0.085 : 0.030 + 0.018 * fract(one.w * 7.9)) * fast;
	float wide = front ? 5.0 : (one.z < 0.60 ? 2.0 : 3.0);
	line = vec4(mid, dir);
	body = vec4(long_, wide, seen * (front ? 0.34 : 0.92), speed < 0.0 ? -1.0 : 1.0);
	// 가까운 그늘 둘만 점마다 살핍니다
	near = vec2(-1.0);
	vec2 best = vec2(1e5);
	for (int i = 0; i < gale_count; i++) {
		float gap = distance(mid, gale_round[i].xy) - gale_round[i].z - long_ - 30.0;
		if (gap < 0.0) {
			if (gap < best.x) {
				best = vec2(gap, best.x);
				near = vec2(float(i), near.x);
			} else if (gap < best.y) {
				best.y = gap;
				near.y = float(i);
			}
		}
	}
	vec2 side = vec2(-dir.y, dir.x);
	at = mid + dir * (UV.x - 0.5) * 2.0 * (long_ + 3.0) + side * (UV.y - 0.5) * 2.0 * (wide + 3.0);
	VERTEX = seen > 0.01 ? at : vec2(-99999.0);
}

void fragment() {
	vec2 spot = floor(at * 0.5) * 2.0 + 1.0;      // 도트에 맞춰 2px 칸으로
	vec2 off = spot - line.xy;
	float along = dot(off, line.zw);
	float aside = dot(off, vec2(-line.w, line.z));
	float ink = body.z * step(abs(along), body.x) * step(abs(aside), body.y);
	ink *= mix(0.30, 1.0, smoothstep(-1.0, 0.5, along * body.w / body.x));      // 머리가 진하고 꼬리는 스러집니다
	float glow = 0.0;
	for (int i = 0; i < 2; i++) {
		float one = i == 0 ? near.x : near.y;
		if (one > -0.5) {
			int k = int(one + 0.5);
			float out_ = gale_out(k, spot);
			ink *= mix(1.0, smoothstep(-3.0, 3.0, out_), gale_round[k].w);
			glow = max(glow, 1.0 - smoothstep(4.0, 26.0, out_));
		}
	}
	vec3 color = mix(vec3(1.0), shade.rgb, step(0.9, aside) * (1.0 - glow));
	COLOR = vec4(color * tint.rgb, min(ink * (1.0 + 0.6 * glow), 1.0));
}
