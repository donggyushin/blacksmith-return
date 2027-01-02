class_name Figure
extends Node2D
## 인물의 그림. assets/characters/<이름>/<동작>.png(칸 256, 발 (128,200). 큰 무기를 든 시트는 CELLS)을 읽습니다.
## 그 동작의 시트가 아직 없으면 임시 그림(주인공의 서 있는 그림에 색을 입히고 칼을 그린 것)을 씁니다.
## 시트가 그 이름의 자리에 들어오면 코드를 고치지 않아도 바뀝니다.
##
## 시트는 들여올 때 빈 자리를 빼고 담아 둡니다(addons/sheets/packer.gd). 그래서 시트를 그리는 Sprite2D 에는 늘 그것을 읽을 줄 아는 재질(plain, 또는 sheet.gdshaderinc 를 쓰는 셰이더)을 입히고, 크기는 whole, 그림은 cut 으로 얻습니다.

const DIR := "res://assets/characters/%s/%s.png"
const TILE := 16      # 담은 시트의 한 타일(packer.gd, sheet.gdshaderinc 와 같은 값)
const CELL := 256
const FOOT := Vector2(128, 200)
## 벌러덩 누운 그림의 그림자: 발에서 몸의 가운데까지와, 그 절반의 너비와 높이
const LAID_AT := Vector2(50, -6)
const LAID := Vector2(78, 15)
## 칸이 256 이 아닌 시트. 256 칸을 사방으로 똑같이 넓히거나 자른 것이라 발의 자리는 그만큼 옮겨집니다(tools/art/hero_great_sheets.py, chief_flail_sheets.py, monster_sheets.py, armour_sheets.py, snow_sheets.py).
## 한 동작만 멀리 뻗으면 "<이름>/<동작>" 으로 그 시트만 넓힙니다.
const CELLS := {"hero_great": 448, "chief_flail": 192, "slime": 160, "slime_small": 160, "goblin_knife": 192, "goblin_sling": 208, "orc_boss": 352, "orc_boss_bare": 352, "orc_axe": 352, "orc_club": 320, "hornet": 192, "spider": 192, "armour_shield": 272, "armour_spear/thrust": 336, "armour_chief/chop": 272, "hero_bare/heave": 288, "reed/heave": 288, "elf/heave": 288, "priest/heave": 288, "hero_bare/hoist": 400, "elf/hoist": 400, "hero_bare/flop": 320, "reed/flop": 320, "elf/flop": 320, "priest/flop": 320, "bear/hill": 320, "bear/lie": 320, "bear/side": 320, "bear/cloth": 320, "bear/drape_low": 320}
## 줄의 방향. 여덟 줄이면 뒤집지 않습니다(주인공은 장갑이 오른손에만 있음). 그보다 적으면 왼쪽을 뒤집어 씁니다.
const ROWS_ALL := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const ROWS_8 := ["S", "SE", "E", "NE", "N"]
const ROWS_4 := ["S", "E", "N"]
const TINT := {"hero": Color.WHITE, "sword": Color(1.0, 0.45, 0.4), "bow": Color(0.5, 0.95, 0.55), "chief": Color(0.40, 0.70, 0.80)}

