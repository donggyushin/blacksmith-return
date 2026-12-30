#!/bin/bash
# 연출의 코드를 옮기거나 다듬은 뒤, 앞뒤의 장면이 매 장 똑같은지 견줍니다(창 없음, 소리 없음).
#   ./game/tests/same_play.sh <git 번호> <시험 인자...>
#   ./game/tests/same_play.sh origin/main --map=village_night --forge --read=0.05      (같으면 "같음", 다르면 처음으로 달라진 장을 보이고 1 로 끝남)
# 그 번호의 게임을 임시 폴더에 풀어 두 번, 지금의 게임을 한 번 돌리고, 장면이나 말풍선이 나오는 동안 매 장의 모습(사람마다 동작과 장과 자리, 카메라, 어둠, 대사. tests/town.gd 의 --trace)을 줄마다 견줍니다.
# 옛것을 두 번 돌리는 것은 판마다 저절로 다른 데(운으로 움직이는 것)를 가려내려는 것입니다. 옛것끼리도 다르면 그만큼은 고친 탓이 아닙니다.
# 마을의 틀(world/town.gd)로 도는 장면의 시험에만 씁니다: --town, --village, --forge, --inn. 시험은 옛 게임에서도 지금의 것을 씁니다. 소리와 빛깔은 보지 않습니다.
cd "$(dirname "$0")/../.." || exit 2
[ $# -ge 2 ] || { sed -n 2,4p "$0"; exit 2; }
here="$PWD"; from="$1"; shift
out="$(mktemp -d)" || exit 2
trap 'rm -rf "$out"' EXIT
mkdir "$out/old" && git archive "$from" game tools/nofocus | tar -x -C "$out/old" || exit 2
cp game/tests/*.gd "$out/old/game/tests/"
[ -d game/.godot ] && { cp -Rc game/.godot "$out/old/game/" 2>/dev/null || cp -R game/.godot "$out/old/game/"; }      # 이미 들여온 그림을 물려주면 몇 초면 됩니다
godot --headless --path "$out/old/game" --import >/dev/null 2>&1
godot --headless --path game --import >/dev/null 2>&1
play() {
  (cd "$2" && ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- "${@:3}" --trace="$out/$1") >"$out/$1.log" 2>&1
  grep -E "^[A-Z_]+ (OK|FAIL)|SCRIPT ERROR" "$out/$1.log" | head -3 | cut -c1-160 | sed "s/^/  $1: /"
}
play old1 "$out/old" "$@" & play old2 "$out/old" "$@" & play now "$here" "$@" & wait
[ -s "$out/old1" ] && [ -s "$out/now" ] || { echo "장면을 적지 못했습니다"; tail -5 "$out/old1.log" "$out/now.log"; exit 2; }
luck=$(diff "$out/old1" "$out/old2" | grep -c '^[<>]'); off=$(diff "$out/old1" "$out/now" | grep -c '^[<>]')
echo "$(wc -l <"$out/old1" | tr -d ' ')장, 옛것끼리 다른 줄 $luck, 옛것과 지금이 다른 줄 $off"
[ "$off" -le "$luck" ] && { echo "같음"; exit 0; }
echo "처음으로 달라진 장(< 옛것, > 지금):"; diff "$out/old1" "$out/now" | grep '^[<>]' | awk '!seen[substr($0, 1, 1)]++' | cut -c1-900
exit 1
