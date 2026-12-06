class_name CraftMenu
extends Control
## Menu chế tạo (phím craft, mặc định C), cùng bố cục với túi đồ:
## bên trái danh sách công thức theo tab nhóm (Cơ bản / Xây dựng / Nấu ăn),
## bên phải bảng chi tiết công thức đang chọn (nguyên liệu "có/cần", nơi làm) và các nút Làm, Làm 5, Làm tối đa.
## Nút làm luôn bấm được; làm không được thì hiện lý do (thiếu gì, túi đầy, cần trạm).
## Khi mở: dừng đồng hồ, nhân vật đứng yên, túi đồ đóng lại (phím túi đồ chuyển sang túi đồ).
## Danh sách và nguyên liệu chỉ làm mới khi mở menu, khi túi đổi hoặc sau khi làm (không làm mỗi khung).

const CATEGORY_TAB_KEYS: Dictionary = {
	RecipeData.Category.BASIC: "CRAFT_TAB_BASIC",
	RecipeData.Category.BUILDING: "CRAFT_TAB_BUILDING",
	RecipeData.Category.COOKING: "CRAFT_TAB_COOKING",
}
const STATION_HAND_KEY: String = "CRAFT_STATION_HAND"
## Số lần của nút "Làm 5".
const BATCH_TIMES: int = 5

@export var anim_duration: float = 0.15
@export var slide_distance: float = 24.0

@export_group("Rows")
@export var row_height: float = 60.0
@export var row_icon_size: float = 44.0
## Độ mờ của dòng/tab/nút không làm được (1 = sáng như thường).
@export_range(0.1, 1.0, 0.05) var dim_alpha: float = 0.45
@export_range(0.1, 1.0, 0.05) var blocked_button_alpha: float = 0.7
@export var ingredient_icon_size: float = 40.0
@export var ingredient_ok_color: Color = Color(1.0, 0.94, 0.82)
@export var ingredient_missing_color: Color = Color(1.0, 0.55, 0.5)
@export var ingredient_name_color: Color = Color(0.78, 0.72, 0.62)

@export_group("Craft feedback")
## Nơi icon thành phẩm bay về sau khi làm (thanh công cụ). Để trống thì bay xuống giữa đáy màn hình.
@export var fly_target: Control
@export var fly_duration: float = 0.55
@export var pop_scale: float = 1.3
@export var pop_duration: float = 0.18
## Số icon bay tạo sẵn để dùng lại (bấm làm liên tục không tạo node mới).
@export_range(1, 8, 1) var fly_pool_size: int = 4
@export var deny_flash_color: Color = Color(1.0, 0.75, 0.7)

var _open: bool = false
var _tween: Tween
var _tab: RecipeData.Category = RecipeData.Category.BASIC
var _selected: RecipeData
var _rows: Dictionary[StringName, Button] = {}
var _row_group: ButtonGroup = ButtonGroup.new()
var _tab_buttons: Dictionary[RecipeData.Category, Button] = {}
var _ingredient_rows: Array[HBoxContainer] = []
var _fly_icons: Array[TextureRect] = []
var _next_fly: int = 0
var _pop_tween: Tween
var _deny_tween: Tween
var _refresh_queued: bool = false
var _station_ok: Dictionary[StringName, bool] = {}

@onready var _slide: Control = %Slide
@onready var _close_button: Button = %CloseButton
@onready var _recipe_list: VBoxContainer = %RecipeList
@onready var _station_note: Label = %StationNote
@onready var _icon: TextureRect = %DetailIcon
@onready var _name: Label = %DetailName
@onready var _makes: Label = %DetailMakes
@onready var _description: Label = %DetailDescription
@onready var _ingredients: VBoxContainer = %Ingredients
@onready var _station: Label = %DetailStation
@onready var _reason: Label = %Reason
@onready var _make_one: Button = %MakeOne
@onready var _make_batch: Button = %MakeBatch
@onready var _make_max: Button = %MakeMax
@onready var _footer: Label = %Footer


