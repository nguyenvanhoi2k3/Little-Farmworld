extends GutTest

const INVENTORY_UI_SCENE: PackedScene = preload("res://scenes/ui/inventory_ui.tscn")


func after_each() -> void:
	Inventory.set_bag_open(false)
	GameClock.resume()


func test_close_button_closes_bag() -> void:
	var ui: InventoryUI = add_child_autofree(INVENTORY_UI_SCENE.instantiate()) as InventoryUI
	var close_button: Button = ui.get_node("%CloseButton") as Button
	ui.open()
	assert_true(ui.is_open())
	assert_true(Inventory.is_bag_open())
	assert_true(GameClock.is_paused(), "Mở túi thì dừng đồng hồ")
	close_button.pressed.emit()
	assert_false(ui.is_open(), "Bấm X thì đóng túi")
	assert_false(Inventory.is_bag_open())
	assert_false(GameClock.is_paused(), "Đóng túi thì đồng hồ chạy lại")


func test_close_button_shows_shortcut_tooltip() -> void:
	var ui: InventoryUI = add_child_autofree(INVENTORY_UI_SCENE.instantiate()) as InventoryUI
	var close_button: Button = ui.get_node("%CloseButton") as Button
	assert_string_contains(close_button.tooltip_text, "Tab")
	assert_string_contains(close_button.tooltip_text, "Esc")
