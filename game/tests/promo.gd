extends Node
## 홍보 영상에 쓸 장면을 세로 화면으로 연기합니다. 화면 틀과 안내, 배경음악은 뺍니다. 찍는 것은 --write-movie 가 합니다.
## 찍고 묶는 것은 tools/promo/make.sh 가 합니다. 장면을 더하려면 SCENES 에 한 줄을 넣습니다.

static var SCENES := {
	"slam": {"sec": 2.2, "at": Vector2(890, 1800), "foes": [Vector2(74, -46), Vector2(112, -6), Vector2(78, 40)], "way": Vector2.RIGHT},
	"combo": {"sec": 3.6, "at": Vector2(960, 700), "foes": [Vector2(-130, -40), Vector2(120, -70), Vector2(10, -170), Vector2(150, 60)]},
	"roll": {"sec": 3.0, "at": Vector2(900, 1080), "foes": [Vector2(95, -20), Vector2(170, -110)]},
	"stairs": {"sec": 2.4, "walk": [Vector2(1235, 1985), Vector2(1212, 1660), Vector2(1190, 1500)]},
	"bridge": {"sec": 2.4, "walk": [Vector2(2040, 1770), Vector2(2170, 1768), Vector2(2500, 1832), Vector2(2650, 1840)]},
	"pickup": {"sec": 2.4, "walk": [Vector2(500, 1346), Vector2(430, 1340), Vector2(352, 1336)], "hud": true},
	"bag": {"sec": 2.6, "walk": [Vector2(352, 1336), Vector2(352, 1336)], "big": true},
	"cave": {"sec": 3.4, "walk": [Vector2(1800, 960), Vector2(1705, 610), Vector2(1600, 480), Vector2(1560, 440)]},
	# 2일차. route 는 동굴에서 들키지 않는 길(ghost)이나 그냥 뛰는 길(rush)의 [이름, 몇 번째 점부터], stab 은 [보초 번호, 주인공이 다가올 쪽]
	"strike": {"sec": 2.8, "stab": [7, Vector2(-270, 0)]},
	"stab": {"sec": 2.4, "stab": [2, Vector2(220, 0)]},
	"guards": {"sec": 4.0, "stand": Vector2(1790, 920)},
	"shout": {"sec": 3.0, "stand": Vector2(1582, 660), "go": Vector2.UP},
	"first": {"sec": 4.6, "path": [Vector2(620, 1290), Vector2(620, 1010), Vector2(690, 900), Vector2(745, 800)]},
	"room": {"sec": 4.9, "route": ["ghost", 312]},
	"hide": {"sec": 3.0, "route": ["ghost", 120]},
	"caught": {"sec": 3.4, "route": ["rush", 24]},
	# 3일차. 모두 공터(den)에서 찍습니다. duel 은 우두머리와 싸우고(값은 처음 체력의 비율), finish 는 불이 붙으면 곧 이겨 그 뒤의 연출까지 갑니다.
	# unveil 은 졸개를 모두 물리친 뒤의 등장 연출입니다. 대화 창은 세로 화면보다 넓어 숨기고, 말은 봇이 넘깁니다
	"brawl": {"sec": 6.4, "at": Vector2(1010, 1010), "foes": [Vector2(-120, -50), Vector2(125, -60), Vector2(0, -160), Vector2(140, 70), Vector2(-130, 80), Vector2(20, 190), Vector2(-210, -150)]},
	"temp": {"sec": 9.0, "duel": 1.0},
	"duel": {"sec": 10.0, "duel": 1.0},
	"blaze": {"sec": 14.0, "duel": 0.515},
	"unveil": {"sec": 12.0, "unveil": Vector2(1300, 1120)},
	"over": {"sec": 46.0, "duel": 0.515, "finish": true},
	# 4일차. 감옥에서 눈을 떠 리드가 문을 열어 주고, 가방 없이 떠나려다 불려 세워져 가방을 챙겨 다시 떠납니다.
	# 대화 창은 세로 화면보다 넓어 숨기고, 말은 봇이 넘깁니다. 단계가 바뀔 때마다 몇째 장인지 적어 둡니다(PROMO ...)
	"jail": {"sec": 44.0, "jail": true},
	# 5일차. creep 은 맨손으로 새 굴을 숨어 가고, vouch 는 그냥 뛰다 들켜 리드가 둘러댑니다. great 는 대검(--great)으로 네 단을 이어 치고,
	# tumble 은 대검을 든 채 이쪽저쪽으로 구릅니다. 졸개는 쓰러지지 않고 주인공은 맞지 않습니다(tough)
	"creep": {"sec": 23.0, "route": ["ghost", 0]},
	"vouch": {"sec": 18.0, "route": ["rush", 0]},
	"great": {"sec": 14.0, "tough": true, "at": Vector2(1010, 1010), "foes": [Vector2(-130, -50), Vector2(135, -60), Vector2(0, -150), Vector2(140, 80), Vector2(-140, 80), Vector2(10, 150)]},
	"tumble": {"sec": 7.0, "tough": true, "at": Vector2(960, 1010), "foes": [Vector2(190, -80), Vector2(-190, 90)]},
	# 6일차. 모두 돌아온 공터(den_back)입니다. lure 와 grasp 는 리드가 보초의 등을 돌려 놓는 사이에 숨어들어 대검을 쥐기까지의 같은 연기이고(watch 는 숨어들기 전에 카메라가 볼 자리), guards4(--fight=1)는
	# 보초들이 깨어나지 않던 판에서 넷을 쓰러뜨리고 멍하니 서 있습니다. 나머지(--fight=2)는 철퇴를 든 우두머리와의 싸움이고, flail 에 적은 공격만 되풀이합니다(비우면 평소대로).
	# 공격이 시작될 때마다 몇째 장인지 적어 두고(PROMO ...), short.py 가 그것을 보고 자를 자리를 찾습니다. eye 는 두 사람을 놓을 화면의 세로 자리(0~1)입니다
	"lure": {"sec": 60.0, "lure": true, "watch": Vector2(1300, 780)},
	"grasp": {"sec": 60.0, "lure": true},
	"guards4": {"sec": 13.0, "wait": 1.7, "still": Vector2(1330, 1290)},
	"opening": {"sec": 16.0, "flail": "", "eye": 0.47, "boss": Vector2(1300, 1010), "from": Vector2(0, 250)},
	"flail": {"sec": 30.0, "flail": "", "eye": 0.63, "boss": Vector2(1300, 1010), "from": Vector2(0, 300)},
	"throw": {"sec": 8.0, "flail": "throw", "eye": 0.63, "boss": Vector2(1330, 1150), "from": Vector2(40, 330)},
	"whirl": {"sec": 8.0, "flail": "whirl", "eye": 0.63, "boss": Vector2(1300, 1010), "from": Vector2(-60, 200)},
	"ride": {"sec": 8.0, "flail": "ride", "eye": 0.63, "boss": Vector2(1330, 1130), "from": Vector2(-60, 380)},
	"fend": {"sec": 8.0, "flail": "fend", "eye": 0.63, "boss": Vector2(1330, 1190), "from": Vector2(0, 120)},
	# 7일차. 대검의 열과 불입니다. heat 는 시작할 때의 열, ablaze 는 내내 불타게 하는 것입니다. 불이 없던 옛 판에서도 같은 연기를 찍습니다(그때 없던 값은 이름으로 적어 건너뜁니다).
	# cold, fire, cover, bots 는 철퇴를 든 우두머리와의 싸움이고, 대검의 불을 푼 때(release1, ...)와 넷째 단(slam1, ...)의 장도 적습니다. line 은 멀리서 철퇴를 내던진 우두머리에게 넷째 단의 불길을 보냅니다.
	# paint 는 제자리에서 휘두르는 동안 몸이 어두워지며 칼의 색만 남고, 그 색이 달아오르다 불탑니다. trail 은 불타는 칼자국을 느리게(slow) 크게 봅니다(둘 다 큰 공터에서 --great)
	"cold": {"sec": 20.0, "flail": "", "eye": 0.45, "boss": Vector2(1300, 1010), "from": Vector2(40, 210)},
	"fire": {"sec": 32.0, "flail": "", "eye": 0.60, "boss": Vector2(1300, 1010), "from": Vector2(0, 230), "heat": 0.66},
	"cover": {"sec": 20.0, "flail": "", "eye": 0.60, "boss": Vector2(1300, 1010), "from": Vector2(0, 230), "ablaze": true},
	"bots": {"sec": 30.0, "flail": "", "eye": 0.60, "boss": Vector2(1300, 1010), "from": Vector2(0, 260), "slip": 0.3},
	"line": {"sec": 20.0, "flail": "throw", "eye": 0.62, "boss": Vector2(1330, 860), "from": Vector2(0, 360), "ablaze": true, "ring": 460.0},
	"paint": {"sec": 9.0, "swing": Vector2(0.75, 0.5), "paint": true, "zoom": 3.0, "tough": true, "at": Vector2(1480, 1240), "foes": [Vector2(0, -900)]},
	"trail": {"sec": 6.0, "swing": Vector2(0.75, 0.5), "ablaze": true, "slow": 0.35, "zoom": 3.0, "tough": true, "at": Vector2(1480, 1240), "foes": [Vector2(0, -900)]},
	# 8일차. 보스를 이긴 뒤입니다. won 은 넷째 단으로 쓰러뜨리고 할 일이 없어 서성이는 것(옛 판에는 만드는 중이라는 글자가 떴습니다), cell 은 감옥에 가두는 장면,
	# lair 는 보스의 방에서 칼을 찾고 금고 앞에서 머뭇거리다 베어 여는 것, pile 은 막힌 입구에서 말을 나누고 태우고 나가는 것, both 는 첫 싸움에서 보스와 한꺼번에 쓰러지는 것입니다(옛 판에서는 빈 공터에 갇힙니다)
	"won": {"sec": 15.0, "flail": "", "eye": 0.41, "boss": Vector2(1300, 1010), "from": Vector2(0, 165), "ablaze": true, "won": true, "hud": true},
	"cell": {"sec": 60.0, "act": "cell"},
	"lair": {"sec": 40.0, "act": "lair"},
	"pile": {"sec": 50.0, "act": "pile"},
	"both": {"sec": 14.0, "act": "both"},
	# 9일차. 문으로 걸어 들어가 다음 맵이 열리는 것을, 맵을 넘어가며 이어서 찍습니다. 적은 맵마다 문의 반대쪽 어디에서 걸어올지입니다. 적히지 않은 맵에 닿으면 잠깐 머물고 끝납니다.
	# 로딩 화면이 없던 옛 판에서도 같은 연기를 합니다. 화면이 어두워진 장과 회색인 장은 tools/promo/marks.py 가 그림을 보고 찾습니다
	"gate": {"sec": 30.0, "gate": {"mountain": Vector2(0, 200), "cave": Vector2(0, 220), "burrow": Vector2(230, 0), "frontier": Vector2(0, 200)}},
	# 10일차. 세계의 지도를 펼칩니다. steps 는 [몇 초에, WorldMap 의 함수, 넘길 값]이고, 그림은 --picture=<그림 파일> 로 갈아 끼웁니다(예전의 지도)
	"map_old": {"sec": 7.0, "steps": [[0.0, "unroll", [0.7]], [1.2, "focus", [Vector2(0.27, 0.6), 1.5, 3.4]], [2.9, "focus", [Vector2(0.60, 0.42), 3.8, 3.4]]]},
	"map": {"sec": 13.0, "steps": [[0.0, "mark", ["den", true]], [0.0, "unroll", [0.7]], [1.0, "focus", [Vector2(0.22, 0.66), 1.1, 3.3]], [2.0, "mark", ["village"]], [2.1, "trace", ["ferry", 3.2]],
		[2.4, "focus", [Vector2(0.38, 0.64), 1.7, 3.3]], [3.9, "ring", ["ferry"]], [4.3, "focus", [Vector2(0.52, 0.62), 1.6, 3.3]], [6.2, "focus", [Vector2(0.24, 0.70), 1.0, 3.3]],
		[7.2, "travel", ["ferry", Vector2(0.38, 0.62), 2.9]], [7.5, "focus", [Vector2(0.38, 0.64), 2.6, 3.3]]]},
	# 11일차. 나루터까지 가는 길입니다. trek 은 동행과 함께 걷는 길이고, 길의 몬스터와 길에서 나누는 말은 빼고 찍습니다
	"woods": {"sec": 9.0, "trek": [Vector2(760, 3060), Vector2(1180, 2960), Vector2(1760, 2800), Vector2(2380, 2720)]},
	"root": {"sec": 6.0, "trek": [Vector2(2385, 2560), Vector2(2390, 2330), Vector2(2170, 1940)]},
	"bones": {"sec": 9.0, "trek": [Vector2(2700, 1780), Vector2(2960, 1790), Vector2(3300, 1700), Vector2(3338, 1400), Vector2(3340, 1050)]},
	"brow": {"sec": 9.0, "trek": [Vector2(4400, 1510), Vector2(4560, 1490), Vector2(4560, 1080), Vector2(4830, 660)]},
	"arrive": {"sec": 6.0, "trek": [Vector2(5330, 1130), Vector2(5700, 1080), Vector2(5850, 860)]},
	# 12일차. 길의 몬스터입니다. 적과 자리는 --foes, --spot(tests/monsters.gd 의 muster)으로 적고, 싸우는 솜씨도 그 봇의 것을 빌립니다. pack 은 드는 무기, still 은 그만큼은 가만히 서 있는 것(고블린이 낚아채는 동안)
	"split": {"sec": 14.0, "pack": "sword"},
	"burst": {"sec": 14.0, "pack": "great"},
	"thief": {"sec": 14.0, "pack": "sword", "gold": 60, "daze": true, "hud": true},
	"pack": {"sec": 20.0, "pack": "sword", "gold": 60, "slip": 0.2},      # 봇 여럿을 나란히 보일 때. 무기는 --arm 으로 바꿉니다
	# 13일차. 하늘 나룻배입니다. crew 는 차례로 올라탈 셋, trip 은 배가 몇 번 건너간 뒤인지, at 은 주인공이 설 자리입니다. 셋을 먼저 보내면 혼자 남아 몰립니다. 만나서 나누는 말(이름표가 보임)은 건너뜁니다
	"rush": {"sec": 22.0, "crew": ["reed", "elf", "priest"], "trip": 0, "at": Vector2(1700, 1420), "gaze": Vector2(1570, 1370)},      # gaze 는 몰리는 동안 카메라가 볼 자리
	"aboard": {"sec": 22.0, "crew": ["axe", "boss", "elf"], "trip": 0, "at": Vector2(1700, 1420), "lift": 100.0},      # 오크 둘 곁에 태연히 앉은 엘프. lift 만큼 배를 화면 위쪽에 담습니다
	"dock": {"sec": 12.0, "crew": [], "trip": 0, "at": Vector2(1290, 1400), "to": Vector2(1600, 1420), "panel": true},      # 아직 아무도 타지 않은 배 앞으로 걸어갑니다
	# 14일차부터: 저절로 흘러가는 연출을 봅니다. at 에서 시작해 to 로 걷고, 말은 read 초마다 넘깁니다. 이름표가 있는 대화 창은 보이지 않게 합니다.
	# 말이 나올 때마다 기록에 say1, say2 ... 를 적습니다(어느 말인지는 그 뒷줄에)
	# gaze 는 연출 대신 카메라가 볼 자리이고, turn 의 두 장 사이에 둘째 자리로 옮겨 갑니다. eight 는 옛 판이라, 같은 자리에서 찍어 여덟이 둘로 바뀌는 것을 보입니다
	"eight": {"sec": 30.0, "play": true, "at": Vector2(1085, 1377), "to": Vector2(1240, 1400), "read": 0.9, "gaze": [Vector2(1350, 1520)]},
	"two": {"sec": 26.0, "play": true, "at": Vector2(1085, 1377), "to": Vector2(1160, 1430), "read": 1.1, "gaze": [Vector2(1350, 1520), Vector2(1950, 1530)], "turn": [161, 221]},
	# 오크들이 오는 장면(--orcs 와 함께). slow 는 쿵쿵 소리를 북의 반 박(24장)에 맞추는 빠르기이고, lower 만큼 카메라를 내려 사람을 종이 위로 올립니다
	"clash": {"sec": 50.0, "play": true, "at": Vector2(1160, 1430), "to": Vector2(1160, 1430), "from": 0, "read": 1.4, "slow": 0.905, "lower": 110.0},
	# from 은 그 장면을 몇 번째 말부터 보는지입니다. spot(맵 json 의 clash 의 자리)에 먼저 서 있습니다. count 는 대장 오크가 세는 말을 북에 맞추고,
	# stand 는 마주 선 두 편이 함께 보이는 자리, peer 는 미끄러지는 뚜껑을, punch 는 딱 멈춘 순간의 리드를 보는 크기입니다
	"face": {"sec": 20.0, "play": true, "from": 3, "spot": ["first"], "read": 9.0, "count": [24, 48, 72, 144, 168, 192], "gaze": [Vector2(860, 1290), Vector2(1560, 1290)], "turn": [136, 182]},
	"halt": {"sec": 20.0, "play": true, "from": 4, "spot": ["line"], "read": 9.0, "stand": Vector2(1190, 1430), "peer": 3.0, "punch": 1.5},
	"pact": {"sec": 20.0, "play": true, "from": 14, "spot": ["line", "rush"], "read": 0.5, "stay": 3, "gaze": [Vector2(1430, 1442)]},      # stay 번째 말은 넘기지 않아, 퍼즐의 표가 뜨지 않습니다
	"small": {"sec": 6.0, "trek": [Vector2(420, 420), Vector2(700, 350), Vector2(1040, 480)]},      # 좁고 하늘섬 같던 첫 나루터
	# 15일차. 낮밖에 없던 나루터에 밤을 만듭니다. 카메라는 gaze 에 세워 둡니다. 퍼즐의 답이 되는 녀석은 화면에 나오지 않게 감춥니다.
	# parted 는 스튜를 먹고 바로 떠나던 옛 판입니다(옛 판에서 찍습니다). night 는 대낮에 천막을 치고 앉은 넷에게서 해가 지고, 모닥불과 골짜기의 불빛과 반딧불이가 하나씩 켜지는 것입니다.
	# acts 는 [몇 초에, 무엇]이고 곡의 울림에 맞춘 때입니다. oath 는 절벽 위에서 돌아선 오크들의 인사, ring 은 불가에 둘러앉은 넷에게서 카메라가 물러나는 것(size)입니다
	"parted": {"sec": 9.0, "camp": "parted", "gaze": Vector2(5215, 1410)},
	"night": {"sec": 16.0, "camp": "night", "gaze": Vector2(5215, 1410), "to": Vector2(5190, 1490), "size": [1.0, 1.0, 8.7, 10.9], "valley": Vector2(-400, 180),
		"acts": [[0.0, "noon"], [0.4545, "tent_c"], [0.909, "tent_a"], [1.3636, "tent_b"], [1.818, "sit"], [4.083, "dusk"], [7.1, "hearth"], [9.683, "valley"], [10.65, "glow"]]},
	"oath": {"sec": 14.0, "camp": "oath", "gaze": Vector2(5505, 890), "to": Vector2(5505, 860), "size": [1.0, 1.1, 0.0, 4.2]},
	"ring": {"sec": 9.0, "camp": "ring", "gaze": Vector2(5285, 1345), "to": Vector2(5060, 1640), "size": [1.5, 0.9, 2.75, 5.1], "valley": Vector2(-665, 130),
		"acts": [[-9.0, "dusk"], [-9.0, "hearth"], [-9.0, "valley"], [-9.0, "glow"], [0.0, "sit"], [1.4, "say"]]},
}
## paint 에서 주인공을 그리는 셰이더. 대검의 여덟 색(hot_blade.gdshader 의 part)만 남기고 몸을 어둡게(alone), 고른 점을 한 가지 색으로(pick) 칠합니다.
const PICK := "shader_type canvas_item;
uniform float alone = 0.0;
uniform float pick = 0.0;
const ivec3 SWORD[8] = { ivec3(169, 96, 66), ivec3(55, 39, 43), ivec3(78, 54, 60), ivec3(177, 140, 140), ivec3(42, 28, 32), ivec3(240, 226, 212), ivec3(205, 172, 154), ivec3(150, 108, 96) };
void fragment() {
	ivec3 v = ivec3(round(COLOR.rgb * 255.0));
	bool mine = false;
	for (int i = 0; i < 8; i++) { mine = mine || v == SWORD[i]; }
	COLOR.rgb = mine ? mix(COLOR.rgb, vec3(0.56, 1.0, 0.93), pick) : mix(COLOR.rgb, vec3(0.055, 0.045, 0.07), alone);
}"