const FLASH := "shader_type canvas_item;
#include \"res://assets/shaders/sheet.gdshaderinc\"
#include \"res://assets/shaders/snow.gdshaderinc\"
uniform float flash = 0.0;
uniform float lit = 0.0;
uniform vec3 dye = vec3(-1.0, 1.0, 1.0);
uniform bool line = false;
uniform vec4 veil = vec4(0.0);
uniform float gone = 0.0;
uniform float hoar = 0.0;
uniform float frost = 0.0;
uniform vec3 ground = vec3(256.0, 200.0, 170.0);
uniform float snow = 0.0;
uniform vec4 splat[6];
uniform float wade = 0.0;
const vec2 BESIDE[12] = vec2[](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0), vec2(2.0, 0.0), vec2(-2.0, 0.0), vec2(0.0, 2.0), vec2(0.0, -2.0), vec2(1.0, 1.0), vec2(-1.0, 1.0), vec2(1.0, -1.0), vec2(-1.0, -1.0));
vec3 to_hsv(vec3 c) { vec4 p = mix(vec4(c.bg, -1.0, 2.0 / 3.0), vec4(c.gb, 0.0, -1.0 / 3.0), step(c.b, c.g)); vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y); return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-6)), d / (q.x + 1e-6), q.x); }
vec3 to_rgb(vec3 c) { return c.z * mix(vec3(1.0), clamp(abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0), c.y); }
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() { COLOR = tint * sheet(TEXTURE, UV, TEXTURE_PIXEL_SIZE);
	if (dye.x >= 0.0) { vec3 hsv = to_hsv(sheet(TEXTURE, UV, TEXTURE_PIXEL_SIZE).rgb);
		if (hsv.x > 0.472 && hsv.x < 0.695) COLOR.rgb = to_rgb(vec3(fract(hsv.x + dye.x), min(hsv.y * dye.y, 1.0), min(hsv.z * dye.z, 1.0))) * tint.rgb; }
	if (hoar > 0.0) { vec3 c = sheet(TEXTURE, UV, TEXTURE_PIXEL_SIZE).rgb; float hi = max(c.r, max(c.g, c.b)); float grey = dot(c, vec3(0.30, 0.59, 0.11));
		float eye = step(0.10, c.b - c.r) * step(0.35, grey); float up = pow(clamp((grey - 0.09) / 0.62, 0.0, 1.0), 0.62);
		float fur = clamp((0.42 - (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.001)) / 0.12, 0.0, 1.0) * clamp((grey - 0.10) / 0.10, 0.0, 1.0);
		COLOR.rgb = mix(mix(c, mix(vec3(0.30, 0.33, 0.42), vec3(0.96, 0.98, 0.99), up), fur * hoar), mix(vec3(0.78, 0.36, 0.06), vec3(1.0, 0.86, 0.38), up), eye * hoar) * tint.rgb; }
	if (frost > 0.0) { vec2 at = floor(UV / TEXTURE_PIXEL_SIZE); float up = ground.y - mod(at.y, ground.x); float edge = fract(sin(floor(at.x * 0.34) * 12.99) * 43758.5);
		float iced = clamp((frost * ground.z * 1.12 - up + 9.0 * edge) / 9.0, 0.0, 1.0); float grey = smoothstep(0.03, 0.40, dot(sheet(TEXTURE, UV, TEXTURE_PIXEL_SIZE).rgb, vec3(0.30, 0.59, 0.11)));
		COLOR.rgb = mix(COLOR.rgb, mix(vec3(0.08, 0.14, 0.32), vec3(1.30, 1.55, 1.80), grey) * tint.rgb, floor(iced * 3.0 + 0.5) / 3.0 * (0.66 + 0.24 * frost)); }
	if (snow > 0.0) { vec4 white = snow_on(TEXTURE, UV, TEXTURE_PIXEL_SIZE, ground, snow, splat, dFdx(UV.x) < 0.0 ? -1.0 : 1.0);
		COLOR = mix(COLOR, vec4(white.rgb * tint.rgb, tint.a), white.a); }
	COLOR.rgb = COLOR.rgb * (1.0 + 1.6 * flash) + vec3(0.42, 0.36, 0.28) * flash;
	float rim = (1.0 - sheet(TEXTURE, UV + vec2(0.0, -3.0) * TEXTURE_PIXEL_SIZE, TEXTURE_PIXEL_SIZE).a) + 0.4 * (1.0 - sheet(TEXTURE, UV + vec2(0.0, -7.0) * TEXTURE_PIXEL_SIZE, TEXTURE_PIXEL_SIZE).a);
	COLOR.rgb = COLOR.rgb * (1.0 + 0.9 * lit * vec3(1.0, 0.55, 0.3)) + vec3(2.4, 1.1, 0.35) * min(rim, 1.0) * lit;
	if (line && sheet(TEXTURE, UV, TEXTURE_PIXEL_SIZE).a < 0.5) {
		float side = dFdx(UV.x) < 0.0 ? -1.0 : 1.0; float body = 0.0; float sunny = 0.0;
		for (int i = 0; i < 12; i++) { float there = step(0.5, sheet(TEXTURE, UV + BESIDE[i] * TEXTURE_PIXEL_SIZE, TEXTURE_PIXEL_SIZE).a);
			body = max(body, there); if (BESIDE[i].x * side + BESIDE[i].y > 0.5) sunny = max(sunny, there); }
		COLOR = mix(vec4(0.05, 0.03, 0.06, 0.55), vec4(1.0, 0.96, 0.80, 0.85), sunny) * vec4(1.0, 1.0, 1.0, body * tint.a); }
	COLOR = vec4(mix(COLOR.rgb, veil.rgb, veil.a), COLOR.a * (1.0 - gone));
	if (wade > 0.0) { vec2 cell = mod(floor(UV / TEXTURE_PIXEL_SIZE), ground.x); float out_ = ground.y - cell.y - wade - floor(5.0 * snow_lump(cell.x, 15.0));
		COLOR = out_ < 0.0 ? vec4(0.0) : vec4(mix(COLOR.rgb, (out_ < 3.0 ? SNOW_LIT : SNOW_MID) * tint.rgb, step(out_, 5.0)), COLOR.a); } }"

