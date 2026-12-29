shader_type canvas_item;
render_mode unshaded;
// 고갯마루의 하늘(horizon.gd). 위에서 지평선까지 세 빛깔이 이어지고 해의 둘레가 밝습니다. 밤에는 별이 뜹니다. 두 픽셀 단위로 끊어 도트에 맞춥니다.

uniform vec4 top : source_color = vec4(0.3, 0.65, 0.96, 1.0);
uniform vec4 mid : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform vec4 low : source_color = vec4(0.8, 0.9, 1.0, 1.0);
uniform vec4 glow : source_color = vec4(0.0);
uniform float low_at = 116.0;      // 지평선이 있는 줄(화면의 위 끝에서)
uniform float slide = 0.0;         // 카메라가 옆으로 간 만큼 하늘이 밀린 정도
uniform vec2 sun = vec2(0.0);
uniform float stars = 0.0;
varying vec2 at;

float dice(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = floor(at / 2.0) * 2.0;
	float h = clamp(1.0 - (low_at - p.y) / 190.0, 0.0, 1.0);                        // 지평선에서 190px 위까지 빛깔이 바뀝니다
	h = floor(h * 30.0 + dice(p) * 0.9) / 30.0;                                    // 빛깔이 층층이 겹쳐 넘어갑니다
	vec3 sky = h < 0.55 ? mix(top.rgb, mid.rgb, h / 0.55) : mix(mid.rgb, low.rgb, (h - 0.55) / 0.45);
	float near = clamp(1.0 - abs(p.x - sun.x) / 900.0, 0.0, 1.0);
	sky = mix(sky, glow.rgb, glow.a * near * near * smoothstep(0.25, 1.0, h));
	float far = distance(p, sun);
	sky = mix(sky, vec3(1.0, 0.93, 0.74), glow.a * 0.62 * smoothstep(110.0, 18.0, far));
	if (stars > 0.0) {
		vec2 cell = floor((p + vec2(slide, 0.0)) / 22.0);
		vec2 seat = floor(vec2(dice(cell), dice(cell + 9.0)) * 10.0) * 2.0;
		float lit = step(0.62, dice(cell + 4.0)) * step(length(floor((mod(p + vec2(slide, 0.0), 22.0) - seat) / 2.0)), 0.1);
		float beat = 0.62 + 0.38 * sin(TIME * (0.8 + dice(cell + 2.0)) + dice(cell + 6.0) * 6.28);
		sky = mix(sky, vec3(0.90, 0.94, 1.0), lit * beat * stars * (1.0 - 0.6 * h));
	}
	sky = mix(sky, vec3(1.0, 0.97, 0.86), step(far, 17.0) * step(0.05, glow.a));      // 해
	COLOR = vec4(sky, 1.0);
}
