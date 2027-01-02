#!/bin/bash
# 자동 시험을 모두 돌립니다(창 없음, 소리 없음).  ./game/tests/run.sh
# 한꺼번에 여섯 개까지만 돕니다. 일흔 개를 함께 띄우면 컴퓨터의 부하가 190 까지 올라, 옆에서 도는 다른 세션의 시험이 멈추다시피 합니다(2026-12-29). 바꾸려면 AT_ONCE=4 ./game/tests/run.sh
# 적은 차례대로 자리를 받습니다. 오래 걸리는 것을 앞에 적습니다.
# 시험마다 프레임 상한(--quit-after)을 걸어, 오류로 멈춰도 끝나게 합니다.
# 이야기를 지나가는 시험에 얹은 --covers 는 초상화가 말하는 사람을 가리는 자리를 찾습니다(tests/covers.gd). 하나라도 있으면 그 시험은 실패입니다.
cd "$(dirname "$0")/../.." || exit 2
out="$(mktemp -d)"
mkfifo "$out/turn"; exec 3<>"$out/turn"      # 자리표. 시험마다 한 장을 받아야 시작하고, 끝나면 돌려줍니다
for ((i = 0; i < ${AT_ONCE:-6}; i++)); do echo >&3; done
one() {
  local name="$1" want="$2" frames="$3"; shift 3
  read -r -u 3
  ./game/tests/godot.sh --headless --path game --fixed-fps 60 --quit-after "$frames" "$@" >"$out/$name" 2>&1 3>&-
  echo >&3
  if grep -q "$want" "$out/$name" && ! grep -qE "SCRIPT ERROR|^COVER!" "$out/$name"; then
    echo "통과 $name: $(grep "$want" "$out/$name")"
  else
    echo "실패 $name"; grep "^COVER!" "$out/$name"; tail -25 "$out/$name"; return 1
  fi
}
# 갈 수 있는 데와 막힌 데가 똑같아 보이는 자리가 새로 생겼는지 봅니다(게임을 켜지 않음. 4초쯤). 땅, 물건, 장면의 자리를 고치면 여기서 걸립니다. 고치는 법은 tools/art/hems.py 의 첫머리에 있습니다.
hems() {
  local name="갈 수 있는 데와 막힌 데가 눈으로 나뉜다"
  if uv run -q --no-project --with pillow --with numpy --with opencv-python-headless python tools/art/hems.py check "$@" >"$out/$name" 2>&1; then
    echo "통과 $name: $(tail -1 "$out/$name")"
  else
    echo "실패 $name"; cat "$out/$name"; return 1
  fi
}
godot --headless --path game --import >/dev/null 2>&1
pids=()
hems & pids+=($!)      # 땅을 새로 만들면 저절로 함께 봅니다
one "첫 마을의 첫날부터 북쪽 길에 들어서기까지 한 판으로" "JOURNEY OK" 200000 -- --journey --part=village --to=flower_pass --covers & pids+=($!)
one "북쪽 길의 첫날을 한 판으로" "JOURNEY OK" 120000 -- --journey --part=flower_pass --to=red_forest --covers & pids+=($!)
one "북쪽 길의 둘째 날을 한 판으로" "JOURNEY OK" 150000 -- --journey --part=red_forest --to=frost_field --covers & pids+=($!)
one "북쪽 길의 셋째 날을 한 판으로" "JOURNEY OK" 150000 -- --journey --part=frost_field --to=first_snow --covers & pids+=($!)
one "굴 어귀부터 첫 마을에 닿기까지 한 판으로" "JOURNEY OK" 60000 -- --journey --to=village --covers & pids+=($!)
one "키와 마우스 입력" "INPUT OK" 2400 -- --map=hideout --keys & pids+=($!)
one "능숙한 봇" "BOT OK" 9600 -- --map=hideout --bot & pids+=($!)
one "서툰 봇" "BOT OK" 9600 -- --map=hideout --bot --lazy & pids+=($!)
one "대검을 든 봇" "BOT OK" 9600 -- --map=hideout --bot --great & pids+=($!)
one "대검의 네 단" "COMBO OK" 1200 -- --map=den --great --combo & pids+=($!)
one "산속 걷기" "STROLL OK" 3600 -- --stroll & pids+=($!)
one "지름길과 회복약" "STROLL OK" 5400 -- --stroll --side & pids+=($!)
one "동굴 첫 방의 잠입" "SNEAK OK" 6000 -- --sneak & pids+=($!)
one "큰 공터" "DEN OK" 10800 -- --map=cave --den --covers & pids+=($!)
one "큰 공터(서툰 봇)" "DEN OK" 10800 -- --map=cave --den --lazy & pids+=($!)
one "우두머리와의 싸움" "CHIEF OK" 12000 -- --map=den --fight=1 --chief & pids+=($!)
one "감옥에서 눈뜨기" "JAIL OK" 4800 -- --map=jail --jail --covers & pids+=($!)
one "새 굴의 잠입" "BURROW OK" 9600 -- --map=jail --burrow & pids+=($!)
one "T자 굴의 갈림길" "FORK OK" 12000 -- --map=burrow --fork --covers & pids+=($!)
one "돌아온 공터" "BACK OK" 7200 -- --map=fork --back & pids+=($!)
one "보초부터 우두머리까지" "BACK OK" 12000 -- --map=den_back --fight=1 --back & pids+=($!)
one "우두머리가 돌아오는 장면" "COMEBACK OK" 14000 -- --map=den_back --fight=2 --comeback --covers & pids+=($!)
one "우두머리를 가두는 장면" "LOCKUP OK" 12000 -- --map=den_back --fight=2 --lockup --covers & pids+=($!)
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
one "들꽃 고개의 귀띔이 맞는 쪽을 가리키고, 온 길로 되돌아가려 하면 까닭을 말하며 막고, 문 옆으로 지나치지 않고, 갇히는 구석이 없고, 동행이 걸리지 않는다" "KILN OK" 60000 -- --map=flower_pass --kiln --part=hints,gates,ends,edge,nook,follow --tries=100 & pids+=($!)
one "붉은 안개 숲을 지나는 길" "ROAD OK" 16000 -- --map=red_forest --road --peace & pids+=($!)
one "붉은 안개 숲에 걸어 들어가 감자를 빼앗기고, 미끼에 걸리고, 거미와 싸우고, 자루를 돌려받으며 끝까지 걷는다" "ROAD OK .* 싸움 3번" 60000 -- --map=red_forest --road --both --arm=great --sturdy --seed=5 & pids+=($!)
one "감자 자루를 빼앗기고, 감자를 주우며 골짜기로 가서 미끼에 걸리고, 거울 못을 지나, 거미의 숲에서 고치를 베고, 자루를 돌려받기까지" "SACK OK" 60000 -- --map=red_forest --sack --part=whole --both --covers & pids+=($!)
one "그 일곱 장면에서 쓰러지기와 도중에 처음부터 하기" "SACK OK" 60000 -- --map=red_forest --sack --part=again --both --arm=great & pids+=($!)
one "그 일곱 장면을 넘기기, 가장자리로 걷기, 돌멩이를 쳐 내라는 귀띔, 싸우며 고치를 베기, 멀리서 이기기" "SACK OK" 60000 -- --map=red_forest --sack --part=skip,edge,stones,pods,stray --both --arm=great & pids+=($!)
one "붉은 안개 숲의 곁길 셋" "ROAD OK" 20000 -- --map=red_forest --road --side --peace & pids+=($!)
one "붉은 안개 숲의 귀띔이 맞는 쪽을 가리키고, 온 길로 되돌아가려 하면 까닭을 말하며 막고, 문 옆으로 지나치지 않고, 갇히는 구석이 없고, 동행이 걸리지 않는다" "KILN OK" 60000 -- --map=red_forest --kiln --part=hints,gates,ends,edge,nook,follow --tries=100 & pids+=($!)
one "서리 싸움터를 끝까지: 걸으며 나누는 말, 다리의 얼음, 활, 밤의 장면" "FROST OK" 120000 -- --map=frost_field --both --frost --covers & pids+=($!)
one "서리 싸움터의 밤: 싸움마다의 불과 문과 장작" "FROST OK" 120000 -- --map=frost_field --both --frost --part=night & pids+=($!)
one "이야기와 싸움이 번갈아 나오는 규칙" "FROST OK" 30000 -- --map=frost_field --both --frost --part=turns & pids+=($!)
one "줄지어 선 갑옷" "FROST OK" 30000 -- --map=frost_field --both --frost --part=host & pids+=($!)
one "서리 싸움터에 장면을 지나쳐 갈 길과 갇히는 구석이 없고, 귀띔이 맞는 쪽을 가리키고, 문 옆으로 지나치지 않고, 온 길과 들판의 끝에서는 까닭을 말하며 막고, 동행이 걸리지 않는다" "KILN OK" 60000 -- --map=frost_field --both --kiln --part=skip,hints,gates,ends,edge,nook,follow --tries=100 & pids+=($!)
one "첫눈 언덕을 끝까지 걷기" "ROAD OK" 9000 -- --map=first_snow --both --road & pids+=($!)
one "첫눈 언덕의 이야기를 처음부터 떠나는 아침까지, 살펴볼 것 모두" "FIRST_SNOW OK" 60000 -- --map=first_snow --both --first_snow --covers & pids+=($!)
one "첫눈 언덕: 큰 눈뭉치를 던지고, 두 판에서 모두 진 뒤" "FIRST_SNOW OK" 30000 -- --map=first_snow --both --first_snow --from=wind --until=more2 --straight --hold=0.9 --end=lost --covers & pids+=($!)
one "첫눈 언덕: 두 판 모두 비긴 뒤" "FIRST_SNOW OK" 30000 -- --map=first_snow --both --first_snow --from=wind --until=more2 --straight --end=draw --covers & pids+=($!)
one "첫눈 언덕: 마지막 판이 눈밭 어디에서 끝나든 마주 서고, 갈 곳을 몰라 서 있으면 귀띔이 나오며, 그 말만 믿고 걸어도 다음 장면에 닿는다" "FIRST_SNOW OK" 90000 -- --map=first_snow --both --first_snow --part=corners,stuck & pids+=($!)
one "첫눈 언덕: 장면과 판의 곳곳에서 이 맵 처음부터" "FIRST_SNOW OK" 60000 -- --map=first_snow --both --first_snow --part=again & pids+=($!)
one "첫눈 언덕: 토비가 적는 전적이 플레이어가 한 대로다" "FIRST_SNOW OK" 15000 -- --map=first_snow --both --first_snow --part=record & pids+=($!)
one "첫눈 언덕에 장면을 지나쳐 갈 길과 갇히는 구석이 없고, 문 옆으로 지나치지 않고, 나가지지 않는 끝에서 말하며 막고, 동행이 걸리지 않는다" "KILN OK" 60000 -- --map=first_snow --both --kiln --part=skip,gates,ends,edge,nook,follow --tries=100 & pids+=($!)
one "눈보라의 고개를 이야기까지 이어서 건너, 언덕 밑의 한 줄로 끝난다" "GALE OK" 20000 -- --map=blizzard_pass --both --gale --part=story --covers & pids+=($!)
one "눈보라의 고개: 숨을 보지 않고 달리기만 하거나 토비를 부르지 않아도 이야기가 막히지 않는다" "GALE OK" 20000 -- --map=blizzard_pass --both --gale --part=story --rush & pids+=($!)
one "눈보라의 고개에 갇히는 구석이 없고, 문 옆으로 지나치지 않고, 나가지지 않는 끝에서 말하며 막는다" "KILN OK" 60000 -- --map=blizzard_pass --both --kiln --part=gates,ends,edge,nook & pids+=($!)
one "거울 못과 떨어지는 잎" "MIRROR OK" 6000 -- --map=red_forest --mirror & pids+=($!)
one "몸에 쌓이는 눈" "COAT OK" 12000 -- --map=red_forest --coat --both & pids+=($!)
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
one "모닥불에서 말을 거는 여섯 차례" "CAMP OK" 24000 -- --map=ferry --camp --camp=fire --orders & pids+=($!)
one "꽃밭의 순한 슬라임을 베어 보기" "FERRY OK" 12000 -- --map=frontier --ferry --only=swat & pids+=($!)
one "무리마다 따로 사는 길" "PACKS OK" 6000 -- --map=frontier --packs & pids+=($!)
one "길에서 만나는 몬스터" "MONSTERS OK" 24000 -- --map=mountain_back --monsters --part=slime,knife,sling & pids+=($!)
one "싸울 때의 동행" "MONSTERS OK" 24000 -- --map=frontier --monsters --part=mate --spot=2820,1780 & pids+=($!)
one "리드를 불러 함께 싸우기" "KILN OK" 12000 -- --map=frontier --spot=2416,2792 --kiln --part=call & pids+=($!)
one "넷이 함께: 걷기, 동료들의 싸움, 일으켜 세우기, 안내, 왕말벌" "ALLIES OK" 40000 -- --map=den --allies --party --spot=1300,1150 --part=walk,reed,elf,priest,help,hints,talk,hornet & pids+=($!)
one "넷이 함께: 리드와 에일라의 이어 치기와 회피" "ALLIES OK" 40000 -- --map=den --allies --party --spot=1300,1150 --part=chain,dodge & pids+=($!)
one "넷이 함께: 큰 괴물" "ALLIES OK" 40000 -- --map=den --allies --party --spot=1300,1150 --part=brute & pids+=($!)
one "넷이 함께: 늑대" "ALLIES OK" 40000 -- --map=den --allies --party --spot=1300,1150 --part=wolf & pids+=($!)
one "넷이 함께: 늑대 떼의 규칙" "ALLIES OK" 60000 -- --map=red_forest --both --mist=1 --allies --spot=3900,4540 --part=pack & pids+=($!)
one "늑대굴의 싸움에 끼어든 고블린과 몰아치는 떼의 규칙" "FOREST OK" 40000 -- --map=red_forest --both --forest --part=guests,press & pids+=($!)
one "거미의 숲에서 고치의 실로 거미를 잡는 규칙과 대검을 피하는 거미" "FOREST OK" 40000 -- --map=red_forest --both --forest --part=threads & pids+=($!)
one "붉은 안개 숲의 싸움을 모두 읽고 피하는 봇(칼)" "FOREST OK" 60000 -- --map=red_forest --both --forest --slip=0 & pids+=($!)
one "붉은 안개 숲의 싸움을 모두 읽고 피하는 봇(대검)" "FOREST OK" 60000 -- --map=red_forest --both --forest --slip=0 --arm=great & pids+=($!)
one "넷이 함께: 붉은 숲의 거미와 새끼들" "ALLIES OK" 60000 -- --map=den --allies --party --spot=1300,1150 --part=spider,litter & pids+=($!)
one "넷이 함께: 거미줄에 묶이기" "ALLIES OK" 40000 -- --map=den --allies --party --spot=1300,1150 --part=web & pids+=($!)
one "안개 속에서 거미와 싸우는 봇" "ALLIES OK" 90000 -- --map=den --allies --party --spot=1300,1150 --mist=1 --foes=spider --part=bot --tries=2 --slip=0 & pids+=($!)
one "불 지키기의 마당(다시 일어나는 갑옷, 문으로 뛰어들기)을 모두 읽고 피하는 봇" "VIGIL OK" 60000 -- --map=frost_field --both --fight=0 --vigil --arm=sword,great --tries=2 --slip=0 --seed=7 & pids+=($!)
one "불 지키기의 첫 물결을 모두 읽고 피하는 봇" "VIGIL OK" 60000 -- --map=frost_field --both --fight=1 --vigil --arm=sword,great --tries=2 --slip=0 --seed=7 & pids+=($!)
one "불 지키기의 둘째 물결(창의 활, 추위)을 모두 읽고 피하는 봇" "VIGIL OK" 60000 -- --map=frost_field --both --fight=2 --vigil --arm=sword,great --tries=2 --slip=0 --seed=7 & pids+=($!)
one "불 지키기의 셋째 물결(세 군데, 바닥나는 장작)을 모두 읽고 피하는 봇" "VIGIL OK" 60000 -- --map=frost_field --both --fight=3 --vigil --arm=sword,great --tries=2 --slip=0 --seed=7 & pids+=($!)
one "불 지키기의 대장(내려찍기, 쓸기, 깃발, 입김)을 모두 읽고 피하는 봇" "VIGIL OK" 60000 -- --map=frost_field --both --fight=4 --vigil --arm=sword,great --tries=2 --slip=0 --seed=7 & pids+=($!)
one "벽 바깥으로 밀려난 갑옷이 모서리에 걸리지 않고 돌아온다" "VIGIL OK" 60000 --fixed-fps 120 -- --map=frost_field --both --fight=1 --vigil --part=stray & pids+=($!)
one "토비의 짐을 부르기: 여덟 방향 어디로든 달려와 막아 서고, 리드도 그 뒤로 모인다" "BEAR OK" 30000 -- --map=den --party=reed,priest --spot=1300,1150 --bear & pids+=($!)
one "눈싸움의 규칙(진짜 키로)" "SNOWFIGHT OK" 9000 -- --map=first_snow --both --snow=one --snowfight --part=rules & pids+=($!)
one "눈싸움의 첫 판을 하는 봇" "SNOWFIGHT OK" 60000 -- --map=first_snow --both --snow=one --snowfight --part=measure --tries=4 --slip=0 & pids+=($!)
one "눈싸움의 둘째 판에만 있는 것(돌담, 나무, 벽, 곰, 반칙)" "SNOWFIGHT OK" 9000 -- --map=first_snow --both --snow=two --snowfight --part=woods & pids+=($!)
one "눈싸움의 둘째 판을 하는 봇" "SNOWFIGHT OK" 60000 -- --map=first_snow --both --snow=two --snowfight --part=measure --bout=two --tries=4 --slip=0.35 & pids+=($!)
one "눈싸움의 마지막 판은 어떻게 끝나든 모루와 에일라만 남는다" "SNOWFIGHT OK" 20000 -- --map=first_snow --both --snow=three --snowfight --part=last & pids+=($!)
one "눈싸움의 마지막 판을 하는 봇" "SNOWFIGHT OK" 60000 -- --map=first_snow --both --snow=three --snowfight --part=measure --bout=three --tries=4 --slip=0.35 & pids+=($!)
one "넷이 함께 싸우는 봇(칼)" "ALLIES OK" 60000 -- --map=den --allies --party --spot=1300,1150 --part=bot --tries=2 --slip=0 & pids+=($!)
one "리드와 토비, 셋이서 싸우는 봇(대검)" "ALLIES OK" 60000 -- --map=den --allies --party=reed,priest --spot=1300,1150 --part=bot --arm=great --tries=2 --slip=0 & pids+=($!)
one "숲에 흐르는 안개" "FOG OK" 9000 -- --map=den --fog --mist=1 --party --spot=1300,1150 & pids+=($!)
one "숯가마의 세 싸움과 장면" "KILN OK" 30000 -- --map=kiln --kiln --part=whole --read=0 & pids+=($!)
one "숯가마를 이기고 올라온 비탈로 되돌아 내려가기" "KILN OK" 9000 -- --map=kiln --kiln --part=whole --from=3 --slope --read=0 & pids+=($!)
one "숯가마에서 빈손으로 되돌아가려 하면 까닭을 말하며 막고, 이긴 뒤에는 어느 길로 내려가도 나가는 문을 지나고, 갇히는 구석이 없고, 동행이 걸리지 않는다" "KILN OK" 60000 -- --map=kiln --kiln --part=ends,climb,edge,nook,follow --tries=100 & pids+=($!)
one "동행이 낮은 물건에 걸리지 않고 따라온다" "KILN OK" 60000 --fixed-fps 120 -- --map=cave_back --kiln --part=follow --tries=200 & pids+=($!)
one "첫 마을에서 온 길로 되돌아가려 하면 까닭을 말하며 막고, 갇히는 구석이 없고, 동행들이 걸리지 않는다" "KILN OK" 60000 --fixed-fps 120 -- --map=village --kiln --part=ends,edge,nook,follow --tries=200 & pids+=($!)
one "첫 마을의 이튿날에도 걸리지 않는다" "KILN OK" 60000 --fixed-fps 120 -- --map=village_day --kiln --part=nook,follow --tries=200 & pids+=($!)
one "여정의 길에서 문 옆으로 지나치지 않고, 온 길로 되돌아가려 하면 까닭을 말하며 막고, 갇히는 구석이 없고, 동행이 걸리지 않는다" "KILN OK" 60000 -- --map=frontier --kiln --part=gates,ends,edge,nook,follow --tries=100 & pids+=($!)
for map in ferry fork inn jail_back; do one "맵의 끝에서 멈추고, 나가는 자리에 걸어 닿는다($map)" "KILN OK" 12000 -- --map=$map --kiln --part=edge & pids+=($!); done
for map in village_day village_morning; do one "문 옆으로 지나치지 않고, 나가지지 않는 길의 끝에서는 까닭을 말하며 막고, 맵의 끝에서 멈춘다($map)" "KILN OK" 12000 -- --map=$map --kiln --part=gates,ends,edge & pids+=($!); done
one "되돌아온 길의 서쪽 끝에서도 까닭을 말하며 막는다" "KILN OK" 6000 -- --map=frontier_back --both --kiln --part=ends & pids+=($!)
for map in cave den "den --fight=1" "den_back --fight=1" "den_back --fight=2" fork; do one "막힌 길로 계속 걸으면 까닭을 말하고, 싸우다 구르거나 떠밀려 닿은 것으로는 말하지 않는다($map)" "KILN OK" 20000 -- --map=$map --kiln --part=barred & pids+=($!); done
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
one "들꽃 고개의 첫 저녁" "TOWN OK" 30000 -- --map=flower_pass --town --from=arrive --read=0.05 --stop & pids+=($!)
one "붉은 안개 숲의 둘째 저녁" "TOWN OK" 60000 -- --map=red_forest --town --from=arrive --stop --covers & pids+=($!)
one "도중부터 열었어도 넘어간 다음 맵은 처음부터 환하게 열린다" "TOWN OK" 9000 -- --map=flower_pass --town --from=morning --cross --read=0.05 & pids+=($!)
one "셋째 날의 떠나는 아침에서 넷째 날로 넘어가, 북쪽 끝까지 한 판으로" "JOURNEY OK" 60000 -- --journey --part=frost_field/leave --covers & pids+=($!)
one "들꽃 고개를 멈추지 않고 달려도 나누는 말이 끝까지 나온다" "ROAD OK" 12000 -- --map=flower_pass --road --dash --hear=0,2,3,4 & pids+=($!)
one "초상화의 표정" "MOODS OK" 600 -- --map=den --moods & pids+=($!)
one "세계의 지도" "WORLD_MAP OK" 2000 res://tests/world_map.tscn & pids+=($!)
one "담은 시트가 본디 그림과 같음" "SHEETS OK" 2000 res://tests/sheets.tscn & pids+=($!)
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
one "저장과 이어하기(붉은 안개 숲의 감자 자루)" "SAVE OK" 24000 -- --save --part=sack & pids+=($!)
one "저장과 이어하기(붉은 안개 숲의 둘째 저녁)" "SAVE OK" 24000 -- --save --part=woods & pids+=($!)
one "저장과 이어하기(서리 싸움터의 밤)" "SAVE OK" 24000 -- --save --part=vigil & pids+=($!)
one "저장과 이어하기(첫눈 언덕의 눈싸움)" "SAVE OK" 24000 -- --save --part=snow & pids+=($!)
one "저장과 이어하기(첫눈 언덕에서 셋이 맞는 저녁과 아침)" "SAVE OK" 24000 -- --save --part=three & pids+=($!)
one "저장과 이어하기(눈보라의 고개를 건너는 동안)" "SAVE OK" 24000 -- --save --part=gale & pids+=($!)
one "조각만 연 판은 저장하지 않음" "SAVE OK" 3000 -- --map=mountain --save & pids+=($!)
one "여관의 저녁과 잠자리" "INN OK" 9000 -- --map=inn --inn --early --stop & pids+=($!)
one "새벽의 꿈과 여관의 아침" "INN OK" 6000 -- --map=inn_morning --inn --stop & pids+=($!)
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
exit $failed