func _ready() -> void:
	visible = false
	modulate.a = 0.0
	_tab_buttons = {
		RecipeData.Category.BASIC: %TabBasic,
		RecipeData.Category.BUILDING: %TabBuilding,
		RecipeData.Category.COOKING: %TabCooking,
	}
	for category: RecipeData.Category in _tab_buttons:
		var tab: Button = _tab_buttons[category]
		tab.text = CATEGORY_TAB_KEYS[category]
		tab.pressed.connect(set_tab.bind(category))
	for recipe: RecipeData in RecipeDB.all_recipes():
		_rows[recipe.id] = _create_row(recipe)
	for i: int in fly_pool_size:
		_fly_icons.append(_create_fly_icon())
	_close_button.pressed.connect(close)
	_make_one.pressed.connect(_try_craft.bind(1))
	_make_batch.pressed.connect(_try_craft.bind(BATCH_TIMES))
	_make_max.pressed.connect(_try_craft_max)
	_icon.resized.connect(_update_icon_pivot)
	Inventory.inventory_changed.connect(_queue_refresh)
	Inventory.bag_toggled.connect(_on_bag_toggled)
	_show_tab(_tab)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"craft"):
		toggle()
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _open


func toggle() -> void:
	if _open:
		close()
	else:
		open()


func open() -> void:
	if _open:
		return
	_open = true
	Crafting.set_menu_open(true)
	GameClock.pause()
	_footer.text = tr("CRAFT_FOOTER").format({
		"bag": InteractPrompt.action_key_text(&"inventory"),
		"craft": InteractPrompt.action_key_text(&"craft"),
	})
	refresh()
	visible = true
	AudioManager.play_sfx(&"craft_menu_open")
	_animate(1.0, 0.0, false)


func close() -> void:
	if not _open:
		return
	_open = false
	Crafting.set_menu_open(false)
	GameClock.resume()
	AudioManager.play_sfx(&"craft_menu_close")
	_animate(0.0, slide_distance, true)


func get_tab() -> RecipeData.Category:
	return _tab


func set_tab(category: RecipeData.Category) -> void:
	if category != _tab:
		AudioManager.play_sfx(&"craft_tab")
	_show_tab(category)


func get_selected_recipe() -> RecipeData:
	return _selected


func select_recipe(recipe: RecipeData) -> void:
	if recipe == null or not _rows.has(recipe.id):
		return
	if recipe.category != _tab:
		_show_tab(recipe.category)
	if recipe != _selected:
		AudioManager.play_sfx(&"select_recipe")
	_selected = recipe
	_mark_selected_row()
	_refresh_detail()


func get_row(recipe_id: StringName) -> Button:
	return _rows.get(recipe_id) as Button


## Dòng công thức đang sáng (làm được ngay).
func is_row_lit(recipe_id: StringName) -> bool:
	var row: Button = get_row(recipe_id)
	return row != null and is_equal_approx(row.modulate.a, 1.0)


func is_tab_lit(category: RecipeData.Category) -> bool:
	return is_equal_approx(_tab_buttons[category].modulate.a, 1.0)


func is_station_note_shown() -> bool:
	return _station_note.visible


## Chữ "có/cần" của từng nguyên liệu đang hiện, vd. ["4/8", "3/3"].
func get_ingredient_counts() -> Array[String]:
	var result: Array[String] = []
	for row: HBoxContainer in _ingredient_rows:
		if row.visible:
			result.append((row.get_child(1) as Label).text)
	return result


func is_ingredient_missing(index: int) -> bool:
	var label: Label = _ingredient_rows[index].get_child(1) as Label
	return label.get_theme_color(&"font_color") == ingredient_missing_color


func get_reason_text() -> String:
	return _reason.text if _reason.visible else ""


func get_make_buttons() -> Array[Button]:
	return [_make_one, _make_batch, _make_max]


