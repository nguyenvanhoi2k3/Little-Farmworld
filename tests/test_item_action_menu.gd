extends GutTest

const MENU_SCENE: PackedScene = preload("res://scenes/ui/item_action_menu.tscn")
const BERRY: ItemData = preload("res://data/items/wild_berry.tres")
const MACHETE: ItemData = preload("res://data/items/machete.tres")
const BERRY_SLOT: int = 3
const SLOT_RECT: Rect2 = Rect2(Vector2(600.0, 900.0), Vector2(72.0, 72.0))

var _menu: ItemActionMenu


func before_each() -> void:
	PlayerStats.reset()
	Inventory.give_starting_items()
	Inventory.set_slot(BERRY_SLOT, BERRY, 3)
	var holder: CanvasLayer = CanvasLayer.new()
	add_child_autofree(holder)
	_menu = MENU_SCENE.instantiate() as ItemActionMenu
	holder.add_child(_menu)


func after_each() -> void:
	Inventory.give_starting_items()
	PlayerStats.reset()


func test_right_click_request_opens_menu_without_eating() -> void:
	EventBus.item_menu_requested.emit(BERRY_SLOT, SLOT_RECT)
	assert_true(_menu.is_open())
	assert_eq(_menu.get_slot_index(), BERRY_SLOT)
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 3, "Mở menu chưa ăn gì")
	var texts: Array[String] = []
	for button: Button in _menu.get_buttons():
		texts.append(button.text)
	assert_eq(texts, ["Ăn  (+8 no, +5 thể lực)", "Vứt ra đất…", "Hủy"], "No đầy thì không có Ăn no")


func test_eat_full_eats_enough_to_fill() -> void:
	TranslationServer.set_locale("vi")
	PlayerStats.set_values(100.0, 84.0, 100.0, 100.0)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	_press("Ăn no ×2  (+16 no, +10 thể lực)")
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 1, "Thiếu 16 no: ăn 2 quả 8 no")
	assert_eq(PlayerStats.hunger, 100.0)
	assert_false(_menu.is_open())


func test_eat_full_never_more_than_stack() -> void:
	TranslationServer.set_locale("vi")
	PlayerStats.set_values(100.0, 10.0, 100.0, 100.0)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	_press("Ăn no ×3  (+24 no, +15 thể lực)")
	assert_true(Inventory.is_slot_empty(BERRY_SLOT))


func test_eat_button_consumes_one_and_closes() -> void:
	watch_signals(EventBus)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	_menu.get_buttons()[0].pressed.emit()
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 2)
	assert_false(_menu.is_open())
	assert_signal_emitted_with_parameters(EventBus, "item_consumed", [BERRY, 1])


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


func test_drop_button_opens_drop_page() -> void:
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	assert_null(_menu.get_amount_box(), "Menu chính chỉ có một nút vứt")
	_press("Vứt ra đất…")
	await get_tree().process_frame
	assert_not_null(_menu.get_amount_box())
	assert_eq(_button_texts(), ["Vứt", "Vứt tất cả (3)", "Hủy"])


func test_drop_amount_from_stack() -> void:
	watch_signals(Inventory)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	_menu.show_drop_page()
	var amount_box: SpinBox = _menu.get_amount_box()
	assert_not_null(amount_box, "Ô nhiều món có ô nhập số lượng")
	assert_eq(amount_box.value, 1.0, "Mặc định vứt 1")
	assert_eq(amount_box.max_value, 3.0, "Tối đa bằng số món trong ô")
	amount_box.get_line_edit().text = "2"
	_press("Vứt")
	assert_eq(Inventory.get_slot_qty(BERRY_SLOT), 1)
	assert_false(_menu.is_open())
	assert_signal_emitted_with_parameters(Inventory, "item_dropped", [BERRY, 2])


func test_typed_amount_is_clamped_and_enter_drops() -> void:
	watch_signals(Inventory)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	_menu.show_drop_page()
	var line_edit: LineEdit = _menu.get_amount_box().get_line_edit()
	line_edit.text = "99"
	line_edit.text_submitted.emit(line_edit.text)
	assert_true(Inventory.is_slot_empty(BERRY_SLOT), "Nhập quá số đang có thì vứt hết số đang có")
	assert_signal_emitted_with_parameters(Inventory, "item_dropped", [BERRY, 3])


func test_drop_all() -> void:
	watch_signals(Inventory)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	_menu.show_drop_page()
	_press("Vứt tất cả (3)")
	assert_true(Inventory.is_slot_empty(BERRY_SLOT))
	assert_signal_emitted_with_parameters(Inventory, "item_dropped", [BERRY, 3])


func test_single_item_shows_one_drop_button() -> void:
	var twig: ItemData = ItemDB.get_item(&"twig")
	Inventory.set_slot(BERRY_SLOT, twig, 1)
	_menu.open_for_slot(BERRY_SLOT, SLOT_RECT)
	assert_eq(_button_texts(), ["Vứt ra đất", "Hủy"], "Đồ không ăn được vẫn có menu để vứt")
	assert_null(_menu.get_amount_box(), "Một món thì không cần ô số lượng")
	_press("Vứt ra đất")
	assert_true(Inventory.is_slot_empty(BERRY_SLOT))


func test_drop_tool_without_confirmation() -> void:
	watch_signals(Inventory)
	_menu.open_for_slot(0, SLOT_RECT)
	assert_eq(Inventory.get_slot_item(0), MACHETE)
	_press("Vứt ra đất")
	assert_false(_menu.is_open(), "Không có bước xác nhận")
	assert_true(Inventory.is_slot_empty(0))
	assert_signal_emitted_with_parameters(Inventory, "item_dropped", [MACHETE, 1])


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
