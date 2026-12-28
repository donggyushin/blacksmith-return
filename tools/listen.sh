#!/bin/bash
# 배경음악 후보를 게임을 하면서 들어 봅니다.
#   ./tools/listen.sh 3                    그림 폴더(저장소 밖)의 round-2026-12-22-bgm/mountain/ 에 "번호_이름.mp3" 로 있는 후보
#   ./tools/listen.sh with_these_hands     게임에 넣어 둔 곡(game/assets/music/)
#   ./tools/listen.sh Childhood            이야기 쇼츠를 만들며 받은 곡(그림 폴더의 round-2026-12-29-story-bgm/original/)
# 뒤에 --map=<맵> 을 더하면 그 맵에서 듣습니다.
cd "$(dirname "$0")/.." || exit 1
art="$HOME/Documents/blacksmith-return-art"
dir="$art/round-2026-12-22-bgm/mountain"
new="$art/round-2026-12-29-story-bgm/original"
want="${1:-1}"
shift
if [ -f "game/assets/music/$want.ogg" ]; then
  song="$want"
elif [ -f "$new/$want.mp3" ]; then
  song="$new/$want.mp3"
else
  song=$(ls "$dir/$want"_*.mp3 2>/dev/null | head -1)
fi
[ -n "$song" ] || { echo "그런 곡이 없습니다. 고를 수 있는 곡:"; ls "$dir"/*.mp3 "$new"/*.mp3 game/assets/music/*.ogg | xargs -n1 basename; exit 1; }
echo "$(basename "$song")"
exec "${GODOT:-godot}" --path game -- "--bgm=$song" "$@"
