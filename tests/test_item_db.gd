extends GutTest

const EXPECTED: Dictionary = {
	&"machete": [ItemData.Category.TOOL, 1, 0, 0, 0.0],
	&"coconut_ladle": [ItemData.Category.TOOL, 1, 0, 0, 0.0],
	&"wild_berry": [ItemData.Category.FOOD, 30, 8, 5, 0.0],
	&"raw_snail": [ItemData.Category.FOOD, 30, 5, 0, 0.3],
	&"grilled_snail": [ItemData.Category.FOOD, 30, 20, 10, 0.0],
	&"mustard_green": [ItemData.Category.FOOD, 30, 12, 5, 0.0],
	&"mustard_seed": [ItemData.Category.SEED, 99, 0, 0, 0.0],
	&"bamboo": [ItemData.Category.MATERIAL, 99, 0, 0, 0.0],
	&"palm_leaf": [ItemData.Category.MATERIAL, 99, 0, 0, 0.0],
	&"twig": [ItemData.Category.MATERIAL, 99, 0, 0, 0.0],
	&"stone": [ItemData.Category.MATERIAL, 99, 0, 0, 0.0],
	&"bamboo_rope": [ItemData.Category.MATERIAL, 99, 0, 0, 0.0],
	&"campfire": [ItemData.Category.PLACEABLE, 5, 0, 0, 0.0],
	&"tent": [ItemData.Category.PLACEABLE, 1, 0, 0, 0.0],
}


func test_all_items_loaded() -> void:
	assert_eq(ItemDB.all_items().size(), EXPECTED.size())


func test_item_values_match_table() -> void:
	for id: StringName in EXPECTED:
		var item: ItemData = ItemDB.get_item(id)
		assert_not_null(item, "Thiếu item %s" % id)
		if item == null:
			continue
		var row: Array = EXPECTED[id]
		assert_eq(item.id, id)
		assert_eq(item.category, row[0], "%s category" % id)
		assert_eq(item.max_stack, row[1], "%s max_stack" % id)
		assert_eq(item.hunger_restore, row[2], "%s no" % id)
		assert_eq(item.stamina_restore, row[3], "%s thể lực" % id)
		assert_almost_eq(item.sick_chance, row[4], 0.001, "%s sick_chance" % id)
		assert_not_null(item.icon, "%s có icon" % id)
		assert_ne(item.display_name, "", "%s có tên" % id)


func test_food_text() -> void:
	assert_eq(ItemDB.get_item(&"wild_berry").get_food_text(), "+8 no, +5 thể lực")
	assert_eq(ItemDB.get_item(&"raw_snail").get_food_text(), "+5 no")


func test_unknown_id_returns_null() -> void:
	assert_null(ItemDB.get_item(&"khong_co"))
