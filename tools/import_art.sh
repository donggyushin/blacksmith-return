#!/bin/bash
# 그림 폴더(저장소 밖)의 시트를 게임에 넣습니다. 여러 번 돌려도 됩니다.  ./tools/import_art.sh
set -eu
cd "$(dirname "$0")/.."
art="$HOME/Documents/blacksmith-return-art"
bandits="$art/round-2026-12-22-bandits/codex"
to=game/assets
uv run -q --no-project --with pillow --with numpy --with scipy python tools/art/hero_sheets.py
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/hero_bare_sheets.py
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/hero_great_sheets.py
for who in sword bow; do
  for motion in walk idle atk hurt down; do
    [ -f "$bandits/${who}_$motion.png" ] && cp "$bandits/${who}_$motion.png" "$to/characters/$who/$motion.png"
  done
done
# 칼 든 졸개의 숨쉬기(8장)와 둘러보기(16장). PixelLab 으로 뽑은 것이 위의 한 장짜리 idle 을 대신합니다
cp "$art/round-2026-12-22-guard-idle/out/"{idle,look}.png "$to/characters/sword/"
# 손목을 맞아 휘청이고, 무기를 놓치고 두 손을 들고 물러나 앉는 졸개와, 튕겨 나간 무기
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/bandit_yield_sheets.py
# 숯가마의 졸개가 두목 노릇을 하느라 뒤집어쓴 냄비. 머리의 자리를 위의 시트에서 찾으므로 그 뒤에 만듭니다
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/pot_sheets.py "$art/round-2026-12-29-village/bandits" "$to/characters"
[ -f "$bandits/arrow.png" ] && cp "$bandits/arrow.png" "$to/characters/bow/arrow.png"
[ -f "$bandits/map.png" ] && cp "$bandits/map.png" "$bandits/gate.png" "$to/map/"
cp "$art/round-2026-12-22-bandit-chief/codex/A3.png" "$to/characters/chief/stand.png"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python -I tools/art/terrain.py "$art/round-2026-12-22-mountain-trail" "$to/map"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python -I tools/art/cave.py "$art/round-2026-12-23-cave/codex" "$to/map"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python -I tools/art/den.py "$art/round-2026-12-23-cave/codex" "$to/map"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python -I tools/art/jail.py "$art/round-2026-12-23-cave/codex" "$to/map"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python -I tools/art/burrow.py "$art/round-2026-12-23-cave/codex" "$to/map"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python -I tools/art/fork.py "$art/round-2026-12-23-cave/codex" "$to/map"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python -I tools/art/lair.py "$art/round-2026-12-23-cave/codex" "$to/map"
# 나루터까지 가는 길과, 절벽 아래로 멀리 보이는 계곡. 소품은 아래쪽의 journey_props.py 가 props.json 에 더합니다(props.json 을 새로 복사한 뒤여야 합니다)
journey="$art/round-2026-12-28-journey"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/frontier.py "$journey/kit" "$to/map"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/valley.py "$journey/ferry/valley_paint.png" "$to/map"
# 마을 뒷산의 숯가마. 소품은 아래쪽의 kiln_props.py 가 더합니다. 굴에서 쓰던 물건(모닥불, 깃발)도 놓이므로 재료 폴더의 끝에 게임의 폴더를 적습니다
village="$art/round-2026-12-29-village"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/kiln.py "$village/kit:$journey/kit:$to/props" "$to/map"
# 동행 리드는 아직 서 있는 그림 한 장입니다(기획자가 고른 시안 R4 의 칼집을 곧게 고친 것. 그 폴더의 straighten.py)
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/reed_sheets.py
# 불가에 앉은 주인공·리드·성직자와, 두 팔을 벌려 막아선 리드
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/camp_sheets.py
# 첫 마을의 사람들과, 은빗을 꽂은 방앗간 할머니
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/village_sheets.py
uv run -q --no-project --with pillow --with numpy python -I tools/art/granny_comb.py "$to/characters"
# 게임의 칸을 그대로 잘라 뽑은 동작들: 모루를 치는 대장장이, 그네에 앉은 엘프, 숯 자루를 멘 졸개, 기지개 켜는 주인공(냄비 그림을 넣은 뒤여야 합니다)
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/loose_sheets.py
# 떠나는 오크들에게 등을 보이고 손을 흔드는 성직자
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/wave_sheet.py
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/sit_sheets.py "$art/round-2026-12-23-den" "$to/characters"
cp "$art/round-2026-12-22-brazier/codex/brazier.png" "$to/map/brazier.png"
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/hud_art.py "$art/round-2026-12-22-hud-frames" "$to/ui"
# 가방에 들어갈 물건과 무기의 아이콘, 우두머리의 체력 막대(두 안 가운데 왼쪽 위의 체력 칸과 한 벌인 B1)
after="$art/round-2026-12-27-after-boss"
cp "$after/codex4/"icon_{gold,order,ledger,sword,great}.png "$to/ui/"
# 세계의 지도. 양피지에 잉크로 그리고 옅게 색을 입힌 것입니다(기획자가 고름, 2026-12-28). 색을 입히지 않은 A_ink.png 도 같은 폴더에 있고, 둘은 그 위의 mapmix.py 로 만들었습니다
# 오른쪽의 성은 본디 무너진 옛 수도였습니다. 기획자가 지금의 수도로 정해, 그 자리만 사람 사는 도성으로 다시 그렸습니다(2026-12-28). 그림 폴더의 round-2026-12-28-camp/codex/ 의 두 안 가운데 map_a 이고, 옛 그림은 maps/styles/B_tint.png 입니다
world="$art/round-2026-12-27-world-map/codex"
cp "$world/icon_map.png" "$to/ui/"
# 동행을 부르는 칸(E)의 아이콘과, 첫 마을에서 사고 받는 물건들
uv run -q --no-project --with pillow --with numpy python -I tools/art/kit_icons.py "$village/kit" "$to/ui" icon_reed icon_bread icon_blanket icon_shoes icon_spoon icon_horse icon_horse_ear
# 숯가마에서 되찾은 칼을 세는 작은 칼
uv run -q --no-project --with pillow --with numpy python -I tools/art/kit_icons.py "$village/kit" "$to/ui" sword_mark:38
# 마을의 창에 쓰는 것: 장부, 가게의 나무판과 동전, 좌판에 내놓은 물건의 큰 그림, 망치 표시를 찾았다는 알림
cp "$village/kit/"{ledger_open,shop_board,coin}.png "$to/ui/"
for id in bread blanket shoes; do cp "$village/kit/icon_$id.png" "$to/ui/goods_$id.png"; done
cp "$village/kit/hammer_small.png" "$to/ui/icon_hammer.png"
# 리드가 장부에 그려 둔 펜 그림
uv run -q --no-project --with pillow --with numpy python -I tools/art/ledger_sketches.py "$village/kit" "$to/ui"
# 마을의 쇠붙이에 찍힌 망치 표시를 들여다보는 둥근 그림 넷
uv run -q --no-project --with pillow --with numpy python -I tools/art/metal_marks.py "$village/kit" "$to/ui"
uv run -q --no-project --with pillow --with numpy python -I tools/art/world_map.py "$art/round-2026-12-28-camp/codex/map_a.png" "$to/ui/world_map.png" "$to/ui/map_smoke.png"
for part in frame fill mark; do cp "$after/codex4/B1_$part.png" "$to/ui/boss_$part.png"; done
mkdir -p "$to/props" && cp "$art/round-2026-12-22-forest-props/out/"{pine,spruce,stump,rock,bush}[1-5].png "$to/props/"
cp "$art/round-2026-12-22-forest-props/out/props.json" "$to/props/props.json"
uv run -q --no-project --with pillow --with numpy python -I tools/art/cave_props.py "$art/round-2026-12-23-cave/codex" "$to/props"
uv run -q --no-project --with pillow --with numpy python -I tools/art/cave_props.py "$art/round-2026-12-23-den/codex" "$to/props" den
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/den_back_props.py "$art/round-2026-12-26-den-back" "$to"
uv run -q --no-project --with pillow --with numpy python -I tools/art/jail_props.py "$art/round-2026-12-24-jail/codex" "$to/props" "$art/round-2026-12-24-pack/codex"
uv run -q --no-project --with pillow --with numpy python -I tools/art/lair_props.py "$after/codex3" "$to/props" "$world"
uv run -q --no-project --with pillow --with numpy python -I tools/art/cave_props.py "$after/codex1" "$to/props" exit
uv run -q --no-project --with pillow --with numpy python -I tools/art/journey_props.py "$journey/kit" "$to/props"
# 야영지, 마을, 여관, 나루터의 물건. 숯가마가 야영지의 장작을 함께 쓰므로 kiln_props.py 보다 앞입니다
uv run -q --no-project --with pillow --with numpy python -I tools/art/camp_props.py "$art/round-2026-12-28-camp/kit" "$to/props"
uv run -q --no-project --with pillow --with numpy --with scipy python tools/art/village_props.py "$village/kit" "$to/props"
uv run -q --no-project --with pillow --with numpy --with scipy python tools/art/inn.py "$village/kit" "$to"
uv run -q --no-project --with pillow --with numpy python -I tools/art/ferry_props.py "$journey/ferry" "$to/ferry"
uv run -q --no-project --with pillow --with numpy python tools/art/kiln_props.py "$village/kit" "$to/props"
# 그날 밤의 대장간: 벽에 걸리는 리드의 칼, 밟힌 풀무, 박자를 짚는 망치 표시
uv run -q --no-project --with pillow --with numpy python -I tools/art/night_props.py "$village/kit" "$to"
# 들꽃 고개의 물건과 멀리 보이는 풍경. 야영지의 통나무 자리를 함께 쓰므로 camp_props.py 보다 뒤입니다. 땅은 마을처럼 따로 그립니다(flower_pass.py)
north="$art/round-2026-12-29-north"
uv run -q --no-project --with pillow --with numpy --with scipy python tools/art/pass_props.py "$north/land/kit" "$to/props"
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/pass_views.py "$north/land/kit" "$to"
# 고개의 첫 저녁: 냄비를 젓고 꿀단지를 안는 토비, 그릇을 들고 먹는 세 사람, 칼을 갈다 말고 고개를 드는 주인공
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/supper_sheets.py
# 붉은 안개 숲의 늑대와 거미, 둘째 저녁의 몸짓과 물건(꽂힌 대검, 걸린 냄비, 그릇)과 안개에 비치는 그림자. 에일라의 먹는 시트에 한 줄을 더하므로 supper_sheets.py 보다 뒤입니다
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/forest_sheets.py
# 그 숲에서 늑대에게 끌려가는 두 사람과 거미줄에 감긴 네 사람. 늑대의 입이 있는 자리(wolf/jaws.json)도 함께 적습니다
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/caught_sheets.py
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/tale_sheets.py
# 붉은 안개 숲의 물건, 떨어지는 잎, 물에 뜬 낙엽과 벼랑 너머의 안개 바다. 땅은 따로 그립니다(red_forest.py)
uv run -q --no-project --with pillow --with numpy --with scipy python tools/art/forest_props.py "$north/forest/kit" "$to/props"
uv run -q --no-project --with pillow --with numpy --with opencv-python-headless python tools/art/forest_views.py "$to"
# 셋째 날의 몸짓(엎드리기, 활, 기도, 편지)과 불을 붙이고 만세하는 토비, 걸어 다니는 빈 갑옷과 얼음 대장
uv run -q --no-project --with pillow --with numpy python -I tools/art/frost_sheets.py
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/cheer_sheet.py
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python -I tools/art/armour_sheets.py
# 서리 싸움터의 물건, 들판에 줄지어 선 갑옷, 벼랑 너머의 지평선. 땅은 따로 그립니다(frost_field.py)
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/frost_props.py "$north/frost/kit:$north/forest/kit:$north/frost/captain" "$to/props"
uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/frost_glass.py "$north/frost/kit" "$to/map"
mkdir -p "$to/host"
uv run -q --no-project --with pillow --with numpy python tools/art/host_sheet.py "$north/frost/still" "$to/host"
uv run -q --no-project --with pillow --with numpy --with scipy python tools/art/frost_views.py "$north/frost" "$to"
uv run -q --no-project --with pillow --with numpy --with scipy python -I tools/art/tale_props.py
# 거미줄에 감겨 매달린 고블린과 감자 자루. 고치와 새총 고블린과 자루의 그림을 엮으므로 셋보다 뒤입니다
uv run -q --no-project --with pillow --with numpy python tools/art/goblin_pods.py "$to"
cp "$north/evening/codex/table.png" "$to/ending/cut_table.png"
cuts="$art/round-2026-12-22-memory-cuts"
cp "$cuts/fix/5_smile.png" "$to/ending/cut_smile.png"
# 우두머리의 컷은 새 생김새(C1)로 다시 그린 것입니다. 대검에 아직 불이 붙지 않은 쪽(A)을 씁니다.
cp "$art/round-2026-12-23-chief-cut/codex/A_embers.png" "$to/ending/cut_chief.png"
cp "$cuts/codex/2_that_night.png" "$to/ending/cut_that_night.png"
cp "$cuts/codex/3_child.png" "$to/ending/cut_child.png"
cp "$cuts/fix/4_now.png" "$to/ending/cut_now.png"
# 우두머리가 대검을 놓친 뒤에 나오는 덴 손의 컷
cp "$art/round-2026-12-23-chief-overpower/codex2/B_front.png" "$to/ending/cut_hand.png"
cp "$art/round-2026-12-26-grasp/codex/A_grip.png" "$to/ending/cut_grip.png"
# 대화 창에서 말하는 사람의 초상화(기획자가 고른 일러스트. 표정을 다듬는 것은 그 라운드의 finish.py)
uv run -q --no-project --with pillow --with numpy python tools/art/faces.py "$art"
# 우두머리를 가두는 장면의 컷과, 감방에 앉은 우두머리
cp "$after/codex2/A_lock.png" "$to/ending/cut_lock.png"
uv run -q --no-project --with pillow python -I tools/art/chief_sit_sheets.py
ls "$to"/characters/*/*.png | wc -l
