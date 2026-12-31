extends "res://tests/town.gd"
## 서리 싸움터(frost_field)를 사람처럼 방향키와 Q, W 만 눌러 지나갑니다: 북쪽 길의 셋째 날.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=frost_field --both --frost [--shots=폴더 --every=0.4 --read=0.5 --covers]
##   --part=whole  (적지 않으면 이것) 처음부터 북쪽 끝까지: 걸으며 나누는 말, 언덕마루, 다리의 얼음을 불로 녹이기, 예배당의 마당
##                 --aim=short,high,low,hit 는 활을 어떻게 쏠지 차례로(tests/town.gd 의 _aim_bow)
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
	if _part == "turns" and _maps.is_empty():
		world._data.fights = [{"enemies": Monsters.line_up("sword", FOE), "retry": [AGAIN.x, AGAIN.y], "after": "anyone"}]
		for scene: Dictionary in world._data.town.scenes:
			if scene.id == "yard":
				scene.won = 1


func run() -> void:
	match _part:
		"turns": await _turns()
		"host": await _host()
		"sky": await _sky()
		_: await _all()


func _all() -> void:
	if _maps.size() > 1:
		end("OK 지나온 맵 %s, %.0f초" % [_maps, _clock])
		return
	if not await stands():
		return
	await finish(func(_many: int) -> bool: return not town.did("anyone"))
	if not town.did("anyone") or not await melt():
		return
	if not await finish():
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
	host.restore()
	if host.count() != many:
		end("FAIL 꺼낸 갑옷이 돌아오지 않음 %d/%d" % [host.count(), many])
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
