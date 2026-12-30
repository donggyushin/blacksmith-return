"""안개의 결(game/assets/map/mist_grain.png). 가로세로로 이어 붙여도 이음매가 없는 256x256 의 무늬 한 장입니다.
빨강은 크게 뭉게뭉게한 덩이, 초록은 그 안의 잔결이고, 둘 다 밝기가 고르게(어두운 점과 밝은 점의 수가 같게) 퍼져 있어 셰이더에서 문턱을 정하기 쉽습니다.
쓰는 곳은 assets/shaders/mist.gdshaderinc 입니다.

    uv run --no-project --with pillow --with numpy python tools/art/mist_grain.py [내보낼 폴더]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SIDE = 256
SEED = 20261231


def lattice(cells, dice):
    """cells x cells 의 제멋대로인 값을 부드럽게 이은 무늬. 가장자리가 맞은편과 이어집니다."""
    dots = dice.random((cells, cells))
    at = np.arange(SIDE) / SIDE * cells
    low = np.floor(at).astype(int)
    part = at - low
    part = part * part * (3 - 2 * part)
    a, b = low % cells, (low + 1) % cells
    top = dots[a][:, a] * (1 - part) + dots[a][:, b] * part
    bottom = dots[b][:, a] * (1 - part) + dots[b][:, b] * part
    return top * (1 - part[:, None]) + bottom * part[:, None]


def cloud(cells, dice):
    """굵은 결에 잔결을 차츰 옅게 겹칩니다."""
    out, much = np.zeros((SIDE, SIDE)), 1.0
    for many in cells:
        out += (lattice(many, dice) - 0.5) * much
        much *= 0.52
    return out


def bent(picture, x, y):
    """그림을 점마다 (x, y) 만큼 옮겨 읽어, 연기처럼 말리게 합니다."""
    rows, cols = np.mgrid[0:SIDE, 0:SIDE]
    u, v = cols + x, rows + y
    left, up = np.floor(u).astype(int), np.floor(v).astype(int)
    fx, fy = u - left, v - up
    pick = lambda r, c: picture[r % SIDE, c % SIDE]
    return (pick(up, left) * (1 - fx) + pick(up, left + 1) * fx) * (1 - fy) + (pick(up + 1, left) * (1 - fx) + pick(up + 1, left + 1) * fx) * fy


def even(picture):
    """밝기의 차례만 남기고 0~255 에 고르게 폅니다."""
    rank = np.empty(SIDE * SIDE)
    rank[np.argsort(picture, axis=None)] = np.linspace(0, 255, SIDE * SIDE)
    return rank.reshape(SIDE, SIDE).round().astype(np.uint8)


def main():
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "game/assets/map")
    dice = np.random.default_rng(SEED)
    swirl = [cloud((4, 8), dice) * 26 for _ in range(2)]
    big = bent(cloud((4, 8, 16, 32, 64), dice), *swirl)
    fine = bent(cloud((10, 20, 40, 80), dice), swirl[1] * 0.4, swirl[0] * 0.4)
    Image.fromarray(np.dstack([even(big), even(fine), np.zeros((SIDE, SIDE), np.uint8)])).save(folder / "mist_grain.png", optimize=True)


if __name__ == "__main__":
    main()
