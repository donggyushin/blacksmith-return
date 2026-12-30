shader_type canvas_item;
render_mode blend_add, unshaded;
// 둘레를 비추는 빛 하나(scripts/world/glows.gd). 빛이 닿는 네모 안에서만, 이미 그려진 화면을 읽어 그만큼 더 밝힙니다. 엔진의 빛과 같은 셈(하늘빛에 물들기 전의 빛깔 x 빛)입니다.

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec3 sky = vec3(1.0);      // 하늘빛(CanvasModulate). 화면에는 이미 곱해져 있습니다

void fragment() {
	vec3 bare = textureLod(screen, SCREEN_UV, 0.0).rgb / sky;
	// 하늘빛보다 밝은 점은 스스로 빛나는 것(불꽃, 불을 켠 창, 반딧불이)입니다. 그런 것은 엔진에서도 빛을 받지 않습니다
	float own = smoothstep(1.0, 1.25, max(bare.r, max(bare.g, bare.b)));
	COLOR = vec4(min(bare, vec3(1.0)) * COLOR.rgb * (1.0 - own), 1.0);
}