## Làm mới danh sách, tab và bảng chi tiết ngay (dò trạm một lần cho mỗi loại trạm).
func refresh() -> void:
	_refresh_queued = false
	_update_station_cache()
	for recipe_id: StringName in _rows:
		var row: Button = _rows[recipe_id]
		var recipe: RecipeData = RecipeDB.get_recipe(recipe_id)
		row.modulate.a = 1.0 if Crafting.can_craft(recipe) else dim_alpha
	var cooking_ok: bool = _category_station_ok(RecipeData.Category.COOKING)
	_tab_buttons[RecipeData.Category.COOKING].modulate.a = 1.0 if cooking_ok else dim_alpha
	_station_note.visible = not _category_station_ok(_tab)
	_station_note.text = _station_need_text(_first_missing_station(_tab))
	_refresh_detail()


func _show_tab(category: RecipeData.Category) -> void:
	_tab = category
	for tab_category: RecipeData.Category in _tab_buttons:
		_tab_buttons[tab_category].set_pressed_no_signal(tab_category == category)
	var first: RecipeData = null
	for recipe_id: StringName in _rows:
		var recipe: RecipeData = RecipeDB.get_recipe(recipe_id)
		var in_tab: bool = recipe.category == category
		_rows[recipe_id].visible = in_tab
		if in_tab and first == null:
			first = recipe
	_station_note.visible = not _category_station_ok(category)
	_station_note.text = _station_need_text(_first_missing_station(category))
	if _selected == null or _selected.category != category:
		_selected = first
	_mark_selected_row()
	_refresh_detail()


func _mark_selected_row() -> void:
	for recipe_id: StringName in _rows:
		_rows[recipe_id].set_pressed_no_signal(_selected != null and recipe_id == _selected.id)


func _refresh_detail() -> void:
	var recipe: RecipeData = _selected
	var has_recipe: bool = recipe != null
	_icon.visible = has_recipe
	_name.visible = has_recipe
	_makes.visible = has_recipe
	_station.visible = has_recipe
	for button: Button in get_make_buttons():
		button.visible = has_recipe
	if not has_recipe:
		_description.text = ""
		_reason.visible = false
		_show_ingredients(null)
		return
	_icon.texture = recipe.get_icon()
	_name.text = tr(recipe.get_display_name())
	_makes.text = tr("CRAFT_MAKES").format({"count": recipe.result_qty})
	_description.text = tr(recipe.result.description)
	_station.text = tr("CRAFT_STATION").format({"station": _station_name(recipe.station)})
	_show_ingredients(recipe)
	var max_times: int = Crafting.max_craftable(recipe)
	_make_one.text = tr("CRAFT_MAKE_ONE")
	_make_batch.text = tr("CRAFT_MAKE_COUNT").format({"count": BATCH_TIMES})
	_make_max.text = tr("CRAFT_MAKE_MAX").format({"count": max_times})
	_make_one.modulate.a = 1.0 if max_times >= 1 else blocked_button_alpha
	_make_batch.modulate.a = 1.0 if max_times >= BATCH_TIMES else blocked_button_alpha
	_make_max.modulate.a = 1.0 if max_times >= 1 else blocked_button_alpha
	_show_reason(reason_text(recipe, 1))


func _show_ingredients(recipe: RecipeData) -> void:
	var count: int = recipe.ingredients.size() if recipe != null else 0
	while _ingredient_rows.size() < count:
		_ingredient_rows.append(_create_ingredient_row())
	for index: int in _ingredient_rows.size():
		var row: HBoxContainer = _ingredient_rows[index]
		row.visible = index < count
		if not row.visible:
			continue
		var ingredient: RecipeIngredient = recipe.ingredients[index]
		var have: int = Inventory.count(ingredient.item)
		var icon: TextureRect = row.get_child(0) as TextureRect
		var amount: Label = row.get_child(1) as Label
		var item_name: Label = row.get_child(2) as Label
		icon.texture = ingredient.item.icon
		amount.text = tr("CRAFT_INGREDIENT_COUNT").format({
			"have": have,
			"need": ingredient.qty,
		})
		var color: Color = ingredient_ok_color if have >= ingredient.qty else ingredient_missing_color
		amount.add_theme_color_override(&"font_color", color)
		item_name.text = tr(ingredient.item.display_name)


