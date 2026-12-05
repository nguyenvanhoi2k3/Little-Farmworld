@tool
class_name ResourcePlaceholder
extends Node2D
## Hình tạm cho tài nguyên hái lượm, vẽ bằng _draw(). Gốc (0, 0) là chân vật trên mặt đất.
## Mỗi loại là một scene riêng trong scenes/objects/resources/ để sau thay bằng hình thật.

enum Kind {
	BERRY_BUSH,
	SNAIL_BED,
	TWIG,
	STONE,
	BAMBOO,
	PALM,
}

const OUTLINE: Color = Color(0.361, 0.227, 0.118)
const OUTLINE_WIDTH: float = 3.0
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.2)

@export var kind: Kind = Kind.BERRY_BUSH:
	set(value):
		kind = value
		queue_redraw()

## Hình đã hái (bụi không còn quả, bãi ốc chỉ còn sỏi).
@export var depleted: bool = false:
	set(value):
		depleted = value
		queue_redraw()


func _draw() -> void:
	match kind:
		Kind.BERRY_BUSH:
			_draw_berry_bush()
		Kind.SNAIL_BED:
			_draw_snail_bed()
		Kind.TWIG:
			_draw_twig()
		Kind.STONE:
			_draw_stone()
		Kind.BAMBOO:
			_draw_bamboo()
		Kind.PALM:
			_draw_palm()


func _draw_berry_bush() -> void:
	_draw_shadow(Vector2.ZERO, 32.0)
	var leaf: Color = Color(0.36, 0.6, 0.27) if not depleted else Color(0.34, 0.5, 0.26)
	var blobs: Array[Vector3] = [
		Vector3(-15.0, -20.0, 17.0),
		Vector3(15.0, -20.0, 17.0),
		Vector3(0.0, -34.0, 20.0),
		Vector3(0.0, -18.0, 18.0),
	]
	_draw_blob_union(blobs, leaf)
	draw_circle(Vector2(-6.0, -40.0), 6.0, leaf.lightened(0.2), true, -1.0, true)
	if depleted:
		return
	for berry: Vector2 in [
		Vector2(-18.0, -26.0),
		Vector2(-4.0, -40.0),
		Vector2(11.0, -31.0),
		Vector2(20.0, -17.0),
		Vector2(-9.0, -14.0),
		Vector2(4.0, -22.0),
	]:
		_draw_outlined_circle(berry, 4.5, Color(0.86, 0.16, 0.2), 2.0)
		draw_circle(berry + Vector2(-1.5, -1.5), 1.4, Color(1.0, 0.75, 0.75), true, -1.0, true)


func _draw_snail_bed() -> void:
	_draw_ellipse(Vector2(0.0, -4.0), Vector2(30.0, 13.0), Color(0.45, 0.38, 0.28, 0.75))
	for pebble: Vector3 in [
		Vector3(-18.0, -4.0, 6.0),
		Vector3(12.0, -1.0, 5.0),
		Vector3(2.0, -10.0, 7.0),
		Vector3(20.0, -9.0, 5.0),
		Vector3(-6.0, 1.0, 4.0),
	]:
		_draw_outlined_circle(Vector2(pebble.x, pebble.y), pebble.z, Color(0.66, 0.63, 0.58), 2.0)
	if depleted:
		return
	_draw_snail(Vector2(-9.0, -9.0), 1.0)
	_draw_snail(Vector2(13.0, -13.0), -1.0)
	_draw_snail(Vector2(-20.0, -15.0), 1.0)


func _draw_snail(at: Vector2, direction: float) -> void:
	var body: PackedVector2Array = PackedVector2Array([
		at + Vector2(-7.0 * direction, 3.0),
		at + Vector2(9.0 * direction, 3.0),
		at + Vector2(11.0 * direction, 0.0),
		at + Vector2(7.0 * direction, -1.0),
		at + Vector2(-5.0 * direction, 0.0),
	])
	_draw_outlined_polygon(body, Color(0.78, 0.7, 0.55), 2.0)
	_draw_outlined_circle(at + Vector2(-1.0 * direction, -4.0), 7.0, Color(0.74, 0.5, 0.3), 2.0)
	draw_arc(at + Vector2(-1.0 * direction, -4.0), 3.5, 0.0, TAU * 0.75, 12, OUTLINE, 1.5, true)


func _draw_twig() -> void:
	_draw_shadow(Vector2(0.0, -4.0), 24.0)
	var wood: Color = Color(0.58, 0.4, 0.23)
	_draw_stick(Vector2(-21.0, -5.0), Vector2(19.0, -13.0), 5.0, wood)
	_draw_stick(Vector2(-15.0, -15.0), Vector2(17.0, -1.0), 5.0, wood.darkened(0.08))
	_draw_stick(Vector2(4.0, -9.0), Vector2(12.0, -21.0), 3.5, wood)


func _draw_stick(from: Vector2, to: Vector2, width: float, color: Color) -> void:
	var outer: float = width + OUTLINE_WIDTH
	draw_line(from, to, OUTLINE, outer, true)
	draw_circle(from, outer * 0.5, OUTLINE, true, -1.0, true)
	draw_circle(to, outer * 0.5, OUTLINE, true, -1.0, true)
	draw_line(from, to, color, width, true)
	draw_circle(from, width * 0.5, color, true, -1.0, true)
	draw_circle(to, width * 0.5, color, true, -1.0, true)


