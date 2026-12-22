#!/bin/bash
# 시작 화면의 그림을 게임 안에서 바꿔 가며 봅니다. ←→ 로 넘깁니다.  ./tools/title_styles.sh [그림 폴더]
# 폴더에 있는 "번호_이름.png" 를 번호 차례로 보여 줍니다.
cd "$(dirname "$0")/.." || exit 1
dir="${1:-$HOME/Documents/blacksmith-return-art/round-2026-12-23-title/codex}"
ls "$dir"/[0-9]*.png >/dev/null 2>&1 || { echo "아직 그림이 없습니다: $dir"; exit 1; }
exec godot --path game -- "--styles=$dir"
