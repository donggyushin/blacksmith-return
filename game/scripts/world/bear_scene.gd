class_name BearScene
extends Node2D
## 다섯째 날의 이야기에 나오는 곰(맵 blizzard_pass). 싸우는 곰은 actors/bear.gd 이고, 이 곰은 장면에서만 나옵니다. 대사와 차례와 자리는 tools/art/blizzard_pass_bear.py 의 표에 있고, 표의 일 "bear <이름>" 을 blizzard_pass.gd 가 act 로 넘깁니다:
##   drape                                        재채기에 날아간 담요가 언덕 꼭대기에 걸립니다
##   pour cups tilt hush sneak eye puff rise      섬인 줄 알았더니: 꿀물을 마시다가, 기댄 언덕이 눈을 뜨고 일어섭니다
##   stretch glad dig unbelt sniff pot chase begin  봄인 줄 알았나 봐: 신이 났다가 배가 고파 토비를 쫓습니다. 여기서 싸움으로 이어집니다
##   home doze offer lick heavy cough yawns thud shut  제일 장, 인내에 관하여: 졸려 죽겠는데 자기 싫은 곰을 설교로 재웁니다
##   peep squat stroke sigh fold cover            깨우러 올게: 플레이어가 Q 로 콧등을 쓸어 주고, 토비가 담요를 덮어 줍니다
##   snore over open up letter pat                돌아누우면: 코골이가 멎고 고갯길이 열립니다
## 싸움과 함께 쓰는 자세(서 있기, 걷기, 달리기, 졸기, 땅 치기)는 여러 장이고 차례는 Bear.BEATS(tools/art/bear_sheets.py 의 표)에 있습니다. 장면에만 나오는 자세는 한두 장뿐이라, 숨쉬기와 눌렸다가 퍼지는 것과 비틀거림을 그림을 늘이고 옮겨서 냅니다(_show).
## 언덕은 맵에 놓인 물건(hill)이고, 첫 장면이 시작될 때 같은 그림의 이 곰과 바뀝니다.

const ZOOM := 2.0                      # 절반 크기로 그린 그림(bear_sheets.py)
const FOOT := Vector2(128, 214)
const BLANKET := "res://assets/props/blanket_%s.png"
## 바람에 날리는 담요: 모습마다 [장의 수, 그림에서 등에 걸리는 점, 한 장의 초]. 언덕 꼭대기에서 눈보라에 펄럭이는 것과, 미끄러져 떨어지는 것입니다. 바람이 멎으면 등에 걸쳐진 그림(actors/bear_drape.gd)으로 바뀝니다
const CLOTHS := {"hung": [6, Vector2(12, 16), 0.09], "fly": [8, Vector2(95, 75), 0.07]}
const BREATH := {"hill": [0.012, 3.4], "sit": [0.018, 2.8], "lie": [0.016, 3.6], "side": [0.020, 4.4], "empty": [0.014, 2.6], "found": [0.020, 1.3]}      # 숨 쉴 때 부푸는 [정도, 한 번의 초]. 여러 장으로 그린 자세는 그림 안에서 숨을 쉽니다
const SPRING := [190.0, 13.0]          # 눌렸다가 퍼지는 몸의 [되돌아오는 힘, 잦아드는 빠르기]
const SHADE := {"hill": Vector2.ZERO, "lie": Vector2(244, 38), "side": Vector2(282, 40)}      # 발밑 그늘의 반지름. 적지 않은 선 모습은 STOOD 입니다. 언덕의 그늘은 땅에 구워 두었습니다
const STOOD := Vector2(196, 62)
const LEAN := ["hero", "reed"]         # 언덕에 기대앉은 둘. 언덕이 부풀면 함께 오르내립니다
const LULL := 5.0                      # 바람이 멎고 눈이 그치기까지

const SNEAK := [2.0, 7]                # 뒷걸음질 [걸리는 초, 걸음의 수]
const RISE := 0.95                     # 언덕이 일어서는 시간
const TOSS := [170.0, 0.72]            # 앞발로 친 땅에서 셋이 튀어 오르는 [높이, 초]
const UNBELT := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]      # 칼을 칼집째로 풀어 쥐는 장(북쪽만 그려져 있음)
const YAWN := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]      # 모루의 늘어진 하품(stretch)
const LAP := Vector2(520, 88)          # 토비와 곰이 둘의 뒤를 맴도는 타원의 반지름과, 1초에 가는 거리
const CHASE := 360.0
const GALLOP := 0.13                   # 쫓는 동안 달리는 그림 한 장의 초. 한 바퀴에 앞발과 뒷발이 한 번씩 땅을 울립니다
const LANDS := [0, 4]                  # 걷거나 달리는 그림에서 발이 땅에 닿는 장
const BEHIND := 0.9                    # 곰이 토비의 몇 초 뒤를 밟는지
const ROLLED := Vector2(16, 2)         # 쓰러진 단지가 굴러간 만큼. 곰의 코앞에 앉는 모루와 겹치지 않습니다
const STONE := Vector2(40, 22)         # 돌 틈의 대검을 뽑고 도로 꽂는 모루의 자리(돌 틈에서 잰 것)
const TREMBLE := 2.6                   # 토비가 혼자 곰 앞까지 걸어가는 시간과, 그동안 떼는 걸음의 수
const TIMID := 4
const LICKS := 9
const STROKES := 3                     # 콧등을 쓸어 주는 번수. 번마다 눈동자의 그림이 하나씩 감깁니다
const ROLL := 0.85                     # 옆으로 돌아눕는 시간

## 이 장면들이 처음 쓰는 시트(rehearsal.gd 가 쓰기 조금 전에 읽음)
const SHEETS := {
	"bear pour": ["bear/hill", "priest/jar"], "bear cups": ["hero_bare/cup", "reed/cup"], "bear hush": ["bear/drape_low"], "bear puff": ["priest/gust"], "bear rise": ["bear/stand"], "bear stretch": ["bear/stretch"],
	"bear glad": ["bear/yawn", "bear/warm", "bear/slam", "hero_bare/flop", "reed/flop"], "bear dig": ["bear/dig", "bear/empty"], "bear unbelt": ["reed/unbelt", "reed/strike2"], "bear sniff": ["bear/sniff", "bear/found"], "bear chase": ["bear/run", "priest/jar_run"],
	"bear home": ["bear/walk", "bear/sit"], "bear doze": ["bear/nod"], "bear offer": ["priest/jar", "priest/walk", "priest/down"], "bear lick": ["bear/lie"], "bear cough": ["priest/read"], "bear yawns": ["hero_bare/stretch", "reed/yawn"],
	"bear squat": ["hero_bare/sit"], "bear stroke": ["hero_bare/stroke"], "bear fold": ["priest/down", "priest/fold"], "bear cover": ["priest/lay", "bear/cloth"],
	"bear snore": ["hero_bare/brace", "reed/brace", "priest/brace"], "bear over": ["bear/side", "hero_bare/flop", "reed/flop", "priest/flop"], "bear letter": ["priest/mail"], "bear pat": ["reed/knock"],
}