func _draw_stone() -> void:
	_draw_shadow(Vector2.ZERO, 28.0)
	var points: PackedVector2Array = PackedVector2Array()
	var segments: int = 20
	for i: int in segments:
		var angle: float = TAU * float(i) / float(segments)
		var wobble: float = 1.0 + 0.06 * sin(angle * 3.0 + 0.7)
		points.append(Vector2(cos(angle) * 25.0, sin(angle) * 16.0) * wobble + Vector2(0.0, -15.0))
	_draw_outlined_polygon(points, Color(0.62, 0.62, 0.6), OUTLINE_WIDTH)
	_draw_ellipse(Vector2(-8.0, -22.0), Vector2(8.0, 4.0), Color(0.78, 0.78, 0.76))


func _draw_bamboo() -> void:
	_draw_shadow(Vector2.ZERO, 30.0)
	var stalks: Array[Vector2] = [
		Vector2(-19.0, 104.0),
		Vector2(-9.0, 132.0),
		Vector2(1.0, 118.0),
		Vector2(11.0, 140.0),
		Vector2(20.0, 96.0),
	]
	var green: Color = Color(0.43, 0.67, 0.3)
	for i: int in stalks.size():
		var stalk: Vector2 = stalks[i]
		var color: Color = green.darkened(0.08 * float(i % 2))
		var rect: Rect2 = Rect2(stalk.x - 4.5, -stalk.y, 9.0, stalk.y)
		draw_rect(rect.grow(OUTLINE_WIDTH * 0.5), OUTLINE)
		draw_rect(rect, color)
		var node_y: float = -20.0
		while node_y > -stalk.y + 8.0:
			draw_line(
				Vector2(stalk.x - 5.5, node_y),
				Vector2(stalk.x + 5.5, node_y),
				OUTLINE,
				2.0,
				true
			)
			node_y -= 24.0
		_draw_leaf(Vector2(stalk.x, -stalk.y + 4.0), -0.6 if i % 2 == 0 else 0.6, 16.0, green.lightened(0.1))
		_draw_leaf(Vector2(stalk.x, -stalk.y * 0.6), 0.9 if i % 2 == 0 else -0.9, 13.0, green)


func _draw_palm() -> void:
	_draw_shadow(Vector2.ZERO, 30.0)
	var top: Vector2 = Vector2(8.0, -104.0)
	var trunk: PackedVector2Array = PackedVector2Array([
		Vector2(-8.0, 0.0),
		Vector2(8.0, 0.0),
		Vector2(9.0, -40.0),
		top + Vector2(4.0, 2.0),
		top + Vector2(-4.0, 2.0),
		Vector2(-3.0, -40.0),
	])
	_draw_outlined_polygon(trunk, Color(0.56, 0.41, 0.26), OUTLINE_WIDTH)
	for ring: int in 5:
		var t: float = float(ring + 1) / 6.0
		var center: Vector2 = Vector2(lerpf(0.0, top.x, t * t), lerpf(0.0, top.y, t))
		var half: float = lerpf(7.5, 4.0, t)
		draw_line(center + Vector2(-half, 0.0), center + Vector2(half, 2.0), OUTLINE, 1.5, true)
	var frond: Color = Color(0.3, 0.58, 0.25)
	for i: int in 7:
		var angle: float = -PI + PI * float(i) / 6.0
		_draw_leaf(top, angle, 46.0, frond.darkened(0.06 * float(i % 2)))
	_draw_outlined_circle(top + Vector2(0.0, 4.0), 6.0, Color(0.45, 0.33, 0.2), 2.0)


func _draw_leaf(base: Vector2, angle: float, length: float, color: Color) -> void:
	var direction: Vector2 = Vector2.RIGHT.rotated(angle)
	var normal: Vector2 = direction.orthogonal()
	var droop: Vector2 = Vector2(0.0, length * 0.25)
	var points: PackedVector2Array = PackedVector2Array([
		base,
		base + direction * length * 0.45 + normal * length * 0.16 + droop * 0.3,
		base + direction * length + droop,
		base + direction * length * 0.45 - normal * length * 0.16 + droop * 0.3,
	])
	_draw_outlined_polygon(points, color, 2.0)


func _draw_blob_union(blobs: Array[Vector3], color: Color) -> void:
	for blob: Vector3 in blobs:
		draw_circle(Vector2(blob.x, blob.y), blob.z + OUTLINE_WIDTH, OUTLINE, true, -1.0, true)
	for blob: Vector3 in blobs:
		draw_circle(Vector2(blob.x, blob.y), blob.z, color, true, -1.0, true)


func _draw_outlined_circle(center: Vector2, radius: float, color: Color, outline: float) -> void:
	draw_circle(center, radius + outline, OUTLINE, true, -1.0, true)
	draw_circle(center, radius, color, true, -1.0, true)


func _draw_outlined_polygon(points: PackedVector2Array, color: Color, outline: float) -> void:
	draw_colored_polygon(points, color)
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, OUTLINE, outline, true)


func _draw_shadow(center: Vector2, radius: float) -> void:
	_draw_ellipse(center, Vector2(radius, radius * 0.35), SHADOW)


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, radii.y / radii.x))
	draw_circle(Vector2.ZERO, radii.x, color, true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
