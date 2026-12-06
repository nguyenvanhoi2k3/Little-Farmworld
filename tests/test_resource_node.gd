extends GutTest

const NODE_SCENE: PackedScene = preload("res://scenes/objects/resource_node.tscn")
const BUSH_VISUAL: PackedScene = preload("res://scenes/objects/resources/berry_bush.tscn")
const BUSH_DEPLETED: PackedScene = preload("res://scenes/objects/resources/berry_bush_depleted.tscn")
const RESOURCES_DIR: String = "res://data/resources/"
## id → [công cụ, số lần, thể lực/lần, item rơi, min, max, mọc lại, chặn đường]
const EXPECTED_TABLE: Dictionary = {
	&"berry_bush": [ResourceNodeData.Tool.HAND, 1, 1, &"wild_berry", 2, 4, 2, true],
	&"snail_bed": [ResourceNodeData.Tool.HAND, 1, 1, &"raw_snail", 2, 3, 1, false],
	&"twig": [ResourceNodeData.Tool.HAND, 1, 1, &"twig", 1, 2, 1, false],
	&"stone": [ResourceNodeData.Tool.HAND, 1, 1, &"stone", 1, 2, 0, false],
	&"bamboo": [ResourceNodeData.Tool.MACHETE, 3, 3, &"bamboo", 2, 3, 0, true],
	&"palm": [ResourceNodeData.Tool.MACHETE, 2, 2, &"palm_leaf", 3, 4, 0, true],
}


func before_each() -> void:
	PlayerStats.reset()


func _make_data(
	tool: ResourceNodeData.Tool,
	hits: int,
	regrow_days: int,
	drop_min: int = 2,
	drop_max: int = 4
) -> ResourceNodeData:
	var drop: DropEntry = DropEntry.new()
	drop.item = ItemDB.get_item(&"wild_berry")
	drop.min = drop_min
	drop.max = drop_max
	drop.chance = 1.0
	var data: ResourceNodeData = ResourceNodeData.new()
	data.id = &"test_bush"
	data.display_name = "Bụi thử"
	data.required_tool = tool
	data.hits_to_harvest = hits
	data.stamina_cost = 3
	data.regrow_days = regrow_days
	data.drops = [drop]
	data.visual_scene = BUSH_VISUAL
	data.depleted_visual_scene = BUSH_DEPLETED
	return data


func _make_node(data: ResourceNodeData) -> ResourceNode:
	var node: ResourceNode = NODE_SCENE.instantiate() as ResourceNode
	node.setup(data, &"test_node")
	node.spawn_pickups = false
	return add_child_autofree(node) as ResourceNode


func _harvest(node: ResourceNode) -> void:
	for i: int in node.data.hits_to_harvest:
		node.try_hit(node.data.required_tool, Vector2(-100.0, 0.0))


func _total_qty(drops: Array) -> int:
	var total: int = 0
	for drop: Dictionary in drops:
		total += int(drop["qty"])
	return total


func test_full_hits_harvest_and_drop_count_in_range() -> void:
	var node: ResourceNode = _make_node(_make_data(ResourceNodeData.Tool.HAND, 3, 0))
	watch_signals(node)
	assert_eq(node.try_hit(ResourceNodeData.Tool.HAND, Vector2.ZERO), ResourceNode.HitResult.HIT)
	assert_eq(node.try_hit(ResourceNodeData.Tool.HAND, Vector2.ZERO), ResourceNode.HitResult.HIT)
	assert_false(node.harvested, "Chưa đủ 3 lần thì chưa hái xong")
	assert_eq(node.hits_left, 1)
	assert_eq(node.try_hit(ResourceNodeData.Tool.HAND, Vector2.ZERO), ResourceNode.HitResult.HARVESTED)
	assert_true(node.harvested)
	assert_signal_emit_count(node, "harvest_completed", 1)
	var params: Array = get_signal_parameters(node, "harvest_completed")
	var drops: Array = params[0]
	assert_eq(drops.size(), 1)
	assert_eq((drops[0]["item"] as ItemData).id, &"wild_berry")
	var total: int = _total_qty(drops)
	assert_between(total, 2, 4, "Số đồ rơi nằm trong khoảng min–max")


func test_drop_rolls_always_in_range() -> void:
	var node: ResourceNode = _make_node(_make_data(ResourceNodeData.Tool.HAND, 1, 0, 2, 3))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1234
	var seen: Dictionary = {}
	for i: int in 200:
		var total: int = _total_qty(node.roll_drops(rng))
		assert_between(total, 2, 3)
		seen[total] = true
	assert_eq(seen.size(), 2, "Ra được cả min lẫn max")


func test_hit_after_harvest_is_unavailable() -> void:
	var node: ResourceNode = _make_node(_make_data(ResourceNodeData.Tool.HAND, 1, 0))
	_harvest(node)
	assert_eq(node.try_hit(ResourceNodeData.Tool.HAND, Vector2.ZERO), ResourceNode.HitResult.UNAVAILABLE)
	assert_false(node.is_interactable())