var world: Fight
var _story: Node          # 이야기 쇼츠의 장면(--story)
var _scene := {}
var _id := ""
var _time := -0.1
var _leg := 1
var _tap := 0.0
var _pro: Node            # 우두머리와 싸우는 솜씨는 시험 봇(tests/chief.gd)의 것을 빌립니다
var _read := 0.0
var _stage := ""
var _route: Array[Vector2] = []
var _rest := 0.0
var _frame := 0
var _moves := 0
var _act := ""            # 주인공이 하고 있는 동작(_flail 이 적어 둠)
var _acts := {}
var _when := {}           # 밤을 만드는 장면에서 그 일이 일어난 때(_camp_out)
var _folder := ""         # 장을 저장할 폴더(--frames)와, 저장하지 않고 건너뛸 앞의 장 수(--skip), 지금까지의 장 수, 저장하고 있는 일들
var _skip := 0
var _shot := 0
var _saving: Array[int] = []
var _sheet: Control       # 화면 가득 펼친 세계의 지도. 지도가 없던 옛 판에서도 이 파일을 읽을 수 있게 형을 적지 않습니다


func _ready() -> void:
	seed(5)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--story="):      # 이야기 쇼츠의 장면은 story.gd 가 찍습니다
			_story = load("res://tests/story.gd").new()
			_story.set("world", world)
			add_child(_story)
			return
		if arg.begins_with("--scene="):
			_id = arg.trim_prefix("--scene=")
		elif arg.begins_with("--seed="):
			seed(int(arg.trim_prefix("--seed=")))
		elif arg.begins_with("--skip="):
			_skip = int(arg.trim_prefix("--skip="))
		elif arg.begins_with("--frames="):
			_folder = arg.trim_prefix("--frames=")
			RenderingServer.frame_post_draw.connect(_save)
			ProjectSettings.set_setting("rendering/textures/webp_compression/compression_method", 0)
			ProjectSettings.set_setting("rendering/textures/webp_compression/lossless_compression_factor", 0.0)
	_scene = SCENES[_id]
	if _scene.has("gate") and ResourceLoader.exists("res://scripts/ui/loading.gd"):
		load("res://scripts/ui/loading.gd").set("quick", false)      # 이 장면만은 시험에서도 로딩 화면을 보입니다


