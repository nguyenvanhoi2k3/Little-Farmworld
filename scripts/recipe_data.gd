class_name RecipeData
extends Resource
## Một công thức chế tạo. Mỗi công thức là một file .tres trong data/recipes/.
## Tên hiển thị lấy từ thành phẩm (result.display_name), không có chữ riêng.

enum Category {
	BASIC,
	BUILDING,
	COOKING,
}

## Trạm "chế tay": không cần đứng cạnh gì.
const STATION_HAND: StringName = &""

@export var id: StringName = &""
@export var result: ItemData
@export_range(1, 999, 1) var result_qty: int = 1
@export var ingredients: Array[RecipeIngredient] = []
## &"" = chế tay; khác rỗng = phải đứng cạnh trạm có id này đang hoạt động (vd. &"campfire").
@export var station: StringName = STATION_HAND
@export var category: Category = Category.BASIC
## Thứ tự trong danh sách của nhóm (nhỏ đứng trước).
@export var sort_order: int = 0
## false = phải mở khóa (Crafting.unlock) mới làm được.
@export var unlocked_by_default: bool = true


func needs_station() -> bool:
	return station != STATION_HAND


## Key dịch tên thành phẩm (UI gọi tr() lúc hiển thị).
func get_display_name() -> String:
	return result.display_name if result != null else String(id)


func get_icon() -> Texture2D:
	return result.icon if result != null else null


func is_valid() -> bool:
	if id == &"" or result == null or result_qty <= 0 or ingredients.is_empty():
		return false
	for ingredient: RecipeIngredient in ingredients:
		if ingredient == null or not ingredient.is_valid():
			return false
	return true
