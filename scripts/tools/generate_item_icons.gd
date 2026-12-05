extends SceneTree
## Sinh icon tạm 64x64 cho vật phẩm và tạo file item .tres còn thiếu.
## Bước 1 (vẽ icon PNG vào art/placeholder/items/):
##   godot --headless --path . -s scripts/tools/generate_item_icons.gd
## Bước 2 (tạo .tres CHƯA tồn tại trong data/items/; không ghi đè file đã có):
##   godot --headless --path . --import
##   godot --headless --path . -s scripts/tools/generate_item_icons.gd -- items

const ICON_DIR: String = "res://art/placeholder/items/"
const ITEM_DIR: String = "res://data/items/"
const WORK_SIZE: int = 128
const ICON_SIZE: int = 64
const OUTLINE_RADIUS: int = 6
const OUTLINE_COLOR: Color = Color(0.29, 0.18, 0.1)

const FOOD: int = 0
const MATERIAL: int = 1
const TOOL: int = 2
const SEED: int = 3
const PLACEABLE: int = 4

## id, tên, mô tả, loại, chồng tối đa, no, thể lực, tỉ lệ đau bụng
const ITEMS: Array = [
	[&"machete", "Dao rựa", "Dao rựa sắc, dùng chặt tre và phát bụi.", TOOL, 1, 0, 0, 0.0],
	[&"coconut_ladle", "Gáo dừa", "Gáo làm từ vỏ dừa, dùng múc nước.", TOOL, 1, 0, 0, 0.0],
	[&"wild_berry", "Quả dại", "Quả dại chua chua ngọt ngọt, ăn được ngay.", FOOD, 30, 8, 5, 0.0],
	[&"raw_snail", "Ốc sống", "Ốc bắt ven sông. Ăn sống dễ đau bụng.", FOOD, 30, 5, 0, 0.3],
	[&"grilled_snail", "Ốc nướng", "Ốc nướng thơm lừng, ăn no lâu.", FOOD, 30, 20, 10, 0.0],
	[&"mustard_green", "Cải", "Cải non mới hái, giòn và mát.", FOOD, 30, 12, 5, 0.0],
	[&"mustard_seed", "Hạt cải", "Gieo xuống đất phù sa để trồng cải.", SEED, 99, 0, 0, 0.0],
	[&"bamboo", "Tre", "Cây tre thẳng, dùng dựng lều và chẻ dây.", MATERIAL, 99, 0, 0, 0.0],
	[&"palm_leaf", "Lá cọ", "Lá cọ to bản, dùng lợp lều.", MATERIAL, 99, 0, 0, 0.0],
	[&"twig", "Cành khô", "Cành cây khô, dễ bắt lửa.", MATERIAL, 99, 0, 0, 0.0],
	[&"stone", "Đá cuội", "Đá cuội tròn nhẵn nhặt ven sông.", MATERIAL, 99, 0, 0, 0.0],
	[&"bamboo_rope", "Dây tre", "Dây chẻ từ tre, buộc rất chắc.", MATERIAL, 99, 0, 0, 0.0],
	[&"campfire", "Bếp lửa", "Bếp lửa nhỏ để sưởi ấm và nướng đồ.", PLACEABLE, 5, 0, 0, 0.0],
	[&"tent", "Lều lá", "Lều lợp lá cọ, chỗ ngủ qua đêm.", PLACEABLE, 1, 0, 0, 0.0],
]


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("items"):
		_create_item_resources()
	else:
		_paint_icons()
	quit()


func _paint_icons() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ICON_DIR))
	for entry: Array in ITEMS:
		var id: StringName = entry[0]
		var image: Image = Image.create_empty(WORK_SIZE, WORK_SIZE, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.0, 0.0, 0.0, 0.0))
		call("_draw_" + String(id), image)
		var final_image: Image = _with_outline(image)
		final_image.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_LANCZOS)
		var path: String = ICON_DIR + String(id) + ".png"
		var error: Error = final_image.save_png(path)
		print("Icon -> ", path, " (", error_string(error), ")")


func _create_item_resources() -> void:
	var item_script: Script = load("res://scripts/item_data.gd") as Script
	for entry: Array in ITEMS:
		var id: StringName = entry[0]
		var path: String = ITEM_DIR + String(id) + ".tres"
		if ResourceLoader.exists(path):
			print("Bỏ qua (đã có): ", path)
			continue
		var item: Resource = item_script.new() as Resource
		item.set(&"id", id)
		item.set(&"display_name", entry[1])
		item.set(&"description", entry[2])
		item.set(&"category", entry[3])
		item.set(&"max_stack", entry[4])
		item.set(&"hunger_restore", entry[5])
		item.set(&"stamina_restore", entry[6])
		item.set(&"sick_chance", entry[7])
		item.set(&"icon", load(ICON_DIR + String(id) + ".png") as Texture2D)
		var error: Error = ResourceSaver.save(item, path)
		print("Item -> ", path, " (", error_string(error), ")")