## --frames=<폴더> 이면 찍은 장을 여기서 저장합니다. --write-movie 의 PNG 는 한 장에 0.13초쯤 걸려 찍는 시간의 거의 모두가 저장하는 시간이었습니다.
## 가장 가볍게 누른 무손실 WebP 는 점 하나 다르지 않으면서 몇 배 빠르고, 저장은 노는 CPU 에 맡깁니다.
## 장의 번호는 --write-movie 의 것과 같습니다. 건너뛰는 앞부분은 번호만 맞게 빈 점 하나를 둡니다.
func _save() -> void:
	var shot := get_viewport().get_texture().get_image() if _shot >= _skip else Image.create(1, 1, false, Image.FORMAT_RGB8)
	var path := "%s/f%08d.webp" % [_folder, _shot]
	_saving.append(WorkerThreadPool.add_task(func() -> void: shot.save_webp(path), true))      # 이름 없는 함수가 그림을 붙잡고 있어야 저장하기 전에 지워지지 않습니다
	_shot += 1
	if _saving.size() > 24:      # 너무 많이 밀리면 메모리가 모자라므로 앞의 것을 기다립니다
		WorkerThreadPool.wait_for_task_completion(_saving.pop_front())


func _exit_tree() -> void:
	for task in _saving:
		WorkerThreadPool.wait_for_task_completion(task)


