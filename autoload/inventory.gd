extends Node
## Inventory (autoload): 30 ô đồ của người chơi.
## Ô 0–9 là thanh công cụ (hotbar), ô 10–29 là túi.
## Mỗi ô là Dictionary { "item": ItemData, "qty": int } hoặc {} nếu rỗng.

signal inventory_changed
signal selected_changed(index: int)
## Túi đồ (UI) mở hoặc đóng. Khi mở, nhân vật không đi được.
signal bag_toggled(is_open: bool)
## Vừa vứt qty món item ra khỏi túi. Player nghe signal này để ném đồ ra đất.
signal item_dropped(item: ItemData, qty: int)

## Lý do trade() không đổi được.
enum TradeProblem {
	NONE,
	INVALID,
	MISSING_ITEMS,
	NO_SPACE,
}

const SLOT_COUNT: int = 30
const HOTBAR_SIZE: int = 10
const KEY_ITEM: String = "item"
const KEY_QTY: String = "qty"
## Đồ khởi đầu: ô (theo phím 1, 2) → id item.
const STARTING_ITEMS: Dictionary = {
	0: &"machete",
	1: &"coconut_ladle",
}

var selected_hotbar_index: int = 0

var _slots: Array[Dictionary] = []
var _bag_open: bool = false


func _init() -> void:
	_reset_slots()


func _ready() -> void:
	give_starting_items()


## Xóa sạch rồi phát đồ khởi đầu.
func give_starting_items() -> void:
	_reset_slots()
	for index: int in STARTING_ITEMS:
		var item: ItemData = ItemDB.get_item(STARTING_ITEMS[index])
		if item != null:
			_slots[index] = _make_slot(item, 1)
	inventory_changed.emit()


func clear() -> void:
	_reset_slots()
	inventory_changed.emit()


func get_slot(index: int) -> Dictionary:
	if not _is_valid_index(index):
		return {}
	return _slots[index].duplicate()


func get_slot_item(index: int) -> ItemData:
	if not _is_valid_index(index) or _slots[index].is_empty():
		return null
	return _slots[index][KEY_ITEM] as ItemData


func get_slot_qty(index: int) -> int:
	if not _is_valid_index(index) or _slots[index].is_empty():
		return 0
	return int(_slots[index][KEY_QTY])


func is_slot_empty(index: int) -> bool:
	return get_slot_item(index) == null


## Đặt thẳng nội dung một ô (dùng cho nạp game và debug). qty <= 0 thì làm rỗng ô.
func set_slot(index: int, item: ItemData, qty: int) -> void:
	if not _is_valid_index(index):
		return
	if item == null or qty <= 0:
		_slots[index] = {}
	else:
		_slots[index] = _make_slot(item, mini(qty, item.max_stack))
	inventory_changed.emit()


## Thêm đồ. Ưu tiên gộp vào ô cùng loại, rồi ô trống hotbar, rồi ô trống túi.
## Trả về số lượng còn thừa khi túi đầy (0 nếu đã cất hết).
func add(item: ItemData, qty: int) -> int:
	if item == null or qty <= 0:
		return maxi(qty, 0)
	var remaining: int = _add_to(_slots, item, qty)
	if remaining != qty:
		inventory_changed.emit()
	return remaining


## Số lượng tối đa của item còn cất thêm được.
func space_for(item: ItemData) -> int:
	return _space_in(_slots, item)


func can_add(item: ItemData, qty: int = 1) -> bool:
	return space_for(item) >= qty


## Bỏ đi qty món. Lấy từ ô cuối túi trước để giữ đồ trên hotbar.
## Trả false (và không đổi gì) nếu không đủ.
func remove(item: ItemData, qty: int) -> bool:
	if item == null or qty <= 0 or count(item) < qty:
		return false
	_remove_from(_slots, item, qty)
	inventory_changed.emit()
	return true


func remove_from_slot(index: int, qty: int) -> bool:
	if qty <= 0 or get_slot_qty(index) < qty:
		return false
	var slot: Dictionary = _slots[index]
	slot[KEY_QTY] = int(slot[KEY_QTY]) - qty
	if int(slot[KEY_QTY]) <= 0:
		_slots[index] = {}
	inventory_changed.emit()
	return true


