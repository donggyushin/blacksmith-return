// 타는 나무 더미. 불이 닿은 자리(from)에서 front 만큼 번지며 까맣게 그을고, 번지는 앞머리와 나무 사이의 틈이 벌겋게 달아오릅니다.
// 틈은 그림에서 가장 어두운 점(윤곽선과 그늘)입니다. 그래서 다 타도록 널빤지와 통나무의 모양이 그대로 보입니다.
// 굴의 불빛은 그대로 받습니다. 달아오른 빛은 어두운 하늘빛에 눌리지 않게 세게 더합니다.
shader_type canvas_item;

uniform sampler2D noise : repeat_enable, filter_nearest;
uniform vec2 from = vec2(0.0);      // 그림 안의 자리(px)
uniform float front = 0.0;          // 번진 거리(px). 0 이면 멀쩡합니다
uniform float heat = 0.0;           // 0 막 붙음, 1 무너지기 직전
uniform float clock = 0.0;

void fragment() {
	if (front > 0.0) {
		// 게임의 도트와 어울리게 2px 칸으로 끊습니다.
		vec2 p = (floor(UV / TEXTURE_PIXEL_SIZE / 2.0) + 0.5) * 2.0;
		float gone = front - length(p - from) - (texture(noise, p * 0.0060).r - 0.5) * 110.0;
		float burnt = smoothstep(0.0, 60.0, gone);
		float edge = smoothstep(-12.0, 2.0, gone) * (1.0 - smoothstep(4.0, 30.0, gone));
		float gap = 1.0 - smoothstep(0.17, 0.31, dot(COLOR.rgb, vec3(0.30, 0.59, 0.11)));
		gap *= 1.0 - smoothstep(0.86, 0.95, UV.y);      // 땅에 닿은 밑변은 한 줄로 빛나지 않습니다
		float live = smoothstep(0.30, 0.68, texture(noise, p * 0.0050 + vec2(0.3, clock * 0.07)).r + heat * 0.30);
		COLOR.rgb *= mix(vec3(1.0), vec3(0.42, 0.30, 0.27), burnt);
		COLOR.rgb += vec3(2.4, 0.95, 0.22) * edge * (0.35 + 0.65 * gap);
		COLOR.rgb += (vec3(1.25, 0.30, 0.04) * gap + vec3(0.20, 0.04, 0.01)) * burnt * live * (0.7 + 0.6 * heat);
	}
}
