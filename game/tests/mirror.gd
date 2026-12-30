extends Node
## 거울 못(world/mirror.gd)과 떨어지는 잎(breeze.gd), 카메라가 비켜 보는 자리(fight.gd 의 gaze)의 시험.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=red_forest --mirror [--shots=폴더]
## 1. 북쪽 물가에 선 네 사람이 모두 물에 거꾸로 비치고, 걷는 장이 몸과 같다
## 2. 물가에서 물러서면 사라진다. 못이 없는 데에서도 비치지 않는다
## 3. 고리는 물 위에서만 번지고, 정한 시간이 지나면 사라진다. 떨어지는 잎이 물에 닿으면 고리가 번진다
## 4. 낙엽 뗏목은 못을 담는 네모를 벗어나지 않는다
## 5. 비켜 보는 자리에 서면 카메라가 옮겨 가고, 나오면 돌아온다

const HOLD := 40           # 자리를 옮긴 뒤 기다리는 장 수

var world: Fight
var _shots := ""
var _failed := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	await get_tree().process_frame
	var pond := world.mirror
	if pond == null:
		_check("거울 못이 있는 맵이다", false)
	else:
		await _reflect(pond)
		await _ripple(pond)
		await _gaze()
	print("MIRROR %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


func think(_dt: float) -> Vector2:
	return Vector2.ZERO


func _check(what: String, good: bool) -> void:
	print(("  맞음 " if good else "  틀림 ") + what)
	_failed += 0 if good else 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## 네 사람을 at 의 둘레에 나란히 세웁니다.
func _stand(at: Vector2) -> void:
	world.hero.position = at
	for i in world.party.mates.size():
		world.party.mates[i].position = at + Vector2(70.0 * (i + 1) - 140.0 if i < 2 else 140.0, -4.0)
	world.cut_to(world._hero_view())


func _snap(label: String) -> void:
	if _shots != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join(label + ".jpg"), 0.92)


func _seen(pond: Mirror) -> int:
	return pond._twins.values().filter(func(twin: Sprite2D) -> bool: return twin.visible and twin.modulate.a > 0.05).size()


func _reflect(pond: Mirror) -> void:
	var middle := pond._in.get_center().x
	var brink := INF
	for x: float in [middle - 140.0, middle, middle + 140.0]:
		brink = minf(brink, pond._shore[int((x - pond._in.position.x) / Mirror.STEP)])
	_stand(Vector2(middle, brink - 14.0))
	await _frames(HOLD)
	_snap("mirror_near")
	_check("물가에 서면 모두 비친다 %d" % _seen(pond), _seen(pond) == 1 + world.party.mates.size())
	var body := world.hero.figure._sprite
	var twin: Sprite2D = pond._twins[world.hero]
	_check("비친 그림이 몸과 같은 칸이고 거꾸로 선다", twin.texture == body.texture and twin.region_rect == body.region_rect and twin.scale.y == -body.scale.y)
	_check("발밑의 물에 비친다 %d" % int(twin.position.y - world.hero.position.y), twin.position.y > world.hero.position.y and pond.wet(twin.position + Vector2(0, 60)))
	_stand(Vector2(middle, brink - Mirror.REACH - 60.0))
	await _frames(HOLD)
	# 동료들은 주인공의 발자취를 밟아 물가로 돌아오기도 하므로, 저마다 물가에서 떨어진 거리로 봅니다
	var wrong := pond._twins.keys().filter(func(one: Node2D) -> bool: return pond._twins[one].visible != (pond._far(one.position) < Mirror.REACH))
	_check("물러서면 비치지 않는다", not twin.visible and wrong.is_empty())
	_stand(Vector2(pond._in.position.x - 300.0, brink))
	await _frames(HOLD)
	_check("못이 없는 데에서는 비치지 않는다", _seen(pond) == 0)


func _ripple(pond: Mirror) -> void:
	_stand(Vector2(pond._in.get_center().x, pond._in.position.y - 120.0))
	await _frames(5)
	pond._rings.clear()
	pond.ring(world.hero.position)
	_check("땅에서는 고리가 번지지 않는다", pond._rings.is_empty())
	pond.ring(pond._in.get_center())
	_check("물에서는 번진다", pond._rings.size() == 1)
	var mine: Dictionary = pond._rings[0]
	await _frames(int(Mirror.SPREAD * 60.0) + 5)
	_check("시간이 지나면 사라진다", not pond._rings.has(mine))
	pond._rings.clear()
	var fell := 0
	for i in 60 * 14:
		await get_tree().process_frame
		fell += int(not pond._rings.is_empty())
	_check("떨어진 잎이 물에 고리를 남긴다 %d" % fell, fell > 0)
	var room := pond._in.grow(120.0)
	_check("낙엽 뗏목이 못을 벗어나지 않는다", pond._rafts.all(func(raft: Dictionary) -> bool: return room.has_point(raft.node.position)))


func _gaze() -> void:
	var row: Array = world._data.gaze[1]
	_stand(Vector2(row[0] + row[2] * 0.5, row[1] + row[3] * 0.5))
	await _frames(240)
	_snap("mirror_gaze")
	var off := world.view() - world.hero.position
	_check("비켜 보는 자리에서 카메라가 옮겨 간다 %d" % int(off.y), off.y < float(row[5]) * 0.9)
	_stand(Fight._point(world._data.start))
	await _frames(300)
	off = world.view() - world.hero.position
	_check("나오면 돌아온다 %d" % int(off.y), absf(off.y) < 90.0 and absf(world._gaze.z - 1.0) < 0.01)
