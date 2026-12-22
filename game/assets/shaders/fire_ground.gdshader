// 불이 지나간 바닥. 그을린 땅이 갈라지고, 틈이 녹은 쇠처럼 달아올라 숨 쉬듯 밝아집니다.
// 세로로 달려온 자국(run)과 가로로 갈라진 자국(reach)을 함께 그립니다. 좌표는 가로줄 가운데가 0 입니다.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 size = vec2(1640.0, 620.0);
uniform float line_y = 420.0;
uniform float clock = 0.0;
uniform float run = 0.0;
uniform float run_from = 310.0;
uniform float reach = 0.0;
uniform float glow = 1.0;
uniform float cool = 0.0;         // 세로 자국이 식은 정도(1 이면 그을음만 남음)

vec2 spot(vec2 c) {
	return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
}

// 가장 가까운 두 점의 거리 차이. 0 에 가까우면 갈라진 틈입니다.
float gap(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	float a = 9.0;
	float b = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			float d = length(o + spot(cell + o) - f);
			if (d < a) {
				b = a;
				a = d;
			} else if (d < b) {
				b = d;
			}
		}
	}
	return b - a;
}

void fragment() {
	vec2 p = (floor(UV * size / 2.0) + 0.5) * 2.0;
	vec2 q = vec2(p.x - size.x * 0.5, p.y - line_y);
	float rough = texture(noise, q * 0.004).r - 0.5;
	float rough2 = texture(noise, q * 0.013 + 0.3).r - 0.5;
	float curve = sin(q.x * 0.011) * 9.0 + sin(q.x * 0.037) * 5.0;
	float across = abs(q.y - curve) / 0.77 + max(abs(q.x) - reach, 0.0) * 1.6 + (reach < 1.0 ? 999.0 : 0.0);
	float top = -run_from;
	float down = top + run;
	float along = abs(q.x - sin(q.y * 0.03) * 10.0) + max(max(top - q.y, q.y - down), 0.0) * 1.6 + (run < 1.0 ? 999.0 : 0.0);
	float d = min(across, along) + rough * 60.0 + rough2 * 22.0;
	float burnt = 1.0 - smoothstep(14.0, 74.0, d);
	float hot = (1.0 - smoothstep(0.0, 66.0, d)) * mix(1.0, 1.0 - smoothstep(20.0, 70.0, across), cool);
	float g = gap((q / vec2(1.0, 0.77) + rough * 26.0) / 27.0);
	float g2 = gap((q / vec2(1.0, 0.77) + 91.0 + rough2 * 16.0) / 12.0);
	float vein = (1.0 - smoothstep(0.02, 0.15, g)) + 0.45 * (1.0 - smoothstep(0.02, 0.16, g2)) * hot;
	float pulse = 0.72 + 0.28 * sin(clock * 2.6 + texture(noise, q * 0.002).r * 14.0);
	float lava = vein * hot * pulse * glow;
	vec3 molten = mix(vec3(0.75, 0.08, 0.01), vec3(1.0, 0.72, 0.25), smoothstep(0.25, 0.95, lava)) * smoothstep(0.03, 0.4, lava);
	// 땅에 넓게 비치는 빛.
	float near = exp(-max(min(across, along + cool * 400.0), 0.0) / 105.0);
	float flick = 0.86 + 0.09 * sin(clock * 11.0) + 0.05 * sin(clock * 27.0);
	vec2 rim = smoothstep(vec2(0.0), vec2(0.12, 0.16), UV) * smoothstep(vec2(0.0), vec2(0.12, 0.16), 1.0 - UV);
	vec3 light = vec3(1.0, 0.36, 0.09) * near * 0.42 * flick * glow * rim.y;
	COLOR = vec4(molten + light * (1.0 - burnt * 0.55), burnt * mix(0.82, across < along ? 0.82 : 0.5, cool));
}
