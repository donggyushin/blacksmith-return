#!/bin/bash
# 배경음악 후보를 게임을 하면서 들어 봅니다.  ./tools/listen.sh 3   (3번 곡)
# 후보는 그림 폴더(저장소 밖)의 round-2026-12-22-bgm/mountain/ 에 "번호_이름.mp3" 로 있습니다.
cd "$(dirname "$0")/.." || exit 1
dir="$HOME/Documents/blacksmith-return-art/round-2026-12-22-bgm/mountain"
song=$(ls "$dir/${1:-1}"_*.mp3 2>/dev/null | head -1)
[ -n "$song" ] || { echo "그런 번호가 없습니다. 고를 수 있는 곡:"; ls "$dir"/*.mp3 | xargs -n1 basename; exit 1; }
echo "$(basename "$song")"
exec godot --path game -- "--bgm=$song"
