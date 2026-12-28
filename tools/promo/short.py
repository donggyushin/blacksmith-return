"""찍어 둔 장면을 세로 영상(1080x1920) 한 편으로 묶습니다. 보통은 make.sh 가 부릅니다.

    uv run --no-project --with pillow --with numpy python tools/promo/short.py <일차> <장면 폴더> <출력.mp4>

컷은 음악의 박자에 맞춰 바뀝니다. 끝과 처음이 이어져 되풀이해 틀어도 음악이 끊기지 않습니다.
글과 순서는 DAYS 에서 그 날의 cuts 만 고치면 됩니다.
"""
import itertools
import json
import math
import re
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache, partial
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

DAY, SHOTS, OUT = sys.argv[1], Path(sys.argv[2]), sys.argv[3]
ART = Path.home() / "Documents/blacksmith-return-art"
GAME = Path(__file__).resolve().parents[2] / "game"
FONT = str(GAME / "assets/fonts/Hahmlet-Variable.ttf")
W, H, FPS, RATE = 1080, 1920, 60, 48000
GOLD, INK = "#f3d9b0", "#fff8ea"
TEXT_Y = 330                                        # 쇼츠 화면의 버튼과 설명에 가리지 않는 자리
HIGH, LOW = 215, 1130                               # 일기 종이가 놓이는 자리. 위, 아래
WHOLE, BUST = (0, 0, 1080), (0.665, 120, 640)       # 그림에서 쓸 자리: (왼쪽 0~1, 위 px, 높이 px). WHOLE 은 cover 로 자릅니다
STYLES = [(ART / f"round-2026-12-23-title/codex/{n}.png", WHOLE) for n in ("1_oil", "2_anime", "3_watercolor", "4_ink", "5_comic", "6_pixel")]
HAIR = [(ART / f"round-2026-12-23-title-final/codex/{n}.png", BUST) for n in ("1_short", "1_short", "2_crop", "2_crop", "3_buzz", "3_buzz")] + [(GAME / "assets/title/title.png", BUST)] * 2
CHIEF, HAND = ART / "round-2026-12-23-chief-redesign/codex2", ART / "round-2026-12-23-chief-overpower"
# 도트 시안은 ("sprite", 배율, 꼬리표), 일러스트는 ("band", 가운데에 둘 가로 자리, 꼬리표). 같은 그림을 여러 번 적으면 그만큼 오래 보입니다
DESIGNS = [(ART / "round-2026-12-22-bandit-chief/codex/A3.png", ("sprite", 5, "처음 생김새"))] * 3 + [
    (CHIEF / f"C{n}.png", ("sprite", 4, f"새 시안 {n}")) for n in (1, 1, 2, 2, 3, 3, 4, 4)] + [(CHIEF / "C1.png", ("sprite", 4, "이걸로"))] * 3
HANDS = [(HAND / "codex/A_hand.png", ("band", 0.5, "1. 누워서 본 눈높이"))] * 3 + [(HAND / "codex/B_face.png", ("band", 0.47, "2. 손바닥이 뒤집힘"))] * 3 + [
    (HAND / "codex2/A_standing.png", ("band", 0.47, "3. 서서 내려다본 손"))] * 3 + [(HAND / "codex2/B_front.png", ("band", 0.66, "4. 이걸로"))] * 5
# 4일차: 동행의 시안 다섯 → 머리를 키운 넷 → 칼을 펴고 눕힘 → PixelLab 이 돌려 그린 여덟 방향(붙인 이름이 한 칸씩 밀림) → 체력 칸의 전후
MATE, DAY4 = ART / "round-2026-12-24-companion", ART / "shorts/day4"
MATES = [(MATE / f"codex/D{n}.png", ("sprite", 5, f"시안 {n}")) for n in (1, 1, 2, 2, 3, 3, 4, 4, 5, 5)] + [(MATE / "codex/D2.png", ("sprite", 5, "둘째로"))] * 2
HEADS = [(MATE / "codex/D2.png", ("sprite", 5, "머리가 작다"))] * 2 + [(MATE / f"codex2/R{n}.png", ("sprite", 5, f"다시 {n}")) for n in (1, 2, 3, 4)] + [
    (MATE / "codex2/R4.png", ("sprite", 5, "이걸로"))] * 2
SWORD = [(DAY4 / "sword_bent.png", ("sprite", 9, "칼이 휘었다"))] * 3 + [(DAY4 / "sword_vertical.png", ("sprite", 9, "폈더니 꼿꼿하다"))] * 2 + [
    (DAY4 / "sword_leaning.png", ("sprite", 9, "비스듬히"))] * 3
TURN = [(MATE / f"pixellab/raw/Idle/rotations/{d}.png", ("sprite", 5, f"AI: “{k}”")) for d, k in (
    ("south", "남"), ("south-east", "남동"), ("east", "동"), ("north-east", "북동"), ("north", "북"), ("north-west", "북서"), ("west", "서"), ("south-west", "남서"))]
PLATE = [(DAY4 / "hud_before.png", ("band", 0.5, "크고 무겁다"))] * 4 + [(DAY4 / "hud_after.png", ("band", 0.5, "작고 가볍게"))] * 4
# 5일차: 칼 쥔 그림에 덧그린 대검의 크기 → 몸이 엉뚱한 쪽을 보던 방향들의 전후(예전 커밋의 시트에서 오림)
DAY5 = ART / "shorts/day5"
SIZES = [(DAY5 / "size_sword.png", ("sprite", 4, "칼을 쥔 그림"))] + [(DAY5 / f"size_{n}.png", ("sprite", 4, t)) for n, t in (("15", "1.5배"), ("19", "1.9배"), ("23", "2.3배"), ("19", "1.9배로"), ("19", "1.9배로"))]
WAYS = [(DAY5 / f"{n}.png", ("sprite", 4, t)) for n, t in (("sw_before", "남서인데 남동을 본다"), ("sw_after", "남서"), ("n_before", "등이 돌아갔다"), ("n_after", "북"),
                                                          ("s_before", "팔이 사라졌다"), ("s_after", "남"), ("s_after", "남"))]
# 6일차: 철퇴를 든 보스의 시안 넷 → 첫째를 다듬음. "dots"(자세 사이를 채우고 분홍 점으로 손잡이 끝을 찾는 과정)의 그림은 shorts/day6/dots.py 가
# dots/ 에 "<차례>_<보일 틱>_<꼬리표>.png" 로 만듭니다. 여덟 틱이 한 박이라 움직이는 그림도 됩니다. 하나도 없으면 빈자리를 보입니다
FLAIL, DAY6 = ART / "round-2026-12-26-chief-flail", ART / "shorts/day6"
WEAPONS = [(FLAIL / f"codex/F{n}.png", ("sprite", 3, f"시안 {n}")) for n in (1, 1, 2, 2, 3, 3, 4, 4)] + [(FLAIL / "codex2/F1_final.png", ("sprite", 3, "첫째로"))] * 2
DOTS = [(p, ("sprite", 0, p.stem.split("_")[2])) for p in sorted((DAY6 / "dots").glob("*.png")) for _ in range(int(p.stem.split("_")[1]))] or [(None, ("blank", "그림이 들어올 자리 (dots)"))]
# 7일차: 불을 쓰는 방법 셋(그림은 그날 찍은 장면에서 오린 것) → 첫째로
DAY7 = ART / "shorts/day7"
IDEAS = ((DAY7 / "idea_1.png", "때릴수록 달아오르다", "한 번에 터뜨린다"), (DAY7 / "idea_2.png", "몇 초마다 한 번", "불길을 날린다"), (DAY7 / "idea_3.png", "맞은 적에게", "불이 옮겨붙는다"))
FIRES = [(None, ("ideas", IDEAS, None))] * 5 + [(None, ("ideas", IDEAS, 0))] * 3
# 8일차: 감방에 앉은 보스를 뽑은 장들(앉히기 → 고개 들기 → 덴 손 내려다보기)
AFTER, DAY8 = ART / "round-2026-12-27-after-boss", ART / "shorts/day8"
SEAT = [(AFTER / "pixellab/clips/breathe/0.png", ("sprite", 7, "앉힌다"))] * 6 + [(AFTER / f"pixellab/clips/up/{i}.png", ("sprite", 7, "고개를 든다")) for i in range(9)] + [
    (AFTER / f"pixellab/clips/gaze/{i}.png", ("sprite", 7, "덴 손을 본다")) for i in range(9)]
