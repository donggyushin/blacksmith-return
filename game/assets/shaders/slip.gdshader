shader_type canvas_item;
// 큰 나무가 이고 있던 눈이 꼭대기부터 미끄러져 내리는 모습(world/avalanche.gd). 눈을 인 그림을 초록 잎의 그림 위에 겹쳐 두고, 떨어진 데부터 지웁니다.
// 눈은 송이처럼 큼직한 덩이로 떨어져 나가고, 떨어지기 직전에 아래로 처집니다.
uniform float front : hint_range(0.0, 1.0) = 0.0;      // 0 그대로, 1 다 쏟아짐

float dice(vec2 v) {
	return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453);
}

// 가로세로 wide 마다 오르내리는 둥근 너울 0~1.
float lump(vec2 at, float wide) {
	vec2 c = floor(at / wide);
	vec2 f = fract(at / wide);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(c), dice(c + vec2(1.0, 0.0)), f.x), mix(dice(c + vec2(0.0, 1.0)), dice(c + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = floor(UV / TEXTURE_PIXEL_SIZE / 2.0) * 2.0;
	float when = 0.60 * UV.y + 0.30 * lump(at, 92.0) + 0.10 * lump(at + 31.0, 26.0);
	float gone = front * 1.12 - when - 0.06;
	float sag = floor(smoothstep(-0.12, 0.0, gone) * 9.0) * 2.0;
	vec4 snow = texture(TEXTURE, UV - vec2(0.0, sag) * TEXTURE_PIXEL_SIZE);
	COLOR *= vec4(snow.rgb, gone > 0.0 ? 0.0 : snow.a);
}
