// 트인 굴 입구로 비껴드는 빛줄기. 바깥(아래)의 한 점에서 부챗살로 퍼지고, 굴 안으로 갈수록 옅어집니다.
// 갈래는 아주 천천히 자리를 바꿉니다(떠다니는 먼지와 연기).
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 size = vec2(560.0, 380.0);
uniform vec3 tone : source_color = vec3(0.80, 0.86, 1.0);
uniform float power = 0.0;
uniform float clock = 0.0;

const float BELOW = 190.0;      // 사각형 아래 끝에서 빛이 나오는 점까지

void fragment() {
	// 게임의 도트와 어울리게 2px 칸으로 끊습니다.
	vec2 p = (floor(UV * size / 2.0) + 0.5) * 2.0;
	float up = size.y - p.y;
	float way = (p.x - size.x * 0.5) / (up + BELOW);
	float ray = texture(noise, vec2(way * 0.42 + 0.13, clock * 0.006)).r * 0.6 + texture(noise, vec2(way * 1.05 + 0.40, clock * 0.011)).r * 0.4;
	float wide = 1.0 - smoothstep(0.34, 0.62, abs(way));
	float far = 1.0 - smoothstep(0.0, 1.0, up / size.y);
	COLOR = vec4(tone * power * (0.22 + 0.78 * smoothstep(0.42, 0.66, ray)) * wide * far, 1.0);
}