func _begin() -> void:
	Sound.music("")
	if _scene.has("jail"):      # 눈을 뜨는 연출이 화면 틀을 숨기고 끝나면 다시 보입니다
		world.coach.visible = false
		world.coach.done = {"walk": true, "roll": true, "bag": true}
		return
	world.hud.visible = _scene.has("hud")
	world.coach.visible = false
	world.coach.done = {"walk": true, "roll": true, "bag": true}
	var hero := world.hero
	hero.safe = 0.0
	if _scene.has("lure") or _scene.get("act", "") in ["cell", "lair"]:
		pass
	elif _id == "pile":
		_scene.walk = [Vector2(1100, 1625), Vector2(935, 1655), Vector2(760, 1900), Vector2(610, 1935), Vector2(480, 1965), Vector2(452, 2050)]
		hero.position = _scene.walk[0]
		hero.set("heat", 0.72)
		world.guest.position = hero.position + Vector2(70, -10)
	elif _id == "both":
		var boss = world.call("chief")
		world._seen[world.fight] = true
		world.fighting = true
		boss.awake = true
		boss.only = "sweep"
		boss.position = Vector2(1300, 1010)
		boss.set("_pause", 0.7)
		hero.position = boss.position + Vector2(0, 125)
		hero.facing = Vector2.UP
	elif _scene.has("steps"):
		var over := CanvasLayer.new()
		over.layer = 90
		add_child(over)
		_sheet = load("res://scripts/ui/world_map.gd").new()
		_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--picture="):
				_sheet.set("art", ImageTexture.create_from_image(Image.load_from_file(arg.trim_prefix("--picture="))))
		over.add_child(_sheet)
		hero.position = Vector2(-4000, -4000)
	elif _scene.has("crew"):
		var ferry = world.ferry
		world.passage.tale["ferry"] = Ferry.after(_scene.trip, world._data.ferry)
		ferry.reset()
		ferry.set("_told", {"full": true})
		hero.position = _scene.at
		hero.facing = Vector2.RIGHT
	elif _scene.has("camp"):
		if _scene.camp == "parted":      # 다 건너간 판을 이어 하는 것으로 엽니다
			var was: Dictionary = Ferry.after(2, world._data.ferry)
			was.far.append_array(["runt", "hero"])
			was.merge({"trip": 3, "done": true, "slime": "yellow"}, true)
			world.passage.tale["ferry"] = was
			world.ferry.reset()
	elif _scene.has("play"):
		if _scene.has("at"):      # 적지 않은 장면은 나루터가 자리를 잡은 뒤에 _jump_to 가 세웁니다
			hero.position = _scene.at
			hero.facing = (_scene.to - _scene.at).normalized()
			if world.guest != null:
				world.guest.position = hero.position + Vector2(-90, 20)
	elif _scene.has("pack"):
		_pro = load("res://tests/monsters.gd").new()
		_pro.set("world", world)
		_pro.set("_slip", _scene.get("slip", 0.0))
		for id: String in ["sword", "great"]:
			hero.own(id)
		hero.wield("great" if "--arm=great" in OS.get_cmdline_user_args() else _scene.pack)
		hero.bag.gold = _scene.get("gold", 0)
		world.fighting = true
		for foe: Bandit in world.foes:
			foe.awake = true
	elif _scene.has("trek"):
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)
		world.fight = world._data.fights.size()
		if world.get("remarks"):                     # 예전 판에는 없던 것들은 있는지 물어보고 씁니다
			world.remarks.setup([])
		if _id == "small":                                # 배와 사람들은 그대로 두고, 퍼즐만 멈춥니다
			var still = load("res://scripts/world/ferry.gd").new()
			still.world = world
			world.add_child(still)
			world.ferry = still
		for arg in OS.get_cmdline_user_args():          # 절벽 아래의 그림을 갈아 끼웁니다(예전의 골짜기)
			if arg.begins_with("--picture="):
				var far: Node = world.vista.get("_floor")
				far.get_child(0).texture = ImageTexture.create_from_image(Image.load_from_file(arg.trim_prefix("--picture=")))
				far.get_child(1).hide()
		_scene.walk = _scene.trek
		hero.position = _scene.trek[0]
		hero.facing = (_scene.trek[1] - _scene.trek[0]).normalized()
		world.guest.position = hero.position - hero.facing * 90.0
	elif _scene.has("still"):
		hero.position = _scene.still
	elif _scene.has("gate"):
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)
		world.fight = world._data.fights.size()      # 적을 다 이긴 것으로 쳐야 문이 열립니다
		var from = _scene.gate.get(world._data.picture.get_basename())
		if from == null:
			_scene.sec = 1.5
		else:
			hero.position = Fight._point(world._data.exits[0].at) + from
			hero.facing = -from.normalized()
	elif _scene.has("flail"):
		_pro = load("res://tests/flail.gd").new()
		_pro.set("world", world)
		var boss = world.call("chief")
		world._seen[world.fight] = true      # 우두머리를 비추는 연출 없이 곧바로 싸웁니다
		world.fighting = true
		boss.awake = true
		boss.only = _scene.flail
		boss.set("_pause", 0.5 if not _scene.has("won") else 9.0)
		boss.position = _scene.boss
		hero.position = boss.position + _scene.from
		hero.facing = Vector2.UP
		hero.set("heat", _scene.get("heat", 0.4))
		_pro.set("_slip", _scene.get("slip", 0.0))
		if _scene.has("ring"):      # 멀리서 맴돕니다
			boss.rules = boss.rules.duplicate(true)
			boss.rules.ring = _scene.ring
	elif _scene.has("route"):
		var from: int = _scene.route[1]
		hero.position = Fight._point(world._data[_scene.route[0]][from])
		for foe: Bandit in world.foes:
			foe.set("_watch_t", from * 0.1)       # 보초도 그 순간에 보던 쪽을 봅니다
	elif _scene.has("stab"):
		hero.position = Fight._point(world._data.fights[0].enemies[_scene.stab[0]].slice(1, 3)) + _scene.stab[1]
		hero.facing = -_scene.stab[1].normalized()
	elif _scene.has("path"):
		_scene.walk = _scene.path       # 보초를 남겨 둔 채 걷습니다
		hero.position = _scene.path[0]
	elif _scene.has("stand"):
		hero.position = _scene.stand
	elif _scene.has("duel"):
		_pro = load("res://tests/chief.gd").new()
		_pro.set("world", world)
		var boss = world.call("chief")
		boss.hp = Rules.CHIEF.hp * _scene.duel
		hero.position = boss.position + Vector2(0, 250)
	elif _scene.has("unveil"):
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)       # 졸개를 모두 물리친 것으로 칩니다
		world._data.fights[1].erase("talk")
		world.fighting = true
		hero.position = _scene.unveil
		hero.facing = Vector2.UP
	elif _scene.has("walk"):
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)       # 걷는 장면에는 보초와 카메라 연출이 없습니다
		hero.position = _scene.walk[0]
		hero.facing = (_scene.walk[1] - _scene.walk[0]).normalized()
	else:
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)
		hero.position = _scene.at
		world.fighting = true
		for offset: Vector2 in _scene.foes:
			var foe := Bandit.new()
			foe.position = hero.position + offset
			world._sorted.add_child(foe)
			foe.setup(world, "sword")
			foe.awake = true
			foe.facing = -offset.normalized()
			foe.enter("warn" if _id == "roll" else "idle")
			world.foes.append(foe)
	if _scene.has("big"):
		# 가방 창은 세로 화면보다 넓어, 1080x1920 으로 그리고 맵만 두 배로 키웁니다
		world._camera.zoom = Vector2(2, 2)
		world.ending.zoom = 2.0
		world.hero.hp = 40.0
		world.hero.bag.add("potion")
		world.bag_window.scale = Vector2(1.36, 1.36)
		world.bag_window._face.set_anchors_preset(Control.PRESET_TOP_LEFT)
		world.bag_window._face.size = Vector2(1080, 1920) / 1.36
		_play_bag()
	if _scene.has("zoom"):
		world.ending.zoom = _scene.zoom
	Engine.time_scale = _scene.get("slow", 1.0)
	if _id == "slam":
		hero.stage = 2
		hero._grace = 1.0
		hero.press("attack")
	world._camera.position = hero.position + Vector2(0, -50) if not _scene.has("flail") else _both()


