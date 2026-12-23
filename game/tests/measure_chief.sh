#!/bin/bash
# 우두머리 싸움의 난이도를 여러 실력의 봇으로 잽니다(창 없음, 20판에 10초쯤).  ./game/tests/measure_chief.sh [판 수]
# slip 은 공격을 읽지 못하는 확률, lag 는 예고를 보고 움직이기까지의 시간, mash 는 피하지 않고 베기만 하는 봇입니다(tests/chief.gd).
# 2026-12-23 의 기준(20판): mash 0, slip 0.6 은 6, 0.45 는 16, 0.3 은 18, 0.15 와 0 은 20판을 이겼습니다. 사람은 봇보다 덜 벱니다.
# 끝의 "우두머리의 움직임"은 싸우는 동안 우두머리가 1초에 움직인 거리입니다(82px 쯤. 가만히 서 있는 싸움이 되지 않게 봅니다).
cd "$(dirname "$0")/../.." || exit 2
n=${1:-10}
run() { ./game/tests/godot.sh --headless --path game --fixed-fps 60 --quit-after $((n * 12000)) -- --map=den --fight=1 --chief --tries=$n "$@" 2>&1 | grep "MEASURE\|SCRIPT ERROR\|FAIL" | head -3; }
run --slip=0.0 --seed=1 &
run --slip=0.15 --lag=0.1 --seed=2 &
run --slip=0.3 --lag=0.15 --seed=3 &
run --slip=0.45 --lag=0.2 --seed=4 &
run --slip=0.6 --lag=0.25 --seed=5 &
run --mash --seed=6 &
wait
