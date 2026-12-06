class_name RecipeIngredient
extends Resource
## Một dòng nguyên liệu của công thức chế tạo: qty món item.

@export var item: ItemData
@export_range(1, 999, 1) var qty: int = 1


func is_valid() -> bool:
	return item != null and qty > 0