func test_wrong_tool_does_not_reduce_hits() -> void:
	var node: ResourceNode = _make_node(_make_data(ResourceNodeData.Tool.MACHETE, 3, 0))
	watch_signals(EventBus)
	assert_eq(node.try_hit(ResourceNodeData.Tool.HAND, Vector2.ZERO), ResourceNode.HitResult.WRONG_TOOL)
	assert_eq(node.hits_left, 3)
	assert_false(node.harvested)
	assert_signal_not_emitted(EventBus, "stamina_spent", "Sai công cụ không tốn thể lực")


func test_each_hit_spends_stamina() -> void:
	var node: ResourceNode = _make_node(_make_data(ResourceNodeData.Tool.MACHETE, 3, 0))
	watch_signals(EventBus)
	node.try_hit(ResourceNodeData.Tool.MACHETE, Vector2.ZERO)
	node.try_hit(ResourceNodeData.Tool.MACHETE, Vector2.ZERO)
	assert_signal_emit_count(EventBus, "stamina_spent", 2)
	assert_signal_emitted_with_parameters(EventBus, "stamina_spent", [3])


func test_regrows_after_regrow_days() -> void:
	var node: ResourceNode = _make_node(_make_data(ResourceNodeData.Tool.HAND, 2, 2))
	_harvest(node)
	assert_true(node.harvested)
	node.advance_day()
	assert_true(node.harvested, "Sau 1 ngày chưa mọc lại")
	assert_eq(node.days_since_harvest, 1)
	node.advance_day()
	assert_false(node.harvested, "Sau 2 ngày mọc lại")
	assert_eq(node.hits_left, 2, "Mọc lại thì đủ số lần đánh")
	assert_eq(node.days_since_harvest, 0)
	assert_true(node.is_interactable())


func test_regrows_on_game_clock_day_started() -> void:
	var node: ResourceNode = _make_node(_make_data(ResourceNodeData.Tool.HAND, 1, 1))
	_harvest(node)
	GameClock.day_started.emit(GameClock.day + 1)
	assert_false(node.harvested, "Nghe GameClock.day_started để mọc lại")


func test_no_regrow_type_never_regrows() -> void:
	var node: ResourceNode = _make_node(_make_data(ResourceNodeData.Tool.HAND, 1, 0))
	_harvest(node)
	for i: int in 30:
		node.advance_day()
	assert_true(node.harvested)
	assert_false(node.is_interactable())


func test_to_dict_from_dict_round_trip() -> void:
	var data: ResourceNodeData = _make_data(ResourceNodeData.Tool.HAND, 1, 3)
	var node: ResourceNode = _make_node(data)
	_harvest(node)
	node.advance_day()
	var copy: ResourceNode = _make_node(data)
	copy.from_dict(node.to_dict())
	assert_eq(copy.to_dict(), node.to_dict())
	assert_true(copy.harvested)
	assert_eq(copy.days_since_harvest, 1)


func test_resource_data_files_match_table() -> void:
	for id: StringName in EXPECTED_TABLE:
		var data: ResourceNodeData = load(RESOURCES_DIR + "%s.tres" % id) as ResourceNodeData
		assert_not_null(data, "Có file %s.tres" % id)
		if data == null:
			continue
		var row: Array = EXPECTED_TABLE[id]
		assert_eq(data.id, id)
		assert_false(data.display_name.is_empty())
		assert_eq(data.required_tool, row[0], "%s: công cụ" % id)
		assert_eq(data.hits_to_harvest, row[1], "%s: số lần" % id)
		assert_eq(data.stamina_cost, row[2], "%s: thể lực" % id)
		assert_eq(data.drops.size(), 1, "%s: một dòng đồ rơi" % id)
		assert_eq(data.drops[0].item.id, row[3], "%s: item rơi" % id)
		assert_eq(data.drops[0].min, row[4], "%s: min" % id)
		assert_eq(data.drops[0].max, row[5], "%s: max" % id)
		assert_eq(data.regrow_days, row[6], "%s: mọc lại" % id)
		assert_eq(data.blocks_movement, row[7], "%s: chặn đường" % id)
		assert_not_null(data.visual_scene, "%s: có hình" % id)


func test_machete_maps_to_machete_tool() -> void:
	assert_eq(ResourceNodeData.tool_for_item(ItemDB.get_item(&"machete")), ResourceNodeData.Tool.MACHETE)
	assert_eq(ResourceNodeData.tool_for_item(ItemDB.get_item(&"wild_berry")), ResourceNodeData.Tool.HAND)
	assert_eq(ResourceNodeData.tool_for_item(null), ResourceNodeData.Tool.HAND)
	assert_eq(ResourceNodeData.tool_display_name(ResourceNodeData.Tool.MACHETE), "dao rựa")
