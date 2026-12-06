extends GutTest

const STATION_SCENE: PackedScene = preload("res://scenes/objects/debug_station.tscn")
const BAMBOO: ItemData = preload("res://data/items/bamboo.tres")
const BAMBOO_ROPE: ItemData = preload("res://data/items/bamboo_rope.tres")
const TWIG: ItemData = preload("res://data/items/twig.tres")
const STONE: ItemData = preload("res://data/items/stone.tres")
const CAMPFIRE: ItemData = preload("res://data/items/campfire.tres")
const RAW_SNAIL: ItemData = preload("res://data/items/raw_snail.tres")
const GRILLED_SNAIL: ItemData = preload("res://data/items/grilled_snail.tres")
const ROPE_RECIPE: RecipeData = preload("res://data/recipes/bamboo_rope.tres")
const CAMPFIRE_RECIPE: RecipeData = preload("res://data/recipes/campfire.tres")
const SNAIL_RECIPE: RecipeData = preload("res://data/recipes/grilled_snail.tres")

var _crafter: Node2D


func before_each() -> void:
	Inventory.clear()
	Crafting.reset()
	_crafter = Node2D.new()
	add_child_autofree(_crafter)
	_crafter.global_position = Vector2(500.0, 500.0)
	Crafting.set_crafter(_crafter)


func after_each() -> void:
	Crafting.set_crafter(null)
	Crafting.reset()
	Inventory.give_starting_items()


func _add_station(offset: Vector2, active: bool = true) -> DebugStation:
	var station: DebugStation = STATION_SCENE.instantiate() as DebugStation
	station.active = active
	add_child_autofree(station)
	station.global_position = _crafter.global_position + offset
	return station


## Lấp đầy cả 30 ô: ô 0 là first_item × first_qty, các ô còn lại là đá đầy chồng.
func _fill_bag(first_item: ItemData, first_qty: int) -> void:
	Inventory.set_slot(0, first_item, first_qty)
	for index: int in range(1, Inventory.SLOT_COUNT):
		Inventory.set_slot(index, STONE, STONE.max_stack)


func test_craft_with_enough_ingredients_removes_and_adds() -> void:
	watch_signals(Crafting)
	Inventory.add(BAMBOO, 5)
	assert_true(Crafting.can_craft(ROPE_RECIPE))
	assert_true(Crafting.craft(ROPE_RECIPE))
	assert_eq(Inventory.count(BAMBOO), 3, "Trừ đúng 2 tre")
	assert_eq(Inventory.count(BAMBOO_ROPE), 2, "Cộng đúng 2 dây tre")
	assert_signal_emitted_with_parameters(Crafting, "crafted", [ROPE_RECIPE, 1])
	assert_true(Crafting.has_crafted(&"bamboo_rope"))


func test_missing_one_ingredient_removes_nothing() -> void:
	watch_signals(Crafting)
	Inventory.add(TWIG, 4)
	Inventory.add(STONE, 2)
	assert_false(Crafting.can_craft(CAMPFIRE_RECIPE))
	assert_false(Crafting.craft(CAMPFIRE_RECIPE))
	assert_eq(Inventory.count(TWIG), 4, "Không trừ cành")
	assert_eq(Inventory.count(STONE), 2, "Không trừ đá")
	assert_eq(Inventory.count(CAMPFIRE), 0)
	assert_signal_emitted_with_parameters(
		Crafting,
		"craft_failed",
		[CAMPFIRE_RECIPE, Crafting.FailReason.MISSING_INGREDIENTS]
	)
	var missing: Array[Dictionary] = Crafting.get_missing(CAMPFIRE_RECIPE)
	assert_eq(missing.size(), 1)
	assert_eq(missing[0][Crafting.KEY_ITEM], STONE)
	assert_eq(int(missing[0][Crafting.KEY_QTY]), 1)


func test_full_bag_removes_nothing_and_reports_bag_full() -> void:
	watch_signals(Crafting)
	_fill_bag(BAMBOO, BAMBOO.max_stack)
	assert_eq(Crafting.get_fail_reason(ROPE_RECIPE), Crafting.FailReason.BAG_FULL)
	assert_false(Crafting.craft(ROPE_RECIPE))
	assert_eq(Inventory.count(BAMBOO), BAMBOO.max_stack, "Không trừ tre")
	assert_eq(Inventory.count(BAMBOO_ROPE), 0)
	assert_eq(Inventory.count(STONE), STONE.max_stack * (Inventory.SLOT_COUNT - 1))
	assert_signal_emitted_with_parameters(
		Crafting,
		"craft_failed",
		[ROPE_RECIPE, Crafting.FailReason.BAG_FULL]
	)


