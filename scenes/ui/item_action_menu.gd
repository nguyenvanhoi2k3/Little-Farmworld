class_name ItemActionMenu
extends Control
## Menu nhỏ thao tác với một ô đồ (mở bằng chuột phải): "Ăn", "Ăn no", vứt đồ, "Hủy"...
## "Ăn no" ăn một lần đủ số món để no đầy (không quá số món trong ô).
## Ô có nhiều món: một nút "Vứt ra đất…" mở bảng gồm ô nhập số lượng + nút "Vứt",
## và nút "Vứt tất cả". Ô một món thì vứt luôn.
## Nghe EventBus.item_menu_requested. Bấm ra ngoài hoặc Esc để đóng.

const CANCEL_TEXT: String = "Hủy"
const DROP_SINGLE_TEXT: String = "Vứt ra đất"
const DROP_MANY_TEXT: String = "Vứt ra đất…"
const DROP_AMOUNT_TEXT: String = "Vứt"
const DROP_ALL_TEXT: String = "Vứt tất cả (%d)"
const KEY_TEXT: String = "text"
const KEY_CALLBACK: String = "callback"

## Khoảng cách giữa menu và ô được bấm (pixel).
@export var gap: float = 10.0
## Khoảng cách tối thiểu tới mép màn hình (pixel).
@export var screen_margin: float = 8.0
@export var open_duration: float = 0.1
## Chữ "+8 no, +5 thể lực" bay lên tại ô sau khi ăn.
@export var float_text_color: Color = Color(0.6, 0.92, 0.5)
@export var float_text_duration: float = 1.0
## Độ rộng ô nhập số lượng vứt (pixel).
@export var amount_box_width: float = 96.0
@export var amount_background_color: Color = Color(0.12, 0.09, 0.07)
@export var amount_border_color: Color = Color(0.55, 0.42, 0.27)
@export var amount_focus_color: Color = Color(0.84, 0.66, 0.4)

var _slot_index: int = -1
var _item: ItemData
var _anchor: Rect2 = Rect2()
var _open_tween: Tween
var _amount_box: SpinBox

@onready var _blocker: Control = %Blocker
@onready var _panel: PanelContainer = %Panel
@onready var _title: Label = %Title
@onready var _buttons: VBoxContainer = %Buttons


func _ready() -> void:
	visible = false
	_blocker.gui_input.connect(_on_blocker_input)
	EventBus.item_menu_requested.connect(open_for_slot)
	Inventory.inventory_changed.connect(_on_inventory_changed)
	Inventory.bag_toggled.connect(_on_bag_toggled)
	Crafting.menu_toggled.connect(_on_bag_toggled)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return visible


func get_slot_index() -> int:
	return _slot_index


func get_title() -> String:
	return _title.text


## Nút đang có trong menu (theo thứ tự, kể cả nút trong dòng nhập số lượng), dùng cho test.
func get_buttons() -> Array[Button]:
	var result: Array[Button] = []
	for child: Node in _buttons.find_children("*", "Button", true, false):
		if not child.is_queued_for_deletion():
			result.append(child as Button)
	return result


## Ô nhập số lượng vứt (null nếu ô chỉ có 1 món).
func get_amount_box() -> SpinBox:
	if _amount_box == null or _amount_box.is_queued_for_deletion():
		return null
	return _amount_box


func open_for_slot(slot_index: int, anchor: Rect2) -> void:
	var item: ItemData = Inventory.get_slot_item(slot_index)
	if item == null:
		return
	var actions: Array[Dictionary] = _actions_for(item, Inventory.get_slot_qty(slot_index))
	if actions.is_empty():
		return
	_slot_index = slot_index
	_item = item
	_anchor = anchor
	_title.text = item.display_name
	_clear_buttons()
	for action: Dictionary in actions:
		_add_button(action[KEY_TEXT], action[KEY_CALLBACK])
	_add_button(CANCEL_TEXT, close)
	visible = true
	_place.call_deferred()
	_focus_first_button.call_deferred()


## Bảng vứt cho ô nhiều món: ô nhập số lượng + "Vứt", "Vứt tất cả", "Hủy".
func show_drop_page() -> void:
	if not visible or _item == null:
		return
	var qty: int = Inventory.get_slot_qty(_slot_index)
	_clear_buttons()
	_add_amount_row(qty)
	_add_button(DROP_ALL_TEXT % qty, _drop.bind(qty))
	_add_button(CANCEL_TEXT, close)
	_place.call_deferred()
	_focus_amount_box.call_deferred()


func close() -> void:
	visible = false
	_slot_index = -1
	_item = null


## Bấm "Vứt ra đất…": đổi sang bảng vứt sau khi nút xử lý xong cú bấm.
func _request_drop_page() -> void:
	show_drop_page.call_deferred()


func _focus_amount_box() -> void:
	var box: SpinBox = get_amount_box()
	if visible and box != null and box.is_inside_tree():
		box.get_line_edit().grab_focus()
		box.get_line_edit().select_all()


