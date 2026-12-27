extends Node
## 우두머리가 돌아오는 장면의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=den_back --fight=2 --comeback [--shots=폴더]
## 보초들을 이긴 자리 여러 곳에서 장면을 틀어 봅니다: 대사의 차례 → 세 사람이 제자리에 서고 모두 화면 안에 있는지 → 말이 끝나자마자 싸움이 시작되고 동행이 물러나는지
## → 대검의 열과 남은 불, 체력이 그대로인지 → 쓰러져 다시 할 때 장면이 되풀이되지 않는지 → 장면 도중에(걸어 나올 때, 대검을 치켜들었을 때) 처음부터 다시 해도 말짱한지
## → 마지막 보초와 함께 쓰러졌으면, 일어난 뒤에 장면을 보여 주는지.
## 끝까지 가면 COMEBACK OK, 어긋나면 COMEBACK FAIL.
##   --at=x,y       그 자리 한 곳에서만 틉니다.
##   --every=0.1    장면을 처음부터 끝까지 그 간격(초)으로 찍습니다. 주지 않으면 말이 다 나온 때마다 한 장씩 찍습니다.
##   --read=0.6     말이 다 나온 뒤 넘기기까지의 시간(초).

## 이긴 자리 [주인공 x, y, 대검에 남은 불]. 한가운데, 서쪽 끝, 동쪽 끝, 북쪽 길의 앞, 남쪽 길, 우두머리가 설 자리.
const WON := [[1320, 1400, 0.0], [520, 1200, 3.0], [2080, 1180, 0.0], [1300, 780, 2.0], [1300, 1880, 0.0], [1395, 1240, 0.0]]
const HEAT := 0.37
const HP := 64.0

var world: Fight
var _shots := ""
var _every := 0.0
var _read := 0.25
var _tries: Array = WON
var _try := -1
var _part := "next"
var _time := 0.0
var _all := 0.0
var _next := 0.0
var _count := 0
var _full := 0.0
var _breaks := 0
var _said: Array[String] = []
var _beats: Array[String] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		elif arg.begins_with("--read="):
			_read = float(arg.trim_prefix("--read="))
		elif arg.begins_with("--at="):
			var at := arg.trim_prefix("--at=").split(",")
			_tries = [[float(at[0]), float(at[1]), 0.0]]


func think(dt: float) -> Vector2:
	_time += dt
	_all += dt
	if _every > 0.0 and _part in ["scene", "start"] and _all > _next:
		_next = _all + _every
		_shoot(world.comeback.beat if world.comeback.beat != "" else _part)
	if _time > 45.0:
		return _end("FAIL %d번째 자리의 %s 에서 멈춤 (%s) 주인공 %s 리드 %s" % [_try, _part, world.comeback.beat, world.hero.position, world.guest.position], 1)
	return _act(world.hero, world.guest)


func _act(hero: Hero, guest: Companion) -> Vector2:
	var rules: Dictionary = world._data.fights[2]
	var scene: Dictionary = rules.comeback
	match _part:
		"next":
			_try += 1
			if _try >= _tries.size():
				_come_from(_tries[0])
				_start("break")
				return Vector2.ZERO
			_come_from(_tries[_try])
			_start("scene")
		"scene":
			var beat := world.comeback.beat
			if beat != "" and not _beats.has(beat):
				_beats.append(beat)
			if not world.over:
				return _finished(hero, scene)
			var line := world.dialog.showing()
			if line == "" or world.dialog.passed:
				_full = 0.0
			elif world.dialog.full():
				_full += get_process_delta_time()
				if _full >= _read:
					_full = 0.0
					_said.append(line)
					if _shots != "" and _every <= 0.0:
						_shoot("line")
					var wrong := _standing(scene) if beat == "talk" else ""
					if wrong != "":
						return _end("FAIL %d번째 자리, \"%s\" 에서 %s" % [_try, line, wrong], 1)
					world.dialog.press()
		"start":
			hero.safe = maxf(hero.safe, 0.5)
			if _time < 0.6:
				return Vector2.ZERO
			if _time < 0.7 and (not world.fighting or not world.speech.showing().has(scene.shout) or Sound.music_id != rules.music[0]):
				return _end("FAIL 말이 끝난 뒤 싸움이 시작되지 않거나 리드가 외치지 않거나 곡이 그대로임 %s" % Sound.music_id, 1)
			if _time < 6.0:
				return Vector2.ZERO
			if not world.hud.visible or guest.position.distance_to(Fight._point(rules.guest)) > 40.0:
				return _end("FAIL 화면 틀이 돌아오지 않거나 리드가 물러나지 않음 %s" % guest.position, 1)
			if world.chief().moves_done == 0:
				return _end("FAIL 우두머리가 덤비지 않음", 1)
			hero.hp = 1.0
			hero.safe = 0.0
			hero.take(5.0, Vector2.DOWN)
			_start("fallen")
		"fallen":
			if _time < 2.6:
				return Vector2.ZERO
			if world.comeback.beat != "" or world.over or world.dialog.open:
				return _end("FAIL 다시 할 때 장면이 되풀이됨", 1)
			if world.fight != 2 or hero.position.distance_to(Fight._point(rules.retry)) > 30.0 or world.chief().position.distance_to(Vector2(rules.enemies[0][1], rules.enemies[0][2])) > 30.0:
				return _end("FAIL 다시 할 때의 자리가 다름 %s %s" % [hero.position, world.chief().position], 1)
			_start("next")
		"break":
			# 우두머리가 어둠에서 걸어 나오기 시작한 때와, 대검을 치켜든 때에 처음부터 다시 합니다
			if not (world.chief().treading() if _breaks == 0 else hero.staged == "overhead"):
				if world.dialog.full() and not world.dialog.passed:
					world.dialog.press()
				return Vector2.ZERO
			world.restart()
			_start("broken")
		"broken":
			if _time < 7.0:      # 처음부터 할 때는 카메라가 우두머리를 한 번 비추고 돌아옵니다
				return Vector2.ZERO
			if world.over or world.cinema.busy or world.comeback.beat != "" or hero.staged != "" or hero._hot.posing != 0 or not world.hud.visible or world.ending.visible or world.dialog.open:
				return _end("FAIL 장면 도중에 다시 시작하자 처음 모습이 아님", 1)
			_breaks += 1
			if _breaks < 2:
				_come_from(_tries[0])
				_start("break")
				return Vector2.ZERO
			world.restart()
			world._seen.clear()
			world.begin(1)
			_start("together")
		"together":
			# 주인공이 먼저 쓰러지고, 그 뒤에 남은 불에 마지막 보초가 쓰러집니다
			if _time < 0.3:
				hero.safe = 1.0
				return Vector2.ZERO
			hero.hp = 1.0
			hero.safe = 0.0
			hero.take(5.0, Vector2.DOWN)
			for foe in world.foes:
				foe.take(999.0, Vector2.DOWN, 0.0, false)
			_start("risen")
		"risen":
			if _time < 1.0 and world.comeback.beat != "":
				return _end("FAIL 쓰러져 있는데 장면이 나옴", 1)
			if _time < 3.0:
				return Vector2.ZERO
			if world.fight != 2 or not hero.alive() or world.comeback.beat == "" or not world.over:
				return _end("FAIL 함께 쓰러진 뒤 일어났는데 장면이 나오지 않음", 1)
			return _end("OK 자리 %d곳 time=%.1f" % [_tries.size(), _all], 0)
	return Vector2.ZERO


