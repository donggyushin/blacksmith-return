class_name Fight
extends Node2D
## 소굴 앞에서 안마당까지의 싸움. 판정은 모두 맵의 평면 좌표로 합니다.
## 순서: 주인공이 먼저 움직이고 벤 다음 적이 움직입니다. 같은 때에 치면 먼저 때린 주인공이 이깁니다.

const DUSK := Color(0.55, 0.50, 0.70)
## 처음 여는 맵. `-- --map=hideout` 처럼 다른 맵을 열 수 있습니다. fights 가 빈 맵은 돌아다니기만 합니다.
const FIRST_MAP := "mountain"
const MAP := "res://assets/map/%s.json"
const GATE := "res://assets/map/gate.png"

var place := ""      # 맵의 이름(json 의 이름)
var map_size := Vector2.ZERO
var zones := {}
var hero: Hero
var foes: Array[Bandit] = []
var hud := Hud.new()
var coach := Coach.new()
var menu := PauseMenu.new()
var bag_window := BagWindow.new()
var map_window := MapWindow.new()
var ending := Ending.new()
var cinema := Cinema.new()
var speech := Speech.new()
var dialog := Dialog.new()
var passage := Passage.new()
## 저절로 저장하고, "이어하기"로 열었으면 저장한 자리로 옮깁니다.
var save := Save.new()
## 나란히 걸으며 말을 나누는 연출(맵 json 의 stroll).
var stroll := Stroll.new()
## 동행이 보초들의 등을 돌려 놓는 놀이(맵 json 의 싸움의 lure).
var lure := Lure.new()
## 굴 입구를 막은 나무 더미(맵 json 의 barricade). "ice" 가 적혀 있으면 다리를 막은 얼음덩이(thaw.gd)입니다.
var barricade := Barricade.new()
## 달아오른 대검을 쥐는 장면(맵 json 의 싸움의 grasp).
var grasp := Grasp.new()
## 보초들을 이긴 뒤 우두머리가 돌아오는 장면(맵 json 의 싸움의 comeback).
var comeback := Comeback.new()
## 이긴 뒤 우두머리를 감옥에 가두는 장면(맵 json 의 싸움의 defeat 와, 감옥의 lockup).
var lockup := Lockup.new()
## 굴을 나온 아침에 지도를 펴고 길을 고르는 장면(맵 json 의 plan).
var plan := Plan.new()
## 뒤져서 찾는 방(맵 json 의 finds).
var finds := Finds.new()
## 하늘 나룻배의 퍼즐(맵 json 의 ferry).
var ferry := Ferry.new()
## 사람들과 이야기하며 돌아다니는 마을(맵 json 의 town).
var town := Town.new()
## 꽃밭의 순한 슬라임과, 그 하나를 몰아 냄비에 담는 놀이(맵 json 의 critters, herd).
var herd := Herd.new()
## 고블린이 낚아챈 것과, 바닥에 쏟아진 것.
var loot := Loot.new()
## 동행을 불러 함께 싸우기(맵 json 의 싸움의 mate_strike). 튕겨 나간 무기들도 여기에 있습니다.
var tandem := Tandem.new()
## 곰을 바위로 모는 놀이(맵 json 의 bear. 다섯째 날). 적히지 않은 맵에서는 아무 일도 하지 않습니다.
var romp := Romp.new()
## 함께 싸우는 사람들(맵 json 의 party 나 `-- --party`). 적히지 않은 맵에서는 아무 일도 하지 않습니다.
var party := Party.new()
## 숯가마의 장면들과 굴러 내려가는 통나무, 되찾은 칼의 셈(맵 json 의 kiln).
var kiln := Kiln.new()
## 싸움의 앞뒤에 나오는 장면(drama.gd). 들꽃 고개(맵 json 의 unsheathe)와 붉은 안개 숲(sack)에 있고, 다른 맵에서는 아무 일도 하지 않습니다.
var drama := Drama.new()
## 불을 지키는 싸움의 화로(hearth.gd). 맵 json 에 chapel 이 있는 맵에만 있고, 다른 맵에서는 null 입니다.
var hearth: Hearth
## 넷째 날의 눈싸움(snowfight.gd). 맵 json 에 snowfight 가 있는 맵에만 있고, 다른 맵에서는 null 입니다.
var snowfight: Snowfight
## 절벽 너머로 멀리 내려다보이는 계곡(맵 json 의 vista). 없으면 null.
var vista: Vista
## 바람에 실려 떠다니는 꽃잎과 홀씨, 구름 그림자(맵 json 의 breeze). 없으면 null.
var breeze: Breeze
## 굴이 아닌 맵에서 둘레를 비추는 빛.
var glows := Glows.new()
## 숲에 흐르는 안개(맵 json 의 mist). 없으면 null.
var mist: Mist
## 거울처럼 고요한 못. 없는 맵에서는 null 입니다.
var mirror: Mirror
## 들판에 줄지어 선 빈 갑옷 수백 벌(맵 json 의 host). 없으면 null.
var host: Host
## 추운 땅에서 사람들의 입에서 나는 김(맵 json 의 breath). 없으면 null.
var breath: Breath
## 사람의 몸에 쌓이는 눈.
var coat := Snowcoat.new()
## 숨 쉬는 바람: 이야기의 눈보라와 곰의 하품(다섯째 날). 아무도 부르지 않으면 아무 일도 하지 않습니다.
var gale := Gale.new()
## 눈 위에 남는 발자국(맵 json 의 tracks). 없으면 null.
var tracks: Tracks
## 막힌 땅의 가장자리에 심은 덤불과 바위(assets/hems). 심은 것이 없는 땅에서는 null.
var hem: Hem
## 굴뚝과 가마의 연기(맵 json 의 smoke). 없으면 null.
var smoke: Smoke
## 마을의 집들: 창, 덧문, 문, 불(맵 json 의 homes). 없으면 null.
var homes: Homes
## 하루의 때(맵 json 의 hour). 없으면 하늘빛은 늘 같습니다.
var daylight := Daylight.new()
var _creek: ShaderMaterial
## 걷다가 저절로 나누는 짧은 말(맵 json 의 remarks).
var remarks := Remarks.new()
## 맨손인 맵에서 대검을 되찾았는지.
var armed := false
var fight := 0            # 지금(또는 다음) 싸움
var fighting := false
var over := false
var deaths := 0
var clock := 0.0

var _data: Dictionary
var _cued := -1              # 곡을 미리 읽기로 한 싸움(_cue_tunes)
var _cues: Array[String] = []      # 그 싸움과 다음 싸움의 곡 가운데 아직 읽지 않은 것
var _open := false
var _stop := 0.0
var _shake := 0.0
var _gaze := Vector3(0.0, 0.0, 1.0)      # 둘러보는 자리에서 카메라가 비켜선 만큼과 크기
var _turn: Bandit
var _pair: Bandit         # 맞은편에서 함께 덤비는 짝(싸움의 pincer). 없으면 null
var _paired := 0.0        # 먼저 닿은 쪽이 짝을 기다린 시간
var _turn_wait := 0.0
var _rush_wait := 0.0      # 다음에 달려들기까지
var _arrows: Array[Arrow] = []
var props: Array[Prop] = []
var _patches := {}      # 맵을 PATCH 칸으로 나누어, 칸마다 그 안에 선 몸이 부딪힐 수 있는 물건들을 props 의 차례대로 적은 것(_near)
var _patched := false
## 싸우지 않고 곁에 있는 동행(맵 json 의 guest). 없으면 null.
var guest: Companion
## 주인공이 가방을 지니고 있는지. 맵 json 에 pack 이 있으면 땅에 놓인 가방을 주워야 가방 창과 단축 칸을 씁니다.
var packed := true
var _asked := 0.0
var _pushing := 0.0        # 막는 자리로 이어서 걸어가려 한 시간
var _ember := 0.0
const PUSHING := 0.3       # 이만큼 이어서 걸어가려 해야 막는 말을 합니다(초). 싸우다 구르거나 떠밀려 닿을 때마다 말하면 거슬립니다
const EMBER := 0.11        # 바닥의 대검에서 불티가 오르는 간격(초)
const PATCH := 256.0       # 가까운 물건을 빨리 찾으려고 맵을 나누는 칸의 너비
const REACH := 160.0       # 물건의 둘레로 이만큼 더 넓게, 그 물건을 살펴야 하는 칸으로 봅니다
const SHORE := 20.0       # 사람은 맵의 끝에서 이만큼 안쪽까지만 갑니다(land). 이보다 나가면 그림자부터 잘립니다
var _ajar: Prop
var _stands: Array[Vector2] = []      # 굴 안에 세운 화로. 몸이 지나가지 못합니다
## 걸을 자리를 칠한 그림(맵 json 의 walk). 흰 곳만 걸을 수 있습니다. 없으면 zones 의 다각형을 씁니다.
var _walk: BitMap
## 적이 볼 수 있는 자리. 걸을 자리에서 숨을 수 있는 물건(Prop.cover)을 뺀 것입니다.
var _view: BitMap
## 쇠공이 날아갈 수 있는 자리. 걸을 자리에서 부서지지 않는 물건과 화로를 뺀 것입니다.
var _air: BitMap
## 마지막으로 지난 쉼터. 쓰러지면 여기서 다시 합니다. 맵 json 의 camps 입니다.
var _camp := Vector2.INF
var _pickups: Array[Pickup] = []
## 저녁의 빛. 셰이더로 그리는 불과 바닥의 예고 표시는 이 빛을 받지 않아 또렷합니다.
var sky := CanvasModulate.new()
## 이 맵의 하늘빛. 맵 json 의 sky 가 없으면 DUSK 입니다.
var dusk := DUSK
## 걸어 다니고 싸우는 동안 카메라가 물러나 있는 정도. 작을수록 멉니다. 다른 값으로 해 보기: `-- --map=<맵> --away=0.7`
## 0.667 까지 물러나도 땅이 모자라지 않습니다(tools/art/journey_ground.py 의 SIGHTS). 더 멀리 두려면 땅부터 다시 그립니다.
const ROAM := 0.75
## 말을 나누는 장면에서 물러나 있는 정도. 장면마다 적은 크기(Ending.zoom, Cinema.zoom)에 모두 똑같이 곱해집니다. 표정과 몸짓이 보이게 걸어 다닐 때보다 가깝습니다.
const AWAY := 8.0 / 9.0
const FARTHEST := 2.0 / 3.0      # 둘러보는 자리(gaze)에서도 이보다 더 물러나지는 않습니다
const LEAN := 1.9          # 장면이 시작되고 끝날 때 두 거리 사이를 오가는 빠르기
const GAZE := 1.5          # 둘러보는 자리에서 카메라가 비켜서는 빠르기
var _roam := ROAM
var _loose := 1.0          # 1 이면 걸어 다니는 거리, 0 이면 장면의 거리
var _camera := Camera2D.new()
var _ground := Ground.new()
var _marks := FloorMarks.new()
var _sorted := Node2D.new()
var _effects := Effects.new()
## 불붙은 대검이 바닥에 남긴 불.
var blaze := Blaze.new()
## 주인공이 불타는 대검으로 바닥에 남긴 불. 적만 뎁니다.
var flames := Blaze.new()
var scars := Scars.new()
## 처음 여는 싸움. `-- --map=den --fight=1` 처럼 뒤의 싸움부터 해 볼 수 있습니다.
var _first := 0
var _jumped := false      # `--fight=` 로 열어, 그 싸움이 기다리는 장면까지는 본 것으로 치는지
## 앞의 싸움이 끝난 뒤 숨을 돌리는 시간. 그동안은 다음 적에게 다가가도 싸움이 시작되지 않습니다(베면 시작됩니다).
var _calm := 0.0
var _swinging := false       # 지금 누르고 있는 공격 키로 휘두르기 시작했는지. 말을 넘기느라 누른 키로는 이어 베지 않습니다
const CALM := 2.5
const PINCER_CRY := "양쪽에서!"      # 초안
var _chased := {}         # 넓은 길에서, 덤비는 무리의 적이 마지막으로 가까이 있던 때(무리의 번호 → clock)
var _gate: Node2D
var _bot: Node
var _drop := 0.0
var _fallen := 0          # 이 싸움에서 쓰러져 치워진 적의 수
## 숨어 가는 맵(싸움의 caught)에서 들킨 뒤 지난 시간. 음수면 들키지 않았습니다.
var _caught := -1.0
const BUSTED := 1.5        # 잡힌 뒤 보초의 말을 듣고 화면이 어두워지기까지
const CAUGHT := 3.2        # 잡힌 뒤 이만큼 지나면 어귀에서 다시 합니다
## 동행이 둘러댄 횟수.
var _excused := 0
## 걸을 자리를 칸으로 나눈 것. 앞장서던 동행이 제 길을 벗어났을 때 돌아갈 길을 찾습니다(way_to).
var _grid: AStarGrid2D
var _barred := {}         # 그 칸을 만들 때 길을 막고 있던 것(_barring)
var _shifted := false     # 그 뒤로 물건이 달라졌는지(refit)
const CELL := 20
const SWORD_PROP := "den_greatsword"
var _hot_lamps: Array[Node2D] = []      # 바닥의 대검이 내는 빛
## 적을 비추는 연출을 이미 본 싸움과, 적의 첫마디를 이미 들은 싸움. 쓰러져 다시 할 때는 되풀이하지 않습니다.
var _seen := {}
var _heard := {}


## 맵을 떠납니다. 아래에 놓인 것들이 모두 떠난 뒤에 불립니다.
func _exit_tree() -> void:
	Figure.forget()


