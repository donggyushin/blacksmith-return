class_name Hearth
extends Node2D
## 해가 뜰 때까지 지키는 화로(북쪽 길의 셋째 날, 예배당). 얼어붙은 갑옷들이 불을 쬐러 걸어 들어오고, 손을 내민 갑옷마다 온기를 빼앗습니다.
## 불꽃과 빛과 바닥의 따뜻한 둘레가 모두 온기(warmth) 하나를 따라 함께 커지고 작아집니다. 온기가 다하면 넷이 얼어붙고, 그 싸움을 처음부터 다시 합니다.
## 둘레 안에서 무너진 갑옷은 녹아 끝나고, 밖에서 무너진 갑옷은 쇳더미로 있다가 다시 일어납니다(actors/armour.gd). 그 더미를 베면 벤 쪽으로 미끄러져, 불가로 쳐 넣을 수 있습니다(struck).
## 자리는 맵 json 의 chapel 에 적습니다: hearth 화로, door 큰 문 [x, y, 너비], gaps 벽의 틈 [x, y] 나 [x, y, 갑옷이 나타날 바깥의 x, y], panes 깨진 창(벽의 밑), floor 방의 바닥, wood 장작 더미, unlit 이면 불이 붙기 전입니다.
## chapel 이 없는 맵에는 만들지 않습니다(Fight.hearth 가 null).
##
## 싸움의 줄의 hearth 에 적는 것(tools/art/frost_night.py). 값은 Rules.HEARTH 이고, 여기에 같은 이름을 적으면 그 싸움에서만 그 값을 씁니다(most, start, fade 등).
##   come     갑옷이 들어오는 차례 [초, 종류, 틈의 차례]. 활 갑옷(armour_bow)의 셋째 칸은 창의 차례이고, 대장(armour_chief)의 셋째 칸은 설 자리 [x, y] 입니다
##   door     그 싸움 동안의 큰 문: "open", "shut", "broken"
##   yard     true 면 화로가 없는 마당의 싸움입니다. come 의 셋째 칸은 줄지어 선 자리 [x, y] 이고, 무너뜨려도 다시 일어나므로 문 안으로 뛰어들면 끝납니다
##   dwindle  true 면 앞의 장면 동안 불이 start 까지 사그라듭니다. 적지 않으면 start 보다 작을 때만 거기까지 살아납니다
##   frost    true 면 추위가 켜집니다(frost.gd). 둘레 밖에 오래 있으면 얼어붙습니다
##   lift     카메라가 이만큼(px) 더 위를 봅니다. 깨진 창에 선 활 갑옷이 보이게 합니다
##   frail    틈과 문으로 들어오는 갑옷의 체력에 곱하는 값. 대장이 깃발로 부르는 갑옷은 무릅니다
##   wood     남아 있는 장작 더미 [더미의 차례, 장작의 수], ... 하나 남은 더미는 부서진 의자 하나로 보이고, 다 쓴 더미와 적지 않은 더미는 자리에서 없어집니다. 적지 않으면 넷 다 있고 바닥나지 않습니다
##            앞의 장면이 화면을 다 덮은 사이에 놓이므로, 싸움이 시작되는 순간에 의자가 바뀌어 보이지 않습니다
## 장면에서 부르는 것(world/frost_field.gd): kindle() 불 붙이기, swing("shut") 문 닫기, batter() 밖에서 문을 한 번 들이받기, swing("broken") 문이 부서지기. 싸움이 시작되거나 이어 할 때는 줄에 적은 모습으로 저절로 맞춥니다.

const SEAT := 112.0      # 갑옷이 불에서 떨어져 서는 거리(바닥의 px)
const SEATS := 8
const SEAT_FROM := -202.0      # 갑옷이 서는 자리의 각도(도. 0 오른쪽, 90 아래). 남쪽은 비워 둡니다. 불이 가리지 않고, 토비가 장작을 넣으러 올 길입니다
const SEAT_TO := 22.0
const STOKE := 96.0      # 토비가 장작을 넣는 자리
const OUTSIDE := 260.0   # 바깥 자리를 적지 않은 틈에서 갑옷이 나타나는 거리. chapel 의 outside 로 바꿉니다
const FILE := 96.0       # 같은 틈으로 잇달아 들어오는 갑옷들의 앞뒤 사이
const INSIDE := 70.0     # 틈에서 이만큼 들어선 뒤부터 싸울 수 있습니다
const FROZEN := 2.6      # 불이 꺼진 뒤 다시 시작하기까지
const FROST := Color("d8ecff")
const GOLD := Color(1.0, 0.78, 0.38)
const TALL := [[58.0, 214.0], [24.0, 88.0]]      # 불꽃의 키와 반너비: 온기가 0 일 때와 1 일 때
const VIEW := Vector2(0, -30)      # 화로에서 카메라가 보는 데까지
const RIM := 56          # 바닥의 둘레를 그리는 점의 수
const NEARLY := 66.0      # 토비가 장작 더미에서 떨어져 서는 거리. 더미가 크면 몸이 닿지 않는 데까지 더 떨어집니다
const DOORS := {"open": "gate_open", "shut": "gate_door", "broken": "gate_broken"}      # 큰 문의 모습마다의 물건
const YARD := 8.0        # 마당에서는 적어도 이만큼 싸워 본 뒤에야 안으로 들어갈 수 있습니다
const SILL := [-52.0, 18.0]      # 닫힌 문이 막는 자리의 위와 아래(문의 자리에서)
const PANE := {"stand": -45.0, "within": 14.0, "from": -330.0}      # 활 갑옷이 창 너머에 서는 자리, 창 바로 안쪽의 바닥, 어둠에서 나타나는 자리(창 밑에서 아래로)
const TAKEN := 3.0       # 창이 다 차 있으면 활 갑옷은 이만큼 뒤에 다시 옵니다
const LAST := "pew_b"    # 장작이 하나 남은 더미의 물건(부서진 의자 하나)
const DOORWAY := [-20.0, 330.0]      # 부서진 문으로 들어오는 틈: 안쪽과, 갑옷이 나타나는 바깥(문의 자리에서 아래로)
const LORDLY := 0.25     # 대장과 싸우는 동안 카메라가 대장 쪽으로 더 가는 몫
const BOWED := 1.4       # 대장이 무릎을 다 꿇기까지. 그 뒤에 싸움이 끝납니다