## 천천히 걷는 연출(calm)이라도 1초에 이보다 빨리 가면 달리는 그림을 씁니다.
const CALM := 90.0
## 옆으로 느긋하게 걷는 그림(amble 은 서쪽만, hike 는 동쪽만)의 한 바퀴에 가는 거리(디딘 발이 미끄러지지 않게 그림에서 잰 값)와, 그 그림을 쓰는 가장 빠른 걸음(1초에).
const AMBLES := {"hero_bare": 84.0, "hero_great": 84.0, "reed": 90.0}
const AMBLE := 130.0

static var _sheets := {}
static var _ahead := {}       # 미리 읽어 두고(warm) 아직 쓰지 않은 시트. 처음 쓰는 순간 _sheets 로 옮깁니다
static var _counts := {}
static var _counting := {}    # 뒤에서 장 수를 세는 중인 시트 → [일의 번호, 센 것]
static var _pulled := -1       # 장 수를 세려고 그림을 도로 꺼낸 마지막 프레임. 여럿을 함께 읽고 있어도 한 프레임에 하나만 꺼냅니다
static var _shader: Shader
static var _plain: ShaderMaterial

var who := "hero"
## who 에게 그 동작의 시트가 없을 때 대신 쓸 사람. 맨손 주인공(hero_bare)에게 아직 없는 동작은 칼 든 주인공의 것으로 그립니다.
var spare := ""
var eight := true
## 천천히 걷는 연출 중인지(stroll.gd). 걷는 그림(walk.png)이 있으면 달리는 그림 대신 씁니다.
var calm := false
## 느리게 옆으로 갈 때 느긋한 걸음을 쓸지. 켜지 않으면 달리는 그림이 느리게 돕니다. 앞선 날들의 걸음이 달라지지 않게, 켠 맵(첫눈 언덕)에서만 씁니다.
var ambles := false
## 그 걸음의 시트. 동쪽으로 걷는 hike 는 다섯째 날의 마지막 그림(pass_camp.gd)에서만 씁니다.
var easy := "amble"
## 임시 그림에서 쓸 칼의 각도(facing 기준, 라디안)와 몸짓.
var blade := 0.9
var lean := 0.0
var spin := 0.0
var squeeze := 1.0
## 임시 그림의 크기. 우두머리는 주인공보다 큽니다.
var size := 1.0
## 칸 안에서 발이 놓인 자리. 키가 큰 인물은 더 아래입니다.
var foot := FOOT
## 발이 놓인 자리에서 그림의 맨 아래까지(칸 안의 px). 쌓인 눈이 발치를 여기서부터 잽니다.
var sole := 4.0
## 시트를 몇 배로 키워 그릴지. 낮은 해상도로 그린 인물은 2 입니다.
var zoom := 1.0
## 그림을 몇 배로 밝게 그릴지. 눈밭의 밤에 우리 편 사람만 밝힙니다(world/daylight.gd 의 LIFT).
var lift := Color.WHITE
## 지금 그린 [시트의 동작, 줄, 칸]. 그림 안의 자리(칼끝 등)를 찾을 때 씁니다. 임시 그림이면 ["", 0, 0].
var shown := ["", 0, 0]

var _sprite := Sprite2D.new()
var _frost := 0.0
var _snow := 0.0
var _facing := Vector2.DOWN
var _temp := true


func setup(name_: String, eight_ways: bool) -> void:
	who = name_
	eight = eight_ways
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FLASH
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	_sprite.material = mat
	_sprite.centered = false
	add_child(_sprite)
	show_frame("idle", 0, Vector2.DOWN)


static func sheet(who_: String, motion: String) -> Texture2D:
	var path := DIR % [who_, motion]
	if not _sheets.has(path):
		_sheets[path] = _ahead[path] if _ahead.has(path) else load(path) if ResourceLoader.exists(path) else null
		_ahead.erase(path)
	return _sheets[path]


## 시트를 있는 그대로 그리는 재질. 시트의 한 조각을 따로 그리는 노드에 입힙니다.
static func plain() -> ShaderMaterial:
	if _plain == null:
		_plain = ShaderMaterial.new()
		_plain.shader = load("res://assets/shaders/sheet.gdshader")
	return _plain