func _ready() -> void:
	var map: String = Passage.brought.map if Passage.crossed() else FIRST_MAP
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map=") and not Passage.crossed():
			map = arg.trim_prefix("--map=")
		elif arg.begins_with("--away="):
			_roam = float(arg.trim_prefix("--away="))
	place = map
	_data = JSON.parse_string(FileAccess.get_file_as_string(MAP % map))
	var den := Romp.table(_data)
	var bouts := Snowfight.rows_of(_data)
	passage.world = self
	passage.tale = Save.opened.get("goods", Passage.brought).get("tale", {}).duplicate(true)      # 장면들이 setup 에서 읽을 수 있게 먼저 채웁니다
	map_size = _point(_data.size)
	for id: String in _data.zones:
		var points := PackedVector2Array()
		for pair: Array in _data.zones[id]:
			points.append(_point(pair))
		zones[id] = points
	if _data.has("walk"):
		var painted: Image = (load("res://assets/map/%s" % _data.walk) as Texture2D).get_image()
		_walk = BitMap.new()
		_walk.create(painted.get_size())
		for y in painted.get_height():
			for x in painted.get_width():
				_walk.set_bit(x, y, painted.get_pixel(x, y).r > 0.5)
	_ground.world = self
	_ground.midday = _data.get("midday", false)
	_ground.picture = "res://assets/map/%s" % _data.picture
	_marks.world = self
	glows.world = self
	_sorted.y_sort_enabled = true
	hud.world = self
	if _data.has("sky"):
		dusk = Color(_data.sky)
	sky.color = dusk
	add_child(sky)
	var clear := CanvasItemMaterial.new()
	clear.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_marks.material = clear
	_effects.material = clear
	if _data.has("vista"):
		vista = Vista.new()
		add_child(vista)
		vista.setup(_data.vista)
		add_child(glows.far())
	add_child(_ground)
	if not Hem.table(_data).is_empty():
		hem = Hem.new()
		hem.setup(_data, _sorted)
		add_child(hem.shade)
	if _data.has("water"):
		var creek := Sprite2D.new()
		creek.texture = load("res://assets/map/%s" % _data.water)
		creek.centered = false
		creek.material = ShaderMaterial.new()
		creek.material.shader = preload("res://assets/shaders/creek.gdshader")
		_creek = creek.material
		wet(1.0 if dusk.get_luminance() > 0.97 else 0.0)
		add_child(creek)
	if _data.has("mirror"):
		mirror = Mirror.new()
		add_child(mirror)
		mirror.setup(self, _data.mirror)
	if _data.has("tracks"):
		tracks = Tracks.new()
		add_child(tracks)
		tracks.setup(self, _data.tracks)
	if hem:
		add_child(hem)
	var fog := Mist.of(_data)
	if not fog.is_empty():      # 땅의 위, 붉은 예고의 밑에 깔립니다
		mist = Mist.new()
		mist.setup(self, fog)
		add_child(mist)
	add_child(_marks)
	scars.material = clear
	_marks.add_child(scars)
	blaze.world = self
	_marks.add_child(blaze)
	flames.world = self
	flames.fire = Rules.HERO_FIRE
	flames.ours = true
	flames.show_behind_parent = true      # 적의 예고가 내 불빛 위에 보입니다
	_marks.add_child(flames)
	add_child(_sorted)
	if _data.has("breeze"):
		breeze = Breeze.new()
		add_child(breeze)
		breeze.setup(_data.breeze)
	add_child(glows)
	if breeze:
		add_child(breeze.over())
	add_child(_effects)
	if mist:
		add_child(mist.over())
	if _data.has("gate"):
		_make_gate()
	_make_fires()
	if _data.has("chapel"):
		hearth = Hearth.new()
		hearth.world = self
		hearth.setup(_data.chapel)
		_sorted.add_child(hearth)
		_stands.append(hearth.at)
	for row: Array in _data.get("props", []):
		var prop := Prop.new()
		prop.setup(row[0], Vector2(row[1], row[2]), row.size() > 3 and row[3], row[4] if row.size() > 4 else 1.0)
		_sorted.add_child(prop)
		props.append(prop)
	romp.world = self
	romp.setup(den)
	if _data.has("host"):
		host = Host.new()
		add_child(host)
		host.setup(_data.host, self)
	if _data.has("breath"):
		breath = Breath.new()
		add_child(breath)
		breath.setup(self)
	if _data.has("smoke"):
		smoke = Smoke.new()
		add_child(smoke)
		smoke.setup(_data.smoke)
	if _data.has("homes"):
		homes = Homes.new()
		homes.world = self
		add_child(homes)
		homes.setup(_data.homes)
	daylight.world = self
	add_child(daylight)
	coat.world = self
	gale.world = self
	add_child(gale)
	gale.setup()
	party.world = self
	var going := Party.roster(_data)
	if not going.is_empty():
		party.setup(going)
	elif _data.has("guest"):
		guest = Companion.new()
		_sorted.add_child(guest)
		guest.setup(self, _data.guest[0])
	_make_view()
	hero = Hero.new()
	_sorted.add_child(hero)
	hero.setup(self)
	if unarmed():
		hero.go_bare()
	elif _first_weapons().has("great"):
		hero.wield_great()
	if _data.get("lit", false):
		var near := Flame.light(460.0, 0.50, Color("9fb0d8"))      # 캄캄한 데서도 주인공의 몸은 보입니다
		near.position = Vector2(0, -50)
		hero.add_child(near)
	hero.died.connect(_on_died)
	var tune: Array = _data.get("music", ["", 0.0, 0.0])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bgm="):
			tune = [arg.trim_prefix("--bgm="), -3.0, 0.0]
	Sound.music(tune[0], tune[1], tune[2])
	add_child(_camera)
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(map_size.x)
	_camera.limit_bottom = int(map_size.y)
	_camera.zoom = Vector2.ONE * _fit(_roam)
	ferry.world = self
	add_child(ferry)
	if _data.has("ferry"):
		ferry.setup(_data.ferry)
	herd.world = self
	add_child(herd)
	if _data.has("critters") and _data.has("meadow"):
		herd.setup(_data)
	add_child(hud)
	coach.world = self
	add_child(coach)
	bag_window.world = self
	add_child(bag_window)
	menu.bag = bag_window
	map_window.world = self
	map_window.here = map
	add_child(map_window)
	menu.map = map_window
	add_child(menu)
	speech.hud = hud
	add_child(speech)
	dialog.veiled = ending.veiling
	dialog.wearing = town.wearing
	dialog.papered = func() -> bool: return plan.map.visible
	Faces.hold(_data)
	add_child(dialog)
	cinema.world = self
	add_child(cinema)
	add_child(passage)
	ending.world = self
	add_child(ending)
	grasp.world = self
	add_child(grasp)
	comeback.world = self
	add_child(comeback)
	lockup.world = self
	add_child(lockup)
	if _data.has("lockup"):
		lockup.setup(_data.lockup)
	plan.world = self
	add_child(plan)
	loot.world = self
	tandem.world = self
	finds.world = self
	add_child(finds)
	if _data.has("finds"):
		finds.setup(_data.finds)
	if _data.has("stroll"):
		stroll.setup(self, _data.stroll)
	remarks.world = self
	remarks.setup(_data.get("remarks", []))
	add_child(remarks)
	if not bouts.is_empty():      # 눈 둔덕도 길을 막으므로, 길 찾기의 칸을 만드는 town 보다 먼저 세웁니다
		snowfight = Snowfight.new()
		snowfight.world = self
		add_child(snowfight)
		snowfight.setup(bouts)
	town.world = self
	add_child(town)
	if _data.has("town"):
		town.setup(_data.town)
	kiln.world = self
	add_child(kiln)
	if _data.has("kiln"):
		kiln.setup(_data.kiln)
	if _data.has("unsheathe"):
		drama = Unsheathe.new()
	elif _data.has("sack"):
		drama = Grove.new()
	drama.world = self
	add_child(drama)
	drama.setup(_data.get("unsheathe", _data.get("sack", {})))
	menu.restart.connect(restart)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fight=") and not Passage.crossed():
			_first = clampi(int(arg.trim_prefix("--fight=")), 0, _data.fights.size() - 1)
			_jumped = true
		elif arg.begins_with("--from=") and not Passage.crossed() and Town.tells(_data.get("town", {}), arg.trim_prefix("--from=")):      # 그 장면보다 앞의 싸움은 모두 이긴 것으로 칩니다
			_first = Town.beaten(_data.town, arg.trim_prefix("--from="), _data.fights)
		elif arg.begins_with("--foes="):      # 이 맵에 적을 불러 세워 싸워 봅니다: --foes=slime:green,slime:pink:small,goblin_knife,goblin_sling
			load("res://tests/monsters.gd").muster(_data, arg.trim_prefix("--foes="))
	for arg in OS.get_cmdline_user_args():
		if arg in ["--bot", "--keys", "--ending", "--stroll", "--moves", "--promo", "--sneak", "--den", "--chief", "--jail", "--burrow", "--fork", "--back", "--combo", "--smash", "--flail", "--fire", "--comeback", "--lockup", "--way_out", "--lair", "--swap", "--plan", "--monsters", "--road", "--packs", "--ferry", "--camp", "--town", "--inn", "--village", "--kiln", "--forge", "--allies", "--unsheathe", "--sack", "--forest", "--rim", "--fog", "--mirror", "--pace", "--hitch", "--covers", "--moods", "--frost", "--vigil", "--coat", "--snowfight", "--first_snow", "--hems", "--bear", "--gale"]:
			var test: Node = load("res://tests/%s.gd" % arg.trim_prefix("--")).new()
			test.set("world", self)
			add_child(test)
			if not arg in ["--keys", "--hitch", "--covers"]:      # 이 셋은 주인공을 움직이지 않습니다
				_bot = test
	if _data.fights.any(func(rules: Dictionary) -> bool: return rules.enemies.any(func(foe: Array) -> bool: return foe[0] == "chief_flail")):
		FlailChief.warm()
	restart()
	add_child(save)      # 맵이 처음 모습으로 열린 뒤에 붙입니다
	# 풀밭의 재질은 이 프레임의 끝에 입혀집니다(ground.gd 의 _lean). 그 위에 안개의 재질을 입히고, 다 입힌 뒤에 셰이더를 미리 만듭니다
	if mist:
		mist.dress.call_deferred()
	Rehearsal.coat.call_deferred(self)


static func _point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


func _make_gate() -> void:
	if ResourceLoader.exists(GATE):
		var sprite := Sprite2D.new()
		sprite.texture = load(GATE)
		sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.5)
		_gate = sprite
	else:
		var box := Polygon2D.new()
		box.polygon = PackedVector2Array([Vector2(-125, -150), Vector2(125, -150), Vector2(125, 0), Vector2(-125, 0)])
		box.color = Color("4b3524")
		_gate = box
	_gate.position = _point(_data.gate.at) + Vector2(0, 60)
	_sorted.add_child(_gate)



## 저녁 마당을 밝히는 화로와, 바닥 그림에 있는 모닥불. 자리는 hideout.json 의 braziers, campfires 입니다.
func _make_fires() -> void:
	for kind: String in ["braziers", "campfires"]:
		for pair: Array in _data.get(kind, []):
			var spot := Node2D.new()
			spot.position = _point(pair)
			var bowl := Vector2.ZERO
			if kind == "braziers":
				var stand := Sprite2D.new()
				stand.texture = preload("res://assets/map/brazier.png")
				stand.centered = false
				stand.offset = Vector2(-48, -120)
				spot.add_child(stand)
				bowl = Vector2(0, -68)
			elif _data.get("lit", false):
				spot.position.y += 1.0      # 장작 그림(소품)보다 앞에서 탑니다
				bowl = Vector2(0, -14)
			var fire := Flame.column(bowl, 21.0, 62.0)
			fire.power = 1.0
			spot.add_child(fire)
			_sorted.add_child(spot)
			if _data.get("lit", false):
				# 어두운 굴: 진짜 빛이 바닥과 벽, 지나가는 사람을 함께 비춥니다
				fire.lamp_power = 1.25
				fire.lamp = Flame.light(860.0, fire.lamp_power, Color("ff9a4a"))
				fire.lamp.position = Vector2(0, -20)
				spot.add_child(fire.lamp)
				_stands.append(spot.position)
				continue
			var area := Vector2(760, 560)
			var light := Flame.sheet(preload("res://assets/shaders/fire_glow.gdshader"), area, -area * 0.5)
			light.position = spot.position
			light.flicker = 0.07
			light._put("gain", pair[2] if pair.size() > 2 else 0.85)      # 셋째 칸은 둘레를 비추는 세기. 아직 해가 있는 맵에서는 옅게 적습니다
			_marks.add_child(light)
	for row: Array in _data.get("lamps", []):
		var lamp := Flame.light(row[2], row[3], Color(row[4]))
		lamp.position = Vector2(row[0], row[1])
		add_child(lamp)
		if _data.has("hot") and lamp.position.distance_to(_point(_data.hot[0]).lerp(_point(_data.hot[1]), 0.5)) < 60.0:
			_hot_lamps.append(lamp)


## 맵의 처음부터 다시 합니다. `-- --fight=2 --scene` 을 적으면 그 싸움 앞의 장면부터 봅니다.
func restart() -> void:
	passage.reopen()
	_seen.clear()
	_heard.clear()
	_camp = Vector2.INF
	daylight.reset()
	remarks.reset()
	coat.clear()
	gale.reset()
	if tracks:      # 아무도 밟지 않은 눈밭으로 돌아갑니다
		tracks.clear()
	begin(_first)
	if (_first > 0 or _jumped) and _first < _data.fights.size() and _data.fights[_first].has("retry"):
		hero.position = _point(_data.fights[_first].retry)
		_camera.position = hero.position
		if party.on():
			party.gather()
	passage.tale = {}
	if Passage.brought.is_empty():
		passage.outfit(hero)
	passage.unpack(hero, Save.opened.get("goods", Passage.brought))      # 이어하기로 막 열었으면 저장한 때의 짐입니다
	if _jumped:
		town.skip(_data.fights.slice(0, _first + 1).filter(func(rules: Dictionary) -> bool: return rules.has("after")).map(func(rules: Dictionary) -> String: return rules.after))
	if hearth:      # 이야기의 기록이 이제 되살아났습니다. 불과 문을 그때의 모습으로 놓습니다
		hearth.settle()
	if _data.has("wake"):
		ending.wake(_data.wake)
	if _data.has("lockup"):
		lockup.play(_data.lockup)
	if _data.has("plan"):
		plan.play(_data.plan)
	if _first > 0 and "--scene" in OS.get_cmdline_user_args():
		_come_back()
	if snowfight and Snowfight.asked() != "":
		snowfight.rehearse(Snowfight.asked())


## 쓰러진 싸움 앞에서 다시 합니다. 맵 json 의 싸움에 retry 자리가 있으면 거기서, 주운 물건을 그대로 들고 일어납니다.
func _retry() -> void:
	loot.refund()      # 빼앗긴 것과 바닥에 남은 것은 쓰러져도 잃지 않습니다
	var rules: Dictionary = _data.fights[fight] if fight < _data.fights.size() else {}
	if fighting and _lord() != null and not _lord().alive():
		hero.hp = Rules.HERO.hp
		hero.enter("idle")
		return
	if not rules.has("retry"):
		begin(fight)
		return
	var bag := hero.bag
	var arms := {"owned": hero.owned.duplicate(), "held": hero.drawn}      # 그 싸움을 시작할 때 든 무기부터 듭니다
	var left := _pickups.map(func(p: Pickup) -> Vector2: return p.position)
	hero.bag = Bag.new()
	var living := foes.filter(func(f: Bandit) -> bool: return f.alive()).map(func(f: Bandit) -> int: return f.number)
	var cleared := barricade.open
	begin(fight)
	if cleared:      # 이미 튼 길이 도로 막히지 않습니다
		barricade.burn_down()
	if loose(rules):
		for foe: Bandit in foes.duplicate():
			if not living.has(foe.number):      # 이미 쓰러뜨린 적은 다시 나오지 않습니다
				remove(foe)
	for id: String in Items.START:
		while bag.count(id) < Items.START[id]:
			bag.add(id)
	hero.bag = bag
	passage.unpack(hero, arms)
	_keep_items(left)
	hero.position = _point(rules.retry) if _camp == Vector2.INF else _camp
	_camera.position = hero.position
	if party.on():
		party.gather()
		romp.line_up()
	if rules.get("wild", false):      # 덤비던 무리의 곡에서 맵의 곡으로
		play_map_music()
	_come_back()      # 마지막 적과 함께 쓰러져 아직 보지 못했으면 여기서 봅니다


