"""게임의 아이콘을 만듭니다: 창과 작업 표시줄의 그림(game/assets/icon.png)과 Windows 실행 파일의 그림(game/assets/icon.ico).

  uv run -q --no-project --with pillow python tools/art/app_icon.py

원본은 codex 가 그린 화덕과 모루(그림 폴더의 round-2027-01-01-readme/codex/icon.png)입니다.
"""
from pathlib import Path

from PIL import Image, ImageFilter

ART = Path.home() / "Documents/blacksmith-return-art/round-2027-01-01-readme/codex/icon.png"
OUT = Path(__file__).resolve().parents[2] / "game/assets"
SIZES = [16, 24, 32, 48, 64, 128, 256]


## 작은 크기에서는 둘레의 못과 불티가 뭉개지므로, 줄인 뒤에 살짝 또렷하게 합니다.
def small(image: Image.Image, size: int) -> Image.Image:
    done = image.resize((size, size), Image.LANCZOS)
    return done.filter(ImageFilter.UnsharpMask(0.6, 80, 0)) if size <= 48 else done


def main() -> None:
    image = Image.open(ART).convert("RGBA")
    image = image.crop(image.getbbox())
    side = max(image.size)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(image, ((side - image.width) // 2, (side - image.height) // 2))
    small(square, 256).save(OUT / "icon.png", optimize=True)
    icons = [small(square, size) for size in SIZES]
    icons[-1].save(OUT / "icon.ico", sizes=[(size, size) for size in SIZES], append_images=icons[:-1])
    print("icon.png 256, icon.ico", SIZES)


if __name__ == "__main__":
    main()
