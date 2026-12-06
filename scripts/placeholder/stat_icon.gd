@tool
class_name StatIcon
extends Control
## Biểu tượng tạm cho thanh chỉ số và ô trạng thái: trái tim (Máu), bát cơm (No),
## giọt nước (Nước), tia sét (Thể lực).
## Vẽ bằng _draw(); hình được dựng sẵn khi đổi cỡ hoặc đổi màu, _draw chỉ vẽ lại.

enum Kind {
	RICE_BOWL,
	LIGHTNING,
	HEART,
	DROP,
}

## Tia sét trong khung 1 x 1.
const BOLT_POINTS: Array[Vector2] = [
	Vector2(0.6, 0.04),
	Vector2(0.2, 0.56),
	Vector2(0.46, 0.56),
	Vector2(0.34, 0.96),
	Vector2(0.8, 0.4),
	Vector2(0.54, 0.4),
	Vector2(0.7, 0.04),
]
const ARC_STEPS: int = 16
const HEART_STEPS: int = 36

@export var kind: Kind = Kind.RICE_BOWL:
	set(value):
		kind = value
		_rebuild()

@export var fill_color: Color = Color(0.95, 0.55, 0.2):
	set(value):
		fill_color = value
		queue_redraw()

@export var rice_color: Color = Color(0.98, 0.96, 0.9):
	set(value):
		rice_color = value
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
var _main_outline: PackedVector2Array = PackedVector2Array()
var _rice_shape: PackedVector2Array = PackedVector2Array()
var _rice_outline: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	resized.connect(_rebuild)
	_rebuild()


func _draw() -> void:
	if not _rice_shape.is_empty():
		draw_colored_polygon(_rice_shape, rice_color)
		if outline_width > 0.0:
			draw_polyline(_rice_outline, outline_color, outline_width, true)
	if _main_shape.is_empty():
		return
	draw_colored_polygon(_main_shape, fill_color)
	if outline_width > 0.0:
		draw_polyline(_main_outline, outline_color, outline_width, true)


func _rebuild() -> void:
	_main_shape = PackedVector2Array()
	_rice_shape = PackedVector2Array()
	match kind:
		Kind.RICE_BOWL:
			_build_bowl()
		Kind.LIGHTNING:
			_build_bolt()
		Kind.HEART:
			_build_heart()
		Kind.DROP:
			_build_drop()
	_main_outline = _closed(_main_shape)
	_rice_outline = _closed(_rice_shape)
	queue_redraw()


func _build_bowl() -> void:
	var side: float = minf(size.x, size.y)
	if side <= 0.0:
		return
	var center: Vector2 = size * 0.5
	var radius: float = side * 0.44
	var rim_y: float = center.y + side * 0.04
	for i: int in ARC_STEPS + 1:
		var angle: float = lerpf(PI, TAU, float(i) / float(ARC_STEPS))
		_rice_shape.append(Vector2(center.x + cos(angle) * radius * 0.84, rim_y + sin(angle) * radius * 0.7))
	for i: int in ARC_STEPS + 1:
		var angle: float = lerpf(0.0, PI, float(i) / float(ARC_STEPS))
		_main_shape.append(Vector2(center.x + cos(angle) * radius, rim_y + sin(angle) * radius * 0.78))


func _build_bolt() -> void:
	var side: float = minf(size.x, size.y)
	if side <= 0.0:
		return
	var origin: Vector2 = (size - Vector2(side, side)) * 0.5
	for point: Vector2 in BOLT_POINTS:
		_main_shape.append(origin + point * side)


func _build_heart() -> void:
	var side: float = minf(size.x, size.y)
	if side <= 0.0:
		return
	var center: Vector2 = size * 0.5
	var scale_factor: float = side / 34.0
	for i: int in HEART_STEPS:
		var t: float = TAU * float(i) / float(HEART_STEPS)
		var x: float = 16.0 * pow(sin(t), 3.0)
		var y: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		_main_shape.append(center + Vector2(x, y - 2.5) * scale_factor)


func _build_drop() -> void:
	var side: float = minf(size.x, size.y)
	if side <= 0.0:
		return
	var origin: Vector2 = (size - Vector2(side, side)) * 0.5
	var bulb_center: Vector2 = origin + Vector2(0.5, 0.62) * side
	var radius: float = side * 0.3
	_main_shape.append(origin + Vector2(0.5, 0.06) * side)
	for i: int in ARC_STEPS + 1:
		var angle: float = lerpf(-PI * 0.2, PI * 1.2, float(i) / float(ARC_STEPS))
		_main_shape.append(bulb_center + Vector2.from_angle(angle) * radius)


func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = points.duplicate()
	if not result.is_empty():
		result.append(result[0])
	return result