func test_slot_freed_by_ingredients_can_hold_result() -> void:
	_fill_bag(BAMBOO, 2)
	assert_true(Crafting.craft(ROPE_RECIPE), "Dùng hết 2 tre thì ô đó trống ra cho dây tre")
	assert_eq(Inventory.count(BAMBOO), 0)
	assert_eq(Inventory.count(BAMBOO_ROPE), 2)


func test_max_craftable() -> void:
	Inventory.add(BAMBOO, 7)
	assert_eq(Crafting.max_craftable(ROPE_RECIPE), 3, "7 tre → tối đa 3 lần")
	Inventory.clear()
	assert_eq(Crafting.max_craftable(ROPE_RECIPE), 0)
	Inventory.add(TWIG, 9)
	Inventory.add(STONE, 20)
	assert_eq(Crafting.max_craftable(CAMPFIRE_RECIPE), 2, "Cành là nguyên liệu ít nhất")


func test_max_craftable_limited_by_space() -> void:
	_fill_bag(BAMBOO, 21)
	Inventory.set_slot(1, BAMBOO_ROPE, BAMBOO_ROPE.max_stack - 4)
	assert_eq(Crafting.max_craftable(ROPE_RECIPE), 2, "Chồng dây tre chỉ còn chỗ cho 4 dây = 2 lần")
	Inventory.set_slot(0, BAMBOO, 20)
	assert_eq(Crafting.max_craftable(ROPE_RECIPE), 10, "Dùng hết 20 tre thì ô tre trống ra cho dây tre")


func test_craft_five_times() -> void:
	Inventory.add(BAMBOO, 11)
	assert_true(Crafting.craft(ROPE_RECIPE, 5))
	assert_eq(Inventory.count(BAMBOO), 1, "Trừ 10 tre")
	assert_eq(Inventory.count(BAMBOO_ROPE), 10, "Cộng 10 dây tre")


func test_craft_five_times_without_enough_removes_nothing() -> void:
	Inventory.add(BAMBOO, 9)
	assert_false(Crafting.craft(ROPE_RECIPE, 5))
	assert_eq(Inventory.count(BAMBOO), 9)
	assert_eq(Inventory.count(BAMBOO_ROPE), 0)


func test_cooking_needs_active_station_nearby() -> void:
	watch_signals(Crafting)
	Inventory.add(RAW_SNAIL, 2)
	assert_eq(Crafting.get_fail_reason(SNAIL_RECIPE), Crafting.FailReason.NO_STATION)
	assert_false(Crafting.craft(SNAIL_RECIPE))
	assert_eq(Inventory.count(RAW_SNAIL), 2, "Không có bếp thì không trừ ốc")
	assert_signal_emitted_with_parameters(
		Crafting,
		"craft_failed",
		[SNAIL_RECIPE, Crafting.FailReason.NO_STATION]
	)
	_add_station(Vector2(Crafting.station_radius * 2.0, 0.0))
	assert_false(Crafting.can_craft(SNAIL_RECIPE), "Bếp ở xa không tính")
	var near: DebugStation = _add_station(Vector2(40.0, 0.0), false)
	assert_false(Crafting.can_craft(SNAIL_RECIPE), "Bếp tắt không tính")
	near.active = true
	assert_true(Crafting.craft(SNAIL_RECIPE))
	assert_eq(Inventory.count(RAW_SNAIL), 1)
	assert_eq(Inventory.count(GRILLED_SNAIL), 1)


func test_cooking_fails_without_crafter() -> void:
	Inventory.add(RAW_SNAIL, 1)
	_add_station(Vector2.ZERO)
	Crafting.set_crafter(null)
	assert_false(Crafting.can_craft(SNAIL_RECIPE))


func test_get_nearby_stations() -> void:
	var near: DebugStation = _add_station(Vector2(50.0, 0.0))
	_add_station(Vector2(300.0, 0.0))
	_add_station(Vector2(0.0, 30.0), false)
	var found: Array[Node2D] = Crafting.get_nearby_stations(_crafter.global_position)
	assert_eq(found.size(), 1, "Chỉ trạm gần và đang hoạt động")
	assert_eq(found[0], near)
	assert_eq(Crafting.get_nearby_stations(_crafter.global_position, 400.0).size(), 2)


func test_debug_station_is_campfire_station() -> void:
	var station: DebugStation = _add_station(Vector2.ZERO)
	assert_true(station.is_in_group(Crafting.STATION_GROUP))
	assert_eq(station.get_station_id(), &"campfire")
	assert_true(station.is_station_active())


func test_locked_recipe_cannot_be_crafted() -> void:
	var locked: RecipeData = ROPE_RECIPE.duplicate() as RecipeData
	locked.id = &"locked_rope"
	locked.unlocked_by_default = false
	Inventory.add(BAMBOO, 2)
	assert_eq(Crafting.get_fail_reason(locked), Crafting.FailReason.LOCKED)
	Crafting.unlock(&"locked_rope")
	assert_true(Crafting.can_craft(locked))


