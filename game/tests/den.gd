extends "res://tests/bot.gd"
## 큰 공터의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=cave --den [--lazy] [--shots=폴더]
## 첫 방의 보초를 남기고 공터로 넘어가기 → 노닥거리는 졸개를 비추는 연출과 대사 → 한 번 쓰러져 어귀에서 연출 없이 다시 하기 → 이기기 → 불길이 갈라지며 우두머리가 드러나는 연출 → 대화 창과 일러스트 → 싸움 시작.
## --lazy 는 대사를 눌러 넘기고 느리게 싸웁니다.
## 끝까지 가면 DEN OK, 어긋나면 DEN FAIL.

const MOST := 230.0

var _part := "enter"
var _said: Array[String] = []
var _music := false
var _scene_time := 0.0
var _fight_time := 0.0
var _next := 0.0
var _n := 0
var _seen := false
var _told: Array[String] = []
var _shot_of: Array[String] = []
var _reveal_time := 0.0


func think(dt: float) -> Vector2:
	var hero := world.hero
	_tap -= dt
	_done += dt
	if hero.hp < _last_hp:
		_hits += 1
	_last_hp = hero.hp
	_next -= dt
	if _shots != "" and _next <= 0.0 and _part != "enter":
		_next = 0.35 if world.cinema.busy else 0.6
		_n += 1
		_shot("%s_%03d" % [_part, _n])
	if world.clock > MOST:
		return _end("FAIL %s 에서 멈춤 %s 적 %d" % [_part, hero.position, world.foes.size()], 1)
	match _part:
		"enter":
			if world._data.has("ghost"):
				if world.clock < 0.1:
					hero.position = Vector2(950, 300)
				return Vector2.UP
			if world._data.picture != "den.png":
				return _end("FAIL 공터가 아닌 맵으로 넘어감", 1)
			if world.foes.size() != world._data.fights[0].enemies.size() or not world.foes.all(func(f: Bandit) -> bool: return f.seated):
				return _end("FAIL 졸개가 모두 앉아 있지 않음", 1)
			_part = "scene"
		"scene":
			for text: String in world.speech.showing():
				if not _said.has(text):
					_said.append(text)
			if world.cinema.busy:
				_scene_time += dt
				if not world.speech.in_frame():
					return _end("FAIL 말풍선이 화면 밖이나 검은 띠에 가려짐: %s" % [world.speech.showing()], 1)
				if _lazy and _tap <= 0.0:      # 서툰 봇은 말을 하나씩 넘깁니다
					_tap = 0.5
					world.cinema.skip()
				if _scene_time > 30.0:
					return _end("FAIL 연출이 끝나지 않음", 1)
				if world.fighting or hero.hp < Rules.HERO.hp:
					return _end("FAIL 연출 중에 싸움이 시작됨", 1)
				return Vector2.ZERO
			if _scene_time == 0.0:
				return Vector2.UP
			var scene: Dictionary = world._data.fights[0].scene
			for line: Array in scene.chat + scene.notice:
				if not _said.has(line[1]):
					return _end("FAIL 나오지 않은 말: " + line[1], 1)
			for line: Array in scene.reply:
				if not _said.has(line[0]):
					return _end("FAIL 나오지 않은 말: " + line[0], 1)
			if not world.fighting:
				return Vector2.ZERO
			if Sound.music_id != world._data.fights[0].music[0]:
				return _end("FAIL 싸움의 음악이 아님 " + Sound.music_id, 1)
			print("연출 %.1f초" % _scene_time)
			_part = "fall"
			_done = 0.0
		"fall":
			if hero.alive() and _done < 3.0:
				return battle() if world.fighting else Vector2.ZERO
			if hero.alive() and world.deaths == 0:
				hero.safe = 0.0
				hero.take(999.0, Vector2.DOWN)
				return Vector2.ZERO
			if world.deaths > 0 and hero.alive():
				if world.foes.size() != world._data.fights[0].enemies.size() or world.foes.any(func(f: Bandit) -> bool: return f.seated or f.awake):
					return _end("FAIL 다시 할 때의 졸개가 다름", 1)
				_part = "again"
				_done = 0.0
				_hits = 0
				_last_hp = hero.hp
		"again":
			if world.cinema.busy:
				return _end("FAIL 이미 본 연출이 다시 나옴", 1)
			if world.fight == 1:
				_part = "won"
				_fight_time = _done
				_done = 0.0
				return Vector2.ZERO
			var move := battle()
			return Vector2.UP if move == Vector2.INF else move
		"won":
			if _done > 1.2:
				if Sound.music_id != world._data.fights[1].entrance[0]:
					return _end("FAIL 이긴 뒤 우두머리가 나타나는 곡으로 바뀌지 않음 " + Sound.music_id, 1)
				if world.ending.beat == "" or not world.over:
					return _end("FAIL 우두머리의 등장 연출이 시작되지 않음", 1)
				_part = "reveal"
				_done = 0.0
				_hits = 0
		"reveal":
			# 불길이 갈라지고 우두머리가 드러난 뒤 대화 창으로 말을 나누고, 대화가 끝나면 바로 싸움이 시작됩니다
			var chief := world.chief()
			var talk: Array = world._data.fights[1].get("talk", [])
			if world.ending.beat == "chief":
				_seen = true
				if not Names.known("chief"):
					return _end("FAIL 졸개가 떠드는 말에서 우두머리의 이름을 듣지 못함", 1)
			var saying := world.dialog.showing()
			if saying != "" and not _told.has(saying):
				_told.append(saying)
				_tap = 1.2 if _lazy else 0.5
				if not Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).encloses(world.dialog.place()):
					return _end("FAIL 대화 창이 화면 밖으로 나감", 1)
			if saying != "" and world.dialog.full() and _tap <= 0.0:
				if _shots != "" and not _shot_of.has(saying):
					_shot_of.append(saying)
					_shot("talk_%02d" % _shot_of.size())
				else:
					world.dialog.press()
			if _hits > 0 or (world.fighting and world.over):
				return _end("FAIL 등장 연출 중에 맞거나 싸움이 시작됨", 1)
			if _done > 60.0:
				return _end("FAIL 등장 연출이 끝나지 않음 (%s)" % world.ending.beat, 1)
			if not world.over:
				if not _seen or chief == null or chief.modulate.a < 0.95:
					return _end("FAIL 우두머리가 드러나지 않은 채 끝남", 1)
				for line: Array in talk:
					if line[1] != "" and not _told.has(line[1]):
						return _end("FAIL 나오지 않은 말: " + line[1], 1)
				if world.dialog.open:
					return _end("FAIL 대화 창이 닫히지 않음", 1)
				_reveal_time = _done
				_part = "begin"
				_done = 0.0
		"begin":
			if world.fighting and Sound.music_id == world._data.fights[1].music[0]:
				return _end("OK scene=%.1f fight=%.1f reveal=%.1f lines=%d hp=%d deaths=%d" % [_scene_time, _fight_time, _reveal_time, _told.size(), hero.hp, world.deaths], 0)
			if _done > 1.5:
				return _end("FAIL 대화가 끝났는데 싸움이 시작되지 않음 (%s)" % Sound.music_id, 1)
	return Vector2.ZERO


func _end(text: String, code: int) -> Vector2:
	print("DEN " + text)
	get_tree().quit(code)
	return Vector2.ZERO
