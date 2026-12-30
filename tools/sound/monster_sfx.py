"""길에서 만나는 몬스터(슬라임, 고블린)와 쏟아지는 금화의 효과음을 코드로 합성해 game/assets/sfx/*.ogg 로 씁니다. 외부 소리를 쓰지 않습니다.
밝고 익살스러운 소리입니다: 슬라임은 뽀잉·철퍽·뽁, 고블린은 키득거리는 높은 목소리입니다.

    ~/tools/ace-step/.venv/bin/python tools/sound/monster_sfx.py [이름...]
    ~/tools/ace-step/.venv/bin/python tools/sound/monster_sfx.py --all <이어 듣기.wav>
"""
import sys

import numpy as np
import soundfile as sf
from scipy import signal

from make_sfx import OUT, RATE, bandpass, env, finish, lowpass, noise, place, soft, sweep, t_of, whoosh

rng = np.random.default_rng(20261228)


# --- 재료 ---------------------------------------------------------------

def bend(points, seconds):
    """[(초, Hz), ...] 를 잇는 음높이의 사인파."""
    t = t_of(seconds)
    freq = np.interp(t, [p[0] for p in points], [p[1] for p in points])
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE)


def bubble(f0, f1, seconds):
    """물방울 하나. 음이 빠르게 올라가며 사라집니다."""
    return sweep(f0, f1, seconds, curve=0.7) * env(seconds, 0.004, seconds, curve=2.2)


def resonate(x, freq, width):
    b, a = signal.iirpeak(freq, freq / width, fs=RATE)
    return signal.lfilter(b, a, x)


def voice(points, seconds, formants, rough=0.0, breath=0.05):
    """목소리 흉내: 톱니파를 입 모양(formants: [Hz, 폭, 세기])으로 거릅니다. rough 는 쉰 정도, breath 는 숨소리의 세기."""
    t = t_of(seconds)
    freq = np.interp(t, [p[0] for p in points], [p[1] for p in points])
    freq = freq * (1 + rough * lowpass(rng.uniform(-1, 1, len(t)), 90) * 6)
    phase = np.cumsum(freq) / RATE
    source = 2 * (phase % 1.0) - 1 + breath * rng.uniform(-1, 1, len(t))
    out = sum(gain * resonate(source, f, w) for f, w, gain in formants)
    return out / max(1e-6, np.max(np.abs(out)))


EE = [(420, 120, 0.7), (2500, 260, 1.0), (3300, 320, 0.7)]      # "이"
AH = [(850, 160, 1.0), (1500, 200, 0.8), (3000, 320, 0.5)]      # "아"
EH = [(620, 140, 0.9), (2050, 220, 1.0), (3000, 320, 0.6)]      # "에"


def squish(seconds, low, high, seed_env):
    """질척한 소리: 낮게 깎은 잡음을 잘게 끊습니다."""
    n = bandpass(noise(seconds), low, high)
    t = t_of(seconds)
    wet = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, seconds], [34, 16])) / RATE)
    return n * wet * seed_env


def ping(freq, seconds, bright=1.0):
    """동전 하나의 쟁그랑. 배음이 어긋나 쇳소리가 납니다."""
    t = t_of(seconds)
    out = np.zeros_like(t)
    for k, amp, drop in ((1.0, 1.0, 16), (2.76, 0.6 * bright, 22), (4.1, 0.35 * bright, 30), (5.43, 0.25 * bright, 38)):
        if freq * k < RATE * 0.45:
            out += amp * np.sin(2 * np.pi * freq * k * t + rng.uniform(0, 6)) * np.exp(-t * drop)
    return out * np.clip(t / 0.0015, 0, 1)


# --- 슬라임 --------------------------------------------------------------

def slime_hop():
    s = 0.16
    x = bend([(0, 190), (0.05, 300), (0.11, 430), (s, 380)], s) * env(s, 0.006, 0.15, curve=2.0)
    return finish(x + squish(s, 200, 900, env(s, 0.002, 0.06)) * 0.5, 0.45)


def slime_squash():
    s = 0.34
    x = bend([(0, 330), (0.12, 210), (s, 150)], s) * env(s, 0.02, 0.3, curve=1.6) * (0.75 + 0.25 * np.sin(2 * np.pi * 19 * t_of(s)))
    return finish(x * 0.8 + squish(s, 160, 1100, env(s, 0.03, 0.3)) * 1.2, 0.5)


def slime_leap():
    s = 0.36
    t = t_of(s)
    wob = 1 + 0.10 * np.sin(2 * np.pi * 17 * t) * np.clip(t / 0.08, 0, 1)
    freq = np.interp(t, [0, 0.10, 0.22, s], [170, 520, 760, 690]) * wob
    x = np.sin(2 * np.pi * np.cumsum(freq) / RATE) + 0.25 * np.sin(4 * np.pi * np.cumsum(freq) / RATE)
    return finish(x * env(s, 0.006, 0.34, curve=1.7), 0.6)


