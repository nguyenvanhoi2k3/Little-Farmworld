extends GutTest

const INVENTORY_UI_SCENE: PackedScene = preload("res://scenes/ui/inventory_ui.tscn")
const BERRY: ItemData = preload("res://data/items/wild_berry.tres")
const BERRY_SLOT: int = 13


func before_each() -> void:
	TranslationServer.set_locale("vi")
	PlayerStats.reset()
	Inventory.give_starting_items()
	Inventory.set_slot(BERRY_SLOT, BERRY, 6)


func after_each() -> void:
	Inventory.set_bag_open(false)
	GameClock.resume()
	Inventory.give_starting_items()
	PlayerStats.reset()


func _open_ui() -> InventoryUI:
	var ui: InventoryUI = add_child_autofree(INVENTORY_UI_SCENE.instantiate()) as InventoryUI
	ui.open()
	return ui


func _slot(ui: InventoryUI, index: int) -> ItemSlotUI:
	for node: Node in ui.find_children("*", "ItemSlotUI", true, false):
		var slot: ItemSlotUI = node as ItemSlotUI
		if slot.slot_index == index:
			return slot
	return null


func _button_texts(detail: ItemDetailPanel) -> Array[String]:
	var texts: Array[String] = []
	for button: Button in detail.get_buttons():
		texts.append(button.text)
	return texts


func _press(detail: ItemDetailPanel, prefix: String) -> void:
	for button: Button in detail.get_buttons():
		if button.text.begins_with(prefix):
			button.pressed.emit()
			return
	fail_test("Không thấy nút bắt đầu bằng " + prefix)


func test_open_shows_held_hotbar_slot() -> void:
	var ui: InventoryUI = _open_ui()
	assert_eq(ui.get_inspected_index(), Inventory.selected_hotbar_index)
	assert_eq(ui.get_detail().get_slot_index(), Inventory.selected_hotbar_index)


func test_clicking_slot_shows_details_and_highlight() -> void:
	var ui: InventoryUI = _open_ui()
	_slot(ui, BERRY_SLOT).clicked.emit(BERRY_SLOT)
	assert_eq(ui.get_inspected_index(), BERRY_SLOT)
	assert_eq(ui.get_detail().get_item_name(), tr(BERRY.display_name))
	assert_true(_slot(ui, BERRY_SLOT).is_inspected(), "Ô đang xem có viền")
	assert_false(_slot(ui, 0).is_inspected(), "Ô khác bỏ viền")


func test_right_click_selects_instead_of_menu() -> void:
	var ui: InventoryUI = _open_ui()
	watch_signals(EventBus)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	_slot(ui, BERRY_SLOT)._gui_input(click)
	assert_eq(ui.get_inspected_index(), BERRY_SLOT)
	assert_signal_not_emitted(EventBus, "item_menu_requested")


func test_empty_slot_shows_hint() -> void:
	var ui: InventoryUI = _open_ui()
	var empty_index: int = Inventory.SLOT_COUNT - 1
	Inventory.set_slot(empty_index, null, 0)
	ui.inspect_slot(empty_index)
	assert_eq(ui.get_detail().get_item_name(), "")
	assert_eq(ui.get_detail().get_buttons().size(), 0)


func test_detail_buttons_when_full() -> void:
	var ui: InventoryUI = _open_ui()
	ui.inspect_slot(BERRY_SLOT)
	assert_eq(
		_button_texts(ui.get_detail()),
		["Ăn  (+8 no, +5 thể lực)", "Vứt", "Vứt toàn bộ (6)"],
		"No đầy thì không có Ăn no"
	)
	assert_not_null(ui.get_detail().get_amount_box())


func test_eat_full_from_detail() -> void:
	PlayerStats.set_values(100.0, 76.0, 100.0, 100.0)
	var ui: InventoryUI = _open_ui()
	ui.inspect_slot(BERRY_SLOT)
	_press(ui.get_detail(), "Ăn no ×3")
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 3)
	assert_almost_eq(PlayerStats.hunger, 100.0, 0.01)
	await wait_frames(2)
	assert_eq(ui.get_detail().get_slot_index(), BERRY_SLOT, "Vẫn xem ô đó sau khi ăn")
	assert_true(_button_texts(ui.get_detail()).has("Vứt toàn bộ (3)"), "Nút cập nhật số lượng")


func test_eat_one_from_detail() -> void:
	PlayerStats.set_values(100.0, 50.0, 100.0, 100.0)
	var ui: InventoryUI = _open_ui()
	ui.inspect_slot(BERRY_SLOT)
	_press(ui.get_detail(), "Ăn  (")
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 5)


func test_drop_amount_and_drop_all_from_detail() -> void:
	var ui: InventoryUI = _open_ui()
	ui.inspect_slot(BERRY_SLOT)
	ui.get_detail().get_amount_box().get_line_edit().text = "2"
	_press(ui.get_detail(), "Vứt")
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 4, "Vứt đúng số đã nhập")
	await wait_frames(2)
	_press(ui.get_detail(), "Vứt toàn bộ")
	assert_true(Inventory.is_slot_empty(BERRY_SLOT))
	await wait_frames(2)
	assert_eq(ui.get_detail().get_buttons().size(), 0, "Ô trống thì hết nút")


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