## 꺼져 있던 화로에 불이 붙었습니다.
signal kindled

var world: Fight
var at := Vector2.ZERO
var warmth := 1.0
## 불이 붙어 있는지. 싸우다 꺼진 것(out)과는 다릅니다.
var lit := true
## 큰 문의 지금 모습(DOORS). 문이 없는 자리에서는 "" 입니다.
var door := ""
## 이 싸움에서 쓰는 값(Rules.HEARTH 에 싸움의 줄의 것을 얹은 것).
var rules: Dictionary = Rules.HEARTH
var gaps: Array[Vector2] = []
var panes: Array[Vector2] = []
## 추위와 얼음 화살(frost.gd).
var frost := Frost.new()
## 대장이 내려찍은 자리에서 솟아 나가는 얼음 가시(spikes.gd).
var spikes := Spikes.new()
var _floor := PackedVector2Array()      # 방의 바닥. 적지 않았으면 비어 있고, 어디나 방 안으로 봅니다
var _from: Array[Vector2] = []      # 틈마다 갑옷이 나타날 바깥 자리. 적지 않은 틈은 INF
## 장작 더미마다: at 자리, by 토비가 서서 줍는 자리, left 남은 장작(음수면 바닥나지 않음), props 그 자리의 물건 [의자 무더기, 하나 남은 의자], sizes 그 물건들의 크기.
var wood: Array[Dictionary] = []
## 불이 꺼진 뒤의 시간. 음수면 타고 있습니다.
var out := -1.0
## 셈(시험이 읽습니다): 손 내민 갑옷과 둘레에 든 갑옷에게 빼앗긴 온기, 저절로 준 온기, 장작·대검의 불·맞은 갑옷(spill)·녹은 갑옷(back)이 돌려준 온기, 장작의 수, 더미를 친 수, 더미가 다른 갑옷을 친 수, 다시 일어난 수, 녹은 수, 대장의 입김(breath)과 가시(spike)에 식은 온기, 입김을 끊은 수(choked), 꽂힌 깃발(planted)과 부러뜨린 깃발(broke).
var tally := {}
## 처음 보는 일마다 한 번씩 하는 말 가운데 이미 한 것. 싸움을 다시 해도 되풀이하지 않습니다.
var said := {}

var _row := {}           # 이 싸움의 줄의 hearth. 비어 있으면 불 지키기가 아닙니다
var _due: Array = []     # 아직 나오지 않은 갑옷 [초, 종류, 틈의 차례]
var _t := 0.0
var _wave := -1.0        # 대검의 불로 번져 나가는 온기가 나아간 시간. 음수면 없습니다
var _waved := {}         # 그 온기가 이미 닿은 갑옷
var _seats := {}         # 자리의 차례 → 갑옷
var _ahead := []         # 아직 읽지 않은 갑옷의 그림 [종류, 동작]. 처음 움직이는 순간에 읽으면 화면이 멈칫해, 한 장씩 미리 읽습니다
var _inside := 0         # 둘레 안에 서 있는 갑옷의 수
var _outside := OUTSIDE
var _flame: Flame
var _halo := Sprite2D.new()      # 불꽃 둘레의 공기에 번지는 빛
var _puff := 0.0         # 장작이나 불을 막 받아 확 솟는 정도
var _shown := 1.0        # 화면에 보이는 온기. 갑자기 바뀌지 않게 warmth 를 따라갑니다
var _low := 0.0          # 꺼질 듯할 때 다음 소리까지
var _telling := 0.0      # 처음 보는 일을 말하고 있는 남은 시간
var _clock := 0.0
var _unlit := false      # 불이 붙기 전인 화로인지(chapel 의 unlit)
var _gate := Vector3.ZERO      # 큰 문의 자리와 너비
var _doors := {}         # 문의 모습 → 물건
var _rattle := 0.0       # 들이받힌 문이 흔들리는 남은 시간
var _yard := false       # 화로가 없는 마당의 싸움인지
var _past := false       # 그 싸움에서 할 일을 다 했는지. 적이 남아 있어도 끝납니다
var _call := -1.0        # 마당에서 안으로 뛰어들라고 외친 뒤의 시간. 음수면 아직입니다
var _busy := false       # 싸우는 중이었는지
var _rim := 0.0          # 바닥의 둘레가 보이는 정도. 싸우는 동안에만 보입니다
var _laid := -1          # 몇 번째 싸움의 장작이 놓여 있는지
var _door_gap := -1      # 부서진 문으로 들어오는 틈의 차례
var _bowing := 0.0       # 대장이 무릎을 꿇고 있는 남은 시간
var _linger := false     # 막 이겨서, 이어지는 장면이 화면을 다 덮기를 기다리는 동안. 카메라가 화로를 보던 그대로 있습니다


func setup(data: Dictionary) -> void:
	at = Fight._point(data.hearth)
	position = at + Vector2(0, 1)      # 장작 그림보다 앞에서 탑니다
	for pair: Array in data.get("gaps", []):
		gaps.append(Fight._point(pair))
		_from.append(Vector2(pair[2], pair[3]) if pair.size() > 3 else Vector2.INF)
	for pair: Array in data.get("panes", []):
		panes.append(Fight._point(pair))
	for pair: Array in data.get("floor", []):
		_floor.append(Fight._point(pair))
	frost.world = world
	frost.hearth = self
	spikes.world = world
	spikes.hearth = self
	for pair: Array in data.get("wood", []):
		wood.append({"at": Fight._point(pair), "by": Vector2.INF, "left": -1, "props": [], "sizes": []})
	_outside = data.get("outside", OUTSIDE)
	_unlit = data.get("unlit", false)
	lit = not _unlit
	if data.has("door"):
		_gate = Vector3(data.door[0], data.door[1], data.door[2])
		_door_gap = gaps.size()
		gaps.append(Vector2(_gate.x, _gate.y + DOORWAY[0]))
		_from.append(Vector2(_gate.x, _gate.y + DOORWAY[1]))
	_flame = Flame.column(Vector2(0, -12), TALL[1][1] * 1.3, TALL[0][1] * 1.4)
	_flame.lamp = Flame.light(1500.0, 1.2, Color("ff964a"))
	_flame.lamp.position = Vector2(0, -30)
	add_child(_flame)
	add_child(_flame.lamp)
	_halo.texture = _flame.lamp.texture
	_halo.position = Vector2(0, -44)
	_halo.material = CanvasItemMaterial.new()
	_halo.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add_child(_halo)
	for fight: Dictionary in world._data.get("fights", []):
		for row: Array in fight.get("hearth", {}).get("come", []):
			for motion: String in Armour.MOTIONS[row[1]]:
				if not _ahead.has([row[1], motion]):
					_ahead.append([row[1], motion])
			if row[1] == "armour_chief":      # 깃발을 쪼개는 데 오래 걸려 미리 해 둡니다
				Shards.pieces("ice_banner", IceBanner.ART.get_image())
	_show()


