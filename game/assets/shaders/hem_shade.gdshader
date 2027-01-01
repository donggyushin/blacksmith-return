shader_type canvas_item;
render_mode blend_mul, unshaded;
// 가장자리에 심은 것이 땅에 길게 눕히는 그림자(hem.gd). 그림의 밝기가 그늘의 짙기이고, 땅에 구운 그림자(tools/art/first_snow.py 의 shadows)와 똑같이 그늘의 빛깔을 땅에 곱합니다.
// 이미 그려진 땅에 곱하는 것이라, 밤이나 노을, 모닥불 곁에서도 구운 그림자와 같은 빛깔이 됩니다.
uniform vec3 dim = vec3(1.0);      // 그늘의 빛깔
uniform float most = 1.0;          // 그림의 흰 점이 뜻하는 짙기

void fragment() {
	COLOR = vec4(1.0 - texture(TEXTURE, UV).r * most * (1.0 - dim), 1.0);
}
