class_name Player
extends CharacterBody2D
## Nhân vật người chơi: di chuyển 8 hướng, hướng nhìn, vùng tương tác
## và các chuyển động "sống" (nhún, thở, nghiêng) của node Visual.

@export_group("Movement")
## Tốc độ tối đa (pixel/giây).
@export var max_speed: float = 220.0
## Gia tốc khi giữ phím (pixel/giây²). Càng lớn càng nhanh đạt tốc độ tối đa.
@export var acceleration: float = 2800.0
## Giảm tốc khi thả phím (pixel/giây²). Càng lớn càng dừng gấp.
@export var friction: float = 3200.0

@export_group("Facing")
## Tốc độ mũi chỉ hướng xoay theo hướng nhìn. Càng lớn càng xoay nhanh.
@export var turn_speed: float = 16.0

@export_group("Interaction")
## Khoảng cách từ tâm thân tới tâm vùng tương tác (pixel).
@export var interact_distance: float = 40.0

@export_group("Feel")
## Quãng đường cho một nhịp nhún khi đi (pixel). Nhỏ hơn = nhún dồn dập hơn.
@export_range(8.0, 200.0, 1.0) var step_length: float = 56.0
## Biên độ nhún khi đi (0.035 = co giãn 3,5%).
@export_range(0.0, 0.1, 0.005) var walk_bob_amount: float = 0.035
## Biên độ thở khi đứng yên (0.015 = 1,5%).
@export_range(0.0, 0.05, 0.005) var breath_amount: float = 0.015
## Thời gian một nhịp thở (giây).
@export_range(0.5, 6.0, 0.1) var breath_period: float = 2.6
## Góc nghiêng tối đa khi đổi hướng đột ngột (độ).
@export_range(0.0, 20.0, 0.5) var max_lean_degrees: float = 6.0
## Tốc độ nghiêng và trở về thẳng. Càng lớn càng nhanh.
@export var lean_response: float = 14.0

@export_group("Notice")
## Khoảng cách tối thiểu giữa hai lần hiện thông báo trên đầu (giây).
@export var notice_cooldown: float = 1.0
## Thời gian thông báo bay lên rồi mờ (giây).
@export var notice_duration: float = 1.0
## Độ cao thông báo so với chân nhân vật (pixel).
@export var notice_height: float = 72.0
@export var notice_color: Color = Color(1.0, 0.93, 0.8)

@export_group("Eat")
## Tổng thời gian hiệu ứng ăn: món hiện lên, vào miệng, nhai (giây).
@export var eat_duration: float = 0.6
## Độ cao món ăn hiện trên đầu (pixel).
@export var eat_icon_height: float = 84.0
@export var eat_text_color: Color = Color(0.6, 0.92, 0.5)
## Âm thanh khi ăn. Để trống thì không phát.
@export var eat_sound: AudioStream

@export_group("Camera")
@export var camera_limit_left: int = -10000000
@export var camera_limit_top: int = -10000000
@export var camera_limit_right: int = 10000000
@export var camera_limit_bottom: int = 10000000

@export_group("Debug")
## Vẽ vùng tương tác và hướng nhìn để kiểm tra.
@export var show_debug: bool = false:
	set(value):
		show_debug = value
		queue_redraw()

var facing: Vector2 = Vector2.DOWN

var _step_phase: float = 0.0
var _breath_phase: float = 0.0
var _lean: float = 0.0
var _previous_velocity: Vector2 = Vector2.ZERO
var _last_notice_msec: int = -100000
var _chew_tween: Tween

@onready var _visual: Node2D = $Visual
@onready var _body: Node2D = $Visual/Body
@onready var _pointer: Node2D = $Visual/Pointer
@onready var _interact_zone: Area2D = $InteractZone
@onready var _interact_shape: CollisionShape2D = $InteractZone/CollisionShape2D
@onready var _camera: Camera2D = $Camera2D


