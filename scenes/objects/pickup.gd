class_name Pickup
extends Node2D
## Vật phẩm rơi trên đất. Bay vòng cung theo hướng ném, nảy 1–2 lần rồi nằm yên.
## Sau pickup_delay giây: người chơi vào trong magnet_radius thì vật bám theo, bay thẳng tới
## người chơi (nhanh dần, không vòng quanh) cho tới khi vào túi, kể cả khi người chơi đã đi xa.
## Túi đầy thì nằm lại trên đất và báo "Túi đầy".

const SCENE_PATH: String = "res://scenes/objects/pickup.tscn"
const FULL_NOTICE: String = "Túi đầy"

@export_group("Launch")
## Tốc độ bay ngang khi ném (pixel/giây).
@export var launch_speed: float = 140.0
## Tốc độ bật lên lúc ném (pixel/giây).
@export var launch_up_speed: float = 360.0
@export var gravity: float = 1400.0
## Phần vận tốc dọc giữ lại sau mỗi lần nảy (0–1).
@export_range(0.0, 1.0, 0.05) var bounce_damping: float = 0.4
## Tốc độ dọc tối thiểu để còn nảy tiếp.
@export var min_bounce_speed: float = 90.0
@export_range(0, 4, 1) var max_bounces: int = 2
## Ma sát trượt ngang khi chạm đất (pixel/giây²).
@export var ground_friction: float = 600.0

@export_group("Pickup")
## Thời gian sau khi rơi mới nhặt được (giây).
@export var pickup_delay: float = 0.4
## Người chơi vào trong bán kính này thì vật bắt đầu bám theo (pixel).
@export var magnet_radius: float = 80.0
@export var magnet_acceleration: float = 2400.0
@export var magnet_max_speed: float = 700.0
## Khoảng cách coi như chạm người chơi (pixel).
@export var collect_radius: float = 18.0
## Điểm hút tính từ gốc người chơi (gần thân thay vì chân).
@export var player_target_offset: Vector2 = Vector2(0.0, -16.0)

@export_group("Sound")
## Âm "pop" khi nhặt. Để trống thì không phát.
@export var pop_sound: AudioStream

var item: ItemData
var qty: int = 1

var _launch_dir: Vector2 = Vector2.ZERO
var _ground_velocity: Vector2 = Vector2.ZERO
var _height: float = 0.0
var _vertical_speed: float = 0.0
var _bounces: int = 0
var _age: float = 0.0
var _magnet_speed: float = 0.0
var _magnet_locked: bool = false
var _waiting_for_player_to_leave: bool = false
var _shadow_base_scale: Vector2 = Vector2.ONE

@onready var _visual: Node2D = $Visual
@onready var _icon: Sprite2D = $Visual/Icon
@onready var _qty_label: Label = $Visual/QtyLabel
@onready var _shadow: Node2D = $Shadow


## Tạo vật rơi ở at_position và ném theo launch_dir (Vector2.ZERO = rơi tại chỗ).
static func spawn(
	spawn_item: ItemData,
	spawn_qty: int,
	at_position: Vector2,
	launch_dir: Vector2 = Vector2.ZERO
) -> Pickup:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var parent: Node = tree.get_first_node_in_group(&"objects_root")
	if parent == null:
		parent = tree.current_scene
	var scene: PackedScene = load(SCENE_PATH) as PackedScene
	var pickup: Pickup = scene.instantiate() as Pickup
	pickup.setup(spawn_item, spawn_qty, launch_dir)
	parent.add_child(pickup)
	pickup.global_position = at_position
	pickup.reset_physics_interpolation()
	return pickup


func setup(new_item: ItemData, new_qty: int, launch_dir: Vector2) -> void:
	item = new_item
	qty = new_qty
	_launch_dir = launch_dir.limit_length(1.0)


func _ready() -> void:
	_shadow_base_scale = _shadow.scale
	_ground_velocity = _launch_dir * launch_speed
	_vertical_speed = launch_up_speed if not _launch_dir.is_zero_approx() else launch_up_speed * 0.5
	_refresh_visual()
	_update_height_visual()


func _physics_process(delta: float) -> void:
	_age += delta
	if _is_airborne():
		_update_flight(delta)
	else:
		_ground_velocity = _ground_velocity.move_toward(Vector2.ZERO, ground_friction * delta)
		position += _ground_velocity * delta
	_update_height_visual()
	if _age >= pickup_delay and not _is_airborne():
		_update_magnet(delta)


## Đồ người chơi vừa vứt: không hút về cho tới khi người chơi đi ra ngoài magnet_radius một lần.
func require_player_to_leave() -> void:
	_waiting_for_player_to_leave = true
	_magnet_locked = false
	_magnet_speed = 0.0


func is_waiting_for_player_to_leave() -> bool:
	return _waiting_for_player_to_leave


func is_resting() -> bool:
	return not _is_airborne() and _ground_velocity.is_zero_approx()


func can_be_picked() -> bool:
	return _age >= pickup_delay and not _is_airborne()


func _is_airborne() -> bool:
	return _height > 0.0 or _vertical_speed > 0.0


func _update_flight(delta: float) -> void:
	position += _ground_velocity * delta
	_vertical_speed -= gravity * delta
	_height += _vertical_speed * delta
	if _height > 0.0:
		return
	_height = 0.0
	var impact_speed: float = -_vertical_speed
	if _bounces < max_bounces and impact_speed * bounce_damping >= min_bounce_speed:
		_bounces += 1
		_vertical_speed = impact_speed * bounce_damping
		_ground_velocity *= 0.6
	else:
		_vertical_speed = 0.0


func _update_magnet(delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null:
		return
	var target: Vector2 = player.global_position + player_target_offset
	var distance: float = global_position.distance_to(target)
	if _waiting_for_player_to_leave:
		if distance > magnet_radius:
			_waiting_for_player_to_leave = false
		return
	if distance <= collect_radius:
		_try_collect(player)
		return
	if not _magnet_locked:
		if distance > magnet_radius or not Inventory.can_add(item):
			return
		_magnet_locked = true
	_magnet_speed = minf(_magnet_speed + magnet_acceleration * delta, magnet_max_speed)
	global_position = global_position.move_toward(target, _magnet_speed * delta)
	if global_position.distance_to(target) <= collect_radius:
		_try_collect(player)


func is_magnet_locked() -> bool:
	return _magnet_locked


func _try_collect(player: Node2D) -> void:
	var leftover: int = Inventory.add(item, qty)
	if leftover < qty:
		_play_pop()
	if leftover <= 0:
		queue_free()
		return
	qty = leftover
	require_player_to_leave()
	_refresh_visual()
	if player.has_method(&"show_notice"):
		player.call(&"show_notice", FULL_NOTICE)


func _play_pop() -> void:
	if pop_sound == null:
		return
	var player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	player.stream = pop_sound
	player.global_position = global_position
	player.finished.connect(player.queue_free)
	get_parent().add_child(player)
	player.play()


func _refresh_visual() -> void:
	if item != null:
		_icon.texture = item.icon
	_qty_label.text = str(qty)
	_qty_label.visible = qty > 1


func _update_height_visual() -> void:
	_visual.position.y = -_height
	var shrink: float = clampf(1.0 - _height / 160.0, 0.5, 1.0)
	_shadow.scale = _shadow_base_scale * shrink
