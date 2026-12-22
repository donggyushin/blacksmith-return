# 02. 2D 이펙트: 불, 칼자국, 타격, 먼지, 연기, 동굴의 빛

**결론과 추천** (확인한 날: 2026-12-22)
1. 지금 렌더러(GL Compatibility)를 바꾸지 않아도 됩니다. 필요한 기법은 거의 다 되고, 안 되는 것(입자 꼬리, 하위 입자, 컴포지터, 볼류메트릭 포그)은 돌아갈 길이 있습니다.
2. 불의 무게는 불꽃 셰이더 하나보다 "주변이 함께 반응하는 것"에서 가장 크게 모자랍니다. 지금 화로의 빛은 바닥에만 닿고 사람에게는 닿지 않습니다.
3. 첫 번째로 추천하는 조금: **화로 하나에 `PointLight2D` 를 달아 바닥과 사람을 함께 비추고, 불꽃과 같은 시계로 일렁이게 하기.**
4. 그다음은 불꽃의 명암(잡음 곱하기), 화로의 불티와 연기, 칼자국 셰이더, 타격 순서입니다. 5장에 있습니다.
5. 무엇을 할지는 기획자가 고릅니다. 비용과 수치는 대부분 추측이고, 게임에서 재거나 화면으로 본 것이 아닙니다.

### 표시
- **[원문]** 페이지, 문서 원본, 엔진 소스를 직접 열어 확인했습니다.
- **[검색]** 검색 결과로만 보았습니다.
- **[추측]** 제 판단이나 계산입니다. 수치는 시작값입니다.
- **[코드]** 이 저장소의 파일을 읽고 확인했습니다. 다른 세션이 고치는 중이므로 달라질 수 있습니다.

---

## 1. 이미 있는 것 [코드]

다시 만들 필요가 없는 것입니다.

| 것 | 파일 | 지금의 방식 |
| --- | --- | --- |
| 불벽, 불기둥, 화로 불 | `fire_wall.gdshader`, `flame.gd` | 잡음 세 겹의 합, 좌우 휨, 5단계 색, premultiplied alpha, 2px 칸 |
| 달아오른 바닥 | `fire_ground.gdshader` | 그을음, 갈라진 틈, 맥박, 식음(`cool`) |
| 열기 | `heat_haze.gdshader` | 화면을 읽어 밀기 |
| 연기 | `smoke.gdshader` | 끝 장면의 넓은 연기 한 겹 |
| 충격파, 땅의 빛 | `shock_ring.gdshader`, `fire_glow.gdshader` | 더하기 |
| 사람의 불빛 윤곽 | `firelit.gdshader`, `figure.gd` 의 `lit` | 끝 장면에서만 켬 |
| 불티 | `ending.gd` 의 `_sparks`, `_embers` | `CPUParticles2D`, 네모, 색 변화 |
| 터짐의 순서 | `ending.gd` 의 `_burst` | 섬광, 불기둥, 충격파, 불티 |
| 칼자국, 타격 불티, 먼지 | `effects.gd` | 코드로 그린 다각형, 선, 원 |
| 멈춤, 흔들림, 번쩍임 | `fight.gd`, `actor.gd` | 있음 |

읽으면서 찾은 약한 곳입니다.

