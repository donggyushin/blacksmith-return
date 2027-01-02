"""효과음을 코드로 합성해 game/assets/sfx/*.ogg 로 씁니다. 외부 소리를 쓰지 않습니다(동유의 도구를 옮겨 고침).
녹음한 소리(bow_shot, swing1~3, swing_heavy, hit, hit_heavy)는 여기서 만들지 않습니다. 출처는 game/assets/sfx/SOURCES.md 에 있습니다.

    ~/tools/ace-step/.venv/bin/python tools/sound/make_sfx.py [이름...]
"""
import sys
from functools import partial
from pathlib import Path

import numpy as np
import soundfile as sf

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "game" / "assets" / "sfx"
rng = np.random.default_rng(20261216)


# --- 재료 ---------------------------------------------------------------

def t_of(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def sweep(f0, f1, seconds, curve=1.0):
    """f0 에서 f1 로 미끄러지는 사인파. curve>1 이면 끝에서 빨리 바뀝니다."""
    t = t_of(seconds)
    x = (t / seconds) ** curve
    freq = f0 + (f1 - f0) * x
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE)


def tone(freq, seconds, harmonics=(1.0,), detune=0.0):
    t = t_of(seconds)
    out = np.zeros_like(t)
    for n, amp in enumerate(harmonics, start=1):
        out += amp * np.sin(2 * np.pi * freq * n * (1 + detune * (n - 1)) * t)
    return out / max(1.0, sum(harmonics))


def noise(seconds):
    return rng.uniform(-1, 1, int(RATE * seconds))


def lowpass(x, cutoff):
    """한 극 저역 필터. cutoff 는 숫자 또는 샘플마다의 배열(Hz)."""
    cutoff = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    a = 1 - np.exp(-2 * np.pi * cutoff / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def bandpass(x, low, high):
    return lowpass(x, high) - lowpass(x, low)


def env(seconds, attack, release, hold=0.0, curve=2.0):
    """올라갔다(attack) 머물렀다(hold) 지수 모양으로 사라지는(release) 포락선."""
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    e = np.ones(n)
    if attack > 0:
        e = np.where(t < attack, t / attack, e)
    start = attack + hold
    fade = np.clip((t - start) / max(release, 1e-6), 0, 1)
    e = e * (1 - fade) ** curve
    return e


def bell(seconds, peak=0.5, width=0.25):
    t = t_of(seconds) / seconds
    return np.exp(-((t - peak) ** 2) / (2 * width**2))


def place(total, part, at):
    """part 를 total 의 at 초 자리에 더합니다."""
    i = int(RATE * at)
    end = min(len(total), i + len(part))
    total[i:end] += part[: end - i]
    return total


def chime(freq, seconds, bright=1.0):
    """종소리 같은 맑은 음. 배음이 빨리 사라집니다."""
    t = t_of(seconds)
    out = np.sin(2 * np.pi * freq * t) * np.exp(-t * 3.5)
    out += 0.35 * bright * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t * 7)
    out += 0.18 * bright * np.sin(2 * np.pi * freq * 3.01 * t) * np.exp(-t * 11)
    attack = np.clip(t / 0.004, 0, 1)
    return out * attack


def note(name):
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    base = names[name[0]]
    rest = name[1:]
    if rest.startswith("#"):
        base += 1
        rest = rest[1:]
    elif rest.startswith("b"):
        base -= 1
        rest = rest[1:]
    octave = int(rest)
    return 440.0 * 2 ** ((base + (octave - 4) * 12) / 12)


def finish(x, peak=0.8):
    x = x - np.mean(x)
    top = np.max(np.abs(x))
    if top > 0:
        x = x / top * peak
    fade = min(len(x), int(RATE * 0.01))
    x[-fade:] *= np.linspace(1, 0, fade)
    return x.astype(np.float32)


# --- 소리 ---------------------------------------------------------------
def soft(x, cutoff, passes=3):
    """한 극 저역 필터를 여러 번 겹쳐 높은 소리를 더 깊게 깎습니다."""
    for _ in range(passes):
        x = lowpass(x, cutoff)
    return x


def whoosh(s, low, high, peak=0.42, width=0.18):
    n = noise(s)
    return (lowpass(n, low + high * bell(s, peak, 0.2)) - lowpass(n, low * 0.45)) * bell(s, peak, width)


