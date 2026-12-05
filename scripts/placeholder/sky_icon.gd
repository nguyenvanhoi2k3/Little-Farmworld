@tool
class_name SkyIcon
extends Control
## Biểu tượng tạm mặt trời / mặt trăng, vẽ bằng _draw() để sau thay hình thật.

enum Kind {
	SUN,
	MOON,
}

@export var kind: Kind = Kind.SUN:
	set(value):
		kind = value
		queue_redraw()

@export var fill_color: Color = Color(1.0, 0.83, 0.23):
	set(value):
		fill_color = value
		queue_redraw()

@export var outline_color: Color = Color(0.54, 0.35, 0.0):
	set(value):
		outline_color = value
		queue_redraw()

@export_range(0.0, 8.0, 0.5) var outline_width: float = 2.5:
	set(value):
		outline_width = value
		queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5
	match kind:
		Kind.SUN:
			_draw_sun(center, radius)
		Kind.MOON:
			_draw_moon(center, radius)


func _draw_sun(center: Vector2, radius: float) -> void:
	var core: float = radius * 0.52
	for i: int in 8:
		var direction: Vector2 = Vector2.from_angle(TAU * float(i) / 8.0)
		var from: Vector2 = center + direction * (core + 4.0)
		var to: Vector2 = center + direction * (radius - 2.0)
		draw_line(from, to, outline_color, 5.0, true)
		draw_line(from, to, fill_color, 2.5, true)
	draw_circle(center, core, fill_color, true, -1.0, true)
	if outline_width > 0.0:
		draw_arc(center, core, 0.0, TAU, 32, outline_color, outline_width, true)


func _draw_moon(center: Vector2, radius: float) -> void:
	var outer_radius: float = radius * 0.82
	var offset: float = outer_radius * 0.6
	var half_offset: float = offset * 0.5
	var height: float = sqrt(outer_radius * outer_radius - half_offset * half_offset)
	var alpha: float = atan2(height, half_offset)
	var steps: int = 24
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in steps + 1:
		var angle: float = lerpf(alpha, TAU - alpha, float(i) / float(steps))
		points.append(center + Vector2.from_angle(angle) * outer_radius)
	var inner_center: Vector2 = center + Vector2(offset, 0.0)
	for i: int in range(1, steps):
		var angle: float = lerpf(PI + alpha, PI - alpha, float(i) / float(steps))
		points.append(inner_center + Vector2.from_angle(angle) * outer_radius)
	draw_colored_polygon(points, fill_color)
	if outline_width > 0.0:
		var outline: PackedVector2Array = points.duplicate()
		outline.append(points[0])
		draw_polyline(outline, outline_color, outline_width, true)
