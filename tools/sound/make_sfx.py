"""효과음을 코드로 합성해 game/assets/sfx/*.ogg 로 씁니다. 외부 소리를 쓰지 않습니다(동유의 도구를 옮겨 고침).

    ~/tools/ace-step/.venv/bin/python tools/sound/make_sfx.py [이름...]
"""
import sys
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


def swing(low, high, s=0.22):
    ring = tone(2350, s, (1.0, 0.4), detune=0.002) * env(s, 0.05, 0.15) * 0.06
    return finish(whoosh(s, low, high) + ring, 0.6)


def swing_heavy():
    s = 0.5
    return finish(whoosh(s, 380, 1900, 0.5, 0.17) + sweep(150, 60, s) * bell(s, 0.55, 0.15) * 0.3, 0.75)


def hit():
    s = 0.2
    thud = sweep(220, 90, s, curve=0.6) * env(s, 0.001, 0.14, curve=3) * 0.4
    smack = soft(noise(s), 2600, 2)
    smack = (smack - soft(smack, 450, 2)) * env(s, 0.0005, 0.05, curve=2.5) * 3.0
    return finish(thud + smack, 0.8)


def hit_heavy():
    s = 0.6
    boom = sweep(130, 34, s, curve=0.5) * env(s, 0.001, 0.5, curve=2.4)
    crack = soft(noise(s), 3600, 2) * env(s, 0.0005, 0.09, curve=2.5) * 2.6
    ring = tone(1180, s, (1.0, 0.5, 0.3), detune=0.004) * env(s, 0.001, 0.35, curve=3) * 0.1
    return finish(np.tanh((boom + crack) * 1.6) + ring, 0.95)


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


def bow_shot():
    s = 0.3
    t = t_of(s)
    phase = 2 * np.pi * np.cumsum(190 * (1 + 0.6 * np.exp(-t * 40))) / RATE
    string = sum(np.sin(phase * n) * 0.7**n for n in range(1, 6))
    total = soft(string, 1800, 2) * env(s, 0.001, 0.28, curve=3)
    place(total, bandpass(noise(0.18), 900, 3200) * bell(0.18, 0.35, 0.18) * 0.6, 0.02)
    return finish(total, 0.7)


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


SOUNDS = {
    "swing1": lambda: swing(700, 3200), "swing2": lambda: swing(900, 3700), "swing3": lambda: swing(600, 2900, 0.3),
    "swing_heavy": swing_heavy, "hit": hit, "hit_heavy": hit_heavy, "roll": roll, "hurt": hurt, "fall": fall,
    "warn": warn, "bow_draw": bow_draw, "bow_shot": bow_shot, "gate": gate, "potion": potion,
}


def main(names):
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names or SOUNDS:
        samples = SOUNDS[name]()
        path = OUT / f"{name}.ogg"
        sf.write(path, samples, RATE, format="OGG", subtype="VORBIS", compression_level=0.6)
        print(f"{path.name}: {len(samples) / RATE:.2f}s, {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main(sys.argv[1:])
