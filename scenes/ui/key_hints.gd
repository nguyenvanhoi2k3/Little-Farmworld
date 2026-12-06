class_name KeyHints
extends HBoxContainer
## Hàng nút phím tắt ở góc trái dưới màn hình: mỗi nút là một hình (túi, búa, giày)
## với ô tên phím bên trong (Tab, C, Shift). Rê chuột vào thì hiện tên chức năng.
## Bấm chuột vào nút = bấm phím đó (phát InputEventAction), nên túi đồ và menu chế tạo
## mở được cả bằng chuột lẫn bàn phím mà không cần biết tới nhau.
## Action giữ phím (chạy nhanh) chỉ hiện để người chơi biết, không bấm được.
## Tên phím đọc từ InputMap (đổi phím thì gọi refresh()); chữ mô tả là key dịch "KEYHINT_<ACTION>".
## Dựng một lần lúc vào cảnh, không cập nhật mỗi khung.

## Hình của từng action.
const ACTION_ICONS: Dictionary = {
	&"inventory": HudButtonIcon.Kind.BAG,
	&"craft": HudButtonIcon.Kind.CRAFT,
	&"sprint": HudButtonIcon.Kind.SPRINT,
}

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
@export var button_size: Vector2 = Vector2(84.0, 84.0)
## Khoảng chừa quanh hình bên trong nút (trái, trên, phải, dưới; pixel).
@export var icon_margins: Vector4 = Vector4(12.0, 5.0, 12.0, 25.0)
## Nền ô tên phím bên trong nút.
@export var keycap_style: StyleBox
## Nền ô chỉ để xem (không bấm được). Để trống thì dùng nền nút thường của theme.
@export var badge_style: StyleBox
@export var key_font_size: int = 14
@export var key_color: Color = Color(1.0, 0.94, 0.82)
@export var main_colors: Dictionary = {
	HudButtonIcon.Kind.BAG: Color(0.86, 0.68, 0.42),
	HudButtonIcon.Kind.CRAFT: Color(0.72, 0.5, 0.28),
	HudButtonIcon.Kind.SPRINT: Color(0.9, 0.56, 0.24),
}
@export var accent_colors: Dictionary = {
	HudButtonIcon.Kind.BAG: Color(0.55, 0.36, 0.2),
	HudButtonIcon.Kind.CRAFT: Color(0.68, 0.7, 0.72),
	HudButtonIcon.Kind.SPRINT: Color(0.98, 0.94, 0.84),
}

var _items: Dictionary[StringName, Control] = {}
var _key_labels: Dictionary[StringName, Label] = {}


func _ready() -> void:
	refresh()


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


## Mỗi nút dạng "tên phím|key dịch", dùng cho test.
func get_entries() -> Array[String]:
	var result: Array[String] = []
	for action: StringName in _items:
		result.append("%s|%s" % [_key_labels[action].text, _items[action].tooltip_text])
	return result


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


func _create_icon(action: StringName) -> HudButtonIcon:
	var kind: HudButtonIcon.Kind = ACTION_ICONS.get(action, HudButtonIcon.Kind.BAG)
	var icon: HudButtonIcon = HudButtonIcon.new()
	icon.kind = kind
	icon.main_color = main_colors.get(kind, icon.main_color)
	icon.accent_color = accent_colors.get(kind, icon.accent_color)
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
