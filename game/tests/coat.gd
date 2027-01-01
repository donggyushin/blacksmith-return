extends Node
## 사람의 몸에 쌓이는 눈(world/snowcoat.gd, assets/shaders/snow.gdshaderinc)의 시험.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=red_forest --coat [--shots=폴더]
## 1. 눈이 내리지 않으면 아무에게도 쌓이지 않는다
## 2. 내리는 동안 가만히 서 있으면 정한 만큼까지만 쌓이고, 걸으면 줄고, 구르면 바로 떨어진다
## 3. 눈뭉치에 맞아 쌓인 눈은 걸어도 그대로이고, 여섯 번이면 1 이 되며, 털면 남긴 만큼만 남는다
## 4. 무기를 바꿔 들어도, 같은 사람을 다른 노드가 대신 서도 눈은 그대로다

var world: Fight
var _shots := ""
var _failed := 0
var _move := Vector2.ZERO


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	await _frames(20)
	var coat := world.coat
	var hero := world.hero
	_check("눈이 내리지 않으면 쌓이지 않는다", _sky() == 0.0 and _worn(hero) == 0.0)
	world.breeze.snowfall = 1.0
	await _frames(int(Snowcoat.LAND * 30.0))
	_check("가만히 서서 반쯤 기다리면 반쯤 쌓인다 (%.2f)" % _sky(), absf(_sky() - Snowcoat.SKY * 0.5) < 0.03)
	_snap("sky_half")
	await _frames(int(Snowcoat.LAND * 45.0))
	_check("더 기다려도 정한 만큼까지만 쌓인다 (%.2f)" % _sky(), is_equal_approx(_sky(), Snowcoat.SKY) and absf(_worn(hero) - Snowcoat.SKY) < Snowcoat.STEP + 0.001)
	_check("눈싸움의 셈에는 들지 않는다", coat.of(hero) == 0.0)
	_snap("sky_full")
	_move = Vector2(1, 0)
	await _frames(120)
	_move = Vector2(-1, 0)
	await _frames(120)
	_move = Vector2.ZERO
	_check("걸으면 조금씩 떨어진다 (%.2f)" % _sky(), _sky() < Snowcoat.SKY * 0.7 and _sky() > 0.02)
	hero.press("roll")
	await _frames(24)
	_check("구르면 바로 떨어진다 (%.2f)" % _sky(), _sky() < 0.05)
	world.breeze.snowfall = 0.0
	for mate in world.party.mates:
		coat.shake(mate)
	coat.shake(hero)
	await _frames(40)
	var people: Array[Node2D] = [hero]
	people.append_array(world.party.mates)
	for i in 6:
		for who in people:
			coat.lay(who, 1.0 / 6.0)
		await _frames(6)
		_snap("ball_%d" % (i + 1))
	_check("여섯 번 맞으면 눈사람이다", people.all(func(who: Node2D) -> bool: return is_equal_approx(coat.of(who), 1.0)))
	_move = Vector2(1, 0)
	await _frames(90)
	_move = Vector2.ZERO
	_snap("walked")
	_check("눈뭉치의 눈은 걸어도 그대로다", is_equal_approx(coat.of(hero), 1.0))
	if hero.owned.size() > 1:
		hero.wield("great" if hero.held == "sword" else "sword")
		await _frames(30)
		_check("무기를 바꿔 들어도 그대로다 (%s)" % hero.figure.who, _worn(hero) >= 0.99)
		_snap("swapped")
	var twin := Traveler.new()
	_check("다른 노드가 대신 서도 같은 사람이다", Snowcoat.key(hero) == "hero" and (world.party.mates.is_empty() or Snowcoat.key(world.party.mates[0]) in ["reed", "elf", "priest"]))
	twin.free()
	coat.shake(hero, 0.5)
	await _frames(4)
	_check("털면 남긴 만큼만 남는다", is_equal_approx(coat.of(hero), 0.5) and absf(_worn(hero) - 0.5) < 0.03)
	coat.clear()
	await _frames(4)
	_check("모두 치운다", people.all(func(who: Node2D) -> bool: return coat.of(who) == 0.0 and _worn(who) == 0.0))
	_snap("clear")
	print("COAT %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


func think(_dt: float) -> Vector2:
	return _move


func _sky() -> float:
	return world.coat._of("hero").sky


## 지금 그 사람의 그림에 입힌 눈의 양.
func _worn(who: Node2D) -> float:
	var much: Variant = ((who.get("figure") as Figure)._sprite.material as ShaderMaterial).get_shader_parameter("snow")
	return much if much != null else 0.0


func _check(what: String, good: bool) -> void:
	print(("  맞음 " if good else "  틀림 ") + what)
	_failed += 0 if good else 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _snap(label: String) -> void:
	if _shots != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(_shots.path_join(label + ".png"))
