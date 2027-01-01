shader_type canvas_item;
// 눈뭉치 둘이 부딪혀 터진 눈가루의 구름(world/last_throw.gd). t 가 0 에서 1 로 가는 동안 확 부풀었다가 얇은 데부터 구멍이 나며 흩어집니다. 2px 칸으로 그리고, 왼쪽 위에서 볕을 받습니다.
uniform float t = 0.0;
uniform vec2 size = vec2(560.0, 460.0);
uniform float reach = 170.0;      // 다 부풀었을 때의 반지름
uniform vec3 lit : source_color;
uniform vec3 mid : source_color;
uniform vec3 low : source_color;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) { return noise(p / 50.0 + 11.0) * 0.52 + noise(p / 23.0 + 7.0) * 0.36 + noise(p / 10.0 + 3.0) * 0.12; }

float thick(vec2 p, float grow) { return 1.0 - length(p * vec2(1.0, 1.18)) / (reach * grow) + (cloud(p / max(grow, 0.35)) - 0.5) * 1.25; }

void fragment() {
	vec2 p = (floor(UV * size / 2.0) + 0.5) * 2.0 - size * 0.5;
	float grow = 0.60 + 0.40 * (1.0 - pow(1.0 - clamp(t * 2.2, 0.0, 1.0), 3.0));
	float hole = smoothstep(0.10, 1.0, t) * 1.35;
	float here = thick(p, grow) - hole;
	float shade = thick(p + vec2(8.0, 10.0), grow) - hole - here;      // 오른쪽 아래가 더 두꺼우면 볕이 드는 비탈입니다
	COLOR = vec4((shade > 0.03 ? lit : shade > -0.07 ? mid : low) * COLOR.rgb, step(0.0, here));
}