## 가방을 열고, 한 병을 마시고, 2 칸에 넣습니다.
func _play_bag() -> void:
	await get_tree().create_timer(0.15).timeout
	world.bag_window.open()
	await get_tree().create_timer(0.55).timeout
	world.bag_window._use()
	await get_tree().create_timer(0.55).timeout
	_press(KEY_2)
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func _press(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame


func think(dt: float) -> Vector2:
	if _story:
		return _story.call("think", dt)
	if _time < 0.0:
		_time = 0.0
		_begin()
	_time += dt
	_tap -= dt
	if _time > _scene.sec:
		get_tree().quit()
	var hero := world.hero
	_frame += 1
	if _scene.has("tough"):
		hero.hp = Rules.HERO.hp
		hero.safe = 1.0
		for foe in world.foes:
			foe.hp = 9000.0
	if _scene.has("ablaze"):
		hero.set("heat", 0.0)
		hero.set("ablaze", 8.0)
	if _scene.has("swing"):
		return _swing()
	if _scene.has("jail"):
		return _jail(dt)
	if _scene.has("unveil"):
		return Vector2.ZERO
	if _scene.has("duel"):
		return _duel(dt)
	if _scene.has("flail"):
		return _flail(dt)
	if _scene.has("lure"):
		return _lure()
	match _scene.get("act", ""):
		"cell":
			return _cell(dt)
		"lair":
			return _lair(dt)
		"pile":
			return _pile(dt)
		"both":
			return _fall_together(dt)
	if _scene.has("gate"):
		return hero.facing if _scene.sec > 2.0 else Vector2.ZERO
	if _scene.has("crew"):
		_quiet()
		var ferry = world.ferry
		world.hud.visible = false
		ferry.panel.visible = _scene.has("panel")
		if _scene.has("to"):
			return (_scene.to - hero.position).normalized() if hero.position.distance_to(_scene.to) > 14.0 else Vector2.ZERO
		if _stage != "" and _scene.has("lift"):
			ferry.set("_gaze", ferry.boat.position + Vector2(0, _scene.lift - 90.0))
		if _stage == "danger" and _scene.has("gaze"):
			ferry.set("_gaze", _scene.gaze)
		if ferry.beat == "load" and _stage == "" and _time > 0.35 + 0.42 * _leg and _leg <= _scene.crew.size():
			ferry.call("_board", ferry.folk[_scene.crew[_leg - 1]])
			_leg += 1
		elif _stage == "" and ferry.crew().size() == 3 and ferry.crew().all(func(id: String) -> bool: return ferry.folk[id].aboard):
			_mark("full")
			ferry.call("_sail")
		elif _stage == "full" and ferry.beat == "danger":
			_mark("danger")
		return Vector2.ZERO
	if _scene.has("play"):
		return _watch(dt)
	if _scene.has("camp"):
		return _camp_out()
	if _scene.has("pack"):
		_quiet()
		if _stage != "won" and _time > 0.5 and not world.foes.any(func(foe: Bandit) -> bool: return foe.alive()):
			_mark("won")
		if _scene.has("daze") and _stage == "":      # 털릴 때까지는 어리둥절 서 있습니다
			if hero.bag.gold < int(_scene.gold):
				_mark("robbed")
			return Vector2.ZERO
		_pro.set("_tap", _pro.get("_tap") - dt)
		return _pro.call("_fight", dt)
	if _scene.has("trek"):
		if _leg >= _scene.walk.size():
			return Vector2.ZERO
		if hero.position.distance_to(_scene.walk[_leg]) < 14.0:
			_leg += 1
			return hero.facing
		return (_scene.walk[_leg] - hero.position).normalized()
	if _scene.has("steps"):
		while not _scene.steps.is_empty() and _scene.steps[0][0] <= _time:
			var step: Array = _scene.steps.pop_front()
			_sheet.callv(step[1], step[2])
			print("PROMO %s %d" % [step[1], _frame])
		return Vector2.ZERO
	match _id:
		"tumble":
			if hero.roll_wait() <= 0.0 and hero.state == "idle" and _time > 0.4:
				_leg += 1
				hero.press("roll")
				return Vector2.from_angle([0.0, PI, PI / 4.0, PI * 1.25, PI / 2.0, -PI / 2.0, PI * 0.75, -PI / 4.0][_leg % 8])
			return Vector2.ZERO
		"strike", "stab":
			var guard: Bandit
			for foe in world.foes:
				if foe.number == _scene.stab[0]:
					guard = foe
			if guard == null or not guard.alive() or hero.state != "idle" and hero.state != "walk":
				return Vector2.ZERO
			var way := guard.position - hero.position
			if way.length() < 74.0:
				hero.press("attack")
				return way.normalized() * 0.01
			return way.normalized()
		"room", "hide", "caught", "creep", "vouch":
			var route: Array = world._data[_scene.route[0]]
			var at: float = _scene.route[1] + _time * 10.0
			var next := Fight._point(route[mini(int(at), route.size() - 1)]).lerp(Fight._point(route[mini(int(at) + 1, route.size() - 1)]), at - int(at))
			if not world.fighting:
				return ((next - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)
		"guards":
			return Vector2.ZERO
		"shout":
			if not world.fighting:
				return _scene.go
		"guards4":
			world.ending.look = hero.position + Vector2(0, -150)      # 아래쪽의 벽 대신 보초들이 보이게 합니다
		"stairs", "bridge", "pickup", "cave", "first":
			var goal: Vector2 = _scene.walk[_leg]
			if hero.position.distance_to(goal) < 14.0:
				_leg += 1
				if _leg >= _scene.walk.size():
					_leg -= 1
					return Vector2.ZERO
			return (goal - hero.position).normalized()
		"slam":
			return _scene.way * 0.01
		"roll":
			if _time > 0.34 and _time < 0.40:
				hero.press("roll")
				return Vector2(0.9, 0.45).normalized()
	var target: Bandit
	for foe in world.foes:
		if foe.can_be_hit() and (target == null or Rules.span(foe.position - hero.position) < Rules.span(target.position - hero.position)):
			target = foe
	if _scene.has("still") and world.foes.all(func(f: Bandit) -> bool: return not f.alive()):
		_mark("alone")
	if target == null or _time < _scene.get("wait", 0.4):
		return Vector2.ZERO
	var to := target.position - hero.position
	if Rules.span(to) < 112.0:
		if _tap <= 0.0:
			_tap = 0.08
			hero.press("attack")
		return to.normalized() * 0.01
	return to.normalized()


## 우두머리와 싸웁니다. 예전 판에서도 찍으므로, 그때 없던 것(대화 창, 불)은 있는지 물어보고 씁니다.
func _duel(dt: float) -> Vector2:
	var hero := world.hero
	var boss = world.call("chief")
	var talk = world.get("dialog")
	_quiet()
	if talk != null:
		talk.visible = false
		_read = _read + dt if talk.showing() != "" and talk.full() else 0.0
		if _read > 0.7:
			_read = 0.0
			talk.press()
	if world.over or boss == null:
		return Vector2.ZERO
	if _scene.has("finish") and boss.burning and boss.state != "ignite" and boss.hp > 30.0:
		boss.hp = 30.0
	if not world.fighting:
		return (boss.position - hero.position).normalized()
	_pro.set("_tap", _pro.get("_tap") - dt)
	return _pro.call("_play", boss)


## 철퇴를 든 우두머리와 싸웁니다. 읽고 피하는 솜씨는 tests/flail.gd 의 것이고, 주인공은 쓰러지지 않습니다.
func _flail(dt: float) -> Vector2:
	var hero := world.hero
	var boss = world.call("chief")
	_quiet()
	hero.hp = Rules.HERO.hp
	if _scene.has("won"):
		return _won(boss, dt)
	if boss == null or not boss.alive():
		return Vector2.ZERO
	if boss.moves_done != _moves:
		_moves = boss.moves_done
		print("PROMO %s %d" % [boss.move, _frame])
	var act: String = {"release": "release", "attack3": "slam"}.get(hero.state + (str(hero.stage) if hero.state == "attack" else ""), "")
	if act != _act and act != "":
		_acts[act] = _acts.get(act, 0) + 1
		print("PROMO %s%d %d" % [act, _acts[act], _frame])
	_act = act
	world.ending.look = world._camera.position.lerp(_both(), 1.0 - exp(-6.0 * dt))
	world._camera.position = world.ending.look
	if _scene.has("ring"):      # 다가가지 않습니다. 날아오는 쇠공을 옆으로 굴러 피하고, 쇠공이 박히면 그 자리에서 불길을 보냅니다
		if boss.state == "warn" and boss.left() < 0.2:
			hero.press("roll")
			return Vector2.LEFT if _moves % 2 == 1 else Vector2.RIGHT
		if boss.state == "hold" and hero.state != "attack":
			hero.stage = 2
			hero._grace = 1.0
			hero.press("attack")
		return (boss.position - hero.position).normalized() * 0.01
	_pro.set("_tap", _pro.get("_tap") - dt)
	return _pro.call("_play", boss)


## 제자리에서 이어 휘두릅니다. paint 면 그동안 몸이 어두워지며 칼의 색만 남고, 고른 점이 드러났다가, 칼끝부터 달아올라 불탑니다.
func _swing() -> Vector2:
	var hero := world.hero
	hero.position = _scene.at
	hero.slide = Vector2.ZERO
	world._camera.position = hero.position + Vector2(0, -90)      # 위쪽은 일기 종이의 자리입니다
	world.ending.look = world._camera.position
	for foe in world.foes:      # 싸움이 끝나지 않게 한 명만 화면 밖에 둡니다
		foe.position = hero.position + _scene.foes[0]
		foe.visible = false
		foe.awake = false
		foe.enter("idle")
	if _scene.has("paint"):
		var mat: ShaderMaterial = hero.figure._sprite.material
		if _stage == "":
			_mark("bare")
			var only_sword := Shader.new()      # 글을 다 넣은 뒤에 끼워야 바뀐 것이 그려집니다
			only_sword.code = PICK
			mat.shader = only_sword
		mat.set_shader_parameter("alone", smoothstep(0.9, 1.2, _time) * (1.0 - smoothstep(4.9, 5.3, _time)))
		mat.set_shader_parameter("pick", smoothstep(1.1, 1.4, _time) * (1.0 - smoothstep(2.3, 2.6, _time)))
		hero.set("heat", clampf((_time - 2.5) / 2.3, 0.0, 0.99))
		if _time > 5.1:
			if _stage != "lit":
				_mark("lit")
				hero.get("_hot").call("ignite")
			hero.set("ablaze", 8.0)
	hero.press("attack")
	return _scene.swing * 0.01


## 세로 화면에 우두머리와 주인공을 함께 담는 카메라의 자리. 둘 다 담지 못할 만큼 멀면 주인공이 먼저입니다.
func _both() -> Vector2:
	var hero := world.hero
	var boss: Vector2 = world.call("chief").position
	var room := get_viewport().get_visible_rect().size
	var look := Vector2((boss.x + hero.position.x) * 0.5, (boss.y - 200.0 + hero.position.y + 20.0) * 0.5 - (_scene.eye - 0.5) * room.y)
	return look.clamp(hero.position - Vector2(room.x * 0.5 - 70.0, room.y * 0.46), hero.position + Vector2(room.x * 0.5 - 70.0, room.y * 0.25))


## 돌아온 공터: 어귀에서 리드가 보초들의 등을 돌려 놓기를 기다렸다가 den.py 가 찾은 길로 숨어들고, 잠시 머뭇거리다 대검을 쥡니다.
func _lure() -> Vector2:
	var hero := world.hero
	var lure = world.get("lure")
	var grasp = world.get("grasp")
	_quiet()
	_rest -= get_process_delta_time()
	if _scene.has("watch") and grasp.beat == "":
		world._camera.position = _scene.watch if _stage == "" else world._camera.position.lerp(hero.position + Vector2(0, 60), 0.035)
		world.ending.look = world._camera.position
	if grasp.beat != "":
		if _stage != grasp.beat:
			_mark(grasp.beat)
			_rest = 1.2
		if grasp.beat == "wait" and _rest <= 0.0:
			grasp.press()
		return Vector2.ZERO
	if _stage == "rise":
		return Vector2.ZERO
	if _stage == "" and lure.on:
		_mark("sneak")
		_leg = _frame
	if _stage == "sneak":
		var route: Array = world._data.ghost
		var at := (_frame - _leg) / 6.0
		var i := mini(int(at), route.size() - 1)
		var next := Fight._point(route[i]).lerp(Fight._point(route[mini(i + 1, route.size() - 1)]), at - int(at))
		return ((next - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)
	var here := Fight._point(world._data.lead[0])
	return ((here - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0) if hero.position.y < here.y - 130.0 or world.guest._next > 0 else Vector2.ZERO


## 게임의 곡은 영상의 음악과 겹치므로 끕니다.
func _quiet() -> void:
	var tune = Sound.get("_music")
	if tune != null:
		tune.stream_paused = true


func _mark(stage: String) -> void:
	if _stage != stage:
		_to(stage, [], 0.0)


## 감옥: 말을 넘기며 눈을 뜨는 연출을 보고, 문으로 나가 서쪽으로 가다 불려 세워지고, 돌아가 가방을 챙겨 다시 떠납니다.
func _jail(dt: float) -> Vector2:
	var hero := world.hero
	var talk := world.dialog
	talk.visible = false
	if talk.open and not talk.passed:
		_read += dt
		if _read > 0.34:
			_read = 0.0
			talk.press()
	if world.over or world.ending.beat != "":
		return Vector2.ZERO
	var data: Dictionary = world._data
	var gap: Array = data.door.gap
	var door := Vector2((gap[0] + gap[2]) * 0.5, (gap[1] + gap[3]) * 0.5)
	var edge := Vector2(data.pack.edge[0], data.pack.edge[1])
	var out: Array[Vector2] = [door + Vector2(0, -34), door + Vector2(0, 66), Vector2(700, 900), Vector2(390, 920), edge + Vector2(20, 0)]
	_rest -= dt
	match _stage:
		"":
			_to("free", [], 0.7)
		"free":
			if _rest <= 0.0:
				_to("leave", out, 0.0)
		"leave":
			if world.speech.showing().has(data.pack.ask):
				_to("asked", [], 1.5)
		"asked":
			if _rest <= 0.0:
				_to("fetch", [Vector2(700, 900), door + Vector2(0, 66), door + Vector2(0, -34), Vector2(data.pack.at[0], data.pack.at[1])], 0.0)
		"fetch":
			if world.packed:
				_to("packed", [], 1.0)
		"packed":
			if _rest <= 0.0:
				_to("go", out, 0.0)
	while _route.size() > 1 and hero.position.distance_to(_route[0]) < 16.0:
		_route.remove_at(0)
	return (_route[0] - hero.position).normalized() if not _route.is_empty() and hero.position.distance_to(_route[0]) > 4.0 else Vector2.ZERO


func _to(stage: String, route: Array, rest: float) -> void:
	_stage = stage
	_rest = rest
	_route.assign(route)
	print("PROMO %s %d" % [stage, _frame])


## 다음 자리로 걷습니다. pace 는 달릴 때를 1 로 본 빠르기입니다.
func _go(pace := 1.0) -> Vector2:
	while _route.size() > 1 and world.hero.position.distance_to(_route[0]) < 16.0:
		_route.remove_at(0)
	if _route.is_empty() or world.hero.position.distance_to(_route[0]) < 6.0:
		_route.clear()
		return Vector2.ZERO
	return (_route[0] - world.hero.position).normalized() * pace


## 대화 창을 숨기고, sec 초씩 읽은 것으로 치고 넘깁니다.
func _press_on(dt: float, sec: float) -> void:
	_quiet()
	var talk = world.get("dialog")
	talk.visible = false
	_read = _read + dt if talk.showing() != "" and talk.full() else 0.0
	if _read > sec:
		_read = 0.0
		talk.press()


## 불타는 대검의 넷째 단으로 끝내고, 한참 서 있다가 무릎 꿇은 우두머리의 둘레를 서성입니다.
func _won(boss: Object, dt: float) -> Vector2:
	var hero := world.hero
	var at: Vector2 = boss.position
	world.ending.look = world._camera.position.lerp(_both(), 1.0 - exp(-6.0 * dt))
	world._camera.position = world.ending.look
	_rest -= dt
	if boss.alive():
		boss.hp = minf(boss.hp, 30.0)
		if _time > 0.7 and hero.state != "attack":
			hero.stage = 2
			hero._grace = 1.0
			hero.press("attack")
		return (at - hero.position).normalized() * 0.01
	match _stage:
		"":
			_to("won", [], 2.6)
		"won":
			if _rest <= 0.0:
				_to("stroll", [at + Vector2(150, 60), at + Vector2(150, -30)], 0.0)
		"stroll":
			if _route.is_empty():
				_to("look", [], 0.8)
				hero.facing = Vector2.LEFT
		"look":
			if _rest <= 0.0:
				_to("back", [at + Vector2(150, 90), at + Vector2(-130, 110), at + Vector2(-150, 10)], 0.0)
	return _go(0.62)


## 감옥: 말을 넘기며 끝까지 봅니다.
func _cell(dt: float) -> Vector2:
	_press_on(dt, 1.1)
	var now: String = world.get("lockup").beat
	if now != "" and now != _stage:
		_mark(now)
	return Vector2.ZERO


## 우두머리의 방: 칼을 집고, 금고 앞에서 귀띔을 들을 때까지 머뭇거리다가 세 번 베어 엽니다.
func _lair(dt: float) -> Vector2:
	_quiet()
	var hero := world.hero
	var finds = world.get("finds")
	var things: Array = world._data.finds.things
	var hits: int = finds.get("_hits").get("box", 0)
	if hits != _moves:
		_moves = hits
		print("PROMO hit%d %d" % [hits, _frame])
	_rest -= dt
	match _stage:
		"":
			if _time > 1.5 and world.speech.showing().is_empty():      # 첫 말은 세로 화면보다 넓어 다 지나간 뒤에 걷습니다
				_to("walk", [Vector2(1250, 800), Vector2(1010, 790), Fight._point(things[0].at) + Vector2(30, 40)], 0.0)      # 금고를 멀리 돌아, 칼부터 이야기합니다
		"walk":
			if finds.found.has("sword"):
				_to("sword", [], 1.5)
		"sword":
			if _rest <= 0.0:
				_to("cross", [Fight._point(things[1].at) + Vector2(-135, -38)], 0.0)      # 옆에서 벱니다. 앞에서 베면 금고가 몸에 가립니다
		"cross":
			if _route.is_empty():
				hero.facing = Vector2.RIGHT
				_to("box", [], 0.0)
		"box":
			if world.speech.showing().has(things[1].nudge[0][1]):
				_to("nudge", [], 1.5)
		"nudge":
			if _rest <= 0.0 and not finds.found.has("box"):
				if hero.state == "idle" or hero.state == "attack" and hero._struck:
					hero.press("attack")
				return Vector2.RIGHT * 0.01
			if finds.found.has("box"):
				_to("open", [], 0.0)
	return _go(0.8)


## 막힌 입구: 걸어가며 말을 나누고, 세 번쯤 베어 다 달아오르면 불을 풀어 태웁니다. 무너진 뒤 빛을 바라보다가 함께 나갑니다.
func _pile(dt: float) -> Vector2:
	_quiet()
	var hero := world.hero
	var pile = world.get("barricade")
	var says: Array = world._data.barricade.sight
	_rest -= dt
	match _stage:
		"":
			if world.speech.showing().has(says[0][1]):
				_to("sight", _scene.walk.slice(_leg), 0.0)
			while _leg < _scene.walk.size() - 1 and hero.position.distance_to(_scene.walk[_leg]) < 16.0:
				_leg += 1
			return (_scene.walk[_leg] - hero.position).normalized()
		"sight":
			if _route.is_empty() and pile.get("_talk") <= 0.0:      # 말을 다 나눈 뒤에 벱니다
				_to("cut", [], 0.3)
		"cut":
			if hero.can_release() and hero.state == "idle":
				_to("hot", [], 0.25)
			elif _rest <= 0.0 and not hero.can_release():
				hero.press("attack")
				return Vector2.DOWN * 0.01
		"hot":
			if _rest <= 0.0:
				hero.press("skill_1")
				if pile.cause != "":
					_to("lit", [], 0.0)
		"lit":
			if pile.open:
				_to("fall", [], 5.7)
		"fall":
			if _rest <= 0.0:
				_to("leave", [Vector2(452, 2235)], 0.0)
		"leave":
			if world.passage.busy:
				_to("out", [Vector2(452, 2400)], 0.0)
	return _go(0.62)


## 첫 싸움: 우두머리의 베기에 쓰러지는 순간 우두머리도 쓰러뜨립니다. 일어난 뒤에 아무도 없으면 빈 공터로 올라가 두리번거립니다.
func _fall_together(dt: float) -> Vector2:
	_press_on(dt, 0.9)
	var hero := world.hero
	var boss = world.call("chief")
	_rest -= dt
	match _stage:
		"":
			hero.hp = minf(hero.hp, 1.0)
			hero.safe = 0.0
			if not hero.alive():
				boss.take(boss.hp, Vector2.UP, 0.0, false)
				_to("fell", [], 0.0)
			elif boss.state == "warn" and boss.left() < 0.12:
				hero.press("attack")
				return Vector2.UP * 0.01
		"fell":
			if hero.alive():
				_to("rose", [], 0.55)
		"rose":
			if _rest <= 0.0 and not world.over:
				_to("alone", [Vector2(1300, 1130), Vector2(1200, 1100), Vector2(1380, 1130)], 0.0)
	return _go(1.0 if _route.size() > 2 else 0.5) if _stage == "alone" else Vector2.ZERO


## 저절로 흘러가는 연출을 봅니다(14일차부터). 화면 틀과 안내, 검은 띠, 이름표가 있는 대화 창은 보이지 않습니다.
func _watch(dt: float) -> Vector2:
	if _scene.has("from") and world.ferry.beat == "wait":
		_jump_to(world.ferry.get("parley"), world._data.ferry.clash)
	elif _stage == "" and world.ferry.beat == "orcs":      # 쿵, 하고 오크들이 오는 순간
		_mark("boom")
	_quiet()
	world.hud.visible = false
	world.coach.visible = false
	for bar: ColorRect in world.cinema._bars:
		bar.visible = false
	if world.get("remarks"):
		world.remarks.setup([])
	var talk: Dialog = world.dialog
	talk._face.modulate.a = 0.0
	if talk.open and not talk.passed:
		if _act != talk.showing():
			_act = talk.showing()
			_moves += 1
			_read = 0.0
			_leg = _frame
			print("PROMO say%d %d" % [_moves, _frame])
			print("  ", _act)
		_read += dt
		if _scene.has("count") and _moves == 1:
			_count_out(talk)
		if _read > float(_scene.read) and _moves != _scene.get("stay", 0):
			talk.press()
			talk.press()
	_aim()
	if not _scene.has("to"):
		return Vector2.ZERO
	var way: Vector2 = _scene.to - world.hero.position
	return way.normalized() if way.length() > 14.0 else Vector2.ZERO


## 카메라가 볼 자리. 정해 두지 않은 장면은 게임의 연출이 보는 곳을 봅니다.
func _aim() -> void:
	if _scene.has("lower"):
		world._camera.drag_vertical_offset = _scene.lower / (get_viewport().get_visible_rect().size.y * 0.5 * world._camera.drag_bottom_margin)
	if _scene.has("gaze"):
		var turn: Array = _scene.get("turn", [INF, INF])
		world.ferry.set("_gaze", _scene.gaze[0].lerp(_scene.gaze[-1], smoothstep(turn[0], turn[1], _frame)))
		world.ending.zoom = 1.0
	if _scene.has("punch"):
		_mind_halt()


## 맞붙기 직전의 정적(hush), 뚜껑이 떨어진 순간(clang), 리드가 막아선 순간(halt)을 기록에 적습니다.
## 세로 화면에 두 편이 함께 보이게 서고, 게임이 뚜껑을 볼 때(두 배)와 막아선 뒤에는 더 바짝 다가갑니다.
func _mind_halt() -> void:
	var reed: Node2D = world.ferry.folk.reed
	var windy: bool = Sound.get("_loops").has("")      # 정적에 부는 바람 소리의 갈래
	if _stage == "boom" and windy:
		_mark("hush")
	elif _stage == "hush" and not windy:
		_mark("clang")
	elif _stage == "clang" and reed.get("motion") == "stop":
		_mark("halt")
	var at: Vector2 = _scene.stand
	var size := 1.0
	if _stage == "halt":
		at = reed.position + Vector2(0, -30)
		size = _scene.punch
	elif world.ending.zoom >= 1.9:
		at = world.ferry.folk.runt.position + Vector2(18, -40)
		size = _scene.peer
	world.ferry.set("_gaze", at)
	world.ending.zoom = size
	world.cut_to(at)


## 대장 오크가 세는 말("하나, 둘, 많이")을 정해 둔 장마다 하나씩 내놓습니다. 머리 위의 표는 휴대폰에서도 읽히게 두 배로 크게 그립니다.
func _count_out(talk: Dialog) -> void:
	if _sheet == null:
		world.ferry.panel.modulate.a = 0.0
		var over := CanvasLayer.new()
		add_child(over)
		_sheet = Control.new()
		_sheet.draw.connect(_paint_counts)
		over.add_child(_sheet)
	_sheet.queue_redraw()
	var at := 0
	var shown := 0
	for k in _scene.count.size():
		var word: String = world.ferry.get("parley").COUNTED[k][0]
		at = _act.find(word, at) + word.length()
		if _frame - _leg >= _scene.count[k]:
			shown = at
	talk._shown = shown


func _paint_counts() -> void:
	var panel: Control = world.ferry.panel
	var counted: Dictionary = world.ferry.get("parley").counted
	var apart := {"reed": Vector2(-10, -18), "priest": Vector2(26, -18)}      # 붙어 선 사람의 표가 겹치지 않게
	for id: String in counted:
		var at: Vector2 = panel._above(world.ferry._who(id)) + apart.get(id, Vector2.ZERO)
		var wide: float = panel._strong.get_string_size(counted[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		var box := Rect2(at + Vector2(-wide * 0.5 - 18.0, -58), Vector2(wide + 36.0, 54))
		panel.pill(_sheet, box.grow(5.0), Color("2a1c18"))
		panel.pill(_sheet, box, panel.GOLD)
		_sheet.draw_string(panel._strong, (at + Vector2(-wide * 0.5, -18)).round(), counted[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color("33261c"))


## 오크들이 오는 장면을 바로 시작합니다. 도중의 말부터 볼 때는 그때 서 있을 자리에 미리 세워 둡니다.
func _jump_to(parley: Node, clash: Dictionary) -> void:
	if _scene.from == 0:
		parley._storm()
		return
	var folk: Dictionary = world.ferry.folk
	for spot: String in _scene.spot:
		for id: String in clash[spot]:
			var at := Fight._point(clash[spot][id])
			if id == "hero":
				world.hero.position = at
			else:
				folk[id].put(at)
				folk[id].visible = true
				folk[id].facing = Vector2.RIGHT if parley.ORCS.has(id) else Vector2.LEFT
	folk.runt.held = "catch"
	clash.talk = clash.talk.slice(_scene.from)
	parley._storm()
	parley._sun_to(parley.TENSE, 0.01)
	if _id == "halt":
		parley._line_up(clash.line, 260.0, 200.0)
		world.cut_to(Fight._point(clash.look))
	elif _id == "pact":
		world.cut_to(Fight._point(clash.after))
		folk.reed.put(Fight._point(clash.stop))
		parley._free = true
		parley._sun_to(Color.WHITE, 0.01)


## 나루터의 건너편. 카메라를 한자리에 세워 두고, 화면 틀과 답이 되는 녀석을 감춥니다.
func _camp_out() -> Vector2:
	var ferry = world.ferry
	_quiet()
	world.hud.visible = false
	world.coach.visible = false
	ferry.panel.visible = false
	ferry.pet.visible = false
	if ferry.folk.runt.held == "catch":
		ferry.folk.runt.held = ""
	ferry.set("_gaze", _scene.gaze)
	if _frame < 4:
		world.cut_to(_scene.gaze)
	match _scene.camp:
		"parted":
			return _part_ways(ferry)
		"oath":
			_swear(ferry)
		_:
			_make_night(ferry)
	return Vector2.ZERO


## 옛 판: 스튜를 한 입 먹자마자 리드가 앞서 달려가고, 주인공도 따라갑니다.
func _part_ways(ferry: Object) -> Vector2:
	var hero := world.hero
	match _stage:
		"":
			if ferry.beat != "free":
				return Vector2.ZERO
			for one: Object in ferry.folk.values():
				one.put(one.away)
			var stand := Fight._point(world._data.ferry.steer_far)
			var double: Object = ferry.get("_double")
			double.figure.who = hero.figure.who
			double.put(stand)
			double.visible = true
			hero.visible = false
			hero.position = stand
			world.over = true
			ferry.beat = "over"
			ferry.set("_run", ferry.get("_run") + 1)
			ferry.call("_feast", ferry.get("_run"))
			_mark("stew")
		"stew":
			ferry.set("_skip", true)      # 마지막 말까지는 빨리 넘깁니다
			if world.speech.showing().any(func(said: String) -> bool: return said.contains("한 그릇만 더")):
				ferry.set("_skip", false)
				_mark("more")
		"more":
			_rest += get_process_delta_time()
			if _rest > 1.3:
				ferry.set("_run", ferry.get("_run") + 1)      # 여기서부터는 짧게 줄입니다. 말은 게임의 것 그대로입니다
				var reed: Object = ferry.folk.reed
				reed.held = ""
				reed.walk(Fight._point(world._data.ferry.onward.stand))
				world.speech.clear()
				world.speech.say(reed, world._data.ferry.say.onward[1], 0.01, 1.7)
				_to("off", [], 0.42)
		"off":
			_rest -= get_process_delta_time()
			if _rest <= 0.0:
				ferry.call("_dismount", ferry.get("_double").position)
				world.over = false
				_to("follow", [Vector2(5470, 1590), Vector2(5760, 1420), Vector2(5910, 1330)], 0.55)
		"follow":
			_rest -= get_process_delta_time()
			if _rest <= 0.0:
				_mark("gaze")
				_route.assign([Vector2(5910, 1330)])
				for id: String in ["boss", "axe", "club", "runt", "elf", "priest"]:      # 남은 이들이 떠나는 둘을 바라봅니다
					ferry.folk[id].glee = 0.0
					ferry.folk[id].facing = Vector2.RIGHT
	return _go()


## 절벽 끝에서 돌아선 오크들의 인사. 거기까지 가는 말은 빨리 넘깁니다.
func _swear(ferry: Object) -> void:
	var said: Array = world.speech.showing()
	match _stage:
		"":
			ferry.set("_skip", true)
			if ferry.folk.boss.motion == "salute":
				_read = _time
				_mark("fist")
		"fist":
			if said.any(func(line: String) -> bool: return line.contains("그라쿰의 어금니")):
				_mark("oath")
				_rest = _time + 1.35
		"oath":
			if _time > _rest:      # 다음 외침이 조금 일찍 나오게 합니다
				ferry.set("_skip", true)
			if said.has("등을 지키기를!"):
				_mark("chorus")
	var close = ferry.camp.get("_close")      # 게임의 카메라 대신 여기서 움직입니다
	if close != null and close.is_valid():
		close.kill()
	world.ending.zoom = _scene.size[0]
	if _stage != "":
		_drift(ferry)


## 밤을 이루는 것을 하나씩 켭니다. 값은 게임의 것(camp.gd)이고, 켜는 때만 여기서 정합니다.
func _make_night(ferry: Object) -> void:
	var camp = ferry.camp
	if _stage == "":
		if camp.part != "fire":
			return
		ferry.set("_run", ferry.get("_run") + 1)      # 조작을 돌려주는 데까지 흘러가지 않게 멈춥니다
		camp.get("_veil").kill()
		camp.get("_black").color.a = 0.0
		for lane: String in ["fire", "night"]:
			Sound.callv("stop_loop", [0.0, lane])      # 갈래가 없던 옛 판에서도 이 파일을 읽을 수 있게 이름으로 부릅니다
		for id: String in camp.get("_gear"):
			camp.get("_gear")[id].visible = not id.begins_with("tent") or _scene.camp == "ring"
		for id: String in ["reed", "priest", "elf"]:
			ferry.folk[id].motion = ""
			ferry.folk[id].look_at_spot(ferry.get("_camp").position)
		world.hero.position = Vector2(5290, 1590)
		world.vista.aside = _scene.valley.x      # 화면에 드는 골짜기에 마을이 있게 그 그림만 옮깁니다
		world.vista.set("_look", world.vista.get("_look") + Vector2(0, _scene.valley.y))
		world.hero.facing = Vector2.UP
		_mark("set")
		_read = _time + 0.5                        # 여기서부터 잽니다
	while not _scene.acts.is_empty() and _scene.acts[0][0] <= _time - _read:
		var act: String = _scene.acts.pop_front()[1]
		_when[act] = _time if _scene.camp == "night" or act == "sit" else -99.0
		print("PROMO %s %d" % [act, _frame])
		_happen(ferry, camp, act)
	for id: String in ["tent_a", "tent_b", "tent_c"]:      # 땅에서 솟아 한 번 출렁입니다
		if _when.has(id):
			var k := _past(id, 0.32)
			camp.get("_gear")[id].scale = Vector2(1.0 + 0.22 * sin(PI * k) * (1.0 - k), k + 0.30 * sin(PI * k))
	var fall := _past("dusk", 1.5)
	var lit := _past("hearth", 0.5)
	world.sky.color = world.dusk.lerp(camp.get("_evening").sample(fall * 1.2), minf(fall * 4.0, 1.0)).lerp(camp.NIGHT, smoothstep(0.72, 1.0, fall))
	camp.get("_lamp").visible = lit > 0.0
	ferry.get("_fire").lamp_power = 1.05 * (lit + 0.5 * sin(PI * lit))      # 확 붙었다가 가라앉습니다
	camp.call("_burn", 0.9 * minf(lit * 1.6, 1.0) + 0.25 * sin(PI * lit))
	world.vista.night = _past("valley", 1.2)
	camp.get("_moon").visible = _when.has("valley")
	world.breeze.night = _past("glow", 0.9)
	if _scene.has("size"):
		_drift(ferry)


## 카메라가 gaze 에서 to 로 천천히 옮겨 갑니다. size 는 [처음 크기, 마지막 크기, 몇 초부터, 몇 초까지]입니다.
func _drift(ferry: Object) -> void:
	var size: Array = _scene.size
	var k := smoothstep(size[2], size[3], _time - _read)
	world.ending.zoom = lerpf(size[0], size[1], k)
	ferry.set("_gaze", _scene.gaze.lerp(_scene.to, k))


## 그 일이 일어난 뒤 sec 초에 걸쳐 0 에서 1 로.
func _past(what: String, sec: float) -> float:
	return clampf((_time - _when[what]) / sec, 0.0, 1.0) if _when.has(what) else 0.0


func _happen(ferry: Object, camp: Object, act: String) -> void:
	match act:
		"tent_a", "tent_b", "tent_c":
			camp.get("_gear")[act].visible = true
			Sound.play("sack_drop", -4.0)
		"sit":
			for id: String in ["reed", "priest", "elf"]:
				camp.call("_sit", id)
			world.hero.staged = "sit"
			Sound.play("roll", -8.0)
		"say":
			world.speech.say(ferry.folk.reed, world._data.ferry.camp.sits.reed.again, 0.01, 1.8)
		"hearth":
			Sound.play("fire_rush", -6.0)
			Sound.callv("loop", ["fire_loop", -8.0, "fire"])
		"valley":
			Sound.play("lamp", -8.0)
		"glow":
			Sound.callv("loop", ["night_crickets", 0.0, "night"])
