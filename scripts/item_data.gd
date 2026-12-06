class_name ItemData
extends Resource
## Định nghĩa một loại vật phẩm. Mỗi item là một file .tres trong data/items/.

enum Category {
	FOOD,
	MATERIAL,
	TOOL,
	SEED,
	PLACEABLE,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var category: Category = Category.MATERIAL
@export_range(1, 999, 1) var max_stack: int = 99

@export_group("Food")
## Số điểm no hồi lại khi ăn.
@export var hunger_restore: int = 0
## Số điểm thể lực hồi lại khi ăn.
@export var stamina_restore: int = 0
## Xác suất bị đau bụng khi ăn (0–1), cho đồ ăn sống.
@export_range(0.0, 1.0, 0.01) var sick_chance: float = 0.0

func is_food() -> bool:
	return category == Category.FOOD


## Đặt xuống thế giới được. Loại công trình tương ứng tra bằng StructureDB.for_item(item).
func is_placeable() -> bool:
	return category == Category.PLACEABLE


## Dòng mô tả tác dụng khi ăn count món, ví dụ "+8 no, +5 thể lực". Rỗng nếu không phải đồ ăn.
func get_food_text(count: int = 1) -> String:
	if not is_food():
		return ""
	var parts: PackedStringArray = []
	if hunger_restore != 0:
		parts.append("%+d no" % (hunger_restore * count))
	if stamina_restore != 0:
		parts.append("%+d thể lực" % (stamina_restore * count))
	return ", ".join(parts)
