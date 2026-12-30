"""이야기 쇼츠(세로 영상, 1080x1920)를 만듭니다. 게임의 한 장면을 영화처럼 찍어 음악과 자막을 얹습니다.

    ./tools/promo/story.sh <이름> [출력.mp4]            영상까지
    ./tools/promo/story.sh <이름> --look=1.0            영상 대신, 1초마다 한 장씩 뽑아 한 장에 모아 봅니다(--look=3.2,4.8,0.1 은 그 사이를 촘촘히)
    ./tools/promo/story.sh <이름> --still=0.5,7.2       그때의 장을 크게 봅니다
    ./tools/promo/story.sh <이름> --lines               찍지 않고, 자막이 게임의 대사와 글자 그대로인지만 봅니다(묶을 때에도 늘 봄)
    ./tools/promo/story.sh <이름> --sound               그림 없이 소리만 섞어 wav 로 두고, 크기와 음악 위로 솟는 효과음을 알려 줍니다(몇 초)

한 편의 표는 tools/promo/stories/<이름>.py 의 STORY 하나입니다. 때는 모두 초입니다.
    films   찍을 장면 {이름: {...}}. 게임을 열고 연기시키는 것은 game/tests/story.gd 이고, 그 파일의 첫머리에 적은 것(eye, track, acts, press, walk, bot, skip, sec, ...)을 그대로 씁니다.
            첫 마을처럼 표로 움직이는 맵은 tell 에 장면을 적습니다. 대사와 사람의 움직임은 town.py 의 scene 이 맵 json 에서 그대로 꺼내 줍니다.
            args 는 게임의 인자, size 는 찍는 넓이(맵의 px. 한 번에 넓게 찍어 두고 cuts 에서 오려 씁니다. 맵보다 넓으면 카메라가 맵의 가운데에 서므로 eye 도 그 가운데로 적습니다)
    cuts    컷 [{...}, ...]. at 영상에서 시작하는 때, film 과 from(그 장면의 몇 초부터) 또는 art(일러스트의 파일), cam 카메라 [(컷의 몇 초, x, y, 배율[, 잇는 법]), ...].
            film 의 x, y 는 맵의 자리이고(follow 를 적거나 track 으로 찍었으면 찍을 때의 카메라에서 잰 자리) 배율은 맵의 1px 이 화면에서 몇 px 인지입니다. art 의 x, y 는 그림 안의 0~1 자리이고 배율 1 이 화면을 꽉 채우는 크기입니다.
            pace 는 from 과 speed 대신 적는 빠르기 표 [(컷의 몇 초, 장면의 몇 초), ...] 입니다. 그 사이는 고르게 흐르고, 소리도 그 빠르기를 따라 다시 놓입니다(플레이 쇼츠. play.py 가 만들어 줍니다)
            glass 는 따로 그려 둔 화면 틀에서 오려 붙일 조각 [(GLASS 의 이름, x, y, 배율), ...] 입니다
            mix 는 앞 컷에서 서서히 넘어오는 시간, mood 는 MOODS 의 이름, speed 는 빠르기, sound 는 그 장면의 소리 크기(0 이면 없음), dim 은 어둡게 하는 정도 [(초, 0~1), ...]
    lines   자막 [(시작, 끝, 누가, 말), ...]. 누가는 WHO 의 이름이고, "" 이면 이름을 적지 않습니다
    cards   화면에 크게 얹는 글 [(시작, 끝, 종류, 글[, 누가]), ...]. 종류는 hook(첫머리의 한 줄. 0초에 시작하면 첫 장부터 다 보임), title(끝의 제목. 줄을 바꾸면 그 아래 작은 글), note(때와 곳), shout(플레이 쇼츠의 굵은 글. 게임의 대사가 아니어도 됨)
    songs   [(파일, 곡의 몇 초부터, 영상의 몇 초에, 길이, 크기, 들어오는 시간, 나가는 시간), ...]
    sounds  덧붙이는 소리 [(파일, 영상의 몇 초에, 크기), ...]
    airs    그 자리의 공기(풀벌레, 물소리, 장작불) [(게임의 소리 이름, 영상의 몇 초에, 길이, 크기), ...]. 짧은 소리도 길이만큼 되풀이됩니다. 음악이 멎는 자리가 아무 소리도 없이 비지 않게 옅게 깝니다
    dips    음악을 잠깐 눌렀다가 되돌립니다 [(그때, 낮추는 dB, 돌아오는 시간), ...]. 큰 타격이 음악에 묻히지 않습니다
    fades   온 화면을 덮는 어둠이나 빛 [(시작, 끝, 처음의 짙기, 마지막의 짙기[, 색]), ...]. 색을 적으면 어둠 대신 그 빛입니다. curtains 는 글까지 함께 어둡게 합니다
    over    장마다 부르는 함수 (그림, 영상의 초). 표에서 직접 덧그릴 것이 있을 때 적습니다(슬라임의 수를 세는 숫자)
    gains   pace 를 적은 컷에서, 소리마다 더하거나 뺄 크기 {게임의 소리 이름: dB}
    그 밖에 sec(길이), fps(적지 않으면 30. 싸움은 60), scrim(자막 자리의 그늘. [(초, 짙기), ...] 로 적으면 때에 따라 바뀜), hook_y·note_y·sub_y·title_y·shout_y(글의 높이), shout(굵은 글의 크기), loud(소리의 크기, LUFS)

찍은 장면은 표가 그대로이면 다시 찍지 않습니다(CACHE). 게임을 고쳤으면 --again 을 더합니다. 게임을 한꺼번에 둘까지 띄우고 그림도 네 토막으로 나눠 함께 그리는데, --solo 를 더하면 무엇이든 하나씩만 합니다(다른 시험이 도는 컴퓨터에서).
"""
import hashlib
import importlib.util
import json
import math
import os
import re
import subprocess
import sys
import time
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
GAME, ART = ROOT / "game", Path.home() / "Documents/blacksmith-return-art"
CACHE = Path(os.environ.get("STORY_CACHE", Path.home() / "Library/Caches/blacksmith-return-story"))
W, H, FPS, RATE = 1080, 1920, 30, 48000
SERIF = str(GAME / "assets/fonts/Hahmlet-Variable.ttf")
INK, GOLD = (255, 249, 238), (243, 217, 176)
# 말하는 사람의 이름과 색(scripts/story/names.gd 의 색을 조금 밝힌 것). 주인공은 대장장이에게 이름을 말하기 전까지(ember 편) 소년(hero)이고, 그 뒤로는 모루(moru)입니다. 엘프와 성직자도 나루터의 밤까지는 elf 와 priest, 이름을 안 뒤(첫 마을부터)로는 ayla 와 toby 입니다
WHO = {"hero": ("소년", (255, 190, 130)), "moru": ("모루", (255, 190, 130)), "reed": ("리드", (160, 216, 232)), "elf": ("엘프", (190, 232, 198)), "priest": ("성직자", (244, 222, 160)), "ayla": ("에일라", (190, 232, 198)), "toby": ("토비", (244, 222, 160)), "chief": ("하겐", (240, 130, 116)),
       "boss": ("대장 오크", (190, 226, 130)), "orcs": ("오크들", (190, 226, 130)), "runt": ("졸개 오크", (190, 226, 130)), "axe": ("도끼 오크", (190, 226, 130)), "guard": ("보초", (214, 190, 170)),
       "smith": ("대장장이", (208, 217, 226)), "innkeeper": ("여관 주인", (246, 178, 164)), "granny": ("방앗간 할머니", (222, 196, 236)), "kid": ("빵집 막내", (248, 221, 134)), "baker": ("빵집 주인", (240, 206, 152)),
       "herbalist": ("약초 할아버지", (188, 216, 152)), "merchant": ("잡화 상인", (156, 220, 202)), "bandit": ("졸개", (228, 172, 136)), "pot": ("냄비 쓴 졸개", (228, 172, 136)), "": ("", INK)}
