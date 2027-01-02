class_name SpareBlanket
extends Node2D
## 바람에 날아간 토비의 빨간 여분 담요(다섯째 날). 다음에 숨을 자리의 꼭대기에 걸려 펄럭이다가, 들숨이 오면 그다음 자리로 날아갑니다. 언제 어디로 날아갈지는 blizzard_pass.gd 가 정합니다.
## 흰 안개의 위, 눈발의 밑에 그려(gale_view.gd 의 carry) 눈보라 속에서도 갈 곳이 늘 빨갛게 보입니다. 언덕에 닿아 바람 밖으로 나온 뒤로는 곰의 장면(bear_scene.gd)이 이어서 그립니다.

const PICTURE := "res://assets/props/blanket_%s.png"
const CLOTHS := {"hung": [6, Vector2(12, 16), 0.09], "limp": [2, Vector2(45, 10), 0.9], "fly": [8, Vector2(95, 75), 0.07]}      # 모습마다 [장의 수, 그림에서 걸리는 점, 한 장의 초]
const WIDE := 190.0                   # 펄럭이는 그림 한 장의 너비. 들숨에는 뒤집어 반대쪽으로 날립니다
const TUG := 0.28                     # 들숨에 팽팽해졌다가 낚아채이기까지
const ARC := 150.0                    # 날아가는 동안 떠오르는 높이와, 옆으로 일렁이는 폭
const SWAY := 24.0

## 걸려 있거나 날아가 걸릴 점.
var at := Vector2.ZERO
var _from := Vector2.ZERO
var _wait := 0.0
var _t := -1.0
var _sec := 1.0
var _age := 0.0
var _cloth := Sprite2D.new()
var _arts := {}                       # 그리는 동안 붙잡아 둡니다. 놓치면 흰 네모로 나옵니다


func _ready() -> void:
	_cloth.centered = false
	for how: String in CLOTHS:
		_arts[how] = load(PICTURE % how)
	add_child(_cloth)
	visible = false


## to 에 걸어 놓습니다.
func hang(to: Vector2) -> void:
	at = to
	_t = -1.0
	visible = true


## 팽팽해졌다가 to 까지 sec 초에 날아갑니다.
func fly(to: Vector2, sec: float) -> void:
	_from = at
	at = to
	_t = 0.0
	_wait = TUG
	_sec = sec
	visible = true


func flying() -> bool:
	return _t >= 0.0


## power 는 지금 부는 세기입니다(gale.gd 의 것. 날숨이 양수).
func step(dt: float, power: float) -> void:
	if not visible:
		return
	_age += dt
	var how := "hung" if absf(power) > 0.18 else "limp"
	var spot := at
	if flying():
		how = "hung"
		spot = _from
		if _wait > 0.0:
			_wait -= dt
			if _wait <= 0.0:
				Sound.play("cloth_wipe", -3.0)
		else:
			how = "fly"
			_t += dt
			var x := minf(_t / _sec, 1.0)
			spot = _from.lerp(at, smoothstep(0.0, 1.0, x)) + Vector2(SWAY * sin(x * 11.0), -ARC * sin(x * PI))
			if x >= 1.0:
				_t = -1.0
				Sound.play("cloth_wipe", -8.0)
	_show(how, spot, power < 0.0)


func _show(how: String, spot: Vector2, back: bool) -> void:
	var row: Array = CLOTHS[how]
	_cloth.texture = _arts[how]
	_cloth.hframes = row[0]
	_cloth.frame = int(_age / (float(row[2]) * (0.7 if how == "hung" else 1.0))) % int(row[0])
	_cloth.flip_h = back and how != "limp"
	var hook: Vector2 = row[1]
	if how == "fly":      # 걸린 점이 없이 떠 있습니다. 걸려서 날리던 때와 이어지게, 천의 한가운데를 그만큼 비켜 놓습니다
		spot += Vector2(12.0 - WIDE * 0.5, 54.0)
	elif back and how == "hung":
		hook.x = WIDE - hook.x
	_cloth.position = (spot - hook).round()
