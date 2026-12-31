@tool
extends EditorImportPlugin
## 인물 시트(assets/characters)를 들여올 때 빈 자리를 뺍니다. 시트의 넓이는 열에 아홉이 빈 칸이라, 그대로 올리면 그림 메모리를 여덟 배 가까이 더 씁니다.
## 시트를 16px 타일로 나눠, 그려진 타일만 차곡차곡 담고 같은 타일은 하나만 둡니다. 어느 타일이 어디로 갔는지는 담은 그림의 왼쪽 위에 적습니다(타일 하나에 한 점).
## 크기는 본디 시트의 크기라고 알려 주므로(size_override), 칸의 자리를 셈하는 코드는 담은 줄을 모릅니다. 읽는 것은 assets/shaders/sheet.gdshaderinc 와 Figure.cut 입니다.

const TILE := 16      # sheet.gdshaderinc 와 figure.gd 에도 같은 값이 있습니다


func _get_importer_name() -> String:
	return "blacksmith.sheet"


func _get_visible_name() -> String:
	return "인물 시트"


func _get_recognized_extensions() -> PackedStringArray:
	return ["png"]


func _get_save_extension() -> String:
	return "res"


func _get_resource_type() -> String:
	return "PortableCompressedTexture2D"


func _get_priority() -> float:
	return 0.1      # 다른 png 는 예전처럼 들여옵니다


func _get_import_order() -> int:
	return 0


func _get_format_version() -> int:
	return 1


func _can_import_threaded() -> bool:
	return true


func _get_preset_count() -> int:
	return 1


func _get_preset_name(_preset: int) -> String:
	return "기본"


func _get_import_options(_path: String, _preset: int) -> Array[Dictionary]:
	return []


func _get_option_visibility(_path: String, _option: StringName, _options: Dictionary) -> bool:
	return true


func _import(source: String, save_path: String, _options: Dictionary, _variants: Array[String], _made: Array[String]) -> Error:
	var image := Image.new()
	var failed := image.load_png_from_buffer(FileAccess.get_file_as_bytes(source))
	if failed != OK:
		return failed
	return ResourceSaver.save(pack(image), "%s.%s" % [save_path, _get_save_extension()], ResourceSaver.FLAG_COMPRESS)


## 담은 시트. meta 의 filled 는 타일마다 그려진 것이 있는지(알파)를 적은 작은 그림입니다.
static func pack(image: Image) -> PortableCompressedTexture2D:
	image.convert(Image.FORMAT_RGBA8)
	var whole := image.get_size()
	var grid := Vector2i((Vector2(whole) / TILE).ceil())
	var found := {}                          # 타일의 점들 → 몇째로 담는지
	var from: Array[Vector2i] = []           # 담는 차례대로, 본디 시트의 타일
	var where := PackedInt32Array()          # 타일마다 몇째로 담았는지. 비었으면 -1
	where.resize(grid.x * grid.y)
	where.fill(-1)
	for y in grid.y:
		for x in grid.x:
			var piece := image.get_region(Rect2i(Vector2i(x, y) * TILE, Vector2i.ONE * TILE))
			if piece.is_invisible():
				continue
			var key := piece.get_data()
			if not found.has(key):
				found[key] = from.size()
				from.append(Vector2i(x, y))
			where[y * grid.x + x] = found[key]
	# 왼쪽 위에 표가 놓일 자리를 비우고, 정사각형에 가깝게 담습니다
	var table := Vector2i((Vector2(grid) / TILE).ceil())
	var wide := maxi(ceili(sqrt(from.size() + table.x * table.y)), table.x)
	var slots: Array[Vector2i] = []
	var at := Vector2i.ZERO
	while slots.size() < from.size():
		if at.x >= table.x or at.y >= table.y:
			slots.append(at)
		at = Vector2i(at.x + 1, at.y) if at.x + 1 < wide else Vector2i(0, at.y + 1)
	var tall := maxi(table.y, slots[-1].y + 1 if not slots.is_empty() else 1)
	var out := Image.create_empty(wide * TILE, tall * TILE, false, Image.FORMAT_RGBA8)
	for i in from.size():
		out.blit_rect(image, Rect2i(from[i] * TILE, Vector2i.ONE * TILE), slots[i] * TILE)
	var marks := PackedByteArray()
	marks.resize(where.size() * 4)
	for i in where.size():
		if where[i] >= 0:
			var slot := slots[where[i]]      # 가로와 세로가 12비트씩
			marks[i * 4] = slot.x & 255
			marks[i * 4 + 1] = (slot.x >> 8) | ((slot.y & 15) << 4)
			marks[i * 4 + 2] = slot.y >> 4
			marks[i * 4 + 3] = 255
	var filled := Image.create_from_data(grid.x, grid.y, false, Image.FORMAT_RGBA8, marks)
	out.blit_rect(filled, Rect2i(Vector2i.ZERO, grid), Vector2i.ZERO)
	filled.convert(Image.FORMAT_LA8)
	var texture := PortableCompressedTexture2D.new()
	texture.create_from_image(out, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	texture.size_override = whole
	texture.set_meta("filled", filled)
	texture.set_meta("held", out.get_size())
	return texture