## Câu giải thích vì sao chưa làm được times lần ("" nếu làm được).
func reason_text(recipe: RecipeData, times: int) -> String:
	match Crafting.get_fail_reason(recipe, times):
		Crafting.FailReason.MISSING_INGREDIENTS:
			var parts: PackedStringArray = []
			for missing: Dictionary in Crafting.get_missing(recipe, times):
				var item: ItemData = missing[Crafting.KEY_ITEM]
				parts.append(tr("CRAFT_MISSING_ITEM").format({
					"name": tr(item.display_name),
					"count": int(missing[Crafting.KEY_QTY]),
				}))
			return tr("CRAFT_MISSING").format({"items": ", ".join(parts)})
		Crafting.FailReason.BAG_FULL:
			return tr("CRAFT_BAG_FULL")
		Crafting.FailReason.NO_STATION:
			return _station_need_text(recipe.station)
		Crafting.FailReason.LOCKED:
			return tr("CRAFT_LOCKED")
		Crafting.FailReason.INVALID:
			return tr("CRAFT_INVALID")
	return ""


func _try_craft(times: int) -> void:
	var recipe: RecipeData = _selected
	if recipe == null:
		return
	var reason: String = reason_text(recipe, times)
	if Crafting.craft(recipe, times):
		refresh()
		_play_craft_effect(recipe)
		return
	_show_reason(reason)
	_flash_reason()
	AudioManager.play_sfx(&"craft_denied")


func _try_craft_max() -> void:
	if _selected == null:
		return
	_try_craft(maxi(Crafting.max_craftable(_selected), 1))


func _show_reason(text: String) -> void:
	_reason.text = text
	_reason.visible = not text.is_empty()


func _flash_reason() -> void:
	if _deny_tween != null:
		_deny_tween.kill()
	_reason.modulate = deny_flash_color * 1.4
	_deny_tween = create_tween()
	_deny_tween.tween_property(_reason, "modulate", Color.WHITE, 0.35)