func _exit_tree() -> void:
	Sound.stop_loop(0.3, "hearth")


## 지금 불을 지키며 싸우는 중인지. 마당의 싸움이나, 물결 사이의 장면에서는 아닙니다.
func on() -> bool:
	return world.fighting and lit and not _row.is_empty() and not _yard


## 카메라가 화로를 함께 담고 있어야 하는지. 싸우는 동안과, 이긴 뒤 화면이 어두워질 때까지입니다.
func watched() -> bool:
	return on() or _linger


## 이 싸움의 줄에 id 가 켜져 있는지.
func has(id: String) -> bool:
	return _row.get(id, false)


## spot 이 방 안인지. 밖은 훨씬 춥습니다.
func within(spot: Vector2) -> bool:
	return _floor.is_empty() or Geometry2D.is_point_in_polygon(spot, _floor)


## 갑옷과 싸우는 중인지(마당도).
func busy() -> bool:
	return world.fighting and not _row.is_empty()


## 따뜻한 둘레의 반지름(바닥의 px).
func reach() -> float:
	return lerpf(rules.reach[0], rules.reach[1], warmth) if out < 0.0 else 0.0


## spot 이 따뜻한 둘레의 안인지.
func warm(spot: Vector2) -> bool:
	return on() and out < 0.0 and Rules.span(spot - at) <= reach() and not iced(spot)


## 이 방에 있는 대장. 싸우는 중이거나, 져서 도끼에 기대어 무릎을 꿇고 있습니다. 없으면 null. 해돋이의 장면이 씁니다.
func warlord() -> ArmourChief:
	for foe in world.foes:
		if foe is ArmourChief:
			return foe
	return null


## 서 있는 얼음 깃발들. 먼저 꽂은 것이 앞입니다.
func banners() -> Array[IceBanner]:
	var list: Array[IceBanner] = []
	for foe in world.foes:
		if foe is IceBanner and foe.alive():
			list.append(foe)
	return list


## spot 이 얼음 깃발의 둘레라, 불가라도 얼어 있는지.
func iced(spot: Vector2) -> bool:
	for flag in banners():
		if Rules.span(spot - flag.position) <= flag.reach():
			return true
	return false


## 대장이 spot 에 깃발을 꽂았습니다. 이미 most 개가 서 있으면 먼저 꽂은 것이 부서집니다.
func hoist(spot: Vector2) -> void:
	var up := banners()
	if up.size() >= int(Rules.ICE_BANNER.most):
		up[0].shatter()
	var flag := world.join("ice_banner", spot)
	flag.bout = world.fight
	flag.number = world.foes.size()
	tally.planted += 1
	explain("banner", ["elf", "깃발 둘레가 얼어붙어요!"], ["reed", "깃발부터 부러뜨려!"])      # 지음


## 대장이 무릎을 꿇었습니다. 다른 갑옷은 치지만 않을 뿐 여전히 불로 걸어오고, 무릎을 다 꿇으면 싸움이 끝납니다.
func finish() -> void:
	_due.clear()
	_bowing = BOWED
	hush()
	spikes.clear()
	for flag in banners():
		flag.shatter()
	for foe in armours():
		if not foe is ArmourChief:
			foe.plod()


## 이 싸움이 다 끝나 가는지(대장이 무릎을 꿇었거나, 마당에서 안으로 뛰어들었음). 이때부터는 아무도 외치지 않고, 바닥의 예고도 그리지 않습니다.
func _over() -> bool:
	return _past or _bowing > 0.0


## 아직 나오지 않은 갑옷이나, 다시 일어날 쇳더미, 녹고 있는 갑옷이 남아 있는지. 그동안은 싸움이 끝나지 않습니다.
func coming() -> bool:
	return not _row.is_empty() and not _past and (_yard or _bowing > 0.0 or not _due.is_empty() or world.foes.any(func(foe: Bandit) -> bool: return foe is Armour and foe.state in ["heap", "melt"]))


## 이 싸움에서 할 일을 다 했는지. 그러면 적이 남아 있어도 싸움이 끝납니다.
func past() -> bool:
	return _past


## 이 싸움을 이긴 것으로 합니다: 남은 갑옷을 모두 치우고, 대장은 무릎을 꿇려 둡니다(저장한 자리에서 이을 때와 시험). dark 면 화면이 아직 어두운 때라, 장작도 곧바로 다음 싸움의 것으로 놓습니다.
func win(dark := false) -> void:
	_past = true
	if dark:
		_lay_wood()
	spikes.clear()
	for foe: Bandit in world.foes.duplicate():
		if foe is IceBanner or (foe is Armour and not foe is ArmourChief):
			world.remove(foe)
	for row: Array in _row.get("come", []):
		if row[1] != "armour_chief":
			continue
		var lord := warlord()
		if lord == null:      # 이어 할 때는 아직 들어서지 않았습니다
			lord = world.join(row[1], Fight._point(row[2]))
			lord.awake = true
			lord.bout = world.fight
			lord.facing = Vector2.UP
		lord.kneel_now()


func armours() -> Array[Armour]:
	var list: Array[Armour] = []
	for foe in world.foes:
		if foe is Armour and foe.state != "melt":
			list.append(foe)
	return list


