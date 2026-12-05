extends GutTest

const RIVERBANK_SCENE: PackedScene = preload("res://scenes/world/riverbank.tscn")
const DROP_SLOT: int = 12

var _riverbank: Riverbank
var _player: Player


func before_each() -> void:
	Inventory.give_starting_items()
	_riverbank = add_child_autofree(RIVERBANK_SCENE.instantiate()) as Riverbank
	_player = _riverbank.get_node("Objects/Player") as Player


func after_each() -> void:
	Inventory.give_starting_items()


func _pickups() -> Array[Pickup]:
	var result: Array[Pickup] = []
	for child: Node in _riverbank.get_node("Objects").get_children():
		if child is Pickup and not child.is_queued_for_deletion():
			result.append(child as Pickup)
	return result


func test_dropping_from_bag_throws_pickup_in_front_of_player() -> void:
	var twig: ItemData = ItemDB.get_item(&"twig")
	Inventory.set_slot(DROP_SLOT, twig, 4)
	_player.facing = Vector2.RIGHT
	assert_true(Inventory.drop_from_slot(DROP_SLOT, 4))
	var pickups: Array[Pickup] = _pickups()
	assert_eq(pickups.size(), 1, "Vứt cả chồng thành một vật rơi")
	var pickup: Pickup = pickups[0]
	assert_eq(pickup.item, twig)
	assert_eq(pickup.qty, 4)
	assert_gt(pickup.global_position.x, _player.global_position.x, "Ném ra phía trước mặt")
	assert_true(pickup.is_waiting_for_player_to_leave(), "Không hút lại ngay")
	assert_true(Inventory.is_slot_empty(DROP_SLOT))
