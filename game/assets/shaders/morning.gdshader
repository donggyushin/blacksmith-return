shader_type canvas_item;
render_mode unshaded;
// 저녁 빛으로 칠해진 산속 그림을, 다 그려진 화면에서 읽어 맑은 아침으로 바꿉니다. 굴을 나온 아침(scripts/world/plan.gd)이 화면 전체에 덮습니다.
// 하늘빛(CanvasModulate)을 밝히는 것만으로는 밝은 바위가 먼저 날아가고 풀숲은 어둡게 남아서, 어두운 데를 더 많이 들어 올립니다.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
// 어두운 굴에서 막 나와 눈이 부신 정도. 1 이면 온통 하얗습니다
uniform float glare : hint_range(0.0, 1.0) = 0.0;
// 화면의 왼쪽 위가 세계의 어디인지와 화면이 담는 세계의 크기. 햇살이 카메라를 따라다니지 않게 합니다
uniform vec2 from = vec2(0.0);
uniform vec2 span = vec2(1280.0, 720.0);

const vec3 SUN = vec3(1.0, 0.95, 0.80);

float luma(vec3 c) {
	return dot(c, vec3(0.30, 0.59, 0.11));
}

vec3 day(vec3 c) {
	const vec3 K = vec3(3.5, 3.42, 2.80);
	c = max(c - 0.025, 0.0) / 0.975;
	float l = luma(c);
	float top = max(c.r, max(c.g, c.b));
	float low = min(c.r, min(c.g, c.b));
	vec3 up = 1.0 - pow(1.0 - c, K);
	// 빛깔이 진하고 밝은 것(옷, 불씨)은 색조를 지킵니다. 채널마다 들어 올리면 주황이 노랑으로 뜹니다
	vec3 own = c * min((1.0 - pow(1.0 - l, K.r)) / max(l, 0.001), 1.0 / max(top, 0.001));
	c = mix(up, own, 0.6 * smoothstep(0.55, 0.78, (top - low) / max(top, 0.001)) * smoothstep(0.40, 0.70, top));
	l = luma(c);
	c = l + (c - l) * 1.14;
	c *= 1.0 + smoothstep(0.40, 0.95, l) * vec3(0.05, 0.03, -0.03);              // 볕이 드는 데는 따뜻하고
	c += clamp(1.0 - l * 2.4, 0.0, 1.0) * vec3(0.008, 0.020, 0.045);             // 그늘은 하늘빛을 받아 서늘합니다
	float leaf = clamp((c.g - max(c.r, c.b) + 0.02) * 5.0, 0.0, 1.0);
	return c * (1.0 + leaf * vec3(0.06, 0.16, -0.04));
}

void fragment() {
	vec3 c = day(texture(screen, SCREEN_UV).rgb);
	// 왼쪽 위에서 비스듬히 쏟아지는 햇살. 굵고 가는 줄기가 겹치고, 저마다 아주 천천히 밝아졌다 옅어집니다. 굴 입구에는 걸리지 않아 굴 속이 어둡게 남습니다
	vec2 at = from + UV * span;
	float side = dot(at, normalize(vec2(1.0, -0.62)));
	float wide = 0.5 + 0.5 * sin(side * 0.0115 - 7.45 + 0.3 * sin(TIME * 0.17));
	float thin = 0.5 + 0.5 * sin(side * 0.049 - TIME * 0.11);
	float beam = smoothstep(0.42, 0.95, wide * (0.72 + 0.28 * thin));
	float far = UV.y * 0.80 + UV.x * 0.42;
	c = 1.0 - (1.0 - clamp(c, 0.0, 1.0)) * (1.0 - SUN * (0.46 * beam * smoothstep(1.02, 0.12, far) + 0.26 * smoothstep(0.60, 0.0, far)));
	// 눈이 익는 동안: 밝은 데부터 하얗게 날아가 있습니다
	c = 1.0 - pow(1.0 - clamp(c, 0.0, 1.0), vec3(1.0 + 7.0 * glare));
	COLOR = vec4(mix(c, vec3(1.0, 0.99, 0.95), smoothstep(0.35, 1.0, glare)), 1.0);
}
