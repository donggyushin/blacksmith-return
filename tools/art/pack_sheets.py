"""인물 시트를 빈 자리를 뺀 채로 들여오게 합니다(game/addons/sheets). 새 시트를 넣고 --import 로 한 번 들여온 뒤에 돌립니다. 돌리지 않아도 게임은 그대로이고, 그 시트만 그림 메모리를 예전만큼 씁니다.

    python3 tools/art/pack_sheets.py          아직 담지 않은 시트의 .import 를 고칩니다. 그다음 godot --headless --path game --import 를 돌립니다
    python3 tools/art/pack_sheets.py --check  고치지 않고, 담지 않은 시트가 있는지만 봅니다
"""
import re
import sys
from pathlib import Path

SHEETS = Path(__file__).resolve().parents[2] / "game/assets/characters"
# 시트가 아니라 한 장짜리 그림이거나, 스크립트가 Figure 를 거치지 않고 직접 읽어 그리는 것. 담으면 엉뚱하게 그려집니다.
# 토비의 셋은 안개에 비친 그림자(shade_play.gd)로도 비칩니다. 그때는 엔진이 부드럽게 늘여 그려서, 담은 시트로는 그림자의 가장자리가 조금 달라집니다.
PLAIN = {"priest/spring", "priest/loud", "priest/cart", "bow/arrow", "bow/loose", "sword/loose", "brute/boulder", "chief/stand", "chief_flail/ball", "chief_flail/ball_sunk", "chief_flail/links",
         "hero/still", "hero_bare/still", "pot/pot", "spider/web_ball", "spider/web_floor"}
IMPORT = """[remap]

importer="blacksmith.sheet"
importer_version=1
type="PortableCompressedTexture2D"
uid="{uid}"
path="res://.godot/imported/{name}.res"

[deps]

source_file="res://assets/characters/{sheet}.png"
dest_files=["res://.godot/imported/{name}.res"]

[params]

"""


def main() -> None:
    left, fresh = [], []
    for path in sorted(SHEETS.glob("*/*.png")):
        sheet = f"{path.parent.name}/{path.stem}"
        note = path.with_name(path.name + ".import")
        if sheet in PLAIN:
            continue
        if not note.exists():
            fresh.append(sheet)
            continue
        text = note.read_text()
        if 'importer="blacksmith.sheet"' in text:
            continue
        left.append(sheet)
        if "--check" not in sys.argv:
            note.write_text(IMPORT.format(uid=re.search(r'^uid="(.+)"$', text, re.M).group(1), name=path.name, sheet=sheet))
    print(f"담지 않은 시트 {len(left)}장" + (": " + ", ".join(left) if left else ""))
    if fresh:
        print(f"아직 들여온 적이 없는 시트 {len(fresh)}장: {', '.join(fresh)}. 먼저 --import 를 한 번 돌리고 다시 부르세요")


main()
