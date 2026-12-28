#!/bin/bash
# 이야기 쇼츠(세로 영상) 한 편을 만듭니다.  ./tools/promo/story.sh <이름> [출력.mp4] [--look=1.0] [--again] [--film=<장면,...>] [--shoot]
# 쓰는 방법과 표의 뜻은 story.py 의 첫머리에 있습니다. 한 편의 표는 tools/promo/stories/<이름>.py 입니다.
set -euo pipefail
cd "$(dirname "$0")/../.."
exec uv run -q --no-project --with pillow --with numpy python tools/promo/story.py "$@"
