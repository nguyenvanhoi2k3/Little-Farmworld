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
	_pointer.rotation = facing.angle()
	_update_interact_zone()
	_apply_camera_limits()


func _physics_process(delta: float) -> void:
	var input_direction: Vector2 = Input.get_vector(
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
