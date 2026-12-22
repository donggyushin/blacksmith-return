// 불 위로 말려 올라가는 검은 연기. 아래쪽은 불빛을 받아 붉습니다. 가운데는 비워 뒤에 선 사람을 가리지 않습니다.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 size = vec2(1640.0, 520.0);
uniform float clock = 0.0;
uniform float power = 0.0;

void fragment() {
	vec2 p = (floor(UV * size / 2.0) + 0.5) * 2.0;
	float x = p.x - size.x * 0.5;
	float up = size.y - p.y;
	float w = texture(noise, vec2(x * 0.0012, up * 0.0013 - clock * 0.07)).r - 0.5;
	float a = texture(noise, vec2((x + w * 190.0) * 0.0017, up * 0.0021 - clock * 0.15)).r;
	float b = texture(noise, vec2((x + w * 120.0) * 0.0052, up * 0.0058 - clock * 0.27)).r;
	float d = smoothstep(0.42, 0.78, a * 0.68 + b * 0.32);
	d *= smoothstep(20.0, 190.0, up) * smoothstep(0.0, 0.4, UV.y) * mix(0.12, 1.0, smoothstep(90.0, 340.0, abs(x)));
	vec3 col = mix(vec3(0.42, 0.12, 0.05), vec3(0.055, 0.045, 0.06), smoothstep(70.0, 290.0, up + b * 80.0));
	COLOR = vec4(col, d * 0.72 * power);
}
