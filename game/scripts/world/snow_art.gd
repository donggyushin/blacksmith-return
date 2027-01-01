class_name SnowArt
extends RefCounted
## 눈싸움에서 쓰는 눈의 그림을 코드로 찍습니다: 눈뭉치, 그리고 그림이 올 때까지의 임시 둔덕과 눈사람의 눈덩이. 모두 2px 칸이고 빛은 왼쪽 위에서 옵니다.

const LIT := Color("ffffff")
const BASE := Color("eaf1ff")
const SHADE := Color("b9c9e8")
const DEEP := Color("93a8d2")
const EDGE := Color("5f76a8")
const FOE := Color("b0506e")         # 상대가 던진 눈뭉치의 테두리. 날아오는 것 가운데 피할 것을 바로 알아봅니다
const BURST := [Color("ffffff"), Color("d6e2f8"), Color("f3f7ff")]      # 부서지는 눈의 빛깔(Fight.splash)

static var _made := {}


## 반지름이 half 칸인 눈뭉치. foe 면 상대의 것입니다.
static func ball(half: int, foe := false) -> Texture2D:
	var key := "ball_%d_%s" % [half, foe]
	if not _made.has(key):
		var wide := half * 2 + 3
		var image := Image.create_empty(wide, wide, false, Image.FORMAT_RGBA8)
		var middle := Vector2.ONE * (half + 1)
		for y in wide:
			for x in wide:
				var off := Vector2(x, y) - middle
				var far := off.length()
				if far <= half + 0.3:
					var lie := off.dot(Vector2(0.62, 0.78)) / maxf(half, 1.0)
					image.set_pixel(x, y, LIT if lie < -0.25 else BASE if lie < 0.28 else SHADE if lie < 0.72 else DEEP)
				elif far <= half + 1.25:
					image.set_pixel(x, y, FOE if foe else EDGE)
		_made[key] = _double(image)
	return _made[key]


## 임시 둔덕. size 는 그림의 크기(px)이고, 아래 가운데가 땅에 닿습니다.
static func bank(size: Vector2i) -> Texture2D:
	var key := "bank_%s" % size
	if not _made.has(key):
		var wide := size.x / 2
		var tall := size.y / 2
		var image := Image.create_empty(wide, tall, false, Image.FORMAT_RGBA8)
		for x in wide:
			var side := absf(x * 2.0 / (wide - 1) - 1.0)
			var high := tall * 0.94 * pow(1.0 - pow(side, 2.6), 0.5) + 1.6 * sin(x * 0.55) + 1.2 * sin(x * 0.23 + 1.0)
			for y in tall:
				var up := tall - y
				if up > high or up <= 2.0 * pow(side, 6.0):
					continue
				var deep := (high - up) / maxf(tall, 1.0)
				var tone := deep + side * 0.18 + 0.05 * sin(x * 0.7 + y * 0.5)
				image.set_pixel(x, y, EDGE if high - up < 1.0 or up < 2.0 else LIT if tone < 0.22 else BASE if tone < 0.48 else SHADE if tone < 0.78 else DEEP)
		_made[key] = _double(image)
	return _made[key]


## 임시 눈덩이. 목부터 발끝까지를 덮습니다(아래 가운데가 발).
static func lump() -> Texture2D:
	if not _made.has("lump"):
		var wide := 74
		var tall := 64
		var image := Image.create_empty(wide, tall, false, Image.FORMAT_RGBA8)
		for part: Array in [[Vector2(37, 17), Vector2(23, 16)], [Vector2(37, 43), Vector2(35, 21)]]:      # 윗덩이, 아랫덩이
			for y in tall:
				for x in wide:
					var off: Vector2 = (Vector2(x, y) - part[0]) / part[1]
					var far := off.length()
					if far <= 1.0:
						var lie := off.dot(Vector2(0.55, 0.83))
						image.set_pixel(x, y, EDGE if far > 0.965 else LIT if lie < -0.2 else BASE if lie < 0.32 else SHADE if lie < 0.72 else DEEP)
		_made.lump = _double(image)
	return _made.lump


static func _double(image: Image) -> Texture2D:
	image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)
