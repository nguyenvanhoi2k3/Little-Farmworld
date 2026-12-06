extends Node
## Structures (autoload): danh sách công trình đã đặt trên bản đồ (bếp lửa, lều…).
## Mỗi công trình là { "uid": int, "id": StringName, "cell": Vector2i, "state": Dictionary }:
## cell là ô neo (góc trên trái của footprint), state là trạng thái riêng của từng loại
## (xem StructureData.make_state). Thời gian trôi (GameClock.time_ticked) được cộng vào state
## ngay tại đây, nên bếp vẫn cháy hết dù không ai nhìn thấy.
##
## Scene thế giới (Riverbank) đăng ký bằng set_world() để kiểm tra địa hình khi đặt,
## và dựng node cho từng công trình khi nghe structure_placed / structure_removed / structures_loaded.

signal structure_placed(uid: int)
signal structure_removed(uid: int)
signal structure_state_changed(uid: int)
## Toàn bộ danh sách vừa thay mới (nạp game, reset): dựng lại node, không hiệu ứng.
signal structures_loaded
## Người chơi vừa dùng lều (xin đi ngủ). TODO(việc 1.9): hệ thống ngủ nghe signal này.
signal tent_used(uid: int)
## Chế độ đặt công trình bật (data là loại đang đặt) hoặc tắt (data = null).
signal placement_mode_changed(data: StructureData)

const CELL_SIZE: int = 64
const KEY_UID: String = "uid"
const KEY_ID: String = "id"
const KEY_CELL: String = "cell"
const KEY_STATE: String = "state"
const KEY_NEXT_UID: String = "next_uid"
const KEY_STRUCTURES: String = "structures"
const NO_UID: int = 0

var _entries: Dictionary[int, Dictionary] = {}
var _cells: Dictionary[Vector2i, int] = {}
var _next_uid: int = 1
var _world: Riverbank
var _placing: StructureData


func _ready() -> void:
	GameClock.time_ticked.connect(_on_time_ticked)


## Scene thế giới dùng để kiểm tra địa hình, tài nguyên và nhân vật khi đặt. null = chỉ kiểm tra
## số lượng và đè công trình khác (dùng trong test).
func set_world(world: Riverbank) -> void:
	_world = world


func get_world() -> Riverbank:
	if _world != null and not is_instance_valid(_world):
		_world = null
	return _world


static func world_to_cell(world_position: Vector2) -> Vector2i:
	return Vector2i((world_position / CELL_SIZE).floor())


## Tâm vùng công trình chiếm khi neo ở anchor (tọa độ thế giới). Node công trình đặt gốc ở đây.
static func footprint_center(data: StructureData, anchor: Vector2i) -> Vector2:
	return (Vector2(anchor) + Vector2(data.footprint) * 0.5) * CELL_SIZE


static func footprint_rect(data: StructureData, anchor: Vector2i) -> Rect2:
	return Rect2(Vector2(anchor) * CELL_SIZE, Vector2(data.footprint) * CELL_SIZE)


## Kiểm tra đặt data neo ở anchor. Thứ tự: hợp lệ → số lượng tối đa → địa hình (nước, bụi)
## → đè công trình khác → đè tài nguyên, nhân vật. Có truy vấn vật lý: chỉ gọi khi ô đổi.
func can_place(data: StructureData, anchor: Vector2i) -> PlaceCheck:
	if data == null or not data.is_valid():
		return PlaceCheck.make(PlaceCheck.Reason.INVALID)
	if data.has_count_limit() and count_of(data.id) >= data.max_count:
		return PlaceCheck.make(PlaceCheck.Reason.MAX_COUNT)
	var cells: Array[Vector2i] = data.get_cells(anchor)
	var world: Riverbank = get_world()
	if world != null:
		var terrain: PlaceCheck.Reason = world.get_terrain_block(cells)
		if terrain != PlaceCheck.Reason.NONE:
			return PlaceCheck.make(terrain)
	for cell: Vector2i in cells:
		if _cells.has(cell):
			return PlaceCheck.make(PlaceCheck.Reason.OVERLAP)
	if world != null:
		var objects: PlaceCheck.Reason = world.get_object_block(footprint_rect(data, anchor))
		if objects != PlaceCheck.Reason.NONE:
			return PlaceCheck.make(objects)
	return PlaceCheck.make(PlaceCheck.Reason.NONE)