func _with_outline(image: Image) -> Image:
	var silhouette: Image = image.duplicate() as Image
	for y: int in WORK_SIZE:
		for x: int in WORK_SIZE:
			if silhouette.get_pixel(x, y).a > 0.05:
				silhouette.set_pixel(x, y, OUTLINE_COLOR)
	var result: Image = Image.create_empty(WORK_SIZE, WORK_SIZE, false, Image.FORMAT_RGBA8)
	result.fill(Color(0.0, 0.0, 0.0, 0.0))
	var full: Rect2i = Rect2i(0, 0, WORK_SIZE, WORK_SIZE)
	for dy: int in range(-OUTLINE_RADIUS, OUTLINE_RADIUS + 1):
		for dx: int in range(-OUTLINE_RADIUS, OUTLINE_RADIUS + 1):
			if dx * dx + dy * dy <= OUTLINE_RADIUS * OUTLINE_RADIUS:
				result.blend_rect(silhouette, full, Vector2i(dx, dy))
	result.blend_rect(image, full, Vector2i.ZERO)
	return result


func _ellipse(image: Image, center: Vector2, radius: Vector2, color: Color, angle: float = 0.0) -> void:
	var reach: int = ceili(maxf(radius.x, radius.y)) + 1
	for y: int in range(int(center.y) - reach, int(center.y) + reach + 1):
		for x: int in range(int(center.x) - reach, int(center.x) + reach + 1):
			var local: Vector2 = (Vector2(x, y) - center).rotated(-angle)
			var d: Vector2 = local / radius
			if d.length_squared() <= 1.0:
				_put(image, x, y, color)


func _ring(image: Image, center: Vector2, radius: float, width: float, color: Color) -> void:
	var reach: int = ceili(radius + width) + 1
	for y: int in range(int(center.y) - reach, int(center.y) + reach + 1):
		for x: int in range(int(center.x) - reach, int(center.x) + reach + 1):
			var distance: float = Vector2(x, y).distance_to(center)
			if absf(distance - radius) <= width * 0.5:
				_put(image, x, y, color)


func _polygon(image: Image, points: PackedVector2Array, color: Color) -> void:
	var rect: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		rect = rect.expand(point)
	for y: int in range(int(rect.position.y), int(rect.end.y) + 1):
		for x: int in range(int(rect.position.x), int(rect.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), points):
				_put(image, x, y, color)


func _line(image: Image, from: Vector2, to: Vector2, width: float, color: Color) -> void:
	var rect: Rect2 = Rect2(from, Vector2.ZERO).expand(to).grow(width)
	for y: int in range(int(rect.position.y), int(rect.end.y) + 1):
		for x: int in range(int(rect.position.x), int(rect.end.x) + 1):
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(x, y), from, to)
			if closest.distance_to(Vector2(x, y)) <= width * 0.5:
				_put(image, x, y, color)


