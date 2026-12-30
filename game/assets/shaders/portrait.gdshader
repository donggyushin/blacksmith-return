shader_type canvas_item;
// 화면보다 크게 그린 초상화를 또렷하게 줄여 그립니다(ui/dialog.gd). 그림에 밉맵이 있어야 합니다.
// 엔진이 하는 대로 밉맵만 읽으면 1280x720 과 1920x1080 화면에서 눈과 머리카락의 선이 뿌옇게 풀립니다.
// 화면의 한 점 안을 네 군데 나눠 읽어 고르게 섞고, 그 둘레와 다른 만큼을 KEEN 만큼 더해 선을 살립니다.
// TEXTURE 를 함수에 넘기면 창 없는 시험(--headless)에서 엔진이 오류를 한 줄 적어서, 모두 fragment 안에서 읽습니다.

const float KEEN = 0.3;
const vec2 SPOTS[4] = { vec2(0.125, 0.375), vec2(-0.375, 0.125), vec2(0.375, -0.125), vec2(-0.125, -0.375) };

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 across = dFdx(UV);
	vec2 down = dFdy(UV);
	float level = log2(max(length(across / TEXTURE_PIXEL_SIZE), 0.001));
	vec4 fine = vec4(0.0);      // 한 점 안의 평균
	vec4 wide = vec4(0.0);      // 그 둘레의 평균
	for (int i = 0; i < 4; i++) {
		vec2 off = across * SPOTS[i].x + down * SPOTS[i].y;
		vec4 inner = textureLod(TEXTURE, UV + off, max(level - 1.0, 0.0));
		vec4 outer = textureLod(TEXTURE, UV + off * 3.0, max(level, 0.0));
		// 비치는 점은 비치는 만큼만 셉니다. 그러지 않으면 몸의 가장자리에 바탕의 빛깔이 테두리처럼 묻어납니다
		fine += vec4(inner.rgb * inner.a, inner.a);
		wide += vec4(outer.rgb * outer.a, outer.a);
	}
	fine.rgb /= max(fine.a, 0.001);
	wide.rgb /= max(wide.a, 0.001);
	COLOR = vec4(clamp(fine.rgb + (fine.rgb - wide.rgb) * KEEN, 0.0, 1.0), fine.a * 0.25) * tint;
}