var stage: Stage
var world: Fight
var town: Town
var _places := {}
var _body := Figure.new()
var _cloth := Figure.new()             # 코에 덮은 담요. 누운 그림과 그대로 겹칩니다
var _drape := BearDrape.new()          # 등에 걸쳐진 담요
var _blanket := Sprite2D.new()         # 바람에 날리는 담요
var _hill: Prop
var _firs: Array[Prop] = []
var _drifts: Array[Prop] = []          # 고갯길을 막은 눈 둔덕
var _bed: Prop                         # 일어서며 쏟은 눈
var _print: Prop                       # 열두 해를 엎드려 있던 자리의 새싹
var _jar := {}                         # 땅에 놓인 꿀단지의 모습들(가득, 빈, 쓰러진)
var _fallen: Prop                      # 토비의 발치에 떨어진 담요
var _air := Node2D.new()               # 쏟아지는 눈덩이와 꿀물의 김
var _clumps: Array[Dictionary] = []
var _off := Vector2.ZERO               # 쫓기가 시작될 때 토비가 서 있던 자리와 곰이 서 있던 자리
var _rose := Vector2.ZERO
var _arts: Array = Avalanche.CLUMPS.map(func(row: Array) -> Texture2D: return load(Avalanche.PROP % row[0]))      # 그리는 동안 붙잡아 둡니다. 놓치면 흰 네모로 나옵니다
var _cloths := {}                      # 담요의 그림들
var _steam: Array[String] = []         # 꿀물을 들고 있는 사람들

var _pose := "hill"
var _frame := 0
var _facing := Vector2.DOWN
var _beats := {}
var _loop := {}                        # 차례로 보일 장들 {"frames", "sec", "t", "beat": 장이 바뀔 때마다 할 일, "on": 그 일을 할 장(비어 있으면 모두), "once": 끝나면 마지막 장에서 멈춤}
var _flat := 0.0                       # 눌린(음수) 정도와 그 빠르기
var _flat_speed := 0.0
var _tall := 1.0                       # 일어서는 동안의 키
var _lean := 0.0
var _up := 0.0                         # 땅에서 뜬 높이
var _rumble := 0.0                     # 부르르 떠는 정도
var _calm := false                     # 숨을 죽이고 있는지
var _hang := ""                        # 등의 담요: "hung" 펄럭임, "limp" 걸쳐짐, "fly" 떨어지는 중, "" 없음
var _slide: Array = []                 # 미끄러져 떨어지는 담요 [어디서, 어디로, 지난 시간]
var _sway := 0.0                       # 전나무가 흔들리는 정도
var _run := -1.0                       # 토비를 쫓아 맴돈 시간. 음수면 쫓지 않습니다
var _asking := false
var _pressed := false
var _age := 0.0


func setup(of: Stage) -> void:
	stage = of
	world = of.world
	town = of.town
	_places = world._data.town.bear
	_beats = JSON.parse_string(FileAccess.get_file_as_string(Bear.BEATS))
	for one: Figure in [_body, _cloth]:
		one.setup("bear", true)
		one.zoom = ZOOM
		one.foot = FOOT
		add_child(one)
	_drape.wear(_body)
	add_child(_drape)
	_blanket.centered = false
	for kind: String in CLOTHS:
		_cloths[kind] = load(BLANKET % kind)
	add_child(_blanket)
	world.people_layer().add_child(self)
	_air.draw.connect(_paint_air)
	_air.z_index = 2
	world.people_layer().add_child(_air)
	for prop in world.props:
		if prop.kind == "hill":
			_hill = prop
		elif prop.kind.begins_with("fir_"):
			_firs.append(prop)
		elif prop.kind == "pass_drift":
			_drifts.append(prop)
	_bed = of._hidden("bear_bed", _at("home"))
	_print = of._hidden("bear_print", _at("home"))
	_fallen = of._hidden("blanket_down", _at("fallen"))
	for kind: String in ["jar_down_0", "jar_down_1", "jar_down_2"]:
		_jar[kind] = of._hidden(kind, _at("jar") + (ROLLED if kind == "jar_down_2" else Vector2.ZERO))


## 맵에 들어섰을 때와, 처음부터 다시 하거나 이어 할 때. 끝난 장면(town.did)만 보고 그때의 모습으로 놓습니다.
func enter() -> void:
	_clumps.clear()
	_steam.clear()
	_slide.clear()
	_loop.clear()
	_flat = 0.0
	_flat_speed = 0.0
	_tall = 1.0
	_lean = 0.0
	_up = 0.0
	_rumble = 0.0
	_sway = 0.0
	_run = -1.0
	_calm = false
	_asking = false
	_facing = Vector2.DOWN
	position = _at("home")
	var up := town.did("whale")
	_hill.set_broken(up)
	_hill.swell(0.0)
	for drift in _drifts:
		drift.modulate.a = 1.0
		drift.scale = Vector2.ONE
		drift.set_broken(town.did("turn"))
	world.refit()
	if up:
		world.gale.breathe(false)
		world.breeze.let_snow(0.0, 0.0)
	visible = up and (not town.did("spring") or town.did("sermon"))      # 싸우는 동안에는 싸움의 곰이 나옵니다
	_hang = "" if not town.did("sneeze") or town.did("promise") else "limp" if up else "hung"
	_bed.visible = up and not town.did("turn")
	_bed.modulate.a = 1.0
	_print.visible = town.did("turn")
	_print.modulate.a = 1.0
	_fallen.visible = false
	_cloth.visible = town.did("promise")
	_set_jar("jar_down_2" if town.did("sermon") and not town.did("turn") else "")
	if not up:
		_pose_as("hill")
	elif not town.did("sermon"):
		_pose_as("stand")
	elif not town.did("turn"):
		_pose_as("lie", 2 if town.did("promise") else 1)
	else:
		position = _at("side")
		_pose_as("side")
	var last := ""
	for scene: String in _places.stand:
		last = scene if town.did(scene) else last
	if last != "" and not town.did("turn") and (last != "whale" or not town.did("spring")):      # 두 장면의 사이에서 껐다가 이어 합니다. 그 장면이 끝난 자리에서 다음 장면이 시작됩니다
		for id: String in _places.stand[last]:
			var spot: Array = _places.stand[last][id]
			town.who(id).position = Fight._point(spot)
			town.who(id).facing = Vector2(spot[2], spot[3]) if spot.size() > 2 else Vector2.UP
	_show()