## 둘레 안에 든 갑옷 한 벌이 1초에 불을 식히는 만큼. 여럿이 모일수록 저마다 더 세게 식힙니다.
func cold() -> float:
	return float(rules.sap) * (1.0 + float(rules.throng) * maxf(0.0, _inside - 1.0))


## 지금 손을 내밀고 있는 갑옷의 수.
func guests() -> int:
	return armours().filter(func(foe: Armour) -> bool: return foe.state == "warm").size()


## 싸움을 시작하거나 다시 합니다(Fight.begin). going_on 이면 앞의 싸움에서 이어지는 것이라, 불은 타던 그대로입니다.
func reset(going_on: bool) -> void:
	var fights: Array = world._data.get("fights", [])
	_row = fights[world.fight].get("hearth", {}) if world.fight < fights.size() else {}
	rules = Rules.HEARTH.merged(_row, true)
	_yard = _row.get("yard", false)
	_past = false
	_call = -1.0
	_busy = false
	_due = (_row.get("come", []) as Array).duplicate()
	_t = 0.0
	_wave = -1.0
	_seats.clear()
	_low = 0.0
	frost.clear()
	spikes.clear()
	_bowing = 0.0
	tally = {"nipped": 0, "seized": 0, "steal": 0.0, "sap": 0.0, "bowled": 0, "fade": 0.0, "log": 0.0, "flare": 0.0, "spill": 0.0, "back": 0.0, "logs": 0, "knocked": 0, "rose": 0, "melted": 0, "breath": 0.0, "spike": 0.0, "choked": 0, "planted": 0, "broke": 0}
	if not going_on or out >= 0.0:
		warmth = rules.start
		_shown = warmth
	if out >= 0.0:
		_freeze(0.0)
	out = -1.0
	if world.host and world.fight < fights.size() and _yard and not going_on:
		world.host.restore()
	settle(not going_on)
	_show()


## 불과 문을 지금까지 들어선 마지막 싸움의 모습으로 놓습니다. 장면을 기다리는 싸움은 아직 들어서지 않은 것이라, 그 앞의 싸움이 끝난 모습 그대로입니다.
## 맵을 처음부터 다시 열거나 이어 할 때는 이야기의 기록이 되살아난 뒤에 한 번 더 부릅니다(Fight.restart). fresh 면 장작도 처음의 수로 다시 놓습니다.
func settle(fresh := true) -> void:
	var fights: Array = world._data.get("fights", [])
	var last := {}
	for i in range(mini(world.fight, fights.size() - 1), -1, -1):
		if fights[i].has("hearth") and (i < world.fight or not world.town.waits(fights[i])):
			last = fights[i].hearth
			break
	lit = not _unlit or not (last.is_empty() or last.get("yard", false))
	_put_door(last.get("door", "open"))
	if fresh:
		_lay_wood()


# --- 불 붙이기와 문 ---

## 꺼져 있던 화로에 불을 붙입니다. 주인공이 화로 곁에서 대검의 불을 풀어도 붙습니다(released).
func kindle() -> void:
	if lit:
		return
	lit = true
	warmth = rules.start
	_shown = 0.0
	_blow()
	kindled.emit()


## 문을 그 모습으로 바꿉니다("open", "shut", "broken"). 닫히면 아무도 지나지 못하고, 마당에 남아 있던 갑옷은 치워집니다.
func swing(how: String) -> void:
	if door == how:
		return
	_put_door(how)
	var at_ := Vector2(_gate.x, _gate.y)
	if how == "broken":
		Sound.play("gate_break", 0.0, 0.0)
		world.shake(17.0)
		for i in 7:
			world.chips(at_ + Vector2(randf_range(-110, 110), randf_range(-190, -20)), 9, 1.3, Vector2(randf_range(-0.5, 0.5), -1))
			world.dust(at_ + Vector2((i - 3) * 38.0, 6), 9)
	else:
		Sound.play("door_shut", -1.0, 0.0)
		world.shake(5.0)
		world.dust(at_, 10)


## 밖에서 문을 한 번 들이받습니다. 문이 흔들리고 눈가루가 떨어집니다.
func batter() -> void:
	_rattle = 0.42
	Sound.play("gate", -1.0, 0.04)
	Sound.play("crate_smash", -11.0, 0.05)
	world.shake(9.0)
	for i in 5:
		world.dust(Vector2(_gate.x + (i - 2) * 48.0, _gate.y - 6.0), 5)
	world.splash(Vector2(_gate.x, _gate.y - 210.0), Vector2.DOWN, 22, 0.5, [FROST, Color.WHITE, Color("a9c4e6")])


func _put_door(how: String) -> void:
	if _gate == Vector3.ZERO:
		return
	if _doors.is_empty():
		for prop in world.props:
			if prop.kind in DOORS.values():
				_doors[DOORS.find_key(prop.kind)] = prop
		var first: Prop = _doors.values()[0]
		for id: String in DOORS:
			if not _doors.has(id):
				var prop := Prop.new()
				prop.setup(DOORS[id], first.position, false)
				world.people_layer().add_child(prop)
				world.props.append(prop)
				_doors[id] = prop
		world._patched = false
	if door == how:
		return
	door = how
	for id: String in _doors:
		_doors[id].visible = id == how
	world.bar(Rect2(_gate.x - _gate.z * 0.5, _gate.y + SILL[0], _gate.z, SILL[1] - SILL[0]), how != "shut")
	if how == "shut":
		for foe: Bandit in world.foes.duplicate():
			if foe is Armour and foe.bout < world.fight:
				world.remove(foe)


## spot 이 예배당의 안인지.
func indoors(spot: Vector2) -> bool:
	return spot.y < _gate.y + SILL[0] and absf(spot.x - _gate.x) < _gate.z * 3.0


## 온기가 much 만큼 오릅니다. why 는 셈에 적는 까닭입니다(log, flare, back).
func feed(much: float, why: String) -> void:
	if out >= 0.0:
		return
	tally[why] += minf(much, 1.0 - warmth)
	warmth = minf(1.0, warmth + much)
	_puff = maxf(_puff, clampf(much * 3.0, 0.04, 1.0))


## 온기가 much 만큼 줄어듭니다. 다하면 불이 꺼집니다.
func chill(much: float, why: String) -> void:
	if out >= 0.0 or _over():      # 대장이 무릎을 꿇은 뒤에는 꺼지지 않습니다
		return
	tally[why] += minf(much, warmth)
	warmth = maxf(0.0, warmth - much)
	if warmth <= 0.0:
		_go_out()


