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


func _tick(times: int = 1) -> void:
	for i: int in times:
		GameClock.time_ticked.emit(7, (i % 6) * 10)


func test_hunger_and_thirst_decay_each_tick() -> void:
	PlayerStats.set_values(100.0, 50.0, 50.0, 100.0)
	_tick()
	assert_almost_eq(PlayerStats.hunger, 49.0, 0.001, "No giảm 1 mỗi 10 phút")
	assert_almost_eq(PlayerStats.thirst, 48.0, 0.001, "Nước giảm 2 mỗi 10 phút")


func test_hunger_and_thirst_never_below_zero() -> void:
	PlayerStats.set_values(100.0, 0.5, 1.0, 100.0)
	_tick(3)
	assert_eq(PlayerStats.hunger, 0.0)
	assert_eq(PlayerStats.thirst, 0.0)


func test_starving_and_dehydrated_lose_health() -> void:
	PlayerStats.set_values(100.0, 0.0, 50.0, 100.0)
	watch_signals(PlayerStats)
	_tick()
	assert_almost_eq(PlayerStats.health, 98.0, 0.001, "Đói lả mất 2 máu")
	assert_signal_emitted(PlayerStats, "damaged")
	PlayerStats.set_values(100.0, 50.0, 0.0, 100.0)
	_tick()
	assert_almost_eq(PlayerStats.health, 96.0, 0.001, "Mất nước mất 4 máu")


func test_health_regens_when_fed_and_hydrated() -> void:
	PlayerStats.set_values(50.0, 80.0, 80.0, 100.0)
	_tick()
	assert_almost_eq(PlayerStats.health, 51.0, 0.001)
	PlayerStats.set_values(50.0, 5.0, 5.0, 100.0)
	_tick()
	assert_almost_eq(PlayerStats.health, 51.0, 0.001, "Còn chút no và nước là máu vẫn hồi")


func test_health_depleted_emitted_once() -> void:
	PlayerStats.set_values(1.0, 0.0, 0.0, 100.0)
	watch_signals(PlayerStats)
	_tick(3)
	assert_eq(PlayerStats.health, 0.0)
	assert_signal_emit_count(PlayerStats, "health_depleted", 1)


func test_take_damage_and_heal() -> void:
	watch_signals(PlayerStats)
	PlayerStats.take_damage(30.0)
	assert_eq(PlayerStats.health, 70.0)
	assert_signal_emitted_with_parameters(PlayerStats, "damaged", [30.0])
	PlayerStats.heal(50.0)
	assert_eq(PlayerStats.health, 100.0, "Máu không vượt 100")


func test_eat_adds_and_caps_at_100() -> void:
	PlayerStats.set_values(100.0, 50.0, 100.0, 40.0)
	PlayerStats.eat(_make_food(8, 5))
	assert_almost_eq(PlayerStats.hunger, 58.0, 0.001)
	assert_almost_eq(PlayerStats.stamina, 45.0, 0.001)
	PlayerStats.set_values(100.0, 97.0, 100.0, 98.0)
	PlayerStats.eat(_make_food(8, 5))
	assert_eq(PlayerStats.hunger, 100.0)
	assert_eq(PlayerStats.stamina, 100.0)


func test_eat_several_at_once() -> void:
	PlayerStats.set_values(100.0, 50.0, 100.0, 40.0)
	PlayerStats.eat(_make_food(8, 5), 3)
	assert_almost_eq(PlayerStats.hunger, 74.0, 0.001)
	assert_almost_eq(PlayerStats.stamina, 55.0, 0.001)


func test_portions_to_fill() -> void:
	PlayerStats.set_values(100.0, 70.0, 100.0, 100.0)
	assert_eq(PlayerStats.portions_to_fill(_make_food(8, 0)), 4, "Cần 30 no: 4 món 8 no")
	PlayerStats.set_values(100.0, 100.0, 100.0, 100.0)
	assert_eq(PlayerStats.portions_to_fill(_make_food(8, 0)), 1, "No đầy vẫn ăn được 1 món")


