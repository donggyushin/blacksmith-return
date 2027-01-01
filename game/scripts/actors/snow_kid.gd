class_name SnowKid
extends RefCounted
## 눈싸움을 하는 한 사람의 공통: 쌓인 눈, 손에 뭉쳐 둔 눈뭉치, 맞고 넘어지고 눈사람이 되는 것과 그 몸짓. 모루는 snow_hero.gd, 스스로 움직이는 셋은 snow_mind.gd 가 이어받습니다.
## 몸(who)은 늘 있던 그 사람이고, 여기서는 자리와 몸짓만 정해 줍니다. 값은 rules.gd 의 SNOW 와 SNOW_FOLK 입니다.
##
## state: free 마음대로 움직임, hold 눈을 뭉치며 걷는 중(모루), wind 던지려고 젖히는 중, toss 던진 뒤, scoop 눈을 푸는 중, flinch 움찔함, fall 벌러덩, heap 나무에서 쏟아진 눈에 허리까지 파묻힘, frozen 눈사람, brush 짝을 털어 주는 중, done 판이 끝남
##        foul 대검에 손을 댐(모루), rush 막아 주러 달려옴, wall 짐으로 막는 중, gasp 곰을 돌아봄(토비), gape 떠는 나무를 올려다봄, cry "뒤에 곰이다!"(리드), act 마지막 판의 연출을 따르는 중(world/snow_last.gd)
##
## 던지는 그림은 pack(0~3 눈을 떠서, 4~7 다짐), throw(0~2 젖힘, 3 이 시작되는 순간에 손을 떠남), heave(0~1 배에 안음, 2~4 머리 위, 5 에 손을 떠남)이고 tools/art/snow_sheets.py 와 snow_toby.py 가 만듭니다.
## 공이 손을 떠나는 자리는 assets/characters/<이름>/hand.json 입니다.

const STILL := ["wind", "toss", "scoop", "flinch", "fall", "heap", "frozen", "brush", "foul", "gasp", "gape", "cry"]      # 이 동안에는 제자리에 멈춰 있습니다. 맞힐 때입니다
const GROUNDED := ["flinch", "fall", "heap", "frozen", "done"]                        # 이 동안에는 아무것도 하지 못합니다
const SHEETS := {"hero": "hero_bare"}      # 시트의 이름이 id 와 다른 사람
const MOTIONS := ["throw", "pack", "hurt", "heave", "flop", "down", "rise"]      # 네 사람이 모두 쓰는 몸짓. 먼저 쓰일 것부터
const MORE := {"hero": ["roll", "brush"], "priest": ["shield", "panic"]}      # 그 사람만 쓰는 몸짓
## 눈더미에 허리까지 파묻혀 버둥거리는 그림: [동작, 되풀이할 장, 1초에 넘기는 장]. 모두 앞을 봅니다. 모루는 두 팔을 휘젓고, 리드는 두 팔을 벌리고, 에일라는 두 손으로 눈을 짚고, 토비는 두 손을 듭니다.
const BURIED := {"hero": ["stretch", [3, 4, 5, 4], 14.0], "reed": ["stop", [0], 1.0], "elf": ["swing", [0, 4, 8, 12], 9.0], "priest": ["panic", [3, 5, 7, 9], 12.0]}
const LUMP := preload("res://assets/props/snow_lump_a.png")
const FASTEST := 900.0    # 움직이는 빠르기를 잴 때의 끝. 자리를 옮겨 세운 것을 달린 것으로 보지 않게 합니다

static var _hands := {}   # 사람마다 읽어 둔 hand.json

var field: Snowfight
var who: Node2D
var id := ""
var team := 0             # 0 모루의 편, 1 상대
var snow := 0
var hands := 3
var state := "free"
var t := 0.0
var safe := 0.0           # 맞아도 더 쌓이지 않는 남은 시간
var big := false          # 젖히고 있는(막 던진) 것이 큰 것인지
var loosened := 0.0       # 눈사람이 풀린 정도 0~1
var drift := Vector2.ZERO      # 지금 움직이는 빠르기(화면). 옮겨 갈 자리를 짚을 때 씁니다
var won := false
## 시험이 읽는 셈.
var tally := {"thrown": 0, "hit": 0, "moving": 0, "taken": 0, "frozen": 0, "freed": 0}
var _lump := Sprite2D.new()
var _blow := Vector2.ZERO      # 맞아서 밀려나는 쪽(화면)
var _was := Vector2.ZERO
var _pop := 0.0           # 눈덩이가 막 생겨 부푸는 정도
var _flake_in := 0.0


