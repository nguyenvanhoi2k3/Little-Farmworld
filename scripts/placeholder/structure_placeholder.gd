@tool
class_name StructurePlaceholder
extends Node2D
## Hình tạm cho công trình (bếp lửa, lều lá), vẽ bằng _draw() một lần (chỉ vẽ lại khi đổi thuộc tính).
## Mỗi phần là một node riêng (đá, củi, tro, mái, cửa, mép lá) để sau thay bằng hình thật.
## Gốc (0, 0) là tâm vùng công trình chiếm trên mặt đất.

enum Kind {
	CAMPFIRE_STONES,
	CAMPFIRE_LOGS,
	CAMPFIRE_ASH,
	TENT_ROOF,
	TENT_DOOR,
	TENT_FRINGE,
}

const OUTLINE: Color = Color(0.25, 0.18, 0.1)
const OUTLINE_WIDTH: float = 3.0
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.2)
const ELLIPSE_POINTS: int = 24
const STONE_COUNT: int = 9
const TENT_HALF_WIDTH: float = 62.0
const TENT_BASE_Y: float = 56.0
const TENT_APEX_Y: float = -86.0

@export var kind: Kind = Kind.CAMPFIRE_STONES:
	set(value):
		kind = value
		queue_redraw()

## Củi đã cháy thành than (bếp tắt).
@export var charred: bool = false:
	set(value):
		if charred == value:
			return
		charred = value
		queue_redraw()


func _draw() -> void:
	match kind:
		Kind.CAMPFIRE_STONES:
			_draw_stones()
		Kind.CAMPFIRE_LOGS:
			_draw_logs()
		Kind.CAMPFIRE_ASH:
			_draw_ash()
		Kind.TENT_ROOF:
			_draw_tent_roof()
		Kind.TENT_DOOR:
			_draw_tent_door()
		Kind.TENT_FRINGE:
			_draw_tent_fringe()


func _draw_stones() -> void:
	_draw_ellipse(Vector2(0.0, 4.0), Vector2(30.0, 12.0), SHADOW)
	_draw_ellipse(Vector2(0.0, 1.0), Vector2(20.0, 9.0), Color(0.3, 0.24, 0.18))
	var stones: Array[Vector2] = []
	for i: int in STONE_COUNT:
		var angle: float = TAU * float(i) / STONE_COUNT + 0.2
		stones.append(Vector2(cos(angle) * 23.0, sin(angle) * 11.0 + 1.0))
	stones.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for index: int in stones.size():
		var radius: float = 5.5 + float(index % 3) * 0.6
		var shade: float = 0.5 + float(index % 2) * 0.07
		_draw_outlined_circle(stones[index], radius, Color(shade, shade, shade * 0.96), 2.0)
		draw_circle(stones[index] + Vector2(-1.5, -2.0), radius * 0.35, Color(0.75, 0.75, 0.72), true, -1.0, true)


func _draw_logs() -> void:
	var wood: Color = Color(0.47, 0.3, 0.15) if not charred else Color(0.17, 0.13, 0.11)
	var cut: Color = Color(0.76, 0.6, 0.38) if not charred else Color(0.3, 0.22, 0.18)
	for log_line: PackedVector2Array in [
		PackedVector2Array([Vector2(-15.0, 6.0), Vector2(14.0, -7.0)]),
		PackedVector2Array([Vector2(-14.0, -7.0), Vector2(15.0, 6.0)]),
	]:
		draw_line(log_line[0], log_line[1], OUTLINE, 9.0, true)
		draw_line(log_line[0], log_line[1], wood, 5.5, true)
		_draw_outlined_circle(log_line[0], 4.0, cut, 1.5)
		_draw_outlined_circle(log_line[1], 4.0, cut, 1.5)
	if charred:
		for ember: Vector2 in [Vector2(-4.0, -1.0), Vector2(5.0, 1.0)]:
			draw_circle(ember, 1.6, Color(0.9, 0.35, 0.1, 0.8), true, -1.0, true)


func _draw_ash() -> void:
	_draw_ellipse(Vector2(0.0, 1.0), Vector2(15.0, 6.0), Color(0.42, 0.4, 0.38))
	for speck: Vector3 in [
		Vector3(-7.0, 0.0, 2.2),
		Vector3(4.0, 2.0, 1.8),
		Vector3(9.0, -1.0, 1.5),
		Vector3(-1.0, -2.0, 1.6),
	]:
		draw_circle(Vector2(speck.x, speck.y), speck.z, Color(0.62, 0.6, 0.58), true, -1.0, true)


