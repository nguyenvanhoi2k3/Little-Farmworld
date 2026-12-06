class_name ItemDetailPanel
extends PanelContainer
## Bảng chi tiết bên phải túi đồ: hình, tên, loại, số lượng, mô tả, tác dụng của ô đang chọn,
## và các nút thao tác ở dưới: Ăn, Ăn no ×N, [số lượng][Vứt], Vứt toàn bộ.
## Chỉ dựng lại nút khi món, số lượng hoặc số món cần để no đổi (không dựng lại mỗi khung).
## Túi đổi thì làm mới ở cuối khung (call_deferred), để không xóa nút đang xử lý cú bấm.

const CATEGORY_KEYS: Dictionary = {
	ItemData.Category.FOOD: "CATEGORY_FOOD",
	ItemData.Category.MATERIAL: "CATEGORY_MATERIAL",
	ItemData.Category.TOOL: "CATEGORY_TOOL",
	ItemData.Category.SEED: "CATEGORY_SEED",
	ItemData.Category.PLACEABLE: "CATEGORY_PLACEABLE",
}

## Độ rộng ô nhập số lượng vứt (pixel).
@export var amount_box_width: float = 96.0
@export var amount_background_color: Color = Color(0.12, 0.09, 0.07)
@export var amount_border_color: Color = Color(0.55, 0.42, 0.27)
@export var amount_focus_color: Color = Color(0.84, 0.66, 0.4)
## Chữ "+16 no…" bay lên sau khi ăn.
@export var float_text_color: Color = Color(0.6, 0.92, 0.5)
@export var float_text_duration: float = 1.0

var _slot_index: int = -1
var _shown_key: String = ""
var _refresh_queued: bool = false
var _amount_box: SpinBox
var _amount_normal_style: StyleBoxFlat
var _amount_focus_style: StyleBoxFlat

@onready var _icon: TextureRect = %DetailIcon
@onready var _name: Label = %DetailName
@onready var _category: Label = %DetailCategory
@onready var _qty: Label = %DetailQty
@onready var _description: Label = %DetailDescription
@onready var _effect: Label = %DetailEffect
@onready var _empty_hint: Label = %EmptyHint
@onready var _actions: VBoxContainer = %DetailActions


func _ready() -> void:
	_amount_normal_style = _amount_box_style(amount_border_color)
	_amount_focus_style = _amount_box_style(amount_focus_color)
	Inventory.inventory_changed.connect(_queue_refresh)
	refresh()


func get_slot_index() -> int:
	return _slot_index


## Xem ô index (-1 = không chọn ô nào).
func show_slot(index: int) -> void:
	_slot_index = index
	refresh()


func get_item_name() -> String:
	return _name.text if _name.visible else ""


## Nút thao tác đang có (theo thứ tự, kể cả nút trong dòng số lượng), dùng cho test.
func get_buttons() -> Array[Button]:
	var result: Array[Button] = []
	for child: Node in _actions.find_children("*", "Button", true, false):
		if not child.is_queued_for_deletion():
			result.append(child as Button)
	return result


## Ô nhập số lượng vứt (null nếu ô chỉ có 1 món hoặc trống).
func get_amount_box() -> SpinBox:
	if _amount_box == null or _amount_box.is_queued_for_deletion():
		return null
	return _amount_box


func refresh() -> void:
	_refresh_queued = false
	var item: ItemData = Inventory.get_slot_item(_slot_index)
	var qty: int = Inventory.get_slot_qty(_slot_index)
	var portions: int = _portions_for(item, qty)
	var key: String = "%s|%d|%d" % [String(item.id) if item != null else "", qty, portions]
	if key == _shown_key:
		return
	_shown_key = key
	var has_item: bool = item != null
	_empty_hint.visible = not has_item
	_icon.visible = has_item
	_name.visible = has_item
	_category.visible = has_item
	_qty.visible = has_item
	_description.visible = has_item and not item.description.is_empty()
	_effect.visible = has_item and item.is_food()
	_clear_actions()
	if not has_item:
		return
	_icon.texture = item.icon
	_name.text = tr(item.display_name)
	_category.text = tr(CATEGORY_KEYS.get(item.category, ""))
	_qty.text = tr("INV_QTY").format({"count": qty})
	_description.text = tr(item.description)
	_effect.text = item.get_food_text()
	_build_actions(item, qty, portions)