func setup(field_: Snowfight, who_: Node2D, id_: String, team_: int, at: Vector2) -> void:
	field = field_
	who = who_
	id = id_
	team = team_
	hands = Rules.SNOW.hands
	who.position = at
	_was = at
	who.facing = Vector2(-field.home[team], 0.0)
	_lump.texture = LUMP
	_lump.centered = false
	_lump.offset = Vector2(-_lump.texture.get_width() * 0.5, -_lump.texture.get_height() + 6.0)
	_lump.visible = false
	who.add_child(_lump)


## 네 사람이 판에서 쓰는 시트 모두 [시트의 이름, 동작]. 먼저 쓰일 것부터이고, trees 는 눈을 쏟는 나무가 있는 판인지입니다.
static func needs(trees: bool) -> Array:
	var out := []
	for motion: String in MOTIONS:
		for one: String in BURIED:
			out.append([SHEETS.get(one, one), motion])
	for one: String in BURIED:
		for motion: String in MORE.get(one, []) + ([BURIED[one][0]] if trees else []):
			out.append([SHEETS.get(one, one), motion])
	return out


func sheet_name() -> String:
	return SHEETS.get(id, id)


## 판이 끝나 본디 모습으로 돌려놓습니다.
func leave() -> void:
	_lump.queue_free()
	who.staged = ""
	_stand_straight()
	field.world.coat.flatten(who, false)
	field.world.coat.shake(who, minf(field.world.coat.of(who), float(Rules.SNOW.left) / Rules.SNOW.full))


func figure() -> Figure:
	return who.get("figure")


func enter(next: String) -> void:
	state = next
	t = 0.0


## 멈춰 있는지. 던지는 쪽은 이때를 노립니다.
func still() -> bool:
	return state in STILL


## 몸을 굽혀 눈뭉치가 머리 위로 지나가는지(구르는 동안).
func ducking() -> bool:
	return false


## 몸을 던지고 있는지(구르기, 몸을 던져 비키기). 이때 나무에 부딪히면 눈이 쏟아집니다.
func darting() -> bool:
	return false


func mate() -> SnowKid:
	for kid in field.kids:
		if kid != self and kid.team == team:
			return kid
	return null


func step(dt: float) -> void:
	t += dt
	safe = maxf(0.0, safe - dt)
	_pop = maxf(0.0, _pop - dt * 4.0)
	drift = drift.lerp(((who.position - _was) / maxf(dt, 0.001)).limit_length(FASTEST), 1.0 - exp(-14.0 * dt))
	_was = who.position
	match state:
		"flinch":
			if t >= Rules.SNOW.flinch:
				enter("free")
		"fall":
			if t - dt < 0.18 and t >= 0.18:      # 등이 눈밭에 닿습니다
				field.burst(who.position, 6.0, Vector2.ZERO, 22, 0.7)
				Sound.play("snow_hit_big", -12.0, 0.08)
				if field.world.tracks:
					field.world.tracks.fall(who.position, _blow)
			if t >= Rules.SNOW.fall:
				safe = maxf(safe, Rules.SNOW.fall_safe)
				enter("free")
		"heap":
			if t >= Rules.SNOW.heap:
				field.burst(who.position, 40.0, Vector2.ZERO, 24, 0.75)
				Sound.play("snow_hit_big", -13.0, 0.1)
				safe = maxf(safe, Rules.SNOW.fall_safe)
				enter("free")


## aim(화면의 자리)으로 던집니다.
func throw_at(aim: Vector2, big_: bool, lob := false) -> void:
	big = big_
	hands -= 1
	tally.thrown += 1
	who.facing = (aim - who.position).normalized()
	field.launch(self, who.position + Rules.screen(Rules.ground(who.facing).normalized() * 16.0), aim, big, lob, who.position + hand(sheet_name(), "heave" if big else "throw", who.facing))
	enter("toss")
	Sound.play("snow_throw", -5.0 if big else -7.0, 0.1)


## 공이 손을 떠나는 자리. 발에서 잰 것입니다. sheet 는 인물 폴더의 이름(hero_bare, reed …), motion 은 throw 나 heave 입니다. 장면에서도 씁니다.
static func hand(sheet: String, motion: String, facing: Vector2) -> Vector2:
	if not _hands.has(sheet):
		_hands[sheet] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/%s/hand.json" % sheet))
	var table: Dictionary = _hands[sheet]
	if not table.has(motion):
		return Vector2(0, -Rules.SNOW.low)
	var way: String = Figure.ROWS_ALL[posmod(2 - roundi(Rules.ground(facing).angle() / (PI / 4.0)), 8)]
	return Vector2(table[motion][way][0], table[motion][way][1])