## 담은 시트인지.
static func _packed(texture: Texture2D) -> bool:
	return texture.has_meta("filled")


## 본디 시트의 크기. 담은 시트는 get_size 가 담은 크기입니다.
static func whole(texture: Texture2D) -> Vector2i:
	return Vector2i((texture as PortableCompressedTexture2D).size_override if _packed(texture) else texture.get_size())


## 시트에서 area 만큼을 오린 그림. 빈 점에는 엔진이 그림을 들여올 때처럼 가장 가까운 빛깔이 들어 있어, 줄이거나 늘여도 가장자리가 검어지지 않습니다. 그림 카드에서 도로 꺼내므로 매 프레임 부르지 않습니다.
static func cut(texture: Texture2D, area: Rect2i) -> Image:
	if not _packed(texture):
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		return image.get_region(area)
	var near := area.grow(4).intersection(Rect2i(Vector2i.ZERO, whole(texture)))      # 엔진이 빛깔을 찾아보는 거리
	var out := unpack(texture, near)
	out.fix_alpha_edges()
	return out.get_region(Rect2i(area.position - near.position, area.size))


## 담은 시트의 타일을 제자리에 다시 놓은 그림.
static func unpack(texture: Texture2D, area: Rect2i) -> Image:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var out := Image.create_empty(area.size.x, area.size.y, false, image.get_format())
	for y in range(area.position.y / TILE, ceili(area.end.y / float(TILE))):
		for x in range(area.position.x / TILE, ceili(area.end.x / float(TILE))):
			var mark := image.get_pixel(x, y)
			if mark.a > 0.0:
				out.blit_rect(image, Rect2i(Vector2i(mark.r8 | ((mark.g8 & 15) << 8), (mark.g8 >> 4) | (mark.b8 << 4)) * TILE, Vector2i.ONE * TILE), Vector2i(x, y) * TILE - area.position)
	return out


## 시트를 뒤에서 미리 읽고, 줄마다의 장 수도 뒤에서 세어 둡니다. 다 됐으면 true 이고, 그때까지 매 프레임 부릅니다.
## 큰 시트는 처음 쓰는 순간에 읽으면 화면이 멈칫하므로, 장면의 중요한 순간에 처음 쓰는 것은 그 앞의 한가한 때에 읽어 둡니다. 이야기의 표로 움직이는 맵에서는 rehearsal.gd 가 저절로 부릅니다.
static func warm(who_: String, motion: String) -> bool:
	var path := DIR % [who_, motion]
	if not ResourceLoader.exists(path):
		return true
	if not ready(who_, motion):
		if not fetch(who_, motion):
			return false
		return _counts.has(path) or not ready(who_, motion)      # 그림을 도로 꺼내는 데도 몇 ms 가 걸려, 장 수는 다음 장부터 셉니다
	if _counts.has(path):
		return true
	if not _counting.has(path):
		var texture: Texture2D = _sheets[path] if _sheets.has(path) else _ahead[path]
		if _marked(texture, cell(who_, motion)):
			_counts[path] = _count(texture, cell(who_, motion))
			return true
		if _pulled == Engine.get_process_frames():
			return false
		_pulled = Engine.get_process_frames()
		var out: Array[int] = []
		_counting[path] = [WorkerThreadPool.add_task(_tally.bind(cut(texture, Rect2i(Vector2i.ZERO, whole(texture))), cell(who_, motion), out)), out]
		return false
	if not WorkerThreadPool.is_task_completed(_counting[path][0]):
		return false
	WorkerThreadPool.wait_for_task_completion(_counting[path][0])
	_counts[path] = _counting[path][1]
	_counting.erase(path)
	return true


## 시트를 뒤에서 미리 읽기만 합니다. 줄마다의 장 수(row_frames)를 쓰지 않는 동작(주인공의 공격)은 warm 대신 이것으로 충분합니다. 다 됐으면 true 이고, 그때까지 매 프레임 부릅니다.
static func fetch(who_: String, motion: String) -> bool:
	var path := DIR % [who_, motion]
	if ready(who_, motion) or not ResourceLoader.exists(path):
		return true
	match ResourceLoader.load_threaded_get_status(path):
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:      # 아직 맡기지 않았습니다
			ResourceLoader.load_threaded_request(path)
			return false
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		ResourceLoader.THREAD_LOAD_FAILED:                # 쓰는 순간에 예전처럼 읽습니다
			return true
	_ahead[path] = ResourceLoader.load_threaded_get(path)
	return true


