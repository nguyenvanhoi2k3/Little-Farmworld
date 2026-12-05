@tool
class_name CloseButton
extends Button
## Nút đóng hình chữ X, vẽ bằng _draw() đè lên nền nút của theme.

@export var cross_color: Color = Color(1.0, 0.93, 0.78):
	set(value):
		cross_color = value
		queue_redraw()

@export var cross_hover_color: Color = Color(1.0, 0.72, 0.45):
	set(value):
		cross_hover_color = value
		queue_redraw()

## Độ dài nửa cạnh dấu X so với nửa cạnh nút (0–1).
@export_range(0.2, 0.9, 0.05) var cross_ratio: float = 0.42:
	set(value):
		cross_ratio = value
		queue_redraw()

@export_range(1.0, 8.0, 0.5) var cross_width: float = 4.0:
	set(value):
		cross_width = value
		queue_redraw()


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var half: float = minf(size.x, size.y) * 0.5 * cross_ratio
	var color: Color = cross_hover_color if is_hovered() else cross_color
	draw_line(center + Vector2(-half, -half), center + Vector2(half, half), color, cross_width, true)
	draw_line(center + Vector2(-half, half), center + Vector2(half, -half), color, cross_width, true)
