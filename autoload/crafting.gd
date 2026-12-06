extends Node
## Crafting (autoload): kiểm tra và thực hiện công thức chế tạo (RecipeData, tra bằng RecipeDB).
## Làm đồ là giao dịch trọn vẹn qua Inventory.trade(): không đủ đồ hay túi không đủ chỗ thì không trừ gì.
##
## Trạm chế tạo: node nào làm trạm thì vào group "craft_station" và có
## get_station_id() -> StringName, is_station_active() -> bool.
## Trạm chỉ được quét khi cần kiểm tra (mở menu, bấm làm, túi đổi), không quét mỗi khung.
## Vị trí để dò trạm lấy từ "người làm" (Player tự đăng ký bằng set_crafter).
##
## Gợi ý: lần đầu đủ nguyên liệu cho công thức chưa từng làm thì phát recipe_hinted (mỗi công thức một lần).

signal crafted(recipe: RecipeData, times: int)
signal craft_failed(recipe: RecipeData, reason: FailReason)
## Menu chế tạo mở hoặc đóng. Khi mở, nhân vật không đi được.
signal menu_toggled(is_open: bool)
## Lần đầu đủ nguyên liệu cho một công thức chưa từng làm (Player hiện chữ gợi ý).
signal recipe_hinted(recipe: RecipeData)

enum FailReason {
	NONE,
	INVALID,
	LOCKED,
	NO_STATION,
	MISSING_INGREDIENTS,
	BAG_FULL,
}

const STATION_GROUP: StringName = &"craft_station"
const KEY_ITEM: String = "item"
const KEY_QTY: String = "qty"

## Bán kính dò trạm chế tạo quanh người làm (pixel).
@export var station_radius: float = 96.0

var _crafter: Node2D
var _menu_open: bool = false
var _hint_queued: bool = false
var _unlocked_ids: Dictionary[StringName, bool] = {}
var _hinted_ids: Dictionary[StringName, bool] = {}
var _crafted_ids: Dictionary[StringName, bool] = {}


func _ready() -> void:
	Inventory.inventory_changed.connect(_queue_hint_check)


## Node có vị trí dùng để dò trạm (Player). null = không có ai, mọi công thức cần trạm đều không làm được.
func set_crafter(crafter: Node2D) -> void:
	_crafter = crafter


func get_crafter() -> Node2D:
	if _crafter != null and not is_instance_valid(_crafter):
		_crafter = null
	return _crafter


func set_menu_open(is_open: bool) -> void:
	if is_open == _menu_open:
		return
	_menu_open = is_open
	menu_toggled.emit(_menu_open)
	if not _menu_open:
		_queue_hint_check()


func is_menu_open() -> bool:
	return _menu_open


func can_craft(recipe: RecipeData, times: int = 1) -> bool:
	return get_fail_reason(recipe, times) == FailReason.NONE


## Lý do không làm được times lần (FailReason.NONE nếu làm được).
## Thứ tự kiểm tra: hợp lệ → đã mở khóa → trạm → nguyên liệu → chỗ trong túi.
func get_fail_reason(recipe: RecipeData, times: int = 1) -> FailReason:
	if recipe == null or not recipe.is_valid() or times <= 0:
		return FailReason.INVALID
	if not is_unlocked(recipe):
		return FailReason.LOCKED
	if not has_station_nearby(recipe.station):
		return FailReason.NO_STATION
	var problem: Inventory.TradeProblem = Inventory.get_trade_problem(
		_removals(recipe, times),
		recipe.result,
		recipe.result_qty * times
	)
	match problem:
		Inventory.TradeProblem.NONE:
			return FailReason.NONE
		Inventory.TradeProblem.MISSING_ITEMS:
			return FailReason.MISSING_INGREDIENTS
		Inventory.TradeProblem.NO_SPACE:
			return FailReason.BAG_FULL
	return FailReason.INVALID


## Số lần làm được tối đa ngay bây giờ (tính cả nguyên liệu, trạm và chỗ trong túi).
## Thử dùng hết nguyên liệu trước (ô trống ra có thể chứa thành phẩm), không được thì tìm nhị phân.
func max_craftable(recipe: RecipeData) -> int:
	if get_fail_reason(recipe, 1) != FailReason.NONE:
		return 0
	var high: int = _max_by_ingredients(recipe)
	if can_craft(recipe, high):
		return high
	var low: int = 1
	while low < high:
		var middle: int = (low + high + 1) >> 1
		if can_craft(recipe, middle):
			low = middle
		else:
			high = middle - 1
	return low


## Làm times lần. Kiểm tra lại, trừ nguyên liệu, cộng thành phẩm trong một giao dịch.
## Không làm được thì phát craft_failed và không đổi gì trong túi.
func craft(recipe: RecipeData, times: int = 1) -> bool:
	var reason: FailReason = get_fail_reason(recipe, times)
	if reason == FailReason.NONE:
		var traded: bool = Inventory.trade(
			_removals(recipe, times),
			recipe.result,
			recipe.result_qty * times
		)
		if not traded:
			reason = FailReason.BAG_FULL
	if reason != FailReason.NONE:
		craft_failed.emit(recipe, reason)
		return false
	_crafted_ids[recipe.id] = true
	_hinted_ids[recipe.id] = true
	AudioManager.play_sfx(&"craft_item")
	crafted.emit(recipe, times)
	return true


