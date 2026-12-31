// 달아오른 대검. 주인공의 그림과 똑같은 칸을 위에 겹쳐, 대검의 색으로 그려진 점만 달아오른 쇠의 색으로 바꿔 그리고 나머지는 비웁니다.
// 대검과 칼자국은 시트 안에 여덟 가지 색으로만 그려져 있고 주인공의 몸에는 그 색이 없습니다(그림 폴더의 overlay2.py 의 OUTLINE ~ FULLER, SMEAR).
// 도트와 어울리게 정해 둔 색만 쓰고, 불꽃은 2px 칸으로 끊습니다. 어두운 굴에서도 빛나도록 둘레의 빛을 받지 않습니다.
shader_type canvas_item;
render_mode unshaded;
#include "res://assets/shaders/sheet.gdshaderinc"

uniform sampler2D noise : repeat_enable, filter_nearest;
uniform float heat = 0.0;         // 달아오른 정도 0~1. 칼끝부터 손잡이 쪽으로 퍼집니다
uniform float fire = 0.0;         // 불이 붙은 정도 0~1(불을 푼 뒤)
uniform float clock = 0.0;
uniform vec4 cell = vec4(0.0);    // 지금 그리는 칸의 두 모서리(시트의 점)
uniform vec2 hilt = vec2(0.0);    // 이 칸에서 손잡이와 칼끝이 놓인 자리(시트의 점)
uniform vec2 tip = vec2(1.0, 0.0);

const float TALL = 30.0;          // 불꽃이 가장 높이 솟는 높이(점)
// 한 줄이 한 부분(테두리, 그늘, 가운데, 밝은 날, 홈), 한 칸이 한 단계(미지근함 → 붉음 → 주황 → 다 달아오름 → 불탐)
const vec3 STEEL[25] = {
	vec3(0.78, 0.33, 0.20), vec3(0.90, 0.37, 0.17), vec3(0.97, 0.53, 0.21), vec3(1.00, 0.76, 0.34), vec3(1.00, 0.95, 0.68),
	vec3(0.33, 0.14, 0.15), vec3(0.45, 0.14, 0.12), vec3(0.62, 0.17, 0.10), vec3(0.79, 0.22, 0.09), vec3(0.95, 0.36, 0.11),
	vec3(0.46, 0.20, 0.19), vec3(0.62, 0.20, 0.14), vec3(0.80, 0.26, 0.12), vec3(0.94, 0.36, 0.12), vec3(1.00, 0.56, 0.16),
	vec3(0.74, 0.45, 0.39), vec3(0.83, 0.40, 0.27), vec3(0.93, 0.46, 0.21), vec3(1.00, 0.60, 0.23), vec3(1.00, 0.82, 0.37),
	vec3(0.26, 0.10, 0.12), vec3(0.36, 0.10, 0.10), vec3(0.50, 0.12, 0.09), vec3(0.66, 0.16, 0.08), vec3(1.00, 0.90, 0.56)
};
// 칼자국: 한 줄이 띠(바깥의 밝은 띠, 가운데, 안쪽), 한 칸이 단계(붉은 기운, 달아오름, 불)
const vec3 TRAIL[9] = {
	vec3(0.98, 0.86, 0.72), vec3(1.00, 0.84, 0.58), vec3(1.00, 0.96, 0.72),
	vec3(0.88, 0.62, 0.47), vec3(0.96, 0.60, 0.32), vec3(1.00, 0.70, 0.20),
	vec3(0.68, 0.38, 0.29), vec3(0.82, 0.34, 0.18), vec3(0.98, 0.34, 0.12)
};
const vec3 FLAME[4] = { vec3(1.00, 0.94, 0.62), vec3(1.00, 0.74, 0.25), vec3(0.98, 0.45, 0.14), vec3(0.80, 0.20, 0.09) };

bool outside(vec2 at) {
	return at.x < cell.x || at.y < cell.y || at.x > cell.z || at.y > cell.w;
}

