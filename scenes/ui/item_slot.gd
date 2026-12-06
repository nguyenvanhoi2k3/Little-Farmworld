class_name ItemSlotUI
extends PanelContainer
## Một ô hiển thị đồ của Inventory (dùng cho thanh công cụ và túi đồ).
## draggable: kéo thả để chuyển đồ. clickable: bấm để chọn (phát clicked).
## Chuột phải vào ô có đồ: mở menu thao tác (EventBus.item_menu_requested),
## hoặc chọn ô (phát clicked) nếu right_click_selects (trong túi đồ).
## Ô đang được xem chi tiết trong túi đồ có viền riêng (set_inspected).
## Ô tương tác được thì có hiệu ứng hover, con trỏ bàn tay và tooltip.

signal clicked(index: int)

@export var normal_style: StyleBox
@export var hover_style: StyleBox
@export var selected_style: StyleBox
## Viền của ô đang được xem chi tiết trong túi đồ.
@export var inspected_style: StyleBox
@export var selected_scale: float = 1.12
@export var bounce_scale: float = 1.24
@export var bounce_duration: float = 0.18
## Phóng to thêm khi di chuột vào (0.06 = 6%).
@export var hover_scale_bonus: float = 0.06
@export var hover_duration: float = 0.1

var slot_index: int = -1
var draggable: bool = false
var clickable: bool = false
## Chuột phải cũng chọn ô thay vì mở menu thao tác.
var right_click_selects: bool = false

var _selected: bool = false
var _inspected: bool = false
var _hovered: bool = false
var _scale_tween: Tween

@onready var _icon: TextureRect = %Icon
@onready var _qty_label: Label = %QtyLabel
@onready var _key_label: Label = %KeyLabel


func _ready() -> void:
	resized.connect(_update_pivot)
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	_update_pivot()


func setup(index: int, is_draggable: bool, key_hint: String = "", is_clickable: bool = false) -> void:
	slot_index = index
	draggable = is_draggable
	clickable = is_clickable
	mouse_filter = Control.MOUSE_FILTER_STOP if is_interactive() else Control.MOUSE_FILTER_IGNORE
	_key_label.text = key_hint
	_key_label.visible = not key_hint.is_empty()
	refresh()


func is_interactive() -> bool:
	return draggable or clickable


func is_hovered() -> bool:
	return _hovered


func refresh() -> void:
	var item: ItemData = Inventory.get_slot_item(slot_index)
	var qty: int = Inventory.get_slot_qty(slot_index)
	_icon.texture = item.icon if item != null else null
	_qty_label.text = str(qty)
	_qty_label.visible = qty > 1
	tooltip_text = item.display_name if item != null and is_interactive() else ""
	var can_act: bool = clickable or (draggable and item != null)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_act else Control.CURSOR_ARROW


func set_selected(selected: bool, animate: bool) -> void:
	var changed: bool = selected != _selected
	_selected = selected
	_apply_style()
	var target: Vector2 = _target_scale()
	if _scale_tween != null:
		_scale_tween.kill()
	if not animate or not changed:
		scale = target
		return
	_scale_tween = create_tween()
	if selected:
		_scale_tween.tween_property(self, "scale", Vector2.ONE * bounce_scale, bounce_duration * 0.4)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(self, "scale", target, bounce_duration * 0.6)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func set_inspected(inspected: bool) -> void:
	if inspected == _inspected:
		return
	_inspected = inspected
	_apply_style()


func is_inspected() -> bool:
	return _inspected


func _gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse == null or not mouse.pressed:
		return
	if mouse.button_index == MOUSE_BUTTON_LEFT and clickable:
		clicked.emit(slot_index)
		accept_event()
	elif mouse.button_index == MOUSE_BUTTON_RIGHT and right_click_selects:
		clicked.emit(slot_index)
		accept_event()
	elif mouse.button_index == MOUSE_BUTTON_RIGHT and is_interactive():
		if not Inventory.is_slot_empty(slot_index):
			EventBus.item_menu_requested.emit(slot_index, get_global_rect())
		accept_event()


func _set_hovered(hovered: bool) -> void:
	if not is_interactive() or hovered == _hovered:
		return
	_hovered = hovered
	_apply_style()
	if _scale_tween != null:
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", _target_scale(), hover_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _apply_style() -> void:
	var style: StyleBox = normal_style
	if _inspected and inspected_style != null:
		style = inspected_style
	elif _selected:
		style = selected_style
	elif _hovered and hover_style != null:
		style = hover_style
	add_theme_stylebox_override(&"panel", style)


func _target_scale() -> Vector2:
	var base: float = selected_scale if _selected else 1.0
	if _hovered:
		base += hover_scale_bonus
	return Vector2.ONE * base


func _update_pivot() -> void:
	pivot_offset = size * 0.5


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not draggable or Inventory.is_slot_empty(slot_index):
		return null
	var holder: Control = Control.new()
	var preview: TextureRect = TextureRect.new()
	preview.texture = _icon.texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size = Vector2(56.0, 56.0)
	preview.position = -preview.size * 0.5
	preview.modulate.a = 0.85
	holder.add_child(preview)
	set_drag_preview(holder)
	return {
		"type": "inventory_slot",
		"slot_index": slot_index,
	}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not draggable or not data is Dictionary:
		return false
	var payload: Dictionary = data
	return payload.get("type", "") == "inventory_slot"


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var payload: Dictionary = data
	Inventory.move_slot(int(payload["slot_index"]), slot_index)
	if clickable:
		clicked.emit(slot_index)


func _make_custom_tooltip(_for_text: String) -> Object:
	var item: ItemData = Inventory.get_slot_item(slot_index)
	if item == null:
		return null
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	box.add_child(_tooltip_label(item.display_name, 20, Color(1.0, 0.93, 0.78)))
	var description: Label = _tooltip_label(item.description, 15, Color(0.86, 0.84, 0.8))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size = Vector2(260.0, 0.0)
	box.add_child(description)
	if item.is_food():
		box.add_child(_tooltip_label(item.get_food_text(), 15, Color(0.6, 0.9, 0.5)))
	return box


func _tooltip_label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label
