// 살아 있는 불꽃. 동유의 모닥불(camp_fire.gdshader)을 옮겨, 장작 틈의 숯불을 빼고 바닥에서 솟는 불길로 씁니다.
// 사각형 하나를 칸(cells)으로 끊어 초당 STEP_FPS 장으로 그립니다. 아래에서 x, 위로 y 로 셉니다.
shader_type canvas_item;

uniform vec2 cells = vec2(84.0, 94.0);
uniform float seed = 0.0;
// 시각(초). CampFire 가 매 장 넘깁니다(땅의 빛과 솟음을 맞추려고 TIME 대신 씀).
uniform float clock = 0.0;
uniform vec4 c_core : source_color = vec4(1.0, 0.965, 0.761, 1.0);    // #FFF6C2
uniform vec4 c_yellow : source_color = vec4(1.0, 0.890, 0.416, 1.0);  // #FFE36A
uniform vec4 c_gold : source_color = vec4(1.0, 0.710, 0.169, 1.0);    // #FFB52B
uniform vec4 c_orange : source_color = vec4(1.0, 0.475, 0.110, 1.0);  // #FF791C
uniform vec4 c_red : source_color = vec4(0.929, 0.259, 0.086, 1.0);   // #ED4216
uniform vec4 c_ember : source_color = vec4(0.722, 0.173, 0.094, 1.0); // #B82C18

const float STEP_FPS = 10.0;

float hash1(float n) {
	return fract(sin(n * 127.1 + 31.7) * 43758.5453);
}

// 혀 하나: 뿌리 x, 뿌리 폭, 높이(최소, 최대), 자라고 꺼지는 주기(최소, 최대), 끝의 기울기(+ 오른쪽), 시작 어긋남(초).
const vec4 TONGUE_A[5] = vec4[](
	vec4(18.0, 11.5, 18.0, 32.0), vec4(30.0, 21.0, 45.0, 72.0), vec4(42.0, 17.0, 27.0, 63.0),
	vec4(54.0, 20.0, 38.0, 69.0), vec4(65.0, 11.0, 16.0, 35.0));
const vec4 TONGUE_B[5] = vec4[](
	vec4(0.43, 0.58, -4.0, 0.3), vec4(0.78, 1.05, 11.0, 0.0), vec4(0.57, 0.79, -3.0, 0.2),
	vec4(0.89, 1.19, -11.0, 0.45), vec4(0.36, 0.53, 4.0, 0.1));
// 혀 뿌리의 높이(장작 위, 사각형 아래에서 px).
const float ROOT_Y = 8.0;

// 주기 안의 자람: 60% 동안 자라고 40% 동안 줄며 꺼집니다.
float grow(float f) {
	return f < 0.6 ? sin(f / 0.6 * PI * 0.5) : cos((f - 0.6) / 0.4 * PI * 0.5);
}

// 큰 솟음: 3~6초에 한 번. 0.2초에 솟고 0.45초에 걸쳐 내려옵니다. 값 0~1, 고른 혀(1 또는 3).
vec2 surge(float t) {
	float n = floor(t / 4.5);
	float start = n * 4.5 + hash1(n + seed) * 1.5;
	float s = t - start;
	float amp = s < 0.0 ? 0.0 : (s < 0.2 ? s / 0.2 : (s < 0.65 ? 1.0 - (s - 0.2) / 0.45 : 0.0));
	return vec2(amp, hash1(n * 3.1 + seed) < 0.5 ? 1.0 : 3.0);
}

// 혀 i 의 지금 높이(뿌리부터 px).
float tongue_height(int i, float t, vec2 big) {
	vec4 a = TONGUE_A[i];
	vec4 b = TONGUE_B[i];
	float period = (b.x + b.y) * 0.5;
	float tt = t + b.w + seed * 1.3 * float(i + 1);
	float phase = tt / period + 0.12 * sin(tt * 0.5 + float(i) * 1.7);
	float cycle = floor(phase);
	float vary = 0.85 + 0.15 * hash1(cycle * 7.3 + float(i) * 13.1 + seed);
	float breath = 0.9 + 0.1 * sin(t * PI * 2.0 / 2.0 + seed);
	float h = mix(a.z, a.w * vary, grow(fract(phase))) * breath;
	if (float(i) == big.y) {
		h = mix(h, 82.0, big.x);
	} else {
		h *= 1.0 - 0.15 * big.x;
	}
	return h;
}