## 시트가 이미 읽혀 있어, 쓰는 순간에 파일을 열지 않아도 되는지.
static func ready(who_: String, motion: String) -> bool:
	var path := DIR % [who_, motion]
	return _sheets.has(path) or _ahead.has(path)


## 로딩 화면이 읽어 둔 시트를, 그 화면이 놓아 버리기 전에 넘겨받습니다. 읽혀 있지 않으면 아무 일도 없습니다.
static func keep(who_: String, motion: String) -> void:
	var path := DIR % [who_, motion]
	if not ready(who_, motion) and ResourceLoader.has_cached(path):
		_ahead[path] = load(path)


## 미리 읽어 두고 아직 쓰지 않은 시트의 크기(MB). 이미 쓴 것이면 0 입니다.
static func waiting(who_: String, motion: String) -> float:
	var one: Texture2D = _ahead.get(DIR % [who_, motion])
	return weight(one) if one else 0.0


## 시트가 그림 메모리에서 차지하는 크기(MB).
static func weight(texture: Texture2D) -> float:
	return texture.get_width() * texture.get_height() * 4 / 1048576.0


## 미리 읽어 두었지만 쓰지 않고 지나간 시트를 놓아 줍니다.
static func drop(who_: String, motion: String) -> void:
	_ahead.erase(DIR % [who_, motion])


## 다 쓴 시트를 놓아 줍니다. 아직 그 그림으로 서 있는 사람이 있으면 그 사람이 붙잡고 있어, 다시 불러도 파일을 새로 읽지 않습니다.
static func let_go(who_: String, motion: String) -> void:
	_sheets.erase(DIR % [who_, motion])
	drop(who_, motion)


## 맵을 떠나며 모두 놓아 줍니다(fight.gd). 다음 맵에 나오는 사람의 것은 그 맵이 열리는 어둠 속에서 다시 읽습니다.
## 놓지 않으면, 처음부터 이어서 하는 사람에게는 지나온 모든 맵의 시트가 쌓입니다. 시트를 모두 펼치면 6GB 라 메모리가 모자라는 PC 에서는 게임이 멈춥니다.
static func forget() -> void:
	_sheets.clear()
	_ahead.clear()


static func frames(who_: String, motion: String) -> int:
	var texture := sheet(who_, motion)
	return int(whole(texture).x / float(cell(who_, motion))) if texture else 0


## 남쪽을 보고 선 첫 장에서 잰 [키, 너비]. 이름표와 말풍선의 높이, 발밑의 그림자에 씁니다.
static func body(who_: String) -> Array:
	var side := cell(who_)
	var box := cut(sheet(who_, "idle"), Rect2i(0, 0, side, side)).get_used_rect()
	return [FOOT.y + (side - CELL) * 0.5 - box.position.y, box.size.x]


static func cell(who_: String, motion := "") -> int:
	return CELLS.get(who_ + "/" + motion, CELLS.get(who_, CELL))


## 그 동작을 누구의 시트로 그릴지.
func _whose(motion: String) -> String:
	return spare if spare != "" and sheet(who, motion) == null else who


## 그 동작의 시트의 한 줄의 칸 수. 시트가 없으면 0.
func columns(motion: String) -> int:
	return frames(_whose(motion), motion)


## 그 방향이 시트의 몇째 줄인지. 시트가 없으면 -1. 그림 안의 자리를 찾을 때 씁니다.
func row(motion: String, facing: Vector2) -> int:
	var texture := sheet(_whose(motion), motion)
	return -1 if texture == null else int(_row(facing, _full(texture, cell(_whose(motion), motion)))[0])


## 그 방향의 줄에 실제로 그려진 장 수. 시트가 없거나 그 줄이 비어 있으면 0.
func row_frames(motion: String, facing: Vector2) -> int:
	var texture := sheet(_whose(motion), motion)
	if texture == null:
		return 0
	var key := DIR % [_whose(motion), motion]
	if not _counts.has(key):
		_counts[key] = _count(texture, cell(_whose(motion), motion))
	var at: int = _row(facing, _full(texture, cell(_whose(motion), motion)))[0]
	return _counts[key][at] if at < _counts[key].size() else 0      # 앞을 본 한 줄만 있는 시트


