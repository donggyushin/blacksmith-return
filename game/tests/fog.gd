extends "res://tests/monsters.gd"
## 숲에 흐르는 안개(world/mist.gd)의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=den --fog --mist=1 --party --spot=1300,1150
## 1. gather: 혼자면 둘레만 보이고, 넷이 모이면 걷힌 자리가 넓어지고, 흩어지면 저마다 제 둘레만 보인다
## 2. turn: 짙기를 바꾸면 그만한 시간에 걸쳐 바뀌고, 손을 떼면(-1) 맵의 짙기로 돌아온다. 짙어지는 싸움(싸움의 mist)은 싸우는 동안만 짙다
## 3. open: 확 걷혔다가 정한 시간 뒤에 도로 찬다
## 4. lamp: 걸어 둔 것을 따라다니고, 거두면 도로 찬다. 걸어 둔 것이 사라져도 멈추지 않는다
## 5. fire: 불타는 대검을 들면 더 넓게 보이고, 불을 푸는 순간 크게 걷힌다
## 6. foes: 안개 속의 적은 형체만 보이다가 사라지고, 다가가면 또렷하다. 눈은 안개에 묻혀도 빛나고, 그 적이 사라지면 함께 꺼진다
## 7. hero: 아무리 짙어도 주인공은 덮지 않는다. 반투명해지는 것은 맞은 뒤의 깜빡임뿐이다
## 8. same: 화면에 그려진 짙기가 seen 과 같다(창을 띄웠을 때만. 물건이 있는 자리라야 하므로 --map=flower_pass --spot=3560,2330 에서 봅니다)
##   --part=gather,turn    그것만 봅니다.
##   --looks --shots=폴더    짙기마다 한 장씩 찍습니다. 적은 --foes 로 세우고, 모두 눈이 빛납니다.
##   --looks --at=x,y;x,y    그 자리에서 찍습니다. 짙기는 --thick=0.4,1 로, 하루의 때는 --hour=gold 로 고릅니다.
##   --looks --ablaze    불타는 대검을 들고 찍습니다. 동료 없이 혼자 찍으려면 --party= 를 더합니다.
##   --looks --marks --foes=brute,hornet    적마다 공격의 예고를 띄워 놓고 찍습니다. 그 땅과 그 안개에서 붉은 예고가 눈에 띄는지 봅니다.
## 손으로 해 보기: godot --path game -- --map=flower_pass --mist=0.9 --foes=goblin_knife,goblin_knife --spot=3560,2330 --both

const EYES := [Vector2(-7, -62), Vector2(7, -62)]