SUB_Y, SUB_WIDE = 1395, 800         # 자막의 가운데. 쇼츠 화면의 아래쪽 설명과 오른쪽 단추에 가리지 않는 자리입니다
# 빛깔: glow 밝은 곳이 번지는 정도, edge 가장자리가 어두워지는 정도, warm 따뜻하게(+) 차갑게(-), fade 옅게 바래는 정도, blur 흐림, lift 어두운 곳을 밝히는 정도(0.2 면 감옥처럼 어두운 데도 휴대폰에서 보임)
MOODS = {
    "night": {"glow": 0.42, "edge": 0.34, "warm": 0.0, "fade": 0.0},
    "day": {"glow": 0.24, "edge": 0.20, "warm": 0.02, "fade": 0.02},
    "dusk": {"glow": 0.36, "edge": 0.28, "warm": 0.03, "fade": 0.0},
    "cave": {"glow": 0.40, "edge": 0.36, "warm": 0.0, "fade": 0.0},
    "jail": {"glow": 0.40, "edge": 0.26, "warm": 0.0, "fade": 0.0, "lift": 0.2},
    "memory": {"glow": 0.50, "edge": 0.46, "warm": 0.06, "fade": 0.10, "blur": 0.6},
    "art": {"glow": 0.16, "edge": 0.30, "warm": 0.0, "fade": 0.0},
    "plain": {"glow": 0.0, "edge": 0.0, "warm": 0.0, "fade": 0.0},
}


# --- 찍기 ---

def spec_of(film):
    """story.gd 에 넘길 json. 튜플은 목록이 됩니다."""
    return {k: v for k, v in film.items() if k not in ("args", "size", "fps")}