## Tính velocity mới từ velocity hiện tại và hướng input.
## Hàm thuần (không đọc trạng thái node) để test được.
static func compute_velocity(
	current: Vector2,
	input_direction: Vector2,
	speed: float,
	accel: float,
	decel: float,
	delta: float
) -> Vector2:
	var direction: Vector2 = input_direction.limit_length(1.0)
	if direction.is_zero_approx():
		return current.move_toward(Vector2.ZERO, decel * delta)
	return current.move_toward(direction * speed, accel * delta)


## Trả về node gần origin nhất trong danh sách, hoặc null nếu danh sách rỗng.
static func pick_nearest(origin: Vector2, candidates: Array[Node2D]) -> Node2D:
	var nearest: Node2D = null
	var nearest_distance: float = INF
	for candidate: Node2D in candidates:
		var distance: float = origin.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest


func _ready() -> void:
	EventBus.item_consumed.connect(play_eat_effect)
	_pointer.rotation = facing.angle()
	_update_interact_zone()
	_apply_camera_limits()


func _physics_process(delta: float) -> void:
	var input_direction: Vector2 = Vector2.ZERO
	if not Inventory.is_bag_open():
		input_direction = Input.get_vector(
			&"move_left",
			&"move_right",
			&"move_up",
			&"move_down"
		)
	if not input_direction.is_zero_approx():
		facing = input_direction.normalized()

	velocity = compute_velocity(
		velocity,
		input_direction,
		max_speed,
		acceleration,
		friction,
		delta
	)
	move_and_slide()

	_update_interact_zone()
	_update_visual(delta)
	if show_debug:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"use_item") and not Inventory.is_bag_open():
		var item: ItemData = Inventory.get_selected_item()
		if item != null and item.is_food():
			var mouse_anchor: Rect2 = Rect2(get_viewport().get_mouse_position(), Vector2.ZERO)
			EventBus.item_menu_requested.emit(Inventory.selected_hotbar_index, mouse_anchor)
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not show_debug or not is_node_ready():
		return
	var circle: CircleShape2D = _interact_shape.shape as CircleShape2D
	if circle == null:
		return
	var zone_center: Vector2 = _interact_zone.position
	draw_line(_body.position, zone_center, Color(1.0, 0.85, 0.2, 0.9), 2.0, true)
	draw_circle(zone_center, circle.radius, Color(1.0, 0.85, 0.2, 0.25), true, -1.0, true)
	draw_arc(zone_center, circle.radius, 0.0, TAU, 32, Color(1.0, 0.85, 0.2, 0.9), 2.0, true)


## Vật gần nhất trong vùng tương tác (chỉ dò layer interact), hoặc null.
func get_interact_target() -> Node2D:
	var candidates: Array[Node2D] = []
	for body: Node2D in _interact_zone.get_overlapping_bodies():
		candidates.append(body)
	for area: Area2D in _interact_zone.get_overlapping_areas():
		candidates.append(area)
	return pick_nearest(_interact_zone.global_position, candidates)


## Hiện chữ ngắn trên đầu nhân vật, bay lên rồi mờ. Bỏ qua nếu vừa hiện chưa đủ notice_cooldown.
func show_notice(text: String) -> bool:
	var now: int = Time.get_ticks_msec()
	if now - _last_notice_msec < int(notice_cooldown * 1000.0):
		return false
	_last_notice_msec = now
	_spawn_floating_text(text, notice_color, notice_height)
	return true


## Hiệu ứng ăn: món ăn hiện trên đầu rồi thu nhỏ vào miệng, thân nhai nhóp nhép,
## chữ "+8 no, +5 thể lực" bay lên.
func play_eat_effect(item: ItemData) -> void:
	if item == null:
		return
	var food: Sprite2D = Sprite2D.new()
	food.texture = item.icon
	food.z_index = 100
	food.position = Vector2(0.0, -eat_icon_height)
	food.scale = Vector2.ONE * 0.2
	add_child(food)
	var mouth: Vector2 = _body.position
	var food_tween: Tween = food.create_tween()
	food_tween.tween_property(food, "scale", Vector2.ONE * 0.65, eat_duration * 0.3)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	food_tween.tween_interval(eat_duration * 0.15)
	food_tween.tween_property(food, "position", mouth, eat_duration * 0.35)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	food_tween.parallel().tween_property(food, "scale", Vector2.ONE * 0.1, eat_duration * 0.35)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	food_tween.tween_callback(food.queue_free)
	food_tween.tween_callback(_chew)
	var text: String = item.get_food_text()
	if text.is_empty():
		text = "Ăn %s" % item.display_name
	_spawn_floating_text(text, eat_text_color, notice_height + 24.0)
	if eat_sound != null:
		var sound: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		sound.stream = eat_sound
		sound.finished.connect(sound.queue_free)
		add_child(sound)
		sound.play()


