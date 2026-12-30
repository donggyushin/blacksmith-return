shader_type canvas_item;
render_mode unshaded;
// 안개에 비친 그림자(world/shade_play.gd). 인형을 세운 작은 화면 한 장을 번지게 하고, 모닥불처럼 일렁이게 합니다. gone 이 오르면 바람에 오른쪽으로 흩어집니다.
uniform sampler2D grain : repeat_enable, filter_linear;
uniform vec4 ink : source_color = vec4(0.15, 0.065, 0.11, 0.92);
uniform float soft = 1.15;
uniform float gone = 0.0;
uniform float clock = 0.0;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * soft;
	float fog = texture(grain, UV * vec2(1.5, 0.55) - vec2(clock * 0.013, 0.0)).r;
	float fine = texture(grain, UV * vec2(3.6, 1.4) - vec2(clock * 0.03, -0.2)).r;
	float beat = sin(clock * 6.3) * 0.5 + sin(clock * 10.7 + 1.3) * 0.3 + sin(clock * 17.1) * 0.2;
	// 불이 흔들리면 그림자가 통째로 조금 커졌다 작아지고, 안개의 굴곡을 따라 휩니다
	vec2 uv = vec2(0.5, 0.86) + (UV - vec2(0.5, 0.86)) * (1.0 - 0.005 * beat);
	uv += (vec2(fog, fine) - 0.5) * vec2(0.010, 0.014);
	// 흩어질 때는 옅은 데부터 먼저, 멀리 밀려납니다
	float loose = gone * gone * (0.35 + fog);
	uv.x -= loose * 0.24;
	uv.y += loose * (fine - 0.35) * 0.30;
	px *= 1.0 + gone * 5.0;

	float dark = texture(TEXTURE, uv).a * 0.20;
	for (int i = 0; i < 8; i++) {
		float turn = float(i) * 0.7853982;
		dark += texture(TEXTURE, uv + vec2(cos(turn), sin(turn)) * px).a * 0.06;
		dark += texture(TEXTURE, uv + vec2(cos(turn + 0.39), sin(turn + 0.39)) * px * 2.0).a * 0.04;
	}
	float mask = clamp(fog * 0.65 + fine * 0.35, 0.0, 1.0);
	dark *= 1.0 - smoothstep(mask - 0.18, mask + 0.18, gone * 1.36 - 0.18);
	dark *= mix(0.78, 1.0, fog);
	vec2 rim = smoothstep(vec2(0.0), vec2(0.06, 0.10), UV) * smoothstep(vec2(0.0), vec2(0.06, 0.03), 1.0 - UV);
	COLOR = vec4(ink.rgb, dark * ink.a * rim.x * rim.y);
}