## Đặt data neo ở anchor nếu can_place cho phép. Không trừ item (người đặt lo phần đó).
func place(data: StructureData, anchor: Vector2i) -> bool:
	if not can_place(data, anchor).ok:
		return false
	var uid: int = _next_uid
	_next_uid += 1
	_add_entry(uid, data, anchor, data.make_state())
	structure_placed.emit(uid)
	return true


func remove(uid: int) -> void:
	var entry: Dictionary = _entries.get(uid, {})
	if entry.is_empty():
		return
	var data: StructureData = StructureDB.get_data(entry[KEY_ID])
	if data != null:
		for cell: Vector2i in data.get_cells(entry[KEY_CELL]):
			if _cells.get(cell, NO_UID) == uid:
				_cells.erase(cell)
	_entries.erase(uid)
	structure_removed.emit(uid)


## Tháo công trình: gỡ khỏi danh sách và trả nguyên liệu hoàn lại (xem get_refund).
## Không sinh đồ rơi: người tháo lo phần đó.
func dismantle(uid: int) -> Array[Dictionary]:
	var data: StructureData = get_data_of(uid)
	if data == null:
		return []
	var refund: Array[Dictionary] = get_refund(data)
	remove(uid)
	return refund


## Nguyên liệu hoàn lại khi tháo: mỗi dòng công thức × dismantle_refund_ratio, làm tròn xuống;
## nguyên liệu chính (dòng đầu công thức) tối thiểu 1. Mảng { "item": ItemData, "qty": int }.
func get_refund(data: StructureData) -> Array[Dictionary]:
	var refund: Array[Dictionary] = []
	if data == null or data.item == null:
		return refund
	var recipe: RecipeData = RecipeDB.find_by_result(data.item.id)
	if recipe == null:
		refund.append({
			Inventory.KEY_ITEM: data.item,
			Inventory.KEY_QTY: 1,
		})
		return refund
	for index: int in recipe.ingredients.size():
		var ingredient: RecipeIngredient = recipe.ingredients[index]
		var qty: int = floori(ingredient.qty * data.dismantle_refund_ratio + 0.0001)
		if index == 0:
			qty = maxi(qty, 1)
		if qty <= 0:
			continue
		refund.append({
			Inventory.KEY_ITEM: ingredient.item,
			Inventory.KEY_QTY: qty,
		})
	return refund


## Uid của công trình chiếm ô cell, hoặc NO_UID (0).
func get_at(cell: Vector2i) -> int:
	return _cells.get(cell, NO_UID)


func has_structure(uid: int) -> bool:
	return _entries.has(uid)


func count_of(id: StringName) -> int:
	var total: int = 0
	for entry: Dictionary in _entries.values():
		if entry[KEY_ID] == id:
			total += 1
	return total


## Mọi uid đang có, theo thứ tự đặt.
func get_uids() -> Array[int]:
	var uids: Array[int] = []
	for uid: int in _entries:
		uids.append(uid)
	uids.sort()
	return uids


## Bản sao một công trình { uid, id, cell, state }, hoặc {} nếu không có.
func get_entry(uid: int) -> Dictionary:
	return (_entries.get(uid, {}) as Dictionary).duplicate(true)


func get_data_of(uid: int) -> StructureData:
	var entry: Dictionary = _entries.get(uid, {})
	if entry.is_empty():
		return null
	return StructureDB.get_data(entry[KEY_ID])


func get_cell(uid: int) -> Vector2i:
	var entry: Dictionary = _entries.get(uid, {})
	return entry.get(KEY_CELL, Vector2i.ZERO)