# 9일차: 맵마다 다른 로딩 그림
LOADING = ART / "round-2026-12-27-loading/codex2"
DOORS = [LOADING / f"{n}.png" for n in ("mountain_a", "cave", "den", "jail", "burrow", "fork", "den_back", "jail_back", "lair", "cave_back", "mountain_back", "mountain_b")]
JOURNEY = ART / "round-2026-12-28-journey"          # 10일차부터의 여정
# 14일차: 리드의 막아서는 자세 여덟 방향(시트의 줄 S·SE·E·NE·N·NW·W·SW). 저마다 보는 쪽에 서서 둥글게 둘러섭니다. 앞사람이 위에 오게 먼 사람부터 그립니다
AROUND = ((0, 1), (1, 1), (1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1))
GUARDS = sorted([((GAME / "assets/characters/reed/stop.png", 256 * k), 2, 540 + 345 * x, 1270 + 315 * y, 0.75 * k - 0.7, 99) for k, (x, y) in enumerate(AROUND)], key=lambda one: one[3])
FOLK, DRUMS = ART / "round-2026-12-22-bgm/mountain/original/2_OverWorld_Folk.mp3", ART / "round-2026-12-22-bgm/original/Drums_of_the_Deep.mp3"
# 15일차: 앉은 리드 여덟 (보는 쪽, 앉을 자리 x, y). 보는 쪽의 맞은편에 앉혀 가운데를 둘러앉습니다. 처음 그림에는 저마다 모닥불이 딸려 왔고, 다시 그린 것은 사람만 있습니다
CAMP = ART / "round-2026-12-28-camp"
SEATED = (("south", 540, 912), ("south-west", 868, 945), ("west", 905, 1250), ("north-west", 868, 1550), ("north", 540, 1590), ("north-east", 212, 1550), ("east", 175, 1250), ("south-east", 212, 945))
FLAMES = ((127, 198), (62, 190), (48, 157), (61, 105), (124, 62), (191, 105), (208, 157), (194, 190))      # 처음 그림에서 저마다의 모닥불이 있는 자리
SUNNY, LULLABY = ART / "round-2026-12-22-bgm/original/PerituneMaterial_World_OP2.ogg", ART / "round-2026-12-22-bgm/original/A_Dragons_Lullaby_2023.mp3"
# 10일차: 같은 땅을 그린 지도 셋. 도트, 양피지의 잉크, 옅게 색을 입힌 것
MAPS = [ART / "round-2026-12-27-world-map/codex/C_pixel.png", ART / "round-2026-12-28-journey/codex/maps/styles/A_ink.png", ART / "round-2026-12-28-journey/codex/maps/styles/B_tint.png"]
# music: 곡에서 쓸 자리(초)와 길이. gain: 곡의 크기. back: 마지막 컷의 그림과, 세로로 자를 때 가운데에 둘 가로 자리(0~1)
# cuts: (장면, 길이(박), 시작할 장, 작은 글, 큰 글[, 큰 글의 크기]). 박을 모두 더하면 네 박자의 마디로 떨어져야 합니다
# 시작할 장에는 "whirl+20" 처럼 장면이 적어 둔 표시(기록의 PROMO <이름> <장>)에서 몇 장 뒤인지를 적어도 됩니다. 싸움이 조금 달라져도 같은 자리에서 자릅니다
# parts 는 곡을 갈아 끼우는 자리 [곡, 그 곡의 시각이 music 의 시각보다 얼마나 앞서는지(초), 첫 박, 크기[, 빠르기, 높은 소리]]입니다. 빠르기와 선율이 같은 두 판을 이어, 바꾸는 자리에서도 가락이 끊기지 않습니다.
# 크기가 0 이면 곡이 끊기고 게임의 소리만 남습니다. 빠르기(1 이 그대로)는 박이 다른 곡을 이 편의 박에 맞출 때, 높은 소리(키울 dB)는 낮은 북이 휴대폰에서도 들리게 할 때 적습니다
# pans 는 일러스트 위를 천천히 옆으로 지나가는 컷 {장면: (그림, 처음의 가운데 자리, 마지막 자리)}입니다
# pairs 는 가로로 긴 그림을 위아래로 둘씩 놓고 한 박에 하나씩 갈아 끼우는 컷 {장면: 그림들}, strip 은 찍은 장 셋을 나란히 놓고 가운데가 바뀌는 컷입니다
# wipes 는 같은 자리를 그린 그림들을, 빛나는 금이 쓸고 지나가며 차례로 바꾸는 컷 {장면: (그림들, 바뀌는 때 [(시작, 끝)...], 처음의 가운데 자리, 마지막 자리)}입니다.
# 그림 대신 찍은 장면의 이름을 적으면 그 장면들을 같은 장끼리 겹칩니다. 마지막 두 값 대신 몇 번째 장부터인지를 적습니다. (이름, 장)으로 적은 장면은 그 장부터입니다
# casts 는 시안을 풀밭에 세우는 컷 {장면: [(그림, 몇 배, 발의 x, y, 나오는 박, 들어가는 박)...]}입니다. 그림 대신 (시트, 위 px)를 적으면 거기서 한 칸(256)을 오립니다
# dark 는 까만 장이 있어도 되는 장면(맵을 넘어가는 장면)입니다
# "title" 은 그림 위에 제목을 얹고, "plan" 은 굴의 지도 위로 숨어 갈 길을 그립니다. pages 에 적은 장면은 그림을 한 박에 하나씩 넘깁니다
DAYS = {
    "1": {
        "song": ART / "round-2026-12-22-bgm/mountain/original/6_Skye_Cuillin.mp3", "music": (42.71, 14.01), "gain": 0.62,
        "credit": "음악  Skye Cuillin  Kevin MacLeod (incompetech.com)  CC BY 4.0", "back": (GAME / "assets/ending/cut_now.png", 0.5),
        "cuts": [
            ("slam", 4, 7, "AI로 게임 만들기", "1일차"),
            ("early", 3, 150, "맨 처음엔", "이랬는데"),
            ("stairs", 4, 8, "하루 만에", "산이 생기고"),
            ("bridge", 3, 30, "", "개울도 건너고"),
            ("cave", 4, 48, "", "동굴도 찾고"),
            ("pickup", 2, 12, "", "약도 줍고"),
            ("bag", 4, 2, "", "가방도 열리고"),
            ("combo", 4, 104, "", "싸움까지 됩니다"),
            ("title", 4, 0, "2일차에 계속", "Blacksmith Return"),
        ],
    },
    # 2일차부터는 일기입니다. cuts 에는 글이 없고, cards 가 여러 컷에 걸쳐 놓입니다: (길이(박), 날짜, 글, 종이의 세로 자리)
    "2": {
        "song": ART / "round-2026-12-22-bgm/original/PerituneMaterial_World_OP2.ogg", "music": (45.66, 36.37), "gain": 0.36,
        "credit": "음악  World_OP2  PeriTune (peritune.com)  CC BY 4.0", "back": (GAME / "assets/title/title.png", 0.755),
        "pages": {"styles": STYLES, "hair": HAIR},
        "cuts": [("strike", 4, 10), ("stab", 4, 10), ("guards", 8, 14), ("shout", 6, 14), ("first", 8, 10), ("caught", 4, 10), ("hide", 6, 16), ("plan", 10, 0),
                 ("old", 4, 2), ("room", 6, 111), ("styles", 6, 0), ("hair", 8, 0), ("title", 6, 0, "3일차에 계속", "Blacksmith Return")],
        "head": (8, "AI로 게임 만들기", "2일차"),
        "cards": [
            (8, "오늘의 고민", "숨어 다니는 게 재밌으려면\n무엇이 필요할까?", LOW),
            (8, "12월 22일  밤 11:22", "동굴 앞이 심심하다.\n보초 둘을 세우고,\n카메라가 먼저 비추게 했다.", HIGH),
            (6, "밤 11:32", "말없이 덤비니 어색하다.\n“누구냐!”를 넣었다.", LOW),
            (8, "밤 11:42", "잠입을 넣었다.\n그런데 보초가 한 명, 그것도\n한 곳만 본다. 너무 쉽다.", HIGH),
            (10, "밤 11:56", "여덟 명이 두리번거리게 했다.\n이러면 무조건 들키니까\n숨을 곳을 스무 개 놓았다.", HIGH),
            (10, "그런데 이거, 깰 수는 있나?", "들키지 않고 갈 길이 있는지\n컴퓨터가 먼저\n찾아보게 했다.", HIGH),
            (10, "12월 23일  밤 12:46", "그림이 없어 숲의 바위를\n늘려 썼었다. 새 그림을 입히니\n이제야 동굴 같다.", HIGH),
            (6, "밤 12:48", "시작 화면은 여섯 화풍을\n그려 보고 유화로 골랐다.", LOW),
            (8, "밤 12:57", "머리도 짧게 잘라 봤는데\n역시 원본이 낫다.", LOW),
        ],
    },
    # 곡은 일곱 박이 한 마디입니다(큰 북이 2.33초마다). 컷은 두 마디씩이라 북에 맞춰 바뀝니다.
    # drop: 위아래에 검은 띠가 있는 장면을 그만큼 내려, 일기 종이가 인물을 가리지 않게 합니다
    "3": {
        "song": ART / "round-2026-12-22-bgm/original/Goliath.mp3", "music": (47.58, 56.0), "gain": 0.4,
        "credit": "음악  Goliath  Scott Buckley (scottbuckley.com.au)  CC BY 4.0", "back": (GAME / "assets/ending/cut_chief.png", 0.66),
        "pages": {"designs": DESIGNS, "hands": HANDS}, "drop": {"unveil": 150, "over": 150},
        "cuts": [("blaze", 14, 550), ("brawl", 14, 12), ("temp", 14, 40), ("designs", 14, 0), ("duel", 14, 24), ("blaze", 14, 262), ("unveil", 14, 200),
                 ("over", 14, 740), ("over", 14, 1100), ("over", 14, 1500), ("hands", 14, 0), ("title", 14, 0, "4일차에 계속", "Blacksmith Return")],
        "head": (14, "AI로 게임 만들기", "3일차"),
        "cards": [
            (14, "오늘의 고민", "게임에서는 내가 이기는데\n이야기에서는 져야 한다.\n어떻게 보여 주지?", LOW),
            (14, "12월 23일  새벽 1:50", "동굴 끝에 큰 공터를 만들고\n졸개들을 앉혀 두었다.\n보스가 나올 자리다.", HIGH),
            (14, "저녁 6:03", "보스는 임시 그림으로\n먼저 싸워 봤다. 재미있다.\n더 돌아다니면 좋겠다.", HIGH),
            (14, "저녁 6:47", "생김새도 다시 그렸다.\n더 크고 무섭게.\n넷 가운데 하나를 골랐다.", HIGH),
            (14, "저녁 7:55", "대검을 휘두를 칸이 모자라\n절반 크기로 그려서\n두 배로 키워 넣었다.", HIGH),
            (14, "밤 9:19", "체력이 절반 남으면\n대검에 불이 붙는다.\n내려찍은 자리가 탄다.", LOW),
            (14, "밤 10:32", "불길이 공터를 가르고\n그 너머에 보스가 서 있다.", HIGH),
            (14, "밤 11:06", "이겼다. 그런데 보스가\n무릎 꿇은 채 불을 다 푼다.", HIGH),
            (14, "그리고", "막아도 소용없다.\n한 방에 날아간다.", HIGH),
            (14, "밤 11:23", "너무 뜨거워 보스도 대검을\n놓친다. AI는 처음에\n주인공 칼을 떨어뜨렸다.", HIGH),
            (14, "밤 11:32", "덴 손 그림은 네 장 그렸다.\n누워서 본 눈높이였고,\n손바닥이 뒤집혀 있었다.", HIGH),
        ],
    },
    # 곡은 한 박이 0.652초인 네 박자입니다. 컷은 두 마디(여덟 박)씩 바뀝니다.
    # wake 는 jail 과 같은 장면(감옥)의 앞부분입니다. 위아래에 검은 띠가 있어 내려서 씁니다(make.sh 가 같은 폴더를 두 이름으로 잇습니다)
    "4": {
        "song": ART / "round-2026-12-22-bgm/original/Peritune_Whistling_Winds.ogg", "music": (5.18, 54.78), "gain": 0.42,
        "credit": "음악  Whistling_Winds  PeriTune (peritune.com)  CC BY 4.0", "back": (GAME / "assets/title/title.png", 0.755),
        "pages": {"mates": MATES, "heads": HEADS, "sword": SWORD, "turn": TURN, "plate": PLATE}, "drop": {"wake": 120},
        "cuts": [("wake", 8, 170), ("mates", 12, 0), ("heads", 8, 0), ("wake", 8, 640), ("sword", 8, 0), ("turn", 8, 0), ("jail", 8, 1195), ("jail", 8, 1508),
                 ("plate", 8, 0), ("title", 8, 0, "5일차에 계속", "Blacksmith Return")],
        "head": (8, "AI로 게임 만들기", "4일차"),
        "cards": [
            (8, "오늘의 고민", "졌다. 눈을 뜨면 감옥이다.\n철창 밖의 저 사람은\n어떻게 생겼을까?", 1240),
            (12, "12월 24일  밤 11:11", "동그란 안경, 묶은 긴 머리,\n긴 코트, 얇고 긴 칼.\n말로 묘사해 다섯을 그렸다.", HIGH),
            (8, "밤 11:21", "둘째를 골랐는데 머리가 작다.\n주인공과 등신을 맞춰\n넷을 더 그렸다.", HIGH),
            (8, "밤 11:31", "감옥과 철창을 만들었다.\n말을 주고받다가\n철컥, 문이 열린다.", 1240),
            (8, "밤 11:42", "칼이 휘어 있어서 폈다.\n이번엔 땅과 수직이라\n어색하다. 비스듬히 눕혔다.", HIGH),
            (8, "밤 11:50", "여덟 방향으로 돌려 그렸다.\nAI가 붙인 방향 이름이\n전부 한 칸씩 밀려 있었다.", HIGH),
            (8, "밤 11:55", "이제 리드가 따라다닌다.\n가방을 두고 떠나려 하면\n불러 세운다.", HIGH),
            (8, "그래서", "가방을 주워야\n가방이 열린다.\n약도 그때부터 쓴다.", HIGH),
            (8, "12월 25일  밤 12:35", "체력 칸이 크고 무거웠다.\n작게 줄이고, 그 밑에\n리드의 칸을 달았다.", HIGH),
        ],
    },
    # 곡은 한 박이 0.96초이고, 모두 64박(열여섯 마디)입니다. narrow, whirl, small 은 옛 커밋을 꺼내 같은 연기를 찍은 것입니다
    "5": {
        "song": ART / "round-2026-12-22-bgm/original/Juggernaut.mp3", "music": (128.69, 61.44), "gain": 0.6,
        "credit": "음악  Juggernaut  Scott Buckley (scottbuckley.com.au)  CC BY 4.0", "back": (GAME / "assets/title/title.png", 0.755),
        "pages": {"sizes": SIZES, "ways": WAYS}, "drop": {"vouch": -120},
        "cuts": [("duel", 6, 125), ("creep", 7, 480), ("vouch", 7, 96), ("sizes", 6, 0), ("narrow", 6, 70), ("great", 5, 40), ("whirl", 6, 325),
                 ("great", 5, 330), ("ways", 7, 0), ("small", 2, 18), ("tumble", 3, 205), ("title", 4, 0, "6일차에 계속", "Blacksmith Return")],
        "head": (6, "AI로 게임 만들기", "5일차"),
        "cards": [
            (6, "오늘의 고민", "보스의 대검을\n작은 주인공이 든다면\n어떻게 휘둘러야 할까?", LOW),
            (7, "12월 25일  저녁 5:49", "그 전에 감옥부터 나간다.\n칼을 빼앗겨서\n맨손으로 숨어 간다.", HIGH),
            (7, "저녁 5:59", "들키면 리드가 둘러대 준다.\n두 번까지는 통한다.", 1250),
            (6, "저녁 6:08", "칼을 쥔 그림 위에\n대검을 덧그렸다.\n크기는 가운데로 골랐다.", HIGH),
            (6, "저녁 6:31", "휘둘러 보니 팔만 돈다.\n궤적도 좁다. 온 힘으로\n더 거세게 휘두르고 싶다.", HIGH),
            (5, "밤 10:56", "온몸을 던지게 다시 그렸다.\n이제 무겁다.", HIGH),
            (6, "밤 11:20", "셋째는 몸까지 한 바퀴\n돌게 했는데 어색하다.\n버렸다.", HIGH),
            (5, "밤 11:38", "몸은 두고, 검만\n머리 위로 크게 돌렸다.", HIGH),
            (7, "12월 26일  밤 12:02", "AI가 몸을 자꾸 엉뚱한 쪽으로\n돌려 그린다. 여덟 방향을\n하나씩 보며 다시 뽑았다.", HIGH),
            (5, "밤 12:24", "구르면 작은 칼로 바뀌었다.\n이제 대검째 구른다.", HIGH),
        ],
    },
    # 곡은 1분에 153박입니다. 여기의 한 박은 그 두 박(0.784초)이고, 두 박이 한 마디, 모두 80박(마흔 마디)입니다.
    # throw, whirl, ride, fend 는 자세마다 그림이 한 장뿐이던 옛 커밋, guards4 는 버그가 있던 옛 커밋에서 찍습니다. opening 과 flail 은 지금의 게임입니다
    "6": {
        "song": ART / "round-2026-12-22-bgm/original/Drums_of_the_Deep.mp3", "music": (42.37, 62.745), "gain": 1.2,
        "credit": "음악  Drums of the Deep  Kevin MacLeod (incompetech.com)  CC BY 4.0", "back": (ART / "round-2026-12-26-grasp/codex/B_eyes.png", 0.5),
        "pages": {"weapons": WEAPONS, "dots": DOTS}, "tags": {"throw": "내던지기", "whirl": "휘돌리기", "ride": "사슬 타고 날아들기", "fend": "물러나며 쓸기"},
        "cuts": [("opening", 8, "whirl+50"), ("lure", 10, "hush-472"), ("grasp", 8, "glove+25"), ("weapons", 10, 0),
                 ("throw", 3, "throw+6"), ("whirl", 3, "whirl+0"), ("ride", 3, "ride+0"), ("fend", 3, "fend+0"),
                 ("guards4", 10, 100), ("dots", 8, 0), ("flail", 10, "whirl-10"), ("title", 4, 0, "7일차에 계속", "Blacksmith Return")],
        "head": (8, "AI로 게임 만들기", "6일차"),
        "cards": [
            (8, "오늘의 고민", "다시 만난 보스가\n저번과 똑같으면 시시하다.\n무엇을 들려 줄까?", 1240),
            (10, "12월 26일  오후 3:02", "대검을 되찾으러 돌아왔다.\n리드가 보초들의 등을\n돌려 놓으면 숨어든다.", HIGH),
            (8, "오후 3:11", "달아오른 대검은\n플레이어가 버튼을 눌러\n직접 쥐게 했다.", HIGH),
            (10, "오후 5:17", "보스의 새 무기는\n줄 달린 긴 철퇴로 정했다.\n넷을 그려 첫째로 골랐다.", HIGH),
            (12, "밤 9:40", "멀리, 넓게, 빠르게.\n자세마다 그림 한 장으로\n재미부터 봤다.", HIGH),
            (5, "밤 9:55", "이상하다. 보초들이\n멍하니 서 있다가\n한 방에 쓰러진다.", HIGH),
            (5, "다 쓰러뜨렸는데", "보스가 안 나온다. 보초들이\n싸움이 시작된 줄 몰랐다.\n그래서 고쳤다.", HIGH),
            (8, "밤 10:02", "자세 두 장 사이를 AI로 채웠다.\n손잡이 끝에 분홍 점을 찍어\n사슬 붙일 자리를 찾게 했다.", HIGH),
            (10, "밤 10:46", "이제 보스가 온몸으로\n철퇴를 휘두른다.", HIGH),
        ],
    },
    # 곡은 3일차와 같은 곡의 뒷부분입니다. 한 박은 1.1667초(2+2+3 의 한 마디)이고, 모두 52박입니다.
    # cold, grasp_old 는 대검에 불이 없던 옛 커밋, trail_rough 와 cover_rough 는 불을 막 넣었을 때의 모습(day7_rough.patch)에서 같은 연기를 찍은 것입니다. final 은 cover 의 뒷부분입니다
    "7": {
        "song": ART / "round-2026-12-22-bgm/original/Goliath.mp3", "music": (263.445, 60.667), "gain": 0.32,
        "credit": "음악  Goliath  Scott Buckley (scottbuckley.com.au)  CC BY 4.0", "back": (DAY7 / "back.png", 0.5),
        "pages": {"ideas": FIRES}, "slow": {"cover_rough": 3, "cover": 3}, "drop": {"grasp_old": 170, "grasp": 170}, "tag_y": 1640,
        "tags": {"trail_rough": "처음", "trail": "고친 뒤", "bots": "봇 네 판, 세 배 빠르게", "cover_rough": "처음", "cover": "고친 뒤", "grasp_old": "처음", "grasp": "고친 뒤"},
        "cuts": [("grip", 2, 0), ("cold", 3, 372), ("ideas", 4, 0), ("wall", 2, 0), ("paint", 5, 12), ("trail_rough", 2, 34), ("trail", 2, 34), ("fire", 5, "release1-56"),
                 ("line", 4, "slam1-28"), ("bots", 4, 40), ("cover_rough", 3, "ride-3"), ("cover", 3, "ride-3"), ("grasp_old", 2, "rise-35"), ("grasp", 2, "rise-35"),
                 ("final", 5, "whirl-43"), ("title", 4, 0, "8일차에 계속", "Blacksmith Return")],
        "head": (5, "AI로 게임 만들기", "7일차"),
        "cards": [
            (5, "오늘의 고민", "분명 불의 대검인데\n쥐고 싸우면 그냥 큰 칼이다.\n불은 어떻게 꺼내 쓰지?", LOW),
            (4, "12월 26일  밤 11:12", "방법 셋을 놓고 골랐다.\n때릴수록 달아오르다가\n한 번에 터뜨리는 쪽으로.", HIGH),
            (7, "밤 11:20", "달아오른 칼을 새로 그리려면\n그림이 572장이다. 대신\n칼의 색만 골라 다시 칠했다.", HIGH),
            (4, "밤 11:25", "칼자국의 불이 얼룩덜룩하다.\n검이 도는 결을 따라\n갈라지게 고쳤다.", HIGH),
            (5, "밤 11:30", "다 달아오르면 W.\n8초 동안 칼이 불타고\n벤 자리마다 불이 남는다.", HIGH),
            (4, "그리고", "넷째 내려치기는 불길이\n멀리 선 보스까지 닿는다.\n전에 내가 당한 공격이다.", HIGH),
            (4, "밤 11:35", "불이 생기니 싸움이 쉬워졌다.\n봇에게 백 판 넘게 시켜 보며\n보스의 체력을 늘렸다.", HIGH),
            (6, "밤 11:39", "내 불빛이 보스의 붉은 예고를\n덮어 버렸다. 이러면 못 피한다.\n예고를 불 위로 올렸다.", HIGH),
            (4, "밤 11:44", "그림에서는 벌겋던 대검이\n일어서면 식어 있었다.\n이제 쥐자마자 뜨겁다.", HIGH),
            (5, "밤 11:47", "직접 싸워 봤다.\n일단 괜찮은 것 같다.\n이제 나도 불이 있다.", HIGH),
        ],
    },
    # 곡은 게임에 넣은 그대로입니다: 이긴 뒤에는 오르골 판이 흐르다가, 입구의 나무 더미가 무너지는 순간(52박) 본곡으로 터집니다. 한 박은 0.6818초이고 모두 88박입니다.
    # won 과 stuck 은 옛 커밋에서 찍은 것입니다. waves 는 소리를 누른 판과 누르기 전 판의 녹음(wave, wave_loud)에서 물결만 그리고, 소리는 틀지 않습니다
    "8": {
        "song": ART / "round-2026-12-22-bgm/original/PerituneMaterial_World_OP2.ogg", "music": (45.66, 60.0), "gain": 0.36,
        "parts": [(ART / "round-2026-12-22-bgm/original/PerituneMaterial_World_OP2.ogg", 0.0, 0, 0.36), (ART / "round-2026-12-22-bgm/original/PerituneMaterial_World_OP2_Musicbox_loop.ogg", 0.20, 4, 0.95),
                  (ART / "round-2026-12-22-bgm/original/PerituneMaterial_World_OP2.ogg", 0.0, 52, 0.40)],
        "credit": "음악  World_OP2,  World_OP2 (Music Box)\nPeriTune (peritune.com)  CC BY 4.0", "back": (AFTER / "codex2/B_glove2.png", 0.62),
        "pages": {"seat": SEAT}, "pans": {"lock": (AFTER / "codex2/A_lock.png", 0.23, 0.66)}, "tag_y": 1640,
        "tags": {"stuck": "처음", "both": "고친 뒤"},
        "cuts": [("won", 10, "won-60"), ("crew", 8, 0), ("seat", 4, 0), ("lock", 4, 0), ("lair", 3, "sword-30"), ("lair", 7, "nudge+10"),
                 ("pile", 8, "sight+36"), ("pile", 8, "fall-327"), ("pile", 8, "fall+0"), ("waves", 8, 0), ("stuck", 2, "fell+16"), ("stuck", 2, "alone+118"), ("both", 2, "rose-30"), ("both", 2, "rose+168"),
                 ("cell", 3, "gaze+56"), ("pile", 5, "leave-128"),
                 ("title", 4, 0, "9일차에 계속", "Blacksmith Return")],
        "head": (5, "AI로 게임 만들기", "8일차"),
        "cards": [
            (10, "오늘의 고민", "드디어 보스를 이겼다.\n그런데 아무 일도 안 생긴다.\n이긴 다음엔 뭘 하지?", LOW),
            (8, "12월 27일  밤 8:35", "할 일을 셋으로 나눠\nAI 셋에게 한꺼번에 맡겼다.", HIGH),
            (4, "밤 8:54", "죽이지 않고 가두기로 했다.\n앉은 모습부터 새로 그렸다.", HIGH),
            (4, "밤 9:05", "이번엔 보스가\n내가 갇혔던 감방에 갇힌다.", HIGH),
            (10, "밤 9:24", "빼앗긴 칼은 보스의 방에.\n금고를 칼로 여는 줄 모르고\n헤매면 리드가 귀띔한다.", HIGH),
            (8, "나가는 길", "도망친 졸개들이\n입구를 막아 놨다.\n왜 그랬는지는 둘이 떠든다.", HIGH),
            (8, "나무니까", "되찾은 불의 대검이\n열쇠다. 벨수록 달아오르고\n불을 풀면 타오른다.", HIGH),
            (8, "그리고", "무너지는 순간 음악도\n오르골에서 주제곡으로\n터지게 했다.", HIGH),
            (8, "밤 9:31", "AI는 소리를 듣지 못한다.\n대신 숫자로 찾아냈다.\n너무 커서 잘린 소리다.", HIGH),
            (8, "밤 9:41", "저장을 만들던 AI가 찾았다.\n보스와 같이 쓰러지면\n빈 공터에 혼자 갇힌다.", HIGH),
            (8, "한 시간 남짓", "이긴 다음의 이야기가\n끝까지 이어졌다.\n이제 동굴 밖으로 나간다.", HIGH),
        ],
    },
    # 9일차부터는 35초 이내입니다. 한 박은 0.43796초이고 모두 64박(16마디)입니다. gate_old 는 로딩 화면이 없던 옛 커밋에서 찍은 것이고, 회색 장은 marks.py 가 실제로 보이던 만큼 늘려 둔 것입니다
    "9": {
        "song": ART / "round-2026-12-22-bgm/mountain/original/6_Skye_Cuillin.mp3", "music": (7.21, 28.03), "gain": 0.83,
        "credit": "음악  Skye Cuillin  Kevin MacLeod (incompetech.com)  CC BY 4.0", "back": (LOADING / "mountain_back.png", 0.34),
        "pairs": {"doors": DOORS}, "dark": ("gate_old", "gate"),
        "strip": (("gate_old", "gray1-34", "굴 앞"), ("gate_old", "gray1+2", "이 틈", "gate", "dark1+90"), ("gate_old", "gray1+50", "굴 안")),
        "cuts": [("gate_old", 10, 0), ("strip", 12, 0), ("doors", 14, 0), ("gate", 20, "dark1-42"), ("title", 8, 0, "10일차에 계속", "Blacksmith Return")],
        "head": (5, "AI로 게임 만들기", "9일차"),
        "cards": [
            (10, "오늘의 고민", "맵을 넘어갈 때마다\n화면이 회색으로 번쩍인다.\n이야기가 뚝 끊긴다.", LOW),
            (12, "12월 27일  밤 11:00", "한 장씩 넘겨 보고 찾았다.\n새 맵을 여는 틈에 가리는 게\n없어서 바탕색이 비쳤다.", HIGH),
            (14, "밤 11:14", "그 틈에 그림을 걸자.\n맵마다 다른 그림으로,\n밝고 재미있게.", HIGH),
            (10, "밤 11:38", "그림을 보는 동안\n뒤에서 다음 맵을 읽는다.", HIGH),
            (10, "읽는 만큼", "대검이 칼끝부터 달아오른다.\n이제 회색 화면은 없다.", HIGH),
        ],
    },
    # 한 박은 0.535714초이고 모두 60박(15마디)입니다. map_old 는 그림만 예전의 것으로 갈아 끼운 같은 화면입니다
    "10": {
        "song": ART / "round-2026-12-22-bgm/mountain/original/2_OverWorld_Folk.mp3", "music": (2.397, 32.143), "gain": 0.40,
        "credit": "음악  OverWorld Folk  PeriTune (peritune.com)  CC BY 4.0", "back": (JOURNEY / "loading/frontier_a.png", 0.42),
        "wipes": {"wipe": (MAPS, [(0.03, 0.22), (0.52, 0.72)], 0.30, 0.42)},
        "cuts": [("map_old", 10, 0), ("wipe", 14, 0), ("map", 20, 0), ("woods", 8, 40), ("title", 8, 0, "11일차에 계속", "Blacksmith Return")],
        "head": (5, "AI로 게임 만들기", "10일차"),
        "cards": [
            (10, "오늘의 고민", "세계의 지도를 그려 넣었는데\n장난감 지도 같다.\n모험을 떠날 맛이 안 난다.", LOW),
            (7, "12월 27일  밤 11:42", "낡은 양피지에\n잉크로 다시 그렸다.\n멋진데, 갈 곳이 안 보인다.", HIGH),
            (7, "밤 11:59", "채색한 지도의 빛깔을\n그 위에 아주 옅게 얹었다.\n이거다.", HIGH),
            (10, "새벽 0:06", "이제 지도를 펼치면\n갈 길이 붉은 점선으로\n꾹꾹 찍힌다.", HIGH),
            (10, "그리고", "길을 고르면\n정말 그 길로 떠난다.", HIGH),
            (8, "그 길의 끝에는", "버섯이 집보다 큰 숲이 있다.", HIGH),
        ],
    },
    # 한 박은 0.48초이고 모두 72박(18마디)입니다. plant 는 plant.py 가 그린 것이고, valleys 의 셋은 절벽 아래의 그림만 다른 같은 걸음입니다
    "11": {
        "song": ART / "round-2026-12-22-bgm/mountain/original/4_Winds_Embrace.mp3", "music": (0.26, 34.56), "gain": 0.60,
        "credit": "음악  Winds_Embrace  PeriTune (peritune.com)  CC BY 4.0", "back": (JOURNEY / "loading/ferry_a.png", 0.62),
        "wipes": {"valleys": (("brow_sky", "brow_code", "brow"), [(0.27, 0.41), (0.60, 0.74)], 64)},
        "cuts": [("small", 10, 20), ("plant", 24, 0), ("valleys", 14, 0), ("bones", 8, 96), ("arrive", 8, 30), ("title", 8, 0, "12일차에 계속", "Blacksmith Return")],
        "head": (5, "AI로 게임 만들기", "11일차"),
        "cards": [
            (10, "오늘의 고민", "갈 길은 정했는데 걸어갈\n땅이 없다. 임시로 만든\n나루터는 좁고, 하늘섬 같다.", LOW),
            (9, "12월 28일  새벽 0:26", "지도에 길부터 긋고\n높낮이를 적으면\n코드가 땅을 빚는다.", HIGH),
            (15, "새벽 0:44", "화면 스물다섯 장 넓이에\n버섯과 나무와 꽃과 바위를\n1,117개 심었다.", HIGH),
            (14, "새벽 2:00", "절벽 아래의 하늘도\n강이 흐르는 골짜기로 바꿨다.\n이제야 높은 데 온 것 같다.", LOW),
            (8, "그래서", "용의 갈비뼈 밑을 지나", HIGH),
            (8, "길 끝까지 가면", "하늘을 나는 배가 기다린다.", LOW),
        ],
    },
    # 한 박은 0.48초이고 모두 66박입니다. hues 는 게임의 셰이더와 같은 셈으로 색을 돌립니다
    "12": {
        "song": ART / "round-2026-12-22-bgm/mountain/original/3_Nostalgic_Jig.mp3", "music": (16.366, 31.68), "gain": 0.36,
        "credit": "음악  Nostalgic_Jig  PeriTune (peritune.com)  CC BY 4.0", "back": (JOURNEY / "loading/frontier_b.png", 0.42),
        "duel": (("duel_sword", "칼", 300), ("duel_great", "대검", 300)), "slow": {"trip": 2},
        "cuts": [("split", 12, 0), ("hues", 10, 0), ("burst", 10, 12), ("duel", 8, 0), ("thief", 10, "robbed-64"), ("trip", 8, "robbed+88"), ("title", 8, 0, "13일차에 계속", "Blacksmith Return")],
        "head": (5, "AI로 게임 만들기", "12일차"),
        "cards": [
            (12, "오늘의 고민", "길에서 만날 첫 몬스터.\n칼로 벴더니 둘로 늘었다.\n그럼 어떻게 이기지?", LOW),
            (10, "12월 27일  밤 11:54", "파란 슬라임 하나만 그리고\n빛깔은 코드로 돌린다.\n그래서 일곱 가지.", HIGH),
            (10, "답은 무기", "불의 대검으로 치면\n갈라지지 않고 터진다.\n두 자루를 바꿔 들 까닭.", LOW),
            (8, "봇에게 똑같이 시켜 보니", "대검이 두 배쯤 빠르다.", 870),
            (10, "고블린은", "때리러 온 게 아니라\n지갑을 털러 왔다.", LOW),
            (8, "그럴 땐", "리드 쪽으로 몬다.\n발은 리드가 건다.", LOW),
        ],
    },
    # 한 박은 0.489초(왈츠 반 마디)이고 모두 66박입니다. 답은 보이지 않습니다
    "13": {
        "song": ART / "round-2026-12-22-bgm/original/Peritune_Whistling_Winds_loop.ogg", "music": (0.22, 32.28), "gain": 0.42,
        "credit": "음악  Whistling_Winds  PeriTune (peritune.com)  CC BY 4.0", "back": (JOURNEY / "loading/ferry_a.png", 0.62),
        "casts": {"orcs": [(JOURNEY / "codex/orc1.png", 2, 540, 1240, 0, 5), *((JOURNEY / f"orcs/try2/ref_{who}.png", 2, x, y, 5 + 0.5 * k, 99) for k, (who, x, y) in enumerate((("boss", 300, 1330), ("axe", 790, 1330), ("club", 340, 1800), ("runt", 780, 1800))))]},
        "cuts": [("aboard", 12, "full+24"), ("rush", 12, "danger-10"), ("count", 12, 0), ("orcs", 12, 0), ("dock", 10, 0), ("title", 8, 0, "14일차에 계속", "Blacksmith Return")],
        "head": (5, "AI로 게임 만들기", "13일차"),
        "cards": [
            (12, "오늘의 고민", "오크와 한배를 타야 한다.\n배는 꼭 셋이 타야 뜨고,\n오크가 더 많아지면 솥행이다.", LOW),
            (12, "이렇게 된다", "다치지는 않는다.\n배가 놀라 되돌아올 뿐.", HIGH),
            (12, "너무 쉬우면 안 되니까", "첫 배에 태울 셋은 스무 가지.\n모두 해 보고, 맞는 것이\n하나뿐이게 만들었다.", HIGH),
            (12, "그리고 오크", "처음 그린 오크 가족은\n너무 착해 보였다.\n그래서 진짜 몬스터로.", HIGH),
            (10, "마지막 문제", "모두 여덟. 셋씩 타면\n하나가 모자란다.\n누구를 태우지?", HIGH),
        ],
    },
    # 한 박은 0.536초이고 모두 64박(16마디)입니다. 오크가 나오면 북으로 바뀌고(북 두 박이 이 편의 세 박이 되게 2.4% 늦춤), 맞붙기 직전에 곡이 끊겼다가, 리드가 막아서고 나서 돌아옵니다.
    # flip 은 같은 자리에서 찍은 옛 판과 새 판입니다. halt 는 막아서고 반 박 뒤에 두 컷으로 나눠, 그때 글이 뜹니다
    "14": {
        "song": FOLK, "music": (4.585, 34.286), "gain": 0.40,
        "parts": [(FOLK, 0.0, 0, 0.40), (DRUMS, 13.156, 16, 1.5, 0.97604, 9), (FOLK, 0.0, 40, 0.0), (FOLK, -10.73, 48, 0.40)],
        "credit": "음악  OverWorld_Folk  PeriTune (peritune.com)  CC BY 4.0\nDrums of the Deep  Kevin MacLeod (incompetech.com)  CC BY 4.0", "back": (ART / "shorts/day14/back.png", 0.70),
        "wipes": {"flip": (("eight", ("two", 40)), [(0.05, 0.22)], 267)}, "casts": {"guards": GUARDS},
        "cuts": [("eight", 8, 10), ("flip", 8, 0), ("clash", 7.5, "boom-1"), ("face", 9, "say1+0"), ("guards", 7.5, 0), ("halt", 6, "halt-177"), ("halt", 2, "halt+16", "", "잠깐만!", 190), ("pact", 8, "say2+20"),
                 ("title", 8, 0, "15일차에 계속", "Blacksmith Return")],
        "head": (5, "AI로 게임 만들기", "14일차"),
        "cards": [
            (8, "오늘의 고민", "나루터에 갔더니\n여덟이 벌써 다 와 있다.\n왜 아직 안 떠났지?", LOW),
            (8, "12월 28일  밤 8:54", "이야기를 뒤집었다.\n이제 둘뿐이고, 배는\n꼭 셋이 타야 뜬다.", LOW),
            (7.5, "둘만 더 오면 되는데", "왔다. 그것도 넷이나.\n하필이면 오크가.", LOW),
            (9, "싸우면 어떻게 될까", "이겨도 문제다.\n수가 줄면 아무도\n배를 못 탄다.", HIGH),
            (7.5, "밤 9:22", "그럼 막아설 사람은\n리드. 두 팔 벌린 자세를\n여덟 방향으로 그렸다.", HIGH),
            (8, "", "", HIGH),
            (8, "그래서", "적과 한배를 탄다.\n이제 까닭이 생겼다.", HIGH),
        ],
    },
    # 밤의 곡은 박이 고르지 않아, 길이를 모두 장(1/60초)으로 적습니다. 컷은 그 곡의 악구가 시작하는 자리입니다: 해가 짐 101.85초, 모닥불 104.87, 골짜기 107.45, 앉은 그림 110.4(다시 그린 것 113.1),
    # 오크 114.88(외침 115.98), 불가의 넷 118.5(물러남 121.4), 제목 123.9. 크기가 0 인 자리는 앞의 곡이 잦아드는 데입니다
    # noon 과 night 는 이어지는 한 장면입니다. 빨리 찍으려고 둘로 나눴고, 같은 장은 늘 똑같이 찍혀 이음매가 보이지 않습니다
    "15": {
        "song": SUNNY, "music": (0.17, 2018 / 60), "gain": 0.56,
        "parts": [(SUNNY, 0.0, 0, 0.56), (SUNNY, 0.0, 464, 0.0), (LULLABY, -93.513, 490, 0.65), (LULLABY, -93.513, 1988, 0.0)],
        "credit": "음악  World_OP2  PeriTune (peritune.com)  CC BY 4.0\nA Dragon's Lullaby  Scott Buckley (scottbuckley.com.au)  CC BY 4.0", "back": (CAMP / "loading/ferry_night.png", 0.42),
        "cuts": [("parted", 245, "more+2"), ("noon", 245, "noon+0"), ("night", 181, "noon+245"), ("night", 332, "noon+426"), ("sits", 269, 0), ("oath", 218, "oath-66"), ("ring", 325, "sit+0"), ("title", 203, 0, "16일차에 계속", "Blacksmith Return")],
        "head": (136, "AI로 게임 만들기", "15일차"), "tags": {"oath": "오크는 먼저 떠난다"}, "tag_y": 215,
        "cards": [
            (245, "오늘의 고민", "같이 스튜까지 먹었는데\n바로 헤어진다.\n뭔가 아쉽다.", LOW),
            (245, "12월 28일  밤 8:54", "하룻밤 자고 가자.\n그런데 이 게임에는\n밤이 없다.", HIGH),
            (181, "밤을 만든다", "하늘빛만 낮췄더니\n그냥 어둡기만 하다.", HIGH),
            (155, "밤을 만든다", "불을 하나 켜자\n밤이 됐다.", HIGH),
            (177, "밤을 만든다", "골짜기 마을에도 불을 켜고\n반딧불이도 날린다.", HIGH),
            (162, "밤 9:20", "앉은 자세를 부탁했더니\n모닥불을 여덟 개나\n같이 그려 왔다.", HIGH),
            (107, "밤 9:24", "사람만 다시.", HIGH),
            (218, "", "", HIGH),
            (174, "그래서", "적이던 오크와 인사하고,\n처음 만난 넷이\n한 불가에 앉았다.", HIGH),
            (151, "", "", HIGH),
        ],
    },
}
SONG, MUSIC, GAIN, CREDIT, CUTS = (DAYS[DAY][k] for k in ("song", "music", "gain", "credit", "cuts"))
CARDS, PAGES, DROP = DAYS[DAY].get("cards", []), DAYS[DAY].get("pages", {}), DAYS[DAY].get("drop", {})
TAGS, TAG_Y = DAYS[DAY].get("tags", {}), DAYS[DAY].get("tag_y", 1716)      # 장면마다 아래에 얹는 이름
SLOW = DAYS[DAY].get("slow", {})      # 느리게 보이는 장면: 한 장을 몇 번씩 보이는지. 소리도 그만큼 늘어집니다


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