func _ready() -> void:
	_parts = ["gather", "turn", "open", "lamp", "fire", "foes", "hero", "same"]
	_read_args()
	await _open(_fights[0] if not _fights.is_empty() else "goblin_knife,goblin_knife")
	if world.mist == null:
		_check("안개가 있는 맵이거나 --mist 로 켰다", false)
	elif "--looks" in OS.get_cmdline_user_args():
		await _look()
	else:
		for part in _parts:
			await call("_part_" + part)
	print("FOG %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


## 적이 움직이지 않는 자리를 새로 엽니다. where 는 주인공에게서 잰 바닥의 거리입니다.
func _still(where: Array) -> void:
	await _set_up(",".join(where.map(func(_at: Vector2) -> String: return "goblin_knife")), "sword", where)
	world._data.fights[0].wake_near = 0.0
	world.begin(0)
	world.mist.turn(1.0)
	await _frames(90)      # 걷힌 자리가 다 넓어질 때까지


## 동료들이 주인공의 곁에 모여 서거나(true), 멀리 있는 것처럼 둘레를 걷지 않습니다(false).
func _gather(near: bool) -> void:
	for i in world.party.mates.size():
		var mate := world.party.mates[i]
		mate.position = world.hero.position + Rules.screen(Vector2.from_angle(TAU * i / 3.0 + 0.5) * 60.0)
		world.mist._lamps.erase(mate)
		if near:
			world.mist._lamps[mate] = [Mist.NEAR, Mist.NEAR]


func _part_gather() -> void:
	await _still([Vector2(900, 0)])
	var mist := world.mist
	var at := world.hero.position
	_gather(true)
	await _frames(1)
	var four := mist.edge(at, Vector2.LEFT, 0.5)
	_gather(false)
	await _frames(1)
	var one := mist.edge(at, Vector2.LEFT, 0.5)
	_check("혼자면 둘레만 보인다 %d" % one, one > Mist.NEAR * 0.9 and one < Mist.NEAR * 1.1)
	_check("넷이 모이면 걷힌 자리가 넓어진다 %d" % four, world.party.mates.size() < 3 or four > one * 1.35)
	_check("선 자리는 늘 또렷하다", mist.seen(at) == 1.0)
	_check("먼 데는 보이지 않는다 %.2f" % mist.seen(at + Vector2(700, 0)), mist.seen(at + Vector2(700, 0)) < 0.05)
	_check("세로로는 바닥의 비율만큼 가깝다", absf(mist.edge(at, Vector2.UP, 0.5) - one) < 8.0)


func _part_turn() -> void:
	await _still([Vector2(900, 0)])
	var mist := world.mist
	var far := world.hero.position + Vector2(700, 0)
	mist.turn(0.0, 1.0)
	await _frames(30)
	_check("걷히는 중에는 그 사이의 짙기이다 %.2f" % mist.level, mist.level > 0.2 and mist.level < 0.8)
	await _frames(34)
	_check("다 걷히면 끝까지 보인다", mist.level == 0.0 and mist.seen(far) == 1.0)
	mist.turn(0.6, 0.5)
	await _frames(34)
	_check("조금 짙으면 희미하게 보인다 %.2f" % mist.seen(far), mist.seen(far) > 0.3 and mist.seen(far) < 0.7)
	mist.turn(-1.0, 0.5)
	await _frames(34)
	_check("손을 떼면 맵의 짙기로 돌아온다 %.2f" % mist.level, is_equal_approx(mist.level, mist._rest))
	mist._fixed = false
	mist._rest = 0.3
	world._data.fights[0].mist = 0.9
	await _frames(150)
	_check("싸우기 전에는 맵의 짙기이다 %.2f" % mist.level, is_equal_approx(mist.level, 0.3))
	world.fighting = true
	await _frames(150)
	_check("싸우는 동안에는 그 싸움의 짙기이다 %.2f" % mist.level, is_equal_approx(mist.level, 0.9))
	world.fighting = false
	await _frames(150)
	_check("끝나면 돌아온다 %.2f" % mist.level, is_equal_approx(mist.level, 0.3))
	world._data.fights[0].erase("mist")


func _part_open() -> void:
	await _still([Vector2(900, 0)])
	var mist := world.mist
	var far := world.hero.position + Vector2(620, 0)
	mist.open(far, 300.0, 2.0)
	await _frames(15)
	_check("확 걷힌다 %.2f" % mist.seen(far), mist.seen(far) == 1.0)
	await _frames(110)
	_check("정한 시간이 지나면 도로 찬다 %.2f" % mist.seen(far), mist.seen(far) < 0.05 and mist._bursts.is_empty())


func _part_lamp() -> void:
	await _still([Vector2(900, 0)])
	var mist := world.mist
	var torch := Node2D.new()
	world.add_child(torch)
	torch.position = world.hero.position + Vector2(620, 0)
	mist.lamp(torch, 180.0)
	await _frames(60)
	_check("걸어 둔 둘레가 걷힌다", mist.seen(torch.position) == 1.0)
	var was := torch.position
	torch.position += Vector2(0, -420)
	await _frames(2)
	_check("따라다닌다", mist.seen(torch.position) == 1.0 and mist.seen(was) < 0.1)
	mist.lamp(torch, 0.0)
	await _frames(60)
	_check("거두면 도로 찬다", mist.seen(torch.position) < 0.05 and not mist._lamps.has(torch))
	mist.lamp(torch, 180.0)
	mist.eyes(torch, EYES)
	await _frames(20)
	torch.free()
	await _frames(3)
	_check("걸어 둔 것이 사라져도 멈추지 않는다", mist._lamps.keys().all(func(node: Variant) -> bool: return is_instance_valid(node)) and mist._stares.is_empty())


func _part_fire() -> void:
	await _still([Vector2(900, 0)])
	var mist := world.mist
	var hero := world.hero
	_gather(false)
	hero.wield("great")
	await _frames(2)
	var cold := mist.edge(hero.position, Vector2.LEFT, 0.5)
	hero.heat = 1.0
	hero.press("skill_1")
	await _until(func() -> bool: return hero.ablaze > 0.0, 2.0)
	await _frames(20)
	_gather(false)
	await _frames(1)
	var burst := mist.edge(hero.position, Vector2.LEFT, 0.5, 1400.0)
	_check("불을 푸는 순간 크게 걷힌다 %d" % burst, burst > 480.0)
	await _frames(int(Mist.BURST[1] * 60.0))
	_gather(false)
	await _frames(1)
	var hot := mist.edge(hero.position, Vector2.LEFT, 0.5)
	_check("불타는 대검을 들면 더 넓게 보인다 %d에서 %d로" % [cold, hot], hero.ablaze > 0.0 and hot > cold * 1.3)
	hero.douse()
	await _frames(90)
	_gather(false)
	await _frames(1)
	_check("꺼지면 돌아온다", absf(mist.edge(hero.position, Vector2.LEFT, 0.5) - cold) < 6.0)


func _part_foes() -> void:
	await _still([Vector2(110, 0), Vector2(620, 0)])
	var mist := world.mist
	var near := world.foes[0]
	var far := world.foes[1]
	_check("가까운 적은 또렷하다", near.self_modulate.a > 0.95)
	_check("먼 적은 묻힌다", far.self_modulate.a < 0.05)
	mist.eyes(far, EYES)
	await _frames(2)
	_check("눈은 안개에 묻혀도 빛난다", mist._stares.has(far))
	mist.eyes(far, [])
	_check("끄면 꺼진다", not mist._stares.has(far))
	mist.eyes(far, EYES)
	world.remove(far)
	await _frames(3)
	_check("그 적이 사라지면 함께 꺼진다", mist._stares.is_empty())


func _part_hero() -> void:
	await _still([Vector2(900, 0)])
	var hero := world.hero
	world.fighting = true
	hero.safe = 0.0
	await _frames(2)
	_check("짙은 안개 속에서 싸우는 동안에도 비치지 않는다", hero.figure.modulate.a == 1.0 and hero.modulate.a == 1.0 and hero.self_modulate.a == 1.0)
	hero.safe = 1.0
	var clear := 0
	for i in 30:
		await _frames(1)
		clear += int(hero.figure.modulate.a < 1.0)
	_check("맞은 뒤에만 깜빡인다. 30장 가운데 비친 것 %d" % clear, clear > 8 and clear < 22)
	hero.safe = 0.0
	await _set_up("hornet,hornet", "sword", [Vector2(260, 0), Vector2(-260, 0)])
	await _frames(30)      # 싸움이 열리는 순간의 0.5초는 맞지 않습니다(Fight.begin). 그동안에도 깜빡입니다
	var before := hero.hp
	var struck := 99.0
	var tally := [0, 0]      # 비친 장, 그 가운데 맞은 적 없이 비친 장
	for i in 900:
		await _frames(1)
		struck = 0.0 if hero.hp < before else struck + 1.0 / 60.0
		before = hero.hp
		if hero.figure.modulate.a < 1.0:
			tally[0] += 1
			tally[1] += int(struck > Rules.HERO.hurt_safe + 0.05)
	_check("15초를 싸우는 동안 맞지도 않았는데 비친 장이 없다. 비친 장 %d, 그 가운데 까닭 없는 것 %d" % tally, tally[0] > 0 and tally[1] == 0)
	await _still([Vector2(900, 0)])
	if DisplayServer.get_name() != "headless":
		var chest := Vector2i(world.get_viewport().get_canvas_transform() * (hero.position + Vector2(0, -78)))
		var inks: Array[Color] = []
		for thick: float in [0.0, 1.0]:
			world.mist.turn(thick)
			await _frames(2)
			RenderingServer.force_draw(false)
			var picture := get_viewport().get_texture().get_image()
			var sum := Color(0, 0, 0, 0)
			for y in range(-6, 6):
				for x in range(-6, 6):
					sum += picture.get_pixelv(chest + Vector2i(x, y)) / 144.0
			inks.append(sum)
		var off := maxf(absf(inks[0].r - inks[1].r), maxf(absf(inks[0].g - inks[1].g), absf(inks[0].b - inks[1].b)))
		_check("안개가 없을 때와 몸의 빛깔이 같다. 어긋난 것 %.3f" % off, off < 0.05)
	world.fighting = false


## 안개가 없는 화면과 있는 화면을 견주어, 물건마다 밑동이 안개 빛깔로 물든 만큼이 seen 과 맞는지 봅니다.
func _part_same() -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _still([Vector2(900, 0)])
	var mist := world.mist
	world.hud.visible = false
	world.speech.clear()
	var pairs := []
	for thick: float in [0.0, 1.0]:
		mist.turn(thick)
		await _frames(2)
		RenderingServer.force_draw(false)
		pairs.append(get_viewport().get_texture().get_image())
	var worst := 0.0
	var many := 0
	var view := world.get_viewport().get_canvas_transform()
	var pale := Vector3(Mist.PALE.r, Mist.PALE.g, Mist.PALE.b)
	var deep := Vector3(Mist.DEEP.r, Mist.DEEP.g, Mist.DEEP.b)
	for prop: Prop in world.props:
		var spot := Vector2i(view * (prop.position + Vector2(0, -14)))
		if not Rect2i(40, 40, 1200, 640).has_point(spot) or prop.radius < 16.0:
			continue
		var bare: Color = pairs[0].get_pixelv(spot)
		var fogged: Color = pairs[1].get_pixelv(spot)
		var a := Vector3(bare.r, bare.g, bare.b)
		var b := Vector3(fogged.r, fogged.g, fogged.b)
		var to := (pale + deep) * 0.5 * Vector3(world.dusk.r, world.dusk.g, world.dusk.b) - a
		if to.length() < 0.35:
			continue
		var much := clampf((b - a).dot(to) / to.length_squared(), 0.0, 1.2)
		worst = maxf(worst, absf(much - (1.0 - mist.seen(prop.position))))
		many += 1
	if many < 3:      # 빈 바닥에서는 견줄 수 없습니다. 통과로도 실패로도 적지 않습니다
		print("건너뜀 그려진 짙기: 이 자리에는 견줄 물건이 %d개뿐입니다. --map=flower_pass --spot=3560,2330 에서 봅니다" % many)
		return
	_check("그려진 짙기가 seen 과 맞는다. 물건 %d, 가장 어긋난 것 %.2f" % [many, worst], worst < 0.3)


## 짙기마다 한 장씩 찍습니다.
func _look() -> void:
	var spots: Array[Vector2] = [_spot]
	var thick: Array = [0.3, 0.6, 0.8, 1.0]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--at="):
			spots.clear()
			for pair in arg.trim_prefix("--at=").split(";"):
				spots.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))
		elif arg.begins_with("--thick="):
			thick = Array(arg.trim_prefix("--thick=").split(",")).map(func(one: String) -> float: return float(one))
		elif arg.begins_with("--hour="):
			world.daylight.turn(arg.trim_prefix("--hour="))
	world.speech.clear()
	for i in spots.size():
		_spot = spots[i]
		world._data.start = [_spot.x, _spot.y]
		await _set_up(_fights[0] if not _fights.is_empty() else "goblin_knife,goblin_knife,goblin_knife")
		if "--ablaze" in OS.get_cmdline_user_args():
			world.hero.wield("great")
			world.hero.ablaze = Rules.HEAT.time
			await _frames(int(Mist.BURST[1] * 60.0) + 40)
		for foe in world.foes:
			world.mist.eyes(foe, EYES)
			foe.awake = "--marks" in OS.get_cmdline_user_args()
		for much: float in thick:
			world.mist.turn(much)
			await _frames(40)
			if "--marks" in OS.get_cmdline_user_args():
				for foe in world.foes:
					if foe is Brute:
						foe.prey = world.hero
						foe._begin("sweep")
					elif foe.has_method("aim"):
						foe.aim()
					else:
						print("  예고를 띄울 줄 모르는 적입니다: %s. --marks 는 brute 와 hornet 처럼 Beast 를 이어받은 적에게만 씁니다" % foe.kind)
				await _frames(34)
			await _shoot("fog_%d_%02d" % [i, int(much * 10.0)])
			print("  짙기 %.1f: 모루의 체력 %d, 맞은 뒤의 깜빡임이 남은 시간 %.2f, 진하기 %.2f" % [much, world.hero.hp, maxf(world.hero.safe, 0.0), world.hero.figure.modulate.a])