- 화로의 빛(`fire_glow`)은 바닥 표시 층(`_marks`)에 있습니다. 그 위에 그려지는 사람은 화로 곁을 지나도 밝아지지 않습니다.
- `fire_glow` 에는 `unshaded` 가 없습니다. 그래서 하늘빛 `DUSK (0.55, 0.50, 0.70)` 이 곱해져 어두워지고 푸른 쪽으로 치우칩니다. 엔진 소스에서도 `unshaded` 가 아니면 `canvas_modulation` 을 곱합니다 [원문: [canvas.glsl 4.8](https://github.com/godotengine/godot/blob/4.8-stable/drivers/gles3/shaders/canvas.glsl)]. 일부러 그런 것인지는 확인하지 못했습니다.
- 화로의 불꽃과 그 빛은 `_clock` 이 서로 다릅니다. 불이 솟을 때 빛이 함께 밝아지지 않습니다.
- 화로에는 불티와 연기가 없습니다.
- 칼자국은 단색에 가까운 면입니다. 안쪽에 결이 없고, 끝이 뜯기며 사라지지 않습니다.
- 우두머리 검의 불은 칼끝 자리에 세운 불기둥 두 개입니다. 칼날을 따라 붙지 않습니다.

---

## 2. Compatibility 에서 되는 것과 안 되는 것 (4.7 과 4.8)

설치된 엔진은 `4.8.stable.official.6b1d9928d` 입니다. 문서는 4.7 과 4.8 판의 원본을 각각 열어 비교했습니다.

| 기능 | 4.7 | 4.8 | 이 게임에서의 뜻 |
| --- | --- | --- | --- |
| GPUParticles2D 기본 | 됨 | 됨 | 불티와 연기에 쓸 수 있음 |
| 입자 꼬리(trail) | 안 됨 | 안 됨 | 직접 띠를 그림 |
| 하위 입자, `emit_particle()` | 안 됨 | 안 됨 | 노드를 따로 두고 코드로 켬 |
| 입자 난류(turbulence) | 막는 코드를 못 찾음 | 왼쪽과 같음 | 실행 확인 필요. 문서는 "GPU 비용이 크다"고 함 |
| 입자와 `LightOccluder2D` 충돌 | 소스에 있음 | 소스에 있음 | 불티가 바닥에 튀는 데는 맞지 않음 |
| glow(`WorldEnvironment`) | 됨(간단한 판) | 됨(간단한 판) | 3.7 참고 |
| **HDR 2D** | **됨. 표는 "안 됨"** | **됨. 표는 "안 됨"** | 아래 설명 |
| HDR 모니터 출력 | 안 됨 | 안 됨 | 상관없음 |
| 화면 읽기(`hint_screen_texture`) | 됨 | 됨 | 열기, 충격파 |
| 깊이 읽기(`hint_depth_texture`) | 됨 | 됨 | 3D 셰이더용. 2D 노드에는 해당 없음 |
| normal/roughness 버퍼 | 안 됨 | 안 됨 | 상관없음 |
| 컴포지터 효과, 컴퓨트 셰이더 | 안 됨 | 안 됨 | 화면 전체 사각형 셰이더로 대신함 |
| 2D 조명, 그림자, 노멀맵 | 됨 | 됨 | 3.6 참고 |
| 3D 데칼(`Decal`) | 안 됨 | **됨(새로 들어옴)** | 3D 지형을 넣으면 그을음에 쓸 수 있음 |
| 볼류메트릭 포그 | 안 됨 | 안 됨 | 빛줄기는 그림으로 만듦 |
| 깊이·높이 안개(3D) | 됨 | 됨 | 3D 지형을 넣을 때 |
| 디밴딩, MSAA 2D | 안 됨 | 안 됨 | 어두운 그러데이션의 띠는 잡음으로 숨김 |

근거 [원문]:
- 기능 표: [4.8](https://github.com/godotengine/godot-docs/blob/4.8/tutorials/rendering/renderers.rst), [4.7](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/rendering/renderers.rst)
- 꼬리, 하위 입자, 직접 뿌리기의 경고문: [particles_storage.cpp 4.8](https://github.com/godotengine/godot/blob/4.8-stable/drivers/gles3/storage/particles_storage.cpp)
- 난류의 비용: [ParticleProcessMaterial 4.8](https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/ParticleProcessMaterial.xml)
- glow 의 제한: [Environment 4.8](https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/Environment.xml)

### 문서끼리 어긋나는 곳 두 군데

**HDR 2D.** 4.7 과 4.8 의 렌더러 비교표는 "2D HDR Viewport: Not supported"라고 적습니다. 이 칸은 낡은 것으로 보입니다.
- PR [#109095](https://github.com/godotengine/godot/pull/109095)(4.5)는 "#87360 에서 Compatibility 에 HDR 2D 가 들어갔는데 문서가 고쳐지지 않았다"며 클래스 문서를 고쳤습니다 [원문]. PR [#110065](https://github.com/godotengine/godot/pull/110065) 가 프로젝트 설정의 문서를 마저 고쳤습니다 [원문].
- 4.8 소스에도 HDR 이면 `GL_RGBA16F` 를 쓰는 코드가 있습니다 [원문: [texture_storage.cpp](https://github.com/godotengine/godot/blob/4.8-stable/drivers/gles3/storage/texture_storage.cpp)].
- 이 Mac 에서 켜 보지는 않았습니다.

**데칼.** 4.8 의 `Decal` 클래스 문서는 아직 "Compatibility 는 안 됨"이라고 적습니다. [4.8 릴리스 노트](https://godotengine.org/releases/4.8/), 4.8 비교표, PR [#118070](https://github.com/godotengine/godot/pull/118070) 은 된다고 합니다 [원문]. 면 하나에 8개, 화면에 기본 64개입니다. `Decal` 은 3D 노드이므로 지금의 2D 바닥에는 쓸 수 없습니다.

### 4.8 에서 새로 생긴 것
- `Trail3D` 노드가 생겼습니다 [원문: 릴리스 노트]. 3D 전용이고, 1.0 을 넘는 색은 지원하지 않습니다. 2D 칼자국에는 쓰지 않습니다.

---

## 3. 불이 무거워 보이는 까닭

Path of Exile 의 불만 따로 설명한 개발자 자료는 찾지 못했습니다. 아래는 가까운 자료에서 모은 것입니다.

| 요소 | 자료가 말하는 것 | 이 게임에 옮기면 [추측] |
| --- | --- | --- |
| 겹치기 | PoE 의 이펙트 담당자는 메시와 텍스처로 시작하고, 입자를 더하고, 겹을 늘려 가며 여러 번 고친다고 합니다 [원문: [인터뷰](https://www.pathofexile.com/forum/view-thread/2392560)] | 심, 몸통, 뜯긴 끝, 불티, 연기, 빛을 따로 조절 |
| 타이밍 | 같은 인터뷰가 "예비 동작과 타이밍"을 입자에도 쓴다고 합니다 [원문] | 빨아들임, 터짐, 머무름, 식음의 네 마디 |
| 움직임 | Diablo 3 는 크기가 다른 잡음의 알파를 `T1 × T2 × 2` 로 곱했습니다 [원문: [JangaFX 해설](https://jangafx.com/insights/diablo-3-vfx-experiments)] | 지금의 "합"을 "곱"으로 바꿔 구멍과 덩어리를 만듦 |
| 잡음의 질 | 같은 해설: 속도가 너무 다르면 두 장이 미끄러져 보이고, 크기 비율은 0.5, 1, 2 처럼 두 배씩이 좋으며, 중간 밝기가 모자라면 움직임이 죽습니다 [원문] | 지금의 비율은 약 1 : 2.7 : 5.9. 1 : 2 : 4 와 비교 |
| 섞는 방식 | 더하기만 쓰면 겹칠수록 하얗게 뭉칩니다. 뒤를 조금 가리는 blend-add 는 또렷합니다 [원문: 같은 해설] | 이미 `blend_premul_alpha` 를 씀. 새 불에도 지킴 |
| 색 | 실사풍 모닥불을 만든 작가는 덜 거친 잡음과 색의 범위를 넓히는 처리가 큰 차이를 냈다고 합니다 [원문: [80.lv](https://80.lv/articles/creating-a-campfire-vfx-in-ue4)] | 흰노랑은 좁게, 어두운 빨강과 검정은 넓게 |
| 주변의 빛 | Ignitement 는 불의 그림을 줄이고 흐려 빛 지도로 쓰고, 물체는 표면 방향으로 조금 밀어 읽습니다 [원문: [Unity 블로그](https://unity.com/blog/real-time-fluid-simulation-fire-vfx-ignitement-breakdown)] | 화로와 불길이 사람, 벽, 연기를 함께 비춤 |
| 불티 | 같은 글에서 불티는 불의 흐름을 따라갑니다. 80.lv 의 모닥불은 입자를 움직이는 방향으로 늘여 맞춥니다 [원문] | 네모 대신 속도 방향의 짧은 선 |
| 구성 | 80.lv 의 모닥불은 방출기 14개입니다. 불 6, 불티 3, 연기 2, 빛 2, 열기 1 [원문] | 화로에는 더 적게. 끝 장면의 불에는 참고 |
| 플립북 | 한 작가는 288장을 뽑아 모션 블러를 넣고 72장으로 줄였습니다. 블러가 없으면 깜빡임이 심했다고 합니다 [원문: [realtimevfx](https://realtimevfx.com/t/bruno-afonseca-sketch-48/19028)] | 짧은 터짐에는 플립북, 계속 타는 불에는 셰이더 |
| 크기의 순서 | DOOM 의 이펙트 담당자는 중요한 것은 밝고 크게, 불티와 안개는 싸움이 시작되면 뒤로 물린다고 합니다 [원문: [80.lv](https://80.lv/articles/the-secrets-of-vfx-production-for-doom/)] | 적의 공격 예고보다 화로가 밝으면 안 됨 |

**만화처럼 보이게 하는 것** [추측]: 고른 노랑과 주황, 매끈한 혀 모양, 같은 주기의 흔들림, 어두운 부분이 없음, 불만 밝고 주변은 그대로임.

---

## 4. 이펙트별 방법

수치는 모두 시작값 [추측]이고 실행해 보지 않았습니다. 비용은 화면을 덮는 넓이와 겹의 수로 어림했습니다.

### 4.1 바닥의 불, 불길 한 줄

**방법 A. 잡음을 곱해 뜯기는 불 (추천).** `fire_wall.gdshader` 의 `mass` 만 바꿔 비교합니다.

```glsl
// 지금: 합. 값이 가운데로 모여 부드럽습니다.
float mass = body * 0.56 + fine * 0.30 + wisp * 0.14;
// 시험: 곱. 평균은 비슷하고 구멍과 덩어리가 커집니다.
float mul = clamp(body * fine * 2.0, 0.0, 1.0);
mul = clamp(mul * wisp * 2.0, 0.0, 1.0);
mass = mix(mass, mul, rough);          // rough 0.0~1.0 을 눈으로 고름
```

- 곱한 뒤 어두워지면 가운데 밝기를 기준으로 폭을 조절합니다: `clamp((m - 0.5) * k + 0.5 + b, 0.0, 1.0)`. `k` 1.2~1.8, `b` 0~0.15.
- 색: `heat` 0.35 아래를 거의 검은 빨강으로 넓힙니다. 흰노랑은 0.9 위로 좁힙니다.
- 앞쪽 불에 검은 틈이 생기도록, 어두운 곳에서도 알파를 0.4~0.6 남깁니다. premultiplied 이므로 뒤가 눌립니다.
- Compatibility: 됩니다. 비용: 텍스처를 더 읽지 않으므로 거의 그대로입니다.

**방법 B. 플립북.** 짧은 폭발과 치솟음에 씁니다.
- `CanvasItemMaterial` 의 `particles_animation` 을 켜고 가로·세로 칸 수를 적습니다. `GPUParticles2D` 와 `CPUParticles2D` 가 모두 지원합니다 [원문: [2D 입자 문서](https://github.com/godotengine/godot-docs/blob/4.8/tutorials/2d/particle_systems_2d.rst)].
- 16~32장, 초당 24~30장, 한 칸 128~256px. 장 사이를 섞으려면 직접 셰이더를 씁니다.
- 비용: GPU 는 쌉니다. 메모리는 2048×2048 RGBA8 한 장에 16MB 입니다(압축 전, 계산).

**방법 C. 2D 유체 시뮬레이션.** 가장 살아 있지만 지금은 권하지 않습니다.
- Ignitement 는 컴퓨트 셰이더 없이 프래그먼트 셰이더로 유체를 풉니다. 텍스처는 512~1024 입니다. 불티의 갱신에는 컴퓨트 셰이더를 씁니다 [원문].
- Compatibility 용 예제도 있습니다: [Godot_fluid-sim-glsl](https://github.com/zvodd/Godot_fluid-sim-glsl). **라이선스 파일이 없으므로 코드를 가져오면 안 됩니다** [원문].

**불길 한 줄의 시간** [추측]: 지금은 0.42초 달림, 0.03초 간격의 기둥입니다. 앞머리 0.1초 전에 바닥 틈이 먼저 빛나고, 지나간 뒤 2~4초 동안 틈과 연기가 남으면 무게가 생깁니다.

### 4.2 불타는 대검

- **칼날을 따라 붙는 띠.** 그림의 장마다 칼자루와 칼끝의 좌표를 적습니다. 두 점 사이에 사각형을 놓고, UV 의 x 는 칼날의 길이, y 는 불의 높이로 씁니다. `DONGYU_LESSONS.md` 2.4 의 "무기 끝의 자리를 장마다 적는다"와 같은 자료입니다.
- **겹 넷**: 달아오른 날(좁은 더하기), 칼날을 핥는 불(18~30px), 위로 흐르는 큰 불(60~110px), 불티(초당 15~30).
- **관성**: 칼끝의 지난 4~6 프레임 속도를 셰이더에 넘겨, 불을 움직임의 반대로 휘게 합니다. 멈추면 0.15~0.25초 늦게 따라옵니다.
- **빛**: 칼 가운데에 `PointLight2D` 하나. 휘두를 때 1.0 에서 1.6 으로 올립니다.
- Compatibility: 됩니다. 입자 꼬리는 안 되므로 띠는 `Polygon2D`, `Line2D`, `_draw()` 로 그립니다.
- 비용: 작습니다. 다만 장마다 좌표를 적는 손이 많이 갑니다. 가만히 선 우두머리라면 한 쌍이면 됩니다.

### 4.3 칼자국

- 지금의 초승달 모양과 시간은 그대로 두고, 다각형에 UV 와 셰이더를 줍니다.
- `x` 는 베는 방향(0 꼬리, 1 머리), `y` 는 두께(0 안, 1 바깥 날)입니다.

```glsl
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float age = 0.0;                       // 0~1
void fragment() {
	float grain = texture(noise, vec2(UV.x * 0.6 - age * 0.5, UV.y * 2.5)).r;
	float edge = smoothstep(0.70, 0.96, UV.y);   // 바깥 날의 흰 선
	float body = UV.y * UV.x;
	float cut = mix(-0.1, 1.1, age * age) + (1.0 - UV.x) * 0.35;
	float keep = smoothstep(cut, cut + 0.12, grain);
	float a = (body * 0.45 + edge) * keep;
	COLOR = vec4(mix(vec3(0.55, 0.68, 0.85), vec3(1.0), edge) * a, a * 0.5);
}
```

- 보통 베기 0.17초, 강한 베기 0.26초는 지금 값을 지킵니다. 강한 베기에는 0.1초 늦게 사라지는 흐린 겹을 하나 더합니다.
- 불의 대검이면 같은 셰이더의 색만 불의 색으로 바꾸고, 자국을 따라 불티를 뿌립니다.
- Compatibility: 됩니다. 비용: 작습니다. `draw_polygon` 22번을 메시 하나로 모으면 그리기 호출도 줄 수 있습니다.

### 4.4 타격

멈춤, 흔들림, 번쩍임, 선 모양 불티는 이미 있습니다. 모자란 것은 "닿은 자리의 모양"입니다.

| 시간 | 더할 것 |
| --- | --- |
| 0~0.03초 | 베는 방향으로 길쭉한 흰 섬광 하나(보통 70px, 강한 것 130px). 멈춘 동안 보임 |
| 0.03~0.12초 | 방향성 있는 조각 5~9개와 좁은 고리. 뒤쪽 60도 안으로 모음 |
| 0.12~0.5초 | 바닥 먼지, 강한 공격만 작은 연기 |

- 강한 공격에만 화면을 미는 충격파를 씁니다. 세기 0.01~0.02, 0.2초. 모든 타격에 쓰면 어지럽습니다.
- Compatibility: 됩니다. 비용: 섬광과 조각은 작고, 화면 읽기는 중간입니다.

### 4.5 먼지와 연기

- **먼지**: `draw_circle` 대신 뭉게구름 모양 그림 4~6종을 씁니다. 처음에 빠르고 곧 느려지게 하고, 1.0 에서 1.8 배로 커지며 잡음으로 뜯겨 사라집니다. 구르기 4~6개, 강한 공격 8~12개, 0.35~0.7초.
- 먼지에는 `unshaded` 를 쓰지 않습니다. 저녁빛과 화로의 빛을 받아야 장면에 붙습니다. 지금은 `_effects` 층 전체가 `unshaded` 이므로 먼지만 다른 층으로 옮겨야 합니다 [코드].
- **화로의 연기**: 넓은 사각형 대신 80×200px 기둥 하나. 불 바로 위는 붉고 40~60px 위부터 어두워집니다. 불투명도 0.25~0.4.
- 연기는 더하기가 아니라 보통 섞기입니다. 어두운 연기가 있어야 불이 밝아 보입니다 [추측].
- 비용: 작은 기둥은 작습니다. 화면을 덮는 연기를 여러 겹 쌓는 것이 가장 비쌉니다. DOOM 의 담당자도 겹쳐 그리기를 이펙트의 큰 문제로 꼽습니다 [원문: 위 80.lv].

### 4.6 동굴의 빛

**기본 짜임 (추천)**: `CanvasModulate` 로 어둡게 하고 `PointLight2D` 로 밝힙니다. 더하기 스프라이트는 보조로만 씁니다.
- 공식 문서: 더하기 스프라이트는 훨씬 빠르지만, 완전히 어두운 곳을 제대로 밝히지 못하고 그림자와 노멀맵이 없습니다 [원문: [2D 조명 문서](https://github.com/godotengine/godot-docs/blob/4.8/tutorials/2d/2d_lights_and_shadows.rst)].
- **조명 수의 한도**: 4.8 소스에서 그림 하나가 받는 `PointLight2D` 는 **15개**에서 멈춥니다(상수는 16) [원문: [rasterizer_canvas_gles3.cpp](https://github.com/godotengine/godot/blob/4.8-stable/drivers/gles3/rasterizer_canvas_gles3.cpp)]. 지금 바닥은 한 장짜리 그림이라 화면에 걸친 모든 조명이 그 한 장에 모입니다. 화면 안의 조명은 8~10개 아래로 잡는 것이 안전합니다 [추측].

| 것 | 시작값 [추측] |
| --- | --- |
| 동굴의 바탕색 | `(0.16, 0.15, 0.24)`. 길과 적이 보이는지 먼저 확인 |
| 화로 | 폭 700~800px(세로는 0.77 배), 세기 1.0~1.3, 색 `#FF9A4A` |
| 횃불 | 폭 380~460px, 세기 0.7~0.9 |
| 주인공 둘레 | 폭 300px, 세기 0.2~0.3, 푸른 회색. 캄캄한 곳에서도 몸이 보이게 함 |
| 일렁임 | 불의 시계와 같은 값. 느린 ±6%, 빠른 ±2%, 자리 ±2px |

- **그림자**: `LightOccluder2D` 는 됩니다. 필터는 `None` 이 가장 빠르고 도트 그림에 어울리며, `PCF13` 은 몇 개에만 쓰라고 합니다 [원문: 같은 문서]. 다만 쿼터뷰에서는 벽의 윗면까지 그림자가 덮어 어색할 수 있습니다 [추측]. 기둥의 발밑 모양에만 먼저 시험합니다.
- 사람의 그림자는 조명으로 만들지 말고, 가까운 불의 반대쪽으로 늘인 타원으로 만드는 것을 권합니다. 불을 점 하나로 보고 그림자를 만들었더니 어색해서 끄고 가짜 그림자를 놓았다는 작가의 기록이 있습니다 [원문: 위 realtimevfx].
- **노멀맵**: `CanvasTexture` 로 붙입니다. 켜면 전체가 어두워 보이므로 `Height` 와 `Energy` 를 올립니다 [원문: 2D 조명 문서]. 바위 벽에는 효과가 크고, 사람은 모든 장마다 노멀맵이 필요하므로 윤곽빛(`lit`)이 쌉니다 [추측].
- **빛줄기**: 볼류메트릭 포그가 안 되므로 사다리꼴 사각형에 잡음을 흘립니다. 동굴 입구의 저녁빛에 한두 개, 불투명도 0.08~0.18, 천천히(초당 0.02~0.05). 그 안에 먼지 알갱이 10~20개.
- **빛무리**: 횃불마다 흐린 더하기 원 하나(80~140px, 0.15~0.25)면 glow 없이도 비슷합니다.

### 4.7 glow

| 선택 | 좋은 점 | 나쁜 점 |
| --- | --- | --- |
| A. 더하기 원 (추천) | 싸고, 자리마다 조절됨 | 불의 모양을 따라가지 않음 |
| B. glow, HDR 2D 끔 | 켜기 쉬움 | 밝은 얼굴과 옷도 빛날 수 있음 |
| C. glow + HDR 2D | 1.0 을 넘긴 불만 빛나게 함 | 섞는 계산이 바뀌어 모든 색을 다시 맞춰야 함 |

- 2D 에서는 `Environment` 의 배경을 `Canvas` 로 두고 `Canvas Max Layer` 로 HUD 를 뺍니다 [원문: [환경 문서](https://github.com/godotengine/godot-docs/blob/4.8/tutorials/3d/environment_and_post_processing.rst)].
- Compatibility 의 glow 는 `levels`, `normalized`, `strength`, `blend_mode`, `mix`, `map` 이 없습니다. 섞기는 항상 Screen 입니다 [원문: Environment 클래스 문서]. 조절할 것은 세기, bloom, 문턱값, 배율, 상한입니다.
- C 를 고르면 색을 받는 텍스처에 `source_color` 를 붙여야 합니다. 반투명한 것이 더 진하게 보입니다 [원문: 같은 환경 문서]. 셰이더 안에 숫자로 적은 불의 색도 달라 보일 것입니다 [추측]. 그래서 불의 모양을 정한 뒤에 정하는 것이 좋습니다.

### 4.8 비용을 어림한 표

끝 장면의 사각형 크기는 코드에서 계산했습니다. 논리 화면은 1280×720 입니다.

| 것 | 크기(px) | 한 점당 하는 일 | 어림 |
| --- | --- | --- | --- |
| 뒤 불벽 / 앞 불벽 | 1640×573 / 1640×430 | 잡음 6번 | 중간 |
| 연기 | 1640×520 | 잡음 3번 | 중간 |
| 달아오른 바닥 | 1640×620 | 잡음 3번, 이웃 칸 18번 계산 | 큼 |
| 열기 | 1640×420 | 잡음 2번, 화면 1번, 화면 전체 복사 1번 | 중간 |
| 화로 불 | 126×189 | 잡음 6번 | 작음 |
| `PointLight2D` 하나 | 폭 760 | 겹치는 모든 그림에 계산 추가 | 중간 |

- 창 크기로 늘려 그리는 방식(`canvas_items`)이므로 2560×1440 창에서는 칠하는 점이 네 배입니다.
- 화면 읽기는 처음 쓰는 노드 앞에서 화면 전체를 한 번 복사합니다. 두 번째부터는 다시 복사하지 않으므로, 열기와 충격파가 겹치면 하나가 사라집니다. 그 사이에 `BackBufferCopy` 를 둡니다 [원문: [화면 읽기 문서](https://github.com/godotengine/godot-docs/blob/4.8/tutorials/shaders/screen-reading_shaders.rst)].
- 입자가 많으면 `GPUParticles2D` 가 빠르고, 낮은 사양이거나 GPU 가 막힌 때에는 `CPUParticles2D` 가 나을 수 있습니다 [원문: 2D 입자 문서]. 지금의 200개 남짓은 급히 바꿀 까닭이 없습니다 [추측].

---

## 5. 다음에 할 것 (제안, 앞이 먼저)

한 줄이 "해 볼 수 있는 변화 하나"입니다. 모두 제안이며, 순서도 바꿀 수 있습니다.

| 순서 | 바꿀 것 | 화면에서 보이는 것 | 일의 크기 |
| --- | --- | --- | --- |
| 1 | 화로에 `PointLight2D`, 불과 같은 시계 | 지나가는 주인공과 적이 화로 쪽부터 밝아짐 | 작음 |
| 2 | `fire_wall` 의 잡음을 곱으로, 어두운 빨강을 넓게 | 불이 덩어리지고 뜯김 | 작음 |
| 3 | 화로에 불티(속도 방향의 선)와 작은 연기 | 불이 공기와 이어짐 | 작음 |
| 4 | 칼자국 셰이더 | 칼자국에 결이 있고 뜯기며 사라짐 | 작음~중간 |
| 5 | 타격 섬광과 조각, 빛을 받는 먼지 | 닿은 자리가 분명해짐 | 중간 |
| 6 | 우두머리의 칼날을 따라 붙는 불 | 검이 타는 것으로 보임 | 중간 |
| 7 | 동굴의 어둠, 횃불, 입구의 빛줄기 | 동굴의 분위기 | 중간. 동굴 맵이 있어야 함 |
| 8 | glow 비교(A, B, C) | 밝은 곳이 번짐 | 작음. 색 맞추기는 큼 |

1번에서 볼 것:
- 지금의 `fire_glow` 와 `PointLight2D` 를 함께 쓰면 바닥이 두 번 밝아집니다. `fire_glow` 의 `gain` 을 낮추거나 뺍니다.
- `figure.gd` 와 `dusk_ground.gdshader` 는 `unshaded` 가 아니므로 조명을 받습니다 [코드]. 우두머리의 `firelit.gdshader` 는 `unshaded` 라 받지 않습니다 [코드].
- 적의 공격 예고가 화로 옆에서도 잘 보이는지 사진으로 확인합니다.

**기획자가 고를 것**
- 불의 색: 지금처럼 밝은 주황인지, 어두운 빨강과 검은 연기 쪽인지. 기획서 10.1 의 "밝고 서정적인 판타지"와 PoE 의 무거운 불은 서로 당깁니다. 추천은 "장면은 서정적으로, 도적과 우두머리의 불만 무겁게"입니다.
- 불의 2px 칸과 초당 장 수: 부드럽게 둘지, 초당 12~15장으로 끊을지.

---

## 6. 참고할 공개 코드와 라이선스

모두 원래 페이지나 LICENSE 파일을 열어 확인했습니다 [원문]. godotshaders.com 의 라이선스는 **코드에만** 해당합니다. 그림과 영상은 빠집니다.

| 쓸 곳 | 코드 | 종류 | 라이선스 |
| --- | --- | --- | --- |
| 불(기본) | [2D fire](https://godotshaders.com/shader/2d-fire/) | canvas_item, Godot 3 문법 | CC0 표시. 단 Febucci 의 글에서 옮겼다고 적혀 있고, 그 원문은 미확인 |
| 불 | [2D Fire (loop_box)](https://godotshaders.com/shader/2d-fire-2/) | canvas_item | CC0 |
| 불(만화풍, 비교용) | [Anime Style Fire 2D](https://godotshaders.com/shader/anime-style-fire-2d/), [GitHub](https://github.com/profesorshader/shader-anime-style-fire-2d) | canvas_item | CC0 / GitHub 는 MIT |
| 횃불, 연기, 불티 | [Procedural Torch & Candle](https://godotshaders.com/shader/procedural-torch-candle-shader-fire-smoke-sparks/) | canvas_item | CC0. 넓게 쓰면 무겁다고 작성자가 적음 |
| 불꽃 사라짐 | [HYPER VFX Fire](https://godotshaders.com/shader/hyper-vfx-fire-procedural-flame-with-soft-burn-out/) | spatial(옮겨야 함) | MIT |
| 폭발 | [Pixel Art Explosion (2D)](https://godotshaders.com/shader/pixel-art-explosion-shader-2d/) | canvas_item. 작성자가 4.4, 4.7 의 Compatibility 에서 확인했다고 적음 | MIT |
| 칼자국 | [Pixel Slash](https://godotshaders.com/shader/pixel-slash-shader/) | canvas_item | CC0 |
| 칼자국(기능 많음) | [Procedural Idyllic Slash (2D)](https://godotshaders.com/shader/procedural-idyllic-slash-2d/) | canvas_item. 작성자가 무겁다고 적음 | MIT |
| 충격파 | [2D Shockwave](https://godotshaders.com/shader/2d-shockwave-ripple-distortion-screen-space-chromatic-edge/) | canvas_item, Compatibility 된다고 적음 | MIT |
| 타서 사라짐 | [2D Dissolve with Burn Edge](https://godotshaders.com/shader/2d-dissolve-with-burn-edge-no-texture-needed/) | canvas_item, Compatibility 된다고 적음 | MIT |
| 연기 | [Noise-Based Moving Smoke](https://godotshaders.com/shader/noise-based-moving-smoke-effect/) | canvas_item | CC0 |
| 안개 | [Animated 2D Fog](https://godotshaders.com/shader/procedural-2d-fog-with-pixelation/) | canvas_item | MIT |
| 빛줄기 | [God rays](https://godotshaders.com/shader/god-rays/) | canvas_item | CC0 |
| 빛줄기(4.5) | [God Rays, inspired by pend00](https://godotshaders.com/shader/god-rays-shader-inspired-by-pend00-godot-4-5/) | canvas_item | CC0 |
| 윤곽빛 | [2D Rim Light](https://godotshaders.com/shader/2d-rim-light/) | canvas_item | CC0 |
| 타격, 칼자국, 폭발 묶음 | [godot-stylized-2d-vfx-lite](https://github.com/reebo0/godot-stylized-2d-vfx-lite) | Godot 4.4+, Compatibility 된다고 적음 | MIT |
| 폭발, 연기, 불 묶음 | [godot-vfx-2d-free](https://github.com/Spyridon-Pikoulas/godot-vfx-2d-free) | Godot 4.3~4.7, Compatibility 된다고 적음 | CC BY 4.0. 만든 이 표시 필요 |

지킬 것:
- MIT 코드를 옮기면 저작권 표시와 허가문을 함께 남깁니다. `game/assets/sfx/SOURCES.md` 처럼 셰이더 폴더에도 출처 파일을 두기를 권합니다.
- 추천은 "읽고 우리 셰이더에 맞게 새로 쓰기"입니다. 위의 코드 대부분은 불의 무게보다 간단함을 목표로 합니다.
- **쓰지 말 것**: "Shadertoy port" 표시가 붙은 셰이더. godotshaders.com 은 원작자가 따로 정하지 않으면 CC BY-NC-SA 3.0 이라고 안내합니다 [원문: [라이선스 안내](https://godotshaders.com/license/)]. 이름에 다른 게임이 들어간 셰이더(예: Balatro)도 CC0 표시와 상관없이 뺐습니다. 원래 게임의 코드인지 알 수 없습니다.

---

## 7. 확인하지 못한 것

- **게임에서 돌려 보지 않았습니다.** 이 문서의 셰이더 조각과 수치는 실행한 적이 없습니다. 프레임 시간도 재지 않았습니다.
- 이 Mac 에서 HDR 2D 와 2D glow 가 실제로 어떻게 보이는지, 입자 난류가 Compatibility 에서 도는지 확인하지 못했습니다.
- PoE 의 불을 만드는 방법을 직접 다룬 자료를 찾지 못했습니다. ExileCon 2023 의 렌더링 발표는 [공식 글](https://www.pathofexile.com/forum/view-thread/3447463)이 있다는 것만 [검색]으로 알고, 영상은 보지 않았습니다.
- Diablo 3 의 GDC 2013 발표는 [GDC Vault 안내](https://gdcvault.com/play/1017660)만 열었습니다. 내용은 JangaFX 의 해설로 읽었습니다. 영상은 GDC 유튜브에 무료로 있다고 합니다 [원문: [Game Developer](https://www.gamedeveloper.com/art/video-how-blizzard-created-the-visual-effects-of-i-diablo-iii-i-)]. 불의 색과 시간을 다루는지는 모릅니다.
- 4.8 온라인 문서는 앞으로 바뀔 수 있습니다. 2장의 어긋난 두 곳은 문서가 고쳐지면 다시 봅니다.
