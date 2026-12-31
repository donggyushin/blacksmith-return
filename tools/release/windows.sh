#!/bin/bash
# Windows 에서 내려받을 판을 만듭니다(약 1분).
#   ./tools/release/windows.sh <폴더>   →  <폴더>/BlacksmithReturn-windows.zip
# 묶음이 제대로 열리는지는 ./tools/release/try.sh <폴더> 로 이 Mac 에서, ./tools/release/on_windows.sh <폴더> 로 진짜 Windows 에서 봅니다. 뒤의 것이 release 의 초안까지 만듭니다. 글은 notes.md 입니다.
# README 의 내려받기 단추는 늘 "가장 새로운 release" 의 같은 이름을 가리키므로, zip 의 이름을 바꾸지 않고 pre-release 로 올리지 않습니다.
# 판의 번호는 game/export_presets.cfg 의 application/file_version 과 product_version 에 적습니다.
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT=${1:?"만들 폴더를 적으세요: ./tools/release/windows.sh <폴더>"}
mkdir -p "$OUT/BlacksmithReturn"
OUT=$(cd "$OUT" && pwd)
LOG=$OUT/export.log
# 땅과 로딩 그림은 이미 줄인 webp 라, 다시 무손실로 담으면(엔진의 기본값) 세 배로 커집니다. 눈으로는 구별되지 않습니다(평균 1.4 단계, 2027-01-01)
heavy=$(grep -l "compress/mode=0" game/assets/map/*.webp.import game/assets/loading/*.webp.import || true)
[[ -z $heavy ]] || printf '묶음이 커집니다. 이 파일들의 compress/mode 를 1, compress/lossy_quality 를 0.95 로 고치고 --import 를 돌리세요:\n%s\n' "$heavy"
if ! ./game/tests/godot.sh --headless --path game --export-release Windows "$OUT/BlacksmithReturn/BlacksmithReturn.exe" > "$LOG" 2>&1 || grep -qE "SCRIPT ERROR|Parse Error" "$LOG" || [[ ! -s "$OUT/BlacksmithReturn/BlacksmithReturn.pck" ]]; then
  echo "내보내지 못했습니다:"
  grep -E "ERROR|Error" "$LOG" | head -20
  exit 1
fi
./game/tests/godot.sh --headless --path game --script "$PWD/tools/release/notices.gd" -- "$OUT/engine.txt" > /dev/null 2>&1
python3 tools/release/pack.py "$OUT/BlacksmithReturn" "$OUT/engine.txt" "$OUT/BlacksmithReturn-windows.zip"
