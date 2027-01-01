extends "res://tests/town.gd"
## 서리 싸움터(frost_field)를 사람처럼 방향키와 Q, W 만 눌러 지나갑니다: 북쪽 길의 셋째 날.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=frost_field --both --frost [--shots=폴더 --every=0.4 --read=0.5 --covers]
##   --from=leave --cross  떠나는 장면부터 보고, 첫눈 언덕이 열리는 데까지(tests/town.gd)
##   --part=whole  (적지 않으면 이것) 처음부터 북쪽 끝까지: 걸으며 나누는 말, 언덕마루, 다리의 얼음을 불로 녹이기, 예배당의 마당, 밤의 싸움 다섯과 그 사이의 장면(싸움은 이긴 것으로 넘김)
##                 --aim=short,high,low,hit 는 활을 어떻게 쏠지 차례로(tests/town.gd 의 _aim_bow)
##   --part=melt   다리의 얼음을 녹이는 것만(--every=0.15 로 촘촘히 찍을 때)
##   --part=night  마당의 첫 싸움부터 그 뒤만. 불과 문과 장작이 싸움마다 제 모습인지, 쓰러지면 그 싸움부터 같은 온기로 다시 하는지 봅니다
##   --part=turns  이야기와 싸움이 번갈아 나오는 규칙(싸움의 after 와 장면의 won. world/town.gd). 두 장면 사이에 임시 싸움을 하나 끼워 넣고 봅니다
##   --part=host   줄지어 선 갑옷(world/host.gd): 돌아서기, 푸른빛, 두드리면 떨기, 싸울 것을 꺼내기
##   --part=sky    자리와 때마다의 하늘빛만 찍기. --hours=night,deep --spots=x,y,크기;x,y,크기 [--awake 갑옷들이 화로를 돌아보고 푸른빛을 켬]
## 모두 맞으면 FROST OK, 어긋나면 FROST FAIL.

const Monsters := preload("res://tests/monsters.gd")
const FOE := Vector2(3900, 4480)      # 임시 싸움의 적이 서는 자리와, 쓰러지면 다시 하는 자리
const AGAIN := Vector2(3350, 5150)

var _part := "whole"


func _init() -> void:
	_title = "FROST"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			_part = arg.trim_prefix("--part=")


func _enter_tree() -> void:
	if _part in ["host", "sky"]:      # 줄과 하늘만 봅니다. 싸움이 갑옷을 데려가지 않게 비웁니다
		world._data.fights = []
	if _part == "turns" and _maps.is_empty():
		world._data.fights = [{"enemies": Monsters.line_up("sword", FOE), "retry": [AGAIN.x, AGAIN.y], "after": "anyone"}]
		for scene: Dictionary in world._data.town.scenes:
			if scene.id == "yard":
				scene.won = 1


func run() -> void:
	if _cross:      # 떠나는 장면부터 열어(--from=leave) 넘어가는 것만 봅니다
		await super()
		return
	if _maps.size() > 1:
		end("OK 지나온 맵 %s, %.0f초" % [_maps, _clock])
		return
	match _part:
		"turns": await _turns()
		"host": await _host()
		"night": await _late()
		"sky": await _sky()
		"melt": await _thaw()
		_: await _all()


func _all() -> void:
	if not await stands():
		return
	await finish(func(_many: int) -> bool: return not town.did("anyone"))
	if not town.did("anyone") or not await melt() or not await stray():
		return
	if not await finish() or not await watch():
		return
	var missed: Array = world._data.remarks.map(func(row: Dictionary) -> Array: return row.say).reduce(func(all: Array, say: Array) -> Array: return all + say, []).map(func(line: Array) -> String: return line[1]).filter(func(text: String) -> bool: return not _heard.has(text))
	if not missed.is_empty():
		end("FAIL 걸으며 나누는 말이 나오지 않음: %s" % [missed])
		return
	await leave()


