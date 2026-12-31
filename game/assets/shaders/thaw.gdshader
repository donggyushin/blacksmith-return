// 불에 닿아 녹아내리는 얼음덩이(world/thaw.gd). 닿은 자리(from)에서 양옆으로 front 만큼 번지며, 세로줄마다 위에서부터 흘러내려 낮아지고,
// 얼음 속에 불빛이 비쳐 따뜻하게 물듭니다. 줄마다 녹는 빠르기가 달라 꼭대기가 촛농처럼 들쭉날쭉해집니다.
shader_type canvas_item;

uniform sampler2D noise : repeat_enable, filter_nearest;
uniform vec2 from = vec2(0.0);      // 그림 안의 자리(px)
uniform float front = 0.0;          // 번진 거리(px). 0 이면 멀쩡합니다
uniform float gone = 0.0;           // 0 멀쩡함, 1 다 녹음
uniform float clock = 0.0;

void fragment() {
	if (front > 0.0) {
		vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
		vec2 p = (floor(UV * size / 2.0) + 0.5) * 2.0;      // 게임의 도트와 어울리게 2px 칸으로 끊습니다
		float reach = smoothstep(0.0, 150.0, front - abs(p.x - from.x));
		float lump = texture(noise, vec2(p.x * 0.0034, 0.37)).r * 0.65 + texture(noise, vec2(p.x * 0.0120, 0.71)).r * 0.35;
		float low = clamp(gone * reach * (0.42 + 0.80 * lump), 0.0, 0.86);
		float y = 1.0 - (1.0 - p.y / size.y) / (1.0 - low);
		vec4 c = vec4(0.0);
		if (y > 0.0) {
			c = texture(TEXTURE, vec2(p.x / size.x, y));
			float top = 1.0 - step(0.5, y > 0.016 ? texture(TEXTURE, vec2(p.x / size.x, y - 0.016)).a : 0.0);      // 젖어 번들거리는 꼭대기의 테
			float light = dot(c.rgb, vec3(0.30, 0.59, 0.11));
			float near = exp(-length((p - from) * vec2(0.0065, 0.0050))) * reach;
			float beat = 0.82 + 0.18 * sin(clock * 11.0 + p.x * 0.05) * sin(clock * 7.0);
			c.rgb = mix(c.rgb, c.rgb * vec3(1.10, 0.96, 0.80), reach * 0.7);
			c.rgb = mix(c.rgb, vec3(1.0, 0.56, 0.20) * (0.35 + 0.95 * light), near * beat * 0.72);      // 얼음 속에 비친 불빛. 더하지 않고 물들여, 하얀 얼음이 하얗게 날아가지 않습니다
			c.rgb += vec3(0.26, 0.24, 0.20) * top * reach;
		}
		COLOR = c;
	}
}
