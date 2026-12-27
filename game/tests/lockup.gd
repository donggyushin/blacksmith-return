extends Node
## 우두머리를 가두는 장면의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=den_back --fight=2 --lockup [--shots=폴더]
## 공터: 이긴 자리 여러 곳에서 장면을 틀어 봅니다(동행이 곁에 서고, 세 사람이 모두 보이고, 대검이 식는지. 둘째 자리는 우두머리와 함께 쓰러진 판입니다)
## → 어두울 때 처음부터 다시 해도 말짱한지 → 어두워진 뒤 감옥(jail_back)이 열리는지.
## 감옥: 말의 차례, 말할 때마다 세 사람이 모두 보이는지, 자물쇠의 일러스트가 제때 뜨고 걷히는지, 떠나는 주인공의 장갑 낀 손이 화면 한가운데에 오는지,
## 마지막 말에서 덴 손을 보는 우두머리가 가리지 않는지, 조작이 돌아오고 대검을 들고 있는지, 동행이 앞장서 어귀에 서는지
## → 장면 도중(일러스트 위로 말이 나올 때, 우두머리가 마지막 말을 할 때)에 처음부터 다시 해도 말짱한지 → 리드를 따라 나가면 우두머리의 방(lair)에 함께 서는지.
## 감옥만: --map=jail_back --lockup. 끝까지 가면 LOCKUP OK, 어긋나면 LOCKUP FAIL.
##   --every=0.1    장면을 그 간격(초)으로 찍습니다(도중에 다시 해 보는 시험은 하지 않음). 주지 않으면 말이 다 나온 때마다 한 장씩 찍습니다.
##   --read=0.6     말이 다 나온 뒤 넘기기까지의 시간(초).

## 이긴 자리 [주인공 x, y, 우두머리 x, y]. 한가운데, 가까이, 멀리(불에 타 쓰러짐), 남쪽 끝, 서쪽 끝, 겹쳐 선 자리.
const WON := [[1320, 1400, 1395, 1240], [1300, 1130, 1300, 1040], [1000, 1250, 1500, 1050], [1300, 1880, 1200, 1700], [520, 1200, 640, 1130], [1500, 1300, 1500, 1300]]
const TOGETHER := 1        # 이 차례의 자리에서는 주인공이 우두머리와 함께 쓰러집니다
const HP := 41.0

static var _places := 0      # 맵이 바뀌면 시험도 새로 시작하므로, 공터에서 몇 자리를 봤는지와 감옥에서 걸린 시간을 들고 갑니다
static var _cell := 0.0

var world: Fight
var _shots := ""
var _every := 0.0
var _read := 0.25
var _part := "next"
var _try := -1
var _time := 0.0
var _all := 0.0
var _next := 0.0
var _count := 0
var _full := 0.0
var _breaks := 0
var _said: Array[String] = []
var _beats: Array[String] = []
var _cuts: Array[String] = []
var _hand := Vector2.INF     # 떠나는 주인공의 장갑 낀 손이 마지막으로 보인 화면의 자리


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
			_breaks = 2
		elif arg.begins_with("--read="):
			_read = float(arg.trim_prefix("--read="))
	if world._data.has("lockup"):
		_part = "cell"
		_count = 500
	elif world._data.has("finds"):
		_part = "room"


func think(dt: float) -> Vector2:
	_time += dt
	_all += dt
	var beat := world.lockup.beat
	if _every > 0.0 and _part in ["scene", "cell", "free"] and _all > _next:
		_next = _all + _every
		_shoot(beat if beat != "" else _part)
	if _time > 60.0:
		return _end("FAIL %s 에서 멈춤 (%s) 주인공 %s 리드 %s" % [_part, beat, world.hero.position, world.guest.position], 1)
	return _act(world.hero, world.guest, beat)


