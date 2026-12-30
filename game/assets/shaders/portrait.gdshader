shader_type canvas_item;
// 초상화의 도트를 어느 크기의 화면에서나 고르게 그립니다(ui/dialog.gd).
// 그냥 그리면 도트 하나가 화면의 2.7px 인 화면(2560x1440)에서 어떤 도트는 2px, 어떤 도트는 3px 이 되어 얼굴이 울퉁불퉁해집니다.
// 도트의 안쪽은 또렷하게 두고, 도트와 도트의 사이가 걸친 1px 만 두 빛깔을 섞습니다. 정수배로 맞아떨어지는 화면에서는 섞이는 점이 없습니다.

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	vec2 seam = floor(at + 0.5);
	at = seam + clamp((at - seam) / fwidth(at), -0.5, 0.5);
	COLOR = texture(TEXTURE, at * TEXTURE_PIXEL_SIZE) * tint;
}
