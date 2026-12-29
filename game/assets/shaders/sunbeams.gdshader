shader_type canvas_item;
render_mode blend_add, unshaded;
// 서쪽 절벽 너머에서 비스듬히 드는 저녁 햇살(숯가마: scripts/world/kiln.gd). 절벽 쪽이 가장 밝고 안쪽으로 갈수록 옅어지며, 나무 사이로 든 것처럼 줄기가 져 있습니다.
// 빛줄기마다 넘어온 절벽에서 얼마나 멀어졌는지로 밝기를 정합니다. 절벽은 계단 모양이라 kiln.gd 의 _shafts 가 곧은 토막마다 띠를 하나씩 놓고, 그 토막의 끝이 어디인지를 UV 로 알려 줍니다.
// 도트 그림에 얹히는 것이라 자리는 2px 칸으로, 밝기는 몇 단계로 끊습니다.

uniform float power : hint_range(0.0, 1.0) = 1.0;
uniform vec3 warm : source_color = vec3(1.0, 0.62, 0.27);
uniform float slant;      // 빛줄기의 기울기
uniform float early;      // 절벽에 닿기 전, 골짜기의 허공에서부터 보이는 거리
uniform float reach;      // 볕이 닿는 거리

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = floor(at / 2.0) * 2.0;
	float across = p.y - p.x * slant;      // 줄기에 비껴 잰 자리
	float west = UV.x + UV.y * across - early;
	float far = clamp((p.x - west) / reach, 0.0, 1.0);
	float t = TIME * 0.10;
	float beam = 0.5 + 0.5 * sin(across * 0.0135 + sin(t) * 0.35);
	beam *= 0.55 + 0.45 * sin(across * 0.031 + 1.9 - t * 0.6);
	beam = smoothstep(0.18, 0.95, beam);
	float light = (0.10 + 0.34 * beam) * pow(1.0 - far, 1.6) * smoothstep(-60.0, 80.0, p.x - west + 200.0);
	light = floor(light * 26.0 + 0.5) / 26.0;
	COLOR = vec4(warm, light * power);
}
