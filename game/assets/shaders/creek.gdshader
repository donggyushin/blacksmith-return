shader_type canvas_item;
// 개울의 물결. 흰 자리만 물이고, 두 픽셀 단위로 끊어 도트에 맞춥니다. 물은 화면 아래로 흐릅니다.
// 조금 어두운 자리(journey_ground.py 의 FLOW)의 물은 옆으로 흐릅니다: 170 은 서쪽, 212 는 동쪽.

// 1 이면 한낮의 맑은 물. 어두운 골을 깔지 않고 물비늘만 밝게 흐릅니다(맵 json 의 sky 가 밝은 맵).
uniform float day = 0.0;
// 1 이면 멀리 내려다보이는 강(vista.gd). 물살은 보이지 않고 볕에 반짝이는 점만 있습니다.
uniform float far = 0.0;
// 먼 강에 비친 달빛의 정도(밤). 물 전체가 은은하게 밝고, 잔물결이 반짝입니다.
uniform float moon = 0.0;

float dice(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float water = texture(TEXTURE, UV).r;
	if (water < 0.5) {      // 거의 모든 점이 여기입니다. 물결을 셈하지 않아 큰 화면에서도 빠릅니다
		COLOR = vec4(0.0);
	} else {
		vec2 spot = floor(UV / TEXTURE_PIXEL_SIZE / 2.0);
		float t = floor(TIME * 12.0) / 12.0;
		float bend = 3.0 * sin(spot.y * 0.05);
		float fast = soft(vec2((spot.x + bend) * 0.30, spot.y * 0.075 - t * 2.6));
		float slow = soft(vec2((spot.x - bend) * 0.11, spot.y * 0.040 - t * 1.1) + 40.0);
		if (water > 0.5 && water < 0.9) {
			float along = spot.x + (water < 0.75 ? 1.0 : -1.0) * t * 9.0;
			bend = 3.0 * sin(spot.x * 0.05);
			fast = soft(vec2(along * 0.060, (spot.y + bend) * 0.44));
			slow = soft(vec2(along * 0.034, (spot.y - bend) * 0.24) + 40.0);
		}
		float x = fast * 0.6 + slow * 0.4;
		vec4 color = vec4(0.0);
		if (x > 0.74) color = vec4(0.74, 0.87, 0.94, 0.85);
		else if (x > 0.66) color = vec4(0.42, 0.62, 0.78, 0.55);
		else if (x < 0.30) color = vec4(0.05, 0.12, 0.24, 0.35);
		if (day > 0.0) {      // 0 과 1 사이에서는 두 물빛이 섞입니다(걷는 동안 해가 기우는 맵)
			vec4 clear = vec4(0.0);
			if (x > 0.77) clear = vec4(0.97, 1.0, 1.0, 0.80);
			else if (x > 0.70) clear = vec4(0.72, 0.95, 0.97, 0.50);
			else if (x < 0.24) clear = vec4(0.04, 0.42, 0.56, 0.22);
			color = mix(color, clear, day);
		}
		if (far > 0.5) {
			vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE);
			float glint = soft(vec2(cell.x * 0.21, cell.y * 0.33 - t * 0.9)) * 0.55 + soft(vec2(cell.x * 0.05 + t * 0.10, cell.y * 0.08) + 7.0) * 0.45;
			color = glint > 0.76 ? vec4(1.0, 1.0, 1.0, 0.75) : (glint > 0.71 ? vec4(0.80, 0.96, 0.98, 0.45) : vec4(0.0));
			if (moon > 0.0) {      // 밤하늘빛이 곱해진 뒤에도 밝게 남도록 1 을 넘겨 적습니다
				vec4 silver = glint > 0.72 ? vec4(2.3, 2.2, 1.35, 0.95) : (glint > 0.60 ? vec4(1.75, 1.85, 1.30, 0.62) : vec4(1.15, 1.45, 1.20, 0.34));
				color = mix(color, silver, moon);
			}
		}
		COLOR = color;
	}
}