## 불이 꺼져 넷이 하얗게 얼어붙습니다.
func _go_out() -> void:
	out = 0.0
	Sound.play("quench", -2.0, 0.0)
	Sound.play("fire_out", -3.0, 0.0)
	Sound.stop_loop(0.5, "hearth")
	Sound.stop_loop(0.5, "breath")
	world.deaths += 1


## 넷과 갑옷들의 몸이 하얗게 어는 정도 0~1.
func _freeze(much: float) -> void:
	world.hero.figure.veil(FROST, much, 0.0)
	for mate in world.party.mates:
		mate.figure.veil(FROST, much, 0.0)


## 세상이 멈춰 있는지(불이 꺼져 얼어붙었는지). Fight 가 묻습니다.
func frozen() -> bool:
	return out >= 0.0


## 얼어붙은 뒤의 시간이 흐릅니다. 다시 시작할 때가 되면 true.
func thaw(dt: float) -> bool:
	if out < 0.15 and out + dt >= 0.15:
		world.hud.title("불이 꺼졌습니다", 0.7)
	out += dt
	_freeze(clampf(out / 0.7, 0.0, 1.0) * 0.72)
	_show()
	return out > FROZEN


func step(dt: float) -> void:
	if not _ahead.is_empty() and Figure.warm(_ahead[0][0], _ahead[0][1]):
		_ahead.pop_front()
	_clock += dt
	_telling = maxf(0.0, _telling - dt)
	_puff = maxf(0.0, _puff - dt * 1.4)
	_shown = lerpf(_shown, warmth, 1.0 - exp(-(6.0 if world.fighting else 1.6) * dt))
	_rim = move_toward(_rim, 1.0 if on() else 0.0, dt * 1.6)
	if _rattle > 0.0:
		_rattle = maxf(0.0, _rattle - dt)
		_doors.shut.nudge(Vector2(roundf(5.0 * sin(_rattle * 85.0) * _rattle / 0.42), 0))
	if _laid != _bout() and (busy() or world.ending.covered()):
		_lay_wood()
	if busy() and not _busy:      # 앞의 장면이 불과 문을 다 바꿔 놓지 않았더라도, 싸움은 늘 제 모습으로 시작합니다
		settle(false)
		if _row.get("dwindle", false) or warmth < float(rules.start):
			warmth = rules.start
	elif not busy() and not _row.is_empty() and lit and (_row.get("dwindle", false) or warmth < float(rules.start)):
		warmth = move_toward(warmth, rules.start, dt * 0.07)
	_linger = (_linger or (_busy and not busy() and lit and not _yard)) and not busy() and not world.ending.covered()
	_busy = busy()
	if not busy():
		for foe in armours():
			if foe.bout < world.fight and not foe.tame:
				foe.stop()
	elif _bowing > 0.0:
		_bowing -= dt
		_past = _bowing <= 0.0
	elif world.hero.alive() and not _past:
		_t += dt
		_send()
		if _yard:
			_mind_yard(dt)
		elif lit:
			_inside = armours().filter(func(foe: Armour) -> bool: return foe.alive() and warm(foe.position)).size()
			chill(float(rules.fade) * dt, "fade")
			_worry(dt)
	_spread(dt)
	spikes.step(dt)
	frost.step(dt)
	_show()


## 마당의 싸움. 갑옷이 다시 일어나는 것을 보고 나면 리드가 안으로 부르고, 주인공이 문 안으로 뛰어들면 끝납니다. 부르기 전에 제 발로 들어가도 됩니다.
func _mind_yard(dt: float) -> void:
	if indoors(world.hero.position) and _t > YARD:
		_past = true
	elif _call < 0.0:
		if (tally.rose > 0 and _t > YARD) or _t > YARD * 3.0:
			_call = 0.0
			explain("yard", ["hero", "왜 자꾸 일어나!"], ["reed", "끝이 없어. 안으로!"])
	else:
		_call += dt
		if _call > 5.0:
			say("reed", "yard", ["안으로! 문으로 들어가!", "끝이 없다니까. 안으로!"], 7.0)


## 카메라가 볼 자리. 주인공을 따라가되 화로 쪽으로 붙들려, 불이 늘 화면 안에 있습니다.
func view(look: Vector2) -> Vector2:
	var lord := warlord()
	var toward := (lord.position - at) * LORDLY if lord != null and watched() else Vector2.ZERO
	var eye := at + VIEW - Vector2(0, _row.get("lift", 0.0)) + (look - at) * Vector2(0.42, 0.40) + toward
	return eye.clamp(world.hero.position - Vector2(500, 370), world.hero.position + Vector2(680, 330))      # 부서진 문 밖까지 나가도 주인공은 화면 안에 있고, 오른쪽 아래의 단축 칸에 가리지 않습니다


# --- 갑옷이 들어오는 차례 ---

## 때가 된 갑옷을 들여보냅니다. 방 안에 너무 많으면 기다리고, 방이 비면 다음 것을 앞당깁니다.
func _send() -> void:
	if _due.is_empty():
		return
	var inside := armours().size()
	if inside == 0:
		_t = maxf(_t, float(_due[0][0]) - float(rules.quick))
	if _t < float(_due[0][0]):
		return
	if inside >= int(rules.most):
		_t = _due[0][0]      # 늦게 나온 만큼 뒤의 차례도 함께 밀립니다. 한꺼번에 몰려나오지 않습니다
		return
	var row: Array = _due.pop_front()
	if row[1] == "armour_bow":
		if not _man_pane(int(row[2])):
			_due.append([_t + TAKEN, row[1], row[2]])
			_due.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	elif row[2] is Array:
		_step_out(row[1], Fight._point(row[2]))
	else:
		bring(row[1], int(row[2]))