## index 번째 싸움의 처음으로 돌아갑니다. going_on 은 앞의 싸움을 막 이기고 그대로 이어지는 것입니다(항복한 적과 떨어진 무기를 치우지 않습니다).
func begin(index: int, going_on := false) -> void:
	stroll.stop()
	grasp.stop()
	comeback.stop()
	lockup.stop()
	plan.stop()
	kiln.stop()
	drama.stop()
	if snowfight:
		snowfight.stop()
	loot.refund()
	party.calm()
	_fallen = 0
	for foe in foes:
		foe.queue_free()
	foes.clear()
	for arrow in _arrows:
		arrow.queue_free()
	_arrows.clear()
	blaze.clear()
	flames.clear()
	scars.clear()
	_mend()
	romp.reset()
	for row: Array in _data.get("cracks", []):      # 앞의 싸움이 남긴 금
		scars.crack(Vector2(row[0], row[1]), Vector2(row[2], row[3]), row[4], false, true)
	fight = index
	fighting = false
	over = false
	_turn = null
	_pair = null
	_open = index > 0
	if _gate:
		_gate.visible = not _open
	hero.hp = Rules.HERO.hp
	hero.bag.reset()
	_lay_items()
	finds.reset()
	if smoke:
		smoke.reset(_data.get("cold", []))
	if homes:
		homes.reset()
	if _data.has("hour"):
		daylight.turn(_data.hour)
	ferry.reset()
	if not going_on:      # 앞의 싸움을 막 이긴 것이면, 함께 걷던 사람들과 카메라와 곡이 그대로 이어집니다
		town.reset()
		if mist:
			mist.reset()
	herd.reset()
	kiln.reset()
	drama.reset()
	if hearth:
		hearth.reset(going_on)
	hero.slide = Vector2.ZERO
	hero.safe = 0.5
	hero.facing = _point(_data.face).normalized() if index == 0 and _data.has("face") else Vector2.UP      # 맵 json 의 face 는 들어서서 갈 쪽입니다. 적지 않으면 북쪽을 봅니다
	hero.position = _point(_data.gate.at) if index > 0 and _data.has("gate") else _point(_data.start)
	hero.enter("idle")
	hero.staged = ""
	hero.burden = false
	hero.cool()
	Sound.soften(0.0)
	packed = not _data.has("pack")
	_asked = 0.0
	_pushing = 0.0
	_caught = -1.0
	_excused = 0
	_turn_wait = 0.0
	_rush_wait = 1.2
	if party.on():
		if not going_on:
			party.gather()
	elif guest and not (going_on and guest.following):      # 따라다니던 동행은 이긴 자리에 그대로 있습니다
		guest.place(Vector2(_data.guest[1], _data.guest[2]), Vector2.LEFT)
		guest.following = not _data.has("wake") and not _data.has("lead")
		guest.lead(_data.get("lead", []), _data.get("pace", Companion.LEAD))
	hero.owned.assign(_first_weapons())
	if _data.get("unarmed", false):
		_hold_sword(index > 0 and _data.fights[index].get("armed", false))
	else:
		hero.wield(hero.owned[0])
	hero.heat = _first_heat(index)      # 칼을 든 채 들어서도, 지닌 대검의 열은 처음의 것입니다
	if armed and guest:      # 싸우는 동안 동행은 물러나 있습니다
		guest.lead([])
		guest.place(_point(_data.fights[index].guest), Vector2.RIGHT)
	if _data.has("door"):
		set_door(false)
	_camera.position = hero.position
	lure.reset(self, _data.fights[index].get("lure", {}) if index < _data.fights.size() else {})
	if _data.get("barricade", {}).get("ice", false) and not barricade is Thaw:
		barricade = Thaw.new()
	barricade.reset(self, _data.get("barricade", {}))
	var list: Array = _data.fights[index].enemies if index < _data.fights.size() else []
	for i in list.size():
		var look: Dictionary = list[i][3] if list[i].size() > 3 and list[i][3] is Dictionary else {}
		var foe := join(list[i][0], Vector2(list[i][1], list[i][2]), look)
		if foe is FlailChief and _air == null:
			_make_air()
		if foe is Chief:
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--only="):
					(foe as Chief).only = arg.trim_prefix("--only=")
		foe.sneaky = _data.fights[index].get("sneak", false)
		foe.number = i
		foe.bout = index
		foe.group = look.get("pack", 0)
		if list[i].size() > 4:
			foe.group = list[i][3]
			foe.set_watch(list[i][4])
		foe.seat = TAU * i / maxf(list.size(), 1.0) + 0.6
		if not _seen.has(index) and _data.fights[index].get("scene", {}).has("sit"):
			foe.sit(_point(_data.fights[index].scene.sit[i]))
	tandem.refund()
	if not going_on:
		tandem.reset()
		_seat_beaten(index)
	ending.stop()
	cinema.stop()
	speech.clear()
	hud.title("", 0.0)
	if excuses() > 0 or party.on() or foes.any(func(f: Bandit) -> bool: return f.roams()):      # 들키거나 쫓는 순간에 화면이 멈칫하지 않게 미리 만들어 둡니다
		_chart()


## 앞의 싸움들에서 항복한 적을, 처음 섰던 자리에 앉혀 둡니다. 쓰러져 다시 하거나 껐다 켰을 때입니다.
func _seat_beaten(before: int) -> void:
	for i in mini(before, _data.fights.size()):
		if not gives_up(i):
			continue
		for row: Array in _data.fights[i].enemies:
			var foe := join(row[0], Vector2(row[1], row[2]), row[3] if row.size() > 3 and row[3] is Dictionary else {})
			foe.number = foes.size()
			foe.bout = i
			foe.sit_beaten(Vector2.DOWN)
			tandem.lay(foe)


## 동행을 부를 수 있고, 적이 죽지 않고 무기를 놓으며 항복하는 싸움인지(맵 json 의 싸움의 mate_strike).
func gives_up(index: int) -> bool:
	return index < _data.fights.size() and _data.fights[index].get("mate_strike", false)


## 그 싸움에 나오는 칼 든 적의 수.
func blades_in(index: int) -> int:
	return _data.fights[index].enemies.filter(func(row: Array) -> bool: return row[0] == "sword").size() if gives_up(index) else 0


## 맵 json 에 적힌 이름의 적. chief 는 대검을 든 우두머리, chief_flail 은 철퇴를 들고 돌아온 우두머리, slime 과 goblin_knife, goblin_sling 은 길에서 만나는 몬스터, brute 와 hornet, wolf 는 북쪽 길에서 넷이 함께 싸우는 괴물입니다. armour_ 로 시작하는 것은 얼어붙은 갑옷과 그 대장이고, ice_banner 는 대장이 꽂는 얼음 깃발입니다.
static func _new_foe(kind: String) -> Bandit:
	match kind:
		"chief":
			return Chief.new()
		"chief_flail":
			return FlailChief.new()
		"slime":
			return WildSlime.new()
		"goblin_knife", "goblin_sling":
			return Goblin.new()
		"brute":
			return Brute.new()
		"hornet":
			return Hornet.new()
		"wolf":
			return Wolf.new()
		"spider":
			return Spider.new()
		"spiderling":
			return Spiderling.new()
		"armour_shield", "armour_spear", "armour_bow":
			return Armour.new()
		"armour_chief":
			return ArmourChief.new()
		"ice_banner":
			return IceBanner.new()
		"bear":
			return Bear.new()
	return Bandit.new()


## 적 하나를 싸움에 세웁니다. 싸우는 도중에 늘어나는 적(갈라진 슬라임)도 이것으로 들어와, 싸움이 끝났는지 셀 때 함께 셉니다.
func join(kind: String, at: Vector2, look := {}) -> Bandit:
	var foe := _new_foe(kind)
	foe.position = at
	foe.adorn(look)
	_sorted.add_child(foe)
	foe.setup(self, kind)
	foes.append(foe)
	return foe


func _process(delta: float) -> void:
	var real := minf(delta, 1.0 / 30.0)
	var dt := real * coach.pace() * tandem.pace() * (snowfight.pace() if snowfight else 1.0)
	clock += dt
	var move := Controls.move()
	var aim := Vector2.ZERO
	if not Input.is_action_pressed("attack"):
		_swinging = false
	if _bot:
		move = _bot.call("think", dt)
	elif not cinema.busy and not passage.busy:
		if dialog.open:
			if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("roll"):
				dialog.press()
		elif snowfight and snowfight.on():      # 눈싸움에서는 공격 키가 눈뭉치입니다
			snowfight.listen(move, get_global_mouse_position() - hero.position if Controls.pointing else Vector2.ZERO)
		elif drama.beat != "":      # 장면의 말풍선을 넘깁니다
			if Input.is_action_just_pressed("attack"):
				drama.press()
		elif ferry.on():      # 나루터에는 싸움이 없어, 공격 키로 태우고 내리고 사슬을 풉니다
			if Input.is_action_just_pressed("attack"):
				ferry.press()
			elif not over and Input.is_action_just_pressed("roll"):
				hero.press("roll")
		elif town.hears():      # 마을에서는 공격 키로 말을 겁니다
			if Input.is_action_just_pressed("attack"):
				town.press()
			elif Input.is_action_just_pressed("skill_1"):
				town.stage.key("skill_1")
			elif Input.is_action_just_pressed("skill_2"):
				town.stage.key("skill_2")
			elif not over and not hero.burden and Input.is_action_just_pressed("roll"):
				hero.press("roll")
		elif over:
			if Input.is_action_just_pressed("attack"):
				grasp.press()
				kiln.press()
		elif hero.burden:
			pass      # 꾸러미를 안고는 걷기만 합니다
		elif Input.is_action_just_pressed("roll"):
			hero.press("roll")
		elif unarmed():
			pass      # 칼을 빼앗긴 맵에서는 공격하지 못합니다
		elif Input.is_action_just_pressed("skill_1"):
			hero.press("skill_1")
		elif Input.is_action_just_pressed("skill_2"):
			if romp.on():
				romp.press()
			elif not (town.on() and town.stage.key("skill_2")):      # 눈보라의 비탈처럼, 싸우지 않는 데서도 누구를 부를 수 있습니다
				tandem.press()
		elif Input.is_action_just_pressed("attack"):
			_swinging = true
			hero.press("attack")
		elif _swinging and Input.is_action_pressed("attack"):
			hero.hold_attack()
		if Input.is_action_just_pressed("hint"):
			ferry.hint()
			herd.hint()
		var idle := snowfight == null or not snowfight.on()      # 눈싸움 동안에는 무기도 가방도 만지지 않습니다
		if not over and idle and Input.is_action_just_pressed("swap"):
			hero.press("swap")
		for i in 2:
			if not over and idle and packed and Input.is_action_just_pressed("slot_%d" % (i + 1)):
				hero.use_quick(i)
		# 싸우다 잘못 누르지 않게, 끝난 화면에서만 듣습니다. 도중에는 멈춤 화면에서 고릅니다.
		if ending.beat == "title" and ending.last and Input.is_action_just_pressed("restart"):
			restart()
			return
		if Controls.pointing:
			aim = get_global_mouse_position() - (hero.position + Vector2(0, -60))
	elif cinema.busy and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("roll")):
		if dialog.open:
			dialog.press()
		else:
			cinema.skip()
	stroll.step(dt)
	if cinema.busy or passage.busy:
		move = stroll.move
	_effects.step(dt, 0.25 if _stop > 0.0 else 1.0)
	if _stop > 0.0:
		_stop -= real * coach.pace()
	elif hearth and hearth.frozen():      # 불이 꺼져 모두 얼어붙었습니다. 잠시 뒤에 그 싸움을 처음부터 다시 합니다
		if hearth.thaw(dt):
			_retry()
			return
	else:
		if snowfight and snowfight.on():
			move = snowfight.steer(move)
		hero.step(dt, move if not over else ending.walk, aim)
		_turn_wait -= dt
		_mind_rush(dt)
		_calm -= dt
		for foe: Bandit in foes.duplicate():
			if kiln.holds(foe):
				continue
			foe.step(dt)
			foe.smolder(dt)
		if not kiln.watching():
			_fly(dt)
		tandem.step(real, dt)
		party.step(dt)
		romp.step(dt)
		if snowfight:
			snowfight.step(dt)
		loot.step(dt)
		blaze.step(dt)
		flames.step(dt)
		barricade.step(dt)
		scars.step(dt)
		_keep_apart()
		_check()
		kiln.step(dt)
		drama.step(dt)
		if hearth:
			hearth.step(dt)
		if fight >= _data.fights.size() or loose(_data.fights[fight]):      # 몰래 지나가는 굴과 넓은 길은 적을 남기고 떠날 수 있습니다
			passage.step([] if ferry.shut() else _data.get("exits", []).filter(town.holds) if town.on() else _data.get("exits", []))
	if hearth and hearth.frozen():
		pass
	elif snowfight and snowfight.settling():
		pass
	elif party.on():
		for mate in party.mates:
			mate.step(dt)
	elif guest:
		guest.step(dt)
		lure.step(dt)
	gale.step(dt)
	_marks.queue_redraw()
	_follow(dt)
	if vista:
		vista.step(dt, shown())
	if breeze:
		breeze.step(dt, shown())
	if mist:
		mist.step(dt, shown())
	if mirror:
		mirror.step(dt, shown())
	daylight.step(dt)
	if homes:
		homes.step(dt)
	if smoke:
		smoke.step(dt, shown())
	if host:
		host.step(dt)
	if breath:
		breath.step(dt, shown())
	coat.step(dt)
	if tracks:
		tracks.step(dt)
	remarks.step(dt)
	_see_through(real)
	_pick_up()
	_smoulder(dt)
	_mind_edges(dt, move)
	finds.step(dt)
	ferry.step(dt)
	town.step(dt)
	herd.step(dt)
	coach.step(real)
	speech.step(real)
	_cue_tunes()
	if not hero.alive():
		_drop += dt
		if _drop > 1.8:
			_drop = 0.0
			_retry()
	elif _caught >= 0.0:
		if _caught < BUSTED and _caught + dt >= BUSTED:
			hud.title("잡혔습니다", 0.7)
		_caught += dt
		if _caught > CAUGHT:
			_retry()