def roll():
    s = 0.26
    cloth = bandpass(noise(s), 300, 1200) * env(s, 0.005, 0.16) * 0.4
    return finish(whoosh(s, 700, 2600, 0.35, 0.16) + cloth, 0.5)


def hurt():
    s = 0.26
    thud = sweep(210, 70, s, curve=0.6) * env(s, 0.002, 0.2, curve=3)
    return finish(thud + lowpass(noise(s), 1800) * env(s, 0.001, 0.07) * 0.8, 0.85)


def fall():
    s = 0.4
    thud = sweep(110, 45, s, curve=0.6) * env(s, 0.002, 0.3, curve=3)
    return finish(thud + lowpass(noise(s), 700) * env(s, 0.002, 0.2) * 1.2, 0.7)


def warn():
    """도적이 칼을 치켜드는 짧은 쇳소리. 보지 않아도 공격이 오는 것을 압니다."""
    s = 0.22
    return finish(tone(1750, s, (1.0, 0.5, 0.25), detune=0.01) * env(s, 0.03, 0.18, curve=2.5)
                  + bandpass(noise(s), 2500, 6000) * bell(s, 0.3, 0.2) * 0.25, 0.4)


def bow_draw():
    s = 0.5
    creak = np.sign(sweep(38, 70, s)) * bell(s, 0.6, 0.25)
    return finish(bandpass(creak * (0.6 + 0.4 * noise(s)), 250, 1500), 0.35)


def gate():
    s = 1.1
    total = lowpass(noise(s), 420) * bell(s, 0.4, 0.25) * 1.4
    creak = bandpass(np.sign(sweep(46, 30, s)), 200, 1100) * bell(s, 0.4, 0.2) * 0.3
    total = total + creak
    place(total, sweep(100, 38, 0.4) * env(0.4, 0.002, 0.35, curve=2) * 1.2, 0.65)
    return finish(total, 0.8)


def potion():
    s = 0.6
    total = np.zeros(int(RATE * s))
    for i, f in enumerate((523, 659, 784)):
        place(total, chime(f, 0.4, 0.6) * 0.5, i * 0.07)
    return finish(total, 0.5)


# --- 하늘 나룻배 -----------------------------------------------------------
def boing():
    """슬라임이 한 번 튀는 말랑한 소리."""
    s = 0.24
    t = t_of(s)
    freq = 170 + 330 * np.clip(t / 0.10, 0, 1) ** 0.7 + 26 * np.sin(2 * np.pi * 19 * t)
    body = np.sin(2 * np.pi * np.cumsum(freq) / RATE)
    return finish(body * env(s, 0.004, 0.2, curve=2.2) + bandpass(noise(s), 300, 900) * env(s, 0.001, 0.03) * 0.3, 0.5)


def lamp():
    """등불 하나가 켜지는 맑은 소리."""
    s = 0.7
    total = place(np.zeros(int(RATE * s)), chime(note("B5"), 0.6, 0.8) * 0.7, 0.03)
    place(total, chime(note("F#6"), 0.55, 0.5) * 0.35, 0.09)
    return finish(total + bandpass(noise(s), 900, 3200) * env(s, 0.004, 0.06) * 0.25, 0.5)


def pot_clang():
    """쇠냄비가 쨍 하고 울리는 소리. 음이 서로 어긋나야 쇠로 들립니다."""
    s = 1.1
    t = t_of(s)
    total = np.zeros_like(t)
    for ratio, amp, fade in ((1.0, 1.0, 4.0), (1.48, 0.8, 5.5), (2.11, 0.6, 7.0), (2.57, 0.5, 9.0), (3.43, 0.35, 12.0), (4.62, 0.25, 16.0)):
        total += amp * np.sin(2 * np.pi * 540 * ratio * t) * np.exp(-t * fade)
    return finish(total * np.clip(t / 0.001, 0, 1) + bandpass(noise(s), 1200, 6000) * env(s, 0.0005, 0.03) * 1.4, 0.75)


