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
		_styles_dirty = true
		queue_redraw()

@export var highlight_color: Color = Color(0.97, 0.6, 0.18):
	set(value):
		highlight_color = value
		_styles_dirty = true
		queue_redraw()

@export_range(1.0, 4.0, 0.5) var outline_width: float = 2.0:
	set(value):
		outline_width = value
		_styles_dirty = true
		queue_redraw()

## Nhấp nháy nút đang sáng để gây chú ý.
@export var pulse: bool = true:
	set(value):
		pulse = value
		_update_processing()
## Thời gian một nhịp nhấp nháy (giây).
@export var pulse_period: float = 1.1
## Số bậc độ mờ của nhịp nhấp nháy; chỉ vẽ lại khi đổi bậc.
@export_range(4, 64, 1) var pulse_steps: int = 24

var _time: float = 0.0
var _pulse_step: int = -1
var _styles_dirty: bool = true
var _styles_radius: int = -1
var _body_style: StyleBoxFlat = StyleBoxFlat.new()
var _border_style: StyleBoxFlat = StyleBoxFlat.new()
var _highlight_style: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(18.0, 25.0)
	_update_processing()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_update_processing()


func _process(delta: float) -> void:
	_time = fposmod(_time + delta, pulse_period)
	var step: int = roundi(_pulse_alpha() * pulse_steps)
	if step != _pulse_step:
		_pulse_step = step
		queue_redraw()


## Đang chạy _process (chỉ khi nhấp nháy và đang hiện), dùng cho test.
func is_pulsing() -> bool:
	return is_processing()


func _update_processing() -> void:
	if not is_inside_tree():
		return
	var active: bool = pulse and pulse_period > 0.0 and is_visible_in_tree() and not Engine.is_editor_hint()
	set_process(active)
	if active:
		_time = 0.0
		_pulse_step = -1


func _pulse_alpha() -> float:
	return lerpf(0.55, 1.0, 0.5 + 0.5 * cos(_time / pulse_period * TAU))


func _draw() -> void:
	var body: Rect2 = Rect2(Vector2.ZERO, size).grow(-outline_width * 0.5)
	var radius: int = int(minf(body.size.x, body.size.y) * 0.5)
	if _styles_dirty or radius != _styles_radius:
		_rebuild_styles(radius)
	var split_y: float = body.position.y + body.size.y * 0.42
	var center_x: float = body.get_center().x
	draw_style_box(_body_style, body)
	_draw_highlight(body, split_y, center_x)
	draw_line(Vector2(body.position.x, split_y), Vector2(body.end.x, split_y), OUTLINE, outline_width * 0.75, true)
	draw_line(Vector2(center_x, body.position.y), Vector2(center_x, split_y), OUTLINE, outline_width * 0.75, true)
	draw_style_box(_border_style, body)


func _draw_highlight(body: Rect2, split_y: float, center_x: float) -> void:
	var color: Color = highlight_color
	if is_processing():
		color.a = float(_pulse_step) / float(pulse_steps)
	_highlight_style.bg_color = color
	var top: float = body.position.y
	var height: float = split_y - top
	match button:
		MOUSE_BUTTON_LEFT:
			draw_style_box(_highlight_style, Rect2(body.position.x, top, center_x - body.position.x, height))
		MOUSE_BUTTON_RIGHT:
			draw_style_box(_highlight_style, Rect2(center_x, top, body.end.x - center_x, height))
		MOUSE_BUTTON_MIDDLE:
			draw_style_box(_highlight_style, Rect2(center_x - 2.5, top + height * 0.25, 5.0, height * 0.55))


## Dựng lại 3 StyleBox khi đổi thuộc tính hoặc kích thước, không tạo mới lúc vẽ.
func _rebuild_styles(radius: int) -> void:
	_styles_dirty = false
	_styles_radius = radius
	_setup_box(_body_style, BODY, radius, radius, radius, radius)
	_setup_box(_border_style, Color.TRANSPARENT, radius, radius, radius, radius)
	_border_style.draw_center = false
	_border_style.border_color = OUTLINE
	_border_style.set_border_width_all(int(outline_width))
	_border_style.set_expand_margin_all(outline_width * 0.5)
	match button:
		MOUSE_BUTTON_LEFT:
			_setup_box(_highlight_style, highlight_color, radius, 0, 0, 0)
		MOUSE_BUTTON_RIGHT:
			_setup_box(_highlight_style, highlight_color, 0, radius, 0, 0)
		_:
			_setup_box(_highlight_style, highlight_color, 2, 2, 2, 2)


func _setup_box(
	box: StyleBoxFlat,
	color: Color,
	top_left: int,
	top_right: int,
	bottom_right: int,
	bottom_left: int
) -> void:
	box.bg_color = color
	box.anti_aliasing = true
	box.corner_radius_top_left = top_left
	box.corner_radius_top_right = top_right
	box.corner_radius_bottom_right = bottom_right
	box.corner_radius_bottom_left = bottom_left
