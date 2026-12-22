# 03. 그림 소재, 글꼴, UI, 아이콘 조사

**결론과 추천** (확인한 날: 2026-12-22)
1. 배경과 소품은 받아 쓸 묶음을 찾지 못했습니다. 무료 도트 묶음은 대부분 16~64px 타일이라 키 157px 주인공 옆에 놓을 수 없습니다. 지금처럼 PixelLab 과 codex 로 만들기를 추천합니다.
2. 바로 쓸 만한 것은 CC0 네 가지입니다. Kenney Particle Pack(512px 입자), Unity Labs 연기·불 플립북, Kenney Input Prompts(키 그림), Kenney Fantasy UI Borders(창 테두리)입니다.
3. 글꼴은 이미 있는 Hahmlet 과 Galmuri11 로 충분합니다. 본문용을 더한다면 Pretendard 나 Noto Sans KR 입니다. 모두 OFL 이라 파는 게임에 넣을 수 있고, 저작권 문구와 OFL 전문을 함께 넣어야 합니다.
4. PixelLab 과 OpenAI 약관은 모두 결과물이 사용자의 것이라고 적습니다. 다만 남의 권리를 침해하지 않을 책임은 사용자에게 있고, Steam 에는 AI 사용을 밝혀야 합니다.
5. 가장 큰 함정은 "CC0 라고 적혔지만 원본은 아닌 것"입니다. 실제 예(LPC Caves)를 5장에 적었습니다.

## 0. 읽는 법

- **[원문]** 원래 페이지나 받은 파일을 직접 열어 확인했습니다.
- **[검색]** 검색 결과의 요약으로만 보았습니다. 라이선스는 "미확인"으로 다룹니다.
- **[추측]** 제 판단입니다. "맞음/안 맞음" 평가는 모두 여기에 듭니다. 크기, 시점, 설명 글로 판단했고, 게임 화면에 넣어 보지는 않았습니다.
- 비교 기준: 화면 1280×720, 주인공 키 약 157px, 칸 256px, 비스듬히 내려다보는 시점, 통째로 그린 맵.
- kenney.nl 은 자동 접속을 거부했습니다(403). 우회하지 않고, 제작자의 itch.io 와 OpenGameArt 페이지로 확인했습니다.
- 크기를 재려고 작은 파일 8개만 임시 폴더에 받았습니다. 게임에는 아무것도 넣지 않았습니다.
- 이 문서는 법률 자문이 아닙니다.

## 1. 동굴과 도적 소굴의 소품·배경

### 1.1 2D 묶음: 그대로 쓸 것이 없습니다

