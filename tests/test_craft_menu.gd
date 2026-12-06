extends GutTest

const CRAFT_MENU_SCENE: PackedScene = preload("res://scenes/ui/craft_menu.tscn")
const INVENTORY_UI_SCENE: PackedScene = preload("res://scenes/ui/inventory_ui.tscn")
const CAMPFIRE_DATA: CampfireData = preload("res://data/structures/campfire.tres")
const BAMBOO: ItemData = preload("res://data/items/bamboo.tres")
const BAMBOO_ROPE: ItemData = preload("res://data/items/bamboo_rope.tres")
const PALM_LEAF: ItemData = preload("res://data/items/palm_leaf.tres")
const RAW_SNAIL: ItemData = preload("res://data/items/raw_snail.tres")
const ROPE_RECIPE: RecipeData = preload("res://data/recipes/bamboo_rope.tres")
const TENT_RECIPE: RecipeData = preload("res://data/recipes/tent.tres")
const SNAIL_RECIPE: RecipeData = preload("res://data/recipes/grilled_snail.tres")

var _crafter: Node2D


func before_each() -> void:
	TranslationServer.set_locale("vi")
	Inventory.clear()
	Crafting.reset()
	_crafter = Node2D.new()
	add_child_autofree(_crafter)
	Crafting.set_crafter(_crafter)


func after_each() -> void:
	Crafting.set_menu_open(false)
	Crafting.set_crafter(null)
	Crafting.reset()
	Structures.reset()
	Inventory.set_bag_open(false)
	GameClock.resume()
	Inventory.give_starting_items()


func _open_menu() -> CraftMenu:
	var menu: CraftMenu = add_child_autofree(CRAFT_MENU_SCENE.instantiate()) as CraftMenu
	menu.open()
	return menu


func test_open_pauses_clock_and_marks_menu_open() -> void:
	var menu: CraftMenu = _open_menu()
	assert_true(menu.is_open())
	assert_true(Crafting.is_menu_open())
	assert_true(GameClock.is_paused())
	menu.close()
	assert_false(Crafting.is_menu_open())
	assert_false(GameClock.is_paused())


func test_craft_menu_and_bag_never_open_together() -> void:
	var bag: InventoryUI = add_child_autofree(INVENTORY_UI_SCENE.instantiate()) as InventoryUI
	var menu: CraftMenu = add_child_autofree(CRAFT_MENU_SCENE.instantiate()) as CraftMenu
	bag.open()
	menu.open()
	assert_false(bag.is_open(), "Mở chế tạo thì đóng túi")
	assert_true(menu.is_open())
	assert_true(GameClock.is_paused(), "Đồng hồ vẫn dừng khi chuyển bảng")
	bag.open()
	assert_false(menu.is_open(), "Mở túi thì đóng chế tạo")
	assert_true(bag.is_open())
	assert_true(GameClock.is_paused())


func test_rows_lit_only_when_craftable() -> void:
	Inventory.add(BAMBOO, 2)
	var menu: CraftMenu = _open_menu()
	assert_true(menu.is_row_lit(&"bamboo_rope"))
	assert_false(menu.is_row_lit(&"tent"))
	assert_false(menu.is_row_lit(&"campfire"))


func test_detail_shows_have_over_need() -> void:
	Inventory.add(BAMBOO, 3)
	Inventory.add(PALM_LEAF, 10)
	var menu: CraftMenu = _open_menu()
	menu.select_recipe(TENT_RECIPE)
	assert_eq(menu.get_tab(), RecipeData.Category.BUILDING, "Chọn lều thì sang tab Xây dựng")
	assert_eq(menu.get_ingredient_counts(), ["3/6", "10/10", "0/4"] as Array[String])
	assert_true(menu.is_ingredient_missing(0))
	assert_false(menu.is_ingredient_missing(1))
	assert_true(menu.is_ingredient_missing(2))


func test_blocked_button_explains_and_keeps_items() -> void:
	Inventory.add(BAMBOO, 1)
	var menu: CraftMenu = _open_menu()
	menu.select_recipe(ROPE_RECIPE)
	for button: Button in menu.get_make_buttons():
		assert_false(button.disabled, "%s vẫn bấm được" % button.name)
	assert_string_contains(menu.get_reason_text(), "Thiếu")
	menu.get_make_buttons()[0].pressed.emit()
	assert_eq(Inventory.count(BAMBOO), 1, "Không trừ gì")
	assert_string_contains(menu.get_reason_text(), "Tre")


func test_make_buttons_craft_and_update_counts() -> void:
	Inventory.add(BAMBOO, 13)
	var menu: CraftMenu = _open_menu()
	menu.select_recipe(ROPE_RECIPE)
	assert_eq(menu.get_make_buttons()[2].text, "Làm tối đa (6)")
	menu.get_make_buttons()[0].pressed.emit()
	assert_eq(Inventory.count(BAMBOO_ROPE), 2)
	assert_eq(menu.get_ingredient_counts(), ["11/2"] as Array[String], "Nguyên liệu cập nhật ngay")
	menu.get_make_buttons()[1].pressed.emit()
	assert_eq(Inventory.count(BAMBOO), 1)
	assert_eq(Inventory.count(BAMBOO_ROPE), 12)
	assert_eq(menu.get_make_buttons()[2].text, "Làm tối đa (0)")