func _focus_first_button() -> void:
	var buttons: Array[Button] = get_buttons()
	if visible and not buttons.is_empty() and buttons[0].is_inside_tree():
		buttons[0].grab_focus()


func _actions_for(item: ItemData, qty: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if item.is_food():
		actions.append({
			KEY_TEXT: "Ăn  (%s)" % item.get_food_text(),
			KEY_CALLBACK: _eat.bind(1),
		})
		var portions: int = mini(PlayerStats.portions_to_fill(item), qty)
		if portions > 1:
			actions.append({
				KEY_TEXT: tr("MENU_EAT_FULL").format({
					"count": portions,
					"effect": item.get_food_text(portions),
				}),
				KEY_CALLBACK: _eat.bind(portions),
			})
	if qty > 1:
		actions.append({
			KEY_TEXT: DROP_MANY_TEXT,
			KEY_CALLBACK: _request_drop_page,
		})
	elif qty == 1:
		actions.append({
			KEY_TEXT: DROP_SINGLE_TEXT,
			KEY_CALLBACK: _drop.bind(1),
		})
	return actions


## Vứt qty món của ô đang mở.
func _drop(qty: int) -> void:
	var slot_index: int = _slot_index
	close()
	Inventory.drop_from_slot(slot_index, qty)


## Vứt số lượng đang nhập trong ô số lượng (đã kẹp trong 1..số món của ô).
func _drop_amount() -> void:
	if _amount_box == null:
		return
	_amount_box.apply()
	_drop(int(_amount_box.value))


func _eat(count: int) -> void:
	var slot_index: int = _slot_index
	var item: ItemData = _item
	var anchor: Rect2 = _anchor
	close()
	if Inventory.consume_slot(slot_index, count) and anchor.has_area():
		_spawn_floating_text(item.get_food_text(count), anchor)


func _add_button(text: String, callback: Callable, parent: Control = null) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	(parent if parent != null else _buttons).add_child(button)
	return button


## Dòng [ô số lượng][Vứt]. Enter trong ô số lượng cũng vứt luôn.
func _add_amount_row(max_qty: int) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	_buttons.add_child(row)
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
	line_edit.add_theme_stylebox_override(&"normal", _amount_box_style(amount_border_color))
	line_edit.add_theme_stylebox_override(&"focus", _amount_box_style(amount_focus_color))
	line_edit.text_submitted.connect(_on_amount_submitted)
	row.add_child(_amount_box)
	var button: Button = _add_button(DROP_AMOUNT_TEXT, _drop_amount, row)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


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


func _on_amount_submitted(_text: String) -> void:
	_drop_amount()


func _clear_buttons() -> void:
	_amount_box = null
	for child: Node in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()


func _place() -> void:
	_panel.reset_size()
	var panel_size: Vector2 = _panel.size
	var screen: Rect2 = get_viewport_rect()
	var target: Vector2 = Vector2(
		_anchor.get_center().x - panel_size.x * 0.5,
		_anchor.position.y - panel_size.y - gap
	)
	if target.y < screen.position.y + screen_margin:
		target.y = _anchor.end.y + gap
	target.x = clampf(
		target.x,
		screen.position.x + screen_margin,
		screen.end.x - panel_size.x - screen_margin
	)
	target.y = clampf(
		target.y,
		screen.position.y + screen_margin,
		screen.end.y - panel_size.y - screen_margin
	)
	_panel.position = target
	_panel.pivot_offset = Vector2(panel_size.x * 0.5, panel_size.y)
	if _open_tween != null:
		_open_tween.kill()
	_panel.scale = Vector2.ONE * 0.9
	_panel.modulate.a = 0.0
	_open_tween = create_tween().set_parallel(true)
	_open_tween.tween_property(_panel, "scale", Vector2.ONE, open_duration)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(_panel, "modulate:a", 1.0, open_duration)


func _spawn_floating_text(text: String, anchor: Rect2) -> void:
	if text.is_empty():
		return
	var label: Label = Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", 18)
	label.add_theme_color_override(&"font_color", float_text_color)
	label.add_theme_color_override(&"font_outline_color", Color(0.12, 0.08, 0.05))
	label.add_theme_constant_override(&"outline_size", 6)
	get_parent().add_child(label)
	label.reset_size()
	label.position = Vector2(
		anchor.get_center().x - label.size.x * 0.5,
		anchor.position.y - label.size.y
	)
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 36.0, float_text_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, float_text_duration * 0.5)\
		.set_delay(float_text_duration * 0.5)
	tween.chain().tween_callback(label.queue_free)


func _on_blocker_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.pressed:
		close()
		accept_event()


func _on_inventory_changed() -> void:
	if visible and Inventory.get_slot_item(_slot_index) != _item:
		close()


func _on_bag_toggled(_is_open: bool) -> void:
	close()