// 혀 i 의 높이 y(뿌리부터 px)에서의 가운데 x.
float tongue_center(int i, float y, float h, float t) {
	vec4 a = TONGUE_A[i];
	vec4 b = TONGUE_B[i];
	float r = clamp(y / max(h, 1.0), 0.0, 1.0);
	float wave = sin(t * PI * 2.0 / 0.6 - r * 2.5 + float(i) * 2.1 + seed) * (1.5 + 6.5 * r * r);
	// 끝이 갈고리처럼 감기도록, 기울기는 끝으로 갈수록 빠르게 커집니다.
	return a.x + b.z * pow(r, 2.2) + wave;
}

void fragment() {
	vec2 cell = floor(UV * cells);
	float x = cell.x + 0.5;
	float y = cells.y - cell.y - 0.5;
	float t = floor(clock * STEP_FPS) / STEP_FPS + seed * 17.0;
	vec2 big = surge(t);
	float heat = -1.0;
	float tip = 0.0;
	// 밑동: 장작 위 흰노랑 심 세 덩어리와, 그 위 12~18 px 까지 이어지는 주황 몸통.
	for (int k = 0; k < 3; k++) {
		float kk = float(k);
		vec2 lobe = vec2(24.0 + kk * 17.0 + sin(t * (3.1 + kk) + kk * 2.0 + seed) * 2.0, 10.0 + sin(t * (2.3 + kk * 0.7) + seed + kk) * 1.5);
		float d = length(vec2((x - lobe.x) / 11.0, (y - lobe.y) / 7.0));
		heat = max(heat, (1.0 - d) * 1.2);
	}
	float body = 1.0 - length(vec2((x - 42.0) / 30.0, (y - 6.0) / (16.0 + 2.0 * sin(t * 2.7 + seed))));
	heat = max(heat, body * 0.75 + 0.2 * step(0.0, body));
	// 혀 다섯 갈래. 겹친 곳은 더 뜨거운 쪽의 색입니다.
	for (int i = 0; i < 5; i++) {
		float h = tongue_height(i, t, big);
		float yy = y - ROOT_Y;
		if (yy < -4.0 || yy > h) {
			continue;
		}
		float r = clamp(yy / h, 0.0, 1.0);
		// 배가 불룩했다가 끝으로 가늘어지는 혀(곧은 삼각형이면 왕관처럼 보임).
		float w = TONGUE_A[i].y * pow(1.0 - r, 0.9) * (1.0 + 0.6 * sin(r * PI));
		float d = 1.0 - abs(x - tongue_center(i, yy, h, t)) / max(w * 0.5, 0.5);
		if (d <= 0.0) {
			continue;
		}
		float th = d * 0.5 + (1.0 - r) * 0.62;
		if (th > heat) {
			heat = th;
			tip = r;
		}
	}
	// 떨어져 나가는 불 조각: 0.6초마다 하나. 짧은 혀(0, 2, 4)의 끝에서 0.1초마다 줄며 오르고 식습니다.
	float n = floor(t / 0.6);
	float age = t - n * 0.6;
	int from = int(hash1(n + seed * 5.0) * 2.99) * 2;
	float fh = tongue_height(from, n * 0.6, surge(n * 0.6));
	vec2 start = vec2(tongue_center(from, fh, fh, n * 0.6), ROOT_Y + fh);
	int stage = int(age / 0.1);
	if (stage >= 1 && stage <= 3) {
		vec2 size = stage == 1 ? vec2(4.0, 7.0) : (stage == 2 ? vec2(3.0, 5.0) : vec2(2.0, 3.0));
		vec2 at = start + vec2(float(stage) * (hash1(n * 2.7) - 0.5) * 2.0, 3.0 + float(stage) * 4.0);
		vec2 q = (vec2(x, y) - at) / (size * 0.5);
		if (dot(q, q) <= 1.0 && heat < 0.3) {
			heat = stage == 1 ? 0.6 : 0.35;
			tip = stage == 3 ? 1.0 : 0.6;
		}
	}
	vec4 col = vec4(0.0);
	if (heat > 1.05) {
		col = c_core;
	} else if (heat > 0.9) {
		col = c_yellow;
	} else if (heat > 0.74) {
		col = c_gold;
	} else if (heat > 0.55) {
		col = c_orange;
	} else if (heat > 0.3) {
		col = c_red;
	} else if (heat > 0.0) {
		col = tip > 0.65 ? c_ember : c_red;
	}
	// 밑동은 바닥에서 솟는 것처럼 고르지 않게 둥글립니다(반듯하게 잘리면 상자처럼 보임).
	float side = abs(x - 42.0) / 42.0;
	if (y < 1.0 + 15.0 * side * side + 3.0 * hash1(floor(x / 4.0) + seed)) {
		col = vec4(0.0);
	}
	COLOR = col * COLOR;
}