def slime_land():
    s = 0.42
    out = sweep(150, 52, s, curve=0.5) * env(s, 0.002, 0.22, curve=2.4) * 1.1
    out += soft(noise(s), 1500, 2) * env(s, 0.001, 0.12, curve=2.6) * 2.6
    out += squish(s, 250, 1700, env(s, 0.004, 0.3, curve=2.2)) * 1.1
    for at, f in ((0.09, 420), (0.15, 610), (0.20, 520), (0.27, 760)):
        out = place(out, bubble(f, f * 1.7, 0.06) * 0.35, at)
    return finish(out, 0.75)


def slime_split():
    s = 0.46
    out = np.zeros(int(RATE * s))
    out = place(out, soft(noise(0.10), 3800, 1) * env(0.10, 0.001, 0.09, curve=2.0) * 1.3, 0.0)
    out = place(out, squish(0.22, 300, 2400, env(0.22, 0.002, 0.2, curve=1.8)) * 1.6, 0.01)
    out = place(out, bend([(0, 260), (0.05, 520), (0.13, 640)], 0.13) * env(0.13, 0.004, 0.12) * 0.75, 0.10)
    out = place(out, bend([(0, 340), (0.05, 700), (0.13, 860)], 0.13) * env(0.13, 0.004, 0.12) * 0.75, 0.21)
    return finish(out, 0.7)


def slime_hurt():
    s = 0.24
    x = voice([(0, 620), (0.05, 900), (s, 560)], s, EE, breath=0.02) * env(s, 0.006, 0.2, curve=1.8)
    return finish(soft(x, 3200, 1) * 0.7 + squish(s, 250, 1500, env(s, 0.002, 0.16)) * 0.9, 0.55)


def slime_swell():
    s = 0.36
    t = t_of(s)
    freq = np.interp(t, [0, s], [190, 780]) ** 1.0
    rub = signal.sawtooth(2 * np.pi * np.cumsum(freq) / RATE) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, s], [26, 60])) / RATE)))
    out = soft(rub, np.interp(t, [0, s], [900, 2600]), 2) * np.interp(t, [0, 0.05, s], [0, 0.6, 1.0])
    return finish(out, 0.5)


def slime_burst():
    s = 0.62
    out = np.zeros(int(RATE * s))
    out = place(out, sweep(620, 90, 0.09, curve=0.4) * env(0.09, 0.0008, 0.085, curve=2.2) * 1.6, 0.0)
    out = place(out, noise(0.03) * env(0.03, 0.0005, 0.028) * 1.2, 0.0)
    out = place(out, soft(noise(0.26), 2600, 2) * env(0.26, 0.002, 0.24, curve=2.6) * 2.2, 0.005)
    out = place(out, sweep(120, 46, 0.3, curve=0.6) * env(0.3, 0.002, 0.26, curve=2.0) * 0.9, 0.0)
    for i, at in enumerate((0.13, 0.19, 0.24, 0.30, 0.35, 0.42, 0.50)):
        f = rng.uniform(560, 1250)
        out = place(out, bubble(f, f * 1.8, 0.055) * (0.5 - 0.045 * i), at)
    return finish(out, 0.85)


def slime_pop():
    s = 0.16
    out = sweep(900, 240, s, curve=0.5) * env(s, 0.001, 0.09, curve=2.4)
    out = place(out, soft(noise(0.05), 3000, 1) * env(0.05, 0.001, 0.045) * 0.9, 0.0)
    out = place(out, bubble(700, 1400, 0.06) * 0.5, 0.07)
    return finish(out, 0.6)


# --- 고블린 --------------------------------------------------------------

def goblin_giggle():
    """키키키킥. 짧은 숨이 다섯 번, 끝에서 조금 내려옵니다."""
    out = np.zeros(int(RATE * 0.78))
    for i, (at, f) in enumerate(((0.0, 560), (0.115, 640), (0.225, 620), (0.335, 690), (0.45, 600))):
        s = 0.085 if i < 4 else 0.20
        part = voice([(0, f), (s * 0.3, f * 1.16), (s, f * (0.94 if i < 4 else 0.72))], s, EE, rough=0.02, breath=0.12) * env(s, 0.008, s * 0.95, curve=1.5)
        k = bandpass(noise(0.018), 1800, 5200) * env(0.018, 0.001, 0.016) * 0.9      # "ㅋ"
        out = place(out, part * (0.8 + 0.05 * i), at + 0.012)
        out = place(out, k, at)
    return finish(out, 0.55)