## Vứt qty món ở ô index ra đất: trừ khỏi ô rồi phát item_dropped.
## Trả false (và không đổi gì) nếu ô không đủ qty món.
func drop_from_slot(index: int, qty: int) -> bool:
	var item: ItemData = get_slot_item(index)
	if item == null or not remove_from_slot(index, qty):
		return false
	item_dropped.emit(item, qty)
	return true


## Đổi đồ trọn gói: bỏ đi removals rồi cất add_qty món add_item.
## removals: mảng { "item": ItemData, "qty": int }. Chỉ đổi khi đủ đồ và túi đủ chỗ (tính cả chỗ
## vừa trống ra sau khi bỏ nguyên liệu); không được thì trả false và không đổi gì.
## Phát inventory_changed đúng một lần.
func trade(removals: Array[Dictionary], add_item: ItemData, add_qty: int) -> bool:
	if not can_trade(removals, add_item, add_qty):
		return false
	for removal: Dictionary in removals:
		_remove_from(_slots, removal[KEY_ITEM], int(removal[KEY_QTY]))
	_add_to(_slots, add_item, add_qty)
	inventory_changed.emit()
	return true


func can_trade(removals: Array[Dictionary], add_item: ItemData, add_qty: int) -> bool:
	return get_trade_problem(removals, add_item, add_qty) == TradeProblem.NONE


## Lý do không đổi được (TradeProblem.NONE nếu đổi được). Thử trên bản sao, không đụng túi thật.
func get_trade_problem(removals: Array[Dictionary], add_item: ItemData, add_qty: int) -> TradeProblem:
	if add_item == null or add_qty <= 0:
		return TradeProblem.INVALID
	var copy: Array[Dictionary] = _copy_slots()
	for removal: Dictionary in removals:
		var item: ItemData = removal.get(KEY_ITEM) as ItemData
		var qty: int = int(removal.get(KEY_QTY, 0))
		if item == null or qty <= 0:
			return TradeProblem.INVALID
		if _count_in(copy, item) < qty:
			return TradeProblem.MISSING_ITEMS
		_remove_from(copy, item, qty)
	if _space_in(copy, add_item) < add_qty:
		return TradeProblem.NO_SPACE
	return TradeProblem.NONE


func count(item: ItemData) -> int:
	return _count_in(_slots, item)


func has(item: ItemData, qty: int = 1) -> bool:
	return count(item) >= qty


## Chuyển đồ từ ô from sang ô to: cùng loại thì gộp (phần thừa ở lại), khác loại thì đổi chỗ.
func move_slot(from: int, to: int) -> void:
	if from == to or not _is_valid_index(from) or not _is_valid_index(to):
		return
	var source: Dictionary = _slots[from]
	if source.is_empty():
		return
	var target: Dictionary = _slots[to]
	if not target.is_empty() and _same_item(source[KEY_ITEM], target[KEY_ITEM]):
		var item: ItemData = target[KEY_ITEM]
		var moved: int = mini(item.max_stack - int(target[KEY_QTY]), int(source[KEY_QTY]))
		if moved <= 0:
			return
		target[KEY_QTY] = int(target[KEY_QTY]) + moved
		source[KEY_QTY] = int(source[KEY_QTY]) - moved
		if int(source[KEY_QTY]) <= 0:
			_slots[from] = {}
	else:
		_slots[from] = target
		_slots[to] = source
	inventory_changed.emit()


func select_hotbar(index: int) -> void:
	var wrapped: int = posmod(index, HOTBAR_SIZE)
	if wrapped == selected_hotbar_index:
		return
	selected_hotbar_index = wrapped
	selected_changed.emit(selected_hotbar_index)


## Chọn ô hotbar kế tiếp (step = 1) hoặc trước đó (step = -1), quay vòng.
func select_next(step: int) -> void:
	select_hotbar(selected_hotbar_index + step)


func get_selected_item() -> ItemData:
	return get_slot_item(selected_hotbar_index)


## Ăn món đang cầm ở hotbar: trừ 1 và phát EventBus.item_consumed.
## Trả false nếu đang không cầm đồ ăn.
func consume_selected() -> bool:
	return consume_slot(selected_hotbar_index)


## Ăn count món ở ô index (hotbar hoặc túi) cùng lúc.
## Trả false (và không đổi gì) nếu ô đó không phải đồ ăn hoặc không đủ count món.
func consume_slot(index: int, count: int = 1) -> bool:
	var item: ItemData = get_slot_item(index)
	if item == null or not item.is_food() or count <= 0 or get_slot_qty(index) < count:
		return false
	remove_from_slot(index, count)
	EventBus.item_consumed.emit(item, count)
	return true


