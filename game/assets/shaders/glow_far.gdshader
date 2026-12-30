shader_type canvas_item;
render_mode blend_mul, unshaded;
// 절벽 너머의 먼 풍경을, 뒤에 그 위로 비칠 빛(glow.gdshader)만큼 미리 어둡게 해 둡니다. 다 그리고 나면 풍경은 본디 밝기 그대로입니다. 절벽 위의 불빛은 까마득한 바닥에 닿지 않기 때문입니다.

uniform vec3 sky = vec3(1.0);

void fragment() {
	COLOR = vec4(sky / (sky + COLOR.rgb), 1.0);
}
