class_name RecipeDB
extends RefCounted
## Tra công thức chế tạo. Tự nạp mọi file .tres trong data/recipes/ ở lần gọi đầu.
## Thêm công thức mới: tạo file .tres (RecipeData) trong thư mục này, không cần sửa code.

const RECIPES_DIR: String = "res://data/recipes/"

static var _recipes: Dictionary[StringName, RecipeData] = {}
static var _sorted: Array[RecipeData] = []
static var _loaded: bool = false


static func get_recipe(id: StringName) -> RecipeData:
	_ensure_loaded()
	return _recipes.get(id) as RecipeData


static func has_recipe(id: StringName) -> bool:
	_ensure_loaded()
	return _recipes.has(id)


## Mọi công thức, xếp theo nhóm rồi sort_order rồi id. Trả bản sao.
static func all_recipes() -> Array[RecipeData]:
	_ensure_loaded()
	return _sorted.duplicate()


## Công thức đầu tiên làm ra item có id item_id, hoặc null.
static func find_by_result(item_id: StringName) -> RecipeData:
	_ensure_loaded()
	for recipe: RecipeData in _sorted:
		if recipe.result.id == item_id:
			return recipe
	return null


static func by_category(category: RecipeData.Category) -> Array[RecipeData]:
	_ensure_loaded()
	var result: Array[RecipeData] = []
	for recipe: RecipeData in _sorted:
		if recipe.category == category:
			result.append(recipe)
	return result


static func reload() -> void:
	_recipes.clear()
	_sorted.clear()
	_loaded = false
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for file_name: String in ResourceLoader.list_directory(RECIPES_DIR):
		if not file_name.ends_with(".tres"):
			continue
		var recipe: RecipeData = load(RECIPES_DIR + file_name) as RecipeData
		if recipe == null or not recipe.is_valid():
			push_warning("Bỏ qua file công thức không hợp lệ: %s" % file_name)
			continue
		if _recipes.has(recipe.id):
			push_warning("Trùng id công thức '%s' (%s)" % [recipe.id, file_name])
			continue
		_recipes[recipe.id] = recipe
		_sorted.append(recipe)
	_sorted.sort_custom(_compare)


static func _compare(a: RecipeData, b: RecipeData) -> bool:
	if a.category != b.category:
		return a.category < b.category
	if a.sort_order != b.sort_order:
		return a.sort_order < b.sort_order
	return String(a.id) < String(b.id)
