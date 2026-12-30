"""같은 가락을 두 번 들려주고 끝나는 곡을, 끊기지 않게 되풀이되는 ogg 로 자릅니다.

    uv run --no-project --with numpy --with soundfile python tools/sound/loop_repeat.py <원본> <출력.ogg> <한 바퀴의 길이(초, 대강)> <되돌아갈 자리(초, 대강)>

둘째 바퀴가 첫 바퀴와 똑같으므로, 되돌아갈 자리에서 꼭 한 바퀴 뒤에서 자르면 이음매가 들리지 않습니다. 정확한 자리는 이 도구가 찾아 적어 줍니다.
끝맺음이 있는 곡은 loop_bgm.py 를 씁니다.
"""
import subprocess
import sys

import numpy as np
import soundfile as sf

RATE = 44100
source, out = sys.argv[1:3]
turn, back = float(sys.argv[3]), float(sys.argv[4])
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", source, "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
song = np.frombuffer(raw, np.float32).reshape(-1, 2)
mono = song.mean(1)

# 되돌아갈 자리의 2초를 한 바퀴쯤 뒤에서 다시 찾습니다
near, room = int(back * RATE), int(0.4 * RATE)
piece = mono[near:near + 2 * RATE]
first = near + int(turn * RATE) - room
later = mono[first:first + len(piece) + 2 * room]
size = 1 << int(np.ceil(np.log2(len(piece) + len(later))))
match = np.fft.irfft(np.fft.rfft(later, size) * np.conj(np.fft.rfft(piece, size)), size)[:2 * room]
at = int(np.argmax(match))
same = later[at:at + len(piece)]
like = float((same * piece).sum() / np.sqrt((same ** 2).sum() * (piece ** 2).sum()))
turn = first + at - near
assert like > 0.98, f"한 바퀴 뒤가 똑같지 않습니다({like:.3f}). loop_bgm.py 를 쓰십시오"

near = min(range(near, near + int(1.6 * RATE), 200), key=lambda i: np.abs(mono[i - 1500:i + 1500]).mean())      # 가까이에서 가장 조용한 순간
end, soft = near + turn, int(0.06 * RATE)
loop = song[:end].copy()
ease = np.linspace(0, 1, soft)[:, None]
loop[-soft:] = loop[-soft:] * (1 - ease) + song[near - soft:near] * ease
most = float(np.abs(loop).max())
loop /= max(most, 1.0)                                 # mp3 를 풀면 1 을 조금 넘는 점이 생깁니다. 그 점만 잘리지 않게 통째로 줄입니다
print("한 바퀴 %.4f초(닮음 %.4f), 길이 %.2f초, 되돌아갈 자리 %.4f초, 최고 %.3f" % (turn / RATE, like, end / RATE, near / RATE, most))
with sf.SoundFile(out, "w", RATE, 2, format="OGG", subtype="VORBIS", compression_level=0.35) as file:
    for i in range(0, end, RATE):                      # 한꺼번에 쓰면 긴 곡에서 멈추는 일이 있어 1초씩 씁니다
        file.write(np.clip(loop[i:i + RATE], -1, 1))
