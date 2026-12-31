"""내보낸 Windows 판에 읽을 글과 크레딧을 더해 zip 하나로 묶습니다. windows.sh 가 부릅니다.

    python3 tools/release/pack.py <BlacksmithReturn.exe 와 .pck 가 든 폴더> <엔진의 저작권 글> <만들 zip>

크레딧은 따로 적지 않고 assets/music/SOURCES.md, assets/sfx/SOURCES.md, assets/fonts/OFL-* 에서 뽑으므로, 곡이나 소리를 더하면 저절로 들어갑니다.
"""
import re
import struct
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "game/assets"
NAME = "BlacksmithReturn"
ISSUES = "https://github.com/donggyushin/blacksmith-return/issues"


def version() -> str:
    text = (ROOT / "game/export_presets.cfg").read_text(encoding="utf-8")
    return re.search(r'application/file_version="(\d+\.\d+\.\d+)', text)[1]


def songs() -> str:
    text = (ASSETS / "music/SOURCES.md").read_text(encoding="utf-8").split("## 크레딧 문구", 1)[1]
    return "\n\n".join(block.strip() for block in re.findall(r"```\n(.*?)```", text, re.S))


def recordings() -> str:
    """효과음의 표에 적힌 Freesound 의 녹음. 번호, 이름, 녹음한 사람."""
    text = (ASSETS / "sfx/SOURCES.md").read_text(encoding="utf-8")
    found = {int(number): (title, who) for number, title, who in re.findall(r'(\d{5,6}) "([^"]+)" \(([^)]+)\)', text)}
    return "\n".join(f'"{title}" {who} (https://freesound.org/s/{number}/)' for number, (title, who) in sorted(found.items()))


def fonts() -> str:
    return "\n\n\n".join(f"---- {at.stem.removeprefix('OFL-')} ----\n\n{at.read_text(encoding='utf-8').strip()}" for at in sorted(ASSETS.glob("fonts/OFL-*")) if at.suffix in (".txt", ".md"))


def credits() -> str:
    return f"""Blacksmith Return (가제) {version()} 의 크레딧

[음악]

{songs()}

[효과음]

아래의 녹음은 모두 CC0 1.0 이고, 자르고 겹쳐 썼습니다. 여기 없는 소리는 직접 합성했거나 PixelLab 으로 만들었습니다.

{recordings()}

[글꼴]

{fonts()}
"""


def own_icon(exe: bytes) -> bool:
    """이 게임의 아이콘이 실행 파일에 들어 있는지. ico 의 가장 큰 그림을 그대로 찾습니다."""
    ico = (ASSETS / "icon.ico").read_bytes()
    size, at = max(struct.unpack_from("<II", ico, 6 + 16 * i + 8) for i in range(struct.unpack_from("<H", ico, 4)[0]))
    return ico[at:at + size] in exe


def main() -> None:
    folder, engine, out = (Path(arg) for arg in sys.argv[1:4])
    exe, pck = folder / f"{NAME}.exe", folder / f"{NAME}.pck"
    if not own_icon(exe.read_bytes()):
        sys.exit("실행 파일에 이 게임의 아이콘이 없습니다")
    texts = {
        "읽어 주세요.txt": (ROOT / "tools/release/readme.txt").read_text(encoding="utf-8").format(version=version(), issues=ISSUES),
        "크레딧.txt": credits(),
        "엔진의 저작권.txt": engine.read_text(encoding="utf-8"),
    }
    out.unlink(missing_ok=True)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as bundle:
        for name, text in texts.items():      # 옛 메모장에서도 글자가 깨지거나 한 줄로 붙지 않게 BOM 과 CRLF 로 적습니다
            bundle.writestr(f"{NAME}/{name}", text.replace("\r\n", "\n").replace("\n", "\r\n").encode("utf-8-sig"))
        for file in (exe, pck):
            bundle.write(file, f"{NAME}/{file.name}")
    with zipfile.ZipFile(out) as bundle:
        if bundle.testzip():
            sys.exit("zip 이 깨졌습니다")
        for one in bundle.infolist():
            print(f"{one.file_size / 1048576:7.1f} MB  {one.filename}")
    print(f"{out.stat().st_size / 1048576:7.1f} MB  {out}  (v{version()})")


main()
