class_name ItemDB
extends RefCounted
## Tra vật phẩm theo id. Tự nạp mọi file .tres trong data/items/ ở lần gọi đầu.
## Thêm item mới: tạo file .tres (ItemData) trong thư mục này, không cần sửa code.

const ITEMS_DIR: String = "res://data/items/"

static var _items: Dictionary = {}
static var _loaded: bool = false


static func get_item(id: StringName) -> ItemData:
	_ensure_loaded()
	return _items.get(id) as ItemData


static func has_item(id: StringName) -> bool:
	_ensure_loaded()
	return _items.has(id)


static func all_items() -> Array[ItemData]:
	_ensure_loaded()
	var result: Array[ItemData] = []
	for item: ItemData in _items.values():
		result.append(item)
	return result


static func reload() -> void:
	_items.clear()
	_loaded = false
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for file_name: String in ResourceLoader.list_directory(ITEMS_DIR):
		if not file_name.ends_with(".tres"):
			continue
		var item: ItemData = load(ITEMS_DIR + file_name) as ItemData
		if item == null or item.id == &"":
			push_warning("Bỏ qua file item không hợp lệ: %s" % file_name)
			continue
		if _items.has(item.id):
			push_warning("Trùng id item '%s' (%s)" % [item.id, file_name])
			continue
		_items[item.id] = item
