extends GutTest

const NODE_SCENE: PackedScene = preload("res://scenes/objects/resource_node.tscn")
const BUSH_VISUAL: PackedScene = preload("res://scenes/objects/resources/berry_bush.tscn")


func before_each() -> void:
	PlayerStats.reset()


func after_all() -> void:
	PlayerStats.reset()


func _make_food(hunger_restore: int, stamina_restore: int, sick_chance: float = 0.0) -> ItemData:
	var item: ItemData = ItemData.new()
	item.id = &"test_food"
	item.category = ItemData.Category.FOOD
	item.hunger_restore = hunger_restore
	item.stamina_restore = stamina_restore
	item.sick_chance = sick_chance
	return item


func test_hunger_drops_by_one_each_tick() -> void:
	PlayerStats.set_values(50.0, 100.0)
	GameClock.time_ticked.emit(6, 10)
	assert_almost_eq(PlayerStats.hunger, 49.0, 0.001)
	GameClock.time_ticked.emit(6, 20)
	assert_almost_eq(PlayerStats.hunger, 48.0, 0.001)


func test_hunger_never_below_zero() -> void:
	PlayerStats.set_values(0.5, 100.0)
	GameClock.time_ticked.emit(6, 10)
	GameClock.time_ticked.emit(6, 20)
	assert_eq(PlayerStats.hunger, 0.0)


func test_eat_adds_and_caps_at_100() -> void:
	PlayerStats.set_values(50.0, 40.0)
	PlayerStats.eat(_make_food(8, 5))
	assert_almost_eq(PlayerStats.hunger, 58.0, 0.001)
	assert_almost_eq(PlayerStats.stamina, 45.0, 0.001)
	PlayerStats.set_values(97.0, 98.0)
	PlayerStats.eat(_make_food(8, 5))
	assert_eq(PlayerStats.hunger, 100.0, "No không vượt 100")
	assert_eq(PlayerStats.stamina, 100.0, "Thể lực không vượt 100")


func test_eat_stamina_not_above_max_stamina_when_hungry() -> void:
	PlayerStats.set_values(10.0, 58.0)
	PlayerStats.eat(_make_food(2, 10))
	assert_eq(PlayerStats.get_max_stamina(), 60.0)
	assert_eq(PlayerStats.stamina, 60.0, "Vẫn đói nên không vượt mức tối đa 60")


func test_hungry_caps_max_stamina_and_clamps_current() -> void:
	PlayerStats.set_values(30.0, 90.0)
	assert_eq(PlayerStats.get_max_stamina(), 100.0)
	watch_signals(PlayerStats)
	PlayerStats.set_values(24.0, 90.0)
	assert_eq(PlayerStats.get_max_stamina(), 60.0, "Đói dưới 25 thì thể lực tối đa là 60")
	assert_eq(PlayerStats.stamina, 60.0, "Thể lực hiện tại bị kẹp xuống theo")
	assert_signal_emitted(PlayerStats, "became_hungry")


func test_hunger_decay_crossing_threshold_clamps_stamina() -> void:
	PlayerStats.set_values(25.0, 80.0)
	GameClock.time_ticked.emit(6, 10)
	assert_eq(PlayerStats.get_max_stamina(), 60.0)
	assert_eq(PlayerStats.stamina, 60.0)


func test_can_spend_false_when_not_enough() -> void:
	PlayerStats.set_values(100.0, 2.0)
	assert_true(PlayerStats.can_spend(2.0))
	assert_false(PlayerStats.can_spend(3.0))


func test_spend_never_negative() -> void:
	PlayerStats.set_values(100.0, 2.0)
	watch_signals(PlayerStats)
	assert_false(PlayerStats.spend(3.0), "Không đủ thì không trừ")
	assert_eq(PlayerStats.stamina, 2.0)
	assert_signal_emitted(PlayerStats, "exhausted")
	assert_true(PlayerStats.spend(2.0))
	assert_eq(PlayerStats.stamina, 0.0)


func test_stamina_spent_signal_spends() -> void:
	EventBus.stamina_spent.emit(5)
	assert_eq(PlayerStats.stamina, 95.0)


func test_exhausted_until_stamina_rises() -> void:
	PlayerStats.set_values(100.0, 1.0)
	PlayerStats.spend(1.0)
	assert_true(PlayerStats.is_exhausted())
	PlayerStats.eat(_make_food(0, 5))
	assert_false(PlayerStats.is_exhausted(), "Có lại thể lực thì hết kiệt sức")


