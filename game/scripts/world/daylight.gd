class_name Daylight
extends Node
## 하루의 때: 늦은 오후의 금빛, 저녁, 밤, 아침 안개. 맵 json 의 "hour" 가 처음의 때이고, 이야기가 turn("때", 초) 로 넘깁니다. json 에 hour 가 없으면 아무 일도 하지 않습니다.
## 하늘빛, 물빛, 떠다니는 것(breeze.gd 의 night 와 dawn)을 한 번에 바꿉니다. 창의 불은 집마다 켜는 차례가 이야기라서 여기서 켜지 않고 homes.gd 로 켭니다. 다만 lamps 가 1 인 때에는 길의 등불이 켜집니다.

## 때 → [하늘빛, 밤의 정도, 아침 안개, 길의 등불]
const HOURS := {
	"noon": [Color("ffffff"), 0.0, 0.0, 0.0],
	"gold": [Color("ffe7c0"), 0.0, 0.0, 0.0],
	"sunset": [Color("ffb98a"), 0.12, 0.0, 0.6],
	"dusk": [Color("a48bc4"), 0.55, 0.0, 1.0],
	"night": [Color(0.36, 0.43, 0.80), 1.0, 0.0, 1.0],
	"deep": [Color(0.29, 0.37, 0.76), 1.0, 0.0, 1.0],
	"dawn": [Color(1.0, 0.93, 0.80), 0.0, 1.0, 0.0],
	"morning": [Color(1.0, 0.96, 0.87), 0.0, 0.12, 0.0],      # 해가 들어 안개가 거의 걷힌 뒤
}

var world: Fight
var hour := ""
var _from: Array = []
var _to: Array = []
var _gone := 1.0
var _sec := 0.0


## 그 때로 sec 초에 걸쳐 넘어갑니다.
func turn(to: String, sec := 0.0) -> void:
	_from = _now()
	_to = HOURS[to]
	hour = to
	_sec = sec
	_gone = 0.0
	if sec <= 0.0:
		step(0.0)


## 아직 넘어가는 중인지.
func turning() -> bool:
	return hour != "" and _gone < 1.0


func step(dt: float) -> void:
	if hour == "" or _gone >= 1.0:
		return
	_gone = minf(_gone + dt / _sec, 1.0) if _sec > 0.0 else 1.0
	_paint(_now())


func _now() -> Array:
	if hour == "":
		return [world.sky.color, 0.0, 0.0, 0.0]
	return range(4).map(func(i: int) -> Variant: return lerp(_from[i], _to[i], _gone))


func _paint(now: Array) -> void:
	world.sky.color = now[0]
	world.dusk = now[0]      # 연출이 끝나면 하늘빛을 이것으로 되돌립니다(ending.gd)
	if world.breeze:
		world.breeze.night = now[1]
		world.breeze.dawn = now[2]
	world.wet(1.0 if world.sky.color.get_luminance() > 0.97 else 0.0)
	if world.homes:
		for id: String in world.homes.names():
			if id.begins_with("lamp"):
				world.homes.light(id, now[3])