func _chew() -> void:
	if _chew_tween != null:
		_chew_tween.kill()
	_body.scale = Vector2.ONE
	_chew_tween = create_tween()
	var step: float = eat_duration * 0.12
	for i: int in 2:
		_chew_tween.tween_property(_body, "scale", Vector2(1.12, 0.9), step)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_chew_tween.tween_property(_body, "scale", Vector2.ONE, step)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _spawn_floating_text(text: String, color: Color, height: float) -> void:
	var label: Label = Label.new()
	label.text = text
	label.z_index = 100
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 20)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0.15, 0.1, 0.06))
	label.add_theme_constant_override(&"outline_size", 6)
	add_child(label)
	label.reset_size()
	label.position = Vector2(-label.size.x * 0.5, -height)
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 28.0, notice_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, notice_duration * 0.5)\
		.set_delay(notice_duration * 0.5)
	tween.chain().tween_callback(label.queue_free)


## Đặt nhân vật tới vị trí mới ngay lập tức (không nội suy, camera không trượt theo).
func teleport(target: Vector2) -> void:
	global_position = target
	velocity = Vector2.ZERO
	_previous_velocity = Vector2.ZERO
	reset_physics_interpolation()
	if is_node_ready():
		_camera.reset_smoothing()


## Giới hạn camera trong một vùng thế giới (thường là kích thước bản đồ).
func set_camera_bounds(bounds: Rect2) -> void:
	camera_limit_left = floori(bounds.position.x)
	camera_limit_top = floori(bounds.position.y)
	camera_limit_right = ceili(bounds.end.x)
	camera_limit_bottom = ceili(bounds.end.y)
	if is_node_ready():
		_apply_camera_limits()
		_camera.reset_smoothing()


func _update_interact_zone() -> void:
	_interact_zone.position = _body.position + facing * interact_distance


func _update_visual(delta: float) -> void:
	var real_velocity: Vector2 = get_real_velocity()
	var speed: float = real_velocity.length()
	var speed_ratio: float = 0.0
	if max_speed > 0.0:
		speed_ratio = clampf(speed / max_speed, 0.0, 1.0)

	_step_phase = fposmod(_step_phase + speed / step_length * delta, 1.0)
	_breath_phase = fposmod(_breath_phase + delta / breath_period, 1.0)
	var walk_wave: float = sin(_step_phase * TAU) * walk_bob_amount
	var breath_wave: float = sin(_breath_phase * TAU) * breath_amount
	var wave: float = lerpf(breath_wave, walk_wave, speed_ratio)
	_visual.scale = Vector2(1.0 - wave * 0.5, 1.0 + wave)

	var frame_acceleration: Vector2 = (real_velocity - _previous_velocity) / delta
	_previous_velocity = real_velocity
	var lean_ratio: float = 0.0
	if acceleration > 0.0:
		lean_ratio = clampf(frame_acceleration.x / acceleration, -1.0, 1.0)
	var target_lean: float = deg_to_rad(max_lean_degrees) * lean_ratio
	_lean = lerpf(_lean, target_lean, 1.0 - exp(-lean_response * delta))
	_visual.rotation = _lean

	_pointer.rotation = lerp_angle(
		_pointer.rotation,
		facing.angle(),
		1.0 - exp(-turn_speed * delta)
	)


func _apply_camera_limits() -> void:
	_camera.limit_left = camera_limit_left
	_camera.limit_top = camera_limit_top
	_camera.limit_right = camera_limit_right
	_camera.limit_bottom = camera_limit_bottom