## 잠긴 문(맵 json 의 door: 닫힌 문의 소품 shut, 열린 문의 소품과 자리 ajar, 트이는 길 gap)을 열거나 닫습니다.
func set_door(open: bool) -> void:
	var door: Dictionary = _data.door
	if _ajar == null:
		_ajar = Prop.new()
		_ajar.setup(door.ajar[0], Vector2(door.ajar[1], door.ajar[2]), false)
		_sorted.add_child(_ajar)
		props.append(_ajar)
		_patched = false
	_ajar.visible = open
	for prop in props:
		if prop.kind == door.shut:
			prop.visible = not open
	var one := map_size / Vector2(_walk.get_size())
	var from := Vector2i(Vector2(door.gap[0], door.gap[1]) / one)
	_walk.set_bit_rect(Rect2i(from, Vector2i(Vector2(door.gap[2], door.gap[3]) / one) - from), open)


## 걸을 자리의 네모를 트거나(open) 막습니다. 길 찾기의 칸도 함께 바꿉니다.
func bar(area: Rect2, open: bool) -> void:
	var one := map_size / Vector2(_walk.get_size())
	var from := Vector2i(area.position / one)
	_walk.set_bit_rect(Rect2i(from, Vector2i(area.end / one) - from), open)
	regrid(area)


## 문이 닫히거나 물건이 없어졌을 때, 그 네모의 칸만 다시 살핍니다. 온 맵을 다시 만들면 화면이 멈칫합니다.
func regrid(area: Rect2) -> void:
	if _grid == null:
		return
	var from := Vector2i(area.position / CELL)
	_fill(Rect2i(from, Vector2i(area.end / CELL) - from + Vector2i.ONE).intersection(_grid.region))


## 두 자리 사이를 곧장 걸어갈 수 있는지(걸을 자리의 그림만 봅니다. 소품은 settle 이 밀어냅니다).
func open_line(from: Vector2, to: Vector2) -> bool:
	if _walk == null:
		return true
	var one := map_size / Vector2(_walk.get_size())
	var steps := maxi(int(from.distance_to(to) / 8.0), 1)
	for i in steps + 1:
		var spot := Vector2i(from.lerp(to, float(i) / steps) / one)
		if not Rect2i(Vector2i.ZERO, _walk.get_size()).has_point(spot) or not _walk.get_bitv(spot):
			return false
	return true


## 이 맵을 시작할 때 지닌 무기. 맵 json 의 unarmed 는 맨손, great 는 대검을 든 채 이어지는 맵입니다. 길을 지나왔으면 들고 온 것으로 바뀝니다(passage.gd).
## `-- --both` 는 어느 맵에서나 칼과 대검을 모두 지닌 채 바꿔 들어 보는 인자입니다.
func _first_weapons() -> Array:
	if _data.get("unarmed", false):
		return []
	if "--both" in OS.get_cmdline_user_args():
		return ["great", "sword"]
	return ["great" if _data.get("great", false) or "--great" in OS.get_cmdline_user_args() else "sword"]


## 칼을 빼앗겨 맨손인 맵인지(맵 json 의 unarmed).
func unarmed() -> bool:
	return _data.get("unarmed", false) and not armed


## 바닥의 달아오른 대검을 들거나(on) 다시 내려놓습니다. 바닥의 빛과 불티도 함께 사라집니다.
func _hold_sword(on: bool) -> void:
	armed = on
	if on:
		hero.own("great")
		if "--both" in OS.get_cmdline_user_args():
			hero.own("sword")
		hero.wield_great()
	else:
		hero.go_bare()
	for prop in props:
		if prop.kind == SWORD_PROP:
			prop.visible = not on
	for lamp in _hot_lamps:
		lamp.visible = not on


func take_sword() -> void:
	_hold_sword(true)
	hero.heat = _first_heat(fight + 1)


## 그 싸움을 시작할 때의 대검의 열. 바닥에서 막 집은 대검은 다 달아 있습니다(맵 json 의 싸움의 heat).
func _first_heat(index: int) -> float:
	return _data.fights[index].get("heat", Rules.HEAT.start) if index < _data.fights.size() else Rules.HEAT.start


## 지금 싸움의 대검을 쥐는 장면(맵 json 의 grasp).
func grasp_rules() -> Dictionary:
	return _data.fights[fight].grasp


## 대검을 쥔 자리에서 보초들과 그대로 싸웁니다. 다음 싸움(armed)의 것으로 이어지고, 쓰러지면 그 싸움의 처음부터 다시 합니다.
func stand_and_fight() -> void:
	fight += 1
	over = false
	hero.safe = 1.0
	Sound.soften(0.0)
	for foe in foes:
		foe.sneaky = false
		foe.fooled = 0.0
		foe.noticed = 0.0
		foe.awake = true
	fighting = true
	_turn_wait = 0.9
	guest.lead([])
	guest.dash(_point(_data.fights[fight].guest), Rules.HERO.speed)
	play_fight_music()


## 이 싸움 앞에 우두머리가 돌아오는 장면이 있고 아직 보지 않았으면 틉니다.
func _come_back() -> bool:
	var rules: Dictionary = _data.fights[fight] if fight < _data.fights.size() else {}
	if not rules.has("comeback") or _seen.has(fight) or not hero.alive():
		return false
	_seen[fight] = true
	comeback.play(chief() as FlailChief, rules.comeback)
	return true


## 돌아온 우두머리와 마주 선 자리에서 그대로 싸웁니다. 동행은 shout 를 외치며 쇠공이 닿지 않는 자리로 물러납니다.
func face_again(shout: String) -> void:
	over = false
	hero.safe = 1.0
	Sound.soften(0.0)
	chief().awake = true
	guest.dash(_point(_data.fights[fight].guest), 380.0)
	speech.say(guest, shout, 0.55, 3.2)      # 말풍선이 주인공을 가리지 않을 만큼 물러난 뒤에 외칩니다


## 문이 열려 있는지.
func door_open() -> bool:
	return _ajar != null and _ajar.visible


## 주인공과 깨어 있는 적, 함께 싸우는 동행을 가리는 물건을 비치게 합니다. 숨어 있는 적은 비추지 않습니다.
func _see_through(dt: float) -> void:
	var bodies: Array[Vector2] = [hero.position]
	if party.on():
		for mate in party.mates:
			if mate.fights():
				bodies.append(mate.position)
	elif guest != null and guest.fights():
		bodies.append(guest.position)
	for foe in foes:
		if foe.awake and foe.alive() and not foe is Bear and (mist == null or mist.seen(foe.position) > 0.4):      # 안개에 묻힌 적은 물건 뒤에 있어도 비추지 않습니다. 곰은 바위보다 커서 가려지지 않습니다
			bodies.append(foe.position)
	var veils: Array[Prop] = []      # 눈싸움에서는 누가 나무 뒤에 있든 비칩니다
	if snowfight:
		veils = snowfight.veils()
		snowfight.show_through(bodies, dt)
	var crowd := Rect2(bodies[0], Vector2.ZERO)      # 바깥의 맵에는 물건이 수백 개라, 사람들이 모인 자리에서 먼 물건까지 사람마다 묻지 않습니다
	for body in bodies:
		crowd = crowd.expand(body)
	for prop in props:
		var clear := prop.beside(crowd) and bodies.any(prop.hides) or prop in veils
		if clear or prop.veiled:
			prop.fade(clear, dt)


## 맵 json 의 items 를 땅에 놓습니다.
func _lay_items() -> void:
	for pickup in _pickups:
		pickup.queue_free()
	_pickups.clear()
	for row: Array in _data.get("items", []):
		var pickup := Pickup.new()
		pickup.setup(row[0], Vector2(row[1], row[2]))
		_sorted.add_child(pickup)
		_pickups.append(pickup)
	if _data.has("pack"):
		var pack := Pickup.new()
		pack.setup("pack", _point(_data.pack.at))
		_sorted.add_child(pack)
		_pickups.append(pack)


## left 에 없는 자리의 물건은 이미 주운 것이므로 다시 놓지 않습니다.
func _keep_items(left: Array) -> void:
	for pickup: Pickup in _pickups.duplicate():
		if not left.has(pickup.position):
			_pickups.erase(pickup)
			pickup.queue_free()


func _pick_up() -> void:
	for pickup: Pickup in _pickups.duplicate():
		if pickup.id == "pack":
			if hero.alive() and not over and Rules.span(pickup.position - hero.position) < Pickup.NEAR:
				packed = true
				hud.notice("icon_bag", "가방을 챙겼습니다")
				hud.pressed("bag")
				Sound.play("potion", -9.0)
				_pickups.erase(pickup)
				pickup.queue_free()
			continue
		if hero.alive() and Rules.span(pickup.position - hero.position) < Pickup.NEAR and hero.bag.add(pickup.id):
			hud.toast(pickup.id, 1)
			coach.found()
			Sound.play("potion", -9.0)
			_pickups.erase(pickup)
			pickup.queue_free()


## 바닥에서 식고 있는 대검(맵 json 의 hot: 칼날의 두 끝)에서 불티가 오릅니다.
func _smoulder(dt: float) -> void:
	if not _data.has("hot") or armed:
		return
	_ember -= dt
	while _ember < 0.0:
		_ember += EMBER
		ember(_point(_data.hot[0]).lerp(_point(_data.hot[1]), randf()))


## 가방을 챙기지 않고 떠나려 하거나(맵 json 의 pack) 가면 안 되는 길로 가려 하면(barred 의 줄마다) 더 가지 못하고, 그래도 그쪽으로 걸으면 까닭을 말합니다. move 는 지금 걸어가려는 쪽입니다.
## 앞장서 걷던 동행은, 줄에 fetch 가 있으면 곁으로 돌아와 따라다닙니다. 없으면 선 자리에서 말만 합니다.
func _mind_edges(dt: float, move: Vector2) -> void:
	_asked -= dt
	if over:
		return
	var rules: Array = [finds.hold(), ferry.hold()].filter(func(rule: Dictionary) -> bool: return not rule.is_empty()) + _data.get("barred", [])
	if not packed and _data.has("pack"):
		rules.append(_data.pack)
	var faced: Array = rules.filter(_pushes.bind(move))
	_pushing = 0.0 if faced.is_empty() else _pushing + dt
	for rule: Dictionary in rules:
		if _hold_back(rule) and guest and rule.get("fetch", false):
			guest.fetch()
	if _pushing >= PUSHING and _asked <= 0.0 and not remarks.talking():
		_say_why(faced[0])


## 막는 자리의 바로 앞에서 그쪽으로 걸어가려 하는지. 구르거나 떠밀리거나 휘두르다 닿은 것은 아닙니다.
func _pushes(rule: Dictionary, move: Vector2) -> bool:
	var off := hero.position - Vector2(rule.edge[0], rule.edge[1])
	return hero.state == "idle" and off.length() < rule.edge[2] + 10.0 and move.dot(off) < -0.5 * off.length()


## 주인공을 rule.edge([x, y, 반지름]) 밖으로 세웁니다. 막았으면 true. 길의 끝 바로 바깥에 적은 줄(굴의 어귀)은 닿지 않으므로, 세우지 않고 말만 하게 됩니다.
func _hold_back(rule: Dictionary) -> bool:
	var edge: Array = rule.edge
	var off := hero.position - Vector2(edge[0], edge[1])
	if off.length() >= edge[2]:
		return false
	var out := off.normalized() if off != Vector2.ZERO else Vector2.RIGHT
	for more in [0.0, 4.0, 8.0]:      # 벽 곁에서는 걸을 수 있는 칸(4px)에 맞추다 조금 안으로 들어올 수 있어, 그만큼 더 밀어냅니다
		hero.position = settle(Vector2(edge[0], edge[1]) + out * (edge[2] + more))
		if hero.position.distance_to(Vector2(edge[0], edge[1])) > edge[2] - 1.0:
			break
	return true


## 막는 까닭을 말합니다: 동행이 rule.ask 를, 동행이 없거나 ask 가 없으면 주인공이 rule.alone 을 속으로. 싸우는 중이면 적의 몸짓을 가리지 않게 옆으로 비켜 놓입니다.
func _say_why(rule: Dictionary) -> void:
	var who: Node2D = guest if guest and rule.has("ask") else hero
	var why: String = rule.ask if who == guest else rule.get("alone", "")
	if why != "":
		_asked = 3.2
		speech.say(who, why, 0.01, 2.2, "", _closest_foe())


## 주인공에게 가장 가까운 적. 없으면 null.
func _closest_foe() -> Bandit:
	var best: Bandit = null
	for foe in foes:
		if best == null or Rules.span(foe.position - hero.position) < Rules.span(best.position - hero.position):
			best = foe
	return best


## 주인공을 따라갈 때 카메라가 볼 자리.
func _hero_view() -> Vector2:
	var aside := Vector2(_gaze.x, _gaze.y)
	if ferry.on():
		return ferry.view()
	if town.on():
		return town.view() + aside
	return hero.position + Vector2(0, -50) + hero.facing * 26.0 + aside


## 둘러보는 자리(맵 json 의 gaze: [[x, y, 너비, 높이, 옆으로, 아래로, 크기], ...]). 주인공이 그 안에 서 있는 동안 카메라가 그만큼 비켜 보고, 크기만큼 물러나거나 다가갑니다.
## 고운 못이나 내려다보이는 골짜기처럼, 발밑보다 앞을 보여 주고 싶은 자리에 적습니다. 싸우는 동안과, 이야기가 카메라의 자리를 정해 둔 동안에는 비켜 보지 않습니다.
func _look_around(dt: float) -> void:
	var want := Vector3(0.0, 0.0, 1.0)
	if not fighting and not town.framed():
		for row: Array in _data.get("gaze", []):
			if Rect2(row[0], row[1], row[2], row[3]).has_point(hero.position):
				want = Vector3(row[4], row[5], row[6])
				break
	if gale.breathing() and not fighting and not town.framed():      # 눈보라 속에서는 갈 쪽을 더 멀리 보고, 숨을 따라 조금씩 밀리고 끌립니다
		var off := gale.gaze()
		want = Vector3(want.x + off.x, want.y + off.y, lerpf(want.z, FARTHEST / _roam, off.z))
	if hearth and hearth.busy():      # 화로와 들어오는 갑옷이 함께 보이게 물러납니다
		want.z = FARTHEST / _roam
	if romp.on():      # 곰을 어디로 몰지 둘레의 바위가 함께 보이게 물러납니다
		want.z = FARTHEST / _roam
	if snowfight and snowfight.on():      # 넷이 모두 보이게 물러나고, 마지막 판의 우스개에는 다가갑니다
		want.z = FARTHEST / _roam * snowfight.closer()
	_gaze = _gaze.lerp(want, 1.0 - exp(-GAZE * dt))


