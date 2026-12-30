#!/bin/bash
# 넷이 함께 싸우는 전투의 난이도를 봇으로 잽니다(창 없음).  ./game/tests/measure_party.sh [판 수] [씨앗] [적의 짝] [봇이 드는 무기]
# slip 은 봇이 붉은 예고를 읽지 못하는 비율입니다. 기획자가 정한 것: 혼자서는 깨기 힘들고, 넷이면 이길 만해야 합니다. 다 읽는 봇(slip 0)은 한 대도 맞지 않아야 합니다.
# 맞추려는 자리: slip 0.35 가 넷이면 열에 일곱 판쯤 이기고 혼자서는 한두 판도 어렵게, 준 피해는 주인공이 55~65%.
# "주저앉음"은 동료마다 몇 번 쓰러졌는지, "일으킴"은 누가 일으켰는지이고, 모두 여러 판을 더한 것입니다. 동료 하나를 빼면 얼마나 어려워지는지도 함께 봅니다.
# 잰 값(2026-12-30, 큰 괴물 하나와 왕말벌 넷). 줄마다 이긴 판의 수와, 이긴 한 판의 시간입니다.
#   칼    넷 slip 0.35: 48판에 35, 56~70초 / 넷 0.2: 8판 모두 / 넷 0: 16판 모두, 한 대도 맞지 않음 / 혼자 0.35: 8판에 0
#         리드와 에일라: 8판에 4 / 리드와 토비: 8판에 4 / 에일라와 토비: 8판에 4(92~137초)
#   대검  넷 slip 0.35: 48판에 43, 42~55초 / 넷 0.2: 8판 모두 / 넷 0: 16판 모두, 한 대도 맞지 않음 / 혼자 0.35: 8판에 0
#         리드와 에일라: 8판 모두 / 리드와 토비: 8판에 6 / 에일라와 토비: 8판에 2
#   준 피해에서 모루의 몫은 칼 60%, 대검 72% 입니다. 봇은 쉬지 않고 베므로 사람이 하면 이보다 낮습니다.
# 한꺼번에 넷만 띄웁니다. 더 띄우면 옆에서 도는 다른 시험까지 느려집니다.
cd "$(dirname "$0")/../.." || exit 2
n=${1:-6}
seed=${2:-0}
foes=${3:-brute,hornet,hornet,hornet,hornet}
arm=${4:-sword}
run() { ./game/tests/godot.sh --headless --path game --fixed-fps 60 --quit-after $((n * 15000)) -- --map=den --allies --part=bot --spot=1300,1150 "--foes=$foes" --arm=$arm --tries=$n "$@" 2>&1 | grep "함께\|진 판\|준 피해\|주저앉음\|어긋남\|SCRIPT ERROR" | head -8; }
run --party --slip=0.35 --seed=$((seed + 1)) &
run --party --slip=0.35 --seed=$((seed + 2)) &
run --party --slip=0.2 --seed=$((seed + 3)) &
run --party --slip=0.0 --seed=$((seed + 4)) &
wait
run --slip=0.35 --seed=$((seed + 5)) &
run --party=reed,priest --slip=0.35 --seed=$((seed + 6)) &
run --party=elf,priest --slip=0.35 --seed=$((seed + 7)) &
run --party=reed,elf --slip=0.35 --seed=$((seed + 8)) &
wait
