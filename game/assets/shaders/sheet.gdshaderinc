// 인물 시트의 점을 읽습니다. texture(TEXTURE, uv) 대신 sheet(TEXTURE, uv, TEXTURE_PIXEL_SIZE) 라고 적습니다.
// 들여올 때 빈 타일을 빼고 모아 담은 시트(addons/sheets/packer.gd)라서, texture() 로 그냥 읽으면 엉뚱한 점이 나옵니다. 담지 않은 시트도 똑같이 읽습니다.
// 담은 시트도 엔진에는 본디 크기라고 알려 두므로 uv 와 TEXTURE_PIXEL_SIZE 는 본디 시트의 것입니다. 왼쪽 위의 한 점이 타일 하나(16px)이고, 그 타일이 몇째 칸으로 갔는지가 적혀 있습니다(0 은 빈 타일).
vec4 sheet(sampler2D skin, vec2 uv, vec2 pixel) {
	ivec2 whole = ivec2(1.0 / pixel + 0.5);
	ivec2 at = clamp(ivec2(floor(uv * vec2(whole))), ivec2(0), whole - 1);
	if (textureSize(skin, 0) == whole) {
		return texelFetch(skin, at, 0);
	}
	ivec3 slot = ivec3(texelFetch(skin, at / 16, 0).rgb * 255.0 + 0.5);
	if (slot == ivec3(0)) {
		return vec4(0.0);
	}
	return texelFetch(skin, ivec2(slot.r | ((slot.g & 15) << 8), (slot.g >> 4) | (slot.b << 4)) * 16 + at % 16, 0);
}