## 마당에 줄지어 서 있던 갑옷 가운데 spot 에서 가장 가까운 것이 걸어 나옵니다.
func _step_out(kind: String, spot: Vector2) -> void:
	var from: Array = world.host.take(spot, kind.trim_prefix("armour_")) if world.host else [spot, Vector2.UP]
	var foe := world.join(kind, from[0]) as Armour
	foe.facing = from[1]
	foe.awake = true
	foe.bout = world.fight
	foe.number = world.foes.size()
	foe._show(0.0)      # 첫 한 장에 임시 그림이 보이지 않게 합니다
	Sound.play("armour_creak", -4.0, 0.1)


## 활 갑옷이 which 째 창 너머의 어둠에서 걸어와 섭니다. 그 창에 이미 서 있으면 빈 창으로 가고, 다 찼으면 false 입니다.
func _man_pane(which: int) -> bool:
	for i in panes.size():
		var pane := (which + i) % panes.size()
		if armours().any(func(foe: Armour) -> bool: return foe.post == pane):
			continue
		var foe := world.join("armour_bow", panes[pane] + Vector2(0, PANE.from)) as Armour
		foe.awake = true
		foe.bout = world.fight
		foe.number = world.foes.size()
		foe.man(pane, panes[pane] + Vector2(0, PANE.stand), panes[pane] + Vector2(0, PANE.within))
		explain("bow", ["elf", "창에 활이 있어요!"], ["reed", "에일라, 저건 네가 맡아!"])      # 지음
		return true
	return false


## kind 를 which 째 틈의 바깥에서 걸려 들여보냅니다. 앞서 들어오는 갑옷이 있으면 그 뒤에 줄을 섭니다.
func bring(kind: String, which: int) -> Armour:
	which = which % gaps.size()
	var gap := gaps[which]
	var way := Rules.ground(gap - at).normalized()
	var from := gap + Rules.screen(way * _outside) if _from[which] == Vector2.INF else _from[which]
	var back := (from - gap).normalized()
	for other in armours():
		if not other.march.is_empty() and other.gap_of == which:
			from = gap + back * maxf(from.distance_to(gap), other.position.distance_to(gap) + FILE)
	var foe := world.join(kind, from) as Armour
	foe.awake = true
	foe.bout = world.fight
	foe.number = world.foes.size()
	if float(rules.frail) != 1.0:
		foe.rules = foe.rules.merged({"hp": roundf(float(foe.rules.hp) * float(rules.frail))}, true)
		foe.hp = foe.rules.hp
	foe.come_in(which, [gap, gap - Rules.screen(way * INSIDE)])
	return foe


# --- 불가의 자리 ---

## who 가 설 불가의 자리. 오던 쪽에서 가깝고 옆이 빈 자리를 고릅니다.
func seat(who: Armour) -> Vector2:
	for i: int in _seats.keys():
		if not is_instance_valid(_seats[i]) or not (_seats[i] as Armour).alive():
			_seats.erase(i)
		elif _seats[i] == who:
			return spot_of(i)
	var best := 0
	var least := INF
	for i in SEATS:
		if _seats.has(i):
			continue
		var cost := Rules.span(spot_of(i) - who.position) + (170.0 if _seats.has(i - 1) else 0.0) + (170.0 if _seats.has(i + 1) else 0.0)
		if cost < least:
			least = cost
			best = i
	_seats[best] = who
	return spot_of(best)


func spot_of(i: int) -> Vector2:
	return at + Rules.screen(Vector2.from_angle(deg_to_rad(lerpf(SEAT_FROM, SEAT_TO, i / (SEATS - 1.0))))) * SEAT


## who 가 불가를 떠났습니다.
func leave(who: Armour) -> void:
	for i: int in _seats.keys():
		if _seats[i] == who:
			_seats.erase(i)


# --- 토비의 장작 ---

## 장작을 맞춰 놓을 싸움. 이겼으면 다음 싸움이고, 다 이겼으면 마지막 싸움입니다.
func _bout() -> int:
	return mini(world.fight + int(_past), (world._data.get("fights", []) as Array).size() - 1)


## 지금의(또는 곧 올) 싸움의 줄에 적힌 수대로 장작을 놓습니다.
func _lay_wood() -> void:
	_laid = _bout()
	var rows: Array = world._data.fights[_laid].get("hearth", {}).get("wood", range(wood.size()).map(func(i: int) -> Array: return [i, -1])) if _laid >= 0 else []
	for i in wood.size():
		var heap := wood[i]
		if heap.props.is_empty():
			for prop in world.props:
				if prop.position.distance_to(heap.at) < 4.0:
					heap.props = [prop]
			var one := Prop.new()
			one.setup(LAST, heap.at, i % 2 == 1)
			one.visible = false
			world.people_layer().add_child(one)
			world.props.append(one)
			heap.props.append(one)
			heap.sizes = heap.props.map(func(prop: Prop) -> float: return prop.radius)
			one.radius = 0.0
			world._patched = false
		var row := rows.filter(func(pair: Array) -> bool: return int(pair[0]) == i)
		heap.left = int(row[0][1]) if not row.is_empty() else 0
		_stand_wood(heap)


## 남은 장작의 수에 맞는 물건만 세워 둡니다: 둘 이상이면 의자 무더기, 하나면 부서진 의자 하나, 없으면 빈자리.
func _stand_wood(heap: Dictionary) -> void:
	var shown: int = heap.props.size() - 1 if heap.left == 1 else (0 if heap.left != 0 else -1)
	var moved: bool = heap.by == Vector2.INF
	for i: int in heap.props.size():
		var prop: Prop = heap.props[i]
		if prop.visible != (i == shown):
			prop.visible = i == shown
			prop.radius = heap.sizes[i] if prop.visible else 0.0
			moved = true
	if not moved:
		return
	world._patched = false
	world.regrid(Rect2(heap.at, Vector2.ZERO).grow(float(heap.sizes.max()) + 14.0))
	var out := Rules.screen(Rules.ground(at - heap.at).normalized())      # 물건의 크기가 바뀌면 토비가 서는 자리도 바뀝니다
	var far := NEARLY
	while far < 300.0 and world.settle(heap.at + out * far).distance_to(heap.at + out * far) > 1.0:
		far += 6.0
	heap.by = heap.at + out * (far + 4.0)


## 장작이 남아 있는 더미의 차례.
func stacks() -> Array:
	return range(wood.size()).filter(func(i: int) -> bool: return wood[i].left != 0)