func _draw_tent_roof() -> void:
	_draw_ellipse(Vector2(0.0, TENT_BASE_Y - 2.0), Vector2(76.0, 16.0), SHADOW)
	var leaf: Color = Color(0.55, 0.6, 0.31)
	var roof: PackedVector2Array = PackedVector2Array([
		Vector2(-TENT_HALF_WIDTH, TENT_BASE_Y),
		Vector2(-34.0, -20.0),
		Vector2(0.0, TENT_APEX_Y),
		Vector2(34.0, -20.0),
		Vector2(TENT_HALF_WIDTH, TENT_BASE_Y),
	])
	draw_colored_polygon(roof, leaf)
	var dark_leaf: Color = leaf.darkened(0.25)
	for row_y: float in [-56.0, -30.0, -4.0, 22.0, 46.0]:
		var half: float = _tent_half_width_at(row_y) - 6.0
		var x: float = -half + 7.0
		while x <= half - 7.0:
			draw_arc(Vector2(x, row_y), 7.0, 0.15, PI - 0.15, 6, dark_leaf, 2.0, true)
			x += 13.0
	var outline: PackedVector2Array = roof.duplicate()
	outline.append(roof[0])
	draw_polyline(outline, OUTLINE, OUTLINE_WIDTH, true)
	draw_line(Vector2(0.0, TENT_APEX_Y), Vector2(0.0, TENT_APEX_Y - 8.0), OUTLINE, 4.0, true)


func _draw_tent_door() -> void:
	var door: PackedVector2Array = PackedVector2Array([
		Vector2(-22.0, TENT_BASE_Y),
		Vector2(-17.0, 14.0),
		Vector2(0.0, -6.0),
		Vector2(17.0, 14.0),
		Vector2(22.0, TENT_BASE_Y),
	])
	draw_colored_polygon(door, Color(0.11, 0.08, 0.06))
	draw_polyline(door, OUTLINE, OUTLINE_WIDTH, true)
	draw_line(Vector2(-22.0, TENT_BASE_Y), Vector2(22.0, TENT_BASE_Y), Color(0.2, 0.15, 0.1), 2.0, true)


## Mép lá rủ dọc hai mái và mép dưới. Gốc node đặt ở đỉnh lều để đung đưa quanh đỉnh.
func _draw_tent_fringe() -> void:
	var leaf: Color = Color(0.63, 0.67, 0.36)
	var height: float = TENT_BASE_Y - TENT_APEX_Y
	for side: float in [-1.0, 1.0]:
		var steps: int = 7
		for i: int in range(1, steps + 1):
			var t: float = float(i) / steps
			var point: Vector2 = Vector2(side * TENT_HALF_WIDTH * t * 0.98, height * t)
			var leaf_tip: Vector2 = point + Vector2(side * 9.0, 6.0)
			_draw_leaf(point + Vector2(0.0, -6.0), point + Vector2(0.0, 4.0), leaf_tip, leaf)
	var x: float = -TENT_HALF_WIDTH + 6.0
	while x <= TENT_HALF_WIDTH - 6.0:
		if absf(x) > 24.0:
			_draw_leaf(Vector2(x - 6.0, height), Vector2(x + 6.0, height), Vector2(x, height + 9.0), leaf)
		x += 11.0


func _draw_leaf(a: Vector2, b: Vector2, tip: Vector2, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array([a, tip, b])
	draw_colored_polygon(points, color)
	points.append(a)
	draw_polyline(points, OUTLINE, 1.5, true)


func _tent_half_width_at(y: float) -> float:
	var t: float = clampf((y - TENT_APEX_Y) / (TENT_BASE_Y - TENT_APEX_Y), 0.0, 1.0)
	return TENT_HALF_WIDTH * t


func _draw_outlined_circle(center: Vector2, radius: float, color: Color, outline_width: float) -> void:
	draw_circle(center, radius, color, true, -1.0, true)
	draw_arc(center, radius - outline_width * 0.5, 0.0, TAU, 20, OUTLINE, outline_width, true)


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in ELLIPSE_POINTS:
		var angle: float = TAU * float(i) / ELLIPSE_POINTS
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
