// 모닥불이 땅에 비추는 빛(CampFire). 납작한 타원에 더하기로, 무늬 없이 (1-d)^2 로 부드럽게 줄입니다(codex 조언: 바이어 점무늬는 그물처럼 보임).
// strength 는 GDScript 가 깜빡임·솟음에 맞춰 바꿉니다(평균 1, 평소 ±5%, 솟을 때 +10%).
shader_type canvas_item;
render_mode blend_add;

uniform float strength = 1.0;
uniform vec4 warm : source_color = vec4(1.0, 0.584, 0.247, 1.0); // #FF953F
uniform float gain = 0.18;

void fragment() {
	float d = length((UV - 0.5) * 2.0);
	float light = clamp(1.0 - d, 0.0, 1.0);
	COLOR = vec4(warm.rgb * light * light * gain * strength, 1.0);
}
