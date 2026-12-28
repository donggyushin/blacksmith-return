extends "res://tests/town.gd"
## 여관의 저녁과 새벽(scripts/world/inn.gd, tools/art/inn.py)을 사람처럼 방향키와 Q 로 지나갑니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=inn --inn --shots=폴더
## 식당의 네 사람과 모두 이야기하고, 계단으로 가서 잠자리의 말을 듣고 마을(village_day)로 넘어가는지 봅니다. `--map=inn_morning --inn` 은 새벽의 꿈부터 계단 구멍으로 내려가기까지입니다.
##   --read=0.5  말마다 읽는 시간.  --every=0.1  촘촘히 찍음(--beat=night 는 그 장면만).  --early  자러 가려다 불려 세워지는지, 문으로 나가려다 돌아서는지도 봅니다.


static var _lines := 0      # 앞 맵에서 들은 말의 수


func run() -> void:
	_title = "INN"
	if world.place not in ["inn", "inn_morning"]:
		end("OK 지나온 맵 %s, 말 %d마디, %.0f초" % [_maps, _lines, _clock])
		return
	if world.place == "inn":
		await _evening()
	else:
		await _dawn()


func _evening() -> void:
	await wait_for("들어오라는 말", func() -> bool: return "들어와요, 들어와! 식기 전에!" in _heard, 6.0)
	await frames(50)
	shoot("hall")
	if OS.get_cmdline_user_args().has("--early"):
		if not await _pushed(Vector2(200, 700), "벌써 자려고요? 더 먹고 가요!") or not await _pushed(Vector2(800, 990), "(밖은 벌써 깜깜하네. 배도 고프고.)"):
			return
	for i in 4:
		var next := errand()
		if next == "" or not await talk(next):
			end("FAIL 이야기할 사람이 모자람: %s" % where())
			return
	if not await wait_for("위층으로 오라는 말", func() -> bool: return "방은 위층이에요. 여긴 아침이 조용해서, 늦잠 자기 좋아요." in _heard, 12.0):
		return
	await frames(40)
	shoot("rooms")
	if not await go(func() -> Vector2: return Vector2(200, 690), func() -> bool: return town.playing == "night"):
		return
	if not await _listen("night"):
		return
	_lines = _heard.size()
	await wait_for("마을로 넘어감", func() -> bool: return world.passage.busy, 20.0)


func _dawn() -> void:
	if not await wait_for("꿈의 시작", func() -> bool: return town.playing == "dream", 6.0) or not await _listen("dream"):
		return
	await frames(70)
	shoot("up")
	if not world.hero.visible or not town.folk.reed.visible:
		end("FAIL 일어났으나 두 사람이 보이지 않음")
		return
	for line: String in ["……아버지?", "시끄러워…….", "일어나요! 우리 마을은 아침이 시끄러워서, 늦잠은 못 자요!"]:
		if not _heard.has(line):
			end("FAIL 하지 않은 말: " + line)
			return
	_lines = _heard.size()
	await leave()


## 넘지 못하는 자리로 걸어가면 그 말을 듣고 밀려나는지.
func _pushed(at: Vector2, line: String) -> bool:
	var sec := 9.0
	while sec > 0.0 and not _heard.has(line):
		var road := world.way_to(world.hero.position, at)
		steer(road[0] if not road.is_empty() and world.hero.position.distance_to(road[0]) > STEP else at)
		sec -= get_process_delta_time()
		await frames(1)
	let_go()
	shoot("pushed")
	return _heard.has(line) or end("FAIL 밀려나지 않음: %s (%s)" % [line, where()])


## 장면 id 가 끝날 때까지 읽고 넘깁니다.
func _listen(id: String) -> bool:
	var sec := 90.0
	while sec > 0.0 and town.playing == id and not world.passage.busy:
		if world.dialog.open and world.dialog.full() and not world.dialog.passed:
			await frames(int(_read * 60.0))
			shoot(id)
			await tap(KEY_Q)
		sec -= get_process_delta_time()
		await frames(1)
	return true if sec > 0.0 else end("FAIL 장면이 끝나지 않음: %s (%s)" % [id, where()])
