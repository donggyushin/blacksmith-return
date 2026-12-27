#!/bin/bash
# 나루터까지 가는 큰길(frontier)을 지나는 데 걸리는 시간을 여러 판 잽니다(창 없음).  ./game/tests/measure_road.sh [판 수]
# 싸우며 가기와 싸우지 않고 달아나기를 칼과 대검으로 합니다. 봇은 예고의 3할을 놓칩니다(SLIP). 둘러보지도 멈추지도 않으므로, 사람은 이보다 오래 걸립니다.
cd "$(dirname "$0")/../.." || exit 2
n=${1:-8}
slip=${SLIP:-0.3}
out=$(mktemp -d) || exit 2
trap 'rm -r "$out"' EXIT
play() {      # 이름, 씨앗, 인자…
	local name=$1 seed=$2; shift 2
	./game/tests/godot.sh --headless --path game --fixed-fps 60 --quit-after 24000 -- --map=frontier --road --slip="$slip" --seed="$seed" "$@" > "$out/$name.$seed" 2>&1
}
for seed in $(seq "$n"); do
	play "싸우며_칼" "$seed" --arm=sword & play "싸우며_대검" "$seed" --arm=great &
	play "달아나며_칼" "$seed" --arm=sword --shun & play "달아나며_대검" "$seed" --arm=great --shun &
	[ $((seed % 2)) = 0 ] && wait      # 한꺼번에 여덟 판까지
done
play "적이_없는_길" 1 --peace
wait
# LC_ALL=C 가 없으면 맥의 awk 는 서로 다른 한글 낱말을 같다고 봅니다
for name in 적이_없는_길 싸우며_칼 싸우며_대검 달아나며_칼 달아나며_대검; do
	cat "$out/$name".* | grep "^ROAD OK\|^ROAD FAIL\|SCRIPT ERROR" | LC_ALL=C awk -v name="${name//_/ }" '
		/FAIL|ERROR/ { bad++; next }
		{ t = $3 + 0; if (!n || t < lo) lo = t; if (t > hi) hi = t; sum += t; n++; fights += $5; for (i = 1; i < NF; i++) { if ($i == "체력") hp += $(i + 1); if ($i == "쓰러짐") falls += $(i + 1) } }
		END { if (n) printf "%s: %d판 평균 %.0f초(%.0f~%.0f), 싸움 %.1f번, 남은 체력 %.0f, 쓰러짐 %d번", name, n, sum / n, lo, hi, fights / n, hp / n, falls; if (bad) printf ", 끝내지 못함 %d", bad; print "" }'
done