## 다리를 막은 얼음 앞에서 대검을 달구어(Q) 불을 풀고(W), 길이 트일 때까지 기다립니다.
func melt() -> bool:
	var ice := world.barricade
	var before := world.hero.position + (ice._near(world.hero.position) - world.hero.position) * 0.9
	if not await go(func() -> Vector2: return world.settle(ice._near(world.hero.position)), func() -> bool: return Rules.span(ice._near(world.hero.position) - world.hero.position) < 86.0, 60.0):
		return false
	print("FROST 얼음 앞에 닿음 %s (%s)" % [world.hero.position.round(), before.round()])
	if world.hero.held != "great":
		await tap(KEY_A)
	for i in 40:
		if world.hero.can_release():
			break
		await tap(KEY_Q)
		await frames(14)
	if not world.hero.can_release():
		return end("FAIL 대검이 달아오르지 않음(%s)" % where())
	shoot("melt")
	await tap(KEY_W)
	return await wait_for("얼음이 녹기", func() -> bool: return ice.open, 12.0)


## 다리를 건넌 뒤 마당으로 가지 않고 예배당의 서쪽으로 돌아가 봅니다. 막히고, 두 사람이 벽을 찾자고 해야 합니다.
func stray() -> bool:
	var rule: Dictionary = world._data.town.bounds[0]
	if not await go(func() -> Vector2: return Vector2(2160, rule["in"][1] - 400.0), func() -> bool: return rule.say.all(func(line: Array) -> bool: return _heard.has(line[1])), 40.0):
		return false
	shoot("stray")
	return true if world.hero.position.y >= rule["in"][1] - 2.0 and not town.did("yard") else end("FAIL 마당을 보지 않고 예배당의 서쪽으로 돌아감(%s)" % where())


func _thaw() -> void:
	town.mark("anyone")
	world.hero.position = Vector2(2560, 4060)
	world.party.gather()
	world.cut_to(world.hero.position)
	await frames(30)
	if await melt():
		await frames(300)
		end("OK 다리의 얼음")


# --- 밤 ---

func _late() -> void:
	for id: String in ["anyone", "yard", "bow", "guest"]:
		town.mark(id)
	world.barricade.burn_down()
	world.hero.position = Vector2(3500, 3150)
	world.party.gather()
	world.cut_to(world.hero.position)
	if await watch() and await finish():
		await leave()


## 밤의 싸움 다섯과 그 사이의 장면을 지나갑니다. 마당에서는 사람처럼 문 안으로 뛰어들고, 물결은 이긴 것으로 넘깁니다.
func watch() -> bool:
	var fire := world.hearth
	var bouts: Array = world._data.fights
	for i in bouts.size():
		var rules: Dictionary = bouts[i].hearth
		var left := 60.0
		while not (world.fighting and world.fight == i):      # 그 앞의 장면은 읽고 넘깁니다
			if not await settled():
				return false
			left -= get_process_delta_time()
			if left < 0.0:
				return end("FAIL %d번째 싸움이 시작되지 않음(%s)" % [i, where()])
			await frames(1)
		if world.hero.ablaze > 0.0:
			return end("FAIL %s 앞의 장면에서도 대검이 내내 불타고 있음" % bouts[i].name)
		await frames(2)
		var start := fire.warmth
		var bad := _amiss(i)
		await frames(40)
		shoot("bout%d" % i)
		if bad == "" and _part == "night":
			world.hero.hp = 1.0
			world.hero.safe = 0.0
			world.hero_hit(99.0, Vector2.LEFT)
			if not await wait_for("쓰러진 뒤 다시 하기", func() -> bool: return world.hero.alive() and world.fighting and world.hero.hp == Rules.HERO.hp, 12.0):
				return false
			await frames(2)
			bad = _amiss(i)
			if world.fight != i or town.playing != "" or world.hero.position.distance_to(Fight._point(bouts[i].retry)) > 40.0:
				bad += " 다시 하는 자리나 싸움이 다름(%d)" % world.fight
			if rules.door != "open" and absf(fire.warmth - start) > 0.02:
				bad += " 다시 할 때의 온기가 %.2f, 처음은 %.2f" % [fire.warmth, start]
			await frames(20)
			shoot("again%d" % i)
		if bad != "":
			return end("FAIL %s 의 모습이 다름:%s" % [bouts[i].name, bad])
		if rules.get("yard", false):
			if not await go(func() -> Vector2: return Vector2(3500, 2560), func() -> bool: return world.fight > i, 30.0):
				return false
		else:
			await frames(30)
			world.hero.wield("great")      # 불타는 대검으로 이긴 것으로 칩니다. 이어지는 장면에서는 그 불이 꺼져 있어야 합니다
			world.hero.ablaze = 9.0
			fire.win()
		if not await wait_for("싸움이 끝나기", func() -> bool: return world.fight > i, 3.0):
			return false
		if world.foes.any(func(foe: Bandit) -> bool: return foe.alive() and foe is Armour and (foe as Armour).staged == ""):
			return end("FAIL 끝난 싸움의 갑옷이 아직 움직임")
	return await settled() and ((world.hero.ablaze <= 0.0 and world.hero.heat <= 0.0) or end("FAIL 해돋이가 다 지났는데도 대검이 달아 있음"))


