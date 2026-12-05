class_name ItemSlotUI
extends PanelContainer
## Một ô hiển thị đồ của Inventory (dùng cho thanh công cụ và túi đồ).
## draggable: kéo thả để chuyển đồ. clickable: bấm để chọn (phát clicked).
## Chuột phải vào ô đồ ăn: ăn 1 món ở ô đó.
## Ô tương tác được thì có hiệu ứng hover, con trỏ bàn tay và tooltip.

signal clicked(index: int)

@export var normal_style: StyleBox
@export var hover_style: StyleBox
@export var selected_style: StyleBox
@export var selected_scale: float = 1.12
@export var bounce_scale: float = 1.24
@export var bounce_duration: float = 0.18
## Phóng to thêm khi di chuột vào (0.06 = 6%).
@export var hover_scale_bonus: float = 0.06
@export var hover_duration: float = 0.1
## Chữ "+8 no, +5 thể lực" bay lên khi ăn từ ô này.
@export var float_text_color: Color = Color(0.6, 0.92, 0.5)
@export var float_text_duration: float = 1.0

var slot_index: int = -1
var draggable: bool = false
var clickable: bool = false

var _selected: bool = false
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


func _gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse == null or not mouse.pressed:
		return
	if mouse.button_index == MOUSE_BUTTON_LEFT and clickable:
		clicked.emit(slot_index)
		accept_event()
	elif mouse.button_index == MOUSE_BUTTON_RIGHT and is_interactive():
		var item: ItemData = Inventory.get_slot_item(slot_index)
		if Inventory.consume_slot(slot_index):
			_bounce()
			_show_floating_text(item.get_food_text())
		accept_event()


func _bounce() -> void:
	if _scale_tween != null:
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", _target_scale() * 0.9, bounce_duration * 0.4)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(self, "scale", _target_scale(), bounce_duration * 0.6)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_floating_text(text: String) -> void:
	if text.is_empty():
		return
	var label: Label = Label.new()
	label.text = text
	label.top_level = true
	label.z_index = 10
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", 18)
	label.add_theme_color_override(&"font_color", float_text_color)
	label.add_theme_color_override(&"font_outline_color", Color(0.12, 0.08, 0.05))
	label.add_theme_constant_override(&"outline_size", 6)
	add_child(label)
	label.reset_size()
	var rect: Rect2 = get_global_rect()
	label.global_position = Vector2(rect.get_center().x - label.size.x * 0.5, rect.position.y - label.size.y)
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 36.0, float_text_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, float_text_duration * 0.5)\
		.set_delay(float_text_duration * 0.5)
	tween.chain().tween_callback(label.queue_free)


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
	if _selected:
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
