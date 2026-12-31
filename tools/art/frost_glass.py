"""해돋이의 색유리(셋째 날의 끝). 벽의 유리만 햇빛을 뒤에서 받은 것처럼 켠 그림과, 그 유리를 지난 햇빛의 빛깔을 만듭니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/frost_glass.py <재료 폴더(round-2026-12-29-north/frost/kit)> game/assets/map

  glass_beam.png    유리를 지난 햇빛. 유리를 앞에서 본 모양 그대로이고, 위쪽일수록 바닥의 먼 데에 닿아 흐립니다. 깨진 구멍으로는 물들지 않은 햇빛이 듭니다.
                    바닥에 눕히고 빛줄기로 세우는 것은 게임이 합니다(scripts/world/sunrise.gd). 둘레의 PAD 만큼은 비어 있습니다
  glass_shaft.png   창에서 바닥까지 공기에 보이는 빛줄기(1/4 크기). 창의 모양을 바닥의 모양으로 옮겨 가며 겹친 것입니다. 놓이는 자리는 AIR
  glass_bloom.png   환해진 창의 둘레로 번지는 빛(1/4 크기)
벽의 조각마다 유리만 켠 그림(props/wall_glass_<k>_lit.png)은 frost_props.py 가 이 파일의 shining 으로 만듭니다.
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

SLANT = np.array([[1.0038, 0.0, 81.0], [0.473, 0.831, 96.6]], np.float32)      # 앞에서 본 유리(glass_light)의 점이 비스듬한 벽(wall_glass)의 어디인지. fit 이 여기서부터 꼭 맞춥니다
PAD = 24
SUN = np.array([255, 233, 190], np.float32)            # 깨진 구멍으로 바로 드는 햇빛
SOFT = [1.0, 2.2, 3.6, 5.2, 7.0]                       # 바닥에서 가까운 아래쪽부터 먼 위쪽까지, 흐려지는 정도
WALL = (4190, 1122)                                    # 벽의 그림(wall_glass)의 왼쪽 위가 놓이는 맵의 자리
FLOOR = np.array([[1.0, 2.67, 3017.0], [0.5, -1.23, 2182.0]], np.float32)      # 앞에서 본 유리의 점이 바닥의 어디에 비치는지(맵의 자리). sunrise.gd 의 FLOOR 와 같아야 합니다
AIR = (2980, 1080, 4580, 2380)                         # 빛줄기의 그림이 덮는 맵의 네모. sunrise.gd 의 AIR 와 같아야 합니다
LAYERS = 240


def fit(wall, pane):
    """앞에서 본 유리가 벽의 유리에 꼭 겹치는 자리."""
    grey = [cv2.cvtColor(np.array(one.convert("RGB")), cv2.COLOR_RGB2GRAY) for one in (wall, pane)]
    mask = (cv2.warpAffine(np.array(pane.getchannel("A")), SLANT, wall.size) > 200).astype(np.uint8)
    stop = (cv2.TERM_CRITERIA_EPS | cv2.TERM_CRITERIA_COUNT, 200, 1e-6)
    return cv2.findTransformECC(grey[1], grey[0], SLANT.copy(), cv2.MOTION_AFFINE, stop, cv2.erode(mask, np.ones((9, 9), np.uint8)), 5)[1]


def shining(wall, pane):
    """벽의 그림에서 유리만 남기고, 뒤에서 햇빛을 받은 것처럼 밝힙니다. 납으로 된 줄은 어두운 채로 둡니다."""
    a = np.array(wall).astype(np.float32)
    over = cv2.warpAffine(np.array(pane.getchannel("A")), fit(wall, pane), wall.size, flags=cv2.INTER_LINEAR) > 127
    c = a[..., :3] / 255
    light = np.clip((c.max(-1) - 0.16) / 0.5, 0, 1)[..., None]
    c = np.clip(c * (1 + 0.34 * light) + np.array([0.10, 0.075, 0.03], np.float32) * light, 0, 1)
    return Image.fromarray(np.dstack([c * 255, np.where(over & (a[..., 3] > 0), 255, 0)]).round().astype(np.uint8))


def beam(pane):
    """유리를 지난 햇빛의 빛깔."""
    a = np.array(pane).astype(np.float32)
    solid = a[..., 3] > 127
    arch = np.zeros(solid.shape, np.uint8)
    cv2.fillConvexPoly(arch, cv2.convexHull(np.argwhere(solid)[:, ::-1].astype(np.int32)), 1)
    c = np.where(solid[..., None], a[..., :3], SUN * arch[..., None]) / 255
    c = np.pad(np.clip(c ** 1.1 * 1.25, 0, 1.15), ((PAD, PAD), (PAD, PAD), (0, 0)))
    steps = np.stack([gaussian_filter(c, (s, s, 0)) for s in SOFT])
    far = np.clip(1 - (np.arange(c.shape[0]) - PAD) / pane.height, 0, 1)      # 1 이면 유리의 꼭대기, 바닥의 가장 먼 데
    k = far * (len(SOFT) - 1)
    low = np.clip(k.astype(int), 0, len(SOFT) - 2)
    part = (k - low)[:, None, None]
    rows = np.arange(c.shape[0])
    out = steps[low, rows] * (1 - part) + steps[low + 1, rows] * part
    return Image.fromarray((np.clip(out * (1 - 0.22 * far)[:, None, None], 0, 1) * 255).round().astype(np.uint8))


def shaft(wall, pane):
    """창에서 바닥까지의 빛줄기. 유리의 점마다 바닥으로 뻗는 길 위에 빛을 고루 뿌려 모읍니다."""
    glass = np.array(beam(pane)).astype(np.float32) / 255
    here = fit(wall, pane) + np.array([[0, 0, WALL[0]], [0, 0, WALL[1]]], np.float32)
    v, u = np.indices(glass.shape[:2])
    spots = np.stack([u.ravel() - PAD, v.ravel() - PAD, np.ones(u.size)]).astype(np.float32)
    wide, high = (AIR[2] - AIR[0]) // 4, (AIR[3] - AIR[1]) // 4
    out = np.zeros((high * wide, 3))
    for k in range(LAYERS):
        t = (k + 0.5) / LAYERS
        x, y = ((here * (1 - t) + FLOOR * t) @ spots - np.array([[AIR[0]], [AIR[1]]])) / 4
        cell = np.clip(y.astype(int), 0, high - 1) * wide + np.clip(x.astype(int), 0, wide - 1)
        for c in range(3):
            out[:, c] += np.bincount(cell, glass[..., c].ravel(), high * wide) * min(1, t / 0.1) * (1 - 0.45 * t)
    out = gaussian_filter(out.reshape(high, wide, 3), (1.6, 1.6, 0))
    return Image.fromarray((np.clip(out / np.percentile(out[out.max(-1) > out.max() * 0.05], 99.7), 0, 1) * 255).round().astype(np.uint8))


def bloom(wall, pane, out=80):
    lit = np.array(shining(wall, pane)).astype(np.float32)
    c = np.pad(lit[..., :3] * (lit[..., 3:] / 255), ((out, out), (out, out), (0, 0)))
    c = gaussian_filter(c, (26, 26, 0)) * 0.7 + gaussian_filter(c, (9, 9, 0)) * 0.3
    return Image.fromarray(c.clip(0, 255).astype(np.uint8)).resize((c.shape[1] // 4, c.shape[0] // 4), Image.BOX)


def main():
    kit, to = Path(sys.argv[1]), Path(sys.argv[2])
    wall, pane = [Image.open(kit / f"{name}.png").convert("RGBA") for name in ("wall_glass", "glass_light")]
    beam(pane).save(to / "glass_beam.png", optimize=True)
    shaft(wall, pane).save(to / "glass_shaft.png", optimize=True)
    bloom(wall, pane).save(to / "glass_bloom.png", optimize=True)
    print("유리의 자리", fit(wall, pane).round(4).tolist())


if __name__ == "__main__":
    main()