## 보초들을 막 이긴 것처럼 세워 놓고 장면을 틉니다. 동행은 보초들과 싸우는 동안 물러나 있던 자리에 있습니다.
func _come_from(won: Array) -> void:
	world._seen.clear()
	world.begin(2)
	var hero := world.hero
	hero.position = Vector2(won[0], won[1])
	hero.facing = Vector2.LEFT
	hero.hp = HP
	hero.heat = HEAT
	hero.ablaze = won[2]
	world.cut_to(world._hero_view())
	world.guest.place(Fight._point(world._data.fights[1].guest), Vector2.RIGHT)
	_said.clear()
	_beats.clear()
	if not world._come_back():
		_end("FAIL 장면이 나오지 않음", 1)


func _finished(hero: Hero, scene: Dictionary) -> Vector2:
	var want: Array = [scene.hear] + scene.talk.map(func(line: Array) -> String: return line[1])
	if _said != want or _beats != ["hush", "hear", "come", "talk"]:
		return _end("FAIL 말이나 마디의 차례가 다름 %s %s" % [_said, _beats], 1)
	if absf(hero.heat - HEAT) > 0.001 or absf(hero.ablaze - float(_tries[_try][2])) > 0.05 or hero.hp != HP or hero.staged != "":
		return _end("FAIL 장면이 끝나자 열 %.2f 불 %.1f 체력 %.0f 동작 %s" % [hero.heat, hero.ablaze, hero.hp, hero.staged], 1)
	print("%d번째 자리 %s: 장면 %.1f초" % [_try, _tries[_try], _time])
	_start("start")
	return Vector2.ZERO


## 세 사람이 제자리에 서 있고, 머리부터 발까지 검은 띠와 대화 창 사이에 보이는지. 어긋나면 무엇이 어긋났는지.
func _standing(scene: Dictionary) -> String:
	if Sound.music_id != scene.entrance[0]:
		return "나타나는 곡이 아님 " + Sound.music_id
	var open := Rect2(0, Cinema.BAR, 1280, world.dialog.place().position.y - Cinema.BAR)
	for row: Array in [["우두머리", world.chief(), scene.way[-1]], ["주인공", world.hero, scene.hero], ["리드", world.guest, scene.mate]]:
		var who: Node2D = row[1]
		if who.position.distance_to(Fight._point(row[2])) > 26.0:
			return "%s 가 제자리에 없음 %s" % [row[0], who.position]
		var view := who.get_global_transform_with_canvas()
		var head := view.origin + Vector2(0, -who.get("head") + 14.0) * view.get_scale().y      # head 는 말풍선의 꼬리라 머리보다 조금 높습니다
		if not open.has_point(view.origin) or not open.has_point(head):
			return "%s 가 화면에서 잘림 머리 %s 발 %s" % [row[0], head, view.origin]
	return ""


func _start(part: String) -> void:
	_part = part
	_time = 0.0


func _shoot(label: String) -> void:
	if _shots == "":
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%d_%04d_%s.jpg" % [_try, _count, label]), 0.92)
	_count += 1


func _end(text: String, code: int) -> Vector2:
	print("COMEBACK " + text)
	get_tree().quit(code)
	return Vector2.ZERO
