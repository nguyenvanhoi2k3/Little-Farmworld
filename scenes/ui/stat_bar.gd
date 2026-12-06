class_name StatBar
extends Control
## Thanh chỉ số ngang bo tròn có viền (Máu, No, Nước, Thể lực). Vẽ bằng _draw.
## Đổi giá trị thì phần màu trượt mượt tới giá trị mới; giảm thì có vệt trắng ở chỗ cũ,
## đứng yên một chút rồi vừa co theo vừa mờ dần. Giảm liên tục thì vệt đuổi theo.
## _process chỉ chạy khi đang trượt hoặc còn vệt trắng.

@export var max_value: float = 100.0

@export_group("Colors")
@export var fill_color: Color = Color(0.95, 0.55, 0.2)
@export var back_color: Color = Color(0.1, 0.07, 0.05, 0.9)
@export var border_color: Color = Color(0.84, 0.66, 0.4)
@export var ghost_color: Color = Color(1.0, 1.0, 1.0, 0.85)

@export_group("Shape")
@export_range(0, 12, 1) var border_width: int = 3
@export_range(0, 24, 1) var corner_radius: int = 9

@export_group("Animation")
## Thời gian phần màu trượt gần hết tới giá trị mới (giây).
@export var slide_duration: float = 0.25
## Vệt trắng đứng yên bao lâu trước khi co và mờ (giây).
@export var ghost_delay: float = 0.2
@export var ghost_fade_duration: float = 0.5

const SNAP_DISTANCE: float = 0.05

var _value: float = 0.0
var _target: float = 0.0
var _ghost_value: float = 0.0
var _ghost_alpha: float = 0.0
var _ghost_hold: float = 0.0
var _back_style: StyleBoxFlat
var _fill_style: StyleBoxFlat
var _ghost_style: StyleBoxFlat
var _border_style: StyleBoxFlat


func _ready() -> void:
	_build_styles()
	resized.connect(queue_redraw)
	set_process(false)


## Đặt giá trị. animate = false thì nhảy ngay, không hiệu ứng.
func set_value(value: float, animate: bool = true) -> void:
	var new_value: float = clampf(value, 0.0, max_value)
	if is_equal_approx(new_value, _target):
		return
	if not animate or not is_inside_tree():
		_target = new_value
		_value = new_value
		_ghost_alpha = 0.0
		_update_ghost_color()
		set_process(false)
		queue_redraw()
		return
	if new_value < _target:
		if not is_ghost_visible():
			_ghost_value = _value
			_ghost_hold = ghost_delay
		_ghost_alpha = 1.0
	_target = new_value
	set_process(true)


func get_value() -> float:
	return _target


func get_display_value() -> float:
	return _value


func get_ghost_value() -> float:
	return _ghost_value


func is_ghost_visible() -> bool:
	return _ghost_alpha > 0.0 and _ghost_value > _value + SNAP_DISTANCE


func _process(delta: float) -> void:
	var slide_blend: float = 1.0 - exp(-delta * 3.0 / maxf(slide_duration, 0.01))
	_value = lerpf(_value, _target, slide_blend)
	if absf(_value - _target) < SNAP_DISTANCE:
		_value = _target
	if _ghost_alpha > 0.0:
		if _ghost_hold > 0.0:
			_ghost_hold -= delta
		else:
			var ghost_blend: float = 1.0 - exp(-delta * 3.0 / maxf(ghost_fade_duration, 0.01))
			_ghost_value = lerpf(_ghost_value, _target, ghost_blend)
			_ghost_alpha = maxf(_ghost_alpha - delta / maxf(ghost_fade_duration, 0.01), 0.0)
		if _ghost_value <= _value + SNAP_DISTANCE:
			_ghost_alpha = 0.0
		_update_ghost_color()
	queue_redraw()
	if _value == _target and _ghost_alpha <= 0.0:
		set_process(false)


func _update_ghost_color() -> void:
	if _ghost_style != null:
		_ghost_style.bg_color = Color(ghost_color, ghost_color.a * _ghost_alpha)


func _build_styles() -> void:
	var inner_radius: int = maxi(corner_radius - border_width, 0)
	_back_style = _make_style(back_color, corner_radius)
	_fill_style = _make_style(fill_color, inner_radius)
	_ghost_style = _make_style(Color(ghost_color, 0.0), inner_radius)
	_border_style = _make_style(Color.TRANSPARENT, corner_radius)
	_border_style.draw_center = false
	_border_style.border_color = border_color
	_border_style.set_border_width_all(border_width)


func _make_style(color: Color, radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	return style


func _draw() -> void:
	if _back_style == null or max_value <= 0.0:
		return
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_style_box(_back_style, rect)
	var inner: Rect2 = rect.grow(-float(border_width))
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return
	if is_ghost_visible():
		var ghost_width: float = inner.size.x * _ghost_value / max_value
		draw_style_box(_ghost_style, Rect2(inner.position, Vector2(ghost_width, inner.size.y)))
	if _value > 0.0:
		var fill_width: float = inner.size.x * _value / max_value
		draw_style_box(_fill_style, Rect2(inner.position, Vector2(fill_width, inner.size.y)))
	draw_style_box(_border_style, rect)