## Bản sao trạng thái riêng của công trình (sửa xong thì gọi set_state).
func get_state(uid: int) -> Dictionary:
	var entry: Dictionary = _entries.get(uid, {})
	return (entry.get(KEY_STATE, {}) as Dictionary).duplicate(true)


func set_state(uid: int, state: Dictionary) -> void:
	var entry: Dictionary = _entries.get(uid, {})
	if entry.is_empty() or entry[KEY_STATE] == state:
		return
	entry[KEY_STATE] = state.duplicate(true)
	structure_state_changed.emit(uid)


## Cho thời gian trôi minutes phút game với mọi công trình (GameClock gọi mỗi lần tick).
func advance_minutes(minutes: float) -> void:
	for uid: int in _entries:
		var entry: Dictionary = _entries[uid]
		var data: StructureData = StructureDB.get_data(entry[KEY_ID])
		if data != null and data.advance_state(entry[KEY_STATE], minutes):
			structure_state_changed.emit(uid)


## Người chơi dùng lều: phát tent_used. TODO(việc 1.9): bắt đầu ngủ qua đêm.
func use_tent(uid: int) -> void:
	if has_structure(uid):
		tent_used.emit(uid)


func set_placement_mode(data: StructureData) -> void:
	if data == _placing:
		return
	_placing = data
	placement_mode_changed.emit(_placing)


func get_placement_data() -> StructureData:
	return _placing


func is_placing() -> bool:
	return _placing != null


## Xóa mọi công trình (game mới, test).
func reset() -> void:
	_entries.clear()
	_cells.clear()
	_next_uid = 1
	structures_loaded.emit()


func to_dict() -> Dictionary:
	var saved: Array = []
	for uid: int in get_uids():
		var entry: Dictionary = _entries[uid]
		var cell: Vector2i = entry[KEY_CELL]
		saved.append({
			KEY_UID: uid,
			KEY_ID: String(entry[KEY_ID]),
			KEY_CELL: [cell.x, cell.y],
			KEY_STATE: (entry[KEY_STATE] as Dictionary).duplicate(true),
		})
	return {
		KEY_NEXT_UID: _next_uid,
		KEY_STRUCTURES: saved,
	}


func from_dict(saved: Dictionary) -> void:
	_entries.clear()
	_cells.clear()
	_next_uid = 1
	for value: Variant in saved.get(KEY_STRUCTURES, []):
		if not value is Dictionary:
			continue
		var raw: Dictionary = value
		var uid: int = int(raw.get(KEY_UID, NO_UID))
		var data: StructureData = StructureDB.get_data(StringName(str(raw.get(KEY_ID, ""))))
		var cell_value: Variant = raw.get(KEY_CELL, [])
		if uid <= NO_UID or _entries.has(uid) or data == null or not cell_value is Array or (cell_value as Array).size() != 2:
			push_warning("Bỏ qua công trình không hợp lệ khi nạp: %s" % raw)
			continue
		var cell: Vector2i = Vector2i(int(cell_value[0]), int(cell_value[1]))
		var state: Variant = raw.get(KEY_STATE, {})
		_add_entry(uid, data, cell, data.sanitize_state(state if state is Dictionary else {}))
		_next_uid = maxi(_next_uid, uid + 1)
	_next_uid = maxi(_next_uid, int(saved.get(KEY_NEXT_UID, 1)))
	structures_loaded.emit()


func _add_entry(uid: int, data: StructureData, anchor: Vector2i, state: Dictionary) -> void:
	_entries[uid] = {
		KEY_UID: uid,
		KEY_ID: data.id,
		KEY_CELL: anchor,
		KEY_STATE: state,
	}
	for cell: Vector2i in data.get_cells(anchor):
		_cells[cell] = uid


func _on_time_ticked(_hour: int, _minute: int) -> void:
	advance_minutes(GameClock.TICK_MINUTES)
