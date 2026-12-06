extends SceneTree
## Sinh icon tạm 96x96 cho hàng nút phím tắt góc trái dưới (túi đồ, chế tạo, chạy nhanh)
## vào art/placeholder/hud/. Vẽ ở 192x192 có đổ bóng, chỗ sáng và viền rồi thu nhỏ cho mịn.
##   godot --headless --path . -s scripts/tools/generate_hud_icons.gd
##   godot --headless --path . --import

const ICON_DIR: String = "res://art/placeholder/hud/"
const WORK_SIZE: int = 192
const ICON_SIZE: int = 96
const OUTLINE_RADIUS: int = 8
const OUTLINE_COLOR: Color = Color(0.22, 0.13, 0.07)
const ICONS: Array[StringName] = [
	&"bag",
	&"craft",
	&"sprint",
]

## Khi bật: chỉ tô lên điểm đã có màu (để vẽ bóng, chỗ sáng nằm gọn trong hình).
var _clip: bool = false


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ICON_DIR))
	for id: StringName in ICONS:
		var image: Image = Image.create_empty(WORK_SIZE, WORK_SIZE, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.0, 0.0, 0.0, 0.0))
		call("_draw_" + String(id), image)
		var final_image: Image = _with_outline(image)
		final_image.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_LANCZOS)
		var path: String = ICON_DIR + String(id) + ".png"
		var error: Error = final_image.save_png(path)
		print("Icon -> ", path, " (", error_string(error), ")")
	quit()


## Túi vải bố: thân phình, cổ túi túm lại buộc dây, có miếng vá.
func _draw_bag(image: Image) -> void:
	var cloth: Color = Color(0.84, 0.66, 0.42)
	var cloth_dark: Color = Color(0.66, 0.48, 0.28)
	var cloth_light: Color = Color(0.95, 0.82, 0.6)
	var rope: Color = Color(0.62, 0.24, 0.16)
	var body: PackedVector2Array = PackedVector2Array()
	body.append(Vector2(78, 62))
	for i: int in 33:
		var angle: float = lerpf(-PI * 0.5 - 0.62, -PI * 2.5 + 0.62, float(i) / 32.0)
		body.append(Vector2(96, 120) + Vector2(cos(angle) * 66.0, sin(angle) * 58.0))
	body.append(Vector2(114, 62))
	_polygon(image, body, cloth)
	_polygon(image, PackedVector2Array([
		Vector2(80, 62), Vector2(64, 30), Vector2(80, 38), Vector2(96, 22),
		Vector2(112, 38), Vector2(128, 30), Vector2(112, 62),
	]), cloth)
	_clip = true
	_ellipse(image, Vector2(140, 138), Vector2(40, 52), cloth_dark, -0.3)
	_ellipse(image, Vector2(96, 182), Vector2(80, 16), cloth_dark)
	_ellipse(image, Vector2(66, 106), Vector2(18, 30), cloth_light, 0.35)
	_ellipse(image, Vector2(96, 30), Vector2(6, 14), cloth_dark)
	_clip = false
	_line(image, Vector2(74, 64), Vector2(118, 64), 12.0, rope)
	_line(image, Vector2(76, 61), Vector2(116, 61), 3.0, Color(0.78, 0.38, 0.26))
	_ellipse(image, Vector2(110, 66), Vector2(8, 7), rope)
	_line(image, Vector2(110, 70), Vector2(120, 94), 6.0, rope)
	_line(image, Vector2(110, 70), Vector2(102, 92), 6.0, rope)
	_polygon(image, PackedVector2Array([
		Vector2(106, 118), Vector2(138, 112), Vector2(142, 142), Vector2(110, 148),
	]), Color(0.56, 0.62, 0.36))
	for point: Vector2 in [Vector2(110, 122), Vector2(122, 119), Vector2(134, 117)]:
		_line(image, point, point + Vector2(2, 6), 2.5, Color(0.36, 0.4, 0.2))


