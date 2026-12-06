extends GutTest

const INVENTORY_SCRIPT: GDScript = preload("res://autoload/inventory.gd")

var _inventory: Node
var _berry: ItemData
var _stone: ItemData
var _tool: ItemData


func before_each() -> void:
	_inventory = autofree(INVENTORY_SCRIPT.new())
	_berry = _make_item(&"test_berry", 30, ItemData.Category.FOOD)
	_berry.hunger_restore = 8
	_berry.stamina_restore = 5
	_stone = _make_item(&"test_stone", 99, ItemData.Category.MATERIAL)
	_tool = _make_item(&"test_tool", 1, ItemData.Category.TOOL)


func _make_item(id: StringName, max_stack: int, category: ItemData.Category) -> ItemData:
	var item: ItemData = ItemData.new()
	item.id = id
	item.display_name = String(id)
	item.max_stack = max_stack
	item.category = category
	return item


func _fill_all_slots_with_tools() -> void:
	for index: int in INVENTORY_SCRIPT.SLOT_COUNT:
		_inventory.set_slot(index, _tool, 1)


func test_add_merges_into_existing_stack() -> void:
	assert_eq(_inventory.add(_berry, 5), 0)
	assert_eq(_inventory.add(_berry, 7), 0)
	assert_eq(_inventory.get_slot_qty(0), 12, "Gộp vào cùng một ô")
	assert_true(_inventory.is_slot_empty(1))
	assert_eq(_inventory.count(_berry), 12)


func test_add_respects_max_stack() -> void:
	assert_eq(_inventory.add(_berry, 45), 0)
	assert_eq(_inventory.get_slot_qty(0), 30, "Ô đầu đầy ở max_stack 30")
	assert_eq(_inventory.get_slot_qty(1), 15, "Phần dư sang ô kế")


func test_add_merges_before_using_empty_slot() -> void:
	_inventory.set_slot(15, _berry, 10)
	_inventory.add(_berry, 5)
	assert_eq(_inventory.get_slot_qty(15), 15, "Gộp vào ô túi đã có trước khi dùng ô hotbar trống")
	assert_true(_inventory.is_slot_empty(0))


func test_add_fills_hotbar_before_bag() -> void:
	for index: int in 9:
		_inventory.set_slot(index, _tool, 1)
	_inventory.add(_stone, 120)
	assert_eq(_inventory.get_slot_qty(9), 99, "Ô hotbar trống cuối cùng được dùng trước")
	assert_eq(_inventory.get_slot_qty(10), 21, "Phần dư vào ô đầu của túi")


func test_add_overflow_returns_leftover_when_full() -> void:
	_fill_all_slots_with_tools()
	_inventory.set_slot(29, _berry, 25)
	assert_eq(_inventory.add(_berry, 12), 7, "Chỉ cất thêm được 5, thừa 7")
	assert_eq(_inventory.get_slot_qty(29), 30)
	assert_false(_inventory.can_add(_berry))


func test_add_to_full_bag_changes_nothing() -> void:
	_fill_all_slots_with_tools()
	watch_signals(_inventory)
	assert_eq(_inventory.add(_stone, 3), 3)
	assert_signal_not_emitted(_inventory, "inventory_changed")


func test_remove_takes_amount() -> void:
	_inventory.add(_stone, 150)
	assert_true(_inventory.remove(_stone, 60))
	assert_eq(_inventory.count(_stone), 90)
	assert_eq(_inventory.get_slot_qty(0), 90, "Lấy từ ô cuối trước, giữ ô hotbar")
	assert_true(_inventory.is_slot_empty(1))


func test_remove_returns_false_when_not_enough() -> void:
	_inventory.add(_stone, 4)
	assert_false(_inventory.remove(_stone, 5))
	assert_eq(_inventory.count(_stone), 4, "Không đủ thì không trừ gì")
	assert_false(_inventory.remove(_berry, 1))
	assert_true(_inventory.has(_stone, 4))
	assert_false(_inventory.has(_stone, 5))


func test_move_slot_swaps_different_items() -> void:
	_inventory.set_slot(0, _tool, 1)
	_inventory.set_slot(12, _stone, 20)
	_inventory.move_slot(12, 0)
	assert_eq(_inventory.get_slot_item(0), _stone)
	assert_eq(_inventory.get_slot_qty(0), 20)
	assert_eq(_inventory.get_slot_item(12), _tool)


func test_move_slot_into_empty_slot() -> void:
	_inventory.set_slot(3, _stone, 8)
	_inventory.move_slot(3, 20)
	assert_true(_inventory.is_slot_empty(3))
	assert_eq(_inventory.get_slot_qty(20), 8)


func test_move_slot_merges_same_item_with_leftover() -> void:
	_inventory.set_slot(10, _berry, 20)
	_inventory.set_slot(11, _berry, 25)
	_inventory.move_slot(11, 10)
	assert_eq(_inventory.get_slot_qty(10), 30, "Gộp tới max_stack")
	assert_eq(_inventory.get_slot_qty(11), 15, "Phần thừa ở lại ô cũ")
	_inventory.set_slot(12, _berry, 5)
	_inventory.move_slot(12, 11)
	assert_eq(_inventory.get_slot_qty(11), 20)
	assert_true(_inventory.is_slot_empty(12), "Gộp hết thì ô cũ trống")


