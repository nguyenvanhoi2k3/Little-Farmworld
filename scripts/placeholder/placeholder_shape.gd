@tool
class_name PlaceholderShape
extends Node2D
## Hình tạm có viền (tròn hoặc chữ nhật), vẽ bằng _draw().
## Đặt làm con của node "Visual" để sau này thay bằng hình thật.

enum Shape {
	CIRCLE,
	RECT,
}

@export var shape: Shape = Shape.CIRCLE:
	set(value):
		shape = value
		queue_redraw()

@export var size: Vector2 = Vector2(48.0, 48.0):
	set(value):
		size = value
		queue_redraw()

@export var fill_color: Color = Color(0.824, 0.659, 0.467):
	set(value):
		fill_color = value
		queue_redraw()

@export var outline_color: Color = Color(0.361, 0.227, 0.118):
	set(value):
		outline_color = value
		queue_redraw()

@export_range(0.0, 16.0, 0.5) var outline_width: float = 4.0:
	set(value):
		outline_width = value
		queue_redraw()


func _draw() -> void:
	match shape:
		Shape.CIRCLE:
			_draw_outlined_circle()
		Shape.RECT:
			_draw_outlined_rect()


func _draw_outlined_circle() -> void:
	var radius: float = minf(size.x, size.y) * 0.5
	draw_circle(Vector2.ZERO, radius, fill_color, true, -1.0, true)
	if outline_width > 0.0:
		draw_arc(
			Vector2.ZERO,
			radius - outline_width * 0.5,
			0.0,
			TAU,
			48,
			outline_color,
			outline_width,
			true
		)


func _draw_outlined_rect() -> void:
	var rect: Rect2 = Rect2(-size * 0.5, size)
	draw_rect(rect, fill_color)
	if outline_width > 0.0:
		draw_rect(rect.grow(-outline_width * 0.5), outline_color, false, outline_width)
