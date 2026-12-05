extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://scenes/actors/player.tscn")
const DELTA: float = 1.0 / 60.0
const MAX_SPEED: float = 220.0
const ACCELERATION: float = 2800.0
const FRICTION: float = 3200.0


func _step(current: Vector2, input_direction: Vector2) -> Vector2:
	return Player.compute_velocity(
		current,
		input_direction,
		MAX_SPEED,
		ACCELERATION,
		FRICTION,
		DELTA
	)


func _simulate(start: Vector2, input_direction: Vector2, frames: int) -> Vector2:
	var velocity: Vector2 = start
	for i: int in frames:
		velocity = _step(velocity, input_direction)
	return velocity


func test_diagonal_never_exceeds_max_speed() -> void:
	var velocity: Vector2 = Vector2.ZERO
	var fastest: float = 0.0
	for i: int in 120:
		velocity = _step(velocity, Vector2(1.0, 1.0))
		fastest = maxf(fastest, velocity.length())
	assert_almost_eq(velocity.length(), MAX_SPEED, 0.01, "Đi chéo đạt đúng max_speed")
	assert_true(fastest <= MAX_SPEED + 0.01, "Đi chéo không lúc nào vượt max_speed")


func test_diagonal_splits_speed_evenly() -> void:
	var velocity: Vector2 = _simulate(Vector2.ZERO, Vector2(1.0, -1.0), 120)
	var expected: float = MAX_SPEED / sqrt(2.0)
	assert_almost_eq(velocity.x, expected, 0.01)
	assert_almost_eq(velocity.y, -expected, 0.01)


func test_reaches_max_speed_within_a_tenth_of_a_second() -> void:
	var velocity: Vector2 = _simulate(Vector2.ZERO, Vector2.RIGHT, 6)
	assert_almost_eq(velocity.length(), MAX_SPEED, 0.01)


func test_release_input_stops_to_zero() -> void:
	var velocity: Vector2 = _simulate(Vector2(MAX_SPEED, 0.0), Vector2.ZERO, 6)
	assert_eq(velocity, Vector2.ZERO, "Thả phím thì velocity về 0")


func test_release_after_diagonal_stops_to_zero() -> void:
	var moving: Vector2 = _simulate(Vector2.ZERO, Vector2(-1.0, 1.0), 60)
	var velocity: Vector2 = _simulate(moving, Vector2.ZERO, 6)
	assert_eq(velocity, Vector2.ZERO)


func test_partial_analog_input_keeps_partial_speed() -> void:
	var velocity: Vector2 = _simulate(Vector2.ZERO, Vector2(0.5, 0.0), 60)
	assert_almost_eq(velocity.length(), MAX_SPEED * 0.5, 0.01)


func test_pick_nearest_returns_closest_node() -> void:
	var far_node: Node2D = add_child_autofree(Node2D.new())
	var near_node: Node2D = add_child_autofree(Node2D.new())
	far_node.global_position = Vector2(100.0, 0.0)
	near_node.global_position = Vector2(10.0, 5.0)
	var candidates: Array[Node2D] = [far_node, near_node]
	assert_eq(Player.pick_nearest(Vector2.ZERO, candidates), near_node)


func test_pick_nearest_of_empty_list_is_null() -> void:
	var candidates: Array[Node2D] = []
	assert_null(Player.pick_nearest(Vector2.ZERO, candidates))


func test_player_scene_defaults() -> void:
	var player: Player = add_child_autofree(PLAYER_SCENE.instantiate())
	assert_eq(player.facing, Vector2.DOWN, "Mặc định nhìn xuống")
	assert_null(player.get_interact_target(), "Chưa có vật tương tác nào")
	assert_eq(player.collision_layer, 2, "Player nằm ở layer player")
	assert_eq(player.collision_mask, 1 | 4 | 8 | 16, "Mask: world, resource, structure, water")
