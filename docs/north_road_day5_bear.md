# 북쪽 길의 다섯째 날: 곰의 그림과, 곰이 나오는 장면 다섯

맵 `blizzard_pass` 의 곰을 고칠 때만 읽는 문서입니다. 땅과 눈보라와 나머지 이야기는 `docs/north_road_day5.md`, 곰과의 싸움은 `docs/north_road_day5_fight.md` 에 있습니다. 무엇을 만드는지와 정한 것은 `GAME_DESIGN.md` 4.7.5 와 14장 102~105번입니다.

그림 폴더의 `round-2026-12-29-north/` 에 대본 `SCRIPT_day5.md`(말은 글자를 바꾸지 않음), 계획 `PLAN_day5.md`, 곰의 그림 `bear/`, 사람들의 몸짓 `people/` 이 있습니다.

## 1. 곰은 둘입니다

- **싸우는 곰**은 `scripts/actors/bear.gd`(`Bear`)이고 적입니다.
- **이야기의 곰**은 `scripts/world/bear_scene.gd`(`BearScene`)이고 장면에서만 나옵니다. 그림은 둘이 함께 씁니다.
- 둘은 두 번 자리를 바꿉니다.
  1. `spring` 이 끝나는 순간: 이야기의 곰이 `world.foes` 에서 `kind == "bear"` 를 찾아 제 자리와 보는 쪽으로 옮겨 놓고 저는 숨습니다. 싸움의 줄에는 `"after": "spring"` 이 있어, 그때까지 싸우는 곰은 보이지도 막지도 않습니다.
  2. 졸음이 다 찬 순간: 싸우는 곰은 쓰러지지 않고 선 채로 꾸벅입니다. `sermon` 이 그 자리를 읽어 싸우는 곰을 감추고 이야기의 곰으로 이어 갑니다.
- 언덕은 맵에 놓인 물건(`hill`)입니다. `whale` 이 시작될 때 같은 그림의 이야기의 곰으로 바뀝니다. **곰이 눈을 뜨기 전에는 어디에도 곰이라는 말이나 그림이 나오지 않습니다**(맵의 이름, 로딩 그림, 지도, 저장 칸, 안내).

## 2. 장면 다섯

`whale`(섬인 줄 알았더니) → `spring`(봄인 줄 알았나 봐) → 싸움 → `sermon`(제일 장, 인내에 관하여) → `promise`(깨우러 올게) → `turn`(돌아누우면)입니다. 그 뒤로 `supper` 가 이어집니다.

- 대사, 차례, 카메라, 곡은 `tools/art/blizzard_pass_bear.py` 에만 적습니다. 자리는 모두 언덕이 땅에 닿는 한가운데(`HOME`)에서 잰 것이라, 언덕을 옮기면 함께 옮겨집니다.
- 표로 적을 수 없는 일은 표의 `"do": "bear <이름>"` 이고, `bear_scene.gd` 의 머리말에 이름의 목록이 있습니다.
- 장면은 검은 띠를 걷지 않고 이어집니다. 도중에 끄면 그 장면의 처음부터 다시 나옵니다. 그때 셋이 설 자리는 `PLACES` 의 `stand` 이고, 하늘빛과 곡은 `STATES` 입니다. 곡이나 하늘빛을 바꾸면 둘 다 고칩니다.
- 모루는 `whale` 부터 `spring` 까지 맨손입니다(대검은 돌 틈에 꽂아 불을 피워 둠). 장면마다 첫 일이 `{"bare": True}` 이고, `turn` 의 끝에서 `{"bare": False}` 로 다시 듭니다.
- 콧등을 쓸어 주는 대목(`promise`)에서는 안내 창 `soothe` 가 뜨고 플레이어가 Q 를 세 번 누릅니다. 누를 때마다 둥근 확대 그림(`mark_eye_0`~`3`)의 눈이 조금씩 감깁니다.
- 길을 막은 눈 둔덕 둘(`pass_drift`)은 `turn` 에서 꼭대기부터 부스러져 내립니다. 이어 할 때도 여기서 맞추므로 표에 적을 것이 없습니다.

카메라를 고칠 때 셈하는 법입니다. 표에 적은 크기를 z 라고 하면:

- 보이는 너비는 1440/z 입니다. 위의 검은 띠 바로 아래는 카메라의 한가운데에서 316/z 위이고, 대화 창의 위쪽은 154/z 아래입니다.
- 왼쪽 초상화는 화면 너비의 0.02~0.30, 오른쪽은 0.67~0.98 을 가립니다. 이야기하는 사람이 그 안에 서면 가려집니다(`--covers` 가 알려 줌).
- 곰의 머리끝은 발에서 선 모습이 308px, 기지개가 306px, 앞발을 치켜든 모습이 404px 위입니다. 사람은 157px 입니다. 선 곰과 셋의 발을 한 화면에 담으려면 z 가 0.83 이하여야 합니다.

놀자고 할 때와 싸움의 곡은 `wacky_witnes` 입니다(기획자가 넣자고 함, 2027-01-02. 곡과 크기는 `tools/art/blizzard_pass_fight.py` 의 `PLAY` 한 줄에만 적음). 나머지 곡의 자리는 제안입니다: 꿀물을 마실 때와 설교는 `gentle_brew`, 쓸어 재울 때는 `night_lullaby`, 길이 열릴 때는 `echoes_of_home` 입니다. 꿀물의 곡은 컵이 기우는 순간에 뚝 끊깁니다.

## 3. 곰의 그림