## Búa và cưa bắt chéo.
func _draw_craft(image: Image) -> void:
	var wood: Color = Color(0.72, 0.48, 0.26)
	var wood_dark: Color = Color(0.52, 0.32, 0.16)
	var wood_light: Color = Color(0.88, 0.66, 0.4)
	var steel: Color = Color(0.7, 0.74, 0.78)
	var steel_dark: Color = Color(0.48, 0.52, 0.57)
	var steel_light: Color = Color(0.92, 0.95, 0.97)
	var blade: PackedVector2Array = PackedVector2Array([
		Vector2(56, 52), Vector2(70, 40), Vector2(166, 140), Vector2(146, 160),
	])
	_polygon(image, blade, steel)
	_clip = true
	_line(image, Vector2(60, 50), Vector2(160, 150), 6.0, steel_light)
	_clip = false
	for i: int in 9:
		var t: float = float(i) / 8.0
		var base: Vector2 = Vector2(56, 52).lerp(Vector2(146, 160), t)
		_polygon(image, PackedVector2Array([
			base, base + Vector2(10, 12), base + Vector2(-4, 10),
		]), steel_dark)
	_polygon(image, PackedVector2Array([
		Vector2(40, 30), Vector2(70, 26), Vector2(78, 50), Vector2(54, 66), Vector2(34, 52),
	]), wood)
	_ellipse(image, Vector2(54, 44), Vector2(8, 7), wood_dark)
	_line(image, Vector2(146, 44), Vector2(46, 156), 16.0, wood)
	_clip = true
	_line(image, Vector2(142, 42), Vector2(42, 152), 4.0, wood_light)
	_line(image, Vector2(152, 48), Vector2(52, 160), 4.0, wood_dark)
	_clip = false
	_line(image, Vector2(56, 144), Vector2(40, 162), 18.0, wood_dark)
	var head: PackedVector2Array = PackedVector2Array([
		Vector2(112, 40), Vector2(140, 12), Vector2(178, 50), Vector2(150, 78),
	])
	_polygon(image, head, steel)
	_clip = true
	_line(image, Vector2(116, 38), Vector2(140, 14), 7.0, steel_light)
	_line(image, Vector2(152, 76), Vector2(176, 52), 8.0, steel_dark)
	_clip = false


## Giày chạy: thân da, đế, dây buộc, vạch gió và bụi phía sau.
func _draw_sprint(image: Image) -> void:
	var leather: Color = Color(0.86, 0.5, 0.22)
	var leather_dark: Color = Color(0.64, 0.33, 0.13)
	var leather_light: Color = Color(0.98, 0.7, 0.4)
	var sole: Color = Color(0.96, 0.92, 0.82)
	var dust: Color = Color(0.9, 0.82, 0.66)
	_ellipse(image, Vector2(34, 150), Vector2(16, 12), dust)
	_ellipse(image, Vector2(16, 140), Vector2(11, 9), dust)
	_ellipse(image, Vector2(50, 160), Vector2(12, 9), dust)
	for row: Array in [[60.0, 16.0, 52.0], [88.0, 4.0, 48.0], [116.0, 14.0, 50.0]]:
		_line(image, Vector2(row[1], row[0]), Vector2(row[2], row[0]), 9.0, Color(0.98, 0.96, 0.9))
	var boot: PackedVector2Array = PackedVector2Array([
		Vector2(70, 26), Vector2(122, 22), Vector2(124, 92), Vector2(150, 104),
		Vector2(176, 118), Vector2(182, 138), Vector2(172, 148), Vector2(70, 148),
		Vector2(64, 110),
	])
	_polygon(image, boot, leather)
	_clip = true
	_ellipse(image, Vector2(150, 146), Vector2(50, 22), leather_dark)
	_ellipse(image, Vector2(78, 70), Vector2(10, 40), leather_light, 0.08)
	_line(image, Vector2(64, 40), Vector2(126, 36), 12.0, leather_dark)
	_clip = false
	_polygon(image, PackedVector2Array([
		Vector2(64, 144), Vector2(176, 144), Vector2(186, 140), Vector2(184, 160),
		Vector2(66, 162),
	]), sole)
	_line(image, Vector2(66, 162), Vector2(184, 160), 4.0, Color(0.7, 0.64, 0.52))
	for y: float in [60.0, 78.0, 96.0]:
		_line(image, Vector2(104, y), Vector2(126, y + 6.0), 5.0, sole)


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
			if (local / radius).length_squared() <= 1.0:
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
	if _clip and image.get_pixel(x, y).a < 0.5:
		return
	image.set_pixel(x, y, color)
