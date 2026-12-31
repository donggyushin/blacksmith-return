class_name IceBanner
extends Beast
## 대장(armour_chief.gd)이 도끼 자루를 찍은 자리에서 솟는 얼음 깃발(Rules.ICE_BANNER). 그 둘레(reach)는 불가라도 얼어붙습니다(Hearth.iced): 그 안의 쇳더미는 녹지 않고 다시 일어나며, 대장은 단단해집니다.
## 서 있기만 합니다. 누구나 쳐서 부러뜨리고, 에일라의 화살이 잘 듣고, 화로에서 번진 온기에는 녹습니다. 싸움이 끝났는지 셀 때는 세지 않습니다.

const ART := preload("res://assets/props/ice_banner.png")
const BASE := Vector2(55, 182)      # 그림에서 땅에 닿는 점
const SPROUT := 0.22      # 땅에서 솟는 시간

var _pic := Sprite2D.new()
var _root := Vector2.ZERO


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = Rules.ICE_BANNER
	hp = rules.hp
	radius = rules.radius
	head = 186.0
	core = 84.0
	solid = true
	awake = true
	_root = position
	add_child(figure)      # 사람과 괴물에 공통인 코드가 부르므로 두기만 하고 보이지 않습니다
	figure.visible = false
	figure.setup(kind, true)
	_pic.texture = ART
	_pic.centered = false
	_pic.region_enabled = true
	_pic.material = CanvasItemMaterial.new()
	_pic.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add_child(_pic)
	_sprout(0.0)


## much(0~1)만큼 땅 위로 솟은 모습.
func _sprout(much: float) -> void:
	var tall := maxf(2.0, roundf(ART.get_height() * much))
	_pic.region_rect = Rect2(0, 0, ART.get_width(), tall)
	_pic.offset = -BASE + Vector2(0, ART.get_height() - tall)


func step(dt: float) -> void:
	if not alive():      # 때리는 도중에 치우지 않으려고 한 장 뒤에 치웁니다
		world.remove(self)
		return
	t += dt
	position = _root
	slide = Vector2.ZERO
	_flash = maxf(0.0, _flash - dt * 7.0)
	_sprout(clampf(t / SPROUT, 0.0, 1.0))
	_pic.position.x = roundf(4.0 * sin(t * 70.0) * _flash)
	_pic.modulate = Color.WHITE.lerp(Color(1.8, 1.9, 2.0), _flash * 0.6)
	queue_redraw()


func counts() -> bool:
	return false


func opens() -> bool:
	return false


func catch_fire(_sec: float) -> void:
	pass


func soak(damage: float) -> float:
	return damage * (float(rules.arrow) if world.party.striker() is FellowElf else 1.0)


## 얼어붙은 둘레의 반지름(바닥의 px).
func reach() -> float:
	return float(rules.reach) * clampf(t / float(rules.grow), 0.0, 1.0) if alive() else 0.0


func spatter(way: Vector2, count: int, power: float) -> void:
	world.splash(position + Vector2(0, -core), way, 4 + count / 3, 0.6 * power, Frost.ICE)
	Sound.play("pebble_hit", -8.0, 0.12)


func fall(way: Vector2, _push: float) -> void:
	_crumble(way)
	if world.hearth != null:
		world.hearth.tally.broke += 1


## 저절로 부서집니다(깃발이 너무 많거나, 대장이 무릎을 꿇었을 때).
func shatter() -> void:
	if alive():
		hp = 0.0
		_crumble(Vector2.UP)


## 화로에서 번진 온기에 녹아 없어집니다.
func melt() -> void:
	if not alive():
		return
	hp = 0.0
	enter("dead")
	_pic.visible = false
	world.steam(position + Vector2(0, -60), 24)
	Sound.play("quench", -6.0, 0.05)
	if world.hearth != null:
		world.hearth.tally.broke += 1


func _crumble(way: Vector2) -> void:
	enter("dead")
	_pic.visible = false
	var prop := Prop.new()
	prop.setup("ice_banner", position, false)
	world._effects.shatter(prop, way, world, Color.WHITE)
	prop.free()
	world.splash(position + Vector2(0, -core), way, 18, 0.9, Frost.ICE)
	world.shake(5.0)
	Sound.play("ice_break" if Sound.has("ice_break") else "stone_crack", -2.0, 0.05)
	Sound.play("pebble_hit", -4.0, 0.1)


## 바닥에 그리는 언 둘레(Hearth.paint).
func paint(on_: CanvasItem) -> void:
	var far := reach()
	if far < 8.0:
		return
	var beat := 0.5 + 0.5 * sin(world.clock * 2.6)
	var rim := Hearth._circle(position, far)
	on_.draw_colored_polygon(rim, Color(0.42, 0.70, 1.0, 0.20))
	rim.append(rim[0])
	on_.draw_polyline(rim, Color(0.03, 0.10, 0.24, 0.55), 7.0)
	on_.draw_polyline(rim, Color(0.76, 0.92, 1.0, 0.70 + 0.20 * beat), 3.0)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 40.0, Color(0.03, 0.02, 0.05, 0.40 if alive() else 0.0))