## 토비가 더미에서 장작 하나를 집었습니다. 마지막이면 의자가 없어집니다.
func pick(heap: Dictionary) -> void:
	world.dust(heap.at, 6)
	if heap.left < 0:
		return
	heap.left -= 1
	if heap.left == 0:
		world.dust(heap.at, 16)
		world.chips(heap.at + Vector2(0, -30), 14, 0.8, Vector2.UP)
		Sound.play("crate_smash", -12.0, 0.1)
	_stand_wood(heap)
	if stacks().is_empty():      # 지음
		explain("bare", ["priest", "의자가 다 탔습니다! 이게 끝입니다!"], ["reed", "그럼 저 녀석들이 장작이야. 불가에서 녹여!"])
	elif stacks().size() == 2:
		say("priest", "wood", ["의자가 두 개 남았습니다!"], 9.0)


## 지금 가지러 가기 좋은 장작 더미. 가깝고 곁에 갑옷이 없는 것입니다. 남은 장작이 없으면 {} 입니다.
func pile(from: Vector2) -> Dictionary:
	var best := {}
	var least := INF
	for heap in wood:
		if heap.left == 0:
			continue
		var cost := Rules.span(heap.by - from) * 0.5 + Rules.span(heap.by - at)
		for foe in armours():
			if foe.alive():
				cost += maxf(0.0, 330.0 - Rules.span(foe.position - heap.by)) * 3.0
		if cost < least:
			least = cost
			best = heap
	return best


## 장작을 넣을 자리. 불의 남쪽에서 from 에 가까운 데입니다.
func stoke_spot(from: Vector2) -> Vector2:
	var angle := clampf(rad_to_deg(Rules.ground(from - at).angle()), 40.0, 140.0) if from.y > at.y else (50.0 if from.x > at.x else 130.0)
	return at + Rules.screen(Vector2.from_angle(deg_to_rad(angle))) * STOKE


## 토비가 장작 하나를 넣었습니다.
func log_on() -> void:
	tally.logs += 1
	feed(rules.log, "log")
	Sound.play("fire_pop", -3.0, 0.1)
	for i in 14:
		world.ember(at + Vector2(randf_range(-22, 22), randf_range(-40, -10)), Vector2(randf_range(-60, 60), randf_range(-190, -60)))


# --- 주인공의 칼과 불 ---

## 주인공이 휘두른 칼에 밖의 쇳더미가 걸리면 벤 쪽으로 미끄러집니다. 둘레 안으로 들어가면 녹습니다.
func struck(cut: Dictionary) -> void:
	if not on() or out >= 0.0:
		return
	var hero := world.hero
	for heap in armours():
		if heap.state == "heap" and heap.t > 0.2 and Rules.in_arc(hero.position, hero.facing, heap.position, heap.radius, cut.reach, cut.arc):      # 방금 무너뜨린 그 칼에 또 밀리지는 않습니다
			var to := heap.position - hero.position
			heap.knock((hero.facing + to.normalized()).normalized() if to != Vector2.ZERO else hero.facing, cut.get("heavy", false) or cut.get("fling", false))


## 주인공이 at 에서 대검의 불을 풀었습니다. 화로의 곁이면 불이 확 살아나고, 온기가 방으로 번져 나갑니다.
func released(spot: Vector2) -> void:
	for heap in armours():      # 대검에서 터진 불에 닿은 더미는 어디서든 녹습니다
		if heap.state == "heap" and Rules.span(heap.position - spot) < float(Rules.HEAT.reach) + heap.radius:
			heap.scald()
	if out >= 0.0 or Rules.span(spot - at) > float(rules.near):
		return
	if not lit:
		kindle()
	elif on():
		feed(rules.flare, "flare")
		_wave = 0.0
		_waved.clear()
		_blow()


## 화로의 불이 확 솟습니다.
func _blow() -> void:
	_puff = 1.0
	Sound.play("fire_rush", -1.0, 0.0)
	world.shake(8.0)
	for i in 40:
		var way := Rules.screen(Vector2.from_angle(TAU * i / 40.0))
		world.ember(at + way * 24.0 + Vector2(0, -16), way * randf_range(180.0, 460.0))


## 번져 나가는 온기의 반지름. 없으면 0.
func wave() -> float:
	if _wave < 0.0:
		return 0.0
	var x := clampf(_wave / float(rules.wave_time), 0.0, 1.0)
	return float(rules.wave) * (1.0 - (1.0 - x) * (1.0 - x))


func _spread(dt: float) -> void:
	if _wave < 0.0:
		return
	_wave += dt
	var far := wave()
	for foe in armours():
		if not _waved.has(foe) and Rules.span(foe.position - at) < far:
			_waved[foe] = true
			foe.scald()
	for flag in banners():
		if Rules.span(flag.position - at) < far:
			flag.melt()
	frost.scorch(far)
	if _wave > float(rules.wave_time) + 0.25:
		_wave = -1.0


# --- 보이는 것 ---

func _show() -> void:
	_flame.visible = lit
	_flame.lamp.visible = lit
	_halo.visible = lit
	if not lit:
		if _burning:
			Sound.stop_loop(0.3, "hearth")
		_burning = false
		return
	var live := clampf(_shown, 0.0, 1.0) if out < 0.0 else maxf(0.0, _shown * (1.0 - out / 0.45))
	var low := out < 0.0 and on() and warmth < float(rules.low)
	var gutter := (0.80 + 0.20 * sin(_clock * 11.0) * sin(_clock * 3.7)) if low else 1.0      # 꺼질 듯 펄럭입니다
	_flame._put("tall", lerpf(TALL[0][0], TALL[0][1], live) * (1.0 + 0.4 * _puff))
	_flame._put("half_width", lerpf(TALL[1][0], TALL[1][1], live) * (1.0 + 0.2 * _puff))
	_flame.power = (lerpf(0.70, 1.12, live) * gutter + 0.35 * _puff) if out < 0.0 else live
	var wide := lerpf(float(rules.reach[0]), float(rules.reach[1]), live) * 4.0 * (1.0 + 0.12 * _puff)      # 바닥의 둘레 바로 바깥에서 어둠이 시작됩니다
	_flame.lamp.scale = Vector2(wide, wide * Rules.SQUASH) / 256.0
	_flame.lamp_power = (lerpf(0.75, 1.75, live) * gutter + 0.5 * _puff) if out < 0.0 else live
	_flame.lamp.energy = _flame.lamp_power
	_halo.scale = Vector2(3.3, 2.7) * lerpf(0.55, 1.15, live)
	_halo.modulate = Color(1.0, 0.50, 0.18, clampf(0.17 * _flame.lamp_power * (0.93 + 0.07 * sin(_clock * 7.3) * sin(_clock * 3.1)), 0.0, 0.5))
	if out < 0.0:
		if not _burning:
			Sound.loop("fire_loop", -12.0, "hearth")
		Sound.level("hearth", lerpf(-26.0, -9.0, live) + 5.0 * _puff - 50.0 * clampf(Rules.span(world.eye() - at) / 1600.0 - 0.5, 0.0, 1.0))      # 멀어지면 들리지 않습니다
	_burning = out < 0.0