func test_hint_once_per_recipe() -> void:
	watch_signals(Crafting)
	assert_null(Crafting.check_hints(), "Túi trống thì không gợi ý")
	Inventory.add(TWIG, 4)
	Inventory.add(STONE, 3)
	assert_eq(Crafting.check_hints(), CAMPFIRE_RECIPE)
	assert_signal_emitted_with_parameters(Crafting, "recipe_hinted", [CAMPFIRE_RECIPE])
	assert_null(Crafting.check_hints(), "Mỗi công thức chỉ gợi ý một lần")
	assert_true(Crafting.was_hinted(&"campfire"))


func test_hint_skips_crafted_and_station_recipes() -> void:
	Inventory.add(BAMBOO, 4)
	assert_true(Crafting.craft(ROPE_RECIPE))
	Inventory.add(RAW_SNAIL, 1)
	assert_null(Crafting.check_hints(), "Đã làm rồi thì không gợi ý; ốc nướng cần đứng cạnh bếp")
	_add_station(Vector2(20.0, 0.0))
	assert_eq(Crafting.check_hints(), SNAIL_RECIPE)


func test_save_and_load_hints() -> void:
	Inventory.add(TWIG, 4)
	Inventory.add(STONE, 3)
	Crafting.check_hints()
	Crafting.unlock(&"secret")
	var saved: Dictionary = Crafting.to_dict()
	assert_has(saved["hinted"], "campfire")
	Crafting.reset()
	assert_false(Crafting.was_hinted(&"campfire"))
	Crafting.from_dict(saved)
	assert_true(Crafting.was_hinted(&"campfire"))
	assert_eq(Crafting.to_dict(), saved)


func test_inventory_trade_is_all_or_nothing() -> void:
	Inventory.add(BAMBOO, 3)
	var removals: Array[Dictionary] = [
		{Inventory.KEY_ITEM: BAMBOO, Inventory.KEY_QTY: 2},
		{Inventory.KEY_ITEM: TWIG, Inventory.KEY_QTY: 1},
	]
	assert_eq(Inventory.get_trade_problem(removals, CAMPFIRE, 1), Inventory.TradeProblem.MISSING_ITEMS)
	assert_false(Inventory.trade(removals, CAMPFIRE, 1))
	assert_eq(Inventory.count(BAMBOO), 3)
	Inventory.add(TWIG, 1)
	assert_true(Inventory.trade(removals, CAMPFIRE, 1))
	assert_eq(Inventory.count(BAMBOO), 1)
	assert_eq(Inventory.count(TWIG), 0)
	assert_eq(Inventory.count(CAMPFIRE), 1)


func test_all_recipe_files_are_valid() -> void:
	var dir: String = RecipeDB.RECIPES_DIR
	var ids: Dictionary[StringName, bool] = {}
	var checked: int = 0
	for file_name: String in ResourceLoader.list_directory(dir):
		if not file_name.ends_with(".tres"):
			continue
		var recipe: RecipeData = load(dir + file_name) as RecipeData
		assert_not_null(recipe, "%s là RecipeData" % file_name)
		if recipe == null:
			continue
		checked += 1
		assert_eq(String(recipe.id), file_name.get_basename(), "id trùng tên file %s" % file_name)
		assert_false(ids.has(recipe.id), "id không trùng: %s" % recipe.id)
		ids[recipe.id] = true
		assert_not_null(recipe.result, "%s có thành phẩm" % file_name)
		assert_gt(recipe.result_qty, 0, "%s làm ra > 0" % file_name)
		assert_gt(recipe.ingredients.size(), 0, "%s có nguyên liệu" % file_name)
		for ingredient: RecipeIngredient in recipe.ingredients:
			assert_not_null(ingredient, "%s: nguyên liệu không null" % file_name)
			if ingredient == null:
				continue
			assert_not_null(ingredient.item, "%s: nguyên liệu có item" % file_name)
			assert_gt(ingredient.qty, 0, "%s: số lượng > 0" % file_name)
		assert_true(recipe.is_valid(), "%s hợp lệ" % file_name)
		assert_true(RecipeDB.has_recipe(recipe.id), "RecipeDB có %s" % recipe.id)
	assert_eq(checked, 4, "Đủ 4 công thức")


func test_recipe_db_order_and_categories() -> void:
	var ids: Array[StringName] = []
	for recipe: RecipeData in RecipeDB.all_recipes():
		ids.append(recipe.id)
	assert_eq(ids, [&"bamboo_rope", &"campfire", &"tent", &"grilled_snail"] as Array[StringName])
	assert_eq(RecipeDB.by_category(RecipeData.Category.BUILDING).size(), 2)
	assert_eq(RecipeDB.get_recipe(&"grilled_snail").station, &"campfire")
	assert_eq(RecipeDB.get_recipe(&"tent").ingredients.size(), 3)
