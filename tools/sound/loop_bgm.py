"""끝이 있는 곡을 끊기지 않게 되풀이되는 ogg 로 바꿉니다.

    uv run --no-project --with numpy --with soundfile python tools/sound/loop_bgm.py <원본> <출력.ogg> <시작 초> <끝 초> <겹칠 초> [dB]

파일의 앞은 곡 그대로이고, 맨 뒤에 "끝의 여운 + 곡의 처음"을 겹친 부분을 붙입니다.
게임은 끝까지 튼 뒤 <겹칠 초> 자리로 돌아갑니다. 그래서 처음 들을 때는 여운이 섞이지 않고, 되풀이될 때는 여운이 남은 채 처음이 이어집니다.
곡의 큰 자리에서 시작하고 끝나면 겹친 데가 1 을 넘어 찢어집니다(아래에 적히는 "최고"). 그럴 때는 맨 뒤에 -3 처럼 적어 전체를 그만큼(dB) 줄입니다.
"""
import subprocess
import sys

import numpy as np
import soundfile as sf

RATE = 44100
source, out = sys.argv[1:3]
start, end, lap = (round(float(x) * RATE) for x in sys.argv[3:6])
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", source, "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
song = np.frombuffer(raw, np.float32).reshape(-1, 2) * 10 ** (float(sys.argv[6]) / 20 if len(sys.argv) > 6 else 0)
body = song[start:end]
tail = np.zeros((lap, 2), np.float32)
rest = song[end:end + lap]
tail[:len(rest)] = rest
fade = np.linspace(1, 0, RATE)[:, None]
tail[-RATE:] *= fade                                   # 여운의 끝이 뚝 끊기지 않게
loop = np.concatenate([body, body[:lap] + tail])
print("길이 %.2f초, 되돌아갈 자리 %.2f초, 최고 %.2f" % (len(loop) / RATE, lap / RATE, np.abs(loop).max()))
print("이음매의 튐 %.4f (평소 이웃 차이의 최대 %.4f)" % (np.abs(loop[-1] - loop[lap]).max(), np.abs(np.diff(loop, axis=0)).max()))
with sf.SoundFile(out, "w", RATE, 2, format="OGG", subtype="VORBIS", compression_level=0.35) as file:
    for i in range(0, len(loop), RATE):                # 한꺼번에 쓰면 긴 곡에서 멈추는 일이 있어 1초씩 씁니다
        file.write(np.clip(loop[i:i + RATE], -1, 1))