## Icon thành phẩm nảy lên rồi một bản sao bay về thanh công cụ.
func _play_craft_effect(recipe: RecipeData) -> void:
	if _pop_tween != null:
		_pop_tween.kill()
	_icon.scale = Vector2.ONE
	_pop_tween = create_tween()
	_pop_tween.tween_property(_icon, "scale", Vector2.ONE * pop_scale, pop_duration * 0.4)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(_icon, "scale", Vector2.ONE, pop_duration * 0.6)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var fly: TextureRect = _fly_icons[_next_fly]
	_next_fly = (_next_fly + 1) % _fly_icons.size()
	fly.texture = recipe.get_icon()
	fly.size = _icon.size
	fly.pivot_offset = fly.size * 0.5
	fly.global_position = _icon.global_position
	fly.scale = Vector2.ONE
	fly.modulate.a = 1.0
	fly.visible = true
	var target: Vector2 = _fly_target_position() - fly.size * 0.5
	var tween: Tween = fly.create_tween().set_parallel(true)
	tween.tween_property(fly, "global_position", target, fly_duration)\
		.set_delay(pop_duration * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(fly, "scale", Vector2.ONE * 0.45, fly_duration)\
		.set_delay(pop_duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(fly, "modulate:a", 0.0, fly_duration * 0.3)\
		.set_delay(pop_duration * 0.5 + fly_duration * 0.7)
	tween.chain().tween_callback(fly.hide)


func _fly_target_position() -> Vector2:
	if fly_target != null and fly_target.is_visible_in_tree():
		return fly_target.get_global_rect().get_center()
	var view: Rect2 = get_viewport_rect()
	return Vector2(view.size.x * 0.5, view.size.y - 80.0)


func _animate(alpha: float, offset_y: float, hide_after: bool) -> void:
	if _tween != null:
		_tween.kill()
	if not hide_after:
		modulate.a = 0.0
		_slide.position.y = slide_distance
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", alpha, anim_duration)
	_tween.tween_property(_slide, "position:y", offset_y, anim_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if hide_after:
		_tween.chain().tween_callback(hide)


func _queue_refresh() -> void:
	if not _open or _refresh_queued:
		return
	_refresh_queued = true
	refresh.call_deferred()


## Mở túi đồ (phím túi đồ) thì đóng menu chế tạo: hai bảng không mở cùng lúc.
func _on_bag_toggled(is_open: bool) -> void:
	if is_open:
		close()


func _update_station_cache() -> void:
	_station_ok.clear()
	for recipe_id: StringName in _rows:
		var station: StringName = RecipeDB.get_recipe(recipe_id).station
		if not _station_ok.has(station):
			_station_ok[station] = Crafting.has_station_nearby(station)


## Mọi công thức của nhóm đều có trạm cần thiết ở gần (nhóm không cần trạm thì luôn đúng).
func _category_station_ok(category: RecipeData.Category) -> bool:
	return _first_missing_station(category) == RecipeData.STATION_HAND


func _first_missing_station(category: RecipeData.Category) -> StringName:
	for recipe_id: StringName in _rows:
		var recipe: RecipeData = RecipeDB.get_recipe(recipe_id)
		if recipe.category != category or not recipe.needs_station():
			continue
		if not _station_ok.get(recipe.station, false):
			return recipe.station
	return RecipeData.STATION_HAND


func _station_name(station: StringName) -> String:
	if station == RecipeData.STATION_HAND:
		return tr(STATION_HAND_KEY)
	return tr("STATION_%s" % String(station).to_upper())


func _station_need_text(station: StringName) -> String:
	if station == RecipeData.STATION_HAND:
		return ""
	return tr("STATION_%s_NEED" % String(station).to_upper())


func _update_icon_pivot() -> void:
	_icon.pivot_offset = _icon.size * 0.5


func _create_row(recipe: RecipeData) -> Button:
	var row: Button = Button.new()
	row.toggle_mode = true
	row.button_group = _row_group
	row.focus_mode = Control.FOCUS_NONE
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.custom_minimum_size = Vector2(0.0, row_height)
	row.pressed.connect(select_recipe.bind(recipe))
	var box: HBoxContainer = HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 12)
	row.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 10.0
	box.offset_right = -14.0
	var icon: TextureRect = TextureRect.new()
	icon.texture = recipe.get_icon()
	icon.custom_minimum_size = Vector2.ONE * row_icon_size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var title: Label = Label.new()
	title.text = recipe.get_display_name()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_size_override(&"font_size", 19)
	box.add_child(title)
	var qty: Label = Label.new()
	qty.text = tr("CRAFT_ROW_QTY").format({"count": recipe.result_qty})
	qty.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	qty.add_theme_font_size_override(&"font_size", 17)
	qty.add_theme_color_override(&"font_color", ingredient_name_color)
	box.add_child(qty)
	_recipe_list.add_child(row)
	return row


func _create_ingredient_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 10)
	var icon: TextureRect = TextureRect.new()
	icon.custom_minimum_size = Vector2.ONE * ingredient_icon_size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var amount: Label = Label.new()
	amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	amount.add_theme_font_size_override(&"font_size", 20)
	row.add_child(amount)
	var item_name: Label = Label.new()
	item_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_name.add_theme_font_size_override(&"font_size", 16)
	item_name.add_theme_color_override(&"font_color", ingredient_name_color)
	row.add_child(item_name)
	_ingredients.add_child(row)
	return row


func _create_fly_icon() -> TextureRect:
	var fly: TextureRect = TextureRect.new()
	fly.top_level = true
	fly.visible = false
	fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fly.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fly.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fly.z_index = 10
	add_child(fly)
	return fly
