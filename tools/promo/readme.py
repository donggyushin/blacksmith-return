"""README.md 의 그림을 만듭니다: 제목을 얹은 배너, 장의 머리띠, 사람 카드, 길의 그림, 내려받기 단추, 게임 화면의 움직이는 그림. 모두 docs/readme/ 에 넣습니다.

  uv run -q --no-project --with pillow python tools/promo/readme.py            # 모두
  uv run -q --no-project --with pillow python tools/promo/readme.py banner card  # 이름이 이렇게 시작하는 것만
  uv run -q --no-project --with pillow python tools/promo/readme.py clip_fire --again   # 게임 화면을 다시 찍어서

바탕 그림은 codex 가 그린 것이고 그림 폴더의 round-2027-01-01-readme/codex/(주문서는 그 옆의 BRIEF.md)에 있습니다. 글자는 게임의 글꼴로 여기서 얹습니다.
게임 화면은 CLIPS 의 표대로 시험(game/tests)에게 놀게 하고 30fps 로 찍어, 고른 도막만 움직이는 WebP 로 줄입니다. 찍은 것은 ~/Library/Caches/blacksmith-return-story/readme/ 에 두고 다시 씁니다(지워도 됩니다).
퍼즐의 답, 열두 번째 칼이 있던 자리, 주인공의 성, 일곱 자루의 유래는 소개에 넣지 않습니다.
"""
import argparse
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
ART = Path.home() / "Documents/blacksmith-return-art"
KIT = ART / "round-2027-01-01-readme/codex"
FACES = ART / "round-2026-12-31-portraits-illust/final"
OUT = ROOT / "docs/readme"
CACHE = Path.home() / "Library/Caches/blacksmith-return-story/readme"
FONT = ROOT / "game/assets/fonts/Hahmlet-Variable.ttf"

CREAM = "#fff6e2"
NAVY = (18, 38, 84)
INK = "#3b2113"
RUST = "#9c3d16"

TITLE = ["Blacksmith", "Return"]
PITCH = "아버지의 무기 일곱 자루를 찾아 떠나는, 대장장이 아들의 여행"

## 장의 머리띠 [문양, 글]
HEADS = {
    "story": "이야기",
    "party": "함께 걷는 사람들",
    "play": "이런 게임입니다",
    "road": "여름에서 겨울까지",
    "keys": "조작",
    "download": "내려받기",
    "making": "만드는 이야기",
    "thanks": "고마운 사람들",
}

## 사람 카드 [초상화, 이름, 하는 일, 소개 두 줄, 그림을 옮기는 만큼 (x, y)]
CARDS = {
    "moru": ["hero_smile", "모루", "대장장이의 아들", ["불의 대검을 어깨에 멘 소년.", "밥 짓기도 제 몫입니다."], (0, 0)],
    "reed": ["reed_smile", "리드", "길잡이", ["칼은 좀처럼 뽑지 않고,", "농담은 자주 뽑습니다."], (0, 0)],
    "eila": ["elf_smile", "에일라", "엘프 궁수", ["사람 사는 일이 모두 신기합니다.", "나이는 세다가 그만뒀습니다."], (0, 0)],
    "toby": ["priest_smile", "토비", "성직자", ["짐은 제 몸집만 하고, 기도는", "한 번도 이루어진 적이 없습니다."], (0, 0)],
}

## 게임 화면 [시험의 인자, 찍는 길이(초), 쓸 도막의 시작(초), 길이(초), 화질]. 풀밭에서 카메라가 움직이는 화면은 잘 줄지 않아 화질을 낮춥니다
CLIPS = {
    "fire": ["--map=den_back --fight=2 --flail --burn", 60, 28.2, 7.0, 60],
    "party": ["--map=flower_pass --unsheathe --part=measure --tries=1 --slip=0 --arm=great --pick=1 --both", 62, 10.0, 5.6, 34],
    "wolves": ["--map=red_forest --both --forest --pick=0 --tries=1 --slip=0 --arm=great", 45, 16.2, 6.0, 40],
    "sneak": ["--sneak", 45, 10.4, 6.6, 60],
    "orcs": ["--map=ferry --ferry --only=solve --fast", 100, 48.0, 6.4, 36],
    "night": ["--map=ferry --camp --camp=fire --stop --read=1.4", 70, 12.8, 6.2, 60],
    "forge": ["--map=village_night --forge --from=hammer", 110, 98.0, 8.0, 50],
    "hearth": ["--map=frost_field --both --fight=1 --vigil --film=fight --sec=62 --slip=0 --arm=great", 64, 26.4, 6.8, 46],
}
SIZE = (600, 338)
FPS = 10
FADE = 4      # 끝의 몇 장을 처음과 섞어, 되돌아가는 자리가 튀지 않게 합니다

