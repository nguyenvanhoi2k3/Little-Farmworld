class_name KeyHints
extends HBoxContainer
## Hàng nút phím tắt ở góc trái dưới màn hình: mỗi nút là một hình (túi, búa + cưa, giày)
## với ô tên phím bên trong (Tab, C, Shift). Rê chuột vào thì hiện tên chức năng.
## Bấm chuột vào nút = bấm phím đó (phát InputEventAction), nên túi đồ và menu chế tạo
## mở được cả bằng chuột lẫn bàn phím mà không cần biết tới nhau.
## Action giữ phím (chạy nhanh) chỉ hiện để người chơi biết, không bấm được.
## Tên phím đọc từ InputMap (đổi phím thì gọi refresh()); chữ mô tả là key dịch "KEYHINT_<ACTION>".
## Dựng một lần lúc vào cảnh, không cập nhật mỗi khung.
## Khi đang ở chế độ đặt công trình (Structures.placement_mode_changed) hiện thêm gợi ý ngắn
## "Chuột trái: đặt · Esc: hủy" bên phải hàng nút (key dịch KEYHINT_PLACE, tên phím từ InputMap).

## Các action hiện trên hàng, từ trái sang phải.
@export var actions: Array[StringName] = [
	&"inventory",
	&"craft",
	&"sprint",
]
## Action bấm chuột được (mở/đóng bảng). Action còn lại chỉ để xem.
@export var clickable_actions: Array[StringName] = [
	&"inventory",
	&"craft",
]
## Hình của từng action (ảnh tạm sinh bằng scripts/tools/generate_hud_icons.gd).
@export var icons: Dictionary[StringName, Texture2D] = {
	&"inventory": preload("res://art/placeholder/hud/bag.png"),
	&"craft": preload("res://art/placeholder/hud/craft.png"),
	&"sprint": preload("res://art/placeholder/hud/sprint.png"),
}
@export var button_size: Vector2 = Vector2(84.0, 84.0)
## Khoảng chừa quanh hình bên trong nút (trái, trên, phải, dưới; pixel).
@export var icon_margins: Vector4 = Vector4(8.0, 3.0, 8.0, 23.0)
## Nền ô tên phím bên trong nút.
@export var keycap_style: StyleBox
## Nền ô chỉ để xem (không bấm được). Để trống thì dùng nền nút thường của theme.
@export var badge_style: StyleBox
@export var key_font_size: int = 14
@export var key_color: Color = Color(1.0, 0.94, 0.82)
## Nền ô gợi ý chế độ đặt. Để trống thì dùng keycap_style.
@export var place_hint_style: StyleBox
@export var place_hint_font_size: int = 16
## Action đặt và action hủy hiện trong gợi ý chế độ đặt.
@export var place_action: StringName = &"use_tool"
@export var cancel_action: StringName = &"pause"

var _items: Dictionary[StringName, Control] = {}
var _key_labels: Dictionary[StringName, Label] = {}
var _place_hint: PanelContainer
var _place_label: Label


func _ready() -> void:
	refresh()
	Structures.placement_mode_changed.connect(_on_placement_mode_changed)


## Dựng lại hàng nút (gọi lại khi người chơi đổi phím).
func refresh() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_items.clear()
	_key_labels.clear()
	for action: StringName in actions:
		var key_text: String = InteractPrompt.action_key_text(action)
		if key_text.is_empty():
			continue
		var item: Control = _create_item(action, key_text)
		_items[action] = item
		add_child(item)
	_place_hint = _create_place_hint()
	add_child(_place_hint)
	_place_hint.visible = Structures.is_placing()


## Mỗi nút dạng "tên phím|key dịch", dùng cho test.
func get_entries() -> Array[String]:
	var result: Array[String] = []
	for action: StringName in _items:
		result.append("%s|%s" % [_key_labels[action].text, _items[action].tooltip_text])
	return result


## Gợi ý chế độ đặt đang hiện không.
func is_place_hint_shown() -> bool:
	return _place_hint != null and _place_hint.visible


func get_place_hint_text() -> String:
	return _place_label.text if _place_label != null else ""


## Chữ gợi ý chế độ đặt, tên phím đọc từ InputMap.
func place_hint_text() -> String:
	return tr("KEYHINT_PLACE").format({
		"place": InteractPrompt.action_key_text(place_action),
		"cancel": InteractPrompt.action_key_text(cancel_action),
	})


## Nút của action (Button nếu bấm được, Panel nếu chỉ để xem), hoặc null.
func get_item(action: StringName) -> Control:
	return _items.get(action) as Control


static func label_key(action: StringName) -> String:
	return "KEYHINT_%s" % String(action).to_upper()


## Bấm chuột vào nút: phát sự kiện như vừa bấm rồi thả phím của action.
func press_action(action: StringName) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


func _create_item(action: StringName, key_text: String) -> Control:
	var item: Control
	if clickable_actions.has(action):
		var button: Button = Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(press_action.bind(action))
		item = button
	else:
		var badge: Panel = Panel.new()
		var style: StyleBox = badge_style
		if style == null:
			style = get_theme_stylebox(&"normal", &"Button")
		badge.add_theme_stylebox_override(&"panel", style)
		item = badge
	item.custom_minimum_size = button_size
	item.tooltip_text = label_key(action)
	item.add_child(_create_icon(action))
	item.add_child(_create_keycap(action, key_text))
	return item


func _create_icon(action: StringName) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.texture = icons.get(action) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = icon_margins.x
	icon.offset_top = icon_margins.y
	icon.offset_right = -icon_margins.z
	icon.offset_bottom = -icon_margins.w
	return icon


func _create_keycap(action: StringName, key_text: String) -> PanelContainer:
	var keycap: PanelContainer = PanelContainer.new()
	keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if keycap_style != null:
		keycap.add_theme_stylebox_override(&"panel", keycap_style)
	var label: Label = Label.new()
	label.text = key_text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", key_font_size)
	label.add_theme_color_override(&"font_color", key_color)
	keycap.add_child(label)
	keycap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	keycap.grow_horizontal = Control.GROW_DIRECTION_BOTH
	keycap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keycap.offset_bottom = -5.0
	keycap.offset_top = -5.0
	_key_labels[action] = label
	return keycap


func _create_place_hint() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style: StyleBox = place_hint_style if place_hint_style != null else keycap_style
	if style != null:
		panel.add_theme_stylebox_override(&"panel", style)
	_place_label = Label.new()
	_place_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_place_label.text = place_hint_text()
	_place_label.add_theme_font_size_override(&"font_size", place_hint_font_size)
	_place_label.add_theme_color_override(&"font_color", key_color)
	panel.add_child(_place_label)
	return panel


func _on_placement_mode_changed(data: StructureData) -> void:
	if _place_hint != null:
		_place_hint.visible = data != null