func _follow(dt: float) -> void:
	_look_around(dt)
	var look := _hero_view()
	var quick := 7.0
	var boss := _looming()
	if boss != null:
		look = _fit_both(look, boss)
	if hearth and hearth.watched():
		look = hearth.view(look)
	if snowfight and snowfight.on():
		look = snowfight.view(look)
	elif snowfight and snowfight.settling():
		look = _camera.position
	if ending.look != Vector2.ZERO:
		look = ending.look
		quick = 2.6
	_camera.position = _camera.position.lerp(look, 1.0 - exp(-quick * dt))
	if cinema.busy:
		_camera.position = cinema.eye
	_camera.zoom = Vector2.ONE * _fit(_step_back(dt) * (cinema.zoom if cinema.busy else ending.zoom))
	_shake = maxf(0.0, _shake - dt * (12.0 + _shake * 5.0))
	_camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake


## 지금 물러나 있을 정도. 장면이 시작되면 천천히 다가가고, 조작이 돌아오면 다시 물러납니다. 화면이 다 어두운 동안에는 바로 옮깁니다.
func _step_back(dt: float) -> float:
	var free := drama.afar or not (over or cinema.busy or ending.look != Vector2.ZERO)
	_loose = lerpf(_loose, float(free), 1.0 if ending.covered() or passage.dark() else 1.0 - exp(-LEAN * dt))
	return lerpf(AWAY, maxf(_roam * _gaze.z, minf(FARTHEST, _roam)), _loose)


## 멀리서도 치는 큰 적(철퇴를 든 우두머리, 바위를 던지는 큰 괴물). 싸우는 동안 카메라가 주인공과 함께 담습니다. 없으면 null.
func _looming() -> Bandit:
	if fighting:
		for foe in foes:
			if (foe is FlailChief or foe is Brute or foe is Spider or foe is Bear) and foe.alive():
				return foe
	return null


## 멀리서 싸우는 우두머리와 주인공이 함께 보이는 카메라의 자리. 둘 다 이미 보이면 그대로 둡니다.
## 우두머리가 위쪽에 있으면 화면 위의 체력 막대에 머리가 가리지 않을 만큼 올립니다. 둘 다 담지 못할 만큼 멀면 주인공이 먼저입니다.
## 곰과는 훨씬 물러나서 싸우므로(_look_around) 위아래로 더 멀어져도 함께 담습니다. 바위 뒤에 숨어서도 하품하는 얼굴이 보입니다. 안내 창이 떠 있는 동안에는 주인공이 그 창에 가리지 않을 만큼만 내려갑니다.
func _fit_both(look: Vector2, boss: Bandit) -> Vector2:
	var wide := boss is Bear
	look = look.clamp(boss.position - Vector2(430.0, 400.0 if wide else 310.0), boss.position + Vector2(430.0, 92.0))
	return look.clamp(hero.position - Vector2(480.0, 400.0 if wide and coach.now == "" else 285.0), hero.position + Vector2(480.0, 260.0 if wide else 190.0))


func _check() -> void:
	if over or cinema.busy or fight >= _data.fights.size():
		return
	if _data.fights[fight].get("sneak", false):
		_check_sneak()
		return
	if _data.fights[fight].get("wild", false):
		_check_wild()
		return
	var living := (foes.any(func(f: Bandit) -> bool: return f.alive() and f.counts()) or party.coming() or (hearth != null and hearth.coming())) and not (hearth != null and hearth.past())
	var nobody := foes.is_empty() and _fallen == 0      # 적이 없는 싸움(장면만 있는 자리)인지. 터진 슬라임은 바로 치워지므로 쓰러진 적이 있었는지도 봅니다
	if not fighting and (living or nobody):      # 시작하기도 전에 모두 쓰러뜨렸으면 이긴 것으로 보고 아래로 넘어갑니다
		_present(_data.fights[fight])
		if cinema.busy or over:      # 비추는 동안에는 가까이 있어도 싸움을 시작하지 않습니다
			return
		if living and _begins(_data.fights[fight]):
			fighting = true
			if _data.fights[fight].has("hearth"):      # 불을 지키는 밤에는 물결마다 그 자리에서 다시 합니다. 지나온 쉼터로 돌아가지 않습니다
				_camp = Vector2.INF
			for foe in foes:
				foe.awake = not foe.away
			_shout(_data.fights[fight])
			play_fight_music()
			if fight == 1 and _gate:
				_open = false
				_gate.visible = true
				Sound.play("gate", -3.0)
		return
	if living or (_lord() != null and not hero.alive()):      # 우두머리와 함께 쓰러졌으면, 일어난 뒤(_retry)에 이긴 것으로 이어집니다
		return
	fighting = false
	for foe in foes:
		if foe.alive():      # 끼어든 구경꾼은 하던 짓을 멈추고 훔친 것을 흘립니다
			foe.calm()
	loot.collect()      # 바닥에 남은 것은 모두 주인공에게 돌아옵니다
	if fight + 1 < _data.fights.size():
		var kept := [hero.position, hero.hp, hero.bag, hero.state, hero.t, hero.stage, _camera.position, hero.facing, hero.heat, hero.ablaze]
		var arms := {"owned": hero.owned.duplicate(), "held": hero.held}
		var mate := guest.position if guest else Vector2.ZERO
		var dying := foes.duplicate()
		var left := _pickups.map(func(p: Pickup) -> Vector2: return p.position)
		var cleared := barricade.open
		foes.clear()
		hero.bag = Bag.new()       # 가방은 다음 싸움으로 그대로 들고 갑니다
		begin(fight + 1, true)
		if cleared:
			barricade.burn_down()
		_keep_items(left)
		if chief() != null and _data.fights[fight].get("reveal", false):
			chief().veil()
			ending.reveal(chief(), _data.fights[fight].get("talk", []))
		elif chief() != null:
			chief().appear()
		_calm = CALM
		foes.append_array(dying)
		hero.position = kept[0]
		hero.hp = kept[1]
		hero.bag = kept[2]
		hero.state = kept[3]
		hero.t = kept[4]
		hero.stage = kept[5]
		_camera.position = kept[6]
		hero.facing = kept[7]
		hero.heat = kept[8]        # 대검의 열과 남은 불도 식지 않고 이어집니다
		hero.ablaze = kept[9]
		passage.unpack(hero, arms)
		if armed and guest:
			guest.place(mate, Vector2.RIGHT)
		if _come_back():
			return
		if _data.fights[fight].has("entrance"):      # 우두머리가 나타나는 연출의 곡
			play_tune(_data.fights[fight].entrance, 0.2)
		elif not _data.has("gate"):      # 다음 싸움이 시작될 때까지는 맵의 곡으로 돌아갑니다
			play_map_music()
		if armed and guest:      # 물러나 있을 자리까지 달려갑니다
			guest.dash(_point(_data.fights[fight].guest), Rules.HERO.speed)
		if not drama.on() and hearth == null:
			Sound.play("gate")
	elif not _data.has("gate"):
		var beaten: Dictionary = _data.fights[fight]
		fight += 1       # 끝 장면이 없는 맵은 이긴 뒤에도 그대로 돌아다닙니다
		if chief() != null:
			_chief_down(beaten)
		if beaten.has("defeat"):      # 이어지는 장면이 곡과 동행을 맡습니다
			return
		play_map_music()
		if armed and guest:
			guest.fetch()
	else:
		over = true
		ending.play()


## 싸움이 시작될 때인지. 깨어날 자리(wake_y, wake_near)가 적혀 있지 않은 싸움은 앞의 장면에서 그대로 이어지는 것이라,
## 쓰러져 다시 하거나 그 싸움부터 해 볼 때에도 기다리지 않고 바로 시작합니다.
func _begins(rules: Dictionary) -> bool:
	if town.waits(rules):      # 이 싸움은 앞의 장면이 끝나야 시작합니다(town.gd)
		return false
	if not rules.has("wake_y") and not rules.has("wake_near"):
		_turn_wait = 0.9
		return true
	if rules.get("scene", {}).has("act") and not _seen.has(fight):      # 앞의 장면을 보기 전에는, 베지 않는 한 시작하지 않습니다
		return foes.any(func(f: Bandit) -> bool: return f.awake and f.alive())
	return (hero.position.y < rules.get("wake_y", -INF) or foes.any(func(f: Bandit) -> bool: return f.awake and f.alive())
			or (_calm <= 0.0 and Rules.span(hero.position - foes[0].position) < rules.get("wake_near", -INF)))


## 이 싸움의 우두머리. 없으면 null.
func chief() -> Chief:
	for foe in foes:
		if foe is Chief:
			return foe
	return null


## 쓰러져도 치우지 않고 무릎을 꿇은 채 남는 적: 우두머리나, 깃발을 멘 대장이나, 잠든 곰. 없으면 null. 함께 쓰러졌으면 진 것으로 하지 않습니다.
func _lord() -> Bandit:
	for foe in foes:
		if foe is Chief or foe is ArmourChief or foe is Bear:
			return foe
	return null


## 화면 위에 체력 막대를 보일 적: 우두머리나 깃발을 멘 대장이나, 깨어난 큰 괴물과 거미와 곰. 없으면 null.
func big_foe() -> Bandit:
	for foe in foes:
		if foe is Chief or foe is ArmourChief or ((foe is Brute or foe is Spider or foe is Bear) and foe.awake):
			return foe
	return null


## 우두머리가 무릎을 꿇었습니다. 이어지는 장면은 맵 json 의 싸움에 적습니다: overpower(압도하는 연출. ending.gd), defeat(가두는 장면. lockup.gd).
func _chief_down(rules: Dictionary) -> void:
	_stop = 0.45
	_shake = maxf(_shake, 14.0)
	blaze.clear()
	flames.clear()
	if rules.has("overpower"):
		scars.clear()
		ending.overpower(chief(), rules.overpower)
	elif rules.has("defeat"):
		lockup.take(chief(), rules.defeat)


## 몰래 지나가는 굴. 들킨 무리만 덤비고, 다른 무리는 제 눈으로 볼 때까지 모릅니다.
func _check_sneak() -> void:
	if _data.fights[fight].get("caught", false):      # 맨손으로 숨어 가는 굴. 들키면 싸우지 않고 끝납니다
		for foe in foes:
			if foe.awake and foe.alive():
				_be_caught(foe)
				return
		return
	for foe in foes:
		if foe.awake and foe.alive():
			for other in foes:
				if other.group == foe.group:
					other.awake = true
	fighting = foes.any(func(f: Bandit) -> bool: return f.awake and f.alive())
	if not foes.any(func(f: Bandit) -> bool: return f.alive()):
		fight += 1
	if fighting or not hero.alive():
		return
	for pair: Array in _data.get("camps", []):
		if Rules.span(hero.position - _point(pair)) < 150.0:
			_camp = _point(pair)


## 넓은 길의 몬스터들. 무리마다 따로 삽니다: 다가간 무리만 덤비고, 멀리 달아나면 그만 쫓으며, 쓰러뜨린 무리는 다시 나오지 않습니다.
## 갈림길이 있는 맵에서 어느 길로 가도 만나고, 다 쓰러뜨리지 않아도 지나갈 수 있습니다. 무리의 번호는 적의 겉모습에 적습니다({"pack": 2}).
func _check_wild() -> void:
	if not hero.alive():
		return
	var up := {}      # 덤비고 있거나 이제 덤빌 무리
	for foe in foes:
		if foe.alive() and (foe.awake or (Rules.span(hero.position - foe.position) < Rules.WILD.near and open_line(hero.position, foe.position))):
			up[foe.group] = true
	for foe in foes:
		if up.has(foe.group) and not foe.awake:
			foe.awake = true
	for pack: int in up.keys():
		_call_out(pack)
		var mates: Array[Bandit] = foes.filter(func(f: Bandit) -> bool: return f.group == pack and f.alive())
		if not _chased.has(pack) or mates.any(func(f: Bandit) -> bool: return Rules.span(hero.position - f.position) < Rules.WILD.far):
			_chased[pack] = clock
		elif clock - _chased[pack] > Rules.WILD.lose:      # 이 무리는 놓쳤습니다. 빼앗긴 것은 돌아옵니다
			for foe in mates:
				foe.calm()
			loot.take_back(mates)
			_chased.erase(pack)
			up.erase(pack)
	if not up.is_empty() and not fighting:
		fighting = true
		play_fight_music()
	elif up.is_empty():
		if fighting:
			loot.collect()      # 바닥에 남은 것은 모두 주인공에게 돌아옵니다
			_lull()
		if not foes.any(func(f: Bandit) -> bool: return f.alive()):
			fight += 1
			return
	if not fighting:
		for pair: Array in _data.get("camps", []):
			if Rules.span(hero.position - _point(pair)) < 150.0:
				_camp = _point(pair)


## 넓은 길을 걷는 중인지.
func wild() -> bool:
	return fight < _data.fights.size() and _data.fights[fight].get("wild", false)


## 쫓기며 문으로 달아납니다. 빼앗긴 것은 모두 돌아오고, 화면이 어두워지는 sec 초 동안에는 맞지 않습니다.
func slip_away(sec: float) -> void:
	if fighting:
		loot.refund()
		hero.safe = maxf(hero.safe, sec + 0.5)


## 덤비던 무리가 없어졌습니다. 맵의 곡으로 돌아가고 다시 걷습니다.
func _lull() -> void:
	fighting = false
	play_map_music()


## 무리가 처음 덤빕니다. 적이 외치고(맵 json 의 싸움의 lines 가운데 그 무리의 것), 동행이 그 무리를 두고 한마디 합니다(remarks 의 cue 가 pack0, pack1, ...).
func _call_out(pack: int) -> void:
	if _heard.has(Vector2i(fight, pack)):
		return
	_heard[Vector2i(fight, pack)] = true
	for line: Array in _data.fights[fight].get("lines", []):
		for foe in foes:
			if foe.number == line[0] and foe.group == pack and foe.alive():
				speech.say(foe, line[1], line[2])
	remarks.cue("pack%d" % pack)
	_turn_wait = maxf(_turn_wait, 0.9)


## 무리마다 따로 벌어지는 싸움인지(몰래 지나가는 굴 sneak, 넓은 길 wild). 적을 남기고 떠날 수 있고, 쓰러뜨린 적은 다시 해도 나오지 않습니다.
static func loose(rules: Dictionary) -> bool:
	return rules.get("sneak", false) or rules.get("wild", false)


