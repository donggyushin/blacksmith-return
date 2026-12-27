#!/bin/bash
# 시험·사진 도구용 Godot. 창을 띄워도 사용자의 맨 앞 앱(키보드 focus)을 가져가지 않습니다.
#   ./game/tests/godot.sh [--show] [--behind] <godot 인자...>
# - macOS 에서 Godot 은 켜질 때 스스로 앞으로 나옵니다(activateIgnoringOtherApps·activateWithOptions 를 부름).
#   그래서 시험이 돌 때마다 창이 키 입력을 가져갔습니다. 이 스크립트는 tools/nofocus/nofocus.m 을 작은 dylib 로 한 번 빌드해
#   DYLD_INSERT_LIBRARIES 로 이 Godot 에만 넣고, 그 부름들을 아무것도 하지 않게 바꿉니다. 창은 그대로 뜨고 그리며
#   (사진·draw calls 도 같음), 맨 앞 앱과 키보드는 사용자가 쓰던 앱에 남습니다. Godot.app 과 시스템 설정은 바꾸지 않습니다
#   (Godot.app 은 allow-dyld-environment-variables·disable-library-validation 권한이 있어 따로 서명하지 않아도 됩니다).
# - --show 또는 GODOT_TEST_SHOW=1: 예전처럼 창이 앞으로 나옵니다(창을 보며 디버그할 때).
# - --behind 또는 GODOT_TEST_BEHIND=1: 창을 다른 앱 창들 뒤에 둡니다(화면을 가리지 않음).
# - --headless 이면 창이 없으므로 그대로 실행합니다. macOS 가 아니거나 clang 이 없으면 경고하고 그대로 실행합니다.
# - --audio-driver 를 주지 않으면 Dummy 를 붙입니다(사람이 쓰는 컴퓨터에서 시험 소리가 나지 않게).
# - --show·--behind 는 `--` 앞(Godot 인자)에서만 읽습니다. `--` 뒤는 시험 스크립트의 인자라 그대로 넘깁니다.
# - BLACKSMITH_TEST 를 켜 두어, 인자 없이 게임을 열어도 플레이어의 저장 파일을 읽거나 쓰지 않습니다(scripts/core/save.gd).
# 종료 코드와 출력은 Godot 그대로입니다(exec).
set -uo pipefail
export BLACKSMITH_TEST=1
here="$(cd "$(dirname "$0")" && pwd)"

show="${GODOT_TEST_SHOW:-0}"
behind="${GODOT_TEST_BEHIND:-0}"
headless=0
audio=0
args=()
user_part=0
for arg in "$@"; do
  if [ "$user_part" -eq 0 ]; then
    case "$arg" in
      --show) show=1; continue ;;
      --behind) behind=1; continue ;;
      --headless) headless=1 ;;
      --audio-driver|--audio-driver=*) audio=1 ;;
      --) user_part=1 ;;
    esac
  fi
  args+=("$arg")
done
if [ "$audio" -eq 0 ]; then
  args=(--audio-driver Dummy ${args[@]+"${args[@]}"})
fi

command -v godot >/dev/null || { echo "Godot 이 없습니다: brew install --cask godot"; exit 2; }
if [ "$headless" -eq 1 ] || [ "$show" = 1 ] || [ "$(uname)" != Darwin ]; then
  exec godot ${args[@]+"${args[@]}"}
fi

# dylib 는 소스가 바뀔 때만 다시 빌드합니다. 여러 시험이 동시에 빌드해도 깨지지 않게 임시 이름으로 만든 뒤 옮깁니다.
src="$here/../../tools/nofocus/nofocus.m"
cache="${XDG_CACHE_HOME:-$HOME/Library/Caches}/blacksmith-return-tests"
lib="$cache/libnofocus-$(shasum -a 256 "$src" | cut -c1-16).dylib"
if [ ! -f "$lib" ]; then
  mkdir -p "$cache"
  tmp="$(mktemp "$cache/build.XXXXXX")"
  if clang -dynamiclib -fobjc-arc -framework AppKit -o "$tmp" "$src" 2>"$tmp.err"; then
    mv -f "$tmp" "$lib"
  else
    echo "godot.sh: nofocus 를 빌드하지 못해 창이 앞으로 나올 수 있습니다: $(head -3 "$tmp.err")" >&2
    rm -f "$tmp"
  fi
  rm -f "$tmp.err"
fi
if [ -f "$lib" ]; then
  export DYLD_INSERT_LIBRARIES="$lib"
  [ "$behind" = 1 ] && export NOFOCUS_BEHIND=1
fi
exec godot ${args[@]+"${args[@]}"}
