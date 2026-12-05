@tool
class_name SpawnMarker
extends Marker2D
## Điểm sinh tài nguyên. Trong editor vẽ một chấm màu theo resource_id
## để dễ nhìn và kéo chỉnh vị trí; khi chạy game không vẽ gì.

const DEBUG_COLORS: Dictionary = {
	&"berry_bush": Color("d6336c"),
	&"snail_bed": Color("f59f00"),
	&"bamboo": Color("37b24d"),
	&"palm": Color("1098ad"),
	&"twig": Color("8d5524"),
	&"stone": Color("868e96"),
}

@export var resource_id: StringName = &"":
	set(value):
		resource_id = value
		queue_redraw()

@export_range(4.0, 32.0, 1.0) var debug_radius: float = 12.0:
	set(value):
		debug_radius = value
		queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var color: Color = DEBUG_COLORS.get(resource_id, Color.WHITE)
	draw_circle(Vector2.ZERO, debug_radius, color, true, -1.0, true)
	draw_arc(Vector2.ZERO, debug_radius, 0.0, TAU, 24, Color(0.1, 0.1, 0.1, 0.9), 2.0, true)