func test_select_hotbar_wraps() -> void:
	watch_signals(_inventory)
	_inventory.select_next(-1)
	assert_eq(_inventory.selected_hotbar_index, 9)
	_inventory.select_next(1)
	assert_eq(_inventory.selected_hotbar_index, 0)
	assert_signal_emit_count(_inventory, "selected_changed", 2)


func test_consume_selected_food() -> void:
	_inventory.set_slot(0, _berry, 3)
	watch_signals(EventBus)
	assert_true(_inventory.consume_selected())
	assert_eq(_inventory.get_slot_qty(0), 2)
	assert_signal_emitted_with_parameters(EventBus, "item_consumed", [_berry, 1])


func test_consume_several_at_once() -> void:
	_inventory.set_slot(14, _berry, 5)
	watch_signals(EventBus)
	assert_true(_inventory.consume_slot(14, 3))
	assert_eq(_inventory.get_slot_qty(14), 2)
	assert_signal_emit_count(EventBus, "item_consumed", 1, "Ăn 3 món một lần chỉ phát một signal")
	assert_signal_emitted_with_parameters(EventBus, "item_consumed", [_berry, 3])
	assert_false(_inventory.consume_slot(14, 3), "Không đủ món thì không ăn")
	assert_eq(_inventory.get_slot_qty(14), 2)


func test_consume_selected_ignores_non_food() -> void:
	_inventory.set_slot(0, _tool, 1)
	assert_false(_inventory.consume_selected())
	assert_eq(_inventory.get_slot_qty(0), 1)


func test_consume_slot_in_bag() -> void:
	_inventory.set_slot(0, _tool, 1)
	_inventory.set_slot(14, _berry, 2)
	assert_true(_inventory.consume_slot(14), "Ăn được ô trong túi dù đang cầm dao")
	assert_eq(_inventory.get_slot_qty(14), 1)
	assert_true(_inventory.consume_slot(14))
	assert_true(_inventory.is_slot_empty(14), "Ăn hết thì ô trống")
	assert_false(_inventory.consume_slot(14))
	assert_false(_inventory.consume_slot(0), "Dao không ăn được")


func test_starting_items() -> void:
	_inventory.give_starting_items()
	assert_eq(_inventory.get_slot_item(0).id, &"machete")
	assert_eq(_inventory.get_slot_item(1).id, &"coconut_ladle")
	assert_true(_inventory.is_slot_empty(2))


func test_to_dict_from_dict_roundtrip() -> void:
	var snail: ItemData = ItemDB.get_item(&"raw_snail")
	var bamboo: ItemData = ItemDB.get_item(&"bamboo")
	_inventory.give_starting_items()
	_inventory.set_slot(4, snail, 12)
	_inventory.set_slot(27, bamboo, 99)
	_inventory.select_hotbar(4)
	var data: Dictionary = _inventory.to_dict()
	var restored: Node = autofree(INVENTORY_SCRIPT.new())
	restored.from_dict(data)
	for index: int in INVENTORY_SCRIPT.SLOT_COUNT:
		var original_item: ItemData = _inventory.get_slot_item(index)
		var restored_item: ItemData = restored.get_slot_item(index)
		if original_item == null:
			assert_null(restored_item, "Ô %d phải trống" % index)
			continue
		assert_eq(restored_item.id, original_item.id, "Ô %d cùng item" % index)
		assert_eq(restored.get_slot_qty(index), _inventory.get_slot_qty(index), "Ô %d cùng số lượng" % index)
	assert_eq(restored.selected_hotbar_index, 4)
	assert_eq(restored.to_dict(), data)


func test_drop_from_slot_removes_and_emits() -> void:
	var twig: ItemData = ItemDB.get_item(&"twig")
	_inventory.set_slot(12, twig, 5)
	watch_signals(_inventory)
	assert_true(_inventory.drop_from_slot(12, 2))
	assert_eq(_inventory.get_slot_qty(12), 3)
	assert_signal_emitted_with_parameters(_inventory, "item_dropped", [twig, 2])
	assert_true(_inventory.drop_from_slot(12, 3))
	assert_true(_inventory.is_slot_empty(12))


func test_drop_more_than_slot_has_fails() -> void:
	var twig: ItemData = ItemDB.get_item(&"twig")
	_inventory.set_slot(12, twig, 2)
	watch_signals(_inventory)
	assert_false(_inventory.drop_from_slot(12, 3))
	assert_false(_inventory.drop_from_slot(12, 0))
	assert_false(_inventory.drop_from_slot(25, 1), "Ô rỗng")
	assert_eq(_inventory.get_slot_qty(12), 2)
	assert_signal_not_emitted(_inventory, "item_dropped")