## 풍경. 걸어가 서는 시험(tests/road.gd)이 화면 틀 없이 한 장씩 찍습니다
VIEWS = {
    "dragon": "--map=frontier --at=3300,1450 --wait=2",
    "pass": "--map=flower_pass --at=3300,905 --wait=9",
    "pond": "--map=red_forest --at=4500,3370 --wait=3",
    "frost": "--map=frost_field --at=2550,4200 --wait=2",
}


def font(size: int, weight: int) -> ImageFont.FreeTypeFont:
    face = ImageFont.truetype(str(FONT), size)
    face.set_variation_by_axes([weight])
    return face


def kit(name: str) -> Image.Image:
    return Image.open(KIT / f"{name}.png").convert("RGBA")


def write(image: Image.Image, name: str, quality: int = 88) -> None:
    path = OUT / f"{name}.webp"
    image.save(path, quality=quality, method=6)
    print(f"{path.relative_to(ROOT)}  {image.width}x{image.height}  {path.stat().st_size // 1024}KB")


## 뒤에 번지는 그림자를 깔고 글을 씁니다.
def say(image: Image.Image, at: tuple, text: str, face: ImageFont.FreeTypeFont, fill: str, shade: tuple | None = None, blur: float = 0.0, drop: tuple = (0, 0), anchor: str = "la") -> None:
    if shade:
        veil = Image.new("RGBA", image.size, (*shade[:3], 0))
        ImageDraw.Draw(veil).text((at[0] + drop[0], at[1] + drop[1]), text, font=face, fill=shade, anchor=anchor)
        image.alpha_composite(veil.filter(ImageFilter.GaussianBlur(blur)))
    ImageDraw.Draw(image).text(at, text, font=face, fill=fill, anchor=anchor)


def banner() -> None:
    image = kit("banner").crop((0, 130, 1920, 930))
    big = font(150, 800)
    for row, word in enumerate(TITLE):
        say(image, (92, 52 + row * 150), word, big, CREAM, (*NAVY, 200), 14, (0, 8))
    line = font(39, 700)
    say(image, (102, 414), PITCH, line, "#ffffff", (*NAVY, 255), 9, (0, 3))
    say(image, (102, 414), PITCH, line, "#ffffff", (*NAVY, 200), 3, (0, 2))
    write(image, "banner", 86)


## 띠의 양끝만 남기고 가운데를 줄여, 글의 길이에 맞춥니다.
def strip(wide: int) -> Image.Image:
    ribbon = kit("ribbon")
    left = wide // 2
    image = Image.new("RGBA", (wide, 240), (0, 0, 0, 0))
    image.paste(ribbon.crop((0, 0, left, 240)), (0, 0))
    image.paste(ribbon.crop((1600 - (wide - left), 0, 1600, 240)), (left, 0))
    return image


def head(name: str) -> None:
    face = font(92, 800)
    image = strip(284 + round(face.getlength(HEADS[name])) + 120)
    image.alpha_composite(kit(f"mark_{name}").resize((200, 200), Image.LANCZOS), (52, 20))
    say(image, (290, 116), HEADS[name], face, INK, (255, 250, 230, 230), 5, (0, 2), "lm")
    write(image.resize((round(image.width * 0.75), 180), Image.LANCZOS), f"head_{name}")


