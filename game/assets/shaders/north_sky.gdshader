shader_type canvas_item;
render_mode unshaded;
// 고갯마루의 하늘(horizon.gd). 위에서 지평선까지 세 빛깔이 이어지고 해의 둘레가 밝습니다. 밤에는 별이 뜨고 은하수가 비스듬히 흐릅니다. 두 픽셀 단위로 끊어 도트에 맞춥니다.

uniform vec4 top : source_color = vec4(0.3, 0.65, 0.96, 1.0);
uniform vec4 mid : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform vec4 low : source_color = vec4(0.8, 0.9, 1.0, 1.0);
uniform vec4 glow : source_color = vec4(0.0);
uniform float low_at = 116.0;      // 지평선이 있는 줄(화면의 위 끝에서)
uniform float span = 190.0;        // 지평선에서 이만큼 위까지 빛깔이 바뀝니다
uniform float slide = 0.0;         // 카메라가 옆으로 간 만큼 하늘이 밀린 정도
uniform vec2 sun = vec2(0.0);
uniform float stars = 0.0;
const vec2 RIVER = vec2(1150.0, 3860.0);      // 은하수가 지나는 자리. 왼쪽 위에서 호수 쪽으로 내려옵니다
varying vec2 at;

float dice(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bell(float x) { return exp(-x * x); }

// 별 한 겹. size 는 칸의 크기, many 는 별이 뜬 칸의 몫입니다. 저마다 천천히 깜박입니다.
float star(vec2 p, float size, float many, float salt) {
	vec2 cell = floor(p / size) + salt;
	vec2 seat = floor(vec2(dice(cell), dice(cell + 9.0)) * (size * 0.5 - 1.0)) * 2.0;
	float on = step(1.0 - many, dice(cell + 4.0)) * step(length(floor((mod(p, size) - seat) / 2.0)), 0.1);
	return on * (0.62 + 0.38 * sin(TIME * (0.8 + dice(cell + 2.0)) + dice(cell + 6.0) * 6.28));
}

// 드물게 뜨는 큰 별. 위아래와 옆으로 빛이 조금 번집니다.
float gem(vec2 p, float size, float many) {
	vec2 cell = floor(p / size) + 73.0;
	vec2 seat = 8.0 + floor(vec2(dice(cell), dice(cell + 9.0)) * (size - 18.0) * 0.5) * 2.0;
	vec2 off = abs(floor((mod(p, size) - seat) / 2.0));
	float arm = off.x * off.y == 0.0 ? max(0.0, 1.0 - 0.42 * (off.x + off.y)) : 0.0;
	return step(1.0 - many, dice(cell + 4.0)) * arm * (0.70 + 0.30 * sin(TIME * (0.6 + dice(cell + 2.0)) + dice(cell + 6.0) * 6.28));
}

// 부드럽게 이어지는 잡음.
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, p - i);
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = floor(at / 2.0) * 2.0;
	float h = clamp(1.0 - (low_at - p.y) / span, 0.0, 1.0);
	h = floor(h * 30.0 + dice(p) * 0.9) / 30.0;                                    // 빛깔이 층층이 겹쳐 넘어갑니다
	vec3 sky = h < 0.55 ? mix(top.rgb, mid.rgb, h / 0.55) : mix(mid.rgb, low.rgb, (h - 0.55) / 0.45);
	float near = clamp(1.0 - abs(p.x - sun.x) / 900.0, 0.0, 1.0);
	sky = mix(sky, glow.rgb, glow.a * near * near * smoothstep(0.25, 1.0, h));
	float far = distance(p, sun);
	sky = mix(sky, vec3(1.0, 0.93, 0.74), glow.a * 0.62 * smoothstep(110.0, 18.0, far));
	if (stars > 0.0) {
		vec2 q = p + vec2(slide, 4000.0 - floor(low_at / 2.0) * 2.0);                 // 별은 산과 함께 움직입니다
		vec2 way = vec2(dot(q - RIVER, vec2(0.90, 0.436)), dot(q - RIVER, vec2(-0.436, 0.90)));      // 은하수를 따라간 거리와, 한가운데에서 벗어난 거리
		float wisp = cloud(way / vec2(90.0, 30.0)) * 0.5 + cloud(way / vec2(34.0, 13.0)) * 0.3 + cloud(way / vec2(12.0, 7.0)) * 0.2;
		float rift = 0.75 * bell((way.y + 26.0 * cloud(vec2(way.x / 80.0, 3.0)) - 18.0) / 11.0) * smoothstep(0.25, 0.6, cloud(vec2(way.x / 130.0, 9.0)));      // 가운데를 가르는 어두운 골
		float heart = bell(way.y / 44.0);
		float milk = (0.55 * heart + 0.45 * bell(way.y / 105.0)) * (0.25 + 1.1 * wisp) * (1.0 - rift);
		sky += mix(vec3(0.13, 0.17, 0.38), vec3(0.36, 0.33, 0.46), heart * wisp) * floor(milk * stars * 9.0 + dice(p) * 0.9) / 9.0 * (1.0 - 0.8 * h);
		float lit = star(q, 22.0, 0.42, 0.0) + 0.7 * star(q, 12.0, 0.24 + 0.5 * milk, 31.0) + 0.42 * star(q, 6.0, 0.10 + 0.5 * milk, 57.0) + gem(q, 104.0, 0.55);
		sky = mix(sky, vec3(0.90, 0.94, 1.0), min(lit, 1.0) * stars * (1.0 - 0.6 * h));
	}
	sky = mix(sky, vec3(1.0, 0.97, 0.86), step(far, 17.0) * step(0.05, glow.a));      // 해
	COLOR = vec4(sky, 1.0);
}
