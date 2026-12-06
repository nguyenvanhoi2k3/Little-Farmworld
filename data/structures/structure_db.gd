class_name StructureDB
extends RefCounted
## Tra loại công trình theo id hoặc theo item. Tự nạp mọi file .tres trong data/structures/ ở lần gọi đầu.
## Thêm công trình mới: tạo file .tres (StructureData) trong thư mục này, không cần sửa code.

const STRUCTURES_DIR: String = "res://data/structures/"

static var _by_id: Dictionary[StringName, StructureData] = {}
static var _by_item: Dictionary[StringName, StructureData] = {}
static var _loaded: bool = false


static func get_data(id: StringName) -> StructureData:
	_ensure_loaded()
	return _by_id.get(id) as StructureData


## Công trình đặt ra từ item, hoặc null nếu item không đặt xuống được.
static func for_item(item: ItemData) -> StructureData:
	if item == null:
		return null
	_ensure_loaded()
	return _by_item.get(item.id) as StructureData


static func all_structures() -> Array[StructureData]:
	_ensure_loaded()
	var result: Array[StructureData] = []
	for data: StructureData in _by_id.values():
		result.append(data)
	return result


static func reload() -> void:
	_by_id.clear()
	_by_item.clear()
	_loaded = false
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for file_name: String in ResourceLoader.list_directory(STRUCTURES_DIR):
		if not file_name.ends_with(".tres"):
			continue
		var data: StructureData = load(STRUCTURES_DIR + file_name) as StructureData
		if data == null or not data.is_valid():
			push_warning("Bỏ qua file công trình không hợp lệ: %s" % file_name)
			continue
		if _by_id.has(data.id):
			push_warning("Trùng id công trình '%s' (%s)" % [data.id, file_name])
			continue
		_by_id[data.id] = data
		_by_item[data.item.id] = data
