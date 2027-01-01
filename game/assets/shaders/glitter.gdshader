shader_type canvas_item;
render_mode unshaded;
// 눈밭이 낮은 햇살에 반짝이는 빛(glitter.gd). 눈 위의 정해진 점에서 네 갈래의 작은 빛이 번쩍였다 사라지고(땅의 것), 그 위의 공기에는 눈가루가 떠서 깜박입니다(공기의 것).
// 자리는 모두 여기서 셈합니다. 땅의 점은 세상에 붙어 있어, 카메라가 움직여도 미끄러지지 않습니다.

uniform vec2 from;                 // 보이는 맵의 왼쪽 위
uniform vec2 tile = vec2(2100.0, 1300.0);
uniform vec2 size = vec2(1.0);     // 맵의 크기
uniform sampler2D ground : filter_nearest;      // 땅의 그림. 벼랑 너머의 하늘에서는 반짝이지 않습니다
uniform float t = 0.0;
uniform float much = 0.0;          // 반짝이는 정도 0~1

varying flat float reach;          // 가운데에서 그림의 끝까지의 칸 수(한 칸은 2px)
varying flat float arm;            // 지금 뻗은 갈래의 길이(칸)
varying flat vec4 tone;

void vertex() {
	vec4 one = INSTANCE_CUSTOM;      // 땅의 자리(0~1), 굵기(0~1), 차례(0~1)
	float luck = fract(one.w * 13.7 + one.x * 5.1);
	float seen = smoothstep(luck, luck + 0.15, much * 1.15);
	float span = 1.5 + 2.3 * fract(one.w * 17.3);      // 한 번 반짝이고 다음에 반짝이기까지
	float gone = t / span + one.w * 7.0;
	float turn = floor(gone);
	float sec = (gone - turn) * span;
	vec2 seat = fract(one.xy + turn * vec2(0.618034, 0.754877)) * tile;
	seat = from - vec2(20.0) + mod(seat - from, tile);
	float hue = fract(one.w * 41.3 + turn * 0.37);
	vec3 glow = hue < 0.62 ? vec3(1.0, 0.80, 0.34) : (hue < 0.82 ? vec3(0.50, 0.82, 1.0) : vec3(1.0, 0.64, 0.78));      // 볕의 금빛이 가장 많고, 이따금 눈의 결에 갈라진 하늘빛과 분홍
	vec2 at = seat;
	reach = 0.0;
	if (one.z < 0.70) {
		float most = one.z < 0.20 ? 1.0 : (one.z < 0.46 ? 2.0 : (one.z < 0.62 ? 4.0 : 7.0));
		float beat = sec / (0.44 + 0.05 * most);      // 커졌다 작아지는 한 번
		arm = beat < 1.0 ? floor(most * (1.0 - abs(beat * 2.0 - 1.0)) + 0.75) : -1.0;
		reach = most > 2.5 ? arm + 1.0 : arm;      // 큰 빛에는 둘레가 옅게 번집니다
		seen *= step(0.5, texture(ground, seat / size).a);
	} else {
		arm = 0.0;      // 떠다니는 눈가루. 천천히 가라앉으며 돌 때마다 빛을 받습니다
		at += vec2(16.0 * sin(t * 0.7 + one.w * 43.0) + 9.0 * t, 20.0 * t);
		at = from - vec2(20.0) + mod(at - from, tile);
		seen *= 0.35 + 0.65 * step(0.45, sin(t * (4.0 + 4.0 * one.x) + one.w * 60.0));
	}
	tone = vec4(glow, seen);
	VERTEX = seen > 0.01 && arm > -0.5 ? floor(at) + (UV - 0.5) * (reach * 2.0 + 1.0) * 2.0 : vec2(-99999.0);
}

void fragment() {
	vec2 cell = abs(floor(UV * (reach * 2.0 + 1.0)) - reach);      // 가운데 칸에서 떨어진 만큼
	float away = cell.x + cell.y;
	bool ray = min(cell.x, cell.y) < 0.5 && away <= arm + 0.1;
	vec3 lit = arm < 0.5 ? mix(vec3(1.0), tone.rgb, 0.45) : mix(vec3(1.0), tone.rgb, smoothstep(0.4, 1.0 + arm * 0.5, away));
	float halo = reach > arm && away <= reach * 0.72 + 0.1 ? 0.34 : 0.0;
	COLOR = ray ? vec4(lit, tone.a) : vec4(mix(tone.rgb, vec3(1.0), 0.45), halo * tone.a);
}
