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
cp "$art/round-2026-12-22-bandit-chief/codex/A3.png" "$to/characters/chief/stand.png"
cp "$art/round-2026-12-22-brazier/codex/brazier.png" "$to/map/brazier.png"
cuts="$art/round-2026-12-22-memory-cuts"
cp "$cuts/fix/5_smile.png" "$to/ending/cut_smile.png"
cp "$cuts/fix/1_chief.png" "$to/ending/cut_chief.png"
cp "$cuts/codex/2_that_night.png" "$to/ending/cut_that_night.png"
cp "$cuts/codex/3_child.png" "$to/ending/cut_child.png"
cp "$cuts/fix/4_now.png" "$to/ending/cut_now.png"
ls "$to"/characters/*/*.png | wc -l
