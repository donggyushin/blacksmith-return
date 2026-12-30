#!/bin/bash
# 플레이 쇼츠의 싸움을 고릅니다. 쓰는 방법은 play.py 의 첫머리에 있습니다. 찍고 묶는 것은 story.sh 입니다.
#   ./tools/promo/play.sh <이름> <장면> 1-20            판(seed)마다 한 줄
#   ./tools/promo/play.sh <이름> <장면> 7 --tell        그 판에서 언제 무엇을 했는지
set -euo pipefail
cd "$(dirname "$0")/../.."
exec uv run -q --no-project --with pillow --with numpy python -B tools/promo/play.py "$@"
