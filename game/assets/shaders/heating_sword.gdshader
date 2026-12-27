shader_type canvas_item;
// 로딩 화면의 대검(칼끝이 왼쪽). 게임 속의 대검처럼 칼끝부터 날밑까지 달아오릅니다. scripts/ui/loading.gd 가 heat 를 올립니다.

uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform float guard = 0.661;      // 날이 끝나고 날밑이 시작하는 자리(그림의 가로 0~1)
uniform float flash = 0.0;        // 다 달아올랐을 때의 번쩍임

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(i + vec2(1, 0)), f.x), mix(grain(i + vec2(0, 1)), grain(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec4 iron = texture(TEXTURE, UV);
	float light = dot(iron.rgb, vec3(0.3, 0.59, 0.11));
	float wave = cloud(vec2(UV.x * 26.0 - TIME * 0.9, UV.y * 5.0 + TIME * 0.6));
	// 앞머리는 검붉고, 지나온 자리는 주황을 지나 노랗게 달아 있습니다
	float past = heat * (guard + 0.16) - UV.x + (wave - 0.5) * 0.05;
	float hot = smoothstep(-0.015, 0.16, past) * step(UV.x, guard);
	float core = 1.0 - smoothstep(0.02, 0.17, abs(UV.y - 0.5));
	float t = hot * (0.62 + 0.38 * core) * (0.9 + 0.2 * wave);
	vec3 glow = mix(vec3(0.42, 0.04, 0.01), vec3(1.0, 0.38, 0.07), smoothstep(0.05, 0.55, t));
	glow = mix(glow, vec3(1.0, 0.86, 0.46), smoothstep(0.6, 1.0, t));
	vec3 color = mix(iron.rgb, glow * (0.78 + 1.2 * light), smoothstep(0.0, 0.25, hot));
	// 달아오른 날의 빛이 날밑의 금장식에 어립니다
	float near = smoothstep(guard + 0.12, guard, UV.x) * step(guard, UV.x) * smoothstep(0.8, 1.0, heat);
	color += iron.rgb * vec3(0.9, 0.45, 0.12) * near;
	color += vec3(1.0, 0.8, 0.5) * flash * (0.25 + 0.75 * step(UV.x, guard)) * 0.7;
	COLOR = vec4(color, iron.a * COLOR.a);
}
