shader_type canvas_item;
// 하늘에서 내리는 눈(flurry.gd). 눈송이마다 정해진 땅의 한 점으로 비스듬히 내려와, 닿으면 잠깐 누웠다가 스러집니다. 자리는 모두 여기서 셈합니다.
// 무늬(tile)가 되풀이되어 늘 화면을 채웁니다. 땅의 점은 세상에 붙어 있으므로 카메라가 움직여도 눈송이가 따라 미끄러지지 않습니다.

uniform vec2 from;                 // 보이는 맵의 왼쪽 위
uniform vec2 tile = vec2(2600.0, 1900.0);
uniform float t = 0.0;
uniform float much = 0.0;          // 내리는 정도 0~1
uniform float wind = 0.34;         // 1 내려오는 동안 오른쪽으로 밀리는 만큼
uniform vec4 shade : source_color = vec4(0.74, 0.80, 0.95, 1.0);      // 눈송이의 그늘진 아래쪽. 하얀 땅 위에서도 보입니다

varying flat float wide;
varying flat float seen;

void vertex() {
	vec4 one = INSTANCE_CUSTOM;      // 땅의 자리(0~1), 굵기(0~1), 차례(0~1)
	int layer = one.z < 0.52 ? 0 : (one.z < 0.86 ? 1 : 2);
	wide = float(2 + 2 * layer);
	float tall = 360.0 + 120.0 * float(layer) + 160.0 * fract(one.w * 17.3);      // 나타나는 높이
	float pace = (58.0 + 26.0 * float(layer)) * (0.82 + 0.36 * fract(one.w * 31.7));      // 1초에 내려오는 만큼
	float rest = 0.9;      // 땅에 닿아 스러지기까지
	float down = tall / pace;
	float gone = t / (down + rest) + one.w * 7.0;
	float turn = floor(gone);
	float sec = (gone - turn) * (down + rest);
	float air = max(1.0 - sec / down, 0.0);
	vec2 seat = fract(one.xy + turn * vec2(0.618034, 0.754877)) * tile;
	seat = from - vec2(60.0, 40.0) + mod(seat - from, tile);
	float sway = sin(sec * (0.9 + one.w) + one.w * 43.0) * (9.0 + 9.0 * fract(one.w * 7.9)) * min(air * 4.0, 1.0);
	vec2 at = seat + vec2(sway - wind * tall * air, -tall * air);
	float luck = fract(one.w * 13.7 + one.x * 5.1);
	seen = smoothstep(luck, luck + 0.10, much * 1.10) * smoothstep(0.0, 0.35, sec) * (1.0 - smoothstep(down, down + rest, sec));
	VERTEX = seen > 0.01 ? floor(at) + (UV - 0.5) * wide : vec2(-99999.0);
}

void fragment() {
	vec2 px = floor(UV * wide);
	float last = wide - 1.0;
	bool corner = wide > 2.0 && (px.x < 0.5 || px.x > last - 0.5) && (px.y < 0.5 || px.y > last - 0.5);
	float low = step(last - 0.5, max(px.x, px.y));
	COLOR = vec4(mix(vec3(1.0), shade.rgb, low * (wide > 2.0 ? 1.0 : 0.0)), corner ? 0.0 : seen * (wide > 2.0 ? 1.0 : 0.85));
}
