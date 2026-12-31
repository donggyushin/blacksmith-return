#!/bin/bash
# Windows 에서 내려받을 판을 만듭니다(약 1분).
#   ./tools/release/windows.sh <폴더>   →  <폴더>/BlacksmithReturn-windows.zip
# 묶음이 제대로 열리는지는 ./tools/release/try.sh <폴더> 로 봅니다. 이 Mac 에서는 exe 를 실행할 수 없습니다.
# 올리기: gh release create v<판> <폴더>/BlacksmithReturn-windows.zip. README 의 내려받기 단추는 늘 "가장 새로운 release" 의 같은 이름을 가리키므로, zip 의 이름을 바꾸지 않고 pre-release 로 올리지 않습니다.
# 판의 번호는 game/export_presets.cfg 의 application/file_version 과 product_version 에 적습니다.
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT=${1:?"만들 폴더를 적으세요: ./tools/release/windows.sh <폴더>"}
mkdir -p "$OUT/BlacksmithReturn"
OUT=$(cd "$OUT" && pwd)
LOG=$OUT/export.log
if ! ./game/tests/godot.sh --headless --path game --export-release Windows "$OUT/BlacksmithReturn/BlacksmithReturn.exe" > "$LOG" 2>&1 || grep -qE "SCRIPT ERROR|Parse Error" "$LOG" || [[ ! -s "$OUT/BlacksmithReturn/BlacksmithReturn.pck" ]]; then
  echo "내보내지 못했습니다:"
  grep -E "ERROR|Error" "$LOG" | head -20
  exit 1
fi
./game/tests/godot.sh --headless --path game --script "$PWD/tools/release/notices.gd" -- "$OUT/engine.txt" > /dev/null 2>&1
python3 tools/release/pack.py "$OUT/BlacksmithReturn" "$OUT/engine.txt" "$OUT/BlacksmithReturn-windows.zip"
