class_name GaleSound
extends Node
## 이야기의 눈보라의 소리입니다(gale.gd 에 딸림). 때가 바뀔 때마다 낌새(gale_hold), 날숨(gale_out), 들숨(gale_in)을 한 번씩 내고, 그 밑에 바람을 늘 옅게 깝니다.
## 바위나 토비의 짐 뒤에 숨어 있으면 날숨이 먹먹해지고, 바람 밖으로 나오면 모두 멀어집니다. 싸움에서 부르는 바람(blow, inhale)의 소리는 부르는 쪽이 냅니다.

const BUS := "Gale"                      # 이 소리들만 지나는 갈래. 효과음의 크기(Effects)를 따릅니다
const LOUD := {"hold": -2.0, "out": -1.0, "in": 0.0}      # 때마다의 크기(dB)
const BED := -19.0                       # 늘 깔리는 바람의 크기(dB)
const FAR := -12.0                       # 바람 밖에서 줄어드는 크기(dB). 하얀 벽 앞에서는 이만큼 작게 들립니다
const MUFFLE := -4.0                     # 숨어 있으면 더 줄어드는 크기(dB)
const HEARD := [720.0, 15000.0]          # 숨어 있을 때와 트인 데에서, 이보다 높은 소리(Hz)는 들리지 않습니다
const AGAIN := 0.45                      # 그 때에 머무는 동안(Gale.stay)에는, 소리가 끝나기 이만큼 전에 다시 겹쳐 냅니다
const GONE := -60.0

var _gale: Gale
var _voices: Array[AudioStreamPlayer] = []
var _turn := 0
var _bed := AudioStreamPlayer.new()
var _low: AudioEffectLowPassFilter
var _near := 0.0         # 바람 속에 들어와 있는 정도
var _hid := 0.0          # 숨어 있는 정도
var _on := 0.0           # 눈보라가 켜져 있는 정도


func setup(gale: Gale) -> void:
	_gale = gale
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Effects")
		AudioServer.add_bus_effect(AudioServer.bus_count - 1, AudioEffectLowPassFilter.new())
	_low = AudioServer.get_bus_effect(AudioServer.get_bus_index(BUS), 0)
	for i in 2:
		_voices.append(AudioStreamPlayer.new())
	for one: AudioStreamPlayer in _voices + [_bed]:
		one.bus = BUS
		add_child(one)
	var wind: AudioStreamOggVorbis = load(Sound.DIR % "wind_hush").duplicate()
	wind.loop = true
	_bed.stream = wind
	_bed.volume_db = BED
	gale.turned.connect(_say)
	_level()


func _say(beat: String) -> void:
	if not LOUD.has(beat):
		return
	_turn = 1 - _turn
	_voices[_turn].stream = load(Sound.DIR % ("gale_" + beat))
	_voices[_turn].volume_db = LOUD[beat]
	_voices[_turn].play()


func step(dt: float) -> void:
	var on := _gale.breathing()
	if not on and _on <= 0.0:
		return
	var at := _gale.world.hero.position
	_on = move_toward(_on, 1.0 if on else 0.0, dt / 1.2)
	_near = move_toward(_near, _gale.reach(at), dt * 1.5)
	_hid = move_toward(_hid, _gale.shelter(at) if _gale.power >= 0.0 else 0.0, dt * 4.0)
	_level()
	if on and not _bed.playing:
		_bed.play()
	elif not on and _on <= 0.0:
		_bed.stop()
		for one in _voices:
			one.stop()
	if on and _gale.beat == _gale.stay and LOUD.has(_gale.beat):
		var now := _voices[_turn]
		if not now.playing or now.get_playback_position() > now.stream.get_length() - AGAIN:
			_say(_gale.beat)


func _level() -> void:
	var at := AudioServer.get_bus_index(BUS)
	AudioServer.set_bus_volume_db(at, lerpf(GONE, 0.0, sqrt(_on)) + lerpf(FAR, 0.0, _near) + MUFFLE * _hid)
	_low.cutoff_hz = HEARD[1] * pow(HEARD[0] / HEARD[1], _hid)
