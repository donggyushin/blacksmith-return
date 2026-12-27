class_name Herd
extends CanvasLayer
## 꽃밭에서 통통 튀는 순한 슬라임들(맵 json 의 critters: [빛깔, x, y])과, 그 하나를 몰아 졸개 오크의 냄비에 담는 놀이(기획서 4.7.3).
## 처음 지나가는 맵에서는 구경거리입니다. 맵 json 에 herd({"stand": 냄비를 들고 기다릴 자리})가 있는 맵에서만, 나루터(ferry.gd)에서 졸개 오크가 따라와 냄비를 듭니다.
## 슬라임은 주인공의 반대쪽으로 달아나므로, 졸개 오크의 맞은편으로 돌아가 다가가면 냄비 쪽으로 몰립니다. 어느 빛깔이든 한 마리면 됩니다.
## 잡은 빛깔은 passage.tale["ferry"].slime 에 적고, 나루터가 이어받습니다. 사람의 생김새와 말은 나루터의 맵 json 에서 읽습니다.

const FERRY := "ferry"
const NET := [92.0, 185.0]   # 냄비로 덮을 수 있는 거리. 오래 쫓을수록 처음 값에서 끝 값으로 늘어납니다
const NET_SEC := 22.0
const CREEP := [16.0, 95.0]  # 이만큼(초) 오래 쫓으면, 졸개 오크도 냄비를 든 채 가장 가까운 슬라임에게 이 빠르기로 살금살금 다가갑니다. 그래서 아무리 서툴러도 끝내 잡습니다
const POT := 44.0            # 내리덮은 냄비가 발에서 떨어진 거리
const ENTER := 60.0          # 주인공이 꽃밭에 이만큼 다가오면 졸개 오크가 냄비를 들고 자리를 잡습니다
const LEAVE := 460.0         # 꽃밭에서 이만큼 멀어지면 다시 따라옵니다

var world: Fight
var critters: Array[Critter] = []
var runt: Traveler
## 지금의 마디: "" 구경거리, tag 졸개 오크가 따라다님, wait 냄비를 들고 기다림, catch 덮는 중. 시험이 읽습니다.
var beat := ""
var hunt := 0.0              # 쫓은 시간
var knocked := 0             # 무기로 튕겨 낸 횟수. 시험이 셉니다
var _meadow := Rect2()
var _stand := Vector2.ZERO
var _homes: Array[Vector2] = []
var _rules := {}
var _asked := 0
var _run := 0
var _fresh := false
var _face := Control.new()
var _strong: FontVariation
var _cap: StyleBoxTexture


func _ready() -> void:
	layer = 1
	_strong = Coach.font(700)
	_cap = Hud.key_box("key_small", 8, 7, 11)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	add_child(_face)


func setup(data: Dictionary) -> void:
	_meadow = Rect2(data.meadow[0], data.meadow[1], data.meadow[2], data.meadow[3])
	for row: Array in data.critters:
		var one := Critter.new()
		world.people_layer().add_child(one)
		one.setup(world, row[0], Vector2(row[1], row[2]))
		one.open = _may
		critters.append(one)
		_homes.append(one.home)
	if not data.has("herd"):
		return
	_stand = Fight._point(data.herd.stand)
	_rules = JSON.parse_string(FileAccess.get_file_as_string(Fight.MAP % FERRY)).ferry
	runt = Traveler.new()
	world.people_layer().add_child(runt)
	runt.setup(world, "reed")
	for row: Dictionary in _rules.folk:
		if row.id == _rules.shy:
			runt.outfit(row)


func reset() -> void:
	_run += 1
	hunt = 0.0
	beat = "tag" if runt else ""
	_fresh = runt != null
	for i in critters.size():
		critters[i].stay(_homes[i])


## 나루터에서 어디까지 건넜는지 이어받습니다. 리드가 이미 배에 탔거나 건너갔으면 졸개 오크만 따라와 있습니다.
func _pick_up() -> void:
	if not world.passage.tale.has("ferry"):      # 이 맵만 열어 해 볼 때입니다
		world.passage.tale["ferry"] = Ferry.after(2, _rules)
	var was: Dictionary = world.passage.tale.ferry
	if world.guest and (was.far.has("reed") or was.seats.has("reed")):
		world.guest.queue_free()
		world.guest = null
	runt.put(world.settle(world.hero.position + Vector2(74, 30)))
	runt.held = "lid" if was.slime == "" else "catch"
	runt.tag_along()
	for one in critters:
		one.visible = one.kind != was.slime


## 뛰어도 되는 자리인지. 꽃밭 안이고, 사이에 막힌 곳이 없어야 합니다.
func _may(from: Vector2, to: Vector2) -> bool:
	return _meadow.has_point(to) and world.open_line(from, to)


