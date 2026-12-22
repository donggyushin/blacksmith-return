shader_type canvas_item;
// 개울의 물결. 흰 자리만 물이고, 두 픽셀 단위로 끊어 도트에 맞춥니다. 물은 화면 아래로 흐릅니다.

float dice(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float water = texture(TEXTURE, UV).r;
	vec2 spot = floor(UV / TEXTURE_PIXEL_SIZE / 2.0);
	float t = floor(TIME * 12.0) / 12.0;
	float bend = 3.0 * sin(spot.y * 0.05);
	float fast = soft(vec2((spot.x + bend) * 0.30, spot.y * 0.075 - t * 2.6));
	float slow = soft(vec2((spot.x - bend) * 0.11, spot.y * 0.040 - t * 1.1) + 40.0);
	float x = fast * 0.6 + slow * 0.4;
	vec4 color = vec4(0.0);
	if (x > 0.74) color = vec4(0.74, 0.87, 0.94, 0.85);
	else if (x > 0.66) color = vec4(0.42, 0.62, 0.78, 0.55);
	else if (x < 0.30) color = vec4(0.05, 0.12, 0.24, 0.35);
	COLOR = vec4(color.rgb, color.a * step(0.5, water));
}
