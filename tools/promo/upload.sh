#!/bin/bash
# 이야기 쇼츠의 완성본에서 올릴 판(10MB 아래)을 만듭니다: ./tools/promo/upload.sh <이름> [이름 ...]
# 크롬으로 올릴 때 한 번에 보낼 수 있는 크기가 10MB 라서, 그 안에서 가장 곱게 보이도록 HEVC 로 두 번에 나눠 압축합니다.
# 결과는 완성본 곁의 <이름>-upload.mp4 입니다. 완성본과 닮은 정도(SSIM)와 크기, 가장 큰 순간의 소리를 함께 보여 줍니다(0dB 를 넘으면 안 됨).
set -euo pipefail
ART="${ART:-$HOME/Documents/blacksmith-return-art}/shorts/story"
LIMIT=9750000        # 바이트. 10MB 에서 조금 남깁니다
SOUND=160000
# 압축하면 순간의 소리가 1dB 쯤 솟습니다. 0dB 를 넘어 찢어지지 않게, 네 배로 촘촘히 놓고 미리 누릅니다
PRESS="aresample=192000,alimiter=limit=0.84:level=false:latency=true,aresample=48000"

one() {
    local from="$ART/$1.mp4" to="$ART/$1-upload.mp4" log sec rate
    log="$(mktemp -d)"
    sec=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$from")
    rate=$(python3 -c "print(int(($LIMIT * 8 * 0.985) / $sec - $SOUND))")
    local x="log-level=error:pools=3:aq-mode=3:psy-rd=1.6:stats=$log/x265.log"
    nice -n 8 ffmpeg -v error -y -i "$from" -map 0:v -c:v libx265 -preset medium -b:v "$rate" -pix_fmt yuv420p -x265-params "pass=1:$x" -an -f null /dev/null
    nice -n 8 ffmpeg -v error -y -i "$from" -c:v libx265 -preset medium -b:v "$rate" -pix_fmt yuv420p -tag:v hvc1 -x265-params "pass=2:$x" \
        -color_primaries bt709 -color_trc bt709 -colorspace bt709 -af "$PRESS" -c:a aac_at -b:a "$SOUND" -movflags +faststart "$to"
    rm -r "$log"
    local size like top
    size=$(stat -f %z "$to")
    like=$(nice -n 8 ffmpeg -nostats -hide_banner -i "$to" -i "$from" -lavfi "[0:v][1:v]ssim" -an -f null - 2>&1 | grep -o "All:[0-9.]*" | tail -1)
    top=$(nice -n 8 ffmpeg -nostats -hide_banner -i "$to" -vn -af ebur128=peak=true -f null - 2>&1 | awk '/Peak:/ {print $2}')
    echo "$1  ${size}바이트  ${sec}초  SSIM ${like}  가장 큰 소리 ${top}dB"
    [ "$size" -lt 10000000 ] || { echo "$1: 10MB 를 넘었습니다" >&2; return 1; }
}

for name in "$@"; do one "$name"; done