## 그 차례의 싸움을 이겼는지. 넓은 길에서는 그 번호의 무리를 모두 쓰러뜨렸는지입니다.
func won(index: int) -> bool:
	if index < 0 or fight >= _data.fights.size():
		return true
	if _data.fights[fight].get("wild", false):
		return not foes.any(func(f: Bandit) -> bool: return f.group == index and f.alive())
	return fight > index


## 맨손으로 foe 에게 들켰습니다. 정해진 횟수까지는 동행이 둘러대 주고, 그 뒤에는 잡혀서 어귀에서 다시 합니다(기획서 4.7 의 4번).
func _be_caught(foe: Bandit) -> void:
	hero.slide = Vector2.ZERO
	hero.enter("idle")
	hero.facing = (foe.position - hero.position).normalized()
	foe.facing = -hero.facing
	if excuses_left() > 0:
		var lines: Array = _data.fights[fight].excuses[_excused]
		_excused += 1
		for other in foes:
			other.awake = false
			other.noticed = 0.0
		cinema.vouch(foe, lines, _camera.position)
		return
	_caught = 0.0
	over = true
	_turn_wait = INF            # 둘러서기만 하고 베지 않습니다
	for other in foes:
		if other.group == foe.group:
			other.awake = true
	if _data.fights[fight].has("busted"):
		speech.say(foe, _data.fights[fight].busted, 0.45, CAUGHT)


## 동행이 앞으로 둘러대 줄 수 있는 횟수. 둘러대 주는 맵이 아니면 0 입니다.
func excuses_left() -> int:
	return excuses() - _excused


func excuses() -> int:
	return _data.fights[fight].get("excuses", []).size() if guest and fight < _data.fights.size() else 0


## 보초가 변명에 넘어갔습니다. 같은 무리가 잠깐 눈감아 주는 동안 숨을 곳을 찾습니다.
func vouched(foe: Bandit) -> void:
	for other in foes:
		if other.group == foe.group:
			other.fool(Rules.EXCUSE.fooled)
	guest.resume()
	hud.notice("plate_reed", "리드의 변명이 %d번 남았습니다" % excuses_left() if excuses_left() > 0 else "리드의 변명이 바닥났습니다")


## 동행이 끼어들 자리. 주인공의 곁에서 보초 쪽에 가깝고, 보초의 몸과 겹치지 않는 곳입니다.
func beside_hero(foe: Bandit) -> Vector2:
	var best := hero.position
	var least := INF
	for i in 16:
		var at := hero.position + Rules.screen(Vector2.from_angle(TAU * i / 16.0)) * float(Rules.EXCUSE.beside)
		if settle(at).distance_to(at) > 2.0 or at.distance_to(foe.position) < 62.0:
			continue
		# 앞이나 뒤에 서면 두 사람이 겹쳐 보이므로 옆자리를 먼저 고릅니다
		var worth := at.distance_to(foe.position) + 130.0 * (1.0 - absf(cos(TAU * i / 16.0)))
		if worth < least:
			least = worth
			best = at
	return best


## 두 자리 사이에 벽도 물건도 없는지. 길을 찾는 칸으로 보아, 물건이 많은 바깥의 맵에서도 가볍습니다.
func free_line(from: Vector2, to: Vector2) -> bool:
	_chart()
	var steps := maxi(int(from.distance_to(to) / (CELL * 0.5)), 1)
	for i in steps + 1:
		var cell := Vector2i(from.lerp(to, float(i) / steps) / CELL)
		if not _grid.region.has_point(cell) or (_grid.is_point_solid(cell) and i > 2):      # 선 자리의 칸은 물건에 닿아 있을 수 있습니다
			return false
	return true


## from 에서 way 로 걸어갈 수 있는 거리. clear_way 와 달리 낮은 물건에도 막힙니다.
func walk_way(from: Vector2, way: Vector2, reach: float) -> float:
	if _walk == null:
		return reach
	_chart()
	var d := float(CELL)
	while d < reach:
		var cell := Vector2i((from + way * d) / CELL)
		if not _grid.region.has_point(cell) or _grid.is_point_solid(cell):
			return d
		d += CELL * 0.5
	return reach


## from 에서 to 까지 벽과 물건과 보초를 돌아가는 길. 마지막 점은 to 입니다. shun 을 주면 그 둘레 room(바닥에서 잰 거리)도 되도록 돌아갑니다.
func way_to(from: Vector2, to: Vector2, shun := Vector2.INF, room := 0.0) -> Array[Vector2]:
	_chart()
	var out: Array[Vector2] = []
	var heavy: Array[Vector2i] = []
	if shun != Vector2.INF:
		var near := Rect2i(Vector2i((shun - Vector2(room, room)) / CELL), Vector2i.ONE * (int(room * 2.0 / CELL) + 1)).intersection(_grid.region)
		for y in range(near.position.y, near.end.y):
			for x in range(near.position.x, near.end.x):
				if Rules.span(_grid.get_point_position(Vector2i(x, y)) - shun) < room:
					heavy.append(Vector2i(x, y))
					_grid.set_point_weight_scale(Vector2i(x, y), 12.0)
	out.assign(_grid.get_point_path(_open_cell(from), _open_cell(to), true))
	for cell in heavy:
		_grid.set_point_weight_scale(cell, 1.0)
	if not out.is_empty():
		out.remove_at(0)      # 지금 선 칸의 가운데로 되돌아가지 않습니다
	out.append(to)
	return out


## 물건이 놓이거나 없어졌다고 알립니다. 다음에 길을 찾기 앞서, 달라진 물건의 둘레만 다시 살핍니다.
## 칸을 버려(_grid = null) 온 맵을 다시 만들게 해도 결과는 같습니다. 그러나 넓은 맵에서는 그 한 장이 11~20ms 길어져, 싸움이 막 시작되거나 이긴 순간에 화면이 멈칫합니다.
func refit() -> void:
	_shifted = true


## 길 찾기의 칸을 지금의 맵에 맞춰 둡니다. 칸을 쓰기 앞서 늘 부릅니다.
func _chart() -> void:
	if _grid == null:
		_make_grid()
	elif _shifted:
		_shifted = false
		var was := _barred
		_barred = _barring()
		if was[0] != _barred[0]:      # 보초가 선 자리는 온 맵을 만들 때만 막습니다
			_make_grid()
			return
		for id: int in was.merged(_barred):
			if was.get(id, Rect2()) != _barred.get(id, Rect2()):
				for area: Rect2 in [was.get(id, Rect2()), _barred.get(id, Rect2())]:
					if area.has_area():
						regrid(area)


## 지금 길을 막고 있는 것: 물건의 번호마다 그 둘레의 네모, 0 에는 보초들이 선 자리.
func _barring() -> Dictionary:
	var out := {0: _posted().map(func(foe: Bandit) -> Vector2: return foe.position)}
	for prop in props:
		if not prop.broken and prop.radius > 0.0:
			out[prop.get_instance_id()] = Rect2(prop.position, Vector2.ZERO).grow(prop.radius + 14.0)
	return out


## 막힌 자리로 치는 적. 싸우며 돌아다니는 적은 막힌 자리가 아닙니다.
func _posted() -> Array[Bandit]:
	return foes.filter(func(foe: Bandit) -> bool: return not foe.roams() and not gives_up(foe.bout))


func _make_grid() -> void:
	_shifted = false
	_barred = _barring()
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i(map_size / CELL))
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2(CELL, CELL) * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_fill(_grid.region)
	for foe in _posted():
		_block(foe.position, 48.0, func(at: Vector2) -> bool: return Rules.span(at - foe.position) < 48.0)


## cells 안의 칸을 걸을 자리대로 트거나 막습니다.
func _fill(cells: Rect2i) -> void:
	var one := map_size / Vector2(_walk.get_size())
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			var cell := Vector2i(x, y)
			_grid.set_point_solid(cell, not _walk.get_bitv(Vector2i(_grid.get_point_position(cell) / one)))
	# 물건과 화로는 저마다 둘레의 칸만 막습니다. 바깥의 맵에는 물건이 700개라, 칸마다 모두 살피면 화면이 1초 가까이 멈춥니다
	var area := Rect2(cells.position * CELL, cells.size * CELL)
	for prop in props:
		if not prop.broken and prop.radius > 0.0 and area.grow(prop.radius + 14.0).has_point(prop.position):
			_block(prop.position, prop.radius + 14.0, func(at: Vector2) -> bool: return prop.push_out(at, 14.0).distance_to(at) > 1.0)
	for bank: SnowBank in snowfight.all_banks() if snowfight else []:
		_block(bank.position, bank.half + 14.0, func(at: Vector2) -> bool: return bank.push_out(at, 14.0).distance_to(at) > 1.0)
	for stand in _stands:
		_block(stand, 44.0, func(at: Vector2) -> bool:
			var off := Rules.ground(at - stand)
			return off == Vector2.ZERO or Rules.screen(off.normalized() * maxf(44.0 - off.length(), 0.0)).length() > 1.0)


## middle 의 둘레 far 안에서 blocked 인 칸을 막습니다.
func _block(middle: Vector2, far: float, blocked: Callable) -> void:
	var from := Vector2i((middle - Vector2(far, far)) / CELL)
	var to := Vector2i((middle + Vector2(far, far)) / CELL)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var cell := Vector2i(x, y)
			if _grid.region.has_point(cell) and not _grid.is_point_solid(cell) and blocked.call(_grid.get_point_position(cell)):
				_grid.set_point_solid(cell)


## at 에서 가장 가까운 빈 칸.
func _open_cell(at: Vector2) -> Vector2i:
	var here := Vector2i(at / CELL).clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)
	var best := here
	var least := INF
	for y in range(-4, 5):
		for x in range(-4, 5):
			var cell := here + Vector2i(x, y)
			if _grid.region.has_point(cell) and not _grid.is_point_solid(cell) and _grid.get_point_position(cell).distance_to(at) < least:
				least = _grid.get_point_position(cell).distance_to(at)
				best = cell
	return best


## 싸움에 scene 이 있으면, 주인공이 그 자리에 처음 다가갈 때 카메라가 적을 비추고 돌아옵니다.
func _present(rules: Dictionary) -> void:
	if not rules.has("scene") or _seen.has(fight) or foes.is_empty() or _calm > 0.0:      # 앞의 싸움이 끝난 여운이 가신 뒤에 비춥니다
		return
	if rules.scene.has("in"):      # 넓은 들에서는 점이 아니라 네모([x, y, 너비, 높이])에 들어설 때입니다. 가장자리에 붙어 지나가도 놓치지 않습니다
		var box: Array = rules.scene.in
		if not Rect2(box[0], box[1], box[2], box[3]).has_point(hero.position):
			return
	elif Rules.span(hero.position - _point(rules.scene.from)) > rules.scene.near:
		return
	_seen[fight] = true
	hero.enter("idle")
	hero._want = ""
	hero.slide = Vector2.ZERO
	if rules.scene.has("act"):
		if drama.on():
			drama.play(rules.scene)
		else:
			kiln.play(rules.scene)
		return
	if rules.scene.has("chat"):
		cinema.overhear(rules.scene, _camera.position, _hero_view())
		return
	cinema.show_foes(_camera.position, _point(rules.scene.look), _hero_view())


## 맵 json 에 적은 곡([이름, 음량 dB, 되돌아갈 초])으로 sec 초에 걸쳐 바꿉니다. 비어 있으면 지금의 곡 그대로입니다.
func play_tune(tune: Array, sec: float) -> void:
	if not tune.is_empty():
		Sound.music(tune[0], tune[1], tune[2], sec, tune[4] if tune.size() > 4 else 0.0)


## 싸움에 따로 정한 곡(맵 json 의 싸움의 music)이 있으면 그 곡으로 바꿉니다.
func play_fight_music() -> void:
	play_tune(_data.fights[fight].get("music", []), 0.8)


## 이번 싸움과 다음 싸움의 곡을 뒤에서 미리 읽어 둡니다. 싸움이 시작되는 순간에 읽으면 그 한 장이 10ms 넘게 길어집니다.
func _cue_tunes() -> void:
	if _cued != fight:
		_cued = fight
		_cues.clear()
		for bout: Dictionary in _data.fights.slice(fight, fight + 2):
			if bout.has("music"):
				_cues.append(bout.music[0])
	while not _cues.is_empty() and Sound.prepare(_cues[0]):
		_cues.pop_front()


## 맵의 곡으로 돌아갑니다.
func play_map_music() -> void:
	play_tune(_data.get("music", []), 4.0)


## 적이 주인공을 처음 알아차리며 외칩니다. 그동안은 둘러서기만 하고, 외침이 끝날 즈음 덤빕니다.
func _shout(rules: Dictionary) -> void:
	if not rules.has("lines") or _heard.has(fight):
		return
	_heard[fight] = true
	for line: Array in rules.lines:
		speech.say(foes[line[0]], line[1], line[2])
	_turn_wait = 1.1


# --- 시야 ---

## from 에서 way(화면의 방향, 길이는 바닥의 1)로 벽에 막히지 않고 볼 수 있는 거리.
func clear_way(from: Vector2, way: Vector2, reach: float) -> float:
	return _march(_view, from, way, reach)


## 쇠공이 from 에서 way 로 날아갈 수 있는 거리. 부서지는 짐은 뚫고 지나갑니다.
func throw_way(from: Vector2, way: Vector2, reach: float) -> float:
	return _march(_air, from, way, reach)


func _march(map: BitMap, from: Vector2, way: Vector2, reach: float) -> float:
	if map == null:
		return reach
	var one := map_size / Vector2(map.get_size())
	var whole := Rect2i(Vector2i.ZERO, map.get_size())
	var d := 20.0
	while d < reach:
		var spot := Vector2i((from + way * d) / one)
		if not whole.has_point(spot) or not map.get_bitv(spot):
			return d
		d += 6.0
	return reach


## 바닥에 그린 부채꼴과 똑같은 자리를 봅니다.
func sees(foe: Bandit, at: Vector2) -> bool:
	var to := Rules.ground(at - foe.position)
	var d := to.length()
	if d > Rules.SIGHT.reach or absf(wrapf(to.angle() - foe.gaze, -PI, PI)) > deg_to_rad(Rules.SIGHT.arc * 0.5):
		return false
	return d <= clear_way(foe.position, (at - foe.position) / maxf(d, 1.0), Rules.SIGHT.reach)


## 동료가 쓰러지는 모습을 보았는지.
func sees_fallen(foe: Bandit) -> bool:
	return foes.any(func(f: Bandit) -> bool: return f != foe and not f.alive() and sees(foe, f.position))


