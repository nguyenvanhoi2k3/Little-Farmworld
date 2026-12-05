@tool
class_name MouseIcon
extends Control
## Hình con chuột vẽ bằng _draw(), nút đang dùng được tô sáng và nhấp nháy nhẹ.
## Dùng trong nhãn gợi ý phím thay cho chữ "Chuột trái".

const OUTLINE: Color = Color(0.361, 0.227, 0.118)
const BODY: Color = Color(0.98, 0.94, 0.84)

@export var button: MouseButton = MOUSE_BUTTON_LEFT:
	set(value):
		button = value
		queue_redraw()

@export var highlight_color: Color = Color(0.97, 0.6, 0.18):
	set(value):
		highlight_color = value
		queue_redraw()

@export_range(1.0, 4.0, 0.5) var outline_width: float = 2.0:
	set(value):
		outline_width = value
		queue_redraw()

## Nhấp nháy nút đang sáng để gây chú ý.
@export var pulse: bool = true
## Thời gian một nhịp nhấp nháy (giây).
@export var pulse_period: float = 1.1

var _time: float = 0.0


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(18.0, 25.0)


func _process(delta: float) -> void:
	if not pulse or not is_visible_in_tree() or Engine.is_editor_hint():
		return
	_time = fposmod(_time + delta, pulse_period)
	queue_redraw()


func _draw() -> void:
	var body: Rect2 = Rect2(Vector2.ZERO, size).grow(-outline_width * 0.5)
	var radius: int = int(minf(body.size.x, body.size.y) * 0.5)
	var split_y: float = body.position.y + body.size.y * 0.42
	var center_x: float = body.get_center().x
	draw_style_box(_box(BODY, radius, radius, radius, radius), body)
	_draw_highlight(body, split_y, center_x, radius)
	draw_line(Vector2(body.position.x, split_y), Vector2(body.end.x, split_y), OUTLINE, outline_width * 0.75, true)
	draw_line(Vector2(center_x, body.position.y), Vector2(center_x, split_y), OUTLINE, outline_width * 0.75, true)
	draw_style_box(_box(Color.TRANSPARENT, radius, radius, radius, radius, true), body)


func _draw_highlight(body: Rect2, split_y: float, center_x: float, radius: int) -> void:
	var color: Color = highlight_color
	if pulse and not Engine.is_editor_hint() and pulse_period > 0.0:
		color.a = lerpf(0.55, 1.0, 0.5 + 0.5 * cos(_time / pulse_period * TAU))
	var top: float = body.position.y
	var height: float = split_y - top
	match button:
		MOUSE_BUTTON_LEFT:
			var rect: Rect2 = Rect2(body.position.x, top, center_x - body.position.x, height)
			draw_style_box(_box(color, radius, 0, 0, 0), rect)
		MOUSE_BUTTON_RIGHT:
			var rect: Rect2 = Rect2(center_x, top, body.end.x - center_x, height)
			draw_style_box(_box(color, 0, radius, 0, 0), rect)
		MOUSE_BUTTON_MIDDLE:
			var wheel: Rect2 = Rect2(center_x - 2.5, top + height * 0.25, 5.0, height * 0.55)
			draw_style_box(_box(color, 2, 2, 2, 2), wheel)


func _box(
	color: Color,
	top_left: int,
	top_right: int,
	bottom_right: int,
	bottom_left: int,
	border: bool = false
) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.anti_aliasing = true
	box.corner_radius_top_left = top_left
	box.corner_radius_top_right = top_right
	box.corner_radius_bottom_right = bottom_right
	box.corner_radius_bottom_left = bottom_left
	if border:
		box.draw_center = false
		box.border_color = OUTLINE
		box.set_border_width_all(int(outline_width))
		box.expand_margin_left = outline_width * 0.5
		box.expand_margin_right = outline_width * 0.5
		box.expand_margin_top = outline_width * 0.5
		box.expand_margin_bottom = outline_width * 0.5
	return box