| 이름과 주소 | 만든 이 | 라이선스 | 크기 | 시점 | 이 게임에 맞는가 [추측] |
| --- | --- | --- | --- | --- | --- |
| [Isometric Miniature Dungeon](https://opengameart.org/content/isometric-miniature-dungeon) ([itch.io](https://kenney-assets.itch.io/isometric-dungeon-tiles)) | Kenney | CC0 [원문] | 256×512, 72개 | 30°×45° 아이소메트릭 | 크기만 맞습니다. 마름모 시점이고 도트가 아닙니다. 상자·통의 배치 참고용 |
| [2d Isometric Pixel art Cave tiles](https://opengameart.org/content/2d-isometric-pixel-art-cave-tiles) | Kipperfalcon | CC0 [원문]. 5장의 이력 참고 | 32, 64, 128 | 아이소메트릭 | 안 맞음. 광물·장식의 종류 참고용 |
| [Roguelike Caves & Dungeons](https://opengameart.org/content/roguelike-caves-dungeons-pack) | Kenney | CC0 [원문] | 522개. 칸 크기는 페이지에 없음 | 위에서 봄 | 안 맞음. 소품 목록 참고용 |
| [OPP2017 Cave and mine cart](https://opengameart.org/content/opp2017-cave-and-mine-cart) | Hapiel 외 | CC0 를 고를 수 있음 [원문] | 32×32, 400개 이상 | **옆에서 봄** | 안 맞음. 수정·버섯·광차 참고용 |
| [Cave tileset](https://opengameart.org/content/cave-tileset-0) | Beast | CC-BY 3.0 또는 GPL 2.0 [원문] | 16×16 | 위에서 봄 | 안 맞음. 쓸 이유가 없음 |
| [LPC Caves](https://opengameart.org/content/lpc-caves) | sharm(mikest 올림) | CC0 라고 적혔으나 **의심** | LPC 원본은 32×32 | 위에서 봄 | 안 맞음. 라이선스도 위험(5장) |

### 1.2 3D 소품: 같은 각도로 찍어 밑그림으로 쓸 수 있습니다

3D 모형은 카메라 각도를 우리가 정하므로 시점 문제가 없습니다. 그대로 찍으면 도트로 보이지 않으므로, 찍은 그림을 밑그림으로 삼아 도트로 다시 그려야 합니다. 이 방법은 시험하지 않았습니다 [추측].

| 이름과 주소 | 만든 이 | 라이선스 | 내용 | 쓸모 [추측] |
| --- | --- | --- | --- | --- |
| [Poly Haven 모형](https://polyhaven.com/models) | 모형마다 다름 | 모두 CC0 [원문: [라이선스](https://polyhaven.com/license)] | 실사풍. 예: [Treasure Chest](https://polyhaven.com/a/treasure_chest)(Rico Cilliers), Wooden Crate 01·Wooden Barrels 01·Wooden Lantern 01(James Ray Cock), Boulder 01(Rico Cilliers), Kite Shield(Ulan Cabanilla) | **가장 좋음.** 통·상자·등불·바위의 형태와 빛 밑그림 |
| [KayKit Dungeon Pack](https://kaylousberg.itch.io/kaykit-dungeon-pack) | Kay Lousberg | CC0 [원문] | 통, 상자, 탁자, 깃발, 함정 등 무료판 200개 이상 | 장난감 같은 모양이라 그대로는 안 맞음. 배치 시험용 |
| [Lowpoly Goblin Camp](https://byndwalker.itch.io/lowpoly-goblin-camp) | ByndWalker | **무료판만 CC0** [원문]. 유료판은 별도 상업 라이선스 | 무료: 천막 5, 오두막 2, 돌집, 울타리, 우리, 돌. 모닥불·통·상자는 **유료판** | 소굴 천막과 우리의 참고용 |
| [Low Poly Camping Assets](https://opengameart.org/content/low-poly-camping-assets) | Saraskau | CC0 [원문] | 천막, 모닥불, 배낭, 의자 | 현대 캠핑풍일 수 있음. 우선순위 낮음 |
| [Quaternius](https://quaternius.com/faq.html) | Quaternius | 묶음마다 CC0 또는 [QAL](https://quaternius.com/license.html) [원문] | 중세 마을 등 | 두 라이선스 모두 상업 게임에 가능. QAL 은 소재 자체의 재배포 금지. 묶음 페이지에서 꼭 확인 |

## 2. 이펙트(VFX)

| 이름과 주소 | 만든 이 | 라이선스 | 크기 | 이 게임에 맞는가 [추측] |
| --- | --- | --- | --- | --- |
| [Particle Pack](https://opengameart.org/content/particle-pack-80-sprites) | Kenney | CC0 [원문, 파일 안 License.txt] | 512×512, PNG 96장(직접 잼) | **맞음.** 셰이더와 입자의 재료. 부드러운 그림이라 도트 옆에서는 크기나 색 단계를 줄여야 함 |
| [Unity Labs VFX 플립북](https://unity.com/blog/engine-platform/free-vfx-image-sequences-flipbooks) | Thomas Iché, Unity Labs Paris | CC0 [원문] | 촛불 연기, 구름, 폭발, 불덩이, 불꽃, 연기 등 20종. 칸 크기 미확인 | **맞음.** 연기와 큰 불의 움직임. 실사풍이라 색 줄이기 필요. 촛불 연기 파일(약 1.7MB) 주소가 살아 있음을 확인 |
| [Animated particle effects #1](https://opengameart.org/node/22567) | para | CC0 [원문] | 칸 128×128, 시트 1024, 64장, 30fps | **시점이 맞음.** 대부분 카메라를 X축 45°로 기울여 만들었다고 적혀 있음. 받아서 볼 가치가 큼 |
| [Brackeys' VFX Bundle](https://brackeysgames.itch.io/brackeys-vfx-bundle) | Brackeys(Kenney, Picster, Thomas Iché, CodeManu 의 것을 묶음) | CC0 [원문]. Picster 원본은 확인하지 않음 | 26MB. 칸 크기 미확인 | 편한 묶음. 위의 원본을 따로 받으면 출처가 더 분명함 |
| [Free VFX asset pack](https://opengameart.org/content/free-vfx-asset-pack) | CodeManu | CC0 [원문] | 도트 이펙트 22종, 30·60fps, 94.6MB. 칸 크기 미확인 | 도트라 어울릴 수 있음. 크기를 먼저 확인 |
| [Lots of game effects](https://opengameart.org/content/lots-of-game-effects) | Soluna Software | CC0 [원문] | Fire01 1024×1024, Explosion25·Effect36 512×512(직접 잼) | Fire01 을 열어 보니 가장자리가 지저분함. 추천하지 않음 |
| [Animated Fire](https://opengameart.org/content/animated-fire) | BenHickling | CC0 [원문] | 64×64, 60장 | 작음. 촛불·횃불 끝에는 가능 |
| [Fire Smoke Animations](https://opengameart.org/content/fire-smoke-animations) | Reactorcore | CC0 [원문] | 8~44px(직접 잼) | 주역으로는 안 맞음. 작은 불티·먼지용 |
| [Explosions - Pixel Art](https://aim-studios.itch.io/explosions-pixel-art) | Aim studios | CC0 [원문] | 32, 64 | 안 맞음. 박자 참고용 |
| [Explosion Minipack](https://reactorcore.itch.io/explosion-spriteanim-sheet-minipack) | Reactorcore | 본문에 없음. 댓글에서 제작자가 "CC0"라고 답함 [원문] | 32, 64, 16장 | 안 맞음 |
| [Fire VFX Pixel Art Pack](https://thewardino.itch.io/fire-vfx-pack) | TheWardino | 자체 약관. 상업 게임 가능, 재배포 금지. 1달러 이상 [원문] | 32×32 | 안 맞음. 옆에서 보는 게임용 표시 |
| [Free Stylized Sprite VFX](https://kalponic-studio.itch.io/free-stylized-sprite-vfx) | Kalponic Studio | CC-BY 4.0 표시와 자체 조건이 함께 있음 [원문] | 15종. 크기 미확인 | 조건이 엇갈려 추천하지 않음 |

이미 불, 연기, 충격파, 아지랑이 셰이더가 `game/assets/shaders/` 에 있습니다. 새 시트를 통째로 넣기보다 이 셰이더에 Kenney 입자를 재료로 더하는 편이 그림체를 지키기 쉽습니다 [추측].

[Godot Shaders](https://godotshaders.com/license/) 의 셰이더는 글마다 CC0, MIT, GPL v3, Shadertoy 이식으로 다릅니다. CC0 와 MIT 만 씁니다. Shadertoy 이식은 따로 정하지 않으면 CC BY-NC-SA 라 팔 수 없습니다 [원문].

## 3. UI, 아이콘, 키 그림

| 이름과 주소 | 만든 이 | 라이선스 | 크기 | 이 게임에 맞는가 [추측] |
| --- | --- | --- | --- | --- |
| [Fantasy UI Borders](https://kenney-assets.itch.io/fantasy-ui-borders) | Kenney | CC0 [원문, License.txt] | 테두리 48×48 과 96×96 각 128장, 구분선 별도(직접 잼) | **맞음.** 9조각 창 테두리. 색을 입혀 멈춤 화면·대화창에 사용 |
| [Golden UI](https://opengameart.org/content/golden-ui) | Buch | CC0 [원문] | 시트 606×414. 제작자가 2배 확대를 권함 | 열어 보니 굵은 도트의 금색 창. 섬세한 인물 그림과 결이 다름. 참고용 |
| [Golden UI 큰 판](https://opengameart.org/content/golden-ui-bigger-than-ever-edition) | Buch | **CC-BY-SA 3.0** [원문] | 미확인 | 쓰지 않음(5장) |
| [RPG GUI construction kit](https://opengameart.org/content/rpg-gui-construction-kit-v10) | Lamoot | CC-BY 3.0 [원문] | 미확인 | 나무풍. CC0 대안이 있어 우선순위 낮음 |
| [Input Prompts](https://kenney-assets.itch.io/input-prompts) | Kenney | CC0 [원문] | 1,500개 이상, 비트맵과 벡터. 64×64 [검색] | **맞음.** 키보드·마우스 포함. 크기를 마음대로 바꿀 수 있음 |
| [Input Prompts Pixel 16×](https://kenney-assets.itch.io/input-prompts-pixel-16) | Kenney | CC0 [원문] | 16×16, 800개 이상 | 3~4배로 키우면 굵은 도트. Galmuri 와는 어울릴 수 있음 |
| [Xelu 키보드·패드 그림](https://opengameart.org/content/free-keyboard-and-controllers-prompts-pack) | xelu | CC0 [원문] | 미확인 | 예비 |
| [496 RPG icons](https://opengameart.org/content/496-pixel-art-icons-for-medievalfantasy-rpg) | Henrique Lazarini(7Soul1), gnola14 올림 | CC0 [원문] | 34×34, 496장(직접 잼) | 작음. 2배로 키운 임시 아이콘이나 구도 참고용. 5장의 이력 참고 |
| [Game-icons.net](https://game-icons.net/) | Lorc, Delapouite 등 | **CC-BY 3.0**, 일부 퍼블릭 도메인 [원문] | SVG, 4,180개 | 단색 그림. 기술·원소 표시로 좋음. 만든 이를 적어야 함 |

추천: 무기 일곱 자루와 회복약은 이 게임의 얼굴이므로 직접 만듭니다. 원소 표시는 Game-icons 로 임시로 두고, 최종본은 기획자가 고릅니다.

Game-icons 표기 예 [원문의 형식]: `Icons made by Lorc. Available on https://game-icons.net` — 쓴 아이콘의 만든 이를 모두 적습니다. 비디오 게임은 메뉴에서 볼 수 있으면 된다고 FAQ 에 적혀 있습니다([FAQ](https://game-icons.net/faq.html)).

## 4. 무늬와 노이즈

| 출처 | 라이선스 | 쓸모 |
| --- | --- | --- |
| Godot 의 [NoiseTexture2D](https://docs.godotengine.org/en/stable/classes/class_noisetexture2d.html) | 엔진 기능 | **먼저 쓸 것.** 받을 파일이 없음. FastNoiseLite 로 만들고 노멀맵도 만듦 [원문: 문서 원본] |
| [700+ Noise Textures](https://opengameart.org/content/700-noise-textures), Screaming Brain Studios | CC0 [원문] | 128, 256, 512px 768장. 연기·불 셰이더용 |
| [ambientCG](https://docs.ambientcg.com/license/) | 전부 CC0, 게임에 원본 포함 가능 [원문] | 바위·흙 재질. "rock" 재질 76개. 맵에 반복해 깔지 말고 밑그림이나 노멀맵 재료로만 |
| [Poly Haven](https://polyhaven.com/license) | 전부 CC0, 파는 제품에 포함 가능 [원문] | 위와 같음 |

## 5. 라이선스 함정

1. **CC0 표시가 틀릴 수 있습니다.** LPC Caves 는 CC0 로 올라왔지만, 올린 사람이 "LPC 기본 그림의 색을 바꾼 것이고 원래 그림은 내가 만들지 않았다"고 적었습니다 [원문]. [LPC 기본 그림](https://opengameart.org/content/liberated-pixel-cup-lpc-base-assets-sprites-map-tiles)은 CC-BY-SA 3.0 과 GPL 3.0 입니다 [원문]. 쓰지 않습니다.
2. **같은 작가의 다른 판이 다른 라이선스입니다.** Golden UI 는 CC0, 큰 판은 CC-BY-SA 3.0 입니다 [원문].
3. **CC-BY-SA 와 GPL 은 피합니다.** 고친 그림을 같은 라이선스로 풀어야 하는 부담이 생깁니다. GPL 그림이 게임 전체에 어디까지 미치는지는 확인하지 않았습니다. OpenGameArt 도 CC-BY, CC-BY-SA, GPL 이 Apple App Store 약관과 부딪친다고 알립니다([FAQ](https://opengameart.org/content/faq)) [원문].
4. **여러 라이선스가 적혀 있으면 하나만 골라 지키면 됩니다**(같은 FAQ) [원문]. 고른 것을 기록합니다.
5. **미리보기 그림은 쓰지 않습니다.** 내려받는 파일과 라이선스가 다를 수 있습니다(같은 FAQ) [원문].
6. **페이지와 파일 안의 문구가 다를 수 있습니다.** Kipperfalcon 묶음은 README 가 CC-BY 와 재배포 금지를 적어 운영자가 지적했고, 뒤에 고쳤습니다 [원문]. 고친 파일은 열어 보지 않았습니다.
7. **원작이 남의 게임일 수 있습니다.** 496 icons 는 올린 이가 "저작권 있는 게임에서 나온 아이콘을 뺐다"고 적었습니다 [원문]. 남은 것이 모두 깨끗한지는 확인하지 못했습니다.
8. **AI 관련 금지.** itch.io 에는 AI 학습이나 AI 로 새 그림 만들기를 금지하는 묶음이 있습니다 [검색]. 그런 그림은 PixelLab 이나 codex 의 참고 그림으로 넣지 않습니다. 참고 그림은 CC0 나 우리 그림만 쓰기를 추천합니다.
9. **받는 그림도 AI 로 만든 것일 수 있습니다.** 예: Ember Flipbooks Lite 는 제작자가 생성형 AI 사용을 밝혔습니다([글](https://forum.godotengine.org/t/free-6-fire-magic-and-explosion-sprite-sheets-for-godot-4-animatedsprite2d-ember-flipbooks-lite/147617)) [원문]. itch.io 의 AI 표시 칸을 봅니다.
10. **라이선스가 없는 그림은 "무료"라도 쓰지 않습니다.** NC(비상업) 표시도 모두 뺍니다.

받을 때마다 남길 것: 주소, 만든 이, 라이선스, 받은 날, 페이지 사진, 파일 안의 라이선스 문서. 이미 있는 `game/assets/sfx/SOURCES.md` 와 같은 방식이면 됩니다.

## 6. 한글 글꼴

### 6.1 OFL 글꼴: 파는 게임에 넣을 수 있습니다

아래는 모두 저장소의 라이선스 파일을 열어 SIL OFL 1.1 임을 확인했습니다 [원문]. 어울림은 [추측]입니다.

| 글꼴 | 쓸 자리 | 만든 이(저작권 줄) | 라이선스 파일 |
| --- | --- | --- | --- |
| **Hahmlet** (이미 있음) | 제목, 이야기 글 | The Hahmlet Project Authors | [OFL](https://raw.githubusercontent.com/google/fonts/main/ofl/hahmlet/OFL.txt) |
| **Galmuri11** (이미 있음) | 도트 글자, 숫자, 짧은 UI | Lee Minseo (quiple) | [OFL](https://raw.githubusercontent.com/quiple/galmuri/main/ofl.md) |
| **Pretendard** | 본문, 설정 화면 | Kil Hyung-jin, Adobe, Inter, M+ | [OFL](https://raw.githubusercontent.com/orioncactus/pretendard/main/LICENSE) |
| **Noto Sans KR** | 본문, 빠진 글자 대비 | Adobe | [OFL](https://raw.githubusercontent.com/google/fonts/main/ofl/notosanskr/OFL.txt) |
| Noto Serif KR | 긴 이야기 글 | Google | [OFL](https://raw.githubusercontent.com/google/fonts/main/ofl/notoserifkr/OFL.txt) |
| Gowun Batang | 부드러운 이야기 글 | Gowun Batang Project Authors | [OFL](https://raw.githubusercontent.com/google/fonts/main/ofl/gowunbatang/OFL.txt) |
| Nanum Myeongjo | 이야기 글 | NHN | [OFL](https://raw.githubusercontent.com/google/fonts/main/ofl/nanummyeongjo/OFL.txt) |
| Song Myung | 옛 느낌의 제목 | SongMyung Project Authors | [OFL](https://raw.githubusercontent.com/google/fonts/main/ofl/songmyung/OFL.txt) |
| East Sea Dokdo | 붓글씨 제목 | YoonDesign | [OFL](https://raw.githubusercontent.com/google/fonts/main/ofl/eastseadokdo/OFL.txt) |
| Black Han Sans | 굵은 강조 | Black Han Sans Project Authors | [OFL](https://raw.githubusercontent.com/google/fonts/main/ofl/blackhansans/OFL.txt) |
| Neo둥근모 | 옛 컴퓨터풍 도트 | Eunbin Jeong (Dalgona) | [OFL](https://raw.githubusercontent.com/neodgm/neodgm/main/LICENSE.txt) |

지킬 것(OFL 본문은 저장소의 `game/assets/fonts/OFL-Hahmlet.txt` 로 읽음) [원문]:

- 소프트웨어에 묶어 팔 수 있습니다. 글꼴만 따로 팔 수는 없습니다.
- **배포하는 사본마다 저작권 줄과 OFL 전문을 넣습니다.** 이용자가 쉽게 볼 수 있어야 합니다. 별도 글 파일도 됩니다.
- 글꼴을 고치면 OFL 로 풀어야 합니다. 예약된 이름(Pretendard, Neo둥근모, Nanum 등)은 고친 글꼴에 쓸 수 없습니다. 글자를 덜어 낸 파일이 여기에 걸리는지는 따로 확인하지 않았으니, 원본 그대로 넣는 것이 안전합니다.
- 게임 자체는 공개하지 않아도 됩니다. [OFL FAQ](https://openfontlicense.org/ofl-faq/) 1.3, 1.4 가 게임을 예로 들며 판매를 허용합니다.

할 일: Godot 으로 내보낼 때 글 파일(`.txt`, `.md`)이 빠질 수 있습니다 [추측]. 게임 폴더에 `LICENSES` 를 함께 넣고, 만든 사람들 화면에서도 볼 수 있게 하기를 추천합니다.

### 6.2 회사 글꼴과 공공누리

| 글꼴 | 확인한 것 | 판단 |
| --- | --- | --- |
| 메이플스토리체 등 넥슨 글꼴 | 산돌구름이 옮긴 문구로는 상업적 사용과 묶음 배포가 되고, 수정 재배포와 유료 판매는 안 됩니다. 저작권 안내를 넣어야 합니다 [[검색](https://www.sandollcloud.com/free-font/16195/Maplestory-OTF)]. [공식 페이지](https://brand.nexon.com/ci-brand-guidelines/typeface)에서는 이 조건을 찾지 못했습니다 | **미확인.** 다른 게임의 얼굴이기도 하므로 추천하지 않음 [추측] |
| 넥슨 KlavikaNX | 공식 사이트 문구에 게임 탑재 불가, 넥슨 저작물 전용이라고 적혀 있습니다 [원문] | **쓰지 않음** |
| 공공누리 제1유형 글꼴 | 출처를 적으면 상업적 이용과 변형이 됩니다. 글꼴마다 탑재 금지 조건이 따로 있을 수 있습니다 [[검색](https://gongu.copyright.or.kr/gongu/bbs/B0000018/list.do?menuNo=200001)]. 페이지가 자동 접속을 거부했습니다 | **미확인.** 꼭 쓰고 싶은 글꼴이 있을 때만 하나씩 확인 |

글꼴 추천 조합: 제목 Hahmlet, 도트 숫자와 짧은 UI Galmuri11, 작은 본문만 읽기 어려우면 Pretendard 를 더합니다. 화면에 나란히 놓고 기획자가 고릅니다.

## 7. 생성 AI 약관

### 7.1 PixelLab ([약관](https://www.pixellab.ai/termsofservice), 2026-10-30 갱신) [원문]

- 1.3: "You own the copyrights to your creations". 상업적 사용에 허락이 필요 없습니다.
- 3.3: 결과물을 어떤 목적으로든 쓰고 고치고 배포할 수 있습니다. **다른 모델을 학습시키는 데는 쓸 수 없습니다.** 남의 권리를 침해하지 않을 책임은 모두 사용자에게 있습니다.
- 3.4: 사용자에게 화면에서 알리지 않고 입력과 결과물을 학습에 쓰지 않는다고 합니다. 그림을 저장할 수는 있습니다.
- 2.2: 프로그램으로 쓰는 것은 공식 API 로만 됩니다. 지금 쓰는 공식 MCP 는 이 범위로 보입니다 [추측].
- 4.1: [RAIL-M 라이선스](https://github.com/CompVis/stable-diffusion/blob/main/LICENSE)도 지켜야 합니다. 결과물의 권리를 주장하지 않지만, 불법·비방·차별 등의 용도를 금지합니다.
- 요금제에 따라 소유권이 다르다는 조항은 약관에 없습니다. 요금 안내 페이지는 열지 못했습니다(주소가 404).

### 7.2 OpenAI (codex 로 만든 그림) [원문]

- 어느 약관이 적용되는지는 계정에 따라 다릅니다. 개인 ChatGPT 계정은 [이용 약관](https://openai.com/policies/row-terms-of-use/), API 와 Business·Enterprise 는 [서비스 계약](https://openai.com/policies/services-agreement/)입니다. 둘 다 2026-01-01 시행입니다. 이 프로젝트의 계정 종류는 확인하지 않았습니다.
- 두 약관 모두 결과물이 고객의 것이라고 적습니다. 개인 약관은 OpenAI 의 권리를 "if any"(있다면) 넘긴다고 적습니다.
- **결과물이 유일하지 않을 수 있고, 다른 사람이 비슷한 것을 받을 수 있습니다.**
- 개인 약관은 AI 결과물을 사람이 만들었다고 말하는 것을 금지합니다. 경쟁 모델을 만드는 데 쓰는 것도 금지합니다.
- 개인 약관은 학습 사용을 끄지 않으면 내용을 서비스 개선에 쓸 수 있습니다. 공개 전 그림이 걱정되면 설정에서 끕니다.

### 7.3 약관 밖의 일

- **"내 것"과 "저작권으로 보호됨"은 다릅니다.** 한국은 사람의 창작적 기여가 있어야 저작권을 등록할 수 있다고 안내합니다([법률신문](https://www.lawtimes.co.kr/news/articleView.html?idxno=209882)) [검색]. 한국저작권위원회 원문은 열지 못했습니다. 남이 그림을 베껴도 막기 어려울 수 있습니다 [추측].
- 고른 이유, 손으로 고친 기록, 시안을 지금처럼 라운드 폴더에 남기기를 추천합니다.
- **Steam 은 AI 사용을 밝히게 합니다.** 게임에 실리는 그림, 소리, 이야기, 번역을 AI 로 만들었다면 설문에 자세히 적습니다. 개발 효율을 위한 사용은 이 항목의 초점이 아니라고 합니다([Steamworks](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)) [원문]. 이 게임은 인물과 배경이 해당합니다.

## 8. 고를 것 (기획자의 몫)

1. 소품 만드는 법: (가) 지금처럼 바로 그리기 — **추천**. (나) Poly Haven 모형을 같은 각도로 찍은 밑그림으로 그리기. (가)에서 각도나 빛이 어긋날 때 소품 하나로 시험할 만합니다.
2. 이펙트 재료: Kenney Particle Pack 을 먼저 써 보고, 큰 연기가 부족하면 Unity Labs 를 더하기 — **추천**.
3. 키 그림: 부드러운 Input Prompts — **추천**. 도트 느낌을 원하면 16× 판.
4. 창 테두리: Fantasy UI Borders 로 임시로 두고 나중에 직접 그리기 — **추천**.
5. 본문 글꼴: 지금 두 글꼴로 버티기 — **추천**. 읽기 어려우면 Pretendard.

## 9. 확인하지 못한 것

- 메이플스토리체의 공식 라이선스 원문, 공공누리 글꼴의 탑재 조건.
- kenney.nl 의 원래 페이지(접속 거부). 제작자의 다른 공식 게시 자리로 대신했습니다.
- PixelLab 의 요금제별 차이, codex 계정에 적용되는 OpenAI 약관.
- 한국저작권위원회의 AI 등록 안내서 원문.
- "미확인"으로 적은 칸 크기, 그리고 모든 소재를 실제 게임 화면에 넣었을 때의 어울림.
- 유료 묶음은 TheWardino 하나만 보았습니다. 유료까지 넓히면 맞는 것이 있을 수 있습니다.
