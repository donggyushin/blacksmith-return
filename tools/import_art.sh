#!/bin/bash
# 그림 폴더(저장소 밖)의 시트를 게임에 넣습니다. 여러 번 돌려도 됩니다.  ./tools/import_art.sh
set -eu
cd "$(dirname "$0")/.."
art="$HOME/Documents/blacksmith-return-art"
hero="$art/round-2026-12-22-hero-motion/codex"
bandits="$art/round-2026-12-22-bandits/codex"
to=game/assets
for motion in run idle atk1 atk2 atk3 atk4 roll hurt down; do
  [ -f "$hero/$motion.png" ] && cp "$hero/$motion.png" "$to/characters/hero/$motion.png"
done
for who in sword bow; do
  for motion in walk idle atk hurt down; do
    [ -f "$bandits/${who}_$motion.png" ] && cp "$bandits/${who}_$motion.png" "$to/characters/$who/$motion.png"
  done
done
[ -f "$bandits/arrow.png" ] && cp "$bandits/arrow.png" "$to/characters/bow/arrow.png"
[ -f "$bandits/map.png" ] && cp "$bandits/map.png" "$bandits/gate.png" "$to/map/"
ls "$to"/characters/*/*.png | wc -l