func act(what: String, run: int) -> bool:
	world.dialog.close()
	match what:
		"drape":
			_hang = "hung"
		"pour":      # 어두운 동안
			_hill.set_broken(true)
			world.refit()
			visible = true
			_pose_as("hill")
			_hug(0, Vector2.LEFT)
			_steam = ["priest"]
			Sound.play("honey_pour", 0.0, 0.0)
			return await town.wait(0.9, run, true)
		"cups":      # 어두운 동안
			for id: String in LEAN:
				stage.hold_frame(id, "cup", 0)
			_hug(0, Vector2.LEFT)
			_steam = ["hero", "reed", "priest"]
		"tilt":
			return await _tilt(run)
		"hush":
			_calm = true
			_hang = "limp"
			world.gale.breathe(false)
			world.breeze.let_snow(0.0, LULL)
			world.daylight.turn("clear", LULL)
			Sound.stop_music(0.05)
			return await town.wait(2.8, run, true)
		"sneak":
			return await _sneak(run)
		"eye":
			town.look(_at("eye"), 1.1, 2.0)
			if not await town.wait(1.6, run, true):
				return false
			_pose_as("hill", 1)
			Sound.play("cloth_wipe", -9.0, 0.0)
			return await town.wait(1.5, run, true)
		"puff":
			return await _puff(run)
		"rise":
			return await _rise(run)
		"stretch":
			_hug(1, Vector2.LEFT)
			_pose_as("stretch", 0, -1.2)
			Sound.play("bear_yawn", 0.0, 0.0)
			if not await town.wait(1.9, run, true):
				return false
			_pose_as("stand", 0, 1.2)
			_shed(12)
			return await town.wait(0.6, run, true)
		"glad":
			return await _glad(run)
		"dig":
			return await _dig(run)
		"unbelt":
			var reed: Traveler = town.folk.reed
			reed.facing = Vector2.UP      # 이 몸짓은 뒷모습뿐입니다
			Sound.play("cloth_wipe", -10.0)
			if not await stage.play_frames("reed", "unbelt", UNBELT, 0.07, run):
				return false
			town._look_at(world.hero, reed.position)
			if not await town.wait(0.9, run, true):
				return false
			town._look_at(reed, world.hero.position)      # 풀어 쥔 칼을 든 채 돌아봅니다. 여기서부터 말하는 얼굴이 보입니다
			stage.hold_frame("reed", "strike2", 0)
			return await town.wait(0.25, run, true)
		"sniff":
			return await _sniff(run)
		"pot":
			_hug(1, Vector2.DOWN)
			for id: String in LEAN:
				town._look_at(town.who(id), town.folk.priest.position)
			town.look(town.folk.priest.position + Vector2(0, -70), 0.8, 1.7)
			return await town.wait(1.5, run, true)
		"chase":
			return await _chase(run)
		"begin":
			return await _begin(run)
		"home":
			return await _home(run)
		"doze":
			return await _doze(run)
		"offer":
			return await _offer(run)
		"lick":
			return await _lick(run)
		"heavy":
			for frame: int in [0, 1, 2]:      # 눈꺼풀이 스르르
				_pose_as("lie", frame)
				if not await town.wait(0.75, run, true):
					return false
			_pose_as("sit", 1, 2.2)
			_shed(8)
			Sound.play("bear_sniff", -2.0)
			return await town.wait(0.9, run, true)
		"cough":
			Sound.play("page_turn", -6.0)
			stage.hold_frame("priest", "read", 0)
			return await town.wait(1.1, run, true)
		"yawns":
			return await _yawns(run)
		"thud":
			return await _thud(run)
		"shut":
			town.act_out("priest", "")
			Sound.play("page_turn", -9.0)
		"peep":
			_pose_as("lie", 1)
		"squat":
			world.hero.facing = Vector2.RIGHT      # 손을 내미는 몸짓은 오른쪽을 본 모습뿐입니다
			_sit_down()
			town.glass.look("eye_0")
			return await town.wait(1.5, run, true)
		"stroke":
			return await _stroke(run)
		"sigh":
			return await _sigh(run)
		"fold":
			return await _fold(run)
		"cover":
			return await _cover(run)
		"snore":
			return await _snore(run)
		"over":
			return await _over(run)
		"open":
			return await _open(run)
		"up":
			for id: String in ["hero", "reed", "priest"]:
				stage._flow(id, "flop", [4, 2, 1, 0], 0.13, town.act_out.bind(id, ""))
		"letter":
			return await _letter(run)
		"pat":
			return await _pat(run)
	return true


func key(action: String) -> bool:
	if not _asking or action != "attack":
		return false
	_pressed = true
	return true


func step(dt: float) -> void:
	if world.halted():
		return
	_age += dt
	_flat_speed -= (SPRING[0] * _flat + SPRING[1] * _flat_speed) * dt
	_flat += _flat_speed * dt
	if not _loop.is_empty():
		var was := int(_loop.t / _loop.sec)
		_loop.t += dt
		var now := int(_loop.t / _loop.sec)
		var many: int = _loop.frames.size()
		_frame = int(_loop.frames[mini(now, many - 1) if _loop.get("once", false) else now % many])
		if now != was and _loop.beat.is_valid() and (_loop.on.is_empty() or _frame in _loop.on):
			_loop.beat.call()
	if _run >= 0.0:
		_keep_running(dt)
	if _sway > 0.0:
		_sway = maxf(0.0, _sway - dt * 0.45)
		for fir in _firs:
			fir.tilt(0.05 * _sway * sin(_age * 9.0 + fir.position.x))
	_fall(dt)
	if not _hill.broken and town.did("whale"):      # 싸움을 다시 시작하면 부서진 물건이 모두 되돌아옵니다(Fight._mend). 일어난 언덕은 그대로 없어야 합니다
		_hill.set_broken(true)
		world.refit()
	if _hill.broken:
		_show()
	else:      # 아직 언덕입니다. 눈보라와 같은 박자로 부풉니다
		_hill.swell(0.016 * (world.gale.lungs() * 2.0 - 1.0))
		_drape.visible = false
		_show_blanket(_hill.position + Vector2(8, -166.0 * (1.0 + 0.016 * world.gale.lungs())) - position)
	_air.queue_redraw()


# --- 곰의 몸 ---

func _at(name_: String) -> Vector2:
	return Fight._point(_places[name_])


## 곰의 자세를 바꿉니다. kick 은 그 순간 몸이 펴지거나(양수) 눌리는(음수) 세기입니다. 되풀이하는 차례가 Bear.BEATS 에 적힌 자세(서 있기, 불 쬐기, 졸기)는 스스로 움직입니다.
func _pose_as(pose: String, frame := 0, kick := 0.0) -> void:
	_pose = pose
	_frame = frame
	_loop.clear()
	_flat_speed += kick
	var rows: Array = _beats.get(pose, [])
	if rows.size() in [1, 2]:      # 셋이면 한 번 하는 자세(벼르기, 치기, 친 뒤)입니다
		_cycle(pose, rows[0], Bear.SPEED)


func _cycle(pose: String, frames: Array, sec: float, beat := Callable(), on := []) -> void:
	_pose = pose
	_frame = int(frames[0])
	_loop = {"frames": frames, "sec": sec, "t": 0.0, "beat": beat, "on": on}


## 장들을 한 번 차례로 보이고 마지막 장에서 멈춥니다.
func _once(pose: String, frames: Array, sec: float, kick := 0.0) -> void:
	_cycle(pose, frames, sec)
	_loop.once = true
	_flat_speed += kick


func _breath() -> float:
	var row: Array = BREATH.get(_pose, [0.0, 1.0])
	return 0.0 if _calm else row[0] * sin(_age * TAU / row[1])


func _show() -> void:
	var much := _flat + _breath()
	for one: Figure in [_body, _cloth]:
		one.position = Vector2(roundf(3.0 * _rumble * sin(_age * 70.0)), -_up)
		one.rotation = _lean
		one.scale = Vector2(1.0 - 0.45 * much + 0.3 * (1.0 - _tall), (1.0 + much) * _tall)
	_body.show_frame(_pose, _frame, _facing)
	if _cloth.visible:
		_cloth.show_frame("cloth", 1 if _pose == "side" else 0, Vector2.DOWN)
	_drape.visible = _hang == "limp"
	if _drape.visible:
		_drape.lay(_body, _pose == "run", _age)
	if _slide.is_empty():
		_show_blanket(_top())
	queue_redraw()