func _act(hero: Hero, guest: Companion, beat: String) -> Vector2:
	match _part:
		"next":
			_try += 1
			_win(WON[mini(_try, WON.size() - 1)])
			_start("scene")
		"scene":
			var scene: Dictionary = world._data.fights[2].defeat
			_note(beat)
			if beat == "dark" and world.ending._black.modulate.a > 0.95:
				if _said != _lines(scene.talk) or _beats != ["kneel", "mercy", "dark"]:
					return _end("FAIL %d번째 자리의 말이나 마디가 다름 %s %s" % [_try, _said, _beats], 1)
				if not hero.alive() or hero.ablaze > 0.0 or hero.heat > 0.0:
					return _end("FAIL %d번째 자리에서 주인공이 쓰러져 있거나 대검이 식지 않음 %.0f %.2f" % [_try, hero.hp, hero.heat], 1)
				if _try < WON.size() - 1:      # 어두워진 때에 처음부터 다시 합니다
					world.restart()
					_start("again")
				return Vector2.ZERO
			var wrong := _read_on(func() -> String: return _seen_all([world.chief(), hero, guest]) if beat == "mercy" else "")
			if wrong != "":
				return _end("FAIL %d번째 자리, %s" % [_try, wrong], 1)
			if beat == "mercy" and (guest.dashing() or guest.position.distance_to(hero.position) > 150.0):
				return _end("FAIL %d번째 자리에서 리드가 곁에 오지 않음 %s %s" % [_try, guest.position, hero.position], 1)
		"again":
			if _time < 0.4:
				return Vector2.ZERO
			if world.over or world.lockup.beat != "" or world.ending.visible or world.dialog.open or world.chief() == null or not world.chief().alive():
				return _end("FAIL 장면 도중에 다시 시작하자 처음 모습이 아님", 1)
			_places += 1
			_start("next")
		"cell":
			var scene: Dictionary = world._data.lockup
			_note(beat)
			if beat == "":
				return _freed(hero, scene)
			var cut := _shown()
			if cut != "" and (_cuts.is_empty() or _cuts[-1] != cut):
				_cuts.append(cut)
			if beat == "leave":
				_hand = hero.get_global_transform_with_canvas() * Lockup.HAND
			elif beat == "gaze" and _hand.distance_to(get_viewport().get_visible_rect().get_center()) > 40.0:
				return _end("FAIL 떠나는 주인공의 장갑 낀 손을 비추지 않음 %s" % _hand, 1)
			if _breaks < 2 and beat == ["lock", "gaze"][_breaks] and world.dialog.open and world.dialog.full():      # 말이 떠 있을 때 처음부터 다시 합니다
				world.restart()
				_breaks += 1
				if world.dialog.open or _shown() != "" or world.lockup.captive.pose != "bow" or world.lockup.beat != "open" or world.ending.zoom != Lockup.NEAR:
					return _end("FAIL 감옥에서 다시 시작하자 처음 모습이 아님 %s" % world.lockup.beat, 1)
				_start("cell")
				return Vector2.ZERO
			var wrong := _read_on(_looks.bind(beat, cut))
			if wrong != "":
				return _end("FAIL 감옥, " + wrong, 1)
		"free":
			if _time > 1.0 and (not world.hud.visible or world.ending.visible or world.cinema._tall > 0.0):
				return _end("FAIL 화면 틀이 돌아오지 않음", 1)
			if _time > 1.4 and _time < 1.5 and not world.speech.showing().has(world._data.lockup.shout):
				return _end("FAIL 리드의 말풍선이 없음", 1)
			var road: Array = world._data.lead
			if guest.position.distance_to(Fight._point(road[-1])) < 24.0 and _time > 2.0:
				_cell = _all
				_part = "away"
				_time = 0.0
			if _time > 12.0:
				return _end("FAIL 리드가 어귀까지 앞장서지 않음 %s" % guest.position, 1)
			return (guest.position + Vector2(90, 0) - hero.position).normalized() if hero.position.distance_to(guest.position) > 120.0 else Vector2.ZERO
		"away":
			return (Fight._point(world._data.exits[0].at) - hero.position).normalized()
		"room":
			if _time > 0.5:
				if not hero.has_fire() or hero.owned != ["great"] or hero.position.distance_to(guest.position) > 320.0:
					return _end("FAIL 우두머리의 방에 선 모습이 다름 %s 주인공 %s 리드 %s" % [hero.owned, hero.position, guest.position], 1)
				return _end("OK 공터 %d곳, 감옥 %.1f초, 우두머리의 방으로 함께 넘어옴" % [_places + 1, _cell], 0)
	return Vector2.ZERO


## 우두머리를 막 쓰러뜨린 것처럼 세워 놓습니다. 동행은 싸우는 동안 물러나 있던 자리에 있습니다.
func _win(won: Array) -> void:
	world._seen.clear()
	world._seen[2] = true
	world.begin(2)
	var hero := world.hero
	var boss := world.chief() as FlailChief
	hero.position = Vector2(won[0], won[1])
	hero.hp = HP
	hero.ablaze = 3.0
	boss.position = Vector2(won[2], won[3])
	boss.facing = Vector2.DOWN
	boss.ball = boss._towed()
	world.cut_to(world._hero_view())
	world.fighting = true
	boss.take(9999.0, Vector2.DOWN, 0.0, false)
	if _try == TOGETHER:
		hero.safe = 0.0
		hero.take(9999.0, Vector2.DOWN)


