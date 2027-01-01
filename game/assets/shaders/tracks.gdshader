shader_type canvas_item;
// 눈 위에 남는 자국(tracks.gd). 자국마다 INSTANCE_CUSTOM 에 그림의 칸(가로, 세로의 시작. 그림의 점)과 생긴 때, 메워지기까지의 시간을 적어 두면, 오래된 것부터 저절로 메워집니다.

uniform float now = 0.0;           // 눈이 메운 시간. 눈발이 굵으면 빨리 흐릅니다
uniform float round_ = 256.0;      // 그 시계가 한 바퀴 도는 시간
varying flat float much;
varying vec2 at;

void vertex() {
	vec2 size = vec2(length(MODEL_MATRIX[0].xy), length(MODEL_MATRIX[1].xy));
	at = INSTANCE_CUSTOM.xy + UV * size;
	float age = mod(now - INSTANCE_CUSTOM.z + round_, round_);
	much = INSTANCE_CUSTOM.w <= 0.0 ? 0.0 : 1.0 - smoothstep(0.35, 1.0, age / INSTANCE_CUSTOM.w);
	if (much <= 0.0) {
		VERTEX = vec2(0.0);
	}
}

void fragment() {
	vec4 c = texelFetch(TEXTURE, ivec2(floor(at)), 0);
	COLOR = vec4(c.rgb, c.a * much);
}
