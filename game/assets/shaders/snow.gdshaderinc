// 사람의 몸에 쌓인 눈(Figure.snow). sheet.gdshaderinc 를 먼저 부른 셰이더에서만 씁니다.
// 그림을 새로 그리지 않고, 몸의 윤곽에서 위를 보는 가장자리(머리, 어깨, 짐, 무릎)를 찾아 그 위에 소복이 얹습니다. 그래서 어느 동작, 어느 방향의 장에서도 눈은 늘 위쪽에 있습니다.
// 눈뭉치에 맞은 자국(splat)은 맞은 수만큼 몸 앞에 퍼져 붙고, 많이 맞을수록 발치에도 눈이 차오릅니다.
const vec3 SNOW_LIT = vec3(0.985, 0.985, 1.0);
const vec3 SNOW_MID = vec3(0.875, 0.915, 0.98);
const vec3 SNOW_LOW = vec3(0.64, 0.73, 0.88);
const int SNOW_FAR = 24;      // 위쪽 가장자리를 찾아보는 가장 먼 거리(px)

float snow_dice(float v) {
	return fract(sin(v * 12.9898 + 4.1) * 43758.5453);
}

// 가로로 wide 마다 오르내리는 둥근 너울 0~1.
float snow_lump(float x, float wide) {
	float at = x / wide;
	float f = fract(at);
	return mix(snow_dice(floor(at)), snow_dice(floor(at) + 1.0), f * f * (3.0 - 2.0 * f));
}

bool snow_solid(sampler2D skin, vec2 uv, vec2 pixel, float x, float y) {
	return sheet(skin, uv + vec2(x, y) * pixel, pixel).a >= 0.5;
}

// 이 점에서 옆으로 x 만큼 떨어진 줄을 따라 위로 올라가, 몸이 끝나는 데까지의 거리. 이 점이 이미 몸 밖이면 0, 너무 멀면 99.
float snow_roof(sampler2D skin, vec2 uv, vec2 pixel, float x, float room) {
	for (int i = 0; i <= SNOW_FAR; i++) {
		if (float(i) > room || !snow_solid(skin, uv, pixel, x, -float(i))) {
			return float(i);
		}
	}
	return 99.0;
}

// 몸이 끝난 자리(up 만큼 위)의 위가 트여 있는지. 머리 위로 든 눈뭉치나 팔 바로 밑의 좁은 틈에는 눈이 들지 않습니다.
bool snow_open(sampler2D skin, vec2 uv, vec2 pixel, float up, float room) {
	return up + 11.0 > room || !(snow_solid(skin, uv, pixel, 0.0, -up - 5.0) || snow_solid(skin, uv, pixel, 0.0, -up - 11.0));
}

// [빛깔, 덮는 정도]. ground 는 [칸의 크기, 칸 안에서 발의 높이, 키], much 는 쌓인 양 0~1, side 는 뒤집어 그리면 -1.
vec4 snow_on(sampler2D skin, vec2 uv, vec2 pixel, vec3 ground, float much, vec4 splat[6], float side) {
	vec2 cell = mod(floor(uv / pixel), ground.x);
	float high = ground.y - cell.y;                     // 발에서 잰 높이
	float lump = 0.75 * snow_lump(cell.x, 13.0) + 0.25 * snow_lump(cell.x + 77.0, 6.0);
	if (sheet(skin, uv, pixel).a < 0.5) {               // 몸 위로 소복이 솟은 만큼
		float heap = floor((1.0 + 4.5 * much) * (0.55 + 0.8 * lump));
		for (int i = 1; i <= 6; i++) {
			if (float(i) > heap || cell.y + float(i) >= ground.x) {
				break;
			}
			if (snow_solid(skin, uv, pixel, 0.0, float(i))) {
				bool even = snow_solid(skin, uv, pixel, -3.0, float(i) + 2.0) && snow_solid(skin, uv, pixel, 3.0, float(i) + 2.0);
				return even && snow_open(skin, uv, pixel, 0.0, cell.y) ? vec4(SNOW_LIT, 1.0) : vec4(0.0);
			}
		}
		return vec4(0.0);
	}
	for (int k = 0; k < 6; k++) {                       // 맞은 자국
		if (splat[k].z <= 0.0) {
			continue;
		}
		vec2 off = vec2(cell.x - ground.x * 0.5 + 0.5, high + 0.5) - splat[k].xy;
		float way = atan(off.y, off.x + 0.01);
		float turn = splat[k].w * 2.4;
		float wide = splat[k].z * (0.88 + 0.09 * sin(way * 3.0 + turn) + 0.07 * sin(way * 5.0 - turn * 1.7) + 0.04 * sin(way * 9.0 + turn * 3.1));
		float far = length(off);
		if (far < wide) {                               // 왼쪽 위에서 빛을 받는 둥근 덩이
			float away = length(off - vec2(-side, 1.0) * wide * 0.30);
			return vec4(away > wide * 1.12 ? SNOW_LOW : away > wide * 0.80 ? SNOW_MID : SNOW_LIT, 1.0);
		}
		for (int j = 0; j < 4; j++) {                   // 둘레에 튄 부스러기
			float lean = turn + float(j) * 1.7;
			if (length(off - vec2(cos(lean), sin(lean)) * splat[k].z * (1.22 + 0.16 * sin(lean * 3.0))) < 1.7) {
				return vec4(SNOW_MID, 1.0);
			}
		}
	}
	float sunk = (much - 0.30) * 46.0 * (0.65 + 0.6 * lump);      // 발치에 차오른 눈
	if (high < sunk) {
		return vec4(high > sunk - 1.5 ? SNOW_MID : SNOW_LIT, 1.0);
	}
	float crown = smoothstep(0.66, 0.74, high / ground.z);        // 머리. 얼굴까지 내려오지 않게 얇게 얹습니다
	float deep = mix(mix(3.0, 21.0, much) * (0.45 + 0.8 * lump), mix(3.5, 14.0, much) * (0.6 + 0.5 * lump), crown);
	float up = snow_roof(skin, uv, pixel, 0.0, cell.y);
	if (up > deep) {
		return vec4(0.0);
	}
	if (!snow_open(skin, uv, pixel, up, cell.y)) {
		return vec4(0.0);
	}
	float left = snow_roof(skin, uv, pixel, -4.0, cell.y);
	float right = snow_roof(skin, uv, pixel, 4.0, cell.y);
	if (min(left, right) > up + 6.0) {                  // 몸 안에 뚫린 작은 틈
		return vec4(0.0);
	}
	deep *= 1.0 - smoothstep(4.0, 9.0, up - min(left, right));      // 가파른 데에는 쌓이지 않습니다
	if (up > deep) {
		return vec4(0.0);
	}
	return vec4(up > deep - 1.4 ? SNOW_LOW : up > deep * 0.66 ? SNOW_MID : SNOW_LIT, 1.0);
}
