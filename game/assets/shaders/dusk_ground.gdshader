// 한낮에 그린 바닥 그림을 저녁으로 바꿉니다. 햇빛이 든 노란 얼룩을 눌러 없애고 색을 조금 뺍니다.
// 어둡기와 푸른 기운은 하늘빛(CanvasModulate)이 맡습니다.
shader_type canvas_item;

void fragment() {
	vec3 c = COLOR.rgb;
	float light = dot(c, vec3(0.30, 0.59, 0.11));
	float over = max(light - 0.50, 0.0);
	c *= (light - over * 0.72) / max(light, 0.001);
	float yellow = smoothstep(0.32, 0.62, min(c.r, c.g) - c.b);
	c = mix(c, vec3(dot(c, vec3(0.30, 0.59, 0.11))) * vec3(1.06, 1.0, 0.94), 0.24 + 0.34 * yellow);
	COLOR.rgb = c;
}
