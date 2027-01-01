#!/bin/zsh
# 한 장만 번쩍이는 순간이 있는지 찾습니다. 빛이나 하늘빛이 바뀌는 장면을 새로 만들었을 때 한 번 돌립니다.
#   ./game/tests/flash.sh --map=first_snow --both --first_snow --from=tree --until=tree
# 그 장면을 영상으로 찍어(1초에 60장) 장마다 밝기를 재고, 앞뒤 장과 다른 한 장을 적습니다. 눈가루가 튀거나 화면이 흔들려도 1~2 쯤은 다르고, 잘못 그려진 장은 10 이 넘습니다.
cd "$(dirname "$0")/../.."
film=$(mktemp -d)
./game/tests/godot.sh --behind --path game --fixed-fps 60 --write-movie "$film/film.avi" -- "$@" > "$film/log.txt" 2>&1
grep -E "[A-Z_]+ (OK|FAIL)" "$film/log.txt" | tail -1
ffmpeg -v error -i "$film/film.avi" -vf "crop=iw:ih*0.78:0:ih*0.11,scale=160:-2,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=$film/luma.txt" -f null -
python3 -I - "$film/luma.txt" <<'PY'
import re, sys
v = [float(x) for x in re.findall(r"YAVG=([\d.]+)", open(sys.argv[1]).read())]
odd = [(abs(v[i] - (v[i - 1] + v[i + 1]) / 2), i) for i in range(1, len(v) - 1)]
odd = sorted([one for one in odd if one[0] > 1.5 and abs(v[one[1] - 1] - v[one[1] + 1]) < one[0]], reverse=True)
print(f"{len(v)}장 가운데 앞뒤와 밝기가 다른 한 장: {len(odd)}")
for much, i in odd[:8]:
    print(f"  {i / 60:.2f}초: {v[i - 1]:.1f} → {v[i]:.1f} → {v[i + 1]:.1f}")
sys.exit(1 if odd and odd[0][0] > 6.0 else 0)
PY
bad=$?
rm -f "$film"/film.avi "$film"/log.txt "$film"/luma.txt && rmdir "$film"
exit $bad
