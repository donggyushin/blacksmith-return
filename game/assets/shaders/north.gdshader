shader_type canvas_item;
render_mode unshaded;
// 고갯마루에서 보이는 먼 산과 붉은 언덕, 구름(horizon.gd). 낮에 그린 그림을 때마다의 빛으로 물들입니다: 밝은 곳은 lit, 어두운 곳은 dim 의 빛깔을 받습니다.

uniform vec4 lit : source_color = vec4(1.0);
uniform vec4 dim : source_color = vec4(1.0);
uniform vec2 edge = vec2(0.45, 0.92);         // 이보다 어두우면 그늘, 이보다 밝으면 볕
uniform vec4 haze : source_color = vec4(1.0);
uniform float thick = 0.0;                    // 아래쪽에 깔린 안개의 진하기와, 안개가 시작해서 가장 짙어지는 자리(그림의 세로 0~1)
uniform vec2 fog = vec2(0.0, 1.0);
uniform vec4 lake = vec4(-1.0);               // 얼음 호수와 그 위의 빛기둥이 있는 네모(그림의 점: 왼쪽, 위, 오른쪽, 아래). ice 만큼 때와 상관없이 스스로 빛납니다
uniform vec4 beam = vec4(-1.0);
uniform float ice = 0.0;
uniform vec4 sheen : source_color = vec4(0.0);   // 지평선의 하늘빛이 먼 얼음에 비친 것. shore 는 지평선의 줄과, 비친 빛이 다 사라지는 줄(그림의 점)
uniform vec2 shore = vec2(0.0, 1.0);
uniform float spread = 1.0;                   // 해가 얼음에 비친 그림(lake.gd 의 sunny)이 지평선에서부터 이쪽으로 뻗어 온 만큼 0~1
uniform float night = 0.0;                    // 밤에 빛깔이 빠지는 정도. 별빛 아래의 초록 들판은 푸르스름하게만 보입니다

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 spot = UV / TEXTURE_PIXEL_SIZE;
	float light = dot(c.rgb, vec3(0.30, 0.55, 0.15));
	vec3 tone = c.rgb * mix(dim.rgb, lit.rgb, smoothstep(edge.x, edge.y, light));
	tone = mix(tone, mix(dim.rgb, lit.rgb, smoothstep(edge.x, edge.y, light)) * light, night);
	float cyan = c.g - c.r;
	vec2 from = (spot - 0.5 * (lake.xy + lake.zw)) / max(0.5 * (lake.zw - lake.xy), vec2(1.0));
	float own = smoothstep(1.08, 0.94, length(from)) * smoothstep(0.12, 0.30, cyan);
	vec2 up = (spot - 0.5 * (beam.xy + beam.zw)) / max(0.5 * (beam.zw - beam.xy), vec2(1.0));
	own = max(own, smoothstep(1.0, 0.55, abs(up.x)) * smoothstep(-1.0, 0.4, up.y) * step(up.y, 1.25) * smoothstep(0.26, 0.42, cyan) * 0.8);
	tone = mix(tone, c.rgb * mix(1.0, 1.06, ice), own * ice);
	float flat_ = clamp((shore.y - spot.y) / (shore.y - shore.x), 0.0, 1.0);
	tone = mix(tone, sheen.rgb * (0.55 + 0.55 * light), sheen.a * flat_ * flat_ * step(shore.x, spot.y));
	float bank = clamp((UV.y - fog.x) / (fog.y - fog.x), 0.0, 1.0);
	COLOR = vec4(mix(tone, haze.rgb, thick * bank * bank * (3.0 - 2.0 * bank)), c.a * (1.0 - smoothstep(spread * 1.3 - 0.3, spread * 1.3, UV.y)));
}