## 지금 걸음을 그릴 [동작, 한 바퀴에 가는 거리, 그릴 방향]. 걷는 그림은 아직 남쪽 줄만 있어, 비스듬히 내려갈 때도 남쪽 그림을 씁니다.
## 쓸 줄이 없으면 달리는 그림입니다. pace 는 1초에 가는 거리입니다.
func gait(facing: Vector2, run_lap: float, walk_lap: float, pace := INF) -> Array:
	if calm:
		for way: Vector2 in [facing, Vector2.DOWN]:
			if row_frames("walk", way) > 0 and way.dot(facing) > 0.5:
				return ["walk", walk_lap, way]
	return [easy, AMBLES[who], facing] if ambling(facing, pace) else ["run", run_lap, facing]


func ambling(facing: Vector2, pace: float) -> bool:
	return ambles and pace < AMBLE and row_frames(easy, facing) > 0


static func _count(texture: Texture2D, side: int) -> Array[int]:
	var out: Array[int] = []
	if _marked(texture, side):
		_tally(texture.get_meta("filled"), side / TILE, out)
	else:
		_tally(cut(texture, Rect2i(Vector2i.ZERO, whole(texture))), side, out)
	return out


## 그려진 타일의 표만 보고 장 수를 셀 수 있는지. 그러면 그림을 도로 꺼내지 않습니다.
static func _marked(texture: Texture2D, side: int) -> bool:
	return _packed(texture) and side % TILE == 0


## 줄마다 그려진 장 수를 out 에 적습니다. 뒤에서도 돕니다(warm).
static func _tally(image: Image, side: int, out: Array[int]) -> void:
	var columns := int(image.get_width() / float(side))
	for row in int(image.get_height() / float(side)):
		var count := columns
		while count > 0 and image.get_region(Rect2i((count - 1) * side, row * side, side, side)).is_invisible():
			count -= 1
		out.append(count)


static func _full(texture: Texture2D, side: int) -> bool:
	return whole(texture).y >= ROWS_ALL.size() * side


func flash(amount: float) -> void:
	(_sprite.material as ShaderMaterial).set_shader_parameter("flash", amount)


## 안개에 묻힌 모습(world/mist.gd). 몸을 much 만큼 안개 빛깔 color 로 물들이고, faded 만큼 지웁니다. 발밑의 그림자나 곁에 그리는 것은 물들이지 않습니다.
func veil(color: Color, much: float, faded: float) -> void:
	var mat := _sprite.material as ShaderMaterial
	mat.set_shader_parameter("veil", Color(color, much))
	mat.set_shader_parameter("gone", faded)


## 푸른 몸(색상 170~250도)만 다른 색상으로 돌립니다. 밑그림의 색상은 203도입니다. hue 는 새 색상(도), rich 와 bright 는 채도와 밝기의 배수입니다(슬라임의 색).
func dye(hue: float, rich: float, bright: float) -> void:
	var turned := fposmod(hue - 203.0, 360.0) / 360.0
	(_sprite.material as ShaderMaterial).set_shader_parameter("dye", Vector3(-1.0, 1.0, 1.0) if turned == 0.0 else Vector3(turned, rich, bright))


## 몸 둘레에 2px 의 선을 두릅니다. 해를 받는 왼쪽 위는 밝고 반대쪽은 어둡습니다(뒤집어 그려도 그대로).
## 풀과 꽃도 검은 윤곽으로 그려져 있어, 작고 풀빛인 고블린은 이 선이 없으면 풀숲에 묻힙니다.
func outline(on := true) -> void:
	(_sprite.material as ShaderMaterial).set_shader_parameter("line", on)


## 하얗게 센 털의 정도 0~1. 채도가 낮은 점(털)만 서리처럼 하얗게 바꾸고, 푸른 눈은 호박색으로 바꿉니다. 붉은 입과 검은 윤곽은 그대로입니다(늙은 늑대. 시트를 따로 두지 않음).
func hoar(amount: float) -> void:
	(_sprite.material as ShaderMaterial).set_shader_parameter("hoar", amount)


## 발끝부터 하얗게 얼어 올라온 정도 0~1(world/frost.gd). 1 이면 머리끝까지 얼음입니다.
func frost(amount: float) -> void:
	if amount == _frost:
		return
	_frost = amount
	(_sprite.material as ShaderMaterial).set_shader_parameter("frost", amount)
	_measure()


## 몸에 쌓인 눈 0~1(world/snowcoat.gd). 머리와 어깨처럼 위를 보는 가장자리에 소복이 얹힙니다. splats 는 눈뭉치에 맞은 자국 [발에서 오른쪽으로, 위로, 반지름, 모양] 이고 여섯까지입니다.
func snow(amount: float, splats := PackedVector4Array()) -> void:
	_snow = amount
	var mat := _sprite.material as ShaderMaterial
	mat.set_shader_parameter("snow", amount)
	if amount > 0.0:
		splats.resize(6)
		mat.set_shader_parameter("splat", splats)
		_measure()