func _freed(hero: Hero, scene: Dictionary) -> Vector2:
	var want := _lines(scene.talk) + [scene.last[1]]
	if _said != want or _beats != ["open", "talk", "lock", "leave", "gaze"] or _cuts != ["lock"]:
		return _end("FAIL 감옥의 말이나 마디, 일러스트의 차례가 다름 %s %s %s" % [_said, _beats, _cuts], 1)
	if world.over or not hero.has_fire() or world.unarmed() or hero.hp < Rules.HERO.hp or world.lockup.captive.pose != "hand":
		return _end("FAIL 장면이 끝난 뒤의 모습이 다름 체력 %.0f 우두머리 %s" % [hero.hp, world.lockup.captive.pose], 1)
	if world.ending.brought() != ["lock"] or Ending.needs(world._data) != ["lock"]:
		return _end("FAIL 읽은 일러스트가 맵에 적힌 것과 다름 %s" % [world.ending.brought()], 1)
	print("감옥의 장면 %.1f초" % _time)
	_start("free")
	return Vector2.ZERO


## 말이 다 나오면 잠깐 읽고 넘깁니다. check 가 어긋난 점을 돌려주면 그것을 돌려줍니다.
func _read_on(check: Callable) -> String:
	var line := world.dialog.showing()
	if line == "" or world.dialog.passed:
		_full = 0.0
	elif world.dialog.full():
		_full += get_process_delta_time()
		if _full >= _read:
			_full = 0.0
			_said.append(line)
			if _shots != "" and _every <= 0.0 and _breaks in [0, 2]:
				_shoot("line")
			var wrong: String = check.call()
			if wrong != "":
				return "\"%s\" 에서 %s" % [line, wrong]
			world.dialog.press()
	return ""


## 감옥에서 말이 다 나왔을 때의 화면이 맞는지. 대화에서는 세 사람이 모두, 잠글 때는 일러스트가, 마지막 말에서는 덴 손을 보는 우두머리가 보여야 합니다.
func _looks(beat: String, cut: String) -> String:
	match beat:
		"talk":
			return _seen_all([world.lockup.captive, world.hero, world.guest])
		"lock":
			return "" if cut == "lock" else "일러스트가 없음"
		"gaze":
			return _seen_all([world.lockup.captive]) if world.lockup.captive.pose == "hand" else "우두머리가 덴 손을 보고 있지 않음"
	return "말할 때가 아님 (%s)" % beat


## 머리부터 발까지 검은 띠와 대화 창 사이에 보이는지. 어긋나면 무엇이 어긋났는지.
func _seen_all(people: Array) -> String:
	var open := Rect2(0, Cinema.BAR, 1280, world.dialog.place().position.y - Cinema.BAR)
	for who: Node2D in people:
		var view := who.get_global_transform_with_canvas()
		var head := view.origin + Vector2(0, -who.get("head") + 14.0) * view.get_scale().y
		if not open.has_point(view.origin) or not open.has_point(head):
			return "%s 가 화면에서 잘림 머리 %s 발 %s" % [who.get_script().get_global_name(), head, view.origin]
	return ""


func _shown() -> String:
	for id: String in Ending.CUTS:
		if world.ending._cuts[id].modulate.a > 0.9:
			return id
	return ""


func _note(beat: String) -> void:
	if beat != "" and (_beats.is_empty() or _beats[-1] != beat) and not (beat == "talk" and _beats.has("lock")):
		_beats.append(beat)


static func _lines(talk: Array) -> Array[String]:
	var out: Array[String] = []
	for line: Array in talk:
		out.append(line[1])
	return out


func _start(part: String) -> void:
	_part = part
	_time = 0.0
	if part in ["scene", "cell"]:
		_said.clear()
		_beats.clear()
		_cuts.clear()
		_hand = Vector2.INF


func _shoot(label: String) -> void:
	if _shots == "":
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%04d_%s.jpg" % [_count, label]), 0.92)
	_count += 1


func _end(text: String, code: int) -> Vector2:
	print("LOCKUP " + text)
	get_tree().quit(code)
	return Vector2.ZERO
