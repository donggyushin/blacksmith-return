shader_type canvas_item;
// 화면보다 크게 그린 초상화를 또렷하게 줄여 그립니다(ui/dialog.gd). 그림에 밉맵이 있어야 합니다.
// 엔진이 하는 대로 밉맵만 읽으면 1280x720 과 1920x1080 화면에서 눈과 머리카락의 선이 뿌옇게 풀립니다.
// 화면의 한 점 안을 네 군데 나눠 읽어 고르게 섞고, 그 둘레와 다른 만큼을 KEEN 만큼 더해 선을 살립니다.

const float KEEN = 0.3;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

// 한 점의 둘레 네 군데의 평균. 비치는 점은 비치는 만큼만 셉니다. 그러지 않으면 몸의 가장자리에 바탕의 빛깔이 테두리처럼 묻어납니다.
vec4 mean(sampler2D art, vec2 at, vec2 across, vec2 down, float level) {
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 step_ = i == 0 ? vec2(0.125, 0.375) : i == 1 ? vec2(-0.375, 0.125) : i == 2 ? vec2(0.375, -0.125) : vec2(-0.125, -0.375);
		vec4 one = textureLod(art, at + across * step_.x + down * step_.y, max(level, 0.0));
		sum += vec4(one.rgb * one.a, one.a);
	}
	return vec4(sum.rgb / max(sum.a, 0.001), sum.a * 0.25);
}

void fragment() {
	vec2 across = dFdx(UV);
	vec2 down = dFdy(UV);
	float level = log2(max(length(across / TEXTURE_PIXEL_SIZE), 0.001));
	vec4 fine = mean(TEXTURE, UV, across, down, level - 1.0);
	vec4 wide = mean(TEXTURE, UV, across * 3.0, down * 3.0, level);
	COLOR = vec4(clamp(fine.rgb + (fine.rgb - wide.rgb) * KEEN, 0.0, 1.0), fine.a) * tint;
}