## Nguyên liệu còn thiếu để làm times lần: mảng { "item": ItemData, "qty": số còn thiếu }.
func get_missing(recipe: RecipeData, times: int = 1) -> Array[Dictionary]:
	var missing: Array[Dictionary] = []
	if recipe == null:
		return missing
	for ingredient: RecipeIngredient in recipe.ingredients:
		if ingredient == null or ingredient.item == null:
			continue
		var lacking: int = ingredient.qty * times - Inventory.count(ingredient.item)
		if lacking > 0:
			missing.append({
				KEY_ITEM: ingredient.item,
				KEY_QTY: lacking,
			})
	return missing


func has_ingredients(recipe: RecipeData, times: int = 1) -> bool:
	if recipe == null or not recipe.is_valid():
		return false
	for ingredient: RecipeIngredient in recipe.ingredients:
		if Inventory.count(ingredient.item) < ingredient.qty * times:
			return false
	return true


## Trạm đang hoạt động trong bán kính radius quanh position (radius < 0 = station_radius).
## Quét group mỗi lần gọi: chỉ gọi theo sự kiện, không gọi mỗi khung.
func get_nearby_stations(position: Vector2, radius: float = -1.0) -> Array[Node2D]:
	var reach: float = station_radius if radius < 0.0 else radius
	var result: Array[Node2D] = []
	for node: Node in get_tree().get_nodes_in_group(STATION_GROUP):
		var station: Node2D = node as Node2D
		if station == null or not station.is_inside_tree():
			continue
		if not station.has_method(&"is_station_active") or not bool(station.call(&"is_station_active")):
			continue
		if station.global_position.distance_squared_to(position) <= reach * reach:
			result.append(station)
	return result


## Người làm có đang đứng cạnh trạm station_id đang hoạt động không. &"" (chế tay) luôn đúng.
func has_station_nearby(station_id: StringName) -> bool:
	if station_id == RecipeData.STATION_HAND:
		return true
	var crafter: Node2D = get_crafter()
	if crafter == null or not crafter.is_inside_tree():
		return false
	for station: Node2D in get_nearby_stations(crafter.global_position):
		if station.has_method(&"get_station_id") and StringName(station.call(&"get_station_id")) == station_id:
			return true
	return false


func is_unlocked(recipe: RecipeData) -> bool:
	return recipe != null and (recipe.unlocked_by_default or _unlocked_ids.has(recipe.id))


func unlock(recipe_id: StringName) -> void:
	_unlocked_ids[recipe_id] = true


func has_crafted(recipe_id: StringName) -> bool:
	return _crafted_ids.has(recipe_id)


func was_hinted(recipe_id: StringName) -> bool:
	return _hinted_ids.has(recipe_id)


## Gợi ý công thức đầu tiên (theo thứ tự RecipeDB) vừa đủ nguyên liệu mà chưa từng gợi ý hay làm.
## Công thức cần trạm chỉ gợi ý khi đang đứng cạnh trạm. Mỗi lần gọi gợi ý tối đa một công thức.
## Trả về công thức đã gợi ý, hoặc null.
func check_hints() -> RecipeData:
	_hint_queued = false
	if _menu_open:
		return null
	for recipe: RecipeData in RecipeDB.all_recipes():
		if _hinted_ids.has(recipe.id) or _crafted_ids.has(recipe.id) or not is_unlocked(recipe):
			continue
		if not has_ingredients(recipe) or not has_station_nearby(recipe.station):
			continue
		_hinted_ids[recipe.id] = true
		recipe_hinted.emit(recipe)
		return recipe
	return null


## Xóa trạng thái (gợi ý, đã làm, mở khóa). Dùng khi bắt đầu game mới và trong test.
func reset() -> void:
	_unlocked_ids.clear()
	_hinted_ids.clear()
	_crafted_ids.clear()


func to_dict() -> Dictionary:
	return {
		"unlocked": _ids_to_strings(_unlocked_ids),
		"hinted": _ids_to_strings(_hinted_ids),
		"crafted": _ids_to_strings(_crafted_ids),
	}


func from_dict(data: Dictionary) -> void:
	reset()
	_strings_to_ids(data.get("unlocked", []), _unlocked_ids)
	_strings_to_ids(data.get("hinted", []), _hinted_ids)
	_strings_to_ids(data.get("crafted", []), _crafted_ids)


func _queue_hint_check() -> void:
	if _hint_queued:
		return
	_hint_queued = true
	check_hints.call_deferred()


func _removals(recipe: RecipeData, times: int) -> Array[Dictionary]:
	var removals: Array[Dictionary] = []
	for ingredient: RecipeIngredient in recipe.ingredients:
		removals.append({
			Inventory.KEY_ITEM: ingredient.item,
			Inventory.KEY_QTY: ingredient.qty * times,
		})
	return removals


func _max_by_ingredients(recipe: RecipeData) -> int:
	var result: int = -1
	for ingredient: RecipeIngredient in recipe.ingredients:
		@warning_ignore("integer_division")
		var times: int = Inventory.count(ingredient.item) / ingredient.qty
		result = times if result < 0 else mini(result, times)
	return maxi(result, 0)


func _ids_to_strings(ids: Dictionary[StringName, bool]) -> Array[String]:
	var result: Array[String] = []
	for id: StringName in ids:
		result.append(String(id))
	result.sort()
	return result


func _strings_to_ids(values: Variant, target: Dictionary[StringName, bool]) -> void:
	if not values is Array:
		return
	for value: Variant in values:
		var id: StringName = StringName(str(value))
		if id != &"":
			target[id] = true