## i 번째 싸움이 막 시작됐을 때, 불과 문이 표에 적은 모습이 아니면 그 말을 돌려줍니다.
func _amiss(i: int) -> String:
	var fire := world.hearth
	var rules: Dictionary = world._data.fights[i].hearth
	var out := ""
	if fire.lit == rules.get("yard", false):
		out += " 불이 %s" % ("붙어 있음" if fire.lit else "꺼져 있음")
	if fire.door != rules.door or fire._doors.keys().filter(func(id: String) -> bool: return fire._doors[id].visible) != [rules.door]:
		out += " 문이 %s" % fire.door
	var shut := not world.open_line(Vector2(3500, 2600), Vector2(3500, 2800)) and not world.free_line(Vector2(3500, 2600), Vector2(3500, 2800))
	if shut != (rules.door == "shut"):
		out += " 문간이 %s" % ("막혀 있음" if shut else "트여 있음")
	var want: Array = rules.get("wood", [[0], [1], [2], [3]]).map(func(row: Array) -> int: return int(row[0]))
	if fire.stacks() != want or range(4).filter(func(k: int) -> bool: return fire.wood[k].props.any(func(prop: Prop) -> bool: return prop.visible)) != want:
		out += " 남은 장작 더미가 %s" % [fire.stacks()]
	if world.barricade.open != true:
		out += " 녹인 다리의 얼음이 다시 막음"
	return out


# --- 이야기와 싸움의 차례 ---

func _turns() -> void:
	await frames(20)
	if not town.on() or world.fighting or world.foes.is_empty():
		end("FAIL 장면 앞에서는 이야기가 움직이고 싸움은 기다려야 함(이야기 %s, 싸움 %s, 적 %d)" % [town.on(), world.fighting, world.foes.size()])
		return
	world.hero.position = Vector2(3400, 3100)      # 아직 이기지 않았으니 마당에 서 있어도 장면이 나오지 않습니다
	await frames(30)
	if town.playing != "" or town.did("yard"):
		end("FAIL 앞의 싸움을 이기기 전에 다음 장면이 시작됨: %s" % town.playing)
		return
	world.hero.position = Vector2(2860, 5230)
	world.party.gather()
	await finish(func(_many: int) -> bool: return not town.did("anyone"))
	if not town.did("anyone") or not await wait_for("장면 뒤의 싸움", func() -> bool: return world.fighting, 2.0):
		return
	if town.on():
		end("FAIL 싸우는 동안에도 이야기가 움직임")
		return
	world.hero.hp = 1.0
	world.hero.safe = 0.0
	world.hero_hit(99.0, Vector2.LEFT)
	if not await wait_for("쓰러진 뒤 다시 하기", func() -> bool: return world.deaths == 1 and world.hero.alive() and world.fighting, 12.0):
		return
	if town.playing != "" or world.fight != 0 or world.hero.position.distance_to(AGAIN) > 40.0:
		end("FAIL 다시 하는 자리가 아니거나 본 장면이 또 나옴(%s, 싸움 %d)" % [where(), world.fight])
		return
	for foe: Bandit in world.foes.duplicate():
		foe.hp = 0.0
		world.remove(foe)
	if not await wait_for("이긴 뒤 다시 이야기", func() -> bool: return world.fight == 1 and town.on(), 8.0):
		return
	world.hero.position = Vector2(2560, 3170)
	world.party.gather()
	if not await finish(func(_many: int) -> bool: return not town.did("yard")) and not town.did("yard"):
		return
	end("OK 장면 뒤에 싸움, 쓰러지면 그 싸움부터, 이긴 뒤에 다음 장면")


# --- 줄지어 선 갑옷 ---