var _burning := false


## 불이 작아지면 푸시시 하는 소리와 넷의 말로 알립니다.
func _worry(dt: float) -> void:
	_low -= dt
	if warmth >= float(rules.low):
		return
	if _low <= 0.0:
		_low = lerpf(0.9, 1.9, warmth / float(rules.low))
		Sound.play("quench", -17.0, 0.12)
	if world.hero.can_release():
		say("reed", "fire", ["화덕 뒀다 뭐 해! 화로에 부어!", "모루, 화로 옆에서 불을 풀어!"], 14.0)
	elif world.hero.held != "great" and world.hero.owned.has("great") and not said.has("swap"):      # 지음. 칼만 들고 있으면 불을 살릴 길이 없습니다
		if say("reed", "swap", ["대검으로 바꿔! 불에 먹여!"], 14.0):
			said["swap"] = true
	else:
		say("priest", "low", ["불이, 불이 꺼집니다!", "안 됩니다, 꺼지면 안 됩니다!"], 12.0)


## 동료 id 가 외칩니다. 같은 갈래(key)의 말은 every 초에 한 번입니다. 싸움이 벌어진 동안에만 합니다.
func say(id: String, key: String, lines: Array, every: float) -> bool:
	var mate := world.party.mate_of(id)
	return mate != null and not _over() and world.party.up(mate) and world.party.shout(mate, "hearth_" + key, lines, every, Speech.reading(lines[0]))


## 처음 보는 일에 한 번만 하는 두 마디. 앞의 말이 끝날 때쯤 뒤의 사람이 받습니다.
func explain(key: String, first: Array, then: Array) -> void:
	if said.has(key) or _telling > 0.0 or _over():      # 말이 겹치면 다음에 그 일이 또 벌어질 때 합니다
		return
	said[key] = true
	_telling = Speech.reading(first[1]) + Speech.reading(then[1]) + 1.0
	var one: Node2D = world.hero if first[0] == "hero" else world.party.mate_of(first[0])
	var two: Node2D = world.hero if then[0] == "hero" else world.party.mate_of(then[0])
	if one != null and world.party.up(one):
		world.speech.say(one, first[1], 0.0, Speech.reading(first[1]))
	if two != null and world.party.up(two):
		world.speech.say(two, then[1], Speech.reading(first[1]) * 0.75, Speech.reading(then[1]) + 0.4)


## 하던 말을 그치고 말풍선을 거둡니다. 그 일이 벌써 지나가 버렸을 때 부릅니다.
func hush() -> void:
	_telling = 0.0
	world.speech.clear()


## 바닥에 그리는 것(floor_marks.gd): 따뜻한 둘레, 번져 나가는 온기, 다시 일어날 쇳더미에 남은 시간.
func paint(on_: CanvasItem) -> void:
	if out >= 0.0:
		return
	if _rim > 0.0:
		_paint_rim(on_)
	for flag in banners():
		flag.paint(on_)
	if _call >= 0.0 and not _past and busy():
		_paint_way_in(on_)
	frost.paint(on_)
	if busy() and not _over():
		for heap in armours():
			if heap.state == "heap":
				heap.paint_rise(on_)


func _paint_rim(on_: CanvasItem) -> void:
	var low := warmth < float(rules.low)
	var beat := 0.5 + 0.5 * sin(_clock * (9.0 if low else 1.7))
	var rim := _circle(at, reach())
	on_.draw_colored_polygon(rim, Color(GOLD, (0.13 + 0.06 * _puff) * _rim))
	rim.append(rim[0])
	on_.draw_polyline(rim, Color(0.24, 0.10, 0.03, 0.30 * _rim), 7.0)
	on_.draw_polyline(rim, Color(1.0, 0.84, 0.48, ((0.45 + 0.45 * beat) if low else (0.55 + 0.10 * beat)) * _rim), 3.0)
	var far := wave()
	if far > 0.0:
		var x := far / float(rules.wave)
		for band: Array in [[0.0, 0.75, 9.0], [34.0, 0.45, 18.0], [80.0, 0.22, 34.0]]:
			if far > band[0]:
				var ring := _circle(at, far - band[0])
				ring.append(ring[0])
				on_.draw_polyline(ring, Color(1.0, 0.80, 0.40, band[1] * (1.0 - x * x)), band[2])


## 마당에서 뛰어들 문 앞의 바닥. 문 쪽으로 흐르는 금빛 꺾쇠 셋입니다.
func _paint_way_in(on_: CanvasItem) -> void:
	var seen := clampf(_call / 0.5, 0.0, 1.0)
	for i in 3:
		var x := fposmod(_clock * 0.9 + i / 3.0, 1.0)
		var tip := Vector2(_gate.x, _gate.y + 118.0 - 130.0 * x)
		var line := PackedVector2Array([tip + Vector2(-56, 34), tip, tip + Vector2(56, 34)])
		on_.draw_polyline(line, Color(0.24, 0.10, 0.03, 0.55 * seen * sin(PI * x)), 13.0)
		on_.draw_polyline(line, Color(1.0, 0.86, 0.50, 0.95 * seen * sin(PI * x)), 7.0)


static func _circle(middle: Vector2, far: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in RIM:
		points.append(middle + Rules.screen(Vector2.from_angle(TAU * i / RIM)) * far)
	return points