def card(name: str) -> None:
    face, who, what, lines, shift = CARDS[name]
    image = kit("card_back")
    bust = Image.open(FACES / f"{face}.png").convert("RGBA")
    bust = bust.crop(bust.getbbox())
    # 어깨의 너비가 저마다 달라, 머리의 크기가 비슷하게 보이도록 높이로 맞춥니다
    size = 660 / bust.height
    bust = bust.resize((round(bust.width * size), 660), Image.LANCZOS)
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    layer.paste(bust, ((900 - bust.width) // 2 + shift[0], 772 - 660 + shift[1]))
    room = Image.new("L", image.size, 0)
    ImageDraw.Draw(room).rectangle((30, 30, 870, 772), fill=255)
    image.paste(layer, (0, 0), Image.composite(layer.getchannel("A"), Image.new("L", image.size, 0), room))
    image.alpha_composite(kit("card_front"))
    # GitHub 에서는 네 장이 나란히 놓여 한 장이 210px 쯤입니다. 그 크기에서도 읽히게 크게 씁니다
    say(image, (450, 844), who, font(92, 800), INK, None, 0, (0, 0), "mm")
    say(image, (450, 920), what, font(46, 700), RUST, None, 0, (0, 0), "mm")
    for row, line in enumerate(lines):
        say(image, (450, 1004 + row * 74), line, font(53, 600), INK, None, 0, (0, 0), "mm")
    write(image.resize((600, 800), Image.LANCZOS), f"card_{name}")


def journey() -> None:
    write(kit("journey").crop((0, 280, 1920, 800)).resize((1600, 433), Image.LANCZOS), "journey", 86)


def foot() -> None:
    write(kit("foot").crop((0, 220, 1920, 860)).resize((1600, 533), Image.LANCZOS), "foot", 86)


def button() -> None:
    image = strip(1080)
    image.alpha_composite(kit("mark_download").resize((196, 196), Image.LANCZOS), (52, 22))
    say(image, (284, 92), "내려받기", font(76, 800), INK, (255, 250, 230, 230), 5, (0, 2), "lm")
    say(image, (286, 164), "Windows · 무료 · 압축만 풀면 끝", font(42, 700), RUST, None, 0, (0, 0), "lm")
    write(image.resize((810, 180), Image.LANCZOS), "button_download")


def clip(name: str, again: bool) -> None:
    args, long, start, sec, quality = CLIPS[name]
    CACHE.mkdir(parents=True, exist_ok=True)
    film = CACHE / f"{name}.avi"
    if again or not film.exists():
        subprocess.run(["nice", "-n", "5", "./game/tests/godot.sh", "--behind", "--path", "game", "--resolution", "1280x720", "--write-movie", str(film),
                        "--fixed-fps", "30", "--quit-after", str(long * 30), "--", *args.split()], cwd=ROOT, check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    count = round(sec * FPS)
    with tempfile.TemporaryDirectory() as folder:
        subprocess.run(["ffmpeg", "-loglevel", "error", "-ss", str(start), "-i", str(film), "-vf", f"fps={FPS},scale={SIZE[0]}:{SIZE[1]}:flags=lanczos",
                        "-frames:v", str(count + FADE), f"{folder}/%04d.png"], check=True)
        frames = [Image.open(path).convert("RGB") for path in sorted(Path(folder).glob("*.png"))]
        if len(frames) < count + FADE:
            raise SystemExit(f"{name}: 찍은 것이 모자랍니다({len(frames)}장). 표의 시작과 길이를 고치십시오")
        for i in range(FADE):
            Image.blend(frames[count + i], frames[i], (i + 1) / (FADE + 1)).save(f"{folder}/{i + 1:04d}.png")
        path = OUT / f"clip_{name}.webp"
        # 섞은 장은 맨 뒤로 돌려, 움직이기 전에 보이는 첫 장이 또렷하게 합니다
        order = [*range(FADE, count), *range(FADE)]
        subprocess.run(["img2webp", "-loop", "0", "-lossy", "-q", str(quality), "-m", "4", "-d", str(round(1000 / FPS)),
                        *[f"{folder}/{i + 1:04d}.png" for i in order], "-o", str(path)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print(f"{path.relative_to(ROOT)}  {count}장  {path.stat().st_size // 1024}KB")


def view(name: str, again: bool) -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    photo = CACHE / f"{name}.jpg"
    if again or not photo.exists():
        with tempfile.TemporaryDirectory() as folder:
            subprocess.run(["nice", "-n", "5", "./game/tests/godot.sh", "--behind", "--path", "game", "--resolution", "1920x1080", "--fixed-fps", "60",
                            "--quit-after", "6000", "--", *VIEWS[name].split(), "--road", "--bare", "--both", f"--shots={folder}"], cwd=ROOT, check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            shots = sorted(Path(folder).glob("*.jpg"))
            if not shots:
                raise SystemExit(f"{name}: 사진이 나오지 않았습니다. 표의 맵과 자리를 고치십시오")
            photo.write_bytes(shots[0].read_bytes())
    write(Image.open(photo).convert("RGB").resize((1000, 563), Image.LANCZOS), f"view_{name}", 78)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("names", nargs="*")
    parser.add_argument("--again", action="store_true", help="게임 화면을 다시 찍습니다")
    options = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = {"banner": banner, "journey": journey, "foot": foot, "button_download": button}
    jobs |= {f"head_{name}": lambda name=name: head(name) for name in HEADS}
    jobs |= {f"card_{name}": lambda name=name: card(name) for name in CARDS}
    jobs |= {f"clip_{name}": lambda name=name: clip(name, options.again) for name in CLIPS}
    jobs |= {f"view_{name}": lambda name=name: view(name, options.again) for name in VIEWS}
    for name, job in jobs.items():
        if not options.names or any(name.startswith(want) for want in options.names):
            job()


if __name__ == "__main__":
    main()
