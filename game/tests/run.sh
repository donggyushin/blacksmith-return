#!/bin/bash
# 자동 시험을 모두 돌립니다(창 없음, 소리 없음).  ./game/tests/run.sh
# 한꺼번에 여섯 개까지만 돕니다. 일흔 개를 함께 띄우면 컴퓨터의 부하가 190 까지 올라, 옆에서 도는 다른 세션의 시험이 멈추다시피 합니다(2026-12-29). 바꾸려면 AT_ONCE=4 ./game/tests/run.sh
# 적은 차례대로 자리를 받습니다. 오래 걸리는 것을 앞에 적습니다.
# 시험마다 프레임 상한(--quit-after)을 걸어, 오류로 멈춰도 끝나게 합니다.
cd "$(dirname "$0")/../.." || exit 2
out="$(mktemp -d)"
mkfifo "$out/turn"; exec 3<>"$out/turn"      # 자리표. 시험마다 한 장을 받아야 시작하고, 끝나면 돌려줍니다
for ((i = 0; i < ${AT_ONCE:-6}; i++)); do echo >&3; done
one() {
  local name="$1" want="$2" frames="$3"; shift 3
  read -r -u 3
  ./game/tests/godot.sh --headless --path game --fixed-fps 60 --quit-after "$frames" "$@" >"$out/$name" 2>&1 3>&-
  echo >&3
  if grep -q "$want" "$out/$name" && ! grep -q "SCRIPT ERROR" "$out/$name"; then
    echo "통과 $name: $(grep "$want" "$out/$name")"
  else
    echo "실패 $name"; tail -25 "$out/$name"; return 1
  fi
}
godot --headless --path game --import >/dev/null 2>&1
pids=()
one "첫 마을의 첫날부터 북쪽 길에 들어서기까지 한 판으로" "JOURNEY OK" 200000 -- --journey --part=village --to=flower_pass & pids+=($!)
one "북쪽 길의 첫날을 한 판으로" "JOURNEY OK" 120000 -- --journey --part=flower_pass & pids+=($!)
one "굴 어귀부터 첫 마을에 닿기까지 한 판으로" "JOURNEY OK" 60000 -- --journey --to=village & pids+=($!)
one "키와 마우스 입력" "INPUT OK" 2400 -- --map=hideout --keys & pids+=($!)
one "능숙한 봇" "BOT OK" 9600 -- --map=hideout --bot & pids+=($!)
one "서툰 봇" "BOT OK" 9600 -- --map=hideout --bot --lazy & pids+=($!)
one "대검을 든 봇" "BOT OK" 9600 -- --map=hideout --bot --great & pids+=($!)
one "대검의 네 단" "COMBO OK" 1200 -- --map=den --great --combo & pids+=($!)
one "산속 걷기" "STROLL OK" 3600 -- --stroll & pids+=($!)
one "지름길과 회복약" "STROLL OK" 5400 -- --stroll --side & pids+=($!)
one "동굴 첫 방의 잠입" "SNEAK OK" 6000 -- --sneak & pids+=($!)
one "큰 공터" "DEN OK" 10800 -- --map=cave --den & pids+=($!)
one "큰 공터(서툰 봇)" "DEN OK" 10800 -- --map=cave --den --lazy & pids+=($!)
one "우두머리와의 싸움" "CHIEF OK" 12000 -- --map=den --fight=1 --chief & pids+=($!)
one "감옥에서 눈뜨기" "JAIL OK" 4800 -- --map=jail --jail & pids+=($!)
one "새 굴의 잠입" "BURROW OK" 9600 -- --map=jail --burrow & pids+=($!)
one "T자 굴의 갈림길" "FORK OK" 12000 -- --map=burrow --fork & pids+=($!)
one "돌아온 공터" "BACK OK" 7200 -- --map=fork --back & pids+=($!)
one "보초부터 우두머리까지" "BACK OK" 12000 -- --map=den_back --fight=1 --back & pids+=($!)
one "우두머리가 돌아오는 장면" "COMEBACK OK" 14000 -- --map=den_back --fight=2 --comeback & pids+=($!)
one "우두머리를 가두는 장면" "LOCKUP OK" 12000 -- --map=den_back --fight=2 --lockup & pids+=($!)
one "철퇴를 든 우두머리" "FLAIL OK" 12000 -- --map=den_back --fight=2 --flail & pids+=($!)
one "대검의 열과 불" "FIRE OK" 4200 -- --map=den_back --fight=1 --fire & pids+=($!)
one "불을 밟은 우두머리" "FIRE OK" 1800 -- --map=den_back --fight=2 --fire & pids+=($!)
one "우두머리와 함께 쓰러짐" "CHIEF OK" 1500 -- --map=den --fight=1 --chief --together & pids+=($!)
one "부서지는 짐" "SMASH OK" 6000 -- --map=den --smash & pids+=($!)
one "나루터 가는 길" "ROAD OK" 12000 -- --map=frontier --road & pids+=($!)
one "호수로 돌아가는 길" "ROAD OK" 12000 -- --map=frontier --road --side & pids+=($!)
one "싸우지 않고 달아나는 길" "ROAD OK" 12000 -- --map=frontier --road --shun & pids+=($!)
one "들꽃 고개를 넘는 길" "ROAD OK" 12000 -- --map=flower_pass --road --peace & pids+=($!)
one "들꽃 고개의 곁길 셋" "ROAD OK" 12000 -- --map=flower_pass --road --side --peace & pids+=($!)
one "들꽃 고개에 갇히는 구석이 없고 동행이 걸리지 않는다" "KILN OK" 60000 -- --map=flower_pass --kiln --part=nook,follow --tries=100 & pids+=($!)
one "붉은 안개 숲을 지나는 길" "ROAD OK" 16000 -- --map=red_forest --road --peace & pids+=($!)
one "붉은 안개 숲에 걸어 들어가 늑대 넷과 싸운다" "ROAD OK .* 싸움 1번" 24000 -- --map=red_forest --road --both --arm=great --seed=2 & pids+=($!)
one "붉은 안개 숲의 곁길 셋" "ROAD OK" 20000 -- --map=red_forest --road --side --peace & pids+=($!)
one "붉은 안개 숲에 갇히는 구석이 없고 동행이 걸리지 않는다" "KILN OK" 60000 -- --map=red_forest --kiln --part=nook,follow --tries=100 & pids+=($!)
one "거울 못과 떨어지는 잎" "MIRROR OK" 6000 -- --map=red_forest --mirror & pids+=($!)
one "들꽃 고개의 두 싸움과 장면 넷" "UNSHEATHE OK" 40000 -- --map=flower_pass --unsheathe --part=whole & pids+=($!)
one "들꽃 고개에서 대검을 들고 칼 뽑는 장면부터" "UNSHEATHE OK" 30000 -- --map=flower_pass --unsheathe --part=whole --from=draw --arm=great & pids+=($!)
one "들꽃 고개에서 쓰러지기, 장면 넘기기, 가장자리로 걷기" "UNSHEATHE OK" 40000 -- --map=flower_pass --unsheathe --part=again,skip,edge & pids+=($!)
one "막힌 입구를 태우고 나가기" "WAY_OUT OK" 6000 -- --map=cave_back --way_out & pids+=($!)
one "우두머리의 방" "LAIR OK" 12000 -- --map=lair --lair & pids+=($!)
one "아침에 지도를 펴고 길 고르기" "PLAN OK" 9000 -- --map=mountain_back --plan & pids+=($!)
one "무기 바꾸기" "SWAP OK" 14000 -- --map=lair --swap & pids+=($!)
one "하늘 나룻배" "FERRY OK" 30000 -- --map=ferry --ferry & pids+=($!)
one "슬라임부터 잡아 온 나룻배" "FERRY OK" 24000 -- --map=ferry --ferry --only=early --fast & pids+=($!)
one "나루터의 하룻밤" "CAMP OK" 14000 -- --map=ferry --camp --camp=stew --order=reed,elf,priest & pids+=($!)
one "모닥불에서 말을 거는 여섯 차례" "CAMP OK" 16000 -- --map=ferry --camp --camp=fire --orders & pids+=($!)
one "꽃밭의 순한 슬라임을 베어 보기" "FERRY OK" 12000 -- --map=frontier --ferry --only=swat & pids+=($!)
one "무리마다 따로 사는 길" "PACKS OK" 6000 -- --map=frontier --packs & pids+=($!)
one "길에서 만나는 몬스터" "MONSTERS OK" 24000 -- --map=mountain_back --monsters --part=slime,knife,sling & pids+=($!)
one "싸울 때의 동행" "MONSTERS OK" 24000 -- --map=frontier --monsters --part=mate --spot=2820,1780 & pids+=($!)
one "리드를 불러 함께 싸우기" "KILN OK" 12000 -- --map=frontier --spot=2416,2792 --kiln --part=call & pids+=($!)
one "넷이 함께: 걷기, 동료들의 싸움, 일으켜 세우기, 안내, 왕말벌" "ALLIES OK" 40000 -- --map=den --allies --party --spot=1300,1150 --part=walk,reed,elf,priest,help,hints,hornet & pids+=($!)
one "넷이 함께: 리드와 에일라의 이어 치기와 회피" "ALLIES OK" 40000 -- --map=den --allies --party --spot=1300,1150 --part=chain,dodge & pids+=($!)
one "넷이 함께: 큰 괴물" "ALLIES OK" 40000 -- --map=den --allies --party --spot=1300,1150 --part=brute & pids+=($!)
one "넷이 함께: 늑대와 떼의 규칙" "ALLIES OK" 40000 -- --map=den --allies --party --spot=1300,1150 --part=wolf,pack & pids+=($!)
one "안개 속에서 늑대 떼와 싸우는 봇" "ALLIES OK" 60000 -- --map=den --allies --party --spot=1300,1150 --mist=1 --foes=wolf,wolf,wolf,wolf --part=bot --tries=3 --slip=0.2 & pids+=($!)
one "넷이 함께 싸우는 봇(칼)" "ALLIES OK" 60000 -- --map=den --allies --party --spot=1300,1150 --part=bot --tries=2 --slip=0 & pids+=($!)
one "리드와 토비, 셋이서 싸우는 봇(대검)" "ALLIES OK" 60000 -- --map=den --allies --party=reed,priest --spot=1300,1150 --part=bot --arm=great --tries=2 --slip=0 & pids+=($!)
one "숲에 흐르는 안개" "FOG OK" 9000 -- --map=den --fog --mist=1 --party --spot=1300,1150 & pids+=($!)
one "숯가마의 세 싸움과 장면" "KILN OK" 30000 -- --map=kiln --kiln --part=whole --read=0 & pids+=($!)
one "숯가마에 갇히는 구석이 없고 동행이 걸리지 않는다" "KILN OK" 60000 -- --map=kiln --kiln --part=climb,nook,follow --tries=100 & pids+=($!)
one "동행이 낮은 물건에 걸리지 않고 따라온다" "KILN OK" 60000 --fixed-fps 120 -- --map=cave_back --kiln --part=follow --tries=200 & pids+=($!)
one "첫 마을에 갇히는 구석이 없고 동행들이 걸리지 않는다" "KILN OK" 60000 --fixed-fps 120 -- --map=village --kiln --part=nook,follow --tries=200 & pids+=($!)
one "첫 마을의 이튿날에도 걸리지 않는다" "KILN OK" 60000 --fixed-fps 120 -- --map=village_day --kiln --part=nook,follow --tries=200 & pids+=($!)
one "숯가마에서 쓰러져 다시 하기" "KILN OK" 40000 -- --map=kiln --kiln --part=again & pids+=($!)
one "놓인 자리에서 싸우는 봇" "MONSTERS OK" 40000 -- --map=frontier --monsters --part=packs --tries=1 & pids+=($!)
one "몬스터와 싸우는 봇(칼)" "MONSTERS OK" 40000 -- --map=mountain_back --monsters --part=bot --arm=sword --tries=2 & pids+=($!)
one "몬스터와 싸우는 봇(대검)" "MONSTERS OK" 40000 -- --map=mountain_back --monsters --part=bot --arm=great --tries=2 & pids+=($!)
one "첫 마을의 갈 만한 데" "VILLAGE OK" 20000 -- --map=village --village --tour & pids+=($!)
one "첫 마을의 첫날" "VILLAGE OK" 20000 -- --map=village --village --stop --read=0.05 & pids+=($!)
one "첫 마을의 이튿날" "VILLAGE OK" 20000 -- --map=village_day --village --stop --read=0.05 & pids+=($!)
one "가게에서 네 가지로 사 보기" "VILLAGE OK" 20000 -- --map=village_day --village --from=bread --shops --read=0.02 & pids+=($!)
one "망치 표시를 찾는 여섯 차례" "VILLAGE OK" 20000 -- --map=village_day --village --from=villager_well --orders --read=0.02 & pids+=($!)
one "첫 마을의 밤" "FORGE OK" 20000 -- --map=village_night --forge --read=0.05 & pids+=($!)
one "밤의 박자에 일부러 어긋나기" "FORGE OK" 20000 -- --map=village_night --forge --off --from=hammer --read=0.05 & pids+=($!)
one "빈손으로 숟가락 받기" "FORGE OK" 9000 -- --map=village_night --forge --broke --from=home --read=0.05 & pids+=($!)
one "밤새 아무 키나 누르기" "FORGE OK" 40000 -- --map=village_night --forge --mash --seed=2 --read=0.05 & pids+=($!)
one "밤의 곳곳에서 처음부터 다시" "FORGE OK" 40000 -- --map=village_night --forge --again --read=0.05 & pids+=($!)
one "첫 마을의 셋째 날 아침" "VILLAGE OK" 20000 -- --map=village_morning --village --stop --read=0.05 & pids+=($!)
one "들꽃 고개의 첫 저녁" "TOWN OK" 30000 -- --map=flower_pass --town --from=arrive --read=0.05 & pids+=($!)
one "들꽃 고개를 멈추지 않고 달려도 나누는 말이 끝까지 나온다" "ROAD OK" 12000 -- --map=flower_pass --road --dash --hear=0,2,3,4 & pids+=($!)
one "세계의 지도" "WORLD_MAP OK" 2000 res://tests/world_map.tscn & pids+=($!)
one "시작 화면" "TITLE OK" 1200 -- --title & pids+=($!)
one "로딩 화면" "LOADING OK" 20000 -- --loading & pids+=($!)
one "저장과 이어하기(감옥까지)" "SAVE OK" 12000 -- --save --part=first & pids+=($!)
one "저장과 이어하기(돌아온 공터부터)" "SAVE OK" 12000 -- --save --part=back & pids+=($!)
one "저장과 이어하기(나루터의 하룻밤)" "SAVE OK" 12000 -- --save --part=night & pids+=($!)
one "저장과 이어하기(첫 마을)" "SAVE OK" 24000 -- --save --part=village & pids+=($!)
one "저장과 이어하기(숯가마)" "SAVE OK" 24000 -- --save --part=kiln & pids+=($!)
one "저장과 이어하기(밤의 대장간)" "SAVE OK" 24000 -- --save --part=forge & pids+=($!)
one "저장과 이어하기(들꽃 고개의 두 싸움)" "SAVE OK" 24000 -- --save --part=pass & pids+=($!)
one "저장과 이어하기(모든 맵)" "SAVE OK" 12000 -- --save --part=maps & pids+=($!)
one "저장과 이어하기(들꽃 고개의 첫 저녁)" "SAVE OK" 24000 -- --save --part=eve & pids+=($!)
one "조각만 연 판은 저장하지 않음" "SAVE OK" 3000 -- --map=mountain --save & pids+=($!)
one "여관의 저녁과 잠자리" "INN OK" 9000 -- --map=inn --inn --early --stop & pids+=($!)
one "새벽의 꿈과 여관의 아침" "INN OK" 6000 -- --map=inn_morning --inn --stop & pids+=($!)
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
exit $failed