def boat_rise():
    """등불 셋이 다 켜져 배가 떠오르는 소리. 낮은 울림이 올라가고 그 위로 작은 종이 흩어집니다."""
    s = 1.9
    hum = sum(sweep(f, f * 1.5, s, 1.4) * a for f, a in ((110, 0.6), (165, 0.4), (220, 0.3)))
    total = hum * bell(s, 0.5, 0.26) * (0.85 + 0.15 * np.sin(2 * np.pi * 6 * t_of(s)))
    total += bandpass(noise(s), 500, 2200) * bell(s, 0.55, 0.2) * 0.25
    for i, name in enumerate(("E5", "B5", "E6", "G#6", "B6")):
        place(total, chime(note(name), 0.8, 0.6) * 0.32, 0.15 + i * 0.13)
    return finish(total, 0.6)


def boat_fright():
    """배가 놀라 우뚝 서는 소리."""
    s = 0.6
    t = t_of(s)
    freq = 420 - 230 * (t / s) ** 0.6 + 34 * np.sin(2 * np.pi * 17 * t)
    wail = np.sin(2 * np.pi * np.cumsum(freq) / RATE) + 0.4 * np.sin(2 * np.pi * np.cumsum(freq * 2.0) / RATE)
    creak = bandpass(np.sign(sweep(62, 40, s)), 250, 1300) * bell(s, 0.3, 0.2) * 0.35
    return finish(wail * env(s, 0.008, 0.55, curve=1.6) + creak, 0.55)


def wind_hush():
    """숨을 죽인 사이로 지나가는 골짜기의 바람. 되풀이해 틉니다(Sound.loop). 뒤의 1초를 앞에 겹쳐 이음매가 들리지 않습니다."""
    s, over = 6.0, 1.0
    t = t_of(s + over)
    swell = 0.55 + 0.45 * np.sin(2 * np.pi * t / s - 1.2) ** 2      # 여섯 초에 두 번 불었다 잦아듭니다
    x = noise(s + over)
    low = (soft(x, 260 + 420 * swell, 2) - soft(x, 120, 2)) * swell
    whistle = (soft(x, 900 + 500 * swell, 2) - soft(x, 620 + 300 * swell, 2)) * swell ** 3 * 0.8
    total, n = low + whistle, int(RATE * over)
    fade = np.linspace(0, 1, n)
    out = total[: int(RATE * s)].copy()
    out[:n] = out[:n] * np.sqrt(fade) + total[-n:] * np.sqrt(1 - fade)
    out -= np.mean(out)
    return (out / np.max(np.abs(out)) * 0.6).astype(np.float32)      # finish 는 끝을 작게 줄여 되풀이할 때 끊깁니다


ICE_NOTES = ("D6", "A6", "F#6", "B5", "E6", "A5")      # 이때 흐르는 곡(with_these_hands)이 D 장조라, 그 조에서 어느 둘이 겹쳐도 거슬리지 않는 다섯 음만 씁니다


def ice_light(name):
    """멀리 얼음 위에서 불빛 하나가 켜지는 소리. 유리잔을 살짝 울린 듯한 여린 음이 얼음판에 두 번 되울립니다."""
    s = 2.4
    t = t_of(s)
    ring = sum(a * np.sin(2 * np.pi * note(name) * ratio * t) * np.exp(-t * fade) for ratio, a, fade in ((1.0, 1.0, 2.6), (1.003, 0.35, 2.2), (2.0, 0.16, 6.0), (2.76, 0.07, 9.0)))
    ring *= np.clip(t / 0.012, 0, 1)
    total = ring.copy()
    for at, amp, cutoff in ((0.31, 0.34, 2600), (0.67, 0.17, 1700)):
        place(total, lowpass(ring, cutoff) * amp, at)
    return finish(total * np.clip((s - t) / 0.5, 0, 1), 0.5)


SOUNDS = {
    "roll": roll, "hurt": hurt, "fall": fall,
    "warn": warn, "bow_draw": bow_draw, "gate": gate, "potion": potion,
    "boing": boing, "lamp": lamp, "pot_clang": pot_clang, "boat_rise": boat_rise, "boat_fright": boat_fright,
    "wind_hush": wind_hush,
} | {f"ice_light_{i}": partial(ice_light, name) for i, name in enumerate(ICE_NOTES)}


def main(names):
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names or SOUNDS:
        samples = SOUNDS[name]()
        path = OUT / f"{name}.ogg"
        sf.write(path, samples, RATE, format="OGG", subtype="VORBIS", compression_level=0.6)
        print(f"{path.name}: {len(samples) / RATE:.2f}s, {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main(sys.argv[1:])