def cover(image, middle=0.5):
    """화면을 꽉 채우게 키웁니다. 도트는 정수배라 또렷합니다. 남는 높이는 아래를 버립니다. middle 은 가운데에 둘 가로 자리(0~1)입니다."""
    s = max(W / image.width, H / image.height)
    a = image.resize((round(image.width * s), round(image.height * s)), Image.NEAREST if s == int(s) else Image.LANCZOS)
    x = min(max(round(a.width * middle - W / 2), 0), a.width - W)
    return a.crop((x, 0, x + W, H))


def tag(image, text, y):
    """그림 위에 얹는 꼬리표."""
    f = font(52, 700)
    wide = round(f.getlength(text)) + 56
    pen = ImageDraw.Draw(image)
    pen.rectangle(((W - wide) // 2, y, (W + wide) // 2, y + 84), fill="#2a1c18", outline=GOLD, width=3)
    pen.text((W / 2, y + 42), text, font=f, fill=GOLD, anchor="mm")
    return image


def page(path, spot):
    if spot[0] == "blank":      # 아직 그림이 없는 자리
        return tag(Image.new("RGB", (W, H), "#241c22"), spot[1], 1100)
    if spot[0] == "sprite":     # 도트 시안: 정수배로 키워, 발을 같은 자리에 세웁니다
        art = Image.open(path).convert("RGBA")
        art = art.crop(art.getbbox())
        k = spot[1] or max(1, min(980 // art.width, 1010 // art.height))      # 배율이 0 이면 자리에 들어가는 만큼 키웁니다
        art = art.resize((art.width * k, art.height * k), Image.NEAREST)
        out = Image.new("RGB", (W, H), "#241c22")
        ImageDraw.Draw(out).ellipse((W // 2 - 330, 1596, W // 2 + 330, 1684), fill="#18121a")
        out.paste(art, ((W - art.width) // 2, 1650 - art.height), art)
        return tag(out, spot[2], 1716)
    if spot[0] == "ideas":      # 떠올린 방법들: (그림, 첫 줄, 둘째 줄)을 위아래로 놓고, 고른 것(spot[2])만 밝게 남깁니다
        out = Image.new("RGB", (W, H), "#241c22")
        for k, (picture, *lines) in enumerate(spot[1]):
            row = Image.new("RGB", (960, 300), "#3a2c30")
            row.paste(Image.open(picture).convert("RGB"), (15, 15))
            for j, line in enumerate(lines):
                ImageDraw.Draw(row).text((325, 112 + 78 * j), line, font=font(58, 700), fill=INK, anchor="lm")
            mine = spot[2] == k
            if spot[2] is not None and not mine:
                row = Image.blend(row, Image.new("RGB", row.size, "#1a1418"), 0.72)
            ImageDraw.Draw(row).rectangle((0, 0, 959, 299), outline=GOLD if mine else "#6a5048", width=10 if mine else 3)
            out.paste(row, (60, 640 + 326 * k))
        return out
    if spot[0] == "band":       # 일러스트: 종이 아래에 가로로 길게 놓습니다
        art = Image.open(path).convert("RGB")
        art = art.resize((round(art.width * 1100 / art.height), 1100), Image.LANCZOS)
        x = min(max(round(art.width * spot[1] - W / 2), 0), art.width - W)
        out = Image.new("RGB", (W, H), "#120c10")
        out.paste(art.crop((x, 0, x + W, 1100)), (0, 620))
        return tag(out, spot[2], 1628)
    image = Image.open(path).convert("RGB")
    if spot == WHOLE:
        return cover(image, 0.72)
    left, top, tall = round(spot[0] * image.width), spot[1], spot[2]
    return image.crop((left, top, left + tall * W // H, top + tall)).resize((W, H), Image.LANCZOS)


@lru_cache(maxsize=4)
def paper(date, text, count):
    """일기 한 장. 게임의 말풍선처럼 모서리를 깎은 종이에 글이 count 자까지 적혀 있습니다."""
    f, small = font(57, 640), ImageFont.truetype(str(GAME / "assets/fonts/Galmuri11-Bold.ttf"), 36)
    rows = text.split("\n")
    wide = 900
    assert max(f.getlength(r) for r in rows) < wide - 100, f"글이 종이보다 깁니다: {rows}"
    tall = 118 + 80 * len(rows)
    image = Image.new("RGBA", (wide + 12, tall + 16), (0, 0, 0, 0))
    pen = ImageDraw.Draw(image)
    for move, color, inset in ((12, (8, 4, 10, 110), 0), (0, "#2a1c18", 0), (0, "#f7efdf", 8)):
        a, b, c, d = move + inset, move + inset, move + wide - inset, move + tall - inset
        pen.rectangle((a + 8, b, c - 8, d), fill=color)
        pen.rectangle((a, b + 8, c, d - 8), fill=color)
    pen.text((50, 32), date, font=small, fill="#a4581f")
    left = count
    for k, row in enumerate(rows):
        pen.text((50, 84 + 80 * k), row[:max(left, 0)], font=f, fill="#2a1c18")
        left -= len(row)
    return image


def lay_card(image, frame):
    """영상 전체의 frame 번째 장에 놓일 일기와, 첫머리의 제목을 얹습니다."""
    beat, at = total / beats, 0
    head = DAYS[DAY].get("head")
    if head and frame < head[0] * beat:
        layer = HEAD
        image.paste(layer, (0, 0), layer)
    for number, (long, date, text, y) in enumerate(CARDS):
        if text and at * beat <= frame < (at + long) * beat:      # 글이 비어 있으면 종이를 놓지 않습니다
            age = frame - at * beat
            count = len(text) if number == 0 else int(age / FPS * 26)      # 한 글자씩 적힙니다. 첫 장은 표지라 처음부터 다 보입니다
            sheet = paper(date, text, min(count, len(text)))
            rise = 0 if number == 0 else round(46 * (1 - min(1, age / 9)) ** 2)
            image.paste(sheet, (60, y + rise), sheet)
        at += long


def plan_frame(i, n):
    """굴의 지도 위로, 컴퓨터가 찾은 숨어 갈 길(cave.json 의 ghost)과 그 순간 보초들이 보는 쪽을 그립니다."""
    at = min(1.0, i / (n * 0.94)) * (len(CAVE["ghost"]) - 1)
    image = MAP.copy()
    glow = Image.new("RGBA", MAP.size, (0, 0, 0, 0))
    pen = ImageDraw.Draw(glow)
    k = MAP_SCALE
    for _, x, y, _, watch in CAVE["fights"][0]["enemies"]:
        middle, edge = gaze_at(watch, at * 0.1), [(x * k, y * k)]
        for step in range(31):
            way = math.radians(middle - 42 + 84 * step / 30)
            far = 0
            while far < 440 and VIEW[min(int(y + math.sin(way) * 0.77 * far), VIEW.shape[0] - 1), min(int(x + math.cos(way) * far), VIEW.shape[1] - 1)]:
                far += 8
            edge.append(((x + math.cos(way) * far) * k, (y + math.sin(way) * 0.77 * far) * k))
        pen.polygon(edge, fill=(255, 214, 86, 78), outline=(255, 214, 86, 190))
        pen.ellipse((x * k - 13, y * k - 13, x * k + 13, y * k + 13), fill="#d8362c", outline="#2a0a0a", width=3)
    way = [(x * k, y * k) for x, y in CAVE["ghost"][:int(at) + 1]]
    if len(way) > 1:
        pen.line(way, fill="#1a0c06", width=15, joint="curve")
        pen.line(way, fill="#ff9d3c", width=8, joint="curve")
    x, y = way[-1]
    pen.ellipse((x - 17, y - 17, x + 17, y + 17), fill="#ffffff", outline="#1a0c06", width=4)
    image.paste(glow, (0, 0), glow)
    out = Image.new("RGB", (W, H), "#0c0709")
    out.paste(image, ((W - image.width) // 2, 690))
    return out


def gaze_at(watch, time):
    """tools/art/cave.py 와 게임의 gaze_at 과 같은 계산입니다."""
    turns = [(b[0] - a[0] + 180) % 360 - 180 for a, b in zip(watch, watch[1:] + watch[:1])]
    left = time % sum(w[1] + abs(t) / 90 for w, t in zip(watch, turns))
    for (angle, hold), turn in zip(watch, turns):
        if left < hold:
            return angle
        left -= hold
        if left < abs(turn) / 90:
            return angle + math.copysign(left * 90, turn)
        left -= abs(turn) / 90
    return watch[0][0]


def make_map():
    """지도와, 시야가 지나갈 수 있는 자리."""
    image = Image.open(GAME / "assets/map/cave.png").convert("RGB")
    table = json.loads((GAME / "assets/props/props.json").read_text())
    view = np.array(Image.open(GAME / "assets/map" / CAVE["walk"]).convert("L").resize(image.size, Image.NEAREST)) > 127
    yy, xx = np.mgrid[:view.shape[0], :view.shape[1]]
    for name, x, y, flip, size in sorted(CAVE["props"], key=lambda p: p[2]):
        thing = Image.open(GAME / f"assets/props/{name}.png").convert("RGBA")
        foot = table[name]["foot"]
        if flip:
            thing, foot = thing.transpose(Image.FLIP_LEFT_RIGHT), [thing.width - foot[0], foot[1]]
        image.paste(thing, (round(x - foot[0]), round(y - foot[1])), thing)
        if table[name]["cover"]:
            view &= np.hypot(xx - x, (yy - y) / 0.6) > table[name]["radius"] * 0.8
    image = image.crop((0, 0, 2760, image.height))
    k = W / image.width
    return image.resize((W, round(image.height * k)), Image.LANCZOS), view, k


def title_frame(i, n):
    """마지막 컷: 주인공의 그림이 천천히 다가오고, 아래가 어두워집니다."""
    s = 1.0 + 0.06 * i / n
    x, y = (W - W / s) / 2, (H - H / s) * 0.4
    a = BACK.crop((round(x), round(y), round(x + W / s), round(y + H / s))).resize((W, H), Image.LANCZOS)
    return Image.composite(a, Image.new("RGB", (W, H), "#0c0709"), SHADE)


@lru_cache(maxsize=1)
def grip():
    art = Image.open(ART / "round-2026-12-26-grasp/codex/A_grip.png").convert("RGB")
    return art.resize((round(art.width * H / art.height), H), Image.LANCZOS)


def grip_frame(i, n):
    """달아오른 대검을 쥔 손의 일러스트 위를 천천히 옆으로 지나갑니다."""
    x = round(grip().width * (0.35 + 0.05 * i / n) - W / 2)
    return grip().crop((x, 0, x + W, H))


ART_H = 1326      # 종이 아래에 놓는 일러스트의 높이. 나란히 일하는 셋의 띠(crew_frame)와 같은 자리입니다


@lru_cache(maxsize=2)
def tall_art(path):
    art = Image.open(path).convert("RGB")
    return art.resize((round(art.width * ART_H / art.height), ART_H), Image.LANCZOS)


def pan_frame(scene, i, n):
    """일러스트를 일기 종이의 아래에 놓고, 천천히 옆으로 지나갑니다."""
    path, a, b = DAYS[DAY]["pans"][scene]
    at = i / n
    at = at * at * (3 - 2 * at)
    x = min(max(round(tall_art(path).width * (a + (b - a) * at) - W / 2), 0), tall_art(path).width - W)
    out = Image.new("RGB", (W, H), "#120c10")
    out.paste(tall_art(path).crop((x, 0, x + W, ART_H)), (0, 536))
    return out


def wipe_frame(scene, i, n):
    """같은 자리를 그린 그림들을 차례로 바꿉니다. 화면은 천천히 옆으로 흐릅니다."""
    arts, turns, *way = DAYS[DAY]["wipes"][scene]
    at = i / n

    def seen(one):
        if isinstance(one, str):
            one = (one, way[0])
        if isinstance(one, tuple):
            return cover(Image.open(shots(one[0])[one[1] + i]).convert("RGB"))
        return crop_art(one, way[0] + (way[1] - way[0]) * at)
    done = sum(at >= end for _, end in turns)              # 다 바뀐 뒤에는 앞의 그림을 읽지 않습니다. 장면도 거기까지만 찍으면 됩니다
    out = seen(arts[done])
    for art, (start, end) in list(zip(arts[1:], turns))[done:]:
        part = min(max((at - start) / (end - start), 0), 1)
        x = round((W + 60) * part * part * (3 - 2 * part)) - 30
        if x <= -30:
            break
        out.paste(seen(art).crop((0, 0, max(x, 0), H)), (0, 0))
        if part < 1:
            pen = ImageDraw.Draw(out, "RGBA")
            for wide, alpha in ((44, 34), (24, 70), (10, 190), (4, 255)):
                pen.rectangle((x - wide // 2, 0, x + wide // 2, H), fill=(255, 236, 178, alpha))
    return out


def crop_art(path, middle):
    """가로로 긴 그림(16:9)에서 화면만큼. 찢어진 테두리는 들어오지 않게 조금 크게 봅니다."""
    art = big_art(path)
    x = min(max(round(art.width * middle - W / 2), 0), art.width - W)
    y = (art.height - H) // 2
    return art.crop((x, y, x + W, y + H))


@lru_cache(maxsize=6)
def big_art(path):
    art = Image.open(path).convert("RGB")
    k = H * 1.08 / art.height
    return art.resize((round(art.width * k), round(art.height * k)), Image.LANCZOS)


def pairs_frame(scene, i, n):
    """가로로 긴 그림을 위아래로 둘씩 놓고, 한 박에 하나씩 번갈아 갈아 끼웁니다. 새로 들어온 그림은 살짝 밝았다가 가라앉습니다."""
    arts, beat = DAYS[DAY]["pairs"][scene], total / beats
    now = min(int(i / beat), len(arts) - 1)
    out = Image.new("RGB", (W, H), "#120c10")
    for slot in range(2):
        k = max(now if now % 2 == slot else now - 1, slot)
        picture = flat_art(arts[k])
        age = i - k * beat
        if k >= 2 and 0 <= age < 8:
            picture = Image.blend(picture, Image.new("RGB", picture.size, INK), 0.55 * (1 - age / 8) ** 2)
        out.paste(picture, (0, 590 + 640 * slot))
    return out


@lru_cache(maxsize=16)
def flat_art(path):
    art = Image.open(path).convert("RGB")
    return art.resize((W, round(art.height * W / art.width)), Image.LANCZOS)


# 색마다 [색상(도), 채도, 밝기]. game/scripts/actors/wild_slime.gd 의 COLORS 와 같고, 뒤의 둘은 화면에서 설 자리입니다
HUES = [(203, 1.0, 1.0, 540, 1010), (128, 0.78, 1.0, 250, 1210), (335, 0.62, 1.05, 830, 1210), (46, 0.86, 1.06, 540, 1390), (274, 0.66, 1.0, 235, 1600), (8, 0.80, 1.02, 845, 1600), (172, 0.70, 1.0, 540, 1760)]


@lru_cache(maxsize=8)
def dyed(k):
    """k 번째 색의 튀는 그림 열세 장(남쪽)과 앉아 숨 쉬는 여덟 장. 게임의 셰이더(figure.gd 의 dye)와 같은 셈입니다."""
    hue, rich, bright = HUES[k][:3]
    out = []
    for name, count in (("hop", 13), ("idle", 8)):
        a = np.array(Image.open(GAME / f"assets/characters/slime/{name}.png").convert("RGBA").crop((0, 0, 160 * count, 160)))
        hsv = np.array(Image.fromarray(a[..., :3]).convert("HSV")).astype(np.float32) / 255
        body = (hsv[..., 0] > 0.472) & (hsv[..., 0] < 0.695)
        new = np.stack([(hsv[..., 0] + (hue - 203) / 360) % 1, np.minimum(hsv[..., 1] * rich, 1), np.minimum(hsv[..., 2] * bright, 1)], -1)
        rgb = np.array(Image.fromarray(np.uint8(new * 255), "HSV").convert("RGB"))
        a[..., :3] = np.where(body[..., None], rgb, a[..., :3])
        sheet = Image.fromarray(a)
        out.append([sheet.crop((160 * c, 0, 160 * c + 160, 160)).resize((800, 800), Image.NEAREST) for c in range(count)])
    return out


@lru_cache(maxsize=1)
def lawn():
    """슬라임이 뛰어놀 풀밭. 나루터까지 가는 길의 풀 그림을 두 배로 깝니다."""
    grass = Image.open(JOURNEY / "kit/t_meadow.png").convert("RGB")
    tile = grass.resize((grass.width * 2, grass.height * 2), Image.NEAREST)
    out = Image.new("RGB", (W, H))
    out.paste(tile.crop((200, 60, 200 + W, 60 + H)), (0, 0))
    return out


def hues_frame(i, n):
    """파란 슬라임 하나로 시작해, 박자마다 다른 빛깔이 하나씩 뛰어 들어옵니다."""
    out = lawn().copy()
    step = n / 10                                          # 이 컷은 열 박입니다
    pen = ImageDraw.Draw(out, "RGBA")
    here = []
    for k, (_, _, _, x, y) in enumerate(HUES):
        age = i - (0 if k == 0 else (1.6 + k) * step)
        if age >= 0:
            here.append((y, k, x, age))
    for y, k, x, age in sorted(here):
        lap = step * 2                                     # 두 박에 한 번 튑니다
        t = (age + (0 if k else lap * 0.5)) % lap / lap
        up = max(math.sin(math.pi * min(max((t - 0.22) / 0.46, 0), 1)), 0)
        cell = 1 if t < 0.10 else 2 if t < 0.22 else 3 + int((t - 0.22) / 0.46 * 6) if t < 0.68 else min(9 + int((t - 0.68) / 0.32 * 4), 12)
        come = min(age / (step * 0.9), 1.0) if k else 1.0   # 화면 아래에서 뛰어 들어옵니다
        sx, sy = x + (1 - come) * (540 - x) * 0.4, y + 70 + (1 - come) ** 2 * 620
        wide = 128 * (1 - 0.35 * up)
        pen.ellipse((sx - wide, sy - 30 * (1 - 0.3 * up), sx + wide, sy + 30 * (1 - 0.3 * up)), fill=(10, 30, 20, 120))
        im = dyed(k)[0][min(cell, 12)]
        out.paste(im, (round(sx - 400), round(sy - 775 - 150 * up)), im)
    return out


def duel_frame(i, n):
    """같은 자리의 같은 적을 위는 칼로, 아래는 대검으로 잡습니다. 다 잡으면 멎는 시계를 얹습니다. (장면, 이름, 화면의 위쪽 자리)는 DAYS 의 duel 입니다."""
    out = Image.new("RGB", (W, H), "#120c10")
    pen = ImageDraw.Draw(out)
    for k, (scene, name, top) in enumerate(DAYS[DAY]["duel"]):
        shots = duel_shots(scene)
        won = start_of(scene, "won+0")
        at = min(i * 2, len(shots) - 1)
        im = Image.open(shots[at]).convert("RGB").crop((0, top, 720, top + 636)).resize((W, 954), Image.NEAREST)
        out.paste(im, (0, k * 966))
        done = at >= won
        text = f"{name}  {min(at, won) / 60:.1f}초"
        x, y = 80, (752, 1078)[k]                          # 가운데의 글 바로 위와 아래
        wide = pen.textlength(text, font=font(64, 800))
        pen.rounded_rectangle((x, y, x + wide + 56, y + 92), 14, fill="#f6efdc" if done else "#2c2428", outline="#120c10", width=6)
        pen.text((x + 28, y + 46), text, font=font(64, 800), fill="#8a3a1c" if done else "#fff4e0", anchor="lm")
    return out


@lru_cache(maxsize=4)
def duel_shots(scene):
    return sorted((SHOTS / scene).glob("*.png"))


def cast_frame(scene, i, n):
    """시안을 풀밭에 세웁니다. (그림, 몇 배, 발의 x, y, 나오는 박, 들어가는 박)마다 위에서 뛰어내렸다가 왼쪽으로 걸어 나갑니다."""
    out = lawn().copy()
    pen = ImageDraw.Draw(out, "RGBA")
    beat = i / n * next(c[1] for c in CUTS if c[0] == scene)
    for path, scale, x, y, begin, end in DAYS[DAY]["casts"][scene]:
        age, left = (beat - begin) / 0.7, (beat - end) / 0.6
        if age <= 0 or left >= 1:
            continue
        im = standee(path, scale)
        up = 900 * (1 - age) ** 2 if age < 1 else 46 * math.sin(math.pi * min((age - 1) / 0.6, 1))
        gone = 1300 * max(left, 0) ** 2
        wide = im.width * 0.36
        pen.ellipse((x - gone - wide, y - 26, x - gone + wide, y + 26), fill=(10, 30, 20, 110))
        out.paste(im, (round(x - gone - im.width / 2), round(y - up - im.height + 8)), im)
    return out


@lru_cache(maxsize=1)
def seated():
    """앉은 리드 여덟의 (처음 그림, 다시 그린 그림)과, 처음 그림에서 오려 낸 모닥불 하나."""
    out = [[Image.open(CAMP / f"pixellab/raw/{take}/rotations/{way}.png").convert("RGBA").resize((512, 512), Image.NEAREST) for take in ("reed_sit_a/Sitting", "reed_sit/Sitting_B")] for way, _, _ in SEATED]
    fire = Image.open(CAMP / "pixellab/raw/reed_sit_a/Sitting/rotations/west.png").convert("RGBA").crop((14, 118, 78, 192))
    fire.paste((0, 0, 0, 0), (56, 0, 64, 32))              # 함께 오려진 칼자루 끝을 지웁니다
    return out, fire.resize((fire.width * 3, fire.height * 3), Image.NEAREST)


@lru_cache(maxsize=1)
def soil():
    """모닥불 둘레의 흙바닥. 나루터까지 가는 길의 흙 그림을 두 배로 깝니다."""
    tile = Image.open(JOURNEY / "kit/t_path.png").convert("RGB")
    return tile.resize((tile.width * 2, tile.height * 2), Image.NEAREST).crop((200, 60, 200 + W, 60 + H))


def fire_light(image, fires, dark, wide):
    """그림에 밤의 빛을 입힙니다: 푸른 어둠(dark)에 모닥불 [(x, y, 퍼지는 거리, 세기)]의 빛을 더해 곱합니다. wide 는 그 거리를 늘리는 몫입니다."""
    yy, xx = np.mgrid[4:H:8, 4:W:8].astype(np.float32)
    light = np.empty((*yy.shape, 3), np.float32)
    light[:] = dark
    for x, y, far, power in fires:
        light += (power * np.exp(-((xx - x) ** 2 + ((yy - y) / 0.85) ** 2) / (far * wide) ** 2))[..., None] * np.array((1.0, 0.68, 0.36), np.float32)
    small = Image.fromarray(np.uint8(np.minimum(light, 1.45) * 170)).resize((W, H), Image.BILINEAR)
    return Image.fromarray(np.uint8(np.clip(np.asarray(image, np.float32) * (np.asarray(small, np.float32) / 170), 0, 255)))


def sits_frame(i, n):
    """밤의 흙바닥에 앉은 리드가 하나씩 나타납니다. 처음 그림에는 저마다 모닥불이 딸려 있습니다. 금빛 줄이 지나가면 사람만 남고, 불은 가운데에 하나뿐입니다."""
    (people, fire), out = seated(), None
    part = min(max((i - 160) / 26, 0), 1)
    edge = round((W + 60) * part * part * (3 - 2 * part)) - 30
    for take in ((0,) if part <= 0 else (1,) if part >= 1 else (0, 1)):
        ground, crowd, fires = soil().copy(), Image.new("RGBA", (W, H), (0, 0, 0, 0)), []
        pen = ImageDraw.Draw(ground, "RGBA")
        if take:
            fires.append((540, 1190, 520, 1.15 + 0.06 * math.sin(i * 0.9) + 0.05 * math.sin(i * 0.37)))
        for k in sorted(range(8), key=lambda one: SEATED[one][2]):
            _, x, y = SEATED[k]
            age = (i - 4 - 13 * k) / 9
            if not take and age <= 0:
                continue
            drop = 0 if take or age >= 1 else round(90 * (1 - age) ** 2)
            pen.ellipse((x - 118, y - 34, x + 118, y + 22), fill=(20, 12, 24, 130))
            if not take:
                fires.append((x - 252 + FLAMES[k][0] * 2, y - 398 + FLAMES[k][1] * 2, 190, min(age, 1) * (0.8 + 0.6 * max(0, 1 - abs(age - 1.2)) + 0.07 * math.sin(i * 0.8 + k * 2))))
            crowd.alpha_composite(people[k][take], (x - 252, y - 398 - drop))
        if take:
            pen.ellipse((540 - 116, 1262 - 40, 540 + 116, 1262 + 18), fill=(20, 12, 24, 130))
            crowd.alpha_composite(fire, (540 - fire.width // 2, 1270 - fire.height))
        lit = fire_light(ground, fires, (0.27, 0.32, 0.62), 1.0)
        lit.paste(fire_light(crowd.convert("RGB"), fires, (0.46, 0.48, 0.74), 1.5), (0, 0), crowd)
        out = out or lit
        if out is not lit:
            out.paste(lit.crop((0, 0, max(edge, 0), H)), (0, 0))
    if 0 < part < 1:
        pen = ImageDraw.Draw(out, "RGBA")
        for wide, alpha in ((44, 34), (24, 70), (10, 190), (4, 255)):
            pen.rectangle((edge - wide // 2, 0, edge + wide // 2, H), fill=(255, 236, 178, alpha))
    return out


@lru_cache(maxsize=16)
def standee(path, scale):
    if isinstance(path, tuple):                            # 시트의 한 칸. 두 팔의 길이가 달라도 발이 가운데에 오게 좌우를 같은 너비로 오립니다
        im = Image.open(path[0]).convert("RGBA").crop((0, path[1], 256, path[1] + 256))
        left, top, right, bottom = im.getbbox()
        half = max(128 - left, right - 128)
        im = im.crop((128 - half, top, 128 + half, bottom))
    else:
        im = Image.open(path).convert("RGBA")
        im = im.crop(im.getbbox())
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)


@lru_cache(maxsize=1)
def folk():
    """나루터의 첫 배에 태워 볼 수 있는 여섯의 얼굴. 게임의 표(ferry_panel.gd)와 같은 자리를 오려 냅니다."""
    rows = {r["id"]: r for r in json.loads((GAME / "assets/map/ferry.json").read_text())["ferry"]["folk"]}
    out = []
    for who in ("reed", "elf", "priest", "boss", "axe", "club"):
        row = rows[who]
        sheet = Image.open(GAME / f"assets/characters/{row['who']}/idle.png").convert("RGBA")
        cell = {"orc_boss": 352, "orc_axe": 352, "orc_club": 320}.get(row["who"], 256)
        x, y = 128 + (cell - 256) // 2 + row["face"][0], 200 + (cell - 256) // 2 + row["face"][1]
        box = Image.new("RGBA", (82, 82), "#e8dcc0" if row["side"] == "us" else "#b9a58c")
        box.alpha_composite(sheet.crop((x, y, x + row["face"][2], y + row["face"][2])).resize((82, 82), Image.LANCZOS))
        out.append(box)
    return out


def count_frame(i, n):
    """첫 배에 태울 셋을 고르는 스무 가지를 하나씩 뒤집어 봅니다. 맞는 하나는 끝까지 뒤집지 않습니다(답을 미리 보이지 않게)."""
    out = Image.new("RGB", (W, H), "#2c2428")
    pen = ImageDraw.Draw(out)
    trios = [t for t in itertools.combinations(range(6), 3)]
    trios = [trios[(k * 7 + 3) % 20] for k in range(20)]
    wrong = 0
    for k, trio in enumerate(trios):
        x, y = 36 + (k % 3) * 344, 640 + (k // 3) * 176
        if k >= 18:
            x += 172                                       # 마지막 줄의 둘은 가운데로
        age = (i / n - 0.10 - 0.036 * k) / 0.05
        right = trio == (3, 4, 5)
        pen.rounded_rectangle((x, y, x + 320, y + 150), 14, fill="#f6efdc" if age > 0.5 and not right else "#4a3b36", outline="#f2c879" if right and i / n > 0.86 else "#120c10", width=6)
        if right or age <= 0.5:
            shown = i / n > 0.86 and right
            pen.text((x + 160, y + 75), "?", font=font(104 if shown else 84, 800), fill=GOLD if shown else "#8a7466", anchor="mm")
            continue
        for j, who in enumerate(trio):
            out.paste(folk()[who], (x + 22 + j * 97, y + 34))
        wrong += 1
        if age > 1:
            pen.ellipse((x + 262, y - 18, x + 334, y + 54), fill="#e0402e", outline="#120c10", width=6)
            for one in ((x + 282, y + 2, x + 314, y + 34), (x + 314, y + 2, x + 282, y + 34)):
                pen.line(one, fill="#fff4e0", width=11)
    return out


def strip_frame(i, n):
    """찍은 장 셋을 나란히 놓습니다. 가운데는 절반이 지나면 다른 장면의 장으로 바뀝니다: (장면, 장, 이름[, 바뀔 장면, 장])"""
    out = Image.new("RGB", (W, H), "#241c22")
    pen = ImageDraw.Draw(out)
    for k, (scene, first, name, *then) in enumerate(DAYS[DAY]["strip"]):
        if i < n * 0.09 * k:
            continue
        new = then and i >= n * 0.62
        if new:
            scene, first = then
        wide = 486 if then else 264                     # 가운데 것을 크게
        shot = Image.open(shots(scene)[start_of(scene, first)]).convert("RGB").resize((wide, wide * 16 // 9), Image.LANCZOS)
        x, y = (16, 297, 800)[k], 1160 - shot.height // 2
        out.paste(shot, (x, y))
        pen.rectangle((x - 5, y - 5, x + wide + 4, y + shot.height + 4), outline=(GOLD if new else "#ff4a36") if then else "#6a5048", width=9 if then else 5)
        pen.text((x + wide / 2, y + shot.height + 58), name, font=font(50, 700), fill=(GOLD if new else "#ff6a50") if then else INK, anchor="mm")
    return out


CREW = (("cell", "talk+30", 0.345, "AI 1   감옥과 보스의 방"), ("pile", "lit-36", 0.70, "AI 2   막힌 입구"), (None, None, 0, "AI 3   저장과 이어하기"))
STRIP = 434      # 나란히 일하는 셋의 띠 하나의 높이


def crew_frame(i, n):
    """AI 셋이 같은 때에 만든 것을 위아래 세 띠로 함께 보입니다. 셋째는 기록이 생기기 전과 뒤의 시작 화면입니다."""
    out = Image.new("RGB", (W, H), "#120c10")
    for k, (scene, first, middle, name) in enumerate(CREW):
        if scene:
            shot = Image.open(shots(scene)[start_of(scene, first) + i]).convert("RGB")
            top = round(shot.height * middle) - STRIP // 4
            strip = shot.crop((0, top, shot.width, top + STRIP // 2)).resize((W, STRIP), Image.NEAREST)
        else:
            shot = Image.open(DAY8 / ("title_new.png" if i < n * 0.45 else "title_saved.png")).convert("RGB")
            strip = shot.crop((30, 296, 30 + 716, 296 + round(716 * STRIP / W))).resize((W, STRIP), Image.LANCZOS)
        y = 536 + (STRIP + 12) * k
        out.paste(strip, (0, y))
        f, pen = font(44, 700), ImageDraw.Draw(out)
        pen.rectangle((0, y + STRIP - 66, round(f.getlength(name)) + 52, y + STRIP), fill="#2a1c18")
        pen.text((26, y + STRIP - 34), name, font=f, fill=GOLD, anchor="lm")
    return out


@lru_cache(maxsize=8)
def shots(scene):
    return sorted((SHOTS / scene).glob("*.png"))


@lru_cache(maxsize=2)
def wave(scene):
    """무너지는 순간의 앞뒤 1.6초를 세로줄마다의 (꼭대기, 바닥, 잘렸는지)로 줄이고, 잘린 표본이 모두 몇 개인지도 셉니다."""
    x = audio(next((SHOTS / scene).glob("*.wav")), 0, 60)
    loud = np.abs(x).max(1)
    middle = int(np.argmax(np.convolve(loud, np.ones(RATE // 10), "same")))
    seg = x[max(0, middle - int(0.5 * RATE)):middle + int(1.1 * RATE)]
    cells = np.array_split(seg, 240)
    return [(c.max(), c.min(), bool((np.abs(c) >= 0.999).any())) for c in cells], int((loud >= 0.999).sum())


def wave_frame(i, n):
    """소리의 물결. 위는 처음, 아래는 고친 뒤이고, 한계에 닿아 잘린 곳은 붉습니다."""
    out = Image.new("RGB", (W, H), "#1c1519")
    pen = ImageDraw.Draw(out)
    for k, (scene, name) in enumerate((("wave_loud", "처음"), ("wave", "고친 뒤"))):
        cells, cut = wave(scene)
        middle, high = 910 + 590 * k, 215
        shown = min(1.0, max(0.0, (i / n - 0.44 * k) / 0.40))
        for y in (middle - high, middle + high):
            pen.line((40, y, W - 40, y), fill="#d8362c", width=4)
        for j, (a, b, clipped) in enumerate(cells[:round(len(cells) * shown)]):
            x = 60 + j * 4
            pen.line((x, middle - high * a, x, middle - high * b), fill="#ff4a36" if clipped else "#e6c79a", width=3)
        done = round(cut * shown)
        label = font(50, 700)
        pen.text((60, middle + high + 48), name, font=label, fill=GOLD, anchor="lm")
        if shown > 0:
            pen.text((W - 60, middle + high + 48), f"잘린 소리 {done}개", font=label, fill="#ff6a50" if cut else INK, anchor="rm")
    return out


@lru_cache(maxsize=1)
def wall():
    """대검이 그려진 칸을 모두 이어 붙인 벽과, 칸의 수. 아홉 칸씩 한 줄입니다."""
    home, cells = GAME / "assets/characters/hero_great", []
    for motion, rows in json.loads((home / "blade.json").read_text()).items():
        sheet = Image.open(home / f"{motion}.png").convert("RGBA")
        for r, row in enumerate(rows):
            for c, pair in enumerate(row):
                if pair:
                    cells.append(sheet.crop((c * 448 + 74, r * 448 + 60, c * 448 + 374, r * 448 + 360)).resize((120, 120), Image.LANCZOS))
    out = Image.new("RGB", (W, 120 * math.ceil(len(cells) / 9)), "#80707a")
    for k, one in enumerate(cells):
        out.paste(one, (k % 9 * 120, k // 9 * 120), one)
    return out, len(cells)


def wall_frame(i, n):
    """벽을 처음부터 끝까지 훑으며 몇 장인지 셉니다."""
    image, count = wall()
    at = min(1.0, i / (n * 0.86))
    at = at * at * (3 - 2 * at)
    y = round((image.height - H) * at)
    return tag(image.crop((0, y, W, y + H)), f"{round(count * at)}장", TAG_Y)


def bots_frame(i, n):
    """봇 네 판을 한 화면에 나란히, 세 배 빠르게 보입니다. 장면은 bot1~bot4 이고 540x960 이라 크기를 바꾸지 않습니다."""
    out = Image.new("RGB", (W, H))
    for k in range(4):
        out.paste(Image.open(bot_frames()[k][40 + i * 3]).convert("RGB"), (k % 2 * W // 2, k // 2 * H // 2))
    pen = ImageDraw.Draw(out)
    pen.line((W // 2, 0, W // 2, H), fill="#120c10", width=8)
    pen.line((0, H // 2, W, H // 2), fill="#120c10", width=8)
    return out


@lru_cache(maxsize=1)
def bot_frames():
    return [sorted((SHOTS / f"bot{k}").glob("*.png")) for k in range(1, 5)]


BACK = cover(Image.open(DAYS[DAY]["back"][0]).convert("RGB"), DAYS[DAY]["back"][1])
ramp = np.interp(np.arange(H), [0, 900, 1350, H], [235, 235, 70, 40]).astype(np.uint8)
SHADE = Image.fromarray(np.repeat(ramp[:, None], W, 1))

total = round(MUSIC[1] * FPS)
beats = sum(c[1] for c in CUTS)
assert not CARDS or sum(c[0] for c in CARDS) == beats - CUTS[-1][1], "일기의 길이가 마지막 컷 앞까지와 다릅니다"
HEAD = words([(DAYS[DAY]["head"][1], 104, 700, INK, TEXT_Y), (DAYS[DAY]["head"][2], 190, 800, GOLD, TEXT_Y + 170)]) if "head" in DAYS[DAY] else None
if any(c[0] == "plan" for c in CUTS):
    CAVE = json.loads((GAME / "assets/map/cave.json").read_text())
    MAP, VIEW, MAP_SCALE = make_map()
edges = [round(total * sum(c[1] for c in CUTS[:i]) / beats) for i in range(len(CUTS) + 1)]


def audio(path, start, seconds, speed=1.0, bright=0):
    change = [f"atempo={speed}"] * (speed != 1.0) + [f"highshelf=f=250:g={bright}"] * (bright != 0)
    change = ["-af", ",".join(change)] if change else []
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(start), "-t", str(seconds * speed), "-i", str(path), *change, "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def start_of(scene, first):
    """컷이 시작할 장. "whirl+20" 이면 그 장면의 기록에서 whirl 이 처음 적힌 장을 찾습니다."""
    if isinstance(first, int):
        return first
    name, sign, more = re.fullmatch(r"(\w+)([+-])(\d+)", first).groups()
    log = (SHOTS.parent / f"{(SHOTS / scene).resolve().name.removesuffix('_held')}.log").read_text()
    found = re.search(rf"^PROMO {name} (\d+)$", log, re.M)
    assert found, f"{scene}: 기록에 {name} 이 없습니다"
    return int(found[1]) + int(sign + more)


def draw(index):
    """컷 하나를 그려 소리 없는 영상 조각으로 만듭니다."""
    scene, beat, first, *text = CUTS[index]
    small, big, size = [*text, *("", "", 116)[len(text):]]
    first = start_of(scene, first)
    n = edges[index + 1] - edges[index]
    if scene == "title":
        text = words([(big, 104, 600, GOLD, 1330), (small, 58, 600, INK, 1460), *((line, 27, 500, "#cbb79c", 1560 + 42 * k) for k, line in enumerate(CREDIT.split("\n")))])
    elif index == 0:
        text = words([(small, 104, 700, INK, TEXT_Y), (big, 190, 800, GOLD, TEXT_Y + 170)])
    else:
        text = words([(small, 74, 700, INK, TEXT_Y - 14), (big, size, 800, GOLD, TEXT_Y + 96)])
    frames = sorted((SHOTS / scene).glob("*.png"))
    frames = frames or sorted((SHOTS / scene).glob("*.webp"))      # 게임이 나눠 저장한 장(make.sh 의 quick)
    if scene in PAGES:
        pages = {p: page(*p) for p in dict.fromkeys(PAGES[scene])}
        turn = max(beat, len(PAGES[scene]))      # 그림이 박보다 많으면 고르게 나눠 넘깁니다(움직이는 그림)
        frames = [pages[PAGES[scene][min(i * turn // n, len(PAGES[scene]) - 1)]] for i in range(n)]
    made = {"title": title_frame, "plan": plan_frame, "grip": grip_frame, "wall": wall_frame, "bots": bots_frame, "crew": crew_frame, "waves": wave_frame, "strip": strip_frame, "hues": hues_frame, "count": count_frame, "duel": duel_frame}.get(scene)
    if scene == "sits":
        made = sits_frame
    if scene in DAYS[DAY].get("pans", {}):
        made = partial(pan_frame, scene)
    if scene in DAYS[DAY].get("pairs", {}):
        made = partial(pairs_frame, scene)
    if scene in DAYS[DAY].get("wipes", {}):
        made = partial(wipe_frame, scene)
    if scene in DAYS[DAY].get("casts", {}):
        made = partial(cast_frame, scene)
    slow = SLOW.get(scene, 1)
    assert made or scene in PAGES or len(frames) >= first + math.ceil(n / slow), f"{scene}: {len(frames)}장뿐입니다. {first + math.ceil(n / slow)}장이 필요합니다"
    part = f"{OUT}.{index}.mp4"
    video = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-threads", "2",
                              "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-c:v", "libx264", "-crf", "16", "-preset", "fast", "-pix_fmt", "yuv420p",
                              "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709", part], stdin=subprocess.PIPE)
    for i in range(n):
        image = made(i, n) if made else (frames[i].copy() if scene in PAGES else cover(Image.open(frames[first + i // slow]).convert("RGB")))
        if scene in DROP:
            lowered = Image.new("RGB", (W, H))
            lowered.paste(image, (0, DROP[scene]))
            image = lowered
        assert scene in DAYS[DAY].get("dark", ()) or max(image.resize((9, 16)).convert("L").getdata()) > 12, f"{scene}: {first + i}번째 장이 검습니다. 다시 찍어야 합니다"
        if scene in TAGS:
            tag(image, TAGS[scene], TAG_Y)
        t = min(1.0, (i + 1) / 7) if index else 1.0     # 글이 살짝 커졌다 제자리로 옵니다. 첫 장은 그대로 표지가 됩니다
        layer = text
        if t < 1.0:
            s = 1.0 + 0.16 * (1 - t) ** 2
            y = (TEXT_Y + 60 if scene != "title" else 1380) * (1 - 1 / s)
            layer = text.transform((W, H), Image.AFFINE, (1 / s, 0, (W - W / s) / 2, 0, 1 / s, y), Image.BILINEAR)
            layer.putalpha(layer.getchannel("A").point(lambda v: int(v * t)))
        if small or big:
            image.paste(layer, (0, 0), layer)
        if CARDS:
            lay_card(image, edges[index] + i)
        video.stdin.write(image.tobytes())
    video.stdin.close()
    assert video.wait() == 0
    return part


def mix():
    """배경음악 위에 장면마다 녹음된 게임 소리를 얹습니다."""
    sound = np.zeros((round(total / FPS * RATE), 2), np.float32)
    parts = DAYS[DAY].get("parts", [(SONG, 0.0, 0, GAIN)])
    for k, (path, ahead, first, gain, *change) in enumerate(parts):
        if not gain:
            continue
        a = first * MUSIC[1] / beats
        b = parts[k + 1][2] * MUSIC[1] / beats if k + 1 < len(parts) else MUSIC[1]
        ring = 0.5 if k + 1 < len(parts) else 0.0      # 다음 곡이 들어와도 앞 곡의 울림은 잠깐 남습니다
        song = audio(path, MUSIC[0] + a - ahead, b - a + ring, *change) * gain
        if k:
            song[:RATE // 100] *= np.linspace(0, 1, RATE // 100)[:, None]
        if ring:
            tail = len(song) - round((b - a) * RATE)
            song[-tail:] *= (np.linspace(1, 0, tail) ** 2)[:, None]
        at = round(a * RATE)
        song = song[:len(sound) - at]
        sound[at:at + len(song)] += song
    for (scene, _, first, *_), a, b in zip(CUTS, edges, edges[1:]):
        if not list((SHOTS / scene).glob("*.wav")):
            continue
        slow = SLOW.get(scene, 1)
        cut = audio(next((SHOTS / scene).glob("*.wav")), start_of(scene, first) / FPS, (b - a) / FPS / slow)
        if slow > 1:
            cut = np.stack([np.interp(np.arange(len(cut) * slow) / slow, np.arange(len(cut)), cut[:, k]) for k in (0, 1)], 1).astype(np.float32)
        ease = min(len(cut), RATE // 25)
        cut[:ease // 8] *= np.linspace(0, 1, ease // 8)[:, None]
        cut[-ease:] *= np.linspace(1, 0, ease)[:, None]
        at = round(a / FPS * RATE)
        cut = cut[:len(sound) - at]
        sound[at:at + len(cut)] += cut * 0.85
    return sound


if __name__ == "__main__":
    order = sorted(range(len(CUTS)), key=lambda k: edges[k] - edges[k + 1])      # 긴 컷부터 나눠 맡아야 넷이 비슷하게 끝납니다
    with ProcessPoolExecutor(4) as pool:
        made = dict(zip(order, pool.map(draw, order)))
    parts = [made[k] for k in range(len(CUTS))]
    listing = Path(OUT + ".txt")
    listing.write_text("".join(f"file '{Path(p).resolve()}'\n" for p in parts))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(listing), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-i", "-", "-map", "0:v", "-map", "1:a",
                    "-c:v", "copy", "-af", "alimiter=limit=0.89:level=false", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", OUT], input=mix().tobytes(), check=True)
    for p in [*parts, listing]:
        Path(p).unlink()
    print(f"{OUT}  {total / FPS:.2f}초")
