shader_type canvas_item;
render_mode unshaded;
// 하늘에서 내리는 눈(flurry.gd). 눈송이마다 정해진 땅의 한 점으로 비스듬히 내려와, 닿으면 잠깐 누웠다가 스러집니다. 자리는 모두 여기서 셈합니다.
// 하늘빛(CanvasModulate)을 곱하지 않습니다(unshaded). 눈 내리는 날에는 땅이 푸르게 가라앉고 눈송이만 하얗게 떠올라야 보입니다.
// 무늬(tile)가 되풀이되어 늘 화면을 채웁니다. 땅의 점은 세상에 붙어 있으므로 카메라가 움직여도 눈송이가 따라 미끄러지지 않습니다. 가장 가까운 겹만 화면 앞을 스쳐 지나갑니다.

uniform vec2 from;                 // 보이는 맵의 왼쪽 위
uniform vec2 tile = vec2(2600.0, 1900.0);
uniform vec2 size = vec2(1.0);     // 맵의 크기
uniform sampler2D ground : filter_nearest;      // 땅의 그림. 비어 있는 곳(벼랑 너머의 하늘)에서는 허공에 눕지 않고 그대로 스러집니다
uniform float t = 0.0;
uniform float much = 0.0;          // 내리는 정도 0~1
uniform vec4 tint : source_color = vec4(1.0);      // 밤에는 눈송이도 조금 어둡습니다
uniform vec4 shade : source_color = vec4(0.66, 0.73, 0.92, 1.0);      // 눈송이의 그늘진 아래쪽. 하얀 땅 위에서도 보입니다

const float WIND = 0.30;           // 1 내려오는 동안 오른쪽으로 밀리는 만큼
const float ROUND = 13.0;          // 바람이 한 번 불고 다음에 불기까지
const float BLOW = 3.4;            // 한 번 부는 시간
const float PUSH = 330.0;          // 그동안 눈발이 더 밀려가는 만큼

varying flat float wide;
varying flat float seen;
varying flat float near;

// 바람이 t 까지 눈발을 밀어 온 거리. 왼쪽에서 오른쪽으로 훑고 지나가므로 자리마다 조금씩 늦습니다.
float pushed(float when, float x) {
	float turn = (when - x / 900.0 + ROUND - 5.0) / ROUND;      // 맵에 들어서고 5초 뒤에 처음 붑니다
	return PUSH * (floor(turn) + smoothstep(0.0, 1.0, fract(turn) * ROUND / BLOW));
}

void vertex() {
	vec4 one = INSTANCE_CUSTOM;      // 땅의 자리(0~1), 굵기(0~1), 차례(0~1)
	near = one.z > 0.982 ? 1.0 : 0.0;
	float luck = fract(one.w * 13.7 + one.x * 5.1);
	seen = smoothstep(luck, luck + 0.10, much * 1.10);
	vec2 at;
	if (near > 0.5) {
		// 화면 앞을 스치는 크고 흐린 눈송이. 땅에 닿지 않고, 카메라가 움직이면 땅보다 더 많이 밀립니다
		wide = one.w < 0.4 ? 12.0 : (one.w < 0.75 ? 15.0 : 18.0);
		float fast = 190.0 + 90.0 * fract(one.w * 31.7);
		at = one.xy * tile + vec2(fast * 0.42 * t + pushed(t, from.x + 850.0) * 1.5 + 26.0 * sin(t * 0.8 + one.w * 43.0), fast * t) - from * 1.3;
		at = from - vec2(60.0, 40.0) + mod(at, tile);
		seen *= 0.42;
	} else {
		int layer = one.z < 0.46 ? 0 : (one.z < 0.84 ? 1 : 2);
		wide = layer == 0 ? 3.0 : (layer == 1 ? 6.0 : 9.0);
		float tall = 360.0 + 120.0 * float(layer) + 160.0 * fract(one.w * 17.3);      // 나타나는 높이
		float pace = (62.0 + 27.0 * float(layer)) * (0.82 + 0.36 * fract(one.w * 31.7));      // 1초에 내려오는 만큼
		float rest = 0.9;      // 땅에 닿아 스러지기까지
		float down = tall / pace;
		float gone = t / (down + rest) + one.w * 7.0;
		float turn = floor(gone);
		float sec = (gone - turn) * (down + rest);
		float air = max(1.0 - sec / down, 0.0);
		vec2 seat = fract(one.xy + turn * vec2(0.618034, 0.754877)) * tile;
		seat = from - vec2(60.0, 40.0) + mod(seat - from, tile);
		float sway = sin(sec * (0.9 + one.w) + one.w * 43.0) * (9.0 + 9.0 * fract(one.w * 7.9)) * min(air * 4.0, 1.0);
		float blown = pushed(t + down * air, seat.x) - pushed(t, seat.x);      // 땅에 닿을 때까지 바람이 더 밀어 줄 거리
		at = seat + vec2(sway - WIND * tall * air - blown * (0.55 + 0.20 * float(layer)), -tall * air);
		float floor_ = texture(ground, seat / size).a;
		seen *= smoothstep(0.0, 0.35, sec) * (floor_ > 0.5 ? 1.0 - smoothstep(down, down + rest, sec) : smoothstep(0.0, 0.25, air));
	}
	VERTEX = seen > 0.01 ? floor(at) + (UV - 0.5) * wide : vec2(-99999.0);
}

void fragment() {
	vec2 px = floor(UV * wide) - (wide - 1.0) * 0.5;      // 가운데에서 잰 점
	float far = length(px) / (wide * 0.5);
	if (near > 0.5) {
		COLOR = vec4(tint.rgb, seen * (far < 0.62 ? 1.0 : (far < 1.0 ? 0.55 : 0.0)));
	} else {
		float low = smoothstep(0.30, 0.34, (px.x * 0.45 + px.y) / wide);      // 오른쪽 아래의 그늘
		COLOR = vec4(mix(vec3(1.0), shade.rgb, low) * tint.rgb, far < 1.04 || wide < 3.5 ? seen : 0.0);
	}
}