def goblin_laughs():
    """고블린 셋이 함께 낄낄댑니다. 끝과 처음이 이어져 되풀이되고(Sound.loop), 늘 누군가는 웃고 있어 어디에서 끊어도 웃다가 뚝 그친 것이 됩니다. 셋은 목소리의 높이와 웃는 빠르기가 다릅니다."""
    dice = np.random.default_rng(12)      # 다른 소리를 만드는 순서에 따라 달라지지 않게 따로 굴립니다
    seconds = 5.2
    out = np.zeros(int(RATE * seconds))

    def ring(part, at):      # 끝을 넘는 소리는 처음으로 돌아가 이어집니다
        spots = (int(RATE * at) + np.arange(len(part))) % len(out)
        np.add.at(out, spots, part)

    for pitch, pace, vowel, first, loud in ((1.0, 0.112, EE, 0.0, 1.0), (0.80, 0.132, EH, 0.5, 0.85), (1.24, 0.098, EE, 0.28, 0.8)):
        at = first
        while at < first + seconds - 0.55:
            count = int(dice.integers(5, 9))
            count = min(count, int((first + seconds - at - 0.12) / pace))
            top = 590 * pitch * dice.uniform(0.95, 1.08)
            for i in range(count):
                last = i == count - 1
                s = 0.17 if last else pace * 0.76
                f = top * (1.0 + 0.13 * np.sin(np.pi * i / max(count - 1, 1))) * dice.uniform(0.97, 1.03)
                part = voice([(0, f), (s * 0.3, f * 1.15), (s, f * (0.74 if last else 0.95))], s, vowel, rough=0.02, breath=0.12) * env(s, 0.008, s * 0.95, curve=1.5)
                ring(part * loud * dice.uniform(0.75, 1.0), at + 0.011)
                ring(bandpass(noise(0.016), 1800, 5200) * env(0.016, 0.001, 0.014) * 0.7 * loud, at)      # "ㅋ"
                at += pace * dice.uniform(0.93, 1.09)
            gasp = 0.13
            ring(bandpass(noise(gasp), 1400, 4200) * env(gasp, 0.05, 0.08) * 0.10 * loud, at + 0.05)      # 숨을 들이켭니다
            at += dice.uniform(0.16, 0.30)
    return (out / np.max(np.abs(out)) * 0.55).astype(np.float32)      # finish 는 끝을 줄여, 되풀이할 때 이음매가 들립니다


def goblin_yelp():
    s = 0.30
    x = voice([(0, 640), (0.05, 1020), (0.12, 980), (s, 520)], s, AH, rough=0.03, breath=0.08) * env(s, 0.006, 0.27, curve=1.7)
    return finish(x, 0.6)


def goblin_dash():
    s = 0.26
    x = whoosh(s, 900, 3600, 0.34, 0.15)
    return finish(x + 0.18 * voice([(0, 520), (s, 760)], s, EH, breath=0.3) * env(s, 0.02, 0.2), 0.5)


def goblin_hop():
    s = 0.18
    x = bend([(0, 260), (0.06, 460), (s, 560)], s) * env(s, 0.005, 0.16, curve=2.0)
    return finish(x * 0.8 + bandpass(noise(s), 400, 1600) * env(s, 0.002, 0.07) * 0.5, 0.45)


def snatch():
    s = 0.42
    out = whoosh(s, 1200, 5200, 0.18, 0.09) * 1.2
    for at, f in ((0.07, 2300), (0.11, 2900), (0.16, 2550)):
        out = place(out, ping(f, 0.22) * 0.5, at)
    out = place(out, bandpass(noise(0.05), 500, 2400) * env(0.05, 0.001, 0.045) * 0.8, 0.06)
    return finish(out, 0.6)


def coins():
    out = np.zeros(int(RATE * 0.95))
    at = 0.0
    for i in range(17):
        out = place(out, ping(rng.uniform(1900, 3900), 0.24, 0.9) * rng.uniform(0.35, 0.8) * (1.0 - 0.035 * i), at)
        at += rng.uniform(0.012, 0.05) * (1 + i * 0.05)
    return finish(out, 0.6)


def coin():
    s = 0.26
    out = np.zeros(int(RATE * s))
    out = place(out, ping(2637, 0.12) * 0.7, 0.0)
    out = place(out, ping(3520, 0.2), 0.045)
    return finish(out, 0.5)