- 원본은 `bear/pose/` 에 codex 가 그린 것이고 주문서는 `bear/BRIEF_BEAR3.md` 입니다. 생김새의 기준은 기획자가 고른 1번(마른 풀빛) `bear/codex/bear1_up_b.png` 입니다. 등에는 나무가 없습니다.
- 절반 크기로 그려 게임이 두 배로 키웁니다. `tools/art/bear_sheets.py` 가 묶고(5초), 동작마다 쓰는 장은 그 파일의 `MOVES`, `ACTS`, `ROUND`, `SCENES`, `LAID` 에 적습니다. 왼쪽을 보는 줄은 오른쪽을 뒤집은 것입니다. 묶은 뒤에는 `--import`, `python3 tools/art/pack_sheets.py`, `--import` 를 차례로 돌립니다.
- 싸우는 동작은 칸이 256 이고 발은 (128, 214) 입니다. 누운 모습은 커서 칸이 320 입니다(`figure.gd` 의 `CELLS`).
- 싸움과 함께 쓰는 동작은 PixelLab 으로 이 자세들의 사이를 채운 것입니다(2027-01-02. 58회). 달리기, 걷기, 어지러워 머리 흔들기, 졸기, 불 쬐기가 여덟 장, 하품이 여덟 장, 헛젓기가 일곱 장, 땅 치기와 버둥거리기가 다섯 장입니다. 뽑은 장과 도구와 요령은 그림 폴더의 `pixellab/raw/bear/`, `pixellab/src10/`, `pixellab/NOTES.md` 에 있습니다.
- 숨쉬기(`stand` 세 장)와 엉덩이 씰룩(`crouch` 네 장)은 뽑지 않고 그림의 점을 옮겨 만듭니다.
- 어느 때에 어느 장을 보이는지는 `bear_sheets.py` 의 `BEATS` 에 적습니다. 시트와 함께 `beats.json` 으로 나가고 두 곰이 모두 읽습니다. 목록이 하나면 한 칸에 0.1초로 되풀이하고, 셋이면 벼르기, 치기, 친 뒤를 그 시간에 맞춰 나눕니다. `nod` 의 둘째 목록은 잠든 뒤의 모습입니다.
- 이야기에만 나오는 자세(`sit`, `lie`, `side`, `dig`, `sniff`, `found` 들)는 한두 장뿐입니다. 숨쉬기와 눌렸다가 퍼지는 것과 비틀거리는 것은 그림을 늘이고 옮겨서 냅니다.

등의 빨간 담요는 몸의 그림에 넣지 않고 게임이 얹습니다.

- 얹는 것은 `scripts/actors/bear_drape.gd`(`BearDrape`)이고 두 곰이 함께 씁니다. 그림은 선 곰의 여덟 방향에 맞춘 담요만의 그림(`drape`)과, 언덕과 엎드린 곰에 맞춘 것(`drape_low`)입니다.
- 다른 자세에서는 등의 한 점이 선 모습에서 옮겨 간 만큼 담요도 옮깁니다. 그 점은 `back.json` 에 적힙니다. 이야기의 자세는 `bear_sheets.py` 가 그림에서 가장 높은 털을 찾고, 움직이는 동작은 `pixellab/src10/track.py` 가 장에서 장으로 따라간 점(`drape.json`)을 씁니다. 팔이나 머리가 어깨를 가려 어긋난 줄은 `track.py` 의 `HAND` 에 손으로 적습니다.
- `roll`(공처럼 구르기)과 `flail`(누워 버둥거리기)에는 자리를 맞추지 않았습니다. 그동안은 감춥니다.
- 바람에 날리는 담요(`blanket_hung`, `blanket_fly`)는 이야기의 곰이 따로 그립니다.

## 4. 사람들의 몸짓과 작은 물건

`tools/art/pass_people.py` 가 그림 폴더의 `people/pose/` 에서 묶습니다(주문서 `people/BRIEF_PEOPLE.md`). 한 장이 게임의 한 칸이라 옮겨 담기만 합니다. 앞모습 한 줄뿐인 몸짓이 많으므로, 표에서 그 사람이 아래를 보게 한 뒤에 씁니다(없는 줄을 보고 있으면 모습이 사라짐).

- 밤에 셋이 곰의 등에 기댈 때는 `lean` 시트를 105px 씩 띄워 앉히고, 물건 `lean_blanket`(그림 폴더의 `people/quilt/` 의 둘째 안)을 가운데 사람의 발보다 2px 앞에 놓습니다. 윗단이 셋의 무릎 모양대로 오르내리므로, 셋의 자리나 몸짓을 바꾸면 담요도 다시 그려야 합니다.

## 5. 소리

장면에 쓰는 소리 여덟(`bear_groan`, `bear_yawn`, `bear_huff`, `bear_sniff`, `bear_belly`, `bear_whine`, `bear_lick`, `honey_pour`)은 가지고 있던 녹음을 느리게 하고 겹친 것입니다. 그림 폴더의 `bear/sound/pick.py` 로 다시 만듭니다(이어 듣기는 그 폴더의 `all.wav`. 사람이 아직 듣지 않음). 싸움의 소리는 `docs/north_road_day5_fight.md` 에 있고 같은 도구가 만듭니다. 코골이는 넷째 날 밤의 `mountain_snore` 그대로입니다. 그 산이 이 곰입니다.

## 6. 보는 시험

장면 하나를 처음부터 끝까지: `./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=blizzard_pass --both --town --from=whale --until=whale --stop --read=0.3 --every=0.45 --beat=whale --covers --shots=<폴더>`(`whale` 자리에 `spring`, `sermon`, `promise`, `turn`). 대사를 고쳤으면 `moods.gd` 의 표정도 함께 고치고 `-- --map=den --moods` 로 봅니다.