def folder_of(film):
    return CACHE / "films" / hashlib.sha1(json.dumps(film, sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:16]


def stage(size):
    """게임 폴더를 비추고 화면 크기만 덮어쓴 임시 폴더. 게임의 설정은 바꾸지 않습니다."""
    at = CACHE / "stage" / f"{size[0]}x{size[1]}"
    at.mkdir(parents=True, exist_ok=True)
    items = {item.name: item for item in GAME.iterdir()}       # .godot 도 함께입니다. 그래야 그림을 다시 읽어 들이지 않습니다
    for old in at.iterdir():
        if old.is_symlink() and (old.name not in items or old.readlink() != items[old.name]):
            old.unlink(missing_ok=True)
    for name, item in items.items():
        try:
            (at / name).symlink_to(item)
        except FileExistsError:         # 벌써 있거나, 함께 도는 다른 편이 막 만들었습니다
            pass
    (at / "override.cfg").write_text(f'[display]\nwindow/size/viewport_width={size[0]}\nwindow/size/viewport_height={size[1]}\nwindow/stretch/mode="viewport"\n')
    return at


def shoot(name, film, again=False):
    """장면 하나를 찍어 폴더에 둡니다. 장은 f00000.webp 부터이고 소리는 sound.wav 입니다."""
    out = folder_of(film)
    if (out / "done").exists() and not again:
        return f"{name}: 찍어 둔 것 {out.name}"
    subprocess.run(["rm", "-rf", str(out)], check=True)
    out.mkdir(parents=True)
    (out / "plan.json").write_text(json.dumps(spec_of(film), ensure_ascii=False))
    fps = film.get("fps", FPS)
    # 플레이 쇼츠의 소리는 기록(trace.json)에서 다시 놓으므로 엔진에게 영상을 쓰게 하지 않습니다. 그러면 앞부분(skip)을 그리지 않고 달려가 훨씬 빨리 찍습니다
    movie = ["--disable-vsync"] if "play" in film else ["--write-movie", str(out / "movie.avi")]
    command = [str(GAME / "tests/godot.sh"), "--behind", "--path", str(CACHE / "stage" / f"{film['size'][0]}x{film['size'][1]}"), "--fixed-fps", str(fps), "--quit-after", str(int(film["sec"] * fps) + 60),
               *movie, "--", *film["args"], "--promo", f"--story={out / 'plan.json'}", f"--frames={out}"]
    wrong = lambda: [line for line in (out / "log.txt").read_text().splitlines() if "STORY 식" in line or "SCRIPT ERROR" in line or "Parse Error" in line]
    with open(out / "log.txt", "w") as log:
        game = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT)
        while game.poll() is None:        # 잘못된 식이 있으면 끝까지 기다리지 않고 그칩니다
            time.sleep(0.5)
            if wrong():
                game.terminate()
                game.wait()
    text, bad = (out / "log.txt").read_text(), wrong()
    count = len(list(out.glob("f*.webp")))
    if bad or not count:
        raise SystemExit(f"{name}: 찍지 못했습니다({count}장)\n" + "\n".join(bad[:12] or text.splitlines()[-12:]))
    first = float(next(line for line in text.splitlines() if line.startswith("STORY first")).split()[2])
    if "play" not in film:      # 엔진이 쓴 영상에서는 소리만 꺼냅니다. 첫 장보다 앞의 소리는 버립니다
        frames = float(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v", "-count_packets", "-show_entries", "stream=nb_read_packets", "-of", "csv=p=0", str(out / "movie.avi")], capture_output=True, text=True, check=True).stdout.strip().strip(","))
        late = frames / fps - count / fps         # 영상의 끝과 저장한 장의 끝은 같습니다
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{max(late, 0):.4f}", "-i", str(out / "movie.avi"), "-vn", "-ar", str(RATE), "-ac", "2", str(out / "sound.wav")], check=True)
        (out / "movie.avi").unlink()
    (out / "done").write_text(json.dumps({"first": first, "count": count}))
    said = [line[6:] for line in text.splitlines() if line.startswith("STORY say")]
    return f"{name}: {count}장, {first:.2f}초부터 {out}" + "".join("\n    " + s for s in said)


# --- 카메라 ---

def along(keys, t):
    """keys 의 자리들 사이에서 t 초의 값. 잇는 법은 뒤의 점에 적습니다: soft(기본), line, cut, out(빠르게 떠나 서서히 멎음). story.gd 의 _along 과 같은 계산입니다."""
    was = keys[0]
    for key in keys:
        if key[0] > t:
            how = key[-1] if isinstance(key[-1], str) else "soft"
            k = min(max((t - was[0]) / max(key[0] - was[0], 1e-4), 0), 1)
            k = {"soft": k * k * (3 - 2 * k), "line": k, "cut": 0, "out": 1 - (1 - k) ** 2.4, "in": k ** 2.0}[how]
            n = len(key) - isinstance(key[-1], str)
            return [was[j] + (key[j] - was[j]) * k for j in range(1, n)]
        was = key
    return [v for v in was[1:] if not isinstance(v, str)]


@lru_cache(maxsize=6)
def picture(path):
    return Image.open(path).convert("RGB")


def zoomed(image, left, top, wide, tall):
    """image 의 (left, top) 부터 wide x tall 을 화면에 채웁니다. 도트의 모서리는 또렷하고, 카메라가 천천히 움직여도 떨리지 않습니다(점을 정수배로 키운 뒤 넓이로 줄임)."""
    scale = W / wide
    x0, y0, x1, y1 = math.floor(left), math.floor(top), math.ceil(left + wide), math.ceil(top + tall)
    part = image.crop((x0, y0, x1, y1))
    if scale < 1.05:
        return part.resize((W, H), Image.LANCZOS, (left - x0, top - y0, left - x0 + wide, top - y0 + tall))
    k = math.ceil(scale) + 1
    big = part.resize((part.width * k, part.height * k), Image.NEAREST)
    return big.resize((W, H), Image.BOX, ((left - x0) * k, (top - y0) * k, (left - x0 + wide) * k, (top - y0 + tall) * k))


@lru_cache(maxsize=16)
def tracked(folder):
    return json.loads((folder / "eye.json").read_text())


def when(cut, t):
    """그 컷의 t 초째에 보이는, 장면의 때."""
    return along(cut["pace"], t)[0] if "pace" in cut else cut.get("from", 0.0) + t * cut.get("speed", 1.0)


def film_shot(film, cut, t):
    """그 컷의 t 초째 장."""
    at = when(cut, t)
    folder = folder_of(film)
    done = json.loads((folder / "done").read_text())
    fps = film.get("fps", FPS)
    index = round((at - done["first"]) * fps)
    if -4 < index < done["count"] + 4:       # 첫 장과 마지막 장의 끝수는 봐줍니다
        index = min(max(index, 0), done["count"] - 1)
    if not 0 <= index < done["count"]:
        raise SystemExit(f"컷 {cut['at']}: 장면 {cut['film']} 의 {at:.2f}초는 찍은 데({done['first']:.2f}~{done['first'] + done['count'] / fps:.2f}초)를 벗어납니다")
    image = Image.open(folder / f"f{index:05d}.webp").convert("RGB")
    x, y, size = along(cut["cam"], t)
    wide, tall = W / size, H / size
    if film.get("track"):                    # 사람을 따라간 카메라. 자리는 찍을 때 적어 둔 것을 읽습니다
        exact = tracked(folder)[index]
        x, y = x + exact[0] - math.floor(exact[0] + 0.5) + image.width / 2, y + exact[1] - math.floor(exact[1] + 0.5) + image.height / 2
    elif film.get("eye"):
        exact = along(film["eye"], done["first"] + index / fps)[:2]
        if cut.get("follow"):                # 찍는 동안 카메라가 따라간 것(배, 걷는 사람)을 그대로 따라갑니다
            x, y = x + exact[0], y + exact[1]
        ex, ey = (math.floor(v + 0.5) for v in exact)
        x, y = x - ex + image.width / 2, y - ey + image.height / 2
    left, top = x - wide / 2, y - tall / 2
    slip = max(-left, -top, left + wide - image.width, top + tall - image.height)
    if slip > 2.5:
        raise SystemExit(f"컷 {cut['at']} 의 {t:.2f}초: 카메라가 찍은 데를 {slip:.0f}px 벗어납니다(왼쪽 {left:.0f}, 위 {top:.0f}, 너비 {wide:.0f}, 높이 {tall:.0f} / 찍은 넓이 {image.size})")
    left, top = min(max(left, 0), image.width - wide), min(max(top, 0), image.height - tall)
    return zoomed(image, left, top, wide, tall)


def edges(story):
    """컷마다 첫 장과 마지막 장을 미리 꺼내 봅니다. 찍은 데를 벗어나는 컷이 있으면 그림을 다 그리기 전에 여기서 멈춥니다."""
    cuts = story["cuts"]
    for cut, after in zip(cuts, [*cuts[1:], {"at": story["sec"]}]):
        if "film" in cut:
            for t in (0.0, after["at"] + after.get("mix", 0) - cut["at"] - 1 / FPS):
                film_shot(story["films"][cut["film"]], cut, t)


def art_shot(cut, t):
    """일러스트 위를 천천히 지나갑니다."""
    image = picture(str(cut["art"]))
    x, y, size = along(cut["cam"], t)
    fit = max(W / image.width, H / image.height) * size
    wide, tall = W / fit, H / fit
    left = min(max(x * image.width - wide / 2, 0), image.width - wide)
    top = min(max(y * image.height - tall / 2, 0), image.height - tall)
    return image.resize((W, H), Image.LANCZOS if fit < 1 else Image.BICUBIC, (left, top, left + wide, top + tall))


# --- 빛깔 ---

@lru_cache(maxsize=16)
def edge_mask(power):
    yy, xx = np.mgrid[0:H:4, 0:W:4].astype(np.float32)
    far = np.hypot((xx - W / 2) / (W * 0.80), (yy - H * 0.47) / (H * 0.66))
    dark = 1 - power * np.clip((far - 0.42) / 0.62, 0, 1) ** 1.7
    return Image.fromarray((dark * 255).astype(np.uint8)).resize((W, H), Image.BILINEAR).convert("RGB")


@lru_cache(maxsize=40)
def scrim(power):
    """자막이 놓이는 아래쪽을 옅게 어둡게 합니다. 꽃밭처럼 어지러운 땅 위에서도 글이 읽힙니다."""
    y = np.arange(H, dtype=np.float32)
    dark = 1 - power * np.clip((y - (SUB_Y - 330)) / 330, 0, 1) ** 1.3
    return Image.fromarray(np.repeat((dark * 255).astype(np.uint8)[:, None], 4, axis=1)).resize((W, H), Image.NEAREST).convert("RGB")


@lru_cache(maxsize=16)
def tone(warm, fade, lift):
    """빛깔마다의 표. warm 은 붉은 쪽을 올리고 푸른 쪽을 내리며, fade 는 검은 곳을 옅게 띄우고, lift 는 검은색과 흰색은 그대로 둔 채 그 사이를 밝힙니다."""
    table = []
    for gain in (1 + warm, 1.0, 1 - warm):
        table += [min(255, int(255 * (v / 255) ** (1 - lift) * gain * (1 - fade) + 255 * fade * 0.42 + 0.001)) for v in range(256)]
    return table


GLOW = [0] * 105 + [int((v / 150) ** 1.4 * 255) for v in range(151)]


def dressed(image, mood):
    """빛이 번지고 가장자리가 어두워지는, 필름 같은 느낌을 입힙니다."""
    look = MOODS[mood] if isinstance(mood, str) else mood
    if look.get("blur"):
        image = image.filter(ImageFilter.GaussianBlur(look["blur"] * 3))
    if look["glow"]:
        small = image.resize((W // 6, H // 6), Image.BOX)
        light = small.convert("L").point(GLOW)
        haze = ImageChops.multiply(small, Image.merge("RGB", (light,) * 3)).filter(ImageFilter.GaussianBlur(9)).point([int(v * look["glow"] * 1.5) if v * look["glow"] * 1.5 < 255 else 255 for v in range(256)] * 3)
        image = ImageChops.screen(image, haze.resize((W, H), Image.BICUBIC))
    if look["warm"] or look["fade"] or look.get("lift"):
        image = image.point(tone(look["warm"], look["fade"], look.get("lift", 0.0)))
    if look["edge"]:
        image = ImageChops.multiply(image, edge_mask(look["edge"]))
    return image


# 화면 틀(1280x720 으로 그린 h00000.webp)에서 오려 쓰는 조각: 왼쪽, 위, 너비, 높이
GLASS = {"hero": (8, 6, 310, 58), "boss": (366, 18, 548, 60)}


def lay_glass(image, film, cut, t):
    """따로 그려 둔 화면 틀의 조각을 붙입니다. 카메라가 다가가거나 흔들려도 화면에 그대로 붙어 있습니다."""
    folder = folder_of(film)
    done = json.loads((folder / "done").read_text())
    index = min(max(round((when(cut, t) - done["first"]) * film.get("fps", FPS)), 0), done["count"] - 1)
    glass = Image.open(folder / f"h{index:05d}.webp").convert("RGBA")
    for name, x, y, size in cut["glass"]:
        a, b, wide, tall = GLASS[name]
        part = glass.crop((a, b, a + wide, b + tall)).resize((round(wide * size), round(tall * size)), Image.LANCZOS)
        image.paste(part, (round(x), round(y)), part)


def cut_frame(story, cut, t):
    image = film_shot(story["films"][cut["film"]], cut, t) if "film" in cut else art_shot(cut, t) if "art" in cut else Image.new("RGB", (W, H), cut.get("color", (6, 5, 10)))
    image = dressed(image, cut.get("mood", "night" if "film" in cut else "art" if "art" in cut else "plain"))
    if cut.get("glass"):
        lay_glass(image, story["films"][cut["film"]], cut, t)
    if cut.get("dim"):
        k = along([(a, v) for a, v in cut["dim"]], t)[0]
        if k > 0:
            image = Image.blend(image, Image.new("RGB", (W, H), cut.get("dim_to", (4, 3, 8))), min(k, 1))
    return image


# --- 글 ---

@lru_cache(maxsize=32)
def font(size, weight):
    f = ImageFont.truetype(SERIF, size)
    f.set_variation_by_axes([weight])
    return f


def rows_of(text, f, wide):
    """낱말의 가운데에서 끊지 않고 줄을 나눕니다. 적어 둔 줄바꿈은 그대로 둡니다. 두 줄이 되면 길이가 비슷하게 나눕니다."""
    rows = []
    for part in text.split("\n"):
        if f.getlength(part) <= wide:
            rows.append(part)
            continue
        words, best = part.split(" "), None
        for k in range(1, len(words)):
            a, b = " ".join(words[:k]), " ".join(words[k:])
            long = max(f.getlength(a), f.getlength(b))
            if best is None or long < best[0]:
                best = (long, [a, b])
        assert best and best[0] <= wide, f"자막이 두 줄보다 깁니다: {part}"
        rows += best[1]
    return rows


@lru_cache(maxsize=64)
def written(who, text, size, weight, gap, color, label, spread):
    """글을 투명한 그림으로. (그림, 줄마다의 (왼쪽, 위, 오른쪽, 아래), 왼쪽 위의 여백)을 돌려줍니다. 둘레에는 번지는 그림자만 둡니다."""
    f, pad = font(size, weight), 70
    rows = rows_of(text, f, SUB_WIDE)
    wide = max(f.getlength(r) + spread * (len(r) - 1) for r in rows)
    small = font(38, 650)
    head = 66 if label else 0
    if label:
        wide = max(wide, small.getlength(label) + 8 * len(label))
    image = Image.new("RGBA", (math.ceil(wide) + pad * 2, head + gap * len(rows) + pad * 2), (0, 0, 0, 0))
    ink, dark = image.copy(), image.copy()
    boxes = []

    def put(row, fnt, middle, y, fill, space):
        x = middle - (fnt.getlength(row) + space * (len(row) - 1)) / 2
        start = x
        for letter in row:      # 자간을 벌려 한 자씩 놓습니다
            ImageDraw.Draw(dark).text((x, y), letter, font=fnt, fill=(8, 6, 14, 255), stroke_width=4, stroke_fill=(8, 6, 14, 255), anchor="lm")
            ImageDraw.Draw(ink).text((x, y), letter, font=fnt, fill=(*fill, 255), anchor="lm")
            x += fnt.getlength(letter) + space
        return start, x - space

    if label:
        put(label, small, image.width / 2, pad + 20, WHO[who][1], 8)
    for k, row in enumerate(rows):
        y = pad + head + gap * k + gap / 2
        a, b = put(row, f, image.width / 2, y, color, spread)
        boxes.append((a - 8, y - gap / 2, b + 8, y + gap / 2))
    soft = dark.filter(ImageFilter.GaussianBlur(13))
    near = dark.filter(ImageFilter.GaussianBlur(3))
    near.putalpha(near.getchannel("A").point(lambda v: int(v * 0.72)))
    return Image.alpha_composite(Image.alpha_composite(Image.alpha_composite(image, soft), near), ink), tuple(boxes)


def lay_text(image, layer, boxes, middle, now, start, end, pace, ease=0.28):
    """글을 화면의 가운데(middle)에 놓습니다. 첫 글자부터 옅게 떠오르고(1초에 pace 자쯤), 끝나면 함께 스러집니다. pace 가 0 이면 한꺼번에 떠오릅니다."""
    alpha = layer.getchannel("A")
    if pace:
        long = sum(b[2] - b[0] for b in boxes)
        step = pace * 46.0            # 1초에 드러나는 px
        shown = (now - start) * step
        if shown < long + 160:
            mask = np.zeros((layer.height, layer.width), np.float32)
            xs = np.arange(layer.width, dtype=np.float32)
            done = 0.0
            for k, (a, top, b, bottom) in enumerate(boxes):
                row = np.clip((shown - done - (xs - a)) / 160.0, 0, 1)
                y0 = 0 if k == 0 else int(top)
                y1 = layer.height if k == len(boxes) - 1 else int(bottom)
                mask[y0:y1] = row
                if k == 0:            # 이름은 곧바로 떠오릅니다
                    mask[:int(top)] = min(1.0, (now - start) / ease)
                done += b - a
            alpha = ImageChops.multiply(alpha, Image.fromarray((mask * 255).astype(np.uint8)))
        power = 1.0
    else:
        power = min(1.0, (now - start) / ease)
    power = min(power, max(0.0, (end - now) / ease))
    if power < 1:
        alpha = alpha.point(lambda v: int(v * power))
    image.paste(layer, (round(middle[0] - layer.width / 2), round(middle[1] - layer.height / 2)), alpha)


@lru_cache(maxsize=64)
def shouted(text, size, color=INK):
    """싸움 위에 얹는 굵은 글. 밝은 풀밭에서도 불길 위에서도 읽히게 짙은 테를 두릅니다."""
    f, line = font(size, 850), round(size * 0.075)
    rows = text.split("\n")
    pad, gap = 40 + line, round(size * 1.24)
    image = Image.new("RGBA", (math.ceil(max(f.getlength(row) for row in rows)) + pad * 2, gap * len(rows) + pad * 2), (0, 0, 0, 0))
    dark = image.copy()
    for k, row in enumerate(rows):
        at = (image.width / 2, pad + gap * (k + 0.5))
        ImageDraw.Draw(dark).text((at[0], at[1] + size * 0.05), row, font=f, fill=(18, 12, 24, 255), stroke_width=line, stroke_fill=(18, 12, 24, 255), anchor="mm")
        ImageDraw.Draw(image).text(at, row, font=f, fill=(*color, 255), stroke_width=0, anchor="mm")
    soft = dark.filter(ImageFilter.GaussianBlur(12))
    return Image.alpha_composite(Image.alpha_composite(soft, dark), image)


def stamp(image, layer, middle, size=1.0, power=1.0):
    """투명한 그림을 가운데(middle)에 놓습니다. size 는 키우는 배수, power 는 짙기."""
    if power <= 0:
        return
    if size != 1:
        layer = layer.resize((round(layer.width * size), round(layer.height * size)), Image.BICUBIC)
    alpha = layer.getchannel("A")
    image.paste(layer, (round(middle[0] - layer.width / 2), round(middle[1] - layer.height / 2)), alpha if power >= 1 else alpha.point(lambda v: int(v * power)))


def popped(since, much=0.35, time=0.14):
    """막 나타난 것이 크게 떴다가 제 크기로 박히는 배수. since 는 나타난 지 몇 초인지."""
    return 1 + much * max(0.0, 1 - since / time) ** 2


def lay_words(story, image, now):
    for start, end, who, text in story.get("lines", []):
        if start <= now < end:
            name, _ = WHO[who]
            layer, boxes = written(who, text, 60, 520, 86, INK, name, 0)
            lay_text(image, layer, boxes, (W / 2, story.get("sub_y", SUB_Y)), now, start, end, 15)
    for start, end, kind, text, *who in story.get("cards", []):
        if start <= now < end:
            if kind == "hook":
                layer, boxes = written(who[0] if who else "", text, 84, 600, 122, INK, WHO[who[0]][0] if who else "", 0)
                lay_text(image, layer, boxes, (W / 2, story.get("hook_y", SUB_Y - 40)), now, start if start > 0 else -9, end, 0 if start <= 0 else 13, 0.5)
            elif kind == "title":
                name, _, under = text.partition("\n")
                layer, boxes = written("", name, 78, 560, 110, GOLD, "", 3)
                y = story.get("title_y", SUB_Y)
                lay_text(image, layer, boxes, (W / 2, y), now, start, end, 0, 0.9)
                if under:
                    layer, boxes = written("", under, 36, 500, 60, INK, "", 2)
                    lay_text(image, layer, boxes, (W / 2, y + 92), now, start + 0.35, end, 0, 0.9)
            elif kind == "shout":       # 플레이 쇼츠의 굵은 글. 박에 맞춰 한꺼번에 박힙니다. 첫 장부터 있는 글은 그대로 서 있습니다
                stamp(image, shouted(text, story.get("shout", 116)), (W / 2, story.get("shout_y", 430)), popped(now - start) if start > 0 else 1.0, min(1.0, (end - now) / 0.1))
            elif kind == "note":        # 때와 곳을 알리는 작은 글. 화면의 위쪽입니다
                layer, boxes = written("", text, 50, 560, 76, GOLD, "", 4)
                lay_text(image, layer, boxes, (W / 2, story.get("note_y", 270)), now, start if start > 0 else -9, end, 0, 0.6)


# --- 묶기 ---

def veil(story, image, now, bright):
    """온 화면이 어두워지거나 밝아집니다: fades 의 [시작, 끝, 처음의 짙기, 마지막의 짙기[, 색]]. 색을 적으면 어둠 대신 그 빛으로 덮습니다(bright)."""
    for start, end, a, b, *tint in story.get("fades", []):
        if bool(tint) == bright and (start <= now <= end or (now > end and b > 0 and end == max(f[1] for f in story["fades"]))):
            part = min(max((now - start) / (end - start), 0), 1)
            image = Image.blend(image, Image.new("RGB", (W, H), tint[0] if tint else (4, 3, 8)), a + (b - a) * part)
    return image


def frame(story, index):
    now = index / FPS
    cuts = story["cuts"]
    k = max(j for j, cut in enumerate(cuts) if cut["at"] <= now + 1e-6)
    cut = cuts[k]
    image = cut_frame(story, cut, now - cut["at"])
    mix = cut.get("mix", 0)
    if k and mix and now - cut["at"] < mix:       # 앞 컷이 아직 비칩니다
        part = max(now - cut["at"], 0) / mix
        image = Image.blend(cut_frame(story, cuts[k - 1], now - cuts[k - 1]["at"]), image, part * part * (3 - 2 * part))
    image = veil(story, image, now, False)
    dim = story.get("scrim", 0.34)
    dim = round(along(dim, now)[0], 2) if isinstance(dim, list) else dim
    if dim:
        image = ImageChops.multiply(image, scrim(dim))
    image = veil(story, image, now, True)          # 빛은 자막 자리의 그늘까지 덮습니다
    if "over" in story:
        story["over"](image, now)
    lay_words(story, image, now)
    for start, end, a, b in story.get("curtains", []):   # 글까지 함께 어두워짐
        if start <= now <= end:
            image = Image.blend(image, Image.new("RGB", (W, H), (0, 0, 0)), a + (b - a) * (now - start) / (end - start))
    return image


def draw(job):
    """영상의 한 토막을 그려 소리 없는 조각으로 만듭니다."""
    name, first, last, part = job
    os.nice(8)            # 다른 일을 하는 컴퓨터를 느리게 하지 않습니다
    story = load(name)
    video = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-threads", "2",
                              "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-c:v", "libx264", "-crf", "14", "-preset", "fast", "-pix_fmt", "yuv420p",
                              "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709", part], stdin=subprocess.PIPE)
    for index in range(first, last):
        video.stdin.write(frame(story, index).tobytes())
    video.stdin.close()
    assert video.wait() == 0
    return part


def audio(path, start, seconds):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", f"{max(start, 0):.4f}", "-t", f"{seconds:.4f}", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def mix(story):
    """음악 위에 장면마다 녹음된 소리를 얹습니다. 컷이 서서히 넘어가면 소리도 함께 넘어갑니다."""
    total = story["sec"]
    sound = np.zeros((round(total * RATE), 2), np.float32)

    def add(clip, at, gain, fade_in, fade_out):
        a, b = max(1, round(fade_in * RATE)), max(1, round(fade_out * RATE))
        clip[:a] *= (np.linspace(0, 1, a) ** 1.4)[:len(clip), None]
        clip[-b:] *= (np.linspace(1, 0, b) ** 1.4)[-len(clip):, None]
        k = round(at * RATE)
        clip = clip[:max(0, len(sound) - k)]
        sound[k:k + len(clip)] += clip * gain

    for path, start, at, seconds, gain, fade_in, fade_out in story["songs"]:
        add(audio(path, start, min(seconds, total - at)), at, gain, fade_in, fade_out)
    for at, deep, back in story.get("dips", []):
        k, long = round(at * RATE), round(back * RATE)
        shape = 10 ** (-deep / 20 * (1 - np.linspace(0, 1, long, dtype=np.float32)) ** 1.5)
        sound[k:k + long] *= shape[:max(0, len(sound) - k), None]
    cuts = story["cuts"]
    for k, cut in enumerate(cuts):
        gain = cut.get("sound", 1.0)
        if "film" not in cut or not gain:
            continue
        film = story["films"][cut["film"]]
        folder = folder_of(film)
        done = json.loads((folder / "done").read_text())
        end = cuts[k + 1]["at"] + max(cuts[k + 1].get("mix", 0), 0.12) if k + 1 < len(cuts) else total
        if "pace" in cut:
            for at, clip in replayed(film, cut, end - cut["at"], story.get("gains", {})):
                add(clip, cut["at"] + at, gain, 0.004, 0.03)
            continue
        add(audio(folder / "sound.wav", cut.get("from", 0.0) - done["first"], end - cut["at"]), cut["at"], gain, max(cut.get("mix", 0), 0.05), max(cuts[k + 1].get("mix", 0), 0.12) if k + 1 < len(cuts) else 0.8)
    for name, at, seconds, gain in story.get("airs", []):
        one = audio(GAME / f"assets/sfx/{name}.ogg", 0, 60)
        long = round(min(seconds, total - at) * RATE)
        add(np.tile(one, (long // len(one) + 1, 1))[:long].copy(), at, gain, 1.0, 1.0)
    for row in story.get("sounds", []):
        path, at, gain = row[:3]
        path = Path(path) if "/" in str(path) else GAME / f"assets/sfx/{path}.ogg"
        add(audio(path, 0, 60), at, gain, 0.005, 0.05)
    return sound


def replayed(film, cut, long, gains):
    """빠르기를 바꾼 컷(pace)의 소리 [(컷의 몇 초, 소리), ...]. 녹음한 것을 늘이지 않고, 그때 난 소리(trace.json 의 heard)를 파일에서 다시 읽어 영상의 때에 놓습니다.
    느린 대목에서는 소리도 낮고 길어집니다. gains 는 소리마다 더하거나 뺄 크기(dB)입니다.
    여럿이 한꺼번에 맞으면 똑같은 소리가 그 수만큼 겹쳐 찢어지게 커지므로, 0.03초 안에 함께 난 같은 소리는 수의 제곱근만큼만 커지게 합니다."""
    outs, ins = [key[0] for key in cut["pace"]], [key[1] for key in cut["pace"]]
    out, crowds = [], []
    for at, name, db, pitch in json.loads((folder_of(film) / "trace.json").read_text())["heard"]:
        if not ins[0] - 0.4 <= at < ins[-1] or db + gains.get(name, 0) < -40:
            continue
        k = min(max(int(np.searchsorted(ins, at, "right")) - 1, 0), len(ins) - 2)
        speed = (ins[k + 1] - ins[k]) / (outs[k + 1] - outs[k])
        now = outs[k] + (at - ins[k]) / speed
        if now >= long - 0.02:
            continue
        clip = sfx(name)
        rate = pitch * min(max(speed, 0.25), 1.6) ** 0.45
        clip = np.stack([np.interp(np.arange(0, len(clip) - 1, rate), np.arange(len(clip)), clip[:, side]) for side in (0, 1)], axis=1).astype(np.float32)
        if now < 0:              # 컷이 시작되기 조금 전에 난 소리는 남은 데부터 들립니다
            clip, now = clip[round(-now * RATE):], 0.0
        if len(clip) > 400:
            crowd = next((one for one in crowds if one[0] == name and now - one[1] < 0.03), None)
            if crowd is None:
                crowd = [name, now, 0]
                crowds.append(crowd)
            crowd[2] += 1
            out.append((now, clip * 10 ** ((db + gains.get(name, 0)) / 20), crowd))
    return [(now, clip / crowd[2] ** 0.5) for now, clip, crowd in out]


@lru_cache(maxsize=64)
def sfx(name):
    return audio(GAME / f"assets/sfx/{name}.ogg", 0, 30)


def loudness(sound):
    """소리 전체의 크기(LUFS)."""
    told = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-i", "-", "-af", "ebur128", "-f", "null", "-"], input=sound.tobytes(), capture_output=True).stderr.decode()
    return float(told.rsplit("I:", 1)[1].split("LUFS")[0])


def told_of(story, sound):
    return "음악 위로 솟는 효과음: " + (", ".join(f"{at:.1f}초(+{over}dB)" for at, over in jutting(story, sound)) or "없음")


def jutting(story, sound):
    """효과음이 음악 위로 6dB 넘게 솟는 때 [(초, dB), ...]. 귀로 듣지 못하는 동안의 눈금입니다. 뜻한 소리(칼이 떨어짐, 불이 터짐)가 아니면 그 컷의 sound 를 줄입니다."""
    step = RATE // 2
    level = lambda clip: np.array([10 * np.log10((clip[k:k + step] ** 2).mean() + 1e-9) for k in range(0, len(clip) - step + 1, step)])
    whole, music = level(sound), level(mix({**story, "cuts": [], "sounds": [], "dips": []}))
    return [(k / 2, round(float(whole[k] - music[k]))) for k in range(len(whole)) if whole[k] - music[k] > 6 and whole[k] > np.median(whole)]


@lru_cache(maxsize=1)
def spoken():
    """게임에 나오는 모든 말(맵 json 의 글과 스크립트에 적힌 글). 띄어쓰기와 줄바꿈은 뺍니다."""
    found = []

    def dig(what):
        if isinstance(what, str):
            found.append(what)
        for one in what.values() if isinstance(what, dict) else what if isinstance(what, list) else []:
            dig(one)

    for path in (GAME / "assets/map").glob("*.json"):
        dig({k: v for k, v in json.loads(path.read_text()).items() if k not in ("props", "walk", "picture")})
    for path in (GAME / "scripts").rglob("*.gd"):
        found += re.findall(r'"((?:[^"\\]|\\.)*)"', path.read_text())
    return {re.sub(r"\s|\\n", "", text) for text in found if re.search("[가-힣]", text)}


def strays(story):
    """게임의 대사와 글자가 다른 자막 [(때, 말), ...]. 앞이나 뒤나 가운데의 문장을 뺀 것은 봐줍니다(줄이는 것은 됨)."""
    out = []
    for start, _, text in [(a, b, t) for a, b, _, t in story.get("lines", [])] + [(a, b, t) for a, b, kind, t, *_ in story.get("cards", []) if kind == "hook"]:
        parts = [part for part in re.split(r"(?<=[.?!…,])(?![.?!…,])", re.sub(r"\s", "", text)) if part]
        if not any(all(part in line for part in parts) for line in spoken()):
            out.append((start, text.replace("\n", " ")))
    return out


def module_of(name):
    path = Path(__file__).parent / "stories" / f"{name}.py"
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


@lru_cache(maxsize=2)
def load(name):
    global FPS
    story = module_of(name).STORY
    FPS = story.get("fps", 30)
    return story


def sheet_frame(job):
    name, index, wide = job
    image = frame(load(name), index)
    return image.resize((wide, round(wide * H / W)), Image.LANCZOS)


def main():
    name = sys.argv[1]
    flags = [a for a in sys.argv[2:] if a.startswith("--")]
    out = Path(next((a for a in sys.argv[2:] if not a.startswith("--")), ART / f"shorts/story/{name}.mp4"))
    story = load(name)
    for at, text in strays(story):
        print(f"게임에 없는 말입니다: {at:.1f}초 {text}")
    if "--lines" in flags:
        return
    only = next((f.split("=")[1].split(",") for f in flags if f.startswith("--film=")), None)
    for size in {tuple(f["size"]) for f in story["films"].values()}:
        stage(size)
    films = {n: f for n, f in story["films"].items() if only is None or n in only}
    hands = 1 if "--solo" in flags else 4          # 그림을 함께 그리는 수
    with ThreadPoolExecutor(min(hands, 2)) as pool:
        for told in pool.map(lambda one: shoot(one[0], one[1], "--again" in flags), films.items()):
            print(told, flush=True)
    if "--shoot" in flags:
        return
    if "--sound" in flags:
        sound = mix(story)
        path = CACHE / f"{name}.wav"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-i", "-", str(path)], input=sound.tobytes(), check=True)
        print(f"{path}  {len(sound) / RATE:.2f}초  소리 {loudness(sound):.1f} LUFS")
        print(told_of(story, sound))
        return
    edges(story)
    total = round(story["sec"] * FPS)
    still = next((f.split("=")[1] for f in flags if f.startswith("--still=")), None)
    if still:
        times = [float(v) for v in still.split(",")]
        with ProcessPoolExecutor(hands) as pool:
            tiles = list(pool.map(sheet_frame, [(name, min(round(t * FPS), total - 1), 720) for t in times]))
        page = Image.new("RGB", (len(tiles) * 726, tiles[0].height), "#222")
        for k, tile in enumerate(tiles):
            page.paste(tile, (k * 726, 0))
        page.save(CACHE / f"{name}_still.png")
        print(CACHE / f"{name}_still.png", page.size)
        return
    peek = next((f.split("=")[1] for f in flags if f.startswith("--look=")), None)
    if peek:
        nums = [float(v) for v in peek.split(",")]
        a, b, step = (0.0, story["sec"], nums[0]) if len(nums) == 1 else nums
        times = [t for t in np.arange(a, b - 1e-6, step)]
        wide = 270 if len(times) <= 14 else 200
        with ProcessPoolExecutor(hands) as pool:
            tiles = list(pool.map(sheet_frame, [(name, min(round(t * FPS), total - 1), wide) for t in times]))
        cols = min(len(tiles), 7 if wide == 270 else 9)
        rows = math.ceil(len(tiles) / cols)
        page = Image.new("RGB", (cols * (wide + 6), rows * (tiles[0].height + 24)), "#222")
        for k, (tile, t) in enumerate(zip(tiles, times)):
            x, y = (k % cols) * (wide + 6), (k // cols) * (tile.height + 24)
            page.paste(tile, (x, y + 20))
            ImageDraw.Draw(page).text((x + 4, y + 4), f"{t:.2f}", fill="white")
        path = CACHE / f"{name}_look.png"
        page.save(path)
        print(path, page.size)
        return
    out.parent.mkdir(parents=True, exist_ok=True)
    pieces = 4
    marks = [round(total * k / pieces) for k in range(pieces + 1)]
    jobs = [(name, a, b, f"{out}.{k}.mp4") for k, (a, b) in enumerate(zip(marks, marks[1:]))]
    with ProcessPoolExecutor(hands) as pool:
        parts = list(pool.map(draw, jobs))
    listing = Path(f"{out}.txt")
    listing.write_text("".join(f"file '{Path(p).resolve()}'\n" for p in parts))
    # 유튜브가 맞추는 크기(-14 LUFS)에 가깝게 올리고, 넘치는 순간만 누릅니다
    sound = mix(story)
    level = loudness(sound)
    gain = min(max(story.get("loud", -15.0) - level, -20), 20)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(listing), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-i", "-", "-map", "0:v", "-map", "1:a", "-c:v", "copy",
                    "-af", f"volume={gain:.2f}dB,alimiter=limit=0.89:level=false", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", str(out)], input=sound.tobytes(), check=True)
    for p in [*parts, listing]:
        Path(p).unlink()
    print(f"{out}  {total / FPS:.2f}초  소리 {level:.1f} → {level + gain:.1f} LUFS")
    print(told_of(story, sound))


if __name__ == "__main__":
    main()
