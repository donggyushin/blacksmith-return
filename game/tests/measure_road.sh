#!/bin/bash
# 나루터까지 가는 큰길(frontier)을 지나는 데 걸리는 시간을 여러 판 잽니다(창 없음).  ./game/tests/measure_road.sh [판 수]
# 봇은 예고의 3할을 놓칩니다(SLIP=0.5 처럼 앞에 적어 바꿈). 둘러보지도 멈추지도 않고 곁길로도 새지 않으므로, 사람은 이보다 오래 걸립니다.
# 2026-12-28 의 값(12판씩. 적이 없는 길은 운이 끼지 않아 한 판): 적이 없는 길 27초, 칼로 싸우며 54초(47~61, 남은 체력 88), 대검으로 싸우며 43초(40~48, 91), 달아나며 31초(28~33, 97). 쓰러진 판은 없습니다.
# 달아날 때는 베지 않으므로 어느 무기를 들어도 같습니다. 끝내지 못한 판이 있으면 문이 막혔거나 길이 끊긴 것입니다.
cd "$(dirname "$0")/../.." || exit 2
n=${1:-12}
out=$(mktemp -d) || exit 2
trap 'rm -r "$out"' EXIT
play() {      # 이름, 씨앗, 인자…
	local name=$1 seed=$2; shift 2
	./game/tests/godot.sh --headless --path game --fixed-fps 60 --quit-after 24000 -- --map=frontier --road --slip="${SLIP:-0.3}" --seed="$seed" "$@" > "$out/$name.$seed" 2>&1
}
play "적이_없는_길" 1 --peace &
for seed in $(seq "$n"); do
	play "칼로_싸우며" "$seed" --arm=sword &
	play "대검으로_싸우며" "$seed" --arm=great &
	play "달아나며" "$seed" --shun &
	[ $((seed % 2)) = 0 ] && wait      # 한꺼번에 여섯 판씩
done
wait
# LC_ALL=C 가 없으면 맥의 awk 는 서로 다른 한글 낱말을 같다고 봅니다
for name in 적이_없는_길 칼로_싸우며 대검으로_싸우며 달아나며; do
	cat "$out/$name".* | grep "^ROAD OK\|^ROAD FAIL\|SCRIPT ERROR" | LC_ALL=C awk -v name="${name//_/ }" '
		/FAIL|ERROR/ { bad++; next }
		{ t = $3 + 0; if (!n || t < lo) lo = t; if (t > hi) hi = t; sum += t; n++; for (i = 1; i < NF; i++) { if ($i == "체력") hp += $(i + 1); if ($i == "쓰러짐") falls += $(i + 1) } }
		END { if (n) printf "%s: %d판 평균 %.0f초(%.0f~%.0f), 남은 체력 %.0f, 쓰러짐 %d번", name, n, sum / n, lo, hi, hp / n, falls; if (bad) printf " 끝내지 못함 %d판", bad; print "" }'
done