func _make_view() -> void:
	if _walk == null:
		return
	_view = _walk.duplicate()
	for prop in props:
		if prop.cover and not prop.broken:
			_shut(_view, prop.position, Vector2(prop.radius, prop.radius * Prop.FLAT))


func _make_air() -> void:
	if _walk == null:
		return
	_air = _walk.duplicate()
	for prop in props:
		if prop.radius > 0.0 and not prop.breaks:
			_shut(_air, prop.position, Vector2(prop.radius, prop.radius * Prop.FLAT))
	for stand in _stands:
		_shut(_air, stand, Vector2(44.0, 44.0 * Rules.SQUASH))


## map 에서 at 둘레의 타원(반지름 size)을 막습니다.
func _shut(map: BitMap, at: Vector2, size: Vector2) -> void:
	var one := map_size / Vector2(map.get_size())
	var r := size / one
	var middle := at / one
	for y in range(int(middle.y - r.y), int(middle.y + r.y) + 1):
		for x in range(int(middle.x - r.x), int(middle.x + r.x) + 1):
			if ((Vector2(x, y) + Vector2(0.5, 0.5) - middle) / r).length() <= 1.0 and Rect2i(Vector2i.ZERO, map.get_size()).has_point(Vector2i(x, y)):
				map.set_bit(x, y, false)


## 시야에 오래 머물렀거나 쓰러진 동료를 보아 들켰습니다. 같은 무리가 모두 깨어납니다.
func spotted(foe: Bandit) -> void:
	speech.say(foe, "!")
	Sound.play("warn", -2.0)
	_turn_wait = Rules.SIGHT.startle


# --- 자리 ---

## 걸을 수 있는 자리로 고칩니다. 밖이면 가장 가까운 가장자리로 옮겨, 벽을 따라 미끄러집니다.
## 걸을 자리는 4px 칸이고 벽에 막히면 칸의 가운데로 되돌리므로, 한 장에 2px 도 가지 못하면(1초에 120장) 비켜선 만큼이 지워져 모서리에서 제자리걸음을 합니다.
## close 를 켜면 칸의 가운데가 아니라 그 칸에서 가장 가까운 점으로 되돌려, 조금씩 비켜서도 미끄러집니다. 스스로 길을 찾아 걷는 동행이 씁니다.
## 걸을 자리가 그림의 끝까지 칠해진 길(앞 맵에서 들어온 길)에서도 맵 밖으로는 나가지 않습니다. 걷기, 구르기, 밀려나기가 모두 여기를 지납니다.
func settle(at: Vector2, close := false) -> Vector2:
	for prop: Prop in _near(at):
		at = prop.push_out(at, 14.0)
	if snowfight:
		at = snowfight.skirt(at, 14.0)
	for stand in _stands:
		var off := Rules.ground(at - stand)
		if off.length() < 44.0:
			off = off.normalized() * 44.0 if off != Vector2.ZERO else Vector2(0, 44)
			at = stand + Vector2(off.x, off.y * Rules.SQUASH)
	if _walk:
		return _on_path(at.clamp(land().position, land().end), close)
	var best := at
	var least := INF
	for id: String in zones:
		if id == "passage" and not _open:
			continue
		var points: PackedVector2Array = zones[id]
		if Geometry2D.is_point_in_polygon(at, points):
			return at
		for i in points.size():
			var near := Geometry2D.get_closest_point_to_segment(at, points[i], points[(i + 1) % points.size()])
			var d := near.distance_squared_to(at)
			if d < least:
				least = d
				best = near
	return best


## 사람이 갈 수 있는 네모. 맵의 끝에서 SHORE 만큼 안쪽입니다.
func land() -> Rect2:
	return Rect2(Vector2.ZERO, map_size).grow(-SHORE)


## at 에 선 몸이 부딪힐 수 있는 물건들. 바깥의 맵에는 물건이 700개라, 스무 명이 걸음마다 모두 살피면 화면이 느려집니다.
## 밀려난 자리에서 다시 부딪히는 이웃까지 들어가도록 REACH 만큼 넉넉히 적습니다.
func _near(at: Vector2) -> Array:
	if not _patched:
		_patched = true
		_patches.clear()
		for prop in props:
			if prop.radius <= 0.0:
				continue
			var far := Vector2.ONE * (prop.radius + REACH)
			var from := Vector2i(((prop.position - far) / PATCH).floor())
			var to := Vector2i(((prop.position + far) / PATCH).floor())
			for y in range(from.y, to.y + 1):
				for x in range(from.x, to.x + 1):
					_patches.get_or_add(Vector2i(x, y), []).append(prop)
	return _patches.get(Vector2i((at / PATCH).floor()), [])


## 그림에서 걸을 수 있는 가장 가까운 자리.
func _on_path(at: Vector2, close := false) -> Vector2:
	var size := Vector2(_walk.get_size())
	var one := map_size / size
	var here := (at / one).clamp(Vector2.ZERO, size - Vector2.ONE)
	if _walk.get_bitv(Vector2i(here)):
		return at
	for r in range(1, 40):
		var best := Vector2.ZERO
		var least := INF
		for i in r * 8:
			var spot := here + Vector2.from_angle(TAU * i / (r * 8.0)) * r
			if spot.x < 0.0 or spot.y < 0.0 or spot.x >= size.x or spot.y >= size.y or not _walk.get_bitv(Vector2i(spot)):
				continue
			var middle := (Vector2(Vector2i(spot)) + Vector2(0.5, 0.5)) * one
			if close:
				middle = at.clamp(middle - one * 0.49, middle + one * 0.49)
			if middle.distance_squared_to(at) < least:
				least = middle.distance_squared_to(at)
				best = middle
		if least < INF:
			return best
	return hero.position


func apart(me: Bandit) -> Vector2:
	var out := Vector2.ZERO
	for foe in foes:
		if foe != me and not foe.away and (foe.alive() or foe.state == "yield"):
			var gap := me.position - foe.position
			var d := gap.length()
			if d > 0.1 and d < 90.0:
				out += gap / d * (1.0 - d / 90.0)
	return out


## 서 있는 몸끼리 겹치지 않게 밉니다. 구르는 동안에는 적 사이를 빠져나갑니다.
func _keep_apart() -> void:
	for foe in foes:
		if foe.beaten() and hero.state != "roll":      # 주저앉아 떠는 적은 밀리지 않습니다. 주인공이 비켜 갑니다
			var off := hero.position - foe.position
			if off.length() < 34.0 and off != Vector2.ZERO:
				hero.position = settle(hero.position + off.normalized() * (34.0 - off.length()))
		if not foe.alive() or foe.away or foe.state in ["flung", "lie"] or foe.overhead():      # 뛰어오른 우두머리는 머리 위를 지나갑니다
			continue
		if hero.state != "roll":
			var gap := foe.position - hero.position
			var need := hero.radius + foe.girth(gap)
			if gap.length() < need and gap != Vector2.ZERO:
				if not foe.awake or foe.solid:      # 모르고 서 있는 적과 큰 몸은 밀리지 않습니다. 주인공이 비켜납니다
					hero.position = settle(hero.position - gap.normalized() * (need - gap.length()))
					continue
				foe.position = settle(foe.position + gap.normalized() * minf(need - gap.length(), foe.budge))


# --- 때리고 맞기 ---

## 보는 쪽에서 조금 벗어난 가까운 적 쪽으로 방향을 맞춰 줍니다.
## 벨 방향. 가까운 적이 있으면 그쪽, 없으면 toward 그대로입니다. firm 은 사람이 방향키나 마우스로 쪽을 정했는지입니다.
func assist(from: Vector2, toward: Vector2, firm: bool, reach: float) -> Vector2:
	var best := toward
	var least := INF
	for foe in foes:
		if not foe.can_be_hit():
			continue
		var to := foe.position - from
		var d := Rules.span(to)
		if d > reach or d < 1.0 or d > clear_way(from, to / d, reach):
			continue
		var off := absf(Rules.ground(toward).angle_to(Rules.ground(to)))
		if firm and off > deg_to_rad(Rules.ASSIST.limit):
			continue
		var cost: float = d + off * (Rules.ASSIST.firm if firm else Rules.ASSIST.loose) - (Rules.CALL.draw if foe.dizzy() > 0.0 else 0.0)
		if cost < least:
			least = cost
			best = to.normalized()
	for at in drama.targets():      # 벨 수 있는 물건(고치)도 적처럼 고릅니다. 쪽을 정하지 않았으면 적을 조금 먼저 봅니다
		var to := at - from
		var d := Rules.span(to)
		var off := absf(Rules.ground(toward).angle_to(Rules.ground(to)))
		if d > reach or d < 1.0 or (firm and off > deg_to_rad(Rules.ASSIST.limit)):
			continue
		var cost: float = d + (off * Rules.ASSIST.firm if firm else off * Rules.ASSIST.loose + Rules.ASSIST.thing)
		if cost < least:
			least = cost
			best = to.normalized()
	return best


func lunge_room(from: Vector2, facing: Vector2, wish: float) -> float:
	var room := wish
	for foe in foes:
		if foe.can_be_hit() and Rules.in_arc(from, facing, foe.position, foe.radius, wish + 60.0, 50.0):
			room = minf(room, maxf(0.0, from.distance_to(foe.position) - 42.0 - foe.radius))
	for at in drama.targets():      # 매달린 것을 지나쳐 가지 않습니다
		if Rules.in_arc(from, facing, at, 20.0, wish + 60.0, 60.0):
			room = minf(room, maxf(0.0, from.distance_to(at) - 62.0))
	return room


func hero_strike(rules: Dictionary) -> void:
	var slam: bool = rules.get("heavy", false)
	var heavy: bool = slam or rules.get("fling", false)
	var hits := 0
	var ambush := false
	var clean := false      # 휘청이던 적의 무기를 쳐냈습니다
	var burning := hero.ablaze > 0.0 and hero.has_fire()      # 불은 대검으로 벤 것에만 붙습니다
	var tone := ""      # 맞은 몸이 내는 소리
	for foe: Bandit in foes.duplicate():
		if not foe.can_be_hit() or not Rules.in_arc(hero.position, hero.facing, foe.position, foe.radius, rules.reach, rules.arc):
			continue
		var way := (foe.position - hero.position).normalized()
		if way == Vector2.ZERO:
			way = hero.facing
		var unaware := foe.ambushable()
		foe.wound = "hot" if hero.has_fire() else "cut"
		if unaware:
			ambush = true
			foe.take(foe.hp, way, maxf(rules.push, Rules.AMBUSH.push), true)
		elif foe.dizzy() > 0.0:
			clean = true
			tandem.knock(foe, way, rules.push, true, heavy)
		else:
			foe.take(rules.damage, way, rules.push, heavy)
		foe.spatter(way, 26 if unaware else (22 if heavy else 9), 1.6 if unaware else (1.5 if heavy else 1.0))
		tone = foe.thud(heavy)
		if burning:
			foe.catch_fire(Rules.HERO_FIRE.cling)
			_flying_embers(foe.position + Vector2(0, -foe.core), way, 12)
		hits += 1
	if hits > 0:
		hero.warm(minf(Rules.HEAT.most, hits * float(Rules.HEAT.heavy if slam else Rules.HEAT.hit)))
		_stop = maxf(rules.stop, Rules.AMBUSH.stop if ambush else 0.0)
		_shake = maxf(_shake, maxf(rules.shake, Rules.AMBUSH.shake if ambush else 0.0))
		Sound.play(tone if tone != "" else ("hit_heavy" if slam or ambush else rules.get("sound_hit", "hit")))
	if clean:
		tandem.savor()
	if slam:
		if rules.has("sound_land"):
			Sound.play(rules.sound_land)
		var struck := hero.position + hero.facing * 70.0
		if rules.has("crack"):
			# 금은 칼끝이 박힌 자리에서 판정의 끝까지 갈라집니다
			struck = hero.position + Rules.screen(Rules.ground(hero.facing).normalized()) * (rules.reach - rules.crack)
		struck = barricade.stop(struck)
		_effects.slam(struck)
		_effects.dust(struck, 14)
		if rules.has("crack"):
			scars.crack(struck, hero.facing, rules.crack, burning)
		_shake = maxf(_shake, 4.0)
	barricade.struck(rules, burning)
	finds.struck(rules)
	herd.struck(rules)
	kiln.struck(rules)
	drama.struck(rules, burning)
	if hearth:
		hearth.struck(rules)
	party.webs.cut(hero.position, hero.facing, rules.reach, rules.arc)
	if burning:
		_leave_fire(rules.get("fire", ""))


## 불타는 대검이 지나간 자리에 불을 남깁니다. 모양은 단마다 다릅니다(Rules.GREATSWORD 의 fire).
func _leave_fire(shape: String) -> void:
	var fire: Dictionary = Rules.HERO_FIRE
	match shape:
		"arc", "back":
			flames.crescent(hero.position, hero.facing, fire.arc, shape == "back")
			Sound.play("fire_rush", -10.0)
		"ring":
			flames.ring(hero.position, fire.arc_at)
			Sound.play("fire_rush", -9.0)
		"line":
			flames.line(hero.position, hero.facing)
			Sound.play("fire_rush", -1.0)


## 다 달아오른 대검의 불이 터집니다. 둘레의 적이 데고 밀려나며, 이제부터 잠깐 동안 불타는 대검으로 싸웁니다.
func hero_release() -> void:
	var heat: Dictionary = Rules.HEAT
	for foe: Bandit in foes.duplicate():
		if not foe.can_be_hit() or Rules.span(foe.position - hero.position) > heat.reach + foe.radius:
			continue
		var way := (foe.position - hero.position).normalized() if foe.position != hero.position else hero.facing
		foe.wound = "fire"
		if foe.dizzy() > 0.0:
			tandem.knock(foe, way, heat.push, true, true)
			tandem.savor()
		else:
			foe.take(heat.damage, way, heat.push, true)
		foe.catch_fire(Rules.HERO_FIRE.cling)
		_flying_embers(foe.position + Vector2(0, -foe.core), way, 12)
	flare()
	barricade.scorched()
	finds.struck({"reach": heat.reach, "arc": 360.0})
	herd.struck({"reach": heat.reach, "arc": 360.0})
	kiln.struck({"reach": heat.reach, "arc": 360.0})
	drama.struck({"reach": heat.reach, "arc": 360.0}, true)
	party.webs.burn(hero.position, heat.reach)
	if hearth:
		hearth.released(hero.position)


