#!/bin/bash
# 개발일지 쇼츠(세로 영상)를 처음부터 만듭니다(약 1분).  ./tools/promo/make.sh <일차> <출력.mp4>
# 게임을 세로 화면으로 열어 장면을 찍고(game/tests/promo.gd), 음악에 맞춰 묶습니다(short.py).
# 게임 설정은 바꾸지 않습니다. 임시 폴더에 게임 폴더를 비추고, 그 폴더에서만 화면 크기를 덮어씁니다.
set -euo pipefail
cd "$(dirname "$0")/../.."
day="$1" out="$2" art="$HOME/Documents/blacksmith-return-art"
work="$(mktemp -d)"
trap '[ -n "${KEEP:-}" ] && echo "장면: $work/shots" || rm -rf "$work"' EXIT   # KEEP=1 이면 찍은 장면을 남깁니다

size() { printf '[display]\nwindow/size/viewport_width=%s\nwindow/size/viewport_height=%s\nwindow/stretch/mode="viewport"\n' "$2" "$3" > "$1/override.cfg"; }
view() { mkdir "$work/$1"; ln -s "$PWD"/game/* "$PWD/game/.godot" "$work/$1/"; size "$work/$1" "$2" "$3"; }
film() { # film <장면> <폴더> <godot 의 사용자 인자...>   긴 장면은 앞에 FRAMES=<장 수> 를 붙입니다
  local scene="$1" from="$2"; shift 2
  mkdir -p "$work/shots/$scene"
  ./game/tests/godot.sh --behind --path "$work/$from" --fixed-fps 60 --quit-after "${FRAMES:-310}" --write-movie "$work/shots/$scene/f.png" -- "$@" > "$work/$scene.log" 2>&1 || { cat "$work/$scene.log"; return 1; }
}

view tall 540 960
view big 1080 1920                                     # 가방 창은 세로 화면보다 넓어 크게 찍습니다
case "$day" in
  1) first=9d95025 ;;                                  # "맨 처음" 장면에 쓰는, 처음 만든 판의 커밋
  2) first=da27cff ;;                                  # 동굴에 새 그림을 넣기 바로 전의 커밋
  3) first=c41c78b ;;                                  # 우두머리와 임시 그림으로 처음 싸우던 판
  4)                                                   # 예전 판을 찍지 않습니다. 감옥의 한 장면을 길게 찍어 두 이름(wake 는 눈뜨는 연출)으로 씁니다
    FRAMES=2700 film jail tall --map=jail --promo --scene=jail
    ln -s jail "$work/shots/wake"
    uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
    exit ;;
  5) ;;                                                # 옛 판 셋을 아래에서 꺼냅니다
  6) ;;
  7) ;;
  8) ;;
  9) ;;
  10) ;;
  11) ;;
  12) ;;
  13) ;;
  14) ;;
  15) ;;
  *) echo "모르는 일차: $day"; exit 1 ;;
esac
if [ "$day" = 5 ]; then
  for old in narrow:887bd7a whirl:405ca88 small:4954c4d; do     # 팔만 돌던 첫 휘두르기, 몸까지 돌던 셋째, 구르면 작은 칼로 바뀌던 판
    { from="${old%:*}"
      mkdir "$work/$from"
      git archive -o "$work/$from.tar" "${old#*:}" game
      tar -xf "$work/$from.tar" --strip-components 1 -C "$work/$from"
      size "$work/$from" 540 960
      cp game/tests/promo.gd "$work/$from/tests/promo.gd"
      godot --headless --path "$work/$from" --import > /dev/null 2>&1 || true; } &
  done
  FRAMES=1100 film vouch tall --map=burrow --promo --scene=vouch &
  FRAMES=1400 film creep tall --map=burrow --promo --scene=creep &
  wait
  FRAMES=620 film narrow narrow --map=den --great --promo --scene=great &
  FRAMES=860 film whirl whirl --map=den --great --promo --scene=great &
  FRAMES=860 film great tall --map=den --great --promo --scene=great &
  FRAMES=620 film duel tall --map=den --fight=1 --great --promo --scene=duel &
  wait
  FRAMES=430 film small small --map=den --great --promo --scene=tumble &
  FRAMES=430 film tumble tall --map=den --great --promo --scene=tumble &
  wait
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
if [ "$day" = 6 ]; then
  view wide 720 1280                                   # 철퇴는 멀리 닿아서, 두 사람이 함께 보이게 조금 넓게 찍습니다
  for old in pose:39b7071 stuck:a6d2ba8; do            # 자세마다 그림이 한 장뿐이던 철퇴 싸움, 보초들이 싸움이 시작된 줄 모르던 판
    { from="${old%:*}"
      mkdir "$work/$from"
      git archive -o "$work/$from.tar" "${old#*:}" game
      tar -xf "$work/$from.tar" --strip-components 1 -C "$work/$from"
      size "$work/$from" 720 1280
      cp game/tests/promo.gd "$work/$from/tests/promo.gd"
      godot --headless --path "$work/$from" --import > /dev/null 2>&1 || true; } &
  done
  FRAMES=640 film lure wide --map=den_back --promo --scene=lure &
  FRAMES=1240 film grasp tall --map=den_back --promo --scene=grasp &
  wait
  FRAMES=960 film opening wide --map=den_back --fight=2 --promo --scene=opening &
  FRAMES=1100 film flail wide --map=den_back --fight=2 --promo --scene=flail &
  FRAMES=580 film guards4 stuck --map=den_back --fight=1 --promo --scene=guards4 &
  wait
  for one in throw whirl ride fend; do
    FRAMES=260 film "$one" pose --map=den_back --fight=2 --promo --scene="$one" &
  done
  wait
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
if [ "$day" = 7 ]; then
  view wide 720 1280                                   # 멀리 닿는 불길은 조금 넓게 찍습니다
  for old in cold:bc07ca9 rough:e87221f; do            # 대검에 불이 없던 판, 불을 넣은 판. rough 는 patch 로 불을 막 넣었을 때의 모습(얼룩진 칼자국, 예고를 덮는 불빛)으로 되돌립니다
    { from="${old%:*}"
      mkdir "$work/$from"
      git archive -o "$work/$from.tar" "${old#*:}" game
      tar -xf "$work/$from.tar" --strip-components 1 -C "$work/$from"
      [ "$from" != rough ] || patch -s -p1 -d "$work/$from" < tools/promo/day7_rough.patch
      size "$work/$from" 540 960
      cp game/tests/promo.gd "$work/$from/tests/promo.gd"
      godot --headless --path "$work/$from" --import > /dev/null 2>&1 || true; } &
  done
  wait
  mkdir "$work/rough_big"                              # 칼자국은 크게 찍습니다. 화면 크기만 다르고 나머지는 rough 그대로입니다
  ln -s "$work"/rough/* "$work/rough/.godot" "$work/rough_big/"
  rm "$work/rough_big/override.cfg"
  size "$work/rough_big" 1080 1920
  FRAMES=380 film paint big --map=den --great --promo --scene=paint &
  FRAMES=230 film trail big --map=den --great --promo --scene=trail &
  FRAMES=230 film trail_rough rough_big --map=den --great --promo --scene=trail &
  FRAMES=600 film cold cold --map=den_back --fight=2 --promo --scene=cold &
  wait
  FRAMES=740 film fire tall --map=den_back --fight=2 --promo --scene=fire &
  FRAMES=760 film cover tall --map=den_back --fight=2 --promo --scene=cover &
  FRAMES=340 film cover_rough rough --map=den_back --fight=2 --promo --scene=cover &
  FRAMES=370 film line wide --map=den_back --fight=2 --promo --scene=line &
  wait
  FRAMES=1240 film grasp_old cold --map=den_back --promo --scene=grasp &
  FRAMES=1240 film grasp tall --map=den_back --promo --scene=grasp &
  FRAMES=890 film bot1 tall --map=den_back --fight=2 --promo --scene=bots --seed=11 &
  FRAMES=890 film bot2 tall --map=den_back --fight=2 --promo --scene=bots --seed=12 &
  wait
  for k in 3 4; do FRAMES=890 film "bot$k" tall --map=den_back --fight=2 --promo --scene=bots --seed="1$k" & done
  wait
  ln -s cover "$work/shots/final"
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
if [ "$day" = 8 ]; then
  for old in empty:99d36a1 stuck:dfe2da8 loud:e479728; do   # 보스를 이겨도 아무 일이 없던 판, 함께 쓰러지면 빈 공터에 갇히던 판, 넘치는 소리를 누르지 않던 판
    { from="${old%:*}"
      mkdir "$work/$from"
      git archive -o "$work/$from.tar" "${old#*:}" game
      tar -xf "$work/$from.tar" --strip-components 1 -C "$work/$from"
      [ "$from" != loud ] || sed -i '' '/AudioEffectHardLimiter/d; /guard.ceiling_db/d; /add_bus_effect/d' "$work/$from/scripts/core/sound.gd"
      if [ "$from" = empty ]; then size "$work/$from" 720 1280; else size "$work/$from" 540 960; fi
      cp game/tests/promo.gd "$work/$from/tests/promo.gd"
      godot --headless --path "$work/$from" --import > /dev/null 2>&1 || true; } &
  done
  wait
  FRAMES=900 film won empty --map=den_back --fight=2 --promo --scene=won &
  FRAMES=560 film stuck stuck --map=den --fight=1 --promo --scene=both &
  FRAMES=560 film both tall --map=den --fight=1 --promo --scene=both &
  FRAMES=2420 film cell tall --map=jail_back --promo --scene=cell &
  wait
  FRAMES=1900 film lair tall --map=lair --promo --scene=lair &
  FRAMES=1500 film pile tall --map=cave_back --promo --scene=pile &
  FRAMES=560 film wave tall --map=cave_back --way_out --from=burst &      # 소리의 크기를 견줄 두 판(음악까지 함께)
  FRAMES=560 film wave_loud loud --map=cave_back --way_out --from=burst &
  wait
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
if [ "$day" = 9 ]; then
  mkdir "$work/gray"                                   # 로딩 화면이 없던 판
  git archive -o "$work/gray.tar" 7220e43 game
  tar -xf "$work/gray.tar" --strip-components 1 -C "$work/gray"
  size "$work/gray" 540 960
  cp game/tests/promo.gd "$work/gray/tests/promo.gd"
  godot --headless --path "$work/gray" --import > /dev/null 2>&1 || true
  FRAMES=420 film gate_old gray --map=mountain --promo --scene=gate &
  FRAMES=760 film gate tall --map=mountain --promo --scene=gate &
  wait
  for one in gate_old gate; do                         # 회색 장을 0.3초로 늘립니다
    uv run -q --no-project --with pillow python tools/promo/marks.py "$work/shots/$one" "$work/$one.log" 18
    mv "$work/shots/$one" "$work/$one.raw"
    ln -s "${one}_held" "$work/shots/$one"
  done
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
if [ "$day" = 10 ]; then
  view wide 720 1280
  FRAMES=420 film map_old tall --map=mountain --promo --scene=map_old --picture="$art/round-2026-12-27-world-map/codex/C_pixel.png" &
  FRAMES=660 film map tall --map=mountain --promo --scene=map &
  FRAMES=480 film woods wide --map=frontier --promo --scene=woods &
  wait
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
if [ "$day" = 11 ]; then
  view wide 720 1280
  mkdir "$work/small"                                  # 임시 그림으로 만든, 좁고 하늘섬 같던 첫 나루터
  git archive -o "$work/small.tar" e561b74 game
  tar -xf "$work/small.tar" --strip-components 1 -C "$work/small"
  size "$work/small" 480 854
  cp game/tests/promo.gd "$work/small/tests/promo.gd"
  { godot --headless --path "$work/small" --import > /dev/null 2>&1 || true; } &
  mkdir -p "$work/shots/plant"
  uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
    python tools/promo/plant.py "$art/round-2026-12-28-journey/kit" "$work/shots/plant" 692 &
  git show a4b83a0:game/assets/map/valley.webp > "$work/valley_code.webp"      # 코드로 만든 골짜기
  ffmpeg -v error -i "$art/round-2026-12-28-journey/kit/sky.png" -vf "scale=iw*2:ih*2:flags=neighbor,crop=3600:2100:120:30" "$work/sky.png"
  wait
  FRAMES=330 film small small --map=ferry --promo --scene=small &
  FRAMES=360 film bones wide --map=frontier --promo --scene=bones &
  FRAMES=300 film arrive wide --map=frontier --promo --scene=arrive &
  wait
  FRAMES=480 film brow_sky wide --map=frontier --promo --scene=brow --picture="$work/sky.png" &
  FRAMES=480 film brow_code wide --map=frontier --promo --scene=brow --picture="$work/valley_code.webp" &
  FRAMES=480 film brow wide --map=frontier --promo --scene=brow &
  wait
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
if [ "$day" = 12 ]; then
  view wide 720 1280
  two=(--foes=slime:green,slime:yellow --spot=2960,1790)
  FRAMES=360 film split wide --map=frontier --promo --scene=split --foes=slime:green,slime:pink --spot=2960,1790 &
  FRAMES=320 film burst wide --map=frontier --promo --scene=burst --foes=slime:yellow,slime:mint,slime:pink,slime:purple --arm=great --spot=2960,1790 &
  FRAMES=440 film thief wide --map=frontier --promo --scene=thief --foes=goblin_knife --spot=2960,1790 &
  wait
  FRAMES=480 film duel_sword wide --map=frontier --promo --scene=pack "${two[@]}" --arm=sword --seed=5 &      # 같은 자리의 같은 적을 두 무기로
  FRAMES=480 film duel_great wide --map=frontier --promo --scene=pack "${two[@]}" --arm=great --seed=5 &
  wait
  ln -s thief "$work/shots/trip"
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
if [ "$day" = 13 ]; then
  view wide 720 1280
  FRAMES=640 film aboard wide --map=ferry --promo --scene=aboard &
  FRAMES=640 film rush wide --map=ferry --promo --scene=rush &
  FRAMES=320 film dock wide --map=ferry --promo --scene=dock &
  wait
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
if [ "$day" = 14 ]; then
  view wide 720 1280
  mkdir "$work/old"                                    # 처음부터 여덟이 다 모여 있던 나루터
  git archive -o "$work/old.tar" 1dffa40 game
  tar -xf "$work/old.tar" --strip-components 1 -C "$work/old"
  cp -Rc game/.godot "$work/old/"                      # 바뀌지 않은 그림은 다시 읽어 들이지 않습니다
  size "$work/old" 720 1280
  cp game/tests/promo.gd "$work/old/tests/promo.gd"
  { godot --headless --path "$work/old" --import > /dev/null 2>&1 || true
    FRAMES=326 film eight old --map=ferry --promo --scene=eight; } &
  FRAMES=338 film face wide --map=ferry --orcs --promo --scene=face &
  { FRAMES=299 film two wide --map=ferry --promo --scene=two
    FRAMES=265 film halt wide --map=ferry --orcs --promo --scene=halt; } &
  { FRAMES=312 film pact wide --map=ferry --orcs --promo --scene=pact
    FRAMES=245 film clash wide --map=ferry --orcs --promo --scene=clash; } &
  wait
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
if [ "$day" = 15 ]; then
  view mid 810 1440                                    # 불가와 골짜기가 한 화면에 들게 조금 넓게 찍습니다
  quick() { # film 과 같지만 장은 게임이 여러 갈래로 나눠 저장하고(promo.gd 의 --frames), 엔진이 쓰는 영상에서는 소리만 꺼냅니다. 두 배쯤 빠릅니다
    local shots="$work/shots/$1" log="$work/$1.log" from="$2"; shift 2
    mkdir -p "$shots"
    ./game/tests/godot.sh --behind --path "$work/$from" --fixed-fps 60 --quit-after "$FRAMES" --write-movie "$shots/f.avi" -- "$@" --frames="$shots" > "$log" 2>&1 || { cat "$log"; return 1; }
    ffmpeg -v error -i "$shots/f.avi" -vn "$shots/f.wav"
  }
  mkdir "$work/old"                                    # 스튜를 먹고 바로 헤어지던 나루터
  git archive -o "$work/old.tar" 1dffa40 game
  tar -xf "$work/old.tar" --strip-components 1 -C "$work/old"
  cp -Rc game/.godot "$work/old/"                      # 바뀌지 않은 그림은 다시 읽어 들이지 않습니다
  size "$work/old" 810 1440
  cp game/tests/promo.gd "$work/old/tests/promo.gd"
  FRAMES=800 quick night mid --map=ferry --camp=talk --promo --scene=night --skip=268 &      # 해가 지는 데부터
  FRAMES=570 quick oath mid --map=ferry --camp=stew --promo --scene=oath --skip=330 &
  { godot --headless --path "$work/old" --import > /dev/null 2>&1 || true
    FRAMES=412 quick parted old --map=ferry --great --promo --scene=parted --skip=150; } &
  { FRAMES=364 quick ring mid --map=ferry --camp=talk --promo --scene=ring --skip=24
    FRAMES=284 quick noon mid --map=ferry --camp=talk --promo --scene=night --skip=24; } &      # 대낮에 천막을 치는 데까지
  wait
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi
mkdir "$work/early"
git archive -o "$work/early.tar" "$first" game
tar -xf "$work/early.tar" --strip-components 1 -C "$work/early"

if [ "$day" = 2 ]; then
  size "$work/early" 540 960
  mkdir "$work/first"                                  # 보초가 한 명뿐이던 첫 방
  git archive -o "$work/first.tar" 42cd7c1 game
  tar -xf "$work/first.tar" --strip-components 1 -C "$work/first"
  size "$work/first" 540 960
  for old in early first; do cp game/tests/promo.gd "$work/$old/tests/promo.gd"; done   # 예전 판에서도 같은 연기를 합니다
  { godot --headless --path "$work/early" --import > /dev/null 2>&1 || true; } &
  { godot --headless --path "$work/first" --import > /dev/null 2>&1 || true; } &
  film strike tall --map=cave --promo --scene=strike &
  film guards tall --map=mountain --promo --scene=guards &
  wait
  film shout tall --map=mountain --promo --scene=shout &
  film stab tall --map=cave --promo --scene=stab &
  film room tall --map=cave --promo --scene=room &
  film old early --map=cave --promo --scene=room &
  wait
  film first first --map=cave --promo --scene=first &
  film caught early --map=cave --promo --scene=caught &
  film hide early --map=cave --promo --scene=hide &
  wait
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi

if [ "$day" = 3 ]; then
  size "$work/early" 540 960
  cp game/tests/promo.gd "$work/early/tests/promo.gd"
  godot --headless --path "$work/early" --import > /dev/null 2>&1 || true
  FRAMES=390 film brawl tall --map=den --promo --scene=brawl &
  FRAMES=560 film temp early --map=den --fight=1 --promo --scene=temp &
  FRAMES=620 film duel tall --map=den --fight=1 --promo --scene=duel &
  FRAMES=860 film blaze tall --map=den --fight=1 --promo --scene=blaze &
  wait
  FRAMES=740 film unveil tall --map=den --promo --scene=unveil &
  FRAMES=2780 film over tall --map=den --fight=1 --promo --scene=over &
  wait
  uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
  exit
fi

size "$work/early" 540 1080                            # 아래의 도움말 줄은 잘라 냅니다
# 한꺼번에 네 개까지만 돌립니다
{ godot --headless --path "$work/early" --import > /dev/null 2>&1 || true; } &
film slam tall --map=hideout --promo --scene=slam &
film combo tall --map=hideout --promo --scene=combo &
film stairs tall --map=mountain --promo --scene=stairs &
wait
film early early --bot &
film bridge tall --map=mountain --promo --scene=bridge &
film cave tall --map=mountain --promo --scene=cave &
film pickup tall --map=mountain --promo --scene=pickup &
wait
film bag big --map=mountain --promo --scene=bag
uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$day" "$work/shots" "$out"