func _put(image: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= WORK_SIZE or y >= WORK_SIZE:
		return
	image.set_pixel(x, y, color)


func _draw_machete(image: Image) -> void:
	_polygon(image, PackedVector2Array([
		Vector2(34, 90), Vector2(94, 24), Vector2(108, 26), Vector2(104, 42), Vector2(46, 100),
	]), Color(0.78, 0.8, 0.83))
	_line(image, Vector2(40, 92), Vector2(98, 30), 4.0, Color(0.93, 0.95, 0.97))
	_line(image, Vector2(40, 96), Vector2(18, 116), 16.0, Color(0.47, 0.29, 0.15))
	_line(image, Vector2(34, 100), Vector2(26, 108), 3.0, Color(0.33, 0.2, 0.1))


func _draw_coconut_ladle(image: Image) -> void:
	_line(image, Vector2(80, 64), Vector2(116, 22), 11.0, Color(0.78, 0.62, 0.4))
	var bowl: PackedVector2Array = PackedVector2Array()
	for i: int in 21:
		var angle: float = lerpf(0.0, PI, float(i) / 20.0)
		bowl.append(Vector2(52, 62) + Vector2(cos(angle) * 40.0, sin(angle) * 40.0))
	_polygon(image, bowl, Color(0.55, 0.35, 0.19))
	_ellipse(image, Vector2(52, 64), Vector2(38, 9), Color(0.33, 0.2, 0.11))
	_line(image, Vector2(26, 82), Vector2(78, 82), 3.0, Color(0.42, 0.26, 0.13))


func _draw_wild_berry(image: Image) -> void:
	_ellipse(image, Vector2(66, 26), Vector2(20, 9), Color(0.36, 0.62, 0.25), -0.4)
	_ellipse(image, Vector2(46, 78), Vector2(22, 22), Color(0.62, 0.12, 0.3))
	_ellipse(image, Vector2(82, 78), Vector2(22, 22), Color(0.72, 0.16, 0.28))
	_ellipse(image, Vector2(64, 52), Vector2(22, 22), Color(0.8, 0.2, 0.32))
	for spot: Vector2 in [Vector2(40, 70), Vector2(76, 70), Vector2(58, 44)]:
		_ellipse(image, spot, Vector2(5, 4), Color(1.0, 0.75, 0.82))


func _draw_snail(image: Image, shell: Color, body: Color, ring: Color) -> void:
	_ellipse(image, Vector2(60, 98), Vector2(48, 13), body)
	_line(image, Vector2(20, 92), Vector2(12, 66), 4.0, body)
	_line(image, Vector2(30, 90), Vector2(28, 64), 4.0, body)
	_ellipse(image, Vector2(68, 64), Vector2(34, 34), shell)
	_ring(image, Vector2(70, 64), 23.0, 4.0, ring)
	_ring(image, Vector2(73, 63), 13.0, 4.0, ring)
	_ellipse(image, Vector2(75, 62), Vector2(4, 4), ring)


func _draw_raw_snail(image: Image) -> void:
	_draw_snail(image, Color(0.66, 0.54, 0.4), Color(0.88, 0.8, 0.64), Color(0.45, 0.35, 0.25))


func _draw_grilled_snail(image: Image) -> void:
	for x: float in [48.0, 72.0]:
		_line(image, Vector2(x, 26), Vector2(x - 6, 12), 4.0, Color(0.86, 0.86, 0.86, 0.9))
		_line(image, Vector2(x - 6, 12), Vector2(x, 2), 4.0, Color(0.86, 0.86, 0.86, 0.9))
	_draw_snail(image, Color(0.62, 0.32, 0.12), Color(0.8, 0.55, 0.3), Color(0.3, 0.14, 0.05))
	_line(image, Vector2(46, 46), Vector2(90, 82), 4.0, Color(0.22, 0.1, 0.04))


func _draw_mustard_green(image: Image) -> void:
	_line(image, Vector2(64, 116), Vector2(40, 60), 6.0, Color(0.86, 0.92, 0.7))
	_line(image, Vector2(64, 116), Vector2(88, 60), 6.0, Color(0.86, 0.92, 0.7))
	_ellipse(image, Vector2(40, 52), Vector2(20, 34), Color(0.34, 0.64, 0.24), -0.35)
	_ellipse(image, Vector2(88, 52), Vector2(20, 34), Color(0.34, 0.64, 0.24), 0.35)
	_ellipse(image, Vector2(64, 46), Vector2(22, 38), Color(0.45, 0.76, 0.3))
	_line(image, Vector2(64, 112), Vector2(64, 20), 5.0, Color(0.86, 0.92, 0.7))


func _draw_mustard_seed(image: Image) -> void:
	_ellipse(image, Vector2(64, 76), Vector2(38, 40), Color(0.86, 0.76, 0.56))
	_ellipse(image, Vector2(64, 42), Vector2(26, 10), Color(0.6, 0.48, 0.32))
	_line(image, Vector2(42, 36), Vector2(86, 36), 6.0, Color(0.62, 0.36, 0.18))
	for seed: Vector2 in [Vector2(54, 42), Vector2(64, 40), Vector2(74, 43), Vector2(60, 46), Vector2(70, 47)]:
		_ellipse(image, seed, Vector2(4, 4), Color(0.28, 0.17, 0.08))
	_ellipse(image, Vector2(52, 82), Vector2(8, 12), Color(0.94, 0.88, 0.7), -0.3)


func _draw_bamboo(image: Image) -> void:
	for stalk: Array in [[Vector2(48, 116), Vector2(56, 12)], [Vector2(78, 116), Vector2(84, 22)]]:
		var bottom: Vector2 = stalk[0]
		var top: Vector2 = stalk[1]
		_line(image, bottom, top, 20.0, Color(0.56, 0.74, 0.3))
		_line(image, bottom + Vector2(-4, 0), top + Vector2(-4, 0), 4.0, Color(0.72, 0.86, 0.45))
		for t: float in [0.25, 0.5, 0.75]:
			var joint: Vector2 = bottom.lerp(top, t)
			_line(image, joint + Vector2(-10, 0), joint + Vector2(10, 0), 4.0, Color(0.34, 0.5, 0.18))
	_ellipse(image, Vector2(100, 40), Vector2(18, 6), Color(0.4, 0.66, 0.26), -0.6)


func _draw_palm_leaf(image: Image) -> void:
	var fan: PackedVector2Array = PackedVector2Array([Vector2(64, 108)])
	for i: int in 13:
		var angle: float = lerpf(-PI * 0.92, -PI * 0.08, float(i) / 12.0)
		var radius: float = 62.0 if i % 2 == 0 else 50.0
		fan.append(Vector2(64, 104) + Vector2.from_angle(angle) * radius)
	_polygon(image, fan, Color(0.32, 0.62, 0.3))
	for i: int in 7:
		var angle: float = lerpf(-PI * 0.9, -PI * 0.1, float(i) / 6.0)
		_line(image, Vector2(64, 104), Vector2(64, 104) + Vector2.from_angle(angle) * 54.0, 3.0, Color(0.2, 0.44, 0.2))
	_line(image, Vector2(64, 104), Vector2(64, 124), 7.0, Color(0.5, 0.4, 0.22))


func _draw_twig(image: Image) -> void:
	var bark: Color = Color(0.52, 0.34, 0.18)
	_line(image, Vector2(20, 108), Vector2(108, 26), 11.0, bark)
	_line(image, Vector2(58, 72), Vector2(44, 32), 8.0, bark)
	_line(image, Vector2(82, 50), Vector2(116, 64), 7.0, bark)
	_line(image, Vector2(36, 92), Vector2(18, 72), 6.0, bark)


func _draw_stone(image: Image) -> void:
	_ellipse(image, Vector2(64, 72), Vector2(48, 36), Color(0.6, 0.6, 0.58))
	_ellipse(image, Vector2(50, 60), Vector2(16, 9), Color(0.75, 0.75, 0.73), -0.2)
	_line(image, Vector2(70, 72), Vector2(90, 86), 3.0, Color(0.42, 0.42, 0.4))


func _draw_bamboo_rope(image: Image) -> void:
	var rope: Color = Color(0.82, 0.7, 0.44)
	var shade: Color = Color(0.62, 0.5, 0.28)
	_ring(image, Vector2(64, 64), 40.0, 12.0, rope)
	_ring(image, Vector2(64, 64), 26.0, 12.0, rope)
	_ring(image, Vector2(64, 64), 12.0, 10.0, rope)
	_ring(image, Vector2(64, 64), 33.0, 2.0, shade)
	_ring(image, Vector2(64, 64), 19.0, 2.0, shade)
	_line(image, Vector2(98, 84), Vector2(120, 112), 10.0, rope)


func _draw_campfire(image: Image) -> void:
	_line(image, Vector2(22, 108), Vector2(104, 86), 16.0, Color(0.5, 0.3, 0.16))
	_line(image, Vector2(24, 86), Vector2(106, 108), 16.0, Color(0.44, 0.26, 0.13))
	var flame: PackedVector2Array = PackedVector2Array([
		Vector2(64, 14), Vector2(86, 50), Vector2(88, 76), Vector2(74, 92),
		Vector2(54, 92), Vector2(40, 76), Vector2(42, 52),
	])
	_polygon(image, flame, Color(1.0, 0.52, 0.14))
	var inner: PackedVector2Array = PackedVector2Array([
		Vector2(64, 44), Vector2(76, 66), Vector2(72, 86), Vector2(56, 86), Vector2(52, 66),
	])
	_polygon(image, inner, Color(1.0, 0.86, 0.32))


func _draw_tent(image: Image) -> void:
	_polygon(image, PackedVector2Array([Vector2(64, 14), Vector2(118, 108), Vector2(10, 108)]), Color(0.6, 0.62, 0.3))
	for y: float in [46.0, 68.0, 90.0]:
		var half: float = (y - 14.0) * 54.0 / 94.0
		_line(image, Vector2(64 - half, y), Vector2(64 + half, y), 3.0, Color(0.42, 0.46, 0.2))
	_polygon(image, PackedVector2Array([Vector2(64, 56), Vector2(86, 108), Vector2(42, 108)]), Color(0.3, 0.21, 0.12))
	_line(image, Vector2(64, 14), Vector2(64, 4), 4.0, Color(0.5, 0.34, 0.18))