## 눈더미에 파묻힌 모습(world/avalanche.gd). 발에서 up 만큼의 높이까지 눈이 차올라 그 위만 보입니다. sunk 는 몸이 그만큼 더 내려앉은 것이고, 눈의 높이는 그대로입니다. up 이 0 이면 파묻히지 않은 것입니다.
func wade(up: float, sunk := 0.0) -> void:
	_sprite.position.y = sunk
	(_sprite.material as ShaderMaterial).set_shader_parameter("wade", up + sunk if up > 0.0 else 0.0)
	if up > 0.0:
		_measure()


## 얼어 올라오는 높이를 재려고, 지금 그린 시트의 칸의 크기와 칸 안에서 발이 놓인 높이를 셰이더에 알립니다.
func _measure() -> void:
	var side := _sprite.region_rect.size.y if _sprite.region_enabled else 256.0
	(_sprite.material as ShaderMaterial).set_shader_parameter("ground", Vector3(side, foot.y + (side - CELL) * 0.5 + sole, 176.0 / zoom))


## 앞쪽(화면 위)의 불빛을 받는 정도. 윤곽 위쪽이 주황으로 밝아집니다.
func light(amount: float) -> void:
	(_sprite.material as ShaderMaterial).set_shader_parameter("lit", amount)


## 지금 좌우를 뒤집어 그리고 있는지. 그림 안의 자리(눈)를 찾을 때 씁니다.
func flipped() -> bool:
	return _sprite.flip_h


## 지금 그린 모습과 똑같은 칸을 똑같은 자리에 그리게 합니다(달아오른 칼날처럼 위에 겹쳐 그리는 그림).
func mirror(other: Sprite2D) -> void:
	for id: String in ["texture", "region_enabled", "region_rect", "centered", "offset", "flip_h", "position", "rotation", "scale"]:
		other.set(id, _sprite.get(id))
	if other.material == null or other.material == _plain:
		other.material = plain() if _packed(_sprite.texture) else null


## 큰 몸 뒤에 가려진 사람을 비쳐 보이게 할 그림. 큰 몸에 달아 두고, 매 장 peek 로 자리와 몸짓을 맞춥니다(bear.gd).
static func peeker() -> Sprite2D:
	var out := Sprite2D.new()
	out.material = ShaderMaterial.new()
	(out.material as ShaderMaterial).shader = load("res://assets/shaders/peek.gdshader")
	return out


## copy 를 지금의 내 모습에 맞춥니다. 큰 몸 big 의 그림이 덮은 자리에서만 보입니다.
func peek(copy: Sprite2D, big: Figure) -> void:
	mirror(copy)
	copy.global_transform = _sprite.global_transform
	var over := big._sprite
	var cell_ := over.region_rect
	var to := over.global_transform.affine_inverse() * copy.global_transform
	if over.flip_h:
		to = Transform2D(Vector2.LEFT, Vector2.DOWN, Vector2(cell_.end.x + over.offset.x, cell_.position.y - over.offset.y)) * to
	else:
		to.origin += cell_.position - over.offset
	var mat := copy.material as ShaderMaterial
	mat.set_shader_parameter("body", _sprite.texture)
	mat.set_shader_parameter("big", over.texture)
	mat.set_shader_parameter("big_size", Vector2(whole(over.texture)))
	mat.set_shader_parameter("big_cell", cell_)
	mat.set_shader_parameter("to_x", to.x)
	mat.set_shader_parameter("to_y", to.y)
	mat.set_shader_parameter("to_at", to.origin)


## 지금 그린 모습을 그대로 베낀 그림 하나. 빠르게 지나간 자리에 남기는 잔상입니다.
func ghost() -> Sprite2D:
	var out: Sprite2D = _sprite.duplicate()
	out.material = plain()
	return out


## 몸에 입힌 것(밤에 밝힌 만큼, 쌓인 눈, 윤곽의 볕)을 other 와 똑같이 맞춥니다. 겹쳐 넘기며 남겨 두는 옛 모습이 한 장 만에 어두워지거나 눈이 벗겨지지 않습니다(stage.gd 의 fade_out).
func copy(other: Figure) -> void:
	lift = other.lift
	_sprite.material = other._sprite.material.duplicate()


