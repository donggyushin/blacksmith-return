// 불빛을 받는 사람. from 쪽(불이 있는 방향, 그림 px)의 윤곽이 주황으로 타오르듯 밝아집니다.
shader_type canvas_item;
render_mode unshaded;

uniform vec2 from = vec2(0.0, -3.0);
uniform float lit = 0.0;
uniform float clock = 0.0;

void fragment() {
	float near = texture(TEXTURE, UV + from * TEXTURE_PIXEL_SIZE).a;
	float far = texture(TEXTURE, UV + from * 2.2 * TEXTURE_PIXEL_SIZE).a;
	float rim = clamp((1.0 - near) + (1.0 - far) * 0.45, 0.0, 1.0);
	float flick = 0.85 + 0.1 * sin(clock * 12.0) + 0.05 * sin(clock * 29.0);
	COLOR = vec4(COLOR.rgb + vec3(1.0, 0.47, 0.13) * rim * lit * flick * 0.85, COLOR.a);
}
