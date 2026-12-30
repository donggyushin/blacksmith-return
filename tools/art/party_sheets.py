"""북쪽 길에서 함께 싸우는 동료와 그곳의 괴물을 PixelLab 에서 내려받은 장으로 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/party_sheets.py [이름[/동작]...] [--look <그림>]

줄은 S SE E NE N NW W SW 입니다. 사람은 칸 256·발 (128, 200) 이고, 괴물의 칸과 발은 CELLS 에 있습니다(scripts/actors/figure.gd 의 CELLS 와 같아야 함).
내려받기는 그림 폴더의 round-2026-12-29-north/pixellab/pull.sh 이고, 뽑은 이름과 PixelLab 의 id 는 그 폴더의 ids.txt, 뽑은 방법은 NOTES.md 에 있습니다.
장마다의 뜻(젖히기, 맞는 순간, 거두기)은 그림 폴더의 round-2026-12-29-north/DOC_party.md 1장에 있고, 코드의 표(ACTS)와 맞아야 합니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
import village_sheets as sheets  # noqa: E402

RAW = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/pixellab/raw"
sheets.ART = RAW
DIRS, OUT, TURNED, clean = sheets.DIRS, sheets.OUT, sheets.TURNED, sheets.clean
PERSON = (256, (128, 200))      # 칸, 발의 자리
CELLS = {"brute": (256, (128, 218)), "hornet": (192, (96, 168))}
# 앞을 보는 세 방향만 뽑은 동작에서, 방향마다 대신 쓰는 가까운 방향
FRONT = {"south": "south", "south-east": "south-east", "east": "south-east", "north-east": "south-east", "north": "south", "north-west": "south-west", "west": "south-west", "south-west": "south-west"}
# 왼쪽 세 방향을 오른쪽을 뒤집어 씀. PixelLab 이 베는 동안 몸을 엉뚱한 쪽으로 돌린 방향입니다
MIRROR = {"north-west": "north-east", "west": "east", "south-west": "south-east"}
REED = {"from": "reed_sword", "like": ("reed", "idle"), "turn": TURNED}
ELF = {"from": "elf_bow", "like": ("elf", "idle")}
PRIEST = {"from": "priest", "like": ("priest", "idle")}
BRUTE = {"from": "brute", "alone": True}
HORNET = {"from": "hornet", "alone": True, "glass": True}


def rise(down):
    """주저앉는 장을 거꾸로 돌려 일어서는 여섯 장으로 만듭니다(0 은 앉은 자세, 5 는 선 자세)."""
    return {d: [row[4], row[3], row[2], row[1], row[0], "stand"] for d, row in down.items()}


def combo(name, picks, again={}):
    """앞 동작의 끝 장에서 이어 뽑은 폴더(raw/reed_<이름>_<방향>)의 장. again 은 다시 뽑은 방향의 폴더 이름 끝에 붙는 글자입니다."""
    return {d: [f"=reed_{name}_{d}{again.get(d, '')}:{k}" for k in row] for d, row in picks.items()}


def drawn(motion, rows):
    """에일라의 새 동작이 쓰는 장: 방향마다 raw/elf_<동작>_<방향>/ 의 번호. "volley:15" 처럼 적으면 같은 방향의 다른 동작의 장입니다."""
    def frame(d, k):
        other, _, number = str(k).rpartition(":")
        return f"=elf_{other or motion}_{d}:{number}"
    return {d: [frame(d, k) for k in row] for d, row in rows.items()}


# 주저앉는 여덟 장. 앞의 다섯이 무너지는 장, 뒤의 셋이 앉아서 숨을 몰아쉬는 장입니다(머리가 가장 높은 장, 가운데, 가장 낮은 장)
DOWN = {
    "reed": {"south": [1, 2, 3, 4, 7, 8, 10, 13], "south-east": [1, 2, 3, 4, 6, 10, 12, 15], "east": [1, 2, 3, 4, 6, 10, 11, 12], "north-east": [1, 2, 3, 4, 6, 18, 20, 23],
             "north": [1, 2, 3, 4, 6, 9, 10, 12], "north-west": [1, 2, 3, 4, 7, 12, 14, 17], "west": [2, 3, 4, 5, 7, 19, 21, 24], "south-west": [1, 2, 3, 4, 7, 12, 15, 18]},
    "elf": {"south": [1, 2, 3, 4, 5, 6, 8, 11], "south-east": [1, 2, 3, 4, 5, 10, 12, 14], "east": [2, 3, 4, 5, 6, 9, 11, 13], "north-east": [3, 4, 5, 6, 8, 11, 13, 15],
            "north": [2, 3, 4, 5, 6, 11, 13, 16], "north-west": [1, 2, 3, 4, 5, 9, 10, 12], "west": [1, 2, 3, 4, 5, 7, 9, 12], "south-west": [1, 2, 3, 4, 5, 8, 10, 12]},
    "priest": {"south": [1, 2, 3, 4, 5, 6, 7, 9], "south-east": [1, 2, 3, 4, 5, 6, 7, 9], "east": [2, 3, 4, 5, 6, 7, 8, 9], "north-east": [1, 2, 3, 4, 5, 6, 8, 10],
               "north": [1, 2, 3, 4, 5, 6, 8, 10], "north-west": [1, 2, 3, 4, 5, 11, 13, 16], "west": [2, 3, 4, 5, 6, 7, 9, 12], "south-west": [1, 2, 3, 4, 5, 8, 10, 13]},
}
# 표의 칸
#   from   내려받은 폴더, clip 뽑은 동작의 이름, turn PixelLab 의 방향 이름이 밀려 있을 때(리드), like 자리와 크기를 맞출 이미 있는 시트
#   pick   방향(게임의 방향)마다 쓸 장. 숫자는 그 방향의 장, "north-west:10" 은 다른 방향의 장, "dive/east:3" 은 다른 동작의 장, 끝에 ~ 를 붙이면 뒤집은 것, "stand" 는 선 그림
#          "@폴더:3" 은 따로 뽑은 그림 폴더의 장, "=폴더:3" 은 게임의 칸을 그대로 시작 그림으로 주고 뽑은 폴더의 장(칸에 그대로 얹음)
#          "!폴더/동작/방향:3" 은 같은 인물의 다른 상태(PixelLab 의 state)를 받은 폴더의 장. 상태끼리는 그림의 가운데가 같아 자리가 저절로 맞음
#   swap   맞은편을 통째로 뒤집어 쓰는 방향
#   alone  가장 큰 덩어리만 남김(날아가는 화살, 약병, 튀는 돌을 지움), patch 장의 네모를 다른 장에서 옮겨 옴(village_sheets.py 의 opened)
#   dim    {(방향, 장): 네모} 안의 희게 빛나는 점을 다른 방향의 바위와 같은 회갈색으로 가라앉힘
#   wipe   {방향 또는 (방향, 장): 네모} 안의 흙빛과 검은 점을 지우고 몸의 테두리를 다시 두름(발에 붙어 있는 파인 땅)
#   sheath {(폴더, 장): 네모} 안에서 가장 큰 흰 덩어리를 칼집의 갈색으로 칠함, bare 는 그 덩어리를 지움(칼을 뽑기 전에 드러난 칼날)
#   level  떨어지며 떠오른 장을 내려, 몸의 맨 아래가 그림의 가운데에서 이만큼 밑에 오게 함(높이는 게임이 정함)
#   glass  날개의 막을 비치게 함(테두리와 맥은 그대로)
#   pale   칼자국과 칼날의 빛깔을 옅은 회색 하나로 맞춤(PixelLab 이 방향마다 초록이나 분홍을 섞음)
#   haze   칼집으로 친 자국의 빛깔을 옅은 회색 하나로 맞춤(살구빛, 분홍, 풀빛이 섞여 나옴)
#   trim   {(폴더, 장): 네모} 안의 밝은 점을 지움(몸 뒤로 길게 삐져나온 찌른 자국의 꼬리)
#   ash    {(폴더, 장): [x0, y0, x1, y1, 폭]} 두 점을 잇는 선 가까이의 누런 점을 옅은 회색으로(외투의 빛깔로 잘못 그려진 자국)
#   tan    {(폴더, 장): 네모들} 안의 푸른 회색을 갈색으로(바지와 소매가 잘못 칠해진 것)
#   calm   뒷모습 세 줄의 새빨간 점(목도리와 조끼가 잘못 칠해진 것)을 갈색으로 가라앉힘
#   "=폴더:3|x0,y0,x1,y1" 처럼 적으면 그 장에 두 점을 잇는 가는 찌른 자국을 그려 넣음(PixelLab 이 자국을 너무 두껍게 그렸거나 그리지 않은 방향)
SHEETS = {
    # 리드. 베기와 찌르기는 여덟 장: 젖히기 셋(0~2), 맞는 순간(3), 버티기 둘(4, 5), 거두기 둘(6, 7)
    # 북동과 북의 앞 여섯 장은 선 자세와 벤 자세 사이를 다시 뽑은 것(reed_slash1_*). 처음 것은 몸이 앞으로 돌아오며 흰 셔츠와 푸른 바지가 드러났습니다
    ("reed", "slash"): {**REED, "clip": "slash", "pale": True, "calm": True, "swap": MIRROR, "pick": {
        "south": [2, 4, 6, 7, 8, 10, 14, 15], "south-east": [2, 3, 4, 5, 6, 8, 13, 14], "east": [2, 3, 4, 6, 7, 9, 13, 14],
        "north-east": [*(f"=reed_slash1_north-east:{k}" for k in (4, 6, 7, 8, 9, 11)), 13, 15],
        "north": [*(f"=reed_slash1_north:{k}" for k in (3, 5, 7, 8, 9, 11)), 13, 15]}},
    # 북쪽은 몸을 돌려 버려서, 선 그림과 찌른 자세의 사이를 따로 채운 것(reed_north_thrust)을 씁니다
    ("reed", "thrust"): {**REED, "clip": "thrust", "pale": True, "alone": True, "pick": {
        "south": [1, 2, 2, 3, 4, 8, 14, 15], "south-east": [2, 3, 4, 6, 7, 9, 14, 15], "east": [3, 4, 5, 7, 8, 9, 13, 14], "north-east": [1, 3, 4, 6, 7, 9, 14, 15],
        "north": [f"@reed_north_thrust:{k}" for k in (4, 7, 9, 11, 12, 12, 10, 2)],
        "north-west": [1, 2, 4, 5, 6, 8, 13, 15], "west": [2, 3, 4, 8, 9, 10, 13, 14], "south-west": [3, 4, 4, 8, 9, 10, 13, 15]}},
    ("reed", "dash"): {**REED, "clip": "dash", "alone": True},
    # 이어 치기(그림 폴더의 COMBO.md). 앞 동작의 끝 장을 시작 그림으로 주고 뽑아 자세와 자리가 이어집니다. 짜임은 베기와 같은 여덟 장이고, 왼쪽 세 방향은 오른쪽을 뒤집은 것입니다
    ("reed", "slash2"): {**REED, "clip": "ready", "calm": True, "pale": True, "swap": MIRROR, "pick": combo("slash2", {
        "south": [2, 4, 5, 6, 7, 9, 14, 15], "south-east": [2, 4, 6, 7, 8, 10, 15, 16], "east": [2, 4, 5, 6, 7, 9, 15, 16], "north-east": [2, 3, 5, 6, 7, 9, 14, 15], "north": [4, 6, 8, 9, 10, 12, 14, 15]})},
    # 연달아 찌르기: 당김(0, 1), 찌름(2), 반쯤 당김(3), 찌름(4), 당김(5), 거두기(6, 7). 게임이 2, 4, 2 의 차례로 세 번 찌릅니다. 북쪽은 돌진 찌르기의 장을 섞었습니다
    ("reed", "flurry"): {**REED, "clip": "ready", "calm": True, "pale": True, "alone": True, "swap": MIRROR, "pick": {**combo("flurry", {
        "south": [1, 1, 2, 6, 7, 11, 14, 15], "south-east": [4, 6, 7, 9, 13, 12, 14, 15], "east": [1, 2, 3, 5, 7, 6, 13, 14], "north-east": [3, 5, 6, 10, 13, 12, 14, 15]}),
        "north": ["=reed_lunge_north:1", "=reed_lunge_north:2", "=reed_lunge_north:7|150,170,117,24", "=reed_lunge_north:15", "=reed_flurry_north:8|92,176,204,56", "=reed_lunge_north:2", "=reed_flurry_north:9", "=reed_flurry_north:15"]},
        "trim": {("reed_flurry_east", 3): (0, 0, 44, 256), ("reed_flurry_east", 7): (0, 0, 44, 256), ("reed_flurry_north-east", 6): (0, 150, 58, 256), ("reed_flurry_north-east", 13): (0, 150, 58, 256)}},
    # 돌진 찌르기: 몸을 낮춰 힘을 모음(0~2), 온몸을 던져 찌름(3), 그 자세로 미끄러짐(4, 5), 일어섬(6, 7). 앞으로 미끄러지는 것은 게임이 합니다
    ("reed", "lunge"): {**REED, "clip": "ready", "calm": True, "pale": True, "alone": True, "swap": MIRROR, "pick": combo("lunge", {
        "south": [1, 2, 3, 5, 6, 9, 15, 16], "south-east": [1, 2, 3, 5, 6, 9, 14, 15], "east": [1, 2, 4, 5, 6, 9, 14, 15], "north-east": [1, 2, 4, "7|72,190,236,47", 7, 10, 14, 15], "north": [1, 2, 4, "7|156,196,117,24", 7, 10, 14, 15]}, {"east": "2"})},
    # 회피: 떠오름(0), 낮게 떠서 비켜남(1~3), 낮게 내려앉아 미끄러짐(4, 5), 일어섬(6, 7)
    ("reed", "dodge"): {**REED, "clip": "ready", "calm": True, "alone": True, "swap": MIRROR, "pick": combo("dodge", {
        "south": [1, 2, 4, 5, 6, 8, 10, 11], "south-east": [1, 3, 4, 5, 6, 8, 10, 11], "east": [1, 2, 3, 4, 5, 7, 10, 11], "north-east": [1, 3, 5, 6, 7, 9, 10, 11], "north": [1, 2, 3, 4, 5, 7, 10, 11]}, {"east": "2"}),
        "tan": {("reed_dodge_north", k): [(60, 140, 158, 226), (158, 180, 200, 226)] for k in (5, 6, 7, 8, 9)}},
    # 칼집째의 이어 치기와 회피(왕말벌과의 첫 싸움). 첫 단은 숯가마에서 불려 와 손목을 칠 때도 씁니다
    ("reed", "strike"): {**REED, "clip": "ready", "calm": True, "alone": True, "haze": True, "swap": MIRROR, "pick": combo("strike1", {
        "south": [2, 3, 4, 6, 7, 9, 14, 15], "south-east": [2, 3, 4, 5, 6, 9, 13, 14], "east": [3, 4, 5, 6, 7, 10, 14, 15], "north-east": [2, 3, 4, 5, 6, 9, 14, 15], "north": [2, 3, 4, 5, 6, 9, 14, 15]}),
        "ash": {("reed_strike1_north", 5): [(174, 84, 213, 49, 13), (45, 151, 122, 104, 8)], ("reed_strike1_north", 6): [(39, 155, 126, 110, 3), (150, 95, 180, 74, 2)]}},
    ("reed", "strike3"): {**REED, "clip": "ready", "calm": True, "alone": True, "haze": True, "swap": MIRROR, "pick": combo("strike3", {
        "south": [1, 3, 5, 8, 10, 12, 14, 15], "south-east": [3, 4, 6, 8, 9, 12, 14, 15], "east": [4, 5, 7, 9, 10, 12, 14, 15], "north-east": [3, 4, 6, 7, 8, 10, 14, 15], "north": [4, 5, 7, 9, 10, 12, 14, 15]}),
        "ash": {("reed_strike3_south", 8): [(128.5, 0, 128.5, 219, 1)]}},
    ("reed", "strike2"): {**REED, "clip": "ready", "calm": True, "alone": True, "haze": True, "swap": MIRROR, "pick": combo("strike2", {
        "south": [3, 5, 6, 7, 8, 10, 14, 15], "south-east": [3, 5, 6, 7, 8, 10, 14, 15], "east": [3, 5, 6, 7, 8, 10, 14, 15], "north-east": [4, 5, 6, 7, 8, 10, 14, 15], "north": [1, 2, 3, 5, 6, 8, 14, 15]}, {"east": "2"})},
    ("reed", "dodge_sheathed"): {**REED, "clip": "ready", "calm": True, "alone": True, "swap": MIRROR, "pick": combo("dodgesh", {
        "south": [1, 2, 3, 4, 5, 7, 10, 11], "south-east": [1, 2, 3, 4, 5, 8, 10, 11], "east": [1, 2, 4, 5, 6, 8, 10, 11], "north-east": [1, 2, 3, 4, 5, 7, 9, 11], "north": [1, 2, 3, 4, 5, 7, 9, 11]})},
    # 칼을 겨눈 채 숨쉬기(되풀이). 북쪽은 몸을 돌리지 않게 따로 뽑은 것(guardback), 북서쪽은 북동쪽을 뒤집은 것입니다
    ("reed", "ready"): {**REED, "clip": "ready", "alone": True, "pick": {
        "south": range(4, 12), "south-east": range(8, 16), "east": range(6, 14), "north-east": range(8, 16), "north": [f"guardback/north:{k}" for k in (6, 7, 8, 9, 10, 11, 13, 14)],
        "north-west": [f"north-east:{k}~" for k in range(8, 16)], "west": [4, 5, 6, 8, 9, 10, 11, 13], "south-west": range(4, 12)}},
    ("reed", "hurt"): {**REED, "clip": "hurt", "alone": True, "pick": {
        "south": [1, 2, 4, 6], "south-east": [4, 5, 7, 8], "east": [2, 3, 5, 7], "north-east": [5, 6, 7, 8], "north": [6, 6, 7, 8], "north-west": [3, 4, 5, 7], "west": [1, 2, 4, 6], "south-west": [3, 4, 5, 7]}},
    # 칼을 뽑기는 여덟 장: 손잡이를 쥐고 낮춤(0~2), 뽑아 올림(3~5), 겨눈 자세로(6, 7. 바로 ready 로 이어짐). 선 그림과 겨눈 그림의 사이를 채워 뽑은 것입니다
    ("reed", "draw"): {**REED, "clip": "ready", "alone": True, "pick": {
        d: [f"=reed_draw_{d}:{k}" for k in row] for d, row in {
            "south": [2, 3, 5, 7, 8, 9, 10, 12], "south-east": [2, 3, 5, 7, 8, 9, 10, 12], "east": [2, 3, 5, 8, 9, 10, 11, 12], "north-east": [1, 2, 4, 6, 8, 9, 10, 12],
            "north": [2, 4, 5, 6, 8, 9, 10, 12], "north-west": [2, 4, 5, 7, 9, 10, 11, 12], "west": [1, 2, 4, 7, 8, 9, 10, 12], "south-west": [1, 2, 4, 6, 7, 8, 9, 12]}.items()},
        "sheath": {("reed_draw_north-east", k): (56, 120, 130, 216) for k in (2, 4, 6, 8)},
        "bare": {("reed_draw_north", 6): (40, 120, 118, 200), ("reed_draw_north-west", 7): (150, 150, 190, 224), ("reed_draw_north-west", 9): (150, 146, 190, 224)}},
    # 이가 나간 칼날을 들여다보기는 여섯 장: 칼을 들어 올림(0~2), 손끝을 댐(3, 4), 들여다봄(5. 여기서 멈춤). 앞을 보는 세 방향만 뽑았고 나머지 줄은 가까운 방향의 그림입니다
    ("reed", "inspect"): {**REED, "clip": "inspect", "alone": True, "pick": {
        d: [f"{near}:{k}" for k in (2, 3, 5, 7, 8, 12)] for d, near in FRONT.items()}},
    # 주저앉기는 무릎이 꺾여(0~4) 한 손으로 땅을 짚고 숨을 몰아쉼(5~7, 되풀이), 일어서기는 그것을 거꾸로 돌린 것입니다
    ("reed", "down"): {**REED, "clip": "down", "alone": True, "pick": DOWN["reed"]},
    ("reed", "rise"): {**REED, "clip": "down", "alone": True, "pick": rise(DOWN["reed"])},
    # 에일라. 새로 뽑은 넷(shoot, shoot2, volley, flip)은 게임의 칸(발 128, 200)을 그대로 시작 그림으로 주고 방향마다 따로 뽑은 것입니다.
    # 날아가는 화살은 게임이 그리므로, 화살이 남은 장은 지운 것을 100 을 더한 번호로 같은 폴더에 두었습니다. 북동쪽은 북서쪽을 뒤집은 것입니다
    # 첫째 화살(shoot)은 여덟 장: 한 발 내딛으며 화살을 메김(0, 1), 온몸을 젖혀 당김(2, 3. 3에서 겨눔), 놓은 순간(4), 버티기(5), 내리고 바로 섬(6, 7)
    ("elf", "shoot"): {**ELF, "clip": "shoot", "swap": {"north-east": "north-west"}, "pick": drawn("shoot", {
        "south": [1, 2, 4, 7, 108, 10, 15, 16], "south-east": [1, 3, 6, 8, 111, 112, 15, 16], "east": [101, 4, 6, 8, 111, 13, 15, 16], "north": [1, 3, 5, 6, 108, 9, 15, 16],
        "north-west": [2, 3, 5, 7, "hold:1", "hold:2", "hold:7", "hold:8"], "west": [102, 103, 104, 6, 10, 12, 15, 16], "south-west": [102, 103, 106, 108, 111, 13, 15, 16]})},
    # 둘째 화살(shoot2)은 여덟 장: 버티던 자세에서 한쪽 무릎을 꿇으며 메김(0, 1), 활을 눕혀 당김(2, 3), 놓은 순간(4), 버티기(5), 일어섬(6, 7)
    ("elf", "shoot2"): {**ELF, "clip": "shoot", "swap": {"north-east": "north-west"}, "pick": drawn("shoot2", {
        "south": [4, 6, 108, 112, 113, 115, "shoot:15", 16], "south-east": [102, 103, 105, 110, 112, 113, 115, 16], "east": [1, 3, 5, 9, 112, 13, "volley:15", 16], "north": [2, 4, 8, 10, 112, 13, "shoot:15", 16],
        "north-west": [3, 4, 7, 110, 11, 12, "volley:15", 16], "west": [2, 3, 7, 10, 12, 13, "volley:15", 16], "south-west": [2, 4, 6, 10, 111, 12, 15, 16]})},
    # 셋째는 뛰어올라 화살 셋을 한꺼번에(volley) 쏘는 열 장: 웅크리며 셋을 메김(0, 1), 떠올라 당김(2~4), 놓은 순간(5. 가장 높이 떠 있음), 내려옴(6, 7), 내려앉아 바로 섬(8, 9)
    ("elf", "volley"): {**ELF, "clip": "shoot", "swap": {"north-east": "north-west"}, "clear": {2: 12, 3: 30, 4: 39, 5: 42, 6: 34, 7: 18}, "pick": drawn("volley", {
        "south": [1, 4, 5, 7, 9, 111, 111, 111, 14, "shoot:15"], "south-east": [102, 4, 5, 7, 10, 111, 12, 12, 13, "shoot2:115"], "east": [2, 3, 4, 6, 8, 109, 11, 11, 13, 15],
        "north": [101, 3, 5, 108, 111, 12, 12, 12, 13, 15], "north-west": [2, 4, 5, 8, 9, 110, 11, 12, 13, 15], "west": [3, 5, 6, 7, 9, 110, 12, 13, 14, 15], "south-west": [3, 5, 6, 7, 9, 110, 12, 12, 13, 15]})},
    # 재주를 넘어 피하기(flip)는 열 장: 웅크림(0), 공중에서 한 바퀴(1~7. 남쪽과 북쪽은 옆으로, 나머지는 뒤로), 한쪽 무릎으로 내려앉음(8, 9. shoot2 로 바로 이어짐)
    ("elf", "flip"): {**ELF, "clip": "shoot", "swap": {"north-east": "north-west"}, "lift": {1: 10, 2: 22, 3: 30, 4: 32, 5: 28, 6: 20, 7: 8}, "pick": drawn("flip", {
        "south": [1, 3, 4, 6, 8, 9, 10, 12, 13, "shoot2:115"], "south-east": ["volley:15", 2, 3, 5, 7, 9, 11, 12, 14, 16], "east": ["volley:13", 3, 4, 6, 8, 10, 12, 13, 15, 16], "north": [1, 3, 4, 6, 8, 10, 11, 13, 15, 16],
        "north-west": [1, 2, 3, 5, 7, 9, 10, 11, 13, 15], "west": [1, 102, 4, 5, 7, 9, 10, 12, 14, 16], "south-west": [1, 102, 3, 4, 6, 7, 9, 11, 13, 15]})},
    ("elf", "dash"): {**ELF, "clip": "dash", "alone": True},
    ("elf", "ready"): {**ELF, "clip": "ready"},
    # 물러나는 도약은 여섯 장: 웅크림(0), 떠 있음(1~3), 디딤(4), 바로 섬(5)
    ("elf", "hop"): {**ELF, "clip": "hop", "alone": True, "pick": {"all": [4, 6, 7, 8, 10, 12], "east": [4, 7, 8, 9, 10, 12], "north-east": [5, 6, 7, 8, 10, 12]}},
    ("elf", "hurt"): {**ELF, "clip": "hurt", "alone": True, "pick": {
        "south": [3, 4, 5, 6], "south-east": [3, 4, 5, 6], "east": [4, 5, 6, 7], "north-east": [4, 5, 6, 7], "north": [2, 3, 5, 6], "north-west": [2, 3, 5, 6], "west": [3, 4, 5, 6], "south-west": [2, 3, 5, 6]}},
    ("elf", "down"): {**ELF, "clip": "down", "alone": True, "pick": DOWN["elf"]},
    ("elf", "rise"): {**ELF, "clip": "down", "alone": True, "pick": rise(DOWN["elf"])},
    # 토비. 던지기는 여덟 장: 약병을 꺼내 젖히기 셋(0~2), 손을 떠난 순간(3), 버티기 둘(4, 5), 거두기 둘(6, 7). 날아가는 약병은 게임이 그리므로 지웁니다
    ("priest", "toss"): {**PRIEST, "clip": "toss", "alone": True, "pick": {
        "south": [3, 5, 6, 11, 12, 13, 15, 16], "south-east": [4, 5, 6, 8, 9, 10, 12, 14], "east": [5, 6, 7, 9, 10, 11, 13, 14], "north-east": [6, 8, 11, 12, 13, 14, 15, 16],
        "north": [1, 2, 9, 10, 11, 12, 12, "stand"], "north-west": [3, 7, 9, 11, 12, 13, 14, 15], "west": [4, 6, 8, 10, 11, 12, 13, 14], "south-west": [4, 5, 8, 10, 11, 12, 13, 14]},
        "patch": {("south", 11): (138, 68, 173, 101, 14), ("south", 12): (147, 96, 184, 131, 14), ("south", 13): (153, 125, 190, 162, 11)}},
    # 주인공이 쓰러진 동료에게 왼손을 내밀기는 여섯 장: 굽힘(0, 1), 붙잡고 기다림(2, 3, 되풀이), 일으켜 세움(4, 5). 대검을 든 것은 hero_great_sheets.py 가 묶습니다
    ("hero", "help"): {"from": "hero", "like": ("hero", "idle"), "clip": "helpup", "alone": True, "pick": {"all": [2, 3, 5, 7, 10, 11]}},
    # 큰 괴물. 공격은 우두머리의 시트와 같은 짜임: 젖히기 셋(0~2), 치는 장 넷(3~6), 친 뒤 둘(7, 8)
    # 맞기는 네 장: 맞은 순간(0), 버티기(1), 바로 섬(2, 3). PixelLab 이 때리는 물건을 함께 그린 장은 뺍니다
    ("priest", "hurt"): {**PRIEST, "clip": "hurt", "alone": True, "pick": {
        "south": [2, 3, 5, 7], "south-east": [2, 3, 5, 7], "east": [2, 3, 5, 7], "north-east": [2, 3, 5, 7], "north": [4, 5, 7, 8], "north-west": [4, 5, 6, 7], "west": [2, 3, 5, 7], "south-west": [1, 2, 4, 6]}},
    # 두 손을 모으고 고개를 숙임(0~2), 기도(3~7, 되풀이)
    ("priest", "bless"): {**PRIEST, "clip": "bless", "pick": {"all": [1, 2, 3, 8, 10, 11, 13, 15]}},
    # 두 팔을 벌려 막아서기는 열두 장: 움찔함(0, 1), 팔을 벌림(2, 3), 막아선 채 무릎을 떪(4~11, 되풀이)
    ("priest", "shield"): {**PRIEST, "clip": "guardup_s", "alone": True, "pick": {
        d: [k if k == "stand" else f"guardup_{short}/{d}:{k}" for k in first] + [f"!priest_guard/tremble/{d}:{k}" for k in range(1, 9)] for d, (short, first) in {
            "south": ("s", [1, 3, 5, 6]), "south-east": ("se", [1, 3, 4, 5]), "east": ("e", [1, 3, 5, 6]), "north-east": ("ne", ["stand", 1, 2, 3]),
            "north": ("n", ["stand", 1, 2, 3]), "north-west": ("nw", [1, 2, 3, 4]), "west": ("w", [1, 3, 5, 6]), "south-west": ("sw", [1, 3, 4, 5])}.items()}},
    ("priest", "down"): {**PRIEST, "clip": "down", "alone": True, "pick": DOWN["priest"]},
    ("priest", "rise"): {**PRIEST, "clip": "down", "alone": True, "pick": rise(DOWN["priest"])},
    ("brute", "pound"): {**BRUTE, "clip": "pound", "pick": {
        "south": [1, 3, 5, 7, 8, 9, 10, 12, 14], "south-east": [2, 4, 7, 9, 10, 11, 12, 13, 15], "east": [1, 4, 8, 10, 11, 12, 13, 14, 16], "north-east": [1, 3, 6, 8, 9, 10, 11, 13, 15],
        "north": [4, 6, 10, 12, 13, 14, 15, 16, 14], "north-west": [4, 7, 10, 12, 13, 14, 15, 16, 14], "west": [1, 4, 8, 10, 11, 12, 13, 14, 16], "south-west": [1, 3, 7, 9, 10, 11, 12, 13, 15]}},
    # 북쪽 계열은 팔이 몸의 이쪽(보는 사람 쪽)으로 휘둘러져서, 북서쪽의 장(팔이 저쪽 위로 뻗음)을 나눠 씁니다
    ("brute", "sweep"): {**BRUTE, "clip": "sweep", "swap": {"north-east": "north-west"}, "pick": {
        "south": [2, 4, 6, 7, 8, 9, 11, 14, 16], "south-east": [2, 4, 6, 7, 8, 9, 11, 14, 16], "east": [2, 4, 6, 7, 8, 9, 11, 14, 16],
        "north": [2, 4, 6, "north-west:10~", 7, "north-west:9", "north-west:11", "north-west:15", 16],
        "north-west": [2, 4, 7, 8, 9, 10, 12, 15, 16], "west": [2, 4, 7, 8, 9, 10, 12, 14, 16], "south-west": [2, 4, 7, 8, 9, 10, 12, 14, 16]}},
    # 바위 던지기는 열두 장: 땅에서 뽑아 냄(0~3), 머리 위에서 겨눔(4, 5), 손을 떠난 순간(6), 내던진 자세(7~9), 바로 섬(10, 11). 날아가는 바위는 게임이 그립니다
    ("brute", "heave"): {**BRUTE, "clip": "heave", "pick": {
        "south": [2, 4, 6, 8, 9, 12, 16, 16, 17, 17, 18, 20], "south-east": [2, 4, 7, 9, 10, 13, 16, 16, 17, 17, 18, 19], "east": [2, 4, 7, 9, 12, 14, 17, 17, 17, 18, 18, 19],
        "north-east": [2, 4, 7, 9, 10, 13, 17, 17, 17, 18, 18, 19], "north": [8, 10, 13, 15, 16, 17, 19, 19, 20, 20, 1, "stand"], "north-west": [2, 4, 6, 7, 8, 11, 15, 15, 16, 16, 17, 19],
        "west": [3, 5, 8, 10, 12, 14, 19, 19, 19, 19, 20, "stand"], "south-west": [3, 5, 8, 9, 10, 13, 17, 17, 18, 18, 19, 20]},
        "wipe": {"south-west": (50, 216, 146, 250), "north-east": (124, 194, 230, 224), ("south", 4): (84, 220, 176, 250), ("south", 6): (84, 220, 176, 250)},
        "dim": {("south", 4): (112, 208, 150, 234), ("south", 6): (98, 163, 158, 222), ("south", 8): (98, 64, 160, 130), ("south", 9): (98, 16, 158, 78), ("south", 12): (98, 14, 158, 76), ("north", 16): (98, 28, 158, 70), ("north", 17): (98, 32, 158, 72)}},
    # 들이받기는 열네 장: 머리를 낮춤(0, 1), 발로 땅을 긁음(2~5, 되풀이), 달리기(6~13, 두 걸음에 한 바퀴)
    ("brute", "charge"): {**BRUTE, "clip": "charge", "pick": {
        "south": [1, 4, 5, 6, 7, 8, *range(12, 20)], "south-east": [2, 4, 5, 6, 7, 8, *range(16, 24)], "east": [2, 4, 5, 6, 7, 8, 13, 14, 16, 17, 19, 20, 21, 23],
        "north-east": [2, 4, 5, 6, 7, 8, 18, 19, 20, 21, 23, 24, 25, 26], "north": [3, 5, 6, 7, 8, 9, *range(20, 28)], "north-west": [3, 5, 6, 7, 8, 9, 17, 18, 20, 21, 22, 23, 25, 26],
        "west": [2, 4, 5, 6, 7, 8, 14, 15, 16, 17, 19, 20, 21, 22], "south-west": [3, 5, 6, 7, 8, 9, 12, 13, 15, 16, 17, 18, 20, 21]}},
    # 틈이 크게 난 모습: 크게 젖혀짐(0, 1), 비틀거림(2~7, 되풀이)
    ("brute", "reel"): {**BRUTE, "clip": "reel", "pick": {"all": [2, 4, 5, 7, 9, 11, 13, 15]}},
    # 왕말벌. 떠 있는 높이는 게임이 정하고, 몸의 맨 아래가 발의 자리에 옵니다. 떨어지기는 뒤집힘(0, 1)과 누워 버둥거림(2~7, 되풀이)
    ("hornet", "fly"): {**HORNET, "clip": "fly", "pick": {"all": [1, 2, 3, 7], "south-east": [1, 2, 3, 5], "east": [1, 3, 2, 5], "north": [4, 1, 2, 3], "west": [7, 1, 4, 5]}},
    # 겨누기는 배를 앞으로 구부림(0, 1)과 떨며 겨눔(2, 3, 되풀이), 내리꽂힘은 침을 앞세운 두 장입니다
    ("hornet", "aim"): {**HORNET, "clip": "sting", "pick": {
        "south": [2, 3, 5, 7], "south-east": [2, 3, 6, 10], "east": [2, 3, 8, 11], "north-east": [2, 3, 9, 13],
        "north": [2, 3, 8, 13], "north-west": [2, 3, 7, 12], "west": [2, 3, 10, 13], "south-west": [2, 3, 5, 12]}},
    ("hornet", "dive"): {**HORNET, "clip": "sting", "pick": {
        "south": ["dive/south:4", "dive/south:6"], "south-east": ["dive/south-east:4", "dive/south-east:6"], "east": [15, 16], "north-east": ["dive_back/north-east:4", "dive_back/north-east:6"],
        "north": [15, 16], "north-west": ["dive_back/north-east:4~", "dive_back/north-east:6~"], "west": [15, 16], "south-west": ["dive/south-west:4", "dive/south-west:6"]}},
    ("hornet", "drop"): {**HORNET, "clip": "drop", "level": 42, "pick": {
        "south": [7, 9, 12, 14, 16, 18, 19, 17], "south-east": [6, 8, 11, 13, 15, 17, 19, 21], "east": [7, 9, 12, 14, 16, 18, 20, 22], "north-east": [4, 6, 9, 11, 13, 15, 17, 19],
        "north": [6, 8, 13, 14, 16, 19, 16, 14], "north-west": [6, 8, 12, 13, 15, 16, 18, 20], "west": [4, 6, 9, 11, 13, 15, 17, 19], "south-west": [5, 7, 11, 13, 15, 17, 19, 20]}},
    ("hornet", "dead"): {**HORNET, "clip": "drop", "level": 42, "pick": {"all": [21, 22, 23, 24], "north": [19, 20, 24, 24]}},      # 북쪽은 날개에 분홍빛이 섞이지 않은 장만 씁니다
    ("brute", "idle"): {**BRUTE, "clip": "idle"},
    # 걷기는 두 걸음에 한 바퀴이고, 0 과 4 가 발이 땅에 닿는 장입니다(그때 땅이 울림)
    ("brute", "walk"): {**BRUTE, "clip": "walk", "pick": {
        "south": [8, 10, 12, 13, 15, 17, 19, 20], "south-east": [4, 6, 8, 10, 12, 14, 16, 18], "east": [5, 7, 9, 10, 12, 14, 16, 17], "north-east": [4, 6, 8, 9, 11, 13, 15, 16],
        "north": [5, 7, 8, 10, 12, 13, 15, 16], "north-west": [3, 6, 8, 11, 14, 16, 19, 21], "west": [4, 6, 7, 9, 11, 12, 14, 15], "south-west": [4, 6, 8, 10, 12, 13, 15, 17]}},
    # 숨을 들이켬(0, 1), 포효(2~6. 4~6 되풀이), 돌아옴(7)
    ("brute", "roar"): {**BRUTE, "clip": "roar", "pick": {
        "south": [0, 1, 2, 4, 6, 8, 10, 12], "south-east": [2, 4, 5, 6, 7, 9, 11, 12], "east": [3, 4, 5, 6, 7, 9, 10, 11], "north-east": [2, 4, 5, 6, 8, 9, 10, 12],
        "north": [2, 3, 4, 5, 7, 9, 11, 12], "north-west": [2, 4, 5, 6, 7, 8, 10, 12], "west": [3, 5, 6, 7, 8, 9, 11, 12], "south-west": [2, 4, 5, 6, 7, 9, 11, 12]}},
    # 앞으로 무너져(0~7) 엎드린 채 멈춤(8)
    ("brute", "fall"): {**BRUTE, "clip": "fall", "pick": {
        "south": [3, 6, 7, 8, 9, 10, 11, 13, 16], "south-east": [5, 7, 8, 9, 10, 11, 12, 13, 16], "east": [5, 7, 8, 9, 10, 11, 12, 13, 16], "north-east": [6, 8, 9, 10, 11, 12, 13, 14, 16],
        "north": [3, 5, 6, 7, 8, 9, 10, 12, 16], "north-west": [6, 8, 9, 10, 11, 12, 13, 14, 16], "west": [4, 6, 7, 7, 8, 8, 9, 11, 16], "south-west": [5, 7, 8, 9, 10, 11, 12, 13, 16]}},
}


def pale(sheet):
    """밝고 옅은 점(칼날과 칼자국)을 한 가지 옅은 회색 계열로 맞춥니다."""
    c = sheet[..., :3].astype(float)
    high, low = c.max(-1), c.min(-1)
    spot = (sheet[..., 3] > 0) & (high > 172) & (high - low < 44)
    grey = c[spot].mean(-1, keepdims=True)
    sheet[spot, :3] = np.clip(grey * np.array([0.985, 0.99, 1.02]), 0, 255)
    return sheet


def haze(sheet):
    """칼집으로 친 자국(한 빛깔로 칠해진 큰 덩어리)을 밝기는 그대로 두고 옅은 회색으로 맞춥니다. 외투와 살갗은 더 누레서 걸리지 않습니다."""
    c = sheet[..., :3].astype(float)
    spot = (sheet[..., 3] > 0) & (c[..., 0] > 148) & (c[..., 2] > c[..., 0] * 0.62) & (c[..., 1] > c[..., 0] * 0.77)
    parts, n = ndimage.label(spot, np.ones((3, 3)))
    big = np.isin(parts, 1 + np.flatnonzero(ndimage.sum(spot, parts, range(1, n + 1)) > 90))
    light = c[big] @ (0.30, 0.59, 0.11)
    sheet[big, :3] = np.clip((light * 0.5 + 100)[:, None] * np.array([1.0, 0.985, 0.975]), 0, 255)
    return sheet


def calm(sheet, cell):
    """뒷모습 세 줄(북동, 북, 북서)의 새빨간 점을 갈색으로 가라앉힙니다."""
    part = sheet[3 * cell:6 * cell]
    c = part[..., :3].astype(float)
    spot = (part[..., 3] > 0) & (c[..., 0] > 84) & (c[..., 1] < c[..., 0] * 0.46)
    part[spot, :3] = np.clip(c[spot][:, :1] / 200 * np.array([118, 78, 66]), 0, 255)
    return sheet


def ash(a, lines):
    """두 점을 잇는 선에서 폭 안에 있는 누런 점(외투의 빛깔로 그려진 칼자국)을 옅은 회색으로 바꿉니다."""
    a = a.copy()
    ys, xs = np.mgrid[:a.shape[0], :a.shape[1]].astype(float)
    c = a[..., :3].astype(float)
    warm = (a[..., 3] > 0) & (c[..., 0] > 160) & (c[..., 0] - c[..., 2] > 30)
    for x0, y0, x1, y1, wide in lines:
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((xs - x0) * dx + (ys - y0) * dy) / (dx * dx + dy * dy), 0, 1)
        spot = warm & (np.hypot(xs - x0 - t * dx, ys - y0 - t * dy) <= wide)
        light = c[spot] @ (0.30, 0.59, 0.11)
        a[spot, :3] = np.clip((light * 0.5 + 104)[:, None] * np.array([1.0, 0.985, 0.975]), 0, 255)
    return a


def tan(a, boxes):
    """네모 안의 푸른 회색(바지와 소매가 잘못 칠해진 것)을 바지의 갈색으로 바꿉니다."""
    a = a.copy()
    for x0, y0, x1, y1 in boxes:
        part = a[y0:y1, x0:x1]
        c = part[..., :3].astype(float)
        spot = (part[..., 3] > 0) & (c[..., 2] > c[..., 0] + 2) & (c.max(-1) < 135)
        part[spot, :3] = c[spot].mean(-1, keepdims=True) / 84 * np.array([88, 58, 50])
    return a


def streak(a, line):
    """찌른 자국 하나. 꼬리는 한 점, 가운데부터 세 점 굵기이고 가운데 줄이 가장 밝습니다."""
    x0, y0, x1, y1 = map(float, line.split(","))
    a, steps = a.copy(), int(max(abs(x1 - x0), abs(y1 - y0)))
    wide = (0, 1) if abs(x1 - x0) >= abs(y1 - y0) else (1, 0)      # 굵기는 자국이 덜 뻗은 쪽으로
    for i in range(steps + 1):
        x, y = round(x0 + (x1 - x0) * i / steps), round(y0 + (y1 - y0) * i / steps)
        for k in ((-1, 0, 1) if 0.35 < i / steps < 0.94 else (0,)):
            u, v = x + wide[0] * k, y + wide[1] * k
            if 0 <= u < a.shape[1] and 0 <= v < a.shape[0]:
                a[v, u] = (236, 238, 244, 255) if k == 0 else (196, 199, 208, 255)
    return a


def dim(a, box):
    """네모 안의 밝은 점을 회갈색 바위의 빛깔로 가라앉힙니다."""
    x0, y0, x1, y1 = box
    part = a[y0:y1, x0:x1]
    light = part[..., :3].astype(float) @ (0.30, 0.59, 0.11)
    spot = (part[..., 3] > 0) & (light > 138)
    part[spot, :3] = light[spot][:, None] / 255 * np.array([176, 160, 132])
    return a


def wipe(a, box):
    """네모 안에서 살갗(회갈색)이 아닌 어두운 점과 흙빛을 지우고, 드러난 몸의 가장자리에 검은 테두리를 다시 두릅니다."""
    x0, y0, x1, y1 = box
    a = a.copy()
    part = a[y0:y1, x0:x1]
    c = part[..., :3].astype(int)
    part[(c.max(-1) < 92) | (c[..., 0] - c[..., 1] > 24)] = 0
    on = a[..., 3] > 0
    near = np.zeros_like(on)
    near[1:] |= on[:-1]
    near[:-1] |= on[1:]
    near[:, 1:] |= on[:, :-1]
    near[:, :-1] |= on[:, 1:]
    rim = np.zeros_like(on)
    rim[y0:y1, x0:x1] = (near & ~on)[y0:y1, x0:x1]
    a[rim] = (12, 10, 10, 255)
    return a


def blade_in(a, box):
    """네모 안에서 가장 큰 희고 옅은 덩어리(칼날)의 자리."""
    x0, y0, x1, y1 = box
    c = a[..., :3].astype(int)
    light = np.zeros(a.shape[:2], bool)
    light[y0:y1, x0:x1] = ((a[..., 3] > 0) & (c.max(-1) > 128) & (c.max(-1) - c.min(-1) < 56))[y0:y1, x0:x1]
    parts, n = ndimage.label(light, np.ones((3, 3)))
    if not n:
        raise SystemExit(f"{box} 안에 칼날이 없음")
    return parts == 1 + int(np.argmax(ndimage.sum(light, parts, range(1, n + 1))))


def sheath(a, box):
    """뽑기 전인데 희게 드러난 칼날을 칼집의 갈색으로 칠합니다. 끝의 몇 점은 쇠붙이라 그대로 둡니다."""
    spot = blade_in(a, box)
    low = int(np.where(spot.any(1))[0].max())
    spot[low - 4:] = False
    light = a[spot][:, :3].mean(-1, keepdims=True) / 255
    a[spot, :3] = np.clip(light * np.array([128, 82, 66]) - 14, 0, 255)
    return a


def bare(a, box):
    """칼집 밖으로 비어져 나온 칼날과 그 테두리를 지웁니다."""
    spot = blade_in(a, box)
    dark = (a[..., 3] > 0) & (a[..., :3].max(-1) < 70)
    a[spot] = 0
    body = (a[..., 3] > 0) & ~dark
    a[ndimage.binary_dilation(spot, np.ones((3, 3))) & dark & ~ndimage.binary_dilation(body)] = 0
    return a


# PixelLab 이 에일라의 화살을 거꾸로(앞 끝에 깃) 그리거나 촉을 빠뜨린 장: {폴더: {장: [(촉을 달 자리 x, y, 앞쪽의 각도, 거기서 촉의 끝까지, 그 앞에서 지울 길이), ...]}}
# 각도는 오른쪽이 0, 아래가 90 이고, 뒤의 둘은 적지 않으면 8 과 19 입니다
TIPS = {
    "elf_shoot_east": {4: [(232, 102, 0, 8, 25)], 6: [(178, 102, 0, 10, 3)], 8: [(171, 102, 0, 10, 0)]},
    "elf_shoot_south-east": {3: [(230, 125, 14, 8, 16)], 6: [(184, 117, 10, 10, 0)], 8: [(168, 108, 9, 10, 0)]},
    "elf_shoot2_north-west": {4: [(46, 114.5, 179)], 7: [(64, 114, 180, 8, 22)], 110: [(75, 113.3, 179, 9, 0)]},
    "elf_volley_east": {2: [(189, 112, -38), (194, 126.5, -23), (195, 139, -13)], 3: [(223, 108.5, -20), (227, 129.5, -2), (222, 150.5, 14)], 4: [(200, 86, -10), (206, 106.5, 1), (198, 126, 14)],
                        6: [(190, 85.5, -11), (196, 106, 1), (188, 126.5, 14)], 8: [(184, 85.5, -11), (190, 106, 1), (183, 127, 14)]},
    "elf_volley_south": {5: [(119, 129, 90, 7, 0), (127.5, 129, 90, 7, 0), (136, 129, 90, 7, 0)], 7: [(121, 121, 90, 7, 0), (128, 122, 90, 7, 0), (136, 121, 90, 7, 0)],
                         9: [(120, 116, 90, 7, 0), (128, 117, 90, 7, 0), (135.5, 117, 90, 7, 0)]},
    "elf_volley_south-east": {102: [(184, 129, -28, 19, 0), (186, 140.4, -20.5, 17, 0)], 4: [(220, 123.5, -15), (224, 137, -8)], 5: [(219, 135.5, 19), (212, 150.5, 27), (204, 165, 34)],
                              7: [(204, 127.5, 19), (197, 141, 27), (188, 154, 34)], 10: [(191, 119, 19), (184, 133.5, 27), (175, 147, 36)]},
    "elf_volley_north-west": {4: [(71, 91, -159), (64, 106.5, -174), (71, 122, 171)], 5: [(69, 90, -165), (60, 107.5, 180), (70, 124.5, 167)],
                              8: [(69, 86, -165), (60, 103.5, 179), (70, 119.5, 166)], 9: [(69, 86.5, -165), (61, 104, 179), (71, 121, 166)]},
    "elf_volley_west": {5: [(58, 93.5, -171), (52, 112, 177), (62, 128, 166)], 6: [(65, 87.5, -170), (60, 105.5, 176), (70, 121.5, 166)],
                        7: [(66, 87, -170), (61, 105, 177), (71, 121, 165)], 9: [(69, 86, -170), (64, 105, 176), (74, 121.5, 164)]},
    "elf_volley_south-west": {5: [(50, 128, -170), (51, 139.5, 180), (58, 150.5, 170)], 6: [(56, 116.5, 164), (57, 131, 159), (68, 140, 155)],
                              7: [(56, 116, 165), (57, 131, 159), (68, 140, 155)], 9: [(56, 116, 165), (57, 131, 158), (69, 140, 152)]},
}


def tips(a, arrows):
    """화살의 앞 끝에 그려진 것(깃)을 지우고, 날아가는 화살(bow/arrow.png)과 같은 빛깔의 작은 촉을 그립니다. arrows 는 TIPS 의 한 칸입니다."""
    yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
    shots = []
    for x, y, turn, *more in arrows:
        reach, plume = [*more, *(8, 19)[len(more):]]
        c, s = np.cos(np.radians(turn)), np.sin(np.radians(turn))
        along, across = (xx - x) * c + (yy - y) * s, (yy - y) * c - (xx - x) * s
        wood = a[(along > -14) & (along < -2) & (np.abs(across) < 1) & (a[..., 3] > 0)][:, :3]
        wood = wood[wood.max(-1) > 70]
        shots.append((along, reach - along, np.abs(across), across * c < 0, np.median(wood, 0) if len(wood) else (139, 80, 46)))
        a[(along > 0) & (along < plume) & (np.abs(across) < 10)] = 0
    for along, left, wide, upper, wood in shots:
        shaft = (along > -1) & (left > 6) & (wide <= 0.6)
        head = (left >= 0) & (left < 6.5 + wide * 0.8) & (wide <= left * 0.4)
        a[ndimage.binary_dilation(shaft | head) & ~(shaft | head)] = (23, 13, 11, 255)
        a[shaft, :3], a[head, :3], a[head & upper, :3] = wood, (126, 126, 132), (236, 236, 240)
        a[head & (wide <= 0.6), :3] = (190, 190, 196)
        a[shaft | head, 3] = 255
    return clean(Image.fromarray(a))


def glass(a):
    """날개의 막(밝고 옅은 큰 덩어리)을 비치게 합니다. 이빨처럼 작은 것은 그대로 둡니다."""
    c = a[..., :3].astype(int)
    light = (a[..., 3] > 0) & (c.min(-1) > 118) & (c.max(-1) - c.min(-1) < 92)
    parts, n = ndimage.label(ndimage.binary_closing(light, np.ones((3, 3))))
    size = ndimage.sum(light, parts, range(1, n + 1))
    for k in np.where(np.asarray(size) > 90)[0] + 1:
        a[light & (parts == k), 3] = 150
    return a


def clips_of(root, clip):
    """{방향: 폴더}. 이름이 똑같은 동작을 먼저 찾습니다(dive 와 dive_back 을 가림)."""
    folder = root / "animations" / clip
    return {d.name: d for d in folder.iterdir() if d.name in DIRS} if folder.is_dir() else sheets.folders_of(root, clip)


def pack(who, motion, how):
    """시트 하나. 동작의 장은 선 그림보다 여백이 넓을 때가 있지만 가운데가 같아서, 선 그림의 자리를 정하면 모든 장의 자리가 정해집니다."""
    cell, foot = CELLS.get(who, PERSON)
    root, turn, swap = sheets.root_of(how["from"]), how.get("turn", {}), how.get("swap", {})
    clips = clips_of(root, how["clip"])
    if not clips:
        print(f"{who}/{motion} 아직 뽑지 않음")
        return None
    stands = {d: clean(Image.open(root / "rotations" / f"{turn.get(d, d)}.png")) for d in DIRS}
    if "like" in how:
        page = np.array(Image.open(OUT / how["like"][0] / f"{how['like'][1]}.png").convert("RGBA"))
        mids = {d: sheets.onto(page[j * cell:(j + 1) * cell, :cell], stands[d]) for j, d in enumerate(DIRS)}
        mids = {d: (x + stands[d].shape[1] // 2, y + stands[d].shape[0] // 2) for d, (x, y) in mids.items()}
    else:
        x, y = how.get("mid", CENTERS[who])      # 여덟 방향이 한 축을 두고 돌므로 모두 같은 자리에 놓습니다
        mids = dict.fromkeys(DIRS, (x, y))

    def one(d, ref):
        """장 하나: (그림, 칸 안의 왼쪽 위)"""
        flip, source = False, d
        if isinstance(ref, str):
            flip, ref = ref.endswith("~"), ref.rstrip("~")
            if ref == "stand":
                a, ref = stands[d], None
            elif ref[0] in "@=":
                ref, _, line = ref.partition("|")
                name, k, cell_as_is = ref[1:].split(":")[0], int(ref.split(":")[1]), ref[0] == "="
                a, ref = clean(Image.open(RAW / name / f"frame_{k:03d}.png"), how.get("alone", False)), None
                if (name, k) in how.get("trim", {}):
                    x0, y0, x1, y1 = how["trim"][name, k]
                    a[y0:y1, x0:x1][a[y0:y1, x0:x1, :3].min(-1) > 120] = 0
                for fix in (ash, tan):
                    if (name, k) in how.get(fix.__name__, {}):
                        a = fix(a, how[fix.__name__][name, k])
                if line:
                    a = streak(a, line)
                for fix in (sheath, bare):
                    if (name, k) in how.get(fix.__name__, {}):
                        a = fix(a, how[fix.__name__][name, k])
                if k in TIPS.get(name, {}):
                    a = tips(a, TIPS[name][k])
                if cell_as_is:
                    return a, 0, 0
            else:
                source, k = ref.split(":")
                ref = int(k)
        if ref is not None:
            found = clips
            if source[0] == "!":
                name, clip, source = source[1:].split("/")
                found = clips_of(sheets.root_of(name), clip)
            elif "/" in source:
                name, source = source.split("/")
                found = clips_of(root, name)
            files = sorted(found[turn.get(source, source)].glob("*.png"))
            a = clean(sheets.opened(files[ref], how.get("patch", {}).get((source, ref))), how.get("alone", False))
            if (source, ref) in how.get("dim", {}):
                a = dim(a, how["dim"][source, ref])
            box = how.get("wipe", {}).get((source, ref), how.get("wipe", {}).get(source))
            if box:
                a = clean(Image.fromarray(wipe(a, box)), True)
            for edge in (a[:, 0], a[:, -1]):      # 손끝이 그림의 끝에 닿은 장은 거기에 검은 테두리를 둘러 닫습니다
                edge[edge[:, 3] > 0, :3] = 12
        if how.get("glass"):
            a = glass(a)
        h, w = a.shape[:2]
        x, y = mids[source][0] - w // 2, mids[source][1] - h // 2
        if "level" in how:
            y += max(0, how["level"] - (int(np.where(a[..., 3].any(1))[0].max()) - h // 2))
        return (a[:, ::-1], 2 * foot[0] - x - w, y) if flip else (a, x, y)

    rows = []
    for d in DIRS:
        source = swap.get(d, d)
        refs = how.get("pick", {}).get(source, how.get("pick", {}).get("all")) or range(len(list(clips[turn.get(source, source)].glob("*.png"))))
        row = [one(source, ref) for ref in refs]
        rows.append([(a[:, ::-1], 2 * foot[0] - x - a.shape[1], y) for a, x, y in row] if source != d else row)
    most, cut = max(map(len, rows)), 0
    sheet = np.zeros((cell * 8, cell * most, 4), np.uint8)
    for j, row in enumerate(rows):
        for i, (a, x, y) in enumerate(row):
            y -= how.get("lift", {}).get(i, 0)      # 뛰는 동작이 뜨는 높이는 게임이 아니라 그림에 담습니다. lift 는 뽑은 그림보다 더 띄우는 만큼, clear 는 가장 낮은 점이 땅에서 뜨는 만큼입니다
            if i in how.get("clear", {}):
                y = foot[1] - how["clear"][i] - 1 - int(np.where(a[..., 3].any(1))[0].max())
            h, w = a.shape[:2]
            l, u, r, b = max(x, 0), max(y, 0), min(x + w, cell), min(y + h, cell)
            part = a[u - y:b - y, l - x:r - x]
            cut += int((a[..., 3] > 0).sum() - (part[..., 3] > 0).sum())
            sheet[j * cell + u:j * cell + b, i * cell + l:i * cell + r] = part
    if how.get("pale"):
        sheet = pale(sheet)
    if how.get("haze"):
        sheet = haze(sheet)
    if how.get("calm"):
        sheet = calm(sheet, cell)
    (OUT / who).mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(OUT / who / f"{motion}.png", optimize=True)
    print(f"{who}/{motion} {sheet.shape[1]}x{sheet.shape[0]} 장 {[len(row) for row in rows]}" + (f"  칸 밖으로 잘린 점 {cut}" if cut else ""))
    return sheet


CENTERS = {"brute": (128, 128), "hornet": (96, 126)}      # 뽑은 그림의 가운데가 칸의 어디에 오는지

if __name__ == "__main__":
    look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
    given = [a for a in sys.argv[1:] if not a.startswith("--") and a != look]
    made = []
    for (who, motion), how in SHEETS.items():
        if (not given or who in given or f"{who}/{motion}" in given) and (RAW / how["from"]).is_dir():
            sheet = pack(who, motion, how)
            if sheet is not None:
                made.append((who, sheet))
    if not given or "brute" in given or "brute/boulder" in given:      # 날아가는 바위 한 장. 괴물처럼 게임에서 두 배로 키워 그립니다
        rock = Image.open(RAW / "boulder/boulder.png").convert("RGBA")
        rock.crop(rock.getbbox()).save(OUT / "brute/boulder.png", optimize=True)
        print("brute/boulder", rock.crop(rock.getbbox()).size)
    if look and made:
        # 맨 왼쪽은 지금 게임에 있는 선 모습입니다
        cell = max(CELLS.get(who, PERSON)[0] for who, _ in made)
        out = Image.new("RGB", (max(s.shape[1] for _, s in made) + cell, sum(s.shape[0] for _, s in made)), (96, 112, 84))
        y = 0
        for who, sheet in made:
            size = CELLS.get(who, PERSON)[0]
            if (OUT / who / "idle.png").is_file():
                first = Image.open(OUT / who / "idle.png").convert("RGBA").crop((0, 0, size, size * 8))
                out.paste(first, (0, y), first)
            page = Image.fromarray(sheet)
            out.paste(page, (cell, y), page)
            y += sheet.shape[0]
        out.save(look)
