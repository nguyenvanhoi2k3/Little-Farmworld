extends GutTest

const PICKUP_SCENE: PackedScene = preload("res://scenes/objects/pickup.tscn")
const STEP: float = 1.0 / 60.0
const PLAYER_SPEED: float = 220.0

var _player: Node2D


func before_each() -> void:
	Inventory.clear()
	_player = Node2D.new()
	_player.add_to_group(&"player")
	add_child_autofree(_player)


func after_each() -> void:
	Inventory.give_starting_items()


func _make_resting_pickup(at: Vector2) -> Pickup:
	var pickup: Pickup = PICKUP_SCENE.instantiate() as Pickup
	pickup.setup(ItemDB.get_item(&"twig"), 1, Vector2.ZERO)
	add_child_autofree(pickup)
	pickup.global_position = at
	for i: int in 120:
		pickup._physics_process(STEP)
		if pickup.can_be_picked():
			break
	return pickup


## Người chơi đi ngang qua với tốc độ thường; trả về số giây tới khi vào túi (-1 nếu không vào).
func _walk_past(pickup: Pickup, lane_offset: float, seconds: float) -> float:
	_player.global_position = pickup.global_position + Vector2(-300.0, lane_offset)
	var elapsed: float = 0.0
	while elapsed < seconds:
		_player.global_position.x += PLAYER_SPEED * STEP
		pickup._physics_process(STEP)
		elapsed += STEP
		if pickup.is_queued_for_deletion():
			return elapsed
	return -1.0


func test_walking_past_within_magnet_radius_collects_item() -> void:
	var pickup: Pickup = _make_resting_pickup(Vector2(500.0, 500.0))
	var collected_after: float = _walk_past(pickup, pickup.magnet_radius * 0.8, 4.0)
	assert_gt(collected_after, 0.0, "Đi ngang trong tầm hút thì đồ phải vào túi, không rơi lại")
	assert_eq(Inventory.count(ItemDB.get_item(&"twig")), 1)


func test_magnet_never_overshoots_or_orbits() -> void:
	var pickup: Pickup = _make_resting_pickup(Vector2(500.0, 500.0))
	_player.global_position = pickup.global_position + Vector2(60.0, 0.0)
	var target: Vector2 = _player.global_position + pickup.player_target_offset
	var previous: float = pickup.global_position.distance_to(target)
	for i: int in 60:
		pickup._physics_process(STEP)
		if pickup.is_queued_for_deletion():
			break
		var distance: float = pickup.global_position.distance_to(target)
		assert_true(distance <= previous + 0.001, "Khoảng cách tới người chơi đứng yên chỉ giảm dần")
		previous = distance
	assert_true(pickup.is_queued_for_deletion(), "Người chơi đứng yên thì hút vào trong 1 giây")


func test_walking_past_outside_magnet_radius_leaves_item() -> void:
	var pickup: Pickup = _make_resting_pickup(Vector2(500.0, 500.0))
	var start: Vector2 = pickup.global_position
	var collected_after: float = _walk_past(pickup, pickup.magnet_radius * 2.0, 3.0)
	assert_eq(collected_after, -1.0)
	assert_eq(pickup.global_position, start, "Ngoài tầm hút thì đồ nằm yên")


func test_full_bag_does_not_pull_item() -> void:
	var twig: ItemData = ItemDB.get_item(&"twig")
	var stone: ItemData = ItemDB.get_item(&"stone")
	for index: int in Inventory.SLOT_COUNT:
		Inventory.set_slot(index, stone, stone.max_stack)
	var pickup: Pickup = _make_resting_pickup(Vector2(500.0, 500.0))
	var start: Vector2 = pickup.global_position
	_player.global_position = start + Vector2(60.0, 0.0)
	for i: int in 30:
		pickup._physics_process(STEP)
	assert_eq(pickup.global_position, start, "Túi đầy thì không hút")
	assert_eq(Inventory.count(twig), 0)


func test_dropped_item_waits_until_player_walks_away() -> void:
	var pickup: Pickup = _make_resting_pickup(Vector2(500.0, 500.0))
	pickup.require_player_to_leave()
	_player.global_position = pickup.global_position + Vector2(10.0, 0.0)
	for i: int in 60:
		pickup._physics_process(STEP)
	assert_false(pickup.is_queued_for_deletion(), "Đứng cạnh đồ vừa vứt thì không nhặt lại")
	assert_true(pickup.is_waiting_for_player_to_leave())
	_player.global_position = pickup.global_position + Vector2(pickup.magnet_radius * 2.0, 0.0)
	pickup._physics_process(STEP)
	assert_false(pickup.is_waiting_for_player_to_leave(), "Đi xa rồi thì hết chờ")
	_player.global_position = pickup.global_position + Vector2(30.0, 0.0)
	for i: int in 60:
		pickup._physics_process(STEP)
		if pickup.is_queued_for_deletion():
			break
	assert_true(pickup.is_queued_for_deletion(), "Quay lại gần thì nhặt bình thường")
