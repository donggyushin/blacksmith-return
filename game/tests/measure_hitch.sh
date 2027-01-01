#!/bin/bash
# 첫 마을의 첫날부터 첫눈 언덕까지를 지나가며(셋째 날의 서리 싸움터는 없음) 화면이 멈칫하는 자리를 맵마다 차례로 잽니다.  ./game/tests/measure_hitch.sh [맵 ...]
# 창을 뒤에 띄워 놓고 돌리며, 다 재는 데 17분쯤 걸립니다. 다른 시험이 함께 돌면 값이 크게 흔들리니 조용할 때 잽니다. SIZE=1280x720 OVER=30 READ=1 을 앞에 적어 바꿉니다.
# 읽는 법은 hitch.gd 의 첫머리에 있습니다. 시험이 끝까지 가지 못한 맵은 "끝까지 가지 못함"이라고 적습니다.
# 화면이 켜져 있을 때 시작합니다. 꺼져 있으면 한 장이 더 짧게 나옵니다(서리 싸움터의 셋째 물결이 16.7ms 대신 13ms). 게임 창은 켜진 화면이 꺼지지 않게 할 뿐, 꺼진 화면을 켜지는 않습니다. 언제 꺼지고 켜졌는지: pmset -g log | grep "Display is turned"
cd "$(dirname "$0")/../.." || exit 2
# Mac 의 화면이 꺼져 있으면 한 장이 더 짧게 나옵니다. 앞서 잰 값과 견주려면 같은 상태에서 잽니다.
pmset -g assertions 2>/dev/null | grep -q "while display is on" && echo "화면: 켜져 있음" || echo "화면: 꺼져 있거나 알 수 없음"
out=$(mktemp) || exit 2
trap 'rm "$out"' EXIT
for map in ${@:-village inn village_day kiln village_night inn_morning village_morning flower_pass red_forest first_snow}; do
	case $map in
		village|village_day) how="--village --stop" ;;
		inn|inn_morning) how="--inn --stop" ;;
		village_night) how="--forge" ;;
		kiln) how="--kiln --part=whole" ;;
		flower_pass|red_forest) how="--town --from=arrive --stop" ;;
		first_snow) how="--first_snow --play=0.35" ;;      # 눈싸움 세 판은 봇이 끝까지 합니다
		*) how="--town --stop" ;;
	esac
	./game/tests/godot.sh --behind --path game --fixed-fps 60 --disable-vsync --resolution "${SIZE:-2880x1800}" -- --map="$map" $how --read="${READ:-0.3}" --hitch --over="${OVER:-40}" > "$out" 2>&1
	echo "== $map"
	grep -a "^HITCH\|SCRIPT ERROR" "$out"
	grep -aqE "^[A-Z_]+ OK( |$)" "$out" || { echo "끝까지 가지 못함:"; grep -aE "FAIL|어긋남" "$out" | head -5; }
done
