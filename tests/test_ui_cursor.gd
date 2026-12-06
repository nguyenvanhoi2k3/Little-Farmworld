extends GutTest

const INVENTORY_UI_SCENE: PackedScene = preload("res://scenes/ui/inventory_ui.tscn")
const MENU_SCENE: PackedScene = preload("res://scenes/ui/item_action_menu.tscn")
const BERRY: ItemData = preload("res://data/items/wild_berry.tres")
const BERRY_SLOT: int = 3


func before_each() -> void:
	Inventory.give_starting_items()
	Inventory.set_slot(BERRY_SLOT, BERRY, 5)


func after_each() -> void:
	Inventory.set_bag_open(false)
	GameClock.resume()
	Inventory.give_starting_items()


func _assert_clickables_use_hand(root: Node) -> void:
	var checked: int = 0
	for node: Node in root.find_children("*", "Control", true, false):
		var control: Control = node as Control
		var clickable: bool = control is BaseButton or control is SpinBox
		if not clickable:
			continue
		checked += 1
		assert_eq(
			control.mouse_default_cursor_shape,
			Control.CURSOR_POINTING_HAND,
			"%s phải dùng con trỏ bàn tay" % root.get_path_to(control)
		)
	assert_gt(checked, 0, "Có ít nhất một nút để kiểm tra")


func test_inventory_ui_buttons_use_pointing_hand() -> void:
	var ui: InventoryUI = add_child_autofree(INVENTORY_UI_SCENE.instantiate()) as InventoryUI
	ui.open()
	_assert_clickables_use_hand(ui)


func test_inventory_detail_buttons_use_pointing_hand() -> void:
	var ui: InventoryUI = add_child_autofree(INVENTORY_UI_SCENE.instantiate()) as InventoryUI
	ui.open()
	ui.inspect_slot(BERRY_SLOT)
	assert_not_null(ui.get_detail().get_amount_box())
	_assert_clickables_use_hand(ui.get_detail())


func test_action_menu_buttons_use_pointing_hand() -> void:
	var holder: CanvasLayer = CanvasLayer.new()
	add_child_autofree(holder)
	var menu: ItemActionMenu = MENU_SCENE.instantiate() as ItemActionMenu
	holder.add_child(menu)
	menu.open_for_slot(BERRY_SLOT, Rect2(Vector2(600.0, 600.0), Vector2(72.0, 72.0)))
	_assert_clickables_use_hand(menu)
	menu.show_drop_page()
	assert_not_null(menu.get_amount_box())
	_assert_clickables_use_hand(menu)


func test_filled_slots_use_pointing_hand() -> void:
	var ui: InventoryUI = add_child_autofree(INVENTORY_UI_SCENE.instantiate()) as InventoryUI
	ui.open()
	for node: Node in ui.find_children("*", "ItemSlotUI", true, false):
		var slot: ItemSlotUI = node as ItemSlotUI
		if Inventory.is_slot_empty(slot.slot_index):
			continue
		assert_eq(slot.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, "Ô %d có đồ" % slot.slot_index)


func test_drag_cursor_is_valid() -> void:
	var ui: InventoryUI = add_child_autofree(INVENTORY_UI_SCENE.instantiate()) as InventoryUI
	assert_not_null(ui.drag_cursor, "Có con trỏ bàn tay nắm khi kéo")
	var size: Vector2 = ui.drag_cursor.get_size()
	assert_true(size.x <= 256.0 and size.y <= 256.0, "Con trỏ tùy chỉnh tối đa 256px")
	assert_true(Rect2(Vector2.ZERO, size).has_point(ui.drag_cursor_hotspot), "Hotspot nằm trong ảnh")
	assert_has(InventoryUI.DRAG_CURSOR_SHAPES, Input.CURSOR_CAN_DROP)
	assert_has(InventoryUI.DRAG_CURSOR_SHAPES, Input.CURSOR_FORBIDDEN)
