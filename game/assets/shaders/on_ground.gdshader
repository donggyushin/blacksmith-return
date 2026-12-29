shader_type canvas_item;
// 맵에서 땅이 그려진 자리에만 보입니다. 하늘이 트인 풍경에서 구름 그림자가 하늘에 얹히지 않게 합니다(breeze.gd 의 aloft).

uniform sampler2D ground : filter_nearest;
uniform vec2 size = vec2(1.0);        // 맵의 크기
uniform float only = 1.0;             // 0 이면 어디에나 보입니다
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	COLOR.a *= mix(1.0, texture(ground, at / size).a, only);
}