## 담요가 걸리는 등의 자리(이 노드에서 잰 것).
func _top() -> Vector2:
	return _body.transform * BearDrape.spot(_body, _body.shown[0], _body.shown[1], _body.shown[2])


## 바람에 날리는 담요를 at(이 노드에서 잰 자리)에 겁니다.
func _show_blanket(at: Vector2) -> void:
	_blanket.visible = CLOTHS.has(_hang)
	if not _blanket.visible:
		return
	var row: Array = CLOTHS[_hang]
	_blanket.texture = _cloths[_hang]
	_blanket.hframes = row[0]
	_blanket.frame = int(_age / row[2]) % int(row[0])
	_blanket.position = at - row[1]


func _draw() -> void:
	var size: Vector2 = SHADE.get(_pose, STOOD)
	if size == Vector2.ZERO:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, size.y / size.x))
	draw_circle(Vector2.ZERO, size.x * (1.0 - clampf(_up / 300.0, 0.0, 0.5)), Color(0.10, 0.09, 0.24, 0.30))


## 몸에서 눈덩이를 떨굽니다. 위쪽의 둥근 등에서 쏟아져 둘레의 땅에서 부서집니다.
func _shed(many: int, wide := 170.0, high := 290.0) -> void:
	for k in many:
		var x := randf_range(-1.0, 1.0)
		_clumps.append({"at": position + Vector2(x * wide, -high * sqrt(1.0 - 0.8 * x * x) * randf_range(0.7, 1.0)), "way": Vector2(x * randf_range(60, 260), randf_range(-160, 120)), "kind": _lump(),
			"size": randf_range(0.5, 1.0), "floor": position.y + randf_range(20, 90), "lean": randf_range(-0.4, 0.4), "wait": randf() * 0.5 * many / 60.0})


## at 의 둘레 half 안의 여기저기에서 눈가루가 솟습니다. 한 점이나 한 줄에서 나면 솜뭉치로 보입니다.
func _dust(at: Vector2, half: Vector2, many: int) -> void:
	for k in many:
		var off := Vector2.from_angle(randf() * TAU) * sqrt(randf())
		world.splash(at + off * half, Vector2(off.x * 0.7, -1.0), randi_range(6, 11), randf_range(0.7, 1.5), SnowArt.BURST)
		if k % 3 == 0:
			world.puff(at + off * half, randf_range(0.9, 1.6), SnowArt.MID)


## 눈덩이 그림 하나. 잔 것이 더 자주 나옵니다.
func _lump() -> int:
	return [0, 1, 0, 1, 4, 5].pick_random()      # 똑바로 동그란 큰 눈뭉치(2, 3)는 눈싸움의 눈뭉치로 보여 쓰지 않습니다


func _fall(dt: float) -> void:
	for one: Dictionary in _clumps.duplicate():
		one.wait -= dt
		if one.wait > 0.0:
			continue
		one.way.y += 1900.0 * dt
		one.at += one.way * dt
		if one.at.y >= one.floor:
			_clumps.erase(one)
			world.splash(one.at, Vector2(signf(one.way.x) * 0.5, -0.7), 9 if one.kind < 4 else 3, 0.75, SnowArt.BURST)
			if one.kind < 4:
				world.puff(one.at, 0.9, SnowArt.MID)
	if not _slide.is_empty():
		_slide[2] += dt
		var x := minf(_slide[2] / 1.15, 1.0)
		_hang = "fly"
		_show_blanket((_slide[0] as Vector2).lerp(_slide[1], x) + Vector2(30.0 * sin(x * 9.0), -70.0 * sin(x * PI)) - position)
		if x >= 1.0:
			_slide.clear()
			_hang = ""
			_blanket.visible = false
			_fallen.visible = true
			Sound.play("cloth_wipe", -8.0)


func _paint_air() -> void:
	for one: Dictionary in _clumps:
		if one.wait <= 0.0:
			var art: Rect2 = Avalanche.CLUMPS[one.kind][1]
			_air.draw_set_transform((one.at as Vector2).round(), one.lean, Vector2.ONE * one.size)
			_air.draw_texture_rect_region(_arts[one.kind], Rect2(-art.size * 0.5, art.size), art)
	_air.draw_set_transform(Vector2.ZERO)
	for id: String in _steam:
		var from: Vector2 = town.who(id).position + Vector2(-18.0 if id == "priest" else -6.0, -104.0 if id == "priest" else -64.0)
		for i in 9:
			var x := fposmod(_age * 0.3 + i / 9.0 + from.x * 0.013, 1.0)
			var at := from + Vector2(7.0 * sin(_age * 1.2 + x * 5.0 + from.y) * x, -62.0 * x)
			_air.draw_rect(Rect2((at * 0.5).round() * 2.0, Vector2(4, 2) if i % 3 == 0 else Vector2(2, 2)), Color(1.0, 0.93, 0.78, 0.5 * sin(PI * x)))


# --- 셋 ---

## 토비가 꿀단지를 안습니다. 1 은 겁먹은 모습입니다.
func _hug(frame: int, way: Vector2) -> void:
	town.folk.priest.facing = way
	stage.hold_frame("priest", "jar", frame)


func _stand(id: String, way: Vector2) -> void:
	var one := town.who(id)
	stage.fade_out(one)
	town.act_out(id, "")
	one.facing = way
	stage.fade_in(one)


func _set_jar(kind: String) -> void:
	for one: String in _jar:
		_jar[one].visible = one == kind


## 싸움의 곰. 이 맵에 없으면 null 입니다.
func _fighter() -> Bear:
	for foe in world.foes:
		if foe is Bear:
			return foe
	return null


# --- 섬인 줄 알았더니 ---

