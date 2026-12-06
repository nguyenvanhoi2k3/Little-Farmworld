class_name KeyHints
extends PanelContainer
## Danh sách phím tắt ở góc trái dưới màn hình, vd. [Tab] Túi đồ, [C] Chế tạo, [Shift] Chạy nhanh.
## Tên phím đọc từ InputMap (đổi phím thì gọi refresh()); chữ mô tả là key dịch "KEYHINT_<ACTION>".
## Dựng một lần lúc vào cảnh, không cập nhật mỗi khung.

## Các action hiện trong danh sách, theo thứ tự từ trên xuống.
@export var actions: Array[StringName] = [
	&"inventory",
	&"craft",
	&"sprint",
]
## Nền ô tên phím.
@export var keycap_style: StyleBox
@export var keycap_min_width: float = 44.0
@export var key_font_size: int = 16
@export var label_font_size: int = 17
@export var key_color: Color = Color(1.0, 0.94, 0.82)
@export var label_color: Color = Color(0.94, 0.88, 0.76)

@onready var _list: VBoxContainer = %List


func _ready() -> void:
	refresh()


## Dựng lại danh sách (gọi lại khi người chơi đổi phím).
func refresh() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for action: StringName in actions:
		var key_text: String = InteractPrompt.action_key_text(action)
		if key_text.is_empty():
			continue
		_list.add_child(_create_row(key_text, label_key(action)))


## Số dòng đang hiện, dùng cho test.
func get_entries() -> Array[String]:
	var result: Array[String] = []
	for row: Node in _list.get_children():
		var key_label: Label = row.get_child(0).get_child(0) as Label
		var name_label: Label = row.get_child(1) as Label
		result.append("%s|%s" % [key_label.text, name_label.text])
	return result


static func label_key(action: StringName) -> String:
	return "KEYHINT_%s" % String(action).to_upper()


func _create_row(key_text: String, text_key: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 10)
	var keycap: PanelContainer = PanelContainer.new()
	keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keycap.custom_minimum_size = Vector2(keycap_min_width, 0.0)
	if keycap_style != null:
		keycap.add_theme_stylebox_override(&"panel", keycap_style)
	row.add_child(keycap)
	var key_label: Label = Label.new()
	key_label.text = key_text
	key_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.add_theme_font_size_override(&"font_size", key_font_size)
	key_label.add_theme_color_override(&"font_color", key_color)
	keycap.add_child(key_label)
	var name_label: Label = Label.new()
	name_label.text = text_key
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_label.add_theme_font_size_override(&"font_size", label_font_size)
	name_label.add_theme_color_override(&"font_color", label_color)
	row.add_child(name_label)
	return row