func test_make_max_uses_everything() -> void:
	Inventory.add(BAMBOO, 9)
	var menu: CraftMenu = _open_menu()
	menu.select_recipe(ROPE_RECIPE)
	menu.get_make_buttons()[2].pressed.emit()
	assert_eq(Inventory.count(BAMBOO), 1)
	assert_eq(Inventory.count(BAMBOO_ROPE), 8)


func test_cooking_tab_needs_station() -> void:
	Inventory.add(RAW_SNAIL, 1)
	var menu: CraftMenu = _open_menu()
	assert_false(menu.is_tab_lit(RecipeData.Category.COOKING), "Không có bếp thì tab Nấu ăn mờ")
	menu.set_tab(RecipeData.Category.COOKING)
	assert_eq(menu.get_selected_recipe(), SNAIL_RECIPE, "Vẫn xem được công thức")
	assert_true(menu.is_station_note_shown())
	assert_eq(menu.get_reason_text(), "Cần đứng cạnh bếp lửa đang cháy")
	menu.close()
	Structures.reset()
	assert_true(Structures.place(CAMPFIRE_DATA, Vector2i.ZERO))
	var station: Campfire = CAMPFIRE_DATA.scene.instantiate() as Campfire
	station.setup(CAMPFIRE_DATA, Structures.get_at(Vector2i.ZERO))
	station.position = _crafter.global_position + Vector2(30.0, 0.0)
	add_child_autofree(station)
	menu.open()
	assert_true(menu.is_tab_lit(RecipeData.Category.COOKING))
	assert_false(menu.is_station_note_shown())
	assert_true(menu.is_row_lit(&"grilled_snail"))


func test_clickables_use_pointing_hand() -> void:
	var menu: CraftMenu = _open_menu()
	var checked: int = 0
	for node: Node in menu.find_children("*", "BaseButton", true, false):
		var button: BaseButton = node as BaseButton
		checked += 1
		assert_eq(
			button.mouse_default_cursor_shape,
			Control.CURSOR_POINTING_HAND,
			"%s phải dùng con trỏ bàn tay" % menu.get_path_to(button)
		)
	assert_gt(checked, 7, "Có tab, dòng công thức và nút làm")


func test_translation_keys_exist() -> void:
	var keys: Array[String] = [
		"CRAFT_TITLE",
		"CRAFT_TAB_BASIC",
		"CRAFT_TAB_BUILDING",
		"CRAFT_TAB_COOKING",
		"CRAFT_MAKE_ONE",
		"CRAFT_MAKE_COUNT",
		"CRAFT_MAKE_MAX",
		"CRAFT_INGREDIENTS",
		"STATION_CAMPFIRE",
		"STATION_CAMPFIRE_NEED",
	]
	for key: String in keys:
		assert_ne(tr(key), key, "Có key dịch %s" % key)


func _key_hints() -> KeyHints:
	return add_child_autofree(
		(load("res://scenes/ui/key_hints.tscn") as PackedScene).instantiate()
	) as KeyHints


func test_key_hints_read_keys_from_input_map() -> void:
	var hints: KeyHints = _key_hints()
	var entries: Array[String] = hints.get_entries()
	assert_eq(entries.size(), 3)
	assert_eq(entries[0], "%s|KEYHINT_INVENTORY" % InteractPrompt.action_key_text(&"inventory"))
	assert_eq(entries[1], "%s|KEYHINT_CRAFT" % InteractPrompt.action_key_text(&"craft"))
	assert_eq(entries[2], "%s|KEYHINT_SPRINT" % InteractPrompt.action_key_text(&"sprint"))
	assert_eq(InteractPrompt.action_key_text(&"sprint"), "Shift", "Chạy nhanh bằng Shift")
	for action: StringName in hints.actions:
		var key: String = KeyHints.label_key(action)
		assert_ne(tr(key), key, "Có key dịch %s" % key)


func test_key_hint_buttons_are_clickable_except_hold_actions() -> void:
	var hints: KeyHints = _key_hints()
	assert_true(hints.get_item(&"inventory") is Button)
	assert_true(hints.get_item(&"craft") is Button)
	assert_false(hints.get_item(&"sprint") is BaseButton, "Chạy nhanh là giữ phím, không bấm chuột")
	for action: StringName in [&"inventory", &"craft"]:
		assert_eq(
			hints.get_item(action).mouse_default_cursor_shape,
			Control.CURSOR_POINTING_HAND,
			"Nút %s dùng con trỏ bàn tay" % action
		)


func test_clicking_key_hint_opens_menus() -> void:
	var hints: KeyHints = _key_hints()
	var bag: InventoryUI = add_child_autofree(INVENTORY_UI_SCENE.instantiate()) as InventoryUI
	var menu: CraftMenu = add_child_autofree(CRAFT_MENU_SCENE.instantiate()) as CraftMenu
	(hints.get_item(&"inventory") as Button).pressed.emit()
	await wait_process_frames(2)
	assert_true(bag.is_open(), "Bấm hình túi đồ thì mở túi")
	(hints.get_item(&"craft") as Button).pressed.emit()
	await wait_process_frames(2)
	assert_true(menu.is_open(), "Bấm hình búa thì mở chế tạo")
	assert_false(bag.is_open())
