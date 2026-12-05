extends GutTest

const MENU_SCENE: PackedScene = preload("res://scenes/ui/item_action_menu.tscn")
const BERRY: ItemData = preload("res://data/items/wild_berry.tres")
const MACHETE: ItemData = preload("res://data/items/machete.tres")
const BERRY_SLOT: int = 3
const SLOT_RECT: Rect2 = Rect2(Vector2(600.0, 900.0), Vector2(72.0, 72.0))

var _menu: ItemActionMenu


func before_each() -> void:
	Inventory.give_starting_items()
	Inventory.set_slot(BERRY_SLOT, BERRY, 3)
	var holder: CanvasLayer = CanvasLayer.new()
	add_child_autofree(holder)
	_menu = MENU_SCENE.instantiate() as ItemActionMenu
	holder.add_child(_menu)


func after_each() -> void:
	Inventory.give_starting_items()


func test_right_click_request_opens_menu_without_eating() -> void:
	EventBus.item_menu_requested.emit(BERRY_SLOT, SLOT_RECT)
	assert_true(_menu.is_open())
	assert_eq(_menu.get_slot_index(), BERRY_SLOT)
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 3, "Mở menu chưa ăn gì")
	var texts: Array[String] = []
	for button: Button in _menu.get_buttons():
		texts.append(button.text)
	assert_eq(texts, ["Ăn  (+8 no, +5 thể lực)", "Vứt 1", "Vứt cả chồng (3)", "Hủy"])


func test_eat_button_consumes_one_and_closes() -> void:
	watch_signals(EventBus)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	_menu.get_buttons()[0].pressed.emit()
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 2)
	assert_false(_menu.is_open())
	assert_signal_emitted_with_parameters(EventBus, "item_consumed", [BERRY])


func test_cancel_button_closes_without_eating() -> void:
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	_menu.get_buttons()[_menu.get_buttons().size() - 1].pressed.emit()
	assert_false(_menu.is_open())
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 3)


func _button_texts() -> Array[String]:
	var texts: Array[String] = []
	for button: Button in _menu.get_buttons():
		texts.append(button.text)
	return texts


func _press(text: String) -> void:
	for button: Button in _menu.get_buttons():
		if button.text == text:
			button.pressed.emit()
			return
	fail_test("Không có nút '%s' trong %s" % [text, _button_texts()])


func test_drop_one_from_stack() -> void:
	watch_signals(Inventory)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	_press("Vứt 1")
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 2)
	assert_false(_menu.is_open())
	assert_signal_emitted_with_parameters(Inventory, "item_dropped", [BERRY, 1])


func test_drop_whole_stack() -> void:
	watch_signals(Inventory)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	_press("Vứt cả chồng (3)")
	assert_true(Inventory.is_slot_empty(BERRY_SLOT))
	assert_signal_emitted_with_parameters(Inventory, "item_dropped", [BERRY, 3])


func test_single_material_shows_one_drop_button() -> void:
	var twig: ItemData = ItemDB.get_item(&"twig")
	Inventory.set_slot(BERRY_SLOT, twig, 1)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	assert_eq(_button_texts(), ["Vứt ra đất", "Hủy"], "Đồ không ăn được vẫn có menu để vứt")
	_press("Vứt ra đất")
	assert_true(Inventory.is_slot_empty(BERRY_SLOT), "Vật liệu vứt luôn, không hỏi lại")


func test_drop_tool_asks_for_confirmation() -> void:
	watch_signals(Inventory)
	_menu.open_for_slot(0, SLOT_RECT)
	assert_eq(Inventory.get_slot_item(0), MACHETE)
	assert_eq(_button_texts(), ["Vứt ra đất", "Hủy"])
	_press("Vứt ra đất")
	assert_true(_menu.is_open(), "Công cụ phải xác nhận")
	assert_eq(_menu.get_title(), "Vứt dao rựa?")
	assert_eq(_button_texts(), ["Vứt dao rựa", "Hủy"])
	await wait_process_frames(2)
	assert_true(_menu.get_buttons()[1].has_focus(), "Bước xác nhận chọn sẵn Hủy")
	assert_eq(Inventory.get_slot_item(0), MACHETE, "Chưa xác nhận thì chưa vứt")
	_press("Vứt dao rựa")
	assert_true(Inventory.is_slot_empty(0))
	assert_signal_emitted_with_parameters(Inventory, "item_dropped", [MACHETE, 1])


func test_cancel_tool_confirmation_keeps_tool() -> void:
	_menu.open_for_slot(0, SLOT_RECT)
	_press("Vứt ra đất")
	_press("Hủy")
	assert_false(_menu.is_open())
	assert_eq(Inventory.get_slot_item(0), MACHETE)


func test_no_menu_for_empty_slot() -> void:
	_menu.open_for_slot(20, SLOT_RECT)
	assert_false(_menu.is_open())


func test_closes_when_slot_item_changes() -> void:
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	Inventory.move_slot(BERRY_SLOT, 15)
	assert_false(_menu.is_open(), "Món đã bị kéo đi chỗ khác thì đóng menu")


func test_escape_closes_menu() -> void:
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	var event: InputEventAction = InputEventAction.new()
	event.action = &"pause"
	event.pressed = true
	_menu._unhandled_input(event)
	assert_false(_menu.is_open())
