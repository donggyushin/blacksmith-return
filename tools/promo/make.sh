#!/bin/bash
# 홍보용 세로 영상을 처음부터 만듭니다(약 1분).  ./tools/promo/make.sh <출력.mp4>
# 게임을 세로 화면으로 열어 장면을 찍고(game/tests/promo.gd), 음악에 맞춰 묶습니다(short.py).
# 게임 설정은 바꾸지 않습니다. 임시 폴더에 게임 폴더를 비추고, 그 폴더에서만 화면 크기를 덮어씁니다.
set -euo pipefail
cd "$(dirname "$0")/../.."
out="$1"
song="$HOME/Documents/blacksmith-return-art/round-2026-12-22-bgm/mountain/original/6_Skye_Cuillin.mp3"
first=9d95025                                          # "맨 처음" 장면에 쓰는, 처음 만든 판의 커밋
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

size() { printf '[display]\nwindow/size/viewport_width=%s\nwindow/size/viewport_height=%s\nwindow/stretch/mode="viewport"\n' "$2" "$3" > "$1/override.cfg"; }
view() { mkdir "$work/$1"; ln -s "$PWD"/game/* "$PWD/game/.godot" "$work/$1/"; size "$work/$1" "$2" "$3"; }
film() { # film <장면> <폴더> <godot 의 사용자 인자...>
  local scene="$1" from="$2"; shift 2
  mkdir -p "$work/shots/$scene"
  ./game/tests/godot.sh --behind --path "$work/$from" --fixed-fps 60 --quit-after 260 --write-movie "$work/shots/$scene/f.png" -- "$@" > "$work/$scene.log" 2>&1 || { cat "$work/$scene.log"; return 1; }
}

view tall 540 960
view big 1080 1920                                     # 가방 창은 세로 화면보다 넓어 크게 찍습니다
mkdir "$work/early"
git archive -o "$work/early.tar" "$first" game
tar -xf "$work/early.tar" --strip-components 1 -C "$work/early"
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
uv run -q --no-project --with pillow --with numpy python tools/promo/short.py "$work/shots" "$song" "$out"
