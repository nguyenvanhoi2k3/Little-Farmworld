class_name ItemActionMenu
extends Control
## Menu nhỏ thao tác với một ô đồ (mở bằng chuột phải): "Ăn", "Vứt 1", "Vứt cả chồng", "Hủy"...
## Nghe EventBus.item_menu_requested. Bấm ra ngoài hoặc Esc để đóng.
## Vứt công cụ (dao rựa…) phải xác nhận thêm một bước.

const CANCEL_TEXT: String = "Hủy"
const DROP_SINGLE_TEXT: String = "Vứt ra đất"
const DROP_ONE_TEXT: String = "Vứt 1"
const DROP_ALL_TEXT: String = "Vứt cả chồng (%d)"
const CONFIRM_TITLE: String = "Vứt %s?"
const CONFIRM_TEXT: String = "Vứt %s"

## Khoảng cách giữa menu và ô được bấm (pixel).
@export var gap: float = 10.0
## Khoảng cách tối thiểu tới mép màn hình (pixel).
@export var screen_margin: float = 8.0
@export var open_duration: float = 0.1
## Chữ "+8 no, +5 thể lực" bay lên tại ô sau khi ăn.
@export var float_text_color: Color = Color(0.6, 0.92, 0.5)
@export var float_text_duration: float = 1.0

var _slot_index: int = -1
var _item: ItemData
var _anchor: Rect2 = Rect2()
var _open_tween: Tween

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


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return visible


func get_slot_index() -> int:
	return _slot_index


## Nút đang có trong menu (theo thứ tự), dùng cho test.
func get_buttons() -> Array[Button]:
	var result: Array[Button] = []
	for child: Node in _buttons.get_children():
		if child is Button and not child.is_queued_for_deletion():
			result.append(child as Button)
	return result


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
	_show(item.display_name, actions)


func get_title() -> String:
	return _title.text


func close() -> void:
	visible = false
	_slot_index = -1
	_item = null


## focus_cancel: chọn sẵn nút "Hủy" (dùng cho bước xác nhận, tránh lỡ tay nhấn Enter).
func _show(title: String, actions: Array[Dictionary], focus_cancel: bool = false) -> void:
	_title.text = title
	_clear_buttons()
	for action: Dictionary in actions:
		_add_button(action["text"], action["callback"])
	_add_button(CANCEL_TEXT, close)
	visible = true
	_place.call_deferred()
	_focus_button.call_deferred(focus_cancel)


func _focus_button(last: bool) -> void:
	var buttons: Array[Button] = get_buttons()
	if not visible or buttons.is_empty():
		return
	var button: Button = buttons[buttons.size() - 1] if last else buttons[0]
	if button.is_inside_tree():
		button.grab_focus()


func _actions_for(item: ItemData, qty: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if item.is_food():
		actions.append(_action("Ăn  (%s)" % item.get_food_text(), _eat))
	if qty > 1:
		actions.append(_action(DROP_ONE_TEXT, _drop.bind(1)))
		actions.append(_action(DROP_ALL_TEXT % qty, _drop.bind(qty)))
	elif qty == 1:
		actions.append(_action(DROP_SINGLE_TEXT, _drop.bind(1)))
	return actions


func _action(text: String, callback: Callable) -> Dictionary:
	return {
		"text": text,
		"callback": callback,
	}


## Vứt qty món của ô đang mở. Công cụ thì hỏi xác nhận trước.
func _drop(qty: int) -> void:
	if _item != null and _item.category == ItemData.Category.TOOL:
		var item_name: String = _item.display_name.to_lower()
		_show(CONFIRM_TITLE % item_name, [_action(CONFIRM_TEXT % item_name, _confirm_drop.bind(qty))], true)
		return
	_confirm_drop(qty)


func _confirm_drop(qty: int) -> void:
	var slot_index: int = _slot_index
	close()
	Inventory.drop_from_slot(slot_index, qty)


func _eat() -> void:
	var slot_index: int = _slot_index
	var item: ItemData = _item
	var anchor: Rect2 = _anchor
	close()
	if Inventory.consume_slot(slot_index) and anchor.has_area():
		_spawn_floating_text(item.get_food_text(), anchor)


func _add_button(text: String, callback: Callable) -> void:
	var button: Button = Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	_buttons.add_child(button)


func _clear_buttons() -> void:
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