func test_drink_adds_thirst() -> void:
	PlayerStats.set_values(100.0, 100.0, 10.0, 100.0)
	PlayerStats.drink(25.0)
	assert_eq(PlayerStats.thirst, 35.0)
	PlayerStats.drink(100.0)
	assert_eq(PlayerStats.thirst, 100.0)


func test_statuses_follow_thresholds() -> void:
	watch_signals(PlayerStats)
	PlayerStats.set_values(20.0, 20.0, 20.0, 100.0)
	assert_true(PlayerStats.has_status(PlayerStats.Status.HUNGRY))
	assert_true(PlayerStats.has_status(PlayerStats.Status.THIRSTY))
	assert_true(PlayerStats.has_status(PlayerStats.Status.WOUNDED))
	assert_signal_emit_count(PlayerStats, "status_changed", 3, "Mỗi trạng thái mới phát một lần")
	PlayerStats.set_values(20.0, 0.0, 0.0, 100.0)
	assert_false(PlayerStats.has_status(PlayerStats.Status.HUNGRY), "Đói lả thay cho Đói")
	assert_true(PlayerStats.has_status(PlayerStats.Status.STARVING))
	assert_true(PlayerStats.has_status(PlayerStats.Status.DEHYDRATED))
	assert_eq(PlayerStats.get_active_statuses().size(), 3)


func test_stamina_regens_after_delay() -> void:
	PlayerStats.set_values(100.0, 100.0, 100.0, 50.0)
	PlayerStats.spend(10.0)
	PlayerStats.update_stamina(0.5)
	assert_eq(PlayerStats.stamina, 40.0, "Chưa hết thời gian chờ thì chưa hồi")
	PlayerStats.update_stamina(1.5)
	assert_almost_eq(PlayerStats.stamina, 50.0, 0.001, "Hồi 10 mỗi giây sau 1 giây chờ")


func test_hungry_regens_stamina_slower() -> void:
	PlayerStats.set_values(100.0, 20.0, 100.0, 50.0)
	PlayerStats.update_stamina(1.0)
	assert_almost_eq(PlayerStats.stamina, 55.0, 0.001)


func test_can_spend_false_when_not_enough() -> void:
	PlayerStats.set_values(100.0, 100.0, 100.0, 2.0)
	assert_true(PlayerStats.can_spend(2.0))
	assert_false(PlayerStats.can_spend(3.0))


func test_spend_never_negative_and_exhausts() -> void:
	PlayerStats.set_values(100.0, 100.0, 100.0, 2.0)
	assert_false(PlayerStats.spend(3.0), "Không đủ thì không trừ")
	assert_eq(PlayerStats.stamina, 2.0)
	assert_true(PlayerStats.spend(2.0))
	assert_eq(PlayerStats.stamina, 0.0)
	assert_true(PlayerStats.has_status(PlayerStats.Status.EXHAUSTED))


func test_exhausted_until_recover_threshold() -> void:
	PlayerStats.set_values(100.0, 100.0, 100.0, 1.0)
	PlayerStats.spend(1.0)
	PlayerStats.set_values(100.0, 100.0, 100.0, 15.0)
	assert_true(PlayerStats.is_exhausted(), "Dưới 20 vẫn kiệt sức")
	assert_false(PlayerStats.can_spend(1.0))
	assert_false(PlayerStats.can_sprint())
	PlayerStats.set_values(100.0, 100.0, 100.0, 20.0)
	assert_false(PlayerStats.is_exhausted())
	assert_true(PlayerStats.can_spend(1.0))


func test_sprint_costs_stamina_and_stops_at_zero() -> void:
	PlayerStats.set_sprinting(true)
	assert_true(PlayerStats.is_sprinting())
	PlayerStats.update_stamina(1.0)
	assert_almost_eq(PlayerStats.stamina, 88.0, 0.001, "Chạy tốn 12 mỗi giây")
	PlayerStats.update_stamina(10.0)
	assert_eq(PlayerStats.stamina, 0.0)
	assert_false(PlayerStats.is_sprinting(), "Hết thể lực thì dừng chạy")