func _queue_refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	refresh.call_deferred()


func _portions_for(item: ItemData, qty: int) -> int:
	if item == null or not item.is_food():
		return 0
	return mini(PlayerStats.portions_to_fill(item), qty)


func _build_actions(item: ItemData, qty: int, portions: int) -> void:
	if item.is_food():
		_add_button(tr("INV_EAT").format({"effect": item.get_food_text()}), _eat.bind(1))
		if portions > 1:
			var text: String = tr("MENU_EAT_FULL").format({
				"count": portions,
				"effect": item.get_food_text(portions),
			})
			_add_button(text, _eat.bind(portions))
	if qty > 1:
		_add_amount_row(qty)
		_add_button(tr("INV_DROP_ALL").format({"count": qty}), _drop.bind(qty))
	else:
		_add_button(tr("INV_DROP_ONE"), _drop.bind(1))


func _eat(count: int) -> void:
	var item: ItemData = Inventory.get_slot_item(_slot_index)
	if item == null:
		return
	if Inventory.consume_slot(_slot_index, count):
		_spawn_floating_text(item.get_food_text(count))


func _drop(qty: int) -> void:
	Inventory.drop_from_slot(_slot_index, qty)


## Vứt số lượng đang nhập (đã kẹp trong 1..số món của ô).
func _drop_amount() -> void:
	if get_amount_box() == null:
		return
	_amount_box.apply()
	_drop(int(_amount_box.value))


func _on_amount_submitted(_text: String) -> void:
	_drop_amount()


func _add_button(text: String, callback: Callable, parent: Control = null) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(callback)
	(parent if parent != null else _actions).add_child(button)
	return button


## Dòng [ô số lượng][Vứt]. Enter trong ô số lượng cũng vứt luôn.
func _add_amount_row(max_qty: int) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	_actions.add_child(row)
	_amount_box = SpinBox.new()
	_amount_box.min_value = 1
	_amount_box.max_value = max_qty
	_amount_box.step = 1
	_amount_box.rounded = true
	_amount_box.value = 1
	_amount_box.select_all_on_focus = true
	_amount_box.custom_minimum_size = Vector2(amount_box_width, 0.0)
	_amount_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var line_edit: LineEdit = _amount_box.get_line_edit()
	line_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line_edit.add_theme_stylebox_override(&"normal", _amount_normal_style)
	line_edit.add_theme_stylebox_override(&"focus", _amount_focus_style)
	line_edit.text_submitted.connect(_on_amount_submitted)
	row.add_child(_amount_box)
	var button: Button = _add_button(tr("INV_DROP"), _drop_amount, row)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _clear_actions() -> void:
	_amount_box = null
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()


func _amount_box_style(border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = amount_background_color
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style


func _spawn_floating_text(text: String) -> void:
	if text.is_empty() or not is_inside_tree():
		return
	var label: Label = Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", 20)
	label.add_theme_color_override(&"font_color", float_text_color)
	label.add_theme_color_override(&"font_outline_color", Color(0.12, 0.08, 0.05))
	label.add_theme_constant_override(&"outline_size", 6)
	label.top_level = true
	add_child(label)
	label.reset_size()
	var anchor: Vector2 = _icon.get_global_rect().get_center()
	label.global_position = anchor - label.size * 0.5
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 40.0, float_text_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, float_text_duration * 0.5)\
		.set_delay(float_text_duration * 0.5)
	tween.chain().tween_callback(label.queue_free)
