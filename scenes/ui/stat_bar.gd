class_name StatBar
extends Control
## Thanh chỉ số ngang bo tròn có viền (Đói, Thể lực). Vẽ bằng _draw, chỉ vẽ lại khi giá trị đổi.
## Đổi giá trị thì phần màu trượt mượt; giảm thì có vệt trắng ở chỗ cũ rồi mờ dần.
## Phần trên mức cap (không dùng được) hiện vạch sọc xám ở cuối thanh.

@export var max_value: float = 100.0

@export_group("Colors")
@export var fill_color: Color = Color(0.95, 0.55, 0.2)
@export var back_color: Color = Color(0.1, 0.07, 0.05, 0.9)
@export var border_color: Color = Color(0.84, 0.66, 0.4)
@export var ghost_color: Color = Color(1.0, 1.0, 1.0, 0.85)
@export var locked_color: Color = Color(0.3, 0.29, 0.28, 0.95)
@export var stripe_color: Color = Color(0.56, 0.55, 0.53, 0.95)

@export_group("Shape")
@export_range(0, 12, 1) var border_width: int = 3
@export_range(0, 24, 1) var corner_radius: int = 9
## Khoảng cách giữa hai vạch sọc (pixel).
@export_range(4.0, 32.0, 1.0) var stripe_spacing: float = 9.0
@export_range(1.0, 8.0, 0.5) var stripe_width: float = 3.0

@export_group("Animation")
## Thời gian phần màu trượt tới giá trị mới (giây).
@export var slide_duration: float = 0.25
## Vệt trắng đứng yên bao lâu trước khi mờ (giây).
@export var ghost_delay: float = 0.2
@export var ghost_fade_duration: float = 0.5

var _value: float = 0.0
var _target: float = 0.0
var _cap: float = 100.0
var _ghost_value: float = 0.0
var _ghost_alpha: float = 0.0
var _slide_tween: Tween
var _ghost_tween: Tween
var _back_style: StyleBoxFlat
var _fill_style: StyleBoxFlat
var _ghost_style: StyleBoxFlat
var _locked_style: StyleBoxFlat
var _border_style: StyleBoxFlat


func _init() -> void:
	_cap = max_value


func _ready() -> void:
	_build_styles()
	resized.connect(queue_redraw)


## Đặt giá trị và mức dùng được tối đa (cap). animate = false thì nhảy ngay, không hiệu ứng.
func set_values(value: float, cap: float, animate: bool = true) -> void:
	var new_cap: float = clampf(cap, 0.0, max_value)
	if not is_equal_approx(new_cap, _cap):
		_cap = new_cap
		queue_redraw()
	var new_value: float = clampf(value, 0.0, max_value)
	if is_equal_approx(new_value, _target):
		return
	var decreasing: bool = new_value < _target
	_target = new_value
	if _slide_tween != null:
		_slide_tween.kill()
	if not animate or not is_inside_tree():
		if _ghost_tween != null:
			_ghost_tween.kill()
		_set_ghost_alpha(0.0)
		_set_display_value(new_value)
		return
	if decreasing:
		_start_ghost()
	_slide_tween = create_tween()
	_slide_tween.tween_method(_set_display_value, _value, new_value, slide_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func get_value() -> float:
	return _target


func get_cap() -> float:
	return _cap


func is_ghost_visible() -> bool:
	return _ghost_alpha > 0.0 and _ghost_value > _value


func get_ghost_value() -> float:
	return _ghost_value


## Vệt trắng: lần giảm đầu đứng yên ghost_delay giây ở chỗ cũ, rồi vừa co về giá trị mới vừa mờ.
## Giảm tiếp khi vệt còn hiện thì vệt đuổi từ chỗ nó đang đứng tới giá trị mới (không quay về gốc).
func _start_ghost() -> void:
	var chasing: bool = is_ghost_visible()
	if not chasing:
		_ghost_value = _value
	_set_ghost_alpha(1.0)
	if _ghost_tween != null:
		_ghost_tween.kill()
	_ghost_tween = create_tween()
	if not chasing:
		_ghost_tween.tween_interval(ghost_delay)
	_ghost_tween.tween_method(_set_ghost_value, _ghost_value, _target, ghost_fade_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_ghost_tween.parallel().tween_method(_set_ghost_alpha, 1.0, 0.0, ghost_fade_duration)


func _set_ghost_value(value: float) -> void:
	_ghost_value = value
	queue_redraw()


func _set_display_value(value: float) -> void:
	_value = value
	queue_redraw()


func _set_ghost_alpha(alpha: float) -> void:
	_ghost_alpha = alpha
	if _ghost_style != null:
		_ghost_style.bg_color = Color(ghost_color, ghost_color.a * alpha)
	queue_redraw()


func _build_styles() -> void:
	var inner_radius: int = maxi(corner_radius - border_width, 0)
	_back_style = _make_style(back_color, corner_radius)
	_fill_style = _make_style(fill_color, inner_radius)
	_ghost_style = _make_style(Color(ghost_color, 0.0), inner_radius)
	_locked_style = _make_style(locked_color, inner_radius)
	_locked_style.corner_radius_top_left = 0
	_locked_style.corner_radius_bottom_left = 0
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
	if _cap < max_value:
		var lock_x: float = inner.position.x + inner.size.x * _cap / max_value
		var lock_rect: Rect2 = Rect2(lock_x, inner.position.y, inner.end.x - lock_x, inner.size.y)
		draw_style_box(_locked_style, lock_rect)
		_draw_stripes(lock_rect)
	if _value > 0.0:
		var fill_width: float = inner.size.x * _value / max_value
		draw_style_box(_fill_style, Rect2(inner.position, Vector2(fill_width, inner.size.y)))
	draw_style_box(_border_style, rect)


## Vạch sọc chéo "/" cắt gọn trong area (thụt vào một chút để không lòi ra góc bo).
func _draw_stripes(area: Rect2) -> void:
	var inset: float = stripe_width * 0.5 + 1.0
	var left: float = area.position.x + inset
	var right: float = area.end.x - maxf(inset, float(corner_radius) * 0.4)
	var top: float = area.position.y + inset
	var bottom: float = area.end.y - inset
	var height: float = bottom - top
	if right <= left or height <= 0.0:
		return
	var x: float = left - height
	while x < right:
		var t_start: float = maxf(0.0, (left - x) / height)
		var t_end: float = minf(1.0, (right - x) / height)
		if t_start < t_end:
			var from: Vector2 = Vector2(x + height * t_start, bottom - height * t_start)
			var to: Vector2 = Vector2(x + height * t_end, bottom - height * t_end)
			draw_line(from, to, stripe_color, stripe_width, true)
		x += stripe_spacing
