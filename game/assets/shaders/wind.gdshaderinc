// 풀밭을 지나는 바람의 결. 땅(meadow.gdshader)과 그 위에 선 풀(sway.gdshader)이 같은 결을 읽어 함께 눕습니다.

uniform sampler2D grain : filter_linear, repeat_enable;       // 아무렇게나 밝은 점이 찍힌 256x256 의 그림(ground.gd 의 _grain). 점마다 셈으로 뽑으면 큰 화면에서 느립니다

float dice(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float soft(vec2 p) {
	vec2 i = floor(p);
	return textureLod(grain, (i + smoothstep(0.0, 1.0, p - i) + 0.5) / 256.0, 0.0).r;
}

/** 맵의 자리 spot 을 지금 지나는 바람의 세기 0~1. 넓은 물결 안에 잔물결이 섞여 왼쪽에서 오른쪽으로 갑니다. */
float gust(vec2 spot, float t) {
	float along = dot(spot, vec2(0.94, 0.34));
	float across = dot(spot, vec2(-0.34, 0.94)) * 1.5;
	float much = soft(vec2(along * 0.0036 - t * 0.62, across * 0.0011)) * 0.62 + soft(vec2(along * 0.0105 - t * 1.75, across * 0.0052) + 31.0) * 0.38;
	return smoothstep(0.50, 0.78, much);
}
