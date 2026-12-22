"""찍어 둔 장면을 세로 영상(1080x1920) 한 편으로 묶습니다. 보통은 make.sh 가 부릅니다.

    uv run --no-project --with pillow --with numpy python tools/promo/short.py <장면 폴더> <배경음악> <출력.mp4>

컷은 음악의 박자에 맞춰 바뀝니다. 끝과 처음이 이어져 되풀이해 틀어도 음악이 끊기지 않습니다.
글과 순서는 CUTS 만 고치면 됩니다.
"""
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SHOTS, SONG, OUT = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
GAME = Path(__file__).resolve().parents[2] / "game"
FONT = str(GAME / "assets/fonts/Hahmlet-Variable.ttf")
W, H, FPS, RATE = 1080, 1920, 60, 48000
MUSIC = (42.71, 14.01)                              # 곡에서 쓸 자리(초)와 길이. 여덟 마디
GOLD, INK = "#f3d9b0", "#fff8ea"
# (장면, 길이(박), 시작할 장, 작은 글, 큰 글). 박을 모두 더하면 32(네 박자 여덟 마디). "title" 은 그림 위에 제목을 얹습니다
CUTS = [
    ("slam", 4, 7, "AI로 게임 만들기", "1일차"),
    ("early", 3, 150, "맨 처음엔", "이랬는데"),
    ("stairs", 4, 8, "하루 만에", "산이 생기고"),
    ("bridge", 3, 30, "", "개울도 건너고"),
    ("cave", 4, 48, "", "동굴도 찾고"),
    ("pickup", 2, 12, "", "약도 줍고"),
    ("bag", 4, 2, "", "가방도 열리고"),
    ("combo", 4, 104, "", "싸움까지 됩니다"),
    ("title", 4, 0, "2일차에 계속", "Blacksmith Return"),
]
CREDIT = "음악  Skye Cuillin  Kevin MacLeod (incompetech.com)  CC BY 4.0"
TEXT_Y = 330                                        # 쇼츠 화면의 버튼과 설명에 가리지 않는 자리


def font(size, weight):
    f = ImageFont.truetype(FONT, size)
    f.set_variation_by_axes([weight])
    return f


