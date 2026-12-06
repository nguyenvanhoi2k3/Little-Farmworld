@tool
class_name HudButtonIcon
extends Control
## Biểu tượng tạm cho các nút phím tắt góc trái dưới: túi vải (Túi đồ), búa (Chế tạo), giày chạy (Chạy nhanh).
## Hình dựng sẵn khi đổi cỡ hoặc đổi loại; _draw chỉ vẽ lại, không tính toán.

enum Kind {
	BAG,
	CRAFT,
	SPRINT,
}

const ARC_STEPS: int = 20
## Giày chạy trong khung 1 x 1.
const BOOT_POINTS: Array[Vector2] = [
	Vector2(0.34, 0.12),
	Vector2(0.58, 0.12),
	Vector2(0.58, 0.48),
	Vector2(0.84, 0.58),
	Vector2(0.92, 0.7),
	Vector2(0.88, 0.8),
	Vector2(0.32, 0.8),
	Vector2(0.3, 0.6),
]
## Vạch gió phía sau giày (từng cặp điểm đầu, cuối).
const SPEED_LINES: Array[Vector2] = [
	Vector2(0.04, 0.36),
	Vector2(0.22, 0.36),
	Vector2(0.0, 0.52),
	Vector2(0.22, 0.52),
	Vector2(0.06, 0.68),
	Vector2(0.22, 0.68),
]

@export var kind: Kind = Kind.BAG:
	set(value):
		kind = value
		_rebuild()

@export var main_color: Color = Color(0.82, 0.62, 0.38):
	set(value):
		main_color = value
		queue_redraw()

@export var accent_color: Color = Color(0.55, 0.36, 0.2):
	set(value):
		accent_color = value
		queue_redraw()

@export var outline_color: Color = Color(0.25, 0.14, 0.06):
	set(value):
		outline_color = value
		queue_redraw()

@export_range(0.0, 6.0, 0.5) var outline_width: float = 2.0:
	set(value):
		outline_width = value
		queue_redraw()

var _main_shape: PackedVector2Array = PackedVector2Array()
var _accent_shape: PackedVector2Array = PackedVector2Array()
var _main_outline: PackedVector2Array = PackedVector2Array()
var _accent_outline: PackedVector2Array = PackedVector2Array()
var _lines: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	resized.connect(_rebuild)
	_rebuild()


func _draw() -> void:
	if not _lines.is_empty():
		draw_multiline(_lines, outline_color, maxf(outline_width, 1.0) * 1.5, true)
	_draw_shape(_main_shape, _main_outline, main_color)
	_draw_shape(_accent_shape, _accent_outline, accent_color)


func _draw_shape(shape: PackedVector2Array, outline: PackedVector2Array, color: Color) -> void:
	if shape.size() < 3:
		return
	draw_colored_polygon(shape, color)
	if outline_width > 0.0:
		draw_polyline(outline, outline_color, outline_width, true)


func _rebuild() -> void:
	_main_shape = PackedVector2Array()
	_accent_shape = PackedVector2Array()
	_lines = PackedVector2Array()
	var side: float = minf(size.x, size.y)
	if side > 0.0:
		var origin: Vector2 = (size - Vector2(side, side)) * 0.5
		match kind:
			Kind.BAG:
				_build_bag(origin, side)
			Kind.CRAFT:
				_build_hammer(origin, side)
			Kind.SPRINT:
				_build_boot(origin, side)
	_main_outline = _closed(_main_shape)
	_accent_outline = _closed(_accent_shape)
	queue_redraw()


## Túi vải: thân tròn phình, cổ túi buộc dây.
func _build_bag(origin: Vector2, side: float) -> void:
	var center: Vector2 = origin + Vector2(0.5, 0.62) * side
	var radius: Vector2 = Vector2(0.36, 0.32) * side
	_main_shape.append(origin + Vector2(0.4, 0.2) * side)
	var start: float = -PI * 0.5 - 0.55
	var sweep: float = TAU - 1.1
	for i: int in ARC_STEPS + 1:
		var angle: float = start - sweep * float(i) / float(ARC_STEPS)
		_main_shape.append(center + Vector2(cos(angle), sin(angle)) * radius)
	_main_shape.append(origin + Vector2(0.6, 0.2) * side)
	_main_shape.append(origin + Vector2(0.68, 0.06) * side)
	_main_shape.append(origin + Vector2(0.5, 0.14) * side)
	_main_shape.append(origin + Vector2(0.32, 0.06) * side)
	_accent_shape = _rect(origin, side, Rect2(0.36, 0.22, 0.28, 0.08))


## Búa: cán gỗ nghiêng (màu chính), đầu búa (màu nhấn) vẽ đè lên.
func _build_hammer(origin: Vector2, side: float) -> void:
	var pivot: Vector2 = origin + Vector2(0.5, 0.5) * side
	_main_shape = _rotated(pivot, side, Rect2(-0.06, -0.14, 0.12, 0.58))
	_accent_shape = _rotated(pivot, side, Rect2(-0.28, -0.38, 0.56, 0.24))


## Giày chạy với vạch gió phía sau.
func _build_boot(origin: Vector2, side: float) -> void:
	for point: Vector2 in BOOT_POINTS:
		_main_shape.append(origin + point * side)
	_accent_shape = _rect(origin, side, Rect2(0.3, 0.72, 0.6, 0.08))
	for point: Vector2 in SPEED_LINES:
		_lines.append(origin + point * side)


func _rect(origin: Vector2, side: float, unit: Rect2) -> PackedVector2Array:
	var top_left: Vector2 = origin + unit.position * side
	var bottom_right: Vector2 = origin + unit.end * side
	return PackedVector2Array([
		top_left,
		Vector2(bottom_right.x, top_left.y),
		bottom_right,
		Vector2(top_left.x, bottom_right.y),
	])


## Hình chữ nhật (tính theo tâm, khung 1 x 1) xoay nghiêng 45 độ quanh pivot.
func _rotated(pivot: Vector2, side: float, unit: Rect2) -> PackedVector2Array:
	var corners: Array[Vector2] = [
		unit.position,
		Vector2(unit.end.x, unit.position.y),
		unit.end,
		Vector2(unit.position.x, unit.end.y),
	]
	var result: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in corners:
		result.append(pivot + corner.rotated(PI * 0.25) * side)
	return result


func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = points.duplicate()
	if not result.is_empty():
		result.append(result[0])
	return result
