#!/bin/bash
# 올릴 zip 을 진짜 Windows 에서 열어 봅니다. GitHub 이 빌려주는 Windows 컴퓨터(Actions)를 씁니다. 저장소가 공개라 돈은 들지 않습니다. 약 6분.
#   ./tools/release/windows.sh <폴더> && ./tools/release/try.sh <폴더> --journey      zip 과, 시험까지 담은 묶음(test.pck)을 만듭니다
#   ./tools/release/on_windows.sh <폴더>
# 하는 일: 아직 공개하지 않은(draft) release 에 둘을 올리고 → 시험의 설정(on_windows.yml)만 담은 임시 가지 try-windows 를 올려 돌리고 → 그 화면을 <폴더>/windows/ 에 내려받고
# → 임시 가지와 test.pck, 통과한 시험의 기록을 지웁니다. release 는 초안으로 남으므로, 화면을 보고 괜찮으면 마지막에 나오는 명령으로 공개합니다. 소리와 진짜 그림 카드에서의 빠르기는 보지 못합니다.
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT=$(cd "${1:?"windows.sh 로 만든 폴더를 적으세요"}" && pwd)
TAG=v$(sed -nE 's/^application\/file_version="([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' game/export_presets.cfg | head -1)
[[ -s $OUT/BlacksmithReturn-windows.zip && -s $OUT/test.pck ]] || { echo "먼저 windows.sh 와 try.sh --journey 를 돌리세요"; exit 1; }
if draft=$(gh release view "$TAG" --json isDraft --jq .isDraft 2>/dev/null); then
  [[ $draft == true ]] || { echo "$TAG 는 이미 공개한 판입니다. game/export_presets.cfg 의 번호를 올리세요"; exit 1; }
else
  gh release create "$TAG" --draft --title "미리 해 보기 ${TAG#v}" --notes-file tools/release/notes.md
fi
echo "올리는 중 ($TAG 의 초안)"
gh release upload "$TAG" --clobber "$OUT/BlacksmithReturn-windows.zip" "$OUT/test.pck"

# 저장소의 다른 파일 없이 설정 하나만 담은 커밋을 만들어 올립니다
blob=$(sed "s/^  TAG: .*/  TAG: $TAG/" tools/release/on_windows.yml | git hash-object -w --stdin)
tree=$(printf '100644 blob %s\ttry-windows.yml\n' "$blob" | git mktree)
tree=$(printf '040000 tree %s\tworkflows\n' "$tree" | git mktree)
tree=$(printf '040000 tree %s\t.github\n' "$tree" | git mktree)
commit=$(git commit-tree "$tree" -m "$TAG 를 Windows 에서 열어 보는 시험(보고 나면 지움)")
git push --quiet --force origin "$commit:refs/heads/try-windows"
run=""
until [[ -n $run ]]; do
  sleep 5
  run=$(gh run list --branch try-windows --commit "$commit" --limit 1 --json databaseId --jq '.[0].databaseId // ""')
done
echo "돌리는 중: $(gh run view "$run" --json url --jq .url)"
gh run watch "$run" --interval 20 > /dev/null || true
gh run view "$run" --json jobs --jq '.jobs[] | "\(.conclusion)  \(.name)"'
gh run view "$run" --log 2>/dev/null | grep -aoE "JOURNEY (OK|FAIL) .*[0-9]+초.*" || true
rm -rf "$OUT/windows"
gh run download "$run" --name look --dir "$OUT/windows"
git push --quiet origin --delete try-windows
gh release delete-asset "$TAG" test.pck --yes
echo "화면: $OUT/windows (desk_title.png 와 desk_game.png 는 받는 사람이 보는 전체 화면, *.avi 는 맵마다 6초)"
if [[ $(gh run view "$run" --json conclusion --jq .conclusion) == success ]]; then
  gh run delete "$run" > /dev/null
  echo "모두 통과했습니다. 공개하기: gh release edit $TAG --draft=false"
else
  echo "실패한 것이 있습니다: gh run view $run --log-failed"
  exit 1
fi