def sling_pull():
    """고무줄이 삐걱이며 늘어납니다."""
    s = 0.62
    t = t_of(s)
    rate = np.interp(t, [0, s], [26, 74])
    tick = np.diff(np.floor(np.cumsum(rate) / RATE), prepend=0) > 0
    out = signal.lfilter(*signal.iirpeak(900, 5, fs=RATE), tick.astype(float)) + 0.6 * signal.lfilter(*signal.iirpeak(1900, 7, fs=RATE), tick.astype(float))
    out = out / np.max(np.abs(out)) * np.interp(t, [0, 0.1, s], [0.2, 0.6, 1.0])
    out += 0.25 * bend([(0, 210), (s, 430)], s) * np.interp(t, [0, s], [0.1, 0.7])
    return finish(out * env(s, 0.02, 0.12, hold=s - 0.15, curve=1.2), 0.42)


def sling_shot():
    s = 0.34
    t = t_of(s)
    freq = np.interp(t, [0, 0.03, s], [620, 330, 250])
    twang = signal.sawtooth(2 * np.pi * np.cumsum(freq * (1 + 0.05 * np.sin(2 * np.pi * 38 * t))) / RATE, 0.5) * env(s, 0.001, 0.2, curve=2.2)
    out = soft(twang, 2400, 1) + bandpass(noise(s), 1500, 6000) * env(s, 0.001, 0.03) * 1.4
    return finish(out + whoosh(s, 1400, 4200, 0.3, 0.13) * 0.8, 0.6)


def pebble_hit():
    s = 0.14
    out = bandpass(noise(s), 900, 5200) * env(s, 0.0006, 0.022) * 1.6
    out += (np.sin(2 * np.pi * 1750 * t_of(s)) + 0.6 * np.sin(2 * np.pi * 2830 * t_of(s))) * env(s, 0.0006, 0.06, curve=2.8) * 0.8
    out += sweep(260, 120, s) * env(s, 0.001, 0.06) * 0.7
    return finish(out, 0.55)


def sack_drop():
    s = 0.62
    out = sweep(170, 66, s, curve=0.5) * env(s, 0.002, 0.16, curve=2.2) * 1.2 + soft(noise(s), 900, 2) * env(s, 0.002, 0.13, curve=2.2) * 2.0
    for i in range(8):
        out = place(out, ping(rng.uniform(2000, 3600), 0.2) * rng.uniform(0.18, 0.42), 0.03 + rng.uniform(0, 0.22))
    return finish(out, 0.65)


def trip():
    """발에 걸려 붕 뜹니다: 정강이에 톡 걸리고, 휘파람처럼 올라갔다가 떨어집니다."""
    s = 0.44
    out = np.zeros(int(RATE * s))
    out = place(out, sweep(330, 170, 0.06, curve=0.5) * env(0.06, 0.0008, 0.055, curve=2.0) * 1.1, 0.0)
    out = place(out, bandpass(noise(0.03), 700, 3200) * env(0.03, 0.0006, 0.025) * 1.2, 0.0)
    t = t_of(0.38)
    freq = np.interp(t, [0, 0.13, 0.38], [620, 1480, 520]) * (1 + 0.02 * np.sin(2 * np.pi * 24 * t))
    whistle = np.sin(2 * np.pi * np.cumsum(freq) / RATE) + 0.16 * np.sin(4 * np.pi * np.cumsum(freq) / RATE)
    out = place(out, (whistle * 0.6 + bandpass(noise(0.38), 1200, 4200) * 0.10) * env(0.38, 0.02, 0.34, curve=1.3), 0.05)
    return finish(out, 0.55)


SOUNDS = {f.__name__: f for f in (
    slime_hop, slime_squash, slime_leap, slime_land, slime_split, slime_hurt, slime_swell, slime_burst, slime_pop,
    goblin_giggle, goblin_laughs, goblin_yelp, goblin_dash, goblin_hop, snatch, coins, coin, sling_pull, sling_shot, pebble_hit, sack_drop, trip)}


def main(args):
    if args[:1] == ["--all"]:
        line = [np.zeros(int(RATE * 0.3))]
        for name in SOUNDS:
            line += [sf.read(OUT / f"{name}.ogg")[0], np.zeros(int(RATE * 0.45))]
        sf.write(args[1], np.concatenate(line), RATE)
        return
    for name in args or SOUNDS:
        x = SOUNDS[name]()
        sf.write(OUT / f"{name}.ogg", x, RATE, format="OGG", subtype="VORBIS")
        rms = 20 * np.log10(np.sqrt(np.mean(x**2)) + 1e-9)
        spec = np.abs(np.fft.rfft(x)) ** 2
        mid = np.fft.rfftfreq(len(x), 1 / RATE)[np.searchsorted(np.cumsum(spec), spec.sum() / 2)]
        print(f"{name:15s} {len(x) / RATE:.2f}s  크기 {rms:6.1f}dB  소리의 가운데 {mid:5.0f}Hz")


if __name__ == "__main__":
    main(sys.argv[1:])