func step(dt: float) -> void:
	for one in critters:
		one.step(dt)
	if runt == null:
		return
	if _fresh:
		_fresh = false
		_pick_up()
	runt.step(dt)
	_face.queue_redraw()
	var hero := world.hero.position
	match beat:
		"tag":
			if _slime() == "" and _meadow.grow(ENTER).has_point(hero):
				beat = "wait"
				runt.walk(_stand, Traveler.RUN)
				_say(_rules.herd.here)
		"wait":
			if not _meadow.grow(LEAVE).has_point(hero):
				beat = "tag"
				runt.net = 0.0
				runt.tag_along()
				return
			if hunt <= 0.0 and not runt.idle():      # 아직 자리로 달려가는 중입니다
				return
			hunt += dt
			runt.net = lerpf(NET[0], NET[1], clampf(hunt / NET_SEC, 0.0, 1.0))
			var close := _closest()
			if close.grounded() and Rules.span(close.position - runt.position) < runt.net:
				_catch(close)
			elif hunt > CREEP[0]:
				runt.walk(close.position, CREEP[1])


## 주인공이 휘두른 무기(rules 의 reach, arc)나 대검의 불에 닿은 슬라임은, 베이지 않고 공처럼 튕겨 납니다. 닿은 것이 있으면 true.
func struck(rules: Dictionary) -> bool:
	var hero := world.hero
	var hit := critters.filter(func(one: Critter) -> bool: return one.visible and Rules.in_arc(hero.position, hero.facing, one.position, Critter.WIDE, rules.reach, rules.arc))
	for one: Critter in hit:
		one.bounce((one.position - hero.position).normalized() if one.position != hero.position else hero.facing)
	knocked += hit.size()
	return not hit.is_empty()


## 졸개 오크에게 가장 가까운 슬라임.
func _closest() -> Critter:
	var out := critters[0]
	for one in critters:
		if Rules.span(one.position - runt.position) < Rules.span(out.position - runt.position):
			out = one
	return out


func _slime() -> String:
	return world.passage.tale.ferry.slime


## 졸개 오크가 뛰어들어 냄비로 덮습니다.
func _catch(one: Critter) -> void:
	_run += 1
	var run := _run
	beat = "catch"
	world.over = true
	world.hero.enter("idle")
	runt.net = 0.0
	one.open = func(_from: Vector2, _to: Vector2) -> bool: return false      # 제자리에서만 튑니다
	runt.motion = "slam"      # 넷째 장에 냄비가 땅에 닿습니다. 발 앞에 놓이므로 그만큼 못 미쳐 내려섭니다
	runt.leap(one.position - (one.position - runt.position).normalized() * POT, Callable(), 90.0, 0.34)
	if not await _wait(0.34, run):
		return
	one.visible = false
	one.open = _may
	Sound.play("pot_clang")
	world.shake(6.0)
	world.dust(one.position, 12)
	if not await _wait(0.8, run):
		return
	runt.motion = ""
	runt.held = "catch"
	runt.glee = 1.0
	_say(_rules.herd.got)
	if not await _wait(1.5, run):
		return
	runt.glee = 0.0
	runt.tag_along()
	world.passage.tale.ferry.slime = one.kind
	world.over = false
	beat = "tag"
	_say(_rules.herd.home, 0.2)


func _say(line: Array, after := 0.01) -> void:
	world.speech.say(runt if line[0] == "runt" else world.hero, line[1], after, Speech.reading(line[1]))


## H 를 눌렀습니다. 리드가 곁에 없으면 주인공이 혼자 생각합니다.
func hint() -> void:
	if runt == null or _slime() != "" or world.over:
		return
	var rows: Array = _rules.herd.hints[0 if world.guest else 1]
	var said: String = rows[mini(_asked, rows.size() - 1)]
	_asked += 1
	world.speech.clear()
	world.speech.say(world.guest if world.guest else world.hero, said, 0.01, Speech.reading(said) + 1.2)


func _wait(sec: float, run: int) -> bool:
	while sec > 0.0:
		await get_tree().process_frame
		if run != _run:
			return false
		if not get_tree().paused:
			sec -= minf(get_process_delta_time(), 1.0 / 30.0)
	return true


func _paint() -> void:
	if runt and not _fresh and _slime() == "" and not world.over and not world.passage.busy:
		FerryPanel.hint_key(_face, _strong, _cap, Vector2(_face.size.x * 0.5 - 38.0, FerryPanel.TOP + 12.0), hunt > 40.0 and _asked == 0, world.clock)