## 치켜든 대검에서 불이 터지는 모습. 아무도 다치지 않아 연출(comeback.gd)에서도 씁니다.
func flare() -> void:
	var heat: Dictionary = Rules.HEAT
	_stop = maxf(_stop, heat.stop)
	_shake = maxf(_shake, heat.shake)
	ending.burst(hero.position, heat.reach / 270.0, true)
	_effects.dust(hero.position, 14)
	for i in 30:
		var out := Vector2.from_angle(TAU * i / 30.0)
		ember(hero.position + Vector2(out.x, out.y * Rules.SQUASH) * 30.0, Vector2(out.x, out.y * Rules.SQUASH) * randf_range(120.0, 420.0))
	Sound.play("fire_burst", 0.0, 0.03)


## 바닥의 불을 밟거나 뻗어 가는 불길에 휩싸인 적이 한 번 크게 뎁니다. 작은 적은 움찔하고, 우두머리는 다치기만 합니다.
func scorch(foe: Bandit, damage: float, way: Vector2) -> void:
	way = way.normalized() if way != Vector2.ZERO else hero.facing
	foe.wound = "fire"
	if foe.solid:
		foe.sear(damage)
	else:
		foe.take(damage, way, 60.0, false)
	_flying_embers(foe.position + Vector2(0, -50), way, 14)
	_flying_embers(foe.position + Vector2(0, -30), Vector2.UP, 10)
	Sound.play("singe", -1.0)


func _flying_embers(at: Vector2, way: Vector2, count: int) -> void:
	for i in count:
		ember(at + Vector2(randf_range(-16, 16), randf_range(-24, 24)), way.rotated(randf_range(-0.8, 0.8)) * randf_range(60.0, 320.0))


## 크게 맞을수록(damage) 화면이 더 오래 멈추고 더 흔들립니다. 정말 맞았으면(구르거나 막 맞은 뒤가 아니면) true.
func hero_hit(damage: float, way: Vector2, push := 46.0) -> bool:
	if not hero.take(damage, way, push):
		return false
	_stop = 0.06 if damage < 20.0 else 0.1
	_shake = maxf(_shake, 7.0 if damage < 20.0 else 11.0)
	hud.hurt()
	return true


## at 둘레 radius(바닥의 px) 안의 부서지는 물건(Prop.breaks)을 모두 부숩니다. way 는 때린 것이 가던 쪽(화면)이고 조각이 그쪽으로 더 날립니다.
## 하나라도 부쉈으면 true. 매 프레임 불러도 됩니다.
func smash(at: Vector2, radius: float, way: Vector2) -> bool:
	var hit := false
	var opened := false
	for prop in props:
		if not prop.breaks or prop.broken or Rules.span(prop.position - at) > radius + prop.radius:
			continue
		hit = true
		opened = opened or prop.cover
		prop.set_broken(true)
		_effects.shatter(prop, way, self)
		for i in 5:
			_effects.dust(prop.position + Vector2((i - 2) * prop.radius * 0.45, -prop.radius * randf_range(0.0, 0.9)), 7)
	if opened:
		_make_view()      # 숨을 수 있던 자리가 트입니다
	if hit:
		Sound.play("crate_smash" if Sound.has("crate_smash") else "fall")
	return hit


## 부서진 물건을 모두 되돌립니다.
func _mend() -> void:
	_effects.sweep()
	var broken := props.filter(func(p: Prop) -> bool: return p.broken)
	for prop: Prop in broken:
		prop.set_broken(false)
	if not broken.is_empty():
		_make_view()
		_grid = null      # 부서진 동안 만든 길 찾기의 칸은 버립니다


## 날아가는 적이 다른 적에 부딪히면 그 적도 넘어집니다. 한 번 날 때 한 사람은 한 번만 부딪힙니다.
func domino(flung: Bandit, bumped: Dictionary) -> void:
	if flung.slide.length() < 240.0:
		return
	for foe: Bandit in foes.duplicate():
		if foe == flung or bumped.has(foe) or not foe.can_be_hit() or foe.state == "flung":
			continue
		if Rules.span(foe.position - flung.position) < foe.radius + flung.radius + 16.0:
			bumped[foe] = true
			foe.wound = "bump"
			foe.take(Rules.DOMINO.damage, flung.slide, Rules.DOMINO.push, true)
			foe.spatter(flung.slide, 10, 1.0)
			_stop = maxf(_stop, 0.05)
			_shake = maxf(_shake, 6.0)
			Sound.play("hit", -2.0)


func shoot(foe: Bandit, way: Vector2) -> void:
	launch(Arrow.new(), foe, way)
	Sound.play("bow_shot", -2.0)


## foe 가 쏜 것(화살, 돌멩이)을 way 쪽으로 날려 보냅니다. 빠르기와 피해는 날아가는 것(Arrow)에 있습니다.
func launch(arrow: Arrow, foe: Bandit, way: Vector2) -> void:
	arrow.by = foe
	arrow.way = way
	arrow.position = foe.position + way * 30.0
	_sorted.add_child(arrow)
	_arrows.append(arrow)


func _fly(dt: float) -> void:
	for arrow: Arrow in _arrows.duplicate():
		arrow.position += arrow.way * arrow.speed * dt
		arrow.over -= arrow.speed * dt
		if arrow.turned(self):
			continue
		var gone := arrow.over <= 0.0 and settle(arrow.position) != arrow.position
		if Rules.span(arrow.position - hero.position) < hero.radius + 8.0 and hero.safe <= 0.0 and hero.alive() and not arrow.spent(self):
			hero_hit(arrow.damage, arrow.way)
			arrow.hit(self, true)
			gone = true
		elif gone or arrow.bumps(self):
			arrow.hit(self, false)
			gone = true
		if gone:
			_arrows.erase(arrow)
			arrow.queue_free()


## 날아오는 화살과 돌멩이가 주인공에게 닿기까지의 시간들. 비켜 가는 것은 세지 않습니다.
func shots_due() -> Array[float]:
	var out: Array[float] = []
	for arrow in _arrows:
		if not arrow.spent(self) and Rules.in_lane(arrow.position, arrow.way, hero.position, hero.radius + 30.0, 0.0, 1000.0, 16.0):
			out.append(Rules.span(hero.position - arrow.position) / arrow.speed)
	return out


## 칼 든 도적과 단검 든 고블린은 한 번에 한 명씩만 덤빕니다. 싸움에 pincer(확률)가 적혀 있으면 이따금 맞은편의 한 명이 짝이 되어 함께 덤빕니다.
func my_turn(foe: Bandit) -> bool:
	if _spent(_pair):
		_pair = null
	if _turn != null and _spent(_turn):
		_turn = _pair      # 짝이 남아 있으면 그대로 이어서 덤빕니다
		_pair = null
		if _turn == null:
			_turn_wait = Rules.TURN_GAP
	if _turn == null and _turn_wait <= 0.0:
		var least := INF
		for other in foes:
			if _ready_to_turn(other):
				var d := Rules.span(other.position - hero.position) + (400.0 if other.rested < 1.2 else 0.0)
				if d < least:
					least = d
					_turn = other
		_paired = 0.0
		if _turn != null and fight < _data.fights.size() and randf() < _data.fights[fight].get("pincer", 0.0):
			_pair = _across(_turn)
			if _pair != null and not _heard.has("pincer%d" % fight):      # 처음 한 번은 외치며 덤벼, 옆으로 굴러야 하는 것을 알립니다
				_heard["pincer%d" % fight] = true
				speech.say(_pair, PINCER_CRY, 0.0, 1.2)
	return foe != null and (_turn == foe or _pair == foe)


## 차례를 쥐었던 적이 이제 그 차례를 다 쓴 것인지.
func _spent(foe: Variant) -> bool:
	return foe == null or not is_instance_valid(foe) or not foe.alive() or not foe.keeps_turn()


func _ready_to_turn(foe: Bandit) -> bool:
	return foe.queues() and foe.awake and not foe.away and foe.alive() and foe.state == "idle" and foe.errand.is_empty()


## 차례와 상관없이, 떨어져 있던 졸개 하나가 이따금 단번에 달려듭니다(Rules.RUSH). 싸움의 rush 는 그 사이의 초이고, 적혀 있지 않으면 달려들지 않습니다.
func _mind_rush(dt: float) -> void:
	var every: float = _data.fights[fight].get("rush", 0.0) if fight < _data.fights.size() else 0.0
	if every <= 0.0 or not fighting or not hero.alive():
		return
	_rush_wait -= dt
	if _rush_wait > 0.0:
		return
	var ready := foes.filter(func(foe: Bandit) -> bool:
		var d := Rules.span(foe.position - hero.position)
		return foe.kind == "sword" and _ready_to_turn(foe) and d >= Rules.RUSH.near and d <= Rules.RUSH.far and free_line(foe.position, hero.position))
	var idle := ready.filter(func(foe: Bandit) -> bool: return foe != _turn and foe != _pair)      # 지금 덤비러 오는 적보다, 곁에서 맴돌던 적이 먼저입니다
	if not idle.is_empty():
		ready = idle
	if ready.is_empty():
		_rush_wait = 0.2
		return
	ready[randi() % ready.size()].rush()
	_rush_wait = every * randf_range(0.8, 1.25)


## foe 의 맞은편에 있는 적. 충분히 벌어진 적이 없으면 null.
func _across(foe: Bandit) -> Bandit:
	var best: Bandit
	var most := deg_to_rad(Rules.PINCER.apart)
	var mine := Rules.ground(foe.position - hero.position)
	for other in foes:
		if other == foe or not _ready_to_turn(other) or Rules.span(other.position - hero.position) > 320.0:
			continue
		var turn := absf(mine.angle_to(Rules.ground(other.position - hero.position)))
		if turn > most:
			most = turn
			best = other
	return best


## 덤비던 foe 가 칼이 닿는 거리에 왔습니다. 이제 휘둘러도 되는지. 짝이 있으면 둘이 다 왔을 때 함께 휘두르고, 짝이 너무 늦으면 혼자 휘두릅니다.
func set_to(foe: Bandit) -> bool:
	var mate := _pair if foe == _turn else _turn
	if _pair == null or mate == null or mate.state != "idle" or Rules.span(mate.position - hero.position) <= mate.rules.start + 6.0:
		return true
	_paired += get_process_delta_time()
	return _paired > Rules.PINCER.wait


## 남은 적이 sec 초 동안 덤비지도 쏘지도 못하고 둘러서 있기만 합니다. 이미 휘두르거나 활을 당기기 시작한 적은 끝까지 합니다.
func daunt(sec: float) -> void:
	_turn_wait = maxf(_turn_wait, sec)
	_rush_wait = maxf(_rush_wait, sec)
	for foe in foes:
		if foe.kind == "bow" and foe.alive() and foe.state == "idle":
			foe._wait = maxf(foe._wait, sec)
	if _turn != null and _turn.state == "idle":
		_turn = null
		_pair = null


func turn_used() -> void:
	_turn_wait = Rules.TURN_GAP


func remove(foe: Bandit) -> void:
	_fallen += 0 if foe.alive() else 1
	foes.erase(foe)
	foe.queue_free()


## 지금 카메라의 자리.
func view() -> Vector2:
	return _camera.position


## 화면의 가운데에 보이는 맵의 자리. 카메라가 맵의 가장자리에서 멈춘 것까지 셉니다.
func eye() -> Vector2:
	return shown().get_center()


## 지금 화면에 보이는 맵의 자리. 화면의 넓이로 셈하는 것(안개와 꽃잎, 화면 밖에서 달려오는 사람)은 모두 이것을 봅니다.
func shown() -> Rect2:
	var room := get_viewport_rect().size / _camera.zoom
	return Rect2((_camera.position - room * 0.5).clamp(Vector2.ZERO, (map_size - room).max(Vector2.ZERO)), room)


## 장면에 적은 크기 size 가 실제로 화면에서 되는 크기.
## 대화 창의 높이처럼 화면에서 잰 길이를 맵의 길이로 바꿀 때는 size 가 아니라 이것으로 나눕니다.
func scale_at(size: float) -> float:
	return _fit(size * AWAY)


## 맵이 화면보다 작아 보일 만큼은 물러나지 않게 합니다.
func _fit(size: float) -> float:
	var least := get_viewport_rect().size / map_size
	return maxf(size, maxf(least.x, least.y))


## 카메라를 그 자리로 바로 옮깁니다(장면이 바뀔 때).
func cut_to(at: Vector2) -> void:
	_camera.position = at


## 불타는 대검과 바닥의 불이 둘레를 비추는 정도. 햇빛이 환한 맵에서는 옅어야 땅과 적이 하얗게 날아가지 않습니다.
func glare() -> float:
	return 1.0 if _data.get("lit", false) else 0.3


## 화면을 sec 초 동안 멈춥니다(크게 맞부딪친 순간).
func freeze(sec: float) -> void:
	_stop = maxf(_stop, sec)


## 크게 맞부딪쳐 화면이 멈춰 있는지.
func halted() -> bool:
	return _stop > 0.0


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## 물의 빛깔. 1 은 한낮의 반짝이는 물, 0 은 저녁과 밤의 짙은 물입니다.
func wet(day: float) -> void:
	if _creek:
		_creek.set_shader_parameter("day", day)


func floor_layer() -> Node2D:
	return _marks


func people_layer() -> Node2D:
	return _sorted


## 땅을 크게 때린 자리.
func quake(at: Vector2, amount: float) -> void:
	_effects.slam(at)
	_effects.dust(at, 14)
	_shake = maxf(_shake, amount)


func sparks(at: Vector2, way: Vector2, count: int, power := 1.0) -> void:
	_effects.sparks(at, way, count, power)


func dust(at: Vector2, count: int) -> void:
	_effects.dust(at, count)


func splash(at: Vector2, way: Vector2, count: int, power: float, colors: Array) -> void:
	_effects.splash(at, way, count, power, colors)


func blow(at: Vector2, way: Vector2, count: int, colors: Array) -> void:
	_effects.blow(at, way, count, colors)


func howl(at: Vector2, way: Vector2) -> void:
	_effects.howl(at, way)


func puff(at: Vector2, power: float, color: Color) -> void:
	_effects.puff(at, power, color)


func puddle(at: Vector2, radius: float, color: Color) -> void:
	_effects.puddle(at, radius, color)


func puddles() -> Array[Dictionary]:
	return _effects.puddles()


func chips(at: Vector2, count: int, power := 1.0, way := Vector2.ZERO) -> void:
	_effects.chips(at, count, power, way)


func ember(at: Vector2, push := Vector2.ZERO) -> void:
	_effects.ember(at, push)


func steam(at: Vector2, count: int) -> void:
	_effects.steam(at, count)


func glow(at: Vector2) -> void:
	_effects.glow(at)


func _on_died() -> void:
	deaths += 1
	speech.clear()
	_drop = 0.0
	hud.title("쓰러졌습니다", 0.7)