## ball 에 맞았습니다. 쌓인 눈의 양을 돌려줍니다(쌓이지 않았으면 0). 넘어져 있는 사람에게도 쌓이지만, 벌떡 일어나지는 않습니다.
func take(ball: Snowball) -> int:
	if state == "frozen" or safe > 0.0:
		return 0
	var lying := state in ["fall", "heap"]
	if not lying:
		_blow = Rules.screen(ball.velocity().normalized())
	var much: int = Rules.SNOW.big if ball.big else Rules.SNOW.small
	tally.taken += much
	_pile(much)
	if not lying:
		who.slide = _blow.normalized() * float(Rules.SNOW.big_push if ball.big else Rules.SNOW.push) * Actor.SLIDE_DRAG
	_drop()
	if snow >= Rules.SNOW.full:
		freeze()
	elif not lying:
		who.facing = -_blow.normalized()      # 던진 쪽을 보며 움찔합니다
		enter("fall" if ball.big else "flinch")
	return much


## 나무에서 쏟아진 눈에 파묻혔습니다. 쌓인 눈의 양을 돌려줍니다. 구르고 있으면 빠져나갑니다.
func bury() -> int:
	if state == "frozen" or safe > 0.0 or ducking():
		return 0
	var much: int = Rules.SNOW.tree
	tally.taken += much
	_pile(much)
	_drop()
	_pop = 1.0
	if snow >= Rules.SNOW.full:
		freeze()
	else:
		enter("heap")
	return much


## 몸에 눈이 much 만큼 더 쌓입니다.
func _pile(much: int) -> void:
	var was := snow
	snow = maxi(snow, mini(snow + much, field.most(self)))
	field.world.coat.lay(who, float(snow - was) / Rules.SNOW.full)


## 손에 든 것을 떨어뜨립니다.
func _drop() -> void:
	pass


func freeze() -> void:
	tally.frozen += 1
	loosened = 0.0
	_pop = 1.0
	enter("frozen")
	field.froze(self)


## 눈을 털고 풀려납니다.
func thaw() -> void:
	snow = Rules.SNOW.left
	tally.freed += 1
	field.world.coat.shake(who, float(snow) / Rules.SNOW.full)
	safe = maxf(safe, Rules.SNOW.fall_safe)
	enter("free")
	field.shatter(who.position, 0.9)
	Sound.play("snow_hit_big", -9.0)


## 눈사람이 된 짝을 dt 초만큼 털어 줍니다.
func brush(dt: float) -> void:
	var other := mate()
	who.facing = (other.who.position - who.position).normalized()
	other.loosened = minf(1.0, other.loosened + dt / float(Rules.SNOW.brush))
	_flake_in -= dt
	if _flake_in <= 0.0:
		_flake_in = 0.16
		Sound.play("snow_pack", -16.0, 0.25)
		field.world.splash(other.who.position + Vector2(randf_range(-30, 30), randf_range(-110, -40)), who.facing, 3, 0.35, SnowArt.BURST)


# --- 몸짓 ---

func _stand_straight() -> void:
	figure().rotation = 0.0
	figure().scale = Vector2.ONE
	figure().position = Vector2.ZERO


func pose() -> void:
	_stand_straight()
	field.world.coat.flatten(who, state == "fall" and t > 0.16 and t < float(Rules.SNOW.fall) - 0.18)
	_lump.visible = state in ["frozen", "heap"] or (state == "done" and snow >= Rules.SNOW.full)
	if _lump.visible and state != "heap":
		_stand_buried()
		return
	match state:
		"wind":
			_wind_up(clampf(t / _windup(), 0.0, 1.0))
		"toss":
			_follow()
		"scoop":
			_dig(clampf(t / _scoop_time(), 0.0, 1.0))
		"flinch":
			_flinch(clampf(t / Rules.SNOW.flinch, 0.0, 1.0))
		"fall":
			_lie()
		"heap":
			_struggle(clampf(t / float(Rules.SNOW.heap), 0.0, 1.0))
		"brush":
			_play("brush" if figure().row_frames("brush", who.facing) > 0 else "throw", 8 + int(t * 14.0) % 6 if figure().row_frames("brush", who.facing) > 0 else 5 + int(t * 9.0) % 2)
		"done":
			_play("idle", int(field.clock * 6.0) % maxi(figure().row_frames("idle", who.facing), 1), field.last.glance(self) if field.last else Vector2.DOWN)
			if won:
				figure().position.y = -absf(sin(field.clock * 7.0 + who.get_instance_id() % 7)) * 16.0


