#!/bin/bash
# 철퇴를 든 우두머리와의 싸움의 난이도를 여러 실력의 봇으로 잽니다(창 없음).  ./game/tests/measure_flail.sh [판 수]
# 봇의 실력은 measure_chief.sh 와 같은 값입니다: slip 은 공격을 읽지 못하는 확률, lag 는 예고를 보고 움직이기까지의 시간, mash 는 베기만 하는 봇.
# 첫 싸움(대검을 든 우두머리)보다 조금 어려워야 합니다. "맞은 것"은 무엇에 몇 번 맞았는지, "보낸 시간"은 우두머리가 무엇을 하며 보냈는지입니다.
# 2026-12-26 의 기준(값의 초안): mash 0/14, slip 0.6 은 2/28, 0.45 는 12/28, 0.3 은 22/28, 0.15 와 0 은 14/14 이고, 이기는 데 51~64초가 걸렸습니다.
# (첫 싸움은 같은 솜씨의 봇으로 0/20, 5/20, 12/20, 18/20, 20/20, 20/20 에 41~52초입니다.) 다 읽는 봇(slip 0)이 맞으면 피할 수 없는 공격이 있다는 뜻입니다.
# 봇은 크게 휘돌리기에 거의 맞지 않습니다: 읽지 못해도 앞으로 나아가므로 안전한 품 안에 들어가 있습니다. 물러나는 사람에게는 이 표보다 어렵습니다.
# 값을 고치기 전에 이것저것 재 보기: ... -- --map=den_back --fight=2 --flail --tries=6 "--set=hp:1400;slip.hits:2" (tests/flail.gd)
# 여섯 갈래를 동시에 돌립니다(10판에 40초쯤). 둘째 인자로 씨앗을 바꾸면 다른 판을 잽니다: measure_flail.sh 10 40
cd "$(dirname "$0")/../.." || exit 2
n=${1:-10}
seed=${2:-0}
run() { ./game/tests/godot.sh --headless --path game --fixed-fps 60 --quit-after $((n * 12000)) -- --map=den_back --fight=2 --flail --tries=$n "$@" 2>&1 | grep "MEASURE\|맞은 것\|SCRIPT ERROR\|FAIL" | head -4 | tr '\n' ' '; echo; }
run --slip=0.0 --seed=$((seed + 1)) &
run --slip=0.15 --lag=0.1 --seed=$((seed + 2)) &
run --slip=0.3 --lag=0.15 --seed=$((seed + 3)) &
run --slip=0.45 --lag=0.2 --seed=$((seed + 4)) &
run --slip=0.6 --lag=0.25 --seed=$((seed + 5)) &
run --mash --seed=$((seed + 6)) &
wait