## 컵 속의 꿀물이 천천히 기울었다가 돌아옵니다. 그동안 언덕이 크게 한 번 부풀고, 모루의 웃음이 멎습니다.
func _tilt(run: int) -> bool:
	town.glass.look("cup_0")
	if not await town.wait(0.9, run, true):
		return false
	var heave := stage.later()
	heave.tween_property(self, "_tall", 1.035, 1.1).set_trans(Tween.TRANS_SINE)
	heave.tween_property(self, "_tall", 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	for row: Array in [["cup_1", 0.45], ["cup_2", 1.0], ["cup_1", 0.45], ["cup_0", 0.7]]:
		town.glass.turn(row[0])
		if row[0] == "cup_2":
			for id: String in LEAN:
				stage.hold_frame(id, "cup", 1)
		if not await town.wait(row[1], run, true):
			return false
	town.glass.look("")
	return await town.wait(0.7, run, true)


## 등을 떼고 일어나, 언덕에서 눈을 떼지 않은 채 토비를 지나 뒷걸음질합니다.
func _sneak(run: int) -> bool:
	_steam = ["priest"]
	var from := {}
	for id: String in LEAN:
		_stand(id, Vector2.UP)
		from[id] = town.who(id).position
	if not await town.wait(0.6, run, true):
		return false
	var t := 0.0
	var step_ := 0
	while t < SNEAK[0]:
		if not await town._frame(run):
			return false
		t += town._tick()
		var x := minf(t / SNEAK[0], 1.0)
		for id: String in LEAN:
			var one := town.who(id)
			one.position = (from[id] as Vector2).lerp(Fight._point(_places.off[id]), x)
			one.figure.position.y = -roundf(5.0 * absf(sin(x * PI * SNEAK[1])))
		if int(x * SNEAK[1]) > step_:
			step_ = int(x * SNEAK[1])
			Sound.play("snow_step_%d" % (1 + step_ % 5), -15.0, 0.05)
	return true


## 훅. 등 뒤에서 더운 바람이 불어와 토비의 곱슬머리가 앞으로 쏠립니다.
func _puff(run: int) -> bool:
	_calm = false
	_flat_speed = -1.5
	Sound.play("bear_huff", 0.0, 0.0)
	var from := position + Vector2(0, -10)
	for k in 5:
		world.steam(from + Vector2(randf_range(-40, 40), 0), 5)
		world.blow(from + Vector2(k * 30.0 - 40.0, 0), Vector2(0.35, 1.0), 5, [Color(0.95, 0.97, 1.0), Color(0.86, 0.9, 1.0)])
	town.folk.priest.facing = Vector2.DOWN
	_steam.clear()
	stage.hold_frame("priest", "gust", 1)
	if not await town.wait(0.6, run, true):
		return false
	stage.hold_frame("priest", "gust", 0)
	return await town.wait(1.1, run, true)


## 언덕이 일어섭니다. 등의 눈이 폭포처럼 쏟아지고 둘레의 전나무가 흔들립니다.
func _rise(run: int) -> bool:
	_pose_as("hill", 2)
	_rumble = 1.0
	_hug(1, Vector2.LEFT)
	_shed(8, 250.0, 220.0)
	world.shake(3.0)
	Sound.play("bear_groan", 0.0, 0.0)
	if not await town.wait(0.75, run, true):
		return false
	_shed(90, 290.0, 250.0)
	Sound.play("snow_avalanche", -1.0, 0.0)
	if not await town.wait(0.35, run, true):
		return false
	_rumble = 0.0
	_pose_as("stand", 0, 1.0)
	_dust(position + Vector2(0, -70), Vector2(250, 110), 26)
	_tall = 0.8
	stage.later().tween_property(self, "_tall", 1.0, RISE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sway = 1.0
	_bed.visible = true
	_bed.modulate.a = 0.0
	stage.later().tween_property(_bed, "modulate:a", 1.0, 0.7)
	world.shake(12.0)
	return await town.wait(2.9, run, true)


# --- 봄인 줄 알았나 봐 ---

## 꽃을 보고, 불을 보고, 신이 나서 앞발로 땅을 철썩. 셋이 떴다가 떨어집니다.
func _glad(run: int) -> bool:
	_pose_as("yawn", 7, 0.5)      # 눈이 동그래집니다
	if not await town.wait(0.9, run, true):
		return false
	_pose_as("warm", 0, 0.9)
	Sound.play("bear_sniff", -4.0)
	if not await town.wait(1.0, run, true):
		return false
	_once("slam", [1, 2, 3, 4], 0.08, 1.2)
	Sound.play("brute_grunt", -3.0, 0.0)
	if not await town.wait(0.6, run, true):
		return false
	_once("slam", [2, 0], 0.06)
	if not await town.wait(0.06, run, true):
		return false
	_flat_speed -= 3.0
	world.quake(position + Vector2(0, 40), 15.0)
	world.splash(position + Vector2(0, 40), Vector2.UP, 60, 1.3, SnowArt.BURST)
	_shed(16)
	_sway = 0.8
	Sound.play("brute_fall", 1.0, 0.0)
	var toby: Traveler = town.folk.priest
	for id: String in ["hero", "reed", "priest"]:
		var to := Fight._point(_places.land[id])
		if id == "hero":
			world.hero.facing = Vector2.UP
			world.hero.hop(TOSS[0], TOSS[1])
			stage.later().tween_property(world.hero, "position", to, TOSS[1])
			stage._flow("hero", "flop", [0, 1, 2, 2, 3, 4, 5], TOSS[1] / 5.0, Callable(), [6, 7])
			continue
		var one: Traveler = town.folk[id]
		one.poised = true
		one.leap(to, _land.bind(one), TOSS[0], TOSS[1] + (0.06 if id == "priest" else 0.0))
		if one != toby:      # 토비는 단지를 안은 채로 뜹니다
			stage._flow(id, "flop", [0, 1, 2, 2, 3, 4, 5], TOSS[1] / 5.0, Callable(), [6, 7])
		one.facing = Vector2.UP if one != toby else Vector2.DOWN
	if not await town.wait(TOSS[1] + 0.9, run, true):
		return false
	_pose_as("stand", 0, 0.8)
	toby.sway = 0.0
	for id: String in LEAN:
		stage._flow(id, "flop", [5, 4, 2, 1, 0], 0.1, town.act_out.bind(id, ""))
	return await town.wait(0.7, run, true)


func _land(one: Traveler) -> void:
	one.poised = false
	world.splash(one.position, Vector2.ZERO, 20, 0.7, SnowArt.BURST)
	Sound.play("snow_hit_big", -9.0, 0.08)
	if one == town.folk.priest:
		one.sway = 1.0


## 눈을 파헤칩니다. 아무것도 없습니다. 배에서 천둥 같은 소리가 납니다.
func _dig(run: int) -> bool:
	_cycle("dig", [0, 1], 0.16, func() -> void:
		var side := -1.0 if _frame == 0 else 1.0
		_flat_speed -= 0.5
		world.splash(position + Vector2(70.0 * side, 34), Vector2(side * 1.4, -1.0), 14, 1.0, SnowArt.BURST)
		Sound.play("snow_step_%d" % (1 + randi() % 5), -6.0, 0.1))
	if not await town.wait(2.1, run, true):
		return false
	_pose_as("empty", 0, -0.6)
	if not await town.wait(0.9, run, true):
		return false
	_rumble = 0.7
	world.shake(4.0)
	Sound.play("bear_belly", 1.0, 0.0)
	if not await town.wait(1.3, run, true):
		return false
	_rumble = 0.0
	return await town.wait(0.4, run, true)


## 킁킁. 코가 눈 위를 더듬더니 토비 앞에서 멎습니다. 침이 토비의 머리에 뚝 떨어집니다.
func _sniff(run: int) -> bool:
	_hug(0, Vector2.DOWN)
	_cycle("sniff", [0, 1], 0.75, func() -> void: Sound.play("bear_sniff", -2.0, 0.08))
	stage.later().tween_property(self, "position", _at("nose"), 2.0).set_trans(Tween.TRANS_SINE)
	if not await town.wait(2.2, run, true):
		return false
	_pose_as("found", 0, 1.6)
	if not await town.wait(0.9, run, true):
		return false
	var toby: Traveler = town.folk.priest
	_clumps.append({"at": position + Vector2(16, -170), "way": Vector2.ZERO, "kind": 5, "size": 0.45, "floor": toby.position.y - 146.0, "lean": 0.0, "wait": 0.0})
	if not await town.wait(0.35, run, true):
		return false
	Sound.play("well_drip", 0.0, 0.0)
	_hug(1, Vector2.DOWN)
	return await town.wait(0.9, run, true)


## 쿵. 쿵. 쿵. 쿵. 토비가 달아나고 곰이 쫓습니다. 말하는 동안에도 둘의 뒤를 줄곧 맴돕니다.
func _chase(run: int) -> bool:
	town.act_out("priest", "")
	_run = 0.0
	_off = town.folk.priest.position
	_rose = position
	_cycle("run", range(8), GALLOP, func() -> void:
		world.shake(5.0)
		world.splash(position + Vector2(0, 20), Vector2.UP, 12, 0.7, SnowArt.BURST)
		Sound.play("brute_step", -3.0, 0.08), LANDS)
	return await town.wait(2.7, run, true)      # 토비가 오른쪽 끝을 돌아 둘의 뒤로 나올 때까지. 더 이르면 곰과 초상화에 가립니다


func _keep_running(dt: float) -> void:
	_run += dt
	var toby: Traveler = town.folk.priest
	var was := toby.position
	var lead := _off.distance_to(_track(0.0)) / CHASE      # 서 있던 자리에서 타원까지 곧게 달리는 시간
	toby.position = _off.lerp(_track(0.0), _run / lead) if _run < lead else _track(_run - lead)
	toby.facing = (toby.position - was).normalized()
	toby._speed = CHASE
	var lap := fposmod(_run * CHASE / (Companion.LAP * toby.stride), 1.0)      # 토비의 걸음 수(_lap)는 길을 따라 걸을 때만 쌓이고, 그 밖에는 장마다 0 으로 돌아갑니다(traveler.gd 의 _show)
	var act := "jar_run" if toby.figure.row_frames("jar_run", toby.facing) > 0 else "run"      # 꿀단지를 안은 채입니다. 등을 보이는 쪽은 단지가 몸에 가립니다
	toby.figure.show_frame(act, int(lap * toby.figure.row_frames(act, toby.facing)), toby.facing)
	var late := _run - lead - BEHIND
	if late > 0.0:
		_facing = (_track(late + 0.05) - position).normalized()
		position = _track(late)
	else:
		_facing = (_track(0.0) - _rose).normalized()
		position = _rose.lerp(_track(0.0), _run / (lead + BEHIND))


## 쫓고 쫓기는 길. 토비가 서 있던 자리에서 오른쪽으로 떠나, 둘의 뒤에 놓인 타원을 돕니다.
func _track(sec: float) -> Vector2:
	var mid := _at("home") + Vector2(150, 96)
	var turn := sec * CHASE / (LAP.x * 0.72) + 1.1
	return mid + Vector2(cos(turn - PI * 0.5) * LAP.x, -sin(turn - PI * 0.5) * LAP.y)


## 모루가 돌 틈에서 불의 대검을 뽑아 듭니다. 곰은 지금 있는 자리에서 그대로 싸움의 곰이 됩니다.
func _begin(run: int) -> bool:
	var fire := _at("fire")
	town.send("hero", fire + STONE, Vector2.LEFT)
	town._stride = 1.0
	town.look(fire + Vector2(30, -40), 0.7, 1.35)
	if not await town.until(town.arrived, 2.0, run):
		return false
	stage.sword(false)
	world.hero.wield("great")
	world.hero.heat = world._first_heat(world.fight)
	world.hero.facing = Vector2(1, 0.3)
	Sound.play("blade_draw", -2.0, 0.0)
	Sound.play("fire_rush", -6.0, 0.0)
	for k in 16:
		world.ember(fire + Vector2(randf_range(-14, 14), randf_range(-60, 0)), Vector2(randf_range(-90, 90), randf_range(-200, -60)))
	if not await town.wait(0.8, run, true):
		return false
	_run = -1.0
	var foe := _fighter()
	if foe:
		foe.position = world.settle(position)
		foe.facing = _facing
		foe.away = false      # 같은 장에서 바뀝니다. 두 곰이 모두 없는 장이 생기지 않습니다
	visible = false
	return true


# --- 제일 장, 인내에 관하여 ---

## 싸움이 끝난 자리에서 비틀비틀 제가 누워 있던 자리로 돌아가 털썩 주저앉습니다.
func _home(run: int) -> bool:
	var foe := _fighter()
	if foe:
		position = foe.position
		foe.visible = false
	visible = true
	_hang = "limp"
	var to := _at("home")
	_facing = (to - position).normalized() if position.distance_to(to) > 20.0 else Vector2.DOWN
	var sec := clampf(position.distance_to(to) / 190.0, 0.8, 4.2)
	_cycle("walk", range(8), Bear.WALK_LAP / 8.0 / maxf(position.distance_to(to) / sec, 90.0), func() -> void:
		world.shake(2.5)
		Sound.play("brute_step", -9.0, 0.08), LANDS)
	for id: String in ["hero", "reed", "priest"]:      # 셋도 곰의 뒤를 따라 모입니다. 어디에서 끝났든 곰과 함께 닿습니다
		if id == "hero" and world.hero.held != "":
			_lay_sword(sec, run)      # 재우러 온 것이라, 가는 길에 대검을 도로 꽂아 둡니다
			continue
		var spot: Array = _places.around[id]
		var far := town.who(id).position.distance_to(Fight._point(spot))
		town.send(id, Fight._point(spot), Vector2(spot[2], spot[3]), maxf(150.0, far / (sec + 0.4)))
		if id == "hero":
			town._stride = clampf(far / (sec + 0.4) / Rules.HERO.speed, 0.5, 1.4)
	var walk := stage.later()
	walk.tween_property(self, "position", to, sec)
	walk.parallel().tween_method(func(x: float) -> void: _lean = 0.05 * sin(x * sec * 4.2), 0.0, 1.0, sec)
	if not await town.wait(sec, run, true):
		return false
	_lean = 0.0
	_facing = Vector2.DOWN
	_pose_as("sit", 0, -2.4)
	world.shake(8.0)
	world.splash(to + Vector2(0, 30), Vector2.UP, 40, 1.0, SnowArt.BURST)
	Sound.play("brute_fall", -4.0, 0.0)
	return await town.wait(1.0, run, true)


## 모루는 뽑았던 돌 틈에 들러 대검을 꽂아 두고, 맨손으로 제자리에 갑니다. 곰이 주저앉는 sec 초 안에 꽂습니다.
func _lay_sword(sec: float, run: int) -> void:
	var hero := world.hero
	var stone := _at("fire") + STONE
	town.send("hero", stone, Vector2.LEFT)
	town._stride = clampf(hero.position.distance_to(stone) / maxf(sec - 0.3, 0.5) / Rules.HERO.speed, 0.5, 1.7)
	if not await town.until(func() -> bool: return town._road.is_empty(), 7.0, run):      # 빈터의 먼 끝에서 재웠으면 곰보다 조금 늦게 닿습니다
		return
	var warm := maxf(hero.heat, minf(hero.ablaze, 1.0))
	stage.fade_out(hero)
	hero.sheathe()
	hero.cool()
	stage.lay_sword(warm)
	stage.fade_in(hero)
	Sound.play("blade_stick", -9.0, 0.0)
	if await town.wait(0.35, run, true):
		var spot: Array = _places.around.hero
		town.send("hero", Fight._point(spot), Vector2(spot[2], spot[3]))


## 고개를 떨구다가, 번쩍 듭니다. 킁킁.
func _doze(run: int) -> bool:
	if not await town.wait(0.6, run, true):
		return false
	_once("nod", [6, 7, 0, 1, 2], 0.2, -0.5)
	if not await town.wait(1.1, run, true):
		return false
	_pose_as("sit", 1, 2.0)
	if not await town.wait(0.5, run, true):
		return false
	Sound.play("bear_sniff", -1.0, 0.0)      # 킁, 킁
	for k in 2:
		_flat_speed += 0.5
		if not await town.wait(0.4, run, true):
			return false
	return await town.wait(0.3, run, true)


## 토비가 단지를 내려다보다가, 끌어안고 후들후들 떨면서 혼자 곰의 코앞까지 걸어가 내려놓습니다. 걷는 동안에는 등을 보이므로 단지가 몸에 가립니다.
func _offer(run: int) -> bool:
	var toby: Traveler = town.folk.priest
	_hug(1, Vector2.DOWN)
	if not await town.wait(1.2, run, true):
		return false
	_hug(1, Vector2.LEFT)
	var from := toby.position
	var to := _at("jar") + Vector2(54, 14)
	var t := -0.6      # 발을 떼지 못하고 떠는 동안
	var step_ := -1
	while t < TREMBLE:
		if not await town._frame(run):
			return false
		t += town._tick()
		var walk := clampf(t / TREMBLE, 0.0, 0.999) * TIMID
		var pace := minf(fmod(walk, 1.0) / 0.6, 1.0)      # 한 걸음 떼고는 멈춰서 떱니다
		if t > 0.0:
			toby.facing = Vector2.UP
			stage.hold_frame("priest", "walk", (int(walk) * 4 + int(pace * 3.99)) % 8)
			if int(walk) > step_:
				step_ = int(walk)
				Sound.play("snow_step_%d" % (1 + step_ % 5), -15.0, 0.05)
		toby.position = from.lerp(to, (floorf(walk) + pace) / TIMID) + Vector2(roundf(1.6 * sin(t * 46.0)), 0.0)
	toby.position = to
	_hug(1, Vector2.LEFT)
	if not await town.wait(0.35, run, true):
		return false
	stage.hold_frame("priest", "down", 1)
	_set_jar("jar_down_0")      # 무릎을 꿇는 그 장에 함께 놓습니다. 늦으면 그동안 단지가 보이지 않습니다
	Sound.play("bowl_down", -4.0, 0.0)
	if not await town.wait(0.7, run, true):
		return false
	_stand("priest", Vector2(-0.3, -1))
	return await town.wait(0.3, run, true)


## 옆까지, 바닥까지, 바깥까지 핥습니다.
func _lick(run: int) -> bool:
	_pose_as("lie", 0, -3.0)
	_dust(position + Vector2(0, 10), Vector2(250, 62), 30)      # 앉은 그림에서 엎드린 그림으로 바뀌는 순간을 덮습니다
	world.shake(5.0)
	Sound.play("brute_fall", -10.0, 0.0)
	if not await town.wait(0.7, run, true):
		return false
	for k in LICKS:
		_pose_as("lie", 3, 0.25)
		Sound.play("bear_lick", 0.0, 0.14)
		_set_jar("jar_down_0" if k < 3 else "jar_down_1" if k < 6 else "jar_down_2")
		var jar: Prop = _jar["jar_down_0" if k < 3 else "jar_down_1" if k < 6 else "jar_down_2"]
		jar.tilt(0.14 * (-1.0 if k % 2 == 0 else 1.0))
		if not await town.wait(0.17, run, true):
			return false
		_pose_as("lie", 0)
		jar.tilt(0.0)
		if not await town.wait(0.15, run, true):
			return false
	return await town.wait(0.4, run, true)


## 곰의 눈꺼풀이 내려옵니다. 모루가 하품합니다. 리드도 하품합니다. 토비만 모릅니다.
func _yawns(run: int) -> bool:
	_pose_as("sit", 0, 2.4)
	_dust(position + Vector2(0, 10), Vector2(270, 60), 24)
	_shed(10, 200.0, 200.0)
	if not await town.wait(0.9, run, true):
		return false
	_pose_as("nod", 0, -0.5)
	world.hero.facing = Vector2.DOWN      # 하품은 앞모습뿐입니다
	stage._flow("hero", "stretch", YAWN, 0.13, town.act_out.bind("hero", ""))
	if not await town.wait(1.5, run, true):
		return false
	town.folk.reed.facing = Vector2.DOWN
	stage._flow("reed", "yawn", [0, 1, 1, 1, 1, 1, 2, 2, 2, 2], 0.22, town.act_out.bind("reed", ""))
	_pose_as("sit", 0, 0.4)
	Sound.play("bear_yawn", -9.0, 0.0)
	if not await town.wait(1.5, run, true):
		return false
	_pose_as("nod", 0, -0.5)
	return await town.wait(0.6, run, true)


## 쿠웅. 곰의 턱이 땅에 내려앉습니다.
func _thud(run: int) -> bool:
	if not await town.wait(0.5, run, true):
		return false
	_pose_as("lie", 1, -3.2)
	world.shake(13.0)
	world.splash(position + Vector2(0, 40), Vector2.UP, 50, 1.1, SnowArt.BURST)
	_shed(14, 260.0, 250.0)
	_sway = 0.6
	Sound.play("brute_fall", 1.0, 0.0)
	stage.hold_frame("priest", "read", 3)
	return await town.wait(1.2, run, true)


# --- 깨우러 올게 ---

## 곰의 코앞에 앉아 손을 무릎에 둡니다.
func _sit_down() -> void:
	stage.fade_out(world.hero)
	town.act_out("hero", "sit")
	stage.fade_in(world.hero)


## Q 를 누를 때마다 장갑 낀 손으로 콧등을 쓸어 줍니다. 그때마다 커다란 눈이 조금씩 감깁니다.
func _stroke(run: int) -> bool:
	_asking = true
	for k in STROKES:
		world.coach.ask("soothe")
		_pressed = false
		while not _pressed:
			if not await town._frame(run):
				return _let_go()
		world.coach.ask("")
		Sound.play("cloth_wipe", -12.0 - 2.0 * k, 0.05)
		if k == 0:      # 무릎에 있던 손을 내밉니다
			stage.fade_out(world.hero)
			stage.fade_in(world.hero)
		for frame: int in [0, 1]:      # 셋째 장의 손은 입까지 내려갑니다
			stage.hold_frame("hero", "stroke", frame)
			if frame == 1:
				town.glass.turn("eye_%d" % (k + 1))
				if k == STROKES - 1:
					_pose_as("lie", 2)
			if not await town.wait(0.35 if frame == 0 else 0.6, run, true):
				return _let_go()
	_let_go()
	world.coach.did("soothe")
	if not await town.wait(0.9, run, true):
		return false
	town.glass.look("")
	return true


func _let_go() -> bool:
	_asking = false
	world.coach.ask("")
	return false


## 길게 숨을 내쉽니다. 모루가 손을 거두고, 등에 걸려 있던 담요가 미끄러져 토비의 발치에 떨어집니다.
func _sigh(run: int) -> bool:
	_sit_down()
	_pose_as("lie", 2, 0.6)
	Sound.play("bear_huff", -7.0, 0.0)
	stage.later().tween_property(self, "_tall", 0.975, 1.8).set_trans(Tween.TRANS_SINE)
	for k in 8:
		world.steam(position + Vector2(8 + randf_range(-16, 16), -30), 2)
		if not await town.wait(0.16, run, true):
			return false
	_slide = [position + _top(), _at("fallen") + Vector2(0, -10), 0.0]
	if not await town.until(func() -> bool: return _slide.is_empty(), 2.0, run):
		return false
	return await town.wait(0.6, run, true)


## 담요를 주워 한참 내려다봅니다.
func _fold(run: int) -> bool:
	town.folk.priest.facing = Vector2.DOWN
	stage.hold_frame("priest", "down", 1)
	if not await town.wait(0.45, run, true):
		return false
	_fallen.visible = false
	Sound.play("cloth_wipe", -7.0)
	stage.hold_frame("priest", "fold", 0)
	return await town.wait(2.0, run, true)


## 곰의 코 위에 덮어 줍니다. 그 커다란 얼굴에서 겨우 코만 덮입니다.
func _cover(run: int) -> bool:
	town.folk.priest.facing = Vector2.LEFT
	stage.hold_frame("priest", "lay", 0)
	if not await town.wait(0.9, run, true):
		return false
	_cloth.visible = true
	Sound.play("cloth_wipe", -5.0)
	stage.hold_frame("priest", "lay", 1)
	if not await town.wait(1.3, run, true):
		return false
	_stand("priest", Vector2.LEFT)
	return await town.wait(0.5, run, true)


# --- 돌아누우면 ---

## 드르르르……. 눈보라가 다시 입니다. 셋이 팔로 얼굴을 가립니다.
func _snore(run: int) -> bool:
	_tall = 1.0
	_calm = false
	world.gale.breathe(true)
	world.breeze.let_snow(-1.0, 1.2)
	world.daylight.turn("white", 1.6)
	Sound.play("mountain_snore", 2.0, 0.0)
	_rumble = 0.35
	world.shake(4.0)
	if not await town.wait(0.7, run, true):
		return false
	for id: String in ["hero", "reed", "priest"]:
		town.who(id).facing = Vector2.UP
		stage.hold_frame(id, "brace", 0)
	return await town.wait(1.2, run, true)


## 쿠우우웅. 옆으로 돌아눕습니다. 땅이 울려 셋이 나란히 엉덩방아를 찧고, 코골이도 바람도 뚝 멎습니다.
func _over(run: int) -> bool:
	_rumble = 0.0
	var from := position
	Sound.play("bear_groan", -2.0, 0.0)
	_pose_as("lie", 2, 1.4)
	var roll := stage.later()
	roll.tween_method(func(x: float) -> void:
		position = from.lerp(_at("side"), x)
		_up = 46.0 * sin(x * PI)
		_lean = lerpf(0.0, -0.2, x * 2.0) if x < 0.5 else lerpf(0.18, 0.0, x * 2.0 - 1.0)
		if x >= 0.5 and _pose != "side":
			_pose_as("side"), 0.0, 1.0, ROLL).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if not await town.wait(ROLL, run, true):
		return false
	_up = 0.0
	_lean = 0.0
	_flat_speed = -3.4
	_print.visible = true      # 눈이 걷히며 새싹이 드러납니다
	_print.modulate.a = 0.0
	stage.later().tween_property(_print, "modulate:a", 1.0, 0.55).set_delay(0.12)
	stage.later().tween_property(_bed, "modulate:a", 0.0, 0.55).set_delay(0.12)
	_sway = 1.0
	world.shake(18.0)
	_dust(position + Vector2(0, 26), Vector2(300, 34), 22)
	_dust(_at("home") + Vector2(0, 10), Vector2(270, 120), 26)
	Sound.play("brute_fall", 3.0, 0.0)
	Sound.play("host_fall", -6.0, 0.0)
	for id: String in ["hero", "reed", "priest"]:
		town.who(id).facing = Vector2.UP
		stage._flow(id, "flop", [0, 1, 2, 3, 4, 5, 6], 0.07)      # 5, 6 까지 가야 몸이 땅에 닿습니다. 4 에서는 리드가 20px 떠 있습니다
	world.gale.breathe(false)
	world.breeze.let_snow(0.0, 1.5)
	return await town.wait(1.9, run, true)


## 저녁 햇살이 들고, 고갯길을 막고 있던 눈 둔덕이 그 울림에 무너져 내려 길이 저 위까지 드러납니다.
func _open(run: int) -> bool:
	if not await town.wait(2.9, run, true):
		return false
	Sound.play("snow_avalanche", -7.0, 0.0)
	world.shake(5.0)
	for drift in _drifts:
		for k in 20:      # 위에서부터 덩어리로 부서져 내리며 주저앉습니다
			var x := randf_range(-1.0, 1.0)
			_clumps.append({"at": drift.position + Vector2(x * 210.0, -190.0 * (1.0 - 0.75 * x * x) * randf_range(0.5, 1.0)), "way": Vector2(randf_range(-170, 170), randf_range(-160, 20)), "kind": _lump(), "size": randf_range(0.45, 0.95),
				"floor": drift.position.y + randf_range(-20, 60), "lean": randf_range(-0.4, 0.4), "wait": randf() * 0.85})
		var sink := stage.later()
		sink.tween_property(drift, "scale:y", 0.12, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		sink.parallel().tween_property(drift, "modulate:a", 0.0, 0.35).set_delay(0.7)
	if not await town.wait(1.1, run, true):
		return false
	for drift in _drifts:
		drift.set_broken(true)
	world.refit()
	_set_jar("")      # 카메라가 저 위를 보는 동안 토비가 챙겼습니다
	return await town.wait(1.2, run, true)


## 토비가 고갯길을 보다가, 품에서 편지를 꺼내 폅니다.
func _letter(run: int) -> bool:
	var toby: Traveler = town.folk.priest
	_stand("priest", Vector2(0.5, -1))
	if not await town.wait(1.4, run, true):
		return false
	toby.facing = Vector2.DOWN
	stage.hold_frame("priest", "mail", 0)
	if not await town.wait(0.7, run, true):
		return false
	Sound.play("page_turn", -8.0)
	stage.hold_frame("priest", "mail", 1)
	return await town.wait(1.0, run, true)


## 리드가 다가와 토비의 등을 툭 칩니다.
func _pat(run: int) -> bool:
	var toby: Traveler = town.folk.priest
	town.send("reed", toby.position + Vector2(-62, 4), Vector2.RIGHT, 130.0)
	if not await town.until(town.arrived, 2.0, run):
		return false
	town.folk.reed.facing = Vector2.RIGHT
	for frame in town.folk.reed.figure.row_frames("knock", Vector2.RIGHT):
		stage.hold_frame("reed", "knock", frame)
		if frame == 3:
			toby.leap(toby.position + Vector2(6, 0), Callable(), 6.0, 0.16)
			Sound.play("knock", -12.0)
			stage.hold_frame("priest", "mail", 2)
		if not await town.wait(0.11, run, true):
			return false
	town.act_out("reed", "")
	return await town.wait(0.4, run, true)
