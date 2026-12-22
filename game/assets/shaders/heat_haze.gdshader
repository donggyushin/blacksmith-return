// 불 위의 공기가 열기로 일렁입니다. 뒤에 그려진 화면을 조금 밀어 다시 그립니다.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float clock = 0.0;
uniform float power = 0.0;

void fragment() {
	float a = texture(noise, vec2(UV.x * 3.4, UV.y * 1.1 + clock * 0.55)).r - 0.5;
	float b = texture(noise, vec2(UV.x * 7.0 + 0.4, UV.y * 2.2 + clock * 0.95)).r - 0.5;
	float mask = smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.82, UV.y) * power;
	COLOR = vec4(texture(screen, SCREEN_UV + vec2(a + b * 0.6, b * 0.5) * 0.0115 * mask).rgb, 1.0);
}
