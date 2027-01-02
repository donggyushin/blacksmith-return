shader_type canvas_item;
render_mode unshaded;
// 눈보라에 하얗게 지워지는 풍경(world/gale_view.gd). 주인공의 둘레만 남고 멀수록 희어집니다. 결은 바람이 나오는 자리에서 뻗어 나가며 흐릅니다.
// 얼마나 희어지는지는 성긴 그물의 점에서 셈하고(vertex), 화면의 점마다는 무늬를 두 번 읽고 가까운 그늘의 가장자리만 살핍니다.

#include "res://assets/shaders/gale.gdshaderinc"

uniform sampler2D grain : filter_linear, repeat_enable;      // r 큰 결, g 잔 결(mist_grain.png)
uniform vec2 hero;                 // 앞이 보이는 한가운데
uniform vec2 view = vec2(380.0, 620.0);      // 여기까지는 보이고, 여기부터는 다 희어집니다(바닥의 px)
uniform float veil = 0.0;          // 가장 희어진 데의 짙기
uniform float low = 0.0;           // 발치를 기는 눈의 짙기
uniform float within = 0.0;        // 주인공이 눈보라 속에 있는 정도. 안에서는 그 너머의 바람 없는 데도 보이지 않습니다
uniform float run = 0.0;
uniform vec3 pale = vec3(0.95, 0.97, 1.0);
uniform vec3 deep = vec3(0.74, 0.80, 0.94);

varying vec2 at;
varying vec3 how;                  // 희어진 정도, 가리는 몫, 바람의 세기

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vec2 off = (at - gale_from) / vec2(1.0, GALE_SQUASH);
	float strength = gale_reach(at, off / max(length(off), 1.0));
	float away = length((at - hero) / vec2(1.0, GALE_SQUASH));
	how = vec3(smoothstep(view.x, view.y, away), max(strength, within), strength);
}

void fragment() {
	vec2 spot = floor(at * 0.5) * 2.0 + 1.0;      // 도트에 맞춰 2px 칸으로
	vec2 off = (spot - gale_from) / vec2(1.0, GALE_SQUASH);
	float far = length(off);
	float turn = atan(off.y, off.x) / TAU;
	float big = textureLod(grain, vec2(turn * 47.0, (far - run * 0.66) * 0.00046), 0.0).r;
	float fine = textureLod(grain, vec2(turn * 139.0 + big * 0.16, (far - run) * 0.00082), 0.0).g;
	float open = 1.0;
	for (int i = 0; i < gale_count; i++) {
		vec2 gap = spot - gale_round[i].xy;
		if (dot(gap, gap) < (gale_round[i].z + 40.0) * (gale_round[i].z + 40.0)) {
			open = min(open, mix(1.0, smoothstep(-26.0, 10.0, gale_out(i, spot)), gale_round[i].w));
		}
	}
	float mix_ = mix(0.5, big * 0.58 + fine * 0.42, smoothstep(300.0, 1100.0, far));      // 바람이 나오는 자리 둘레에서는 결이 한 점으로 모여 햇살처럼 보이므로, 고르게 풉니다
	float fog = smoothstep(0.0, 1.0, how.x + (mix_ - 0.5) * 0.7 * how.x) * mix(0.62, 1.0, smoothstep(0.25, 0.75, mix_));
	float skim = smoothstep(0.50, 0.86, fine * 0.72 + big * 0.28);      // 발치를 기는 눈의 줄기
	float ink = max(fog * veil * mix(0.45, 1.0, open) * how.y, skim * low * open * how.z);
	COLOR = vec4(mix(deep, pale, smoothstep(0.22, 0.74, mix_)), ink);
}