## 눈사람: 머리만 내놓고 앞을 봅니다.
func _stand_buried() -> void:
	_play("idle", 0, Vector2.DOWN)
	var puff := 1.0 + 0.22 * _pop * sin(_pop * 9.0)
	_lump.scale = Vector2(puff, 2.0 - puff)
	_lump.position.x = roundf(sin(field.clock * 34.0) * 3.0 * clampf(loosened * 1.4, 0.0, 1.0))      # 풀려날수록 들썩입니다
	figure().position.x = _lump.position.x


## 젖히고 있는 시간(스스로 움직이는 셋).
func _windup() -> float:
	return 0.3


func _scoop_time() -> float:
	return Rules.SNOW.scoop


## 던지려고 젖히는 몸짓. x 는 0~1.
func _wind_up(x: float) -> void:
	if big:
		_play("heave", 0 if x < 0.22 else 1 if x < 0.42 else 2 if x < 0.54 else 3 + int(t * 7.0) % 2)
	else:
		_play("throw", 0 if x < 0.5 else 1 if x < 0.82 else 2)


## 던진 뒤의 몸짓.
func _follow() -> void:
	if big:
		_play("heave", 5 if t < 0.16 else 6 if t < 0.26 else 7)
	else:
		_play("throw", mini(3 + int(t / 0.055), 7))


## 허리를 굽혀 눈을 떠서(한 번) 다집니다(되풀이). x 는 0~1.
func _dig(x: float) -> void:
	_play("pack", int(x / 0.55 * 4.0) if x < 0.55 else 4 + int((x - 0.55) * _scoop_time() * 12.0) % 4)


func _flinch(x: float) -> void:
	_play("idle", 0)
	figure().rotation = 0.24 * _out() * (1.0 - x)
	figure().position.x = 5.0 * _out() * (1.0 - x)


## 허리까지 파묻혀 버둥거리다가(들썩일 때마다 조금씩 빠져나옴) 나옵니다. x 는 0~1.
func _struggle(x: float) -> void:
	var row: Array = BURIED[id]
	_play(row[0], row[1][int(t * float(row[2])) % (row[1] as Array).size()], Vector2.DOWN)
	var heave := absf(sin(x * PI * 3.0))
	figure().rotation = 0.07 * sin(x * PI * 6.0)
	figure().position = Vector2(roundf(sin(x * PI * 6.0) * 3.0), roundf(4.0 - 12.0 * heave * lerpf(0.5, 1.0, x)))
	_lump.position.x = 0.0
	_lump.scale = Vector2(1.06 + 0.10 * _pop + 0.04 * heave, lerpf(0.66, 0.50, x) - 0.14 * _pop - 0.03 * heave)


## 맞아서 넘어가는 쪽(-1 왼쪽, 1 오른쪽).
func _out() -> float:
	return signf(_blow.x) if absf(_blow.x) > 0.15 else 1.0


## 벌러덩 넘어졌다가(0~2 발이 뜸, 3~5 등이 닿고 다리가 들림, 6~7 큰대자) 거꾸로 일어납니다. 시간은 초입니다.
func _lie() -> void:
	const DOWN := [0.05, 0.11, 0.18, 0.25, 0.33, 0.41]      # 0~5 장이 끝나는 때
	const RISE := [5, 4, 2, 1, 0]
	var up := t - (float(Rules.SNOW.fall) - 0.30)
	if up >= 0.0:
		_play("flop", RISE[mini(int(up / 0.06), 4)])
		return
	var frame := 0
	while frame < DOWN.size() and t >= DOWN[frame]:
		frame += 1
	if frame >= DOWN.size():
		frame = _sprawl()
	_play("flop", frame)
	figure().position.y = -26.0 * sin(clampf(t / 0.18, 0.0, 1.0) * PI)


## 누워 있는 동안의 장.
func _sprawl() -> int:
	return 6 + int(t * 5.0) % 2


func _play(motion: String, frame: int, toward := Vector2.INF) -> void:
	if toward != Vector2.INF:
		who.facing = toward
	who.staged = motion
	who.staged_frame = frame
	figure().show_frame(motion, frame, who.facing)
