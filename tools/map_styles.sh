#!/bin/bash
# 세계의 지도 그림을 게임 안에서 바꿔 가며 봅니다. M 으로 펼치고 ←→ 로 넘깁니다.  ./tools/map_styles.sh [그림 폴더]
# 폴더에 있는 "A_이름.png" 를 글자 차례로 보여 줍니다. 고른 그림은 tools/import_art.sh 의 이름을 고쳐 넣습니다.
cd "$(dirname "$0")/.." || exit 1
dir="${1:-$HOME/Documents/blacksmith-return-art/round-2026-12-28-journey/codex/maps/styles}"
ls "$dir"/[A-Z]_*.png >/dev/null 2>&1 || { echo "아직 그림이 없습니다: $dir"; exit 1; }
exec godot --path game -- --map=lair "--maps=$dir"
