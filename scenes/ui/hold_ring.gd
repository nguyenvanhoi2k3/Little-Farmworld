class_name HoldRing
extends Node2D
## Vòng tiến độ nhỏ khi giữ phím (tháo công trình). Vẽ bằng _draw(), chỉ vẽ lại khi tiến độ đổi.

@export var radius: float = 13.0
@export var width: float = 4.0
@export var track_color: Color = Color(0.12, 0.08, 0.05, 0.75)
@export var fill_color: Color = Color(1.0, 0.84, 0.45)
@export_range(8, 64, 1) var segments: int = 32

var progress: float = 0.0


func _ready() -> void:
	visible = false


## Hiện vòng tại world_position (tọa độ thế giới) với tiến độ value (0–1).
func show_progress(value: float, world_position: Vector2) -> void:
	global_position = world_position
	visible = true
	var clamped: float = clampf(value, 0.0, 1.0)
	if is_equal_approx(clamped, progress):
		return
	progress = clamped
	queue_redraw()


func hide_ring() -> void:
	if not visible and progress == 0.0:
		return
	visible = false
	progress = 0.0
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius + width * 0.5 + 1.0, track_color, true, -1.0, true)
	if progress <= 0.0:
		return
	var start: float = -PI * 0.5
	draw_arc(Vector2.ZERO, radius, start, start + TAU * progress, segments, fill_color, width, true)
