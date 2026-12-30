// 숲에 흐르는 안개(world/mist.gd)의 셈. 바닥에 깔린 안개(mist.gdshader)와 그 위에 선 나무와 바위(misty.gdshader)가 같은 값을 읽습니다.
// 얼마나 보이는지는 mist.gd 의 seen 도 같은 식으로 셈합니다. 한쪽을 고치면 다른 쪽도 고칩니다.

const int MIST_MOST = 12;             // mist.gd 의 MOST
const float MIST_SQUASH = 0.77;       // Rules.SQUASH

uniform sampler2D mist_lie : filter_linear;       // 안개가 고이는 자리(맵을 줄인 회색 그림). 가운데 회색이 맵의 짙기 그대로이고, 검은 데는 늘 맑고, 흰 데는 두 배로 짙습니다
uniform sampler2D mist_grain : filter_linear, repeat_enable;      // 안개의 결(tools/art/mist_grain.py)
uniform vec2 mist_size = vec2(1.0);               // 맵의 크기
uniform float mist_level = 0.0;                   // 지금의 짙기 0~1
uniform vec4 mist_lamps[12];                      // 안개를 걷는 것들: 자리 x, y, 둘레, 세기
uniform int mist_count = 0;
uniform vec3 mist_pale = vec3(0.95, 0.85, 0.82);  // 안개의 밝은 덩이와
uniform vec3 mist_deep = vec3(0.83, 0.64, 0.61);  // 그늘진 골

/** 그 자리의 안개를 사람과 불이 얼마나 걷는지. 하나뿐이면 그 둘레에서 0.5 이고, 가까이 모이면 더해져 걷힌 자리가 넓어집니다. */
float mist_lit(vec2 at) {
	float sum = 0.0;
	for (int i = 0; i < mist_count; i++) {
		vec2 off = (at - mist_lamps[i].xy) / vec2(1.0, MIST_SQUASH);
		sum += mist_lamps[i].w * exp2(-dot(off, off) / (mist_lamps[i].z * mist_lamps[i].z));
	}
	return sum;
}

/** 아무도 걷지 않았을 때 그 자리의 짙기 0~1. */
float mist_thick(vec2 at) {
	return clamp(mist_level * textureLod(mist_lie, at / mist_size, 0.0).r * 2.0, 0.0, 1.0);
}

float mist_open(float lit) {
	return smoothstep(0.25, 0.75, lit);
}

/** 그 자리에 선 것이 안개에 묻히는 정도 0~1. */
float mist_hides(vec2 at) {
	float thick = mist_thick(at);
	return thick <= 0.0 ? 0.0 : pow(thick, 1.3) * (1.0 - mist_open(mist_lit(at)));
}
