#!/bin/bash
# 맵마다 걸을 수 있는 자리를 돌며, 화면 끝에 빈 곳이 보이는지 봅니다.  ./game/tests/rim.sh [맵 ...]
# 새 땅을 만들었거나, 땅이나 골짜기의 그림을 바꿨거나, 카메라의 멀기(fight.gd 의 ROAM, AWAY, FARTHEST)를 고쳤을 때 돌립니다. 맵을 적지 않으면 모두 봅니다(두 화면 비율에 3분쯤).
# 창을 뒤에 띄웁니다. 빈 곳이 있으면 그 화면을 SHOTS 의 폴더에 남깁니다. AWAY=0.7 STEP=300 AT_ONCE=5 SHOTS=<폴더> 를 앞에 적어 바꿉니다. 무엇을 보는지는 rim.gd 의 첫머리에 있습니다.
cd "$(dirname "$0")/../.." || exit 2
[ $# -gt 0 ] || set -- $(basename -s .json game/assets/map/*.json)
look() {
	local out
	out=$(nice -n 10 ./game/tests/godot.sh --behind --path game --fixed-fps 60 --resolution "$1" -- --map="$2" --rim --step="${STEP:-400}" ${AWAY:+--away=$AWAY} ${SHOTS:+--shots=$SHOTS} 2>&1)
	echo "$1 $(grep -aE "^RIM|SCRIPT ERROR" <<< "$out" || echo "말없이 끝남 $2")"
	grep -a "^  빈 곳" <<< "$out" | head -5
	grep -aq "^RIM OK" <<< "$out" && ! grep -aq "SCRIPT ERROR" <<< "$out"
}
export -f look
for size in 1280x800 1280x720; do printf "$size %s\n" "$@"; done | xargs -P "${AT_ONCE:-5}" -L 1 bash -c 'look "$0" "$1"'