func test_speed_multiplier_when_starving() -> void:
	PlayerStats.set_values(1.0, 50.0)
	assert_eq(PlayerStats.get_speed_multiplier(), 1.0)
	watch_signals(PlayerStats)
	PlayerStats.set_values(0.0, 50.0)
	assert_almost_eq(PlayerStats.get_speed_multiplier(), 0.7, 0.001)
	assert_signal_emitted(PlayerStats, "became_starving")


func test_sick_chance_one_always_sick() -> void:
	for i: int in 20:
		PlayerStats.reset()
		watch_signals(PlayerStats)
		PlayerStats.eat(_make_food(5, 0, 1.0))
		assert_signal_emitted(PlayerStats, "got_sick")
		assert_true(PlayerStats.is_sick())
		assert_eq(PlayerStats.stamina, 80.0, "Đau bụng trừ 20 thể lực")


func test_sick_chance_zero_never_sick() -> void:
	watch_signals(PlayerStats)
	for i: int in 50:
		PlayerStats.eat(_make_food(1, 0, 0.0))
	assert_signal_not_emitted(PlayerStats, "got_sick")
	assert_false(PlayerStats.is_sick())


func test_sickness_ends_after_duration() -> void:
	PlayerStats.eat(_make_food(5, 0, 1.0))
	watch_signals(PlayerStats)
	for i: int in 5:
		GameClock.time_ticked.emit(7, i * 10)
	assert_true(PlayerStats.is_sick(), "50 phút: vẫn còn đau bụng")
	GameClock.time_ticked.emit(8, 0)
	assert_false(PlayerStats.is_sick(), "60 phút: hết đau bụng")
	assert_signal_emitted_with_parameters(PlayerStats, "sick_changed", [false])


func test_apply_overnight() -> void:
	PlayerStats.set_values(50.0, 10.0)
	PlayerStats.apply_overnight(30.0, true)
	assert_eq(PlayerStats.hunger, 20.0)
	assert_eq(PlayerStats.stamina, 60.0, "Hồi đầy theo mức tối đa khi đói")
	PlayerStats.apply_overnight(30.0, false)
	assert_eq(PlayerStats.hunger, 0.0)
	assert_eq(PlayerStats.stamina, 60.0)


func test_dict_round_trip() -> void:
	PlayerStats.set_values(42.5, 33.25)
	PlayerStats.eat(_make_food(0, 0, 1.0))
	var saved: Dictionary = PlayerStats.to_dict()
	var hunger: float = PlayerStats.hunger
	var stamina: float = PlayerStats.stamina
	var sick_left: float = PlayerStats.get_sick_minutes_left()
	PlayerStats.reset()
	PlayerStats.from_dict(saved)
	assert_eq(PlayerStats.hunger, hunger)
	assert_eq(PlayerStats.stamina, stamina)
	assert_eq(PlayerStats.get_sick_minutes_left(), sick_left)
	assert_eq(PlayerStats.to_dict(), saved)


func test_hit_without_stamina_does_not_reduce_hits_left() -> void:
	var data: ResourceNodeData = ResourceNodeData.new()
	data.id = &"test_bush"
	data.required_tool = ResourceNodeData.Tool.HAND
	data.hits_to_harvest = 3
	data.stamina_cost = 3
	data.visual_scene = BUSH_VISUAL
	var node: ResourceNode = NODE_SCENE.instantiate() as ResourceNode
	node.setup(data, &"test_node")
	node.spawn_pickups = false
	add_child_autofree(node)
	PlayerStats.set_values(100.0, 2.0)
	assert_eq(node.try_hit(ResourceNodeData.Tool.HAND, Vector2.ZERO), ResourceNode.HitResult.TOO_TIRED)
	assert_eq(node.hits_left, 3, "Hết thể lực thì không đánh được")
	assert_eq(PlayerStats.stamina, 2.0, "Không tốn thể lực")
	PlayerStats.set_values(100.0, 3.0)
	assert_eq(node.try_hit(ResourceNodeData.Tool.HAND, Vector2.ZERO), ResourceNode.HitResult.HIT)
	assert_eq(node.hits_left, 2)
	assert_eq(PlayerStats.stamina, 0.0)