func show_frame(motion: String, frame: int, facing: Vector2) -> void:
	_facing = facing
	if "flop" in [motion, shown[0]] and get_parent() is CanvasItem:      # 누운 몸을 따라 그림자도 옮깁니다(shade)
		(get_parent() as CanvasItem).queue_redraw()
	var texture := sheet(_whose(motion), motion)
	_temp = texture == null
	if _temp:
		var still := sheet("hero", "still")
		_sprite.texture = still
		_sprite.region_enabled = false
		_sprite.offset = Vector2(-still.get_width() * 0.5, -still.get_height() + 6)
		_sprite.flip_h = facing.x < -0.05
		_sprite.self_modulate = TINT.get(who, Color.WHITE) * lift
		_sprite.rotation = spin + lean * (signf(facing.x) if absf(facing.x) > 0.2 else 0.0)
		_sprite.scale = Vector2(1.0 / squeeze, squeeze) * size
		_sprite.position = Vector2(0, -80) + Vector2(0, 80).rotated(_sprite.rotation) if spin != 0.0 else Vector2.ZERO
		shown = ["", 0, 0]
	else:
		_sprite.texture = texture
		_sprite.region_enabled = true
		var side := cell(_whose(motion), motion)
		var pick := _row(facing, _full(texture, side))
		var columns := int(whole(texture).x / float(side))
		shown = [motion, pick[0], clampi(frame, 0, columns - 1)]
		_sprite.region_rect = Rect2(shown[2] * side, shown[1] * side, side, side)
		_sprite.flip_h = pick[1]
		_sprite.offset = -foot - Vector2.ONE * (side - CELL) * 0.5
		_sprite.self_modulate = lift
		_sprite.rotation = 0.0
		_sprite.scale = Vector2.ONE * zoom
		_sprite.position = Vector2.ZERO
		if _frost > 0.0 or _snow > 0.0:
			_measure()
	queue_redraw()


## 발밑의 그림자를 on 에 그립니다. r 은 반지름, flat 은 납작한 정도, dark 는 진하기입니다.
## 벌러덩 넘어진 그림(flop)은 발에서 한쪽으로 길게 뻗어 눕습니다. 그림자를 발밑에 그대로 두면 몸과 따로 떨어져 보이므로, 등이 닿는 장(3)까지 몸의 밑으로 옮기며 길게 폅니다.
func shade(on: CanvasItem, r: float, flat: float, dark: float) -> void:
	var down := minf(shown[2] / 3.0, 1.0) if shown[0] == "flop" else 0.0
	var wide := lerpf(r, LAID.x, down)
	on.draw_set_transform(Vector2(LAID_AT.x if shown[1] >= 4 else -LAID_AT.x, LAID_AT.y) * down, 0.0, Vector2(1.0, lerpf(flat, LAID.y / LAID.x, down)))      # 북쪽부터의 네 줄은 머리가 오른쪽입니다
	on.draw_circle(Vector2.ZERO, wide, Color(0.03, 0.02, 0.05, dark))


## [줄 번호, 뒤집는지]
func _row(facing: Vector2, full: bool) -> Array:
	var angle := Rules.ground(facing).angle()
	if eight:
		var i := posmod(roundi(angle / (PI / 4.0)), 8)
		var id: String = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"][i]
		if full:
			return [ROWS_ALL.find(id), false]
		return [ROWS_8.find(id.replace("W", "E")), id.contains("W")]
	# 네 방향은 옆을 조금 더 자주 씁니다. 옆모습이 공격을 읽기 쉽습니다.
	if absf(facing.x) >= absf(facing.y) * 0.8:
		return [ROWS_4.find("E"), facing.x < 0.0]
	return [ROWS_4.find("S" if facing.y > 0.0 else "N"), false]


func _draw() -> void:
	if not _temp or spin != 0.0 or who == "chief":      # 우두머리의 대검은 chief.gd 가 그립니다
		return
	var hand := Vector2(_facing.x * 16.0, -72.0 + _facing.y * 8.0)
	var way := Vector2.from_angle(_facing.angle() + blade)
	way.y *= 0.8
	if who == "bow":
		draw_arc(hand + _facing * 14.0, 30.0, _facing.angle() - 1.2, _facing.angle() + 1.2, 12, Color("6b4a2b"), 4.0)
		return
	var length := 74.0 if who == "hero" else 56.0
	draw_line(hand, hand + way * length, Color("2a2430"), 8.0)
	draw_line(hand, hand + way * (length - 2.0), Color("dfe6ee"), 4.0)
