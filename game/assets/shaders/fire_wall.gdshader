// 큰 불길. 끊김 없는 잡음 그림을 여러 번 겹쳐, 아래에서 위로 타오르며 갈라지고 뜯겨 나가는 불을 그립니다.
// 벽(half_width = 0): 가운데에서 reach 만큼 양옆으로 번집니다. 기둥(half_width > 0): 위로 가늘어지는 불기둥입니다.
// 빛을 더하고(rgb) 뒤를 조금만 가리려고(a) premultiplied alpha 로 섞습니다.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 size = vec2(1640.0, 440.0);
uniform float clock = 0.0;
uniform float seed = 0.0;
uniform float tall = 200.0;       // 불꽃의 평균 높이(px)
uniform float power = 0.0;        // 0 꺼짐, 1 평소, 그 위는 솟구침
uniform float reach = 0.0;
uniform float half_width = 0.0;
uniform float part = 0.0;         // 1 이면 가운데가 낮아져 뒤에 선 사람이 드러남
uniform float deep = 0.0;         // 1 이면 뒤쪽 불(어둡고 붉음)

const float BASE = 40.0;          // 사각형 아래 끝에서 불의 밑동까지

float n(vec2 p) {
	return texture(noise, p).r;
}

vec3 ramp(float h) {
	vec3 c = mix(vec3(0.10, 0.008, 0.004), vec3(0.62, 0.055, 0.012), smoothstep(0.0, 0.22, h));
	c = mix(c, vec3(1.0, 0.27, 0.03), smoothstep(0.18, 0.45, h));
	c = mix(c, vec3(1.0, 0.62, 0.13), smoothstep(0.42, 0.72, h));
	return mix(c, vec3(1.0, 0.95, 0.70), smoothstep(0.70, 1.05, h));
}

void fragment() {
	// 게임의 도트와 어울리게 2px 칸으로 끊습니다.
	vec2 p = (floor(UV * size / 2.0) + 0.5) * 2.0;
	float x = p.x - size.x * 0.5;
	float y = size.y - BASE - p.y;
	float t = clock;
	float grow = 1.0;
	float lift = 1.0;
	if (half_width <= 0.0) {
		y += sin(x * 0.011) * 9.0 + sin(x * 0.037) * 5.0;
		float edge = reach - abs(x);
		grow = smoothstep(0.0, 90.0, edge);
		// 번져 나가는 앞머리는 더 높이 솟습니다.
		lift = 1.0 + 0.9 * exp(-pow((edge - 100.0) / 70.0, 2.0));
		lift *= mix(1.0, mix(0.36, 1.25, smoothstep(50.0, 330.0, abs(x))), part);
	}
	float up = max(y, 0.0);
	// 큰 소용돌이가 불꽃을 좌우로 휘고, 위로 갈수록 크게 흔들립니다.
	float bend = n(vec2(x * 0.0011 + seed, up * 0.0016 - t * 0.33)) - 0.5;
	float curl = n(vec2(x * 0.0042 - seed, up * 0.0050 - t * 0.80)) - 0.5;
	float wx = x + bend * min(up, 200.0) * 0.95 + curl * min(up, 120.0) * 0.45;
	float high = tall * power * grow * lift * (0.42 + 1.15 * n(vec2(wx * 0.0019 + seed * 2.0, t * 0.17)));
	float v = up / max(high, 1.0);
	float body = n(vec2(wx * 0.0046 + seed, up * 0.0021 - t * 0.62));
	float fine = n(vec2(wx * 0.0125, up * 0.0052 - t * 1.25 + seed));
	float wisp = n(vec2(wx * 0.0270 - seed, up * 0.0110 - t * 1.90));
	float mass = body * 0.56 + fine * 0.30 + wisp * 0.14;
	float heat = (mass - 0.5) * 2.5 + 0.92 - v * 1.12;
	float wide = 0.0;
	if (half_width > 0.0) {
		wide = abs(wx) / (half_width * (1.0 - 0.62 * clamp(v, 0.0, 1.0)));
		heat -= wide * wide * 0.85;
	}
	heat *= smoothstep(0.0, 0.25, power * grow);
	// 밑동은 고르지 않게 바닥에 녹아듭니다.
	heat *= smoothstep(-12.0, 9.0, y - fine * 14.0);
	heat = clamp(heat, 0.0, 1.15);
	float shape = smoothstep(0.02, 0.24, heat);
	vec3 col = ramp(mix(heat, heat * 0.62, deep)) * mix(1.12, 0.8, deep);
	// 불꽃 둘레로 번지는 빛.
	float halo = exp(-up / max(high * 0.8, 1.0)) * smoothstep(-BASE, 0.0, y) * grow * min(power, 1.6);
	if (half_width > 0.0) {
		halo *= exp(-pow(x / (half_width * 1.25), 2.0)) * 0.4;
	}
	halo *= smoothstep(0.0, 60.0, p.y) * 0.30 * (0.85 + 0.15 * sin(t * 13.0 + seed));
	COLOR = vec4(col * shape + vec3(1.0, 0.30, 0.07) * halo * (1.0 - shape * 0.7), shape * mix(0.86, 0.6, deep)) * COLOR.a;
}