def words(lines):
    """[(글, 크기, 굵기, 색, 세로 자리)] 를 어두운 테두리와 그림자를 넣어 투명한 그림으로 만듭니다."""
    ink = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dark = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for text, size, weight, color, y in lines:
        if text:
            f = font(size, weight)
            assert f.getlength(text) < W - 80, f"글이 화면보다 깁니다: {text}"
            ImageDraw.Draw(dark).text((W / 2, y), text, font=f, fill=(12, 7, 10, 255), anchor="mm", stroke_width=max(4, size // 11), stroke_fill=(12, 7, 10, 255))
            ImageDraw.Draw(ink).text((W / 2, y), text, font=f, fill=color, anchor="mm")
    glow = dark.filter(ImageFilter.GaussianBlur(16))
    return Image.alpha_composite(Image.alpha_composite(glow, dark), ink)


def cover(image):
    """화면을 꽉 채우게 키웁니다. 도트는 정수배라 또렷합니다. 남는 높이는 아래를 버립니다."""
    s = max(W / image.width, H / image.height)
    a = image.resize((round(image.width * s), round(image.height * s)), Image.NEAREST if s == int(s) else Image.LANCZOS)
    x = (a.width - W) // 2
    return a.crop((x, 0, x + W, H))


def title_frame(i, n):
    """마지막 컷: 주인공의 그림이 천천히 다가오고, 아래가 어두워집니다."""
    s = 1.0 + 0.06 * i / n
    x, y = (W - W / s) / 2, (H - H / s) * 0.4
    a = BACK.crop((round(x), round(y), round(x + W / s), round(y + H / s))).resize((W, H), Image.LANCZOS)
    return Image.composite(a, Image.new("RGB", (W, H), "#0c0709"), SHADE)


BACK = cover(Image.open(GAME / "assets/ending/cut_now.png").convert("RGB"))
ramp = np.interp(np.arange(H), [0, 900, 1350, H], [235, 235, 70, 40]).astype(np.uint8)
SHADE = Image.fromarray(np.repeat(ramp[:, None], W, 1))

total = round(MUSIC[1] * FPS)
beats = sum(c[1] for c in CUTS)
edges = [round(total * sum(c[1] for c in CUTS[:i]) / beats) for i in range(len(CUTS) + 1)]


def audio(path, start, seconds):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(start), "-t", str(seconds), "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def draw(index):
    """컷 하나를 그려 소리 없는 영상 조각으로 만듭니다."""
    scene, _, first, small, big = CUTS[index]
    n = edges[index + 1] - edges[index]
    if scene == "title":
        text = words([(big, 104, 600, GOLD, 1330), (small, 58, 600, INK, 1460), (CREDIT, 27, 500, "#cbb79c", 1560)])
    elif index == 0:
        text = words([(small, 104, 700, INK, TEXT_Y), (big, 190, 800, GOLD, TEXT_Y + 170)])
    else:
        text = words([(small, 74, 700, INK, TEXT_Y - 14), (big, 116, 800, GOLD, TEXT_Y + 96)])
    frames = sorted((SHOTS / scene).glob("*.png"))
    assert scene == "title" or len(frames) >= first + n, f"{scene}: {len(frames)}장뿐입니다. {first + n}장이 필요합니다"
    part = f"{OUT}.{index}.mp4"
    video = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-threads", "2",
                              "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-c:v", "libx264", "-crf", "16", "-preset", "fast", "-pix_fmt", "yuv420p",
                              "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709", part], stdin=subprocess.PIPE)
    for i in range(n):
        image = title_frame(i, n) if scene == "title" else cover(Image.open(frames[first + i]).convert("RGB"))
        assert max(image.resize((9, 16)).convert("L").getdata()) > 12, f"{scene}: {first + i}번째 장이 검습니다. 다시 찍어야 합니다"
        t = min(1.0, (i + 1) / 7) if index else 1.0     # 글이 살짝 커졌다 제자리로 옵니다. 첫 장은 그대로 표지가 됩니다
        layer = text
        if t < 1.0:
            s = 1.0 + 0.16 * (1 - t) ** 2
            y = (TEXT_Y + 60 if scene != "title" else 1380) * (1 - 1 / s)
            layer = text.transform((W, H), Image.AFFINE, (1 / s, 0, (W - W / s) / 2, 0, 1 / s, y), Image.BILINEAR)
            layer.putalpha(layer.getchannel("A").point(lambda v: int(v * t)))
        image.paste(layer, (0, 0), layer)
        video.stdin.write(image.tobytes())
    video.stdin.close()
    assert video.wait() == 0
    return part


def mix():
    """배경음악 위에 장면마다 녹음된 게임 소리를 얹습니다."""
    sound = np.zeros((round(total / FPS * RATE), 2), np.float32)
    song = audio(SONG, *MUSIC)[:len(sound)]
    sound[:len(song)] += song * 0.62
    for (scene, _, first, _, _), a, b in zip(CUTS, edges, edges[1:]):
        if scene == "title":
            continue
        cut = audio(next((SHOTS / scene).glob("*.wav")), first / FPS, (b - a) / FPS)
        ease = min(len(cut), RATE // 25)
        cut[:ease // 8] *= np.linspace(0, 1, ease // 8)[:, None]
        cut[-ease:] *= np.linspace(1, 0, ease)[:, None]
        at = round(a / FPS * RATE)
        cut = cut[:len(sound) - at]
        sound[at:at + len(cut)] += cut * 0.85
    return sound


if __name__ == "__main__":
    with ProcessPoolExecutor(4) as pool:
        parts = list(pool.map(draw, range(len(CUTS))))
    listing = Path(OUT + ".txt")
    listing.write_text("".join(f"file '{Path(p).resolve()}'\n" for p in parts))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(listing), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-i", "-", "-map", "0:v", "-map", "1:a",
                    "-c:v", "copy", "-af", "alimiter=limit=0.89:level=false", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", OUT], input=mix().tobytes(), check=True)
    for p in [*parts, listing]:
        Path(p).unlink()
    print(f"{OUT}  {total / FPS:.2f}초")