func _host() -> void:
	var host := world.host
	var many := host.count()
	for scene: Dictionary in world._data.town.scenes:
		town.mark(scene.id)
	world.hero.position = Vector2(3500, 1100)
	world.party.gather()
	world.cut_to(world.hero.position)
	await frames(30)
	var best := Vector2.INF
	for rank: Array in world._data.host:
		for one: Array in rank[1]:
			if int(one[0]) == 0 and Vector2(one[1], one[2]).distance_to(world.hero.position) < best.distance_to(world.hero.position):
				best = Vector2(one[1], one[2])
	var got := host.take(world.hero.position, "shield")
	if host.count() != many - 1 or got.size() != 2 or got[0] != best or got[1].y > -0.5:
		end("FAIL 갑옷을 꺼낸 자리나 보는 쪽이 이상함: %s, %d벌에서 %d벌" % [got, many, host.count()])
		return
	shoot("take")
	host.rap(world.hero.position)
	host.face(Vector2(3500, 2130), 2600.0)
	host.kindle(1.0, Vector2(3500, 2130), 2600.0)
	for i in 14:
		await frames(12)
		shoot("turn%02d" % i)
	if host.lit < 0.9:
		end("FAIL 푸른빛이 켜지지 않음 %.2f" % host.lit)
		return
	if not await wait_for("갑옷이 다 멎음", func() -> bool: return not host._ranks.any(func(rank: Host.Rank) -> bool: return rank.busy), 4.0):      # 다 멎은 줄은 걸음마다 살피지 않습니다
		return
	if host._ranks.any(func(rank: Host.Rank) -> bool: return rank.suits.any(func(suit: Host.Suit) -> bool: return suit.way != suit.want or suit.eyes != 1.0)):
		end("FAIL 돌아서거나 눈이 켜지다 만 갑옷이 있음")
		return
	host.restore()
	if host.count() != many:
		end("FAIL 꺼낸 갑옷이 돌아오지 않음 %d/%d" % [host.count(), many])
		return
	var bright: Array = []      # 밤에는 우리 편 사람만 더 밝고(Daylight.LIFT), 맵을 처음부터 다시 열어 낮으로 바뀌면 남지 않습니다
	for hour: String in ["frost", "pale"]:
		world.daylight.turn(hour)
		await frames(3)
		bright.append(([world.hero] + Array(world.party.mates)).map(func(one: Node2D) -> Color: return one.figure.lift))
	if world.party.mates.size() != 3 or bright[0].any(func(lift: Color) -> bool: return lift != Daylight.LIFT.frost) or bright[1].any(func(lift: Color) -> bool: return lift != Color.WHITE):
		end("FAIL 밤에 우리 편 사람의 밝기가 맞지 않음 %s" % [bright])
		return
	var home := Vector2(4090, 2880)      # 이야기가 과녁의 갑옷을 모닥불 앞으로 데리고 나갔습니다. 싸움이 부르면 거기서 나오고, 다시 하면 도로 거기에 서 있습니다
	var fire := Vector2(4030, 3056)
	var lent := host.lend(home, "spear", fire, Vector2.DOWN)
	for i in 2:
		if host.take(fire, "spear") != [fire, Vector2.DOWN] or not lent.gone:
			end("FAIL 데리고 나간 갑옷이 그 자리에서 나오지 않음(%d번째)" % (i + 1))
			return
		host.restore()
	host.recall()
	if lent.gone or host.take(home, "spear")[0] != home:
		end("FAIL 데리고 나간 갑옷이 제 줄로 돌아오지 않음")
		return
	end("OK 갑옷 %d벌: 꺼내기 %s, 돌아서기, 푸른빛, 되돌리기, 데리고 나가기" % [many, got])


## 자리와 때마다 한 장씩.
func _sky() -> void:
	var hours: PackedStringArray = ["night"]
	var spots: PackedStringArray = ["3500,2130,0.6"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hours="):
			hours = arg.trim_prefix("--hours=").split(",")
		elif arg.begins_with("--spots="):
			spots = arg.trim_prefix("--spots=").split(";")
		elif arg == "--awake":
			world.host.face(Vector2(3500, 2130))
			world.host.kindle(1.0)
	for scene: Dictionary in world._data.town.scenes:
		town.mark(scene.id)
	world.over = true
	world.hud.visible = false
	for hour in hours:
		world.daylight.turn(hour)
		for spot in spots:
			var at := spot.split_floats(",")
			town.look(Vector2(at[0], at[1]), 0.0, at[2])
			await frames(12)
			shoot("%s_%d_%d" % [hour, at[0], at[1]])
			await frames(3)
	end("OK 때 %s, 자리 %s" % [hours, spots])
