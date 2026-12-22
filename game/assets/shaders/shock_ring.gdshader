// 땅을 훑고 퍼지는 불의 충격파. k 가 0 에서 1 로 가며 퍼지고 사그라듭니다.
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform float k = 0.0;

void fragment() {
	vec2 q = (floor(UV * 260.0) + 0.5) / 260.0 * 2.0 - 1.0;
	float d = length(q);
	float angle = atan(q.y, q.x) / TAU;
	float torn = texture(noise, vec2(angle * 3.0, d * 0.6 - k * 0.9)).r;
	float at = 0.95 * (1.0 - pow(1.0 - k, 2.6));
	float w = mix(0.13, 0.035, k);
	float ring = exp(-pow((d - at + (torn - 0.5) * 0.07) / w, 2.0)) * mix(0.35, 1.0, smoothstep(0.3, 0.6, torn));
	float fill = (1.0 - smoothstep(0.0, max(at, 0.01), d)) * 0.22 * (1.0 - k);
	float fade = pow(1.0 - k, 1.4) * (1.0 - smoothstep(0.86, 1.0, d));
	COLOR = vec4(mix(vec3(1.0, 0.24, 0.04), vec3(1.0, 0.82, 0.45), ring * ring) * (ring + fill) * fade, 1.0);
}