func set_bag_open(is_open: bool) -> void:
	if is_open == _bag_open:
		return
	_bag_open = is_open
	bag_toggled.emit(_bag_open)


func is_bag_open() -> bool:
	return _bag_open


func to_dict() -> Dictionary:
	var slots: Array = []
	for index: int in SLOT_COUNT:
		var item: ItemData = get_slot_item(index)
		if item == null:
			continue
		slots.append({
			"index": index,
			"id": String(item.id),
			"qty": get_slot_qty(index),
		})
	return {
		"selected": selected_hotbar_index,
		"slots": slots,
	}


func from_dict(data: Dictionary) -> void:
	_reset_slots()
	for entry: Variant in data.get("slots", []):
		if not entry is Dictionary:
			continue
		var saved: Dictionary = entry
		var index: int = int(saved.get("index", -1))
		var item: ItemData = ItemDB.get_item(StringName(str(saved.get("id", ""))))
		var qty: int = int(saved.get("qty", 0))
		if not _is_valid_index(index) or item == null or qty <= 0:
			push_warning("Bỏ qua ô đồ không hợp lệ khi nạp: %s" % saved)
			continue
		_slots[index] = _make_slot(item, mini(qty, item.max_stack))
	selected_hotbar_index = clampi(int(data.get("selected", 0)), 0, HOTBAR_SIZE - 1)
	inventory_changed.emit()
	selected_changed.emit(selected_hotbar_index)


func _copy_slots() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for slot: Dictionary in _slots:
		copy.append(slot.duplicate())
	return copy


func _count_in(slots: Array[Dictionary], item: ItemData) -> int:
	if item == null:
		return 0
	var total: int = 0
	for slot: Dictionary in slots:
		if not slot.is_empty() and _same_item(slot[KEY_ITEM], item):
			total += int(slot[KEY_QTY])
	return total


func _space_in(slots: Array[Dictionary], item: ItemData) -> int:
	if item == null:
		return 0
	var space: int = 0
	for slot: Dictionary in slots:
		if slot.is_empty():
			space += item.max_stack
		elif _same_item(slot[KEY_ITEM], item):
			space += maxi(item.max_stack - int(slot[KEY_QTY]), 0)
	return space


## Bỏ qty món khỏi slots, lấy từ ô cuối trước (giữ đồ trên hotbar). Gọi khi đã chắc đủ.
func _remove_from(slots: Array[Dictionary], item: ItemData, qty: int) -> void:
	var remaining: int = qty
	for index: int in range(slots.size() - 1, -1, -1):
		if remaining == 0:
			break
		var slot: Dictionary = slots[index]
		if slot.is_empty() or not _same_item(slot[KEY_ITEM], item):
			continue
		var taken: int = mini(int(slot[KEY_QTY]), remaining)
		slot[KEY_QTY] = int(slot[KEY_QTY]) - taken
		remaining -= taken
		if int(slot[KEY_QTY]) <= 0:
			slots[index] = {}


## Cất qty món vào slots: gộp vào ô cùng loại, rồi ô trống. Trả số còn thừa.
func _add_to(slots: Array[Dictionary], item: ItemData, qty: int) -> int:
	var remaining: int = qty
	for slot: Dictionary in slots:
		if remaining == 0:
			break
		if slot.is_empty() or not _same_item(slot[KEY_ITEM], item):
			continue
		var moved: int = mini(item.max_stack - int(slot[KEY_QTY]), remaining)
		if moved <= 0:
			continue
		slot[KEY_QTY] = int(slot[KEY_QTY]) + moved
		remaining -= moved
	for index: int in slots.size():
		if remaining == 0:
			break
		if not slots[index].is_empty():
			continue
		var moved: int = mini(item.max_stack, remaining)
		slots[index] = _make_slot(item, moved)
		remaining -= moved
	return remaining


func _reset_slots() -> void:
	_slots.clear()
	for index: int in SLOT_COUNT:
		_slots.append({})


func _make_slot(item: ItemData, qty: int) -> Dictionary:
	return {
		KEY_ITEM: item,
		KEY_QTY: qty,
	}


func _same_item(a: ItemData, b: ItemData) -> bool:
	return a != null and b != null and a.id == b.id


func _is_valid_index(index: int) -> bool:
	return index >= 0 and index < SLOT_COUNT
