extends SceneTree
## Sinh ảnh con trỏ chuột tạm vào art/placeholder/cursors/.
##   godot --headless --path . -s scripts/tools/generate_cursors.gd
## Sau đó: godot --headless --path . --import

const CURSOR_DIR: String = "res://art/placeholder/cursors/"
const WORK_SIZE: int = 128
const CURSOR_SIZE: int = 32
const OUTLINE_RADIUS: int = 7
const OUTLINE_COLOR: Color = Color(0.29, 0.18, 0.1)
const SKIN: Color = Color(0.98, 0.94, 0.84)
const SKIN_SHADE: Color = Color(0.9, 0.82, 0.68)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CURSOR_DIR))
	_save(_draw_hand_grab(), "hand_grab")
	quit()


func _save(image: Image, cursor_name: String) -> void:
	var final_image: Image = _with_outline(image)
	final_image.resize(CURSOR_SIZE, CURSOR_SIZE, Image.INTERPOLATE_LANCZOS)
	var path: String = CURSOR_DIR + cursor_name + ".png"
	var error: Error = final_image.save_png(path)
	print("Cursor -> ", path, " (", error_string(error), ")")


## Bàn tay đang nắm (lúc kéo đồ): nắm tay nhìn từ trên, 4 đốt ngón và ngón cái.
func _draw_hand_grab() -> Image:
	var image: Image = _blank()
	_ellipse(image, Vector2(64.0, 80.0), Vector2(36.0, 30.0), SKIN)
	_ellipse(image, Vector2(64.0, 90.0), Vector2(30.0, 18.0), SKIN_SHADE)
	_ellipse(image, Vector2(31.0, 80.0), Vector2(15.0, 10.0), SKIN, -0.6)
	for knuckle_x: float in [38.0, 55.0, 72.0, 89.0]:
		_ellipse(image, Vector2(knuckle_x, 52.0), Vector2(10.5, 14.0), SKIN)
	for crease_x: float in [46.5, 63.5, 80.5]:
		_line(image, Vector2(crease_x, 44.0), Vector2(crease_x, 62.0), 3.0, OUTLINE_COLOR)
	_line(image, Vector2(36.0, 66.0), Vector2(90.0, 66.0), 2.5, SKIN_SHADE.darkened(0.15))
	return image


func _blank() -> Image:
	var image: Image = Image.create_empty(WORK_SIZE, WORK_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	return image


func _with_outline(image: Image) -> Image:
	var silhouette: Image = image.duplicate() as Image
	for y: int in WORK_SIZE:
		for x: int in WORK_SIZE:
			if silhouette.get_pixel(x, y).a > 0.05:
				silhouette.set_pixel(x, y, OUTLINE_COLOR)
	var result: Image = _blank()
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