func test_cannot_sprint_when_thirsty() -> void:
	PlayerStats.set_values(100.0, 100.0, 20.0, 100.0)
	PlayerStats.set_sprinting(true)
	assert_false(PlayerStats.is_sprinting())


func test_stamina_spent_signal_spends() -> void:
	EventBus.stamina_spent.emit(5)
	assert_eq(PlayerStats.stamina, 95.0)


func test_speed_multiplier_when_starving() -> void:
	PlayerStats.set_values(100.0, 1.0, 100.0, 50.0)
	assert_eq(PlayerStats.get_speed_multiplier(), 1.0)
	PlayerStats.set_values(100.0, 0.0, 100.0, 50.0)
	assert_almost_eq(PlayerStats.get_speed_multiplier(), 0.7, 0.001)


func test_sick_chance_one_always_sick() -> void:
	for i: int in 20:
		PlayerStats.reset()
		watch_signals(PlayerStats)
		PlayerStats.eat(_make_food(5, 0, 1.0))
		assert_signal_emitted(PlayerStats, "got_sick")
		assert_true(PlayerStats.has_status(PlayerStats.Status.SICK))
		assert_eq(PlayerStats.stamina, 80.0, "Đau bụng trừ 20 thể lực")


func test_sick_chance_zero_never_sick() -> void:
	watch_signals(PlayerStats)
	for i: int in 50:
		PlayerStats.eat(_make_food(1, 0, 0.0))
	assert_signal_not_emitted(PlayerStats, "got_sick")
	assert_false(PlayerStats.is_sick())


func test_sickness_ends_after_duration() -> void:
	PlayerStats.eat(_make_food(5, 0, 1.0))
	_tick(5)
	assert_true(PlayerStats.is_sick(), "50 phút: vẫn còn đau bụng")
	watch_signals(PlayerStats)
	_tick()
	assert_false(PlayerStats.is_sick(), "60 phút: hết đau bụng")
	assert_signal_emitted_with_parameters(PlayerStats, "status_changed", [PlayerStats.Status.SICK, false])


func test_apply_overnight() -> void:
	PlayerStats.set_values(100.0, 50.0, 50.0, 0.0)
	PlayerStats.apply_overnight(30.0, 40.0, true)
	assert_eq(PlayerStats.hunger, 20.0)
	assert_eq(PlayerStats.thirst, 10.0)
	assert_eq(PlayerStats.stamina, 100.0)
	assert_false(PlayerStats.is_exhausted())


func test_dict_round_trip() -> void:
	PlayerStats.set_values(61.5, 42.5, 33.0, 12.25)
	PlayerStats.eat(_make_food(0, 0, 1.0))
	var saved: Dictionary = PlayerStats.to_dict()
	PlayerStats.reset()
	PlayerStats.from_dict(saved)
	assert_eq(PlayerStats.to_dict(), saved)
	assert_true(PlayerStats.has_status(PlayerStats.Status.SICK))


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
	PlayerStats.set_values(100.0, 100.0, 100.0, 2.0)
	assert_eq(node.try_hit(ResourceNodeData.Tool.HAND, Vector2.ZERO), ResourceNode.HitResult.TOO_TIRED)
	assert_eq(node.hits_left, 3, "Hết thể lực thì không đánh được")
	assert_eq(PlayerStats.stamina, 2.0, "Không tốn thể lực")
	PlayerStats.set_values(100.0, 100.0, 100.0, 3.0)
	assert_eq(node.try_hit(ResourceNodeData.Tool.HAND, Vector2.ZERO), ResourceNode.HitResult.HIT)
	assert_eq(node.hits_left, 2)
	assert_eq(PlayerStats.stamina, 0.0)
