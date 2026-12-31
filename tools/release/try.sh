#!/bin/bash
# 내보낸 묶음(pck)이 끝까지 되는지 이 Mac 에서 봅니다. exe 대신, 같은 엔진의 macOS 배포용 실행 파일에 묶음을 물립니다.
# exe 자체와 Windows 에서의 창은 on_windows.sh 가 봅니다.
#   ./tools/release/try.sh <windows.sh 로 만든 폴더>          시작 화면이 뜨는지 보고 <폴더>/title.png 를 남깁니다(약 15초).
#   ./tools/release/try.sh <그 폴더> --journey               처음부터 끝까지 이어 하는 시험까지 합니다(약 4분). 시험은 나눠 줄 묶음에 없으므로, 시험까지 담은 묶음("Test")을 하나 더 만들어 씁니다.
# 배포용 실행 파일은 묶음을 찾지 못하면 경고 창을 화면에 띄웁니다. 그래서 기록을 지켜보다가 그 글이 나오면 바로 끝냅니다.
set -uo pipefail
cd "$(dirname "$0")/../.."
OUT=$(cd "${1:?"windows.sh 로 만든 폴더를 적으세요"}" && pwd)
MAC=$OUT/try
export BLACKSMITH_TEST=1
export NOFOCUS_BEHIND=1

# 묶음 하나를 물린 앱을 만듭니다: put <이름> <pck>
put() {
  local app=$MAC/$1.app/Contents
  mkdir -p "$app/MacOS" "$app/Resources"
  if [[ ! -x $app/MacOS/$1 ]]; then
    local kit=("$HOME/Library/Application Support/Godot/export_templates/"*/macos.zip)
    unzip -p "${kit[${#kit[@]}-1]}" macos_template.app/Contents/MacOS/godot_macos_release.arm64 > "$app/MacOS/$1"
    unzip -p "${kit[${#kit[@]}-1]}" macos_template.app/Contents/Info.plist > "$app/Info.plist"
    chmod +x "$app/MacOS/$1"
  fi
  rm -f "$app/Resources/$1.pck"
  cp -c "$2" "$app/Resources/$1.pck" 2>/dev/null || cp "$2" "$app/Resources/$1.pck"
}

# 그 앱을 열고 끝날 때까지 지켜봅니다: go <이름> <기록> <엔진과 게임의 인자...>
go() {
  local name=$1 log=$2
  shift 2
  nice -n 5 "$MAC/$name.app/Contents/MacOS/$name" --audio-driver Dummy "$@" > "$log" 2>&1 &
  local pid=$!
  while kill -0 $pid 2>/dev/null; do
    if grep -q "load project data" "$log"; then
      kill $pid
      echo "묶음을 읽지 못했습니다: $log"
      return 1
    fi
    sleep 0.3
  done
  wait $pid
  if grep -E "SCRIPT ERROR|Parse Error|Failed loading|Cannot open file" "$log" | head -5 | grep .; then return 1; fi
}

put game "$OUT/BlacksmithReturn/BlacksmithReturn.pck"
lib=$(ls "$HOME/Library/Caches/blacksmith-return-tests/"libnofocus-*.dylib 2>/dev/null | tail -1)      # 창이 앞으로 나와 키보드를 가져가지 않게 합니다(game/tests/godot.sh 가 만들어 둔 것)
DYLD_INSERT_LIBRARIES=$lib go game "$OUT/title.log" --resolution 960x540 --write-movie "$OUT/title.avi" --fixed-fps 30 --quit-after 150 || exit 1
ffmpeg -y -loglevel error -sseof -0.2 -i "$OUT/title.avi" -frames:v 1 "$OUT/title.png" && rm -f "$OUT/title.avi"
echo "시작 화면: $OUT/title.png"
[[ ${2:-} == --journey ]] || exit 0

./game/tests/godot.sh --headless --path game --export-pack Test "$OUT/test.pck" > "$OUT/test_export.log" 2>&1
[[ -s $OUT/test.pck ]] || { echo "시험까지 담은 묶음을 만들지 못했습니다: $OUT/test_export.log"; exit 1; }
put trial "$OUT/test.pck"
failed=0
pids=()
part() {      # 함께 돌립니다. 나눈 것은 game/tests/run.sh 와 같습니다
  local log=$OUT/journey_$1.log
  shift
  go trial "$log" --headless --fixed-fps 60 --quit-after 200000 -- --journey "$@" && grep -E "^JOURNEY" "$log" && grep -q "^JOURNEY OK" "$log"
}
part 1 --to=village & pids+=($!)
part 2 --part=village --to=flower_pass & pids+=($!)
part 3 --part=flower_pass --to=red_forest & pids+=($!)
part 4 --part=red_forest --to=frost_field & pids+=($!)
part 5 --part=frost_field & pids+=($!)
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
[[ $failed == 0 ]] && echo "처음부터 끝까지 이어졌습니다" || { echo "실패: $OUT/journey_*.log"; exit 1; }