// 시트의 이 색이 대검의 어느 부분인지. 0 빈 점, 1~5 칼날, 6~8 칼자국, -1 주인공의 몸
int part(vec4 c) {
	if (c.a < 0.5) {
		return 0;
	}
	ivec3 v = ivec3(round(c.rgb * 255.0));
	if (v == ivec3(169, 96, 66)) return 1;
	if (v == ivec3(55, 39, 43)) return 2;
	if (v == ivec3(78, 54, 60)) return 3;
	if (v == ivec3(177, 140, 140)) return 4;
	if (v == ivec3(42, 28, 32)) return 5;
	if (v == ivec3(240, 226, 212)) return 6;
	if (v == ivec3(205, 172, 154)) return 7;
	if (v == ivec3(150, 108, 96)) return 8;
	return -1;
}

void fragment() {
	vec2 at = floor(UV / TEXTURE_PIXEL_SIZE) + 0.5;
	int what = outside(at) ? 0 : part(sheet(TEXTURE, at * TEXTURE_PIXEL_SIZE, TEXTURE_PIXEL_SIZE));
	vec2 block = floor((at - cell.xy) / 2.0) * 2.0;      // 불꽃과 얼룩은 2px 칸으로 움직입니다
	float beat = floor(clock * 14.0) / 14.0;
	vec4 ink = vec4(0.0);
	if (what >= 1 && what <= 5) {
		vec2 blade = tip - hilt;
		float along = clamp(dot(at - hilt, blade) / max(dot(blade, blade), 1.0), 0.0, 1.0);
		float mottle = texture(noise, block * 0.011 + vec2(beat * 0.05, -beat * 0.09)).r - 0.5;
		float q = heat * 1.04 - (1.0 - along) * (1.0 - heat) * 0.9 + mottle * 0.30 * min(heat * 3.0, 1.0);
		int level = int(floor(clamp(q, 0.0, 0.999) * 5.0)) - 1;
		if (fire > 0.5) {
			level = clamp(int(floor(4.6 + mottle * 1.6)), 3, 4);
		} else if (heat < 0.99) {
			level = min(level, 3);      // 가장 밝은 단계는 다 달아올랐을 때만 어른거립니다
		}
		if (level >= 0) {
			ink = vec4(STEEL[(what - 1) * 5 + level], level == 0 ? 0.75 : 1.0);
		}
	} else if (what >= 6) {
		// 불의 칼자국은 몸을 도는 결을 따라 갈라집니다
		vec2 out_ = (block + cell.xy - (cell.xy + cell.zw) * 0.5 - vec2(0.0, 10.0)) * vec2(1.0, 1.35);
		float lick = texture(noise, vec2(atan(out_.y, out_.x) * 0.42 + beat * 0.5, length(out_) * 0.030)).r;
		int level = fire > 0.5 ? 2 : (heat > 0.75 ? 1 : (heat > 0.35 ? 0 : -1));
		int band = what - 6;
		if (level == 2) {
			band = clamp(band + (lick > 0.62 ? 1 : (lick < 0.34 ? -1 : 0)), 0, 2);
		}
		if (level >= 0) {
			ink = vec4(TRAIL[band * 3 + level], 1.0);
		}
	} else if (what == 0 && fire > 0.02) {
		// 빈 점에서 아래로 내려가며 칼날을 찾습니다. 찾은 거리가 그 자리의 불꽃 높이보다 짧으면 불꽃입니다
		vec2 from = cell.xy + block + 1.0;
		for (float k = 2.0; k <= TALL; k += 2.0) {
			float sway = (texture(noise, vec2(from.y * 0.012 + beat * 0.9, from.x * 0.004)).r - 0.5) * 0.55 * k;
			vec2 root = from + vec2(floor(sway / 2.0) * 2.0, k);
			int found = outside(root) ? 0 : part(sheet(TEXTURE, root * TEXTURE_PIXEL_SIZE, TEXTURE_PIXEL_SIZE));
			if (found > 0) {
				float x = root.x - cell.x;
				float tongue = texture(noise, vec2(x * 0.021, beat * 0.55 + x * 0.004)).r;
				float high = TALL * fire * smoothstep(0.26, 0.78, tongue) * (found > 5 ? 0.7 : 1.0);
				float r = k / max(high, 0.1);
				if (r < 1.0) {
					ink = vec4(FLAME[r < 0.30 ? 0 : (r < 0.58 ? 1 : (r < 0.84 ? 2 : 3))], 1.0);
				}
				break;
			}
			if (found < 0) {
				break;
			}
		}
	}
	COLOR = ink;      // 들어온 COLOR.a 에는 이미 시트의 투명도가 곱해져 있어, 빈 점에 그리는 불꽃까지 지워집니다
}
